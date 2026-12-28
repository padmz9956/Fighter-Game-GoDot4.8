"""Shared Volt LIVE WIRE art helpers and approved Batch 0, Batch 1, Batch 2, Batch 3 and Batch 4 tables.

Single owner for:
- the pocket-seal split (`split_volt`)
- the approved G2 gold two-tone cleanup (`simplify_suit_gold`)
- the Batch 0 strip list, scale table, 16-clip animation table and knockdown
  center-anchor fallback
- the approved Batch 1 strip list, raw paths, scale table and 4-clip attack
  animation table
- the Batch 2 strip list, raw paths, scale table and 4-clip attack animation
  table (grounded normals)
- the Batch 3 strip list, raw paths, scale table, 4-clip attack animation
  table and center-anchor fallback (air normals)
- the Batch 4 strip list, raw paths, scale table and 3-clip attack animation
  table (specials and super, feet anchor)
- the size-normalization passes S1 and S2 per-pose frame_scale_mul tables
  (BATCH0/1/2/4 *_FRAME_SCALE_MUL, merged into ATTACK_FRAME_SCALE_MUL) that
  keep every clip at the idle (352 px) / crouch (300 px) character size
- the 31-clip plan list, the plan-ordered attack animation / strip / scale /
  fallback-anchor tables and the full 70-frame budget

Imported by the real builder config (tools/sprite_configs/volt.py) and
re-exported by the design-pack fit config
(docs/design/volt/movement_strip/fit_check_config.py).
"""
import numpy as np
from PIL import Image, ImageFilter
from scipy import ndimage as _ndi

_INK = (14, 12, 15)
GOLD_LIGHT = np.array([240, 177, 41], dtype=np.int16)
GOLD_SHADOW = np.array([198, 125, 12], dtype=np.int16)


def _ink_pockets(pose, tools, close_px=3):
    """Seal narrow-mouthed see-through pockets with ink (same idea as Titan)."""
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


def split_volt(raw, tools):
    """Split the strip into figures and seal pinched see-through pockets."""
    return [_ink_pockets(pose, tools) for pose in tools.split_components(raw)]


def simplify_suit_gold(cell):
    """Snap interior gold cloth to the two suit tones (approved G2 cleanup).

    Fully opaque gold-hue pixels at least one pixel inside any ink outline,
    transparent edge, navy/cyan panel or skin pixel are snapped to GOLD_LIGHT or
    GOLD_SHADOW, whichever is closer. Fold lines, ink outlines, other colours
    and alpha are untouched. Returns (Image, changed_pixel_count).
    """
    base = np.asarray(cell)
    arr = base.copy()
    r, g, b, a = [arr[:, :, i].astype(np.int16) for i in range(4)]
    goldish = ((a == 255) & (r >= 140) & (g >= 70) & (b <= 90)
               & (r - g >= 25) & (g - b >= 70))
    # Any pixel that is not opaque gold is an edge for the inset test.
    near_edge = _ndi.binary_dilation(~goldish, structure=np.ones((3, 3), bool), iterations=1)
    px = base[:, :, :3].astype(np.int16)
    dl = ((px - GOLD_LIGHT) ** 2).sum(axis=2)
    ds = ((px - GOLD_SHADOW) ** 2).sum(axis=2)
    snap = goldish & ~near_edge & (np.minimum(dl, ds) <= 95 ** 2)
    if not snap.any():
        return cell, 0
    arr[snap & (dl <= ds), :3] = GOLD_LIGHT.astype(np.uint8)
    arr[snap & (ds < dl), :3] = GOLD_SHADOW.astype(np.uint8)
    changed = int(np.any(base[:, :, :3] != arr[:, :, :3], axis=2).sum())
    if not np.array_equal(arr[:, :, 3], base[:, :, 3]):
        raise RuntimeError('suit cleanup must not change alpha')
    return Image.fromarray(arr, 'RGBA'), changed


# ---------------------------------------------------------------------------
# Approved Batch 0 data (movement and reactions: 11 strips, 24 frames, 16 clips)
# ---------------------------------------------------------------------------
BATCH0_STRIP_NAMES = (
    'idle', 'walk_f', 'crouch', 'jump', 'block', 'block_crouch',
    'hit', 'hit_crouch', 'knockdown', 'getup', 'win',
)

# (name, [(source, pose index), ...], fps, loop)
BATCH0_ANIMS = [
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
]

# Target cell height / measured raw pose height.
BATCH0_SCALE = {
    'idle': 352.0 / 657.0,
    'walk_f': 350.0 / 657.0,
    'crouch': 300.0 / 908.0,
    'jump': 338.0 / 750.0,
    'block': 346.0 / 729.0,
    'block_crouch': 300.0 / 916.0,
    'hit': 346.0 / 743.5,
    'hit_crouch': 300.0 / 698.5,
    'knockdown': 352.0 / 629.0,
    'getup': 336.0 / 738.0,
    'win': 360.0 / 733.0,
}

BATCH0_STRIPS = {name: {'split': split_volt} for name in BATCH0_STRIP_NAMES}
# Size-normalization passes S1 + S2 (playtest: sprites looked bigger/smaller from
# clip to clip). Per-pose multiplier on the strip scale, keyed by (strip, pose
# index), so the head and body keep the same size as idle. S1: win 363/360 ->
# 349/345 (big head), getup pose 1 336 -> 319. S2 (second live playtest: win and
# getup still read bulky, bigger head and shoulders than idle): win 349/346 ->
# 316/308 (head and shoulders down to the idle size), getup 271/319 -> 244/289.
BATCH0_FRAME_SCALE_MUL = {
    ('getup', 0): 0.90,
    ('getup', 1): 0.86,
    ('win', 0): 0.870,
    ('win', 1): 0.855,
}
BATCH0_FALLBACK_ANCHOR = {'knockdown': 'center'}

BATCH0_CLIPS = [entry[0] for entry in BATCH0_ANIMS]

# ---------------------------------------------------------------------------
# Approved Batch 1 data (signature attacks: 4 strips, 12 frames, 4 clips)
# G2 approved: cells, fit, skin/cowl, Jab arm gap and hitbox overlay checks
# pass; partial pose 2 limb overlaps reported (straight 59% glove, hk 19% boot,
# chk 79% boot with the toe 24 px inside the box edge after size-normalization
# pass S1; before S1: 78% and toe 22 px past the box edge).
# ---------------------------------------------------------------------------
BATCH1_STRIP_NAMES = ('jab', 'straight', 'hk', 'chk')

# Approved Batch 1 raw copies live in docs/design/volt/attack_strips/raw. The
# 'raw' path of each strip is relative to the config raw_dir
# (docs/design/volt/movement_strip/raw).
BATCH1_RAW = {
    name: '../../attack_strips/raw/%s' % name for name in BATCH1_STRIP_NAMES
}
BATCH1_STRIPS = {
    name: {'split': split_volt, 'raw': BATCH1_RAW[name]}
    for name in BATCH1_STRIP_NAMES
}

# Same fit scales as the approved Batch 1 G2 cells.
BATCH1_SCALE = {
    'jab': 350.0 / 660.0,
    'straight': 350.0 / 650.0,
    'hk': 0.605,
    'chk': 0.58,
}
# Size-normalization passes S1 + S2. S1: chk 213/292/253 -> 228/234/230 (pose 2
# was 1.24x pose 0 and its toe stood 22 px past the box edge). S2 (second live
# playtest: pose 1 read tiny, poses 0 and 2 stocky): chk 228/234/230 ->
# 209/292/245 with the raw-consistent per-pose scale, so all three sweep poses
# have the same head size (pose 0 x0.98, pose 1 x1.00, pose 2 x0.97).
BATCH1_FRAME_SCALE_MUL = {
    ('chk', 0): 0.98,
    ('chk', 1): 1.00,
    ('chk', 2): 0.97,
}
BATCH1_FALLBACK_ANCHOR = {}

# (name, [(source, pose index), ...], fps, loop) -- same fps and loop flags as
# Kaito and Titan; the game stretches timed moves to the state duration.
BATCH1_ANIMS = [
    ('jab', [('jab', 0), ('jab', 1), ('jab', 2)], 14.0, False),
    ('straight', [('straight', 0), ('straight', 1), ('straight', 2)], 10.0, False),
    ('hk', [('hk', 0), ('hk', 1), ('hk', 2)], 7.0, False),
    ('chk', [('chk', 0), ('chk', 1), ('chk', 2)], 8.0, False),
]
BATCH1_CLIPS = [entry[0] for entry in BATCH1_ANIMS]

# ---------------------------------------------------------------------------
# Batch 2 data (grounded normals: 4 strips, 12 frames, 4 clips)
# G2 checked: 12/12 cells pass against the live lk/clp/chp/clk hitboxes;
# partial pose 2 limb overlaps reported after size-normalization pass S1
# (lk 98% boot with heel 3 px below the box, chp 34% glove top, clk 83% boot
# with heel 19 px below the box; before S1: lk 85%, clk 62%). G2 fit retakes:
# lk pose 2 leg warp, chp pose 2 gap mouth.
# ---------------------------------------------------------------------------
BATCH2_STRIP_NAMES = ('lk', 'clp', 'chp', 'clk')

BATCH2_RAW = {
    name: '../../attack_strips/raw/%s' % name for name in BATCH2_STRIP_NAMES
}
BATCH2_STRIPS = {
    name: {'split': split_volt, 'raw': BATCH2_RAW[name]}
    for name in BATCH2_STRIP_NAMES
}

# Same fit scales as the Batch 2 G2 cells.
BATCH2_SCALE = {
    'lk': 350.0 / 652.0,
    'clp': 330.0 / 612.0,
    'chp': 370.0 / 637.0,
    'clk': 330.0 / 631.0,
}
# Size-normalization passes S1 + S2 (crouch poses). S1: chp 354/370/360 ->
# 300/370/349 (pose 0 was a giant), clk 322/325/330 -> 289/349/352 (standing
# flick was smaller than idle), clp 286/294/330 -> 295/294/351, lk 349/332/350 ->
# 349/345/350. S2 (second live playtest: chp pose 0 and 1 still read big, clp
# pose 2 stood up out of the crouch band): chp 300/370/349 -> 280/353/356 (pose 1
# shrunk to x0.955, the hitbox limit: the uppercut fist top stays inside the thin
# in-cell chp box bottom y96), clp pose 2 351 -> 306 (back in the 290-306 crouch
# band of the clip), clk unchanged.
BATCH2_FRAME_SCALE_MUL = {
    ('lk', 1): 1.04,
    ('clp', 0): 1.03,
    ('clp', 2): 0.93,
    ('chp', 0): 0.79,
    ('chp', 1): 0.955,
    ('chp', 2): 0.99,
    ('clk', 0): 0.90,
    ('clk', 1): 1.075,
    ('clk', 2): 1.066,
}
BATCH2_FALLBACK_ANCHOR = {}

# (name, [(source, pose index), ...], fps, loop) -- same fps and loop flags as
# Kaito and Titan; the game stretches timed moves to the state duration.
BATCH2_ANIMS = [
    ('lk', [('lk', 0), ('lk', 1), ('lk', 2)], 9.0, False),
    ('clp', [('clp', 0), ('clp', 1), ('clp', 2)], 9.0, False),
    ('chp', [('chp', 0), ('chp', 1), ('chp', 2)], 8.0, False),
    ('clk', [('clk', 0), ('clk', 1), ('clk', 2)], 9.0, False),
]
BATCH2_CLIPS = [entry[0] for entry in BATCH2_ANIMS]

# ---------------------------------------------------------------------------
# Batch 3 data (air normals: 4 strips, 12 frames, 4 clips)
# G2 checked: 12/12 cells pass against the live alp/ahp/alk/ahk hitboxes with
# the shared center anchor (pose bounding-box centre x=170, fallback_anchor 'center' like
# knockdown); all strike points and strike limbs sit in the boxes (alp 100%
# glove, ahp 100% fist, alk 99% boot, ahk 100% boot). G2 fit retakes: alk pose 2
# leg swung down 22.5 deg about the hip, ahk pose 2 new clean high side kick.
# ---------------------------------------------------------------------------
BATCH3_STRIP_NAMES = ('alp', 'ahp', 'alk', 'ahk')

BATCH3_RAW = {
    name: '../../attack_strips/raw/%s' % name for name in BATCH3_STRIP_NAMES
}
BATCH3_STRIPS = {
    name: {'split': split_volt, 'raw': BATCH3_RAW[name]}
    for name in BATCH3_STRIP_NAMES
}

# Same fit scales as the Batch 3 G2 cells.
BATCH3_SCALE = {
    'alp': 350.0 / 641.0,
    'ahp': 350.0 / 623.0,
    'alk': 350.0 / 629.0,
    'ahk': 350.0 / 634.0,
}
BATCH3_FRAME_SCALE_MUL = {}
# Air normals use the shared center anchor (pose bounding-box centre on x=170), like knockdown.
BATCH3_FALLBACK_ANCHOR = {name: 'center' for name in BATCH3_STRIP_NAMES}

# (name, [(source, pose index), ...], fps, loop) -- same fps and loop flags as
# Kaito and Titan; the game stretches timed moves to the state duration.
BATCH3_ANIMS = [
    ('alp', [('alp', 0), ('alp', 1), ('alp', 2)], 10.0, False),
    ('ahp', [('ahp', 0), ('ahp', 1), ('ahp', 2)], 9.0, False),
    ('alk', [('alk', 0), ('alk', 1), ('alk', 2)], 9.0, False),
    ('ahk', [('ahk', 0), ('ahk', 1), ('ahk', 2)], 8.0, False),
]
BATCH3_CLIPS = [entry[0] for entry in BATCH3_ANIMS]

# ---------------------------------------------------------------------------
# Batch 4 data (specials and super: 3 strips, 10 frames, 3 clips)
# G2 checked: 10/10 cells pass at 480x400, feet anchor x=170, live dp hitbox
# 2/2 on live-active poses 1+2, live spawn heights 2/2 (fireball 198 px, super
# 182 px), skin 10/10 and open gaps 10/10 over 28 windows. Same fit scales as
# the Batch 4 G2 cells; no center-anchor fallback.
# ---------------------------------------------------------------------------
BATCH4_STRIP_NAMES = ('fireball', 'dp', 'super')

BATCH4_RAW = {
    name: '../../attack_strips/raw/%s' % name for name in BATCH4_STRIP_NAMES
}
BATCH4_STRIPS = {
    name: {'split': split_volt, 'raw': BATCH4_RAW[name]}
    for name in BATCH4_STRIP_NAMES
}

# Same fit scales as the Batch 4 G2 cells.
BATCH4_SCALE = {
    'fireball': 350.0 / 634.0,
    'dp': 350.0 / 641.0,
    # Size-normalization pass S1: super 337/328/350/340 -> 349/339/362/352.
    # S2: super 349/339/362/352 -> 384/356/384/363 (see BATCH4_FRAME_SCALE_MUL).
    'super': 352.0 / 486.0,
}
# Size-normalization passes S1 + S2. S1: dp pose 0 (wide stance, live-active)
# 348 -> 313. S2 (second live playtest: dp poses 1 and 2 and the super poses
# read slim and small next to idle): dp 313/349/350 -> 313/384/382 (poses 1 and
# 2 fill the cell, top margin 2-4 px), super 349/339/362/352 -> 384/356/384/363
# (super pose 1 is capped at x1.05: its thrust palm lower edge must stay within
# 70 px above the live spawn point y204).
BATCH4_FRAME_SCALE_MUL = {
    ('dp', 0): 0.90,
    ('dp', 1): 1.10,
    ('dp', 2): 1.09,
    ('super', 0): 1.10,
    ('super', 1): 1.05,
    ('super', 2): 1.06,
    ('super', 3): 1.03,
}
BATCH4_FALLBACK_ANCHOR = {}

# (name, [(source, pose index), ...], fps, loop) -- same fps and loop flags as
# Kaito and Titan; the game stretches timed moves to the state duration.
BATCH4_ANIMS = [
    ('fireball', [('fireball', 0), ('fireball', 1), ('fireball', 2)], 8.0, False),
    ('dp', [('dp', 0), ('dp', 1), ('dp', 2)], 9.0, False),
    ('super', [('super', 0), ('super', 1), ('super', 2), ('super', 3)], 9.0, False),
]
BATCH4_CLIPS = [entry[0] for entry in BATCH4_ANIMS]

# Plan clip order. Attack clips are appended after Batch 0 when their batch passes G2.
PLAN_CLIPS = BATCH0_CLIPS + [
    'jab', 'straight', 'lk', 'hk', 'clp', 'chp', 'clk', 'chk',
    'alp', 'ahp', 'alk', 'ahk', 'fireball', 'dp', 'super',
]
PLAN_FULL_FRAMES = 70

# Attack tables for every attack batch that passed G2, in plan clip order
# (jab, straight, lk, hk, clp, chp, clk, chk, alp, ahp, alk, ahk, fireball, dp,
# super), so the atlas frame order follows the attack plan.
_ATTACK_ANIMS = {entry[0]: entry for entry in (*BATCH1_ANIMS, *BATCH2_ANIMS, *BATCH3_ANIMS, *BATCH4_ANIMS)}
ATTACK_ANIMS = [_ATTACK_ANIMS[name] for name in PLAN_CLIPS if name in _ATTACK_ANIMS]
_ATTACK_STRIPS = {**BATCH1_STRIPS, **BATCH2_STRIPS, **BATCH3_STRIPS, **BATCH4_STRIPS}
ATTACK_STRIPS = {entry[0]: _ATTACK_STRIPS[entry[0]] for entry in ATTACK_ANIMS}
_ATTACK_SCALE = {**BATCH1_SCALE, **BATCH2_SCALE, **BATCH3_SCALE, **BATCH4_SCALE}
ATTACK_SCALE = {entry[0]: _ATTACK_SCALE[entry[0]] for entry in ATTACK_ANIMS}
ATTACK_FRAME_SCALE_MUL = {**BATCH1_FRAME_SCALE_MUL, **BATCH2_FRAME_SCALE_MUL,
                           **BATCH3_FRAME_SCALE_MUL, **BATCH4_FRAME_SCALE_MUL}
_ATTACK_FALLBACK_ANCHOR = {**BATCH1_FALLBACK_ANCHOR, **BATCH2_FALLBACK_ANCHOR, **BATCH3_FALLBACK_ANCHOR, **BATCH4_FALLBACK_ANCHOR}
ATTACK_FALLBACK_ANCHOR = {entry[0]: _ATTACK_FALLBACK_ANCHOR[entry[0]] for entry in ATTACK_ANIMS
                          if entry[0] in _ATTACK_FALLBACK_ANCHOR}
