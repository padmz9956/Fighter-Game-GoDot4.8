#!/usr/bin/env python3
"""Build the Batch 0 raw-strip review board for Volt LIVE WIRE.

Reads the raw green-screen strips in ./raw, validates pose counts with the
project sprite builder helpers, writes qa_report.txt, live_wire_base_green.png
and the 2400x2710 review board. No sprite cells, atlases or game assets are made.
"""
from __future__ import annotations

import hashlib
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

OUT = Path(__file__).resolve().parent
RAW = OUT / "raw"
ROOT = OUT.parents[3]
sys.path.insert(0, str(ROOT / "tools"))
import make_sprites as ms  # noqa: E402  (project builder helpers for validation)

FONT_BANGERS = ROOT / "assets" / "fonts" / "Bangers-Regular.ttf"
FONT_RUSSO = ROOT / "assets" / "fonts" / "RussoOne-Regular.ttf"

W, H = 2400, 2710
BG_TOP, BG_BOTTOM = (15, 20, 46), (7, 10, 25)
PANEL, PANEL_LIGHT = (19, 26, 54), (24, 31, 64)
PANEL_BORDER = (48, 62, 116)
GOLD, CYAN, CYAN_SOFT = (255, 210, 31), (79, 216, 255), (168, 244, 255)
CREAM, MUTED, INK = (255, 243, 214), (168, 179, 214), (13, 16, 34)
GREEN_CARD = (34, 42, 78)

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


def soft_shadow(board, box, radius, blur):
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(layer).rounded_rectangle(box, radius=radius, fill=(0, 0, 0, 140))
    return Image.alpha_composite(board, layer.filter(ImageFilter.GaussianBlur(blur)))


def rounded_image(src: Image.Image, size: tuple[int, int], radius: int) -> Image.Image:
    img = src.convert("RGB").resize(size, Image.Resampling.LANCZOS)
    mask = Image.new("L", size, 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, size[0] - 1, size[1] - 1), radius=radius, fill=255)
    out = Image.new("RGBA", size, (0, 0, 0, 0))
    out.paste(img, (0, 0), mask)
    return out


def make_card(board: Image.Image, x: int, y: int, w: int, h: int,
              fill=PANEL, outline=PANEL_BORDER, radius: int = 20) -> Image.Image:
    board = soft_shadow(board, (x + 2, y + 8, x + w + 2, y + h + 8), radius, 16)
    draw = ImageDraw.Draw(board)
    draw.rounded_rectangle((x, y, x + w, y + h), radius=radius, fill=fill, outline=outline, width=2)
    return board


def draw_green_image(board: Image.Image, rel: str, box: tuple[int, int, int, int],
                     radius: int = 14, outline=(74, 94, 148)) -> Image.Image:
    x0, y0, x1, y1 = box
    draw = ImageDraw.Draw(board)
    draw.rounded_rectangle((x0 - 2, y0 - 2, x1 + 2, y1 + 2), radius=radius + 2, fill=outline)
    img = rounded_image(Image.open(RAW / rel), (x1 - x0, y1 - y0), radius)
    board.alpha_composite(img, (x0, y0))
    return board


def draw_bullets(draw, x: int, y: int, max_w: int, bullets: list[str], fnt, line_h: int = 18,
                 gap: int = 7, fill=(226, 231, 248), dot=GOLD) -> int:
    for text in bullets:
        draw.ellipse((x + 2, y + 5, x + 9, y + 12), fill=dot)
        y = draw_wrapped(draw, text, fnt, x + 20, y, max_w - 20, fill, line_h) + gap
    return y


CLIPS = [
    ("idle", 4), ("walk_f", 3), ("crouch", 1), ("jump", 2), ("block", 2),
    ("block_crouch", 1), ("hit", 2), ("hit_crouch", 2), ("knockdown", 3),
    ("getup", 2), ("win", 2),
]


def check_raw_sync() -> tuple[bool, str]:
    """Confirm the review copies in raw/ match the builder's working raw folder."""
    work = ROOT / ".tools/sprites/raw_volt"
    names = ["base.jpg"] + [name + ".jpg" for name, _n in CLIPS]
    if not work.is_dir():
        return True, "sync: working raw folder not present; copy check skipped"
    mismatches = []
    for n in names:
        a, b = RAW / n, work / n
        if not a.exists() or not b.exists() or hashlib.sha256(a.read_bytes()).hexdigest() != hashlib.sha256(b.read_bytes()).hexdigest():
            mismatches.append(n)
    if mismatches:
        return False, "sync: MISMATCH vs .tools/sprites/raw_volt: " + ", ".join(mismatches)
    return True, f"sync: raw/ copies match .tools/sprites/raw_volt for {len(names)}/{len(names)} files"


def validate_raw() -> bool:
    """Run the real cutout, split and copy-sync checks on every raw strip."""
    report = []
    total = 0
    all_ok = True
    for name, expected in CLIPS:
        path = RAW / (name + ".jpg")
        im = Image.open(path).convert("RGB")
        cut = ms.chroma_cutout(im)
        comps = ms.split_components(cut)
        alpha = __import__("numpy").asarray(cut)[:, :, 3] > 16
        ys, xs = __import__("numpy").where(alpha)
        edge = int(min(xs.min(), ys.min(), im.width - 1 - xs.max(), im.height - 1 - ys.max()))
        # Empty columns between figures: measure the real green gaps.
        occ = alpha.any(axis=0)
        runs, in_run, start = [], False, 0
        for cx in range(len(occ)):
            if not occ[cx] and not in_run:
                start, in_run = cx, True
            elif occ[cx] and in_run:
                runs.append((start, cx - 1))
                in_run = False
        gaps = [e - s + 1 for s, e in runs if s > xs.min() and e < xs.max()]
        ok = len(comps) == expected and edge >= 8 and (expected == 1 or len(gaps) >= expected - 1)
        all_ok &= ok
        total += len(comps)
        gap_text = f"gaps {gaps}px" if expected > 1 else "single pose"
        report.append(
            f"{name:12s} {im.size[0]}x{im.size[1]}  poses {len(comps)}/{expected}  "
            f"heights {[c.height for c in comps]}  {gap_text}  edge_clear {edge}px  {'OK' if ok else 'CHECK'}"
        )
    sync_ok, sync_line = check_raw_sync()
    all_ok &= sync_ok
    report.append(sync_line)
    report.append(f"TOTAL poses {total}/24  -  {'ALL OK' if (all_ok and total == 24) else 'CHECK FAILED'}")
    (OUT / "qa_report.txt").write_text("\n".join(report) + "\n")
    print("\n".join(report))
    return bool(all_ok and total == 24)


def draw_header(board: Image.Image) -> None:
    draw = ImageDraw.Draw(board)
    draw.text((52, 22), "NEON RIVALS  //  PRODUCTION ART  //  BATCH 0  //  RAW STRIP REVIEW",
              font=font(FONT_RUSSO, 18), fill=CYAN)
    f_logo = font(FONT_BANGERS, 96)
    x = 50
    draw.text((x + 3, 36), "VOLT", font=f_logo, fill=(0, 0, 0, 150))
    draw.text((x, 32), "VOLT", font=f_logo, fill=GOLD, stroke_width=2, stroke_fill=INK)
    x += int(text_w("VOLT", f_logo)) + 20
    draw.text((x + 3, 36), "LIVE WIRE", font=f_logo, fill=(0, 0, 0, 150))
    draw.text((x, 32), "LIVE WIRE", font=f_logo, fill=CREAM, stroke_width=2, stroke_fill=INK)
    x += int(text_w("LIVE WIRE", f_logo)) + 26
    draw.text((x, 56), "MOVEMENT RAW STRIPS", font=font(FONT_BANGERS, 44), fill=CYAN_SOFT,
              stroke_width=1, stroke_fill=INK)

    bx0, by0, bx1, by1 = 1830, 38, 2352, 126
    draw.rounded_rectangle((bx0, by0, bx1, by1), radius=18, fill=(15, 22, 48), outline=GOLD, width=2)
    draw.text((bx0 + 24, by0 + 9), "BATCH 0  •  24 FRAMES", font=font(FONT_BANGERS, 34), fill=GOLD)
    draw.text((bx0 + 26, by0 + 52), "RAW GREEN SCREEN  •  NOT SPRITE CELLS",
              font=font(FONT_RUSSO, 13), fill=CYAN_SOFT)
    draw.line((50, 156, W - 52, 156), fill=(38, 50, 96), width=2)


def draw_base_and_summary(board: Image.Image) -> Image.Image:
    y, h = 168, 510
    # Base card.
    board = make_card(board, 48, y, 390, h)
    draw = ImageDraw.Draw(board)
    draw.text((66, y + 10), "BASE FIGURE", font=font(FONT_BANGERS, 28), fill=CREAM)
    draw.text((66, y + 42), "base.jpg  •  880×1184  •  green screen", font=font(FONT_RUSSO, 11), fill=CYAN)
    board = draw_green_image(board, "base.jpg", (80, y + 62, 406, y + 500))
    draw = ImageDraw.Draw(board)

    # Summary panel.
    px, pw = 462, 1890
    board = make_card(board, px, y, pw, h)
    draw = ImageDraw.Draw(board)
    draw.text((px + 24, y + 12), "BATCH 0 — MOVEMENT & REACTION RAW STRIP",
              font=font(FONT_BANGERS, 40), fill=CREAM)
    draw.text((px + 26, y + 56),
              "24 UNIQUE FRAMES  •  11 CLIPS  •  RIGHT-FACING 3/4  •  FLAT CHROMA GREEN  •  NO SPRITE CELLS YET",
              font=font(FONT_RUSSO, 14), fill=CYAN)
    draw.line((px + 24, y + 82, px + pw - 24, y + 82), fill=PANEL_BORDER, width=2)

    c1x, c1w = px + 24, 560
    c2x, c2w = c1x + c1w + 20, 630
    c3x, c3w = c2x + c2w + 20, 590
    top = y + 96

    # Column 1: clip list.
    draw.text((c1x, top), "CLIPS & POSES", font=font(FONT_RUSSO, 13), fill=GOLD)
    f_clip = font(FONT_RUSSO, 15)
    for i, (name, n) in enumerate(CLIPS[:6]):
        ry = top + 30 + i * 30
        draw.text((c1x, ry), name, font=f_clip, fill=CREAM)
        draw.text((c1x + 258, ry), str(n), font=f_clip, fill=GOLD, anchor="ra")
    for i, (name, n) in enumerate(CLIPS[6:]):
        ry = top + 30 + i * 30
        draw.text((c1x + 280, ry), name, font=f_clip, fill=CREAM)
        draw.text((c1x + 538, ry), str(n), font=f_clip, fill=GOLD, anchor="ra")
    draw.line((c1x, top + 226, c1x + c1w, top + 226), fill=PANEL_BORDER, width=1)
    draw.text((c1x, top + 238), "TOTAL   11 clips  •  24 poses", font=font(FONT_RUSSO, 14), fill=CYAN)
    draw_wrapped(draw, "Pose counts: 4 + 3 + 1 + 2 + 2 + 1 + 2 + 2 + 3 + 2 + 2 = 24.",
                 font(FONT_RUSSO, 12), c1x, top + 266, c1w, MUTED, 16)
    draw_wrapped(draw, "Raw copies live in raw/ in this folder. The builder will read .tools/sprites/raw_volt/.",
                 font(FONT_RUSSO, 12), c1x, top + 306, c1w, MUTED, 16)

    # Column 2: G1 checks.
    draw.text((c2x, top), "G1 RAW STRIP CHECKS", font=font(FONT_RUSSO, 13), fill=GOLD)
    checks = [
        "Flat chroma green screen on every strip. No ground shadow, dust, speed lines, glow or baked effects.",
        "One horizontal row per clip. All figures face right in three-quarter view. Clear green gaps; full bodies in frame.",
        "Pose counts split cleanly with the project builder: 24 components for the 24 planned poses.",
        "Height is controlled inside each loop: idle breathing 657–670 px, walk 655–658 px, block 727–731 px, jump 744–756 px raw.",
        "Idle breathing reads clearly: raw heights 657 / 663 / 670 / 662 px. Shoulders and fists rise about 8–9 px at game size, knees straighten, boots stay planted.",
        "Design: open-jaw navy mask with covered ears, silver high-top fade, gold full suit, cyan chest bolt, navy panels with cyan piping, cyan-rim bolt buckle, cuffs.",
        "Raw-stage exception: light chest/ab and fold linework appears in the base and several raw strips. The G2 cell pass will simplify it to the clean model-sheet suit.",
    ]
    end_y = draw_bullets(draw, c2x, top + 28, c2w, checks, font(FONT_RUSSO, 13), 18, 6)

    # Column 3: review notes and status pill.
    draw.text((c3x, top), "REVIEW NOTES", font=font(FONT_RUSSO, 13), fill=GOLD)
    notes = [
        "Base figure: right-facing 3/4 guard. The exposed ear was painted under the navy mask. The suit keeps light fold/pec contour lines, to simplify in G2.",
        "Block uses both forearms raised high in front of the face and chest, with a tighter second brace.",
        "Crouch, block_crouch and hit_crouch use low squat redraws so all three crouch states read lower than standing.",
        "Knockdown poses 2–3 are mirrored: head falls left, boots point right, so the fall reads backward for a right-facing fighter.",
        "At G1, check pose reads, character match, green screen and row layout. No cell cutting, atlas building or game wiring yet.",
        "After approval: G2 crop and pose check, G3 builder check, G4 in-game proof. Then all 31 clips.",
    ]
    notes_end = draw_bullets(draw, c3x, top + 28, c3w, notes, font(FONT_RUSSO, 13), 18, 6)

    pill_y = max(end_y, notes_end) + 8
    pill_y = min(pill_y, y + h - 48)
    draw.rounded_rectangle((c3x, pill_y, c3x + 320, pill_y + 30), radius=15, fill=(31, 40, 78), outline=GOLD, width=2)
    draw.text((c3x + 160, pill_y + 7), "STATUS: READY FOR G1 REVIEW", font=font(FONT_RUSSO, 12), fill=GOLD, anchor="ma")
    return board


def draw_wide_card(board: Image.Image, x: int, y: int, w: int, h: int, title: str, meta: str,
                   rel: str, accent=GOLD) -> Image.Image:
    board = make_card(board, x, y, w, h)
    draw = ImageDraw.Draw(board)
    draw.rounded_rectangle((x + 18, y + 18, x + 24, y + 50), radius=3, fill=accent)
    draw.text((x + 34, y + 9), title, font=font(FONT_BANGERS, 32), fill=CREAM)
    draw.text((x + w - 20, y + 18), meta, font=font(FONT_RUSSO, 12), fill=CYAN, anchor="ra")
    return draw_green_image(board, rel, (x + 172, y + 66, x + 968, y + 496), 14)


def draw_small_card(board: Image.Image, x: int, y: int, w: int, h: int, title: str, meta: str,
                    rel: str, accent=GOLD) -> Image.Image:
    board = make_card(board, x, y, w, h)
    draw = ImageDraw.Draw(board)
    draw.rounded_rectangle((x + 12, y + 16, x + 17, y + 44), radius=2, fill=accent)
    draw.text((x + 25, y + 7), title, font=font(FONT_BANGERS, 28), fill=CREAM)
    draw.text((x + 14, y + 40), meta, font=font(FONT_RUSSO, 11), fill=CYAN)
    return draw_green_image(board, rel, (x + 12, y + 60, x + 552, y + 420), 12)


def draw_info_card(board: Image.Image, x: int, y: int, w: int, h: int, title: str,
                   bullets: list[str], foot: str = "", accent=CYAN) -> Image.Image:
    board = make_card(board, x, y, w, h, fill=PANEL_LIGHT)
    draw = ImageDraw.Draw(board)
    draw.rounded_rectangle((x + 14, y + 16, x + 20, y + 48), radius=3, fill=accent)
    draw.text((x + 30, y + 9), title, font=font(FONT_BANGERS, 28), fill=CREAM)
    draw.line((x + 14, y + 56, x + w - 14, y + 56), fill=PANEL_BORDER, width=1)
    end_y = draw_bullets(draw, x + 18, y + 68, w - 36, bullets, font(FONT_RUSSO, 13), 18, 7, dot=accent)
    if foot:
        fy = min(y + h - 36, end_y + 4)
        draw_wrapped(draw, foot, font(FONT_RUSSO, 12), x + 18, fy, w - 36, MUTED, 16)
    return board


def draw_crouch_pair(board: Image.Image, x: int, y: int, w: int, h: int) -> Image.Image:
    board = make_card(board, x, y, w, h)
    draw = ImageDraw.Draw(board)
    draw.rounded_rectangle((x + 18, y + 18, x + 24, y + 50), radius=3, fill=CYAN)
    draw.text((x + 34, y + 9), "CROUCH + BLOCK_CROUCH", font=font(FONT_BANGERS, 32), fill=CREAM)
    draw.text((x + w - 20, y + 18), "1 POSE EACH  •  1 FPS HELD  •  DEEP SQUAT",
              font=font(FONT_RUSSO, 12), fill=CYAN, anchor="ra")
    size = 390
    for i, (rel, label, accent) in enumerate([
        ("crouch.jpg", "CROUCH  •  1 POSE  •  crouch.jpg", GOLD),
        ("block_crouch.jpg", "BLOCK_CROUCH  •  1 POSE  •  block_crouch.jpg", CYAN),
    ]):
        cx = x + w // 4 + i * (w // 2)
        ix, iy = cx - size // 2, y + 72
        board = draw_green_image(board, rel, (ix, iy, ix + size, iy + size), 14)
        draw = ImageDraw.Draw(board)
        draw.text((cx, iy + size + 12), label, font=font(FONT_RUSSO, 14), fill=CREAM, anchor="ma")
    return board


def build_board() -> Image.Image:
    grad = Image.new("RGB", (W, H))
    gd = ImageDraw.Draw(grad)
    for yy in range(H):
        t = yy / (H - 1)
        gd.line((0, yy, W, yy), fill=tuple(int(BG_TOP[i] + (BG_BOTTOM[i] - BG_TOP[i]) * t) for i in range(3)))
    board = grad.convert("RGBA")

    glow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    gdr = ImageDraw.Draw(glow)
    gdr.ellipse((100, 80, 1150, 1050), fill=(255, 190, 30, 30))
    gdr.ellipse((1250, 200, 2280, 1250), fill=(60, 190, 255, 26))
    board = Image.alpha_composite(board, glow.filter(ImageFilter.GaussianBlur(160)))

    lines = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ld = ImageDraw.Draw(lines)
    for xx in range(-H, W + H, 74):
        ld.line((xx, 0, xx + H * 0.45, H), fill=(255, 255, 255, 5), width=2)
    for yy in range(0, H, 72):
        ld.line((0, yy, W, yy), fill=(255, 255, 255, 4), width=1)
    board = Image.alpha_composite(board, lines)

    draw_header(board)
    board = draw_base_and_summary(board)

    # Row B — idle, walk.
    board = draw_wide_card(board, 48, 694, 1140, 520, "IDLE (+ INTRO)",
                           "4 POSES  •  6 FPS LOOP  •  idle.jpg  •  1392×752", "idle.jpg", GOLD)
    board = draw_wide_card(board, 1212, 694, 1140, 520, "WALK_F (+ WALK_B REVERSED)",
                           "3 POSES  •  8 FPS LOOP  •  walk_f.jpg  •  1392×752", "walk_f.jpg", CYAN)

    # Row C — knockdown, crouch pair.
    board = draw_wide_card(board, 48, 1230, 1140, 520, "KNOCKDOWN (+ KO ALIAS)",
                           "3 POSES  •  4.5 FPS ONCE  •  knockdown.jpg  •  1392×752", "knockdown.jpg", GOLD)
    board = draw_crouch_pair(board, 1212, 1230, 1140, 520)

    # Row D — jump, block, hit, hit_crouch.
    rowd = 1766
    small = [
        ("JUMP (+ FALL)", "2 POSES  •  7 FPS LOOP  •  jump.jpg", "jump.jpg", GOLD),
        ("BLOCK", "2 POSES  •  5 FPS LOOP  •  block.jpg", "block.jpg", CYAN),
        ("HIT", "2 POSES  •  10 FPS ONCE  •  hit.jpg", "hit.jpg", GOLD),
        ("HIT_CROUCH", "2 POSES  •  10 FPS ONCE  •  hit_crouch.jpg", "hit_crouch.jpg", CYAN),
    ]
    for i, (title, meta, rel, accent) in enumerate(small):
        board = draw_small_card(board, 48 + i * 580, rowd, 564, 438, title, meta, rel, accent)

    # Row E — getup, win, aliases, next gates.
    rowe = 2220
    board = draw_small_card(board, 48, rowe, 564, 438, "GETUP",
                            "2 POSES  •  7 FPS ONCE  •  getup.jpg", "getup.jpg", CYAN)
    board = draw_small_card(board, 628, rowe, 564, 438, "WIN",
                            "2 POSES  •  4 FPS LOOP  •  win.jpg", "win.jpg", GOLD)
    board = draw_info_card(board, 1208, rowe, 564, 438, "ALIASES — NO EXTRA ART", [
        "intro = idle (4 poses, 6 fps loop)",
        "walk_b = walk_f played in reverse",
        "fall = jump#1",
        "land = jump#1 + crouch#0 (stretched to 0.12 s)",
        "ko = knockdown#2",
    ], "These aliases keep all 31 clip names without new art.", accent=CYAN)
    board = draw_info_card(board, 1788, rowe, 564, 438, "AFTER G1 APPROVAL", [
        "G2 crop + pose check: every pose inside a 480×400 cell, feet on the 386 ground line, anchor x = 170.",
        "G3 builder check: 31 clips, no PROBLEM, 0 enclosed holes of 30 px or more, 3840×3600 atlas.",
        "G4 in-game proof: screenshots for movement, reactions, normals, specials and super.",
    ], "Not started yet: no sprite cells, atlas, config or game wiring.", accent=GOLD)

    draw = ImageDraw.Draw(board)
    f_foot = font(FONT_RUSSO, 13)
    draw.text((52, H - 32), "RAW STRIP REVIEW ONLY  •  NO SPRITE CELLS OR GAME WIRING YET  •  NO GAME FILES CHANGED",
              font=f_foot, fill=MUTED)
    draw.text((W - 52, H - 32), "NEON RIVALS // VOLT LIVE WIRE // BATCH 0 RAW STRIPS v1.0",
              font=f_foot, fill=(124, 136, 178), anchor="ra")
    return board


def main() -> None:
    if not validate_raw():
        raise SystemExit("Batch 0 raw validation failed; see qa_report.txt")
    # Clean full-resolution base for review.
    Image.open(RAW / "base.jpg").convert("RGB").save(OUT / "live_wire_base_green.png", "PNG")
    board = build_board()
    board.convert("RGB").save(OUT / "raw_strip_review.png", "PNG")
    print(f"raw_strip_review.png: {board.width}x{board.height} {(OUT / 'raw_strip_review.png').stat().st_size} bytes")
    print(f"live_wire_base_green.png: 880x1184 {(OUT / 'live_wire_base_green.png').stat().st_size} bytes")


if __name__ == "__main__":
    main()
