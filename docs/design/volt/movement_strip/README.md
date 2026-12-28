# Volt LIVE WIRE — Batch 0 Movement Strips, Full 31-Clip G3 Builder Check & G4 In-Game Proof

Status: **G2 approved; full 31-clip G3 builder check PASS; G4 compile, wiring and in-game proof PASS.** The Batch 0 G1 raw strips and G2 design cells are approved, including the `knockdown` center anchor and the two-tone gold cleanup. Batch 1 G2 is approved (partial pose 2 limb overlaps accepted); Batch 2, Batch 3 and Batch 4 G2 pass. All 15 attack clips (`jab`, `straight`, `lk`, `hk`, `clp`, `chp`, `clk`, `chk`, `alp`, `ahp`, `alk`, `ahk`, `fireball`, `dp`, `super`) are in the real config `tools/sprite_configs/volt.py` next to Batch 0, in plan order. The real config builds the full 31-clip atlas and manifest through the shared builder, with the G2 two-tone pass applied to every cell; every atlas cell matches the batch G2 cell pixel-for-pixel. The full **31-clip G3 gate passes** with no `PROBLEM` lines, no overflow, no enclosed holes, no border cuts, no ground mismatches and transparent spare cells; no placeholder attack frames exist. The sheet is compiled to [`volt_frames.tres`](../../../../assets/fighters/volt/volt_frames.tres) by [`tools/build_volt_frames.gd`](../../../../tools/build_volt_frames.gd) and wired as `"volt"` in `SPRITE_SHEETS`; the full 31-clip in-game GUI proof passes. No gameplay values, timing or clip names changed. The Volt pack is committed and pushed on GitHub main and ships in the release zip with the full `docs/` folder. Re-checked on GitHub main: logic, e2e, G3 and G4 checks pass. Per-frame numbers, heights, margins and cleanup totals are in [`g2_check_report.txt`](g2_check_report.txt), [`g3_check_report.txt`](g3_check_report.txt), [`g4_ingame_check_report.txt`](g4_ingame_check_report.txt) and on the review boards linked below; this README does not copy them.

![Volt G4 in-game proof sheet](g4_ingame_proof_sheet.png)

![Volt Batch 0 G3 builder check board](g3_review_board.png)

![Volt Batch 0 G2 cell and pose check — approved](g2_review_board.png)

![Volt Batch 0 raw strip review — G1 approved](raw_strip_review.png)

## Files

| File | What it is |
| --- | --- |
| [`g3_review_board.png`](g3_review_board.png) | G3 board: atlas cells in build order (Batch 0 + Batch 1 + Batch 2 + Batch 3 + Batch 4) plus spare cells, G2 cell match, checks and full-gate pass |
| [`g3_check_report.txt`](g3_check_report.txt) | G3 per-frame report: G2 cell match, cleanup pixels, geometry, heights, atlas, manifest and clip coverage |
| [`g3_builder_log.txt`](g3_builder_log.txt) | Raw output of `python3 tools/make_sprites.py tools/sprite_configs/volt.py` |
| [`make_g3_check.py`](make_g3_check.py) | Runs the real config through the builder, checks the atlas against the batch G2 cells, and writes the report and board |
| [`g4_ingame_proof_sheet.png`](g4_ingame_proof_sheet.png) | G4 proof sheet: portrait, select preview, battle idle, five normals (jab, straight, hk, chk, ahk), fireball, dp, super spawn and mirror tint |
| [`g4_ingame_check_report.txt`](g4_ingame_check_report.txt) | G4 in-game check report: compile/wiring, clip coverage and check results |
| [`g4_ingame_log.txt`](g4_ingame_log.txt) | Raw `[VOLT]` output of `tests/gui_volt_shots.tscn` (exit 0) |
| [`g2_review_board.png`](g2_review_board.png) | Approved G2 board (its "ready for review" badge is the pre-approval gate record): all design cells at 1:1 with ground line and anchor guides |
| [`g2/cells/`](g2/cells/) | Batch 0 approved RGBA design cells, 480×400, one pose per cell, named `<strip>_<pose>.png` |
| [`g2_check_report.txt`](g2_check_report.txt) | G2 per-pose bbox, margins, lowest row, anchor, holes, suit cleanup pixels and raw-copy sync |
| [`g2/suit_cleanup_check.png`](g2/suit_cleanup_check.png) | Before/after two-tone check for `idle#0` and `hit#0` |
| [`make_g2.py`](make_g2.py) | Builds the G2 cells, check report, review board and cleanup check from the approved raw copies |
| [`raw_strip_review.png`](raw_strip_review.png) | G1 board: base figure, raw strips, poses, checks and notes (approved; pre-approval badge) |
| [`live_wire_base_green.png`](live_wire_base_green.png) | Green-screen base figure (`raw/base.jpg`), right-facing three-quarter guard |
| [`raw/`](raw/) | Full-resolution copies of `base.jpg` and the raw strip JPGs (approved, unchanged) |
| [`make_raw_review.py`](make_raw_review.py) | Rebuilds the G1 board and base PNG, and runs the raw split and copy-sync checks |
| [`qa_report.txt`](qa_report.txt) | Output of the G1 pose-count, height, gap, edge-clearance and copy-sync checks |
| [`fit_check_config.py`](fit_check_config.py) | Design-pack Batch 0 fit config; re-exports the shared split, cleanup and Batch 0 tables from `tools/sprite_configs/volt_common.py` |

Real builder files and outputs:

| File | What it is |
| --- | --- |
| [`tools/sprite_configs/volt_common.py`](../../../../tools/sprite_configs/volt_common.py) | Single owner of the pocket-seal split (`split_volt`), G2 two-tone cleanup (`simplify_suit_gold`), Batch 0 + Batch 1 + Batch 2 + Batch 3 + Batch 4 tables (including the S1 + S2 per-pose frame scale entries), plan-ordered attack tables/fallback anchors and the 31-clip plan list |
| [`tools/sprite_configs/volt.py`](../../../../tools/sprite_configs/volt.py) | Real Volt config: Batch 0 + Batch 1 + Batch 2 + Batch 3 + Batch 4 strips, scale table, feet/center anchors, all 31 clips in plan order and the `post_frame` cleanup hook |
| [`assets/fighters/volt/volt_sheet.png`](../../../../assets/fighters/volt/volt_sheet.png) | Full 31-clip RGBA atlas (wired; rows, columns and spare cells are in the G3 report) |
| [`assets/fighters/volt/volt_manifest.json`](../../../../assets/fighters/volt/volt_manifest.json) | Frame cells and 31 animation clips for the full 31-clip atlas |
| [`tools/build_volt_frames.gd`](../../../../tools/build_volt_frames.gd) | Compiles `volt_frames.tres` from the manifest and atlas (SpriteFrames for all 31 animations) |
| [`assets/fighters/volt/volt_frames.tres`](../../../../assets/fighters/volt/volt_frames.tres) | Compiled SpriteFrames resource, wired into `SPRITE_SHEETS` (`"volt"`) |
| [`tests/gui_volt_shots.gd`](../../../../tests/gui_volt_shots.gd) / [`.tscn`](../../../../tests/gui_volt_shots.tscn) | G4 in-game GUI proof test: all 31 clips, select preview, mirror tint, special/super spawns and live `_process` checks |
| [`tools/make_volt_proof_sheet.py`](../../../../tools/make_volt_proof_sheet.py) | Builds `g4_ingame_proof_sheet.png` from the GUI test screenshots |

The sprite builder reads its raw strips from `raw_dir = docs/design/volt/movement_strip/raw` (the approved copies in this repository), so the real config builds on a fresh clone. When the local development copy `.tools/sprites/raw_volt/` exists, `make_g2.py` and `make_g3_check.py` hash-check all Batch 0 files against it; `make_g3_check.py` also hash-checks the Batch 1–4 raw copies in `../attack_strips/raw/`. Without that local folder the builder still runs and the G3 report notes that the sync check was skipped.

## G3 builder check — full 31 clips (PASS)

Run `python3 tools/make_sprites.py tools/sprite_configs/volt.py`, then `python3 docs/design/volt/movement_strip/make_g3_check.py` from the repo root. Full numbers are in [`g3_check_report.txt`](g3_check_report.txt); builder output is in [`g3_builder_log.txt`](g3_builder_log.txt); the board is [`g3_review_board.png`](g3_review_board.png).

- **Real config:** `tools/sprite_configs/volt.py` reads the approved Batch 0 copies in `raw/` and the Batch 1–4 copies in `../attack_strips/raw/` (each attack strip has a `raw` path relative to the movement raw folder), uses the shared pocket-seal split, the G2 scale tables (Batch 0 + Batch 1 + Batch 2 + Batch 3 + Batch 4), all 31 clips in plan order (16 Batch 0 clips plus `jab`, `straight`, `lk`, `hk`, `clp`, `chp`, `clk`, `chk`, `alp`, `ahp`, `alk`, `ahk`, `fireball`, `dp`, `super`) and the center anchor for `knockdown` and the four air normals (`fireball`, `dp`, `super` use the feet anchor), and writes `assets/fighters/volt/volt_sheet.png` and `volt_manifest.json` (review pages to ignored `.tools/sprites/volt/`).
- **Builder result:** every frame is free of `PROBLEM` lines; no overflow, no enclosed holes ≥30 px, no ground-line mismatches, no border cuts; the quality line reports zero enclosed holes; review pages are written.
- **Atlas and manifest:** the atlas is RGBA with transparent spare cells; the manifest holds all frames and all 31 clips. Every atlas crop matches the batch G2 cells pixel-for-pixel (Batch 0 + Batch 1 + Batch 2 + Batch 3 + Batch 4), with atlas size and cell layout in the report.
- **Two-tone pass in G3:** the builder's optional `post_frame` hook calls `simplify_suit_gold` after each cell build, before the hole guard and atlas packing. It changes interior gold in every pose; alpha is unchanged; every final cell and atlas crop is pixel-identical to its G2 cell. Per-batch cleanup totals are in [`g3_check_report.txt`](g3_check_report.txt).
- **Single owner:** `split_volt`, `simplify_suit_gold` and the Batch 0 + Batch 1 + Batch 2 + Batch 3 + Batch 4 tables live only in [`tools/sprite_configs/volt_common.py`](../../../../tools/sprite_configs/volt_common.py). `tools/sprite_configs/volt.py` imports them directly; `fit_check_config.py` re-exports the Batch 0 tables for `make_g2.py`. No duplicate cleanup code exists.
- **Geometry:** anchor errors stay inside the gate limit; all margins are clear. Maximum anchor error, smallest margins and the poses that set them are in [`g3_check_report.txt`](g3_check_report.txt).
- **Heights:** standing/walk/block/hit/win strips stay steady (per-strip spans are in the report); crouch and block_crouch are single poses; knockdown and getup are transitions by design. `jab`, `straight` and `hk` stay within their span limit. The attack clips stay inside their attack height bands after size-normalization passes S1 + S2 (bands and per-clip heights are in the report). All strip height checks pass.
- **Shared builder regression check:** Kaito and Titan have no `post_frame` hook, so the optional hook stays off for them and their build path is unchanged; their shipped atlases rebuild byte-identically.

| G3 gate item | Full 31-clip result |
| --- | --- |
| Clip names | all 31 clips present in plan order (16 Batch 0 clips + 15 attack clips: `jab`, `straight`, `lk`, `hk`, `clp`, `chp`, `clk`, `chk`, `alp`, `ahp`, `alk`, `ahk`, `fireball`, `dp`, `super`) |
| `PROBLEM` lines / holes | none |
| Body heights | all strip height checks pass; standing/walk/block/hit/win and Jab/Straight/HK steady; the attack clips stay inside their attack height bands |
| Atlas | every atlas cell matches the batch G2 cells; spare cells transparent (size and layout in the report) |
| G4 | compile/wiring and in-game proof PASS: `volt_frames.tres`, `SPRITE_SHEETS["volt"]`, GUI checks passed |

**G4 done:** all 31 clips are compiled into `volt_frames.tres`, wired through `SPRITE_SHEETS`, and checked in game (`tests/gui_volt_shots.tscn`). No placeholder attack art exists. See the G4 section below for evidence.

## G4 compile, wiring and in-game proof — full 31 clips (PASS)

- **Base (GitHub sync):** re-run on the synced main base; logic and e2e pass on the same base. The proof sheet shows main's HUD and Reina's Viking vector art.
- **Compile:** `tools/build_volt_frames.gd` reads `volt_manifest.json` and `volt_sheet.png` and writes `assets/fighters/volt/volt_frames.tres` with all 31 animations and atlas frames (file size in the report).
- **Wiring:** `SPRITE_SHEETS` in `scripts/fighter_visual.gd` maps `"volt"` to `res://assets/fighters/volt/volt_frames.tres`; Reina stays on the vector rig.
- **In-game GUI test:** `tests/gui_volt_shots.tscn` at 960×540 writes the numbered shots (`tests/volt_00`…`volt_39.png`), `volt_select.png` and `volt_mirror.png`; all checks pass with no failures.
- **All 31 clips:** the resource loads with 31 animations, unique atlas regions and the expected atlas size; select preview uses the Volt sprite playing `idle`; p1 Volt uses the sprite path and p2 Reina stays vector. All 16 movement/reaction clips pose; all 12 normals via real `start_attack` land on pose 2 in the active frame; `fireball` spawns with projectile style `bolt`, `dp` with a live hitbox, and deterministic `super` with style `super_storm`.
- **Projectiles, hits and live playback:** deterministic `super` hits repeatedly and updates the combo; live idle/`hk` frames advance and return to `idle`; live `super` spawns and its hit registers. Exact frame, position, combo and hp values are in [`g4_ingame_check_report.txt`](g4_ingame_check_report.txt).
- **Mirror tint:** p2 Volt gets the mirror modulate tint, p1 stays white.
- **Wiring check:** [`g3_check_report.txt`](g3_check_report.txt) reports `build_volt_frames.gd present; volt_frames.tres present; SPRITE_SHEETS has volt` and no `NOT DONE YET` line.

Evidence: [`g4_ingame_check_report.txt`](g4_ingame_check_report.txt), [`g4_ingame_log.txt`](g4_ingame_log.txt) and [`g4_ingame_proof_sheet.png`](g4_ingame_proof_sheet.png). Run: `RES=960x540 bash .tools/xrun_long.sh .tools/volt_g4_main_final.log 180 res://tests/gui_volt_shots.tscn`; proof sheet: `python3 tools/make_volt_proof_sheet.py`.

## G2 crop and pose check (approved)

Source: the approved G1 raw copies in `raw/` (unchanged). The cells were built with the shared `tools/make_sprites.py` builder (`SpriteBuilder`, `resize_rgba`, `anchor_of`), the scale table and the pocket-seal split. Rebuild with `python3 docs/design/volt/movement_strip/make_g2.py` from the repo root. Full per-pose numbers and fit notes are in [`g2_check_report.txt`](g2_check_report.txt) and on [`g2_review_board.png`](g2_review_board.png).

- **Cell fit:** the design cells are 480×400, one pose per cell. No overflow, no border cuts, no cut hands or feet; margins are clear (smallest margins after size-normalization passes S1 + S2 are in the report).
- **Ground line:** every pose sits on ground line **y = 386** (lowest opaque row 385 in every cell).
- **Anchor:** anchor **x = 170** within the gate limit. Every strip uses the feet-band anchor. `knockdown` uses the shared center fallback (same as Kaito), so its pose bounding-box centre sits at x = 170.
- **Holes:** no enclosed holes ≥30 px. The pocket-seal split closes the small `walk_f` arm gap.
- **Cell heights:** per-strip cell heights after size-normalization passes S1 + S2 are in [`g2_check_report.txt`](g2_check_report.txt) and on [`g2_review_board.png`](g2_review_board.png).
- **Hitboxes:** Batch 0 has no attack hitboxes. The hitbox overlay check starts with the attack batches; this gate checks fit, ground line, anchor and cuts.
- **Raw copies:** hash-match `.tools/sprites/raw_volt/` for every raw file.

### Suit cleanup (approved; G1 exception closed)

- Interior gold cloth is snapped to the two suit gold tones (light `240,177,41`; shadow `198,125,12`): every pose is cleaned; the per-pose px total is in the G2 and G3 reports.
- Bold ink outlines, transparent edges, navy/cyan panels, skin, other colours and alpha are untouched. No outline is erased.
- The thin fold/pec ink strokes stay as drawn cloth folds. This is not a full repaint.
- Before/after view: [`g2/suit_cleanup_check.png`](g2/suit_cleanup_check.png) (`idle#0`, `hit#0`).
- **Single owner:** `simplify_suit_gold()` lives in [`tools/sprite_configs/volt_common.py`](../../../../tools/sprite_configs/volt_common.py). `tools/sprite_configs/volt.py` imports the same function and applies it through the builder's optional `post_frame` hook after every cell build; `fit_check_config.py` re-exports it for `make_g2.py`. The G3 output matches the approved G2 cells pixel-for-pixel.

## G2 review decisions (approved)

1. Approve the Batch 0 G2 design cells and the fit, ground line, anchor and no-cut checks; move to G3 builder check. — **Approved.**
2. Confirm the `knockdown` center-anchor fallback (same as Kaito), or ask for a feet-anchor change. — **Approved: center anchor.**
3. Sign off on the two-tone gold cleanup with the thin fold ink kept (this closes the G1 suit-linework exception), or request a hand repaint pass before G3. — **Approved with thin fold ink kept; G1 exception closed.**

After Batch 0: Batch 1 G2 is approved; Batches 2, 3 and 4 G2 pass; all 15 attack clips are in the real config in plan order, and the full 31-clip G3 builder check passes (see above). G4 compile/wiring and in-game proof are done (see the G4 section above).

## G1 raw strips — approved

- **Base figure:** right-facing three-quarter guard on flat chroma green. The exposed ear was painted under the navy mask.
- **Pose budget:** 11 strips, 24 poses — `idle` 4, `walk_f` 3, `crouch` 1, `jump` 2, `block` 2, `block_crouch` 1, `hit` 2, `hit_crouch` 2, `knockdown` 3, `getup` 2, `win` 2. Aliases add no art: `intro` = `idle`, `walk_b` = `walk_f` reversed, `fall` = `jump#1`, `land` = `jump#1` + `crouch#0`, `ko` = `knockdown#2`.
- **Changes made before G1 approval:** idle was rebuilt as a clear breathing loop (shoulders and fists lift, knees straighten, boots planted). Block was redrawn as a two-forearm shield. Crouch, block_crouch and hit_crouch were redrawn as deep squats. Hit was redrawn with a strong recoil. Knockdown lying poses were mirrored so the head falls left.
- **G1 checks:** all 11 strips split cleanly into 24 poses. Raw heights, gaps, edge clearance and the flat-green check are in [`qa_report.txt`](qa_report.txt) and on [`raw_strip_review.png`](raw_strip_review.png).
- **G1 decisions (approved):** approve the base, the 11 raw strips and the clearer idle breathing loop. Accepted the suit linework cleanup in G2 and the `walk_f` arm-gap seal in the shared pocket-seal split (active in G2 and reused in G3).

## Non-game fit check

[`fit_check_config.py`](fit_check_config.py) re-exports the shared pocket-seal split, approved two-tone cleanup, scale table and 16 movement/reaction clips from `tools/sprite_configs/volt_common.py` for the G2 design pack. Run `python3 tools/make_sprites.py docs/design/volt/movement_strip/fit_check_config.py` from the repo root. It reads `raw/` and writes only to ignored `.tools/volt_sprites/preview_*`; it does not write game assets. Result: all frames build with no `PROBLEM`, feet on the 386 ground line and no enclosed holes ≥30 px; see the builder output for the per-frame numbers.
