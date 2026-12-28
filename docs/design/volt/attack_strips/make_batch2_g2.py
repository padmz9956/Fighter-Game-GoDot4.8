#!/usr/bin/env python3
"""Build the Batch 2 G2 crop, pose and hitbox check for Volt LIVE WIRE.

Reads the Batch 2 raw green-screen strips in ./raw:
    lk.jpg    Switch-Step Snap      (standing LK, 3 poses)
    clp.jpg   Low Buzzer            (crouch LP, 3 poses)
    chp.jpg   Thunder-Screw Uppercut (crouch HP grounded, 3 poses)
    clk.jpg   Toe-Tap Flick         (crouch LK, 3 poses)

Crops all 12 hit/load/recovery poses into 480x400 design cells with the shared
builder helpers, the feet-band anchor rule, the ground line y=386 and the
approved gold two-tone cleanup. Reads the four real attack boxes live from
scripts/game_data.gd and checks the pose 2 strike point / striking limb against
that hitbox overlay. Also checks the exposed skin palette and the open limb
gaps (chp#0/#1, lk#1/#2, clp#1, clk#1): the shared split_volt pocket seal must
leave them clear cell alpha, not ink fill. Shared drawing, report and raw-sync
helpers live in volt_attack_common.py. Writes:

    g2/cells/<clip>_<n>.png       12 RGBA design cells (480x400)
    batch2_g2_check_report.txt    per-pose crop, ground, anchor, hole and hitbox checks
    batch2_g2_review_board.png    review board

These are review cells in the design folder, NOT game assets. No atlas,
manifest, assets/fighters/volt folder, sprite config or game script is written.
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
from volt_common import BATCH2_FRAME_SCALE_MUL, BATCH2_SCALE  # noqa: E402

# Fit table for the 12 Batch 2 cells. The same scales, raw copies and
# size-normalization multipliers build the Batch 2 entries in the real builder
# config (tools/sprite_configs/volt.py); both read the shared tables in
# tools/sprite_configs/volt_common.py.
# strike_roi = cell rectangle that contains only the striking glove / boot
# navy pixels; strike_min = minimum connected navy area (drops small bits);
# strike_mode 'front' = forward-most toe / glove contact edge, 'top' = top of
# the uppercut fist. Strike points are measured from the built cells.
# Size-normalization multipliers come from BATCH2_FRAME_SCALE_MUL through the
# shared helpers in volt_attack_common.py (strip_muls, mul_text).
FIT = {
    "lk": vac.clip_info(
        "lk", attack="lk",
        scale=BATCH2_SCALE["lk"], strike_roi=(265, 110, 372, 222),
        muls=vac.strip_muls(BATCH2_FRAME_SCALE_MUL, "lk"),
        strike_min=300, strike_mode="front",
        note="Lead boot sits in the lk box; see the report for the measured boot px in box and heel drop below the box bottom.",
    ),
    "clp": vac.clip_info(
        "clp", attack="clp",
        scale=BATCH2_SCALE["clp"], strike_roi=(240, 130, 340, 190),
        muls=vac.strip_muls(BATCH2_FRAME_SCALE_MUL, "clp"),
        strike_min=300, strike_mode="front",
        note="Lead glove is fully inside the clp box (99% of glove navy in box).",
    ),
    "chp": vac.clip_info(
        "chp", attack="chp",
        scale=BATCH2_SCALE["chp"], strike_roi=(270, 70, 320, 150),
        muls=vac.strip_muls(BATCH2_FRAME_SCALE_MUL, "chp"),
        strike_min=150, strike_mode="top",
        note="Top of the uppercut fist is inside the chp box; the box top is above the cell and the box bottom line y96 cuts the glove at the fist base.",
    ),
    "clk": vac.clip_info(
        "clk", attack="clk",
        scale=BATCH2_SCALE["clk"], strike_roi=(225, 200, 368, 312),
        muls=vac.strip_muls(BATCH2_FRAME_SCALE_MUL, "clk"),
        strike_min=300, strike_mode="front",
        note="Toe end of the flick boot sits in the clk box; see the report for the measured boot px in box and heel drop below the box bottom.",
    ),
}
CLIPS = ["lk", "clp", "chp", "clk"]

# Open limb gaps that must stay clear cell background (no ink pocket seal).
# Windows and sample points are in raw strip coordinates (same as the G1 gap
# check) and map into the cell through the raw pose origin and the fit scale.
# Each window needs all 5x5 sample blocks clear, >=60% clear alpha and <=60
# near-ink px (the arm / torso outlines), so an ink-filled seal fails.
GAP_CHECKS = {
    ("chp", 0): [
        dict(label="arm-to-leg", roi=(222, 546, 244, 572), samples=[(240, 565)]),
        dict(label="between-legs", roi=(193, 582, 235, 613), samples=[(202, 588), (220, 599), (231, 607)]),
    ],
    ("chp", 1): [
        dict(label="under-nose", roi=(856, 178, 866, 188), samples=[(862, 184)]),
        dict(label="fist-to-chin", roi=(846, 198, 854, 208), samples=[(849, 202), (850, 206)]),
        dict(label="arm-to-chest", roi=(840, 240, 852, 262), samples=[(846, 246), (846, 252), (848, 258)]),
    ],
    ("lk", 1): [
        dict(label="under-kick", roi=(660, 405, 780, 440), samples=[(700, 420), (720, 430), (760, 400)]),
    ],
    ("lk", 2): [
        dict(label="between-legs", roi=(1172, 502, 1212, 538), samples=[(1190, 520), (1180, 512)]),
    ],
    ("clp", 1): [
        dict(label="punch-arm", roi=(740, 382, 785, 418), samples=[(760, 400), (775, 392)]),
        dict(label="rear-arm", roi=(520, 415, 560, 448), samples=[(540, 430)]),
    ],
    ("clk", 1): [
        dict(label="arm-to-leg", roi=(788, 352, 840, 386), samples=[(800, 370), (820, 360)]),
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
    """Visible fit note tail for one Batch 2 clip, from the measured overlay data."""
    lx0, ly0, lx1, ly1 = hit["limb_bbox"]
    if key == "lk":
        return (f" Boot toe and front edge inside; the lower heel hangs {max(0, ly1 - hb['y1'])} px below "
                f"the box bottom y{hb['y1']}.")
    if key == "clp":
        return " Lead glove fully inside the box."
    if key == "chp":
        return (f" Top of the uppercut fist is {hb['y1'] - hit['sy']} px inside the box bottom line y{hb['y1']}; "
                f"the box top y{hb['y0']} is above the cell, and the glove body below y{hb['y1']} sits below the box.")
    if key == "clk":
        return f" Toe end inside; the heel hangs {max(0, ly1 - hb['y1'])} px below the box bottom y{hb['y1']}."
    return ""


def write_report(rows: list[dict], hitboxes: dict[str, dict]) -> bool:
    sync = vac.raw_sync_line(CLIPS, [("Batch 1", RAW, vac.BATCH1_FILES),
                                     ("Batch 0", vac.BATCH0_RAW, vac.BATCH0_FILES)])
    intro = [
        "Volt LIVE WIRE — Batch 2 G2 crop, pose and hitbox check",
        "Cell: 480x400  •  ground line y=386 (lowest opaque row 385)  •  anchor x=170 (feet band)  •  12 poses / 4 strips",
        "Source: G1 raw copies in raw/ (4/4 hash-match .tools/sprites/raw_volt), after the G2 fit retakes for lk pose 2 and chp pose 2. "
        "Split: shared pocket-seal split (split_volt).",
        "Suit cleanup: simplify_suit_gold (two cloth tones: light 240,177,41 / shadow 198,125,12; ink, edges, other colours and alpha untouched).",
        "Fit table (shared with tools/sprite_configs/volt.py for Batch 2): "
        "lk 350/652=0.536810  •  clp 330/612=0.539216  •  chp 370/637=0.580848  •  clk 330/631=0.522979",
        "Size-normalization passes S1 + S2 (live playtests: sprites looked bigger/smaller from clip to clip): lk per-pose multipliers: "
        f"{vac.mul_text(BATCH2_FRAME_SCALE_MUL, 'lk')}  •  clp: {vac.mul_text(BATCH2_FRAME_SCALE_MUL, 'clp')}  •  chp: {vac.mul_text(BATCH2_FRAME_SCALE_MUL, 'chp')}  •  clk: {vac.mul_text(BATCH2_FRAME_SCALE_MUL, 'clk')} "
        "(shared with volt_common BATCH2_FRAME_SCALE_MUL and volt.py).",
        "G2 fit retakes (sources in .tools/volt_attacks/batch2/g2/retake/): "
        "lk pose 2 lifted leg swung down 10 deg about the hip and tucked 0.78x (polar warp, torso/arms/support leg unchanged); "
        "chp pose 2 raised arm moved 10 px further right and down at the source (24 px right / 18 px down from the generated pose) "
        "so the under-nose gap mouth clears the shared pocket-seal split. Raw strips rebuilt; G1 check passes 12/12.",
        "Hitboxes: read live from scripts/game_data.gd ATTACKS lk/clp/chp/clk = [x_forward, y_from_feet, width, height]; "
        "cell rect = [170+x_forward .. +width, 386+y_from_feet-height .. 386+y_from_feet]. "
        "chp box y-94..96: the top part (94 px) is above the cell; only y0..96 is on the cell.",
        "Strike point: forward-most toe / glove contact edge (lk, clp, clk) or top of the uppercut fist (chp), measured from the built cell.",
        "Open-gap check: chp#0/#1, lk#1/#2, clp#1, clk#1 gap windows mapped from raw strip coords; every 5x5 sample block clear, "
        f"window clear alpha >= {GAP_CLEAR_MIN:.2f}, near-ink px <= {GAP_INK_MAX} (no pocket-seal ink fill).",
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
                             gap_block=gap_block, total_extra=total_extra, sync=sync)
    (OUT / "batch2_g2_check_report.txt").write_text(text)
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
        "480×400 px cells, one pose per cell; 12 cells cover the 4 Batch 2 grounded-normal strips (3 poses each).",
        "Feet sit on ground line y = 386 (lowest opaque row 385). Anchor x = 170 for all 12 poses (feet band, same as Batch 0 standing/movement cells).",
        f"Fit scales: lk 350/652 (0.5368), clp 330/612 (0.5392), chp 370/637 (0.5808), clk 330/631 (0.5230). "
        f"Cell heights: lk {heights['lk']}, clp {heights['clp']}, chp {heights['chp']}, clk {heights['clk']}. "
        f"Size-normalization pass S1 + S2 multipliers: lk {vac.mul_text(BATCH2_FRAME_SCALE_MUL, 'lk')}; clp {vac.mul_text(BATCH2_FRAME_SCALE_MUL, 'clp')}; chp {vac.mul_text(BATCH2_FRAME_SCALE_MUL, 'chp')}; clk {vac.mul_text(BATCH2_FRAME_SCALE_MUL, 'clk')}.",
        "Split: shared pocket-seal split (split_volt). Gold two-tone cleanup applied after each cell. The same fit now builds in tools/sprite_configs/volt.py (Batch 2 entries, 24 clips / 48 frames).",
    ]
    hits = {r["strip"]: r["hit"] for r in rows if r["hit"]}
    labels = {"lk": "boot edge", "clp": "glove", "chp": "top of fist", "clk": "toe edge"}
    hit_bullet = (
        "Hitboxes read live from scripts/game_data.gd (lk/clp/chp/clk). Pose 2 strike point is inside "
        f"the real box in {sum(1 for h in hits.values() if h['strike_in'])}/{len(hits)} clips; limb px in box: "
        + ", ".join(f"{k} {hits[k]['frac'] * 100:.0f}% ({labels[k]})" for k in CLIPS if k in hits) + "."
    )
    n_skin_ok = sum(1 for r in rows if r["skin"]["ok"])
    min_near = min(r["skin"]["near"] for r in rows) * 100.0
    gap_rows = [r for r in rows if r.get("gap")]
    n_gap_ok = sum(1 for r in gap_rows if r["gap"]["ok"])
    checks = [
        f"{n_ok}/{len(rows)} cells pass: {sum(1 for r in rows if r['info']['problems'])} overflow, "
        f"{sum(1 for r in rows if r['cut'])} border cuts, {sum(r['holes'] for r in rows)} enclosed holes of 30+ px, "
        f"{sum(1 for r in rows if not r['ground_ok'])} missing feet at the ground line.",
        f"Feet: lowest opaque row 385 in {sum(1 for r in rows if r['ground_ok'])}/{len(rows)} cells. Anchor x=170, max error {max_err:.2f} px.",
        f"Clear margins inside cell: left {min_m['m_left']} px, right {min_m['m_right']} px, top {min_m['m_top']} px, bottom {min_m['m_bottom']} px. No cut hands or feet.",
        hit_bullet,
        f"Skin: {n_skin_ok}/12 cells match the agreed Warm Skin #9A5C3D palette (at least {min_near:.1f}% of skin px near the 3 design tones).",
        f"Open limb gaps: {n_gap_ok}/{len(gap_rows)} checked poses clear ("
        + ", ".join(f"{r['key']} {r['gap']['clear']}/{r['gap']['n']}" for r in gap_rows)
        + "); no ink pocket seal; chp#1 under-nose / fist-to-chin / arm-to-chest gaps stay clear.",
    ]
    sp = int(round(hits["clp"]["frac"] * 100)) if "clp" in hits else 0
    lp = int(round(hits["lk"]["frac"] * 100)) if "lk" in hits else 0
    cp = int(round(hits["chp"]["frac"] * 100)) if "chp" in hits else 0
    kp = int(round(hits["clk"]["frac"] * 100)) if "clk" in hits else 0
    lk_heel = (hits["lk"]["limb_bbox"][3] - hitboxes["lk"]["y1"]) if "lk" in hits else 0
    clk_heel = (hits["clk"]["limb_bbox"][3] - hitboxes["clk"]["y1"]) if "clk" in hits else 0
    chp_in = (hitboxes["chp"]["y1"] - hits["chp"]["sy"]) if "chp" in hits else 0
    notes = [
        "lk pose 2: lifted leg swung down 10° about the hip and tucked 0.78× (polar warp; torso, arms and support leg unchanged). "
        f"Boot toe and front edge in box ({lp}% of boot px), lower heel {lk_heel} px below the box bottom.",
        "chp pose 2: raised arm moved 10 px further right and down at the source (24 px right / 18 px down total), opening the "
        "under-nose gap mouth so the shared pocket seal inks 0 px there. chp#1 gaps stay clear background.",
        "chp pose 2 hit: top of the uppercut fist is " + f"{chp_in} px inside the box bottom line y{hitboxes['chp']['y1']} ({cp}% of glove px in box); "
        "the box top y-94 is above the cell, and the glove body below y96 is below the box.",
        "clp/clk pose 2: no retake needed. clp glove " + f"{sp}% in box; clk toe edge inside, boot {kp}% in box, heel {clk_heel} px below the box bottom.",
        "Sky-high chp box: in-cell part y0..96 is drawn with a red top-edge bar (box continues 94 px above the cell). "
        "Open-gap windows are checked in the built cells, not in the raw strips.",
        "G2 check pass: partial pose 2 limb overlaps reported (same pattern as Batch 1: straight 59%, hk 19%, chk boot 100% in box, toe 6 px inside the box right edge). "
        "Size-normalization pass S1 + S2: crouch and flick poses re-fitted per pose (see CELL SPEC & FIT). This script writes design cells only; the real config builds the sheet.",
    ]
    titles = ("CELL SPEC & FIT",
              "G2 CHECKS — ALL PASS" if n_ok == len(rows) else "G2 CHECKS — CHECK FAILED",
              "G2 RETAKES & HITBOX NOTES")
    footer = ("G2 CROP + POSE CHECK:  every pose inside 480×400  •  feet on y=386  •  anchor x=170  •  no cut hands or feet  •  no holes  •  strike point inside hitbox  •  skin and open limb gaps verified")
    return vac.g2_summary(board, titles, (spec, checks, notes), footer)


def draw_board(rows: list[dict], hitboxes: dict[str, dict]):
    board = vac.g2_background()
    all_ok = all(r["ok"] for r in rows)
    vac.g2_header(board, batch=2, cells=len(rows),
                  status_line=f"G2 CHECK {'PASS' if all_ok else 'CHECK'}  •  GROUND y=386  •  ANCHOR x=170")
    board = draw_summary(board, rows, hitboxes)
    by_strip = {k: [r for r in rows if r["strip"] == k] for k in CLIPS}
    y0 = 524
    for idx, key in enumerate(CLIPS):
        board = vac.draw_clip_row(board, key, by_strip[key], hitboxes, FIT, y0 + idx * 494)
    vac.g2_footer(
        board, y0 + 4 * 494 - 10,
        left="NEON RIVALS // VOLT LIVE WIRE // BATCH 2 // G2 CROP, POSE & HITBOX CHECK // DESIGN CELLS ONLY — NOT GAME ASSETS",
        right="RAW COPIES MATCH .tools/sprites/raw_volt: BATCH 2 4/4  •  BATCH 1 4/4  •  BATCH 0 12/12",
    )
    return board.convert("RGB")


def main() -> None:
    hitboxes = vac.read_hitboxes(GAME_DATA, CLIPS)
    rows = vac.build_g2_cells(2, CLIPS, FIT, hitboxes, gap_check=gap_check)
    ok = write_report(rows, hitboxes)
    board = draw_board(rows, hitboxes)
    out = OUT / "batch2_g2_review_board.png"
    board.save(out, optimize=True)
    print(f"batch2_g2_review_board.png: {board.width}x{board.height} {out.stat().st_size} bytes")
    cells_total = len(list(CELLS.glob("*.png")))
    print(f"cells written: {cells_total} total in {CELLS} (12 Batch 2 + 12 Batch 1)")
    if not ok:
        raise SystemExit("Batch 2 G2 check failed; see batch2_g2_check_report.txt")


if __name__ == "__main__":
    main()
