#!/usr/bin/env python3
"""Build the Volt attack variation map (planning graphic, no sprite frames)."""
from __future__ import annotations

from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter, ImageFont

OUT = Path(__file__).resolve().parent
ROOT = OUT.parents[2]
FONT_BANGERS = ROOT / "assets" / "fonts" / "Bangers-Regular.ttf"
FONT_RUSSO = ROOT / "assets" / "fonts" / "RussoOne-Regular.ttf"

W, H = 2400, 1640
BG_TOP, BG_BOTTOM = (15, 20, 46), (7, 10, 25)
PANEL, PANEL_BORDER = (19, 26, 54), (48, 62, 116)
GOLD = (255, 210, 31)
CYAN, CYAN_SOFT = (79, 216, 255), (168, 244, 255)
CREAM, MUTED, ORANGE, INK = (255, 243, 214), (168, 179, 214), (255, 138, 31), (13, 16, 34)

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
    ImageDraw.Draw(layer).rounded_rectangle(box, radius=radius, fill=(0, 0, 0, 130))
    return Image.alpha_composite(board, layer.filter(ImageFilter.GaussianBlur(blur)))


CARDS = [
    # Standing normals
    {"n": "01", "name": "BUZZER JAB", "tag": "jab  •  STANDING LP", "cat": "STANDING", "accent": GOLD,
     "info": "Hit 50–150 fwd, 258–306 high  •  Active 26.9–50%  •  3 poses",
     "poses": ["Load: high lead shoulder rolls forward, fist half-cocked, rear hand open and low.",
               "Strike: compact lead flick at head height, hips turn, front heel lifts, rear hand flicks back.",
               "Recover: shoulder roll, fist snaps across the chest, head cocks with a grin."],
     "why": "Shoulder-flick jab with an open counter-hand and a cocky roll-off, not a straight guard pump."},
    {"n": "02", "name": "LIVE-WIRE CROSS", "tag": "straight  •  STANDING HP", "cat": "STANDING", "accent": GOLD,
     "info": "Hit 56–184 fwd, 264–322 high  •  Active 30.0–46.0%  •  3 poses",
     "poses": ["Load: rear hand starts low by the hip; lead arm sweeps out like pulling a curtain; heel lifts.",
               "Strike: corkscrew cross at head height, chest rotates hard, lead arm sweeps back, rear heel high.",
               "Recover: snap-back guard, lead hand opens low and flicks up, chin lifts with a grin."],
     "why": "Curtain-sweep feint, low rear-hand start and snap-back guard instead of a classic reverse punch."},
    {"n": "03", "name": "SWITCH-STEP SNAP", "tag": "lk  •  STANDING LK", "cat": "STANDING", "accent": GOLD,
     "info": "Hit 54–174 fwd, 192–242 high  •  Active 28.6–48.6%  •  3 poses",
     "poses": ["Load: grounded heel pop shifts weight to the rear foot; lead knee rises; arms split high/low.",
               "Strike: lead leg whips straight out at waist height, torso leans back, support foot planted.",
               "Recover: kicking leg crosses in front to re-set the stance; arms roll to guard; knees bounce."],
     "why": "Grounded weight switch and crossed landing give real footwork, not a chamber-and-return front kick."},
    {"n": "04", "name": "SPOTLIGHT SPIN KICK", "tag": "hk  •  STANDING HK", "cat": "STANDING", "accent": GOLD,
     "info": "Hit 58–194 fwd, 272–342 high  •  Active 31.7–46.7%  •  3 poses",
     "poses": ["Load: three-quarter back pivot, kicking knee chambered, arms wrap for torque, spine seam shows.",
               "Strike: grounded back-spin heel at head height, torso leans away, arms fling wide, profile grin.",
               "Recover: forward 'ta-da' landing with one open-hand present; other hand returns to guard."],
     "why": "Grounded back-spin heel and showman landing. One of Volt's two dance signatures."},
    # Crouch normals
    {"n": "05", "name": "LOW BUZZER", "tag": "clp  •  CROUCH LP", "cat": "CROUCH", "accent": CYAN,
     "info": "Hit 48–150 fwd, 210–256 high  •  Active 24.0–48.0%  •  3 poses",
     "poses": ["Load: sprinter duck, lead shoulder dipped, fist half-cocked, rear arm swept straight back.",
               "Strike: short lead-hand snap at 210–256 high; rear arm sweeps further back; front heel lifts.",
               "Recover: quick shoulder shrug, rear hand guards, body stays low with a small bounce."],
     "why": "Ducked sprinter silhouette with a long counter-arm instead of a compact crouch guard punch."},
    {"n": "06", "name": "THUNDER-SCREW UPPERCUT", "tag": "chp  •  CROUCH HP  •  GROUNDED", "cat": "CROUCH", "accent": CYAN,
     "info": "Hit 42–144 fwd, 290–480 high  •  Active 25.9–44.4%  •  3 poses",
     "poses": ["Load: deep grounded coil on both feet, rear hand near the floor, lead arm across, eyes up.",
               "Strike: rise to full standing height; rear fist corkscrews overhead/forward, lead arm flings wide, heel lifts.",
               "Recover: rear arm snaps back to guard, both feet settle, one shoulder pop. No finger-gun."],
     "why": "Grounded, compact corkscrew with a shoulder-pop settle. The matador dip and airborne finish belong to dp."},
    {"n": "07", "name": "TOE-TAP FLICK", "tag": "clk  •  CROUCH LK", "cat": "CROUCH", "accent": CYAN,
     "info": "Hit 46–162 fwd, 118–174 high  •  Active 27.3–48.5%  •  3 poses",
     "poses": ["Load: crouched on the rear foot, lead knee slightly raised, instep pointed down; arms split.",
               "Strike: soccer-style low toe-poke from the knee; hips open, torso leans back, arms spread.",
               "Recover: foot snaps under the hips, rear heel bounces, arms roll into a crouch guard."],
     "why": "Light soccer flick with open arms, not a chambered shin kick or roundhouse."},
    {"n": "08", "name": "BREAKDANCE SWEEP", "tag": "chk  •  CROUCH HK", "cat": "CROUCH", "accent": CYAN,
     "info": "Hit 42–208 fwd, 98–148 high  •  Active 29.5–44.3%  •  3 poses",
     "poses": ["Load: drop low, plant one hand by or behind the hip; free arm reaches out; hips start to turn.",
               "Strike: planted hand supports the body; sweeping leg extends long and low; free arm flings up.",
               "Recover: sweeping leg passes through and crosses under; push off the hand into a crouched guard."],
     "why": "One-hand floor plant and low windmill arc. Volt's second dance signature; no head on the floor."},
    # Air normals
    {"n": "09", "name": "AIR FLICK", "tag": "alp  •  AIR LP", "cat": "AIR", "accent": ORANGE,
     "info": "Hit 46–154 fwd, 190–290 high  •  Active 24.1–65.5%  •  3 poses",
     "poses": ["Load: rear knee tucked, torso sideways, open palm cocked; palm is already moving forward.",
               "Strike: open palm-heel snaps straight forward at mid height; rear hand fans back; hold through pose 2.",
               "Recover: palm turns over and retracts, torso squares up, knees tuck, guard returns."],
     "why": "Open palm-heel flick with a sideways torso, not a closed-fist air jab."},
    {"n": "10", "name": "CORKSCREW DIVER", "tag": "ahp  •  AIR HP", "cat": "AIR", "accent": ORANGE,
     "info": "Hit 42–166 fwd, 196–308 high  •  Active 29.7–67.6%  •  3 poses",
     "poses": ["Load: airborne and twisted sideways, rear arm high near the shoulder, lead hand aims, knees tight.",
               "Strike: rear fist corkscrews forward at head height; lead arm folds near ribs; legs scissor tightly.",
               "Recover: compact open guard, elbows close, body untwists, knees tuck under."],
     "why": "Twisted diagonal dive silhouette with compact limbs that fit the sprite cell. Not a straight air lunge."},
    {"n": "11", "name": "SCISSOR SNAP", "tag": "alk  •  AIR LK", "cat": "AIR", "accent": ORANGE,
     "info": "Hit 48–168 fwd, 158–248 high  •  Active 25.7–71.4%  •  3 poses",
     "poses": ["Load: airborne and already snapping forward; lead knee rises, rear knee tucks, arms compact.",
               "Strike: lead leg snaps straight at waist height; rear leg tucks behind; one arm aims, one guards.",
               "Recover: half-retracted follow-through — leg folds back while still readable; arms tighten."],
     "why": "Tight, sharp diagonal scissor with compact arms, not a wide flowing aerial X."},
    {"n": "12", "name": "FLYING AXE CHOP", "tag": "ahk  •  AIR HK", "cat": "AIR", "accent": ORANGE,
     "info": "Hit 44–186 fwd, 178–284 high  •  Active 32.6–72.1%  •  3 poses",
     "poses": ["Load: lead knee raised toward the sky, heel cocked over target, rear arm aims forward.",
               "Strike: heel drives down in front at head height; torso folds; arms spread back; rear leg bends.",
               "Recover: half-retracted follow-through — heel folding back, torso unfolding, arms draw into guard."],
     "why": "Vertical knee-up to heel-down axe arc, not a horizontal roundhouse or a Reina style spin."},
    # Specials
    {"n": "13", "name": "FAST-DRAW BOLT PITCH", "tag": "fireball  •  ARC BOLT", "cat": "SPECIAL", "accent": CYAN,
     "info": "Spawn 38.1% light / 43.5% heavy (pose 2)  •  Height 198  •  3 poses",
     "poses": ["Load: side-on pitcher coil, rear hand by ear/hip, lead arm points at the foe, front foot steps in.",
               "Strike (spawn): sidearm/overhand whip; throwing hand ends at shoulder/upper-chest height; lead arm sweeps back.",
               "Recover: quick hand-to-brow salute or finger-gun, other hand on hip. One of only two flourish recoveries."],
     "why": "One-arm fast-draw pitch with a pointing lead hand, not a two-hand hip charge into a double-palm push."},
    {"n": "14", "name": "MATADOR CORKSCREW", "tag": "dp  •  THUNDER UPPERCUT", "cat": "SPECIAL", "accent": CYAN,
     "info": "Hit 0–132 fwd, 106–356 high  •  Active 9.2–48.5%  •  0.72 s state  •  3 poses",
     "poses": ["Load (already live at 9.2%): matador dip, rear hand near the floor, lead arm high like a cape.",
               "Strike: rear fist corkscrews overhead and forward; chest opens, lead arm flings wide, legs scissor/tuck.",
               "Recover: airborne apex — fist stays high for a beat, then arm sweeps into a tight air guard as knees tuck."],
     "why": "Matador dip, corkscrew, lead-arm sweep and airborne finish. No lightning baked in; the game draws FX."},
    {"n": "15", "name": "STORM CONDUCTOR", "tag": "super  •  THUNDER CHAIN", "cat": "SUPER", "accent": CYAN,
     "info": "Storm spawns at 38.6% inside pose 2 of 4  •  Height 182  •  Timing unchanged",
     "poses": ["1 Windup: wide low stance, both hands drawn high to one side like cracking a whip or raising a baton.",
               "2 Blast / spawn: both palms thrust forward at chest height, one foot stomps in, elbows near locked.",
               "3 Conduct: arms sweep apart wide, one high and one low.  4 Wind-down: open-palm shrug/bow, reset."],
     "why": "Whip-crack high windup and blast on pose 2 match the real spawn point. Pose 4 is a wind-down, not a finger-gun."},
]


def draw_header(board: Image.Image) -> None:
    draw = ImageDraw.Draw(board)
    draw.text((52, 24), "NEON RIVALS  //  VOLT LIVE WIRE  //  ATTACK DESIGN  //  PLAN ONLY", font=font(FONT_RUSSO, 18), fill=CYAN)
    f_big = font(FONT_BANGERS, 92)
    draw.text((50, 44), "ATTACK VARIATION MAP", font=f_big, fill=GOLD, stroke_width=2, stroke_fill=INK)
    x = 50 + int(text_w("ATTACK VARIATION MAP", f_big)) + 28
    draw.text((x, 68), "SAME MOVES  •  DIFFERENT MOTION", font=font(FONT_BANGERS, 40), fill=CREAM)
    bx0, by0, bx1, by1 = 1890, 42, 2352, 126
    draw.rounded_rectangle((bx0, by0, bx1, by1), radius=18, fill=(15, 22, 48), outline=GOLD, width=2)
    draw.text((bx0 + 22, by0 + 9), "SPRING-LOADED SHOWMAN", font=font(FONT_BANGERS, 36), fill=GOLD)
    draw.text((bx0 + 24, by0 + 52), "PLAN ONLY  •  NO SPRITE FRAMES", font=font(FONT_RUSSO, 14), fill=CYAN_SOFT)
    draw.line((50, 152, W - 52, 152), fill=(38, 50, 96), width=2)


def draw_lanes(board: Image.Image) -> Image.Image:
    y, h = 164, 124
    board = soft_shadow(board, (40, y + 8, W - 40, y + h + 8), 20, 14)
    draw = ImageDraw.Draw(board)
    draw.rounded_rectangle((40, y, W - 40, y + h), radius=20, fill=PANEL, outline=PANEL_BORDER, width=2)
    draw.rounded_rectangle((60, y + 20, 66, y + h - 20), radius=3, fill=GOLD)
    draw.text((82, y + 14), "VOLT'S LANE", font=font(FONT_RUSSO, 14), fill=GOLD)
    draw.text((82, y + 34), "Spring-loaded showman kickboxer", font=font(FONT_BANGERS, 38), fill=CREAM)
    draw.text((82, y + 82), "Bouncy grounded footwork, off-axis shoulders, sharp kicks, two dance signatures, rare flourishes.",
              font=font(FONT_RUSSO, 13), fill=MUTED)

    lanes = [
        ("KAITO", "Disciplined linear karate", "Straight lines, chambered kicks, calm resets.", GOLD),
        ("TITAN", "Planted heavy power", "Massive windups, hammer blows, slow recoveries.", CYAN),
        ("REINA", "Flowing aerial acrobat", "Long airborne spins, ribbon-like limbs, dance lines.", ORANGE),
    ]
    start_x = 1010
    col_w = (W - 64 - start_x) // 3
    for i, (name, lane, desc, col) in enumerate(lanes):
        lx = start_x + i * col_w
        draw.line((lx - 12, y + 22, lx - 12, y + h - 22), fill=PANEL_BORDER, width=2)
        draw.text((lx + 6, y + 14), name, font=font(FONT_BANGERS, 30), fill=CREAM)
        draw.text((lx + 6, y + 48), lane, font=font(FONT_RUSSO, 13), fill=col)
        draw_wrapped(draw, desc, font(FONT_RUSSO, 12), lx + 6, y + 72, col_w - 36, MUTED, 16)
    return board


def draw_card(board: Image.Image, x: int, y: int, w: int, h: int, card: dict) -> Image.Image:
    accent = card["accent"]
    board = soft_shadow(board, (x + 2, y + 6, x + w + 2, y + h + 6), 16, 10)
    draw = ImageDraw.Draw(board)
    draw.rounded_rectangle((x, y, x + w, y + h), radius=16, fill=PANEL, outline=PANEL_BORDER, width=2)
    draw.rounded_rectangle((x + 18, y + 16, x + 24, y + 52), radius=3, fill=accent)
    draw.text((x + 34, y + 11), card["name"], font=font(FONT_BANGERS, 34), fill=CREAM)
    draw.text((x + w - 18, y + 15), card["n"], font=font(FONT_BANGERS, 30), fill=(92, 108, 160), anchor="ra")
    draw.text((x + 34, y + 48), card["tag"], font=font(FONT_RUSSO, 12), fill=accent)
    draw.text((x + 18, y + 66), card["info"], font=font(FONT_RUSSO, 11), fill=MUTED)
    draw.line((x + 18, y + 83, x + w - 18, y + 83), fill=(40, 52, 96), width=1)

    fy = y + 90
    f_pose = font(FONT_RUSSO, 12.5)
    f_why = font(FONT_RUSSO, 12)
    for p in card["poses"]:
        draw.ellipse((x + 20, fy + 4, x + 26, fy + 10), fill=accent)
        fy = draw_wrapped(draw, p, f_pose, x + 34, fy, w - 52, (238, 240, 250), 16) + 3
    fy += 2
    draw.line((x + 18, fy, x + w - 18, fy), fill=(40, 52, 96), width=1)
    fy += 6
    draw.text((x + 20, fy), "WHY IT READS DIFFERENT", font=font(FONT_RUSSO, 10), fill=accent)
    draw_wrapped(draw, card["why"], f_why, x + 20, fy + 15, w - 40, MUTED, 15)
    return board


def draw_summary_card(board: Image.Image, x: int, y: int, w: int, h: int) -> Image.Image:
    board = soft_shadow(board, (x + 2, y + 6, x + w + 2, y + h + 6), 16, 10)
    draw = ImageDraw.Draw(board)
    draw.rounded_rectangle((x, y, x + w, y + h), radius=16, fill=(24, 31, 64), outline=GOLD, width=2)
    draw.rounded_rectangle((x + 18, y + 16, x + 24, y + 52), radius=3, fill=GOLD)
    draw.text((x + 34, y + 11), "FRAME & TIMING BUDGET", font=font(FONT_BANGERS, 32), fill=GOLD)
    draw.line((x + 18, y + 56, x + w - 18, y + 56), fill=(64, 76, 124), width=1)
    rows = [
        ("70", "unique frames  •  31 clips"),
        ("3840 × 3600", "atlas  •  9 rows × 8 columns  •  2 spare cells"),
        ("3 / 4", "poses per normal (3)  •  THUNDER CHAIN poses (4)"),
        ("0", "gameplay numbers changed  •  hitboxes and timing stay"),
    ]
    ry = y + 68
    f_big = font(FONT_BANGERS, 28)
    f_small = font(FONT_RUSSO, 11)
    for big, small in rows:
        draw.text((x + 22, ry), big, font=f_big, fill=CREAM)
        small_x = x + 22 + max(86, int(text_w(big, f_big)) + 16)
        draw.text((small_x, ry + 7), small, font=f_small, fill=MUTED)
        ry += 38
    draw.text((x + 20, ry + 2), "Only the striking limb or hit point must sit inside the hitbox.",
              font=font(FONT_RUSSO, 12), fill=CYAN_SOFT)
    draw_wrapped(draw, "All 31 clip names stay. Every frame faces right. No baked lightning, glow, dust or speed lines.",
                 font(FONT_RUSSO, 12), x + 20, ry + 24, w - 40, MUTED, 16)
    return board


def build() -> Image.Image:
    grad = Image.new("RGB", (W, H))
    gd = ImageDraw.Draw(grad)
    for yy in range(H):
        t = yy / (H - 1)
        gd.line((0, yy, W, yy), fill=tuple(int(BG_TOP[i] + (BG_BOTTOM[i] - BG_TOP[i]) * t) for i in range(3)))
    board = grad.convert("RGBA")

    glow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    gdr = ImageDraw.Draw(glow)
    gdr.ellipse((120, 100, 1150, 1000), fill=(255, 190, 30, 30))
    gdr.ellipse((1250, 200, 2280, 1250), fill=(60, 190, 255, 28))
    board = Image.alpha_composite(board, glow.filter(ImageFilter.GaussianBlur(160)))
    lines = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ld = ImageDraw.Draw(lines)
    for xx in range(-H, W + H, 74):
        ld.line((xx, 0, xx + H * 0.45, H), fill=(255, 255, 255, 5), width=2)
    for yy in range(0, H, 72):
        ld.line((0, yy, W, yy), fill=(255, 255, 255, 4), width=1)
    board = Image.alpha_composite(board, lines)

    draw_header(board)
    board = draw_lanes(board)

    margin_x, gap_x, gap_y = 40, 16, 14
    cols = 4
    cw = (W - margin_x * 2 - gap_x * (cols - 1)) // cols
    ch = 301
    top = 304
    for i, card in enumerate(CARDS):
        r, c = i // cols, i % cols
        cx = margin_x + c * (cw + gap_x)
        cy = top + r * (ch + gap_y)
        board = draw_card(board, cx, cy, cw, ch, card)
    # 16th cell: summary card.
    sx = margin_x + 3 * (cw + gap_x)
    sy = top + 3 * (ch + gap_y)
    board = draw_summary_card(board, sx, sy, cw, ch)

    draw = ImageDraw.Draw(board)
    f_foot = font(FONT_RUSSO, 13)
    draw.text((52, H - 32), "PLAN ONLY  •  NO SPRITE FRAMES  •  SEE docs/design/volt/attack_animation_plan.md FOR FULL POSE BRIEFS AND TIMING MATH",
              font=f_foot, fill=MUTED)
    draw.text((W - 52, H - 32), "NEON RIVALS // VOLT LIVE WIRE // ATTACK MAP v1.0", font=f_foot, fill=(124, 136, 178), anchor="ra")
    return board


def main() -> None:
    board = build()
    path = OUT / "attack_variation_map.png"
    board.convert("RGB").save(path, "PNG")
    print(f"{path.name}: {board.width}x{board.height} {path.stat().st_size} bytes")


if __name__ == "__main__":
    main()
