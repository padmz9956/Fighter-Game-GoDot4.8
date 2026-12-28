# Volt — Attack Animation Variation Plan (LIVE WIRE)

Status: **approved**. The production model sheet and this plan are approved. Batch 0 G1 raw strips and G2 cells are approved: 24 design cells at 480×400 in [`movement_strip/g2/cells/`](movement_strip/g2/cells/), with the [G2 board](movement_strip/g2_review_board.png), including the `knockdown` center anchor and the two-tone gold cleanup. The **Batch 0 G3 builder check passes** with the real config `tools/sprite_configs/volt.py`: 24 frames / 16 clips, 0 `PROBLEM`, 0 enclosed holes ≥30 px, steady body heights, atlas 3840×1200 RGBA, and 24/24 cells pixel-identical to the approved G2 cells with the cleanup applied through the builder `post_frame` hook. See the [G3 board](movement_strip/g3_review_board.png), [`movement_strip/g3_check_report.txt`](movement_strip/g3_check_report.txt) and [`movement_strip/README.md`](movement_strip/README.md). **Batch 1 G2 is approved (partial pose 2 limb overlaps accepted):** four strips × 3 poses — `jab`, `straight`, `hk`, `chk` — pass the G1 raw checks and yield 12 design cells at 480×400 in [`attack_strips/g2/cells/`](attack_strips/g2/cells/), with 4/4 pose 2 strike points inside the real hitboxes, all 12 faces in the agreed Warm Skin `#9A5C3D` palette, the HK#1 side cowl verified and the `jab#0` / `jab#1` arm-to-torso gaps open (no black spaces); see the [Batch 1 G2 board](attack_strips/batch1_g2_review_board.png), [G1 board](attack_strips/batch1_review_board.png), [`attack_strips/README.md`](attack_strips/README.md) and [`attack_strips/batch1_g2_check_report.txt`](attack_strips/batch1_g2_check_report.txt). **Batch 1 is in the real config and the Batch 0 + Batch 1 G3 builder check passes:** the approved `jab`, `straight`, `hk` and `chk` entries (4 strips / 12 frames) build a 3840×2000 atlas (20 clips, 36 frames, 5 rows), 0 `PROBLEM`, 0 holes, 0 overflow, 0 border cuts, 36/36 cells pixel-identical to the approved G2 cells; see [`movement_strip/g3_check_report.txt`](movement_strip/g3_check_report.txt) and [`movement_strip/g3_review_board.png`](movement_strip/g3_review_board.png). **Batch 2 grounded normals pass G2 and are in the real config:** `lk`, `clp`, `chp`, `clk` (4 strips / 12 poses) pass G1 (post-G2 strips), G2 crop/pose/skin/open-gap checks (12/12 cells at 480×400, skin 12/12, open-gap 6/6) and the hitbox check (4/4 pose 2 strike points inside the live `lk`/`clp`/`chp`/`clk` boxes; partial limb overlaps reported: `lk#1` 98% boot, `clp#1` 99% glove, `chp#1` 1% glove top, `clk#1` 83% boot — values after size pass S2); see the [Batch 2 G2 board](attack_strips/batch2_g2_review_board.png), [G1 board](attack_strips/batch2_review_board.png) and [`attack_strips/README.md`](attack_strips/README.md). **Batch 0 + Batch 1 + Batch 2 G3 builder check passes:** the eight attack clips build in plan order (`jab`, `straight`, `lk`, `hk`, `clp`, `chp`, `clk`, `chk`) into a 3840×2400 atlas (24 clips, 48 frames, 6 rows, 0 spare cells), 0 `PROBLEM`, 0 holes, 0 overflow, 0 border cuts, 48/48 cells pixel-identical to the batch G2 cells; see [`movement_strip/g3_check_report.txt`](movement_strip/g3_check_report.txt) and [`movement_strip/g3_review_board.png`](movement_strip/g3_review_board.png). **Batch 3 G2 passes 12/12** (hitbox checks 4/4, open-gap checks 12/12 over 19 windows, skin 12/12, shared center anchor; `alp` 100% glove, `ahp` 100% fist, `alk` 99% boot with the heel edge 2 px left of the box, `ahk` 100% boot) and the four air normals (`alp`, `ahp`, `alk`, `ahk`, 12 frames) are in the real config in plan order. The **Batch 0 + Batch 1 + Batch 2 + Batch 3 G3 builder check passes**: 28 clips, 60 frames, atlas 3840×3200 RGBA (8 rows × 8 columns, 4 spare cells), 60/60 cells equal the batch G2 cells, 0 problems, 0 holes. **Batch 4 G1 raw strips pass (v1.4) and G2 passes 10/10:** 3 strips / 10 poses (`fireball`, `dp`, `super`) yield 10 design cells at 480×400 with feet anchor x=170, live `dp` hitbox checks 2/2 (live-active poses 1+2), live spawn heights 2/2, skin 10/10 and open gaps 10/10 over 28/28 windows (reports and boards in [`attack_strips/README.md`](attack_strips/README.md)). **Batch 4 is in the config and the full 31-clip G3 builder check passes:** 31 clips, 70 frames, atlas 3840×3600 RGBA (9 rows × 8 columns, 2 spare cells), 70/70 cells equal the batch G2 cells, 0 `PROBLEM`, 0 holes, 0 overflow, 0 border cuts, 0 ground mismatches. No placeholder attack art exists. The sheet is compiled to `assets/fighters/volt/volt_frames.tres` (31 animations, 70 atlas frames) by `tools/build_volt_frames.gd`, wired as `"volt"` in `SPRITE_SHEETS` in `scripts/fighter_visual.gd`, and proven in game by `tests/gui_volt_shots.tscn` (31 clips, 567/567 checks, 0 failed; see [`movement_strip/g4_ingame_proof_sheet.png`](movement_strip/g4_ingame_proof_sheet.png)). The plan below stays the reference for all 31 implemented clips.

---

## 1. Goal

Give Volt his own attack motion so the four fighters do not look like the same moveset with a different skin.

- Keep every current move name, input, hitbox, hurtbox, damage value, hitstun, blockstun and timing value.
- Fit the existing hitboxes and active windows. The game stretches each clip to the state time.
- Treat the current Kaito/Titan/shared-rig motion as the baseline: guard, snap punch or kick,
  return to guard. Volt must not be a bigger or faster copy of that.
- Volt's lane: **spring-loaded showman kickboxer**.
  - Bouncy rushdown rhythm and quick grounded weight switches.
  - Off-axis shoulders and open-hand feints.
  - Grounded spinning kicks and one planted-hand breakdance sweep.
  - Crisp finishes: shoulder roll, snap-back guard, grounded shoulder pop, one open-hand "ta-da"
    present and one fast-draw salute. Keep hand flourishes rare, not on every attack.
  - Athletic and cool. The flair is crisp and controlled, never clowning or slapstick.

---

## 2. Fixed guardrails

| Item | Rule |
| --- | --- |
| Gameplay data | No change to `GameData.ATTACKS`, `SPECIALS`, `SUPERS`, Volt stats or move names. |
| Hitboxes | The **striking limb or hit point** (fist, foot, palm, or the throw/spawn hand) must sit inside the current hitbox. The whole body does not have to sit inside it. No new reach or new hit height. |
| Timing | All 12 normals keep their current startup, active and recovery. `ARC BOLT`, `THUNDER UPPERCUT` and `THUNDER CHAIN` keep their current clip lengths and spawn times. |
| Clip names | All 31 clip names stay: `idle`, `intro`, `walk_f`, `walk_b`, `crouch`, `jump`, `fall`, `land`, `block`, `block_crouch`, `hit`, `hit_crouch`, `knockdown`, `getup`, `ko`, `win`, `jab`, `straight`, `lk`, `hk`, `clp`, `chp`, `clk`, `chk`, `alp`, `ahp`, `alk`, `ahk`, `fireball`, `dp`, `super`. |
| Facing | Every frame faces right. The game flips Volt with `scale.x`. |
| Effects | No baked lightning, glow, dust, speed lines, impact bursts or floor marks. `fx.gd` and `projectile.gd` draw all effects and projectiles. |
| Sprite spec | 480 × 400 cells, 8 atlas columns, feet point (anchor) at x = 170, ground line at y = 386. |
| Style | Bold ink, flat two-tone shading, clean shapes that read at fight distance. No dotted shading or tiny glow seams. |
| Production wiring (G4, done) | `tools/sprite_configs/volt.py` builds the full 31-clip sheet (70 frames, 3840×3600; all 15 attack clips in plan order; G3 builder check PASS). `tools/build_volt_frames.gd` compiles `assets/fighters/volt/volt_frames.tres` (31 animations, 70 atlas frames), and `SPRITE_SHEETS` in `scripts/fighter_visual.gd` maps `"volt"` to it. The drawn vector rig stays as fallback. **G4 in-game proof passes:** `tests/gui_volt_shots.tscn`, 31 clips, 567/567 checks. |

Volt's current gameplay values: `atk_speed = 1.06`, `power = 0.94`, `reach = 1.0`, `height_scale = 1.0`,
`hurt_w = 64`, `hurt_h = 318`, `hurt_crouch_h = 256`.

"Active window" below means the part of the clip, in percent, when the attack can hit. "Pose 2" means
the second frame of the clip.

---

## 3. Timing rules, verified from the code

- `Fighter._scaled_attack()` divides `startup`, `active` and `recovery` by `atk_speed` for normal attacks.
  Because all three values are divided by the same number, Volt's active window as a percentage of the
  clip is the same as the base data.
- `_start_projectile()` divides `startup` and `recovery` by `atk_speed`; the clip total is
  `startup + recovery`.
- `_start_dp()` scales the DP data by `atk_speed` but forces the clip and state to `0.72 s`.
- `start_super()` divides only `startup` by `atk_speed`; `recovery` is not divided. The clip total is
  `startup + recovery`.
- A clip with 3 poses gives pose 1 = 0–33.3%, pose 2 = 33.3–66.7%, pose 3 = 66.7–100%.
- A clip with 4 poses gives pose 1 = 0–25%, pose 2 = 25–50%, pose 3 = 50–75%, pose 4 = 75–100%.

### 3.1 Normal attacks at Volt speed

| Clip | Move | Volt total | Active window | Volt strike pose | Fit with pose 2 (33.3–66.7%) |
| --- | --- | ---: | ---: | --- | --- |
| `jab` | standing LP | 0.245 s | 26.9–50.0% | Buzzer Jab | Pose 2 covers from 33.3 to 50.0%. Pose 1 must already show the shoulder loading forward. |
| `straight` | standing HP | 0.472 s | 30.0–46.0% | Live-Wire Cross | Pose 2 covers the full window. |
| `lk` | standing LK | 0.330 s | 28.6–48.6% | Switch-Step Snap | Pose 2 covers 33.3 to 48.6%. Pose 1 is the fast grounded weight switch. |
| `hk` | standing HK | 0.566 s | 31.7–46.7% | Spotlight Spin Kick | Pose 2 covers the full window. |
| `clp` | crouch LP | 0.236 s | 24.0–48.0% | Low Buzzer | Pose 2 covers 33.3 to 48.0%. Pose 1 starts from the ducked pose. |
| `chp` | crouch HP | 0.509 s | 25.9–44.4% | Thunder-Screw Uppercut | Pose 2 covers 33.3 to 44.4%. Pose 1 is a grounded active coil, not a neutral pause. |
| `clk` | crouch LK | 0.311 s | 27.3–48.5% | Toe-Tap Flick | Pose 2 covers 33.3 to 48.5%. |
| `chk` | crouch HK (sweep) | 0.575 s | 29.5–44.3% | Breakdance Sweep | Pose 2 covers the full window. |
| `alp` | air LP | 0.274 s | 24.1–65.5% | Air Flick | Pose 2 covers 33.3 to 65.5%. Pose 1 must already be moving into the palm flick. |
| `ahp` | air HP | 0.349 s | 29.7–67.6% | Corkscrew Diver | Pose 2 covers 33.3 to 66.7%; the last 0.9 points (about 0.003 s) fall into pose 3. Hold the strike to the end of pose 2. |
| `alk` | air LK | 0.330 s | 25.7–71.4% | Scissor Snap | Pose 2 covers 33.3 to 66.7%. The active tail ends at 71.4%, about 0.016 s into pose 3. Pose 3 is a half-retracted follow-through. |
| `ahk` | air HK | 0.406 s | 32.6–72.1% | Flying Axe Chop | Pose 2 covers 33.3 to 66.7%. The active tail ends at 72.1%, about 0.022 s into pose 3. Pose 3 is a half-retracted follow-through. |

The active window starts **0.003–0.038 s (3–38 ms) before pose 2 begins** on the fast normals. The gap
is largest on `chp` (about 38 ms), `alp` and `alk` (about 25 ms), and smallest on `ahk` (about 3 ms).
Pose 1 must already be a loaded, moving pose (not a neutral wait), and pose 2 must be the clean hit
shape. This matches how the existing sheets work.

### 3.2 Special and super timing

| Clip | Volt timing | Hit / spawn point | Recommended blast pose |
| --- | --- | --- | --- |
| `fireball` (ARC BOLT) | Light: startup 0.151 s + recovery 0.245 s = 0.396 s. Heavy: startup 0.189 s + recovery 0.245 s = 0.434 s. | Projectile spawns at 38.1% (light) or 43.5% (heavy) of the clip. Spawn height is 198 px above feet. | Pose 2 (33.3–66.7%) is the throw. Spawn happens 4.8–10.2 points into it. |
| `dp` (THUNDER UPPERCUT) | Scaled data fields: startup 0.066 s, active 0.283 s, recovery 0.189 s (sum 0.538 s). `_start_dp()` forces the state/clip to 0.72 s, so the tail stretches. | Hitbox is active from 0.066 s to 0.349 s: 9.2–48.5% of the 0.72 s state, 0.283 s total. About 0.174 s falls in pose 1 (9.2–33.3%) and 0.109 s in pose 2 (33.3–48.5%). The effective tail after 48.5% is about 0.371 s. Box: 0–132 px forward, 106–356 px high. | Pose 1 (0–33.3%) is an active matador launch coil. Pose 2 (33.3–66.7%) is the full overhead corkscrew strike. Pose 3 is the airborne follow-through. |
| `super` (THUNDER CHAIN) | Startup 0.264 s + recovery 0.420 s = 0.684 s. Four poses, 25% each. | Six-hit storm spawns at 38.6% of the clip, inside pose 2 (25–50%). Projectile height is 182 px above feet. | **Pose 2 must be the double-palm blast.** Keep gameplay timing unchanged. |

### 3.3 THUNDER CHAIN decision

Titan's super was retuned so its blast lands on pose 4 (75%). Volt's super is not retuned: its storm
spawns at 38.6%, during pose 2. Changing Volt's startup or recovery to move the spawn to pose 4 would
change attack timing, so this plan does **not** recommend it. Instead, the four poses are staged around
the real spawn point:

- Pose 1 (0–25%): whip-crack windup.
- Pose 2 (25–50%): double-palm blast; this is visible before and during the 38.6% spawn.
- Pose 3 (50–75%): arms sweep wide, conducting the storm.
- Pose 4 (75–100%): conductor's wind-down — arms sweep down and out into a confident open-palm
  shrug/bow, then reset to guard.

This keeps every gameplay number, gives a clear cast pose on the spawn, and still reads as a four-part
showman super.

---

## 4. Pose count and frame budget

Recommendation: give **all 12 normal attacks 3 unique poses each**. This adds 5 unique frames compared
with Kaito's layout, removes reused stance frames, and gives Volt a distinct recovery pose on every
normal.

| Group | Clips (unique strips) | Unique frames |
| --- | --- | ---: |
| Movement and reactions | `idle` 4, `walk_f` 3, `crouch` 1, `jump` 2, `block` 2, `block_crouch` 1, `hit` 2, `hit_crouch` 2, `knockdown` 3, `getup` 2, `win` 2 | 24 |
| Normal attacks | 12 clips × 3 poses | 36 |
| Specials and super | `fireball` 3, `dp` 3, `super` 4 | 10 |
| **Total unique frames** | **31 clips** | **70** |

Aliases add no new art: `intro` = `idle`, `walk_b` = `walk_f` reversed, `fall` = `jump#1`,
`land` = `jump#1` + `crouch#0`, `ko` = `knockdown#2`.

Where the extra 5 frames come from (compared with Kaito's 65):

- `clp`: 2 → 3 poses. Kaito's 2-pose version puts the punch pose at 50–100%, after the active window ends.
  A 3-pose version puts the strike at 33–67% and covers 33–48%.
- `lk`: 3 poses with a real recovery pose instead of reusing the stance frame.
- `alp`: 2 → 3 poses. The air-palm strike now covers 33–65%, not just the second half.
- `ahp`: 3 unique poses instead of reusing the last strike frame.
- `alk`: 2 → 3 poses. Gives a strike pose and a half-retracted follow-through; the active tail runs
  about 0.016 s into pose 3.

Pose 3 on the two air kicks (`alk` and `ahk`) must be a **half-retracted follow-through/recovery shape**:
the leg is still readable but folding back, not a full retract and not held fully extended. The active
tail runs about **0.016 s** into pose 3 for `alk` and about **0.022 s** for `ahk`. For comparison,
`ahp` has only about 0.003 s of active tail in pose 3, and `alk`/`ahk` pose 2 holds the full strike to
66.7%.

Optional exact-late-coverage variant: add a 4th pose to both `alk` and `ahk`. That gives **72 unique
frames**, still 9 rows × 8 columns = **3840 × 3600** with no spare cells. The recommended budget stays
70 frames, which keeps 2 spare cells and needs fewer drawings.

Atlas math for the recommended 70 frames:

- 8 columns per row.
- Rows = ceil(70 / 8) = **9 rows** (72 cells, 2 spare).
- Sheet size = (8 × 480) × (9 × 400) = **3840 × 3600 px**.

Packing 70 frames needs **no builder or runtime change compared with 65 frames**; the sheet size is the
same. `tools/sprite_configs/volt.py` now builds the full 31-clip sheet (70 frames, 3840×3600),
`tools/build_volt_frames.gd` compiles `volt_frames.tres`, and `"volt"` is in `SPRITE_SHEETS` in
`scripts/fighter_visual.gd`. The drawn vector rig stays as fallback. G4 in-game proof passes
(`tests/gui_volt_shots.tscn`, 31 clips, 567/567 checks).

If the user prefers to stay at 65 frames, the fallback is Kaito's 2-pose layout for `clp`, `alp`, `alk`
and reused frames for `lk` and `ahp`. That saves 5 frames but gives up the timing fit and the unique
recoveries above. This plan recommends the 70-frame version.

---

## 5. Normal attacks — move by move

Hit boxes below use game units: "forward" is distance from Volt's x position; "high" is height above
the feet. Poses 1, 2 and 3 play at 0–33%, 33–67% and 67–100% unless noted. Only the striking limb or
hit point must sit inside the hitbox; the whole body does not have to.

### 5.1 Standing normals

#### Buzzer Jab — `jab` (standing LP)
- **Hit zone:** 50–150 px forward, 258–306 px high. Active 26.9–50.0%. 3 poses.
- **Pose 1 — load:** loose, high lead shoulder rolled forward; lead fist half-cocked beside the cheek;
  rear hand open and low by the hip; weight on the rear foot; confident grin. The shoulder is already
  moving forward, so the 27% active start does not look early.
- **Pose 2 — buzz:** compact lead-hand jab at head height, lead fist inside the 50–150 px forward and
  258–306 px high box. Shoulder punches forward, hips turn, front heel lifts, rear open hand flicks back
  for balance.
- **Pose 3 — shoulder roll:** fist snaps back across the chest, lead shoulder rolls up and back, rear
  hand returns to guard, head cocks with a grin, feet settle onto the balls of the feet.
- **Why it is not the baseline:** Kaito's is an upright, elbow-tucked karate jab; Titan's is a heavy
  shoulder-driven arm; a standard light is a guard-pump straight. Volt's is a shoulder flick with an
  open counter-hand and a cocky roll-off.

#### Live-Wire Cross — `straight` (standing HP)
- **Hit zone:** 56–184 px forward, 264–322 px high. Active 30.0–46.0%. 3 poses.
- **Pose 1 — pull the curtain:** rear hand starts low by the rear hip; lead arm sweeps across and out to
  the side, opening the chest; rear heel lifts; torso coils. The lead arm movement is the feint.
- **Pose 2 — live wire:** rear hand corkscrews straight out at head height, the fist inside the
  56–184 px forward and 264–322 px high box. Hips and chest rotate hard, lead arm sweeps back behind
  him like a tail, rear heel kicks high, front knee bends into the punch.
- **Pose 3 — snap-back guard:** the punching arm snaps back to high guard; the lead hand opens low and
  flicks up; the chin lifts with a grin; the rear heel settles. No twirl, wrist point or finger-gun.
- **Why it is not the baseline:** the sweeping lead arm and low rear-hand start make a different shape
  from Kaito's straight reverse punch, Titan's heavy cross and any standard straight.

#### Switch-Step Snap — `lk` (standing LK)
- **Hit zone:** 54–174 px forward, 192–242 px high (waist/mid). Active 28.6–48.6%. 3 poses.
- **Pose 1 — grounded weight switch:** a fast heel pop shifts weight onto the rear foot; the lead heel
  lifts and the knee rises; hips turn slightly; arms split high/low (rear hand high, lead hand low and
  open). Keep the support foot grounded. This is a quick weight switch, not an airborne jump.
- **Pose 2 — snap:** lead leg whips straight out at waist height, instep or toe pointed, the foot inside
  the 54–174 px forward and 192–242 px high box. Torso stays upright and leans slightly back; support
  leg is planted; arms stay in a high/low showman balance.
- **Pose 3 — cross-back:** kicking leg retracts and crosses in front of the support leg to re-set a
  staggered stance; arms roll back to guard; a small bounce in the knees.
- **Why it is not the baseline:** the grounded weight switch and crossed landing are real footwork. A
  baseline front kick chambers, extends and returns to the same stance. This is lighter, bouncier and
  clearly a setup step.

#### Spotlight Spin Kick — `hk` (standing HK)
- **Hit zone:** 58–194 px forward, 272–342 px high (head). Active 31.7–46.7%. 3 poses.
- **Pose 1 — three-quarter back pivot:** Volt turns three-quarters away from the camera on the support
  foot, showing part of the navy back and cyan spine seam; arms wrap across the body for torque; the
  kicking knee is folded. Keep the mask and grin readable in profile where possible; do not twist the
  neck to look fully over the shoulder.
- **Pose 2 — spotlight heel:** full grounded back-spin heel kick. The kicking leg extends to head height
  with the heel inside the 58–194 px forward and 272–342 px high box; torso leans away; arms fling wide
  (one high, one low) for balance; mask and grin show in profile. Wide, open silhouette. Do not let the
  boot overshoot the 194 px reach.
- **Pose 3 — ta-da land:** Volt lands facing forward in a wide showman stance; one arm sweeps out and up
  in an open-hand "ta-da" present while the other returns to guard; grin and a small shoulder settle.
- **Why it is not the baseline:** a standard high kick is a front roundhouse with a chamber and return.
  This is a grounded back-spin heel with a flamboyant landing. Reina spins in the air with long dance
  lines; Volt stays planted on one foot and uses a sharp heel strike.
- **Build note:** pose 1 must already show part of the back and the folded knee so three poses can sell
  the spin. Do not draw a blur or spin trail; the silhouette does the work. This and Breakdance Sweep
  are Volt's two dance signatures.

### 5.2 Crouch normals

#### Low Buzzer — `clp` (crouch LP)
- **Hit zone:** 48–150 px forward, 210–256 px high. Active 24.0–48.0%. 3 poses.
- **Pose 1 — sprinter duck:** low crouch with hips down, lead shoulder dipped, lead fist half-cocked,
  rear arm swept straight back like a speed skater; head low, eyes up, grin. Lead shoulder already
  starts moving forward.
- **Pose 2 — low buzz:** short lead-hand snap at 210–256 px high, with the fist inside the 48–150 px
  forward box. Torso stays low; rear arm sweeps further back as a counterweight; front heel lifts.
- **Pose 3 — shrug-up:** hand recoils, rear hand swings forward to guard, one quick shoulder shrug,
  body bounces up slightly but stays in the crouch shape.
- **Why it is not the baseline:** the ducked torso and long rear arm give a sprinter silhouette instead
  of a compact crouch guard with a straight arm punch.

#### Thunder-Screw Uppercut — `chp` (crouch HP, grounded)
- **Hit zone:** 42–144 px forward, 290–480 px high (tall anti-air). Active 25.9–44.4%. 3 poses.
- **Pose 1 — deep grounded coil:** deep crouch loaded on both feet, rear hand coiled near the rear shin
  or floor, chest twisted closed, lead arm across the body, head looking up. Pose 1 runs to 33%, so draw
  it as an uncoiling spring from the floor, not a neutral crouch.
- **Pose 2 — thunder screw:** explosive rise to full standing height. The rear fist corkscrews straight
  overhead and slightly forward, inside the 42–144 px forward and 290–480 px high box. The chest rotates
  open, the lead arm flings wide, one heel lifts as he rises tall on the planted foot, and the head
  tilts back with a shout or grin. He stays grounded; this is not an airborne move.
- **Pose 3 — grounded snap-back:** the rear arm snaps back down to high guard, the lead hand returns,
  and both feet settle into a wide stance with one quick shoulder pop. No finger-gun and no airborne
  finish.
- **Why it is not the baseline:** a standard uppercut is a straight arm lift. Volt adds a full-body
  grounded corkscrew, a flung lead arm and a shoulder-pop settle. This is the grounded, compact
  uppercut. The matador dip, lead-arm cape sweep, scissoring legs and airborne finish belong to `dp`
  (THUNDER UPPERCUT), not here.

#### Toe-Tap Flick — `clk` (crouch LK)
- **Hit zone:** 46–162 px forward, 118–174 px high (low). Active 27.3–48.5%. 3 poses.
- **Pose 1 — crouch load:** crouched on the rear foot, lead knee slightly raised, lead foot relaxed with
  the instep pointed down; arms split high/low; hips angled.
- **Pose 2 — toe-tap:** the lead foot flicks out low from the knee like a soccer toe-poke, the foot
  inside the 46–162 px forward and 118–174 px high box. Hips open, torso leans back slightly, support
  foot pivots, arms spread for balance.
- **Pose 3 — bounce back:** the foot snaps under the hips, rear heel bounces, arms roll back into a
  crouch guard.
- **Why it is not the baseline:** the soccer-style flick and spread arms are lighter and looser than a
  standard crouch shin kick. It is not a roundhouse chamber.

#### Breakdance Sweep — `chk` (crouch HK, sweep)
- **Hit zone:** 42–208 px forward, 98–148 px high (long low sweep). Active 29.5–44.3%. 3 poses.
- **Pose 1 — hand plant:** Volt drops low and plants one hand on the floor beside or behind his hip; the
  other arm reaches out for balance; lead knee bends; hips start to turn; head stays up with a grin.
- **Pose 2 — windmill:** the planted hand supports the body while the sweeping leg extends long and low
  across the front hitbox, the foot inside the 42–208 px forward and 98–148 px high box. The other leg
  tucks under the hips. The free arm flings wide and up like a breakdancer. Use a three-quarter view so
  the low arc reads.
- **Pose 3 — cross-leg pop:** the sweeping leg passes through and crosses under the body; Volt pushes
  off the planted hand and rises into a crouched guard with a shoulder pop.
- **Why it is not the baseline:** a standard sweep is a low crouch with one leg out. The planted hand,
  windmill arc and crossed-leg rise give Volt the only breakdance touch on the roster. This and
  Spotlight Spin Kick are Volt's two dance signatures.
- **Safety and cool check:** one hand only, no head on the floor, no freeze or dance pose held too long,
  no wide arm flail. It must read as athletic footwork, not a gag.

### 5.3 Air normals

Air moves have longer active windows (24–72%), so the hit pose must stay readable through pose 2. Pose 1
must already be moving into the strike for `alp` and `alk`, because their active windows start inside
pose 1 (24.1% and 25.7%). There is no floor in the cell for air poses, and all keep the same body size.
Striking limbs must sit inside the hitbox.

#### Air Flick — `alp` (air LP)
- **Hit zone:** 46–154 px forward, 190–290 px high. Active 24.1–65.5%. 3 poses.
- **Pose 1 — tuck and coil:** airborne with the rear knee tucked high, lead knee lower; torso turned
  sideways toward the camera; lead hand drawn near the shoulder with an open palm; rear hand thrown
  back; grin. The palm starts moving forward.
- **Pose 2 — air flick:** open palm-heel snaps straight forward at mid height, the palm inside the
  46–154 px forward and 190–290 px high box. Torso leans into it, lead leg trails, rear leg stays bent,
  rear hand fans back. Hold the palm out through the end of pose 2.
- **Pose 3 — airy reset:** the palm turns over and retracts, torso squares up, knees tuck slightly, hands
  return to the high/low guard.
- **Why it is not the baseline:** an open palm-heel flick with a sideways torso reads differently from a
  closed-fist air jab.

#### Corkscrew Diver — `ahp` (air HP)
- **Hit zone:** 42–166 px forward, 196–308 px high. Active 29.7–67.6%. 3 poses.
- **Pose 1 — compact corkscrew coil:** airborne and twisted sideways; rear arm drawn back high near the
  shoulder; lead hand forward for aim; knees bent close with the legs scissoring tight; head turned
  toward the foe.
- **Pose 2 — dive punch:** rear fist corkscrews forward at head height, the fist inside the 42–166 px
  forward and 196–308 px high box. Chest and shoulders rotate over the punch; the lead arm folds back
  near the ribs for aim instead of flying wide; the legs scissor tightly (one bent in front, one back)
  so the shape stays inside the 480 × 400 cell. Hold this shape to the end of pose 2.
- **Pose 3 — compact open guard:** fist retracts, body untwists, elbows stay close, knees tuck back
  under. The active window ends 0.9 points into this pose (about 0.003 s), so no extended hold is
  needed.
- **Why it is not the baseline:** a standard air heavy punch is a straight forward lunge. The twisted
  torso, tight scissoring legs and folded lead arm make a diagonal diving silhouette without crowding
  the cell.

#### Scissor Snap — `alk` (air LK)
- **Hit zone:** 48–168 px forward, 158–248 px high. Active 25.7–71.4%. 3 poses.
- **Pose 1 — scissor coil:** airborne and already snapping forward; lead knee rising, torso leaning back
  slightly, rear knee tucking under/behind, lead arm forward for aim, rear hand near guard. Keep the
  arms compact; do not spread them yet.
- **Pose 2 — scissor snap:** lead leg snaps straight forward at waist height, the foot inside the
  48–168 px forward and 158–248 px high box. The rear leg tucks bent behind or under the hips. Arms stay
  compact: one arm forward for aim, one near guard. This is a sharp, tight scissor kick, not a wide
  full-X pose. Hold it to the end of pose 2.
- **Pose 3 — half-retracted follow-through:** the kicking leg folds back, the rear leg comes under the
  hips, and the arms fold into a tight air guard. The leg is still readable but folding back. The active
  window ends at 71.4%, about 0.016 s into this pose; do not claim it stays fully extended through pose 3.
- **Why it is not the baseline:** the compact diagonal snap is sharp and graphic, not a long flowing
  dance line. Reina's air kicks use long airborne spins and open limbs; Volt's Scissor Snap is a tight,
  sharp kick with compact arms. Volt's two dance signatures stay the grounded Spotlight Spin Kick and
  Breakdance Sweep.

#### Flying Axe Chop — `ahk` (air HK)
- **As built (Batch 3 G2):** all four air normals use the shared center anchor. Pose 2 of `ahk` is the
  clean high side kick (`ahk/raw_p2.jpg`: boot inside the 44–186 px / 178–284 px box, strike point
  (295,140)); the downward chop `p2e` is superseded. Pose 2 of `alk` is the clean side snap kick with
  the kicking leg swung down 22.5° about the hip so the boot sits in its box. See
  [`attack_strips/README.md`](attack_strips/README.md).
- **Hit zone:** 44–186 px forward, 178–284 px high. Active 32.6–72.1%. 3 poses.
- **Pose 1 — knee-to-sky:** airborne with the lead knee raised high toward the chest or sky, heel cocked
  over the target; torso upright; rear arm aims forward, lead arm back.
- **Pose 2 — axe chop:** the heel drives down in front at head height, the heel inside the 44–186 px
  forward and 178–284 px high box. The leg straightens down and forward, the torso folds at the waist,
  the head looks down at the target, both arms spread back for balance, and the rear leg bends under the
  body. Hold the chop to the end of pose 2.
- **Pose 3 — half-retracted follow-through:** the heel is still coming down and folding back, the torso
  begins to unfold, the arms draw into a tight air guard, and the knees bend. The active window ends at
  72.1%, about 0.022 s into this pose; the leg must read as a follow-through, not stay fully extended
  and not be fully tucked yet.
- **Why it is not the baseline:** a normal air heavy kick is a horizontal roundhouse. The vertical
  knee-up to heel-down axe arc is a different shape and a different rhythm. It is not one of Reina's
  flowing spins.

---

## 6. Special and super attacks

> **As built (Batch 4 G1 v1.4 and G2, pass 10/10):** `fireball` pose 2 is a forward palm-thrust release rather than a full sidearm whip, and its arm-loop pocket between the chest and rear forearm is filled as the navy suit side panel; `fireball` pose 3 keeps both salute fingers whole: the fingertip pair moves 40 px back along the fingers, the old fringe is cleared, the cowl and mask outline are restored behind it, and the 6,110 px arm-to-head gap is a clean open green gap that stays open through `split_volt` (two whole fingers clear of the mask); `dp` pose 2 is a rising pose with one fist overhead, the other arm high and forward, knee up, with the raised-knee gap mouth widened 4 source px per side for the G2 split; `dp` pose 3 is a clean two-arm redraw (one fist raised near the face, other arm extended down and back, knee up, other leg trailing) after the first draw showed a third arm and a black pocket, and its thigh-gap neck between the standing thigh and the boot toe is widened 7 source px per side over 24 source rows so the thigh gap stays open through `split_volt` (`dp` pose 2 keeps a 121 raw-strip px under-jaw wedge as neck shadow, not a limb gap); `super` pose 1 raises both hands high on both sides of the shoulders rather than to one side. G2 passes 10/10 with feet anchor x=170, live `dp` box x170..302 y30..280 (active 9.2–48.5% = poses 1+2: pose 1 lead hand strike (291,56) 1152/1152 px in box; pose 2 forward lead fist strike (273,104) 592/592 px in box; raised overhead rear fist sits 31 px left of box x170, fit note), live spawn heights 198 px (`fireball`) and 182 px (`super`) with spawn lines on pose 2 (70 px vertical limit is a fit tolerance, 20% of the 350 px figure height), skin 10/10 and open gaps 10/10 (28/28 windows). See [`attack_strips/README.md`](attack_strips/README.md) and [`attack_strips/batch4_g2_review_board.png`](attack_strips/batch4_g2_review_board.png).

### ARC BOLT — `fireball`
- **Type and timing:** projectile special; no melee hitbox. Light clip 0.396 s, heavy clip 0.434 s.
  Spawn at 38.1% (light) / 43.5% (heavy), during pose 2 (33.3–66.7%). Projectile height is 198 px.
  3 poses. No projectile is drawn in the art.
- **Pose 1 — fast-draw coil:** side-on pitcher windup. Rear hand draws back beside the ear or rear hip;
  lead arm points straight at the foe to aim; front foot steps in; knees bend; chest opens; grin.
- **Pose 2 — sidearm whip (spawn pose):** rear hand whips past the shoulder in a hard overhand or
  three-quarter sidearm throw. Hips rotate over the front foot, lead arm sweeps back, rear heel kicks
  up. The throwing hand ends at shoulder or upper-chest height in front, near the 198 px spawn height.
- **Pose 3 — showman follow-through:** throwing hand comes to the brow in a quick salute, or snaps into a
  finger-gun at the foe; other hand settles on the hip; weight comes back onto both feet. This is one of
  only two flourish recoveries in the plan.
- **Why it is not the baseline:** the shared fireball is a two-hand hip charge into a double-palm push.
  Volt's is a one-arm fast-draw pitch. The pointing lead hand in pose 1 and the salute in pose 3 make it
  read as Volt even in silhouette.
- **Fit check:** pose 2 must be fully thrown from 38% to 67%, so both light and heavy spawns fall inside
  the same pose.

### THUNDER UPPERCUT — `dp` (Matador Corkscrew, airborne)
- **Type and timing:** rising melee special. The scaled data fields are 0.066 s startup, 0.283 s active
  and 0.189 s recovery (sum 0.538 s), but `_start_dp()` forces the state and clip to 0.72 s. The hitbox
  is active from 0.066 s to 0.349 s: 9.2–48.5% of the 0.72 s state, 0.283 s total. About 0.174 s of
  that falls in pose 1 (9.2–33.3%) and about 0.109 s in pose 2 (33.3–48.5%). The effective tail after
  48.5% is about 0.371 s. Hitbox: 0–132 px forward, 106–356 px high. 3 poses. No lightning is drawn.
- **Pose 1 — matador dip / active launch coil:** deep low dip with the front knee bent, rear hand
  trailing near the floor, lead arm high and forward like a matador's cape hand, chest twisted, head
  up. Draw it as the first beat of the spring: the hitbox is already live at 9.2% and stays live through
  this pose. It is an active launch coil, not a neutral pause.
- **Pose 2 — thunder screw:** rear fist corkscrews straight overhead and forward, the fist inside the
  0–132 px forward and 106–356 px high box. Chest opens, lead arm flings wide, legs scissor or tuck as
  Volt rises, head tilts back. Pose 2 runs 33.3–66.7%, covering the rest of the active window (to 48.5%).
- **Pose 3 — airborne follow-through:** at the airborne apex, the rear arm stays high for a beat, then
  sweeps down into a tight air guard as the knees tuck for landing; the lead hand balances. No
  finger-gun.
- **Why it is not the baseline:** the shared DP is a low crouch into a straight uppercut. Volt adds a
  matador dip, a lead-arm cape sweep, a corkscrew, scissoring legs and an airborne finish. This is the
  airborne special; `chp` is the grounded, compact uppercut.

### THUNDER CHAIN — `super`
- **Type and timing:** projectile super with no melee hitbox. Total clip 0.684 s; 6-hit storm spawns at
  38.6%, during pose 2 of 4 (pose 2 = 25–50%). Projectile height is 182 px. 4 poses. No storm is drawn.
- **Pose 1 — whip-crack windup:** wide low stance; both hands drawn high to one side above or behind the
  shoulder, as if cracking a whip or raising a conductor's baton; chest open; grin; weight coiled.
- **Pose 2 — storm push (blast / spawn pose):** both palms thrust forward at chest height, one foot
  stomps in, torso leans in, elbows nearly locked. This is the full blast pose; it must be readable
  before the 38.6% spawn and hold through 50%.
- **Pose 3 — conduct the storm:** arms sweep apart wide, one high and one low, palms open, chest open,
  hips turn, legs braced, as if directing the storm with a conductor's hands.
- **Pose 4 — conductor's wind-down:** arms sweep down and out into a confident open-palm shrug/bow,
  weight settles, grin; then reset to the idle guard. No finger-gun.
- **Why it is not the baseline:** the shared super is a deep two-hand charge into a double-palm blast.
  Volt's uses a whip-crack high windup, blast on pose 2, a conductor sweep and an open-palm wind-down.
  It is also staged differently from Titan's super, whose blast lands on its last pose. Gameplay timing
  does not change.

---

## 7. Roster motion lanes

This plan only changes Volt later. The other lanes below are future guidelines so each character can
keep a different voice when the others are revisited.

| Fighter | Motion lane | Shape language | What to avoid |
| --- | --- | --- | --- |
| Kaito | Disciplined karate champion | Straight lines, upright balance, tucked elbows, chambered kicks, calm recoveries | Spins, hand plants, showman hands, big open arms |
| Titan | Heavy island power wrestler | Planted feet, huge windups, shoulder and hip mass, hammer blows, slow heavy recoveries | Hops, light flicks, quick foot switches |
| Reina | Flowing aerial acrobat | Light hops, long airborne spins, ribbon-like limbs, pointed toes, dance lines | Grounded hand plants, heavy planted back-spins |
| Volt | Spring-loaded showman kickboxer | Grounded weight switches, off-axis shoulders, grounded back-spins, hand-plant sweep, compact scissor shapes, rare showman finishes | Long flowing dance poses, wide airborne X shapes, slow heavy windups, repeated finger-guns, slapstick or clowning |

Volt uses only two dance signatures: **Spotlight Spin Kick** (grounded back-spin heel with an open-hand
"ta-da" landing) and **Breakdance Sweep** (one-hand floor plant into a low windmill sweep). His other
air moves stay compact and kickboxing-tight.

### How Volt's jab, straight, high kick and sweep differ at a glance

| Move | Shared baseline look | Volt LIVE WIRE look |
| --- | --- | --- |
| Jab | Guard, straight lead punch, return | **Buzzer Jab:** loose high shoulder flick, rear hand open and low, shoulder-roll recovery |
| Straight | Rear hand from guard, straight punch, return | **Live-Wire Cross:** lead arm sweeps back like a curtain, rear hand starts low, corkscrew cross, heel lift, snap-back guard with lead hand open and chin lift |
| High kick | Front chamber, roundhouse, return | **Spotlight Spin Kick:** grounded back-spin heel, arms flung wide, open-hand ta-da landing |
| Sweep | Low crouch, one leg sweeps out, rise | **Breakdance Sweep:** one hand planted on the floor, low windmill leg arc, cross-leg pop |
| Fireball | Two-hand hip charge, double-palm push | **Fast-Draw Bolt Pitch:** pointing lead hand, one-arm sidearm throw, quick salute finish |
| Super | Deep charge, final double-palm blast | **Storm Conductor:** whip-crack windup, blast on pose 2, arms spread like a conductor, open-palm wind-down |

### Future jab test for all four lanes

If the same `jab` clip is redrawn for the whole roster later, the lanes should produce four different
silhouettes without changing the hitbox:

- Kaito: tight vertical-fist karate jab, elbow tucked, calm reset.
- Titan: heavy piston or short hammer jab, shoulder and torso drive, planted feet.
- Reina: light backfist or floating flick, weight up on the toes, a little rebound.
- Volt: Buzzer Jab, shoulder flick, open counter-hand, shoulder-roll recover.

That is the practical test for "same moveset, different motion." No other fighter's art is changed by
this plan.

---

## 8. Production order and review gates

No frames are drawn until the user approves this plan and the production model sheet.

1. **Plan approval.**
2. **Model sheet approval.** Turnaround, close-ups, swatches and the three test poses: guard,
   Spotlight Spin Kick (`hk`) and THUNDER UPPERCUT (`dp`, Matador Corkscrew). The test pose art is ready
   for review; no sprite frames have been drawn.
3. **Green-screen base figure.** One right-facing guard pose on a flat green background, used as the
   reference for every strip.
4. **Strips in small batches**, in this order:
   - Batch 0 — movement and reactions (24 frames) so the base body, scale and line weight are stable.
   - Batch 1 — signature set: Buzzer Jab, Live-Wire Cross, Spotlight Spin Kick, Breakdance Sweep.
   - Batch 2 — remaining grounded normals: Switch-Step Snap, Low Buzzer, Thunder-Screw Uppercut,
     Toe-Tap Flick. (G2 check passes 12/12; in the config; G3 builder check passes.)
   - Batch 3 — air normals: Air Flick, Corkscrew Diver, Scissor Snap, Flying Axe Chop.
     (G2 check passes 12/12; in the config; G3 builder check passes.)
   - Batch 4 — specials and super: Fast-Draw Bolt Pitch, Matador Corkscrew, Storm Conductor.
     (G1 v1.4 passes 10/10; G2 passes 10/10 with live `dp` hitbox 2/2 on active poses 1+2,
     live spawn heights 2/2 and open gaps 28/28; in the config; full 31-clip G3 builder check passes.)
5. **Review gates for each batch:**
   - **G1 — Raw strip check:** flat green screen, clean gaps, no touching figures, right-facing, all
     details matching the model sheet, no FX, no crops.
   - **G2 — Crop and pose check:** each pose inside 480 × 400, feet on the same ground line, the
     striking limb or hit point inside the hitbox overlay, no cut hands or feet.
   - **G3 — Builder check:** all 31 clip names, no `PROBLEM`, zero enclosed holes ≥ 30 px, body heights
     steady, expected atlas size.
   - **G4 — In-game proof (PASS):** gameplay-scale screenshots for every normal, special and super; check the
     active shape and the storm spawn on pose 2; check select preview and mirror tint. `tests/gui_volt_shots.tscn`
     passes 31 clips and 567/567 checks (0 failed); proof sheet in `movement_strip/g4_ingame_proof_sheet.png`.
6. **Sheet assembly and wiring (done, G4):** `tools/sprite_configs/volt.py`
   builds the full 31-clip sheet through `tools/make_sprites.py` (70 frames, 3840×3600; all 15
   attack clips in plan order; full 31-clip G3 builder check PASS). `tools/build_volt_frames.gd`
   compiles `assets/fighters/volt/volt_frames.tres` (31 animations, 70 atlas frames), and
   `SPRITE_SHEETS` in `scripts/fighter_visual.gd` maps `"volt"` to it. The drawn vector rig stays
   as fallback. **G4 in-game proof passes:** `tests/gui_volt_shots.tscn`, 31 clips, 567/567 checks.
7. **Final checks later (partly done):** G4 GUI proof passes (31 clips, 567/567 checks) and the
   proof sheet is in `movement_strip/g4_ingame_proof_sheet.png`; logic/e2e/GUI flow regressions and
   docs are checked separately. Release zip rebuilt after G4 with Volt and `docs/`; fresh extract checked.

---

## 9. Approval decisions (approved)

These decisions were approved with the plan. They remain the reference for the production batches:

1. **Motion lane and move names.** Approve "spring-loaded showman kickboxer" and the names: Buzzer Jab,
   Live-Wire Cross, Switch-Step Snap, Spotlight Spin Kick, Low Buzzer, Thunder-Screw Uppercut,
   Toe-Tap Flick, Breakdance Sweep, Air Flick, Corkscrew Diver, Scissor Snap, Flying Axe Chop,
   Fast-Draw Bolt Pitch, Matador Corkscrew, Storm Conductor.
2. **Frame count.** Approve all 12 normals at 3 poses each: 70 unique frames, 31 clips,
   3840 × 3600 atlas. Pose 3 of `alk` and `ahk` is a half-retracted follow-through. Optional exact
   late coverage adds a 4th pose to both: 72 unique frames, still 9 rows and 3840 × 3600 with no spare
   cells. Fallback: 65-frame Kaito-style layout with 2-pose `clp`, `alp`, `alk` and reused frames for
   `lk` and `ahp`.
3. **Bold choices.** Confirm the grounded back-spin high kick, the one-hand breakdance sweep, the
   compact scissor air kick, the flying axe chop and the one-arm sidearm ARC BOLT are the right level
   of flair. If any feels too close to Reina or too flashy, name it and it can be swapped before drawing.
4. **Grounded `chp` vs airborne `dp`.** Confirm Thunder-Screw Uppercut (`chp`) is grounded and compact
   with a shoulder-pop settle, while THUNDER UPPERCUT (`dp`, Matador Corkscrew) keeps the matador dip,
   lead-arm cape sweep, scissoring legs and airborne follow-through.
5. **Super timing.** Confirm THUNDER CHAIN keeps its current numbers and puts the blast on pose 2 at
   the 38.6% spawn, with pose 4 as the conductor's open-palm wind-down. Do not retune startup or
   recovery.
6. **Flourish rule.** Confirm the quick fast-draw salute/finger-gun stays only on ARC BOLT and the
   open-hand "ta-da" stays only on the Spotlight Spin Kick landing. `straight`, `chp`, `dp` and `super`
   use snap-back guard, grounded shoulder pop, airborne guard and open-palm wind-down instead.
7. **Test poses.** Confirm the three model-sheet test poses: guard, Spotlight Spin Kick (`hk`) and
   THUNDER UPPERCUT (`dp`, Matador Corkscrew). The grounded `chp` Thunder-Screw Uppercut has no separate
   test pose; its pose plan is in section 5.2.
8. **Roster scope.** Confirm this plan changes Volt only. The other fighters stay as they are until a
   separate pass.

---

## 10. Code facts used in this plan

- Volt entry (`scripts/game_data.gd`): `atk_speed 1.06`, `power 0.94`, `reach 1.0`, `height_scale 1.0`,
  `hurt_w 64.0`, `hurt_h 318.0`, `hurt_crouch_h 256.0`.
- Normals are scaled by `Fighter._scaled_attack()`: startup, active and recovery are each divided by
  `atk_speed`. Hitboxes are scaled by `reach` and damage by `power`; neither changes in this plan.
- `GameData.ATTACKS` boxes (forward x, height from feet to top of box):
  - `lp` 50–150, 258–306; `hp` 56–184, 264–322; `lk` 54–174, 192–242; `hk` 58–194, 272–342.
  - `clp` 48–150, 210–256; `chp` 42–144, 290–480; `clk` 46–162, 118–174; `chk` 42–208, 98–148.
  - `alp` 46–154, 190–290; `ahp` 42–166, 196–308; `alk` 48–168, 158–248; `ahk` 44–186, 178–284.
- `SPECIALS["volt"]`: ARC BOLT light startup 0.16, heavy startup 0.20, recovery 0.26, height 198.0.
- `make_dp_attack()`: startup 0.07, active 0.30, recovery 0.20; `_start_dp()` forces total 0.72 s.
  Scaled fields: 0.066 / 0.283 / 0.189 s. Hitbox active from 0.066 s to 0.349 s (9.2–48.5% of the
  0.72 s state); effective tail after 48.5% is 0.371 s. Box 0–132 forward, 106–356 high.
- `SUPERS["volt"]`: no explicit startup or recovery, so defaults are 0.28 and 0.42; 6 hits, height 182.0.
- `_spawn_special_if_needed()` fires when `state_time >= attack.startup`; `_update_super()` runs it every
  super frame, and `_update_dp()` calls it while airborne. DP has no `style`, so it does not spawn a
  projectile; its `dp` hitbox is a rising melee box.
- No gameplay, config, manifest or sprite file was edited to make this plan.
