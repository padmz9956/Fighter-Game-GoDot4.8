# Volt LIVE WIRE — Attack Strips: Batches 1–4 (G1/G2 checked, all 15 attack clips in config, full 31-clip G3 PASS, G4 wired)

Status: **Batch 4 G1 raw strips pass (v1.4: `fireball` pose 2 navy pocket fill, `fireball` pose 3 salute fingertips whole and pulled 40 px back, `dp` pose 2 raised-knee gap mouth widened, `dp` pose 3 clean two-arm redraw with thigh-gap neck widened): 3 strips / 10 poses (`fireball`, `dp`, `super`) on flat chroma green; Batch 4 G2 passes 10/10 (10 cells, feet anchor x=170, live dp hitbox 2/2 on poses 1+2, live spawn heights 2/2, skin 10/10, open gaps 10/10 over 28/28 windows); all three clips are now in the Volt config. Batch 1 G2 approved — 12/12 cells pass; partial pose 2 limb overlaps reported after size-normalization pass S1 (straight 59% glove, hk 19% boot, chk 79% boot with the toe 24 px inside the box right edge; before S1: chk 78% with the toe 22 px past the edge). Batch 2 G2 passed — 12/12 cells pass, hitbox checks 4/4, open-gap checks 6/6, skin 12/12; partial pose 2 limb overlaps reported after S1 (lk 98% boot, chp 34% glove top, clk 83% boot; before S1: lk 85%, clk 62%). Batch 3 G2 passed — 12/12 cells pass, hitbox checks 4/4, open-gap checks 12/12 (19/19 windows), skin 12/12, shared center anchor; all pose 2 strike points and strike limbs sit in the live boxes (alp 100% glove, ahp 100% fist, alk 99% boot, ahk 100% boot).** Batch 1 covers Buzzer Jab (`jab`), Live-Wire Cross (`straight`), Spotlight Spin Kick (`hk`) and Breakdance Sweep (`chk`). Batch 2 covers Switch-Step Snap (`lk`), Low Buzzer (`clp`), Thunder-Screw Uppercut (`chp`) and Toe-Tap Flick (`clk`). Batch 3 covers the four air normals: Air Flick (`alp`), Corkscrew Diver (`ahp`), Scissor Snap (`alk`) and Flying Axe Chop (`ahk`). The fifteen strips hold **46 poses** → **46 G2 design cells at 480×400** in [`g2/cells/`](g2/cells/) (Batch 1 12, Batch 2 12, Batch 3 12, Batch 4 10). **All 15 attack clips are in the real Volt config `tools/sprite_configs/volt.py` in plan order (jab, straight, lk, hk, clp, chp, clk, chk, alp, ahp, alk, ahk, fireball, dp, super) and build clean:** the full 31-clip G3 builder check passes 70/70 cells (31 clips, 70 frames, atlas 3840×3600, 8 columns × 9 rows, 2 spare cells; 70/70 atlas cells pixel-identical to the batch G2 cells, 0 `PROBLEM`, 0 holes, 0 overflow, 0 border cuts, 0 ground mismatches). The Batch 3 air clips use the shared center anchor (pose bounding-box centre x=170, like `knockdown`); `fireball`, `dp` and `super` use the feet anchor x=170. The sheet is compiled to [`assets/fighters/volt/volt_frames.tres`](../../../../assets/fighters/volt/volt_frames.tres) (31 animations, 70 atlas frames) by [`tools/build_volt_frames.gd`](../../../../tools/build_volt_frames.gd) and wired as `"volt"` in `SPRITE_SHEETS`; the full 31-clip in-game GUI proof passes 567/567 checks (see [G4 compile, wiring and in-game proof](#g4-compile-wiring-and-in-game-proof-pass), [`movement_strip/g4_ingame_proof_sheet.png`](../movement_strip/g4_ingame_proof_sheet.png)).

![Volt Batch 3 G2 crop, pose and hitbox review board](batch3_g2_review_board.png)

![Volt Batch 3 air-normal raw-strip G1 review board](batch3_review_board.png)

![Volt Batch 4 G2 crop, pose, hitbox and spawn-height review board](batch4_g2_review_board.png)

![Volt Batch 1 G2 crop, pose and hitbox review board](batch1_g2_review_board.png)

## Files

| File | What it is |
| --- | --- |
| [`batch1_g2_review_board.png`](batch1_g2_review_board.png) | 2400×2600 G2 board: all 12 design cells on the ground line with the anchor guide, real hitbox overlay + strike point on pose 2, skin/cowl, Jab arm-gap and per-clip checks, fit notes |
| [`batch1_g2_check_report.txt`](batch1_g2_check_report.txt) | Per-pose G2 report: crop, margins, ground line, anchor, holes, suit cleanup, skin-palette, HK#1 cowl and Jab arm-gap checks, raw sync and the hitbox overlay table |
| [`make_batch1_g2.py`](make_batch1_g2.py) | Builds the 12 G2 cells with the shared builder helpers and design-pack fit table, reads the real boxes from `scripts/game_data.gd`, runs the crop/pose/skin/cowl/arm-gap checks, and rebuilds the G2 report and board |
| [`g2/cells/`](g2/cells/) | 46 RGBA design cells (480×400, transparent bg): Batch 1 `jab`, `straight`, `hk`, `chk`; Batch 2 `lk`, `clp`, `chp`, `clk`; Batch 3 `alp`, `ahp`, `alk`, `ahk` (12 each); Batch 4 `fireball`, `dp` (3 each) and `super` (4) — 10 cells (`<strip>_<pose>.png`) |
| [`batch1_review_board.png`](batch1_review_board.png) | 2400×2590 G1 board: four raw strips, quick facts, G1 checks and review fixes (rebuilt after the G2 fit, skin/cowl and Jab arm/gap retakes) |
| [`batch1_g1_check_report.txt`](batch1_g1_check_report.txt) | Per-strip, per-pose G1 report (current raw strips, after G2 fit, skin/cowl and Jab arm/gap retakes) |
| [`make_batch1_review.py`](make_batch1_review.py) | G1 raw validator and board/report builder |
| [`raw/jab.jpg`](raw/jab.jpg) | Buzzer Jab — standing LP, 3 poses, 1392×752 RGB JPG |
| [`raw/straight.jpg`](raw/straight.jpg) | Live-Wire Cross — standing HP, 3 poses, 1392×752 RGB JPG |
| [`raw/hk.jpg`](raw/hk.jpg) | Spotlight Spin Kick — standing HK, 3 poses, 1392×752 RGB JPG |
| [`raw/chk.jpg`](raw/chk.jpg) | Breakdance Sweep — crouch HK sweep, 3 poses, 1392×752 RGB JPG |
| [`batch2_g2_review_board.png`](batch2_g2_review_board.png) | 2400×2600 G2 board: all 12 Batch 2 design cells on the ground line with the anchor guide, real hitbox overlay + strike point on pose 2, skin, open-gap and per-clip checks, fit notes |
| [`batch2_g2_check_report.txt`](batch2_g2_check_report.txt) | Per-pose Batch 2 G2 report: crop, margins, ground line, anchor, holes, suit cleanup, skin-palette, open-gap and hitbox overlay checks, raw sync |
| [`make_batch2_g2.py`](make_batch2_g2.py) | Builds the 12 Batch 2 G2 cells with the shared builder helpers and fit table, reads the real boxes from `scripts/game_data.gd`, runs the crop/pose/skin/open-gap/hitbox checks, and rebuilds the report and board |
| [`batch2_review_board.png`](batch2_review_board.png) | 2400×2590 G1 board: four Batch 2 grounded-normal raw strips (post-G2 strips), quick facts, G1 checks and pose reads |
| [`batch2_g1_check_report.txt`](batch2_g1_check_report.txt) | Per-strip, per-pose Batch 2 G1 report (post-G2 strips) |
| [`make_batch2_review.py`](make_batch2_review.py) | Batch 2 G1 raw validator and board/report builder (cyan-trim safety, gap-window green and ink-shadow scan) |
| [`batch3_g2_review_board.png`](batch3_g2_review_board.png) | 2400×2600 G2 board: all 12 Batch 3 design cells with both guides and center anchor labels, real hitbox overlay + strike point on pose 2, skin, open-gap and per-clip checks, fit notes |
| [`batch3_g2_check_report.txt`](batch3_g2_check_report.txt) | Per-pose Batch 3 G2 report: crop, margins, baseline row, center anchor, holes, suit cleanup, skin-palette, open-gap windows and hitbox overlay checks, raw sync |
| [`make_batch3_g2.py`](make_batch3_g2.py) | Builds the 12 Batch 3 G2 cells with the shared builder helpers, center anchor and fit table, reads the real boxes from `scripts/game_data.gd`, runs the crop/pose/skin/open-gap/hitbox checks, and rebuilds the report and board |
| [`batch3_review_board.png`](batch3_review_board.png) | 2400×2590 G1 board: four Batch 3 air-normal raw strips (`alp`, `ahp`, `alk`, `ahk`) after the G2 fit retakes (v1.2), quick facts, G1 checks and pose reads |
| [`batch3_g1_check_report.txt`](batch3_g1_check_report.txt) | Per-strip, per-pose Batch 3 G1 report (v1.2, after the G2 fit retakes) |
| [`make_batch3_review.py`](make_batch3_review.py) | Batch 3 G1 raw validator and board/report builder (cyan-trim safety, gap-window green and ink-shadow scan; v1.2 gap windows) |
| [`raw/alp.jpg`](raw/alp.jpg) | Air Flick — air LP, 3 poses, 1392×752 RGB JPG |
| [`raw/ahp.jpg`](raw/ahp.jpg) | Corkscrew Diver — air HP, 3 poses, 1392×752 RGB JPG |
| [`raw/alk.jpg`](raw/alk.jpg) | Scissor Snap — air LK, 3 poses, 1392×752 RGB JPG |
| [`raw/ahk.jpg`](raw/ahk.jpg) | Flying Axe Chop — air HK, 3 poses, 1392×752 RGB JPG |
| [`batch4_review_board.png`](batch4_review_board.png) | 2400×2590 G1 board (v1.4): three Batch 4 special/super raw strips (`fireball`, `dp`, `super`), quick facts, G1 checks and pose reads; includes the review fixes and G2 fit retakes (`fireball` pose 2 pocket fill, `fireball` pose 3 whole salute fingers pulled 40 px back, `dp` pose 2 gap mouth widened, `dp` pose 3 two-arm redraw with thigh-gap neck widened) |
| [`batch4_g1_check_report.txt`](batch4_g1_check_report.txt) | Per-strip, per-pose Batch 4 G1 report (10 poses, v1.4) |
| [`make_batch4_review.py`](make_batch4_review.py) | Batch 4 G1 raw validator and board/report builder (fireball/dp/super; v1.4; 28 gap windows, 56 sample points) |
| [`batch4_g2_review_board.png`](batch4_g2_review_board.png) | 2400×2136 G2 board: all 10 Batch 4 design cells on ground line y=386 with feet anchor x=170, live `dp` hitbox overlay + strike points on live-active poses 1 and 2, live spawn-height line + crosshair on `fireball`/`super` pose 2, skin, open-gap and per-clip checks, fit notes |
| [`batch4_g2_check_report.txt`](batch4_g2_check_report.txt) | Per-pose Batch 4 G2 report: crop, margins, ground line, feet anchor, holes, suit cleanup, live `dp` hitbox table (poses 1+2), live spawn-height/point table, skin palette, all 28 open-gap windows, raw sync |
| [`make_batch4_g2.py`](make_batch4_g2.py) | Builds the 10 Batch 4 G2 cells with the shared builder helpers and feet anchor, reads the `dp` box live from `make_dp_attack()` and the spawn heights live from `SPECIALS`/`SUPERS` + `spawn_projectile()`, checks the live-active pose 1+2 strikes, spawns, skin and open gaps, and rebuilds the report and board |
| [`raw/fireball.jpg`](raw/fireball.jpg) | Arc Bolt — special projectile, 3 poses, 1392×752 RGB JPG |
| [`raw/dp.jpg`](raw/dp.jpg) | Thunder Uppercut — special rising melee, 3 poses, 1392×752 RGB JPG |
| [`raw/super.jpg`](raw/super.jpg) | Thunder Chain — super projectile, 4 poses, 1392×752 RGB JPG |
| [`volt_attack_common.py`](volt_attack_common.py) | Shared design-pack helpers for the G1/G2 scripts: palette, fonts, text wrap/bullets, cards and board backgrounds, headers/summary/cell/clip-row/footers, shared clip metadata, G1 raw strip metrics and report lines, G2 live-hitbox/cell/strike/skin checks, the G2 cell builder, and raw-copy sync lines |
| [`raw/lk.jpg`](raw/lk.jpg) | Switch-Step Snap — standing LK, 3 poses, 1392×752 RGB JPG |
| [`raw/clp.jpg`](raw/clp.jpg) | Low Buzzer — crouch LP, 3 poses, 1392×752 RGB JPG |
| [`raw/chp.jpg`](raw/chp.jpg) | Thunder-Screw Uppercut — crouch HP grounded, 3 poses, 1392×752 RGB JPG |
| [`raw/clk.jpg`](raw/clk.jpg) | Toe-Tap Flick — crouch LK, 3 poses, 1392×752 RGB JPG |

The G1/G2 scripts share drawing, report, clip metadata, cell-build and raw-sync helpers from [`volt_attack_common.py`](volt_attack_common.py); each script keeps only its batch config, fit table, check specifics and text. The Batch 1, Batch 2 and Batch 3 review copies in `raw/` hash-match the builder working folder `.tools/sprites/raw_volt/` for 12/12 files. The 12 Batch 0 raw copies are unchanged (12/12). Working candidates, retouch scripts, G2 fit-retake files and the skin/cowl and Jab arm/gap retouch (`retouch_skin_mask.py`, `retouch_jab_arm.py`, `*_pre_skin.jpg` backups) stay in `.tools/volt_attacks/batch1/<move>/`, `.tools/volt_attacks/batch1/retake/` and `.tools/volt_attacks/batch1/g2/retake/`; Batch 2 working files, G2 retake files (`retouch_g2_fit.py`, `compose_g2_retake.py`, `lk_pre_g2.jpg`, `chp_pre_g2.jpg`, `lk_p2_fit.png` in `.tools/volt_attacks/batch2/g2/retake/`) and selection notes stay in `.tools/volt_attacks/batch2/`. Batch 3 working files, candidate poses, the G1 review fixes (`retake/fix_batch3_review.py`, `alp/alp_p1_glovefix.png`, `ahp/ahp_p2_armfix.png`, clean `alk/raw_p2c.jpg`), the G2 fit retakes (`g2/retake/retouch_g2_fit.py`, `g2/retake/alk_p2_fit.png`, `g2/retake/README.md`, new `ahk/raw_p2.jpg` = `cand/ahk_p2.jpg`, superseded `ahk/superseded/raw_p2_p2e.jpg`), the superseded `alk` pose 2 retouch (`alk/superseded/`, `retake/superseded/`), the cyan-cleaned sources (`*_cyanfix.png`) and the build chain (`clean_cyan_batch3.py`, `compose_batch3.py`) stay in `.tools/volt_attacks/batch3/`. Batch 4 working files, candidates and retakes (`clean_cyan_batch4.py`, `retake/fix_batch4_review.py`, `retake/fix_batch4_g2.py`, `compose_batch4.py`, `fireball/raw_p2_fix.png`, `fireball/raw_p3_fix.png`, `dp/raw_p2_fit.png`, `dp/raw_p3_fit.png`, `inspect/`) stay in `.tools/volt_attacks/batch4/`.

## G2 crop, pose and hitbox checks

Run `python3 docs/design/volt/attack_strips/make_batch1_g2.py` from the repo root. Full numbers are in [`batch1_g2_check_report.txt`](batch1_g2_check_report.txt).

- **Cell spec:** 480×400 px, one pose per cell, transparent background. Feet sit on ground line **y = 386** (lowest opaque row 385) in 12/12 cells. Anchor **x = 170** (feet band, same rule as Batch 0) in 12/12 cells; max error **0.43 px**.
- **Fit scales (G2 approved; same values in `tools/sprite_configs/volt.py`):** `jab` 350/660 = 0.530303; `straight` 350/650 = 0.538462; `hk` 0.605000; `chk` 0.580000, with size-normalization pass S1 per-pose multipliers (`chk` pose 0 x1.07, pose 1 x0.80, pose 2 x0.91; `BATCH1_FRAME_SCALE_MUL`). Cell heights: `jab` 350/351/348, `straight` 350/350/350, `hk` 350/345/347, `chk` 228/234/230 after S1 (before S1: 213/292/253).
- **Margins / crops:** no overflow, no border cuts, no cut hands or feet. Min margins: **L 11 px, R 125 px, T 35 px, B 14 px**. 0 enclosed transparent holes ≥30 px.
- **Suit cleanup:** `simplify_suit_gold` applied after every cell (12/12 poses; 105,882 px changed in total, see the report); interior gold snapped to the two cloth tones, ink/edges/other colours/alpha untouched, fold lines kept.
- **Skin palette & HK#1 cowl:** exposed face skin is recolored at source to the agreed design Warm Skin palette: shadow `110,64,42`, base `154,92,61` (`#9A5C3D` Warm Skin), light `184,118,74`. G2 `skin_check` passes 12/12 cells (min near-palette 92.9% of skin px; per-pose medians and counts are in the report). `hk#1` repaints the side hair + ear as Midnight Navy cowl with a cyan temple bolt; G2 `cowl_check` on the cell side panel: 90% navy, cyan bolt 56 px, side hair 0 px, exposed side skin 0 px — OK.
- **Jab arm gap:** `jab#0` and `jab#1` have no ink-filled gap between the rear arm and the torso. G2 `gap_check` finds clear cell alpha in 4/4 5×5 sample blocks in each cell (`jab#0` 726 near-ink px and `jab#1` 477 near-ink px in the gap ROI are the arm and torso ink outlines, not a sealed pocket) — 2/2 OK.
- **Hitboxes:** read live from `scripts/game_data.gd` `ATTACKS` (`lp`, `hp`, `hk`, `chk`), `[x_forward, y_from_feet, width, height]`. Cell rect = x `170+x_forward`…`+width`, y `386+y_from_feet-height`…`386+y_from_feet`.
- **Strike point:** forward-most knuckle / heel contact edge for `jab`, `straight`, `hk`; sweep-boot centre for `chk`. Measured from the built cell, checked opaque and inside the real box.

| Pose | Cell bbox x / y | Size | Margins L/R/T/B | Lowest row | Anchor x (feet) | Err | Holes | Cleanup px | Status |
| --- | --- | ---: | --- | ---: | ---: | ---: | ---: | ---: | --- |
| `jab#0` | x84..262 y36..385 | 179×350 | L84 R217 T36 B14 | 385 | 170.3 | +0.31 | 0 | 9,755 | OK |
| `jab#1` | x64..315 y35..385 | 252×351 | L64 R164 T35 B14 | 385 | 170.3 | +0.33 | 0 | 11,420 | OK |
| `jab#2` | x84..260 y38..385 | 177×348 | L84 R219 T38 B14 | 385 | 169.9 | −0.12 | 0 | 8,919 | OK |
| `straight#0` | x89..334 y36..385 | 246×350 | L89 R145 T36 B14 | 385 | 169.9 | −0.15 | 0 | 8,221 | OK |
| `straight#1` | x11..252 y36..385 | 242×350 | L11 R227 T36 B14 | 385 | 170.4 | +0.41 | 0 | 7,268 | OK |
| `straight#2` | x100..258 y36..385 | 159×350 | L100 R221 T36 B14 | 385 | 169.9 | −0.14 | 0 | 7,389 | OK |
| `hk#0` | x122..289 y36..385 | 168×350 | L122 R190 T36 B14 | 385 | 170.3 | +0.25 | 0 | 12,335 | OK |
| `hk#1` | x12..340 y41..385 | 329×345 | L12 R139 T41 B14 | 385 | 169.6 | −0.43 | 0 | 6,432 | OK |
| `hk#2` | x64..309 y39..385 | 246×347 | L64 R170 T39 B14 | 385 | 170.4 | +0.37 | 0 | 11,503 | OK |
| `chk#0` | x66..300 y158..385 | 235×228 | L66 R179 T158 B14 | 385 | 170.2 | +0.20 | 0 | 9,251 | OK | (after S1)
| `chk#1` | x98..354 y152..385 | 257×234 | L98 R125 T152 B14 | 385 | 170.3 | +0.33 | 0 | 5,317 | OK | (after S1)
| `chk#2` | x85..272 y156..385 | 188×230 | L85 R207 T156 B14 | 385 | 169.6 | −0.43 | 0 | 8,072 | OK | (after S1)

### Pose 2 hitbox overlay check (active hit pose)

| Pose | Real hitbox (cell px) | Game box | Strike point | Limb px | In box px | Limb in box | Strike in box | Status |
| --- | --- | --- | ---: | ---: | ---: | ---: | --- | --- |
| `jab#1` | x220..320 y80..128 | 50–150 fwd / 258–306 high | (311,107) | 742 | 742 | 100% | YES | OK |
| `straight#1` | x226..354 y64..122 | 56–184 fwd / 264–322 high | (250,100) | 642 | 380 | 59% | YES | OK |
| `hk#1` | x228..364 y44..114 | 58–194 fwd / 272–342 high | (340,107) | 1,962 | 372 | 19% | YES | OK |
| `chk#1` | x212..378 y238..288 | 42–208 fwd / 98–148 high | (318,283) | 1,155 | 916 | 79% | YES | OK | (after S1)

Fit notes visible on the overlay:
- **`jab#1`:** lead glove is 100% inside the `lp` box.
- **`straight#1`:** knuckles and fist centre are inside the `hp` box; the wrist/back half of the glove starts behind the box left edge (59% of glove px inside).
- **`hk#1`:** the rightmost heel contact edge (340,107) is inside the `hk` box; the upper boot overlaps the box (19% of boot px), the lower heel hangs below the box bottom.
- **`chk#1`:** sweeping shin and boot sit in the sweep box height band; boot centre is inside and 79% of boot px are inside; toe tip x354 ends 24 px inside the box right edge (after size-normalization pass S1; before S1 it was 78% with toe tip x400, 22 px past the box end).

## Batch 1 in the real config (Batch 0 + Batch 1 G3 milestone)

> Superseded by the Batch 0 + Batch 1 + Batch 2 G3 builder check in the Batch 2 section below (24 clips / 48 frames / 3840×2400).

`tools/sprite_configs/volt.py` now carries the four approved Batch 1 clips next to Batch 0. The strip, scale, raw path and animation tables live in `tools/sprite_configs/volt_common.py` (`BATCH1_*`): strips `jab`, `straight`, `hk`, `chk` use the shared pocket-seal split, the approved G2 fit scales (`jab` 350/660, `straight` 350/650, `hk` 0.605, `chk` 0.58), the approved raw copies in `attack_strips/raw` (each strip has a `raw` path relative to the movement raw folder) and the same fps and loop flags as Kaito and Titan (`jab` 14, `straight` 10, `hk` 7, `chk` 8; not looping). The `post_frame` cleanup hook still snaps interior gold to the two cloth tones.

Run `python3 tools/make_sprites.py tools/sprite_configs/volt.py`, then `python3 docs/design/volt/movement_strip/make_g3_check.py` from the repo root. Full numbers are in [`../movement_strip/g3_check_report.txt`](../movement_strip/g3_check_report.txt) and the board is [`../movement_strip/g3_review_board.png`](../movement_strip/g3_review_board.png).

- **Builder:** exit OK; 0 `PROBLEM` lines; `quality: enclosed holes >=30px = 0`; atlas **3840×2000 RGBA** (36 frames, 5 rows × 8 columns, 4 spare cells); 20 animations; 36 frames; 4 review pages.
- **G2 match:** 36/36 cells (24 Batch 0 + 12 Batch 1) are pixel-identical to the approved G2 cells; 12/12 Batch 1 cells are in the atlas; alpha unchanged.
- **Two-tone cleanup:** 361,761 px changed in 36/36 poses (Batch 0 255,879 + Batch 1 105,882).
- **Geometry:** 0 overflow, 0 enclosed holes ≥30 px, 0 ground-line mismatches, 0 border cuts, max anchor error 0.50 px; min margins L 11 px, R 125 px, T 35 px, B 14 px. Heights steady for Jab / Straight / HK; `chk` 228/234/230 px after size-normalization pass S1 (200–270 px band).
- **Clip coverage (Batch 0 + Batch 1 milestone):** 20/31 clips present; 11 clips / 34 frames pending at that point (Batch 2 has since passed G2 and joined the config: 24/31 clips, 48 frames, atlas 3840×2400; 7 clips / 22 frames remain in Batches 3–4). Full target stays 70 frames, 9 rows = 3840×3600.
- **Wired (G4):** `tools/build_volt_frames.gd` compiles `volt_frames.tres`; `SPRITE_SHEETS` has `"volt"`; the 31-clip in-game proof passes 567/567 checks (see [G4](#g4-compile-wiring-and-in-game-proof-pass)).

## G2 fit retakes (raw strips updated after the G2 check)

The first G2 crop pass exposed three fit blockers: `straight` pose 2 overflowed the left cell edge by 20 px at feet anchor x=170; `chk` pose 2 had the sweeping boot on the floor, entirely below the 98–148 high sweep box; `hk` pose 2 left the high open hand 2 px from the cell border. Poses 1 and 3 were already clean. Only pose 2 was redrawn in each of those three strips; `jab` was not touched by the fit retakes (its rear-arm/gap retouch is a separate later step, see below).

- **`straight` pose 2:** trailing lead arm and kicked-back boot tucked 90 px right in source space (rigid for source x≤80, linear taper to 0 at x=380); torso, punching arm and planted boot did not move. Source pose 808×1039 → fitted bbox 718×1039. Raw strip pose 505→449 px wide; layout widths 457/449/296, gaps 60/60, edge 35.
- **`chk` pose 2:** sweeping leg lifted 41° CCW around the hip (pivot 395,535 in source component space); planted hand, tucked leg, torso, head and free arm stay in place. Source pose 861×846 → fitted bbox 928×846. Raw pose 513→553 wide; layout widths 379/553/356, gaps 24/24, edge 28. Raw heights unchanged 368/504/436.
- **`hk` pose 2:** high open hand and forearm tucked 18 px from the left edge (rigid for strip-pose x≤18, taper to 0 at x=130). Strip pose 561×570 → fitted bbox 543×570. Raw layout widths 278/543/406, gaps 47/48, edge 35. Raw heights unchanged 578/570/574.
- The **G1 check was re-run on the rebuilt strips and passes 12/12** (see below). `compose_g2_retake.py` reads the kept poses 1 and 3 for `straight` and `chk` from the immutable pre-G2 backups (`straight_pre_g2.jpg`, `chk_pre_g2.jpg`) and `hk` from `../retake/hk_pre_gapfix.jpg`; `retouch_skin_mask.py` then runs on the composed strips to apply the skin/cowl fix and the Jab arm/gap fix (see the next two sections). Repeat rebuilds are byte-identical (same raw strips, cells, reports and boards). Sources, fitted pose PNGs, pre-G2 and pre-skin backups and scripts are in `.tools/volt_attacks/batch1/g2/retake/`; notes are in its README. This sequence supersedes the earlier G1 compose sequence. Full rebuild from raw art:
  `python3 .tools/volt_attacks/batch1/g2/retake/retouch_g2_fit.py && python3 .tools/volt_attacks/batch1/g2/retake/compose_g2_retake.py && python3 .tools/volt_attacks/batch1/g2/retake/retouch_skin_mask.py && python3 docs/design/volt/attack_strips/make_batch1_review.py && python3 docs/design/volt/attack_strips/make_batch1_g2.py`

## Skin palette and HK#1 cowl fix (raw strips rebuilt after the G2 fit retakes)

The first G2 previews showed two design mismatches: the four raw strips painted exposed skin in different light-tan to orange-brown tones, and `simplify_suit_gold` snapped some of those pixels to suit gold, so the faces changed tone between raw and G2 previews; `hk` pose 2 (the Spin Kick hit pose) also had silver hair on the side/back of the skull and an exposed ear, where the design has a navy cowl.

- **Skin:** `retouch_skin_mask.py` reads the immutable pre-skin backups (`jab_pre_skin.jpg`, `straight_pre_skin.jpg`, `hk_pre_skin.jpg`, `chk_pre_skin.jpg` in `.tools/volt_attacks/batch1/g2/retake/`) and recolors exposed face pixels inside trimmed face polygons to the design palette: shadow `110,64,42`, base `154,92,61` (`#9A5C3D` Warm Skin), light `184,118,74`. Tone comes from each pose's median skin luminance (shadow < 0.75× median, light > 1.07× median, else base). The new brown tones have `g−b < 70`, so `simplify_suit_gold` no longer snaps skin to suit gold. The raw art puts the suit collar directly under the jaw, so no neck is exposed; the polygons stop at the jaw ink line.
- **`hk` pose 2 cowl:** side hair and exposed ear are repainted as Midnight Navy cowl (`30,38,70`) with an ink hairline, ink bottom edge and a cyan temple bolt (`39,227,234`); the outer silhouette ink, silver top hair and face stay. Eye, jaw, teeth and shoulder are not covered.
- **Result:** all 12 raw faces and all 12 G2 cells use one skin palette. G2 `skin_check` passes 12/12 cells (min near-palette 92.9% of skin px; per-pose medians in the report) and `cowl_check` passes on `hk#1` (90% navy in the side panel, bolt 56 px, side hair 0 px, exposed side skin 0 px). Alpha is unchanged, so bbox, height, anchor, margin, ground and hitbox numbers are the same as before the retouch. Rebuilt raw copies hash-match `.tools/sprites/raw_volt/` 4/4; the G1 check passes 12/12.
- `compose_g2_retake.py` reads the pre-skin backups (`straight_pre_g2.jpg`, `chk_pre_g2.jpg`, `../retake/hk_pre_gapfix.jpg`), so `retouch_skin_mask.py` must run **after** `compose_g2_retake.py`. `retouch_skin_mask.py` reads `*_pre_skin.jpg`, so repeat runs are byte-identical.

## Jab arm and gap fix (raw strip rebuilt after the skin/cowl retakes)

Two review findings on the Batch 1 preview cells: `jab#0` and `jab#1` showed solid black spaces between the rear arm and the chest, and the `jab#1` rear arm twisted the wrong way (palm-out hand, splayed fingers, one finger hooked across the belt).

- **Cause:** the shared cutout (`chroma_cutout` in `tools/make_sprites.py`) paints every enclosed green pocket with ink. In the `jab` raw strip both rear arms touched the torso, so both arm-to-torso gaps were closed green pockets, and the cells got ink fill. In addition, the `jab#1` rear arm was pressed flat to the hip with an open palm. Raw pose 1 needed a wider gap mouth as well, because the shared `split_volt` pocket seal closes narrow gaps again.
- **`jab#0` (raw pose 1):** the hanging rear arm bends outward below the armpit (smooth bend, 0 px at the armpit to 18 px at the hand; shoulder and deltoid untouched). The thumb and palm clear the torso and hip, and the torso side panel behind the old thumb is rebuilt from clean rows below. The arm-to-torso gap and the lower hand-to-hip gap now connect to the outer green.
- **`jab#1` (raw pose 2):** the palm-out hand and the finger across the belt are erased; the torso side panel edge behind them is rebuilt. The gold upper arm, cyan cuff, gauntlet and wrist seam stay. The relaxed hanging hand from the fixed `jab#0` is scaled to 0.90 and tucked under the wrist seam, so the rear arm hangs open beside the hip with a clear green gap from armpit to below the hand.
- **Checks:** both gaps are open cell background in G2: `gap_check` passes 2/2 (`jab#0` 4/4 and `jab#1` 4/4 5×5 sample blocks clear; the near-ink px in the gap ROI are the arm and torso outlines, under the 900 px gate). G1 raw check still passes 12/12 with 5/5 gap sample points flat green and 0 px thick black fill; `jab` heights stay 660/661/656, gaps 52/52, edge 35 px. Alpha is unchanged in both cells (bbox, anchor, margins and `jab#1` hitbox 742/742 px in box stay the same).
- **Script:** `retouch_jab_arm.py` holds `fix_jab_arms()`; `retouch_skin_mask.py` calls it on `jab_pre_skin.jpg` **before** the skin recolor, so the raw strip is rebuilt from the immutable backup and repeat runs stay byte-identical. The rebuild command is unchanged (it runs inside the `retouch_skin_mask.py` step). Run `python3 .tools/volt_attacks/batch1/g2/retake/retouch_jab_arm.py` for a before/after preview in `/tmp/jab_arm_preview` (no raw change).

## G1 raw strip checks (current strips, G1 approved)

Run `python3 docs/design/volt/attack_strips/make_batch1_review.py` from the repo root. Full numbers are in [`batch1_g1_check_report.txt`](batch1_g1_check_report.txt).

- **Flat chroma green:** every strip has a perfectly flat green border (`jab` `(82,204,44)`, `straight` `(78,205,40)`, `hk` `(77,204,37)`, `chk` `(80,205,43)`; 0 channel deviation on every border pixel). No shadow, floor marks, dust, speed lines, glow or baked FX.
- **Pose split:** shared builder `chroma_cutout` + `remove_specks` + `split_components` finds **3/3 components on every strip** — 12/12 poses, one row, no touching or overlap.
- **Layout:** gaps **24–60 px**; edge clearance **28–38 px**; shared baseline per strip (baseline spread 0 px); no cropped hands, hair or boots. Standing heights: `jab` 660/661/656, `straight` 650/650/650, `hk` 578/570/574. `chk` low sweep heights 368/504/436 (pose 2 raises the free arm).
- **Open limb gaps:** the gaps in `jab` poses 1–2 and `hk` pose 1 are flat chroma green with clean ink contours, not solid black fill. G1 check samples **5/5 gap points flat green**, **0 px thick black fill**. The rebuilt `jab` gaps are also open to the outer green so the shared cutout keeps them transparent in G2 (`gap_check` 2/2, see above).
- **Holes:** 0 enclosed transparent holes ≥30 px inside any pose.
- **Facing/details:** all figures face right 3/4 (`hk` pose 1 is the planned three-quarter back pivot); model-sheet costume details present, including the agreed Warm Skin `#9A5C3D` palette on all 12 faces and the navy side cowl with cyan temple bolt on `hk` pose 2; no cape, armor, extra emblem, halftone dots, FX or text.

| Clip | Move | Poses | Raw heights (px) | Gaps (px) | Edge clear | Flat green | Holes ≥30 px | G2 hitbox cell rect (px) |
| --- | --- | ---: | --- | --- | ---: | --- | ---: | --- |
| `jab` | Buzzer Jab | 3/3 | 660 / 661 / 656 | 52 / 52 | 35 px | `(82,204,44)` | 0 | x220..320 y80..128 |
| `straight` | Live-Wire Cross | 3/3 | 650 / 650 / 650 | 60 / 60 | 35 px | `(78,205,40)` | 0 | x226..354 y64..122 |
| `hk` | Spotlight Spin Kick | 3/3 | 578 / 570 / 574 | 47 / 48 | 35 px | `(77,204,37)` | 0 | x228..364 y44..114 |
| `chk` | Breakdance Sweep | 3/3 | 368 / 504 / 436 | 24 / 24 | 28 px | `(80,205,43)` | 0 | x212..378 y238..288 |

## Pose reads (left to right)

| Clip | Pose 1 | Pose 2 (hit pose) | Pose 3 |
| --- | --- | --- | --- |
| `jab` | Lead shoulder rolled forward, lead fist half-cocked by the cheek, rear hand open and low by the hip, confident grin | Compact head-height lead jab; shoulder and hips drive forward, front foot/heel lifted, rear open hand flicked back by the hip | Shoulder-roll recovery: lead fist snapped across the chest, shoulder rolled up, rear hand back in high guard, grin |
| `straight` | Rear hand low by the rear hip, lead arm sweeps out to the side with an open hand, rear heel lifted, torso coiled | Rear-hand corkscrew cross at head height; chest rotates open, lead arm tucked back like a tail, rear heel kicked high | Snap-back guard: punching arm returns high, lead hand open and low, chin lifted with a grin |
| `hk` | Three-quarter back pivot on the planted support foot, folded kicking knee, arms wrapped for torque, cyan spine seam visible | Grounded back-spin high heel kick at head height, torso leaning away, one open hand flung high and the other low, grin in profile | Wide showman "ta-da" landing: one open hand presented out and up, other hand back in guard |
| `chk` | One-hand hand plant beside the hip, lead knee bent, head up with a grin, free arm reaching straight out at shoulder height with an open hand | One-hand windmill sweep: shoulder stacked over the planted hand, head up off the floor, sweeping leg extended across the front hitbox, other leg tucked, free arm flung high | Grounded cross-leg pop: shins crossed under the body, low open hand pushing off the floor, rear fist high in a shoulder-pop guard, grin and snug cowl |

## Review fixes before this pack

- **G1 retakes:** `jab` pose 2 open counter-hand + lifted front heel and pose 3 shoulder-roll recovery; `straight` pose 1 replaced with one chest bolt / rear heel lift / clean two-tone cyan trim; `hk` pose 2 rebuilt with one open hand high and one low, clean boot heel, belt buckle and chest bolt; `chk` pose 1 hand plant with free arm reaching out, pose 2 windmill rebuilt with head up and clean bolt/belt, pose 3 grounded cross-leg pop; `jab` 1–2 and `hk` 1 black negative space replaced with flat green and ink contours.
- **G2 fit retakes:** `straight` pose 2 trailing limbs tucked; `chk` pose 2 sweep leg raised 41° into the sweep hitbox; `hk` pose 2 high hand tucked from the border. Poses 1 and 3 keep the approved G1 drawings with no pose edits (the rebuilt raw JPG re-encodes them; same split, bbox and raw heights).
- **Skin & cowl fix:** exposed face skin on all 12 poses recolored at source to design Warm Skin `#9A5C3D` (3-tone palette); `hk` pose 2 side hair + exposed ear repainted as navy cowl with a cyan temple bolt (silver top hair kept). Raw strips, G2 cells, reports and boards rebuilt; G1 passes 12/12, G2 skin 12/12, HK#1 cowl OK.
- **Jab arm & gap fix:** `jab` pose 1 rear arm bent outward and `jab` pose 2 palm-out hand replaced with a relaxed hanging hand under the wrist seam; both arm-to-torso gaps open to the outer green. Raw strip, G2 cells, reports and boards rebuilt; G1 passes 12/12, G2 gap check 2/2, no black spaces in `jab#0` / `jab#1`.
- **G1 gap fix guard:** `compose_g2_retake.py` rebuilds `hk` pose 1 from the pre-gapfix backup and repaints its clean gap with `fix_black_gaps.fix_strip` (the fixed enclosed green gap would otherwise be darkened by the shared cutout); `compose_g2_retake.py` leaves `jab` alone, and the later `retouch_skin_mask.py` step applies the `jab` arm/gap fix from `jab_pre_skin.jpg`.

## Batch 2 — grounded normals (G2 passed, in Volt config, G3 builder check; G1 retake pass v1.2 + G2 retakes v1.3)

Batch 2 covers the four remaining grounded normals: Switch-Step Snap (`lk`, standing LK), Low Buzzer (`clp`, crouch LP), Thunder-Screw Uppercut (`chp`, crouch HP grounded) and Toe-Tap Flick (`clk`, crouch LK). Four strips × three poses = **12 poses** in `raw/` at 1392×752 RGB JPG on flat chroma green `(80,205,43)`. The **12 G2 design cells** are in [`g2/cells/`](g2/cells/) (`lk_0..2.png`, `clp_0..2.png`, `chp_0..2.png`, `clk_0..2.png`; next to the 12 Batch 1 cells). Run `python3 docs/design/volt/attack_strips/make_batch2_review.py` for G1 and `python3 docs/design/volt/attack_strips/make_batch2_g2.py` for G2 from the repo root; full numbers are in [`batch2_g1_check_report.txt`](batch2_g1_check_report.txt) and [`batch2_g2_check_report.txt`](batch2_g2_check_report.txt), and the boards are [`batch2_review_board.png`](batch2_review_board.png) and [`batch2_g2_review_board.png`](batch2_g2_review_board.png).

**G1 retake pass (v1.2):** `chp` pose 1 extra third glove under the rear thigh removed (the near arm across the body and the far glove on the front knee stay; open green between-legs gap); `lk` pose 2 and `clp` pose 3 open gloves redrawn to show 5 digits (thumb + 4 fingers); `clk` pose 1 lead shoulder and bent arm redrawn (side bump removed); `chp` pose 2 replaced with a grounded boxing uppercut: forward lunge with the rear leg driving, bent punching arm raises the fist to chin height in front of the face, lead fist pulled down to the hip, open green gaps at the under-nose, fist-to-chin and arm-to-chest. Selected sources: `lk/raw_p2d.jpg`, `clp/raw_p3c.jpg`, `clk/raw_p1b.jpg`, `chp/raw_p1b.jpg` (retouched pose 1) and `chp/raw_p2c.jpg` (working copies and rejected candidates in `.tools/volt_attacks/batch2/` and `retake/`).

The Batch 2 G1 raw check passes on the post-G2 strips (v1.3): **12/12 poses, 4/4 clips**. Flat green with 0 border deviation; shared builder `chroma_cutout` + `remove_specks` + `split_components` gives 3/3 components on every strip; gaps 26–151 px; edge clearance 35 px on every strip; baseline spread 0 px on every strip (limit 4 px); 0 enclosed transparent holes ≥30 px; 30/30 open-gap sample points flat green with 0 px thick black fill inside the gap windows and minimum gap-window green fraction 0.70 (limit 0.60). Cyan-trim check: teal-leaning cyan **56 / 47,973 px (0.29% worst strip; limit 2%)** after a source-side two-tone cyan remap (light `48,228,232`, shade `40,147,153`) in `.tools/volt_attacks/batch2/clean_cyan_batch2.py` before `chroma_cutout`; no ink stipple. (Before the G2 retakes, v1.2: gaps 26–133 px, baseline spread 0–1 px with `chp` pose 3 on row 711, min window green 0.67, cyan 43 / 48,144 px = 0.21%.) Raw heights (px): `lk` 650/618/652, `clp` 531/546/612, `chp` 610/637/619, `clk` 615/621/631. Height rules: `lk` span ≤ 40 px, `clp` each pose 450–700 px, `chp` each pose 550–700 px, `clk` span ≤ 40 px. Copy sync: Batch 2 raw copies 4/4 match `.tools/sprites/raw_volt/`; Batch 1 raw copies 4/4 and Batch 0 raw copies 12/12 unchanged.

| Clip | Move | Poses | Raw heights (px) | Gaps (px) | Edge clear | Flat green | Holes ≥30 px | Ink-shadow scan (info) |
| --- | --- | ---: | --- | --- | ---: | --- | ---: | --- |
| `lk` | Switch-Step Snap | 3/3 | 650 / 618 / 652 | 151 / 151 | 35 px | `(80,205,43)` | 0 | 70 px, max blob 37 px |
| `clp` | Low Buzzer | 3/3 | 531 / 546 / 612 | 27 / 26 | 35 px | `(80,205,43)` | 0 | 57 px, max blob 21 px |
| `chp` | Thunder-Screw Uppercut | 3/3 | 610 / 637 / 619 | 35 / 34 | 35 px | `(80,205,43)` | 0 | 398 px, max blob 183 px |
| `clk` | Toe-Tap Flick | 3/3 | 615 / 621 / 631 | 58 / 59 | 35 px | `(80,205,43)` | 0 | 37 px, max blob 26 px |

The ink-shadow scan is information only: the thick near-black areas are jaw, pec-crease and armpit ink shading inside the figure, not filled limb gaps; all open limb-gap windows are flat green (`chp` pose 1 between-legs gap; pose 2 windows: under-nose, fist-to-chin, arm-to-chest).

Pose reads:

- `lk` — 1 grounded heel-pop weight switch: support foot planted, lead knee lifted, rear fist high and lead fist low; 2 straight snap kick: support foot planted, kicking leg extended to the right, rear fist high and spread five-digit lead glove (thumb + 4 fingers); 3 staggered landing: both boots on the floor, wide stance, both fists in high guard, clear green gap between the legs.
- `clp` — 1 sprinter duck: deep low lunge, rear arm swept straight back with open hand, lead fist half-cocked; 2 low buzz: short straight lead-hand snap at chest height, rear arm back as counterweight; 3 shrug-up: crouch guard, rear fist forward, open five-digit lead glove low (thumb + 4 fingers), shoulders up.
- `chp` — 1 deep grounded coil: crouch on both feet, near arm across the body with the fist at chest height, far glove low on the front knee, head up, two arms only; 2 thunder screw: grounded lunge uppercut, rear leg driving with both boots on the floor, bent punching arm raises the fist to chin height in front of the face with the elbow tucked low, lead fist pulled down to the hip, open green gap between the raised arm and the chest/face; 3 grounded snap-back: wide stance with both boots planted, rear fist high guard, lead hand across the chest.
- `clk` — 1 crouch load: support foot planted, lead knee raised with the lead foot tucked, rear fist high and lead fist in front of the chest, clean lead shoulder; 2 toe-tap: low soccer-style flick at shin height with both open hands spread wide; 3 bounce back: crouch guard, lead foot under the hips, rear heel lifted.

Pose notes: `lk` pose 1 lead hand is a low glove fist, not an open hand; `lk` pose 3 is a wide staggered landing, not a tight cross-step; `clk` pose 1 keeps the lifted rear boot tucked under the body. The earlier 4-digit open-glove notes are fixed: `lk` pose 2 and `clp` pose 3 show five-digit open gloves. These are raw-art notes; the G2 retakes below bring pose 2 of `lk` and `chp` into the live boxes.

### Batch 2 G2 fit retakes (v1.3)

Two pose 2 drawings were retaken for the G2 fit and hitbox check; poses 1 and 3 are unchanged. Sources, fitted PNGs, backups and scripts are in `.tools/volt_attacks/batch2/g2/retake/` (see its README).

- **`lk` pose 2** (from `lk/raw_p2d.jpg`, source component 751×1005 → fitted bbox 691×1005): the lifted leg is swung down about the hip and tucked, so the kick sits inside the live box. Polar warp around the hip pivot H=(350,470) in source component space: angle +10.0° clockwise, radial tuck 0.78× (r ramp 45–135 px), angular window −18°…46° with a feather to zero at −34°…56°. Head, hand/arm, chest and support leg stay unchanged (ROI diff ≤3 px). The raised-hand finger pocket keeps its original 193 px seal. Strip pose 425×618 at left 115, top 54; boot limb bbox x285..336 y153..204.
- **`chp` pose 2** (from `retake/cand/chp_p2_pose7_fix.jpg` = `chp/raw_p2c.jpg`): the raised arm moves 10 px further right and down at the source (DX 24, DY 18 total from the generated pose 7; was 14, 8). This opens the under-nose gap mouth past the shared pocket-seal split (bottleneck clearance 3→5 px, 0 enclosed pocket px after the JPEG q96 round trip); pose invariants still pass (pocket green 0.93, enclosed green max 1 px). Source pose 736×1061 → strip 442×637.
- **Raw strips rebuilt:** `lk` widths 276/425/319 (gaps 151/151), heights 650/618/652; `chp` widths 397/442/413 (gaps 35/34), heights 610/637/619; `clp` and `clk` unchanged. Raw copies hash-match `.tools/sprites/raw_volt/` 4/4; Batch 1 4/4 and Batch 0 12/12 unchanged. G1 check re-run on the rebuilt strips: **PASS 12/12** (`lk` gap-window green min 0.91, `chp` 0.70; gap samples 7/7 and 12/12 flat green; 0 px thick black fill).

Rebuild chain (from the source pose JPGs in `.tools/volt_attacks/batch2/<clip>/`):

```sh
python3 .tools/volt_attacks/batch2/retake/edits/chp_p2_pose7_fix.py
cp .tools/volt_attacks/batch2/retake/cand/chp_p2_pose7_fix.jpg .tools/volt_attacks/batch2/chp/raw_p2c.jpg
python3 .tools/volt_attacks/batch2/clean_cyan_batch2.py
python3 .tools/volt_attacks/batch2/compose_batch2.py
python3 .tools/volt_attacks/batch2/g2/retake/retouch_g2_fit.py
python3 .tools/volt_attacks/batch2/g2/retake/compose_g2_retake.py
python3 docs/design/volt/attack_strips/make_batch2_review.py
python3 docs/design/volt/attack_strips/make_batch2_g2.py
```

`compose_batch2.py` writes all four raw strips from the G1 sources, so `compose_g2_retake.py` must run after it: it rebuilds `raw/lk.jpg` and `raw/chp.jpg` from the immutable backups `lk_pre_g2.jpg` / `chp_pre_g2.jpg` (poses 1 and 3) plus the fitted pose 2s, then syncs `.tools/sprites/raw_volt/`. `chp/raw_p1b.jpg` comes from `python3 .tools/volt_attacks/batch2/retake/edits/chp_p1_armfix.py` (run it first if that retouched source is missing).

### Batch 2 G2 crop, pose, gap and hitbox checks (passed)

Run `python3 docs/design/volt/attack_strips/make_batch2_g2.py` from the repo root. Full numbers are in [`batch2_g2_check_report.txt`](batch2_g2_check_report.txt).

- **Cell spec:** 480×400 px, one pose per cell, transparent background. Feet on ground line **y = 386** (lowest opaque row 385) in 12/12 cells; anchor **x = 170** (feet band) with max error **0.50 px**. 0 overflow, 0 border cuts, 0 enclosed holes ≥30 px. Min margins: **L 50 px, R 137 px, T 16 px, B 14 px**.
- **Fit scales (same values in `tools/sprite_configs/volt.py`):** `lk` 350/652 = 0.536810; `clp` 330/612 = 0.539216; `chp` 370/637 = 0.580848; `clk` 330/631 = 0.522979. Size-normalization pass S1 per-pose multipliers (`BATCH2_FRAME_SCALE_MUL`): `lk` pose 1 x1.04; `clp` pose 0 x1.03, pose 2 x1.065; `chp` pose 0 x0.847, pose 2 x0.972 (pose 1 stays x1.0); `clk` pose 0 x0.90, pose 1 x1.075, pose 2 x1.066. Cell heights after S1: `lk` 349/345/350, `clp` 295/294/351, `chp` 300/370/349, `clk` 289/349/352 (before S1: 349/332/350, 286/294/330, 354/370/360, 322/325/330).
- **Suit cleanup:** `simplify_suit_gold` applied after every cell (12/12 poses, **97,669 px** changed; interior gold snapped to the two cloth tones, ink/edges/other colours/alpha untouched).
- **Skin:** exposed skin is near the agreed Warm Skin palette in 12/12 cells (min 91.0% of skin px near the 3 design tones; per-pose medians and counts in the report).
- **Open limb gaps:** `gap_check` samples the built cells in gap windows mapped from raw strip coords: every 5×5 sample block clear, window clear alpha ≥ 0.60, near-ink px ≤ 60. **6/6 poses OK** (`lk#1` 3/3, `lk#2` 2/2, `clp#1` 3/3, `chp#0` 4/4, `chp#1` 6/6, `clk#1` 2/2); no ink pocket seal; `chp#1` under-nose / fist-to-chin / arm-to-chest gaps stay clear.
- **Hitboxes:** read live from `scripts/game_data.gd` `ATTACKS` (`lk`, `clp`, `chp`, `clk`). Cell rect = x `170+x_forward`…`+width`, y `386+y_from_feet-height`…`386+y_from_feet`. The `chp` box top is y = −94, 94 px above the cell; only y 0..96 is on the cell.
- **Strike point:** forward-most boot toe / glove contact edge (`lk`, `clp`, `clk`) or top of the uppercut fist (`chp`), measured from the built cell and checked opaque and inside the real box.

| Pose | Cell bbox x / y | Size | Margins L/R/T/B | Lowest row | Anchor x (feet) | Err | Holes | Cleanup px | Status |
| --- | --- | ---: | --- | ---: | ---: | ---: | ---: | ---: | --- |
| `lk#0` | x135..282 y37..385 | 148×349 | L135 R197 T37 B14 | 385 | 169.6 | −0.39 | 0 | 6,492 | OK |
| `lk#1` | x113..349 y41..385 | 237×345 | L113 R130 T41 B14 | 385 | 169.8 | −0.17 | 0 | 6,336 | OK | (after S1)
| `lk#2` | x90..260 y36..385 | 171×350 | L90 R219 T36 B14 | 385 | 169.9 | −0.09 | 0 | 6,306 | OK |
| `clp#0` | x69..292 y91..385 | 224×295 | L69 R187 T91 B14 | 385 | 169.7 | −0.34 | 0 | 7,897 | OK | (after S1)
| `clp#1` | x77..316 y92..385 | 240×294 | L77 R163 T92 B14 | 385 | 169.8 | −0.18 | 0 | 7,581 | OK |
| `clp#2` | x42..282 y35..385 | 241×351 | L42 R197 T35 B14 | 385 | 170.5 | +0.46 | 0 | 9,661 | OK | (after S1)
| `chp#0` | x87..281 y86..385 | 195×300 | L87 R198 T86 B14 | 385 | 169.8 | −0.18 | 0 | 8,367 | OK | (after S1)
| `chp#1` | x51..307 y16..385 | 257×370 | L51 R172 T16 B14 | 385 | 170.5 | +0.48 | 0 | 12,692 | OK |
| `chp#2` | x58..290 y37..385 | 233×349 | L58 R189 T37 B14 | 385 | 170.5 | +0.46 | 0 | 8,198 | OK | (after S1)
| `clk#0` | x70..244 y97..385 | 175×289 | L70 R235 T97 B14 | 385 | 170.0 | −0.03 | 0 | 7,815 | OK | (after S1)
| `clk#1` | x54..326 y37..385 | 273×349 | L54 R153 T37 B14 | 385 | 169.5 | −0.47 | 0 | 7,433 | OK | (after S1)
| `clk#2` | x48..242 y34..385 | 195×352 | L48 R237 T34 B14 | 385 | 170.4 | +0.43 | 0 | 8,891 | OK | (after S1)

#### Batch 2 pose 2 hitbox overlay check (active hit pose)

| Pose | Real hitbox (cell px) | Game box | Strike point | Limb px | In box px | Limb in box | Strike in box | Status |
| --- | --- | --- | ---: | ---: | ---: | ---: | --- | --- |
| `lk#1` | x224..344 y144..194 | 54–174 fwd / 192–242 high | (343,146) | 994 | 976 | 98% | YES | OK | (after S1)
| `clp#1` | x218..320 y130..176 | 48–150 fwd / 210–256 high | (314,164) | 997 | 992 | 99% | YES | OK |
| `chp#1` | x212..314 y−94..96 | 42–144 fwd / 290–480 high | (290,81) | 823 | 280 | 34% | YES | OK |
| `clk#1` | x216..332 y212..268 | 46–162 fwd / 118–174 high | (324,233) | 2,635 | 2,175 | 83% | YES | OK | (after S1)

Fit notes:
- **`lk#1`:** boot toe and front edge inside the box; the lower heel hangs 3 px below the box bottom y194 (98% of boot px in box; after size-normalization pass S1; before S1: 85%, heel 10 px below).
- **`clp#1`:** lead glove fully inside the box (99% of glove px).
- **`chp#1`:** top of the uppercut fist is 15 px inside the box bottom line y96; the box top y−94 is above the cell and the glove body below y96 sits below the box (34% of glove px in box). The overlay draws the off-cell box top as a red top-edge bar.
- **`clk#1`:** boot toe inside the box; the heel hangs 19 px below the box bottom y268 (83% of boot px in box; the boot centroid is also inside the box; after size-normalization pass S1; before S1: 62%, heel 26 px below).

### Batch 2 in the real config (G3 builder check, Batch 0 + Batch 1 + Batch 2 scope)

> Superseded by the Batch 0 + Batch 1 + Batch 2 + Batch 3 G3 builder check in the Batch 3 section below (28 clips / 60 frames / 3840×3200).

`tools/sprite_configs/volt_common.py` carries the Batch 2 tables (`BATCH2_*`: strips `lk`, `clp`, `chp`, `clk` with the shared pocket-seal split, the G2 fit scales, the G1 raw copies in `attack_strips/raw`, and 3-pose animations: `lk` 9.0 fps, `clp` 9.0 fps, `chp` 8.0 fps, `clk` 9.0 fps; none loop). `volt_common.py` also exports plan-ordered attack tables (`ATTACK_*`: `jab`, `straight`, `lk`, `hk`, `clp`, `chp`, `clk`, `chk`), which `volt.py` and `make_g3_check.py` share. `tools/sprite_configs/volt.py` builds `ANIMS = Batch 0 + ATTACK_ANIMS` (24 clips); the `post_frame` cleanup hook is unchanged.

Run `python3 tools/make_sprites.py tools/sprite_configs/volt.py`, then `python3 docs/design/volt/movement_strip/make_g3_check.py` from the repo root. Full numbers are in [`../movement_strip/g3_check_report.txt`](../movement_strip/g3_check_report.txt) and the board is [`../movement_strip/g3_review_board.png`](../movement_strip/g3_review_board.png).

- **Builder:** exit OK; 0 `PROBLEM` lines; `quality: enclosed holes >=30px = 0`; atlas **3840×2400 RGBA** (48 frames, 6 rows × 8 columns, 0 spare cells); 24 animations; 48 frames; 4 review pages.
- **G2 match:** 48/48 cells (24 Batch 0 + 12 Batch 1 + 12 Batch 2) are pixel-identical to the batch G2 cells; 12/12 Batch 2 cells are in the atlas; alpha unchanged.
- **Two-tone cleanup:** 459,430 px changed in 48/48 poses (Batch 0 255,879 + Batch 1 105,882 + Batch 2 97,669).
- **Geometry:** 0 overflow, 0 enclosed holes ≥30 px, 0 ground-line mismatches, 0 border cuts, max anchor error 0.50 px; min margins L 42 px, R 130 px, T 16 px, B 14 px. Heights steady for Jab / Straight / HK; attack bands pass after S1: `chk` 200–270, `lk` 330–370, `clp` 270–370, `chp` 285–390, `clk` 270–370 px.
- **Clip coverage:** 24/31 clips present in plan order; 7 clips / 22 frames pending at this milestone: `alp`, `ahp`, `alk`, `ahk` (Batch 3) and `fireball`, `dp`, `super` (Batch 4). Batch 3 and Batch 4 have since passed G2 and joined the config; the full 31-clip G3 builder check passes (70 frames, atlas 3840×3600).
- **Wired (G4):** `tools/build_volt_frames.gd` compiles `volt_frames.tres`; `SPRITE_SHEETS` has `"volt"`; the 31-clip in-game proof passes 567/567 checks (see [G4](#g4-compile-wiring-and-in-game-proof-pass)).

## Batch 3 — air normals (G1 v1.2 passes after the G2 fit retakes; G2 passed; in Volt config; G3 builder check)

Batch 3 covers the four air normals: Air Flick (`alp`, air LP), Corkscrew Diver (`ahp`, air HP), Scissor Snap (`alk`, air LK) and Flying Axe Chop (`ahk`, air HK). Four raw strips × three poses = **12 poses** in `raw/` at 1392×752 RGB JPG on flat chroma green `(80,205,43)`. Run `python3 docs/design/volt/attack_strips/make_batch3_review.py` from the repo root; full numbers are in [`batch3_g1_check_report.txt`](batch3_g1_check_report.txt) and the board is [`batch3_review_board.png`](batch3_review_board.png). Batch 3 G2 cells are in [`g2/cells/`](g2/cells/) and the four clips are in `tools/sprite_configs/volt.py` in plan order; see [Batch 3 G2 checks](#batch-3-g2-crop-pose-gap-and-hitbox-checks-passed) and [Batch 3 in the real config](#batch-3-in-the-real-config-g3-builder-check-batch-0--batch-1--batch-2--batch-3-scope) below. G4 compile/wiring is done; see [G4](#g4-compile-wiring-and-in-game-proof-pass).

The Batch 3 G1 raw check passes on the v1.2 strips (after the G2 fit retakes): **12/12 poses, 4/4 clips**. Flat green with 0 border deviation on every strip; shared builder `chroma_cutout` + `remove_specks` + `split_components` gives 3/3 components on every strip; gaps 113–142 px; edge clearance 35 px on every strip; baseline spread 0 px on every strip (limit 4 px); 0 enclosed transparent holes ≥30 px; 43/43 open-gap sample points flat green over 19 gap windows, 0 px thick black fill inside the gap windows, minimum gap-window green fraction 0.77 (limit 0.60). Cyan-trim check: teal-leaning cyan **14 / 38,587 px (0.07% worst strip; limit 2%)** after the source-side two-tone cyan remap (light `48,228,232`, shade `40,147,153`) in `.tools/volt_attacks/batch3/clean_cyan_batch3.py` before `chroma_cutout`; no ink stipple. Copy sync: Batch 3 raw copies 4/4 match `.tools/sprites/raw_volt/`; Batch 2 raw copies 4/4, Batch 1 raw copies 4/4 and Batch 0 raw copies 12/12 unchanged. Ink-shadow scan (info only): 187 px thick near-black core in total, largest blob 159 px (jaw, armpit and the `alk` pose 1 knee fold).

| Clip | Move | Poses | Raw heights (px) | Gaps (px) | Edge clear | Flat green | Holes ≥30 px | Ink-shadow scan (info) | Live hitbox (G2 reference) |
| --- | --- | ---: | --- | --- | ---: | --- | ---: | --- | --- |
| `alp` | Air Flick | 3/3 | 641 / 591 / 625 | 116 / 115 | 35 px | `(80,205,43)` | 0 | 1 px, max blob 1 px | 46–154 fwd / 190–290 high |
| `ahp` | Corkscrew Diver | 3/3 | 623 / 605 / 621 | 142 / 141 | 35 px | `(80,205,43)` | 0 | 19 px, max blob 17 px | 42–166 fwd / 196–308 high |
| `alk` | Scissor Snap | 3/3 | 628 / 629 / 620 | 113 / 113 | 35 px | `(80,205,43)` | 0 | 167 px, max blob 159 px | 48–168 fwd / 158–248 high |
| `ahk` | Flying Axe Chop | 3/3 | 634 / 609 / 628 | 135 / 135 | 35 px | `(80,205,43)` | 0 | 0 px | 44–186 fwd / 178–284 high |

Height rules (G1, batch-local): `alp` each pose 580–650 px, `ahp` 580–650 px, `alk` 570–650 px, `ahk` 590–650 px. Raw heights are strip-local; G2 gives each clip its own cell scale (after the G2 fit retakes, `alk` pose 2 is 629 px and `ahk` pose 2 is 609 px). Air poses have no floor in the game; each raw pose still sits on the strip baseline y=712 so the shared splitter and G1 checks stay the same. Open-gap windows (19 windows, 43 sample points): `alp` pose 1 rear-arm and raised-leg gaps, pose 2 arm-to-torso and between-legs gaps, pose 3 between-legs gap; `ahp` pose 1 raised-arm gap, pose 2 punch-arm and between-legs gaps, pose 3 between-legs gap; `alk` pose 1 rear-arm gap, pose 2 rear-arm and arm-to-torso gaps, pose 3 between-legs gap; `ahk` pose 1 raised-leg and arm-to-torso gaps, pose 2 rear-arm, torso-to-kick and between-legs gaps, pose 3 between-legs gap.

G1 review fixes (v1.1, after the user review of the G1 board): `alp` pose 1 raised open lead hand was a fingerless glove (tan fingers and thumb); `retake/fix_batch3_review.py` recolors all 1,167 exposed hand skin px inside the hand to the navy glove two-tone (+ highlight), so it is a full-fingered navy glove like the other sprites (0 px changed outside the hand; output `alp/alp_p1_glovefix.png`). `ahp` pose 2 had a third arm (extra gold forearm, cyan cuff and navy gauntlet) tucked under the punching arm; the fix script erases that limb (4,635 limb/outline px; 585 green px inside the 5,220 px erase polygon repainted, 5,597 px changed in total) to flat green and redraws the main gauntlet bottom ink contour (4x supersampled), leaving one arm silhouette and two arms in total (output `ahp/ahp_p2_armfix.png`). `alk` pose 2 is replaced by the clean generated side snap kick `alk/raw_p2c.jpg` (copy of `cand/alk_p2c.jpg`): side kick at waist-to-chest height, standing leg straight, both fists in high guard, continuous hip, no retouch. The earlier retouched `alk` pose 2 (`retouch_alk_p2.py`, `alk_p2_fit.png`) had a break in the left leg near the waist and is superseded; its files are in `.tools/volt_attacks/batch3/alk/superseded/` and `retake/superseded/`.

G2 fit retakes (v1.2, after the Batch 3 G2 crop, pose and hitbox check): all four air strips use the shared center anchor (pose bounding-box centre x=170), so `alp` and `ahp` pose 2 strike limbs sit inside the live boxes with no pose change. `alk` pose 2 kicking leg is swung down 22.5° about the hip pivot (295,465) in the 734×1049 cleaned pose (polar warp; torso, head, both arms and standing leg unchanged; fitted bbox 796×1049; strip pose 478×629; source `g2/retake/alk_p2_fit.png`, script `g2/retake/retouch_g2_fit.py`), so the boot sits in the live `alk` box. `ahk` pose 2 is now the clean generated high side kick `ahk/raw_p2.jpg` (copy of `cand/ahk_p2.jpg`: boot at chest height, rear open glove high, lead fist at chest); the earlier `p2e` downward axe chop is superseded in `ahk/superseded/raw_p2_p2e.jpg`. Raw strips rebuilt; G1 passes 12/12.

Earlier Batch 3 draws: one generated pose per frame from the Volt model sheet (sources and rejected candidates in `.tools/volt_attacks/batch3/<clip>/` and `cand/`). `ahk` pose 1 was retaken (`p1b`) so the raised knee clears the lead arm; `ahk` pose 2 was redrawn (`p2e`) as a downward axe chop with both arms swept back and an open under-chop gap (later superseded by the G2 fit retake above); `ahk` pose 3 was redrawn (`p3c`) with wider legs so the closed between-legs pocket opens into a clean gap; `alp` pose 2 is `p2b` (open palm-heel flick, fingers spread, clean gaps); `alk` pose 3 is `p3b`. Build chain from the selected source poses:

```sh
python3 .tools/volt_attacks/batch3/clean_cyan_batch3.py
python3 .tools/volt_attacks/batch3/retake/fix_batch3_review.py
python3 .tools/volt_attacks/batch3/g2/retake/retouch_g2_fit.py
python3 .tools/volt_attacks/batch3/compose_batch3.py
python3 docs/design/volt/attack_strips/make_batch3_review.py
python3 docs/design/volt/attack_strips/make_batch3_g2.py
```

`retouch_g2_fit.py` must run before `compose_batch3.py` (`compose_batch3.py` reads `g2/retake/alk_p2_fit.png` for `alk` pose 2) and after `clean_cyan_batch3.py` (it reads `alk/raw_p2c_cyanfix.png`). Repeat runs are byte-identical.

Pose reads:

- `alp` — 1 tucked air coil: knee lifted, open five-digit lead palm high (full-fingered navy glove), rear glove low at the hip; 2 air flick: open palm-heel strike at full reach with fingers spread, knee up, rear glove low; 3 air reset guard: both fists high, knee folded.
- `ahp` — 1 airborne corkscrew coil: rear fist high, lead fist at the chin, knee tucked across; 2 corkscrew dive punch: lead fist thrust forward at shoulder height, rear fist pulled back, knee tucked, two arms only; 3 compact air guard: both fists at the chin, knee folded.
- `alk` — 1 air scissor coil: lead knee lifted across, lead fist at the chest, rear glove low; 2 side scissor snap kick at belt height (G2 fit: leg lowered into the live box), standing leg straight, high guard; 3 half-retract air guard: both fists high, kick leg folded.
- `ahk` — 1 axe-chop load: lead knee high, lead fist raised, rear glove at the chest; 2 high side kick at chest height (G2 fit: boot inside the live box, rear open glove high, lead fist tucked at chest); 3 compact air guard: both fists high, knee folded.

Watch notes: `alk` pose 1 raises the lead boot in front of the trailing leg, so the small knee-fold pocket reads as an ink overlap (info only; it is not an open gap and no gap window covers it). `alp` pose 3 has one 23 px enclosed flat-green pocket between the chin, chest bolt and lead glove (strip x1271–1277 y214–221); it is under the 30 px hole gate and not an open gap; the G2 cell paints it ink and it reads as a clean outline shadow. `alp` pose 1 and `ahp` pose 1–3 show closed-fist rear/guard hands; only the `alp` lead hand is an open palm. Both earlier G2 watch items are resolved by the v1.2 fit retakes above (`alk` pose 2 boot now sits in the live box; the `alp` pose 3 pocket is painted ink with 0 enclosed holes ≥30 px in all 12 G2 cells). G1 visual review was manual at 2–4× zoom on the proof grids; no cropped hands, hair or boots, no baked FX, glow, ground shadow or floor marks, and model-sheet details are present.

### Batch 3 G2 crop, pose, gap and hitbox checks (passed)

Source: the Batch 3 raw copies in `raw/` (v1.2, after the G2 fit retakes; hash-match `.tools/sprites/raw_volt/` 4/4). Run `python3 docs/design/volt/attack_strips/make_batch3_g2.py` from the repo root. Full numbers are in [`batch3_g2_check_report.txt`](batch3_g2_check_report.txt) and the board is [`batch3_g2_review_board.png`](batch3_g2_review_board.png). **12/12 cells pass**, hitbox checks 4/4, skin checks 12/12, open-gap checks 12/12 (19/19 windows), 0 overflow, 0 border cuts, 0 enclosed holes ≥30 px, 0 baseline mismatches.

- **Cell spec:** 480×400 px, one pose per cell, transparent background. Lowest opaque row **385** on baseline **y = 386** in 12/12 cells. **Center anchor** (`fallback_anchor = 'center'`, same rule as `knockdown`): the pose bounding-box centre sits on **x = 170** in 12/12 cells; max error **0.50 px**.
- **Fit scales (same values in `tools/sprite_configs/volt.py`):** `alp` 350/641 = 0.546022; `ahp` 350/623 = 0.561797; `alk` 350/629 = 0.556439; `ahk` 350/634 = 0.552050. Cell heights: `alp` 350/323/341, `ahp` 350/340/349, `alk` 349/350/345, `ahk` 350/336/347. Same-clip poses keep one scale.
- **Margins / crops:** min margins **L 37 px, R 177 px, T 36 px, B 14 px**; 0 overflow, 0 border cuts, 0 enclosed holes ≥30 px.
- **Suit cleanup:** `simplify_suit_gold` applied after every cell (12/12 poses; **87,125 px** changed in total); alpha untouched.
- **Skin palette:** G2 `skin_check` passes 12/12 cells (min near-palette 88.0% of skin px; per-pose medians and counts are in the report). No skin retake was needed.
- **Open limb gaps:** all 12 poses are checked in the built cells over the 19 G1 gap windows (43 sample points, mapped from raw strip coords through the raw pose origin and fit scale): every 5×5 sample block clear, clear alpha ≥ 0.60, near-ink px ≤ 60 per window; no pocket-seal ink fill. `alp` pose 3 23 px pocket is painted ink (clean outline shadow) and is not an open gap.
- **Hitboxes:** read live from `scripts/game_data.gd` `ATTACKS` (`alp`, `ahp`, `alk`, `ahk`). Cell rects: `alp` x216..324 y96..196, `ahp` x212..336 y78..190, `alk` x218..338 y138..228, `ahk` x214..356 y102..208. Strike point = forward-most contact edge of the pose 2 strike limb (open palm glove, lead fist, kicking boot), measured from the built cell.

#### Batch 3 pose 2 hitbox overlay check (active hit pose)

| Pose | Real hitbox (cell px) | Game box | Strike point | Limb px | In box px | Limb in box | Strike in box | Status |
| --- | --- | --- | ---: | ---: | ---: | ---: | --- | --- |
| `alp#1` | x216..324 y96..196 | 46–154 fwd / 190–290 high | (295,132) | 1,176 | 1,176 | 100% | YES | OK |
| `ahp#1` | x212..336 y78..190 | 42–166 fwd / 196–308 high | (296,119) | 1,547 | 1,547 | 100% | YES | OK |
| `alk#1` | x218..338 y138..228 | 48–168 fwd / 158–248 high | (300,163) | 1,877 | 1,855 | 99% | YES | OK |
| `ahk#1` | x214..356 y102..208 | 44–186 fwd / 178–284 high | (295,140) | 2,049 | 2,049 | 100% | YES | OK |

Fit notes:
- **`alp#1`:** open palm glove fully inside the box (100% of glove px); strike point at the fingertips inside the box. No pose retake (center anchor).
- **`ahp#1`:** lead fist fully inside the box (100% of fist px); strike point at the knuckle front inside the box; the navy cowl sits above the box. No pose retake.
- **`alk#1`:** kicking boot 99% in box; the heel edge sits 2 px left of the box left x218; toe and strike point inside the box. Retake: kicking leg swung down 22.5° about the hip pivot (295,465), torso, head, arms and standing leg unchanged (fitted 796×1049).
- **`ahk#1`:** kicking boot fully inside the box (100% of boot px); strike point at the toe inside the box; the rear open glove sits above the box. Retake: new clean generated high side kick replaces the p2e axe chop.

### Batch 3 in the real config (G3 builder check, Batch 0 + Batch 1 + Batch 2 + Batch 3 scope)

`tools/sprite_configs/volt_common.py` carries the Batch 3 tables (`BATCH3_*`: strips `alp`, `ahp`, `alk`, `ahk` with the shared pocket-seal split, the G2 fit scales, the G1 raw copies in `attack_strips/raw`, center-anchor fallback `{'alp': 'center', 'ahp': 'center', 'alk': 'center', 'ahk': 'center'}`, and 3-pose animations: `alp` 10.0 fps, `ahp` 9.0 fps, `alk` 9.0 fps, `ahk` 8.0 fps; none loop). The plan-ordered attack tables (`ATTACK_*`) now cover `jab`, `straight`, `lk`, `hk`, `clp`, `chp`, `clk`, `chk`, `alp`, `ahp`, `alk`, `ahk`, and `ATTACK_FALLBACK_ANCHOR` carries the center anchor for the four air normals. `tools/sprite_configs/volt.py` builds `ANIMS = Batch 0 + ATTACK_ANIMS` (28 clips); the `post_frame` cleanup hook is unchanged.

Run `python3 tools/make_sprites.py tools/sprite_configs/volt.py`, then `python3 docs/design/volt/movement_strip/make_g3_check.py` from the repo root. Full numbers are in [`../movement_strip/g3_check_report.txt`](../movement_strip/g3_check_report.txt) and the board is [`../movement_strip/g3_review_board.png`](../movement_strip/g3_review_board.png).

- **Builder:** exit OK; 0 `PROBLEM` lines; `quality: enclosed holes >=30px = 0`; atlas **3840×3200 RGBA** (60 frames, 8 rows × 8 columns, 4 spare cells, all transparent); 28 animations; 60 frames; 5 review pages.
- **G2 match:** 60/60 cells (24 Batch 0 + 12 Batch 1 + 12 Batch 2 + 12 Batch 3) are pixel-identical to the batch G2 cells; all 12 Batch 3 cells are in the atlas in plan order; alpha unchanged.
- **Two-tone cleanup:** 546,555 px changed in 60/60 poses (Batch 0 255,879 + Batch 1 105,882 + Batch 2 97,669 + Batch 3 87,125).
- **Geometry:** 0 overflow, 0 enclosed holes ≥30 px, 0 ground-line mismatches, 0 border cuts, max anchor error 0.50 px; min margins L 11 px, R 110 px, T 16 px, B 14 px. Heights: `alp` 350/323/341 in 310–370 px, `ahp` 350/340/349 in 320–370 px, `alk` 349/350/345 in 320–370 px, `ahk` 350/336/347 in 315–370 px.
- **Clip coverage:** 28/31 clips present in plan order at this milestone; 3 clips / 10 frames were pending in the config: `fireball`, `dp`, `super`. Batch 4 has since passed G2 and joined the config; the full 31-clip G3 builder check passes (70 frames, 9 rows, atlas 3840×3600).
- **Wired (G4):** `tools/build_volt_frames.gd` compiles `volt_frames.tres`; `SPRITE_SHEETS` has `"volt"`; the 31-clip in-game proof passes 567/567 checks (see [G4](#g4-compile-wiring-and-in-game-proof-pass)).

## Batch 4 — specials and super (G1 passes; G2 passes 10/10; in config; full 31-clip G3 PASS)

![Volt Batch 4 G1 raw strip review board](batch4_review_board.png)

![Volt Batch 4 G2 crop, pose, hitbox and spawn-height review board](batch4_g2_review_board.png)

Batch 4 covers the last three attack clips: **Arc Bolt** (`fireball`, special projectile, spawn height 198 px), **Thunder Uppercut** (`dp`, rising special melee, hit box 0–132 fwd / 106–356 high) and **Thunder Chain** (`super`, super projectile, spawn height 182 px). Three raw strips × 3 / 3 / 4 poses = **10 poses** in `raw/` at 1392×752 RGB JPG on flat chroma green `(80,205,43)`. Run `python3 docs/design/volt/attack_strips/make_batch4_review.py` from the repo root; full numbers are in [`batch4_g1_check_report.txt`](batch4_g1_check_report.txt) and the board is [`batch4_review_board.png`](batch4_review_board.png). The Batch 4 G2 cells pass 10/10 (see below); the three clips are now in the config, and the full 31-clip G3 builder check passes (see the config section below). G4 compile/wiring is done: `tools/build_volt_frames.gd` compiles `volt_frames.tres`, `SPRITE_SHEETS` has `"volt"`, and the 31-clip in-game proof passes 567/567 checks.

The Batch 4 G1 raw check passes: **10/10 poses, 3/3 strips**. Flat green with 0 border deviation on every strip; shared builder `chroma_cutout` + `remove_specks` + `split_components` gives 3/3, 3/3 and 4/4 components; gaps 44–120 px; edge clearance 35 px on every strip; baseline spread 0 px; 0 enclosed transparent holes ≥30 px; 28 gap windows / 56 sample points all flat green, 0 px thick black fill, minimum gap-window green 0.83 (limit 0.60); thick ink-shadow scan 56 px total (max blob 25 px, info only); cyan trim teal-leaning 7 / 26,201 px (0.04% worst strip, limit 2%) after the source-side two-tone remap in `.tools/volt_attacks/batch4/clean_cyan_batch4.py` (which also excludes the border-connected screen from the cyan mask); copy sync Batch 4 3/3, Batches 3, 2, 1 and 0 unchanged (4/4, 4/4, 4/4, 12/12).

| Clip | Move | Poses | Raw heights (px) | Gaps (px) | Edge clear | Flat green | Holes ≥30 px | Ink-shadow scan (info) | Target (G2 reference) |
| --- | --- | ---: | --- | --- | ---: | --- | ---: | --- | --- |
| `fireball` | Arc Bolt | 3/3 | 633 / 618 / 634 | 64 / 65 | 35 px | `(80,205,43)` | 0 | 36 px, max blob 25 px | projectile special, spawn 198 px |
| `dp` | Thunder Uppercut | 3/3 | 637 / 640 / 641 | 119 / 120 | 35 px | `(80,205,43)` | 0 | 20 px, max blob 19 px | hit 0–132 fwd / 106–356 high |
| `super` | Thunder Chain | 4/4 | 482 / 468 / 500 / 486 | 45 / 44 / 45 | 35 px | `(80,205,43)` | 0 | 0 px | projectile super, spawn 182 px |

Height rules (G1, batch-local): `fireball` 590–680 px, `dp` 590–680 px, `super` 440–530 px (4-pose strip, smaller uniform scale 0.45). Open-gap windows (28 windows, 56 sample points): `fireball` 7 — pose 1 raised-hand, under rear-arm and between-legs gaps, pose 2 between-legs gap, pose 3 salute-arm, arm-to-torso and between-legs gaps; `dp` 11 — pose 1 under raised-arm, between-legs and rear-arm gaps, pose 2 raised-knee, arm-to-torso, boot-to-leg and raised-arm gaps, pose 3 raised-arm, rear-arm, between-legs and thigh gaps; `super` 10 — pose 1 under left raised arm, under right raised arm and between-legs gaps, pose 2 forearm, under-arms and between-legs gaps, pose 3 low-arm and between-legs gaps, pose 4 left-arm and legs gaps.

Draw notes and retakes, v1.4 (sources and rejected candidates in `.tools/volt_attacks/batch4/`): one generated pose per frame from the Volt model sheet. `fireball` pose 2 is the forward palm-thrust release `fireball_p2c` (rejected: bullwhip `p2`, duplicate point `p2b`, wide-arms `p2d`, rear-arm-back `p2e`, raised-arms `p2f`). Its rear-fist-at-hip arm loop closed a 2,257 px green pocket between the chest and the rear forearm, which `chroma_cutout` filled ink (black pocket); `retake/fix_batch4_review.py` fills that pocket and its green fringe with the navy suit side-panel colour (2,669 px, soft vertical gradient sampled from the neighbouring sleeve and side panel), output `fireball/raw_p2_fix.png`. `fireball` pose 3 is `fireball_p3c` with the same script: the two salute fingers stay whole. The original fingertip pair (fill + ink outline incl. the shadowed underside, 314 px) moves 40 px back along the finger axis, the cowl navy and the mask left outline are restored behind the old tips, the old finger pixels and soft fringe left of x=388 are cleared to flat green (719 px), and the 6,110 px arm-to-head gap stays open as clean green and through `split_volt` (two whole fingers clear of the mask; output `fireball/raw_p3_fix.png`). `dp` pose 2 is the clean rising pose `dp_p2b` with the raised-knee gap mouth widened 4 source px per side over 30 source rows by `retake/fix_batch4_g2.py` (output `dp/raw_p2_fit.png`; 0 sealed pocket px in the G2 cell; rejected crossed-legs `dp_p2`, 6,956 px pocket). `dp` pose 3 is the new clean two-arm redraw `dp_p3d` (one fist raised near the face, other arm extended down and back, one knee up, other leg trailing; 0 enclosed px; gaps 119/120 px with the 3-pose layout; also retaken by `retake/fix_batch4_g2.py`: the thigh-gap neck between the standing thigh and the boot toe is widened 7 source px per side over 24 source rows, 336 px, output `dp/raw_p3_fit.png`, 0 sealed pocket px in the cell; rejected `dp_p3c` for a third arm/hand at the belt and a black arm-loop pocket, `dp_p3` 6,495 px pocket, `dp_p3b` 27,233 px). `super` uses `p1b` (rejected `p1` with a baton stick, `p1c`), `p2`, `p3`, `p4` (enclosed px 9 / 18 / 8 / 0). Ground shadows in `fireball` pose 1 and `dp` pose 1 are keyed out cleanly. Build chain: `clean_cyan_batch4.py` → `retake/fix_batch4_review.py` → `retake/fix_batch4_g2.py` → `compose_batch4.py` → `make_batch4_review.py` → `make_batch4_g2.py`.

Watch notes: no ink-filled arm-loop pocket remains in Batch 4. `fireball` pose 2 reads as the navy suit side panel behind the rear arm; `fireball` pose 3 shows two whole salute fingers just off the mask (no sliced tips, no cut tips left on the mask); `dp` pose 2 has the raised-knee gap mouth widened for the G2 split; `dp` pose 3 has exactly two arms, open green gaps under the raised arm and between the rear arm and the torso, and an open thigh gap (neck widened for the G2 split; 99% clear, 1 px ink, 0 sealed pocket px). `dp` pose 2 keeps a 121 raw-strip px under-jaw ink wedge (~6×8 cell px) as neck shadow, not a limb gap. Working notes are in `.tools/volt_attacks/batch4/README.md`.

### Batch 4 G2 crop, pose, hitbox and spawn-height checks (passed)

Source: the Batch 4 raw copies in `raw/` (v1.4, after the G2 fit retakes; hash-match `.tools/sprites/raw_volt/` 3/3). Run `python3 docs/design/volt/attack_strips/make_batch4_g2.py` from the repo root. Full numbers are in [`batch4_g2_check_report.txt`](batch4_g2_check_report.txt) and the board is [`batch4_g2_review_board.png`](batch4_g2_review_board.png). **10/10 cells pass**, dp hitbox checks 2/2 (live-active poses 1+2), spawn-height checks 2/2, skin 10/10, open-gap checks 10/10 poses (28/28 windows).

- **Cell spec:** 480×400 px, one pose per cell, transparent background. Lowest opaque row **385** on ground line **y = 386** in 10/10 cells. Feet anchor **x = 170** for all three clips; max error **0.50 px** (`dp` pose 3). 0 overflow, 0 border cuts, 0 enclosed holes ≥30 px.
- **Fit scales:** `fireball` 350/634 = 0.552050; `dp` 350/641 = 0.546022; `super` 352/486 = 0.724280 after size-normalization pass S1 (was 350/500 = 0.700000). Cell heights: `fireball` 349/341/350, `dp` 313/349/350 (`dp` pose 0 x0.90 via `BATCH4_FRAME_SCALE_MUL` in S1), `super` 349/339/362/352 (before S1: 348/349/350, 337/328/350/340).
- **Margins / crops:** min margins **L 61 px, R 155 px, T 24 px, B 14 px**. No cut hands, hair or boots.
- **Suit cleanup:** `simplify_suit_gold` applied after every cell (10/10 poses; **50,673 px** changed in total); alpha untouched.
- **Skin palette:** G2 `skin_check` passes 10/10 cells (min near-palette 93.6% of skin px); all cells use Warm Skin `#9A5C3D` design tones.
- **Open limb gaps:** all 10 poses checked in the built cells over the 28 G1 gap windows (56 sample points, mapped from raw strip coords through the raw pose origin and fit scale): every 5×5 sample block ≥60% clear (narrow cell gaps are 4–5 px wide at this scale), window clear alpha ≥0.60, near-ink px ≤60 per window — no pocket-seal ink fill. Min window clear alpha 0.80 (`dp` pose 1 rear-arm gap); max ink 41 px (`super` pose 4 legs gap). New `dp` pose 3 thigh gap: 99% clear, 1 px ink, 0 sealed pocket px.
- **Live dp hitbox:** `scripts/game_data.gd` `make_dp_attack()` box `[0.0, -356.0, 132.0, 250.0]`, placed with `fighter.gd` `get_active_hitbox()` semantics (top = feet + box[1], extends down by box[3]) → cell rect **x170..302 y30..280** (0–132 fwd / 106–356 high). Live timing: startup 0.07/1.06 + active 0.30/1.06 inside the 0.72 s state → active **9.2–48.5%**, covering pose 1 and the first half of pose 2. Strike limbs: pose 1 lead hand (strike point (279,90), 939/939 px in box after size-normalization pass S1), pose 2 forward lead fist (strike point (273,104), 592/592 px in box); strike point = forward-most contact edge, measured from the built cell.
- **Live spawn heights:** `scripts/game_data.gd` `SPECIALS["volt"]["height"]` = 198 px (fireball), `SUPERS["volt"]["height"]` = 182 px (super); spawn x offset 78 px from `scripts/battle.gd` `spawn_projectile()`. Spawn point = (170+78, 386-height): fireball **(248,188)**, super **(248,204)**. Spawn check limits: spawn y 0–70 px below the pose 2 palm lower edge; spawn x inside the palm span or ≤12 px outside it (behind or ahead). The 70 px limit is a **fit tolerance** (20% of the 350 px figure height, about one glove-to-forearm drop), not a roster measurement; fireball at 67 px is the tight one, super at 48 px. Board shows the spawn line and crosshair on pose 2.

#### Batch 4 live-active hitbox and spawn checks (poses 1+2 / spawn pose 2)

| Pose | Live box / spawn height | Cell overlay | Strike pt / palm bbox | Limb in box / gap below palm | Status |
| --- | --- | --- | --- | --- | --- |
| `dp#0` | box [0,−356,132,250] → 0–132 fwd / 106–356 high | x170..302 y30..280 | strike (279,90); lead hand x238..279 y74..140 | 939/939 px in box (100%) | OK | (after S1)
| `dp#1` | box [0,−356,132,250] → 0–132 fwd / 106–356 high | x170..302 y30..280 | strike (273,104); forward lead fist x229..273 y93..125 | 592/592 px in box (100%) | OK |
| `fireball#1` | spawn height 198 px (live `SPECIALS["volt"]`) | spawn pt (248,188) | palm bbox x256..312 y75..121 | 67 px below palm y121 (limit 70); 8 px behind glove x256 (limit 12) | OK |
| `super#1` | spawn height 182 px (live `SUPERS["volt"]`) | spawn pt (248,204) | palm bbox x208..307 y114..148 | 56 px below palm y148 (limit 70); x inside palm span | OK | (after S1)

Fit notes:
- **`dp#0`:** pose 1 is live-active (9.2–33.3% of the 0.72 s dp state); the lead hand x238..279 y74..140 is fully inside the live box (100% of its px) with strike point (279,90) inside (after size-normalization pass S1; before S1: x245..291 y39..111, strike (291,56)).
- **`dp#1`:** pose 2 is live-active until 48.5% of the 0.72 s state; the forward lead fist fully inside the live box (100% of fist px); strike point at the forward fist edge inside the box. The raised overhead rear fist x121..139 y37..84 sits **31 px left** of the box left x170 (0/576 px in box) and is outside the overlay; the forward lead fist is the checked pose 2 strike limb. Retakes: pose 2 raised-knee gap mouth widened 4 source px per side over 30 source rows (`dp/raw_p2_fit.png`); pose 3 thigh-gap neck widened 7 source px per side over 24 source rows (`dp/raw_p3_fit.png`, 336 px). `dp` pose 2 under-jaw wedge (121 raw-strip px, ~6×8 cell px) is retained neck shadow, not a limb gap.
- **`fireball#1`:** the live spawn point sits 67 px below the lead palm lower edge (within the 70 px fit tolerance; 20% of the 350 px figure height) and 8 px behind the glove x-span (within 12 px); the red spawn line at y=188 and crosshair at (248,188) show the offset. Retake: pose 3 salute fingertips pulled 40 px back along the finger axis with old fringe cleared; arm/head gap stays clear in the cell.
- **`super#1`:** both thrust palms span x206..302; the live spawn point x=248 sits inside that span and 48 px below the palm lower edge y156. No pose retake; G2 gap check passes on all 4 poses.

### Batch 4 in the real config (full 31-clip G3 builder check: PASS)

`tools/sprite_configs/volt_common.py` adds the Batch 4 tables (`BATCH4_*`): strips `fireball`, `dp`, `super` with the shared pocket-seal split, the G2 fit scales (`fireball` 350/634, `dp` 350/641, `super` 352/486 after size-normalization pass S1) and `BATCH4_FRAME_SCALE_MUL` (`dp` pose 0 x0.90), the G1 raw copies in `attack_strips/raw`, no center-anchor fallback (feet anchor x=170), and animations `fireball` 3 poses at 8.0 fps, `dp` 3 poses at 9.0 fps, `super` 4 poses at 9.0 fps (none loop; same fps and loop flags as Kaito and Titan). The plan-ordered `ATTACK_*` tables now cover all 15 attack clips in plan order (`jab`, `straight`, `lk`, `hk`, `clp`, `chp`, `clk`, `chk`, `alp`, `ahp`, `alk`, `ahk`, `fireball`, `dp`, `super`); `tools/sprite_configs/volt.py` builds `ANIMS = Batch 0 + ATTACK_ANIMS` (31 clips, 70 frames), and the `post_frame` cleanup hook is unchanged.

Run `python3 tools/make_sprites.py tools/sprite_configs/volt.py`, then `python3 docs/design/volt/movement_strip/make_g3_check.py` from the repo root. Full numbers are in [`../movement_strip/g3_check_report.txt`](../movement_strip/g3_check_report.txt); the board is [`../movement_strip/g3_review_board.png`](../movement_strip/g3_review_board.png).

- **Builder:** exit OK; 0 `PROBLEM` lines; `quality: enclosed holes >=30px = 0`; atlas **3840×3600 RGBA** (70 frames, 9 rows × 8 columns = 72 cells, 2 transparent spare cells); 31 animations; 70 frames; 6 review pages.
- **G2 match:** 70/70 cells (24 Batch 0 + 12 Batch 1 + 12 Batch 2 + 12 Batch 3 + 10 Batch 4) are pixel-identical to the batch G2 cells; all 10 Batch 4 cells are in the atlas in plan order (`fireball#0..2`, `dp#0..2`, `super#0..3`); alpha unchanged.
- **Two-tone cleanup:** 597,228 px changed in 70/70 poses (Batch 0 255,879 + Batch 1 105,882 + Batch 2 97,669 + Batch 3 87,125 + Batch 4 50,673).
- **Geometry:** 0 overflow, 0 enclosed holes ≥30 px, 0 ground-line mismatches, 0 border cuts, max anchor error 0.50 px; min margins L 11 px, R 110 px, T 16 px, B 14 px. Heights after S1: `fireball` 349/341/350 in 315–370 px, `dp` 313/349/350 in 295–370 px, `super` 349/339/362/352 in 310–380 px (before S1: 348/349/350 in 320–370 px, 337/328/350/340 in 310–370 px).
- **Clip coverage:** 31/31 clips present in plan order; 0 pending. Full 31-clip G3 gate: **PASS** (70 frames, 9 rows, 3840×3600, 2 spare cells).
- **Wired (G4):** `tools/build_volt_frames.gd` compiles `volt_frames.tres`; `SPRITE_SHEETS` has `"volt"`; the 31-clip in-game proof passes 567/567 checks (see [G4](#g4-compile-wiring-and-in-game-proof-pass)).

## G4 compile, wiring and in-game proof (PASS)

`tools/build_volt_frames.gd` compiles `assets/fighters/volt/volt_frames.tres` from `volt_manifest.json` and `volt_sheet.png`: **31 animations, 70 atlas frames** (17,618 bytes). `SPRITE_SHEETS` in `scripts/fighter_visual.gd` maps `"volt"` to it. `tests/gui_volt_shots.tscn` runs the 960×540 GUI proof: select preview, all 31 clips (16 movement/reaction, 12 normals, 3 specials/super), mirror tint, deterministic special/super spawns and live `_process` playback. Result: **567 checks, 0 failed**. Evidence: [`../movement_strip/g4_ingame_check_report.txt`](../movement_strip/g4_ingame_check_report.txt), [`../movement_strip/g4_ingame_log.txt`](../movement_strip/g4_ingame_log.txt) and [`../movement_strip/g4_ingame_proof_sheet.png`](../movement_strip/g4_ingame_proof_sheet.png).

## G2 review decisions (Batch 1 approved; Batches 2–4 G2 reported)

Resolved from earlier review: the `hk#1` side-mask drawing and the changing skin tones are corrected in this rebuilt pack (see the Skin palette and HK#1 cowl fix section). The `jab#0` / `jab#1` black arm gaps and the twisted `jab#1` rear arm are corrected in the Jab arm and gap fix section (gap check 2/2).

1. Approve the 12 Batch 1 G2 design cells, the fit table, the skin/cowl checks, the Jab arm-gap check and the hitbox overlay check (12/12 cells pass, skin 12/12, HK#1 cowl OK, Jab arm gaps 2/2, 4/4 strike points inside the real boxes). — **Approved.**
2. Confirm the partial limb overlaps on pose 2 are acceptable under the "striking limb or hit point" rule: `straight#1` 59% of glove px in box (knuckles/fist centre inside), `hk#1` heel contact edge inside with lower heel below the box (19% of boot px), `chk#1` 78% of boot px inside with toe tip 22 px past the box right edge (after size-normalization pass S1: 79% inside, toe tip 24 px inside the edge). — **Approved: partial overlaps accepted.**
3. Batch 2 G2 (requested check; no separate sign-off recorded): the 12 cells pass the crop/pose/skin/open-gap/hitbox checks and are in the config. Partial pose 2 limb overlaps are reported with the same pattern as Batch 1: `lk#1` 98% of boot px in box after S1 (toe and front edge inside, heel 3 px below the box; before S1: 85%, heel 10 px), `clp#1` 99% of glove px, `chp#1` 34% of glove px (fist top 15 px inside the box bottom line y96, box top above the cell), `clk#1` 83% of boot px after S1 (toe inside, heel 19 px below the box; before S1: 62%, heel 26 px). — **Reported in the G2 report and board.**
4. Batch 3 G2 (requested check; no separate sign-off recorded): the 12 cells pass the crop/pose/skin/open-gap/hitbox checks and are in the config. All four pose 2 strike points and strike limbs sit in the live boxes (`alp` 100% glove, `ahp` 100% fist, `alk` 99% boot with the heel edge 2 px left of box left x218, `ahk` 100% boot); the shared center anchor is used for all four air strips. — **Reported in the G2 report and board.**
5. Batch 4 G2 (requested check; no separate sign-off recorded): the 10 cells pass crop, pose, skin, open-gap, live `dp` hitbox and live spawn-height checks and are in the config. Pose 1 lead hand and pose 2 forward lead fist are 100% in the live box (raised overhead rear fist 31 px left of box x170, fit note); fireball and super spawn points pass the fit limits (2/2); all three clips use the feet anchor x=170. — **Reported in the G2 report and board; full 31-clip G3 passes.**

**G4 compile and wiring are done:** `tools/build_volt_frames.gd` compiles `assets/fighters/volt/volt_frames.tres` (31 animations, 70 atlas frames), `SPRITE_SHEETS` in `scripts/fighter_visual.gd` maps `"volt"` to it, and `tests/gui_volt_shots.tscn` passes **567/567 checks (0 failed)**. Proof sheet and report are in [`../movement_strip/g4_ingame_proof_sheet.png`](../movement_strip/g4_ingame_proof_sheet.png) and [`../movement_strip/g4_ingame_check_report.txt`](../movement_strip/g4_ingame_check_report.txt). No gameplay values, timing or clip names changed. The Volt pack is committed and pushed on GitHub main (`60141a4`, on top of `96249d9`) and ships in the release zip with the full `docs/` folder. Re-checked on GitHub main: logic 783/0, e2e 99/0, G3 70/70 cells, G4 567/567.
