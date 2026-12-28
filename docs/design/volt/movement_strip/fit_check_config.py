"""Batch 0 fit-check config for Volt movement/reaction raw strips.

Design-pack config, not game wiring. This config keeps the Batch 0 fit result
reproducible from the design pack. It reads the raw copies in
docs/design/volt/movement_strip/raw and writes only to ignored local preview
folders under .tools/volt_sprites/. Running this file creates or changes no
game asset, frames resource or game script.

Run from the repository root:
    python3 tools/make_sprites.py docs/design/volt/movement_strip/fit_check_config.py

The shared helpers and Batch 0 tables live in tools/sprite_configs/volt_common.py,
their single owner. This file re-exports simplify_suit_gold and split_volt for
make_g2.py and keeps the design-pack fit config. Add attack, special and super
strips to the real config (tools/sprite_configs/volt.py) when their batches
pass G2.
"""
import os
import sys

_ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', '..', '..'))
sys.path.insert(0, os.path.join(_ROOT, 'tools', 'sprite_configs'))

from volt_common import (  # noqa: E402,F401
    BATCH0_ANIMS,
    BATCH0_FALLBACK_ANCHOR,
    BATCH0_FRAME_SCALE_MUL,
    BATCH0_SCALE,
    BATCH0_STRIPS,
    simplify_suit_gold,
    split_volt,
)

CONFIG = {
    'id': 'volt_preview',
    'raw_dir': 'docs/design/volt/movement_strip/raw',
    'out_dir': '.tools/volt_sprites/preview_assets',
    'sheet': 'volt_preview_sheet.png',
    'manifest': 'volt_preview_manifest.json',
    'review_dir': '.tools/volt_sprites/preview_review',
    'review_name': 'preview_page_%d.png',
    'strips': BATCH0_STRIPS,
    'scale': BATCH0_SCALE,
    'frame_scale_mul': BATCH0_FRAME_SCALE_MUL,
    'fallback_anchor': BATCH0_FALLBACK_ANCHOR,
    'anims': BATCH0_ANIMS,
}
