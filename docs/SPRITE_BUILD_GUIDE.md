# Sprite Build Guide (Kaito reference, Titan and Volt follow-ups)

This guide records how Kaito's sprite sheet was built, how Titan's and Volt's sheets repeated the steps, how
the animations plug into the game, and what to repeat for the next fighter (Reina or a new
character).

- Part 1: fixed technical spec (cell, anchor, atlas, resource)
- Part 2: animation list and the scenarios that trigger each one
- Part 3: raw art rules, prompt recipe and pose briefs
- Part 4: builder pipeline and character config (cutout, gap fill, splitting, scaling, anchoring, packing)
- Part 5: build commands and the checks on the builder output
- Part 6: in-game wiring (how `Fighter` and `FighterVisual` play the clips)
- Part 7: verification (headless tests, windowed GUI tests, proof sheet, zip)
- Part 8: checklist for the next character
- Part 9: problems found on Kaito and the rules they created

Developer tools (`tools/`), local raw strips (`.tools/sprites/raw/`), test scripts and
screenshots (`tests/`) live in the repository only. They are not part of the release zip
(`dist/NeonRivals_Godot48.zip`); `tools/make_zip.py` builds that zip from the shipped game
files plus `docs/` (this guide and the `docs/design/volt/` pack).

---

## Part 1: Fixed technical spec

Every fighter that gets a sprite sheet uses the same layout. Do not change these values
per character; change only the art and the config tables (strips, scale, animations).

| Item | Value | Where |
| --- | --- | --- |
| Cell size | 480 × 400 px, transparent | `CELL_W, CELL_H` in `tools/make_sprites.py` |
| Ground line | y = 386 px inside the cell | `BASELINE` in `tools/make_sprites.py` |
| Feet anchor | x = 170 px inside the cell | `ANCHOR_X` in `tools/make_sprites.py`, `SPRITE_ANCHOR` in `scripts/fighter_visual.gd` |
| Atlas columns | 8 (rows = ceil(frame count / 8)) | `ATLAS_COLS` in `tools/make_sprites.py` |
| Kaito atlas | 3840 × 3600 px, 65 frames, 31 animations | `assets/fighters/kaito/kaito_sheet.png` |
| Titan atlas | 3840 × 3200 px, 64 frames, 31 animations | `assets/fighters/titan/titan_sheet.png` |
| Volt atlas | 3840 × 3600 px, 70 frames, 31 animations | `assets/fighters/volt/volt_sheet.png` |
| Ink fill colour | RGB (14, 12, 15), the same near-black as the outlines | `_INK` in `tools/make_sprites.py` |
| Per-character tables | strips, split rules, scale, frame fixes, anchor fallbacks, animation table | `tools/sprite_configs/<id>.py` (Kaito: `tools/sprite_configs/kaito.py`) |
| Facing | Art faces right; the game flips it with `scale.x = facing` | `Fighter.sync_transform()` |
| Filter | Linear | `_setup_sprite()` in `scripts/fighter_visual.gd` |
| Mirror match | Same art with a cooler tint `Color(0.84, 0.93, 1.12)` | `FighterVisual._setup_sprite()` |

Files for one character (`assets/fighters/<id>/`):

- `<id>_sheet.png` – the packed atlas. Written by the builder.
- `<id>_manifest.json` – cell layout plus the animation table. Written by the builder.
  Fields: `sheet`, `cell` `[480, 400]`, `baseline` 386, `anchor` `[170, 386]`, `fps`
  (default 12), `frames` (`"strip#pose": [col, row]`) and `animations`
  (`name: {frames, fps, loop}`).
- `<id>_frames.tres` – the Godot `SpriteFrames` resource. Not written by the builder;
  `tools/build_<id>_frames.gd` compiles it from the manifest and the atlas (Kaito:
  `tools/build_kaito_frames.gd`, Titan: `tools/build_titan_frames.gd`, Volt: `tools/build_volt_frames.gd`).

The shared builder `tools/make_sprites.py` writes the atlas, the manifest and the review
pages from the config of the character it runs (`tools/sprite_configs/<id>.py`; Kaito:
`tools/sprite_configs/kaito.py`, Titan: `tools/sprite_configs/titan.py`, Volt:
`tools/sprite_configs/volt.py`).

Every frame is one pose, scaled uniformly and placed in its own 480 × 400 cell. Feet sit
on the ground line (x anchored on the feet, not the image centre), so the fighter does not
slide or jump between states.

### Body size guide (measured Kaito cell heights)

These are the heights the builder printed for Kaito's frames (including outline, in cell
pixels). Use them as a guide when you set `scale` in the character config; then check the
sizes printed by the builder and the review pages so the body stays the same size from
frame to frame.

| Group | Height in cell | Notes |
| --- | --- | --- |
| Idle / walk | 348–353 | Idle 348–353, walk 350–351 |
| Standing guard / block | 346–347 | |
| Standing attacks | 340–351 | Jab 346–350, straight 348–351, lk 349–350, hk 340–350, fireball 343–350, super 347–352 |
| Standing hit / win | Hit 336–346, win 360 | |
| Crouch, crouch block, crouch LP | 288–300 | Crouch 300, block_crouch 300, clp 290–298 |
| Crouch hit | 288–300 | |
| Crouch light kick | 289–293 | |
| Crouch heavy punch (rising uppercut) | 295 → 353 → 321 | Coil, strike (reaches standing height), follow-through |
| Crouch heavy kick (sweep) | 212–226 | Body stays very low to the floor; do not size it like a standing pose |
| Jump | 336–338 | |
| Air normals | alp 310–317, ahp 305–307, alk 272–287, ahk 282–287 | Tucked air poses are shorter |
| Rising uppercut (dp) | 229 → 358 → 367 | Low coil, then tall rising strike (tallest frame in the atlas) |
| Get-up | 322–336 | |
| Knockdown | 172–293 tall, up to 330 wide | Lying frames are wide and low |

The widest frame is `hk#1` (309 px in a 480 px cell). The tallest is `dp#2` (367 px in a
400 px cell). Keep every pose inside the cell; the builder prints `PROBLEM` if a pose
crosses a cell edge.

---

## Part 2: Animation list and scenarios

The game plays clips by animation name. The shared state machine requests 28 of the names
below. `intro`, `fall` and `ko` are aliases that no code requests today; they exist so
every fighter sheet has the same 31 names, for future use and for tools. If a clip name is
missing from the sheet, the sprite silently shows `idle` (Part 6), so keep all 31 names in
every manifest.

Clip timing:

- **Own fps, loop** – state has no fixed length (`total = 999`). The clip plays at the
  manifest fps and loops.
- **Own fps, once** – state has no fixed length but the clip runs once and holds the last
  frame (knockdown).
- **Stretched** – the state has a fixed length (attack startup + active + recovery, hit
  stun, get-up 0.36 s, landing). The game stretches the clip to fill that length exactly:
  `speed_scale = clamp((frame_count / fps) / state_total, 0.15, 8.0)`.

| # | Animation | Source frames | fps | Loop | When the game plays it | Clip timing |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | `idle` | `idle#0..3` | 6 | yes | Round reset, intro phase, after any state ends, character-select preview | Own fps, loop |
| 2 | `intro` | `idle#0..3` | 6 | yes | Alias. The state machine keeps fighters on `idle` during the intro phase; the name is ready for a dedicated intro pose | Own fps, loop |
| 3 | `walk_f` | `walk_f#0..2` | 8 | yes | Holding forward on the ground | Own fps, loop |
| 4 | `walk_b` | `walk_f#2,#1,#0` | 8 | yes | Holding back on the ground (walk strip played in reverse) | Own fps, loop |
| 5 | `crouch` | `crouch#0` | 1 | yes | Holding down on the ground | Own fps, loop |
| 6 | `jump` | `jump#0` rise, `jump#1` fall | 7 | yes | Jump state (rise and fall share the state) | Own fps, loop |
| 7 | `fall` | `jump#1` | 7 | yes | Alias for the falling pose; the state machine keeps `jump` until landing | Own fps, loop |
| 8 | `land` | `jump#1`, `crouch#0` | 12 | no | Landing recovery after a jump or air state (`_go("land", "land", 0.12)`; air recovery uses 0.18) | Stretched |
| 9 | `block` | `block#0..1` | 5 | yes | Blocked hit while standing or standing-blocking | Own fps, loop |
| 10 | `block_crouch` | `block_crouch#0` | 1 | yes | Blocked hit while crouched or holding down | Own fps, loop |
| 11 | `hit` | `hit#0..1` | 10 | no | Non-knockdown hit while standing (`hitstun + 0.05` s) | Stretched |
| 12 | `hit_crouch` | `hit_crouch#0..1` | 10 | no | Non-knockdown hit while crouched (`hitstun + 0.05` s) | Stretched |
| 13 | `knockdown` | `knockdown#0..2` | 4.5 | no | Launched or knocked down: fall, hit ground, lie down. Also used for KO, slowed by KO slow motion | Own fps, once |
| 14 | `getup` | `getup#0..1` | 7 | no | Getting up after a knockdown (0.36 s) | Stretched |
| 15 | `ko` | `knockdown#2` | 1 | no | Alias: lying KO frame. KO plays the `knockdown` clip to its last frame; `ko` is not requested by any code today | Own fps, once |
| 16 | `win` | `win#0..1` | 4 | yes | Round or match win pose (`enter_win()`) | Own fps, loop |
| 17 | `jab` | `jab#0..2` | 14 | no | Standing light punch (`lp`) | Stretched |
| 18 | `straight` | `straight2#0..2` | 10 | no | Standing heavy punch (`hp`) | Stretched |
| 19 | `lk` | `lk#0`, `lk#1`, `lk#0` | 9 | no | Standing light kick (`lk`); last frame reuses the stance as recovery | Stretched |
| 20 | `hk` | `hk#0..2` | 7 | no | Standing heavy kick (`hk`) | Stretched |
| 21 | `clp` | `clp#0..1` | 9 | no | Crouch light punch (`clp`) | Stretched |
| 22 | `chp` | `chp#0..2` | 8 | no | Crouch heavy punch (`chp`, anti-air uppercut) | Stretched |
| 23 | `clk` | `clk#0..2` | 9 | no | Crouch light kick (`clk`) | Stretched |
| 24 | `chk` | `chk#0..2` | 8 | no | Crouch heavy kick (`chk`, sweep) | Stretched |
| 25 | `alp` | `alp#0..1` | 12 | no | Air light punch (`alp`) | Stretched |
| 26 | `ahp` | `ahp#0`, `ahp#1`, `ahp#1` | 9 | no | Air heavy punch (`ahp`); last frame reuses the strike | Stretched |
| 27 | `alk` | `alk#0..1` | 10 | no | Air light kick (`alk`) | Stretched |
| 28 | `ahk` | `ahk#0..2` | 9 | no | Air heavy kick (`ahk`) | Stretched |
| 29 | `fireball` | `fireball#0..2` | 8 | no | QCF + attack special (projectile). Played in the `attack` state with animation `fireball` | Stretched |
| 30 | `dp` | `dp#0..2` | 9 | no | DP + attack rising special (state `dp`, 0.72 s, fighter rises) | Stretched |
| 31 | `super` | `super#0..3` | 9 | no | Super button with a full meter: freeze-frame cinematic, then cast | Stretched |

### Event to animation map (from `scripts/fighter.gd`)

| Event | State | Animation |
| --- | --- | --- |
| Round start / idle | `idle` | `idle` |
| Walk forward / back | `walk_f` / `walk_b` | `walk_f` / `walk_b` |
| Crouch | `crouch` | `crouch` |
| Jump | `jump` | `jump` |
| Land | `land` (0.12 or 0.18 s) | `land` |
| Block standing / crouching | `block` / `block_crouch` | `block` / `block_crouch` |
| Hit standing / crouching | `hit` / `hit_crouch` | `hit` / `hit_crouch` |
| Ground attack button (LP, HP, LK, HK) | `attack` | `jab`, `straight`, `lk`, `hk` |
| Crouch attack button | `attack` | `clp`, `chp`, `clk`, `chk` |
| Air attack button | `attack` | `alp`, `ahp`, `alk`, `ahk` |
| QCF + attack (projectile) | `attack` | `fireball` |
| DP + attack (rising) | `dp` | `dp` |
| Super | `super` | `super` |
| Knockdown | `knockdown` | `knockdown` |
| KO | `ko` | `knockdown` (holds the last frame) |
| Get up | `getup` | `getup` |
| Round / match win | `win` | `win` |

The attack data in `scripts/game_data.gd` names the animation for each of the 12 normal
attacks (`"anim": "jab"`, `"anim": "straight"`, and so on). If a new fighter gets a new
attack, add its animation name to the manifest as well.

---

## Part 3: Raw art rules, prompt recipe and pose briefs

### Working recipe

1. **Base figure first.** Generate one full-body standing fighter on a flat green screen
   from the character-select portrait (`assets/portraits/<id>.jpg`), facing right, in the
   game's ink style. Save it as `raw/base.jpg` (Kaito's is 880 × 1184, flat green
   background RGB about 61, 211, 23). Kaito's strips were all made with this green-screen
   base figure as the image reference, which keeps the face, hair, clothes and colours
   steady from strip to strip.
2. **Strips next.** Generate one strip per move, using `base.jpg` as the reference image
   and a prompt like the template below. Save as `.tools/sprites/raw/<strip>.jpg`.

Prompt template (fill the brackets; keep the fixed rules in every prompt):

```
Sprite sheet of [name], the same fighter as the reference image (same face, hair,
costume, colours, thick near-black ink outlines, flat cel shading), shown in [N]
poses from left to right in one horizontal row on a solid flat chroma green screen
(rgb 61, 211, 23): [pose 1], [pose 2], [pose 3, ...]. All figures the same size,
full body in frame, facing right, clear green space between figures, no ground
shadow, no dust, no speed lines, no glow or energy effects, no text, no props,
no green in the costume.
```

Kaito's strips came out at 1248 × 832, 1392 × 752, 1568 × 672 or 1024 × 1024; any clean
flat green image works because the builder reads the background colour from the border.

### Rules that made the strips usable by the builder

1. **Flat green screen.** No gradient, scenery, grid or text. The builder estimates the
   exact background colour from the image border.
2. **One horizontal row of figures.** 2–4 figures per strip, same character, same scale,
   all facing right.
3. **Figures must not touch.** Leave a clear green gap between figures. If two figures
   overlap, the builder needs a special cut (Part 4.2).
4. **Ink outlines.** Thick near-black outlines and flat cel shading matched to the base
   figure. The builder fills gaps inside a pose with ink RGB (14, 12, 15), the same
   colour as the outlines.
5. **No ground shadow, no dust, no speed streaks, no glowing FX, no text, no props.**
   The game draws hit sparks, dust and projectiles in `scripts/fx.gd` and
   `scripts/projectile.gd`. A yellow dust glow in Kaito's knockdown strip had to be
   removed by code; clean strips avoid this.
6. **No green in the costume or effects.** The cutout removes green-screen colour, so a
   green costume or green glow would be erased. Pick another accent colour.
7. **Full body in frame.** Do not crop feet, hands or hair at the image edge, and leave a
   margin around the figure; the gap splitter needs empty columns on both sides.
8. **Readable poses.** For a 3-frame attack: stance or wind-up, full extension (the hit
   frame, matching the move's reach), recovery back toward stance. For a 1-frame loop
   (crouch, crouch block): draw the held pose. For a loop (idle, win): 2–4 close poses
   with small motion.

### Pose briefs (what each clip should show)

For Reina, `FighterVisual._get_pose()` in `scripts/fighter_visual.gd`
keys the body for every animation name with the vector rig; use its poses as the
reference for body position and timing. The briefs below were used for Kaito, Titan
and Volt (Titan's strips are in `.tools/sprites/raw_titan/` and Volt's in
`.tools/sprites/raw_volt/`):

| Animation | Poses | Brief |
| --- | --- | --- |
| `idle` | 4 | Relaxed fighting stance, fists up; small breathing shift between frames |
| `intro` | – | Reuses `idle` frames; add a dedicated entrance strip only if wanted |
| `walk_f` | 3 | Walking toward the opponent, lead foot stepping, guard held; `walk_b` plays it in reverse |
| `crouch` | 1 | Lowered guard: deep knee bend, fists up, body low |
| `jump` | 2 | Rising with knees tucked; legs starting to extend for the fall |
| `land` | – | Reuses the falling frame, then the crouch frame |
| `block` | 2 | Standing guard: forearms up in front of face and chest, braced |
| `block_crouch` | 1 | Crouched guard with forearms up |
| `hit` | 2 | Standing recoil: head snapped back, torso leaning away, arms loose; then settle |
| `hit_crouch` | 2 | Crouched recoil: torso pushed back, head snapped |
| `knockdown` | 3 | Launched in the air tilted back; hitting the ground; lying flat. No dust |
| `getup` | 2 | Pushing up from the floor; rising back toward the stance |
| `win` | 2 | Victory pose with a small loop motion (raised fist, grin) |
| `jab` (standing LP) | 3 | Guard; quick lead-hand straight punch (short reach); recovery |
| `straight` (standing HP) | 3 | Rear hand pulled back in wind-up; long lunging rear-hand punch; recovery |
| `lk` (standing LK) | 3 | Stance; front snap kick at mid height; stance again (frame 3 reuses frame 1) |
| `hk` (standing HK) | 3 | Stance; high roundhouse kick at head height; recovery stance |
| `clp` (crouch LP) | 2 | Crouched guard; short low punch from the crouch |
| `chp` (crouch HP) | 3 | Crouched coil; rising uppercut that lifts the body tall; follow-through |
| `clk` (crouch LK) | 3 | Crouch guard; low shin kick along the floor; recovery |
| `chk` (crouch HK, sweep) | 3 | Crouch coil; one leg stretched along the ground, body very low; recovery |
| `alp` (air LP) | 2 | Airborne guard with legs bent; short air punch |
| `ahp` (air HP) | 3 | Airborne guard; long air punch with torso leaning in; hold or recovery |
| `alk` (air LK) | 2 | Tucked air guard; air kick with the lead leg. Keep body size steady (Kaito's tucked frame needed a 1.22 scale fix) |
| `ahk` (air HK) | 3 | Tucked guard; high air kick; recovery |
| `fireball` | 3 | Charge with both hands drawn back at the hip; palm thrust with hands extended; follow-through. No fire drawn in the art |
| `dp` (rising uppercut) | 3 | Low coil; rising uppercut with the fist straight overhead, body stretched tall; rising follow-through. No energy drawn |
| `super` | 4 | Ready stance; deep charge (very low wide stance, both fists pulled back at the waist); second coil; big two-handed forward palm blast. No beam drawn |

Every move gets its own strip. The first Kaito sheet reused frames for `straight` and
`hit_crouch`; both looked wrong in gameplay, so dedicated strips were drawn.

### Kaito's raw strips and how the builder reads them

| Raw strip | Size | Poses used | Split method | Feeds |
| --- | --- | --- | --- | --- |
| `idle.jpg` | 1392×752 | 4 | connected figures | `idle`, `intro` |
| `walk_f.jpg` | 1568×672 | 3 | connected figures | `walk_f`, `walk_b` |
| `crouch2.jpg` | 1024×1024 | 1 | connected figures | `crouch`, `land` (frame 2) |
| `jump.jpg` | 1248×832 | 2 | connected figures | `jump`, `fall`, `land` (frame 1) |
| `block.jpg` | 1248×832 | 2 | connected figures | `block` |
| `block_crouch2.jpg` | 1024×1024 | 1 | connected figures | `block_crouch` |
| `hit.jpg` | 1248×832 | 2 | connected figures | `hit` |
| `hit_crouch.jpg` | 1248×832 | 2 | empty column gaps | `hit_crouch` |
| `knockdown.jpg` | 1392×752 | 3 | empty column gaps, dust removed | `knockdown`, `ko` |
| `getup.jpg` | 1248×832 | 2 | connected figures | `getup` |
| `win.jpg` | 1248×832 | 2 | connected figures | `win` |
| `jab.jpg` | 1392×752 | 3 | empty column gaps | `jab` |
| `straight2.jpg` | 1392×752 | 3 | connected figures (boxes overlap, pixels do not touch) | `straight` |
| `lk.jpg` | 1392×752 | 2 | stance + special kick cut (`lk_kick_pose`) | `lk` (3rd frame reuses stance) |
| `hk.jpg` | 1392×752 | 3 | connected figures | `hk` |
| `clp.jpg` | 1248×832 | 2 | connected figures | `clp` |
| `chp.jpg` | 1392×752 | 3 | connected figures | `chp` |
| `clk.jpg` | 1392×752 | 3 | empty column gaps | `clk` |
| `chk.jpg` | 1392×752 | 3 | empty column gaps | `chk` |
| `alp.jpg` | 1248×832 | 2 | empty column gaps | `alp` |
| `ahp.jpg` | 1392×752 | 2 of 3 | empty column gaps | `ahp` (3rd frame reuses pose 1) |
| `alk.jpg` | 1248×832 | 2 | empty column gaps | `alk` |
| `ahk.jpg` | 1392×752 | 3 | empty column gaps | `ahk` |
| `fireball.jpg` | 1392×752 | 3 | connected figures | `fireball` |
| `dp.jpg` | 1392×752 | 3 | empty column gaps | `dp` |
| `super.jpg` | 1392×752 | 4 (last two touch) | connected figures, then `hard_split` on the merged pair | `super` |

Unused older drafts still in the raw folder: `crouch.jpg`, `block_crouch.jpg`,
`walk_f2.jpg` (ignored by the builder), and `base.jpg` (the green-screen base figure).

---

## Part 4: Builder pipeline (`tools/make_sprites.py` + character config)

Two files:

- `tools/make_sprites.py` – one shared builder for every character. It holds the fixed
  spec (`CELL_W`, `CELL_H`, `BASELINE`, `ANCHOR_X`, `ATLAS_COLS`, `_INK`) and the image
  pipeline (cutout, gap fill, splitters, scaling, anchoring, atlas, manifest, review
  pages, quality guard). Do not copy it for a new character.
- `tools/sprite_configs/<id>.py` – the per-character config. Kaito's is
  `tools/sprite_configs/kaito.py`. It holds the raw and review folders, the strip table
  (split rule per strip), the scale table, frame scale fixes, anchor fallbacks and the
  animation table; the output folder and file names default from `id`. A config can also
  define a custom split function, such as Kaito's `split_lk`.

Run it with the config path:

```bash
python3 tools/make_sprites.py tools/sprite_configs/kaito.py
```

It takes about 15–30 seconds with SciPy installed (about 3 minutes with the built-in
Python fallback). Steps in order:

### 4.0 Character config (`tools/sprite_configs/kaito.py`)

`CONFIG` is one dictionary. Keys:

| Key | Required | Meaning |
| --- | --- | --- |
| `id` | yes | Character id. Sets the defaults for the path and file keys. |
| `strips` | yes | Map strip name → split rule. `{'split': 'components'}` (default split), `{'split': 'gaps', 'count': N}` or `{'split': callable}`. Extra keys: `raw` (raw JPG name without `.jpg`; default the strip name; Kaito: `crouch` → `crouch2`, `block_crouch` → `block_crouch2`), `dust` (`True` removes drawn yellow dust; Kaito: `knockdown` only), `hard_split` (`{component index: (lo, hi)}`; Kaito: `super` index 2 in 0.35–0.60). |
| `scale` | yes | Pixels per raw pixel for each strip (`SCALE` in Kaito's config). |
| `anims` | yes | Animation table: `(name, [(strip, pose), ...], fps, loop)` (`ANIMS`). |
| `frame_scale_mul` | no | `{(strip, pose): factor}` for off-model frames (`FRAME_SCALE_MUL`; default `{}`). |
| `fallback_anchor` | no | Strip → `'center'` instead of feet (`FALLBACK_ANCHOR`; default `{}`). |
| `raw_dir` | no | Input strip folder [`.tools/sprites/raw_<id>`]. Kaito sets `.tools/sprites/raw`. |
| `out_dir` | no | Output folder [`assets/fighters/<id>`]. |
| `sheet`, `manifest` | no | Output file names [`<id>_sheet.png`, `<id>_manifest.json`]. |
| `review_dir`, `review_name` | no | Review page folder and name pattern [`.tools/sprites/<id>`, `review_page_%d.png`]. Kaito sets `review_dir` to `.tools/sprites`, where its six review pages already live. |

A custom split function has the signature `split(raw, tools)`. `raw` is the cut-out
strip (RGBA image); `tools` is the builder module (`tools/make_sprites.py`) with the
shared helpers `components`, `bbox_crop`, `split_components`, `split_gaps`, `hard_split`
and `keep_largest_component`. It returns a list of pose images; the builder still runs
`keep_largest_component` on each pose.

Before building, `SpriteBuilder.validate()` checks the animation table against the strip
and scale tables: each frame must name a strip that is in `strips` and `scale`, and its
pose index must exist after that strip is split. An error names the animation, strip and
pose (or the number of poses the strip really has).

### 4.1 Cutout (`chroma_cutout(im, strip_dust=False)`)

1. `bg_color()` = median colour of the 4-pixel image border: the screen colour.
2. Screen candidate = pixel close to the screen colour (distance < 120) or clearly green
   (`g - max(r, b) > max(35, 0.45 × screen dominance)` and `g > 90`).
3. `keyed` = candidate pixels connected to the image border (4-way) plus any strongly
   green pixel anywhere (`g - max(r, b) > 40` and `g > 95`).
4. `outer` = the part of `keyed` connected to the border: the real background around the
   figures, which becomes transparent.
5. `enclosed = keyed & ~outer`: green screen seen **through a gap inside the figure**
   (between arm and torso, inside a leg loop, between head and shoulder). **These pixels
   are painted with ink `_INK` (14, 12, 15), never left transparent.** The dark ring
   around the gap (3×3 dilation, pixels with max channel < 150) is blended 55% toward ink
   so the fill has no green edge.
6. Alpha: `outer` becomes transparent. In a 7-pixel band next to the outer background,
   soft green fringe gets partial alpha (`1 - (dominance - 10) / 90`) and green spill is
   clamped to `max(r, b) + 18`.
7. Leftover strongly green opaque pixels (`g > 60`, `g - max(r, b) > 22`) become ink.
   Valid only when the costume has no green, so these are screen bits in small crevices
   such as a curled fist or a hair tip.
8. `strip_dust=True` (the config sets `'dust': True` on that strip; Kaito: `knockdown`
   only): yellow glow (`r - g < 62`, `g - b > 45`, `r > 110`, `g > 110`, `b < 200`)
   reachable from the outer background through yellow pixels is erased. The body is
   protected by its ink outline, so skin, gi and wraps stay. Use it only on a strip with
   drawn dust, and never if a yellow costume part touches the background.
9. `remove_specks(min_area=200)` drops stray alpha islands smaller than 200 px.

Connected components use `components(mask, diagonal)` (SciPy `ndimage.label` if present,
otherwise a pure-Python breadth-first search). `border_connected(mask)` returns the
components that touch the image edge. The same helpers drive the split and keep passes.

### 4.2 Splitting a strip into poses (`SpriteBuilder.poses_for(key)`)

`load_rgba(name, dust)` returns the cut-out strip from the config's `raw_dir`. The strip's
entry in `strips` picks one splitter:

- **`split_components`** (`'split': 'components'`) – keep the pixel-connected figures
  (diagonal connectivity, area ≥ 900 px), left to right. Use when figures are separate
  but their bounding boxes overlap (a punch reaching over the next figure), e.g.
  `straight2`, `hk`, `fireball`, `super`, `idle`, `walk_f`, `jump`, `block`, `hit`,
  `crouch`, `chp`, `win`.
- **`split_gaps`** (`'split': 'gaps', 'count': N`) – cut at the `N - 1` widest empty
  column gaps, then crop to content. Use when figures stand side by side with clear
  space, e.g. `knockdown`, `jab`, `clk`, `chk`, the air normals, `dp`, `hit_crouch`.
- **`hard_split(rgba, lo, hi)`** (`'hard_split': {index: (lo, hi)}` on a `components`
  strip) – cut one merged blob at its emptiest column in a fractional band, replacing
  that component with two poses. Indices refer to the original component list and a
  strip may list several entries. Used for the touching pair in `super` (component 2,
  0.35–0.60).
- **Custom split function** (`'split': callable`) – gets `(raw, tools)`. Kaito's
  `split_lk` returns the stance plus `lk_kick_pose(raw, tools)`: the kicking leg of pose
  2 crosses pose 3's raised leg, so it floods and erases the neighbouring leg inside its
  ink outline, trims the pant nub, and keeps the largest connected piece. Both functions
  live in `tools/sprite_configs/kaito.py`.
- **`keep_largest_component`** runs on every pose at the end, dropping dust, specks and
  fragments of neighbouring figures left by a cut.

If a split returns `None` or the wrong pose count, the builder raises an error. Add or
edit the strip entry in the character config (or, better, generate the strip so it
splits cleanly).

### 4.3 Scale (`scale`, `frame_scale_mul` in the config)

- `scale[strip]` = target pixel height ÷ raw pose height (for example Kaito idle
  `352 / 614`), or a fixed factor for strips whose raw frames vary (Kaito: `clk` 0.59,
  `chk` 0.55, `alp` 0.49, `ahp` 0.54, `alk` 0.425, `ahk` 0.54).
- `frame_scale_mul[(strip, pose)]` multiplies one frame when the raw pose is drawn
  off-model. Kaito has one entry: `('alk', 0): 1.22`, because the tucked air kick was
  drawn too small.
- `resize_rgba` in the shared builder scales in premultiplied alpha with Lanczos so
  edges stay clean.

### 4.4 Anchor and place (`anchor_of`, `build_frame`)

- Default anchor: the alpha-weighted x centre of the bottom 22% of the pose (the feet).
  This puts the weight-bearing foot at x = 170 in the cell, so the drawn body matches the
  fighter's position (hitboxes, hurtboxes, pushbox).
- `fallback_anchor` (Kaito: `{'knockdown': 'center'}`): lying poses use the horizontal
  centre of the pose instead of the feet.
- Placement: `left = round(170 - anchor)`, `top = round(386 - scaled_height)`. The pose
  is composited into a transparent 480 × 400 cell. Any overflow prints `PROBLEM`.
- Optional `post_frame(cell, key)` config hook: runs after the cell is built and before the
  hole guard, atlas packing and review pages. It must return a 480 × 400 RGBA image.
  Volt uses it to apply the approved G2 gold two-tone cleanup (`simplify_suit_gold`).

### 4.5 Pack, manifest, review pages, quality guard (`SpriteBuilder.build()`)

- Unique frames are collected in first-use order from `anims`, packed into 8 columns
  (65 frames → 8 × 9 grid → 3840 × 3600 px).
- `<id>_manifest.json` (Kaito: `kaito_manifest.json`) is written with the frame cells and
  the animation table.
- Review pages (`review_dir` + `review_name`; Kaito: `.tools/sprites/review_page_*.png`):
  dark backdrop, ground line, 6 animation rows per page, each row labelled with name,
  fps and loop flag. **Look at all pages before shipping.**
- Quality guard: any fully enclosed transparent region of 30 px or more inside a cell
  prints `PROBLEM enclosed hole …`. The expected line is `quality: enclosed holes
  >=30px = 0`. The guard is a printed check only: the builder still exits 0 and still
  writes the atlas, so read the output every time.

### 4.6 Compile SpriteFrames (`tools/build_<id>_frames.gd`)

A Godot `SceneTree` script. It loads the manifest and the atlas, makes one `AtlasTexture`
per frame cell (`region = Rect2(col × 480, row × 400, 480, 400)`, `filter_clip = true`),
adds every animation with its fps, loop flag and frames, and saves `<id>_frames.tres`.
The compile script is still one per character (Kaito: `tools/build_kaito_frames.gd`,
Titan: `tools/build_titan_frames.gd`, Volt: `tools/build_volt_frames.gd`); for a new character copy one and change `MANIFEST`,
`SHEET` and `OUT` (Part 8 step 3).

---

## Part 5: Build commands and output checks

Requirements: Python 3 with Pillow and NumPy. SciPy is optional for the shared builder but
strongly recommended (connected components become fast; without it the builder still works with
its Python fallback). Volt's `simplify_suit_gold` cleanup uses `scipy.ndimage.binary_dilation`,
so the Volt config and Volt check scripts require SciPy.

Run from the repository root. The builder takes the path to the character config
(`tools/sprite_configs/kaito.py` for Kaito):

```bash
# 1. Build atlas + manifest + review pages (about 15–30 s with SciPy)
python3 tools/make_sprites.py tools/sprite_configs/kaito.py

# 2. Let Godot import the new PNG (run the editor import headless)
godot --headless --path . --import

# 3. Compile the SpriteFrames resource
godot --headless --path . --script res://tools/build_kaito_frames.gd
```

Builder output to check every time:

- Every frame line shows `size` inside 480 × 400 and has **no `PROBLEM`** suffix.
- `quality: enclosed holes >=30px = 0` and no `PROBLEM enclosed hole` lines.
- `atlas WxH, 65 frames, 31 animations -> assets/fighters/kaito/kaito_sheet.png`.
- Review pages open cleanly; view all six.

Compile output: `saved res://assets/fighters/kaito/kaito_frames.tres: 31 animations, 65 atlas frames`.

Titan uses the same three commands with `tools/sprite_configs/titan.py` and
`res://tools/build_titan_frames.gd`. Its builder output is
`atlas 3840x3200, 64 frames, 31 animations -> assets/fighters/titan/titan_sheet.png` and its
compile output is `saved res://assets/fighters/titan/titan_frames.tres: 31 animations, 64 atlas frames`.

Volt uses the same three commands with `tools/sprite_configs/volt.py` and
`res://tools/build_volt_frames.gd`. Its builder output is
`atlas 3840x3600, 70 frames, 31 animations -> assets/fighters/volt/volt_sheet.png` and its
compile output is `saved res://assets/fighters/volt/volt_frames.tres: 31 animations, 70 atlas frames`.

Optional extra check of the atlas pixels: for each cell, count fully enclosed transparent
components of 30 px or more (must be 0) and strongly green opaque pixels (must be near 0).
Kaito's final atlas: 0 enclosed holes ≥ 30 px, tiny 2–6 px specks (190 px in total), two
small open notches (21 px on knockdown, 19 px on dp) invisible at game size, and 13
strongly green low-alpha pixel values.

---

## Part 6: In-game wiring (how clips are played)

All of this already works; keep it in mind when you add a fighter.

1. **Resource loading** – `FighterVisual._setup_sprite()` in
   `scripts/fighter_visual.gd` reads the `SPRITE_SHEETS` table (`id` → frames resource;
   today `kaito`, `titan` and `volt`). When the fighter id has a path and the resource exists,
   the `AnimatedSprite2D` is used; otherwise it falls back to the vector rig. To add a
   character, add one line to `SPRITE_SHEETS` (Part 8 step 4).
2. **Sprite node** – one `AnimatedSprite2D` (`centered = false`,
   `position = -Vector2(170, 386)`, `process_mode = DISABLED`,
   `texture_filter = LINEAR`). Godot's wall-clock animation is off; the fighter drives
   every frame.
3. **Fighter time** – `Fighter.setup()` sets `visual.auto_advance = false`.
   `Fighter.update(delta)` calls `visual.advance(delta)` with the fighter's own delta, so
   sprites freeze during pause overlays, hitstop and super freeze, and slow down with KO
   slow motion. `visual.advance()` calls `_drive_sprite(delta)`:
   `_clip_pos += delta × speed_scale × fps`; loops wrap with `fposmod`, non-loops stop at
   the last frame (`_clip_done`), and `frame` / `frame_progress` are set by hand.
4. **Play call** – `Fighter._go(state, anim, total)` calls `visual.play(anim, total)`.
   `_sync_sprite_anim` picks the clip if the `SpriteFrames` has that name (otherwise
   `idle`), reads fps, frame count and loop flag, starts it, and sets `speed_scale`:
   `1.0` for loops and open-ended states (`total ≥ 50`), else
   `clamp((count / fps) / total, 0.15, 8.0)` so attacks and reactions fill the state
   length exactly.
5. **Unknown names** – a missing clip name silently shows `idle`, so keep all 31 names in
   every manifest (Part 2).
6. **Facing and scale** – `Fighter.sync_transform()` sets
   `visual.scale = Vector2(facing × height_scale, height_scale)`; negative x flips the
   art. `height_scale` comes from `scripts/game_data.gd` per fighter.
7. **Mirror match** – `scripts/battle.gd` calls `p2.setup(..., alt = p1_char == p2_char)`.
   The sprite path shows the same art with `modulate = Color(0.84, 0.93, 1.12)` instead
   of drawing a second palette. A sprite fighter needs no alt-palette frames unless you
   want real recolours.
8. **Character-select preview** – `scripts/character_select.gd` creates a
   `FighterVisual`, calls `setup(id, false)`, sets `auto_advance = true` and plays
   `idle`; the AnimatedSprite2D then runs from `_process`. A new sprite fighter appears
   on the select screen automatically once the wiring in Part 8 is done.

Timed moves never change hitboxes, hurtboxes, damage or state timing: the state machine
is the same for sprite and vector fighters, and the clip bends to the state, not the
other way round.

---

## Part 7: Verification

Run everything after a sprite change. Exact pass counts change as tests grow; the rule is
`failed=0` and no script errors.

### 7.1 Headless tests

```bash
# Logic tests (Fighter + Battle, deterministic stepping)
godot --headless --audio-driver Dummy --path . res://tests/logic_tests.tscn
# expected line:  LOGIC TESTS: passed=858 failed=0

# End-to-end scene flow
godot --headless --audio-driver Dummy --path . res://tests/e2e_boot.tscn
# expected line:  [E2E] RESULT passed=101 failed=0
```

### 7.2 Windowed GUI tests (need a display or Xvfb with GL compatibility)

```bash
# Full menu/battle flow walkthrough (also writes tests/train_select.png and menu shots)
godot --path . --rendering-method gl_compatibility --audio-driver Dummy res://tests/gui_flow.tscn
# expected:  [FLOW] ... FLOW DONE

# Gameplay-scale sprite shots: 26 PNGs into tests/kaito_*.png (960x540 window)
godot --path . --rendering-method gl_compatibility --audio-driver Dummy --resolution 960x540 res://tests/gui_kaito_shots.tscn
# expected:  [KAITO] shot ... (960, 540) lines and [KAITO] DONE

# Titan live super capture: 4 real-time gameplay frames + JSON (960x540 window)
godot --path . --rendering-method gl_compatibility --audio-driver Dummy --resolution 960x540 res://tests/gui_titan_super_live.tscn
# expected:  [LIVE] frames=4 align_ok=true hit_seen=true end_state=idle ... and [LIVE] DONE
python3 tools/make_titan_super_live_sheet.py
# expected:  live super sheet saved (1920, 1152)

# Windowed playtest, quick mode (adds "quick" as a user argument after --)
godot --path . --rendering-method gl_compatibility --audio-driver Dummy res://tests/playtest_boot.tscn -- quick
# expected:  [PLAY] RESULT: all checks passed
```

The 960 × 540 window size matters: the proof sheet crops battle tiles with the box
`(150, 30, 830, 596)`, which is framed for 960 × 540 shots.

`tests/gui_kaito_shots.gd` builds a real Versus battle (Kaito vs Reina), freezes
`battle._process`, steps the battle by hand and calls `_pose(fighter, anim, frame,
state)` to freeze one exact frame per scenario (22 frozen shots: intro, idle, walk,
crouch, block, jump, jab, straight, lk, hk, chk, chp, fireball in flight, Rising Fang,
super cinematic, super cast, hit, crouch hit, knockdown, KO, get-up, win). It then runs a
live sequence of 4 shots (`kaito_20_live_idle.png` … `kaito_23_live_after.png`) with real
`_process` timing to prove the sprite advances in engine. The script prints
`[KAITO] after intro … anim=… frame=…/… playing=… speed=…` lines so you can check that
the expected clip is active.

`tests/gui_titan_super_live.gd` leaves the real battle running (no manual stepping or
forced poses), presses H through the normal input path, and captures each of Titan's four
`super` frames on its first rendered frame. It fails unless frames 0–2 have no quake,
frame 3 has a newly spawned quake, the quake hits the idle opponent, and Titan ends idle.
`tools/make_titan_super_live_sheet.py` puts the four live frames on one labelled sheet.

In the headless VM used for this project, windowed tests run through `xvfb-run` with
`--rendering-method gl_compatibility` and software GL; on a normal desktop just run the
commands above.

### 7.3 Look at the screenshots (do not skip)

Open the new `tests/kaito_*.png` shots at gameplay scale and check every pose:

- No see-through holes in the body; no stage pixels or green inside the figure.
- No dust blobs, no leftover green fringe, no floating fragments.
- Feet on the floor line in standing and walking states; body height steady from frame to
  frame; attacks reach forward; lying pose sits on the floor.
- No pose is cut off by the cell edge.

### 7.4 Proof sheet (`tools/make_proof_sheet.py`)

`tests/kaito_proof_sheet.png` (1920 × 1200, 4 × 3 tiles) is built from screenshots that
three tests write into `tests/`:

| Tile(s) | Screenshot | Written by |
| --- | --- | --- |
| Portrait | `assets/portraits/kaito.jpg` | (asset, always present) |
| Character select preview | `tests/train_select.png` | `tests/gui_flow.tscn` |
| Battle idle, straight, high kick, crouch hit, light punch, super, sweep, KO | `tests/kaito_*.png` | `tests/gui_kaito_shots.tscn` |
| Battle fireball, rising uppercut | `tests/play_training_fireball.png`, `tests/play_training_dp.png` | `tests/playtest_boot.tscn -- quick` (training section) |

Run those three tests first (Part 7.2), then from the repository root:

```bash
python3 tools/make_proof_sheet.py
```

The script fails with `FileNotFoundError` if one of the screenshots is missing. Battle
tiles use crop `(150, 30, 830, 596)`, which expects 960 × 540 shots. Use
`tests/kaito_20_live_idle.png` for Battle idle, not an intro shot with the "FIGHT" text
over the fighter. View the finished sheet.

### 7.5 Release zip

When shipped files changed (README.md, project.godot, icon.svg or .import, or anything
under `assets/`, `scripts/`, `scenes/`, `autoload/`, `docs/`), rebuild the zip and test a
fresh extract:

```bash
# Build dist/NeonRivals_Godot48.zip (game files and docs, prefix NeonRivals/)
python3 tools/make_zip.py

# Fresh-extract check
rm -rf /tmp/ziptest && mkdir -p /tmp/ziptest && cd /tmp/ziptest
unzip -q <repo>/dist/NeonRivals_Godot48.zip && cd NeonRivals
godot --headless --path . --import          # 0 errors
godot --headless --audio-driver Dummy --path . --quit-after 120   # boot 120 frames, no script errors
# compare hashes of extracted assets/fighters/kaito/*, assets/fighters/volt/* and docs/* with the working copies: sha256sum ...
```

`tools/make_zip.py` packs only README.md, project.godot, icon.svg, icon.svg.import,
`autoload/`, `scenes/`, `scripts/`, `assets/` and `docs/`. It never includes `.godot/`,
`.git/`, `.tools/`, `tools/`, `tests/` or `dist/`. `docs/.gdignore` ships in the zip, so
Godot skips `docs/` on import. Also verify the zip prefix (`NeonRivals/`), file count and
SHA-256: `sha256sum dist/NeonRivals_Godot48.zip`. For Volt (2026-12-28) the rebuilt zip
held 316 files, 167 of them under `docs/`; the fresh extract passed import, boot, logic
783/0, e2e 99/0 and the GUI Volt check 567/0.

---

## Part 8: Checklist for the next character

Titan and Volt followed this checklist: the shared `SPRITE_SHEETS` table, their compile
scripts, shots tests and proof sheets already exist. For a new sprite fighter with id `reina`
or another id:

1. **Base figure and raw strips** – make the green-screen base figure from the
   character's portrait and generate strips for all 31 animations following Part 3 into
   the character's own raw folder (Kaito: `.tools/sprites/raw/`; for a new character use
   `.tools/sprites/raw_<id>/`, which is the config default).
2. **Character config** – do not copy the builder. Copy `tools/sprite_configs/kaito.py`
   to `tools/sprite_configs/<id>.py` and change:
   - paths and names: `id`, `raw_dir` and `review_dir` (change Kaito's `.tools/sprites/raw`
     and `.tools/sprites` so they do not point at Kaito's folders, or delete the lines to
     use the defaults `.tools/sprites/raw_<id>` and `.tools/sprites/<id>`). `out_dir`,
     `sheet`, `manifest` and `review_name` default from `id`;
   - `strips`: one entry per strip with its split rule (`components`, `gaps` + `count`,
     or a custom function), `raw` where the JPG name differs from the strip name,
     `'dust': True` only on a strip with drawn dust, and `hard_split` only on touching
     poses;
   - `scale`, `frame_scale_mul`, `fallback_anchor` and `anims` (keep all 31 animation
     names from Part 2).
   Remove Kaito's special cuts (`split_lk`, `lk_kick_pose` and the `hard_split` on
   `super`) unless the new strips need the same fixes. The shared builder already has
   `_INK` at (14, 12, 15). Titan's config is a second, cleaner example: every strip uses
   `components` plus `_ink_pockets` to seal narrow-mouthed gaps that would pinch into
   holes after scaling, `split_alk` to mirror a left-facing kick pose, `_split_touching_pair`
   (`split_chk`, `split_fireball`) to cut two touching figures apart, and `fallback_anchor`
   centre for `knockdown`. Run it with
   `python3 tools/make_sprites.py tools/sprite_configs/<id>.py`.
3. **Compile script** – still one per character. Copy `tools/build_kaito_frames.gd`,
   `tools/build_titan_frames.gd` or `tools/build_volt_frames.gd` to
   `tools/build_<id>_frames.gd` and change `MANIFEST`, `SHEET`, `OUT` to the new folder
   and names.
4. **Runtime wiring** – `SPRITE_SHEETS` in `scripts/fighter_visual.gd` is already a
   per-character table; add one line for the new id:

   ```gdscript
   const SPRITE_SHEETS := {
       "kaito": "res://assets/fighters/kaito/kaito_frames.tres",
       "titan": "res://assets/fighters/titan/titan_frames.tres",
       "volt": "res://assets/fighters/volt/volt_frames.tres",
       "reina": "res://assets/fighters/reina/reina_frames.tres",
   }
   ```

   `_setup_sprite()` uses `SPRITE_SHEETS.get(char_id, "")` (sprite mode when the path is
   not empty and the resource exists, vector rig otherwise). Every sheet uses the same
   anchor `SPRITE_ANCHOR = Vector2(170, 386)` and cell 480 × 400, so no other change is
   needed. For a different draw size, set `height_scale` in `scripts/game_data.gd`
   instead of changing the builder cell; sprite and vector modes both honour it.
5. **Shots test** – copy `tests/gui_kaito_shots.gd`, `tests/gui_titan_shots.gd` or
   `tests/gui_volt_shots.gd` (plus the matching `.tscn`) to a new script. In `_new_battle()`
   it starts `GameState.start_versus("titan", "volt", 0)` and poses `b.p1`; change those for
   the new fighter, and rename the `[TITAN]` prints and `titan_*` shot names. The helper
   functions (`_stage`, `_pose`, `_shot`) work for any fighter slot. Volt's test is the
   full 31-clip example: it validates every clip against the manifest, captures all 31
   clips, and adds select, mirror and live `_process` checks.
6. **Proof sheet** – copy `tools/make_proof_sheet.py`, `tools/make_titan_proof_sheet.py`
   or `tools/make_volt_proof_sheet.py` and update its tile list for the new fighter's shots.
   Titan's and Volt's scripts cover portrait, select preview, live idle and battle tiles,
   with no playtest-tile dependency.
7. **Docs** – update README section 4 (the sentence "Reina still uses the
   articulated vector rig ... as the fallback until her sprite sheet is added"),
   the project tree in section 6 (`assets/fighters/kaito/`, `assets/fighters/titan/`,
   `assets/fighters/volt/`) and the build tool names in "Where to change things".
8. **Checks** – run Part 5 then Part 7 in full: builder clean (no `PROBLEM`,
   `quality: enclosed holes >=30px = 0`), compile prints 31 animations and the expected
   atlas frame count, all tests pass, all screenshots viewed, proof sheet viewed, zip
   rebuilt and fresh-extract checked when shipped files changed.
9. **Definition of done** – every animation in Part 2 exists and plays the right clip in
   the right state; every pose is solid with no see-through gaps; the sprite holds during
   pause, hitstop and super freeze and slows with KO slow motion; mirror match and
   character-select preview show the sprite; all checks pass with `failed=0`.

Common pitfalls and their fix:

| Symptom | Cause | Fix |
| --- | --- | --- |
| Stage shows through the body | Green gaps inside a pose were keyed transparent | Builder fills enclosed green with ink; check the quality line prints 0 holes ≥ 30 px |
| Green fringe around the figure | Soft alpha band missing or spill not clamped | Check `chroma_cutout` steps 6–7 |
| Yellow blob at the feet | Raw strip drew dust or speed streaks | Clean strip, or `'dust': True` on that strip in the config |
| Dust or arm pieces floating next to a pose | Strip not cleanly split | `keep_largest_component`, or a tighter splitter; best is a cleaner strip |
| Two poses merged into one | Figures touch in the raw strip | `hard_split` in a fraction band (Titan: `_split_touching_pair` in `split_chk` / `split_fireball`), a custom split like `split_lk`, or regenerate the strip |
| Fighter jumps or slides between frames | Feet anchor moved (wrong scale or missing pose) | Check the `scale` entry in the config and the printed anchor value; lying poses use `fallback_anchor` centre |
| One frame of a clip looks too big or small | Raw pose drawn off-model | `frame_scale_mul[(strip, pose)]` in the config |
| `PROBLEM left/right/top …` | Pose overflows the 480 × 400 cell | Reduce the `scale` entry for that strip (for a centre-anchored pose, keep half its scaled width under 170 px) |
| Tiny enclosed hole appears only after scaling | A limb gap opened through a neck only a few raw pixels wide; scaling pinches it shut | Seal narrow-mouthed pockets with ink in the config (Titan: `_ink_pockets` in `tools/sprite_configs/titan.py`) |
| An air pose faces left while the others face right | Raw strip drew that pose mirrored | Flip the pose in a custom split (Titan: `split_alk` mirrors pose 1) |
| Clip finishes too early or plays too fast | Wrong loop flag or fps | Timed moves are stretched to the state length; loops use their own fps (Part 2) |
| Wrong clip plays in a state | Animation name missing from the manifest | The sprite falls back to `idle`; add the exact name from Part 2 |

---

## Part 9: Problems found on Kaito and the rules they created

1. **See-through poses (the main bug).** The raw strips draw the green screen through
   gaps inside poses (arm to torso, inside leg loops, KO head to shoulder, headband tail).
   The first cutout removed all green, including enclosed gaps, so 22 frames had holes of
   up to 662 px. The stage showed through Kaito's body in gameplay and on the proof sheet.
   **Rule:** only background connected to the image border becomes transparent; enclosed
   green gaps are painted ink with a blended rim; check the quality line prints 0 holes.
2. **Dust blob at the knockdown foot.** An opaque yellow-olive dust glow survived the key
   and looked like a second boot.
   **Rule:** ask for clean strips with no FX; set `'dust': True` only on a strip with drawn dust (Kaito: `knockdown`).
3. **Green pinholes in small crevices.** Curled fist and hair tip kept strongly green
   pixels.
   **Rule:** strongly green opaque pixels inside the figure become ink (costume must have
   no green).
4. **Reused frames looked wrong for `straight` and `hit_crouch`.**
   **Rule:** draw dedicated art for every move and check each one at gameplay scale.
5. **Touching poses in `lk` and `super`.** `lk` pose 2 crossed pose 3's leg; `super`
   frames 3 and 4 touched at the palms.
   **Rule:** generate strips with clear gaps; keep a special cut only as a last resort
   and note it in the strip entry (Kaito: `split_lk` in `tools/sprite_configs/kaito.py`;
   `hard_split` on `super`).
6. **Slow builder (about 3 minutes).** Pure-Python component flood on full strips.
   **Rule:** SciPy `ndimage.label` when available, Python fallback otherwise (about 15–30 s).
7. **Proof sheet "Battle idle" tile showed the FIGHT announcement.**
   **Rule:** build proof tiles from clean gameplay shots (`kaito_20_live_idle.png` for
   idle).
8. **Press buffer dropped the heavy punch in fast chains (LP, LP, HP).** Found while
   testing sprite coverage; `scripts/battle.gd` now keeps buffered attack keys queued
   while a normal attack is still playing. Logic test `_test_press_buffer_chain` covers
   it. This is a gameplay rule, not a sprite rule, but keep it when you change attack
   states.
9. **Wrong-facing and weak `super` poses (Titan).** The first Titan `super` strip had
   pose 2 standing with hands on hips, and poses 2–4 faced left while the game expects
   every frame to face right (`FighterVisual` mirrors the sprite for facing left with
   `visual.scale.x`). A right-facing strip gave a good guard, coil, and palm blast, but
   its pose 2 was only a low crouch. The final strip keeps that strip's poses 1, 3 and 4
   and splices in a single right-facing deep-charge figure as pose 2 (wide horse stance,
   both fists clenched behind the waist), scaled to the low-stance height.
   **Rule:** check pose facing on the review page against `fireball`; all attack frames
   face right. If the generator will not draw the charge pose facing right, generate the
   charge as a single figure and splice it into the strip at the same feet baseline and
   low-stance height; then set the strip scale from the new tallest pose. The four-frame
   clip stretches over the 0.72 s super, and the palm blast is its last frame (starting
   at 75% of the clip), so `GameData.SUPERS["titan"]` sets startup 0.50 and recovery
   0.18: with `atk_speed` 0.92 the quake spawns at 0.543 s, right as the blast pose
   starts. `Fighter.start_super()` sets the invulnerability timer to
   `max(0.5, startup)`, so super armor lasts until the quake spawns. Check in motion with
   `tests/gui_titan_super_live.tscn` (real-time battle, real H key press, all four frames
   captured; sheet `tests/titan_super_live_sheet.png`); logic test
   `_test_titan_super_alignment` locks the timing and armor.

Final Kaito state for reference: atlas 3840 × 3600, 65 frames, 31 animations, 0 enclosed
holes ≥ 30 px, review pages clean, 26 gameplay shots inspected, proof sheet clean, checks
passing (logic 221/0, e2e 44/0, GUI flow done, GUI shots clean, playtest quick 20/20),
compiled resource `kaito_frames.tres` and atlas matching the release zip.

Final Titan state for reference: raw strips in `.tools/sprites/raw_titan/` (base figure
plus 26 strips; component split with the pocket seal, mirrored `alk` kick, cut-apart
`chk` sweep and `fireball` thrust; `super` is a spliced strip: guard, right-facing deep
charge, coil, two-handed palm blast, all facing right, scale 350/488), config
`tools/sprite_configs/titan.py`, atlas
3840 × 3200, 64 frames, 31 animations, 0 enclosed holes ≥ 30 px, no `PROBLEM` lines,
review pages 1–6 in `.tools/sprites/titan/` viewed, shots test
`tests/gui_titan_shots.tscn` (960 × 540) and proof sheet `tests/titan_proof_sheet.png`
viewed, live super frames `tests/titan_super_live_0..3.png` and
`tests/titan_super_live_sheet.png` viewed (the quake spawns on the palm-blast pose, not
on the charge or coil), sprite wired through `SPRITE_SHEETS` in
`scripts/fighter_visual.gd`, checks passing (logic 227/0, e2e 44/0, GUI flow done, GUI
shots clean, playtest quick all checks passed), zip rebuilt and fresh-extract checked.

Final Volt state for reference: applied on base `96249d9` (2026-12-27) and now on
GitHub main (`60141a4`). Raw strips in `.tools/sprites/raw_volt/` and `docs/design/volt/`, config
`tools/sprite_configs/volt.py` (with the shared builder's optional `post_frame` hook in
`tools/make_sprites.py` for the G2 gold cleanup), atlas 3840 × 3600, 70 frames,
31 animations, 0 enclosed holes ≥ 30 px, no `PROBLEM` lines, G3 report/board in
`docs/design/volt/movement_strip/` (70/70 cells match the approved G2 cells), compile script
`tools/build_volt_frames.gd` writes `assets/fighters/volt/volt_frames.tres` (31 animations,
70 atlas frames), shots test `tests/gui_volt_shots.tscn` (960 × 540) passes 567/567 checks,
proof sheet `docs/design/volt/movement_strip/g4_ingame_proof_sheet.png` (also
`tests/volt_proof_sheet.png`) from `tools/make_volt_proof_sheet.py`, wired through
`SPRITE_SHEETS` in `scripts/fighter_visual.gd`. Committed and pushed on GitHub main
(`60141a4`). Checks on GitHub main: logic 783/0, e2e 99/0. Release zip rebuilt with Volt
and `docs/`; fresh extract checked.
