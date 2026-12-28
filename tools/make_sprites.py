#!/usr/bin/env python3
"""Build one fighter's animated sprite atlas from generated pose strips.

Usage (from the repository root):
    python3 tools/make_sprites.py tools/sprite_configs/<id>.py

The character config holds the strips, split rules, scale table, animation table
and file names. This file holds the shared pipeline and the fixed cell spec.

Input : pose strips (flat green screen JPGs) in the config's raw_dir.
Output: <out_dir>/<sheet>     atlas with fixed 480x400 cells
        <out_dir>/<manifest>  frame cells + animation table
        <review_dir>/<review_name>  visual check pages

Optional: CONFIG['post_frame'] = callable(cell, key) -> RGBA image runs on every
built cell before the hole guard, atlas packing and review pages (Volt uses it
for the approved G2 gold two-tone cleanup).

Every frame is scaled uniformly, anchored on the feet (ground line) and placed in
a same-size cell so the in-game sprite stays aligned in all states.
"""
import json
import math
import os
import runpy
import sys
from collections import deque

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

try:  # scipy makes the connected-component passes fast; a pure Python fallback follows it.
    from scipy import ndimage as _ndi
except Exception:  # pragma: no cover
    _ndi = None

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

CELL_W, CELL_H = 480, 400
BASELINE = 386          # ground line inside the cell (feet touch here)
ANCHOR_X = 170          # feet anchor column inside the cell
ATLAS_COLS = 8

_INK = np.array([14.0, 12.0, 15.0], dtype=np.float32)   # same near-black as the ink outlines
_FOUR = np.array([[0, 1, 0], [1, 1, 1], [0, 1, 0]], dtype=np.int32)


# ---------------------------------------------------------------------------
# Green screen removal
# ---------------------------------------------------------------------------
def bg_color(arr):
    h, w, _ = arr.shape
    border = np.concatenate([arr[0:4].reshape(-1, 3), arr[h - 4:h].reshape(-1, 3),
                             arr[:, 0:4].reshape(-1, 3), arr[:, w - 4:w].reshape(-1, 3)])
    return np.median(border, axis=0)


def components(mask, diagonal=True):
    """Connected components of a boolean mask as (ys, xs) index arrays, largest first."""
    mask = np.asarray(mask, dtype=bool)
    if _ndi is not None:
        structure = np.ones((3, 3), dtype=np.int32) if diagonal else _FOUR
        lab, count = _ndi.label(mask, structure=structure)
        if count == 0:
            return []
        ys, xs = np.nonzero(lab)
        labels = lab[ys, xs]
        order = np.argsort(labels, kind='stable')
        ys, xs, labels = ys[order], xs[order], labels[order]
        bounds = np.searchsorted(labels, np.arange(1, count + 2))
        out = [(ys[bounds[i]:bounds[i + 1]], xs[bounds[i]:bounds[i + 1]]) for i in range(count)]
        out.sort(key=lambda c: len(c[0]), reverse=True)
        return out
    h, w = mask.shape
    seen = np.zeros((h, w), dtype=bool)
    steps = (((-1, -1), (-1, 0), (-1, 1), (0, -1), (0, 1), (1, -1), (1, 0), (1, 1)) if diagonal
             else ((-1, 0), (1, 0), (0, -1), (0, 1)))
    out = []
    ys, xs = np.nonzero(mask)
    for y0, x0 in zip(ys.tolist(), xs.tolist()):
        if seen[y0, x0]:
            continue
        seen[y0, x0] = True
        dq = deque([(y0, x0)])
        cy = []
        cx = []
        while dq:
            y, x = dq.popleft()
            cy.append(y)
            cx.append(x)
            for dy, dx in steps:
                ny, nx = y + dy, x + dx
                if 0 <= ny < h and 0 <= nx < w and mask[ny, nx] and not seen[ny, nx]:
                    seen[ny, nx] = True
                    dq.append((ny, nx))
        out.append((np.array(cy, dtype=np.intp), np.array(cx, dtype=np.intp)))
    out.sort(key=lambda c: len(c[0]), reverse=True)
    return out


def border_connected(mask, diagonal=False):
    """Part of a boolean mask that is connected to the image border."""
    h, w = mask.shape
    out = np.zeros((h, w), dtype=bool)
    for ys, xs in components(mask, diagonal=diagonal):
        if ys.min() == 0 or xs.min() == 0 or ys.max() == h - 1 or xs.max() == w - 1:
            out[ys, xs] = True
    return out


def chroma_cutout(im, strip_dust=False):
    arr = np.asarray(im.convert('RGB')).astype(np.float32)
    bg = bg_color(arr)
    r, g, b = arr[:, :, 0], arr[:, :, 1], arr[:, :, 2]
    dom = g - np.maximum(r, b)
    bg_dom = bg[1] - max(bg[0], bg[2])
    dist = np.sqrt(((arr - bg) ** 2).sum(axis=2))
    cand = (dist < 120.0) | ((dom > max(35.0, bg_dom * 0.45)) & (g > 90.0))
    # Screen-coloured pixels: the screen open to the border, plus any green gap or
    # fringe caught inside a figure.
    keyed = border_connected(cand, diagonal=False) | ((dom > 40.0) & (g > 95.0))
    outer = border_connected(keyed, diagonal=False)      # real background around the figures
    enclosed = keyed & ~outer                            # green gaps inside a figure
    rgb = arr.copy()
    # The raw art shows the green screen through gaps between an arm and the torso,
    # inside leg loops and so on. Left transparent, the stage bleeds through the body
    # in game. Paint those gaps with ink (the same near-black as the outlines) so
    # every pose reads as one solid figure, and pull the dark ring around each gap
    # toward ink so the fill has no green fringe.
    rgb[enclosed] = _INK
    ring = np.asarray(Image.fromarray((enclosed * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(3))) > 0
    ring &= ~enclosed & ~outer & (arr.max(axis=2) < 150.0)
    rgb[ring] = rgb[ring] * 0.45 + _INK * 0.55
    alpha = np.where(outer, 0.0, 1.0).astype(np.float32)
    near = np.asarray(Image.fromarray((outer * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(7))) > 0
    band = near & ~outer
    a_band = np.clip(1.0 - np.maximum(dom - 10.0, 0.0) / 90.0, 0.0, 1.0)
    alpha = np.where(band, np.minimum(alpha, a_band), alpha)
    cap = np.maximum(r, b) + 18.0
    spill = near & (g > cap)
    rgb[:, :, 1] = np.where(spill, cap, rgb[:, :, 1])
    if strip_dust:
        # Yellow dust glow and speed streaks the raw art draws around a sliding
        # figure. Flood from the open background through yellow pixels only, so the
        # glow disappears while the inked body (skin, gi, wraps) stays untouched.
        yellow = ((r - g) < 62.0) & ((g - b) > 45.0) & (r > 110.0) & (g > 110.0) & (b < 200.0)
        reach = border_connected(outer | (yellow & ~outer), diagonal=False)
        alpha[reach & yellow & ~outer] = 0.0
    # The art rule says the costume has no green, so any strongly green pixel still
    # inside the art is leftover screen spill in a small crevice (curled fist, hair
    # tip): make it ink shadow instead of letting it look like a pinhole.
    residual = (~outer) & (alpha > 0.05) & (g > 60.0) & ((g - np.maximum(r, b)) > 22.0)
    rgb[residual] = _INK
    out = np.dstack([np.clip(rgb, 0, 255), np.clip(alpha * 255.0, 0, 255)]).astype(np.uint8)
    return Image.fromarray(out, 'RGBA')


def remove_specks(rgba, min_area=200):
    a = np.asarray(rgba).copy()
    for ys, xs in components(a[:, :, 3] > 24, diagonal=True):
        if len(ys) < min_area:
            a[ys, xs, 3] = 0
    return Image.fromarray(a, 'RGBA')


def bbox_crop(rgba):
    a = np.asarray(rgba)
    ys, xs = np.where(a[:, :, 3] > 16)
    return rgba.crop((int(xs.min()), int(ys.min()), int(xs.max()) + 1, int(ys.max()) + 1))


def occupancy(rgba):
    return (np.asarray(rgba)[:, :, 3] > 128).sum(axis=0)


def split_gaps(rgba, n, min_width=5):
    """Split a strip into n poses at empty column gaps (widest gaps first)."""
    occ = occupancy(rgba)
    w = len(occ)
    empty = occ == 0
    runs = []
    i = 0
    while i < w:
        if empty[i]:
            j = i
            while j < w and empty[j]:
                j += 1
            if j - i >= min_width and i > 0 and j < w:
                runs.append((i, j - 1, j - i))
            i = j
        else:
            i += 1
    if len(runs) < n - 1:
        return None
    runs.sort(key=lambda r: -r[2])
    chosen = sorted(runs[:n - 1], key=lambda r: r[0])
    cuts = [0] + [(s + e) // 2 for (s, e, _wd) in chosen] + [w]
    arr = np.asarray(rgba)
    poses = []
    for i in range(n):
        seg = arr[:, cuts[i]:cuts[i + 1]]
        ys, xs = np.where(seg[:, :, 3] > 16)
        if len(xs) == 0:
            return None
        poses.append(rgba.crop((cuts[i] + int(xs.min()), int(ys.min()),
                                cuts[i] + int(xs.max()) + 1, int(ys.max()) + 1)))
    return poses


def split_components(rgba, min_area=900):
    """Split a strip into its pixel-connected figures (separate components).

    Components are never merged by bounding box: adjacent frames can overlap
    in x (a punch reaching over the next figure) without touching pixels.
    """
    boxes = []
    for ys, xs in components(np.asarray(rgba)[:, :, 3] > 16, diagonal=True):
        if len(ys) >= min_area:
            boxes.append((int(xs.min()), int(ys.min()), int(xs.max()) + 1, int(ys.max()) + 1))
    boxes.sort(key=lambda b: b[0])
    return [bbox_crop(rgba.crop(box)) for box in boxes]


def keep_largest_component(rgba):
    """Drop fragments of neighbouring figures left over after a hard cut."""
    a = np.asarray(rgba).copy()
    comps = components(a[:, :, 3] > 16, diagonal=True)
    if len(comps) > 1:
        for ys, xs in comps[1:]:
            a[ys, xs, 3] = 0
    return bbox_crop(Image.fromarray(a, 'RGBA'))


def hard_split(rgba, frac_lo, frac_hi):
    """Cut a merged blob at its emptiest column inside [frac_lo, frac_hi]."""
    occ = occupancy(rgba).astype(np.float32)
    w = len(occ)
    lo = int(w * frac_lo)
    hi = max(lo + 1, int(w * frac_hi))
    cut = lo + int(np.argmin(occ[lo:hi]))
    left = keep_largest_component(bbox_crop(rgba.crop((0, 0, cut, rgba.height))))
    right = keep_largest_component(bbox_crop(rgba.crop((cut, 0, w, rgba.height))))
    return left, right


# ---------------------------------------------------------------------------
# Character config
# ---------------------------------------------------------------------------
def resolve_path(value):
    """Config paths are relative to the repository root unless they are absolute."""
    return value if os.path.isabs(value) else os.path.join(ROOT, value)


def load_config(path):
    """Load CONFIG from a per-character Python file and fill optional defaults."""
    path = os.path.abspath(path)
    if not os.path.isfile(path):
        raise SystemExit('config not found: %s' % path)
    config = runpy.run_path(path).get('CONFIG')
    if not isinstance(config, dict):
        raise SystemExit('%s: define CONFIG = {...}' % path)
    for key in ('id', 'strips', 'scale', 'anims'):
        if key not in config:
            raise SystemExit('%s: CONFIG is missing %r' % (path, key))
    char_id = config['id']
    defaults = {
        'raw_dir': '.tools/sprites/raw_%s' % char_id,
        'out_dir': 'assets/fighters/%s' % char_id,
        'sheet': '%s_sheet.png' % char_id,
        'manifest': '%s_manifest.json' % char_id,
        'review_dir': '.tools/sprites/%s' % char_id,
        'review_name': 'review_page_%d.png',
        'frame_scale_mul': {},
        'fallback_anchor': {},
        'post_frame': None,
    }
    for key, value in defaults.items():
        config.setdefault(key, value)
    return config


# ---------------------------------------------------------------------------
# Normalised frames
# ---------------------------------------------------------------------------
def resize_rgba(im, scale):
    w = max(1, int(round(im.width * scale)))
    h = max(1, int(round(im.height * scale)))
    arr = np.asarray(im).astype(np.float32) / 255.0
    a = arr[..., 3:4]
    pm = np.concatenate([arr[..., :3] * a, a], axis=2)
    chans = [Image.fromarray(pm[..., c], mode='F').resize((w, h), Image.LANCZOS) for c in range(4)]
    out = np.stack([np.asarray(c) for c in chans], axis=2)
    ao = np.clip(out[..., 3:4], 0.0, 1.0)
    rgb = np.where(ao > 1e-4, out[..., :3] / np.maximum(ao, 1e-4), 0.0)
    rgba = np.concatenate([np.clip(rgb, 0.0, 1.0), ao], axis=2)
    return Image.fromarray((rgba * 255.0 + 0.5).astype(np.uint8), 'RGBA')


def anchor_of(pose, mode):
    if mode == 'center':
        return pose.width / 2.0
    a = np.asarray(pose).astype(np.float32)
    h = a.shape[0]
    top = int(h * 0.78)
    band = a[top:, :, 3]
    xs = np.arange(a.shape[1], dtype=np.float32) + 0.5
    wsum = float(band.sum())
    if wsum <= 0:
        return pose.width / 2.0
    return float((band.sum(axis=0) * xs).sum() / wsum)


class SpriteBuilder:
    """Shared pipeline: strips -> poses -> cells -> atlas, manifest, review pages."""

    def __init__(self, config):
        self.raw_dir = resolve_path(config['raw_dir'])
        self.out_dir = resolve_path(config['out_dir'])
        self.sheet_name = config['sheet']
        self.manifest_name = config['manifest']
        self.review_dir = resolve_path(config['review_dir'])
        self.review_name = config['review_name']
        self.strips = config['strips']
        self.scale = config['scale']
        self.frame_scale_mul = config['frame_scale_mul']
        self.fallback_anchor = config['fallback_anchor']
        self.post_frame = config.get('post_frame')
        if self.post_frame is not None and not callable(self.post_frame):
            raise SystemExit('CONFIG["post_frame"] must be callable(cell, key) -> RGBA image')
        self.anims = config['anims']
        self._cache = {}

    def load_rgba(self, name, dust=False):
        path = os.path.join(self.raw_dir, name + '.jpg')
        if not os.path.isfile(path):
            raise SystemExit('raw strip not found: %s' % path)
        return remove_specks(chroma_cutout(Image.open(path), strip_dust=dust))

    def poses_for(self, key):
        if key in self._cache:
            return self._cache[key]
        if key not in self.strips:
            raise SystemExit('strip %r is not in CONFIG["strips"]' % key)
        spec = self.strips[key]
        raw = self.load_rgba(spec.get('raw', key), dust=spec.get('dust', False))
        split = spec.get('split', 'components')
        if callable(split):
            poses = split(raw, sys.modules[__name__])
        elif split == 'components':
            poses = split_components(raw)
            hard = spec.get('hard_split', {})
            for index in hard:
                if not 0 <= index < len(poses):
                    raise SystemExit('strip %r: hard_split index %d out of range (%d components)'
                                     % (key, index, len(poses)))
            if hard:
                expanded = []
                for index, piece in enumerate(poses):
                    if index in hard:
                        expanded.extend(hard_split(piece, *hard[index]))
                    else:
                        expanded.append(piece)
                poses = expanded
        elif split == 'gaps':
            if 'count' not in spec:
                raise SystemExit('strip %r: split "gaps" needs a "count"' % key)
            poses = split_gaps(raw, int(spec['count']))
        else:
            raise SystemExit('strip %r: unknown split %r' % (key, split))
        if poses is None:
            raise SystemExit('Could not split %s into poses' % key)
        poses = [keep_largest_component(p) for p in poses]
        self._cache[key] = poses
        return poses

    def validate(self):
        """Check the animation table against the strip and scale tables."""
        keys = set()
        for entry in self.anims:
            if not (isinstance(entry, (tuple, list)) and len(entry) == 4
                    and isinstance(entry[1], (tuple, list))):
                raise SystemExit('CONFIG["anims"] entries must be (name, [(strip, pose), ...], fps, loop): %r'
                                 % (entry,))
            name, frames, _fps, _loop = entry
            for frame in frames:
                if not (isinstance(frame, (tuple, list)) and len(frame) == 2):
                    raise SystemExit('animation %r: frame must be (strip, pose), got %r' % (name, frame))
                src, idx = frame
                if src not in self.strips:
                    raise SystemExit('animation %r: strip %r is not in CONFIG["strips"]' % (name, src))
                if src not in self.scale:
                    raise SystemExit('animation %r: strip %r has no entry in CONFIG["scale"]' % (name, src))
                if not isinstance(idx, int) or idx < 0:
                    raise SystemExit('animation %r: pose index %r for strip %r is not valid'
                                     % (name, idx, src))
                keys.add((src, idx))
        for src, idx in sorted(keys):
            count = len(self.poses_for(src))
            if idx >= count:
                raise SystemExit('animation frame %s#%d: strip %r has only %d poses' % (src, idx, src, count))

    def build_frame(self, key):
        src, idx = key
        pose = self.poses_for(src)[idx]
        scaled = resize_rgba(pose, self.scale[src] * self.frame_scale_mul.get(key, 1.0))
        ax = anchor_of(scaled, self.fallback_anchor.get(src, 'feet'))
        left = int(round(ANCHOR_X - ax))
        top = int(round(BASELINE - scaled.height))
        problems = []
        if left < 0:
            problems.append('left %d' % left)
        if left + scaled.width > CELL_W:
            problems.append('right %d' % (left + scaled.width - CELL_W))
        if top < 0:
            problems.append('top %d' % top)
        cell = Image.new('RGBA', (CELL_W, CELL_H), (0, 0, 0, 0))
        cell.alpha_composite(scaled, (max(0, left), max(0, top)))
        if self.post_frame is not None:
            cell = self.post_frame(cell, key)
            if (not isinstance(cell, Image.Image) or cell.mode != 'RGBA'
                    or cell.size != (CELL_W, CELL_H)):
                raise SystemExit('post_frame for %s#%d must return a %dx%d RGBA image'
                                 % (src, idx, CELL_W, CELL_H))
        return cell, dict(idx=idx, left=left, top=top, w=scaled.width, h=scaled.height,
                          ax=round(ax, 1), problems=problems)

    def build(self):
        self.validate()
        os.makedirs(self.out_dir, exist_ok=True)
        # Unique frames in first-use order.
        order = list(dict.fromkeys(
            f for (_name, frames, _fps, _loop) in self.anims for f in frames))
        cells = {}
        for key in order:
            cell, info = self.build_frame(key)
            cells[key] = cell
            flag = ('  PROBLEM ' + ', '.join(info['problems'])) if info['problems'] else ''
            print('%-18s pos=%2d  left=%4d top=%4d  size=%3dx%-3d  anchor=%5.1f%s' %
                  ('%s#%d' % key, info['idx'], info['left'], info['top'], info['w'], info['h'], info['ax'], flag))

        # Quality guard: no pose may keep a see-through gap inside its body.
        holes = 0
        for key in order:
            clear = np.asarray(cells[key])[:, :, 3] <= 16
            for ys, xs in components(clear, diagonal=False):
                if (len(ys) >= 30 and ys.min() > 0 and xs.min() > 0
                        and ys.max() < CELL_H - 1 and xs.max() < CELL_W - 1):
                    holes += 1
                    print('  PROBLEM enclosed hole of %d px in %s#%d' % (len(ys), key[0], key[1]))
        print('quality: enclosed holes >=30px = %d' % holes)

        # Atlas.
        rows = math.ceil(len(order) / ATLAS_COLS)
        sheet = Image.new('RGBA', (ATLAS_COLS * CELL_W, rows * CELL_H), (0, 0, 0, 0))
        frame_cells = {}
        for i, key in enumerate(order):
            col, row = i % ATLAS_COLS, i // ATLAS_COLS
            sheet.paste(cells[key], (col * CELL_W, row * CELL_H))
            frame_cells['%s#%d' % key] = [col, row]
        sheet_path = os.path.join(self.out_dir, self.sheet_name)
        sheet.save(sheet_path, optimize=True)
        manifest = {
            'sheet': self.sheet_name,
            'cell': [CELL_W, CELL_H],
            'baseline': BASELINE,
            'anchor': [ANCHOR_X, BASELINE],
            'fps': 12.0,
            'frames': frame_cells,
            'animations': {
                name: {'frames': ['%s#%d' % k for k in frames], 'fps': fps, 'loop': loop}
                for (name, frames, fps, loop) in self.anims
            },
        }
        with open(os.path.join(self.out_dir, self.manifest_name), 'w') as fh:
            json.dump(manifest, fh, indent=1)
        print('atlas %dx%d, %d frames, %d animations -> %s (%.0f KB)' %
              (sheet.width, sheet.height, len(order), len(self.anims), sheet_path, os.path.getsize(sheet_path) / 1024.0))

        # Review pages (dark backdrop, ground line, 6 rows per page).
        os.makedirs(self.review_dir, exist_ok=True)
        scale = 0.42
        cw, ch = int(CELL_W * scale), int(CELL_H * scale)
        rows_per_page = 6
        page = 0
        for start in range(0, len(self.anims), rows_per_page):
            page += 1
            chunk = self.anims[start:start + rows_per_page]
            cols = max(len(a[1]) for a in chunk)
            img = Image.new('RGB', (cols * cw, len(chunk) * ch), (34, 38, 50))
            drw = ImageDraw.Draw(img)
            for r, (name, frames, fps, loop) in enumerate(chunk):
                y0 = r * ch
                # ground line
                gy = y0 + int(BASELINE * scale)
                drw.line([(0, gy), (cols * cw, gy)], fill=(70, 80, 100))
                for c, key in enumerate(frames):
                    cell = cells[key].resize((cw, ch), Image.LANCZOS)
                    img.paste(cell, (c * cw, y0), cell)
                drw.text((4, y0 + 3), '%s %dfps %s' % (name, int(fps), 'loop' if loop else 'once'), fill=(230, 230, 240))
            ppath = os.path.join(self.review_dir, self.review_name % page)
            img.save(ppath)
            print('review page', ppath, img.size)


def main(argv):
    if len(argv) == 2 and argv[1] not in ('-h', '--help'):
        SpriteBuilder(load_config(argv[1])).build()
        return 0
    print('usage: python3 tools/make_sprites.py <config.py>', file=sys.stderr)
    return 0 if len(argv) == 2 else 2


if __name__ == '__main__':
    sys.exit(main(sys.argv))
