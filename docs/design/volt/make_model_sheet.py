#!/usr/bin/env python3
"""Build the Volt LIVE WIRE production model sheet and review cards.

Inputs live in ./model_source; outputs are written next to this script.
No sprite frames are produced here. Fonts come from assets/fonts.
"""
from __future__ import annotations

from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter, ImageFont

OUT = Path(__file__).resolve().parent
SRC = OUT / "model_source"
ROOT = OUT.parents[2]
FONT_BANGERS = ROOT / "assets" / "fonts" / "Bangers-Regular.ttf"
FONT_RUSSO = ROOT / "assets" / "fonts" / "RussoOne-Regular.ttf"

W, H = 2400, 1600
BG_TOP = (15, 20, 46)
BG_BOTTOM = (7, 10, 25)
PANEL = (19, 26, 54)
PANEL_BORDER = (48, 62, 116)
GOLD = (255, 210, 31)
CYAN = (79, 216, 255)
CYAN_SOFT = (168, 244, 255)
CREAM = (255, 243, 214)
MUTED = (168, 179, 214)
INK = (13, 16, 34)
LIGHT_BG = (216, 219, 226)

MARGIN, GAP = 48, 26
PANEL_Y1, PANEL_Y2 = 172, 998
PANEL_H1, PANEL_H2 = 804, 552
TURN_X, TURN_W = 48, 1510
CLOSE_X, CLOSE_W = 1584, 768
POSE_X, POSE_W = 48, 1480
PAL_X = POSE_X + POSE_W + GAP
PAL_W = W - MARGIN - PAL_X

CLOSEUPS = [
    ("head_front.png", "HEAD — FRONT 3/4", CYAN),
    ("head_side.png", "HEAD — SIDE PROFILE", GOLD),
    ("torso_belt.png", "TORSO + BELT", CYAN),
    ("gear.png", "GLOVE + BOOT", GOLD),
]

TEST_POSES = [
    ("guard.png", "GUARD", "STANCE TEST", GOLD,
     "Checks the chest bolt, side panels, belt and cuffs in a ready guard."),
    ("high_kick.png", "SPOTLIGHT SPIN KICK", "HK HIGH-KICK TEST", CYAN,
     "Twisted turn, wide arm line and a head-height heel strike."),
    ("thunder_uppercut.png", "THUNDER UPPERCUT", "DP SPECIAL TEST", GOLD,
     "Rising corkscrew fist up and forward; lead arm swept wide."),
]

SWATCHES = [
    ("GOLD", "#F2B62B", (242, 182, 43)),
    ("GOLD LIGHT", "#FFDF68", (255, 223, 104)),
    ("GOLD SHADE", "#B56812", (181, 104, 18)),
    ("MIDNIGHT NAVY", "#1B2748", (27, 39, 72)),
    ("NAVY LIGHT", "#344B7C", (52, 75, 124)),
    ("ARC CYAN", "#27E3EA", (39, 227, 234)),
    ("CYAN LIGHT", "#A8FBFF", (168, 251, 255)),
    ("SILVER HAIR", "#D4D6DC", (212, 214, 220)),
    ("SILVER SHADE", "#8C93A3", (140, 147, 163)),
    ("WARM SKIN", "#9A5C3D", (154, 92, 61)),
    ("LENS WHITE", "#F8FBFF", (248, 251, 255)),
    ("INK", "#140F20", (20, 15, 32)),
]

RULES = [
    "Mask: open-jaw navy, white lenses, cyan temple bolts, ears covered. Mouth, jaw and neck show.",
    "Suit: warm gold; navy side panels edged in cyan; solid cyan chest bolt; navy gloves and tall boots with cyan cuffs.",
    "Belt: slim navy band with a navy lightning buckle and a clear cyan rim. No pouches.",
    "Back: one slim cyan lightning seam down the spine. No second emblem. No cape or hood.",
    "Production: thick ink #140F20, flat two-tone shading. No dots, halftone, glow or baked lightning. No sprite frames yet.",
]

PROBE = ImageDraw.Draw(Image.new("RGB", (8, 8)))


def font(path: Path, size: int) -> ImageFont.FreeTypeFont:
    return ImageFont.truetype(str(path), size)


def text_w(text: str, fnt: ImageFont.FreeTypeFont) -> float:
    return PROBE.textlength(text, font=fnt)


def wrap_lines(text: str, fnt: ImageFont.FreeTypeFont, max_w: int) -> list[str]:
    lines: list[str] = []
    cur = ""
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


def draw_wrapped(draw: ImageDraw.ImageDraw, text: str, fnt: ImageFont.FreeTypeFont,
                 x: int, y: int, max_w: int, fill: tuple[int, int, int], line_h: int) -> int:
    for line in wrap_lines(text, fnt, max_w):
        draw.text((x, y), line, font=fnt, fill=fill)
        y += line_h
    return y


def rounded_image(src: Image.Image, size: tuple[int, int], radius: int) -> Image.Image:
    img = src.convert("RGB").resize(size, Image.Resampling.LANCZOS)
    mask = Image.new("L", size, 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, size[0] - 1, size[1] - 1), radius=radius, fill=255)
    out = Image.new("RGBA", size, (0, 0, 0, 0))
    out.paste(img, (0, 0), mask)
    return out


def soft_shadow(board: Image.Image, box: tuple[int, int, int, int], radius: int, blur: int) -> Image.Image:
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(layer).rounded_rectangle(box, radius=radius, fill=(0, 0, 0, 150))
    return Image.alpha_composite(board, layer.filter(ImageFilter.GaussianBlur(blur)))


def rounded_rect(draw: ImageDraw.ImageDraw, box: tuple[int, int, int, int], radius: int,
                 fill: tuple[int, int, int], outline: tuple[int, int, int], width: int = 2) -> None:
    draw.rounded_rectangle(box, radius=radius, fill=fill, outline=outline, width=width)


def draw_panel(board: Image.Image, x: int, y: int, w: int, h: int,
               title: str, subtitle: str, accent: tuple[int, int, int],
               right_note: str = "") -> Image.Image:
    board = soft_shadow(board, (x + 2, y + 10, x + w + 2, y + h + 10), 26, 18)
    draw = ImageDraw.Draw(board)
    rounded_rect(draw, (x, y, x + w, y + h), 24, PANEL, PANEL_BORDER, 2)
    draw.rounded_rectangle((x + 24, y + 22, x + 30, y + 58), radius=3, fill=accent)
    draw.text((x + 42, y + 12), title, font=font(FONT_BANGERS, 42), fill=CREAM)
    draw.text((x + 28, y + 58), subtitle, font=font(FONT_RUSSO, 14), fill=accent)
    if right_note:
        draw.text((x + w - 26, y + 28), right_note, font=font(FONT_RUSSO, 13), fill=MUTED, anchor="ra")
    draw.line((x + 24, y + 82, x + w - 24, y + 82), fill=PANEL_BORDER, width=2)
    return board


def draw_art(draw: ImageDraw.ImageDraw, board: Image.Image, path: Path, box: tuple[int, int, int, int],
             radius: int, accent: tuple[int, int, int], border: int = 3, shadow: bool = True) -> None:
    x0, y0, x1, y1 = box
    if shadow:
        layer = Image.new("RGBA", board.size, (0, 0, 0, 0))
        ImageDraw.Draw(layer).rounded_rectangle((x0, y0 + 5, x1, y1 + 5), radius=radius + 2, fill=(0, 0, 0, 125))
        board.alpha_composite(layer.filter(ImageFilter.GaussianBlur(8)))
        draw = ImageDraw.Draw(board)
    rounded_rect(draw, (x0 - border, y0 - border, x1 + border, y1 + border), radius + 2, accent, accent, 1)
    art = rounded_image(Image.open(path), (x1 - x0, y1 - y0), radius)
    board.alpha_composite(art, (x0, y0))


def draw_header(board: Image.Image) -> None:
    draw = ImageDraw.Draw(board)
    kicker = "NEON RIVALS  //  PRODUCTION DESIGN  //  APPROVED PROTOTYPE 01"
    draw.text((56, 24), kicker, font=font(FONT_RUSSO, 18), fill=CYAN)

    f_logo = font(FONT_BANGERS, 112)
    x = 52
    draw.text((x + 3, 40), "VOLT", font=f_logo, fill=(0, 0, 0, 140))
    draw.text((x, 36), "VOLT", font=f_logo, fill=GOLD, stroke_width=2, stroke_fill=INK)
    x += int(text_w("VOLT", f_logo)) + 22
    draw.text((x + 3, 40), "LIVE WIRE", font=f_logo, fill=(0, 0, 0, 140))
    draw.text((x, 36), "LIVE WIRE", font=f_logo, fill=CREAM, stroke_width=2, stroke_fill=INK)
    x += int(text_w("LIVE WIRE", f_logo)) + 28

    f_tag = font(FONT_BANGERS, 46)
    draw.text((x, 66), "PRODUCTION MODEL SHEET", font=f_tag, fill=CYAN_SOFT, stroke_width=1, stroke_fill=INK)

    # Right lock badge.
    bx0, by0, bx1, by1 = 1774, 44, 2352, 132
    rounded_rect(draw, (bx0, by0, bx1, by1), 18, (15, 22, 48), GOLD, 2)
    draw.text((bx0 + 24, by0 + 8), "DESIGN LOCK 1.0", font=font(FONT_BANGERS, 40), fill=GOLD)
    draw.text((bx0 + 26, by0 + 54), "NO CAPE  •  NO SPRITE FRAMES YET", font=font(FONT_RUSSO, 15), fill=CYAN_SOFT)
    draw.line((52, 158, W - 52, 158), fill=(38, 50, 96), width=2)


def draw_turnaround_panel(board: Image.Image) -> Image.Image:
    x, y, w, h = TURN_X, PANEL_Y1, TURN_W, PANEL_H1
    board = draw_panel(board, x, y, w, h, "TURNAROUND",
                       "FRONT  •  RIGHT-FACING SIDE  •  BACK  •  NEUTRAL STANCE", CYAN,
                       "3 VIEWS  •  ONE BASELINE")
    draw = ImageDraw.Draw(board)
    src = Image.open(SRC / "turnaround.png")
    img_h = 652
    img_w = round(img_h * src.width / src.height)
    ix = x + (w - img_w) // 2
    iy = y + 94
    draw_art(draw, board, SRC / "turnaround.png", (ix, iy, ix + img_w, iy + img_h), 18, GOLD, 3)
    draw = ImageDraw.Draw(board)

    # View captions under the figures (fractions measured from the source art).
    labels = [(0.176, "FRONT", GOLD), (0.478, "RIGHT-FACING SIDE", CYAN), (0.804, "BACK", GOLD)]
    cap_y = iy + img_h + 8
    for frac, label, col in labels:
        cx = int(ix + frac * img_w)
        draw.line((cx - 22, cap_y, cx + 22, cap_y), fill=col, width=3)
        draw.text((cx, cap_y + 8), label, font=font(FONT_RUSSO, 16), fill=CREAM, anchor="ma")
    return board


def draw_closeups_panel(board: Image.Image) -> Image.Image:
    x, y, w, h = CLOSE_X, PANEL_Y1, CLOSE_W, PANEL_H1
    board = draw_panel(board, x, y, w, h, "CLOSE-UPS", "MASK  •  EMBLEM  •  BELT  •  GEAR", GOLD, "DETAIL STUDIES")
    draw = ImageDraw.Draw(board)
    cell, gap_x, gap_y, label_block = 312, 22, 14, 26
    grid_w = cell * 2 + gap_x
    gx = x + (w - grid_w) // 2
    gy = y + 92
    for i, (fname, label, accent) in enumerate(CLOSEUPS):
        col, row = i % 2, i // 2
        cx = gx + col * (cell + gap_x)
        cy = gy + row * (cell + label_block + gap_y)
        draw_art(draw, board, SRC / fname, (cx, cy, cx + cell, cy + cell), 16, accent, 3)
        draw = ImageDraw.Draw(board)
        draw.ellipse((cx + 8, cy + cell + 11, cx + 14, cy + cell + 17), fill=accent)
        draw.text((cx + 22, cy + cell + 7), label, font=font(FONT_RUSSO, 14), fill=CREAM)
    return board


def draw_poses_panel(board: Image.Image) -> Image.Image:
    x, y, w, h = POSE_X, PANEL_Y2, POSE_W, PANEL_H2
    board = draw_panel(board, x, y, w, h, "TEST POSES",
                       "GUARD  •  SPOTLIGHT SPIN KICK (HK)  •  THUNDER UPPERCUT (DP)", CYAN,
                       "MOTION TESTS  •  NOT SPRITE FRAMES")
    col_gap = 16
    col_w = (w - 48 - col_gap * 2) // 3
    img_w, img_h = 276, 372
    img_y = y + 90
    for i, (fname, name, sub, accent, note) in enumerate(TEST_POSES):
        cx = x + 24 + i * (col_w + col_gap)
        ix = cx + (col_w - img_w) // 2
        draw = ImageDraw.Draw(board)
        draw_art(draw, board, SRC / fname, (ix, img_y, ix + img_w, img_y + img_h), 16, accent, 3)
        draw = ImageDraw.Draw(board)
        mid = cx + col_w // 2
        draw.text((mid, img_y + img_h + 9), name, font=font(FONT_BANGERS, 31), fill=CREAM, anchor="ma")
        draw.text((mid, img_y + img_h + 43), sub, font=font(FONT_RUSSO, 12), fill=accent, anchor="ma")
        draw.text((mid, img_y + img_h + 62), note, font=font(FONT_RUSSO, 12), fill=MUTED, anchor="ma")
    return board


def draw_palette_panel(board: Image.Image) -> Image.Image:
    x, y, w, h = PAL_X, PANEL_Y2, PAL_W, PANEL_H2
    board = draw_panel(board, x, y, w, h, "COLOR & RULES", "PRODUCTION PALETTE  •  FLAT TWO-TONE SHADING", GOLD, "12 SWATCHES")
    draw = ImageDraw.Draw(board)
    pad = 25
    gap = 8
    chip_w = (w - pad * 2 - gap * 5) // 6
    chip_x0 = x + pad
    row_y = [y + 94, y + 180]
    f_name = font(FONT_RUSSO, 10)
    f_hex = font(FONT_RUSSO, 11)
    for i, (name, hexcode, rgb) in enumerate(SWATCHES):
        row, col = i // 6, i % 6
        cx = chip_x0 + col * (chip_w + gap)
        cy = row_y[row]
        # contrast border for very dark / very light chips
        lum = 0.299 * rgb[0] + 0.587 * rgb[1] + 0.114 * rgb[2]
        border = (95, 108, 152) if lum < 60 else (60, 72, 112)
        rounded_rect(draw, (cx, cy, cx + chip_w, cy + 42), 9, rgb, border, 1)
        draw.text((cx + chip_w // 2, cy + 47), name, font=f_name, fill=CREAM, anchor="ma")
        draw.text((cx + chip_w // 2, cy + 61), hexcode, font=f_hex, fill=MUTED, anchor="ma")

    divider_y = y + 252
    draw.line((x + 24, divider_y, x + w - 24, divider_y), fill=PANEL_BORDER, width=1)
    draw.text((x + 26, divider_y + 12), "DESIGN RULES", font=font(FONT_RUSSO, 14), fill=CYAN)
    fy = divider_y + 36
    f_rule = font(FONT_RUSSO, 13)
    for rule in RULES:
        draw.ellipse((x + 28, fy + 5, x + 35, fy + 12), fill=GOLD)
        fy = draw_wrapped(draw, rule, f_rule, x + 46, fy, w - 72, (222, 228, 246), 18) + 6
    return board


def build_board() -> Image.Image:
    board = Image.new("RGB", (W, H), BG_TOP).convert("RGBA")
    grad = Image.new("RGB", (W, H))
    gd = ImageDraw.Draw(grad)
    for yy in range(H):
        t = yy / (H - 1)
        gd.line((0, yy, W, yy), fill=tuple(int(BG_TOP[i] + (BG_BOTTOM[i] - BG_TOP[i]) * t) for i in range(3)))
    board = grad.convert("RGBA")

    glow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    gdr = ImageDraw.Draw(glow)
    gdr.ellipse((180, 120, 1100, 1050), fill=(255, 190, 30, 34))
    gdr.ellipse((1280, 140, 2250, 1200), fill=(60, 190, 255, 30))
    board = Image.alpha_composite(board, glow.filter(ImageFilter.GaussianBlur(160)))

    lines = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ld = ImageDraw.Draw(lines)
    for xx in range(-H, W + H, 74):
        ld.line((xx, 0, xx + H * 0.45, H), fill=(255, 255, 255, 6), width=2)
    for yy in range(0, H, 72):
        ld.line((0, yy, W, yy), fill=(255, 255, 255, 4), width=1)
    board = Image.alpha_composite(board, lines)

    draw_header(board)
    board = draw_turnaround_panel(board)
    board = draw_closeups_panel(board)
    board = draw_poses_panel(board)
    board = draw_palette_panel(board)

    draw = ImageDraw.Draw(board)
    f_foot = font(FONT_RUSSO, 13)
    draw.text((52, H - 32), "PRODUCTION DESIGN ONLY  •  NO SPRITE FRAMES DRAWN  •  NO GAME FILES CHANGED", font=f_foot, fill=MUTED)
    draw.text((W - 52, H - 32), "NEON RIVALS // VOLT LIVE WIRE // MODEL SHEET v1.0", font=f_foot, fill=(124, 136, 178), anchor="ra")
    return board


def main() -> None:
    board = build_board()
    board.convert("RGB").save(OUT / "live_wire_model_sheet.png", "PNG")

    # Individual review cards cropped from the finished board.
    cards = {
        "live_wire_turnaround.png": (TURN_X, PANEL_Y1, TURN_X + TURN_W, PANEL_Y1 + PANEL_H1),
        "live_wire_closeups.png": (CLOSE_X, PANEL_Y1, CLOSE_X + CLOSE_W, PANEL_Y1 + PANEL_H1),
        "live_wire_test_poses.png": (POSE_X, PANEL_Y2, POSE_X + POSE_W, PANEL_Y2 + PANEL_H2),
        "live_wire_palette.png": (PAL_X, PANEL_Y2, PAL_X + PAL_W, PANEL_Y2 + PANEL_H2),
    }
    for name, box in cards.items():
        board.crop(box).convert("RGB").save(OUT / name, "PNG")

    for p in ["live_wire_model_sheet.png", *cards.keys()]:
        path = OUT / p
        with Image.open(path) as im:
            print(f"{p}: {im.size[0]}x{im.size[1]} {path.stat().st_size} bytes")


if __name__ == "__main__":
    main()
