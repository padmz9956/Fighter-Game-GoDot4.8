# Volt LIVE WIRE — Batch 0 Movement Strips, Full 31-Clip G3 Builder Check & G4 In-Game Proof

Status: **G2 approved; full 31-clip G3 builder check PASS; G4 compile, wiring and in-game proof PASS.** The Batch 0 G1 raw strips (11 strips, 24 poses) and the 24 G2 design cells are approved, including the `knockdown` center anchor and the two-tone gold cleanup. Batch 1 G2 is approved (partial pose 2 limb overlaps accepted), Batch 2 G2 passes 12/12 (hitbox checks 4/4, open-gap checks 6/6, skin 12/12), Batch 3 G2 passes 12/12 (hitbox checks 4/4, open-gap checks 12/12, skin 12/12, shared center anchor) and Batch 4 G2 passes 10/10 (live `dp` hitbox 2/2 on active poses 1+2, live spawn heights 2/2, open gaps 10/10 over 28 windows): all 15 attack clips (`jab`, `straight`, `lk`, `hk`, `clp`, `chp`, `clk`, `chk`, `alp`, `ahp`, `alk`, `ahk`, `fireball`, `dp`, `super`, 46 frames) are now in the real config `tools/sprite_configs/volt.py` next to Batch 0, in plan order. The real config builds the full 31-clip atlas and manifest through the shared builder (31 clips, 70 frames, 3840×3600), with the G2 two-tone pass applied to every cell; 70/70 cells match the batch G2 cells pixel-for-pixel. The full **31-clip G3 gate passes**: 0 `PROBLEM`, 0 overflow, 0 enclosed holes ≥30 px, 0 border cuts, 0 ground mismatches, and 2 transparent spare cells; no placeholder attack frames exist. The sheet is compiled to [`volt_frames.tres`](../../../../assets/fighters/volt/volt_frames.tres) (31 animations, 70 atlas frames) by [`tools/build_volt_frames.gd`](../../../../tools/build_volt_frames.gd) and wired as `"volt"` in `SPRITE_SHEETS`; the full 31-clip in-game GUI proof passes 567/567 checks (0 failed). No gameplay values, timing or clip names changed. The Volt pack is committed and pushed on GitHub main (`60141a4`, on top of `96249d9`) and ships in the release zip with the full `docs/` folder. Re-checked on GitHub main: logic 783/0, e2e 99/0, G3 70/70 cells, G4 567/567.

![Volt G4 in-game proof sheet](g4_ingame_proof_sheet.png)

![Volt Batch 0 G3 builder check board](g3_review_board.png)

![Volt Batch 0 G2 cell and pose check — approved](g2_review_board.png)

![Volt Batch 0 raw strip review — G1 approved](raw_strip_review.png)

## Files

| File | What it is |
| --- | --- |
| [`g3_review_board.png`](g3_review_board.png) | 1840×2506 G3 board: 70 atlas cells in build order (Batch 0 + Batch 1 + Batch 2 + Batch 3 + Batch 4) plus 2 spare cells, G2 cell match, checks and full-gate pass |
| [`g3_check_report.txt`](g3_check_report.txt) | G3 per-frame report: G2 cell match, cleanup pixels, geometry, heights, atlas, manifest and clip coverage |
| [`g3_builder_log.txt`](g3_builder_log.txt) | Raw output of `python3 tools/make_sprites.py tools/sprite_configs/volt.py` |
| [`make_g3_check.py`](make_g3_check.py) | Runs the real config through the builder, checks the atlas against the batch G2 cells, and writes the report and board |
| [`g4_ingame_proof_sheet.png`](g4_ingame_proof_sheet.png) | 1920×1200 G4 proof sheet: portrait, select preview, battle idle, five normals (jab, straight, hk, chk, ahk), fireball, dp, super spawn and mirror tint |
| [`g4_ingame_check_report.txt`](g4_ingame_check_report.txt) | G4 in-game check report: compile/wiring, 31/31 clips, 567/567 checks passed |
| [`g4_ingame_log.txt`](g4_ingame_log.txt) | Raw `[VOLT]` output of `tests/gui_volt_shots.tscn` (exit 0) |
| [`g2_review_board.png`](g2_review_board.png) | 2400×3400 approved G2 board (its "ready for review" badge is the pre-approval gate record): 24 cells at 1:1, ground line y=386, anchor x=170 |
| [`g2/cells/`](g2/cells/) | 24 approved RGBA design cells, 480×400 each, named `<strip>_<pose>.png` |
| [`g2_check_report.txt`](g2_check_report.txt) | G2 per-pose bbox, margins, lowest row, anchor, holes, suit cleanup pixels and raw-copy sync |
| [`g2/suit_cleanup_check.png`](g2/suit_cleanup_check.png) | Before/after two-tone check for `idle#0` and `hit#0` |
| [`make_g2.py`](make_g2.py) | Builds the G2 cells, check report, review board and cleanup check from the approved raw copies |
| [`raw_strip_review.png`](raw_strip_review.png) | 2400×2710 G1 board: base figure, 11 raw strips, 24 poses, checks and notes (approved; pre-approval badge) |
| [`live_wire_base_green.png`](live_wire_base_green.png) | 880×1184 green-screen base figure (`raw/base.jpg`), right-facing three-quarter guard |
| [`raw/`](raw/) | Full-resolution copies of `base.jpg` and the 11 raw strip JPGs (approved, unchanged) |
| [`make_raw_review.py`](make_raw_review.py) | Rebuilds the G1 board and base PNG, and runs the raw split and copy-sync checks |
| [`qa_report.txt`](qa_report.txt) | Output of the G1 pose-count, height, gap, edge-clearance and copy-sync checks |
| [`fit_check_config.py`](fit_check_config.py) | Design-pack Batch 0 fit config; re-exports the shared split, cleanup and Batch 0 tables from `tools/sprite_configs/volt_common.py` |

Real builder files and outputs:

| File | What it is |
| --- | --- |
| [`tools/sprite_configs/volt_common.py`](../../../../tools/sprite_configs/volt_common.py) | Single owner of the pocket-seal split (`split_volt`), G2 two-tone cleanup (`simplify_suit_gold`), Batch 0 + Batch 1 + Batch 2 + Batch 3 + Batch 4 tables, plan-ordered attack tables/fallback anchors and 31-clip plan list |
| [`tools/sprite_configs/volt.py`](../../../../tools/sprite_configs/volt.py) | Real Volt config: Batch 0 + Batch 1 + Batch 2 + Batch 3 + Batch 4 strips, scale table, feet/center anchors, 31 clips in plan order and the `post_frame` cleanup hook |
| [`assets/fighters/volt/volt_sheet.png`](../../../../assets/fighters/volt/volt_sheet.png) | Full 31-clip atlas, 3840×3600 RGBA, 70 frames, 8 columns × 9 rows, 2 spare cells (wired) |
| [`assets/fighters/volt/volt_manifest.json`](../../../../assets/fighters/volt/volt_manifest.json) | Frame cells and 31 animation clips for the full 31-clip atlas |
| [`tools/build_volt_frames.gd`](../../../../tools/build_volt_frames.gd) | Compiles `volt_frames.tres` from the manifest and atlas (SpriteFrames, 31 animations, 70 frames) |
| [`assets/fighters/volt/volt_frames.tres`](../../../../assets/fighters/volt/volt_frames.tres) | Compiled SpriteFrames resource, wired into `SPRITE_SHEETS` (`"volt"`) |
| [`tests/gui_volt_shots.gd`](../../../../tests/gui_volt_shots.gd) / [`.tscn`](../../../../tests/gui_volt_shots.tscn) | G4 in-game GUI proof test: all 31 clips, select preview, mirror tint, special/super spawns and live `_process` checks |
| [`tools/make_volt_proof_sheet.py`](../../../../tools/make_volt_proof_sheet.py) | Builds `g4_ingame_proof_sheet.png` from the GUI test screenshots |

The sprite builder reads its raw strips from `raw_dir = docs/design/volt/movement_strip/raw` (the approved copies in this repository), so the real config builds on a fresh clone. When the local development copy `.tools/sprites/raw_volt/` exists, `make_g2.py` and `make_g3_check.py` hash-check all 12 Batch 0 files against it; `make_g3_check.py` also hash-checks the 4 Batch 1, 4 Batch 2, 4 Batch 3 and 3 Batch 4 raw copies in `../attack_strips/raw/`. Without that local folder the builder still runs and the G3 report notes that the sync check was skipped.

## G3 builder check — full 31 clips (PASS)

Run `python3 tools/make_sprites.py tools/sprite_configs/volt.py`, then `python3 docs/design/volt/movement_strip/make_g3_check.py` from the repo root. Full numbers are in [`g3_check_report.txt`](g3_check_report.txt); builder output is in [`g3_builder_log.txt`](g3_builder_log.txt).

- **Real config:** `tools/sprite_configs/volt.py` reads the approved Batch 0 copies in `raw/` and the Batch 1, Batch 2, Batch 3 and Batch 4 copies in `../attack_strips/raw/` (each attack strip has a `raw` path relative to the movement raw folder), uses the shared pocket-seal split, the G2 scale tables (Batch 0 + Batch 1 + Batch 2 + Batch 3 + Batch 4), all 31 clips in plan order (16 Batch 0 clips plus `jab`, `straight`, `lk`, `hk`, `clp`, `chp`, `clk`, `chk`, `alp`, `ahp`, `alk`, `ahk`, `fireball`, `dp`, `super`) and the center anchor for `knockdown` and the four air normals (`fireball`, `dp`, `super` use the feet anchor), and writes `assets/fighters/volt/volt_sheet.png` and `volt_manifest.json` (review pages to ignored `.tools/sprites/volt/`).
- **Builder result:** 70/70 frames have no `PROBLEM`; **0 overflow**, **0 enclosed holes ≥30 px**, **0 ground-line mismatches**, **0 border cuts**; quality line `enclosed holes >=30px = 0`; 6 review pages.
- **Atlas and manifest:** atlas is **3840×3600 RGBA** (8 columns × 9 rows = 72 cells, 2 transparent spare cells); manifest has 70 frames and 31 clips. All 70 atlas crops match the batch G2 cells pixel-for-pixel (24 Batch 0 + 12 Batch 1 + 12 Batch 2 + 12 Batch 3 + 10 Batch 4).
- **Two-tone pass in G3:** the builder's optional `post_frame` hook calls `simplify_suit_gold` after each cell build, before the hole guard and atlas packing. It changed **597,228 px in 70/70 poses** (Batch 0 255,879 + Batch 1 105,882 + Batch 2 97,669 + Batch 3 87,125 + Batch 4 50,673); alpha is unchanged; every final cell and atlas crop is pixel-identical to its G2 cell.
- **Single owner:** `split_volt`, `simplify_suit_gold` and the Batch 0 + Batch 1 + Batch 2 + Batch 3 + Batch 4 tables live only in [`tools/sprite_configs/volt_common.py`](../../../../tools/sprite_configs/volt_common.py). `tools/sprite_configs/volt.py` imports them directly; `fit_check_config.py` re-exports the Batch 0 tables for `make_g2.py`. No duplicate cleanup code exists.
- **Geometry:** max anchor error **0.50 px** (`knockdown#2`, `clk#1`, `alp#2`, `alk#0`, `alk#2`, `ahk#0`, `ahk#1`, `ahk#2` center or feet anchors and `dp#2` feet anchor); smallest margins left 11 px (`straight#1`), right 79 px (`chk#1`), top 16 px (`chp#1`), bottom 14 px.
- **Heights:** standing/walk/block/hit/win strips stay within a 10 px span (idle 7, walk_f 2, jump 6, block 2, hit 2, hit_crouch 4, win 3). Crouch and block_crouch are single poses. Knockdown and getup are transitions by design. `jab` (350/351/348), `straight` (350/350/350) and `hk` (350/345/347) stay within 10 px. Attack height bands after size-normalization pass S1: `chk` 228/234/230 in 200–270 px, `lk` 349/345/350 in 330–370 px, `clp` 295/294/351 in 270–370 px, `chp` 300/370/349 in 285–390 px, `clk` 289/349/352 in 270–370 px, `alp` 350/323/341 in 310–370 px, `ahp` 350/340/349 in 320–370 px, `alk` 349/350/345 in 320–370 px, `ahk` 350/336/347 in 315–370 px, `fireball` 349/341/350 in 315–370 px, `dp` 313/349/350 in 295–370 px, `super` 349/339/362/352 in 310–380 px. All 26 strip height checks pass.
- **Shared builder regression check:** Kaito and Titan have no `post_frame` hook, so the optional hook stays off for them and their build path is unchanged; their shipped atlases rebuild byte-identically (Kaito 3840×3600, 65 frames; Titan 3840×3200, 64 frames).

| G3 gate item | Full 31-clip result |
| --- | --- |
| Clip names | 31/31 clips present in plan order (16 Batch 0 clips + 15 attack clips: `jab`, `straight`, `lk`, `hk`, `clp`, `chp`, `clk`, `chk`, `alp`, `ahp`, `alk`, `ahk`, `fireball`, `dp`, `super`) |
| `PROBLEM` lines / holes | 0 / 0 |
| Body heights | 26/26 strip checks pass; standing/walk/block/hit/win and Jab/Straight/HK steady; `chk`, `lk`, `clp`, `chp`, `clk`, `alp`, `ahp`, `alk`, `ahk`, `fireball`, `dp`, `super` stay inside their attack height bands |
| Atlas | 3840×3600 (70 frames, 9 rows, 2 transparent spare cells); 70/70 G2 cells match |
| G4 | Compile/wiring and in-game proof PASS: `volt_frames.tres` (31 animations, 70 atlas frames), `SPRITE_SHEETS["volt"]`, 567/567 GUI checks passed |

**G4 done:** all 31 clips are compiled into `volt_frames.tres`, wired through `SPRITE_SHEETS`, and checked in game (`tests/gui_volt_shots.tscn`, 567/567 checks, 0 failed). No placeholder attack art exists. See the G4 section below for evidence.

## G4 compile, wiring and in-game proof — full 31 clips (PASS)

- **Base (GitHub sync):** re-run on base `96249d9`; logic 783/0 and e2e 99/0 pass on the same base. The proof sheet shows main's HUD and Reina's Viking vector art.
- **Compile:** `tools/build_volt_frames.gd` reads `volt_manifest.json` and `volt_sheet.png` and writes `assets/fighters/volt/volt_frames.tres`: **31 animations, 70 atlas frames** (17,618 bytes).
- **Wiring:** `SPRITE_SHEETS` in `scripts/fighter_visual.gd` maps `"volt"` to `res://assets/fighters/volt/volt_frames.tres`; Reina stays on the vector rig.
- **In-game GUI test:** `tests/gui_volt_shots.tscn` at 960×540 writes 40 numbered shots (`tests/volt_00`…`volt_39.png`), `volt_select.png` and `volt_mirror.png`, and passes **567 checks, 0 failed**.
- **All 31 clips:** the resource loads with 31 animations, 70 unique atlas regions and atlas 3840×3600; select preview uses the Volt sprite playing `idle`; p1 Volt uses the sprite path and p2 Reina stays vector. All 16 movement/reaction clips pose; all 12 normals via real `start_attack` land on pose 2 in the active frame; `fireball` spawns with projectile style `bolt`, `dp` with a live hitbox at air 157, and deterministic `super` with style `super_storm`, y=438.
- **Projectiles, hits and live playback:** deterministic `super` hits 6 times, combo 6, p2 hp 62.67; live idle/`hk` frames advance 0→1 and return to `idle`; live `super` spawns at t=0.270, frame 1/4, y=438 and its hit gives combo 1, p2 hp 87.11.
- **Mirror tint:** p2 Volt modulate `(0.84, 0.93, 1.12)`, p1 white.
- **Wiring check:** [`g3_check_report.txt`](g3_check_report.txt) now reports `build_volt_frames.gd present; volt_frames.tres present; SPRITE_SHEETS has volt` and no `NOT DONE YET` line.

Evidence: [`g4_ingame_check_report.txt`](g4_ingame_check_report.txt), [`g4_ingame_log.txt`](g4_ingame_log.txt) and [`g4_ingame_proof_sheet.png`](g4_ingame_proof_sheet.png). Run: `RES=960x540 bash .tools/xrun_long.sh .tools/volt_g4_main_final.log 180 res://tests/gui_volt_shots.tscn`; proof sheet: `python3 tools/make_volt_proof_sheet.py`.

## G2 crop and pose check (approved)

Source: the approved G1 raw copies in `raw/` (unchanged). The 24 cells were built with the shared `tools/make_sprites.py` builder (`SpriteBuilder`, `resize_rgba`, `anchor_of`), the scale table and the pocket-seal split. Rebuild with `python3 docs/design/volt/movement_strip/make_g2.py` from the repo root. Full per-pose numbers are in [`g2_check_report.txt`](g2_check_report.txt).

- **Cell fit:** 24/24 cells are 480×400, one pose per cell. **0 overflow, 0 border cuts, 0 cut hands or feet.** Smallest clear margins inside a cell: left 46 px, right 110 px, top 27 px, bottom 14 px (after size-normalization pass S1).
- **Ground line:** the lowest opaque pixel row is **385 in 24/24 cells**, so every pose sits on ground line **y = 386**.
- **Anchor:** anchor **x = 170**, max error **0.50 px**. Every strip uses the feet-band anchor. `knockdown` uses the shared center fallback (same as Kaito), so its pose bounding-box centre sits at x = 170.
- **Holes:** **0 enclosed holes ≥30 px.** The pocket-seal split closes the small `walk_f` arm gap.
- **Cell heights (px):** idle 352 / 355 / 359 / 355; walk_f 351 / 349 / 349; crouch 300; jump 341 / 335; block 345 / 347; block_crouch 300; hit 347 / 345; hit_crouch 302 / 298; knockdown 352 / 226 / 118; getup 271 / 319; win 349 / 346 (after size-normalization pass S1; before S1: getup 271 / 336, win 363 / 360). Widths are 155–268 px; every pose stays well inside 480×400.
- **Hitboxes:** Batch 0 has no attack hitboxes. The hitbox overlay check starts with the attack batches; this gate checks fit, ground line, anchor and cuts.
- **Raw copies:** hash-match `.tools/sprites/raw_volt/` for 12/12 files.

### Suit cleanup (approved; G1 exception closed)

- Interior gold cloth is snapped to the two suit gold tones (light `240,177,41`; shadow `198,125,12`): **255,879 px changed across 24/24 poses**.
- Bold ink outlines, transparent edges, navy/cyan panels, skin, other colours and alpha are untouched. No outline is erased.
- The thin fold/pec ink strokes stay as drawn cloth folds. This is not a full repaint.
- Before/after view: [`g2/suit_cleanup_check.png`](g2/suit_cleanup_check.png) (`idle#0`, `hit#0`).
- **Single owner:** `simplify_suit_gold()` lives in [`tools/sprite_configs/volt_common.py`](../../../../tools/sprite_configs/volt_common.py). `tools/sprite_configs/volt.py` imports the same function and applies it through the builder's optional `post_frame` hook after every cell build; `fit_check_config.py` re-exports it for `make_g2.py`. The G3 output matches the approved G2 cells pixel-for-pixel.

## G2 review decisions (approved)

1. Approve the 24 G2 design cells and the fit, ground line, anchor and no-cut checks; move to G3 builder check. — **Approved.**
2. Confirm the `knockdown` center-anchor fallback (same as Kaito), or ask for a feet-anchor change. — **Approved: center anchor.**
3. Sign off on the two-tone gold cleanup with the thin fold ink kept (this closes the G1 suit-linework exception), or request a hand repaint pass before G3. — **Approved with thin fold ink kept; G1 exception closed.**

After Batch 0: Batch 1 G2 is approved, Batch 2 G2 passes 12/12 (hitboxes 4/4, open-gap checks 6/6, skin 12/12), Batch 3 G2 passes 12/12 (hitboxes 4/4, open-gap checks 12/12, skin 12/12, center anchor) and Batch 4 G2 passes 10/10 (live dp hitbox 2/2, live spawn heights 2/2, open gaps 10/10 over 28 windows); all 15 attack clips are in the real config in plan order, and the full 31-clip G3 builder check passes (70 frames, 3840×3600, 2 spare cells; see above). G4 compile/wiring and in-game proof are done (see the G4 section above).

## G1 raw strips — approved

- **Base figure:** right-facing three-quarter guard on flat chroma green. The exposed ear was painted under the navy mask.
- **Pose budget:** 11 strips, 24 poses — `idle` 4, `walk_f` 3, `crouch` 1, `jump` 2, `block` 2, `block_crouch` 1, `hit` 2, `hit_crouch` 2, `knockdown` 3, `getup` 2, `win` 2. Aliases add no art: `intro` = `idle`, `walk_b` = `walk_f` reversed, `fall` = `jump#1`, `land` = `jump#1` + `crouch#0`, `ko` = `knockdown#2`.
- **Changes made before G1 approval:** idle was rebuilt as a clear breathing loop (shoulders and fists lift, knees straighten, boots planted; raw heights 657 / 663 / 670 / 662 px). Block was redrawn as a two-forearm shield. Crouch, block_crouch and hit_crouch were redrawn as deep squats. Hit was redrawn with a strong recoil. Knockdown lying poses were mirrored so the head falls left.
- **G1 checks:** all 11 strips split into 24/24 poses. Raw heights: idle 657–670 px, walk_f 655–658 px, block 727–731 px, jump 744–756 px. Gaps 14–139 px, edge clearance 19–55 px. Flat chroma green, one row per strip, full figures in frame. Details in [`qa_report.txt`](qa_report.txt).
- **G1 decisions (approved):** approve the base, the 11 raw strips and the clearer idle breathing loop. Accepted the suit linework cleanup in G2 and the `walk_f` arm-gap seal in the shared pocket-seal split (active in G2 and reused in G3).

## Non-game fit check

[`fit_check_config.py`](fit_check_config.py) re-exports the shared pocket-seal split, approved two-tone cleanup, scale table and 16 movement/reaction clips from `tools/sprite_configs/volt_common.py` for the G2 design pack. Run `python3 tools/make_sprites.py docs/design/volt/movement_strip/fit_check_config.py` from the repo root. It reads `raw/` and writes only to ignored `.tools/volt_sprites/preview_*`; it does not write game assets. Result: 24 frames, 0 `PROBLEM`, feet on the 386 ground line, zero enclosed holes ≥ 30 px.
