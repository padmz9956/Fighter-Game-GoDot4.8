#!/usr/bin/env python3
"""Build the Volt in-game proof sheet from gameplay screenshots.

Run from the repository root after tests/gui_volt_shots.tscn:
    python3 tools/make_volt_proof_sheet.py

Reads the 960x540 battle shots and the 1280x720 select preview in tests/.
Outputs:
    tests/volt_proof_sheet.png (1920x1200, 4x3 tiles of 480x400)
    docs/design/volt/movement_strip/g4_ingame_proof_sheet.png (same image)
"""
import os
import shutil

from PIL import Image, ImageDraw, ImageFont

W, H = 480, 400
BATTLE_CROP = (150, 30, 830, 596)
SELECT_CROP = (880, 180, 1260, 660)
tiles = [
    ("Portrait", "assets/portraits/volt.jpg", (0, 64, 768, 704)),
    ("Character select preview", "tests/volt_select.png", SELECT_CROP),
    ("Battle idle (live _process)", "tests/volt_34_live_idle.png", BATTLE_CROP),
    ("Battle Buzzer Jab (LP, pose 2)", "tests/volt_17_jab.png", BATTLE_CROP),
    ("Battle Live-Wire Cross (HP, pose 2)", "tests/volt_18_straight.png", BATTLE_CROP),
    ("Battle Spotlight Spin Kick (HK, pose 2)", "tests/volt_20_hk.png", BATTLE_CROP),
    ("Battle Breakdance Sweep (CHK, pose 2)", "tests/volt_24_chk.png", BATTLE_CROP),
    ("Battle Flying Axe Chop (air HK, pose 2)", "tests/volt_28_ahk.png", BATTLE_CROP),
    ("Battle ARC BOLT (fireball pose 2 + bolt)", "tests/volt_29_fireball.png", BATTLE_CROP),
    ("Battle THUNDER UPPERCUT (dp pose 2 + hitbox)", "tests/volt_30_dp.png", BATTLE_CROP),
    ("Battle THUNDER CHAIN (storm spawn on pose 2)", "tests/volt_32_super_spawn.png", BATTLE_CROP),
    ("Mirror match tint (Volt vs Volt)", "tests/volt_mirror.png", BATTLE_CROP),
]
root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sheet = Image.new("RGB", (W * 4, H * 3), (12, 12, 18))
font = ImageFont.load_default(size=14)
for i, (label, rel, crop) in enumerate(tiles):
    path = os.path.join(root, rel)
    if not os.path.isfile(path):
        raise SystemExit(f"missing screenshot: {rel} (run tests/gui_volt_shots.tscn first)")
    im = Image.open(path).convert("RGB")
    tile = im.crop(crop).resize((W, H), Image.LANCZOS)
    x, y = (i % 4) * W, (i // 4) * H
    sheet.paste(tile, (x, y))
    d = ImageDraw.Draw(sheet)
    tw = int(d.textlength(label, font=font))
    d.rectangle([x, y, x + tw + 12, y + 20], fill=(8, 8, 14))
    d.text((x + 6, y + 2), label, font=font, fill=(245, 205, 85))
out_tests = os.path.join(root, "tests", "volt_proof_sheet.png")
sheet.save(out_tests)
out_docs = os.path.join(root, "docs", "design", "volt", "movement_strip", "g4_ingame_proof_sheet.png")
os.makedirs(os.path.dirname(out_docs), exist_ok=True)
shutil.copyfile(out_tests, out_docs)
print("proof sheet saved", sheet.size, "->", out_tests, "and", out_docs)
