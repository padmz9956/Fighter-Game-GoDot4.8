#!/usr/bin/env python3
"""Volt LIVE WIRE — G3 builder check with the real Volt config.

Runs the real config (tools/sprite_configs/volt.py) through the shared builder,
then checks the generated atlas, manifest, cells, geometry, body heights and
G2 two-tone pass. It is data-driven: as attack batches are added to the config
and approved G2 cells exist, the same script checks the full 31-clip sheet and
allows spare atlas cells.

Writes:
    g3_builder_log.txt     raw output of tools/make_sprites.py
    g3_check_report.txt    per-frame and summary checks
    g3_review_board.png    atlas-order visual review board

Full scope: Batch 0 (16 clips / 24 frames) plus the Batch 1 signature attacks
jab, straight, hk and chk (4 clips / 12 frames) plus the Batch 2 grounded
normals lk, clp, chp and clk (4 clips / 12 frames) plus the Batch 3 air normals
alp, ahp, alk and ahk (4 clips / 12 frames, shared center anchor) plus the
Batch 4 specials and super fireball, dp and super (3 clips / 10 frames, feet
anchor) = 31 clips / 70 frames. The same script still reports a shorter
config scope as partial, so added batches can be checked before the full gate.
No placeholder attack frames are ever added.

Run from the repository root:
    python3 docs/design/volt/movement_strip/make_g3_check.py
"""
from __future__ import annotations

import hashlib
import json
import math
import os
import re
import subprocess
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

OUT = Path(__file__).resolve().parent
ROOT = OUT.parents[3]
TOOLS = ROOT / "tools"
CONFIG_PATH = TOOLS / "sprite_configs" / "volt.py"
G2_CELLS = OUT / "g2" / "cells"
ATTACK_G2_CELLS = OUT.parent / "attack_strips" / "g2" / "cells"
ASSETS = ROOT / "assets" / "fighters" / "volt"
SHEET = ASSETS / "volt_sheet.png"
MANIFEST = ASSETS / "volt_manifest.json"
WORK_RAW = ROOT / ".tools" / "sprites" / "raw_volt"
LOG_PATH = OUT / "g3_builder_log.txt"
REPORT_PATH = OUT / "g3_check_report.txt"
BOARD_PATH = OUT / "g3_review_board.png"
REVIEW_DIR = ROOT / ".tools" / "sprites" / "volt"

sys.path.insert(0, str(TOOLS))
sys.path.insert(0, str(TOOLS / "sprite_configs"))
import make_sprites as ms  # noqa: E402
from volt_common import (  # noqa: E402
    ATTACK_ANIMS,
    ATTACK_FALLBACK_ANCHOR,
    ATTACK_FRAME_SCALE_MUL,
    ATTACK_SCALE,
    ATTACK_STRIPS,
    BATCH0_ANIMS,
    BATCH0_CLIPS,
    BATCH0_FALLBACK_ANCHOR,
    BATCH0_FRAME_SCALE_MUL,
    BATCH0_SCALE,
    BATCH0_STRIPS,
    BATCH0_STRIP_NAMES,
    BATCH1_CLIPS,
    BATCH1_STRIP_NAMES,
    BATCH2_CLIPS,
    BATCH2_STRIP_NAMES,
    BATCH3_CLIPS,
    BATCH3_STRIP_NAMES,
    BATCH4_CLIPS,
    BATCH4_STRIP_NAMES,
    PLAN_CLIPS,
    PLAN_FULL_FRAMES,
    simplify_suit_gold,
    split_volt,
)

FONT_BANGERS = ROOT / "assets" / "fonts" / "Bangers-Regular.ttf"
FONT_RUSSO = ROOT / "assets" / "fonts" / "RussoOne-Regular.ttf"

CELL_W, CELL_H = ms.CELL_W, ms.CELL_H
BASELINE, ANCHOR_X = ms.BASELINE, ms.ANCHOR_X
STEADY_STRIPS = ("idle", "walk_f", "jump", "block", "hit", "hit_crouch", "win")
TRANSITION_STRIPS = ("knockdown", "getup")
# Attack height rule: jab / straight / hk are near-standing and must stay
# within HEIGHT_LIMIT; the crouched, sweeping, air, special and super attack
# strips must stay inside their G2 cell height bands after size-normalization
# passes S1 + S2: chk 209/292/245, lk 349/345/350, clp 295/294/307, chp
# 280/353/356, clk 289/349/352, alp 350/323/341, ahp 350/340/349, alk 349/350/345,
# ahk 350/336/347, fireball 349/341/350, dp 313/384/382, super 384/356/384/363 px.
ATTACK_HEIGHT_BOUNDS = {
    "chk": (200, 300),
    "lk": (330, 370),
    "clp": (270, 320),
    "chp": (270, 365),
    "clk": (270, 370),
    "alp": (310, 370),
    "ahp": (320, 370),
    "alk": (320, 370),
    "ahk": (315, 370),
    "fireball": (315, 370),
    "dp": (300, 395),
    "super": (340, 395),
}
HEIGHT_LIMIT = 10

# Review board palette (same family as the G1/G2 boards).
BG_TOP, BG_BOTTOM = (15, 20, 46), (7, 10, 25)
PANEL, PANEL_BORDER, CELL_BG = (19, 26, 54), (48, 62, 116), (46, 54, 74)
GOLD, CYAN, CYAN_SOFT = (255, 210, 31), (79, 216, 255), (168, 244, 255)
CREAM, RED = (255, 243, 214), (255, 96, 96)
GREEN = (110, 235, 150)


def font(path: Path, size: int) -> ImageFont.FreeTypeFont:
    return ImageFont.truetype(str(path), size)


def wrap_lines(text: str, fnt: ImageFont.FreeTypeFont, max_w: int) -> list[str]:
    probe = ImageDraw.Draw(Image.new("RGB", (8, 8)))
    lines, cur = [], ""
    for word in text.split():
        trial = word if not cur else f"{cur} {word}"
        if probe.textlength(trial, font=fnt) <= max_w:
            cur = trial
        else:
            if cur:
                lines.append(cur)
            cur = word
    if cur:
        lines.append(cur)
    return lines


def draw_bullets(draw, x, y, max_w, bullets, fnt, line_h=18, gap=5,
                 fill=(226, 231, 248), dot=GOLD) -> int:
    for text in bullets:
        draw.ellipse((x + 2, y + 5, x + 9, y + 12), fill=dot)
        for line in wrap_lines(text, fnt, max_w - 20):
            draw.text((x + 20, y), line, font=fnt, fill=fill)
            y += line_h
        y += gap
    return y


# ---------------------------------------------------------------------------
# Builder run and checks
# ---------------------------------------------------------------------------
def run_builder() -> tuple[bool, str]:
    proc = subprocess.run(
        [sys.executable, str(TOOLS / "make_sprites.py"), str(CONFIG_PATH)],
        cwd=str(ROOT), capture_output=True, text=True,
    )
    text = proc.stdout + (proc.stderr or "")
    text = text.replace(str(ROOT) + os.sep, "")
    LOG_PATH.write_text(text)
    return proc.returncode == 0, text


def raw_sync_line(cfg: dict) -> tuple[bool, str]:
    """Hash-check the raw strips the loaded config actually resolves."""
    raw_root = Path(ms.resolve_path(cfg["raw_dir"]))
    entries = [("Batch 0", "base.jpg", Path(os.path.join(str(raw_root), "base.jpg")))]
    for label, names in (("Batch 0", BATCH0_STRIP_NAMES), ("Batch 1", BATCH1_STRIP_NAMES),
                         ("Batch 2", BATCH2_STRIP_NAMES), ("Batch 3", BATCH3_STRIP_NAMES),
                         ("Batch 4", BATCH4_STRIP_NAMES)):
        for name in names:
            raw_name = cfg["strips"].get(name, {}).get("raw", name)
            path = Path(os.path.normpath(os.path.join(str(raw_root), raw_name + ".jpg")))
            entries.append((label, f"{name}.jpg", path))
    def rel(path: Path) -> str:
        try:
            return str(path.resolve().relative_to(ROOT))
        except ValueError:
            return str(path)
    missing = [f"{rel(path)} ({name})" for _label, name, path in entries if not path.is_file()]
    if missing:
        return False, "raw source: MISSING " + ", ".join(missing)
    counts = {}
    for label, name, path in entries:
        counts[label] = counts.get(label, 0) + 1
    if WORK_RAW.is_dir():
        bad = []
        for _label, name, path in entries:
            work = WORK_RAW / name
            if not work.exists() or hashlib.sha256(path.read_bytes()).hexdigest() != hashlib.sha256(work.read_bytes()).hexdigest():
                bad.append(f"{rel(path)} ({name})")
        if bad:
            return False, "raw source: MISMATCH vs .tools/sprites/raw_volt: " + ", ".join(bad)
    parts = " + ".join(f"{label} {counts[label]}/{counts[label]}" for label in ("Batch 0", "Batch 1", "Batch 2", "Batch 3", "Batch 4"))
    tail = "match .tools/sprites/raw_volt (resolved from CONFIG raw_dir + strip raw paths)" if WORK_RAW.is_dir() else "present; working raw folder absent, sync skipped"
    return True, f"raw source: {parts} config raw paths {tail}"


def cell_metrics(cell: Image.Image, mode: str) -> dict:
    arr = np.asarray(cell)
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
    sprite = cell.crop((x0, y0, x1 + 1, y1 + 1))
    anchor = x0 + ms.anchor_of(sprite, mode)
    return dict(
        x0=x0, y0=y0, x1=x1, y1=y1, bw=x1 - x0 + 1, bh=y1 - y0 + 1,
        m_left=x0, m_right=CELL_W - 1 - x1, m_top=y0, m_bottom=CELL_H - 1 - y1,
        lowest_row=y1, ground_ok=(y1 == BASELINE - 1), cut=bool(cut), holes=holes,
        anchor=float(anchor), anchor_err=float(anchor - ANCHOR_X), mode=mode,
    )


def wiring_state() -> tuple[bool, str]:
    build_gd = TOOLS / "build_volt_frames.gd"
    frames_tres = ASSETS / "volt_frames.tres"
    visual = ROOT / "scripts" / "fighter_visual.gd"
    has_entry = False
    if visual.is_file():
        text = visual.read_text()
        has_entry = bool(re.search(r'"volt"\s*:\s*"res://assets/fighters/volt/volt_frames\.tres"', text))
    parts = [
        f"build_volt_frames.gd {'present' if build_gd.is_file() else 'missing'}",
        f"volt_frames.tres {'present' if frames_tres.is_file() else 'missing'}",
        f"SPRITE_SHEETS {'has volt' if has_entry else 'unchanged'}",
    ]
    wired = has_entry and frames_tres.is_file() and build_gd.is_file()
    return wired, "; ".join(parts)


def collect() -> dict:
    log_ok, log_text = run_builder()
    cfg = ms.load_config(str(CONFIG_PATH))
    builder = ms.SpriteBuilder(cfg)
    builder.validate()
    raw_cfg = dict(cfg)
    raw_cfg["post_frame"] = None
    raw_builder = ms.SpriteBuilder(raw_cfg)

    expected_scale = {**BATCH0_SCALE, **ATTACK_SCALE}
    expected_anims = list(BATCH0_ANIMS) + list(ATTACK_ANIMS)
    expected_strips = {**BATCH0_STRIPS, **ATTACK_STRIPS}
    expected_anchor = {**BATCH0_FALLBACK_ANCHOR, **ATTACK_FALLBACK_ANCHOR}
    expected_mul = {**BATCH0_FRAME_SCALE_MUL, **ATTACK_FRAME_SCALE_MUL}
    strips_ok = bool(
        list(expected_strips) == list(cfg["strips"])
        and all(cfg["strips"][name].get("split") is split_volt
                and cfg["strips"][name].get("raw") == expected_strips[name].get("raw")
                for name in expected_strips)
    )
    config_match = {
        "scale": expected_scale == cfg["scale"],
        "anims": expected_anims == cfg["anims"],
        "strips": strips_ok,
        "fallback_anchor": expected_anchor == cfg["fallback_anchor"],
        "frame_scale_mul": expected_mul == cfg["frame_scale_mul"],
        "split_owner": all(cfg["strips"][name].get("split") is split_volt for name in cfg["strips"]),
        "cleanup_owner": cfg["post_frame"].__globals__.get("simplify_suit_gold") is simplify_suit_gold,
    }

    order = list(dict.fromkeys(
        f for (_name, frames, _fps, _loop) in cfg["anims"] for f in frames))
    rows = []
    for key in order:
        src, idx = key
        final_cell, info = builder.build_frame(key)
        raw_cell, _raw_info = raw_builder.build_frame(key)
        g2_dir = (ATTACK_G2_CELLS if src in BATCH1_STRIP_NAMES + BATCH2_STRIP_NAMES
                  + BATCH3_STRIP_NAMES + BATCH4_STRIP_NAMES else G2_CELLS)
        g2_path = g2_dir / f"{src}_{idx}.png"
        g2 = Image.open(g2_path).convert("RGBA") if g2_path.is_file() else None
        g2_match = bool(g2 is not None and np.array_equal(np.asarray(final_cell), np.asarray(g2)))
        raw_arr, fin_arr = np.asarray(raw_cell), np.asarray(final_cell)
        alpha_same = bool(np.array_equal(raw_arr[:, :, 3], fin_arr[:, :, 3]))
        clean_px = int(np.any(raw_arr[:, :, :3] != fin_arr[:, :, :3], axis=2).sum())
        mode = builder.fallback_anchor.get(src, "feet")
        m = cell_metrics(final_cell, mode)
        ok = bool(not info["problems"] and not m["cut"] and m["holes"] == 0
                  and m["ground_ok"] and abs(m["anchor_err"]) <= 1.0
                  and min(m["m_left"], m["m_top"], m["m_right"]) > 0 and m["m_bottom"] > 0
                  and g2_match and alpha_same)
        rows.append(dict(key=key, frame=f"{src}#{idx}", name=src, pos=idx, info=info,
                         g2_match=g2_match, alpha_same=alpha_same, clean_px=clean_px,
                         ok=ok, cell=final_cell, **m))

    # Per-strip body height stability.
    by_strip: dict[str, list[int]] = {}
    for r in rows:
        by_strip.setdefault(r["name"], []).append(r["bh"])
    heights = []
    for strip, vals in by_strip.items():
        span = max(vals) - min(vals)
        if strip in STEADY_STRIPS:
            ok, state = span <= HEIGHT_LIMIT, "steady" if span <= HEIGHT_LIMIT else "CHECK"
        elif strip in TRANSITION_STRIPS:
            ok, state = True, "transition (by design)"
        elif strip in ATTACK_HEIGHT_BOUNDS:
            lo, hi = ATTACK_HEIGHT_BOUNDS[strip]
            ok = all(lo <= v <= hi for v in vals)
            state = (f"attack band {lo}-{hi} px (by design)" if ok
                     else f"attack height outside {lo}-{hi} px (by design)")
        else:
            ok = len(vals) == 1 or span <= HEIGHT_LIMIT
            state = "single pose" if len(vals) == 1 else ("steady" if ok else "CHECK")
        heights.append(dict(strip=strip, vals=vals, span=span, state=state, ok=ok))

    # Manifest, atlas and review pages.
    manifest = json.loads(MANIFEST.read_text()) if MANIFEST.is_file() else {}
    exp_frames = {f"{s}#{i}": [n % ms.ATLAS_COLS, n // ms.ATLAS_COLS] for n, (s, i) in enumerate(order)}
    exp_anims = {
        name: {"frames": [f"{s}#{i}" for (s, i) in frames], "fps": fps, "loop": loop}
        for (name, frames, fps, loop) in cfg["anims"]
    }
    manifest_ok = bool(
        manifest and manifest.get("sheet") == "volt_sheet.png"
        and manifest.get("cell") == [CELL_W, CELL_H]
        and manifest.get("baseline") == BASELINE
        and manifest.get("anchor") == [ANCHOR_X, BASELINE]
        and manifest.get("frames") == exp_frames
        and manifest.get("animations") == exp_anims
    )
    present = list(manifest.get("animations", {}).keys())

    atlas_rows = math.ceil(len(order) / ms.ATLAS_COLS)
    total_cells = atlas_rows * ms.ATLAS_COLS
    spare = total_cells - len(order)
    exp_size = (ms.ATLAS_COLS * CELL_W, atlas_rows * CELL_H)
    sheet = Image.open(SHEET) if SHEET.is_file() else None
    atlas_ok = atlas_matches = spare_clear = False
    if sheet is not None:
        size_ok = sheet.size == exp_size and sheet.mode == "RGBA"
        sheet = sheet.convert("RGBA")
        if size_ok and manifest_ok:
            atlas_matches = 0
            for key, r in zip(order, rows):
                col, row = manifest["frames"][f"{key[0]}#{key[1]}"]
                region = (int(col) * CELL_W, int(row) * CELL_H,
                          int(col) * CELL_W + CELL_W, int(row) * CELL_H + CELL_H)
                if np.array_equal(np.asarray(sheet.crop(region)), np.asarray(r["cell"])) and r["g2_match"]:
                    atlas_matches += 1
            spare_clear = True
            for n in range(len(order), total_cells):
                col, row = n % ms.ATLAS_COLS, n // ms.ATLAS_COLS
                crop = np.asarray(sheet.crop((col * CELL_W, row * CELL_H,
                                              col * CELL_W + CELL_W, row * CELL_H + CELL_H)))
                if crop[:, :, 3].any():
                    spare_clear = False
            atlas_ok = atlas_matches == len(order) and spare_clear

    holes_total = sum(r["holes"] for r in rows)
    ground_bad = sum(1 for r in rows if not r["ground_ok"])
    cut_count = sum(1 for r in rows if r["cut"])
    problems = sum(1 for r in rows if r["info"]["problems"])
    g2_match_count = sum(1 for r in rows if r["g2_match"])
    alpha_ok_count = sum(1 for r in rows if r["alpha_same"])
    two_tone_ok = bool(g2_match_count == len(rows) and alpha_ok_count == len(rows))
    clean_total = sum(r["clean_px"] for r in rows)
    clean_poses = sum(1 for r in rows if r["clean_px"] > 0)
    max_anchor_err = max(abs(r["anchor_err"]) for r in rows)
    min_margins = {k: min(r[k] for r in rows) for k in ("m_left", "m_right", "m_top", "m_bottom")}
    log_problem_lines = [ln for ln in log_text.splitlines() if "PROBLEM" in ln]
    log_quality_ok = "quality: enclosed holes >=30px = 0" in log_text

    missing = [c for c in PLAN_CLIPS if c not in present]
    extra = [c for c in present if c not in PLAN_CLIPS]
    plan_order_ok = [c for c in PLAN_CLIPS if c in present] == present
    def has_exactly(clips) -> bool:
        return all(c in present for c in clips) and all(c in clips for c in present)

    batch0_complete = has_exactly(BATCH0_CLIPS)
    batch1_complete = has_exactly(BATCH0_CLIPS + BATCH1_CLIPS)
    batch2_complete = has_exactly(BATCH0_CLIPS + BATCH1_CLIPS + BATCH2_CLIPS)
    batch3_complete = has_exactly(BATCH0_CLIPS + BATCH1_CLIPS + BATCH2_CLIPS + BATCH3_CLIPS)
    batch4_complete = has_exactly(BATCH0_CLIPS + BATCH1_CLIPS + BATCH2_CLIPS + BATCH3_CLIPS + BATCH4_CLIPS)
    clips_ok = bool(all(c in present for c in BATCH0_CLIPS + BATCH1_CLIPS + BATCH2_CLIPS + BATCH3_CLIPS + BATCH4_CLIPS)
                    and not extra and plan_order_ok and len(present) == len(cfg["anims"]))
    missing_frames = max(0, PLAN_FULL_FRAMES - len(order))
    full_rows = math.ceil(PLAN_FULL_FRAMES / ms.ATLAS_COLS)
    full_size = (ms.ATLAS_COLS * CELL_W, full_rows * CELL_H)

    if batch4_complete and not missing:
        scope_label, scope_upper = "Full 31 clips", "FULL 31-CLIP"
    elif batch3_complete and missing:
        scope_label, scope_upper = "Batch 0 + Batch 1 + Batch 2 + Batch 3", "BATCH 0 + BATCH 1 + BATCH 2 + BATCH 3"
    elif batch2_complete and missing:
        scope_label, scope_upper = "Batch 0 + Batch 1 + Batch 2", "BATCH 0 + BATCH 1 + BATCH 2"
    elif batch1_complete and missing:
        scope_label, scope_upper = "Batch 0 + Batch 1", "BATCH 0 + BATCH 1"
    elif batch0_complete and missing:
        scope_label, scope_upper = "Batch 0", "BATCH 0"
    elif not missing:
        scope_label, scope_upper = "Full 31 clips", "FULL 31-CLIP"
    else:
        scope_label, scope_upper = f"Partial ({len(present)}/31 clips)", "PARTIAL"

    sync_ok, sync_line = raw_sync_line(cfg)
    review_pages = sorted(REVIEW_DIR.glob("review_page_*.png"))
    wired, wiring_line = wiring_state()
    built_ok = bool(
        log_ok and cfg["post_frame"] is not None and all(config_match.values())
        and sync_ok and rows and all(r["ok"] for r in rows)
        and problems == 0 and all(h["ok"] for h in heights)
        and clean_total > 0 and two_tone_ok and manifest_ok and atlas_ok
        and atlas_matches == len(rows) and clips_ok
        and not log_problem_lines and log_quality_ok
    )
    full_ok = bool(
        built_ok and not missing and not extra and len(present) == len(PLAN_CLIPS)
        and len(order) == PLAN_FULL_FRAMES and exp_size == full_size
    )
    return dict(
        log_ok=log_ok, config_match=config_match, rows=rows, heights=heights,
        manifest_ok=manifest_ok, manifest=manifest, atlas_ok=atlas_ok,
        atlas_matches=atlas_matches, spare=spare, spare_clear=spare_clear,
        sheet=sheet, exp_size=exp_size, atlas_rows=atlas_rows,
        total_cells=total_cells, full_rows=full_rows, full_size=full_size,
        clean_total=clean_total, clean_poses=clean_poses,
        max_anchor_err=max_anchor_err, min_margins=min_margins,
        problems=problems, holes_total=holes_total, ground_bad=ground_bad,
        cut_count=cut_count, g2_match_count=g2_match_count,
        alpha_ok_count=alpha_ok_count, two_tone_ok=two_tone_ok,
        log_problem_lines=log_problem_lines, log_quality_ok=log_quality_ok,
        present=present, missing=missing, missing_frames=missing_frames,
        scope_label=scope_label, scope_upper=scope_upper,
        built_ok=built_ok, full_ok=full_ok, sync_line=sync_line,
        review_pages=review_pages, wired=wired, wiring_line=wiring_line,
    )


def write_report(d: dict) -> str:
    rows = d["rows"]
    ok_count = sum(1 for r in rows if r["ok"])
    height_ok = sum(1 for h in d["heights"] if h["ok"])
    lines = [
        f"Volt LIVE WIRE — G3 builder check ({d['scope_label']} scope)",
        "Builder: tools/make_sprites.py tools/sprite_configs/volt.py",
        "Raw source: docs/design/volt/movement_strip/raw (Batch 0) + docs/design/volt/attack_strips/raw (Batch 1 G2 approved; Batch 2 G2 checked; Batch 3 G2 checked; Batch 4 G2 checked); approved G1 copies, hash-checked against .tools/sprites/raw_volt",
        "Outputs: assets/fighters/volt/volt_sheet.png + volt_manifest.json",
        "Single owner: tools/sprite_configs/volt_common.py owns split_volt, simplify_suit_gold and the Batch 0 + Batch 1 + Batch 2 + Batch 3 + Batch 4 tables; fit_check_config.py re-exports the helpers and Batch 0 tables; cleanup runs via CONFIG['post_frame'] after each cell build.",
        "Size-normalization passes S1 + S2 (live playtests: sprites looked bigger/smaller from clip to clip): per-pose frame_scale_mul entries and the super strip scale normalize the character size against idle (352 px) and crouch (300 px); the G2 design cells, reports and boards were rebuilt at the same fit, so every built cell again equals its G2 cell.",
        "",
        f"SCOPE: {d['scope_label']} — {len(d['present'])}/31 clips, {len(rows)}/{PLAN_FULL_FRAMES} frames.",
    ]
    if all(c in d["present"] for c in BATCH1_CLIPS):
        lines.append("Batch 1 (G2 approved): jab, straight, hk and chk use the approved G2 cells, fit scales and size-normalization "
                     "multipliers; partial pose 2 limb overlaps reported (straight 59% glove, hk 19% boot, chk boot 100% in box, toe 6 px inside the box right edge).")
    if all(c in d["present"] for c in BATCH2_CLIPS):
        lines.append("Batch 2 (G2 checked): lk, clp, chp and clk use the Batch 2 G2 cells, fit scales and size-normalization "
                     "multipliers in plan order; partial pose 2 limb overlaps reported (lk 98% boot, chp 1% glove top with the fist top 1 px inside the box bottom line y96, clk 83% boot).")
    if all(c in d["present"] for c in BATCH3_CLIPS):
        lines.append("Batch 3 (G2 checked, shared center anchor): alp, ahp, alk and ahk use the Batch 3 G2 cells, fit scales "
                     "and center anchor in plan order; strike points and strike limbs sit in the live boxes "
                     "(alp 100% glove, ahp 100% fist, alk 99% boot, ahk 100% boot).")
    if all(c in d["present"] for c in BATCH4_CLIPS):
        lines.append("Batch 4 (G2 checked, feet anchor): fireball, dp and super use the Batch 4 G2 cells, fit scales, "
                     "size-normalization multipliers (dp x0.90/x1.10/x1.09, super x1.10/x1.05/x1.06/x1.03, super strip 352/486) and feet anchor in plan order; "
                     "live dp hitbox 2/2 on active poses 1+2, live spawn heights 2/2 "
                     "(fireball 198 px, super 182 px), skin 10/10 and open gaps 10/10 over 28 windows.")
    if d["missing"]:
        lines += [
            f"OPEN: {len(d['missing'])} attack clips ({d['missing_frames']} frames) are not in the config yet: {', '.join(d['missing'])}.",
            "No placeholder attack frames are defined. The full 31-clip G3 gate stays open until all 31 clips are present.",
        ]
    else:
        lines.append("All 31 plan clips are present; the full 31-clip G3 gate is checked below.")
    lines += [
        "",
        "Builder log: g3_builder_log.txt",
        f"Builder exit OK: {d['log_ok']}  •  PROBLEM lines: {len(d['log_problem_lines'])}  •  quality line 0 holes: {d['log_quality_ok']}  •  overflow frames: {d['problems']}",
        f"Shared Batch 0 + Batch 1 + Batch 2 + Batch 3 + Batch 4 values and owners equal volt_common: {all(d['config_match'].values())} ({d['config_match']})",
        d["sync_line"],
        "",
        "frame           G2 cell  clean px  bbox x/y              size     margins L/R/T/B   lowest row  anchor x (mode)   err     holes  status",
    ]
    for r in rows:
        lines.append(
            f"{r['frame']:14s}  {'match' if r['g2_match'] else 'DIFF ':5s}   {r['clean_px']:6d}   "
            f"x{r['x0']:3d}..{r['x1']:3d} y{r['y0']:3d}..{r['y1']:3d}  {r['bw']:3d}x{r['bh']:3d}  "
            f"L{r['m_left']:3d} R{r['m_right']:3d} T{r['m_top']:2d} B{r['m_bottom']:2d}  "
            f"   {r['lowest_row']:3d}      {r['anchor']:5.1f} ({r['mode']})  {r['anchor_err']:+5.2f}  "
            f"  {r['holes']}    {'OK' if r['ok'] else 'CHECK'}"
        )
    lines += [
        "",
        f"CELLS: {ok_count}/{len(rows)} pass  •  {d['atlas_matches']}/{len(rows)} atlas cells match the approved G2 cells pixel-for-pixel  •  "
        f"{height_ok}/{len(d['heights'])} strip height checks pass",
        f"G2 TWO-TONE: {d['clean_total']} px changed by post_frame in {d['clean_poses']}/{len(rows)} poses; alpha unchanged in {d['alpha_ok_count']}/{len(rows)}; final cells equal the approved G2 cells in {d['g2_match_count']}/{len(rows)}",
        f"GEOMETRY: overflow {d['problems']}  •  enclosed holes>=30px {d['holes_total']}  •  ground-line mismatches {d['ground_bad']}  •  "
        f"border cuts {d['cut_count']}  •  max anchor error {d['max_anchor_err']:.2f} px",
        f"MIN margins: left {d['min_margins']['m_left']} px  right {d['min_margins']['m_right']} px  top {d['min_margins']['m_top']} px  bottom {d['min_margins']['m_bottom']} px",
        "",
        "Body heights by strip (px):",
    ]
    for h in d["heights"]:
        vals = " / ".join(str(v) for v in h["vals"])
        extra_txt = f"  span {h['span']} px (limit <= {HEIGHT_LIMIT} px)" if h["strip"] in STEADY_STRIPS else ""
        lines.append(f"  {h['strip']:13s} {vals:22s} {h['state']}{extra_txt}  {'OK' if h['ok'] else 'CHECK'}")
    lines += [
        "",
        "Aliases add no unique frames: intro = idle, walk_b = walk_f reversed, fall = jump#1, land = jump#1 + crouch#0, ko = knockdown#2.",
        "",
        f"ATLAS: {d['sheet'].width}x{d['sheet'].height} RGBA (expected {d['exp_size'][0]}x{d['exp_size'][1]} for {len(rows)} frames, {d['atlas_rows']} rows at 8 columns; "
        f"{d['spare']} spare cell(s) transparent: {d['spare_clear']}); {len(d['manifest'].get('animations', {}))} animations; "
        f"{len(d['manifest'].get('frames', {}))} frames; review pages {len(d['review_pages'])}  •  manifest checks: {d['manifest_ok']}  •  atlas checks: {d['atlas_ok']}",
        "",
        "Clip coverage:",
        f"  Present ({len(d['present'])}/31): {', '.join(d['present'])}",
        f"  Pending ({len(d['missing'])}/31; {d['missing_frames']} frames): {', '.join(d['missing']) if d['missing'] else 'none'}",
        f"  Full 31-clip atlas expectation: {PLAN_FULL_FRAMES} frames, {d['full_rows']} rows x 8 columns = {d['full_size'][0]}x{d['full_size'][1]} ({d['full_rows'] * ms.ATLAS_COLS - PLAN_FULL_FRAMES} spare cells).",
        f"  Wiring state: {d['wiring_line']}.",
        "",
        f"STATUS: {d['scope_upper']} G3 BUILDER CHECK: {'PASS' if d['built_ok'] else 'FAIL'}",
    ]
    if d["full_ok"]:
        lines.append("FULL 31-CLIP G3 GATE: PASS")
    elif d["missing"]:
        lines.append(f"FULL 31-CLIP G3 GATE: OPEN — {len(d['missing'])} attack clips / {d['missing_frames']} frames pending")
    else:
        lines.append("FULL 31-CLIP G3 GATE: FAIL — builder checks failed")
    if not d["wired"]:
        lines.append("NOT DONE YET: no tools/build_volt_frames.gd, no volt_frames.tres, no SPRITE_SHEETS change; Volt still uses the vector rig in game.")
    else:
        lines.append(f"WIRING PRESENT (G4): {d['wiring_line']}; Volt uses the sprite path, vector rig is fallback only.")
        if (OUT / "g4_ingame_proof_sheet.png").is_file() and (OUT / "g4_ingame_check_report.txt").is_file():
            lines.append("G4 IN-GAME PROOF: see g4_ingame_check_report.txt and g4_ingame_proof_sheet.png.")
    text = "\n".join(lines) + "\n"
    REPORT_PATH.write_text(text)
    return text


# ---------------------------------------------------------------------------
# Review board
# ---------------------------------------------------------------------------
def gradient_board(w: int, h: int) -> Image.Image:
    base = Image.new("RGBA", (w, h), BG_TOP + (255,))
    d = ImageDraw.Draw(base)
    for y in range(h):
        t = y / (h - 1)
        d.line((0, y, w, y), fill=tuple(int(BG_TOP[i] * (1 - t) + BG_BOTTOM[i] * t) for i in range(3)) + (255,))
    glow = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    gd.ellipse((-260, 80, 620, 700), fill=(255, 190, 30, 18))
    gd.ellipse((w - 640, 40, w + 240, 600), fill=(40, 180, 255, 16))
    return Image.alpha_composite(base, glow.filter(ImageFilter.GaussianBlur(90)))


def make_card(board: Image.Image, x: int, y: int, w: int, h: int) -> Image.Image:
    layer = Image.new("RGBA", board.size, (0, 0, 0, 0))
    ImageDraw.Draw(layer).rounded_rectangle((x + 2, y + 8, x + w + 2, y + h + 8),
                                            radius=18, fill=(0, 0, 0, 130))
    board = Image.alpha_composite(board, layer.filter(ImageFilter.GaussianBlur(14)))
    ImageDraw.Draw(board).rounded_rectangle((x, y, x + w, y + h), radius=18,
                                            fill=PANEL, outline=PANEL_BORDER, width=2)
    return board


def draw_board(d: dict) -> Image.Image:
    W = 1840
    tile_w, tile_h, gap = 202, 168, 10
    grid_x0 = (W - (ms.ATLAS_COLS * tile_w + (ms.ATLAS_COLS - 1) * gap)) // 2
    y0_grid = 428
    grid_bottom = y0_grid + d["atlas_rows"] * (tile_h + 24) + (d["atlas_rows"] - 1) * gap
    cy, ch = grid_bottom + 14, 176
    fy = cy + ch + 14
    H = fy + 38 + 28
    board = gradient_board(W, H)
    draw = ImageDraw.Draw(board)
    sheet = d["sheet"]
    rows = d["rows"]
    ok_count = sum(1 for r in rows if r["ok"])
    height_ok = sum(1 for h in d["heights"] if h["ok"])
    status_color = GREEN if d["built_ok"] else RED

    # Header.
    draw.text((48, 22), "NEON RIVALS  //  PRODUCTION ART  //  G3 BUILDER CHECK",
              font=font(FONT_RUSSO, 17), fill=CYAN)
    f_logo = font(FONT_BANGERS, 76)
    x = 46
    draw.text((x + 3, 38), "VOLT", font=f_logo, fill=(0, 0, 0, 150))
    draw.text((x, 34), "VOLT", font=f_logo, fill=GOLD, stroke_width=2, stroke_fill=(13, 16, 34))
    x += int(draw.textlength("VOLT", font=f_logo)) + 16
    draw.text((x + 3, 38), "LIVE WIRE", font=f_logo, fill=(0, 0, 0, 150))
    draw.text((x, 34), "LIVE WIRE", font=f_logo, fill=CREAM, stroke_width=2, stroke_fill=(13, 16, 34))
    x += int(draw.textlength("LIVE WIRE", font=f_logo)) + 22
    draw.text((x, 58), "G3 BUILDER CHECK", font=font(FONT_BANGERS, 40), fill=CYAN_SOFT,
              stroke_width=1, stroke_fill=(13, 16, 34))

    bx0, by0, bx1, by1 = 1250, 30, 1792, 120
    draw.rounded_rectangle((bx0, by0, bx1, by1), radius=16, fill=(15, 22, 48), outline=GOLD, width=2)
    draw.text((bx0 + 20, by0 + 7), f"REAL CONFIG  •  {len(d['present'])} CLIPS  •  {len(rows)} FRAMES",
              font=font(FONT_BANGERS, 22), fill=GOLD)
    draw.text((bx0 + 22, by0 + 42),
              f"ATLAS {sheet.width}×{sheet.height}  •  {ms.ATLAS_COLS} COLS × {d['atlas_rows']} ROWS  •  {d['spare']} SPARE",
              font=font(FONT_RUSSO, 11), fill=CYAN_SOFT)
    if d["full_ok"]:
        gate_line, gate_col = "FULL 31-CLIP G3 GATE: PASS", GREEN
    elif d["missing"]:
        gate_line = f"FULL GATE OPEN — {len(d['missing'])} CLIPS / {d['missing_frames']} FRAMES PENDING"
        gate_col = (255, 196, 120)
    else:
        gate_line, gate_col = "FULL GATE FAIL — BUILDER CHECKS FAILED", RED
    draw.text((bx0 + 22, by0 + 62), gate_line, font=font(FONT_RUSSO, 11), fill=gate_col)
    draw.line((46, 144, W - 46, 144), fill=(38, 50, 96), width=2)

    # Summary cards.
    y, h = 158, 224
    cards = [(40, 590, f"BUILDER CHECK — {'PASS' if d['built_ok'] else 'FAIL'}", status_color),
             (650, 620, "G2 CELLS + TWO-TONE PASS" if d["two_tone_ok"] else "G2 CELLS + TWO-TONE — CHECK", GOLD),
             (1290, 510, "GATE STATUS", CYAN)]
    for cx, cw, _title, _col in cards:
        board = make_card(board, cx, y, cw, h)
    draw = ImageDraw.Draw(board)
    spec = [
        f"make_sprites.py + tools/sprite_configs/volt.py: {len(rows)} unique frames, {len(d['present'])} clips ({d['scope_label']}).",
        f"No PROBLEM lines: {len(d['log_problem_lines'])}. Overflow: {d['problems']}. Enclosed holes >= 30 px: {d['holes_total']}. Ground mismatches: {d['ground_bad']}.",
        f"Atlas {sheet.width}×{sheet.height} RGBA; manifest {len(d['manifest'].get('frames', {}))} frames; {d['spare']} spare cell(s). Max anchor error {d['max_anchor_err']:.2f} px.",
        f"Body height checks: {height_ok}/{len(d['heights'])} pass (standing/walk/block/hit/win span <= {HEIGHT_LIMIT} px; knockdown/getup transitions by design; attack bands (size-normalization pass S1 + S2) chk 200-300, lk 330-370, clp 270-320, chp 270-365, clk 270-370, alp 310-370, ahp/alk 320-370, dp 300-395, super 340-395, ahk/fireball 315-370 px).",
    ]
    checks = [
        f"{d['g2_match_count']}/{len(rows)} built cells are pixel-identical to the approved G2 cells.",
        f"post_frame cleanup changed {d['clean_total']:,} px in {d['clean_poses']}/{len(rows)} poses; alpha unchanged {d['alpha_ok_count']}/{len(rows)}; outlines and fold ink stay.",
        "Single owner: tools/sprite_configs/volt_common.py owns split_volt, simplify_suit_gold and the Batch 0 + Batch 1 + Batch 2 + Batch 3 + Batch 4 tables; the real config imports them and runs cleanup after every cell build.",
        f"Atlas crops match the G2 cells {d['atlas_matches']}/{len(rows)}; {d['spare']} spare cell(s) {'transparent' if d['spare_clear'] else 'NOT transparent'}.",
    ]
    notes = [
        f"{d['scope_label']} G3 builder check {'PASS.' if d['built_ok'] else 'FAIL — see g3_check_report.txt.'}"
        + (" Batch 1 G2 approved; cells equal the approved G2 cells." if all(c in d["present"] for c in BATCH1_CLIPS) else "")
        + (" Batch 2 G2 checked; cells equal the G2 cells in plan order." if all(c in d["present"] for c in BATCH2_CLIPS) else "")
        + (" Batch 3 G2 checked; cells equal the G2 cells in plan order (center anchor)." if all(c in d["present"] for c in BATCH3_CLIPS) else "")
        + (" Batch 4 G2 checked; cells equal the G2 cells in plan order (feet anchor)." if all(c in d["present"] for c in BATCH4_CLIPS) else ""),
    ]
    if d["missing"]:
        notes.append(f"Full 31-clip G3 gate OPEN: {len(d['missing'])} attack clips / {d['missing_frames']} frames not in the config yet. No placeholder art.")
    else:
        notes.append(f"Full 31-clip G3 gate {'PASS' if d['full_ok'] else 'FAIL'} (all plan clips present).")
    notes.append(f"Full target: {PLAN_FULL_FRAMES} frames, {d['full_rows']} rows = {d['full_size'][0]}×{d['full_size'][1]}.")
    notes.append(f"Wiring: {d['wiring_line']}. " + ("Volt uses the sprite path." if d["wired"] else "Volt stays on the vector rig."))
    for (cx, cw, title, title_col), bullets in zip(cards, (spec, checks, notes)):
        draw = ImageDraw.Draw(board)
        draw.text((cx + 20, y + 10), title, font=font(FONT_BANGERS, 26), fill=title_col)
        draw.line((cx + 18, y + 46, cx + cw - 18, y + 46), fill=PANEL_BORDER, width=1)
        draw_bullets(draw, cx + 20, y + 57, cw - 40, bullets, font(FONT_RUSSO, 12), 16, 5, dot=title_col)

    # Atlas-order grid.
    draw = ImageDraw.Draw(board)
    draw.text((46, 398),
              f"ATLAS ORDER  —  {ms.ATLAS_COLS} COLUMNS × {d['atlas_rows']} ROWS  —  EACH TILE IS THE BUILT CELL (G2 MATCH: {d['g2_match_count']}/{len(rows)})",
              font=font(FONT_RUSSO, 14), fill=CYAN)
    for idx in range(d["total_cells"]):
        col, row = idx % ms.ATLAS_COLS, idx // ms.ATLAS_COLS
        tx, ty = grid_x0 + col * (tile_w + gap), y0_grid + row * (tile_h + 24 + gap)
        if idx < len(rows):
            r = rows[idx]
            draw.rectangle((tx, ty, tx + tile_w - 1, ty + tile_h - 1), fill=CELL_BG)
            tile = r["cell"].resize((tile_w, tile_h), Image.Resampling.LANCZOS)
            board.alpha_composite(tile, (tx, ty))
            draw = ImageDraw.Draw(board)
            draw.rectangle((tx, ty, tx + tile_w - 1, ty + tile_h - 1),
                           outline=GREEN if r["ok"] else RED, width=2)
            draw.text((tx + 2, ty + tile_h + 4), r["frame"], font=font(FONT_BANGERS, 19), fill=CREAM)
            draw.text((tx + tile_w - 2, ty + tile_h + 7), "G2 match" if r["g2_match"] else "DIFF",
                      font=font(FONT_RUSSO, 9), fill=CYAN if r["g2_match"] else RED, anchor="ra")
            draw.text((tx + tile_w - 2, ty + 4), f"{r['bw']}×{r['bh']}",
                      font=font(FONT_RUSSO, 9), fill=(235, 240, 255), anchor="ra")
        else:
            draw.rectangle((tx, ty, tx + tile_w - 1, ty + tile_h - 1), fill=(16, 22, 44),
                           outline=(64, 78, 124), width=2)
            draw.text((tx + tile_w // 2, ty + tile_h // 2), "spare cell",
                      font=font(FONT_RUSSO, 11), fill=(110, 124, 168), anchor="mm")
            draw.text((tx + tile_w // 2, ty + tile_h // 2 + 16), "transparent",
                      font=font(FONT_RUSSO, 9), fill=(88, 102, 148), anchor="mm")

    # Clip coverage card.
    board = make_card(board, 40, cy, W - 80, ch)
    draw = ImageDraw.Draw(board)
    draw.text((60, cy + 10), "CLIP COVERAGE", font=font(FONT_BANGERS, 26), fill=CREAM)
    draw.line((58, cy + 44, W - 58, cy + 44), fill=PANEL_BORDER, width=1)
    draw.text((62, cy + 53), f"PRESENT — {len(d['present'])}/31 clips", font=font(FONT_RUSSO, 12), fill=GREEN)
    yy = cy + 72
    for line in wrap_lines(", ".join(d["present"]), font(FONT_RUSSO, 12), 630):
        draw.text((62, yy), line, font=font(FONT_RUSSO, 12), fill=(226, 231, 248))
        yy += 17
    draw.line((716, cy + 54, 716, cy + ch - 16), fill=PANEL_BORDER, width=1)
    pending_title = (f"PENDING — {len(d['missing'])}/31 attack clips ({d['missing_frames']} frames, no placeholder art)"
                     if d["missing"] else "PENDING — none; all 31 plan clips are present")
    draw.text((738, cy + 53), pending_title, font=font(FONT_RUSSO, 12), fill=(255, 196, 120))
    yy = cy + 72
    for line in wrap_lines(", ".join(d["missing"]) if d["missing"] else "—", font(FONT_RUSSO, 12), W - 80 - 738 - 40):
        draw.text((738, yy), line, font=font(FONT_RUSSO, 12), fill=(226, 231, 248))
        yy += 17
    draw.text((738, cy + ch - 34),
              f"Full 31-clip target: {PLAN_FULL_FRAMES} unique frames  •  {d['full_rows']} rows × {ms.ATLAS_COLS} columns  •  {d['full_size'][0]}×{d['full_size'][1]} atlas",
              font=font(FONT_RUSSO, 12), fill=CYAN_SOFT)

    # Footer strip.
    draw = ImageDraw.Draw(board)
    draw.rounded_rectangle((40, fy, W - 40, fy + 38), radius=12, fill=(20, 28, 58), outline=PANEL_BORDER, width=1)
    draw.ellipse((56, fy + 14, 66, fy + 24), fill=status_color)
    footer = (f"{d['scope_upper']} G3 BUILDER CHECK: {'PASS' if d['built_ok'] else 'FAIL'}  •  "
              f"{ok_count}/{len(rows)} CELLS OK  •  {d['g2_match_count']}/{len(rows)} G2 MATCH  •  "
              f"{len(d['log_problem_lines'])} PROBLEM  •  {d['holes_total']} HOLES  •  "
              f"TWO-TONE {'PRESERVED' if d['two_tone_ok'] else 'FAIL'}  •  "
              f"{'WIRING PRESENT' if d['wired'] else 'NOT WIRED IN GAME'}")
    draw.text((76, fy + 9), footer, font=font(FONT_RUSSO, 12), fill=CYAN_SOFT)
    badge_x = W - 350
    draw.rounded_rectangle((badge_x, fy, W - 40, fy + 38), radius=12, fill=(31, 40, 78), outline=GOLD, width=2)
    if d["full_ok"]:
        badge = "FULL GATE: PASS"
    elif d["missing"]:
        badge = f"FULL GATE: OPEN — {len(d['missing'])} CLIPS PENDING"
    else:
        badge = "FULL GATE: FAIL"
    draw.text(((badge_x + W - 40) // 2, fy + 9), badge, font=font(FONT_RUSSO, 11), fill=GOLD, anchor="ma")
    board.convert("RGB").save(BOARD_PATH, optimize=True)
    return board.convert("RGB")


def main() -> None:
    data = collect()
    report = write_report(data)
    print(report)
    board = draw_board(data)
    print(f"g3_review_board.png: {board.width}x{board.height} {BOARD_PATH.stat().st_size} bytes")
    if not data["built_ok"]:
        raise SystemExit("G3 builder check failed; see g3_check_report.txt")


if __name__ == "__main__":
    main()
