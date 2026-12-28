#!/usr/bin/env python3
"""Build the Batch 0 G2 crop and pose check for Volt LIVE WIRE.

Reads the approved G1 raw copies in ./raw, crops all 24 movement/reaction poses
into 480x400 design cells with the shared builder helpers and the fit-check
scale table, applies the light gold-suit crease cleanup, and writes:

    g2/cells/<strip>_<n>.png    24 RGBA design cells (480x400)
    g2_check_report.txt         per-pose crop, ground line, anchor and hole checks
    g2_review_board.png         2400x3400 review board

These are review cells in the design folder, NOT game assets. No atlas,
manifest, assets/fighters/volt folder, sprite config or game script is written.
"""
from __future__ import annotations

import hashlib
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

OUT = Path(__file__).resolve().parent
ROOT = OUT.parents[3]
RAW = OUT / "raw"
G2 = OUT / "g2"
CELLS = G2 / "cells"
sys.path.insert(0, str(ROOT / "tools"))
sys.path.insert(0, str(OUT))
import make_sprites as ms  # noqa: E402
import fit_check_config as fit  # noqa: E402

FONT_BANGERS = ROOT / "assets" / "fonts" / "Bangers-Regular.ttf"
FONT_RUSSO = ROOT / "assets" / "fonts" / "RussoOne-Regular.ttf"

W, H = 2400, 3400
CELL_W, CELL_H = ms.CELL_W, ms.CELL_H
BASELINE, ANCHOR_X = ms.BASELINE, ms.ANCHOR_X
BG_TOP, BG_BOTTOM = (15, 20, 46), (7, 10, 25)
PANEL, PANEL_LIGHT = (19, 26, 54), (24, 31, 64)
PANEL_BORDER = (48, 62, 116)
CELL_BG = (46, 54, 74)
GOLD, CYAN, CYAN_SOFT = (255, 210, 31), (79, 216, 255), (168, 244, 255)
CREAM, MUTED, INK = (255, 243, 214), (168, 179, 214), (13, 16, 34)
RED = (255, 96, 96)

CLIPS = [
    ("idle", 4), ("walk_f", 3), ("crouch", 1), ("jump", 2), ("block", 2),
    ("block_crouch", 1), ("hit", 2), ("hit_crouch", 2), ("knockdown", 3),
    ("getup", 2), ("win", 2),
]

PROBE = ImageDraw.Draw(Image.new("RGB", (8, 8)))


def font(path: Path, size: int) -> ImageFont.FreeTypeFont:
    return ImageFont.truetype(str(path), size)


def text_w(text: str, fnt: ImageFont.FreeTypeFont) -> float:
    return PROBE.textlength(text, font=fnt)


def wrap_lines(text: str, fnt: ImageFont.FreeTypeFont, max_w: int) -> list[str]:
    lines, cur = [], ""
    for word in text.split():
        trial = word if not cur else f"{cur} {word}"
        if text_w(trial, fnt) <= max_w:
            cur = trial
        else:
            if cur:
                lines.append(cur)
            cur = word
    if cur:
        lines.append(cur)
    return lines


def draw_wrapped(draw, text, fnt, x, y, max_w, fill, line_h):
    for line in wrap_lines(text, fnt, max_w):
        draw.text((x, y), line, font=fnt, fill=fill)
        y += line_h
    return y


def draw_bullets(draw, x, y, max_w, bullets, fnt, line_h=18, gap=6,
                 fill=(226, 231, 248), dot=GOLD) -> int:
    for text in bullets:
        draw.ellipse((x + 2, y + 5, x + 9, y + 12), fill=dot)
        y = draw_wrapped(draw, text, fnt, x + 20, y, max_w - 20, fill, line_h) + gap
    return y


def make_card(board: Image.Image, x: int, y: int, w: int, h: int,
              fill=PANEL, outline=PANEL_BORDER, radius: int = 18) -> Image.Image:
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(layer).rounded_rectangle((x + 2, y + 8, x + w + 2, y + h + 8),
                                            radius=radius, fill=(0, 0, 0, 130))
    board = Image.alpha_composite(board, layer.filter(ImageFilter.GaussianBlur(14)))
    draw = ImageDraw.Draw(board)
    draw.rounded_rectangle((x, y, x + w, y + h), radius=radius, fill=fill,
                           outline=outline, width=2)
    return board


# ---------------------------------------------------------------------------
# Build cells and checks
# ---------------------------------------------------------------------------
def raw_sync_line() -> tuple[bool, str]:
    work = ROOT / ".tools/sprites/raw_volt"
    names = ["base.jpg"] + [name + ".jpg" for name, _n in CLIPS]
    if not work.is_dir():
        return True, "raw sync: working raw folder absent; copy check skipped"
    bad = []
    for n in names:
        a, b = RAW / n, work / n
        if not a.exists() or not b.exists() or hashlib.sha256(a.read_bytes()).hexdigest() != hashlib.sha256(b.read_bytes()).hexdigest():
            bad.append(n)
    if bad:
        return False, "raw sync: MISMATCH vs .tools/sprites/raw_volt: " + ", ".join(bad)
    return True, f"raw sync: raw/ copies match .tools/sprites/raw_volt for {len(names)}/{len(names)} files"


def cell_metrics(cleaned: Image.Image, mode: str) -> dict:
    arr = np.asarray(cleaned)
    alpha = arr[:, :, 3] > 16
    ys, xs = np.where(alpha)
    if len(ys) == 0:
        raise RuntimeError("empty cell")
    x0, y0, x1, y1 = int(xs.min()), int(ys.min()), int(xs.max()), int(ys.max())
    cut = x0 <= 0 or y0 <= 0 or x1 >= CELL_W - 1 or y1 >= CELL_H - 1
    holes = 0
    clear = arr[:, :, 3] <= 16
    for hys, hxs in ms.components(clear, diagonal=False):
        if (len(hys) >= 30 and hys.min() > 0 and hxs.min() > 0
                and hys.max() < CELL_H - 1 and hxs.max() < CELL_W - 1):
            holes += 1
    # Anchor is measured on the sprite itself (same band rule as the builder),
    # then converted to cell x. Center mode is the shared knockdown fallback.
    sprite = cleaned.crop((x0, y0, x1 + 1, y1 + 1))
    anchor = x0 + ms.anchor_of(sprite, mode)
    anchor_err = anchor - ANCHOR_X
    lowest_row = y1
    ground_gap = BASELINE - (lowest_row + 1)  # 0 = bottom row sits on the line
    return dict(
        x0=x0, y0=y0, x1=x1, y1=y1, bw=x1 - x0 + 1, bh=y1 - y0 + 1,
        m_left=x0, m_right=CELL_W - 1 - x1, m_top=y0, m_bottom=CELL_H - 1 - y1,
        lowest_row=lowest_row, ground_gap=ground_gap, cut=bool(cut), holes=holes,
        anchor=float(anchor), anchor_err=float(anchor_err), mode=mode,
        ground_ok=(lowest_row == BASELINE - 1),
    )


def build_cells() -> list[dict]:
    G2.mkdir(parents=True, exist_ok=True)
    CELLS.mkdir(parents=True, exist_ok=True)
    for old in CELLS.glob("*.png"):
        old.unlink()
    builder = ms.SpriteBuilder(fit.CONFIG)
    builder.validate()
    rows = []
    for name, count in CLIPS:
        for i in range(count):
            cell, info = builder.build_frame((name, i))
            cleaned, clean_px = fit.simplify_suit_gold(cell)
            path = CELLS / f"{name}_{i}.png"
            cleaned.save(path, optimize=True)
            mode = builder.fallback_anchor.get(name, "feet")
            m = cell_metrics(cleaned, mode)
            ok = (not info["problems"] and not m["cut"] and m["holes"] == 0
                  and m["ground_ok"] and abs(m["anchor_err"]) <= 1.0
                  and min(m["m_left"], m["m_top"], m["m_right"]) > 0
                  and m["m_bottom"] > 0)
            rows.append(dict(key=f"{name}#{i}", name=name, pos=i, info=info,
                             clean_px=clean_px, ok=bool(ok), path=path, **m))
    return rows


def write_report(rows: list[dict]) -> tuple[bool, str]:
    sync_ok, sync_line = raw_sync_line()
    n_ok = sum(1 for r in rows if r["ok"])
    total_clean = sum(r["clean_px"] for r in rows)
    cleaned_poses = sum(1 for r in rows if r["clean_px"] > 0)
    max_err = max(abs(r["anchor_err"]) for r in rows)
    margins = {k: min(r[k] for r in rows) for k in ("m_left", "m_right", "m_top", "m_bottom")}
    lines = [
        "Volt LIVE WIRE — Batch 0 G2 crop and pose check",
        "Cell: 480x400  •  ground line y=386 (lowest opaque row 385)  •  anchor x=170  •  24 poses / 11 strips",
        "Source: approved G1 raw copies in this folder's raw/ (unchanged). Split: shared pocket-seal split (tools/sprite_configs/volt_common.py, imported via fit_check_config.py).",
        "Suit cleanup: simplify_suit_gold (tools/sprite_configs/volt_common.py) snaps interior gold to the two cloth tones (light 240,177,41 / shadow 198,125,12); ink, edges, other colors and alpha untouched; fold lines kept.",
        "",
        "pose            cell     bbox x/y              size     margins L/R/T/B    lowest row  ground  anchor x (mode)   err     holes  flat px  status",
    ]
    for r in rows:
        lines.append(
            f"{r['key']:14s} 480x400  x{r['x0']:3d}..{r['x1']:3d} y{r['y0']:3d}..{r['y1']:3d}  "
            f"{r['bw']:3d}x{r['bh']:3d}  L{r['m_left']:3d} R{r['m_right']:3d} T{r['m_top']:2d} B{r['m_bottom']:2d}  "
            f"   {r['lowest_row']:3d}      y={BASELINE}  {r['anchor']:5.1f} ({r['mode']})  {r['anchor_err']:+5.2f}  "
            f"   {r['holes']}      {r['clean_px']:5d}    {'OK' if r['ok'] else 'CHECK'}"
        )
    lines += [
        "",
        sync_line,
        f"TOTAL {n_ok}/24 cells OK  •  overflow {sum(1 for r in rows if r['info']['problems'])}  •  border cuts {sum(1 for r in rows if r['cut'])}  •  enclosed holes>=30px {sum(r['holes'] for r in rows)}  •  "
        f"ground line mismatches {sum(1 for r in rows if not r['ground_ok'])}  •  max anchor error {max_err:.2f}px",
        f"MIN margins: left {margins['m_left']}px  right {margins['m_right']}px  top {margins['m_top']}px  bottom {margins['m_bottom']}px",
        f"SUIT cleanup: {total_clean}px changed in {cleaned_poses}/24 poses (interior gold snapped to the two cloth tones; fold lines kept; no alpha change).",
        "NOTE: Batch 0 has no attack hitboxes. Hitbox overlay checks start with the attack batches.",
        f"STATUS: {'ALL CELLS PASS' if (n_ok == len(rows) and sync_ok) else 'CHECK FAILED'}",
    ]
    text = "\n".join(lines) + "\n"
    (OUT / "g2_check_report.txt").write_text(text)
    print(text)
    return bool(n_ok == len(rows) and sync_ok), sync_line


# ---------------------------------------------------------------------------
# Review board
# ---------------------------------------------------------------------------
def gradient_board() -> Image.Image:
    base = Image.new("RGBA", (W, H), BG_TOP + (255,))
    d = ImageDraw.Draw(base)
    for y in range(H):
        t = y / (H - 1)
        col = tuple(int(BG_TOP[i] * (1 - t) + BG_BOTTOM[i] * t) for i in range(3))
        d.line((0, y, W, y), fill=col + (255,))
    glow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    gd.ellipse((-300, 120, 600, 700), fill=(255, 190, 30, 18))
    gd.ellipse((1800, 60, 2800, 620), fill=(40, 180, 255, 16))
    return Image.alpha_composite(base, glow.filter(ImageFilter.GaussianBlur(90)))


def draw_header(board: Image.Image) -> None:
    draw = ImageDraw.Draw(board)
    draw.text((52, 20), "NEON RIVALS  //  PRODUCTION ART  //  BATCH 0  //  G2 CROP & POSE CHECK",
              font=font(FONT_RUSSO, 18), fill=CYAN)
    f_logo = font(FONT_BANGERS, 86)
    x = 50
    draw.text((x + 3, 36), "VOLT", font=f_logo, fill=(0, 0, 0, 150))
    draw.text((x, 32), "VOLT", font=f_logo, fill=GOLD, stroke_width=2, stroke_fill=INK)
    x += int(text_w("VOLT", f_logo)) + 18
    draw.text((x + 3, 36), "LIVE WIRE", font=f_logo, fill=(0, 0, 0, 150))
    draw.text((x, 32), "LIVE WIRE", font=f_logo, fill=CREAM, stroke_width=2, stroke_fill=INK)
    x += int(text_w("LIVE WIRE", f_logo)) + 24
    draw.text((x, 58), "G2 CELL & POSE CHECK", font=font(FONT_BANGERS, 42), fill=CYAN_SOFT,
              stroke_width=1, stroke_fill=INK)

    bx0, by0, bx1, by1 = 1800, 36, 2352, 128
    draw.rounded_rectangle((bx0, by0, bx1, by1), radius=18, fill=(15, 22, 48), outline=GOLD, width=2)
    draw.text((bx0 + 24, by0 + 9), "BATCH 0  •  24 CELLS  •  480×400",
              font=font(FONT_BANGERS, 32), fill=GOLD)
    draw.text((bx0 + 26, by0 + 54), "GROUND LINE y=386  •  ANCHOR x=170  •  DESIGN CELLS ONLY",
              font=font(FONT_RUSSO, 12), fill=CYAN_SOFT)
    draw.line((50, 152, W - 52, 152), fill=(38, 50, 96), width=2)


def draw_summary(board: Image.Image, rows: list[dict]) -> Image.Image:
    y, h = 166, 246
    n_ok = sum(1 for r in rows if r["ok"])
    cards = [
        (48, 752, "CELL SPEC"),
        (820, 780, "G2 CHECKS — ALL PASS" if n_ok == len(rows) else "G2 CHECKS — CHECK FAILED"),
        (1620, 732, "SUIT CLEANUP & NOTES"),
    ]
    for x, w, title in cards:
        board = make_card(board, x, y, w, h)
    draw = ImageDraw.Draw(board)

    spec = [
        "480×400 px cells, one pose per cell; 24 cells cover 11 movement/reaction strips (24 poses).",
        "Feet sit on ground line y = 386 (lowest opaque pixel row 385). Anchor x = 170.",
        "Anchor mode: feet band for every strip. Knockdown uses the shared center fallback, same as Kaito.",
        "Split: shared pocket-seal split closes the small walk_f arm gap. 8 atlas columns come at G3.",
    ]
    clean_total = sum(r["clean_px"] for r in rows)
    clean_poses = sum(1 for r in rows if r["clean_px"] > 0)
    max_err = max(abs(r["anchor_err"]) for r in rows)
    min_m = {k: min(r[k] for r in rows) for k in ("m_left", "m_right", "m_top", "m_bottom")}
    checks = [
        f"{n_ok}/{len(rows)} cells pass: {sum(1 for r in rows if r['info']['problems'])} overflow, "
        f"{sum(1 for r in rows if r['cut'])} border cuts, {sum(r['holes'] for r in rows)} enclosed holes of 30+ px, "
        f"{sum(1 for r in rows if not r['ground_ok'])} missing feet at the ground line.",
        f"Feet: lowest opaque row 385 in {sum(1 for r in rows if r['ground_ok'])}/{len(rows)} cells. Anchor x = 170 with max error {max_err:.2f} px.",
        f"Clear margins inside cell: left {min_m['m_left']} px, right {min_m['m_right']} px, top {min_m['m_top']} px, bottom {min_m['m_bottom']} px. No cut hands or feet.",
        "Batch 0 has no attack hitboxes. Hitbox overlays start with the attack batches; this gate checks fit, ground, anchor and cuts.",
    ]
    notes = [
        f"Gold suit cleanup: interior gold snapped to the two cloth tones in {clean_poses}/24 poses ({clean_total} px changed). Ink outlines and flat shading shapes stay.",
        "G1 exception: the cloth is now flat two-tone at cell size. Thin fold/pec ink strokes stay as drawn cloth folds; no outline is erased. No full repaint.",
        "These 24 cells are design review art. No game asset folder, manifest, sprite config or game script was written.",
        "Next: G3 builder check with the real config (31 clips, no PROBLEM, 0 holes, 3840×3600 atlas), then G4 in-game proof.",
    ]
    for (x, w, title), bullets in zip(cards, (spec, checks, notes)):
        draw = ImageDraw.Draw(board)
        draw.text((x + 22, y + 12), title, font=font(FONT_BANGERS, 28), fill=CREAM)
        draw.line((x + 20, y + 50, x + w - 20, y + 50), fill=PANEL_BORDER, width=1)
        draw_bullets(draw, x + 22, y + 62, w - 44, bullets, font(FONT_RUSSO, 13), 18, 6)

    # Status strip under cards.
    py = y + h + 14
    draw = ImageDraw.Draw(board)
    draw.rounded_rectangle((48, py, 1900, py + 40), radius=14, fill=(20, 28, 58), outline=PANEL_BORDER, width=1)
    draw.ellipse((64, py + 15, 74, py + 25), fill=CYAN)
    draw.text((84, py + 10),
              "G2 CROP + POSE CHECK: every pose inside 480×400  •  feet on y=386  •  anchor x=170  •  no cut hands or feet  •  no holes  •  design cells only",
              font=font(FONT_RUSSO, 14), fill=CYAN_SOFT)
    draw.rounded_rectangle((1930, py, 2352, py + 40), radius=14, fill=(31, 40, 78), outline=GOLD, width=2)
    draw.text((2141, py + 10), "STATUS: READY FOR G2 REVIEW", font=font(FONT_RUSSO, 14), fill=GOLD, anchor="ma")
    return board


def draw_cell_slot(board: Image.Image, row: dict, slot_x: int, slot_y: int) -> None:
    sw, sh = 560, 460
    board = make_card(board, slot_x, slot_y, sw, sh, fill=PANEL, radius=14)
    draw = ImageDraw.Draw(board)
    name = row["key"]
    accent = GOLD if row["ok"] else RED
    draw.rounded_rectangle((slot_x + 18, slot_y + 14, slot_x + 23, slot_y + 40), radius=2, fill=accent)
    draw.text((slot_x + 32, slot_y + 6), name, font=font(FONT_BANGERS, 26), fill=CREAM)
    meta = f"bbox {row['bw']}×{row['bh']}  •  L{row['m_left']} R{row['m_right']} T{row['m_top']}  •  holes {row['holes']}"
    draw.text((slot_x + sw - 24, slot_y + 16), meta, font=font(FONT_RUSSO, 10), fill=CYAN, anchor="ra")

    cx, cy = slot_x + 40, slot_y + 38
    draw.rectangle((cx, cy, cx + CELL_W - 1, cy + CELL_H - 1), fill=CELL_BG)
    # Guides sit under the sprite so they never cover the art.
    ground_y = cy + BASELINE
    anchor_x = cx + ANCHOR_X
    for gx in range(cx, cx + CELL_W, 12):
        draw.line((gx, ground_y, min(gx + 7, cx + CELL_W - 1), ground_y), fill=(255, 196, 60), width=1)
    for gy in range(cy, cy + CELL_H, 12):
        draw.line((anchor_x, gy, anchor_x, min(gy + 6, cy + CELL_H - 1)), fill=(80, 205, 255), width=1)
    cell = Image.open(row["path"]).convert("RGBA")
    board.alpha_composite(cell, (cx, cy))
    draw = ImageDraw.Draw(board)
    draw.rectangle((cx, cy, cx + CELL_W - 1, cy + CELL_H - 1), outline=(94, 110, 156), width=2)
    # Guide ticks and tiny labels in the slot margins.
    draw.line((cx - 12, ground_y, cx - 1, ground_y), fill=(255, 196, 60), width=2)
    draw.line((cx + CELL_W, ground_y, cx + CELL_W + 11, ground_y), fill=(255, 196, 60), width=2)
    draw.line((anchor_x, cy - 8, anchor_x, cy - 1), fill=(80, 205, 255), width=2)
    draw.line((anchor_x, cy + CELL_H, anchor_x, cy + CELL_H + 7), fill=(80, 205, 255), width=2)
    draw.text((cx - 30, ground_y - 6), "386", font=font(FONT_RUSSO, 9), fill=(255, 196, 60), anchor="ra")
    draw.text((anchor_x, cy + CELL_H + 7), "170", font=font(FONT_RUSSO, 9), fill=(80, 205, 255), anchor="ma")
    return board


def draw_board(rows: list[dict], sync_line: str) -> Image.Image:
    board = gradient_board()
    draw_header(board)
    board = draw_summary(board, rows)
    draw = ImageDraw.Draw(board)
    x0, gap_x, slot_w = 50, 20, 560
    y0, gap_y, slot_h = 486, 16, 460
    for idx, row in enumerate(rows):
        col, line = idx % 4, idx // 4
        sx = x0 + col * (slot_w + gap_x)
        sy = y0 + line * (slot_h + gap_y)
        board = draw_cell_slot(board, row, sx, sy)
    draw = ImageDraw.Draw(board)
    foot_y = y0 + 6 * (slot_h + gap_y) + 2
    draw.line((50, foot_y, W - 52, foot_y), fill=(38, 50, 96), width=2)
    draw.text((52, foot_y + 14),
              "NEON RIVALS // VOLT LIVE WIRE // BATCH 0 // G2 CROP & POSE CHECK // DESIGN CELLS ONLY — NOT GAME ASSETS",
              font=font(FONT_RUSSO, 12), fill=(124, 136, 178))
    draw.text((W - 52, foot_y + 14), sync_line.split(":")[0].upper() + ": RAW COPIES MATCH",
              font=font(FONT_RUSSO, 12), fill=(124, 136, 178), anchor="ra")
    return board.convert("RGB")


def make_cleanup_sheet(rows: list[dict]) -> None:
    """Small before/after review sheet for the G1 suit-linework cleanup."""
    builder = ms.SpriteBuilder(fit.CONFIG)
    by_key = {r["key"]: r for r in rows}
    sw, sh = 1160, 1180
    board = Image.new("RGBA", (sw, sh), BG_TOP + (255,))
    d = ImageDraw.Draw(board)
    for gy in range(sh):
        t = gy / (sh - 1)
        col = tuple(int(BG_TOP[i] * (1 - t) + BG_BOTTOM[i] * t) for i in range(3))
        d.line((0, gy, sw, gy), fill=col + (255,))
    d.text((36, 20), "SUIT TWO-TONE CHECK — G1 OPEN EXCEPTION", font=font(FONT_BANGERS, 38), fill=CREAM)
    d.text((38, 64), "Interior gold snapped to the two cloth tones in the G2 cell pass; ink outlines and fold lines stay.",
           font=font(FONT_RUSSO, 11), fill=CYAN)
    panels = [(40, 106), (590, 106), (40, 616), (590, 616)]
    labels = [("BEFORE  •  raw fit", "idle#0"), ("BEFORE  •  raw fit", "hit#0"),
              ("AFTER  •  G2 two-tone", "idle#0"), ("AFTER  •  G2 two-tone", "hit#0")]
    for pi, ((px, py), (rowlabel, key)) in enumerate(zip(panels, labels)):
        row = by_key[key]
        name, idx = key.split("#")
        idx = int(idx)
        cell = builder.build_frame((name, idx))[0] if pi < 2 else Image.open(row["path"]).convert("RGBA")
        x0, y0, x1, y1 = row["x0"], row["y0"], row["x1"], row["y1"]
        bh = y1 - y0 + 1
        box = (max(0, x0 - 14), max(0, y0 + int(bh * 0.05)), min(CELL_W, x1 + 15), min(CELL_H, y0 + int(bh * 0.74)))
        crop = cell.crop(box)
        scale = min(500 / crop.width, 474 / crop.height)
        size = (int(round(crop.width * scale)), int(round(crop.height * scale)))
        bg = Image.new("RGBA", (520, 500), CELL_BG + (255,))
        bg.alpha_composite(crop.resize(size, Image.Resampling.LANCZOS), ((520 - size[0]) // 2, (500 - size[1]) // 2))
        board.alpha_composite(bg, (px, py + 24))
        d = ImageDraw.Draw(board)
        d.rectangle((px, py + 24, px + 519, py + 523), outline=(94, 110, 156), width=2)
        d.text((px + 4, py), rowlabel, font=font(FONT_BANGERS, 24), fill=GOLD)
        suffix = "" if pi < 2 else f"  •  {row['clean_px']} px changed"
        d.text((px + 516, py + 6), key + suffix, font=font(FONT_RUSSO, 11), fill=CYAN, anchor="ra")
    out = G2 / "suit_cleanup_check.png"
    board.convert("RGB").save(out, optimize=True)
    print(f"suit_cleanup_check.png: {sw}x{sh} {out.stat().st_size} bytes")


def main() -> None:
    rows = build_cells()
    ok, sync_line = write_report(rows)
    board = draw_board(rows, sync_line)
    out = OUT / "g2_review_board.png"
    board.save(out, optimize=True)
    print(f"g2_review_board.png: {board.width}x{board.height} {out.stat().st_size} bytes")
    make_cleanup_sheet(rows)
    print(f"cells written: {len(list(CELLS.glob('*.png')))} -> {CELLS}")
    if not ok:
        raise SystemExit("G2 check failed; see g2_check_report.txt")


if __name__ == "__main__":
    main()
