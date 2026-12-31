# NEON RIVALS

A classic arcade-style 2D fighting game base for **Godot 4.8** (GL Compatibility renderer, 1280x720).
Four original fighters, three stages, best-of-three matches, motion specials, super arts, an arcade ladder
with three difficulty levels, Survival and Time Attack score modes, local or CPU Versus, and a Training
practice room with selectable dummy behavior, hitboxes, input history and combo readout.

---

## 1. Run the project

1. Install **Godot 4.8** (standard build, no C# needed).
2. Start Godot, click **Import**, and select `project.godot` from this folder.
3. Press **F5** (or the Play button) to run. The game starts with a short story cutscene (`scenes/intro_cutscene.tscn`), then opens `scenes/main_menu.tscn`.

The first open re-imports the textures, fonts and audio. Everything in the game is drawn and
generated from code plus the files in `assets/`; there are no plugins or extra downloads.

This repository holds the full Godot project plus the developer tools, docs and test scripts.
Generated files (`.godot/`, GUI test screenshots, `.tools/` local scratch art and `dist/` release zips)
are not tracked. Build the release zip again with `python3 tools/make_zip.py`.

The main scene, window size and stretch mode, renderer and autoloads are already set in `project.godot`.
Autoloads: `GameState` (`autoload/game_state.gd`) and `AudioDirector` (`autoload/audio_director.gd`).
Fight controls are read from key constants in `scripts/battle.gd` (see section 6 for remapping).

---

## 2. Game modes

When the game launches, a short storybook cutscene plays before the main menu (about 30 seconds, five
still illustrations in `assets/intro/`). It tells how ancient fighting gods and warlords forged a scroll
that foretold a tournament calling fighters from around the world and from other timelines and
dimensions, to find a perfect fighter who can challenge them and join their ranks. The scroll rolls up
into view and each page slides up from below. Skip the current page with `ENTER`, `SPACE`, a left mouse
click or gamepad `A`; on the last page this continues to the main menu. Skip the whole cutscene with
`ESC`, a right mouse click, gamepad `B` or gamepad `Start`. The cutscene plays its own theme (`intro.ogg`);
the main menu and the stages use different music. The page images, titles and text live in `PAGES` at the top
of `scripts/intro_cutscene.gd`, and `MUSIC_TRACK` in the same script selects the cutscene song. Once the story
has played through (or been skipped) once, later launches go straight to the main menu while **SKIP INTRO ON
LATER LAUNCHES** is on in **SETTINGS**; turn it off there to see the story on every launch.

| Mode | Description |
| --- | --- |
| **ARCADE** | Pick **EASY**, **NORMAL** or **HARD** difficulty, pick a fighter, then beat three CPU rivals (3 bouts, first to 2 rounds each). Stages go Harbor Clash -> Crimson Temple -> Astral Colosseum, with the Colosseum as the final bout. CPU skill rises each bout and scales with the chosen difficulty (EASY 0.30 / 0.40 / 0.50, NORMAL 0.46 / 0.60 / 0.74, HARD 0.62 / 0.76 / 0.90), and the chosen difficulty is kept for retries and new runs. Clear all three to become **ARCADE CHAMPION**; lose and you can retry the same bout. |
| **VERSUS** | Choose **2 PLAYERS · LOCAL** for two players on one keyboard or two gamepads, or **VS CPU · EASY / NORMAL / HARD** to fight the CPU with any fighter matchup and any of the three arenas. In VS CPU one player picks their fighter, then the CPU rival, then the arena. Rematch, return to character select or go to the main menu from the result screen. |
| **SURVIVAL** | Solo score mode. Pick a fighter and fight an endless line of CPU rivals, one round each, cycling through the other fighters in roster order and through the arenas (Harbor, Temple, Colosseum). Your health and meter carry over to the next rival (health heals 25 between rivals) and every rival is a little tougher than the last. Each defeated rival scores `500 + 250 × rivals already beaten + 5 × remaining health`. Lose a round and the run ends. The result screen shows your score and rivals beaten, and your best score is saved. |
| **TIME ATTACK** | Solo time mode. Pick a fighter and beat three CPU rivals (one round each, same rivals and stages as the Arcade ladder) as fast as you can. Only fight time counts, including the bout you lose. Clear all three to set a total time; lose a round and the run ends. The best total time is saved. |
| **TRAINING** | Single player practice. Pick a fighter, then pick any of the three arenas, and fight the next fighter in the roster as a practice dummy. Choose the dummy's behavior with keys `1`-`4` or from pause -> **TRAINING OPTIONS**: **STAND** (never attacks or blocks), **BLOCK LOW** (crouch-blocks lows and mids, loses to overheads), **BLOCK HIGH** (standing-blocks mids and overheads, loses to lows) or **LIGHT CPU** (a low-skill opponent that fights back). There is no round timer and no K.O.; both fighters stop at 1 HP and the dummy heals when it is not stunned, so you can repeat specials and combos. Your super meter starts full and refills over time. Practice tools: key `5` toggles the hitbox view (hurtboxes, pushboxes, active hitboxes and projectile boxes), key `6` toggles the input history, `R` (or gamepad `Back`) resets positions, health and projectiles and keeps your best combo, and a combo damage readout shows the last and best combo. Pause and choose QUIT TO MENU to leave. |
| **HOW TO PLAY** | In-game controls and rules reference from the main menu. |
| **SETTINGS** | Main menu panel for **MUSIC VOLUME** and **SOUND VOLUME** (0-100%, steps of 10%), **FULLSCREEN** (ON/OFF), **SCREEN SHAKE** (ON/OFF) and **SKIP INTRO ON LATER LAUNCHES** (ON/OFF), plus **BACK**. Changes apply and save at once to `user://settings.cfg`. |

In Arcade, Versus and Versus CPU, every match is **best of three rounds** (first fighter to win 2 rounds takes the match).
Survival and Time Attack use **one round per rival** instead. If the 99-second timer runs out, the fighter with
the higher remaining health percentage wins the round. A draw (equal percentage or a double KO) replays the
round with no point awarded. Versus CPU uses a fixed AI skill per difficulty (EASY 0.30, NORMAL 0.60,
HARD 0.84), Survival starts at 0.42 and rises 0.045 per rival up to 0.92, and Time Attack uses a fixed 0.55.
Best Survival score and best Time Attack time are saved to `user://records.cfg` and shown on the result
screen and in the score strip under the timer. Settings are saved to `user://settings.cfg`.

---

## 3. Controls

### Player 1 (left)

| Action | Key |
| --- | --- |
| Move / jump / crouch | `W` `A` `S` `D` |
| Dash (right / left) | Double-tap `D` / double-tap `A` |
| Light punch | `F` |
| Heavy punch | `G` |
| Light kick | `C` |
| Heavy kick | `V` |
| Super (needs full meter) | `H` |

### Player 2 (right, local versus)

| Action | Key |
| --- | --- |
| Move / jump / crouch | Arrow keys |
| Dash (right / left) | Double-tap `→` / double-tap `←` |
| Light punch | `J` |
| Heavy punch | `K` |
| Light kick | `N` |
| Heavy kick | `M` |
| Super (needs full meter) | `L` |

### Dash (both players)

Double-tap **left** or **right** from neutral to dash in that direction. Release the direction to full
neutral (no left, right or down held) for a moment between the two taps: holding a direction never
dashes, and a motion input (walk forward into a quarter circle, for example) does not count as a double
tap. On the ground, a dash toward your opponent is a **forward dash** and a dash away is a **back
dash**; when the dash ends the fighter returns to idle. A dash cannot block and cannot attack. After a
jump you can double-tap a direction once per jump for an **air dash** in that direction; the air dash
ends back in the normal jump (or in a landing if it reaches the floor).
Dash speeds use each fighter's own walk and jump speeds (`DASH_FWD_TIME`, `DASH_BACK_TIME`,
`DASH_FWD_SPEED_MULT`, `DASH_BACK_SPEED_MULT`, `AIR_DASH_TIME`, `AIR_DASH_SPEED_MULT` in
`scripts/fighter.gd`); the double-tap window is `DASH_TAP_WINDOW` in `scripts/battle.gd`.
The CPU uses the same ground dashes in Arcade, Versus CPU, Survival, Time Attack and the Training
LIGHT CPU dummy. It needs a free state and no attack or projectile threatening it: it then sometimes
forward-dashes to close distance from long range, or from mid range when the gap is at least 215 px,
and sometimes back-dashes to retreat when the whole dash fits before the wall behind it. After a dash
it waits through a short cooldown (`DASH_COOLDOWN`) before it can dash again. The chance of each grows
with skill (`DASH_FWD_CHANCE_LOW` / `DASH_FWD_CHANCE_HIGH`, `DASH_BACK_CHANCE_LOW` /
`DASH_BACK_CHANCE_HIGH`, `DASH_FWD_MIN_DIST`, `DASH_COOLDOWN` in `scripts/ai_controller.gd`), so low
Arcade skills dash rarely.

### Special moves (both players)

- **QCF + ATTACK**: press Down, Down-Forward, Forward, then any attack button -> signature projectile special.
- **DP + ATTACK**: press Forward, Down, Down-Forward, then any attack button -> rising anti-air strike.
- **Super**: press your Super button when the SUPER meter reads MAX (100%). It triggers a freeze-frame
  cinematic and a multi-hit super projectile. The Super spends the whole bar.
- **Full-meter aura**: keep the SUPER meter full and your fighter glows with an energy aura: +8% attack
  and +8% defense (`AURA_ATTACK_BOOST` / `AURA_DEFENSE_BOOST` in `scripts/fighter.gd`). Defense rises, it
  never drops: incoming damage is divided by the defense multiplier, so a full-meter defender takes less
  damage. The bar stays full on its own, so the aura lasts until you spend the bar on the Super. Aura colours come from
  each fighter's `aura_color` / `aura_color2` in `scripts/game_data.gd` (new fighters fall back to
  `effect` / `effect2`), and can be changed at runtime with `Fighter.set_aura_colors()`; the glow itself
  lives in `scripts/aura_fx.gd` (`AuraFX`) as two additive light layers: a flame crown behind the fighter
  and thin wisps, sparks and glow in front of it, so the stage shows through and the fighter stands
  inside the energy. It is driven by `Fighter.update()`, so it freezes in pause, hitstop and super freeze.
  The Arcade CPU also knows about the aura: while it leads on health percentage it holds a full bar for
  the boost, and when it is behind or level it still spends the bar on its super.

There is no block button: hold **back** (away from your opponent) while standing or crouching to block.
Crouch-block stops lows; stand-block stops overheads and jump attacks. You cannot block while attacking,
dashing or in hit-stun.
Light attacks can be chained into each other and into a heavy attack for combos. Attack presses are
buffered for a short moment (`PRESS_BUFFER_TIME` in `scripts/battle.gd`), so a button pressed during the
previous move's recovery comes out on the first free frame instead of being dropped. An attack button
pressed while an attack is still playing stays queued until that attack ends, so fast chains such as
LP, LP, HP come out in full.

### Gamepad

D-pad or left stick to move (double-tap left or right to dash), `A` light punch, `B` heavy punch, `X` light kick,
`Y` heavy kick, `RB` (right shoulder) super. Player 1 is assigned the first connected pad; a second pad
controls Player 2 in Versus.

### Menus

- Main menu order: **ARCADE, VERSUS, TRAINING, SURVIVAL, TIME ATTACK, HOW TO PLAY, SETTINGS, QUIT**. `ARCADE` opens the
difficulty select (`EASY / NORMAL / HARD / BACK`). `VERSUS` opens the opponent select
(`2 PLAYERS · LOCAL / VS CPU · EASY / VS CPU · NORMAL / VS CPU · HARD / BACK`). Both selects work with the
same keys as the menu, and `Esc`, gamepad `B` or a right-click closes them.
- **SETTINGS** opens a panel with six rows: `MUSIC VOLUME`, `SOUND VOLUME`, `FULLSCREEN`, `SCREEN SHAKE`,
  `SKIP INTRO ON LATER LAUNCHES` and `BACK`. Move with `W`/`S`, arrows, D-pad or the mouse. Change a row with
  `A`/`D` or left/right (volume moves 10% per press: 0% is silent, 100% is the original mix level and the
  highest level; switches go OFF on left and ON on right). `Enter`, `F`, `Space`, gamepad `A` or a left click
  toggles a switch or steps the selected volume up 10% (it stops at 100%). A left click on a volume bar sets that level directly. Close
  with `Esc`, gamepad `B`, a right-click, or the `BACK` row. Sound volume changes are audible at once, and
  the screen-shake switch stops the arena shake on hits and knockouts in every fight mode.
- Move: `W`/`S`, arrow keys, gamepad D-pad, or mouse hover.
- Confirm: `Enter`, `F`, gamepad `A`, or mouse click (`J` also confirms on the main menu, pause and result overlays).
  On character select, Player 1 locks in with `F`, `Enter` or `Space`; in local Versus, Player 2 locks in with `J`.
- Back: `Esc`, gamepad `B`/`Start`, or right-click.
- In a fight, `Esc` (or gamepad `Start`) opens the pause menu: **RESUME / CONTROLS / QUIT TO MENU**
  (in Training: **RESUME / TRAINING OPTIONS / CONTROLS / QUIT TO MENU**).

### Training room keys

| Action | Key |
| --- | --- |
| Dummy behavior: STAND / BLOCK LOW / BLOCK HIGH / LIGHT CPU | `1` `2` `3` `4` |
| Toggle hitbox view (hurtboxes, pushboxes, active hitboxes, projectiles) | `5` |
| Toggle input history | `6` |
| Reset positions, health and projectiles (keeps your best combo) | `R` (gamepad `Back` / `Select`) |

The same settings are in the pause menu under **TRAINING OPTIONS** (works with keyboard, gamepad and mouse),
and the keys appear in the TRAINING strip at the bottom of the HOW TO PLAY / CONTROLS page.

---

## 4. Fighters

| Fighter | Style | QCF + Attack (special) | DP + Attack (rising) | Super (full meter) |
| --- | --- | --- | --- | --- |
| **Kaito** | Balanced | SUNFIRE | RISING FANG | SOLAR FLARE (6 hits) |
| **Titan** | Power | ATLAS QUAKE | MOUNTAIN BREAKER | TECTONIC BREAKER (5 hits) |
| **Reina** | Speed | RUNIC GALE | VALKYRIE RISE | RAGNAROK TEMPEST (7 hits) |
| **Volt** | Rushdown | ARC BOLT | THUNDER UPPERCUT | THUNDER CHAIN (6 hits) |

Stats (power, speed, range, defense), frame data, damage and meter values live in `scripts/game_data.gd`.
**Reina** is a Viking shield-maiden from a Valhalla dimension beyond the rifts: round shield on her back,
fur mantle, copper braids, a winged circlet and frost-rune wind attacks.
**Kaito, Titan and Volt** are rendered with animated texture sprites: an `AnimatedSprite2D` plays `SpriteFrames`
built from `assets/fighters/kaito/kaito_sheet.png`, `assets/fighters/titan/titan_sheet.png` and
`assets/fighters/volt/volt_sheet.png` (hand-inked style art matched to their character-select portraits;
Titan's sheet was built from his cyberpunk portrait, Volt's from the LIVE WIRE model sheet, and Volt's
character-select portrait `assets/portraits/volt.jpg` shows the same masked LIVE WIRE look).
All fighter animation names are covered: idle, walk (forward and back), crouch, jump/fall, land, block,
block-crouch, hit and crouch-hit, knockdown, get-up, KO, win, every ground and air normal, the fireball,
the rising uppercut and the super. Timed moves stretch their clip to the move's own duration, so the
attack timing, hitboxes, hurtboxes, stats and state machine in `scripts/fighter.gd` are unchanged. Sprite
time is driven by the fighter's own update, so it holds during pause overlays, hitstop and super freeze and
slows with KO slow motion. The sprite is flipped by `scale.x` for facing; the alternate palette uses the
same art with a cooler tint.
**Reina** still uses the articulated vector rig in `scripts/fighter_visual.gd` (drawn in code) as
the fallback until her sprite sheet is added. `SPRITE_SHEETS` in that script maps a fighter id to its
frames resource (`kaito`, `titan`, `volt`); a missing sheet falls back to the vector rig, which
draws Volt in the same masked LIVE WIRE look as his sprites and portrait.

## 5. Stages

| Arena | Name | Mood |
| --- | --- | --- |
| Arena 01 | **Neon Harbor** (Harbor Clash) | Midnight harbor, moonlit water, lanterns and glowing signs |
| Arena 02 | **Crimson Temple** (Crimson Temple) | Sunset shrine with torii gates, pagoda and cherry blossoms |
| Arena 03 | **Astral Colosseum** (Ring of the Gods) | Cosmic colosseum ring from the story intro: a glowing rune seal, two giant statue keepers, cheering stands and a nebula sky |

Each stage has its own painted background and animated effects (`scripts/stage.gd`): moonlit water, falling
petals, or twin god auras with glints circling the rune seal and rising stardust. Each stage also has its own
music track in `GameData.STAGES`: `harbor.ogg` for Neon Harbor, `temple.ogg` for Crimson Temple and
`colosseum.ogg` for the Astral Colosseum. `colosseum.ogg` is a seamless 45 s loop of the main theme: a one-bar
crossfade blends the ending back into the theme, so there is no fade-out at the loop point.
In Arcade and Time Attack, the three-bout run goes Neon Harbor, Crimson Temple, then the Astral Colosseum
for the final bout (`ARCADE_STAGES` in `autoload/game_state.gd`). Survival cycles through all three arenas.

---

## 6. Project structure

```
project.godot            Engine config (1280x720, gl_compatibility, autoloads, main scene)
icon.svg                 Project icon
README.md                This file
autoload/
  game_state.gd          Global session state, mode setup, arcade ladders and difficulty tables, Survival/Time Attack state, saved records and settings, scene switching
  audio_director.gd      Music crossfades, stings, pooled SFX playback, Music and SFX volume buses and a Master bus limiter
scenes/
  intro_cutscene.tscn    Story intro cutscene (skippable scroll pages before the main menu)
  main_menu.tscn         Title screen (ARCADE / VERSUS / TRAINING / SURVIVAL / TIME ATTACK / HOW TO PLAY / SETTINGS / QUIT)
  character_select.tscn  Fighter select, arcade CPU roulette, versus stage select overlay
  battle.tscn            Battle scene for Arcade, Versus, Versus CPU, Survival, Time Attack and Training (built from code by scripts/battle.gd)
scripts/
  game_data.gd           Fighters, stages, attack data, specials, supers, constants
  ui_kit.gd              Shared drawing helpers, fonts and colors
  intro_cutscene.gd      Story intro cutscene logic, page text, scroll drawing and the later-launch skip
  main_menu.gd           Main menu logic, submenus, settings panel, controls overlay
  character_select.gd    Character select and stage select logic (also starts Training, Survival, Time Attack and Versus CPU)
  battle.gd              Match controller: rounds, timer, KO flow, overlays, scene navigation, training rules
  fighter.gd             Fighter physics, states, input motions, hitboxes, blocking, meter
  fighter_visual.gd      Fighter renderer: AnimatedSprite2D sprite sheets (Kaito, Titan, Volt) + vector rig fallback
  training_overlay.gd    Training box viewer: hurtboxes, pushboxes, hitboxes and projectile boxes
  ai_controller.gd       CPU opponent for Arcade, Versus CPU, Survival and Time Attack (difficulty-scaled)
  hud.gd                 Health bars, timer, round pips, super meters, combos, announcements, overlays
  projectile.gd          Special and super projectiles (four styles, multi-hit supers)
  fx.gd                  Hit sparks, dust, guard sparks and impact bursts
  stage.gd               Stage backgrounds, animated details and crowd
assets/
  intro/                 01_forged.jpg ... 05_arena.jpg (story cutscene stills)
  backgrounds/           harbor.jpg, temple.jpg, colosseum.jpg
  ui/                    title_keyart.jpg
  portraits/             kaito.jpg, titan.jpg, reina.jpg, volt.jpg
  fighters/kaito/        kaito_sheet.png (atlas), kaito_frames.tres (SpriteFrames), kaito_manifest.json
  fighters/titan/        titan_sheet.png (atlas), titan_frames.tres (SpriteFrames), titan_manifest.json
  fighters/volt/         volt_sheet.png (atlas), volt_frames.tres (SpriteFrames), volt_manifest.json
  fonts/                 Bangers, Russo One, Press Start 2P (+ OFL license files)
  audio/music/           intro, menu, select, harbor, temple, colosseum, victory, defeat (.ogg)
  audio/sfx/             22 synthesized effects (.wav)
```

### Where to change things

- **Fighter stats, new attacks, specials, supers, stage data**: `scripts/game_data.gd`.
- **Arcade difficulty, ladder, opponents, stages per bout**: `GameState.ARCADE_DIFFICULTY` (the EASY, NORMAL
  and HARD skill tables), `ARCADE_LADDERS`, `ARCADE_STAGES`, `ARCADE_BOUT_NAMES` in `autoload/game_state.gd`.
  `VERSUS_CPU_DIFFICULTY`, `TIME_ATTACK_SKILL`, `TIME_ATTACK_BOUTS` and the `SURVIVAL_*` score, skill and heal
  constants live in the same file; saved best records go to `user://records.cfg`.
- **Story intro pages**: the images, titles and text are in `PAGES` at the top of `scripts/intro_cutscene.gd`;
  the timing constants (`OPEN_TIME`, `ROLL_TIME`, `PAGE_HOLD`, `LAST_PAGE_HOLD`) and the page-skip and
  skip-all controls are in the same script. Put new stills in `assets/intro/`. The cutscene's song is
  `assets/audio/music/intro.ogg` (selected by `MUSIC_TRACK`); the menu and stage music tracks live in the
  same folder. `tools/make_audio.py` rebuilds the menu, select, harbor, temple and sting tracks, but it does
  not rebuild `intro.ogg` or `colosseum.ogg`.
- **Round count / timer / meter cap**: `ROUNDS_TO_WIN`, `ROUND_TIME`, `METER_MAX` in `scripts/game_data.gd`.
- **Dash**: double-tap detection and buffering in `scripts/battle.gd` (`DASH_TAP_WINDOW`, `_track_dash_taps`,
  `_dash_input_allowed`); dash speed, duration and the once-per-jump air dash in `scripts/fighter.gd`
  (`DASH_FWD_TIME`, `DASH_BACK_TIME`, `DASH_FWD_SPEED_MULT`, `DASH_BACK_SPEED_MULT`, `AIR_DASH_TIME`,
  `AIR_DASH_SPEED_MULT`, `_start_dash`, `_update_dash`, `ground_dash_distance`). CPU dash use
  (`DASH_FWD_CHANCE_LOW/HIGH`, `DASH_BACK_CHANCE_LOW/HIGH`, `DASH_FWD_MIN_DIST`, `DASH_COOLDOWN`,
  `_emit_dash`, `_has_back_room`) is in `scripts/ai_controller.gd`.
- **Settings**: defaults and the saved file paths (`SETTINGS_PATH`, `RECORDS_PATH`) are in `autoload/game_state.gd`
  (`load_settings`, `save_settings`, `reset_settings`); the Music and SFX buses and `apply_volume_settings()` are in
  `autoload/audio_director.gd`; the panel rows, labels and layout are in `scripts/main_menu.gd` (`SETTING_ROWS`).
  The screen-shake switch is read in `scripts/battle.gd` (`add_shake`, `_update_shake`); the intro skip check is in
  `scripts/intro_cutscene.gd` (`_ready`, `_finish`).
- **Training practice room**: `GameState.training_dummy_for()` in `autoload/game_state.gd` picks the
  dummy fighter. `TRAINING_DUMMY_OPTIONS`, `TRAINING_CPU_SKILL`, the training hotkeys and the pause options page,
  and `_training_upkeep()` (dummy heal rate, player meter refill rate, frozen timer) live in `scripts/battle.gd`;
  `scripts/training_overlay.gd` draws the hitbox view and the HUD panels live in `scripts/hud.gd`.
- **Character look**: for Kaito, Titan and Volt, the frames in `assets/fighters/<id>/<id>_sheet.png` (480x400
  cells, feet anchor at 170,386) described by `<id>_manifest.json` and compiled into `<id>_frames.tres` by
  `tools/build_kaito_frames.gd` / `tools/build_titan_frames.gd` / `tools/build_volt_frames.gd`.
  `tools/make_sprites.py` is one shared builder for every character: it reads the per-character config
  (`tools/sprite_configs/kaito.py`, `tools/sprite_configs/titan.py`, `tools/sprite_configs/volt.py`) and
  rebuilds the atlas from raw strips
  (`python3 tools/make_sprites.py tools/sprite_configs/<id>.py`). The raw strips and synthesized audio
  masters used by the build helpers (`tools/make_audio.py` as well) live in the local `.tools/` folder and
  are not tracked in Git; the ready-made sheets, `*_frames.tres` and audio in `assets/` work as they are.
  Those build tools are development helpers and are not part of the release zip. Animation names, frame rate and
  loop flags live in that manifest. The full step-by-step recipe (raw art rules, cutout, animation scenarios,
  checks and a checklist for the next character) is in `docs/SPRITE_BUILD_GUIDE.md` (also in the release zip with the rest of `docs/`).
  `tools/make_proof_sheet.py`, `tools/make_titan_proof_sheet.py` and `tools/make_volt_proof_sheet.py` rebuild
  `tests/kaito_proof_sheet.png`, `tests/titan_proof_sheet.png` and `tests/volt_proof_sheet.png` from the GUI test
  screenshots, `tools/make_titan_super_live_sheet.py` rebuilds `tests/titan_super_live_sheet.png` from the live
  super capture, and `tools/make_zip.py` rebuilds the release zip from the shipped game files plus `docs/`.
  For Reina: color palette,
  proportions and rig drawing in `scripts/game_data.gd` + `scripts/fighter_visual.gd`.
- **New stage**: add an entry to `GameData.STAGES` in `scripts/game_data.gd` with explicit fields:
  `background` (a `res://` path to a 1280x720 image in `assets/backgrounds/`), `music` (the base name of an
  `.ogg` in `assets/audio/music/`) and `ambient`. `scripts/stage.gd` draws harbor overlays for
  `ambient == "harbor"`, temple overlays for `"temple"` and colosseum overlays for every other value, so add
  a drawing branch there for a distinct new arena. The arena select overlay in `scripts/character_select.gd`
  (`_stage_rect`) fits three cards in one row; wrap or resize the cards if you add a fourth stage.

Fight controls are read from key constants in `scripts/battle.gd` (`P1_ACTIONS`, `P2_ACTIONS`, `PAD_ACTIONS`).
Menu, pause and result-screen keys are handled separately in `scripts/main_menu.gd`, `scripts/character_select.gd`
and `_overlay_input()` in `scripts/battle.gd`; the on-screen hints live in `scripts/hud.gd`, `scripts/ui_kit.gd`
and the menu scripts, so update those too if you remap menu keys.

---

## 7. Credits and licenses

- **Game design, code and procedural art**: created for this project (original game, not affiliated with any
  existing fighting-game franchise).
- **Key art, stage backgrounds, character portraits, story intro stills and Kaito, Titan and Volt sprite art**: AI-generated illustrations and
  sprite sheets made specifically for this project, then cut out, aligned and packed (`assets/backgrounds`,
  `assets/ui`, `assets/portraits`, `assets/intro`, `assets/fighters/kaito`, `assets/fighters/titan`,
  `assets/fighters/volt`).
- **Fonts**: *Bangers*, *Russo One* and *Press Start 2P*, all under the SIL Open Font License 1.1.
  License texts are included in `assets/fonts/OFL-*.txt`.
- **Music and sound effects**: synthesized for this project, except the intro theme (`intro.ogg`) and the
  Astral Colosseum battle theme (`colosseum.ogg`), which were AI-generated for this project; free to use with
  the project.
- **Engine**: Godot Engine 4.8 (MIT license, not included in this archive; download it from godotengine.org).

You can use, edit and extend this project for your own games.
