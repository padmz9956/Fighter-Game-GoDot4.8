"""Sprite builder config for Kaito.

Run from the repository root:
    python3 tools/make_sprites.py tools/sprite_configs/kaito.py

This file is the template for a new character: copy it to
tools/sprite_configs/<id>.py, then change the paths, strips, scale table and
animation table. The shared pipeline lives in tools/make_sprites.py.
"""
from collections import deque

import numpy as np
from PIL import Image, ImageFilter


# ---------------------------------------------------------------------------
# Kaito-only special cut for the raw 'lk' strip
# ---------------------------------------------------------------------------
def lk_kick_pose(raw, tools):
    """Isolate the extended-kick figure from the raw 'lk' strip.

    In that strip frame 2's kicking leg crosses frame 3's raised leg; the
    kicking foot is drawn in front with its own ink outline. We flood the
    neighbouring leg interior, erase it (plus its shared outline ring) and trim
    the small pant nub left above the kicking foot.
    """
    arr = np.asarray(raw).astype(np.int32)
    rgb = arr[:, :, :3]
    alpha = arr[:, :, 3]
    lum = rgb.max(axis=2)
    h, w = alpha.shape
    barrier = (alpha > 40) & (lum < 110)
    allowed = (alpha > 16) & ~barrier
    seeds = [(190, 900), (190, 930), (200, 960), (250, 1000), (130, 800), (160, 850)]
    seen = np.zeros((h, w), dtype=bool)
    dq = deque()
    for sy, sx in seeds:
        if 0 <= sy < h and 0 <= sx < w and allowed[sy, sx] and not seen[sy, sx]:
            seen[sy, sx] = True
            dq.append((sy, sx))
    x_limit = min(w, 1045)
    while dq:
        y, x = dq.popleft()
        for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            ny, nx = y + dy, x + dx
            if 0 <= ny < h and 0 <= nx < x_limit and allowed[ny, nx] and not seen[ny, nx]:
                seen[ny, nx] = True
                dq.append((ny, nx))
    grow = np.asarray(Image.fromarray((seen * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(7))) > 0
    keep = (alpha > 16) & ~grow
    keep[:, :470] = False
    keep[:, 1010:] = False
    # Drop the diagonal pant nub above the toes.
    xs = np.arange(w)[None, :]
    ys = np.arange(h)[:, None]
    nub = (xs >= 915) & (xs <= 984) & (ys < 0.5 * (xs - 900) + 168)
    keep &= ~nub
    # Keep the largest connected piece only.
    out = np.zeros((h, w), dtype=bool)
    comps = tools.components(keep, diagonal=True)
    if comps:
        out[comps[0]] = True
    a = arr.copy()
    a[~out, 3] = 0
    return tools.bbox_crop(Image.fromarray(a.astype(np.uint8), 'RGBA'))


def split_lk(raw, tools):
    """Stance, then the special kick cut (frame 3 reuses the stance)."""
    comps = tools.split_components(raw)
    return [comps[0], lk_kick_pose(raw, tools)]


# ---------------------------------------------------------------------------
# Animation table and scale table (pixels per raw pixel)
# ---------------------------------------------------------------------------
SCALE = {
    'idle': 352.0 / 614.0, 'walk_f': 350.0 / 585.0, 'crouch': 300.0 / 938.0,
    'block_crouch': 300.0 / 933.0, 'block': 346.0 / 752.0, 'hit': 346.0 / 754.0,
    'jump': 338.0 / 716.0, 'knockdown': 330.0 / 431.0, 'getup': 336.0 / 728.0,
    'win': 360.0 / 761.0, 'jab': 350.0 / 670.0, 'straight2': 350.0 / 650.0,
    'hit_crouch': 300.0 / 648.0,
    'lk': 350.0 / 659.0, 'hk': 350.0 / 626.0, 'clp': 298.0 / 646.0,
    'chp': 354.0 / 584.0, 'clk': 0.59, 'chk': 0.55, 'alp': 0.49, 'ahp': 0.54,
    'alk': 0.425, 'ahk': 0.54, 'fireball': 350.0 / 645.0, 'dp': 358.0 / 662.0,
    'super': 350.0 / 675.0,
}
# Per-frame multiplier when a pose in a strip was drawn off-model (tucked air
# frame of the 'alk' strip); keeps body size steady from frame to frame.
FRAME_SCALE_MUL = {('alk', 0): 1.22}
FALLBACK_ANCHOR = {'knockdown': 'center'}

# (name, [(source, pose index), ...], fps, loop)
ANIMS = [
    ('idle', [('idle', 0), ('idle', 1), ('idle', 2), ('idle', 3)], 6.0, True),
    ('intro', [('idle', 0), ('idle', 1), ('idle', 2), ('idle', 3)], 6.0, True),
    ('walk_f', [('walk_f', 0), ('walk_f', 1), ('walk_f', 2)], 8.0, True),
    ('walk_b', [('walk_f', 2), ('walk_f', 1), ('walk_f', 0)], 8.0, True),
    ('crouch', [('crouch', 0)], 1.0, True),
    ('jump', [('jump', 0), ('jump', 1)], 7.0, True),
    ('fall', [('jump', 1)], 7.0, True),
    ('land', [('jump', 1), ('crouch', 0)], 12.0, False),
    ('block', [('block', 0), ('block', 1)], 5.0, True),
    ('block_crouch', [('block_crouch', 0)], 1.0, True),
    ('hit', [('hit', 0), ('hit', 1)], 10.0, False),
    ('hit_crouch', [('hit_crouch', 0), ('hit_crouch', 1)], 10.0, False),
    ('knockdown', [('knockdown', 0), ('knockdown', 1), ('knockdown', 2)], 4.5, False),
    ('getup', [('getup', 0), ('getup', 1)], 7.0, False),
    ('ko', [('knockdown', 2)], 1.0, False),
    ('win', [('win', 0), ('win', 1)], 4.0, True),
    ('jab', [('jab', 0), ('jab', 1), ('jab', 2)], 14.0, False),
    ('straight', [('straight2', 0), ('straight2', 1), ('straight2', 2)], 10.0, False),
    ('lk', [('lk', 0), ('lk', 1), ('lk', 0)], 9.0, False),
    ('hk', [('hk', 0), ('hk', 1), ('hk', 2)], 7.0, False),
    ('clp', [('clp', 0), ('clp', 1)], 9.0, False),
    ('chp', [('chp', 0), ('chp', 1), ('chp', 2)], 8.0, False),
    ('clk', [('clk', 0), ('clk', 1), ('clk', 2)], 9.0, False),
    ('chk', [('chk', 0), ('chk', 1), ('chk', 2)], 8.0, False),
    ('alp', [('alp', 0), ('alp', 1)], 12.0, False),
    ('ahp', [('ahp', 0), ('ahp', 1), ('ahp', 1)], 9.0, False),
    ('alk', [('alk', 0), ('alk', 1)], 10.0, False),
    ('ahk', [('ahk', 0), ('ahk', 1), ('ahk', 2)], 9.0, False),
    ('fireball', [('fireball', 0), ('fireball', 1), ('fireball', 2)], 8.0, False),
    ('dp', [('dp', 0), ('dp', 1), ('dp', 2)], 9.0, False),
    ('super', [('super', 0), ('super', 1), ('super', 2), ('super', 3)], 9.0, False),
]


# ---------------------------------------------------------------------------
# Per-character config read by tools/make_sprites.py
# ---------------------------------------------------------------------------
CONFIG = {
    'id': 'kaito',
    # Kaito keeps its raw strips and review pages in .tools/sprites. The output folder and
    # file names (assets/fighters/kaito, kaito_sheet.png, kaito_manifest.json,
    # review_page_%d.png) come from the defaults for 'id'.
    'raw_dir': '.tools/sprites/raw',
    'review_dir': '.tools/sprites',
    # Strip -> split rule. 'raw' = JPG name when it differs from the strip name;
    # 'dust' removes the drawn yellow dust glow; 'hard_split' cuts touching poses.
    'strips': {
        'idle': {'split': 'components'},
        'walk_f': {'split': 'components'},
        'crouch': {'split': 'components', 'raw': 'crouch2'},
        'block_crouch': {'split': 'components', 'raw': 'block_crouch2'},
        'jump': {'split': 'components'},
        'block': {'split': 'components'},
        'hit': {'split': 'components'},
        'hit_crouch': {'split': 'gaps', 'count': 2},
        'knockdown': {'split': 'gaps', 'count': 3, 'dust': True},
        'getup': {'split': 'components'},
        'win': {'split': 'components'},
        'jab': {'split': 'gaps', 'count': 3},
        'straight2': {'split': 'components'},
        'lk': {'split': split_lk},
        'hk': {'split': 'components'},
        'clp': {'split': 'components'},
        'chp': {'split': 'components'},
        'clk': {'split': 'gaps', 'count': 3},
        'chk': {'split': 'gaps', 'count': 3},
        'alp': {'split': 'gaps', 'count': 2},
        'ahp': {'split': 'gaps', 'count': 3},
        'alk': {'split': 'gaps', 'count': 2},
        'ahk': {'split': 'gaps', 'count': 3},
        'fireball': {'split': 'components'},
        'dp': {'split': 'gaps', 'count': 3},
        'super': {'split': 'components', 'hard_split': {2: (0.35, 0.60)}},
    },
    'scale': SCALE,
    'frame_scale_mul': FRAME_SCALE_MUL,
    'fallback_anchor': FALLBACK_ANCHOR,
    'anims': ANIMS,
}
