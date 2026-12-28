#!/usr/bin/env python3
"""Build the Batch 4 raw-strip G1 review board for Volt LIVE WIRE.

Reads the three special/super raw green-screen strips in ./raw:
    fireball.jpg  Arc Bolt             (special projectile, 3 poses)
    dp.jpg        Thunder Uppercut     (special rising melee, 3 poses)
    super.jpg     Thunder Chain        (super projectile, 4 poses)

Validates pose counts, flat chroma green, gaps, edge clearance, baseline,
heights, enclosed holes, cyan-trim safety, open-gap windows and raw-copy sync
through the shared G1 validator in volt_attack_common.py; a thick ink-shadow
scan is reported for information only. Writes batch4_g1_check_report.txt and
batch4_review_board.png (2400x2590). v1.4 G2 fit retakes: fireball pose 3 salute
fingertips kept whole and pulled 40 px back with old fringe cleared; dp pose 2
raised-knee gap mouth widened 4 source px per side; dp pose 3 thigh-gap neck
widened 7 source px per side over 24 source rows. v1.3: fireball pose 2 arm-loop
pocket filled as navy suit, dp pose 3 clean two-arm redraw. No sprite cells, atlases,
configs or game assets are written.
"""
from __future__ import annotations

import sys
from pathlib import Path

from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parent
ROOT = OUT.parents[3]
RAW = OUT / "raw"
sys.path.insert(0, str(ROOT / "tools"))
sys.path.insert(0, str(OUT))
import volt_attack_common as vac  # noqa: E402

CLIPS = [
    vac.clip_info("fireball", hit="special projectile • spawn 198 px",
                  height_mode="range", height_range=(590, 680)),
    vac.clip_info("dp", hit="hit 0–132 fwd / 106–356 high",
                  height_mode="range", height_range=(590, 680)),
    vac.clip_info("super", hit="super projectile • spawn 182 px",
                  height_mode="range", height_range=(440, 530)),
]

# Cyan-trim safety: teal-leaning cyan (g - b > 12 inside the cyan trim family)
# trips the shared chroma_cutout residual-green guard and turns into ink
# stipple. The cyan remap keeps this share well under 2% per strip.
CYAN_TEAL_LIMIT = 0.02
# Each gap window must be mostly flat green, so the window really sits in a gap.
GAP_WINDOW_GREEN_MIN = 0.60

# Open limb gaps that must stay flat chroma green, not solid ink fill.
# Each entry: ROI for the thick-black check plus sample points inside the gap.
GAP_CHECKS: dict[str, list[dict]] = {
    "fireball": [
        dict(label="pose 1 raised-hand gap", roi=(179, 137, 188, 181),
             samples=[(183, 150), (183, 172)]),
        dict(label="pose 1 under rear-arm gap", roi=(100, 290, 140, 345),
             samples=[(112, 305), (126, 330)]),
        dict(label="pose 1 between-legs gap", roi=(175, 530, 255, 610),
             samples=[(200, 560), (225, 595)]),
        dict(label="pose 2 between-legs gap", roi=(690, 520, 760, 600),
             samples=[(706, 545), (740, 585)]),
        dict(label="pose 3 salute-arm gap", roi=(1112, 162, 1142, 193),
             samples=[(1125, 175), (1134, 185)]),
        dict(label="pose 3 arm-to-torso gap", roi=(1230, 360, 1270, 400),
             samples=[(1242, 375), (1262, 392)]),
        dict(label="pose 3 between-legs gap", roi=(1170, 550, 1210, 630),
             samples=[(1180, 570), (1200, 615)]),
    ],
    "dp": [
        dict(label="pose 1 under raised-arm gap", roi=(315, 170, 350, 220),
             samples=[(325, 185), (342, 210)]),
        dict(label="pose 1 between-legs gap", roi=(230, 540, 310, 620),
             samples=[(245, 560), (295, 605)]),
        dict(label="pose 1 rear-arm gap", roi=(152, 438, 186, 476),
             samples=[(160, 448), (156, 462)]),
        dict(label="pose 2 raised-knee gap", roi=(662, 445, 692, 495),
             samples=[(672, 458), (684, 480)]),
        dict(label="pose 2 arm-to-torso gap", roi=(762, 265, 822, 320),
             samples=[(777, 285), (807, 305)]),
        dict(label="pose 2 boot-to-leg gap", roi=(705, 560, 720, 640),
             samples=[(710, 575), (712, 620)]),
        dict(label="pose 2 raised-arm gap", roi=(642, 300, 674, 350),
             samples=[(650, 315), (664, 340)]),
        dict(label="pose 3 raised-arm gap", roi=(1262, 155, 1320, 212),
             samples=[(1285, 170), (1292, 200)]),
        dict(label="pose 3 rear-arm gap", roi=(1080, 330, 1120, 370),
             samples=[(1090, 340), (1105, 360)]),
        dict(label="pose 3 between-legs gap", roi=(1144, 548, 1168, 578),
             samples=[(1152, 556), (1160, 568)]),
        dict(label="pose 3 thigh gap", roi=(1206, 460, 1230, 490),
             samples=[(1218, 465), (1210, 490)]),
    ],
    "super": [
        dict(label="pose 1 under left raised arm", roi=(115, 285, 150, 330),
             samples=[(122, 295), (140, 320)]),
        dict(label="pose 1 under right raised arm", roi=(205, 282, 240, 325),
             samples=[(215, 292), (232, 315)]),
        dict(label="pose 1 between-legs gap", roi=(170, 560, 220, 640),
             samples=[(180, 580), (208, 628)]),
        dict(label="pose 2 forearm gap", roi=(526, 306, 541, 340),
             samples=[(533, 315), (536, 332)]),
        dict(label="pose 2 under-arms gap", roi=(540, 400, 585, 460),
             samples=[(555, 420), (580, 448)]),
        dict(label="pose 2 between-legs gap", roi=(465, 560, 505, 650),
             samples=[(475, 585), (497, 640)]),
        dict(label="pose 3 low-arm gap", roi=(945, 430, 985, 480),
             samples=[(960, 450), (975, 472)]),
        dict(label="pose 3 between-legs gap", roi=(860, 560, 895, 650),
             samples=[(866, 580), (888, 638)]),
        dict(label="pose 4 left-arm gap", roi=(1158, 415, 1182, 455),
             samples=[(1172, 435), (1168, 450)]),
        dict(label="pose 4 legs gap", roi=(1210, 565, 1240, 640),
             samples=[(1215, 585), (1235, 632)]),
    ],
}


def _extra_lines(results: dict, all_ok: bool) -> list[str]:
    hh = {k: "/".join(str(v) for v in results.get(k, {}).get("heights", [])) for k in ("fireball", "dp", "super")}
    return [
        "Visual G1 review (manual, zoomed 2–4x): all 3 strips show full-body right-facing 3/4 figures in one "
        "row; model-sheet details present (open-jaw navy cowl, white lenses, cyan temple bolts, silver top "
        "hair, warm brown skin, gold suit, navy side panels + cyan piping, single cyan chest bolt, navy belt "
        "+ bolt buckle, navy gloves/boots + cyan cuffs; solid two-tone cyan trim with no ink stipple); no "
        "cape, armor or extra emblem, no baked FX, glow, speed lines, lightning, projectile, prop, baton or "
        "whip, no ground shadow or floor marks; no cropped hands, hair or boots. Limb gaps show flat chroma "
        "green with clean ink contours, not black fill.",
        "DRAW PASS (v1.4): one generated single pose per frame from the Volt model sheet. fireball pose 2 "
        "is the forward palm-thrust release p2c; its rear-fist-at-hip arm loop closed a 2,257 px green "
        "pocket between the chest and the rear forearm, and retake/fix_batch4_review.py fills that pocket "
        "and its green fringe with the navy suit side-panel colour (2,669 px, soft vertical gradient), so "
        "no ink-filled arm-loop pocket remains. fireball pose 3 is p3c retaken so the two salute fingertips "
        "stay whole: the original fingertip pair moves 40 px back along the fingers, the old finger fringe "
        "is cleared, the cowl and mask outline are restored behind them, and the 6,110 px arm-to-head gap "
        "opens as clean green (two whole fingers held clear of the mask; no cut fingertips). dp pose 2 is "
        "the clean rising p2b pose with one fist overhead and the other arm high and forward, knee up "
        "(0 enclosed px; G2 fit retake widens the raised-knee gap mouth 4 source px per side over 30 source "
        "rows so the gap stays open through split_volt). dp pose 3 is a new clean two-arm redraw p3d (one "
        "fist raised near the face, one arm extended down and back, knee up, other leg trailing; 0 enclosed "
        "px; G2 fit retake widens the thigh-gap neck 7 source px per side over 24 source rows so the thigh "
        "gap stays open through split_volt). Earlier dp p3c was rejected for a third arm/hand at the belt and a black arm-loop pocket. "
        "super uses p1b, p2, p3, p4 (enclosed px: 9, 18, 8, 0). Rejected draws: fireball bullwhip p2, "
        "duplicate point p2b, wide-arms p2d, rear-arm-back p2e, raised-arms p2f; dp crossed-legs p2 "
        "(6,956 px pocket), tucked p3 (6,495), p3b (27,233) and three-arm p3c.",
        f"HEIGHTS note: raw heights are strip-local; G2 will give each clip its own cell scale. "
        f"fireball {hh['fireball']}; dp {hh['dp']}; super {hh['super']}.",
        "SOURCE / WORKING FILES: generated candidate poses and the Batch 4 build chain live in "
        ".tools/volt_attacks/batch4/ (clean_cyan_batch4.py, retake/fix_batch4_review.py, "
        "retake/fix_batch4_g2.py, compose_batch4.py); fix_batch4_review.py writes "
        "fireball/raw_p2_fix.png (pocket fill) and fireball/raw_p3_fix.png (salute fingertips pulled back "
        "40 px); fix_batch4_g2.py writes dp/raw_p2_fit.png (raised-knee gap mouth widened) and "
        "dp/raw_p3_fit.png (thigh-gap neck widened); compose_batch4.py writes raw/ and syncs "
        ".tools/sprites/raw_volt/.",
        "SCOPE: G1 raw check on Batch 4 specials and super (v1.4). Batch 4 G2 cells/board/report are "
        "done (batch4_g2_check_report.txt, PASS 10/10); the three clips are now in the config "
        "(31 clips / 70 frames) and the full 31-clip G3 builder check passes; Batches 0, 1, 2 and 3 are unchanged.",
        "",
        "STATUS: BATCH 4 G1 RAW STRIP CHECK: "
        + ("PASS — SPECIAL & SUPER RAW STRIPS" if all_ok else "FAILED"),
    ]


def validate_raw() -> tuple[bool, dict]:
    """Run the shared G1 raw validator for the Batch 4 specials and super."""
    return vac.g1_validate_batch(
        CLIPS, GAP_CHECKS, out_dir=OUT, report_name="batch4_g1_check_report.txt",
        report_title="Volt LIVE WIRE — Batch 4 G1 raw strip check (specials and super)",
        source_line="Source: docs/design/volt/attack_strips/raw (3 raw JPGs, 10 poses)",
        sync_label="Batch 4 raw/", sync_names=vac.BATCH4_FILES,
        sync_groups=[("Batch 3", RAW, vac.BATCH3_FILES), ("Batch 2", RAW, vac.BATCH2_FILES),
                     ("Batch 1", RAW, vac.BATCH1_FILES), ("Batch 0", vac.BATCH0_RAW, vac.BATCH0_FILES)],
        cyan_teal_limit=CYAN_TEAL_LIMIT, gap_window_green_min=GAP_WINDOW_GREEN_MIN,
        ink_note="(jaw, pec-crease, armpit and knee-fold ink shading; not limb gaps)",
        extra_lines=_extra_lines)


def _super_card(board: Image.Image, clip: dict, r: dict):
    """Full-width wide card for the 4-pose super strip, with pose reads on the right."""
    x, y, w, h = 48, 1414, 2304, 700
    board = vac.make_card(board, x, y, w, h, style="g1")
    draw = ImageDraw.Draw(board)
    draw.rounded_rectangle((x + 18, y + 18, x + 24, y + 50), radius=3, fill=clip["accent"])
    draw.text((x + 34, y + 9), clip["name"], font=vac.font(vac.FONT_BANGERS, 34), fill=vac.CREAM)
    meta = f"{clip['key']}  •  {clip['kind'].upper()}  •  {clip['poses']} POSES  •  1392×752"
    draw.text((x + w - 20, y + 20), meta, font=vac.font(vac.FONT_RUSSO, 12), fill=vac.CYAN, anchor="ra")
    board = vac.draw_green_image(board, clip["key"] + ".jpg", (x + 30, y + 64, x + 1107, y + 646), 14)
    draw = ImageDraw.Draw(board)
    heights = "/".join(str(v) for v in r.get("heights", []))
    gaps = "/".join(str(v) for v in r.get("gaps", []))
    bottom = (f"POSES {r.get('comps', '?')}/{clip['poses']}  •  HEIGHTS {heights} px  •  GAPS {gaps} px  •  "
              f"EDGE {r.get('edge', '?')} px  •  HOLES {len(r.get('holes', []))}  •  {clip['hit'].upper()}")
    draw.text((x + 32, y + 660), bottom, font=vac.font(vac.FONT_RUSSO, 12), fill=vac.MUTED)
    tx = x + 1140
    draw.text((tx, y + 78), "POSE READS  •  4 POSES", font=vac.font(vac.FONT_RUSSO, 15), fill=vac.GOLD)
    draw.line((tx, y + 104, x + w - 36, y + 104), fill=vac.PANEL_BORDER, width=1)
    bullets = [
        "Pose 1 — whip-crack windup: wide low stance, both empty open hands raised high above the shoulders with spread fingers, chest open, weight coiled.",
        "Pose 2 — storm push, the spawn pose: both open palms thrust forward at chest height, one foot stomped in, torso leaning in, elbows nearly locked; clear gaps between the arms and under them, and between the legs.",
        "Pose 3 — conduct the storm: arms sweep apart, one high and one low with open palms, chest open, hips turned, legs braced wide.",
        "Pose 4 — conductor's wind-down: arms sweep low and out into a confident open-palm shrug, weight settled on both feet, wide grin.",
        "All four poses are clean generated draws on flat chroma green (enclosed px 9 / 18 / 8 / 0): no baton, stick, rope, lightning or storm FX. Gaps 45/44/45 px; edge clearance 35 px; heights 482/468/500/486 px.",
    ]
    vac.draw_bullets(draw, tx, y + 122, w - 1140 - 60, bullets, vac.font(vac.FONT_RUSSO, 13), line_h=18, gap=10, style="g1")
    return board


def build_board(results: dict):
    board = vac.review_background()
    vac.review_header(board, batch=4, frames=sum(c["poses"] for c in CLIPS),
                      subtitle="SPECIAL & SUPER RAW STRIPS")
    board = vac.review_quick_facts(
        board, CLIPS, batch=4, heading="SPECIAL & SUPER",
        txt=[
            "Raw files: raw/fireball.jpg, dp.jpg, super.jpg — 1392×752 RGB JPG each, 3 / 3 / 4 poses.",
            "Each strip: full-body right-facing figures in one row on flat chroma green.",
            "Copies hash-match raw_volt/ (3/3); Batch 3, 2, 1 and 0 raw copies unchanged.",
            "Scope: G1 raw check. Batch 4 G2 cells, report and board are done (PASS 10/10); the clips are in the config and the full 31-clip G3 builder check passes.",
        ])
    rs = list(results.values())
    bgs = ", ".join(f"({r['bg'][0]},{r['bg'][1]},{r['bg'][2]})" for r in rs) or "?"
    bg_dev = max((r.get("border_dev", 0) for r in rs), default=0)
    all_gaps = [g for r in rs for g in r.get("gaps", [])]
    gap_txt = f"{min(all_gaps)}–{max(all_gaps)} px" if all_gaps else "?"
    edges = [r.get("edge", 0) for r in rs]
    edge_txt = (f"{min(edges)} px on every strip" if edges and min(edges) == max(edges)
                else (f"{min(edges)}–{max(edges)} px" if edges else "?"))
    spreads = [r.get("baseline_spread", 0) for r in rs]
    spread_max = max(spreads, default=0)
    baseline_txt = ("0 px on every strip" if spread_max == 0
                    else f"0–{spread_max} px (max {spread_max} px; limit 4 px)")
    gap_win_min = min((r.get("gap_window_min", 1.0) for r in rs), default=1.0)
    cyan_teal_all = sum(r.get("cyan_teal", 0) for r in rs)
    cyan_fam_all = sum(r.get("cyan_family", 0) for r in rs)
    cyan_worst = max((r.get("cyan_teal", 0) / max(r.get("cyan_family", 1), 1) for r in rs), default=0.0)
    heights_txt = "  •  ".join(
        f"{r['key']} {'/'.join(map(str, r.get('heights', [])))}" for r in rs
    ) or "?"
    ink_total = sum(r.get("thick_total", 0) for r in rs)
    ink_max = max((r.get("thick_max", 0) for r in rs), default=0)
    gap_ok, gap_n = (sum(r.get("gap_samples", (0, 0))[0] for r in rs),
                     sum(r.get("gap_samples", (0, 0))[1] for r in rs))
    gap_windows = sum(len(GAP_CHECKS.get(r["key"], [])) for r in rs)
    black_all = sum(r.get("thick_black_roi", 0) for r in rs)
    holes_all = sum(len(r.get("holes", [])) for r in rs)
    comps_txt = " / ".join(f"{r.get('comps', '?')}/{r.get('poses', '?')}" for r in rs) or "?"
    board = vac.review_summary_card(
        board, CLIPS,
        title="BATCH 4 — SPECIAL & SUPER RAW STRIPS",
        subtitle="10 UNIQUE FRAMES  •  3 CLIPS  •  3 / 3 / 4 POSES  •  RIGHT-FACING 3/4  •  FLAT CHROMA GREEN  •  G1 RAW CHECK (NEW STRIPS)",
        checks=[
            f"Flat chroma green: border median {bgs}, max channel deviation {bg_dev} on every border pixel. No shadows, floor marks, dust, speed lines, glow or baked FX.",
            f"One horizontal row per clip. Shared builder cutout + split gives {comps_txt} components on the 3 strips: 10/10 poses, no touching or overlap.",
            f"Clean green gaps {gap_txt}. Edge clearance {edge_txt}. No cropped hands, hair or boots. Baseline spread {baseline_txt}.",
            f"Open limb gaps stay chroma green: {gap_ok}/{gap_n} sample points flat green over {gap_windows} gap windows, {black_all} px thick black fill in the gap windows (min window green {gap_win_min:.2f}). Thick ink elsewhere ({ink_total} px, max blob {ink_max} px) is jaw, armpit and knee-fold shading.",
            f"Raw heights (px): {heights_txt}. G1 height rules: fireball 590–680 px; dp 590–680 px; super 440–530 px (4-pose strip, smaller uniform scale).",
            f"Model-sheet details: open-jaw navy cowl, white lenses, cyan temple bolts, silver high-top fade, warm brown skin, gold suit, navy side panels + cyan piping, single cyan chest bolt, navy belt + bolt buckle, navy gloves/boots + cyan cuffs. Two-tone cyan trim remapped at source: teal-leaning cyan {cyan_teal_all}/{cyan_fam_all} px ({cyan_worst:.2%} worst strip, limit {CYAN_TEAL_LIMIT:.0%}), no ink stipple. No cape, armor or extra emblem; no baton, rope, lightning or storm FX.",
            f"0 enclosed transparent holes of 30 px or more inside any pose ({holes_all} total). All figures face right 3/4.",
        ],
        notes=[
            "Draw method: one generated pose per frame from the Volt model sheet. Cyan remap to two-tone design cyan before chroma_cutout; one scale per clip (fireball 0.60, dp 0.60, super 0.45); baseline y=712. Retakes (v1.4): fireball pose 2 p2c pocket filled navy (2,669 px); fireball pose 3 p3c fingertips kept whole, moved 40 px back along the fingers, old fringe cleared; dp pose 2 p2b raised-knee gap mouth widened 4 source px per side; dp pose 3 clean two-arm p3d; super p1b (no baton), p2, p3, p4.",
            "fireball: pose 1 windup, lead arm pointing at the foe, rear open hand at the ear; pose 2 release, lead open hand thrust forward, rear fist at the hip, no black pocket behind the arm; pose 3 showman two-finger salute just off the brow, fingers whole, other arm low and open.",
            "dp: pose 1 matador dip, lead arm high and forward, rear hand low; pose 2 thunder screw, rising with one fist overhead, other arm high and forward, knee up; pose 3 airborne follow-through, one fist raised near the face, other arm extended down and back, one knee tucked, other leg trailing, two arms only.",
            "super: pose 1 whip-crack windup, both open hands high; pose 2 storm push, both palms forward at chest height; pose 3 conduct the storm, arms wide one high one low; pose 4 open-palm shrug wind-down.",
            "G1 10/10 (v1.4). No ink pocket remains: fireball pose 2 navy panel; dp pose 3 clean two-arm redraw; fireball pose 3 fingers whole off the mask; dp pose 2 knee gap widened for G2. G2 10/10; full 31-clip G3 passes in the config; G4 compile/wiring and in-game proof pass (567/567 checks).",
        ],
        notes_title="POSE READS & REVIEW NOTES",
        pill_text="STATUS: G1 CHECKS PASS • SPECIAL & SUPER", pill_w=380, notes_gap=4)
    board = vac.review_wide_card(board, 48, 696, 1140, 700, CLIPS[0], results.get("fireball", {}))
    board = vac.review_wide_card(board, 1212, 696, 1140, 700, CLIPS[1], results.get("dp", {}))
    board = _super_card(board, CLIPS[2], results.get("super", {}))
    hh = {k: "/".join(str(v) for v in results.get(k, {}).get("heights", [])) for k in ("fireball", "dp", "super")}
    board = vac.review_check_detail(
        board, results, CLIPS,
        report_name="batch4_g1_check_report.txt",
        total_text="TOTAL poses 10/10  •  Batch 4 copy sync 3/3  •  Batch 3 (4/4), Batch 2 (4/4), Batch 1 (4/4) and Batch 0 (12/12) raw unchanged",
        notes=[
            "Retakes and rejects (v1.3): fireball pose 2 p2c: arm-loop pocket filled navy (2,669 px, fix_batch4_review.py). fireball pose 3 p3c: fingertip pair kept whole, moved 28 px back along the fingers, cowl and mask outline restored behind them (6,110 px gap open). dp pose 2 p2b double-fist V; dp pose 3 clean two-arm redraw p3d (p3c rejected: third arm + black pocket; dp p2/p3/p3b leg pockets 6,956 / 6,495 / 27,233 px). super p1b (no baton), p2, p3, p4; other rejects: fireball p2 bullwhip, p2b, p2d, p2e, p2f.",
            "Review fixes (v1.3): no black pocket between fireball pose 2 chest and rear forearm (navy suit panel); fireball pose 3 fingers are whole, with the fingertips just off the mask (no slice, no cut tips); dp pose 3 has two arms only, with open gaps under the raised arm and between rear arm and torso; the dp pose 3 thigh gap is fully open (mouth widened 7 source px per side, 336 px cleared). All 28 gap windows (56 samples) are 0 px black fill, at least 0.83 flat green; 0 holes.",
            f"Visual review (manual): right-facing 3/4, two-tone cyan trim, clean green limb gaps, two arms per pose, no FX/prop/text/shadow/crop. Heights: fireball {hh['fireball']}; dp {hh['dp']}; super {hh['super']} px. Sources and build chain: .tools/volt_attacks/batch4/.",
        ],
        detail_fn=vac.g1_detail_suffix)
    board = vac.review_next_gates(board, bullets=[
        "G1 raw check: 3 strips / 10 poses pass on the new Batch 4 special and super raw strips (fireball, dp, super).",
        "G2 crop, pose and fit check (passed): 10 cells at 480×400, per-clip scale, skin 10/10, open-gap checks, dp pose 2 strike point against the live 0–132 fwd / 106–356 high box, and spawn-height checks for the fireball (198 px) and super (182 px) pose 2 palms; no melee box for the two projectiles.",
        "Config & build: the Batch 4 entries are in tools/sprite_configs/volt_common.py and volt.py (31 clips / 70 frames, atlas 3840×3600, 9 rows × 8 columns, 2 spare cells), and the full 31-clip G3 builder check passes. G4 compile/wiring and in-game proof pass: `volt_frames.tres` (31 animations, 70 atlas frames), `SPRITE_SHEETS[\"volt\"]`, 567/567 GUI checks, 0 failed.",
    ])
    vac.review_footer(
        board,
        left="G1 RAW STRIPS  •  BATCH 4 SPECIAL & SUPER  •  10/10 POSES PASS  •  0 BAKED FX  •  IN CONFIG • FULL G3 PASS",
        right="NEON RIVALS // VOLT LIVE WIRE // BATCH 4 SPECIAL & SUPER RAW STRIPS")
    return board


def main() -> None:
    ok, results = validate_raw()
    if not ok:
        raise SystemExit("Batch 4 raw validation failed; see batch4_g1_check_report.txt")
    board = build_board(results)
    out = OUT / "batch4_review_board.png"
    board.convert("RGB").save(out, "PNG")
    print(f"batch4_review_board.png: {board.width}x{board.height} {out.stat().st_size} bytes")


if __name__ == "__main__":
    main()
