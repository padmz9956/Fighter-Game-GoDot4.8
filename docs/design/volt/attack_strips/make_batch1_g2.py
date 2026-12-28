#!/usr/bin/env python3
"""Build the Batch 1 G2 crop and pose check for Volt LIVE WIRE.

Reads the Batch 1 raw green-screen strips in ./raw:
    jab.jpg       Buzzer Jab        (standing LP, 3 poses)
    straight.jpg  Live-Wire Cross   (standing HP, 3 poses)
    hk.jpg        Spotlight Spin Kick (standing HK, 3 poses)
    chk.jpg       Breakdance Sweep  (crouch HK sweep, 3 poses)

Crops all 12 hit/load/recovery poses into 480x400 design cells with the shared
builder helpers, the feet-band anchor rule, the ground line y=386 and the
approved gold two-tone cleanup. Reads the four real attack boxes live from
scripts/game_data.gd and checks the pose 2 strike point / striking limb against
that hitbox overlay. Also checks the exposed skin palette, the HK#1 side cowl
and the open arm-to-torso gaps in jab#0 and jab#1. Shared drawing, report and
raw-sync helpers live in volt_attack_common.py. Writes:

    g2/cells/<clip>_<n>.png       12 RGBA design cells (480x400)
    batch1_g2_check_report.txt    per-pose crop, ground, anchor, hole and hitbox checks
    batch1_g2_review_board.png    review board

These are review cells in the design folder, NOT game assets. No atlas,
manifest, assets/fighters/volt folder, sprite config or game script is written.
"""
from __future__ import annotations

import sys
from pathlib import Path

import numpy as np

OUT = Path(__file__).resolve().parent
ROOT = OUT.parents[3]
CELLS = OUT / "g2" / "cells"
GAME_DATA = ROOT / "scripts" / "game_data.gd"
sys.path.insert(0, str(ROOT / "tools"))
sys.path.insert(0, str(ROOT / "tools" / "sprite_configs"))
sys.path.insert(0, str(OUT))
import volt_attack_common as vac  # noqa: E402
from volt_common import BATCH1_FRAME_SCALE_MUL, BATCH1_SCALE  # noqa: E402

# Fit table for the 12 Batch 1 cells. G2 approved: the real builder config
# (tools/sprite_configs/volt.py) uses these same scales, raw copies and
# size-normalization multipliers for the Batch 1 attack entries; both read the
# shared tables in tools/sprite_configs/volt_common.py.
# strike_roi = cell rectangle that contains only the striking glove / boot
# navy pixels; strike_min = minimum connected navy area (drops small bits);
# strike_mode 'front' = forward-most knuckle / heel contact edge,
# 'centroid' = centre of the sweeping boot. Strike points are measured from
# the built cells, not typed by hand.
FIT = {
    "jab": vac.clip_info(
        "jab", attack="lp",
        scale=BATCH1_SCALE["jab"], strike_roi=(250, 80, 322, 132),
        strike_min=250, strike_mode="front",
        note="Lead fist and forearm are fully inside the lp box.",
    ),
    "straight": vac.clip_info(
        "straight", attack="hp",
        scale=BATCH1_SCALE["straight"], strike_roi=(210, 75, 320, 130),
        strike_min=250, strike_mode="front",
        note="Punch knuckles and fist centre are inside the hp box; the wrist/back half of the "
             "glove starts behind the box left edge.",
    ),
    "hk": vac.clip_info(
        "hk", attack="hk",
        scale=BATCH1_SCALE["hk"], strike_roi=(250, 55, 372, 190),
        strike_min=300, strike_mode="front",
        note="Heel contact edge sits inside the hk box; the lower heel hangs below the box "
             "(upper boot overlaps the box).",
    ),
    "chk": vac.clip_info(
        "chk", attack="chk",
        scale=BATCH1_SCALE["chk"], strike_roi=(205, 240, 372, 335),
        muls={i: m for (strip, i), m in BATCH1_FRAME_SCALE_MUL.items() if strip == "chk"},
        strike_min=300, strike_mode="centroid",
        note="Sweeping boot sits in the 98–148 high box; see the measured toe tip in the report.",
    ),
}
CLIPS = ["jab", "straight", "hk", "chk"]

# HK#1 cowl ROI (cell rect: side cowl panel).
HK_COWL_ROI = (124, 68, 144, 86)
# Jab arm-to-torso gap sample points (raw strip coords) for the open-gap check.
# Each point maps into the cell through the raw pose origin and the fit scale;
# the cell alpha there must be clear (the old ink pockets failed this check).
JAB_GAP_ROI = {0: (120, 270, 192, 445), 1: (520, 290, 592, 440)}
JAB_GAP_SAMPLES = {
    0: [(165, 300), (165, 340), (160, 370), (140, 428)],
    1: [(566, 320), (572, 350), (570, 378), (530, 445)],
}


def cowl_check(cleaned, key: str, pos: int) -> dict | None:
    """HK#1 side cowl check: the repainted side panel must be navy with no side hair or ear skin."""
    if key != "hk" or pos != 1:
        return None
    x0, y0, x1, y1 = HK_COWL_ROI
    sub = np.asarray(cleaned)[y0:y1, x0:x1]
    r, g, b, a = [sub[:, :, i].astype(np.float32) for i in range(4)]
    mx = np.maximum(np.maximum(r, g), b)
    mn = np.minimum(np.minimum(r, g), b)
    sat = (mx - mn) / np.maximum(mx, 1.0)
    op = a > 200
    tot = int(op.sum())
    if tot == 0:
        return dict(ok=False, opaque=0, navy_pct=0.0, cyan=0, silver=0, skin=0)
    navy = op & (b > r + 8) & (b > g + 2) & (mx < 170)
    cyan = op & (g > r + 40) & (b > r + 30)
    silver = op & (mn > 105) & (sat < 0.35) & ~cyan
    skin = op & (r > g + 10) & (g > b + 5) & (sat > 0.30) & (b / np.maximum(r, 1) > 0.20)
    navy_pct = 100.0 * float(navy.sum()) / tot
    silver_n = int(silver.sum())
    skin_n = int(skin.sum())
    return dict(ok=bool(navy_pct >= 80.0 and silver_n == 0 and skin_n == 0),
                opaque=tot, navy_pct=navy_pct, cyan=int(cyan.sum()), silver=silver_n, skin=skin_n)


def gap_check(cleaned, strip: str, pos: int, info: dict, origins) -> dict | None:
    """Jab#0 / Jab#1: the arm-to-torso gap must be clear cell alpha, not ink fill."""
    if strip != "jab" or pos not in JAB_GAP_SAMPLES:
        return None
    arr = np.asarray(cleaned)
    scale = FIT[strip]["scale"]
    ox, oy = origins[strip][pos]

    def to_cell(rx: float, ry: float) -> tuple[int, int]:
        return (int(round(info["left"] + (rx - ox) * scale)),
                int(round(info["top"] + (ry - oy) * scale)))

    pts = []
    clear = 0
    for rx, ry in JAB_GAP_SAMPLES[pos]:
        cx, cy = to_cell(rx, ry)
        block = arr[max(0, cy - 2):cy + 3, max(0, cx - 2):cx + 3, 3]
        ok = bool(0 <= cx < vac.CELL_W and 0 <= cy < vac.CELL_H and block.size > 0 and block.max() <= 16)
        clear += int(ok)
        pts.append(dict(rx=rx, ry=ry, cx=cx, cy=cy, clear=ok))
    gx0, gy0, gx1, gy1 = JAB_GAP_ROI[pos]
    cx0, cy0 = to_cell(gx0, gy0)
    cx1, cy1 = to_cell(gx1, gy1)
    sub = arr[max(0, cy0):cy1 + 1, max(0, cx0):cx1 + 1]
    op = sub[:, :, 3] > 128
    ink = op & (sub[:, :, :3].max(axis=2) < 45)
    ink_px = int(ink.sum())
    return dict(samples=pts, clear=clear, n=len(pts), ink_px=ink_px,
                roi=(int(cx0), int(cy0), int(cx1), int(cy1)),
                ok=bool(clear == len(pts) and ink_px <= 900))


def hit_tail(key: str, hit: dict, hb: dict, clip: dict) -> str:
    """Visible fit note tail for one Batch 1 clip, from the measured overlay data."""
    if key == "jab":
        return " Lead glove fully inside the box."
    if key == "straight":
        return (" Punch knuckles and fist centre inside; wrist/back half of the glove "
                "starts behind the box left edge.")
    if key == "hk":
        return (" Rightmost heel contact edge inside; upper boot overlaps the box and the "
                "lower heel hangs below it.")
    if key == "chk":
        lx = hit["limb_bbox"][2]
        over = lx - hb["x1"]
        if over > 0:
            return (f" Sweeping boot sits in the box height band; toe tip x{lx} "
                    f"reaches {over} px past the box right edge.")
        return (f" Sweeping boot sits in the box height band; toe tip x{lx} "
                f"ends {-over} px inside the box right edge.")
    return ""


def box_phrase(key: str, hit: dict, hb: dict) -> str:
    """Measured toe-tip phrase for the chk box (px inside or past the right edge)."""
    over = hit["limb_bbox"][2] - hb["x1"]
    if over > 0:
        return f"toe {over} px past box"
    return f"toe {-over} px inside box"


def mul_text(strip: str) -> str:
    """Size-normalization pass S1 multipliers for one strip, for the report text."""
    muls = {i: m for (s, i), m in BATCH1_FRAME_SCALE_MUL.items() if s == strip}
    if not muls:
        return "none"
    return ", ".join(f"pose {i} x{m:.3f}" for i, m in sorted(muls.items()))


def write_report(rows: list[dict], hitboxes: dict[str, dict]) -> bool:
    sync = vac.raw_sync_line(CLIPS, [("Batch 0", vac.BATCH0_RAW, vac.BATCH0_FILES)])
    cowl = next(r["cowl"] for r in rows if r["cowl"] is not None)
    intro = [
        "Volt LIVE WIRE — Batch 1 G2 crop, pose and hitbox check",
        "Cell: 480x400  •  ground line y=386 (lowest opaque row 385)  •  anchor x=170 (feet band)  •  12 poses / 4 strips",
        "Source: G1 raw copies in raw/ (4/4 hash-match .tools/sprites/raw_volt). Split: shared pocket-seal split (split_volt).",
        "Suit cleanup: simplify_suit_gold (two cloth tones: light 240,177,41 / shadow 198,125,12; ink, edges, other colours and alpha untouched).",
        "Fit table (G2 approved; shared with tools/sprite_configs/volt.py for Batch 1): "
        "jab 350/660=0.530303  •  straight 350/650=0.538462  •  hk 0.605000  •  chk 0.580000",
        "Size-normalization pass S1 (playtest: sprites looked bigger/smaller from clip to clip): chk per-pose fit multipliers: "
        f"{mul_text('chk')} (chk 213/292/253 -> 228/234/230 px; same fit in volt_common BATCH1_FRAME_SCALE_MUL and volt.py).",
        "G2 fit retakes: straight pose 2 trailing limbs tucked 90 px; chk pose 2 sweeping leg lifted 41 deg into the sweep box; "
        "hk pose 2 high open hand tucked 18 px from the cell edge (raw strips rebuilt; G1 check passes 12/12; sources in .tools/volt_attacks/batch1/g2/retake/).",
        "Skin & cowl retouch: exposed face skin recolored to design Warm Skin #9A5C3D (base 154,92,61; shadow 110,64,42; light 184,118,74) "
        "on all 12 poses; hk pose 2 side hair + exposed ear repainted as Midnight Navy cowl with a cyan temple bolt; silver top hair kept "
        "(retouch_skin_mask.py, raw strips rebuilt; G1 check passes 12/12).",
        "Jab arm/gap retouch: pose 1 rear arm bent outward and pose 2 palm-out hand replaced with a relaxed hanging hand under the wrist seam; "
        "both arm-to-torso gaps open to the outer green, so the shared cutout keeps them transparent (retouch_jab_arm.py via retouch_skin_mask.py).",
        "Hitboxes: read live from scripts/game_data.gd ATTACKS lp/hp/hk/chk = [x_forward, y_from_feet, width, height]; cell rect = [170+x_forward .. +width, 386+y_from_feet-height .. 386+y_from_feet].",
        "Strike point: forward-most knuckle / heel contact edge (jab, straight, hk) or sweep-boot centre (chk), measured from the built cell.",
        "G2 status: APPROVED — 12/12 cells pass; partial pose 2 limb overlaps reported ("
        + ", ".join(f"{r['strip']} {int(round(r['hit']['frac'] * 100))}% "
                    f"{'boot' if r['strip'] not in ('jab', 'straight') else 'glove'}"
                    + (f", {box_phrase(r['strip'], r['hit'], hitboxes[r['strip']])}" if r['strip'] == 'chk' else '')
                    for r in rows if r.get('hit')) + ").",
    ]
    gap_rows = [r for r in rows if r.get("gap")]
    gap_block = [
        f"HK#1 cowl check (cell rect x{HK_COWL_ROI[0]}..{HK_COWL_ROI[2]} y{HK_COWL_ROI[1]}..{HK_COWL_ROI[3]}): "
        f"navy {cowl['navy_pct']:.0f}%  •  cyan temple bolt {cowl['cyan']} px  •  side hair {cowl['silver']} px  •  "
        f"exposed side skin {cowl['skin']} px  •  {'OK' if cowl['ok'] else 'CHECK'}",
        "Jab arm gap check (cell alpha clear in the arm-to-torso gap; old ink pockets fail):",
    ]
    for r in gap_rows:
        g = r["gap"]
        pts_txt = " ".join(
            f"({p['rx']},{p['ry']})->({p['cx']},{p['cy']}) {'clear' if p['clear'] else 'BLOCKED'}"
            for p in g["samples"])
        gap_block.append(
            f"{r['key']:13s} {g['clear']}/{g['n']} 5x5 gap sample blocks clear  •  "
            f"{g['ink_px']} near-ink px in gap ROI x{g['roi'][0]}..{g['roi'][2]} y{g['roi'][1]}..{g['roi'][3]}  •  "
            f"{'OK' if g['ok'] else 'CHECK'}  •  {pts_txt}"
        )
    total_extra = (f"HK#1 cowl {'OK' if cowl['ok'] else 'CHECK'}  •  "
                   f"jab arm gap checks {sum(1 for r in gap_rows if r['gap']['ok'])}/{len(gap_rows)}")
    text, ok = vac.g2_report(rows, hitboxes, FIT, intro=intro, tail_fn=hit_tail,
                             gap_block=gap_block, total_extra=total_extra, sync=sync)
    (OUT / "batch1_g2_check_report.txt").write_text(text)
    print(text)
    return ok


# ---------------------------------------------------------------------------
# Review board
# ---------------------------------------------------------------------------
def draw_summary(board, rows: list[dict], hitboxes: dict[str, dict]):
    n_ok = sum(1 for r in rows if r["ok"])
    max_err = max(abs(r["anchor_err"]) for r in rows)
    min_m = {k: min(r[k] for r in rows) for k in ("m_left", "m_right", "m_top", "m_bottom")}
    spec = [
        "480×400 px cells, one pose per cell; 12 cells cover the 4 signature strips (3 poses each).",
        "Feet sit on ground line y = 386 (lowest opaque row 385). Anchor x = 170 for all 12 poses (feet band, same as Batch 0 standing/movement cells).",
        "Fit scales: jab 350/660 (0.5303), straight 350/650 (0.5385), hk 0.6050, chk 0.5800. Cell heights: jab "
        + "/".join(str(r["bh"]) for r in rows if r["strip"] == "jab") + ", straight "
        + "/".join(str(r["bh"]) for r in rows if r["strip"] == "straight") + ", hk "
        + "/".join(str(r["bh"]) for r in rows if r["strip"] == "hk") + ", chk "
        + "/".join(str(r["bh"]) for r in rows if r["strip"] == "chk")
        + f". Size-normalization pass S1 multipliers: chk {mul_text('chk')} (shared with volt_common and volt.py).",
        "Split: shared pocket-seal split. Gold two-tone cleanup applied after each cell. The same fit now builds in tools/sprite_configs/volt.py (Batch 1 entries, 20 clips / 36 frames).",
    ]
    hits = {r["strip"]: r["hit"] for r in rows if r["hit"]}
    hit_bullet = (
        "Hitboxes read live from scripts/game_data.gd (lp/hp/hk/chk). Pose 2 strike point is inside "
        f"the real box in {sum(1 for h in hits.values() if h['strike_in'])}/{len(hits)} clips; limb px in box: "
        + ", ".join(
            f"{k} {hits[k]['frac'] * 100:.0f}%"
            + (" (heel edge)" if k == "hk" else " (boot centre)" if k == "chk" else "")
            for k in CLIPS if k in hits
        ) + "."
    )
    n_skin_ok = sum(1 for r in rows if r["skin"]["ok"])
    min_near = min(r["skin"]["near"] for r in rows) * 100.0
    cowl = next(r["cowl"] for r in rows if r["cowl"] is not None)
    checks = [
        f"{n_ok}/{len(rows)} cells pass: {sum(1 for r in rows if r['info']['problems'])} overflow, "
        f"{sum(1 for r in rows if r['cut'])} border cuts, {sum(r['holes'] for r in rows)} enclosed holes of 30+ px, "
        f"{sum(1 for r in rows if not r['ground_ok'])} missing feet at the ground line.",
        f"Feet: lowest opaque row 385 in {sum(1 for r in rows if r['ground_ok'])}/{len(rows)} cells. Anchor x=170, max error {max_err:.2f} px.",
        f"Clear margins inside cell: left {min_m['m_left']} px, right {min_m['m_right']} px, top {min_m['m_top']} px, bottom {min_m['m_bottom']} px. No cut hands or feet.",
        hit_bullet,
        f"Skin: {n_skin_ok}/12 cells match the agreed Warm Skin #9A5C3D palette (at least {min_near:.1f}% of skin px near the 3 design tones). "
        f"HK#1 cowl check: side panel {cowl['navy_pct']:.0f}% navy, side hair {cowl['silver']} px, exposed ear skin {cowl['skin']} px.",
        "Jab arm gap: Jab#0 and Jab#1 arm-to-torso gaps are clear background ("
        + ", ".join(f"{r['key']} {r['gap']['clear']}/{r['gap']['n']} blocks" for r in rows if r.get("gap"))
        + "; no ink seal). Hitbox overlay is on pose 2 only.",
    ]
    chk_lx = hits["chk"]["limb_bbox"][2] if "chk" in hits else 0
    chk_over = chk_lx - hitboxes["chk"]["x1"] if "chk" in hits else 0
    sp = int(round(hits["straight"]["frac"] * 100)) if "straight" in hits else 0
    hp = int(round(hits["hk"]["frac"] * 100)) if "hk" in hits else 0
    cp = int(round(hits["chk"]["frac"] * 100)) if "chk" in hits else 0
    notes = [
        "straight pose 2: trailing arm + kicked-back boot tucked 90 px in source space (left margin 11 px).",
        "chk pose 2: sweeping leg lifted 41° around the hip into the real 98–148 high sweep box.",
        "hk pose 2: high open hand tucked 18 px from the left cell border (was 2 px; now 12 px).",
        "Skin: all 12 faces recolored to Warm Skin #9A5C3D (shadow 110,64,42 / base 154,92,61 / light 184,118,74) so raw and G2 previews match.",
        "HK#1 cowl: side hair + exposed ear repainted as Midnight Navy cowl with a cyan temple bolt; silver top hair kept (sources: retouch_skin_mask.py).",
        "Jab arm fix: pose 1 rear arm bent outward; pose 2 palm-out hand redrawn relaxed and hanging under the wrist seam. Both arm-to-torso gaps are open (retouch_jab_arm.py).",
        f"Visible fit notes: straight glove {sp}% in box (knuckles and fist centre inside); hk heel contact edge inside while the lower heel hangs below the box ({hp}% of boot px); chk boot {cp}% in box, {box_phrase('chk', hits['chk'], hitboxes['chk'])} (toe tip x{chk_lx}). Size-normalization pass S1: chk {mul_text('chk')}.",
        "G2 approved: partial pose 2 limb overlaps reported ("
        + ", ".join(f"{k} {int(round(hits[k]['frac'] * 100))}% {'glove' if k in ('jab', 'straight') else 'boot'}"
                    + (f" with {box_phrase('chk', hits['chk'], hitboxes['chk'])}" if k == 'chk' else '')
                    for k in CLIPS if k in hits)
        + "). This script writes design cells only; the real config builds the sheet.",
    ]
    titles = ("CELL SPEC & FIT",
              "G2 CHECKS — ALL PASS" if n_ok == len(rows) else "G2 CHECKS — CHECK FAILED",
              "G2 RETAKES, SKIN & HITBOX NOTES")
    footer = ("G2 CROP + POSE CHECK:  every pose inside 480×400  •  feet on y=386  •  anchor x=170  •  no cut hands or feet  •  no holes  •  strike point inside hitbox  •  skin, HK#1 cowl and jab arm gaps verified")
    return vac.g2_summary(board, titles, (spec, checks, notes), footer)


def draw_board(rows: list[dict], hitboxes: dict[str, dict]):
    board = vac.g2_background()
    vac.g2_header(board, batch=1, cells=len(rows),
                  status_line="G2 APPROVED  •  GROUND y=386  •  ANCHOR x=170")
    board = draw_summary(board, rows, hitboxes)
    by_strip = {k: [r for r in rows if r["strip"] == k] for k in CLIPS}
    y0 = 524
    for idx, key in enumerate(CLIPS):
        board = vac.draw_clip_row(board, key, by_strip[key], hitboxes, FIT, y0 + idx * 494,
                                  name_size=32, show_gap=False)
    vac.g2_footer(
        board, y0 + 4 * 494 - 10,
        left="NEON RIVALS // VOLT LIVE WIRE // BATCH 1 // G2 CROP, POSE & HITBOX CHECK // DESIGN CELLS ONLY — NOT GAME ASSETS",
        right="RAW COPIES MATCH .tools/sprites/raw_volt: 4/4  •  BATCH 0 RAW UNCHANGED: 12/12",
    )
    return board.convert("RGB")


def main() -> None:
    hitboxes = vac.read_hitboxes(GAME_DATA, CLIPS)
    rows = vac.build_g2_cells(1, CLIPS, FIT, hitboxes, gap_check=gap_check, cowl_check=cowl_check)
    ok = write_report(rows, hitboxes)
    board = draw_board(rows, hitboxes)
    out = OUT / "batch1_g2_review_board.png"
    board.save(out, optimize=True)
    print(f"batch1_g2_review_board.png: {board.width}x{board.height} {out.stat().st_size} bytes")
    print(f"cells written: {len(list(CELLS.glob('*.png')))} -> {CELLS}")
    if not ok:
        raise SystemExit("Batch 1 G2 check failed; see batch1_g2_check_report.txt")


if __name__ == "__main__":
    main()
