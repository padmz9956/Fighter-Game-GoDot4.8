#!/usr/bin/env python3
"""Build the Volt redesign review cards and comparison board.

Inputs and outputs live in this folder so the review pack is self-contained:
  live_wire_final.png, high_voltage_final.png, current_volt_reference.jpg
Fonts are read from the project's assets/fonts folder.
"""
from __future__ import annotations

from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter, ImageFont

OUT = Path(__file__).resolve().parent
ROOT = OUT.parents[2]
FONT_BANGERS = ROOT / "assets" / "fonts" / "Bangers-Regular.ttf"
FONT_RUSSO = ROOT / "assets" / "fonts" / "RussoOne-Regular.ttf"

W, H = 1600, 900
BG_TOP = (15, 20, 46)
BG_BOTTOM = (7, 10, 25)
PANEL = (19, 26, 54)
PANEL_BORDER = (48, 62, 116)
GOLD = (255, 210, 31)
GOLD_SOFT = (255, 228, 110)
CYAN = (79, 216, 255)
CYAN_SOFT = (164, 238, 255)
CREAM = (255, 243, 214)
MUTED = (168, 179, 214)
ORANGE = (255, 138, 31)
INK = (13, 16, 34)

PANEL_Y, PANEL_H, PANEL_W = 140, 730, 748
ART_W, ART_H, ART_DY = 416, 560, 148

PROTOTYPES = [
    {
        "index": "PROTOTYPE 01",
        "name": "LIVE WIRE",
        "tag": "THE CLASSIC SHOWMAN",
        "accent": GOLD,
        "accent_soft": GOLD_SOFT,
        "image": OUT / "live_wire_final.png",
        "card": OUT / "volt_prototype_01_livewire.png",
        "look": [
            "Open-jaw navy cowl with white lenses, silver high-top fade and full grin.",
            "Warm gold bodysuit, navy side panels, cyan piping and matching cuffs.",
            "Cyan chest bolt, slim bolt belt, full gloves and tall navy hero boots.",
        ],
        "best_for": "A friendly, classic hero who keeps Volt's face and showman grin.",
        "trade_off": "Open mouth by design; closest to a classic comic speedster.",
        "pill": ["SAFER PICK", "MOST VOLT IDENTITY"],
        "x": 40,
    },
    {
        "index": "PROTOTYPE 02",
        "name": "HIGH VOLTAGE",
        "tag": "THE FULL-MASK SHOWMAN",
        "accent": CYAN,
        "accent_soft": CYAN_SOFT,
        "image": OUT / "high_voltage_final.png",
        "card": OUT / "volt_prototype_02_highvoltage.png",
        "look": [
            "Full-face navy mask with cyan lightning eyes and silver swept-up crest.",
            "Gold chest, cyan ribs and large gold thigh bolts on a dark navy suit.",
            "Asymmetric cyan hip slash; minimal silver trim and no exposed skin.",
        ],
        "best_for": "A bold, mysterious showman with the strongest hero silhouette.",
        "trade_off": "Hides his grin; simplify the hip slash for small sprites.",
        "pill": ["BOLDER PICK", "STRONGEST SILHOUETTE"],
        "x": 812,
    },
]

TEXT_PROBE = ImageDraw.Draw(Image.new("RGB", (8, 8)))


def font(path: Path, size: int) -> ImageFont.FreeTypeFont:
    return ImageFont.truetype(str(path), size)


def wrap_lines(text: str, fnt: ImageFont.FreeTypeFont, max_width: int) -> list[str]:
    lines: list[str] = []
    current = ""
    for word in text.split():
        trial = word if not current else f"{current} {word}"
        if TEXT_PROBE.textlength(trial, font=fnt) <= max_width:
            current = trial
        else:
            if current:
                lines.append(current)
            current = word
    if current:
        lines.append(current)
    return lines


def gradient_bg(top: tuple[int, int, int], bottom: tuple[int, int, int]) -> Image.Image:
    img = Image.new("RGB", (W, H))
    d = ImageDraw.Draw(img)
    for y in range(H):
        t = y / (H - 1)
        d.line((0, y, W, y), fill=tuple(int(top[i] + (bottom[i] - top[i]) * t) for i in range(3)))
    return img


def rounded_image(src: Image.Image, size: tuple[int, int], radius: int) -> Image.Image:
    img = src.convert("RGB").resize(size, Image.Resampling.LANCZOS)
    mask = Image.new("L", size, 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, size[0] - 1, size[1] - 1), radius=radius, fill=255)
    out = Image.new("RGBA", size, (0, 0, 0, 0))
    out.paste(img, (0, 0), mask)
    return out


def soft_shadow(board: Image.Image, box: tuple[int, int, int, int], radius: int, blur: int) -> Image.Image:
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(layer).rounded_rectangle(box, radius=radius, fill=(0, 0, 0, 155))
    return Image.alpha_composite(board, layer.filter(ImageFilter.GaussianBlur(blur)))


def draw_wrapped(
    draw: ImageDraw.ImageDraw,
    text: str,
    fnt: ImageFont.FreeTypeFont,
    x: int,
    y: int,
    max_width: int,
    fill: tuple[int, int, int],
    line_h: int,
) -> int:
    for line in wrap_lines(text, fnt, max_width):
        draw.text((x, y), line, font=fnt, fill=fill)
        y += line_h
    return y


def draw_bullets(
    draw: ImageDraw.ImageDraw,
    items: list[str],
    fnt: ImageFont.FreeTypeFont,
    x: int,
    y: int,
    max_width: int,
    accent: tuple[int, int, int],
    fill: tuple[int, int, int],
    line_h: int,
    gap: int = 12,
) -> int:
    indent = 18
    for item in items:
        draw.ellipse((x + 2, y + 7, x + 9, y + 14), fill=accent)
        y = draw_wrapped(draw, item, fnt, x + indent, y, max_width - indent, fill, line_h)
        y += gap
    return y


def draw_header(board: Image.Image) -> None:
    draw = ImageDraw.Draw(board)
    f_kicker = font(FONT_RUSSO, 16)
    f_logo = font(FONT_BANGERS, 92)
    f_header = font(FONT_BANGERS, 50)
    f_tiny = font(FONT_RUSSO, 13)
    f_tiny2 = font(FONT_RUSSO, 12)

    draw.text((48, 24), "NEON RIVALS  //  CHARACTER DESIGN REVIEW", font=f_kicker, fill=CYAN)
    draw.text((47, 38), "VOLT", font=f_logo, fill=(0, 0, 0, 130))
    draw.text((44, 34), "VOLT", font=f_logo, fill=GOLD, stroke_width=2, stroke_fill=INK)
    header_x = int(44 + draw.textlength("VOLT", font=f_logo) + 22)
    draw.text((header_x + 2, 58), "SUPERHERO REDESIGN", font=f_header, fill=(0, 0, 0, 120))
    draw.text((header_x, 56), "SUPERHERO REDESIGN", font=f_header, fill=CREAM, stroke_width=1, stroke_fill=INK)
    note_x = int(header_x + draw.textlength("SUPERHERO REDESIGN", font=f_header) + 26)
    draw.rounded_rectangle((note_x, 66, note_x + 284, 102), radius=18, fill=(19, 26, 54, 255), outline=(48, 62, 116, 255), width=2)
    draw.text((note_x + 16, 76), "FULL BODYSUIT  •  MASK  •  NO CAPE", font=f_tiny, fill=CYAN_SOFT)

    # Original street-kickboxer Volt thumbnail (before the redesign) for comparison.
    thumb = rounded_image(Image.open(OUT / "current_volt_reference.jpg"), (70, 70), 14)
    tx, ty = W - 48 - 70, 22
    draw.rounded_rectangle((tx - 3, ty - 3, tx + 73, ty + 73), radius=16, fill=GOLD)
    board.alpha_composite(thumb, (tx, ty))
    draw.text((tx - 14, ty + 8), "ORIGINAL VOLT", font=f_tiny2, fill=MUTED, anchor="ra")
    draw.text((tx - 14, ty + 27), "OLD LOOK", font=f_tiny2, fill=(124, 136, 178), anchor="ra")
    draw.text((tx - 14, ty + 46), "FOR COMPARISON", font=f_tiny2, fill=(124, 136, 178), anchor="ra")


def draw_panel(board: Image.Image, proto: dict) -> Image.Image:
    px = proto["x"]
    accent = proto["accent"]

    board = soft_shadow(board, (px + 2, PANEL_Y + 10, px + PANEL_W + 2, PANEL_Y + PANEL_H + 10), 26, 18)
    draw = ImageDraw.Draw(board)
    draw.rounded_rectangle((px, PANEL_Y, px + PANEL_W, PANEL_Y + PANEL_H), radius=24, fill=PANEL + (255,), outline=PANEL_BORDER + (255,), width=2)
    draw.rounded_rectangle((px + 24, PANEL_Y + 24, px + 30, PANEL_Y + 56), radius=3, fill=accent)

    draw.text((px + 42, PANEL_Y + 22), proto["index"], font=font(FONT_RUSSO, 18), fill=accent)
    draw.text((px + 24, PANEL_Y + 46), proto["name"], font=font(FONT_BANGERS, 56), fill=CREAM, stroke_width=1, stroke_fill=INK)
    draw.text((px + 27, PANEL_Y + 106), proto["tag"], font=font(FONT_RUSSO, 15), fill=MUTED)
    draw.line((px + 24, PANEL_Y + 131, px + PANEL_W - 24, PANEL_Y + 131), fill=PANEL_BORDER + (255,), width=2)

    ax, ay = px + 24, PANEL_Y + ART_DY
    board = soft_shadow(board, (ax - 2, ay + 8, ax + ART_W + 2, ay + ART_H + 8), 22, 14)
    draw = ImageDraw.Draw(board)
    draw.rounded_rectangle((ax - 3, ay - 3, ax + ART_W + 3, ay + ART_H + 3), radius=20, fill=accent)
    board.alpha_composite(rounded_image(Image.open(proto["image"]), (ART_W, ART_H), 17), (ax, ay))

    tx0 = ax + ART_W + 24
    col_w = px + PANEL_W - 24 - tx0
    ty0 = ay + 6
    draw = ImageDraw.Draw(board)

    draw.text((tx0, ty0), "THE LOOK", font=font(FONT_RUSSO, 14), fill=accent)
    ty0 += 26
    ty0 = draw_bullets(draw, proto["look"], font(FONT_RUSSO, 16), tx0, ty0, col_w, accent, CREAM, 21, gap=12)

    ty0 += 8
    draw.line((tx0, ty0, tx0 + col_w, ty0), fill=PANEL_BORDER + (255,), width=1)
    ty0 += 16

    draw.text((tx0, ty0), "BEST FOR", font=font(FONT_RUSSO, 14), fill=accent)
    ty0 = draw_wrapped(draw, proto["best_for"], font(FONT_RUSSO, 15), tx0, ty0 + 25, col_w, MUTED, 20)

    draw.text((tx0, ty0 + 16), "TRADE-OFF", font=font(FONT_RUSSO, 14), fill=ORANGE)
    draw_wrapped(draw, proto["trade_off"], font(FONT_RUSSO, 15), tx0, ty0 + 41, col_w, MUTED, 20)

    pill_y = PANEL_Y + PANEL_H - 24 - 62
    draw.rounded_rectangle((tx0, pill_y, tx0 + col_w, pill_y + 62), radius=14, fill=(11, 14, 30, 255), outline=accent, width=2)
    draw.text((tx0 + 14, pill_y + 9), proto["pill"][0], font=font(FONT_RUSSO, 13), fill=accent)
    draw.text((tx0 + 14, pill_y + 31), proto["pill"][1], font=font(FONT_RUSSO, 15), fill=CREAM)
    return board


def build_board() -> Image.Image:
    board = gradient_bg(BG_TOP, BG_BOTTOM).convert("RGBA")

    glow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    gd.ellipse((180, 120, 860, 880), fill=(255, 190, 30, 42))
    gd.ellipse((860, 120, 1480, 880), fill=(60, 190, 255, 40))
    board = Image.alpha_composite(board, glow.filter(ImageFilter.GaussianBlur(150)))

    lines = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ld = ImageDraw.Draw(lines)
    for x in range(-H, W + H, 58):
        ld.line((x, 0, x + H * 0.45, H), fill=(255, 255, 255, 7), width=2)
    for y in range(0, H, 60):
        ld.line((0, y, W, y), fill=(255, 255, 255, 5), width=1)
    board = Image.alpha_composite(board, lines)

    draw_header(board)
    for proto in PROTOTYPES:
        board = draw_panel(board, proto)

    draw = ImageDraw.Draw(board)
    f_tiny = font(FONT_RUSSO, 13)
    draw.text((48, H - 26), "PROTOTYPE PACK  •  LIVE WIRE IS THE IMPLEMENTED LOOK", font=f_tiny, fill=MUTED)
    draw.text((W - 48, H - 26), "NEON RIVALS // VOLT REDESIGN // REVIEW SHEET", font=f_tiny, fill=(124, 136, 178), anchor="ra")
    return board


def export_cards(board: Image.Image) -> None:
    for proto in PROTOTYPES:
        px = proto["x"]
        board.crop((px, PANEL_Y, px + PANEL_W, PANEL_Y + PANEL_H)).convert("RGB").save(proto["card"], "PNG")


def main() -> None:
    board = build_board()
    board.convert("RGB").save(OUT / "volt_prototypes_review.png", "PNG")
    export_cards(board)
    for name in ("volt_prototypes_review.png", "volt_prototype_01_livewire.png", "volt_prototype_02_highvoltage.png"):
        path = OUT / name
        with Image.open(path) as im:
            print(f"{name}: {im.size[0]}x{im.size[1]} {path.stat().st_size} bytes")


if __name__ == "__main__":
    main()
