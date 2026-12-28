#!/usr/bin/env python3
"""Build the Batch 3 raw-strip G1 review board for Volt LIVE WIRE.

Reads the four air-normal raw green-screen strips in ./raw:
    alp.jpg  Air Flick               (air LP, 3 poses)
    ahp.jpg  Corkscrew Diver         (air HP, 3 poses)
    alk.jpg  Scissor Snap            (air LK, 3 poses)
    ahk.jpg  Flying Axe Chop         (air HK, 3 poses)

Validates pose counts, flat chroma green, gaps, edge clearance, baseline,
heights, enclosed holes, cyan-trim safety, open-gap windows and raw-copy sync
through the shared G1 validator in volt_attack_common.py; a thick ink-shadow
scan is reported for information only. Writes batch3_g1_check_report.txt and
batch3_review_board.png (2400x2590). Run on the new air-normal raw strips
(after the G1 review fixes: alp pose 1 full-fingered glove, ahp pose 2 third
arm removed, alk pose 2 replaced with the clean side snap kick, boot at
waist-to-chest height). No sprite cells, atlases, configs or game assets are
written.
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
    vac.clip_info("alp", hit=vac.hit_zone("alp"), height_mode="range", height_range=(580, 650)),
    vac.clip_info("ahp", hit=vac.hit_zone("ahp"), height_mode="range", height_range=(580, 650)),
    vac.clip_info("alk", hit=vac.hit_zone("alk"), height_mode="range", height_range=(570, 650)),
    vac.clip_info("ahk", hit=vac.hit_zone("ahk"), height_mode="range", height_range=(590, 650)),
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
    "alp": [
        dict(label="pose 1 rear-arm gap", roi=(100, 285, 145, 350),
             samples=[(118, 305), (110, 325)]),
        dict(label="pose 1 raised-leg gap", roi=(213, 490, 221, 512),
             samples=[(214, 510), (217, 502)]),
        dict(label="pose 2 arm-to-torso gap", roi=(830, 320, 890, 395),
             samples=[(850, 340), (868, 372)]),
        dict(label="pose 2 between-legs gap", roi=(639, 545, 690, 615),
             samples=[(664, 580), (684, 610)]),
        dict(label="pose 3 between-legs gap", roi=(1178, 562, 1197, 632),
             samples=[(1186, 597), (1192, 567)]),
    ],
    "ahp": [
        dict(label="pose 1 raised-arm gap", roi=(165, 95, 215, 176),
             samples=[(170, 100), (190, 135)]),
        dict(label="pose 2 punch-arm gap", roi=(820, 325, 890, 390),
             samples=[(845, 345), (865, 370)]),
        dict(label="pose 2 between-legs gap", roi=(645, 555, 695, 620),
             samples=[(662, 575), (675, 600)]),
        dict(label="pose 3 between-legs gap", roi=(1189, 562, 1220, 641),
             samples=[(1204, 601), (1215, 635)]),
    ],
    "alk": [
        dict(label="pose 1 rear-arm gap", roi=(95, 295, 133, 352),
             samples=[(112, 315), (118, 335)]),
        dict(label="pose 2 rear-arm gap", roi=(527, 305, 547, 320),
             samples=[(530, 316), (537, 312)]),
        dict(label="pose 2 arm-to-torso gap", roi=(649, 264, 671, 288),
             samples=[(655, 270), (663, 280), (657, 284)]),
        dict(label="pose 3 between-legs gap", roi=(1180, 525, 1210, 595),
             samples=[(1195, 560), (1204, 529)]),
    ],
    "ahk": [
        dict(label="pose 1 raised-leg gap", roi=(167, 414, 233, 500),
             samples=[(172, 494), (200, 457), (227, 419)]),
        dict(label="pose 1 arm-to-torso gap", roi=(270, 235, 320, 275),
             samples=[(295, 255), (314, 240)]),
        dict(label="pose 2 rear-arm gap", roi=(565, 125, 650, 175),
             samples=[(600, 145), (640, 132), (650, 165)]),
        dict(label="pose 2 torso-to-kick gap", roi=(745, 245, 830, 305),
             samples=[(760, 260), (790, 275), (812, 292)]),
        dict(label="pose 2 between-legs gap", roi=(715, 440, 795, 500),
             samples=[(735, 455), (770, 475), (785, 490)]),
        dict(label="pose 3 between-legs gap", roi=(1160, 534, 1201, 605),
             samples=[(1180, 569), (1196, 600)]),
    ],
}


def _extra_lines(results: dict, all_ok: bool) -> list[str]:
    hh = {k: "/".join(str(v) for v in results.get(k, {}).get("heights", [])) for k in ("alp", "ahp", "alk", "ahk")}
    return [
        "Visual G1 review (manual, zoomed 2–4x): all 4 strips show 3 full-body right-facing airborne 3/4 "
        "figures in one row; model-sheet details present (open-jaw navy cowl, white lenses, cyan temple "
        "bolts, silver top hair, warm brown skin, gold suit, navy side panels + cyan piping, single cyan "
        "chest bolt, navy belt + bolt buckle, navy gloves/boots + cyan cuffs; solid two-tone cyan trim "
        "with no ink stipple); no cape, armor or extra emblem, no baked FX, glow, speed lines, dust, "
        "ground shadow or floor marks; no cropped hands, hair or boots. Limb gaps show flat chroma green "
        "with clean ink contours, not black fill.",
        "G1 REVIEW FIXES (v1.1): alp pose 1 raised open lead hand was a fingerless glove (tan fingers and "
        "thumb); all 1,167 skin px inside the hand were recolored to the navy glove two-tone (+ highlight) "
        "so the hand is a full-fingered navy glove like the other sprites (no other pixel changed). ahp pose 2 "
        "had a third arm (extra gold forearm, cyan cuff and navy gauntlet) tucked under the punching arm; "
        "4,635 limb/outline px were erased to flat green (585 green px inside the 5,220 px erase polygon were "
        "repainted; 5,597 px changed in total) and the main gauntlet bottom ink contour was redrawn (4x "
        "supersampled), leaving one arm silhouette and two arms in total. alk pose 2 (old retouched pose "
        "superseded) is replaced by the clean generated side snap kick alk/raw_p2c.jpg (boot at "
        "waist-to-chest height, standing leg straight, both fists in high guard; no retouch, no hip break). "
        "Earlier Batch 3 draws: ahk pose 1 retaken (p1b) so the raised knee clears the lead arm; ahk pose 2 "
        "redrawn (p2e) as a downward axe chop (both arms swept back, open under-chop gap); ahk pose 3 redrawn "
        "(p3c) with wider legs so the closed between-legs pocket opens into a clean gap; alp pose 2 chosen "
        "as p2b; alk pose 3 chosen as p3b.",
        "G2 FIT RETAKES (v1.2, after the Batch 3 G2 crop, pose and hitbox check): Batch 3 air normals use "
        "the shared center anchor (like knockdown), so alp and ahp pose 2 strike limbs sit inside the live "
        "boxes with no pose change. alk pose 2 kicking leg is swung down 22.5 deg about the hip (polar warp, "
        "pivot 295,465; torso, head, both arms and standing leg unchanged) so the boot sits in the live alk "
        "box; fitted bbox 796x1049, strip pose 478x629. ahk pose 2 is now the clean generated high side kick "
        "ahk/raw_p2.jpg (candidate ahk_p2, copied from cand/); the earlier p2e downward axe chop (hip-height "
        "boot under the swept front arm) is superseded in ahk/superseded/raw_p2_p2e.jpg. Both fit the live "
        "boxes in the G2 cells; earlier G1 draws unchanged.",
        "G2 WATCH ITEMS: alp pose 3 has one 23 px enclosed flat-green pocket between chin, chest bolt and "
        "lead glove (strip x1271-1277 y214-221); it is under the 30 px hole gate and not an open gap, and "
        "the G2 cell paints it ink (clean outline shadow). alk pose 1 raised boot overlaps the trailing leg; "
        "the small knee-fold pocket reads as ink overlap (info line only, not an open gap).",
        f"HEIGHTS note: raw heights are strip-local; G2 gives each clip its own scale. "
        f"alp {hh['alp']}; ahp {hh['ahp']}; alk {hh['alk']}; ahk {hh['ahk']}.",
        "SOURCE / WORKING FILES: generated candidate poses and the Batch 3 build chain live in "
        ".tools/volt_attacks/batch3/ (clean_cyan_batch3.py, retake/fix_batch3_review.py, "
        "g2/retake/retouch_g2_fit.py, compose_batch3.py); fix_batch3_review.py writes "
        "alp/alp_p1_glovefix.png and ahp/ahp_p2_armfix.png; retouch_g2_fit.py writes "
        "g2/retake/alk_p2_fit.png; superseded alk pose 2 files are in alk/superseded/ and "
        "retake/superseded/, and the superseded ahk p2e draw is in ahk/superseded/. compose_batch3.py "
        "writes raw/ and syncs .tools/sprites/raw_volt/.",
        "SCOPE: G1 raw check on Batch 3 air normals (v1.2 after the G2 fit retakes). Batch 3 G2 cells, "
        "the tools/sprite_configs/volt.py entry (28 clips / 60 frames) and the G3 builder check are "
        "reported in batch3_g2_check_report.txt; G4 compile/wiring done; Batches 0, 1 and 2 are unchanged.",
        "",
        "STATUS: BATCH 3 G1 RAW STRIP CHECK: "
        + ("PASS — AIR NORMAL RAW STRIPS v1.2 (G2 FIT)" if all_ok else "FAILED"),
    ]


def validate_raw() -> tuple[bool, dict]:
    """Run the shared G1 raw validator for the Batch 3 air normals."""
    return vac.g1_validate_batch(
        CLIPS, GAP_CHECKS, out_dir=OUT, report_name="batch3_g1_check_report.txt",
        report_title="Volt LIVE WIRE — Batch 3 G1 raw strip check (air normals)",
        source_line="Source: docs/design/volt/attack_strips/raw (4 raw JPGs, 12 poses)",
        sync_label="Batch 3 raw/", sync_names=vac.BATCH3_FILES,
        sync_groups=[("Batch 2", RAW, vac.BATCH2_FILES), ("Batch 1", RAW, vac.BATCH1_FILES),
                     ("Batch 0", vac.BATCH0_RAW, vac.BATCH0_FILES)],
        cyan_teal_limit=CYAN_TEAL_LIMIT, gap_window_green_min=GAP_WINDOW_GREEN_MIN,
        ink_note="(jaw, pec-crease, armpit and knee-fold ink shading; not limb gaps)",
        extra_lines=_extra_lines)


def build_board(results: dict):
    board = vac.review_background()
    vac.review_header(board, batch=3, frames=sum(c["poses"] for c in CLIPS),
                      subtitle="AIR NORMAL RAW STRIPS")
    board = vac.review_quick_facts(
        board, CLIPS, batch=3, heading="AIR NORMALS",
        txt=[
            "Raw files: raw/alp.jpg, raw/ahp.jpg, raw/alk.jpg, raw/ahk.jpg — 1392×752 RGB JPG each, rebuilt after the G1 review fixes (v1.1) and the G2 fit retakes (v1.2: alk pose 2 leg lowered, ahk pose 2 new high side kick).",
            "Each strip: 3 full-body right-facing airborne figures in one row on flat chroma green.",
            "Review copies hash-match .tools/sprites/raw_volt/ (4/4). Batch 2 (4/4), Batch 1 (4/4) and Batch 0 (12/12) raw copies unchanged.",
            "Scope: G1 raw check after the G2 fit retakes; Batch 3 G2 cells, the config entry and the G3 builder check are reported in batch3_g2_check_report.txt. G4 compile/wiring is done; Volt uses the sprite path.",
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
        title="BATCH 3 — AIR NORMAL RAW STRIPS",
        subtitle="12 UNIQUE FRAMES  •  4 CLIPS  •  3 POSES EACH  •  RIGHT-FACING 3/4  •  FLAT CHROMA GREEN  •  G1 RAW CHECK (NEW STRIPS)",
        checks=[
            f"Flat chroma green: border median {bgs}, max channel deviation {bg_dev} on every border pixel. No shadows, floor marks, dust, speed lines, glow or baked FX.",
            "One horizontal row per clip. Shared builder cutout + split gives 3/3 components on all 4 strips: 12/12 poses, no touching or overlap.",
            f"Clean green gaps {gap_txt}. Edge clearance {edge_txt}. No cropped hands, hair or boots. Baseline spread {baseline_txt}.",
            f"Open limb gaps stay chroma green: {gap_ok}/{gap_n} sample points flat green, {black_all} px thick black fill in the gap windows (min window green {gap_win_min:.2f}). Thick ink elsewhere ({ink_total} px, max blob {ink_max} px) is jaw, armpit and knee-fold shading.",
            f"Raw heights (px): {heights_txt}. G1 height rules: alp 580–650 px; ahp 580–650 px; alk 570–650 px; ahk 590–650 px.",
            f"Model-sheet details: open-jaw navy cowl, white lenses, cyan temple bolts, silver high-top fade, warm brown skin, gold suit, navy side panels + cyan piping, single cyan chest bolt, navy belt + bolt buckle, navy gloves/boots + cyan cuffs. Two-tone cyan trim remapped at source: teal-leaning cyan {cyan_teal_all}/{cyan_fam_all} px ({cyan_worst:.2%} worst strip, limit {CYAN_TEAL_LIMIT:.0%}), no ink stipple. No cape, armor or extra emblem.",
            f"0 enclosed transparent holes of 30 px or more inside any pose ({holes_all} total). All figures face right 3/4.",
        ],
        notes=[
            "Draw method: one generated pose per frame from the Volt model sheet. Cyan trim remapped to two-tone design cyan before chroma_cutout; one scale per clip; baseline y=712. G1 review fixes: alp pose 1 hand recolored to a full-fingered navy glove; ahp pose 2 third arm erased; alk pose 2 replaced with a clean generated side kick. G2 fit retakes: alk pose 2 kicking leg swung down 22.5° about the hip; ahk pose 2 replaced with a clean generated high side kick (p2e axe chop superseded).",
            "alp: pose 1 tucked air coil, open five-digit lead palm high (full-fingered navy glove), knee up, rear glove at hip; pose 2 open palm-heel flick at full reach, knee up, rear glove low; pose 3 air reset guard, both fists high, knee folded.",
            "ahp: pose 1 airborne corkscrew coil, rear fist high, lead fist at chin, knee tucked across; pose 2 dive punch, lead fist thrust forward, rear fist pulled back, knee tucked, two arms only; pose 3 compact air guard, both fists at chin.",
            "alk: pose 1 scissor coil, lead knee up, lead fist at chest, rear glove low; pose 2 side scissor snap kick at belt height (G2 fit: leg lowered into the live box), standing leg straight, high guard; pose 3 half-retract air guard, fists high, kick leg folded.",
            "ahk: pose 1 axe-chop load, lead knee high, lead fist raised; pose 2 high side kick at chest height (G2 fit: boot inside the live box, rear open glove high, lead fist tucked at chest); pose 3 compact air guard, wider stance, knee folded.",
            "G1 passes 12/12 poses after the G2 fit retakes. Watch items: alk pose 1 raised boot overlaps the trailing leg (knee-fold ink, info only); alp pose 3 has a 23 px enclosed green pocket under the 30 px gate (painted ink in G2, clean outline shadow). G2 cells, config, G3 builder check and wiring: see the Batch 3 G2 report; G4 compile/wiring is done.",
        ],
        notes_title="POSE READS & REVIEW NOTES",
        pill_text="STATUS: G1 CHECKS PASS • AIR NORMALS", pill_w=380, notes_gap=4)
    board = vac.review_wide_card(board, 48, 696, 1140, 700, CLIPS[0], results.get("alp", {}))
    board = vac.review_wide_card(board, 1212, 696, 1140, 700, CLIPS[1], results.get("ahp", {}))
    board = vac.review_wide_card(board, 48, 1414, 1140, 700, CLIPS[2], results.get("alk", {}))
    board = vac.review_wide_card(board, 1212, 1414, 1140, 700, CLIPS[3], results.get("ahk", {}))
    hh = {k: "/".join(str(v) for v in results.get(k, {}).get("heights", [])) for k in ("alp", "ahp", "alk", "ahk")}
    board = vac.review_check_detail(
        board, results, CLIPS,
        report_name="batch3_g1_check_report.txt",
        total_text="TOTAL poses 12/12  •  Batch 3 copy sync 4/4  •  Batch 2 (4/4), Batch 1 (4/4) and Batch 0 (12/12) raw unchanged",
        notes=[
            "G1 review fixes (v1.1): alp pose 1 raised hand recolored from a fingerless glove to the full-fingered navy glove (1,167 skin px, 0 px changed outside the hand); ahp pose 2 third arm erased (4,635 limb/outline px; main gauntlet bottom contour redrawn, one arm silhouette left); alk pose 2 replaced with clean generated side kick raw_p2c.jpg. G2 fit retakes (v1.2): alk pose 2 kicking leg swung down 22.5° about the hip into the live box (polar warp; fitted 796×1049; torso, head, arms and standing leg unchanged); ahk pose 2 replaced with the clean generated high side kick ahk/raw_p2.jpg (p2e in ahk/superseded/) so the boot sits in the live ahk box under the center anchor. Earlier draws: ahk pose 1 retaken, ahk pose 3 wider legs.",
            "Watch notes: alk pose 1 raised boot overlaps the trailing leg (knee-fold ink, info only); alp pose 3 has one 23 px enclosed flat-green pocket (strip x1271–1277 y214–221) — under the 30 px hole gate, not an open gap; the G2 cell paints it ink and it reads as a clean outline shadow.",
            f"Visual review (manual): right-facing 3/4, model-sheet details, solid two-tone cyan trim, clean green limb gaps, two arms only, no baked FX/text, no ground shadow, no crop or touching. Raw heights: alp {hh['alp']}; ahp {hh['ahp']}; alk {hh['alk']}; ahk {hh['ahk']}; G2 fit gives each clip its own cell scale. Sources and build chain: .tools/volt_attacks/batch3/.",
        ],
        detail_fn=vac.g1_detail_suffix)
    board = vac.review_next_gates(board, bullets=[
        "G1 raw check: 4 strips / 12 poses pass on the v1.2 air-normal raw strips (after the G2 fit retakes: alk pose 2 leg lowered, ahk pose 2 new high side kick).",
        "G2 crop, pose and hitbox check (batch3_g2_check_report.txt, batch3_g2_review_board.png): 12 cells at 480×400, shared center anchor, live hitboxes 4/4 (alp 46–154 fwd / 190–290 high, ahp 42–166 / 196–308, alk 48–168 / 158–248, ahk 44–186 / 178–284), pose 2 strike-point overlay, skin 12/12, open-gap checks, alp pose 3 pocket spot-check.",
        "Config & build: Batch 3 is in tools/sprite_configs/volt.py (28 clips / 60 frames, atlas 3840×3200, 8 rows × 8 columns, 4 spare cells); the Batch 0 + 1 + 2 + 3 G3 builder check passed at this milestone. Since then: Batch 4 joined the config, the full 31-clip G3 gate passes (70 frames, 3840×3600), and G4 compile/wiring/in-game proof pass (567/567 checks).",
    ])
    vac.review_footer(
        board,
        left="G1 RAW STRIPS (v1.2 G2 FIT RETAKES)  •  BATCH 3 AIR NORMALS  •  12/12 POSES PASS  •  0 BAKED FX  •  G2 + CONFIG DONE",
        right="NEON RIVALS // VOLT LIVE WIRE // BATCH 3 AIR NORMALS RAW STRIPS v1.2")
    return board


def main() -> None:
    ok, results = validate_raw()
    if not ok:
        raise SystemExit("Batch 3 raw validation failed; see batch3_g1_check_report.txt")
    board = build_board(results)
    out = OUT / "batch3_review_board.png"
    board.convert("RGB").save(out, "PNG")
    print(f"batch3_review_board.png: {board.width}x{board.height} {out.stat().st_size} bytes")


if __name__ == "__main__":
    main()
