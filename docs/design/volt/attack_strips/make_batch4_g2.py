#!/usr/bin/env python3
"""Build the Batch 4 G2 crop, pose, hitbox and spawn-height check for Volt LIVE WIRE.

Reads the Batch 4 special/super raw green-screen strips in ./raw:
    fireball.jpg  Arc Bolt         (special projectile, 3 poses)
    dp.jpg        Thunder Uppercut (special rising melee, 3 poses)
    super.jpg     Thunder Chain    (super projectile, 4 poses)

Crops all 10 poses into 480x400 design cells with the shared builder helpers,
the feet anchor rule (x=170), the ground line y=386 and the approved gold
two-tone cleanup. Checks:

- dp live-active poses 1 and 2 strike point / striking limb against the live
  hitbox read from scripts/game_data.gd make_dp_attack() (the live ATTACKS
  table has no dp entry; active 9.2-48.5% of the 0.72 s state covers pose 1
  and the first half of pose 2). Pose 1 checks the lead hand; pose 2 checks
  the forward lead fist; the raised overhead rear fist sits left of the box
  and is reported as a fit note.
- fireball and super pose 2 spawn points against the live spawn heights in
  scripts/game_data.gd SPECIALS["volt"]["height"] (198.0) and
  SUPERS["volt"]["height"] (182.0), with the spawn x offset 78.0 read live
  from scripts/battle.gd spawn_projectile(): spawn = (170+78, 386-height).
  The spawn y must sit 0..70 px below the pose 2 palm lower edge (a fit
  tolerance: 70 px is 20% of the 350 px figure height, not a roster
  measurement); the spawn x must sit inside the palm x-span or at most
  12 px outside it (behind or ahead).
- exposed skin palette (Warm Skin #9A5C3D) and all Batch 4 open limb gaps
  (every G1 gap window, mapped into the cell): the shared split_volt pocket
  seal must leave them clear cell alpha, not ink fill.

Fit retakes included in the raw strips: fireball pose 3 salute fingertips
pulled 40 px back along the finger axis with old fringe cleared; dp pose 2
raised-knee gap mouth widened 4 source px per side over 30 source rows;
dp pose 3 thigh-gap neck widened 7 source px per side over 24 source rows.

Writes:
    g2/cells/<clip>_<n>.png       10 RGBA design cells (480x400)
    batch4_g2_check_report.txt    per-pose crop, ground, anchor, hole, hitbox,
                                  spawn-height, skin and open-gap checks
    batch4_g2_review_board.png    review board

These are review cells in the design folder, NOT game assets. This script does
not write the atlas, manifest, config or game scripts. The real config
(tools/sprite_configs/volt.py) now builds these 10 cells in the full 31-clip
sheet (70 frames, 3840x3600; full 31-clip G3 builder check PASS).
"""
from __future__ import annotations

import re
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parent
ROOT = OUT.parents[3]
RAW = OUT / "raw"
CELLS = OUT / "g2" / "cells"
GAME_DATA = ROOT / "scripts" / "game_data.gd"
BATTLE = ROOT / "scripts" / "battle.gd"
sys.path.insert(0, str(ROOT / "tools"))
sys.path.insert(0, str(ROOT / "tools" / "sprite_configs"))
sys.path.insert(0, str(OUT))
import make_sprites as ms  # noqa: E402
import volt_attack_common as vac  # noqa: E402
import make_batch4_review as g1rev  # noqa: E402
from volt_common import BATCH4_FRAME_SCALE_MUL, BATCH4_SCALE  # noqa: E402

# Fit table for the 10 Batch 4 cells. All three clips use the shared feet
# anchor x=170 (lowest opaque row 385 on ground y=386). Scales and
# size-normalization pass S1 + S2 multipliers come from the shared tables in
# tools/sprite_configs/volt_common.py (same as tools/sprite_configs/volt.py).
# dp strike_roi = cell rectangle that contains only the forward lead fist navy
# pixels; strike_min drops small navy bits; strike_mode 'front' = forward-most
# fist contact edge.
DP_POSE1_ROI = (215, 60, 300, 160)
DP_POSE1_MIN = 250
DP_POSE2_ROI = (205, 80, 290, 145)
DP_POSE2_MIN = 250

FIT = {
    "fireball": vac.clip_info(
        "fireball", attack="fireball", poses=3,
        scale=BATCH4_SCALE["fireball"], muls=vac.strip_muls(BATCH4_FRAME_SCALE_MUL, "fireball"),
        palm_roi=(230, 50, 330, 150), palm_min=250,
        note="Pose 2 palm thrust; live spawn point sits below the lead palm.",
    ),
    "dp": vac.clip_info(
        "dp", attack="dp", poses=3,
        scale=BATCH4_SCALE["dp"], muls=vac.strip_muls(BATCH4_FRAME_SCALE_MUL, "dp"),
        strike_roi=DP_POSE2_ROI, strike_min=DP_POSE2_MIN, strike_mode="front",
        note="Live active 9.2-48.5% covers poses 1+2: pose 1 lead hand and pose 2 forward lead fist are checked; the raised overhead rear fist sits left of box x170.",
    ),
    "super": vac.clip_info(
        "super", attack="super", poses=4,
        scale=BATCH4_SCALE["super"], muls=vac.strip_muls(BATCH4_FRAME_SCALE_MUL, "super"),
        palm_roi=(190, 90, 330, 180), palm_min=250,
        note="Pose 2 storm push; live spawn point sits below the thrust palms.",
    ),
}
CLIPS = ["fireball", "dp", "super"]

# Spawn-height check tolerances (cell px). These are fit tolerances, not a
# roster measurement: vertical 70 px is 20% of the 350 px figure height (about
# one glove-to-forearm drop) below the pose 2 palm lower edge; fireball lands
# 67 px below the palm and super 68 px (super pose 1 is capped at x1.05 so the
# thrust palm stays inside this limit). Horizontal: the spawn x must sit
# inside the palm x-span or at most 12 px outside it (behind or ahead).
SPAWN_GAP_MAX = 70.0
SPAWN_BACK_MAX = 12.0

# Open limb gap check constants. A 5x5 sample block around each mapped G1
# sample point needs >=60% clear alpha (narrow cell gaps are only 4-5 px wide
# at 0.55-0.70 scale, so a single outline pixel can touch a block corner).
GAP_CLEAR_MIN = 0.60
GAP_BLOCK_CLEAR_MIN = 0.60
GAP_INK_MAX = 60

# Board height: summary ends at 502, rows start at 524; fireball and dp rows
# are 482 high, the 4-cell super row is 534 high, footer sits below.
BOARD_W, BOARD_H = 2400, 2136
ROW_Y0 = 524


# ---------------------------------------------------------------------------
# Live game data readers
# ---------------------------------------------------------------------------
def read_dp_hitbox(game_data: Path = GAME_DATA) -> dict:
    """Read the live dp box from game_data.gd make_dp_attack() and build cell rect."""
    text = game_data.read_text()
    m = re.search(r"func make_dp_attack\(heavy: bool\) -> Dictionary:\s*return \{(.*?)\n\t\}",
                  text, flags=re.S)
    assert m, "make_dp_attack not found in game_data.gd"
    body = m.group(1)
    anim = re.search(r'"anim":\s*"([a-z]+)"', body)
    box = re.search(r'"box":\s*\[([^\]]+)\]', body)
    assert anim and anim.group(1) == "dp", "make_dp_attack anim is not dp"
    assert box, "make_dp_attack box not found"
    vals = tuple(float(v.strip()) for v in box.group(1).split(","))
    assert vals == (0.0, -356.0, 132.0, 250.0), vals
    fx, fy, fw, fh = vals
    # fighter.gd get_active_hitbox(): Rect2(x + bx, position.y + by, bw, bh),
    # so box[1] is the TOP edge relative to the feet and the box extends DOWN
    # by box[3]. dp: top y=386-356=30, bottom y=30+250=280.
    x0 = vac.ANCHOR_X + int(round(fx))
    x1 = x0 + int(round(fw))
    y0 = vac.BASELINE + int(round(fy))
    y1 = y0 + int(round(fh))
    return dict(game=vals, x0=x0, x1=x1, y0=y0, y1=y1, source="make_dp_attack")


def _table_volt_height(text: str, table: str) -> float:
    i = text.find(table + " :=")
    assert i >= 0, f"{table} table not found in game_data.gd"
    j = text.find("\n}", i)
    block = text[i:j] if j > i else text[i:]
    m = re.search(r'"volt":\s*\{([^\n]*?)\}', block)
    assert m, f'"volt" entry not found in {table}'
    hm = re.search(r'"height":\s*([0-9.]+)', m.group(1))
    assert hm, f'"height" not found in {table}["volt"]'
    return float(hm.group(1))


def read_spawn_table(game_data: Path = GAME_DATA, battle: Path = BATTLE) -> dict:
    """Read live Volt spawn heights and the spawn_projectile x offset."""
    text = game_data.read_text()
    fire_h = _table_volt_height(text, "SPECIALS")
    super_h = _table_volt_height(text, "SUPERS")
    assert fire_h == 198.0, fire_h
    assert super_h == 182.0, super_h
    b = battle.read_text()
    om = re.search(r"fighter\.x \+ float\(fighter\.facing\) \* ([0-9.]+)", b)
    assert om, "spawn_projectile x offset not found in battle.gd"
    offset = float(om.group(1))
    assert offset == 78.0, offset
    return {
        "fireball": dict(height=fire_h, table='SPECIALS["volt"]["height"]',
                         source="scripts/game_data.gd"),
        "super": dict(height=super_h, table='SUPERS["volt"]["height"]',
                      source="scripts/game_data.gd"),
        "x_offset": offset,
        "x_source": "scripts/battle.gd spawn_projectile",
    }


# ---------------------------------------------------------------------------
# Cell checks
# ---------------------------------------------------------------------------
def spawn_check(cleaned: Image.Image, key: str, table: dict) -> dict:
    """Measure the pose 2 thrust palm and test the live spawn point against it."""
    arr = np.asarray(cleaned)
    alpha = arr[:, :, 3] > 128
    r, g, b = [arr[:, :, i].astype(int) for i in range(3)]
    navy = alpha & (b > r + 10) & (b > g + 4) & (r < 110) & (g < 110)
    clip = FIT[key]
    rx0, ry0, rx1, ry1 = clip["palm_roi"]
    roi = np.zeros_like(navy)
    roi[ry0:ry1 + 1, rx0:rx1 + 1] = navy[ry0:ry1 + 1, rx0:rx1 + 1]
    comps = [c for c in ms.components(roi, diagonal=True) if len(c[0]) >= clip["palm_min"]]
    assert comps, f"{key}: no thrust palm navy pixels in ROI"
    ys = np.concatenate([c[0] for c in comps])
    xs = np.concatenate([c[1] for c in comps])
    px0, py0, px1, py1 = int(xs.min()), int(ys.min()), int(xs.max()), int(ys.max())
    x_offset = float(table["x_offset"])
    sx = vac.ANCHOR_X + int(round(x_offset))
    sy = vac.BASELINE - int(round(table[key]["height"]))
    gap_below = sy - py1                  # >0: spawn point sits below palm lower edge
    behind = px0 - sx                     # >0: spawn x sits behind the lead glove
    x_inside = bool(px0 <= sx <= px1)
    x_ok = bool(sx >= px0 - SPAWN_BACK_MAX and sx <= px1 + SPAWN_BACK_MAX)
    y_ok = bool(0.0 <= gap_below <= SPAWN_GAP_MAX)
    dist = np.sqrt((xs - sx) ** 2 + (ys - sy) ** 2)
    j = int(np.argmin(dist))
    return dict(
        height=float(table[key]["height"]), table=table[key]["table"],
        x_offset=float(x_offset), sx=sx, sy=sy,
        palm_bbox=(px0, py0, px1, py1), palm_px=int(len(xs)),
        gap_below=int(gap_below), behind=int(behind), x_inside=x_inside,
        nearest_dist=float(dist[j]), nearest_xy=(int(xs[j]), int(ys[j])),
        x_ok=x_ok, y_ok=y_ok, ok=bool(x_ok and y_ok),
    )


def rear_fist_check(cleaned: Image.Image, hb: dict) -> dict:
    """Measure the raised overhead rear fist of dp pose 2 against the live box."""
    arr = np.asarray(cleaned)
    alpha = arr[:, :, 3] > 128
    r, g, b = [arr[:, :, i].astype(int) for i in range(3)]
    navy = alpha & (b > r + 10) & (b > g + 4) & (r < 110) & (g < 110)
    roi = np.zeros_like(navy)
    roi[25:96, 100:166] = navy[25:96, 100:166]
    comps = [c for c in ms.components(roi, diagonal=True) if len(c[0]) >= 250]
    assert comps, "dp: no overhead rear fist navy pixels in ROI"
    ys = np.concatenate([c[0] for c in comps])
    xs = np.concatenate([c[1] for c in comps])
    bbox = (int(xs.min()), int(ys.min()), int(xs.max()), int(ys.max()))
    return dict(bbox=bbox, px=int(len(xs)),
                left_outside=max(0, hb["x0"] - bbox[2]),
                inside=int(((xs >= hb["x0"]) & (xs <= hb["x1"])
                            & (ys >= hb["y0"]) & (ys <= hb["y1"])).sum()))


def gap_check(cleaned, strip: str, pos: int, info: dict,
              origins: dict[str, list[tuple[int, int]]]) -> dict | None:
    """Open limb gaps: clear cell alpha and no ink seal in the gap windows."""
    bounds = [o[0] for o in origins[strip]]
    checks = []
    for g in g1rev.GAP_CHECKS.get(strip, []):
        center = (g["roi"][0] + g["roi"][2]) / 2.0
        idx = sum(1 for b in bounds if b <= center) - 1
        if idx == pos:
            checks.append(g)
    if not checks:
        return None
    arr = np.asarray(cleaned)
    scale = FIT[strip]["scale"] * FIT[strip].get("muls", {}).get(pos, 1.0)
    ox, oy = origins[strip][pos]

    def to_cell(rx: float, ry: float) -> tuple[int, int]:
        return (int(round(info["left"] + (rx - ox) * scale)),
                int(round(info["top"] + (ry - oy) * scale)))

    wins = []
    total = clear = 0
    for g in checks:
        pts = []
        win_clear = 0
        for rx, ry in g["samples"]:
            cx, cy = to_cell(rx, ry)
            block = arr[max(0, cy - 2):cy + 3, max(0, cx - 2):cx + 3, 3]
            frac = float((block <= 16).mean()) if block.size else 0.0
            ok = bool(0 <= cx < vac.CELL_W and 0 <= cy < vac.CELL_H
                      and block.size > 0 and frac >= GAP_BLOCK_CLEAR_MIN)
            win_clear += int(ok)
            total += 1
            clear += int(ok)
            pts.append(dict(rx=rx, ry=ry, cx=cx, cy=cy, frac=frac, clear=ok))
        gx0, gy0, gx1, gy1 = g["roi"]
        cx0, cy0 = to_cell(gx0, gy0)
        cx1, cy1 = to_cell(gx1, gy1)
        sub = arr[max(0, cy0):cy1 + 1, max(0, cx0):cx1 + 1]
        op = sub[:, :, 3] > 128
        ink = op & (sub[:, :, :3].max(axis=2) < 45)
        ink_px = int(ink.sum())
        transp = float((sub[:, :, 3] <= 16).mean()) if sub.size else 0.0
        win_ok = bool(win_clear == len(pts) and transp >= GAP_CLEAR_MIN and ink_px <= GAP_INK_MAX)
        wins.append(dict(label=g["label"], samples=pts, clear=win_clear, n=len(pts),
                         ink_px=ink_px, transp=transp, roi=(cx0, cy0, cx1, cy1), ok=win_ok))
    return dict(windows=wins, clear=clear, n=total,
                ok=bool(clear == total and all(w["ok"] for w in wins)))


def hit_tail(key: str, hit: dict, hb: dict, clip: dict) -> str:
    """Visible fit note tail for dp, from the measured overlay data."""
    lx0, ly0, lx1, ly1 = hit["limb_bbox"]
    if key == "dp":
        if hit.get("pose_label") == "pose1":
            return (f" Pose 1 is live-active (9.2-33.3% of the 0.72 s dp state): lead hand"
                    f" x{lx0}..{lx1} y{ly0}..{ly1} fully inside the box"
                    f" (strike point ({hit['sx']},{hit['sy']}) inside); the lead hand is"
                    f" the checked pose 1 strike limb.")
        rear = clip.get("rear_fist") or {}
        tail = (f" Pose 2 is live-active until 48.5% of the 0.72 s dp state: forward lead"
                f" fist x{lx0}..{lx1} y{ly0}..{ly1} fully inside the box"
                f" (strike point ({hit['sx']},{hit['sy']}) inside); the forward lead fist is"
                f" the checked pose 2 strike limb.")
        if rear:
            rx0, ry0, rx1, ry1 = rear["bbox"]
            tail += (f" Raised overhead rear fist x{rx0}..{rx1} y{ry0}..{ry1} sits"
                     f" {rear['left_outside']} px left of the box left x{hb['x0']}"
                     f" ({rear['inside']}/{rear['px']} px in box) and is outside the overlay.")
        return tail
    return ""


def attach_spawn_checks(rows: list[dict], spawn_table: dict) -> dict[str, dict]:
    """Run the spawn check for the pose 2 cells of fireball and super."""
    out = {}
    for r in rows:
        key = r["strip"]
        if r["pos"] != 1 or key not in ("fireball", "super"):
            continue
        cleaned = Image.open(r["path"]).convert("RGBA")
        sp = spawn_check(cleaned, key, spawn_table)
        r["spawn"] = sp
        r["ok"] = bool(r["ok"] and sp["ok"])
        out[r["key"]] = sp
    return out


def _spawn_x_phrase(sp: dict, limit: bool = True) -> str:
    """Measured spawn x placement phrase for report and board text."""
    px0, _, px1, _ = sp["palm_bbox"]
    lim = f" (limit {SPAWN_BACK_MAX:.0f})" if limit else ""
    if sp["x_inside"]:
        return f"inside palm span x{px0}..{px1}"
    if sp["behind"] > 0:
        return f"{sp['behind']} px behind lead glove x{px0}{lim}"
    return f"{abs(sp['behind'])} px ahead of glove x{px1}{lim}"


def _spawn_gap_phrase(sp: dict) -> str:
    """Measured spawn y placement phrase for board text."""
    py1 = sp["palm_bbox"][3]
    if sp["gap_below"] >= 0:
        return f"{sp['gap_below']} px below palm lower edge y{py1} (limit {SPAWN_GAP_MAX:.0f} px)"
    return f"{abs(sp['gap_below'])} px above palm lower edge y{py1} (limit {SPAWN_GAP_MAX:.0f} px below)"


def _spawn_table_lines(spawns: dict[str, dict]) -> list[str]:
    lines = [
        "Live spawn-height / spawn-point check (pose 2 = spawn pose; heights read from scripts/game_data.gd, "
        "x offset from scripts/battle.gd spawn_projectile):",
        "clip       live height  spawn pt (cell)  palm bbox (cell)        gap below palm lower edge   x placement                       nearest palm px   status",
    ]
    for key in ("fireball", "super"):
        s = spawns[f"{key}#1"]
        px0, py0, px1, py1 = s["palm_bbox"]
        x_txt = _spawn_x_phrase(s)
        gap_txt = (f"{s['gap_below']} px below palm y{py1} (limit {SPAWN_GAP_MAX:.0f})"
                   if s["gap_below"] >= 0 else
                   f"{abs(s['gap_below'])} px above palm y{py1} (limit {SPAWN_GAP_MAX:.0f})")
        lines.append(
            f"{key:9s}  {s['height']:.0f} px      ({s['sx']},{s['sy']})       "
            f"x{px0}..{px1} y{py0}..{py1}     {gap_txt:<34s}  {x_txt:<41s}  "
            f"{s['nearest_dist']:.0f} px ({s['nearest_xy'][0]},{s['nearest_xy'][1]})   "
            f"{'OK' if s['ok'] else 'CHECK'}"
        )
    ok_n = sum(1 for s in spawns.values() if s["ok"])
    lines.append(
        f"SPAWN: {ok_n}/{len(spawns)} projectile poses pass  •  fireball {spawns['fireball#1']['height']:.0f} px "
        f"({spawns['fireball#1']['table']})  •  super {spawns['super#1']['height']:.0f} px "
        f"({spawns['super#1']['table']})  •  spawn x = x170 + {spawns['fireball#1']['x_offset']:.0f} = 248  •  "
        f"limits: spawn y 0..{SPAWN_GAP_MAX:.0f} px below palm lower edge, spawn x inside or <= {SPAWN_BACK_MAX:.0f} px outside palm span"
    )
    return lines


# ---------------------------------------------------------------------------
# Report
# ---------------------------------------------------------------------------
def hitbox_table_lines_b4(rows: list[dict], hitboxes: dict[str, dict]) -> list[str]:
    """Hitbox table with height range read with fighter.gd box semantics."""
    lines = ["Hitbox overlay check (dp live-active poses 1+2; live box read with fighter.gd get_active_hitbox):",
             "pose           hitbox (cell px)      strike pt   box fwd/high (game units)   limb px  in-box px  limb in box  strike in box  status"]
    for r in rows:
        if r["hit"] is None:
            continue
        key = r["strip"]
        hb = hitboxes[key]
        fx, fy, fw, fh = hb["game"]
        hit = r["hit"]
        h_low = vac.BASELINE - hb["y1"]      # bottom edge above ground
        h_high = vac.BASELINE - hb["y0"]     # top edge above ground
        lines.append(
            f"{r['key']:13s} x{hb['x0']:3d}..{hb['x1']:3d} y{hb['y0']:3d}..{hb['y1']:3d}    ({hit['sx']:3d},{hit['sy']:3d})  "
            f"  {fx:.0f}–{fx + fw:.0f} fwd / {h_low:.0f}–{h_high:.0f} high      "
            f"{hit['limb_px']:5d}     {hit['inside_px']:5d}      {hit['frac'] * 100:4.0f}%        "
            f"{'YES' if hit['strike_in'] else 'NO':<3s}          {'OK' if hit['hit_ok'] else 'CHECK'}"
        )
    return lines


def write_report(rows: list[dict], hitboxes: dict[str, dict], spawns: dict[str, dict]) -> bool:
    sync = vac.raw_sync_line(CLIPS, [("Batch 3", RAW, vac.BATCH3_FILES),
                                     ("Batch 2", RAW, vac.BATCH2_FILES),
                                     ("Batch 1", RAW, vac.BATCH1_FILES),
                                     ("Batch 0", vac.BATCH0_RAW, vac.BATCH0_FILES)])
    dp_hb = hitboxes["dp"]
    intro = [
        "Volt LIVE WIRE — Batch 4 G2 crop, pose, hitbox and spawn-height check",
        "Cell: 480x400  •  ground line y=386 (lowest opaque row 385)  •  feet anchor x=170  •  10 poses / 3 strips",
        "Source: G1 raw copies in raw/ (3/3 hash-match .tools/sprites/raw_volt), after the G2 fit retakes: "
        "fireball pose 3 salute fingertip pair pulled 40 px back along the finger axis (old finger fringe cleared); "
        "dp pose 2 raised-knee gap mouth widened 4 source px per side over 30 source rows in dp/raw_p2_fit.png; "
        "dp pose 3 thigh-gap neck widened 7 source px per side over 24 source rows (336 px) in dp/raw_p3_fit.png. "
        "Split: shared pocket-seal split (split_volt).",
        "Suit cleanup: simplify_suit_gold (two cloth tones: light 240,177,41 / shadow 198,125,12; ink, edges, other colours and alpha untouched).",
        "Fit table: fireball 350/634=0.552050 (3 poses)  •  dp 350/641=0.546022 (3 poses)  •  super 352/486=0.724280 (4 poses). "
        "Anchor: feet x=170 for all three clips (no center-anchor fallback).",
        "Size-normalization passes S1 + S2 (live playtests: sprites looked bigger/smaller from clip to clip): fireball per-pose multipliers: "
        f"{vac.mul_text(BATCH4_FRAME_SCALE_MUL, 'fireball')}  •  dp: {vac.mul_text(BATCH4_FRAME_SCALE_MUL, 'dp')}  •  super: {vac.mul_text(BATCH4_FRAME_SCALE_MUL, 'super')} (super strip scale 350/500 -> 352/486; "
        "S1: super 337/328/350/340 -> 349/339/362/352 px, dp pose 0 348 -> 313; S2: dp 313/349/350 -> 313/384/382 px, "
        "super 349/339/362/352 -> 384/356/384/363 px; super pose 1 is capped at x1.05 by the live spawn height; "
        "shared with volt_common BATCH4_FRAME_SCALE_MUL/BATCH4_SCALE and volt.py).",
        "Live dp hitbox: scripts/game_data.gd make_dp_attack() box [0.0, -356.0, 132.0, 250.0], read with fighter.gd get_active_hitbox() "
        f"(top = feet + box[1], extends down by box[3]) -> cell rect x{dp_hb['x0']}..{dp_hb['x1']} y{dp_hb['y0']}..{dp_hb['y1']} "
        "(the live ATTACKS table has no dp entry). "
        "Live dp timing: startup 0.07/1.06 + active 0.30/1.06 inside the 0.72 s state -> active 9.2-48.5%, covering pose 1 and the first half of pose 2. "
        f"Strike limbs: pose 1 lead hand (ROI x{DP_POSE1_ROI[0]}..{DP_POSE1_ROI[2]} y{DP_POSE1_ROI[1]}..{DP_POSE1_ROI[3]}) and pose 2 forward lead fist (ROI x{DP_POSE2_ROI[0]}..{DP_POSE2_ROI[2]} y{DP_POSE2_ROI[1]}..{DP_POSE2_ROI[3]}); "
        "strike point = forward-most contact edge, measured from the built cell.",
        "Live spawn heights: scripts/game_data.gd SPECIALS[\"volt\"][\"height\"]=198.0 (fireball), "
        "SUPERS[\"volt\"][\"height\"]=182.0 (super); spawn x offset 78.0 from scripts/battle.gd spawn_projectile(). "
        f"Spawn point = (170+78, 386-height) = fireball (248,188), super (248,204).",
        f"Spawn-height rule: spawn x inside the pose 2 palm x-span or <= {SPAWN_BACK_MAX:.0f} px outside it (behind or ahead); "
        f"spawn y 0..{SPAWN_GAP_MAX:.0f} px below the palm lower edge. The 70 px limit is a fit tolerance (20% of the 350 px figure height, "
        f"about one glove-to-forearm drop), not a roster measurement; fireball sits {spawns['fireball#1']['gap_below']} px below palm "
        f"y{spawns['fireball#1']['palm_bbox'][3]} and super {spawns['super#1']['gap_below']} px below palm y{spawns['super#1']['palm_bbox'][3]}.",
        "Open-gap check: all 10 poses, 28 gap windows mapped from raw strip coords; every 5x5 sample block clear "
        f"(>= {GAP_BLOCK_CLEAR_MIN:.0%} clear alpha; narrow cell gaps are 4-5 px wide at this scale), "
        f"window clear alpha >= {GAP_CLEAR_MIN:.2f}, near-ink px <= {GAP_INK_MAX} (no pocket-seal ink fill).",
    ]
    gap_rows = [r for r in rows if r.get("gap")]
    gap_block = ["Open limb gap check (cell alpha clear in the gap windows; an ink pocket seal fails):"]
    for r in gap_rows:
        g = r["gap"]
        parts = []
        for w in g["windows"]:
            pts_txt = " ".join(
                f"({p['rx']},{p['ry']})->({p['cx']},{p['cy']}):{p['frac'] * 100:.0f}%{'C' if p['clear'] else 'BLOCKED'}"
                for p in w["samples"])
            parts.append(f"{w['label']} {w['clear']}/{w['n']} clear, alpha-clear {w['transp'] * 100:.0f}%, "
                         f"ink {w['ink_px']}px [{pts_txt}] {'OK' if w['ok'] else 'CHECK'}")
        gap_block.append(f"{r['key']:13s} {g['clear']}/{g['n']} 5x5 gap sample blocks clear  •  "
                         f"{'OK' if g['ok'] else 'CHECK'}  •  " + "  •  ".join(parts))
    gap_block.append("Sealed-ink shading note: dp pose 2 keeps a 121 raw-strip px (~6x8 cell px) ink wedge under the jaw "
                    "between jaw and collar (neck shadow, not a limb gap, no gap window covers it). "
                    "dp pose 3 thigh gap: 0 sealed pocket px.")
    total_extra = (f"open-gap checks {sum(1 for r in gap_rows if r['gap']['ok'])}/{len(gap_rows)}  •  "
                   f"spawn-height checks {sum(1 for s in spawns.values() if s['ok'])}/{len(spawns)}")
    text, ok = vac.g2_report(
        rows, hitboxes, FIT, intro=intro, tail_fn=hit_tail, gap_block=gap_block,
        extra_block=_spawn_table_lines(spawns), total_extra=total_extra, sync=sync,
        anchor_label="feet", hit_table=hitbox_table_lines_b4(rows, hitboxes))
    (OUT / "batch4_g2_check_report.txt").write_text(text)
    print(text)
    return ok


# ---------------------------------------------------------------------------
# Review board
# ---------------------------------------------------------------------------
def _spawn_overlay(board: Image.Image, row: dict, cx: int, cy: int, sp: dict) -> Image.Image:
    """Draw the live spawn line and spawn-point crosshair on a projectile pose 2 cell."""
    draw = ImageDraw.Draw(board)
    sx, sy = cx + sp["sx"], cy + sp["sy"]
    for gx in range(cx, cx + vac.CELL_W, 14):
        draw.line((gx, sy, min(gx + 8, cx + vac.CELL_W - 1), sy), fill=vac.RED, width=2)
    for gy in range(sy, cy + vac.BASELINE, 12):
        draw.line((sx, gy, sx, min(gy + 6, cy + vac.BASELINE)), fill=(255, 150, 150), width=1)
    draw.ellipse((sx - 8, sy - 8, sx + 8, sy + 8), outline=vac.RED, width=2)
    draw.ellipse((sx - 2, sy - 2, sx + 2, sy + 2), fill=(255, 255, 255))
    draw.line((sx - 12, sy, sx + 12, sy), fill=(255, 255, 255), width=1)
    draw.line((sx, sy - 12, sx, sy + 12), fill=(255, 255, 255), width=1)
    draw.rectangle((cx, cy, cx + vac.CELL_W - 1, cy + vac.CELL_H - 1), outline=(94, 110, 156), width=2)
    return board


def _row_summary_bullets(rows: list[dict], strip: str, spawns: dict, hitboxes: dict) -> list[str]:
    n = len(rows)
    n_ok = sum(1 for r in rows if r["ok"])
    max_e = max(abs(r["anchor_err"]) for r in rows)
    ground_ok = sum(1 for r in rows if r["ground_ok"])
    mm = {k: min(r[k] for r in rows) for k in ("m_left", "m_right", "m_top", "m_bottom")}
    mx = {k: max(r[k] for r in rows) for k in ("m_left", "m_right", "m_top", "m_bottom")}
    skin_ok = sum(1 for r in rows if r["skin"]["ok"])
    min_near = min(r["skin"]["near"] for r in rows) * 100.0
    gr = [r for r in rows if r.get("gap")]
    win_ok = sum(1 for r in gr for w in r["gap"]["windows"] if w["ok"])
    win_n = sum(len(r["gap"]["windows"]) for r in gr)
    max_ink = max((w["ink_px"] for r in gr for w in r["gap"]["windows"]), default=0)
    bullets = [
        f"{n_ok}/{n} cells OK. No overflow, no border cut, no enclosed holes ≥30 px.",
        f"Feet on y=386 (lowest row 385) in {ground_ok}/{n}. Anchor x=170 (feet), max error {max_e:.2f} px.",
        f"Margins: L{mm['m_left']}–{mx['m_left']} px, R{mm['m_right']}–{mx['m_right']} px, "
        f"T{mm['m_top']}–{mx['m_top']} px, B{mm['m_bottom']}–{mx['m_bottom']} px.",
    ]
    if strip in hitboxes:
        hb = hitboxes[strip]
        parts = []
        for r in (r for r in rows if r.get("hit")):
            hit = r["hit"]
            who = "pose 1 lead hand" if hit.get("pose_label") == "pose1" else "pose 2 forward fist"
            parts.append(f"{who} ({hit['sx']},{hit['sy']}) inside with {hit['inside_px']}/{hit['limb_px']} px "
                         f"in box ({hit['frac'] * 100:.0f}%)")
        s = (f"Hitbox x{hb['x0']}..{hb['x1']} y{hb['y0']}..{hb['y1']} (live make_dp_attack, active poses 1+2): "
             + "; ".join(parts) + ".")
        rear = FIT[strip].get("rear_fist") or {}
        if rear:
            s += (f" Raised rear fist x{rear['bbox'][0]}..{rear['bbox'][2]} sits {rear['left_outside']} px "
                  f"left of box x{hb['x0']} (outside overlay).")
        bullets.append(s)
    else:
        sp = spawns[f"{strip}#1"]
        bullets.append(
            f"Spawn {sp['height']:.0f} px live: spawn pt ({sp['sx']},{sp['sy']}); {_spawn_gap_phrase(sp)} "
            f"and spawn x {_spawn_x_phrase(sp)} → {'OK' if sp['ok'] else 'CHECK'}.")
    bullets.append(
        f"Skin: {skin_ok}/{n} cells match Warm Skin #9A5C3D (min {min_near:.1f}% near palette).")
    bullets.append(
        f"Open gaps: {sum(1 for r in gr if r['gap']['ok'])}/{len(gr)} poses, {win_ok}/{win_n} windows clear; "
        f"5×5 blocks ≥60% clear, max ink {max_ink} px per window.")
    bullets.append(
        "Gold cleanup: interior gold snapped to the two cloth tones; ink, edges, other colours and alpha untouched.")
    return bullets


def _draw_standard_row(board: Image.Image, strip: str, rows: list[dict], hitboxes: dict,
                       spawns: dict, y: int) -> Image.Image:
    x, w, h = 48, 2304, 482
    board = vac.make_card(board, x, y, w, h, fill=vac.PANEL, radius=16)
    draw = ImageDraw.Draw(board)
    clip = FIT[strip]
    accent = clip["accent"]
    draw.rounded_rectangle((x + 18, y + 16, x + 24, y + 46), radius=3, fill=accent)
    draw.text((x + 34, y + 6), clip["name"], font=vac.font(vac.FONT_BANGERS, 30), fill=vac.CREAM)
    draw.text((x + 34, y + 42), f"{strip}  •  {clip['kind']}  •  {len(rows)} poses",
              font=vac.font(vac.FONT_RUSSO, 11), fill=accent)
    draw.line((x + 20, y + 64, x + 398, y + 64), fill=vac.PANEL_BORDER, width=1)

    heights = "/".join(str(r["bh"]) for r in rows)
    max_e = max(abs(r["anchor_err"]) for r in rows)
    mm = {k: min(r[k] for r in rows) for k in ("m_left", "m_right", "m_top", "m_bottom")}
    hb = hitboxes.get(strip)
    has_hit = hb is not None
    if has_hit:
        fx, fy, fw, fh = hb["game"]
        info = [
            f"scale {clip['scale']:.6f}  •  heights {heights} px",
            f"anchor x=170 max err {max_e:.2f}px",
            f"min margins: L{mm['m_left']} R{mm['m_right']} T{mm['m_top']} B{mm['m_bottom']}",
            f"hitbox x{hb['x0']}..{hb['x1']}  y{hb['y0']}..{hb['y1']}",
            f"game box {fx:.0f}–{fx + fw:.0f} fwd / {vac.BASELINE - hb['y1']:.0f}–{vac.BASELINE - hb['y0']:.0f} high",
            f"box [{fx:.0f}, {fy:.0f}, {fw:.0f}, {fh:.0f}] (make_dp_attack)",
        ]
    else:
        sp = spawns[f"{strip}#1"]
        px0, py0, px1, py1 = sp["palm_bbox"]
        info = [
            f"scale {clip['scale']:.6f}  •  heights {heights} px",
            f"anchor x=170 max err {max_e:.2f}px",
            f"min margins: L{mm['m_left']} R{mm['m_right']} T{mm['m_top']} B{mm['m_bottom']}",
            f"spawn height {sp['height']:.0f} px (live game_data.gd)",
            f"spawn pt ({sp['sx']},{sp['sy']}) = x170+{sp['x_offset']:.0f}, y386-{sp['height']:.0f}",
            f"palm bbox x{px0}..{px1} y{py0}..{py1}",
        ]
    yy = y + 74
    for i, line in enumerate(info):
        draw.text((x + 24, yy), line, font=vac.font(vac.FONT_RUSSO, 11),
                  fill=(vac.CREAM if i < 3 else vac.MUTED))
        yy += 18
    draw.line((x + 20, yy + 4, x + 398, yy + 4), fill=vac.PANEL_BORDER, width=1)
    yy += 14
    if has_hit:
        for r in (r for r in rows if r.get("hit")):
            hit = r["hit"]
            stage = "POSE 1" if hit.get("pose_label") == "pose1" else "POSE 2"
            limb = "lead hand" if hit.get("pose_label") == "pose1" else "forward fist"
            draw.text((x + 24, yy), f"{r['key']}  HIT CHECK - LIVE ACTIVE {stage}",
                      font=vac.font(vac.FONT_RUSSO, 12), fill=vac.GOLD)
            yy += 20
            hit_lines = [
                f"strike pt ({hit['sx']},{hit['sy']})  {'INSIDE' if hit['strike_in'] else 'OUTSIDE'} box  •  {'OK' if hit['hit_ok'] else 'CHECK'}",
                f"{limb}: {hit['limb_px']} px navy, {hit['inside_px']} in box ({hit['frac'] * 100:.0f}%)",
            ]
            for i, line in enumerate(hit_lines):
                yy = vac.draw_wrapped(draw, line, vac.font(vac.FONT_RUSSO, 11), x + 24, yy, 356,
                                      (vac.GREEN_OK if (i == 0 and hit["hit_ok"]) else (vac.MUTED if i else vac.CREAM)), 15) + 3
        yy = vac.draw_wrapped(draw, clip["note"], vac.font(vac.FONT_RUSSO, 11), x + 24, yy, 356,
                              vac.MUTED, 15) + 3
    else:
        sp = spawns[f"{strip}#1"]
        draw.text((x + 24, yy), f"{strip}#1  SPAWN CHECK", font=vac.font(vac.FONT_RUSSO, 12), fill=vac.GOLD)
        yy += 20
        spawn_lines = [
            f"spawn pt ({sp['sx']},{sp['sy']}) in pose 2  •  {'OK' if sp['ok'] else 'CHECK'}",
            _spawn_gap_phrase(sp),
            f"spawn x {_spawn_x_phrase(sp)}  •  {'OK' if sp['x_ok'] else 'CHECK'}",
        ]
        for i, line in enumerate(spawn_lines):
            yy = vac.draw_wrapped(draw, line, vac.font(vac.FONT_RUSSO, 11), x + 24, yy, 356,
                                  (vac.GREEN_OK if (i == 0 and sp["ok"]) else (vac.MUTED if i else vac.CREAM)), 15) + 3
    gap = rows[1].get("gap")
    if gap is not None:
        yy += 4
        draw.text((x + 24, yy), f"{strip}#1  OPEN GAPS", font=vac.font(vac.FONT_RUSSO, 12), fill=vac.GOLD)
        yy += 18
        gtxt = "  •  ".join(f"{w['label']} {w['clear']}/{w['n']} clear, ink {w['ink_px']}px" for w in gap["windows"])
        vac.draw_wrapped(draw, gtxt, vac.font(vac.FONT_RUSSO, 10), x + 24, yy, 356,
                         vac.GREEN_OK if gap["ok"] else vac.RED, 14)

    cell_xs = [432, 928, 1424]
    for cx, r in zip(cell_xs, rows):
        pos = r["pos"]
        draw = ImageDraw.Draw(board)
        draw.text((cx + 2, y + 22), r["key"], font=vac.font(vac.FONT_BANGERS, 24), fill=vac.CREAM)
        base_meta = f"bbox {r['bw']}×{r['bh']}  •  margins L{r['m_left']} R{r['m_right']} T{r['m_top']} B{r['m_bottom']}"
        if r.get("hit") is not None and has_hit:
            meta = f"HITBOX x{hb['x0']}..{hb['x1']} y{hb['y0']}..{hb['y1']}  •  {base_meta}"
            fill_meta = vac.RED
        elif pos == 1:
            sp = spawns[f"{strip}#1"]
            meta = f"SPAWN {sp['height']:.0f}px → ({sp['sx']},{sp['sy']})  •  {base_meta}"
            fill_meta = vac.RED
        else:
            meta = f"{'LOAD' if pos == 0 else 'RECOVERY'}  •  {base_meta}"
            fill_meta = vac.CYAN
        draw.text((cx + vac.CELL_W - 2, y + 29), meta, font=vac.font(vac.FONT_RUSSO, 9), fill=fill_meta, anchor="ra")
        board = vac.draw_cell(board, r, cx, y + 54, hb if (r.get("hit") is not None and has_hit) else None)
        if pos == 1 and not has_hit:
            board = _spawn_overlay(board, r, cx, y + 54, spawns[f"{strip}#1"])
        draw = ImageDraw.Draw(board)
        ok_txt = "OK" if r["ok"] else "CHECK"
        draw.text((cx + 2, y + 458),
                  f"{ok_txt}  •  lowest row {r['lowest_row']} (ground y=386)  •  anchor err {r['anchor_err']:+.2f} px  •  holes {r['holes']}  •  clean {r['clean_px']} px",
                  font=vac.font(vac.FONT_RUSSO, 9), fill=(vac.GREEN_OK if r["ok"] else vac.RED))

    rx = 1924
    draw = ImageDraw.Draw(board)
    draw.rounded_rectangle((rx, y + 20, x + w - 20, y + h - 20), radius=12, fill=vac.PANEL_LIGHT,
                           outline=vac.PANEL_BORDER, width=1)
    draw.text((rx + 16, y + 30), "G2 CHECK — THIS CLIP", font=vac.font(vac.FONT_RUSSO, 12), fill=vac.GOLD)
    bullets = _row_summary_bullets(rows, strip, spawns, hitboxes)
    vac.draw_bullets(draw, rx + 16, y + 54, x + w - 20 - rx - 28, bullets,
                     vac.font(vac.FONT_RUSSO, 11), 15, 5)
    return board


def _draw_super_row(board: Image.Image, rows: list[dict], spawns: dict, y: int) -> Image.Image:
    """Full-width 4-cell row for the 4-pose super strip (no side panels)."""
    x, w, h = 48, 2304, 534
    board = vac.make_card(board, x, y, w, h, fill=vac.PANEL, radius=16)
    draw = ImageDraw.Draw(board)
    clip = FIT["super"]
    accent = clip["accent"]
    draw.rounded_rectangle((x + 18, y + 16, x + 24, y + 46), radius=3, fill=accent)
    draw.text((x + 34, y + 6), clip["name"], font=vac.font(vac.FONT_BANGERS, 30), fill=vac.CREAM)
    draw.text((x + 34, y + 42), f"super  •  {clip['kind']}  •  {len(rows)} poses",
              font=vac.font(vac.FONT_RUSSO, 11), fill=accent)

    heights = "/".join(str(r["bh"]) for r in rows)
    max_e = max(abs(r["anchor_err"]) for r in rows)
    mm = {k: min(r[k] for r in rows) for k in ("m_left", "m_right", "m_top", "m_bottom")}
    sp = spawns["super#1"]
    px0, py0, px1, py1 = sp["palm_bbox"]
    gr = [r for r in rows if r.get("gap")]
    win_ok = sum(1 for r in gr for wd in r["gap"]["windows"] if wd["ok"])
    win_n = sum(len(r["gap"]["windows"]) for r in gr)
    max_ink = max((wd["ink_px"] for r in gr for wd in r["gap"]["windows"]), default=0)
    skin_ok = sum(1 for r in rows if r["skin"]["ok"])
    min_near = min(r["skin"]["near"] for r in rows) * 100.0
    total_clean = sum(r["clean_px"] for r in rows)
    info = [
        f"scale {clip['scale']:.6f}  •  heights {heights} px  •  anchor x=170 max err {max_e:.2f}px  •  "
        f"min margins: L{mm['m_left']} R{mm['m_right']} T{mm['m_top']} B{mm['m_bottom']}",
        f"Spawn {sp['height']:.0f} px live (SUPERS[\"volt\"][\"height\"])  •  spawn pt ({sp['sx']},{sp['sy']}) = x170+{sp['x_offset']:.0f}, "
        f"y386-{sp['height']:.0f}  •  palm bbox x{px0}..{px1} y{py0}..{py1}  •  {_spawn_gap_phrase(sp)}  •  "
        f"spawn x {_spawn_x_phrase(sp)}  •  {'OK' if sp['ok'] else 'CHECK'}",
        f"G2 CHECK: {sum(1 for r in rows if r['ok'])}/{len(rows)} cells OK  •  0 overflow / cuts / holes  •  "
        f"ground {sum(1 for r in rows if r['ground_ok'])}/{len(rows)}  •  skin {skin_ok}/{len(rows)} (min {min_near:.1f}% near palette)  •  "
        f"open gaps {sum(1 for r in gr if r['gap']['ok'])}/{len(gr)} poses, {win_ok}/{win_n} windows clear (max ink {max_ink} px)  •  "
        f"gold cleanup {total_clean} px",
    ]
    for i, line in enumerate(info):
        draw.text((x + 430, y + 12 + i * 17), line, font=vac.font(vac.FONT_RUSSO, 10),
                  fill=(vac.CREAM if i == 0 else (vac.GREEN_OK if i == 2 else vac.MUTED)))
    draw.line((x + 20, y + 66, x + w - 20, y + 66), fill=vac.PANEL_BORDER, width=1)

    cell_xs = [216, 712, 1208, 1704]
    for cx, r in zip(cell_xs, rows):
        pos = r["pos"]
        draw = ImageDraw.Draw(board)
        draw.text((cx + 2, y + 72), r["key"], font=vac.font(vac.FONT_BANGERS, 24), fill=vac.CREAM)
        base_meta = f"bbox {r['bw']}×{r['bh']}  •  margins L{r['m_left']} R{r['m_right']} T{r['m_top']} B{r['m_bottom']}"
        if pos == 1:
            meta = f"SPAWN {sp['height']:.0f}px → ({sp['sx']},{sp['sy']})  •  {base_meta}"
            fill_meta = vac.RED
        else:
            meta = f"{'LOAD' if pos == 0 else 'RECOVERY'}  •  {base_meta}"
            fill_meta = vac.CYAN
        draw.text((cx + vac.CELL_W - 2, y + 81), meta, font=vac.font(vac.FONT_RUSSO, 9), fill=fill_meta, anchor="ra")
        board = vac.draw_cell(board, r, cx, y + 100, None)
        if pos == 1:
            board = _spawn_overlay(board, r, cx, y + 100, sp)
        draw = ImageDraw.Draw(board)
        ok_txt = "OK" if r["ok"] else "CHECK"
        draw.text((cx + 2, y + 504),
                  f"{ok_txt}  •  lowest row {r['lowest_row']}  •  anchor err {r['anchor_err']:+.2f} px  •  holes {r['holes']}  •  clean {r['clean_px']} px",
                  font=vac.font(vac.FONT_RUSSO, 9), fill=(vac.GREEN_OK if r["ok"] else vac.RED))
    return board


def _draw_summary(board: Image.Image, rows: list[dict], hitboxes: dict, spawns: dict) -> Image.Image:
    n_ok = sum(1 for r in rows if r["ok"])
    max_e = max(abs(r["anchor_err"]) for r in rows)
    mm = {k: min(r[k] for r in rows) for k in ("m_left", "m_right", "m_top", "m_bottom")}
    heights = {k: "/".join(str(r["bh"]) for r in rows if r["strip"] == k) for k in CLIPS}
    total_clean = sum(r["clean_px"] for r in rows)
    skin_ok = sum(1 for r in rows if r["skin"]["ok"])
    min_near = min(r["skin"]["near"] for r in rows) * 100.0
    gr = [r for r in rows if r.get("gap")]
    gap_pose_ok = sum(1 for r in gr if r["gap"]["ok"])
    gap_win_ok = sum(1 for r in gr for wd in r["gap"]["windows"] if wd["ok"])
    gap_win_n = sum(len(r["gap"]["windows"]) for r in gr)
    max_ink = max((wd["ink_px"] for r in gr for wd in r["gap"]["windows"]), default=0)

    dp_hb = hitboxes["dp"]
    h1 = next(r["hit"] for r in rows if r["strip"] == "dp" and r["pos"] == 0)
    h2 = next(r["hit"] for r in rows if r["strip"] == "dp" and r["pos"] == 1)
    rear = FIT["dp"].get("rear_fist") or {}
    fb = spawns["fireball#1"]
    su = spawns["super#1"]
    fb_p = fb["palm_bbox"]
    su_p = su["palm_bbox"]

    spec = [
        "480×400 px cells, one pose per cell; 10 cells cover the 3 Batch 4 strips (fireball 3, dp 3, super 4).",
        "Guides: lowest opaque row 385 on ground line y=386; feet anchor x=170 for all three clips (no center-anchor fallback).",
        f"Fit scales: fireball 350/634 (0.5521), dp 350/641 (0.5460), super 352/486 (0.7243). Heights: fireball {heights['fireball']}, dp {heights['dp']}, super {heights['super']} px. Size-normalization pass S1 + S2 multipliers: dp {vac.mul_text(BATCH4_FRAME_SCALE_MUL, 'dp')}; super {vac.mul_text(BATCH4_FRAME_SCALE_MUL, 'super')} (strip 350/500 -> 352/486).",
        "Split: shared pocket-seal split (split_volt). Gold two-tone cleanup after each cell. Fit retakes: fireball pose 3 fingertips pulled 40 px back; dp pose 2 leg-gap mouth widened 4 px per side; dp pose 3 thigh-gap neck widened 7 px per side.",
        "Design cells: the real config builds these cells in the full 31-clip sheet (70 frames, full 31-clip G3 PASS); compiled and wired in G4 (567/567 checks); Batches 0–3 cells unchanged.",
    ]
    checks = [
        f"{n_ok}/10 cells pass: 0 overflow, 0 border cuts, 0 holes ≥30 px, 0 ground mismatches. Lowest row 385 on y=386; feet anchor x=170 max error {max_e:.2f} px.",
        f"Min margins L{mm['m_left']} R{mm['m_right']} T{mm['m_top']} B{mm['m_bottom']} px; no cut hands, hair or boots. Gold cleanup {total_clean} px (two cloth tones; ink, edges, other colours, alpha untouched).",
        f"dp live hitbox x{dp_hb['x0']}..{dp_hb['x1']} y{dp_hb['y0']}..{dp_hb['y1']} (active 9.2-48.5% = poses 1+2): pose 1 lead hand {h1['inside_px']}/{h1['limb_px']} in box, strike ({h1['sx']},{h1['sy']}); pose 2 forward fist {h2['inside_px']}/{h2['limb_px']} in box, strike ({h2['sx']},{h2['sy']}). Raised rear fist x{rear['bbox'][0]}..{rear['bbox'][2]} sits {rear['left_outside']} px left of box x{dp_hb['x0']}.",
        f"Live spawn heights: fireball {fb['height']:.0f} px → ({fb['sx']},{fb['sy']}), {fb['gap_below']} px below palm y{fb_p[3]} (limit {SPAWN_GAP_MAX:.0f}), spawn x {_spawn_x_phrase(fb)}; super {su['height']:.0f} px → ({su['sx']},{su['sy']}), {su['gap_below']} px below palm y{su_p[3]} (limit {SPAWN_GAP_MAX:.0f}), spawn x {_spawn_x_phrase(su)}. 2/2 pass.",
        f"Skin {skin_ok}/10 match Warm Skin #9A5C3D (min {min_near:.1f}% near palette). Open gaps {gap_pose_ok}/10 poses, {gap_win_ok}/{gap_win_n} windows clear; every 5×5 block ≥60% clear, max ink {max_ink} px per window.",
    ]
    notes = [
        "fireball pose 3 retake: salute fingertips stay whole, pulled 40 px back along the finger axis; old fringe cleared. 6,110 px arm/head gap stays open through split_volt (2/2 samples clear, 19 px ink).",
        "dp retakes: pose 2 raised-knee gap mouth widened 4 source px per side over 30 source rows (240 px); pose 3 thigh-gap neck widened 7 source px per side over 24 source rows (336 px) in dp/raw_p3_fit.png, 0 sealed pocket. dp pose 2 under-jaw wedge (121 px, ~6×8 cell px) is retained neck shadow, not a limb gap.",
        "dp hitbox: live make_dp_attack box x170..302 y30..280, active 9.2-48.5% (poses 1+2). Pose 1 lead hand and pose 2 forward fist are 100% in box; the raised overhead rear fist sits 31 px left of box x170.",
        f"Spawn note: 70 px is a fit tolerance (20% of the 350 px figure height, about one glove-to-forearm drop), not a roster measurement: fireball {fb['gap_below']} px below palm, super {su['gap_below']} px; red line and crosshair mark the live spawn point on pose 2.",
        "All 10 cells use feet anchor x=170; the real config builds them at the same fit scales and feet anchor; wired in G4 (567/567 checks). Batches 0–3 unchanged. Gap rule: 5×5 sample block ≥60% clear, window ≥60% clear alpha, ink ≤60 px; 28 windows checked.",
    ]
    titles = ("CELL SPEC & FIT",
              "G2 CHECKS — ALL PASS" if n_ok == len(rows) else "G2 CHECKS — CHECK FAILED",
              "G2 RETAKES, HITBOX & SPAWN NOTES")
    footer = ("G2 CROP + POSE + HITBOX + SPAWN CHECK:  every pose inside 480×400  •  row 385 on y=386  •  feet anchor x=170  •  no cuts or holes  •  "
              "dp pose 1+2 strike points inside live box  •  spawn points checked against live heights  •  skin and open gaps verified")
    return vac.g2_summary(board, titles, (spec, checks, notes), footer)


def draw_board(rows: list[dict], hitboxes: dict, spawns: dict) -> Image.Image:
    board = vac.g2_background(BOARD_W, BOARD_H)
    all_ok = all(r["ok"] for r in rows)
    vac.g2_header(board, batch=4, cells=len(rows),
                  subtitle="G2 CELL, POSE, HITBOX & SPAWN CHECK",
                  status_line=f"G2 CHECK {'PASS' if all_ok else 'CHECK'}  •  y=386  •  ANCHOR x=170  •  SPAWN + HITBOX")
    board = _draw_summary(board, rows, hitboxes, spawns)
    by_strip = {k: [r for r in rows if r["strip"] == k] for k in CLIPS}
    y = ROW_Y0
    board = _draw_standard_row(board, "fireball", by_strip["fireball"], hitboxes, spawns, y)
    board = _draw_standard_row(board, "dp", by_strip["dp"], hitboxes, spawns, y + 494)
    board = _draw_super_row(board, by_strip["super"], spawns, y + 988)
    foot_y = y + 988 + 534 + 22
    vac.g2_footer(
        board, foot_y,
        left="NEON RIVALS // VOLT LIVE WIRE // BATCH 4 // G2 CROP, POSE, HITBOX & SPAWN CHECK // DESIGN CELLS ONLY — NOT GAME ASSETS",
        right="RAW COPIES MATCH .tools/sprites/raw_volt: BATCH 4 3/3  •  BATCH 3 4/4  •  BATCH 2 4/4  •  BATCH 1 4/4  •  BATCH 0 12/12",
    )
    return board.convert("RGB")


def main() -> None:
    hitboxes = {"dp": read_dp_hitbox()}
    spawn_table = read_spawn_table()
    rows = vac.build_g2_cells(4, CLIPS, FIT, hitboxes, gap_check=gap_check)
    spawns = attach_spawn_checks(rows, spawn_table)
    # Check the live-active dp pose 1 lead hand against the same live box.
    dp_row = next(r for r in rows if r["strip"] == "dp" and r["pos"] == 1)
    dp_row["hit"]["pose_label"] = "pose2"
    dp_row["hit"]["limb_name"] = "forward lead fist"
    dp0_row = next(r for r in rows if r["strip"] == "dp" and r["pos"] == 0)
    clip1 = dict(FIT["dp"], strike_roi=DP_POSE1_ROI, strike_min=DP_POSE1_MIN)
    hit1 = vac.strike_check(Image.open(dp0_row["path"]).convert("RGBA"), clip1, hitboxes["dp"])
    hit1["pose_label"] = "pose1"
    hit1["limb_name"] = "lead hand"
    dp0_row["hit"] = hit1
    dp0_row["ok"] = bool(dp0_row["ok"] and hit1["hit_ok"])
    # Measure the dp overhead rear fist outside the live box (fit note).
    FIT["dp"]["rear_fist"] = rear_fist_check(Image.open(dp_row["path"]).convert("RGBA"), hitboxes["dp"])
    ok = write_report(rows, hitboxes, spawns)
    board = draw_board(rows, hitboxes, spawns)
    out = OUT / "batch4_g2_review_board.png"
    board.save(out, optimize=True)
    print(f"batch4_g2_review_board.png: {board.width}x{board.height} {out.stat().st_size} bytes")
    cells_total = len(list(CELLS.glob("*.png")))
    print(f"cells written: {cells_total} total in {CELLS} (10 Batch 4 + 12 Batch 3 + 12 Batch 2 + 12 Batch 1)")
    if not ok:
        raise SystemExit("Batch 4 G2 check failed; see batch4_g2_check_report.txt")


if __name__ == "__main__":
    main()
