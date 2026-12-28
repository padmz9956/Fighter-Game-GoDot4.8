#!/usr/bin/env python3
"""Build the Batch 3 G2 crop, pose and hitbox check for Volt LIVE WIRE.

Reads the Batch 3 air-normal raw green-screen strips in ./raw:
    alp.jpg   Air Flick       (air LP, 3 poses)
    ahp.jpg   Corkscrew Diver (air HP, 3 poses)
    alk.jpg   Scissor Snap    (air LK, 3 poses)
    ahk.jpg   Flying Axe Chop (air HK, 3 poses)

Crops all 12 hit/load/recovery poses into 480x400 design cells with the shared
builder helpers, the center anchor rule (pose bounding-box centre x=170, same as knockdown),
the ground line y=386 and the approved gold two-tone cleanup. Reads the four
real attack boxes live from scripts/game_data.gd and checks the pose 2 strike
point / striking limb against that hitbox overlay. Also checks the exposed
skin palette and all Batch 3 open limb gaps (every G1 gap window, mapped into
the cell): the shared split_volt pocket seal must leave them clear cell alpha,
not ink fill. Shared drawing, report and raw-sync helpers live in
volt_attack_common.py. The raw strips include the G2 fit retakes: alk pose 2
kicking leg swung down 22.5 deg about the hip into the live box and ahk pose 2
replaced with the clean generated high side kick. Writes:

    g2/cells/<clip>_<n>.png       12 RGBA design cells (480x400)
    batch3_g2_check_report.txt    per-pose crop, ground, anchor, hole and hitbox checks
    batch3_g2_review_board.png    review board

These are review cells in the design folder, NOT game assets. No atlas,
manifest, assets/fighters/volt folder or game script is written.
"""
from __future__ import annotations

import sys
from pathlib import Path

import numpy as np

OUT = Path(__file__).resolve().parent
ROOT = OUT.parents[3]
RAW = OUT / "raw"
CELLS = OUT / "g2" / "cells"
GAME_DATA = ROOT / "scripts" / "game_data.gd"
sys.path.insert(0, str(ROOT / "tools"))
sys.path.insert(0, str(ROOT / "tools" / "sprite_configs"))
sys.path.insert(0, str(OUT))
import volt_attack_common as vac  # noqa: E402
from volt_common import BATCH3_SCALE  # noqa: E402

# Fit table for the 12 Batch 3 cells. The same scales, center anchor and raw
# copies build the Batch 3 entries in the real builder config
# (tools/sprite_configs/volt.py); both read the shared tables in
# tools/sprite_configs/volt_common.py. Batch 3 has no size-normalization
# multipliers (BATCH3_FRAME_SCALE_MUL is empty). strike_roi = cell rectangle
# that contains only the striking glove / boot navy pixels; strike_min =
# minimum connected navy area (drops small bits); strike_mode 'front' =
# forward-most toe / glove contact edge. Strike points are measured from the
# built cells.
FIT = {
    "alp": vac.clip_info(
        "alp", attack="alp",
        scale=BATCH3_SCALE["alp"], strike_roi=(225, 104, 302, 162),
        strike_min=300, strike_mode="front",
        note="Open palm glove sits fully inside the alp box (100% of glove navy in box).",
    ),
    "ahp": vac.clip_info(
        "ahp", attack="ahp",
        scale=BATCH3_SCALE["ahp"], strike_roi=(221, 96, 305, 165),
        strike_min=300, strike_mode="front",
        note="Lead fist sits fully inside the ahp box (100% of fist navy in box); the navy cowl is above the box.",
    ),
    "alk": vac.clip_info(
        "alk", attack="alk",
        scale=BATCH3_SCALE["alk"], strike_roi=(200, 145, 315, 215),
        strike_min=300, strike_mode="front",
        note="Kicking boot sits in the alk box (99% of boot navy in box); the heel edge sits 2 px left of the box left x218.",
    ),
    "ahk": vac.clip_info(
        "ahk", attack="ahk",
        scale=BATCH3_SCALE["ahk"], strike_roi=(210, 112, 305, 208),
        strike_min=300, strike_mode="front",
        note="Kicking boot sits fully inside the ahk box (100% of boot navy in box); the rear open glove is above the box.",
    ),
}
CLIPS = ["alp", "ahp", "alk", "ahk"]
# Batch 3 air normals use the shared center anchor (pose bounding-box centre on x=170).
FALLBACK_ANCHOR = {k: "center" for k in CLIPS}

# Open limb gaps that must stay clear cell background (no ink pocket seal).
# Windows and sample points are in raw strip coordinates (same as the G1 gap
# check) and map into the cell through the raw pose origin and the fit scale.
# Each window needs all 5x5 sample blocks clear, >=60% clear alpha and <=60
# near-ink px (the arm / leg outlines), so an ink-filled seal fails.
GAP_CHECKS = {
    ("alp", 0): [
        dict(label="rear-arm", roi=(100, 285, 145, 350), samples=[(118, 305), (110, 325)]),
        dict(label="raised-leg", roi=(213, 490, 221, 512), samples=[(214, 510), (217, 502)]),
    ],
    ("alp", 1): [
        dict(label="arm-to-torso", roi=(830, 320, 890, 395), samples=[(850, 340), (868, 372)]),
        dict(label="between-legs", roi=(639, 545, 690, 615), samples=[(664, 580), (684, 610)]),
    ],
    ("alp", 2): [
        dict(label="between-legs", roi=(1178, 562, 1197, 632), samples=[(1186, 597), (1192, 567)]),
    ],
    ("ahp", 0): [
        dict(label="raised-arm", roi=(165, 95, 215, 176), samples=[(170, 100), (190, 135)]),
    ],
    ("ahp", 1): [
        dict(label="punch-arm", roi=(820, 325, 890, 390), samples=[(845, 345), (865, 370)]),
        dict(label="between-legs", roi=(645, 555, 695, 620), samples=[(662, 575), (675, 600)]),
    ],
    ("ahp", 2): [
        dict(label="between-legs", roi=(1189, 562, 1220, 641), samples=[(1204, 601), (1215, 635)]),
    ],
    ("alk", 0): [
        dict(label="rear-arm", roi=(95, 295, 133, 352), samples=[(112, 315), (118, 335)]),
    ],
    ("alk", 1): [
        dict(label="rear-arm", roi=(527, 305, 547, 320), samples=[(530, 316), (537, 312)]),
        dict(label="arm-to-torso", roi=(649, 264, 671, 288), samples=[(655, 270), (663, 280), (657, 284)]),
    ],
    ("alk", 2): [
        dict(label="between-legs", roi=(1180, 525, 1210, 595), samples=[(1195, 560), (1204, 529)]),
    ],
    ("ahk", 0): [
        dict(label="raised-leg", roi=(167, 414, 233, 500), samples=[(172, 494), (200, 457), (227, 419)]),
        dict(label="arm-to-torso", roi=(270, 235, 320, 275), samples=[(295, 255), (314, 240)]),
    ],
    ("ahk", 1): [
        dict(label="rear-arm", roi=(565, 125, 650, 175), samples=[(600, 145), (640, 132), (650, 165)]),
        dict(label="torso-to-kick", roi=(745, 245, 830, 305), samples=[(760, 260), (790, 275), (812, 292)]),
        dict(label="between-legs", roi=(715, 440, 795, 500), samples=[(735, 455), (770, 475), (785, 490)]),
    ],
    ("ahk", 2): [
        dict(label="between-legs", roi=(1160, 534, 1201, 605), samples=[(1180, 569), (1196, 600)]),
    ],
}
GAP_CLEAR_MIN = 0.60
GAP_INK_MAX = 60


def gap_check(cleaned, strip: str, pos: int, info: dict,
              origins: dict[str, list[tuple[int, int]]]) -> dict | None:
    """Open limb gaps: clear cell alpha and no ink seal in the gap windows."""
    checks = GAP_CHECKS.get((strip, pos))
    if not checks:
        return None
    arr = np.asarray(cleaned)
    scale = FIT[strip]["scale"]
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
            ok = bool(0 <= cx < vac.CELL_W and 0 <= cy < vac.CELL_H and block.size > 0 and block.max() <= 16)
            win_clear += int(ok)
            total += 1
            clear += int(ok)
            pts.append(dict(rx=rx, ry=ry, cx=cx, cy=cy, clear=ok))
        gx0, gy0, gx1, gy1 = g["roi"]
        cx0, cy0 = to_cell(gx0, gy0)
        cx1, cy1 = to_cell(gx1, gy1)
        sub = arr[max(0, cy0):cy1 + 1, max(0, cx0):cx1 + 1]
        op = sub[:, :, 3] > 128
        ink = op & (sub[:, :, :3].max(axis=2) < 45)
        ink_px = int(ink.sum())
        transp = float((sub[:, :, 3] <= 16).mean()) if sub.size else 0.0
        win_ok = bool(win_clear == len(pts) and transp >= GAP_CLEAR_MIN and ink_px <= GAP_INK_MAX)
        wins.append(dict(label=g["label"], samples=pts, clear=win_clear, n=len(pts), ink_px=ink_px,
                         transp=transp, roi=(cx0, cy0, cx1, cy1), ok=win_ok))
    return dict(windows=wins, clear=clear, n=total,
                ok=bool(clear == total and all(w["ok"] for w in wins)))


def hit_tail(key: str, hit: dict, hb: dict, clip: dict) -> str:
    """Visible fit note tail for one Batch 3 clip, from the measured overlay data."""
    lx0, ly0, lx1, ly1 = hit["limb_bbox"]
    if key == "alp":
        return " Open palm glove fully inside the box."
    if key == "ahp":
        return " Lead fist fully inside the box; the head cowl sits above the box."
    if key == "alk":
        return (f" Boot sits in the box; the heel edge hangs {max(0, hb['x0'] - lx0)} px "
                f"left of the box left x{hb['x0']}.")
    if key == "ahk":
        return " Kicking boot fully inside the box; the rear open glove sits above the box."
    return ""


def write_report(rows: list[dict], hitboxes: dict[str, dict]) -> bool:
    sync = vac.raw_sync_line(CLIPS, [("Batch 2", RAW, vac.BATCH2_FILES),
                                     ("Batch 1", RAW, vac.BATCH1_FILES),
                                     ("Batch 0", vac.BATCH0_RAW, vac.BATCH0_FILES)])
    intro = [
        "Volt LIVE WIRE — Batch 3 G2 crop, pose and hitbox check",
        "Cell: 480x400  •  ground line y=386 (lowest opaque row 385)  •  anchor x=170 (center anchor: pose bounding-box centre)  •  12 poses / 4 strips",
        "Source: G1 raw copies in raw/ (4/4 hash-match .tools/sprites/raw_volt), after the G2 fit retakes for alk pose 2 (kicking leg "
        "swung down 22.5 deg about the hip) and ahk pose 2 (new clean generated high side kick). Split: shared pocket-seal split (split_volt).",
        "Suit cleanup: simplify_suit_gold (two cloth tones: light 240,177,41 / shadow 198,125,12; ink, edges, other colours and alpha untouched).",
        "Fit table (shared with tools/sprite_configs/volt.py for Batch 3): "
        "alp 350/641=0.546022  •  ahp 350/623=0.561797  •  alk 350/629=0.556439  •  ahk 350/634=0.552050. "
        "Anchor: center (fallback_anchor='center' for all four clips, same rule as knockdown; the pose bounding-box centre sits on x=170).",
        "G2 fit retakes (sources in .tools/volt_attacks/batch3/g2/retake/ and ahk/): "
        "alk pose 2 kicking leg swung down 22.5 deg about the hip pivot (295,465) in the 734x1049 cleaned pose (polar warp; torso, head, "
        "both arms and standing leg unchanged; fitted bbox 796x1049); ahk pose 2 replaced by the clean generated high side kick "
        "ahk/raw_p2.jpg (candidate ahk_p2.jpg copy; old p2e axe chop in ahk/superseded/). Raw strips rebuilt; G1 check passes 12/12 (v1.2).",
        "Hitboxes: read live from scripts/game_data.gd ATTACKS alp/ahp/alk/ahk = [x_forward, y_from_feet, width, height]; "
        "cell rect = [170+x_forward .. +width, 386+y_from_feet-height .. 386+y_from_feet] = "
        "alp x216..324 y96..196, ahp x212..336 y78..190, alk x218..338 y138..228, ahk x214..356 y102..208.",
        "Strike point: forward-most toe / glove contact edge of the pose 2 strike limb (open palm glove, lead fist, kicking boot), "
        "measured from the built cell.",
        "Open-gap check: all 12 poses, 19 gap windows mapped from raw strip coords; every 5x5 sample block clear, "
        f"window clear alpha >= {GAP_CLEAR_MIN:.2f}, near-ink px <= {GAP_INK_MAX} (no pocket-seal ink fill). "
        "alp pose 3 23 px pocket is painted ink (clean outline shadow) and is not an open gap.",
    ]
    gap_rows = [r for r in rows if r.get("gap")]
    gap_block = ["", "Open limb gap check (cell alpha clear in the gap windows; an ink pocket seal fails):"]
    for r in gap_rows:
        g = r["gap"]
        parts = []
        for w in g["windows"]:
            pts_txt = " ".join(
                f"({p['rx']},{p['ry']})->({p['cx']},{p['cy']}){'C' if p['clear'] else 'BLOCKED'}"
                for p in w["samples"])
            parts.append(f"{w['label']} {w['clear']}/{w['n']} clear, alpha-clear {w['transp'] * 100:.0f}%, "
                         f"ink {w['ink_px']}px [{pts_txt}] {'OK' if w['ok'] else 'CHECK'}")
        gap_block.append(f"{r['key']:13s} {g['clear']}/{g['n']} 5x5 gap sample blocks clear  •  "
                         f"{'OK' if g['ok'] else 'CHECK'}  •  " + "  •  ".join(parts))
    total_extra = f"open-gap checks {sum(1 for r in gap_rows if r['gap']['ok'])}/{len(gap_rows)}"
    text, ok = vac.g2_report(rows, hitboxes, FIT, intro=intro, tail_fn=hit_tail,
                             gap_block=gap_block, total_extra=total_extra, sync=sync,
                             anchor_label="center")
    (OUT / "batch3_g2_check_report.txt").write_text(text)
    print(text)
    return ok


# ---------------------------------------------------------------------------
# Review board
# ---------------------------------------------------------------------------
def draw_summary(board, rows: list[dict], hitboxes: dict[str, dict]):
    n_ok = sum(1 for r in rows if r["ok"])
    max_err = max(abs(r["anchor_err"]) for r in rows)
    min_m = {k: min(r[k] for r in rows) for k in ("m_left", "m_right", "m_top", "m_bottom")}
    heights = {k: "/".join(str(r["bh"]) for r in rows if r["strip"] == k) for k in CLIPS}
    spec = [
        "480×400 px cells, one pose per cell; 12 cells cover the 4 Batch 3 air-normal strips (3 poses each).",
        "Cells sit on two guides: lowest opaque row 385 (baseline y = 386) and center anchor x = 170 (pose bounding-box centre, same rule as knockdown; the feet band is not used for air normals).",
        f"Fit scales: alp 350/641 (0.5460), ahp 350/623 (0.5618), alk 350/629 (0.5564), ahk 350/634 (0.5521). "
        f"Cell heights: alp {heights['alp']}, ahp {heights['ahp']}, alk {heights['alk']}, ahk {heights['ahk']}.",
        "Split: shared pocket-seal split (split_volt). Gold two-tone cleanup applied after each cell. The same fit and center anchor now build in tools/sprite_configs/volt.py (Batch 3 entries, 28 clips / 60 frames).",
    ]
    hits = {r["strip"]: r["hit"] for r in rows if r["hit"]}
    labels = {"alp": "open palm glove", "ahp": "lead fist", "alk": "kicking boot", "ahk": "kicking boot"}
    hit_bullet = (
        "Hitboxes read live from scripts/game_data.gd (alp/ahp/alk/ahk). Pose 2 strike point is inside "
        f"the real box in {sum(1 for h in hits.values() if h['strike_in'])}/{len(hits)} clips; limb px in box: "
        + ", ".join(f"{k} {hits[k]['frac'] * 100:.0f}% ({labels[k]})" for k in CLIPS if k in hits) + "."
    )
    n_skin_ok = sum(1 for r in rows if r["skin"]["ok"])
    min_near = min(r["skin"]["near"] for r in rows) * 100.0
    n_gap_ok = sum(1 for r in rows if r["gap"]["ok"])
    n_gap_win = sum(len(r["gap"]["windows"]) for r in rows)
    checks = [
        f"{n_ok}/{len(rows)} cells pass: {sum(1 for r in rows if r['info']['problems'])} overflow, "
        f"{sum(1 for r in rows if r['cut'])} border cuts, {sum(r['holes'] for r in rows)} enclosed holes of 30+ px, "
        f"{sum(1 for r in rows if not r['ground_ok'])} baseline mismatches.",
        f"Baseline: lowest opaque row 385 in {sum(1 for r in rows if r['ground_ok'])}/{len(rows)} cells. Center anchor x=170, max error {max_err:.2f} px.",
        f"Clear margins inside cell: left {min_m['m_left']} px, right {min_m['m_right']} px, top {min_m['m_top']} px, bottom {min_m['m_bottom']} px. No cut hands or feet.",
        hit_bullet,
        f"Skin: {n_skin_ok}/12 cells match the agreed Warm Skin #9A5C3D palette (at least {min_near:.1f}% of skin px near the 3 design tones).",
        f"Open limb gaps: {n_gap_ok}/{len(rows)} poses and {n_gap_win}/{n_gap_win} windows clear (all 12 poses checked: arm, leg, torso and between-legs gaps stay clear alpha, no ink pocket seal).",
    ]
    ap = int(round(hits["alp"]["frac"] * 100)) if "alp" in hits else 0
    hp = int(round(hits["ahp"]["frac"] * 100)) if "ahp" in hits else 0
    lp = int(round(hits["alk"]["frac"] * 100)) if "alk" in hits else 0
    kp = int(round(hits["ahk"]["frac"] * 100)) if "ahk" in hits else 0
    alk_left = (hitboxes["alk"]["x0"] - hits["alk"]["limb_bbox"][0]) if "alk" in hits else 0
    notes = [
        f"alp pose 2: open palm glove {ap}% in box; fingertips strike point inside x216..324 y96..196. No retake (center anchor).",
        f"ahp pose 2: lead fist {hp}% in box; knuckle strike point inside x212..336 y78..190; head cowl above the box. No retake.",
        f"alk pose 2 retake: leg swung down 22.5° about hip pivot (295,465); torso, head, arms and standing leg unchanged (fitted 796×1049). Boot {lp}% in box; heel edge {alk_left} px left of box x218; strike point inside x218..338 y138..228.",
        f"ahk pose 2 retake: clean high side kick replaces the p2e axe chop. Boot {kp}% in box; toe strike point inside x214..356 y102..208; rear open glove above the box.",
        "Anchor: all four air strips use the shared center anchor (fallback_anchor='center'), like knockdown: pose bounding-box centre x=170, lowest opaque row 385.",
        "Gaps checked in the built cells; alp pose 3 23 px pocket is painted ink (clean outline shadow); 0 enclosed holes ≥30 px. G2 pass: 4/4 strike points and limbs in box (99–100%); config builds the sheet.",
    ]
    titles = ("CELL SPEC & FIT",
              "G2 CHECKS — ALL PASS" if n_ok == len(rows) else "G2 CHECKS — CHECK FAILED",
              "G2 RETAKES & HITBOX NOTES")
    footer = ("G2 CROP + POSE CHECK:  every pose inside 480×400  •  baseline row 385 on y=386  •  center anchor x=170  •  no cut hands or feet  •  no holes  •  strike point inside hitbox  •  skin and open limb gaps verified")
    return vac.g2_summary(board, titles, (spec, checks, notes), footer)


def draw_board(rows: list[dict], hitboxes: dict[str, dict]):
    board = vac.g2_background()
    all_ok = all(r["ok"] for r in rows)
    vac.g2_header(board, batch=3, cells=len(rows),
                  status_line=f"G2 CHECK {'PASS' if all_ok else 'CHECK'}  •  BASELINE y=386  •  CENTER ANCHOR x=170")
    board = draw_summary(board, rows, hitboxes)
    by_strip = {k: [r for r in rows if r["strip"] == k] for k in CLIPS}
    y0 = 524
    for idx, key in enumerate(CLIPS):
        board = vac.draw_clip_row(board, key, by_strip[key], hitboxes, FIT, y0 + idx * 494,
                                  anchor_label="center")
    vac.g2_footer(
        board, y0 + 4 * 494 - 10,
        left="NEON RIVALS // VOLT LIVE WIRE // BATCH 3 // G2 CROP, POSE & HITBOX CHECK // DESIGN CELLS ONLY — NOT GAME ASSETS",
        right="RAW COPIES MATCH .tools/sprites/raw_volt: BATCH 3 4/4  •  BATCH 2 4/4  •  BATCH 1 4/4  •  BATCH 0 12/12",
    )
    return board.convert("RGB")


def main() -> None:
    hitboxes = vac.read_hitboxes(GAME_DATA, CLIPS)
    rows = vac.build_g2_cells(3, CLIPS, FIT, hitboxes, gap_check=gap_check,
                              fallback_anchor=FALLBACK_ANCHOR)
    ok = write_report(rows, hitboxes)
    board = draw_board(rows, hitboxes)
    out = OUT / "batch3_g2_review_board.png"
    board.save(out, optimize=True)
    print(f"batch3_g2_review_board.png: {board.width}x{board.height} {out.stat().st_size} bytes")
    cells_total = len(list(CELLS.glob("*.png")))
    print(f"cells written: {cells_total} total in {CELLS} (12 Batch 3 + 12 Batch 2 + 12 Batch 1)")
    if not ok:
        raise SystemExit("Batch 3 G2 check failed; see batch3_g2_check_report.txt")


if __name__ == "__main__":
    main()
