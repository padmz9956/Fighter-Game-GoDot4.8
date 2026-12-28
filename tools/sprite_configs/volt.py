"""Sprite builder config for Volt (LIVE WIRE).

Run from the repository root:
    python3 tools/make_sprites.py tools/sprite_configs/volt.py

Batch 0 (movement and reactions) is approved: 11 strips, 24 unique frames,
16 clips. Batch 1 (signature attacks, G2 approved) adds 4 strips, 12 unique
frames and 4 clips: jab, straight, hk, chk. Batch 2 (grounded normals, G2
checked) adds 4 strips, 12 unique frames and 4 clips: lk, clp, chp, clk.
Batch 3 (air normals, G2 checked, shared center anchor) adds 4 strips, 12
unique frames and 4 clips: alp, ahp, alk, ahk. Batch 4 (specials and super,
G2 checked, feet anchor) adds 3 strips, 10 unique frames and 3 clips:
fireball, dp, super. With all batches, the config builds 31 clips, 70 unique
frames and a 3840x3600 atlas (9 rows x 8 columns, 2 spare cells).

Output goes to assets/fighters/volt/ (atlas + manifest) and review pages to
.tools/sprites/volt/. The sheet is compiled to volt_frames.tres by
tools/build_volt_frames.gd and wired into SPRITE_SHEETS in
scripts/fighter_visual.gd (G4; in-game proof passes 567/567 checks).

The pocket-seal split, the approved G2 gold two-tone cleanup and the Batch 0,
Batch 1, Batch 2, Batch 3 and Batch 4 tables are imported from
tools/sprite_configs/volt_common.py, their single owner. The attack clips build
in plan order (jab, straight, lk, hk, clp, chp, clk, chk, alp, ahp, alk, ahk,
fireball, dp, super). The cleanup runs through the shared builder's optional
post_frame hook, so it is applied after every cell is built, before the hole
guard, atlas packing and review pages.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from volt_common import (  # noqa: E402
    ATTACK_ANIMS,
    ATTACK_FALLBACK_ANCHOR,
    ATTACK_FRAME_SCALE_MUL,
    ATTACK_SCALE,
    ATTACK_STRIPS,
    BATCH0_ANIMS,
    BATCH0_FALLBACK_ANCHOR,
    BATCH0_FRAME_SCALE_MUL,
    BATCH0_SCALE,
    BATCH0_STRIPS,
    simplify_suit_gold,
)


def post_frame(cell, _key):
    """Apply the approved G2 two-tone gold cleanup to every built cell."""
    cleaned, _changed = simplify_suit_gold(cell)
    return cleaned


# Batch 0 clips plus all attack clips that passed G2 (Batch 1 + Batch 2 +
# Batch 3 + Batch 4), in plan clip order.
ANIMS = list(BATCH0_ANIMS) + list(ATTACK_ANIMS)
SCALE = {**BATCH0_SCALE, **ATTACK_SCALE}
STRIPS = {**BATCH0_STRIPS, **ATTACK_STRIPS}
FRAME_SCALE_MUL = {**BATCH0_FRAME_SCALE_MUL, **ATTACK_FRAME_SCALE_MUL}
FALLBACK_ANCHOR = {**BATCH0_FALLBACK_ANCHOR, **ATTACK_FALLBACK_ANCHOR}

CONFIG = {
    'id': 'volt',
    # Approved G1 raw copies (hash-matched with .tools/sprites/raw_volt/).
    # Batch 0 strips sit in this folder; Batch 1, Batch 2, Batch 3 and Batch 4
    # strips carry a 'raw' path relative to it that points at
    # docs/design/volt/attack_strips/raw.
    'raw_dir': 'docs/design/volt/movement_strip/raw',
    # out_dir (assets/fighters/volt), sheet (volt_sheet.png), manifest
    # (volt_manifest.json), review_dir (.tools/sprites/volt) and review_name
    # come from the defaults for id 'volt'.
    'strips': STRIPS,
    'scale': SCALE,
    'frame_scale_mul': FRAME_SCALE_MUL,
    'fallback_anchor': FALLBACK_ANCHOR,
    'post_frame': post_frame,
    'anims': ANIMS,
}
