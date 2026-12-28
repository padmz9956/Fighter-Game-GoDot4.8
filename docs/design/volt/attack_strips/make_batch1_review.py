#!/usr/bin/env python3
"""Build the Batch 1 raw-strip G1 review board for Volt LIVE WIRE.

Reads the four signature-attack raw green-screen strips in ./raw:
    jab.jpg       Buzzer Jab        (standing LP, 3 poses)
    straight.jpg  Live-Wire Cross   (standing HP, 3 poses)
    hk.jpg        Spotlight Spin Kick (standing HK, 3 poses)
    chk.jpg       Breakdance Sweep  (crouch HK sweep, 3 poses)

Validates pose counts, flat chroma green, gaps, edge clearance, baseline,
heights, enclosed holes, open-gap green/black fill and raw-copy sync with
the shared sprite builder helpers. Shared drawing, metrics and raw-sync
helpers live in volt_attack_common.py. Writes batch1_g1_check_report.txt and
batch1_review_board.png (2400x2590). No sprite cells, atlases, configs or
game assets are written.
"""
from __future__ import annotations

import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter

OUT = Path(__file__).resolve().parent
ROOT = OUT.parents[3]
RAW = OUT / "raw"
sys.path.insert(0, str(ROOT / "tools"))
sys.path.insert(0, str(OUT))
import volt_attack_common as vac  # noqa: E402

CLIPS = [
    vac.clip_info("jab", hit=vac.hit_zone("jab"), height_note="standing"),
    vac.clip_info("straight", hit=vac.hit_zone("straight"), height_note="standing"),
    vac.clip_info("hk", hit=vac.hit_zone("hk"), height_note="standing"),
    vac.clip_info("chk", hit=vac.hit_zone("chk"), height_note="low sweep"),
]

# Open limb gaps that must stay flat chroma green, not solid black fill.
# Each entry: ROI for thick-black check plus sample points inside the gap.
GAP_CHECKS = {
    "jab": [
        dict(label="pose 1", roi=(115, 260, 205, 455), samples=[(158, 339), (145, 417)]),
        dict(label="pose 2", roi=(505, 245, 615, 405), samples=[(559, 305), (575, 367)]),
    ],
    "hk": [
        dict(label="pose 1", roi=(125, 420, 235, 525), samples=[(179, 469)]),
    ],
}


def validate_raw() -> tuple[bool, dict]:
    """Run the real cutout, split, layout, hole and copy-sync checks."""
    lines = ["Volt LIVE WIRE — Batch 1 G1 raw strip check (signature set, after G2 fit, skin/cowl and jab arm/gap retakes)",
             "Source: docs/design/volt/attack_strips/raw (4 raw JPGs, 12 poses)",
             "Working builder raw folder: .tools/sprites/raw_volt", ""]
    results: dict[str, dict] = {}
    total_poses = 0
    all_ok = True
    for clip in CLIPS:
        key = clip["key"]
        path = RAW / f"{key}.jpg"
        row = dict(clip)
        base = vac.raw_strip_metrics(path)
        if base is None:
            lines.append(f"{key:9s} MISSING raw/{key}.jpg")
            all_ok = False
            continue
        a = base["a"]
        bg = base["bg"]
        row.update({k: v for k, v in base.items() if k not in ("a", "h", "w", "run_count")})

        gap_sample_ok = 0
        gap_sample_n = 0
        thick_black = 0
        if key in GAP_CHECKS:
            black_px = (((a[..., 0] < 45) & (a[..., 1] < 45) & (a[..., 2] < 34)) * 255).astype(np.uint8)
            black_core = np.asarray(Image.fromarray(black_px, "L").filter(
                ImageFilter.MinFilter(7))) > 0
            for g in GAP_CHECKS[key]:
                gx0, gy0, gx1, gy1 = g["roi"]
                thick_black += int(black_core[gy0:gy1, gx0:gx1].sum())
                for sx, sy in g["samples"]:
                    med = np.median(a[sy - 2:sy + 3, sx - 2:sx + 3].reshape(-1, 3), axis=0)
                    gap_sample_n += 1
                    if np.abs(med - np.array(bg)).max() <= 12:
                        gap_sample_ok += 1
        ok_gap_green = gap_sample_ok == gap_sample_n and thick_black == 0

        expected = clip["poses"]
        checks = vac.raw_base_checks(base, expected)
        ok_height = ((base["height_span"] <= 12) if clip["height_note"] == "standing"
                     else (min(base["heights"]) >= 350))
        ok = all([checks["size"], checks["green"], checks["split"], checks["gaps"],
                  checks["edge"], checks["baseline"], ok_height, checks["holes"],
                  ok_gap_green])
        all_ok &= ok
        total_poses += base["comps"]

        row.update(gap_samples=(gap_sample_ok, gap_sample_n), thick_black=thick_black,
                   ok_gap_green=ok_gap_green, ok=ok)
        results[key] = row
        gap_txt = (f"gap_green {gap_sample_ok}/{gap_sample_n}  thick_black {thick_black}  "
                   if gap_sample_n else "")
        lines.append(vac.raw_strip_line(row, expected, gap_txt=gap_txt, ok=ok))
        lines.extend(vac.raw_pose_lines(base))

    # Copy sync: attack strips versus builder raw folder; Batch 0 stays intact.
    sync_ok, sync_line = vac.copy_sync_line(
        "attack raw/", RAW, [f"{clip['key']}.jpg" for clip in CLIPS],
        [("Batch 0", vac.BATCH0_RAW, vac.BATCH0_FILES)])
    all_ok &= sync_ok

    gap_ok_all = sum(r.get("gap_samples", (0, 0))[0] for r in results.values())
    gap_n_all = sum(r.get("gap_samples", (0, 0))[1] for r in results.values())
    black_all = sum(r.get("thick_black", 0) for r in results.values())
    lines.append("")
    lines.append(f"Gap check: {gap_ok_all}/{gap_n_all} gap sample points are flat chroma green  •  "
                 f"thick black fill {black_all} px")
    lines.append(f"TOTAL poses {total_poses}/12  •  clips 4/4  •  {'ALL OK' if all_ok else 'CHECK FAILED'}")
    lines.append(sync_line)
    lines.append("Visual G1 review (manual, zoomed 2–4x): all 4 strips show 3 full-body right-facing 3/4 figures "
                 "in one row (hk#1 is the planned three-quarter back pivot); model-sheet details present with "
                 "solid flat cyan trim and no halftone stipple; open limb gaps in jab 1–2 and hk 1 are flat "
                 "chroma green with clean ink contours, not black fill; no baked FX, glow, speed lines, dust, "
                 "ground shadow or floor marks; no cropped hands or feet. Exposed face skin uses the agreed design "
                 "Warm Skin palette #9A5C3D (shadow 110,64,42 / base 154,92,61 / light 184,118,74) on all 12 poses; "
                 "hk pose 2 side hair and ear are repainted as a navy cowl with a cyan temple bolt (silver top hair kept). "
                 "Jab rear-arm retouch: the pose 1 hanging rear arm bends outward and the pose 2 palm-out hand is redrawn "
                 "relaxed and hanging under the wrist seam; both arm-to-torso gaps open to the outer green, so the shared "
                 "cutout keeps them transparent.")
    lines.append("HEIGHTS note: raw heights are strip-local; G2 gives each clip its own scale. "
                 "jab/straight/hk hold a steady standing span (8 px or less); chk is a low sweep strip with a raised free arm in pose 2.")
    lines.append("SCOPE: G1 raw check (G1 approved, G2 fit retakes, the skin/cowl retouch and the jab arm/gap retouch applied and re-checked). Batch 1 G2 approved; design cells, hitbox overlays and check live in g2/; the four Batch 1 clips now build in tools/sprite_configs/volt.py (G4 compile/wiring done; 567/567 in-game checks).")
    lines.append("")
    lines.append("STATUS: BATCH 1 G1 RAW STRIP CHECK: " + ("PASS — G1 APPROVED, G2 FIT + SKIN/COWL + JAB ARM RETAKES RE-CHECKED" if all_ok else "FAILED"))

    (OUT / "batch1_g1_check_report.txt").write_text("\n".join(lines) + "\n")
    print("\n".join(lines))
    return bool(all_ok and total_poses == 12), results


def _detail_suffix(r: dict) -> tuple[str, str]:
    gap_ok, gap_n = r.get("gap_samples", (0, 0))
    suffix = (f"  •  gap green {gap_ok}/{gap_n}  thick_black {r.get('thick_black', 0)}"
              if gap_n else "")
    return "", suffix


def build_board(results: dict):
    board = vac.review_background()
    vac.review_header(board, batch=1, frames=sum(c["poses"] for c in CLIPS),
                      subtitle="SIGNATURE ATTACK RAW STRIPS")
    board = vac.review_quick_facts(
        board, CLIPS, batch=1, heading="SIGNATURE SET",
        txt=[
            "Raw files: raw/jab.jpg, raw/straight.jpg, raw/hk.jpg, raw/chk.jpg — 1392×752 RGB JPG each.",
            "Each strip: 3 full-body right-facing figures in one row on flat chroma green.",
            "Review copies hash-match .tools/sprites/raw_volt/ (4/4). Batch 0 raw copies unchanged (12/12).",
            "Scope: G1 raw check + G2 fit-retake, skin/cowl and jab arm/gap re-check. Batch 1 G2 approved; design cells live in g2/; Batch 1 entries now build in the real config (G4 compile/wiring done).",
        ])
    board = vac.review_summary_card(
        board, CLIPS,
        title="BATCH 1 — SIGNATURE ATTACK RAW STRIPS",
        subtitle="12 UNIQUE FRAMES  •  4 CLIPS  •  3 POSES EACH  •  RIGHT-FACING 3/4  •  FLAT CHROMA GREEN  •  G2 DESIGN CELLS IN g2/cells/",
        checks=[
            "Flat chroma green: border median (77–82, 204–205, 37–44), 0 channel deviation on every border pixel per strip. No shadows, floor marks, dust, speed lines, glow or baked FX.",
            "One horizontal row per clip. Shared builder cutout + split gives 3/3 components on all 4 strips: 12/12 poses, no touching or overlap.",
            "Clean green gaps 24–60 px. Edge clearance 28–38 px. No cropped hands, hair or boots.",
            "Open limb gaps show flat chroma green with a clean ink contour: jab poses 1–2 (arm to torso) and hk pose 1 (raised leg/boot to support leg). G1 check samples 5/5 gap points flat green and 0 thick black fill px.",
            "Shared baseline per strip (pose bottoms within 0 px). Standing raw heights: jab 660/661/656, straight 650/650/650, hk 578/570/574. chk low sweep poses 368/504/436 (pose 2 free arm raised).",
            "Model-sheet details: open-jaw navy cowl, white lenses, cyan temple bolts, silver high-top fade, warm brown skin (#9A5C3D), gold suit, navy side panels + cyan piping, single cyan chest bolt, navy belt + bolt buckle, navy gloves/boots + cyan cuffs. No cape, armor or extra emblem.",
            "0 enclosed transparent holes of 30 px or more inside any pose. All figures face right 3/4 (hk pose 1 is the planned three-quarter back pivot).",
        ],
        notes=[
            "Lead review fixed all strip issues at 2–4× zoom before this G1 board.",
            "jab: open rear counter-hand by the hip (pose 1); open hand + lifted front heel (pose 2); shoulder-roll recovery with fist across the chest (pose 3).",
            "straight: pose 1 now matches the single chest bolt, lifted rear heel and deeper torso coil; pose 2 corkscrew cross; pose 3 snap-back guard, lead hand open low.",
            "hk: pose 2 rebuilt with high + low open hands clear of the body and leg, clean boot, belt buckle and chest bolt; pose 1 back pivot + cyan spine seam; pose 3 open-hand landing.",
            "chk: pose 1 hand plant with free arm reaching out; pose 2 low windmill with head up; pose 3 grounded cross-leg pop, low open hand, high fist guard and snug cowl.",
            "G1 gaps & jab arm: jab 1–2 and hk 1 gaps are flat green, not black fill. Jab arm retouch: pose 1 rear arm bent outward, pose 2 rear hand redrawn relaxed and hanging; both arm-to-torso gaps now open (no ink seal in G2).",
            "G2 fit retakes: straight pose 2 trailing limbs tucked 90 px; hk pose 2 high hand tucked 18 px; chk pose 2 sweep leg lifted 41° into the hitbox. Raw gaps straight 60/60, hk 47/48, chk 24/24; edge 28–38 px.",
            "Skin & cowl fix: all 12 faces use design Warm Skin #9A5C3D; hk pose 2 side hair + ear are navy cowl with a cyan temple bolt. retouch_jab_arm.py runs inside retouch_skin_mask.py. G1 re-check passes 12/12; G2 cells live in g2/ (design only).",
        ],
        notes_title="REVIEW NOTES & FIXES",
        pill_text="STATUS: G1 APPROVED • G2 READY", pill_w=340, notes_gap=5)
    board = vac.review_wide_card(board, 48, 696, 1140, 700, CLIPS[0], results.get("jab", {}))
    board = vac.review_wide_card(board, 1212, 696, 1140, 700, CLIPS[1], results.get("straight", {}))
    board = vac.review_wide_card(board, 48, 1414, 1140, 700, CLIPS[2], results.get("hk", {}))
    board = vac.review_wide_card(board, 1212, 1414, 1140, 700, CLIPS[3], results.get("chk", {}))
    board = vac.review_check_detail(
        board, results, CLIPS,
        report_name="batch1_g1_check_report.txt",
        total_text="TOTAL poses 12/12  •  copy sync 4/4 vs .tools/sprites/raw_volt  •  Batch 0 raw sync 12/12 unchanged",
        notes=[
            "Visual review (manual): right-facing 3/4, model-sheet details, clean green limb gaps, no baked FX, no ground shadow or floor marks, no crop, no touching.",
            "Raw heights are strip-local: jab, straight and hk hold a steady standing span (at most 8 px); chk is a low sweep strip with a raised free arm in pose 2.",
        ],
        detail_fn=_detail_suffix)
    board = vac.review_next_gates(board, bullets=[
        "G1 approved. G2 approved: 12 design cells at 480×400 in g2/cells/ pass the crop, pose and hitbox checks (ground y=386, anchor x=170, no cut hands or feet, 4/4 strike points inside; partial pose 2 overlaps accepted).",
        "Batch 1 is in tools/sprite_configs/volt.py: the Batch 0 + Batch 1 G3 builder check passed at this milestone (20 clips / 36 frames, 3840×2000 atlas, 36/36 cells equal the approved G2 cells). Since then: Batches 2–4 joined the config, the full 31-clip G3 check passes (70 frames, 3840×3600), and G4 compile/wiring/in-game proof pass (567/567 checks).",
        "Volt now uses the sprite path: tools/build_volt_frames.gd writes volt_frames.tres and SPRITE_SHEETS has \"volt\" (G4 done).",
    ])
    vac.review_footer(
        board,
        left="G1 RAW STRIPS (G2 FIT RETAKES)  •  G2 DESIGN CELLS IN g2/  •  G4 WIRED  •  NO GAMEPLAY CHANGES",
        right="NEON RIVALS // VOLT LIVE WIRE // BATCH 1 RAW STRIPS v1.1")
    return board


def main() -> None:
    ok, results = validate_raw()
    if not ok:
        raise SystemExit("Batch 1 raw validation failed; see batch1_g1_check_report.txt")
    board = build_board(results)
    out = OUT / "batch1_review_board.png"
    board.convert("RGB").save(out, "PNG")
    print(f"batch1_review_board.png: {board.width}x{board.height} {out.stat().st_size} bytes")


if __name__ == "__main__":
    main()
