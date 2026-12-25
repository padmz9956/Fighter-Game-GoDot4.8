"""Sprite builder config for Titan.

Run from the repository root:
    python3 tools/make_sprites.py tools/sprite_configs/titan.py

Built from the cyberpunk Titan portrait (assets/portraits/titan.jpg) and raw
pose strips in .tools/sprites/raw_titan/. The shared pipeline lives in
tools/make_sprites.py. Outputs go to assets/fighters/titan/ and review pages
to .tools/sprites/titan/.
"""
import numpy as np
from PIL import Image, ImageFilter

_INK = (14, 12, 15)


def _ink_pockets(pose, tools, close_px=3):
    """Paint narrow-mouthed see-through pockets with ink.

    A gap between tucked limbs can open to the background through a neck only a
    few raw pixels wide. After scaling that neck pinches closed and the gap turns
    into an enclosed hole in the cell. Close the mouth, flood the pocket and its
    neck with ink (same fix chroma_cutout applies to fully enclosed green gaps).
    """
    arr = np.asarray(pose).copy()
    opaque = arr[:, :, 3] > 16
    size = 2 * close_px + 1
    big = np.asarray(Image.fromarray((opaque * 255).astype(np.uint8))
                     .filter(ImageFilter.MaxFilter(size))) > 0
    closed = ~big
    inner = closed & ~tools.border_connected(closed, diagonal=False)
    if not inner.any():
        return pose
    clear = (~opaque).astype(np.uint8) * 255
    fill = inner.astype(np.uint8) * 255
    for _ in range(close_px + 2):
        grow = np.asarray(Image.fromarray(fill).filter(ImageFilter.MaxFilter(3))) > 0
        fill = np.where(grow & (clear > 0), 255, fill).astype(np.uint8)
    seed = fill > 0
    arr[seed, 0], arr[seed, 1], arr[seed, 2], arr[seed, 3] = (*_INK, 255)
    return Image.fromarray(arr, 'RGBA')


def split_titan(raw, tools):
    """Split a strip into its figures and seal pinched see-through pockets."""
    return [_ink_pockets(pose, tools) for pose in tools.split_components(raw)]


def split_alk(raw, tools):
    """Air light kick: the raw kick figure was drawn facing left; mirror it."""
    poses = split_titan(raw, tools)
    if len(poses) >= 2:
        poses[1] = poses[1].transpose(Image.FLIP_LEFT_RIGHT)
    return poses


def _split_touching_pair(poses, tools, band):
    """Cut two touching figures apart at the emptiest column in a fraction band."""
    if len(poses) == 2 and poses[1].width > poses[0].width * 1.6:
        left, right = tools.hard_split(poses[1], *band)
        return [poses[0], _ink_pockets(left, tools), _ink_pockets(right, tools)]
    return poses


def split_chk(raw, tools):
    """Sweep kick: the sweep pose's boot tip touches the recovery figure."""
    return _split_touching_pair(split_titan(raw, tools), tools, (0.40, 0.62))


def split_fireball(raw, tools):
    """Fireball: the two-handed thrust and its follow-through touch at the feet."""
    return _split_touching_pair(split_titan(raw, tools), tools, (0.42, 0.58))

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
    ('straight', [('straight', 0), ('straight', 1), ('straight', 2)], 10.0, False),
    ('lk', [('lk', 0), ('lk', 1), ('lk', 0)], 9.0, False),
    ('hk', [('hk', 0), ('hk', 1), ('hk', 2)], 7.0, False),
    ('clp', [('clp', 0), ('clp', 1)], 9.0, False),
    ('chp', [('chp', 0), ('chp', 1), ('chp', 2)], 8.0, False),
    ('clk', [('clk', 0), ('clk', 1), ('clk', 2)], 9.0, False),
    ('chk', [('chk', 0), ('chk', 1), ('chk', 2)], 8.0, False),
    ('alp', [('alp', 0), ('alp', 1)], 12.0, False),
    ('ahp', [('ahp', 0), ('ahp', 2), ('ahp', 2)], 9.0, False),
    ('alk', [('alk', 0), ('alk', 1)], 10.0, False),
    ('ahk', [('ahk', 0), ('ahk', 1), ('ahk', 2)], 9.0, False),
    ('fireball', [('fireball', 0), ('fireball', 1), ('fireball', 2)], 8.0, False),
    ('dp', [('dp', 0), ('dp', 1), ('dp', 1)], 9.0, False),
    ('super', [('super', 0), ('super', 1), ('super', 2), ('super', 3)], 9.0, False),
]

# Pixels per raw pixel: target cell height / raw pose height for that strip.
SCALE = {
    'idle': 352.0 / 569.0,
    'walk_f': 350.0 / 664.0,
    'crouch': 300.0 / 957.0,
    'block_crouch': 300.0 / 958.0,
    'block': 346.0 / 699.0,
    'hit': 346.0 / 688.0,
    'jump': 338.0 / 627.0,
    'getup': 336.0 / 632.0,
    'win': 360.0 / 704.0,
    'hit_crouch': 300.0 / 664.0,
    'knockdown': 360.0 / 625.0,
    'jab': 350.0 / 633.0,
    'straight': 350.0 / 618.0,
    'lk': 350.0 / 616.0,
    'hk': 350.0 / 629.0,
    'clp': 298.0 / 670.0,
    'chp': 353.0 / 687.0,
    'clk': 300.0 / 576.0,
    'chk': 235.0 / 403.0,
    'alp': 0.50,
    'ahp': 0.53,
    'alk': 0.46,
    'ahk': 0.54,
    'fireball': 350.0 / 632.0,
    'dp': 367.0 / 690.0,
    'super': 350.0 / 488.0,
}
# Per-frame multiplier for an off-model pose; empty until a strip needs one.
FRAME_SCALE_MUL = {}
# Knockdown lies flat: anchor on the body centre, not the feet.
FALLBACK_ANCHOR = {'knockdown': 'center'}

# Strip -> split rule. Every Titan strip came out as separate figures, so a
# component split plus the pocket seal is used everywhere.
STRIPS = {
    name: {'split': split_titan}
    for name in (
        'idle', 'walk_f', 'crouch', 'jump', 'block', 'block_crouch',
        'hit', 'hit_crouch', 'knockdown', 'getup', 'win',
        'jab', 'straight', 'lk', 'hk', 'clp', 'chp', 'clk', 'chk',
        'alp', 'ahp', 'alk', 'ahk', 'fireball', 'dp', 'super',
    )
}
STRIPS['alk'] = {'split': split_alk}
STRIPS['chk'] = {'split': split_chk}
STRIPS['fireball'] = {'split': split_fireball}

CONFIG = {
    'id': 'titan',
    # raw_dir, out_dir, sheet, manifest, review_dir and review_name come from
    # the defaults for id 'titan'.
    'strips': STRIPS,
    'scale': SCALE,
    'frame_scale_mul': FRAME_SCALE_MUL,
    'fallback_anchor': FALLBACK_ANCHOR,
    'anims': ANIMS,
}
