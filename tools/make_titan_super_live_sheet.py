#!/usr/bin/env python3
"""Build tests/titan_super_live_sheet.png from the live-battle super capture.

Run from the repository root after tests/gui_titan_super_live.tscn:
    python3 tools/make_titan_super_live_sheet.py

Reads tests/titan_super_live_0..3.png and .tools/titan_super_live.json.
Output: tests/titan_super_live_sheet.png (2x2 full 960x540 frames with captions).
"""
import json
import os

from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LOG = os.path.join(ROOT, '.tools', 'titan_super_live.json')
OUT = os.path.join(ROOT, 'tests', 'titan_super_live_sheet.png')
LABELS = ['1/4  Guard', '2/4  Deep charge', '3/4  Coil', '4/4  Palm blast + quake']
W, H, BAR = 960, 540, 36

with open(LOG, encoding='utf-8') as f:
    log = json.load(f)
frames = log.get('frames', [])
if len(frames) != 4:
    raise SystemExit(f'expected 4 captured frames in {LOG}, got {len(frames)}')

sheet = Image.new('RGB', (W * 2, (H + BAR) * 2), (10, 10, 16))
d = ImageDraw.Draw(sheet)
font = ImageFont.load_default(size=22)
for i, fr in enumerate(frames):
    path = os.path.join(ROOT, 'tests', f'titan_super_live_{i}.png')
    im = Image.open(path).convert('RGB')
    if im.size != (W, H):
        raise SystemExit(f'{path} is {im.size}, expected {(W, H)}')
    x = (i % 2) * W
    y = (i // 2) * (H + BAR)
    d.rectangle([x, y, x + W, y + BAR], fill=(15, 18, 34))
    d.rectangle([x + 12, y + 7, x + 20, y + 29], fill=(47, 230, 216))
    t = float(fr.get('elapsed_from_freeze_end', 0.0))
    proj = fr.get('projectiles', [])
    if proj:
        extra = 'quake spawned at x=%.0f, age=%.2fs' % (proj[0]['x'], proj[0]['age'])
    else:
        extra = 'no blast yet'
    txt = '%s   +%.2f s   (%s)' % (LABELS[i], t, extra)
    d.text((x + 32, y + 5), txt, font=font, fill=(245, 240, 220))
    sheet.paste(im, (x, y + BAR))

sheet.save(OUT)
print('live super sheet saved', sheet.size)
