#!/usr/bin/env python3
"""Build the Batch 2 raw-strip G1 review board for Volt LIVE WIRE.

Reads the four grounded-normal raw green-screen strips in ./raw:
    lk.jpg   Switch-Step Snap         (standing LK, 3 poses)
    clp.jpg  Low Buzzer               (crouch LP, 3 poses)
    chp.jpg  Thunder-Screw Uppercut   (crouch HP grounded, 3 poses)
    clk.jpg  Toe-Tap Flick            (crouch LK, 3 poses)

Validates pose counts, flat chroma green, gaps, edge clearance, baseline,
heights, enclosed holes, cyan-trim safety, open-gap windows and raw-copy sync
with the shared sprite builder helpers; a thick ink-shadow scan is reported for
information only. Shared drawing, metrics and raw-sync helpers live in
volt_attack_common.py. Writes batch2_g1_check_report.txt and
batch2_review_board.png (2400x2590). Run on the post-G2 raw strips (lk pose 2
leg warp, chp pose 2 gap-mouth retake). No sprite cells, atlases, configs or
game assets are written.
"""
from __future__ import annotations

import sys
from pathlib import Path

OUT = Path(__file__).resolve().parent
ROOT = OUT.parents[3]
RAW = OUT / "raw"
sys.path.insert(0, str(ROOT / "tools"))
sys.path.insert(0, str(OUT))
import volt_attack_common as vac  # noqa: E402

CLIPS = [
    vac.clip_info("lk", hit=vac.hit_zone("lk"), height_mode="span", height_limit=40,
                  height_note="standing kick, span <= 40 px"),
    vac.clip_info("clp", hit=vac.hit_zone("clp"), height_mode="range", height_range=(450, 700),
                  height_note="crouch, each pose 450-700 px"),
    vac.clip_info("chp", hit=vac.hit_zone("chp"), height_mode="range", height_range=(550, 700),
                  height_note="grounded coil/rise/settle, each pose 550-700 px"),
    vac.clip_info("clk", hit=vac.hit_zone("clk"), height_mode="span", height_limit=40,
                  height_note="crouch bounce, span <= 40 px"),
]

# Cyan-trim safety: teal-leaning cyan (g - b > 12 inside the cyan trim family)
# trips the shared chroma_cutout residual-green guard and turns into ink
# stipple. The cyan remap keeps this share at 0.2% or less per strip.
CYAN_TEAL_LIMIT = 0.02
# Each gap window must be mostly flat green, so the window really sits in a gap.
GAP_WINDOW_GREEN_MIN = 0.60

# Open limb gaps that must stay flat chroma green, not solid ink fill.
# Each entry: ROI for the thick-black check plus sample points inside the gap.
GAP_CHECKS: dict[str, list[dict]] = {
    "lk": [
        dict(label="pose 1 raised-leg gap", roi=(146, 458, 166, 484),
             samples=[(155, 470)]),
        dict(label="pose 2 under-kick gap", roi=(660, 405, 780, 440),
             samples=[(680, 420), (700, 420), (720, 430), (760, 400)]),
        dict(label="pose 3 between-legs gap", roi=(1172, 502, 1212, 538),
             samples=[(1190, 520), (1180, 512)]),
    ],
    "clp": [
        dict(label="pose 1 rear-arm gap", roi=(128, 383, 172, 417),
             samples=[(150, 395), (135, 402)]),
        dict(label="pose 2 punch-arm gap", roi=(740, 382, 785, 418),
             samples=[(760, 400), (775, 392)]),
        dict(label="pose 2 rear-arm gap", roi=(520, 415, 560, 448),
             samples=[(540, 430)]),
        dict(label="pose 3 lead-arm gap", roi=(1013, 425, 1057, 478),
             samples=[(1030, 440), (1040, 460)]),
    ],
    "chp": [
        dict(label="pose 1 arm-to-leg gap", roi=(222, 546, 244, 572),
             samples=[(231, 554), (240, 565)]),
        dict(label="pose 1 between-legs gap", roi=(193, 582, 235, 613),
             samples=[(202, 588), (220, 599), (231, 607)]),
        dict(label="pose 2 under-nose gap", roi=(856, 178, 866, 188),
             samples=[(860, 182)]),
        dict(label="pose 2 fist-to-chin gap", roi=(846, 198, 854, 208),
             samples=[(849, 202), (850, 206)]),
        dict(label="pose 2 arm-to-chest gap", roi=(840, 240, 852, 262),
             samples=[(846, 246), (846, 252), (848, 258)]),
        dict(label="pose 3 between-legs gap", roi=(1128, 500, 1174, 544),
             samples=[(1150, 520)]),
    ],
    "clk": [
        dict(label="pose 1 under-boot gap", roi=(150, 570, 170, 592),
             samples=[(160, 580)]),
        dict(label="pose 2 arm-to-leg gap", roi=(788, 352, 840, 386),
             samples=[(800, 370), (820, 360)]),
        dict(label="pose 3 between-legs gap", roi=(1148, 508, 1172, 534),
             samples=[(1160, 520)]),
    ],
}


def _extra_lines(results: dict, all_ok: bool) -> list[str]:
    hh = {k: "/".join(str(v) for v in results.get(k, {}).get("heights", [])) for k in ("lk", "clp", "chp", "clk")}
    return [
        "G1 RETAKE PASS (v1.2): chp pose 1 extra third glove under the rear thigh removed (two arms "
        "remain, open between-legs gap); lk pose 2 and clp pose 3 open gloves redrawn to show 5 digits "
        "(thumb + 4 fingers); clk pose 1 lead shoulder and bent arm redrawn (side bump removed); chp "
        "pose 2 redrawn as a grounded boxing uppercut (forward lunge with rear leg drive, bent punching "
        "arm raises the fist to chin height in front of the face, lead fist pulled down to the hip, open "
        "green gaps at the fist-to-chin and arm-to-chest).",
        "Visual G1 review (manual, zoomed 2–4x): all 4 strips show 3 full-body right-facing 3/4 figures "
        "in one row; model-sheet details present (open-jaw navy cowl, white lenses, cyan temple bolts, "
        "silver top hair, warm brown skin, gold suit, navy side panels + cyan piping, single cyan chest "
        "bolt, navy belt + bolt buckle, navy gloves/boots + cyan cuffs; solid two-tone cyan trim with no "
        "ink stipple); no cape, armor or extra emblem, no baked FX, glow, speed lines, dust, ground shadow "
        "or floor marks; no cropped "
        "hands, hair or boots. Limb gaps show flat chroma green with clean ink contours, not black fill.",
        f"HEIGHTS note: raw heights are strip-local; G2 gives each clip its own scale. "
        f"lk standing kick {hh['lk']} (kick pose lower than the two standing guards); "
        f"clp rises to pose 3 ({hh['clp']}); chp coil/uppercut/settle ({hh['chp']}); "
        f"clk steady crouch bounce ({hh['clk']}).",
        "G2 RETAKES (v1.3): lk pose 2 lifted leg swung down 10 deg about the hip and tucked 0.78x "
        "(polar warp; torso, arms and support leg unchanged); chp pose 2 raised arm moved 10 px further "
        "right and down at the source (24 px right / 18 px down from the generated pose) so the under-nose "
        "gap mouth clears the pocket seal. Sources and scripts in .tools/volt_attacks/batch2/g2/retake/.",
        "G2 RESULT (v1.3): 12/12 cells pass at 480x400, ground y=386, anchor x=170 (max error 0.50 px), "
        "0 overflow / border cuts / holes, live hitboxes 4/4 with the pose 2 strike point inside each box "
        "(lk 85% boot, clp 99% glove, chp 34% glove top, clk 62% boot), skin 12/12, open-gap checks 6/6. "
        "See batch2_g2_review_board.png and batch2_g2_check_report.txt.",
        "G2 WATCH NOTES (after G2 retakes): lk pose 2 boot toe sits inside the live 54-174 fwd / 192-242 high "
        "box (85% of boot px; the lower heel hangs 10 px below the box bottom y194); lk pose 1 lead hand is a "
        "low glove fist (not open); lk pose 3 is a wide staggered landing (not a tight cross-step); clk pose 1 "
        "keeps the lifted rear boot tucked under the body. clp pose 2 glove is 99% inside the 48-150 fwd / "
        "210-256 high box. chp pose 2 is a grounded uppercut with a rear leg drive; the top of the uppercut "
        "fist sits 15 px inside the box bottom line y96 (34% of glove px in the 42-144 fwd / 290-480 high box; "
        "the box top y-94 is above the cell). clk pose 2 toe edge sits inside the 46-162 fwd / 118-174 high box "
        "(62% of boot px in box; the heel hangs 26 px below the box bottom y268).",
        "SCOPE: G1 raw check on the post-G2 raw strips. Batch 2 is now in the sprite config "
        "tools/sprite_configs/volt.py: Batch 2 G2 cells are in g2/cells and the Batch 0 + 1 + 2 G3 builder "
        "check passes 48/48 cells (24 clips, 48 frames, atlas 3840x2400, 0 spare cells). G4 compile/wiring done (31 clips, 567/567 checks). "
        "Batches 0 and 1 are unchanged.",
        "",
        "STATUS: BATCH 2 G1 RAW STRIP CHECK: " + ("PASS — POST-G2 STRIPS RE-CHECKED" if all_ok else "FAILED"),
    ]


def validate_raw() -> tuple[bool, dict]:
    """Run the shared G1 raw validator for the Batch 2 grounded normals."""
    return vac.g1_validate_batch(
        CLIPS, GAP_CHECKS, out_dir=OUT, report_name="batch2_g1_check_report.txt",
        report_title="Volt LIVE WIRE — Batch 2 G1 raw strip check (grounded normals)",
        source_line="Source: docs/design/volt/attack_strips/raw (4 raw JPGs, 12 poses)",
        sync_label="Batch 2 raw/", sync_names=vac.BATCH2_FILES,
        sync_groups=[("Batch 1", RAW, vac.BATCH1_FILES), ("Batch 0", vac.BATCH0_RAW, vac.BATCH0_FILES)],
        cyan_teal_limit=CYAN_TEAL_LIMIT, gap_window_green_min=GAP_WINDOW_GREEN_MIN,
        ink_note="(jaw, pec-crease and armpit ink shading; not limb gaps)",
        extra_lines=_extra_lines)


def build_board(results: dict):
    board = vac.review_background()
    vac.review_header(board, batch=2, frames=sum(c["poses"] for c in CLIPS),
                      subtitle="GROUNDED NORMAL RAW STRIPS")
    board = vac.review_quick_facts(
        board, CLIPS, batch=2, heading="GROUNDED NORMALS",
        txt=[
            "Raw files: raw/lk.jpg, raw/clp.jpg, raw/chp.jpg, raw/clk.jpg — 1392×752 RGB JPG each.",
            "Each strip: 3 full-body right-facing figures in one row on flat chroma green.",
            "Review copies hash-match .tools/sprites/raw_volt/ (4/4). Batch 0 raw copies 12/12 and Batch 1 raw copies 4/4 unchanged.",
            "Scope: post-G2 G1 raw check (lk pose 2 leg warp, chp pose 2 gap mouth). G2 board: batch2_g2_review_board.png; config: tools/sprite_configs/volt.py; G4 compile/wiring done.",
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
    black_all = sum(r.get("thick_black_roi", 0) for r in rs)
    holes_all = sum(len(r.get("holes", [])) for r in rs)
    board = vac.review_summary_card(
        board, CLIPS,
        title="BATCH 2 — GROUNDED NORMAL RAW STRIPS",
        subtitle="12 UNIQUE FRAMES  •  4 CLIPS  •  3 POSES EACH  •  RIGHT-FACING 3/4  •  FLAT CHROMA GREEN  •  G1 RAW CHECK (POST-G2 STRIPS)",
        checks=[
            f"Flat chroma green: border median {bgs}, max channel deviation {bg_dev} on every border pixel. No shadows, floor marks, dust, speed lines, glow or baked FX.",
            "One horizontal row per clip. Shared builder cutout + split gives 3/3 components on all 4 strips: 12/12 poses, no touching or overlap.",
            f"Clean green gaps {gap_txt}. Edge clearance {edge_txt}. No cropped hands, hair or boots. Baseline spread {baseline_txt}.",
            f"Open limb gaps stay chroma green: {gap_ok}/{gap_n} sample points flat green, {black_all} px thick black fill in the gap windows (window green >= {gap_win_min:.2f}). Thick near-black ink elsewhere ({ink_total} px, max blob {ink_max} px) is jaw, pec-crease and armpit shading.",
            f"Raw heights (px): {heights_txt}. G1 height rules: lk span <= 40 px; clp 450–700 px; chp 550–700 px; clk span <= 40 px.",
            f"Model-sheet details: open-jaw navy cowl, white lenses, cyan temple bolts, silver high-top fade, warm brown skin, gold suit, navy side panels + cyan piping, single cyan chest bolt, navy belt + bolt buckle, navy gloves/boots + cyan cuffs. Two-tone cyan trim remapped at source: teal-leaning cyan {cyan_teal_all}/{cyan_fam_all} px ({cyan_worst:.2%} worst strip, limit {CYAN_TEAL_LIMIT:.0%}), no ink stipple. No cape, armor or extra emblem.",
            f"0 enclosed transparent holes of 30 px or more inside any pose ({holes_all} total). All figures face right 3/4.",
        ],
        notes=[
            "Draw method: one generated pose per frame from the Volt model sheet. Retake pass (v1.2): chp pose 1 extra third glove removed; lk pose 2 + clp pose 3 five-digit open gloves; clk pose 1 shoulder/arm; chp pose 2 uppercut. G2 fit retakes (v1.3): lk pose 2 leg swung down 10° and tucked 0.78×; chp pose 2 arm +10 px right/+10 px down. Cyan trim remapped to two-tone design cyan before chroma_cutout; one scale per clip on green (80,205,43); baseline y=712.",
            "lk: pose 1 heel-pop switch, lead knee up, rear fist high, lead fist low; pose 2 straight snap kick, rear fist high, spread five-digit lead glove; pose 3 staggered landing, high guard, clear gap between the legs.",
            "clp: pose 1 sprinter duck, rear arm swept straight back; pose 2 low lead-hand snap, counter-arm back; pose 3 shrug-up crouch guard, rear fist forward, open five-digit lead glove.",
            "chp: pose 1 deep grounded coil, near arm across the body (fist at chest), far glove low on the front knee; pose 2 grounded uppercut: forward lunge, rear leg drive, bent arm lifts the fist to chin height, lead fist at the hip, open gaps; pose 3 wide-stance snap-back guard.",
            "clk: pose 1 crouch load, rear boot tucked, front boot planted, rear fist high, lead fist at the chest; pose 2 low toe-poke flick, spread open arms; pose 3 light bounce back to crouch guard.",
            "Limb gaps are flat green with clean ink contours (chp pose 1 between-legs gap; pose 2 three gaps); 0 px thick black fill. No baked FX or text. G2: batch2_g2_review_board.png (12/12 cells, 4/4 hitboxes, 6/6 gap checks); Batch 2 in config; G4 wired.",
        ],
        notes_title="POSE READS & REVIEW NOTES",
        pill_text="STATUS: G1 CHECKS PASS • POST-G2 STRIPS", pill_w=380, notes_gap=4)
    board = vac.review_wide_card(board, 48, 696, 1140, 700, CLIPS[0], results.get("lk", {}))
    board = vac.review_wide_card(board, 1212, 696, 1140, 700, CLIPS[1], results.get("clp", {}))
    board = vac.review_wide_card(board, 48, 1414, 1140, 700, CLIPS[2], results.get("chp", {}))
    board = vac.review_wide_card(board, 1212, 1414, 1140, 700, CLIPS[3], results.get("clk", {}))
    hh = {k: "/".join(str(v) for v in results.get(k, {}).get("heights", [])) for k in ("lk", "clp", "chp", "clk")}
    board = vac.review_check_detail(
        board, results, CLIPS,
        report_name="batch2_g1_check_report.txt",
        total_text="TOTAL poses 12/12  •  Batch 2 copy sync 4/4  •  Batch 1 raw 4/4 and Batch 0 raw 12/12 unchanged",
        notes=[
            "G1 retake pass (v1.2): chp pose 1 extra third glove removed (two arms, open between-legs gap); lk pose 2 + clp pose 3 open gloves redrawn to 5 digits (thumb + 4 fingers); clk pose 1 lead shoulder/arm redrawn (bump removed); chp pose 2 redrawn as a grounded boxing uppercut.",
            "G2 fit retakes (v1.3): lk pose 2 lifted leg swung down 10° about the hip and tucked 0.78× (polar warp; torso, arms and support leg unchanged); chp pose 2 raised arm moved 24 px right / 18 px down from the generated pose (under-nose gap mouth clears the pocket seal). Raw strips rebuilt; G1 re-check passes 12/12.",
            "Visual review (manual): right-facing 3/4, model-sheet details, solid two-tone cyan trim, clean green limb gaps with no filled gap, no baked FX, no ground shadow or floor marks, no crop, no touching.",
            f"Raw heights are strip-local: lk {hh['lk']}; clp {hh['clp']}; chp {hh['chp']}; clk {hh['clk']}. G2 fit gives each clip its own cell scale: lk 350/652, clp 330/612, chp 370/637, clk 330/631.",
        ],
        detail_fn=vac.g1_detail_suffix)
    board = vac.review_next_gates(board, bullets=[
        "G1 raw check (post-G2 strips): 4 strips / 12 poses pass on the rebuilt raw strips (lk pose 2 leg warp, chp pose 2 gap mouth).",
        "G2: 12/12 cells pass at 480×400, ground y=386, anchor x=170 (max error 0.50 px), live hitboxes 4/4 (pose 2 strike point inside each box), skin 12/12, open-gap checks 6/6. See batch2_g2_review_board.png.",
        "Config: Batch 2 is in tools/sprite_configs/volt.py; the Batch 0 + 1 + 2 G3 builder check passed at this milestone (48/48 cells, 24 clips, 48 frames, atlas 3840×2400). Since then: Batches 3–4 joined the config, the full 31-clip G3 gate passes (70 frames, 3840×3600), and G4 compile/wiring/in-game proof pass (567/567 checks).",
    ])
    vac.review_footer(
        board,
        left="G1 RAW STRIPS (POST-G2)  •  G2 12/12  •  BATCH 2 IN CONFIG  •  G3 48/48  •  G4 WIRED",
        right="NEON RIVALS // VOLT LIVE WIRE // BATCH 2 RAW STRIPS v1.3 (POST-G2)")
    return board


def main() -> None:
    ok, results = validate_raw()
    if not ok:
        raise SystemExit("Batch 2 raw validation failed; see batch2_g1_check_report.txt")
    board = build_board(results)
    out = OUT / "batch2_review_board.png"
    board.convert("RGB").save(out, "PNG")
    print(f"batch2_review_board.png: {board.width}x{board.height} {out.stat().st_size} bytes")


if __name__ == "__main__":
    main()
