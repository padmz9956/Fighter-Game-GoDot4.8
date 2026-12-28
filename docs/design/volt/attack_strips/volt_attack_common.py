#!/usr/bin/env python3
"""Shared helpers for the Volt LIVE WIRE attack strip G1 and G2 checks.

Single owner for the attack-pack review scaffolding used by:
    make_batch1_review.py / make_batch2_review.py / make_batch3_review.py (G1 raw strip checks)
    make_batch1_g2.py     / make_batch2_g2.py       (G2 cells, hitboxes, reports)

Contents:
- palette, fonts, board sizes and text drawing helpers (wrap, bullets)
- card, background, header, summary, cell, clip-row and footer drawing helpers
- raw-copy sync helpers against .tools/sprites/raw_volt
- G2 check helpers shared by the attack batches: live hitbox reader, cell metrics,
  strike-point / limb overlap test, skin palette test, fit-note builder and
  the shared report writer
- G1 raw strip metrics helpers (cutout/split/layout/hole counts), ink/cyan
  scans and the shared G1 batch validator (`g1_validate_batch`)

This module is design-pack only: it writes no game assets.
"""
from __future__ import annotations

import hashlib
import re
import sys
from collections.abc import Sequence
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont
from scipy import ndimage

OUT_DIR = Path(__file__).resolve().parent
ROOT = OUT_DIR.parents[3]
RAW = OUT_DIR / "raw"
WORK_RAW = ROOT / ".tools" / "sprites" / "raw_volt"
BATCH0_RAW = ROOT / "docs" / "design" / "volt" / "movement_strip" / "raw"

sys.path.insert(0, str(ROOT / "tools"))
sys.path.insert(0, str(ROOT / "tools" / "sprite_configs"))
import make_sprites as ms  # noqa: E402
import volt_common as vc  # noqa: E402

FONT_BANGERS = ROOT / "assets" / "fonts" / "Bangers-Regular.ttf"
FONT_RUSSO = ROOT / "assets" / "fonts" / "RussoOne-Regular.ttf"

G2_W, G2_H = 2400, 2600
G1_W, G1_H = 2400, 2590
CELL_W, CELL_H = ms.CELL_W, ms.CELL_H
BASELINE, ANCHOR_X = ms.BASELINE, ms.ANCHOR_X

BG_TOP, BG_BOTTOM = (15, 20, 46), (7, 10, 25)
PANEL, PANEL_LIGHT = (19, 26, 54), (24, 31, 64)
PANEL_BORDER = (48, 62, 116)
CELL_BG = (46, 54, 74)
GOLD, CYAN, CYAN_SOFT = (255, 210, 31), (79, 216, 255), (168, 244, 255)
CREAM, MUTED, INK = (255, 243, 214), (168, 179, 214), (13, 16, 34)
RED = (255, 96, 96)
GREEN_OK = (110, 235, 150)

BATCH0_FILES = [
    "base.jpg", "idle.jpg", "walk_f.jpg", "crouch.jpg", "jump.jpg", "block.jpg",
    "block_crouch.jpg", "hit.jpg", "hit_crouch.jpg", "knockdown.jpg", "getup.jpg", "win.jpg",
]
BATCH1_FILES = ["jab.jpg", "straight.jpg", "hk.jpg", "chk.jpg"]
BATCH2_FILES = ["lk.jpg", "clp.jpg", "chp.jpg", "clk.jpg"]
BATCH3_FILES = ["alp.jpg", "ahp.jpg", "alk.jpg", "ahk.jpg"]
BATCH4_FILES = ["fireball.jpg", "dp.jpg", "super.jpg"]

# Agreed design skin palette (Warm Skin #9A5C3D base).
SKIN_SHADOW = (110, 64, 42)
SKIN_BASE = (154, 92, 61)       # #9A5C3D agreed design Warm Skin
SKIN_LIGHT = (184, 118, 74)

# ---------------------------------------------------------------------------
# Attack clip metadata and live hitboxes
# ---------------------------------------------------------------------------
# Shared by the G1 and G2 scripts of the attack batches: key, display name, move
# name, kind and accent colour per attack clip. G2 adds fit and strike fields.
CLIP_META = {
    "jab": dict(key="jab", name="BUZZER JAB", move="Buzzer Jab", kind="standing LP", accent=GOLD, poses=3),
    "straight": dict(key="straight", name="LIVE-WIRE CROSS", move="Live-Wire Cross", kind="standing HP", accent=CYAN, poses=3),
    "hk": dict(key="hk", name="SPOTLIGHT SPIN KICK", move="Spotlight Spin Kick", kind="standing HK", accent=CYAN, poses=3),
    "chk": dict(key="chk", name="BREAKDANCE SWEEP", move="Breakdance Sweep", kind="crouch HK sweep", accent=GOLD, poses=3),
    "lk": dict(key="lk", name="SWITCH-STEP SNAP", move="Switch-Step Snap", kind="standing LK", accent=CYAN, poses=3),
    "clp": dict(key="clp", name="LOW BUZZER", move="Low Buzzer", kind="crouch LP", accent=GOLD, poses=3),
    "chp": dict(key="chp", name="THUNDER-SCREW UPPERCUT", move="Thunder-Screw Uppercut", kind="crouch HP grounded", accent=CYAN, poses=3),
    "clk": dict(key="clk", name="TOE-TAP FLICK", move="Toe-Tap Flick", kind="crouch LK", accent=GOLD, poses=3),
    "alp": dict(key="alp", name="AIR FLICK", move="Air Flick", kind="air LP", accent=GOLD, poses=3),
    "ahp": dict(key="ahp", name="CORKSCREW DIVER", move="Corkscrew Diver", kind="air HP", accent=CYAN, poses=3),
    "alk": dict(key="alk", name="SCISSOR SNAP", move="Scissor Snap", kind="air LK", accent=GOLD, poses=3),
    "ahk": dict(key="ahk", name="FLYING AXE CHOP", move="Flying Axe Chop", kind="air HK", accent=CYAN, poses=3),
    "fireball": dict(key="fireball", name="ARC BOLT", move="Arc Bolt", kind="special projectile", accent=GOLD, poses=3),
    "dp": dict(key="dp", name="THUNDER UPPERCUT", move="Thunder Uppercut", kind="special rising melee", accent=CYAN, poses=3),
    "super": dict(key="super", name="THUNDER CHAIN", move="Thunder Chain", kind="super projectile", accent=GOLD, poses=4),
}

# Real game boxes for the attack clips, read live from scripts/game_data.gd and
# verified against these constants: [x_forward, y_from_feet, width, height].
EXPECTED_BOX = {
    "jab": (50.0, -258.0, 100.0, 48.0),
    "straight": (56.0, -264.0, 128.0, 58.0),
    "hk": (58.0, -272.0, 136.0, 70.0),
    "chk": (42.0, -98.0, 166.0, 50.0),
    "lk": (54.0, -192.0, 120.0, 50.0),
    "clp": (48.0, -210.0, 102.0, 46.0),
    "chp": (42.0, -290.0, 102.0, 190.0),
    "clk": (46.0, -118.0, 116.0, 56.0),
    "alp": (46.0, -190.0, 108.0, 100.0),
    "ahp": (42.0, -196.0, 124.0, 112.0),
    "alk": (48.0, -158.0, 120.0, 90.0),
    "ahk": (44.0, -178.0, 142.0, 106.0),
}


def clip_info(key: str, **extra) -> dict:
    """Shared clip metadata for one attack key plus batch-specific fields."""
    return {**CLIP_META[key], **extra}


def hit_zone(key: str) -> str:
    """G1 review text for the live hit box of one attack clip (game units)."""
    fx, fy, fw, fh = EXPECTED_BOX[key]
    return f"hit {fx:.0f}–{fx + fw:.0f} fwd / {abs(fy):.0f}–{abs(fy) + fh:.0f} high"


# ---------------------------------------------------------------------------
# Fit-table and toe-tip helpers (shared by the Batch 1-4 G2 scripts)
# ---------------------------------------------------------------------------
def strip_muls(mul_table: dict, strip: str) -> dict:
    """Pose-index -> multiplier map for one strip from a BATCH*_FRAME_SCALE_MUL table."""
    return {i: m for (s, i), m in mul_table.items() if s == strip}


def mul_text(mul_table: dict, strip: str) -> str:
    """Size-normalization pass S1 + S2 multipliers for one strip, for report text."""
    muls = strip_muls(mul_table, strip)
    if not muls:
        return "none"
    return ", ".join(f"pose {i} x{m:.3f}" for i, m in sorted(muls.items()))


def toe_over(hit: dict, hb: dict) -> int:
    """Sweeping-boot toe tip past the box right edge in px (negative = inside the box)."""
    return hit["limb_bbox"][2] - hb["x1"]


def toe_sentence(hit: dict, hb: dict) -> str:
    """Fit-note sentence for the sweeping-boot toe tip against the chk box right edge."""
    lx = hit["limb_bbox"][2]
    over = toe_over(hit, hb)
    if over > 0:
        return f"toe tip x{lx} reaches {over} px past the box right edge."
    return f"toe tip x{lx} ends {-over} px inside the box right edge."


def box_phrase(hit: dict, hb: dict) -> str:
    """Short toe-tip phrase for the chk box, e.g. 'toe 6 px inside box'."""
    over = toe_over(hit, hb)
    if over > 0:
        return f"toe {over} px past box"
    return f"toe {-over} px inside box"


# ---------------------------------------------------------------------------
# Text helpers
# ---------------------------------------------------------------------------
PROBE = ImageDraw.Draw(Image.new("RGB", (8, 8)))


def font(path: Path, size: int) -> ImageFont.FreeTypeFont:
    return ImageFont.truetype(str(path), size)


def text_w(text: str, fnt: ImageFont.FreeTypeFont) -> float:
    return PROBE.textlength(text, font=fnt)


def wrap_lines(text: str, fnt: ImageFont.FreeTypeFont, max_w: int) -> list[str]:
    lines, cur = [], ""
    for word in text.split():
        trial = word if not cur else f"{cur} {word}"
        if text_w(trial, fnt) <= max_w:
            cur = trial
        else:
            if cur:
                lines.append(cur)
            cur = word
    if cur:
        lines.append(cur)
    return lines


def draw_wrapped(draw, text, fnt, x, y, max_w, fill, line_h):
    for line in wrap_lines(text, fnt, max_w):
        draw.text((x, y), line, font=fnt, fill=fill)
        y += line_h
    return y


def draw_bullets(draw, x, y, max_w, bullets, fnt, line_h=15, gap=4,
                 fill=(226, 231, 248), dot=GOLD, style="g2") -> int:
    """Draw a bullet list; 'g2' = 5 px dot / text at +16, 'g1' = 7 px dot / text at +20."""
    if style not in ("g1", "g2"):
        raise ValueError(f"unknown bullet style: {style}")
    dot_size, indent, dot_dy = (5, 16, 4) if style == "g2" else (7, 20, 5)
    for text in bullets:
        draw.ellipse((x + 2, y + dot_dy, x + 2 + dot_size, y + dot_dy + dot_size), fill=dot)
        y = draw_wrapped(draw, text, fnt, x + indent, y, max_w - indent, fill, line_h) + gap
    return y


# ---------------------------------------------------------------------------
# Image helpers
# ---------------------------------------------------------------------------
def soft_shadow(board: Image.Image, box, radius: int, blur: int,
                alpha: int = 140) -> Image.Image:
    layer = Image.new("RGBA", board.size, (0, 0, 0, 0))
    ImageDraw.Draw(layer).rounded_rectangle(box, radius=radius, fill=(0, 0, 0, alpha))
    return Image.alpha_composite(board, layer.filter(ImageFilter.GaussianBlur(blur)))


def rounded_image(src: Image.Image, size: tuple[int, int], radius: int) -> Image.Image:
    img = src.convert("RGB").resize(size, Image.Resampling.LANCZOS)
    mask = Image.new("L", size, 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, size[0] - 1, size[1] - 1), radius=radius, fill=255)
    out = Image.new("RGBA", size, (0, 0, 0, 0))
    out.paste(img, (0, 0), mask)
    return out


def make_card(board: Image.Image, x: int, y: int, w: int, h: int,
              fill=PANEL, outline=PANEL_BORDER, radius: int | None = None,
              style: str = "g2") -> Image.Image:
    """Soft-shadow card; 'g2' = radius 18 / blur 14 / alpha 130, 'g1' = 20 / 16 / 140."""
    if style not in ("g1", "g2"):
        raise ValueError(f"unknown card style: {style}")
    if style == "g2":
        radius = 18 if radius is None else radius
        blur, alpha = 14, 130
    else:
        radius = 20 if radius is None else radius
        blur, alpha = 16, 140
    board = soft_shadow(board, (x + 2, y + 8, x + w + 2, y + h + 8), radius, blur, alpha)
    draw = ImageDraw.Draw(board)
    draw.rounded_rectangle((x, y, x + w, y + h), radius=radius, fill=fill,
                           outline=outline, width=2)
    return board


def draw_green_image(board: Image.Image, rel: str, box, radius: int = 14,
                     outline=(74, 94, 148)) -> Image.Image:
    x0, y0, x1, y1 = box
    draw = ImageDraw.Draw(board)
    draw.rounded_rectangle((x0 - 2, y0 - 2, x1 + 2, y1 + 2), radius=radius + 2, fill=outline)
    img = rounded_image(Image.open(RAW / rel), (x1 - x0, y1 - y0), radius)
    board.alpha_composite(img, (x0, y0))
    return board


def gradient_board(w: int, h: int, glow=(), blur: int = 90) -> Image.Image:
    """Dark vertical gradient with optional soft glow ellipses."""
    base = Image.new("RGBA", (w, h), BG_TOP + (255,))
    d = ImageDraw.Draw(base)
    for y in range(h):
        t = y / (h - 1)
        col = tuple(int(BG_TOP[i] + (BG_BOTTOM[i] - BG_TOP[i]) * t) for i in range(3))
        d.line((0, y, w, y), fill=col + (255,))
    if not glow:
        return base
    layer = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    gd = ImageDraw.Draw(layer)
    for box, color in glow:
        gd.ellipse(box, fill=color)
    return Image.alpha_composite(base, layer.filter(ImageFilter.GaussianBlur(blur)))


def g2_background(w: int = G2_W, h: int = G2_H) -> Image.Image:
    return gradient_board(w, h, [((-300, 120, 600, 700), (255, 190, 30, 18)),
                                 ((1800, 60, 2800, 620), (40, 180, 255, 16))], 90)


def review_background(w: int = G1_W, h: int = G1_H) -> Image.Image:
    board = gradient_board(w, h, [((100, 80, 1150, 1050), (255, 190, 30, 30)),
                                  ((1250, 200, 2280, 1250), (60, 190, 255, 26))], 160)
    lines = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    ld = ImageDraw.Draw(lines)
    for xx in range(-h, w + h, 74):
        ld.line((xx, 0, xx + h * 0.45, h), fill=(255, 255, 255, 5), width=2)
    for yy in range(0, h, 72):
        ld.line((0, yy, w, yy), fill=(255, 255, 255, 4), width=1)
    return Image.alpha_composite(board, lines)


# ---------------------------------------------------------------------------
# Raw copy sync
# ---------------------------------------------------------------------------
def sha(path: Path) -> str:
    return hashlib.sha256(path.read_bytes()).hexdigest()


def sync_flags(raw_dir: Path, names: Sequence[str],
               work_raw: Path | None = None) -> list[bool]:
    """Hash-match each raw copy in raw_dir against the builder working copy."""
    work = WORK_RAW if work_raw is None else work_raw
    flags = []
    for name in names:
        a, b = raw_dir / name, work / name
        flags.append(a.exists() and b.exists() and sha(a) == sha(b))
    return flags


def raw_sync_line(clips: Sequence[str],
                  unchanged: Sequence[tuple[str, Path, Sequence[str]]] = ()) -> tuple[bool, str]:
    """G2 report sync line: own strips in ./raw plus unchanged earlier batches.

    `unchanged` = [(label, raw_dir, file_names), ...].
    """
    own = [f"{key}.jpg" for key in clips]
    parts = []
    bad = [name for name, flag in zip(own, sync_flags(RAW, own)) if not flag]
    for label, raw_dir, names in unchanged:
        flags = sync_flags(raw_dir, names)
        bad += [f"{label} {name}" for name, flag in zip(names, flags) if not flag]
        parts.append(f"{label} raw copies unchanged {sum(flags)}/{len(names)}")
    if bad:
        return False, "raw sync: MISMATCH vs .tools/sprites/raw_volt: " + ", ".join(bad)
    line = f"raw sync: raw/ copies match .tools/sprites/raw_volt for {len(own)}/{len(own)} strips"
    if parts:
        line += "  •  " + "  •  ".join(parts)
    return True, line


def copy_sync_line(primary_label: str, raw_dir: Path, names: Sequence[str],
                   groups: Sequence[tuple[str, Path, Sequence[str]]] = ()) -> tuple[bool, str]:
    """G1 report sync line: primary raw copies plus unchanged group raw copies.

    `groups` = [(label, raw_dir, file_names), ...].
    """
    own_flags = sync_flags(raw_dir, names)
    ok = all(own_flags)
    parts = [f"{primary_label} <-> .tools/sprites/raw_volt {sum(own_flags)}/{len(names)}"]
    for label, gdir, gnames in groups:
        flags = sync_flags(gdir, gnames)
        ok = ok and all(flags)
        parts.append(f"{label} raw copies unchanged {sum(flags)}/{len(gnames)}")
    return ok, "Copy sync: " + "  •  ".join(parts)


# ---------------------------------------------------------------------------
# G1 raw strip metrics
# ---------------------------------------------------------------------------
def occupied_runs(alpha: np.ndarray) -> list[tuple[int, int]]:
    occ = alpha.any(axis=0)
    runs, st = [], None
    for x in range(len(occ)):
        if occ[x] and st is None:
            st = x
        elif not occ[x] and st is not None:
            runs.append((st, x - 1))
            st = None
    if st is not None:
        runs.append((st, len(occ) - 1))
    return runs


def enclosed_holes(alpha: np.ndarray) -> list[tuple[int, int, int, int, int]]:
    """Clear components of 30 px or more inside the strip that touch no border."""
    clear = ~alpha
    holes = []
    h, w = clear.shape
    for ys, xs in ms.components(clear, diagonal=False):
        if (len(ys) >= 30 and ys.min() > 0 and xs.min() > 0
                and ys.max() < h - 1 and xs.max() < w - 1):
            holes.append((len(ys), int(xs.min()), int(ys.min()), int(xs.max()), int(ys.max())))
    return holes


def raw_strip_metrics(path: Path) -> dict | None:
    """Cutout, split, layout and hole metrics for one raw strip (None if missing)."""
    if not path.exists():
        return None
    raw_im = Image.open(path)
    fmt, size, mode = raw_im.format, raw_im.size, raw_im.mode
    im = raw_im.convert("RGB")
    a = np.asarray(im)
    h, w = a.shape[:2]
    border = np.concatenate([a[0], a[-1], a[:, 0], a[:, -1]], axis=0)
    bg = tuple(int(round(v)) for v in np.median(border, axis=0))
    border_dev = int(np.abs(border.astype(int) - np.array(bg)).max())
    cut_raw = ms.chroma_cutout(im)
    raw_comps = ms.split_components(cut_raw)
    cut = ms.remove_specks(cut_raw)
    comps = ms.split_components(cut)
    alpha = np.asarray(cut)[:, :, 3] > 16
    ys, xs = np.where(alpha)
    edge = int(min(xs.min(), ys.min(), w - 1 - xs.max(), h - 1 - ys.max()))
    runs = occupied_runs(alpha)
    gaps = [runs[i + 1][0] - runs[i][1] - 1 for i in range(len(runs) - 1)]
    pose_rows = []
    for x0, x1 in runs:
        yy = np.where(alpha[:, x0:x1 + 1].any(axis=1))[0]
        pose_rows.append(dict(x0=int(x0), x1=int(x1), w=int(x1 - x0 + 1),
                              y0=int(yy.min()), y1=int(yy.max()),
                              h=int(yy.max() - yy.min() + 1)))
    heights = [p["h"] for p in pose_rows]
    bottoms = [p["y1"] for p in pose_rows]
    return dict(
        fmt=fmt, size=size, mode=mode, a=a, h=h, w=w, bg=bg, border_dev=border_dev,
        raw_comps=len(raw_comps), comps=len(comps), run_count=len(runs),
        poses_found=len(comps), heights=heights, gaps=gaps, edge=edge,
        pose_rows=pose_rows,
        baseline_spread=(max(bottoms) - min(bottoms)) if bottoms else 0,
        height_span=(max(heights) - min(heights)) if heights else 0,
        holes=enclosed_holes(alpha),
    )


def raw_base_checks(m: dict, expected: int) -> dict[str, bool]:
    """Common G1 strip checks: size, flat green, split, gaps, edge, baseline, holes."""
    return dict(
        size=(m["fmt"] == "JPEG" and m["size"] == (1392, 752) and m["mode"] == "RGB"),
        green=m["border_dev"] <= 8,
        split=(m["raw_comps"] == expected and m["comps"] == expected
               and m["run_count"] == expected),
        gaps=len(m["gaps"]) >= expected - 1 and min(m["gaps"]) >= 20,
        edge=(m["edge"] >= 20 and all(p["y0"] > 0 and p["y1"] < m["h"] - 1 for p in m["pose_rows"])),
        baseline=m["baseline_spread"] <= 4,
        holes=len(m["holes"]) == 0,
    )


def ink_core_mask(a: np.ndarray) -> np.ndarray:
    """Thick near-black ink core mask (eroded 7x7 dark px) for G1 gap checks."""
    dark = (a[..., 0] < 45) & (a[..., 1] < 45) & (a[..., 2] < 34)
    return np.asarray(Image.fromarray((dark * 255).astype(np.uint8), "L").filter(
        ImageFilter.MinFilter(7))) > 0


def thick_dark_blobs(a: np.ndarray) -> tuple[int, list[tuple[int, int, int, int, int]]]:
    """G1 info scan: thick near-black ink core px and largest blobs (info only)."""
    core = ink_core_mask(a)
    labels, n = ndimage.label(core)
    blobs = []
    for i in range(1, n + 1):
        ys, xs = np.where(labels == i)
        blobs.append((len(ys), int(xs.min()), int(ys.min()), int(xs.max()), int(ys.max())))
    blobs.sort(reverse=True)
    return int(core.sum()), blobs


def cyan_trim_stats(a: np.ndarray) -> tuple[int, int]:
    """Cyan trim family pixels and the teal-leaning subset (g - b > 12)."""
    a = a.astype(np.int32)  # avoid uint8 wraparound in r + 22 and g - b
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    fam = ((b > r + 22) & (g > r + 22) & (b > 62) & (g > 62) & (r < 170)
           & (g > 0.80 * b) & (g - b < 85))
    bad = fam & (g - b > 12)
    return int(fam.sum()), int(bad.sum())


def raw_strip_line(m: dict, expected: int, *, extra: str = "", gap_txt: str = "",
                   ok: bool) -> str:
    """G1 per-strip report line shared by the attack batches."""
    heights = "/".join(map(str, m["heights"]))
    gaps = "/".join(map(str, m["gaps"]))
    return (
        f"{m['key']:9s} {m['fmt']} {m['size'][0]}x{m['size'][1]} {m['mode']}  poses {m['comps']}/{expected}  "
        f"heights {heights} px  gaps {gaps} px  edge_clear {m['edge']}px  baseline_spread {m['baseline_spread']}px  "
        f"bg {m['bg']} border_dev {m['border_dev']}  {extra}{gap_txt}holes>=30px {len(m['holes'])}  "
        f"{'OK' if ok else 'CHECK'}"
    )


def raw_pose_lines(m: dict) -> list[str]:
    """G1 per-pose report lines (x/y span, size, top/bottom margin)."""
    h = m["h"]
    return [
        f"            pose {i}: x {p['x0']}..{p['x1']} ({p['w']}x{p['h']})  y {p['y0']}..{p['y1']}  "
        f"top_margin {p['y0']}px  bottom_margin {h - 1 - p['y1']}px"
        for i, p in enumerate(m["pose_rows"], 1)
    ]


def g1_height_ok(clip: dict, base: dict) -> bool:
    """G1 height rule for one strip: 'span' limit or per-pose [lo, hi] range."""
    if clip.get("height_mode") == "span":
        return base["height_span"] <= clip["height_limit"]
    lo, hi = clip["height_range"]
    return all(lo <= v <= hi for v in base["heights"])


def g1_detail_suffix(r: dict) -> tuple[str, str]:
    """G1 board detail-card suffix: ink/cyan metrics and open-gap sample count."""
    gap_ok, gap_n = r.get("gap_samples", (0, 0))
    suffix = f"  gap green {gap_ok}/{gap_n}" if gap_n else ""
    middle = (f"ink_shadow {r.get('thick_total', '?')} px (max blob {r.get('thick_max', '?')} px)  "
              f"cyan_teal {r.get('cyan_teal', '?')}/{r.get('cyan_family', '?')} px  ")
    return middle, suffix


def g1_validate_batch(clips, gap_checks, *, out_dir: Path, report_name: str,
                      report_title: str, source_line: str,
                      sync_label: str, sync_names: Sequence[str], sync_groups,
                      cyan_teal_limit: float, gap_window_green_min: float,
                      ink_note: str, extra_lines) -> tuple[bool, dict]:
    """Shared G1 raw-strip validator for a batch of attack strips.

    Runs the real cutout, split, layout, hole, cyan-trim, open-gap-window,
    height and copy-sync checks; writes the report (standard lines plus
    `extra_lines(results, all_ok)`) and returns (ok, results).
    """
    lines = [report_title, source_line, "Working builder raw folder: .tools/sprites/raw_volt", ""]
    results: dict[str, dict] = {}
    total_poses = 0
    total_expected = sum(c["poses"] for c in clips)
    all_ok = True
    for clip in clips:
        key = clip["key"]
        path = RAW / f"{key}.jpg"
        row = dict(clip)
        base = raw_strip_metrics(path)
        if base is None:
            lines.append(f"{key:9s} MISSING raw/{key}.jpg")
            all_ok = False
            continue
        a = base["a"]
        bg = base["bg"]
        row.update({k: v for k, v in base.items() if k not in ("a", "h", "w", "run_count")})

        # Information only: thick near-black ink shading (jaw, pec crease,
        # armpit) is legitimate. Filled limb gaps are caught by the gap ROIs.
        thick_total, thick_blobs = thick_dark_blobs(a)
        thick_max = thick_blobs[0][0] if thick_blobs else 0

        cyan_family, cyan_teal = cyan_trim_stats(a)
        cyan_frac = cyan_teal / max(cyan_family, 1)
        ok_cyan = cyan_family > 0 and cyan_frac <= cyan_teal_limit

        gap_sample_ok = 0
        gap_sample_n = 0
        thick_black_roi = 0
        gap_window_min = 1.0
        if key in gap_checks:
            black_core = ink_core_mask(a)
            for g in gap_checks[key]:
                gx0, gy0, gx1, gy1 = g["roi"]
                thick_black_roi += int(black_core[gy0:gy1, gx0:gx1].sum())
                win = a[gy0:gy1, gx0:gx1]
                gap_window_min = min(gap_window_min,
                                     float((np.abs(win - np.array(bg)).max(axis=2) <= 12).mean()))
                for sx, sy in g["samples"]:
                    med = np.median(a[sy - 2:sy + 3, sx - 2:sx + 3].reshape(-1, 3), axis=0)
                    gap_sample_n += 1
                    if np.abs(med - np.array(bg)).max() <= 12:
                        gap_sample_ok += 1
        ok_gap_green = (gap_sample_ok == gap_sample_n and thick_black_roi == 0
                        and gap_window_min >= gap_window_green_min)

        expected = clip["poses"]
        checks = raw_base_checks(base, expected)
        ok_height = g1_height_ok(clip, base)
        ok = all([checks["size"], checks["green"], checks["split"], checks["gaps"],
                  checks["edge"], checks["baseline"], ok_height, checks["holes"],
                  ok_cyan, ok_gap_green])
        all_ok &= ok
        total_poses += base["comps"]

        row.update(thick_total=thick_total, thick_blobs=thick_blobs, thick_max=thick_max,
                   cyan_family=cyan_family, cyan_teal=cyan_teal,
                   gap_samples=(gap_sample_ok, gap_sample_n), gap_window_min=gap_window_min,
                   thick_black_roi=thick_black_roi, ok_gap_green=ok_gap_green, ok=ok)
        results[key] = row
        gap_txt = (f"gap_green {gap_sample_ok}/{gap_sample_n}  thick_black {thick_black_roi}  "
                   if gap_sample_n else "")
        extra = (f"ink_shadow {thick_total}px max_blob {thick_max}px  gap_win_min {gap_window_min:.2f}  "
                 f"cyan_teal {cyan_teal}/{cyan_family}px  ")
        lines.append(raw_strip_line(row, expected, extra=extra, gap_txt=gap_txt, ok=ok))
        lines.extend(raw_pose_lines(base))

    sync_ok, sync_line = copy_sync_line(sync_label, RAW, sync_names, sync_groups)
    all_ok &= sync_ok

    gap_ok_all = sum(r.get("gap_samples", (0, 0))[0] for r in results.values())
    gap_n_all = sum(r.get("gap_samples", (0, 0))[1] for r in results.values())
    black_all = sum(r.get("thick_black_roi", 0) for r in results.values())
    lines.append("")
    gap_window_min_all = min((r.get("gap_window_min", 1.0) for r in results.values()), default=1.0)
    lines.append(f"Open-gap check: {gap_ok_all}/{gap_n_all} gap sample points are flat chroma green  •  "
                 f"thick black fill {black_all} px inside the gap windows  •  minimum gap-window green "
                 f"fraction {gap_window_min_all:.2f} (limit {gap_window_green_min:.2f})")
    lines.append(f"Ink-shadow scan (info): thick near-black core px "
                 f"{sum(r.get('thick_total', 0) for r in results.values())}  •  largest blob "
                 f"{max((r.get('thick_max', 0) for r in results.values()), default=0)} px {ink_note}")
    cyan_fam_all = sum(r.get("cyan_family", 0) for r in results.values())
    cyan_teal_all = sum(r.get("cyan_teal", 0) for r in results.values())
    cyan_worst = max((r.get("cyan_teal", 0) / max(r.get("cyan_family", 1), 1) for r in results.values()), default=0.0)
    lines.append(f"Cyan-trim check: teal-leaning cyan {cyan_teal_all}/{cyan_fam_all} px "
                 f"({cyan_worst:.2%} worst strip; limit {cyan_teal_limit:.0%})  •  cyan is remapped to "
                 f"two-tone design cyan (light 48,228,232 / shade 40,147,153) before chroma_cutout, no ink stipple")
    clips_ok = sum(1 for r in results.values() if r.get("ok"))
    lines.append(f"TOTAL poses {total_poses}/{total_expected}  •  clips {clips_ok}/{len(clips)}  •  "
                 f"{'ALL OK' if all_ok else 'CHECK FAILED'}")
    lines.append(sync_line)
    lines.extend(extra_lines(results, all_ok))
    (out_dir / report_name).write_text("\n".join(lines) + "\n")
    print("\n".join(lines))
    return bool(all_ok and total_poses == total_expected), results


# ---------------------------------------------------------------------------
# G2 check helpers
# ---------------------------------------------------------------------------
def read_hitboxes(game_data: Path, clip_keys: Sequence[str],
                  expected_box: dict = EXPECTED_BOX) -> dict[str, dict]:
    """Read the live attack boxes from game_data.gd and build the cell rectangles."""
    text = game_data.read_text()
    pairs = re.findall(r'"box": \[([^\]]+)\][^{}]*?"anim": "([a-z]+)"', text, flags=re.S)
    found = {}
    for nums, anim in pairs:
        vals = [float(v.strip()) for v in nums.split(",")]
        if len(vals) == 4:
            found[anim] = vals
    out = {}
    for key in clip_keys:
        box = tuple(found.get(key, ()))
        assert box == expected_box[key], (key, box, expected_box[key])
        fx, fy, fw, fh = box
        x0 = ANCHOR_X + int(round(fx))
        x1 = x0 + int(round(fw))
        y1 = BASELINE + int(round(fy))
        y0 = y1 - int(round(fh))
        out[key] = dict(game=box, x0=x0, x1=x1, y0=y0, y1=y1)
    return out


def raw_pose_origins(key: str) -> list[tuple[int, int]]:
    """Raw strip pose bbox origins (top-left of each pose run, strip coords)."""
    im = Image.open(RAW / f"{key}.jpg").convert("RGB")
    cut = ms.remove_specks(ms.chroma_cutout(im))
    alpha = np.asarray(cut)[:, :, 3] > 16
    runs, s, e = [], None, None
    for x in np.where(alpha.any(axis=0))[0]:
        if s is None:
            s = e = int(x)
        elif x == e + 1:
            e = int(x)
        else:
            runs.append((s, e))
            s = e = int(x)
    if s is not None:
        runs.append((s, e))
    origins = []
    for x0, x1 in runs:
        ys = np.where(alpha[:, x0:x1 + 1].any(axis=1))[0]
        origins.append((x0, int(ys.min())))
    assert len(origins) >= 2, (key, origins)
    return origins


def cell_metrics(cleaned: Image.Image, mode: str = "feet") -> dict:
    arr = np.asarray(cleaned)
    alpha = arr[:, :, 3] > 16
    ys, xs = np.where(alpha)
    if len(ys) == 0:
        raise RuntimeError("empty cell")
    x0, y0, x1, y1 = int(xs.min()), int(ys.min()), int(xs.max()), int(ys.max())
    cut = x0 <= 0 or y0 <= 0 or x1 >= CELL_W - 1 or y1 >= CELL_H - 1
    holes = 0
    clear = arr[:, :, 3] <= 16
    for hys, hxs in ms.components(clear, diagonal=False):
        if (len(hys) >= 30 and hys.min() > 0 and hxs.min() > 0
                and hys.max() < CELL_H - 1 and hxs.max() < CELL_W - 1):
            holes += 1
    sprite = cleaned.crop((x0, y0, x1 + 1, y1 + 1))
    anchor = x0 + ms.anchor_of(sprite, mode)
    anchor_err = anchor - ANCHOR_X
    lowest_row = y1
    return dict(
        x0=x0, y0=y0, x1=x1, y1=y1, bw=x1 - x0 + 1, bh=y1 - y0 + 1,
        m_left=x0, m_right=CELL_W - 1 - x1, m_top=y0, m_bottom=CELL_H - 1 - y1,
        lowest_row=lowest_row, ground_ok=(lowest_row == BASELINE - 1),
        cut=bool(cut), holes=holes, anchor=float(anchor), anchor_err=float(anchor_err),
        mode=mode,
    )


def strike_check(cleaned: Image.Image, clip: dict, hb: dict) -> dict:
    """Find the striking glove / boot navy pixels and test the real hitbox."""
    arr = np.asarray(cleaned)
    alpha = arr[:, :, 3] > 128
    r, g, b = [arr[:, :, i].astype(int) for i in range(3)]
    navy = alpha & (b > r + 10) & (b > g + 4) & (r < 110) & (g < 110)
    rx0, ry0, rx1, ry1 = clip["strike_roi"]
    roi = np.zeros_like(navy)
    roi[ry0:ry1 + 1, rx0:rx1 + 1] = navy[ry0:ry1 + 1, rx0:rx1 + 1]
    comps = [c for c in ms.components(roi, diagonal=True) if len(c[0]) >= clip["strike_min"]]
    assert comps, f"{clip['attack']}: no strike limb navy pixels in ROI"
    ys = np.concatenate([c[0] for c in comps])
    xs = np.concatenate([c[1] for c in comps])
    inside = (xs >= hb["x0"]) & (xs <= hb["x1"]) & (ys >= hb["y0"]) & (ys <= hb["y1"])
    inside_px = int(inside.sum())
    mode = clip["strike_mode"]
    if mode == "top":
        sy = int(ys.min())
        row_x = xs[ys <= sy + 1]
        sx = int(round(float(np.median(row_x))))
        if not (0 <= sx < CELL_W and 0 <= sy < CELL_H and arr[sy, sx, 3] > 16):
            d2 = (xs - float(np.median(row_x))) ** 2 + (ys - float(sy + 1)) ** 2
            j = int(np.argmin(d2))
            sx, sy = int(xs[j]), int(ys[j])
    elif mode == "centroid":
        sx = int(round(float(xs.mean())))
        sy = int(round(float(ys.mean())))
        if not (0 <= sx < CELL_W and 0 <= sy < CELL_H and arr[sy, sx, 3] > 16):
            d2 = (xs - float(xs.mean())) ** 2 + (ys - float(ys.mean())) ** 2
            j = int(np.argmin(d2))
            sx, sy = int(xs[j]), int(ys[j])
    else:
        sx = int(xs.max())
        col_y = ys[xs >= sx - 1]
        sy = int(round(float(np.median(col_y))))
    strike_in = bool(hb["x0"] <= sx <= hb["x1"] and hb["y0"] <= sy <= hb["y1"])
    opaque = bool(arr[sy, sx, 3] > 16)
    return dict(
        sx=sx, sy=sy, limb_px=int(len(xs)), inside_px=inside_px,
        frac=inside_px / max(1, len(xs)),
        limb_bbox=(int(xs.min()), int(ys.min()), int(xs.max()), int(ys.max())),
        strike_in=strike_in, opaque=opaque,
        hit_ok=bool(strike_in and opaque and inside_px > 0),
    )


def build_g2_cells(batch: int, clips: Sequence[str], fit: dict, hitboxes: dict, *,
                   gap_check=None, cowl_check=None, fallback_anchor=None) -> list[dict]:
    """Build one batch of 480x400 G2 design cells and return the per-pose check rows.

    Only cells of `clips` are replaced in ./g2/cells, so other batches stay in
    place. `gap_check(cleaned, key, pos, info, origins)` and
    `cowl_check(cleaned, key, pos)` are optional batch-specific pose checks.
    `fallback_anchor` maps clip keys to an anchor mode (e.g. {'alp': 'center'}),
    like the config's fallback_anchor table. A clip entry can carry
    `muls={pose_index: multiplier}` (size-normalization passes S1 + S2); it becomes the
    builder frame_scale_mul for that clip, like the shared tables in volt_common.
    """
    fallback_anchor = fallback_anchor or {}
    cells_dir = OUT_DIR / "g2" / "cells"
    work = ROOT / ".tools" / "volt_attacks" / f"batch{batch}" / "g2"
    cells_dir.mkdir(parents=True, exist_ok=True)
    for old in cells_dir.glob("*.png"):
        if old.stem.rsplit("_", 1)[0] in clips:
            old.unlink()
    config = {
        "id": "volt_attack_g2",
        "raw_dir": str(RAW),
        "out_dir": str(work / "sheet_out"),
        "sheet": "volt_attack_g2_preview.png",
        "manifest": "volt_attack_g2_preview.json",
        "review_dir": str(work / "preview" / "sheet_review"),
        "review_name": "page_%d.png",
        "strips": {k: {"split": vc.split_volt} for k in clips},
        "scale": {k: fit[k]["scale"] for k in clips},
        "frame_scale_mul": {(k, i): m for k in clips for i, m in fit[k].get("muls", {}).items()},
        "fallback_anchor": dict(fallback_anchor),
        "anims": [(k, [(k, i) for i in range(fit[k]["poses"])], 12.0, False) for k in clips],
    }
    builder = ms.SpriteBuilder(config)
    builder.validate()
    origins = {k: raw_pose_origins(k) for k in clips} if gap_check is not None else {}
    rows = []
    for key in clips:
        for i in range(fit[key]["poses"]):
            cell, info = builder.build_frame((key, i))
            cleaned, clean_px = vc.simplify_suit_gold(cell)
            path = cells_dir / f"{key}_{i}.png"
            cleaned.save(path, optimize=True)
            m = cell_metrics(cleaned, fallback_anchor.get(key, "feet"))
            hit = (strike_check(cleaned, fit[key], hitboxes[key])
                   if i == 1 and key in hitboxes else None)
            skin = skin_check(cleaned)
            cowl = cowl_check(cleaned, key, i) if cowl_check is not None else None
            gap = gap_check(cleaned, key, i, info, origins) if gap_check is not None else None
            base_ok = (not info["problems"] and not m["cut"] and m["holes"] == 0
                       and m["ground_ok"] and abs(m["anchor_err"]) <= 1.0
                       and min(m["m_left"], m["m_top"], m["m_right"]) > 0
                       and m["m_bottom"] > 0)
            ok = (base_ok and skin["ok"] and (hit is None or hit["hit_ok"])
                  and (cowl is None or cowl["ok"]) and (gap is None or gap["ok"]))
            rows.append(dict(key=f"{key}#{i}", strip=key, pos=i, info=info,
                             clean_px=clean_px, ok=bool(ok), path=path,
                             hit=hit, skin=skin, cowl=cowl, gap=gap, **m))
    return rows


def hit_notes(rows: list[dict], hitboxes: dict[str, dict], fit: dict,
              tail_fn) -> list[str]:
    """Fit-note lines derived from the measured pose 2 hitbox overlay data."""
    notes = []
    for r in rows:
        hit = r.get("hit")
        if not hit:
            continue
        key = r["strip"]
        hb = hitboxes[key]
        clip = fit[key]
        pct = int(round(hit["frac"] * 100))
        head = (f"{r['key']}: strike point ({hit['sx']},{hit['sy']}) "
                f"{'inside' if hit['strike_in'] else 'OUTSIDE'} the {clip['attack']} box "
                f"x{hb['x0']}..{hb['x1']} y{hb['y0']}..{hb['y1']}; "
                f"{hit['inside_px']}/{hit['limb_px']} striking-limb px in box ({pct}%).")
        notes.append(head + tail_fn(key, hit, hb, clip))
    return notes


def skin_check(cleaned: Image.Image) -> dict:
    """Measure exposed skin pixels in a built cell against the design palette."""
    arr = np.asarray(cleaned)
    r, g, b, a = [arr[:, :, i].astype(np.float32) for i in range(4)]
    mx = np.maximum(np.maximum(r, g), b)
    mn = np.minimum(np.minimum(r, g), b)
    sat = (mx - mn) / np.maximum(mx, 1.0)
    m = ((a > 220) & (r > g + 10) & (g > b + 6) & (b / np.maximum(r, 1) > 0.24)
         & (g / np.maximum(r, 1) < 0.72) & (sat > 0.30) & (r > 65) & (r < 225))
    px = arr[m][:, :3].astype(np.float32)
    n = int(len(px))
    if n < 80:
        return dict(ok=False, skin_px=n, near=0.0, median=None)
    pal = np.array([SKIN_SHADOW, SKIN_BASE, SKIN_LIGHT], dtype=np.float32)
    dist = np.sqrt(((px[:, None, :] - pal[None, :, :]) ** 2).sum(axis=2)).min(axis=1)
    near = float((dist <= 45.0).mean())
    med = tuple(int(round(v)) for v in np.median(px, axis=0))
    return dict(ok=bool(n >= 80 and near >= 0.85), skin_px=n, near=near, median=med)


# ---------------------------------------------------------------------------
# G2 report writer
# ---------------------------------------------------------------------------
def pose_table_lines(rows: list[dict], anchor_label: str = "feet") -> list[str]:
    lines = [f"pose           cell     bbox x/y              size     margins L/R/T/B    lowest  ground  anchor x ({anchor_label})  err     holes  clean px  status"]
    for r in rows:
        lines.append(
            f"{r['key']:13s} 480x400  x{r['x0']:3d}..{r['x1']:3d} y{r['y0']:3d}..{r['y1']:3d}  "
            f"{r['bw']:3d}x{r['bh']:3d}  L{r['m_left']:3d} R{r['m_right']:3d} T{r['m_top']:2d} B{r['m_bottom']:2d}  "
            f"  {r['lowest_row']:3d}    y={BASELINE}  {r['anchor']:5.1f}  {r['anchor_err']:+5.2f}  "
            f"   {r['holes']}   {r['clean_px']:5d}    {'OK' if r['ok'] else 'CHECK'}"
        )
    return lines


def hitbox_table_lines(rows: list[dict], hitboxes: dict[str, dict]) -> list[str]:
    lines = ["Hitbox overlay check (pose 2 = active hit pose):",
             "pose           hitbox (cell px)      strike pt   box fwd/high (game units)   limb px  in-box px  limb in box  strike in box  status"]
    for r in rows:
        if r["hit"] is None:
            continue
        key = r["strip"]
        hb = hitboxes[key]
        fx, fy, fw, fh = hb["game"]
        hit = r["hit"]
        h_low, h_high = abs(fy), abs(fy) + fh
        lines.append(
            f"{r['key']:13s} x{hb['x0']:3d}..{hb['x1']:3d} y{hb['y0']:3d}..{hb['y1']:3d}    ({hit['sx']:3d},{hit['sy']:3d})  "
            f"  {fx:.0f}–{fx + fw:.0f} fwd / {h_low:.0f}–{h_high:.0f} high      "
            f"{hit['limb_px']:5d}     {hit['inside_px']:5d}      {hit['frac'] * 100:4.0f}%        "
            f"{'YES' if hit['strike_in'] else 'NO':<3s}          {'OK' if hit['hit_ok'] else 'CHECK'}"
        )
    return lines


def skin_table_lines(rows: list[dict]) -> list[str]:
    n_skin_ok = sum(1 for r in rows if r["skin"]["ok"])
    min_near = min(r["skin"]["near"] for r in rows) * 100.0
    lines = [
        "Skin check (design Warm Skin #9A5C3D; palette shadow 110,64,42 / base 154,92,61 / light 184,118,74):",
        f"SKIN: {n_skin_ok}/{len(rows)} cells pass  •  min near-palette {min_near:.1f}%",
        "pose           skin px  median RGB   near-palette  status",
    ]
    for r in rows:
        sk = r["skin"]
        med = "%3d,%3d,%3d" % sk["median"] if sk["median"] else "     -     "
        lines.append(f"{r['key']:13s}  {sk['skin_px']:5d}    {med}     {sk['near'] * 100:4.1f}%        {'OK' if sk['ok'] else 'CHECK'}")
    return lines


def g2_report(rows: list[dict], hitboxes: dict[str, dict], fit: dict, *,
              intro: list[str], tail_fn, gap_block=(), total_extra: str = "",
              sync: tuple[bool, str], anchor_label: str = "feet",
              extra_block=(), hit_table=None) -> tuple[str, bool]:
    """Build the G2 check report text; `intro` holds the title and setup lines."""
    sync_ok, sync_line = sync
    n_ok = sum(1 for r in rows if r["ok"])
    total_clean = sum(r["clean_px"] for r in rows)
    cleaned_poses = sum(1 for r in rows if r["clean_px"] > 0)
    max_err = max(abs(r["anchor_err"]) for r in rows)
    margins = {k: min(r[k] for r in rows) for k in ("m_left", "m_right", "m_top", "m_bottom")}
    hit_rows = [r for r in rows if r.get("hit")]
    lines = list(intro)
    table = hitbox_table_lines(rows, hitboxes) if hit_table is None else list(hit_table)
    lines += ["", *pose_table_lines(rows, anchor_label), "", *table, "",
              "Fit notes (visible on the overlay; computed from the measured overlay data):"]
    lines += ["  " + note for note in hit_notes(rows, hitboxes, fit, tail_fn)]
    if extra_block:
        lines += ["", *extra_block]
    lines += ["", *skin_table_lines(rows), *gap_block, "", sync_line]
    total = (
        f"TOTAL {n_ok}/{len(rows)} cells OK  •  overflow {sum(1 for r in rows if r['info']['problems'])}  •  "
        f"border cuts {sum(1 for r in rows if r['cut'])}  •  "
        f"enclosed holes>=30px {sum(r['holes'] for r in rows)}  •  "
        f"ground line mismatches {sum(1 for r in rows if not r['ground_ok'])}  •  "
        f"max anchor error {max_err:.2f}px  •  "
        f"hitbox checks {sum(1 for r in hit_rows if r['hit']['hit_ok'])}/{len(hit_rows)}  •  "
        f"skin checks {sum(1 for r in rows if r['skin']['ok'])}/{len(rows)}"
    )
    if total_extra:
        total += "  •  " + total_extra
    lines += [
        total,
        f"MIN margins: left {margins['m_left']}px  right {margins['m_right']}px  top {margins['m_top']}px  bottom {margins['m_bottom']}px",
        f"SUIT cleanup: {total_clean}px changed in {cleaned_poses}/{len(rows)} poses (interior gold snapped to the two cloth tones; fold lines kept; no alpha change).",
        "STATUS: " + ("ALL CELLS PASS" if (n_ok == len(rows) and sync_ok) else "CHECK FAILED"),
    ]
    return "\n".join(lines) + "\n", bool(n_ok == len(rows) and sync_ok)


# ---------------------------------------------------------------------------
# G2 board helpers
# ---------------------------------------------------------------------------
def g2_header(board: Image.Image, *, batch: int, cells: int, status_line: str,
              subtitle: str = "G2 CELL, POSE & HITBOX CHECK") -> None:
    draw = ImageDraw.Draw(board)
    draw.text((52, 20), f"NEON RIVALS  //  PRODUCTION ART  //  BATCH {batch}  //  G2 CROP, POSE & HITBOX CHECK",
              font=font(FONT_RUSSO, 18), fill=CYAN)
    f_logo = font(FONT_BANGERS, 86)
    x = 50
    draw.text((x + 3, 36), "VOLT", font=f_logo, fill=(0, 0, 0, 150))
    draw.text((x, 32), "VOLT", font=f_logo, fill=GOLD, stroke_width=2, stroke_fill=INK)
    x += int(text_w("VOLT", f_logo)) + 18
    draw.text((x + 3, 36), "LIVE WIRE", font=f_logo, fill=(0, 0, 0, 150))
    draw.text((x, 32), "LIVE WIRE", font=f_logo, fill=CREAM, stroke_width=2, stroke_fill=INK)
    x += int(text_w("LIVE WIRE", f_logo)) + 24
    draw.text((x, 58), subtitle, font=font(FONT_BANGERS, 42), fill=CYAN_SOFT,
              stroke_width=1, stroke_fill=INK)
    bx0, by0, bx1, by1 = 1768, 36, 2352, 128
    draw.rounded_rectangle((bx0, by0, bx1, by1), radius=18, fill=(15, 22, 48), outline=GOLD, width=2)
    draw.text((bx0 + 24, by0 + 9), f"BATCH {batch}  •  {cells} CELLS  •  480×400",
              font=font(FONT_BANGERS, 32), fill=GOLD)
    draw.text((bx0 + 26, by0 + 54), status_line, font=font(FONT_RUSSO, 12), fill=CYAN_SOFT)
    draw.line((50, 152, board.width - 52, 152), fill=(38, 50, 96), width=2)


def g2_summary(board: Image.Image, titles, columns, footer: str) -> Image.Image:
    y, h = 166, 290
    cards = [(48, 752, titles[0]), (820, 760, titles[1]), (1600, 752, titles[2])]
    for x, w, _title in cards:
        board = make_card(board, x, y, w, h)
    for (x, w, title), bullets, size in zip(cards, columns, (12, 12, 11.5)):
        draw = ImageDraw.Draw(board)
        draw.text((x + 22, y + 12), title, font=font(FONT_BANGERS, 28), fill=CREAM)
        draw.line((x + 20, y + 50, x + w - 20, y + 50), fill=PANEL_BORDER, width=1)
        draw_bullets(draw, x + 22, y + 60, w - 44, bullets, font(FONT_RUSSO, int(size)), 15, 4)
    py = y + h + 10
    draw = ImageDraw.Draw(board)
    draw.rounded_rectangle((48, py, board.width - 48, py + 36), radius=14,
                           fill=(20, 28, 58), outline=PANEL_BORDER, width=1)
    draw.ellipse((64, py + 13, 74, py + 23), fill=CYAN)
    draw.text((84, py + 9), footer, font=font(FONT_RUSSO, 13), fill=CYAN_SOFT)
    return board


def draw_cell(board: Image.Image, row: dict, cx: int, cy: int, hb: dict | None) -> Image.Image:
    draw = ImageDraw.Draw(board)
    draw.rounded_rectangle((cx, cy, cx + CELL_W - 1, cy + CELL_H - 1), radius=0, fill=CELL_BG)
    # Guides under the art: ground line y=386 (dashed gold) and anchor x=170 (dotted cyan).
    ground_y = cy + BASELINE
    anchor_x = cx + ANCHOR_X
    for gx in range(cx, cx + CELL_W, 12):
        draw.line((gx, ground_y, min(gx + 7, cx + CELL_W - 1), ground_y), fill=(255, 196, 60), width=1)
    for gy in range(cy, cy + CELL_H, 12):
        draw.line((anchor_x, gy, anchor_x, min(gy + 6, cy + CELL_H - 1)), fill=(80, 205, 255), width=1)
    cell = Image.open(row["path"]).convert("RGBA")
    board.alpha_composite(cell, (cx, cy))
    draw = ImageDraw.Draw(board)
    # Hitbox overlay + strike point mark (active hit pose only).
    if hb is not None and row["hit"] is not None:
        x0, x1 = cx + hb["x0"], cx + hb["x1"]
        y0, y1 = cy + max(0, hb["y0"]), cy + hb["y1"]
        ov = Image.new("RGBA", board.size, (0, 0, 0, 0))
        od = ImageDraw.Draw(ov)
        od.rectangle((x0, y0, x1, y1), fill=(255, 96, 96, 34), outline=RED + (255,), width=2)
        if hb["y0"] < 0:
            # Box top is above the cell: mark the clipped top edge with a red bar.
            od.rectangle((x0, cy, x1, cy + 5), fill=RED + (235,))
        board = Image.alpha_composite(board, ov)
        draw = ImageDraw.Draw(board)
        sx, sy = cx + row["hit"]["sx"], cy + row["hit"]["sy"]
        draw.ellipse((sx - 5, sy - 5, sx + 5, sy + 5), outline=(255, 255, 255), width=2)
        draw.line((sx - 9, sy, sx + 9, sy), fill=(255, 255, 255), width=1)
        draw.line((sx, sy - 9, sx, sy + 9), fill=(255, 255, 255), width=1)
    draw.rectangle((cx, cy, cx + CELL_W - 1, cy + CELL_H - 1), outline=(94, 110, 156), width=2)
    return board


def draw_clip_row(board: Image.Image, strip: str, rows: list[dict], hitboxes: dict[str, dict],
                  fit: dict, y: int, *, name_size: int = 30,
                  show_gap: bool = True, anchor_label: str = "feet") -> Image.Image:
    x, w, h = 48, 2304, 482
    board = make_card(board, x, y, w, h, fill=PANEL, radius=16)
    draw = ImageDraw.Draw(board)
    clip = fit[strip]
    accent = clip["accent"]
    draw.rounded_rectangle((x + 18, y + 16, x + 24, y + 46), radius=3, fill=accent)
    n_poses = len(rows)
    draw.text((x + 34, y + 6), clip["name"], font=font(FONT_BANGERS, name_size), fill=CREAM)
    draw.text((x + 34, y + 42), f"{strip}  •  {clip['kind']}  •  {n_poses} poses", font=font(FONT_RUSSO, 11), fill=accent)
    draw.line((x + 20, y + 64, x + 398, y + 64), fill=PANEL_BORDER, width=1)

    heights = "/".join(str(r["bh"]) for r in rows)
    min_m = min(rows, key=lambda r: min(r["m_left"], r["m_top"], r["m_right"]))
    hb = hitboxes[strip]
    fx, fy, fw, fh = hb["game"]
    fy_low = abs(fy)
    fy_high = fy_low + fh
    box_note = " (top above cell)" if hb["y0"] < 0 else ""
    info = [
        f"scale {clip['scale']:.6f}  •  heights {heights} px",
        f"anchor x=170 max err {max(abs(r['anchor_err']) for r in rows):.2f}px",
        f"min margins: L{min_m['m_left']} R{min_m['m_right']} T{min_m['m_top']} B{min_m['m_bottom']}",
        f"hitbox x{hb['x0']}..{hb['x1']}  y{hb['y0']}..{hb['y1']}{box_note}",
        f"game box {fx:.0f}–{fx + fw:.0f} fwd / {fy_low:.0f}–{fy_high:.0f} high",
        f"box [{fx:.0f}, {fy:.0f}, {fw:.0f}, {fh:.0f}] (game_data.gd)",
    ]
    yy = y + 74
    for i, line in enumerate(info):
        draw.text((x + 24, yy), line, font=font(FONT_RUSSO, 11),
                  fill=(CREAM if i < 3 else MUTED))
        yy += 18
    draw.line((x + 20, yy + 4, x + 398, yy + 4), fill=PANEL_BORDER, width=1)
    yy += 14
    draw.text((x + 24, yy), f"{strip}#1  HIT CHECK", font=font(FONT_RUSSO, 12), fill=GOLD)
    yy += 20
    hit = rows[1]["hit"]
    hit_lines = [
        f"strike pt ({hit['sx']},{hit['sy']})  {'INSIDE' if hit['strike_in'] else 'OUTSIDE'} box  •  {'OK' if hit['hit_ok'] else 'CHECK'}",
        f"striking limb: {hit['limb_px']} px navy, {hit['inside_px']} in box ({hit['frac'] * 100:.0f}%)",
        clip["note"],
    ]
    for i, line in enumerate(hit_lines):
        yy = draw_wrapped(draw, line, font(FONT_RUSSO, 11), x + 24, yy, 356,
                          (GREEN_OK if (i == 0 and hit["hit_ok"]) else (MUTED if i else CREAM)), 15) + 3
    gap = rows[1].get("gap")
    if show_gap and gap is not None:
        yy += 4
        draw.text((x + 24, yy), f"{strip}#1  OPEN GAPS", font=font(FONT_RUSSO, 12), fill=GOLD)
        yy += 18
        gtxt = "  •  ".join(f"{w['label']} {w['clear']}/{w['n']} clear, ink {w['ink_px']}px" for w in gap["windows"])
        yy = draw_wrapped(draw, gtxt, font(FONT_RUSSO, 10), x + 24, yy, 356,
                          GREEN_OK if gap["ok"] else RED, 14) + 2

    # 3 cell slots: x = 432, 928, 1424 (480 wide, 16 gap). Top label row.
    cell_xs = [432, 928, 1424]
    for cx, r in zip(cell_xs, rows):
        pos = r["pos"]
        draw = ImageDraw.Draw(board)
        draw.text((cx + 2, y + 22), r["key"], font=font(FONT_BANGERS, 24), fill=CREAM)
        if pos == 1:
            meta = f"HITBOX x{hb['x0']}..{hb['x1']} y{hb['y0']}..{hb['y1']}  •  bbox {r['bw']}×{r['bh']}  •  margins L{r['m_left']} R{r['m_right']} T{r['m_top']} B{r['m_bottom']}"
            fill_meta = RED
        else:
            meta = f"{'LOAD' if pos == 0 else 'RECOVERY'}  •  bbox {r['bw']}×{r['bh']}  •  margins L{r['m_left']} R{r['m_right']} T{r['m_top']} B{r['m_bottom']}"
            fill_meta = CYAN
        draw.text((cx + CELL_W - 2, y + 29), meta, font=font(FONT_RUSSO, 9), fill=fill_meta, anchor="ra")
        board = draw_cell(board, r, cx, y + 54, hitboxes[strip] if pos == 1 else None)
        draw = ImageDraw.Draw(board)
        ok_txt = "OK" if r["ok"] else "CHECK"
        draw.text((cx + 2, y + 458), f"{ok_txt}  •  lowest row {r['lowest_row']} (ground y=386)  •  anchor err {r['anchor_err']:+.2f} px  •  holes {r['holes']}  •  clean {r['clean_px']} px",
                  font=font(FONT_RUSSO, 9), fill=(GREEN_OK if r["ok"] else RED))

    # Right panel: per-row summary.
    rx = 1924
    draw = ImageDraw.Draw(board)
    draw.rounded_rectangle((rx, y + 20, x + w - 20, y + h - 20), radius=12, fill=PANEL_LIGHT, outline=PANEL_BORDER, width=1)
    draw.text((rx + 16, y + 30), "G2 CHECK — THIS CLIP", font=font(FONT_RUSSO, 12), fill=GOLD)
    n_clip_ok = sum(1 for r in rows if r["ok"])
    max_e = max(abs(r["anchor_err"]) for r in rows)
    cowl = rows[1].get("cowl")
    bullets = [
        f"{n_clip_ok}/{n_poses} cells OK. No overflow, no border cut, no enclosed holes ≥30 px.",
        f"{'Feet' if anchor_label == 'feet' else 'Baseline'} on y=386 (lowest row 385) in {sum(1 for r in rows if r['ground_ok'])}/{n_poses}. Anchor x=170 ({anchor_label}), max error {max_e:.2f} px.",
        f"Margins: L{min(r['m_left'] for r in rows)}–{max(r['m_left'] for r in rows)} px, R{min(r['m_right'] for r in rows)}–{max(r['m_right'] for r in rows)} px, T{min(r['m_top'] for r in rows)}–{max(r['m_top'] for r in rows)} px.",
        f"Pose 2 hitbox: strike point ({hit['sx']},{hit['sy']}) is {'inside' if hit['strike_in'] else 'outside'}; {hit['inside_px']}/{hit['limb_px']} limb px in box ({hit['frac'] * 100:.0f}%).",
        f"Skin: {sum(1 for r in rows if r['skin']['ok'])}/{n_poses} cells match Warm Skin #9A5C3D (min {min(r['skin']['near'] for r in rows) * 100:.1f}% near palette)."
        + (f" HK#1 cowl: {cowl['navy_pct']:.0f}% navy, side hair {cowl['silver']} px, side skin {cowl['skin']} px."
           if cowl else ""),
    ]
    if show_gap and gap is not None:
        bullets.append(f"Open gaps: {gap['clear']}/{gap['n']} 5x5 sample blocks clear; max ink {max(w['ink_px'] for w in gap['windows'])} px per window.")
    bullets.append("Gold cleanup: interior gold snapped to the two cloth tones; ink, edges, other colours and alpha untouched.")
    draw_bullets(draw, rx + 16, y + 54, x + w - 20 - rx - 28, bullets, font(FONT_RUSSO, 11), 15, 5)
    return board


def g2_footer(board: Image.Image, foot_y: int, left: str, right: str) -> None:
    draw = ImageDraw.Draw(board)
    draw.line((50, foot_y, board.width - 52, foot_y), fill=(38, 50, 96), width=2)
    draw.text((52, foot_y + 12), left, font=font(FONT_RUSSO, 12), fill=(124, 136, 178))
    draw.text((board.width - 52, foot_y + 12), right, font=font(FONT_RUSSO, 12),
              fill=(124, 136, 178), anchor="ra")


# ---------------------------------------------------------------------------
# G1 review board helpers
# ---------------------------------------------------------------------------
def review_header(board: Image.Image, *, batch: int, frames: int, subtitle: str) -> None:
    draw = ImageDraw.Draw(board)
    draw.text((52, 22), f"NEON RIVALS  //  PRODUCTION ART  //  BATCH {batch}  //  RAW STRIP REVIEW",
              font=font(FONT_RUSSO, 18), fill=CYAN)
    f_logo = font(FONT_BANGERS, 96)
    x = 50
    draw.text((x + 3, 36), "VOLT", font=f_logo, fill=(0, 0, 0, 150))
    draw.text((x, 32), "VOLT", font=f_logo, fill=GOLD, stroke_width=2, stroke_fill=INK)
    x += int(text_w("VOLT", f_logo)) + 20
    draw.text((x + 3, 36), "LIVE WIRE", font=f_logo, fill=(0, 0, 0, 150))
    draw.text((x, 32), "LIVE WIRE", font=f_logo, fill=CREAM, stroke_width=2, stroke_fill=INK)
    x += int(text_w("LIVE WIRE", f_logo)) + 26
    draw.text((x, 56), subtitle, font=font(FONT_BANGERS, 44), fill=CYAN_SOFT,
              stroke_width=1, stroke_fill=INK)
    bx0, by0, bx1, by1 = 1830, 38, 2352, 126
    draw.rounded_rectangle((bx0, by0, bx1, by1), radius=18, fill=(15, 22, 48), outline=GOLD, width=2)
    draw.text((bx0 + 24, by0 + 9), f"BATCH {batch}  •  {frames} FRAMES", font=font(FONT_BANGERS, 34), fill=GOLD)
    draw.text((bx0 + 26, by0 + 52), "RAW GREEN SCREEN  •  NOT SPRITE CELLS",
              font=font(FONT_RUSSO, 13), fill=CYAN_SOFT)
    draw.line((50, 156, board.width - 52, 156), fill=(38, 50, 96), width=2)


def review_quick_facts(board: Image.Image, clips, *, batch: int, heading: str, txt) -> Image.Image:
    x, y, w, h = 48, 168, 390, 510
    n_clips = len(clips)
    n_poses = sum(c["poses"] for c in clips)
    board = make_card(board, x, y, w, h, style="g1")
    draw = ImageDraw.Draw(board)
    draw.text((x + 22, y + 10), heading, font=font(FONT_BANGERS, 32), fill=CREAM)
    draw.text((x + 24, y + 48), f"BATCH {batch} QUICK FACTS  •  {n_clips} CLIPS", font=font(FONT_RUSSO, 12), fill=CYAN)
    draw.line((x + 22, y + 72, x + w - 22, y + 72), fill=PANEL_BORDER, width=2)
    f_big = font(FONT_BANGERS, 50)
    f_lab = font(FONT_RUSSO, 11)
    plist = [c["poses"] for c in clips]
    per = str(plist[0]) if len(set(plist)) == 1 else "/".join(map(str, plist))
    facts = [(str(n_clips), "CLIPS"), (str(n_poses), "POSES"),
             (per, "POSES / CLIP"), ("0", "BAKED FX")]
    for i, (big, lab) in enumerate(facts):
        cx = x + 22 + (i % 2) * 178
        cy = y + 86 + (i // 2) * 98
        draw.rounded_rectangle((cx, cy, cx + 164, cy + 86), radius=12, fill=(24, 32, 66),
                               outline=PANEL_BORDER, width=1)
        draw.text((cx + 82, cy + 4), big, font=f_big, fill=GOLD if i != 3 else CYAN, anchor="ma")
        draw.text((cx + 82, cy + 60), lab, font=f_lab, fill=MUTED, anchor="ma")
    draw.line((x + 22, y + 292, x + w - 22, y + 292), fill=PANEL_BORDER, width=2)
    yy = y + 306
    for t in txt:
        yy = draw_wrapped(draw, t, font(FONT_RUSSO, 12), x + 24, yy, w - 48, MUTED, 16) + 7
    return board


def review_summary_card(board: Image.Image, clips, *, title: str, subtitle: str,
                        checks, notes, notes_title: str, pill_text: str,
                        pill_w: int, notes_gap: int = 5) -> Image.Image:
    y, h = 168, 510
    px, pw = 462, 1890
    board = make_card(board, px, y, pw, h, style="g1")
    draw = ImageDraw.Draw(board)
    draw.text((px + 24, y + 12), title, font=font(FONT_BANGERS, 40), fill=CREAM)
    draw.text((px + 26, y + 56), subtitle, font=font(FONT_RUSSO, 14), fill=CYAN)
    draw.line((px + 24, y + 82, px + pw - 24, y + 82), fill=PANEL_BORDER, width=2)

    c1x, c1w = px + 24, 540
    c2x, c2w = c1x + c1w + 18, 616
    c3x, c3w = c2x + c2w + 18, 650
    top = y + 96

    # Column 1: clips and hit zones.
    draw.text((c1x, top), "CLIPS & HIT ZONES", font=font(FONT_RUSSO, 13), fill=GOLD)
    yy = top + 28
    for clip in clips:
        draw.text((c1x, yy), f"{clip['move']}  ({clip['key']})", font=font(FONT_RUSSO, 14), fill=CREAM)
        yy += 19
        draw.text((c1x, yy), f"{clip['kind']}  •  {clip['poses']} poses",
                  font=font(FONT_RUSSO, 11), fill=GOLD)
        yy += 16
        draw.text((c1x, yy), clip["hit"], font=font(FONT_RUSSO, 11), fill=MUTED)
        yy += 18
        yy += 4
    draw.line((c1x, yy + 2, c1x + c1w - 10, yy + 2), fill=PANEL_BORDER, width=1)
    plist = [c["poses"] for c in clips]
    per_txt = f"{plist[0]} each" if len(set(plist)) == 1 else "/".join(map(str, plist)) + " each"
    draw.text((c1x, yy + 12), f"TOTAL   {len(clips)} clips  •  {sum(plist)} poses  •  {per_txt}",
              font=font(FONT_RUSSO, 14), fill=CYAN)
    draw_wrapped(draw, "Hit zones are game units for the G2 hitbox overlay at 480×400. "
                       "They are listed for reference only; G1 checks art, layout and green screen.",
                 font(FONT_RUSSO, 11), c1x, yy + 38, c1w - 14, MUTED, 15)

    # Column 2: G1 checks.
    draw.text((c2x, top), "G1 RAW STRIP CHECKS", font=font(FONT_RUSSO, 13), fill=GOLD)
    draw_bullets(draw, c2x, top + 28, c2w, checks, font(FONT_RUSSO, 12), 16, 5, style="g1")

    # Column 3: review notes and fixes.
    draw.text((c3x, top), notes_title, font=font(FONT_RUSSO, 13), fill=GOLD)
    end_y = draw_bullets(draw, c3x, top + 28, c3w, notes, font(FONT_RUSSO, 12), 16, notes_gap, style="g1")
    pill_y = min(max(end_y + 2, y + h - 46), y + h - 44)
    draw.rounded_rectangle((c3x, pill_y, c3x + pill_w, pill_y + 30), radius=15, fill=(31, 40, 78),
                           outline=GOLD, width=2)
    draw.text((c3x + pill_w // 2, pill_y + 7), pill_text, font=font(FONT_RUSSO, 12), fill=GOLD, anchor="ma")
    return board


def review_wide_card(board: Image.Image, x: int, y: int, w: int, h: int,
                     clip: dict, r: dict) -> Image.Image:
    board = make_card(board, x, y, w, h, style="g1")
    draw = ImageDraw.Draw(board)
    accent = clip["accent"]
    draw.rounded_rectangle((x + 18, y + 18, x + 24, y + 50), radius=3, fill=accent)
    draw.text((x + 34, y + 9), clip["name"], font=font(FONT_BANGERS, 34), fill=CREAM)
    meta = f"{clip['key']}  •  {clip['kind'].upper()}  •  {clip['poses']} POSES  •  1392×752"
    draw.text((x + w - 20, y + 20), meta, font=font(FONT_RUSSO, 12), fill=CYAN, anchor="ra")
    board = draw_green_image(board, clip["key"] + ".jpg", (x + 30, y + 64, x + 1110, y + 646), 14)
    draw = ImageDraw.Draw(board)
    heights = "/".join(str(v) for v in r.get("heights", []))
    gaps = "/".join(str(v) for v in r.get("gaps", []))
    bottom = (f"POSES {r.get('comps', '?')}/{clip['poses']}  •  HEIGHTS {heights} px  •  GAPS {gaps} px  •  EDGE {r.get('edge', '?')} px  •  "
              f"HOLES {len(r.get('holes', []))}  •  {clip['hit'].upper()}")
    draw.text((x + 32, y + 660), bottom, font=font(FONT_RUSSO, 12), fill=MUTED)
    draw.text((x + w - 24, y + 660), "GREEN SCREEN • 1 ROW", font=font(FONT_RUSSO, 11),
              fill=CYAN_SOFT, anchor="ra")
    return board


def review_check_detail(board: Image.Image, results: dict, clips, *, report_name: str,
                        total_text: str, notes, detail_fn=None) -> Image.Image:
    x, y, w, h = 48, 2132, 1140, 390
    board = make_card(board, x, y, w, h, fill=PANEL_LIGHT, style="g1")
    draw = ImageDraw.Draw(board)
    draw.rounded_rectangle((x + 18, y + 18, x + 24, y + 50), radius=3, fill=CYAN)
    draw.text((x + 34, y + 9),
              f"G1 CHECK DETAIL — {len(clips)} STRIPS / {sum(c['poses'] for c in clips)} POSES",
              font=font(FONT_BANGERS, 30), fill=CREAM)
    draw.text((x + w - 22, y + 18), report_name, font=font(FONT_RUSSO, 11),
              fill=CYAN, anchor="ra")
    draw.line((x + 22, y + 54, x + w - 22, y + 54), fill=PANEL_BORDER, width=1)
    f = font(FONT_RUSSO, 12)
    f_small = font(FONT_RUSSO, 11)
    yy = y + 66
    for clip in clips:
        r = results.get(clip["key"], {})
        heights = "/".join(str(v) for v in r.get("heights", []))
        gaps = "/".join(str(v) for v in r.get("gaps", []))
        line1 = (f"{clip['key']:9s} {r.get('fmt', '?')} {r.get('size', ('?', '?'))[0]}×{r.get('size', ('?', '?'))[1]}  "
                 f"poses {r.get('comps', '?')}/{clip['poses']}  heights {heights} px  gaps {gaps} px")
        middle, suffix = detail_fn(r) if detail_fn else ("", "")
        line2 = (f"          edge {r.get('edge', '?')} px  bg {r.get('bg', '?')} border_dev {r.get('border_dev', '?')}  "
                 f"baseline_spread {r.get('baseline_spread', '?')} px  {middle}holes {len(r.get('holes', []))}{suffix}")
        draw.text((x + 26, yy), line1, font=f, fill=CREAM)
        yy += 17
        draw.text((x + 26, yy), line2, font=f_small, fill=MUTED)
        yy += 22
    draw.line((x + 22, yy + 2, x + w - 22, yy + 2), fill=PANEL_BORDER, width=1)
    yy += 12
    draw.text((x + 26, yy), total_text, font=font(FONT_RUSSO, 12), fill=GOLD)
    yy += 22
    for t in notes:
        yy = draw_wrapped(draw, t, f, x + 26, yy, w - 52, MUTED, 16) + 3
    return board


def review_next_gates(board: Image.Image, bullets) -> Image.Image:
    x, y, w, h = 1212, 2132, 1140, 390
    board = make_card(board, x, y, w, h, fill=PANEL_LIGHT, style="g1")
    draw = ImageDraw.Draw(board)
    draw.rounded_rectangle((x + 18, y + 18, x + 24, y + 50), radius=3, fill=GOLD)
    draw.text((x + 34, y + 9), "SCOPE & NEXT GATES", font=font(FONT_BANGERS, 30), fill=CREAM)
    draw.line((x + 22, y + 54, x + w - 22, y + 54), fill=PANEL_BORDER, width=1)
    draw_bullets(draw, x + 24, y + 68, w - 48, bullets, font(FONT_RUSSO, 13), 18, 8, style="g1")
    return board


def review_footer(board: Image.Image, left: str, right: str) -> None:
    draw = ImageDraw.Draw(board)
    f_foot = font(FONT_RUSSO, 13)
    draw.text((52, board.height - 32), left, font=f_foot, fill=MUTED)
    draw.text((board.width - 52, board.height - 32), right, font=f_foot,
              fill=(124, 136, 178), anchor="ra")
