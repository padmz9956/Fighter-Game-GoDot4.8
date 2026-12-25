#!/usr/bin/env python3
"""Build tests/titan_proof_sheet.png from gameplay screenshots, the portrait and
the character-select preview.

Run from the repository root after tests/gui_flow.tscn and tests/gui_titan_shots.tscn:
    python3 tools/make_titan_proof_sheet.py

Output: tests/titan_proof_sheet.png (1920x1200, 4x3 tiles of 480x400).
To cover another fighter, copy this script and change the tile list.
"""
from PIL import Image, ImageDraw, ImageFont

W, H = 480, 400
# (label, screenshot path, crop box); 960x540 battle shots use (150, 30, 830, 596).
tiles = [
    ("Portrait", "assets/portraits/titan.jpg", (0, 64, 768, 704)),
    ("Character select preview", "tests/select_arcade_titan.png", (880, 180, 1260, 660)),
    ("Battle idle", "tests/titan_20_live_idle.png", (150, 30, 830, 596)),
    ("Battle heavy straight", "tests/titan_07_straight.png", (150, 30, 830, 596)),
    ("Battle high kick", "tests/titan_08_hk.png", (150, 30, 830, 596)),
    ("Battle crouch hit", "tests/titan_15b_hit_crouch.png", (150, 30, 830, 596)),
    ("Battle light punch", "tests/titan_06_jab.png", (150, 30, 830, 596)),
    ("Battle special (Atlas Quake)", "tests/titan_11_fireball.png", (150, 30, 830, 596)),
    ("Battle rising uppercut (Mountain Breaker)", "tests/titan_12_dp.png", (150, 30, 830, 596)),
    ("Battle super", "tests/titan_14_super_cast.png", (150, 30, 830, 596)),
    ("Battle sweep", "tests/titan_09_chk.png", (150, 30, 830, 596)),
    ("Battle KO", "tests/titan_17_ko.png", (150, 30, 830, 596)),
]
sheet = Image.new("RGB", (W * 4, H * 3), (12, 12, 18))
font = ImageFont.load_default(size=14)
for i, (label, path, box) in enumerate(tiles):
    im = Image.open(path).convert("RGB").crop(box).resize((W, H), Image.LANCZOS)
    x, y = (i % 4) * W, (i // 4) * H
    sheet.paste(im, (x, y))
    d = ImageDraw.Draw(sheet)
    tw = int(d.textlength(label, font=font))
    d.rectangle([x, y, x + tw + 12, y + 20], fill=(8, 8, 14))
    d.text((x + 6, y + 2), label, font=font, fill=(245, 205, 85))
sheet.save("tests/titan_proof_sheet.png")
print("proof sheet saved", sheet.size)
