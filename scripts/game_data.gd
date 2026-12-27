class_name GameData
extends RefCounted
## Central design data for Neon Rivals: fighters, stages, attacks and tuning.

# ---- Fonts & screen constants -------------------------------------------------
const FONT_DISPLAY := preload("res://assets/fonts/Bangers-Regular.ttf")
const FONT_UI := preload("res://assets/fonts/RussoOne-Regular.ttf")
const FONT_PIXEL := preload("res://assets/fonts/PressStart2P-Regular.ttf")

const VIEW_W := 1280.0
const VIEW_H := 720.0
const GROUND_Y := 620.0
const ARENA_LEFT := 150.0
const ARENA_RIGHT := 1130.0
const START_X_OFFSET := 190.0
const ROUNDS_TO_WIN := 2
const ROUND_TIME := 99
const METER_MAX := 100.0
const GRAVITY := 2050.0

# ---- Shared palette -----------------------------------------------------------
const COL_BG_DARK := Color("0d1024")
const COL_PANEL := Color("141a36")
const COL_PANEL_LIGHT := Color("222b55")
const COL_INK := Color("100d1c")
const COL_GOLD := Color("ffd23f")
const COL_ORANGE := Color("ff8a1f")
const COL_RED := Color("ff3d4d")
const COL_CYAN := Color("4de8f0")
const COL_BLUE := Color("2f7dff")
const COL_MAGENTA := Color("ff3d9a")
const COL_CREAM := Color("fff3d6")
const COL_MUTED := Color("a8b3d6")
const COL_GREEN := Color("65f08a")

# ---- Fighters -----------------------------------------------------------------
const CHARACTERS := [
	{
		"id": "kaito", "name": "KAITO", "title": "THE RISING SUN", "archetype": "BALANCED",
		"country": "JAPAN", "portrait": "res://assets/portraits/kaito.jpg",
		"color": Color("ff7a1a"), "color2": Color("ffd23f"), "effect": Color("ff8a1f"), "effect2": Color("ffe45c"),
		"aura_color": Color("ffb02e"), "aura_color2": Color("fff1a8"),
		"health": 100.0, "walk_f": 255.0, "walk_b": 205.0, "jump_v": 805.0, "jump_x": 290.0,
		"power": 1.0, "bulk": 1.0, "height_scale": 1.0, "atk_speed": 1.0, "reach": 1.0,
		"push_w": 34.0, "hurt_w": 64.0, "hurt_h": 322.0, "hurt_crouch_h": 262.0,
		"stats": [3, 3, 3, 3],
		"special": {"name": "SUNFIRE", "motion": "↓ ↘ → + ATTACK", "desc": "A blazing orb of focused ki."},
		"dp": {"name": "RISING FANG", "motion": "→ ↓ ↘ + ATTACK", "desc": "A rising, invincible dragon uppercut."},
		"super": {"name": "SOLAR FLARE", "motion": "SUPER (full meter)", "desc": "A giant sun that burns through six hits."},
		"bio": "A wandering karate champion fighting to relight the lanterns of his old harbor dojo.",
		"win_quote": "The sun always rises."
	},
	{
		"id": "titan", "name": "TITAN", "title": "THE HUMAN MOUNTAIN", "archetype": "POWER",
		"country": "SAMOA", "portrait": "res://assets/portraits/titan.jpg",
		"color": Color("19c7c0"), "color2": Color("ffd23f"), "effect": Color("2fe6d8"), "effect2": Color("ffd23f"),
		"aura_color": Color("2fe6d8"), "aura_color2": Color("d6fff8"),
		"health": 112.0, "walk_f": 190.0, "walk_b": 160.0, "jump_v": 720.0, "jump_x": 235.0,
		"power": 1.16, "bulk": 1.26, "height_scale": 1.07, "atk_speed": 0.92, "reach": 1.08,
		"push_w": 46.0, "hurt_w": 84.0, "hurt_h": 345.0, "hurt_crouch_h": 282.0,
		"stats": [5, 1, 3, 5],
		"special": {"name": "ATLAS QUAKE", "motion": "↓ ↘ → + ATTACK", "desc": "A rolling shockwave that hugs the ground."},
		"dp": {"name": "MOUNTAIN BREAKER", "motion": "→ ↓ ↘ + ATTACK", "desc": "An armored rising hammer blow."},
		"super": {"name": "TECTONIC BREAKER", "motion": "SUPER (full meter)", "desc": "Shatter the earth with five crushing tremors."},
		"bio": "A gentle giant from the islands who wrestles storms for fun and protects the harbor's night market.",
		"win_quote": "The mountain does not move."
	},
	{
		"id": "reina", "name": "REINA", "title": "THE CRIMSON VALKYRIE", "archetype": "SPEED",
		"country": "VALHALLA", "portrait": "res://assets/portraits/reina.jpg",
		"color": Color("ff3b5c"), "color2": Color("8fe8ff"), "effect": Color("ff3b5c"), "effect2": Color("a6edff"),
		"aura_color": Color("ff425a"), "aura_color2": Color("c8f4ff"),
		"health": 92.0, "walk_f": 292.0, "walk_b": 238.0, "jump_v": 865.0, "jump_x": 320.0,
		"power": 0.89, "bulk": 0.86, "height_scale": 0.95, "atk_speed": 1.12, "reach": 1.03,
		"push_w": 31.0, "hurt_w": 56.0, "hurt_h": 305.0, "hurt_crouch_h": 248.0,
		"stats": [2, 5, 3, 2],
		"special": {"name": "RUNIC GALE", "motion": "↓ ↘ → + ATTACK", "desc": "A razor-fast wind blade cut with frost runes."},
		"dp": {"name": "VALKYRIE RISE", "motion": "→ ↓ ↘ + ATTACK", "desc": "A wing-bright spiral kick that lifts her skyward."},
		"super": {"name": "RAGNAROK TEMPEST", "motion": "SUPER (full meter)", "desc": "A seven-hit hurricane of crimson wind and frost."},
		"bio": "A proven shield-maiden from a Valhalla beyond the rifts, seeking the one battle worthy of her saga.",
		"win_quote": "Your saga ends here."
	},
	{
		"id": "volt", "name": "VOLT", "title": "THE LIVE WIRE", "archetype": "RUSHDOWN",
		"country": "USA", "portrait": "res://assets/portraits/volt.jpg",
		"color": Color("ffd21f"), "color2": Color("4fd8ff"), "effect": Color("ffe14a"), "effect2": Color("65e8ff"),
		"aura_color": Color("ffe14a"), "aura_color2": Color("8fefff"),
		"health": 96.0, "walk_f": 270.0, "walk_b": 222.0, "jump_v": 835.0, "jump_x": 300.0,
		"power": 0.94, "bulk": 0.97, "height_scale": 1.0, "atk_speed": 1.06, "reach": 1.0,
		"push_w": 36.0, "hurt_w": 64.0, "hurt_h": 318.0, "hurt_crouch_h": 256.0,
		"stats": [3, 4, 4, 2],
		"special": {"name": "ARC BOLT", "motion": "↓ ↘ → + ATTACK", "desc": "A crackling bolt of lightning that flies straight."},
		"dp": {"name": "THUNDER UPPERCUT", "motion": "→ ↓ ↘ + ATTACK", "desc": "A live-wire uppercut that shocks on the way up."},
		"super": {"name": "THUNDER CHAIN", "motion": "SUPER (full meter)", "desc": "A chained storm front that strikes six times."},
		"bio": "A street-show kickboxer with a million-volt grin, chasing the title bout he was told he would never reach.",
		"win_quote": "Now that's what I call a bright idea."
	}
]

const STAT_LABELS := ["POWER", "SPEED", "RANGE", "DEFENSE"]

const STAGES := [
	{
		"id": "harbor", "name": "NEON HARBOR", "subtitle": "PIER 9 · MIDNIGHT",
		"background": "res://assets/backgrounds/harbor.jpg", "music": "harbor", "ambient": "harbor",
		"accent": Color("ffbf3f"), "accent2": Color("4de8f0")
	},
	{
		"id": "temple", "name": "CRIMSON TEMPLE", "subtitle": "HOSHIZORA SHRINE · SUNSET",
		"background": "res://assets/backgrounds/temple.jpg", "music": "temple", "ambient": "temple",
		"accent": Color("ffb54a"), "accent2": Color("ff5e7a")
	},
	{
		"id": "colosseum", "name": "ASTRAL COLOSSEUM", "subtitle": "RING OF THE GODS · STARLIGHT",
		"background": "res://assets/backgrounds/colosseum.jpg", "music": "colosseum", "ambient": "colosseum",
		"accent": Color("ffd35a"), "accent2": Color("56f0f5")
	}
]

# ---- Normals, specials and supers --------------------------------------------
# box = [x_forward, y_from_feet, width, height] in a fighter's local space.
const ATTACKS := {
	"lp": {
		"label": "Light Punch", "startup": 0.07, "active": 0.06, "recovery": 0.13,
		"dmg": 5.0, "hitstun": 0.45, "blockstun": 0.20, "push_hit": 95.0, "push_block": 72.0,
		"hit_level": "mid", "box": [50.0, -258.0, 100.0, 48.0], "chip": 0.0,
		"meter_gain": 5.0, "sfx": "hit_l", "whoosh": "whoosh_l", "anim": "jab", "heavy": false,
		"knockdown": false, "air": false
	},
	"hp": {
		"label": "Heavy Punch", "startup": 0.15, "active": 0.08, "recovery": 0.27,
		"dmg": 11.0, "hitstun": 0.34, "blockstun": 0.19, "push_hit": 210.0, "push_block": 145.0,
		"hit_level": "mid", "box": [56.0, -264.0, 128.0, 58.0], "chip": 0.0,
		"meter_gain": 9.0, "sfx": "hit_h", "whoosh": "whoosh_h", "anim": "straight", "heavy": true,
		"knockdown": false, "air": false
	},
	"lk": {
		"label": "Light Kick", "startup": 0.10, "active": 0.07, "recovery": 0.18,
		"dmg": 6.0, "hitstun": 0.43, "blockstun": 0.20, "push_hit": 110.0, "push_block": 80.0,
		"hit_level": "mid", "box": [54.0, -192.0, 120.0, 50.0], "chip": 0.0,
		"meter_gain": 5.0, "sfx": "hit_l", "whoosh": "whoosh_l", "anim": "lk", "heavy": false,
		"knockdown": false, "air": false
	},
	"hk": {
		"label": "Heavy Kick", "startup": 0.19, "active": 0.09, "recovery": 0.32,
		"dmg": 13.0, "hitstun": 0.40, "blockstun": 0.22, "push_hit": 270.0, "push_block": 185.0,
		"hit_level": "mid", "box": [58.0, -272.0, 136.0, 70.0], "chip": 0.0,
		"meter_gain": 10.0, "sfx": "hit_h", "whoosh": "whoosh_h", "anim": "hk", "heavy": true,
		"knockdown": true, "air": false
	},
	"clp": {
		"label": "Crouch Jab", "startup": 0.06, "active": 0.06, "recovery": 0.13,
		"dmg": 4.0, "hitstun": 0.43, "blockstun": 0.18, "push_hit": 80.0, "push_block": 60.0,
		"hit_level": "mid", "box": [48.0, -210.0, 102.0, 46.0], "chip": 0.0,
		"meter_gain": 4.0, "sfx": "hit_l", "whoosh": "whoosh_l", "anim": "clp", "heavy": false,
		"knockdown": false, "air": false, "crouch": true
	},
	"chp": {
		"label": "Crouch Uppercut", "startup": 0.14, "active": 0.10, "recovery": 0.30,
		"dmg": 10.0, "hitstun": 0.38, "blockstun": 0.19, "push_hit": 150.0, "push_block": 100.0,
		"hit_level": "mid", "box": [42.0, -290.0, 102.0, 190.0], "chip": 0.0,
		"meter_gain": 9.0, "sfx": "hit_h", "whoosh": "whoosh_h", "anim": "chp", "heavy": true,
		"knockdown": false, "air": false, "crouch": true
	},
	"clk": {
		"label": "Low Kick", "startup": 0.09, "active": 0.07, "recovery": 0.17,
		"dmg": 5.0, "hitstun": 0.24, "blockstun": 0.13, "push_hit": 85.0, "push_block": 60.0,
		"hit_level": "low", "box": [46.0, -118.0, 116.0, 56.0], "chip": 0.0,
		"meter_gain": 4.0, "sfx": "hit_l", "whoosh": "whoosh_l", "anim": "clk", "heavy": false,
		"knockdown": false, "air": false, "crouch": true
	},
	"chk": {
		"label": "Sweep", "startup": 0.18, "active": 0.09, "recovery": 0.34,
		"dmg": 12.0, "hitstun": 0.42, "blockstun": 0.22, "push_hit": 190.0, "push_block": 120.0,
		"hit_level": "low", "box": [42.0, -98.0, 166.0, 50.0], "chip": 0.0,
		"meter_gain": 10.0, "sfx": "hit_h", "whoosh": "whoosh_h", "anim": "chk", "heavy": true,
		"knockdown": true, "air": false, "crouch": true
	},
	"alp": {
		"label": "Air Jab", "startup": 0.07, "active": 0.12, "recovery": 0.10,
		"dmg": 6.0, "hitstun": 0.40, "blockstun": 0.20, "push_hit": 80.0, "push_block": 65.0,
		"hit_level": "overhead", "box": [46.0, -190.0, 108.0, 100.0], "chip": 0.0,
		"meter_gain": 6.0, "sfx": "hit_l", "whoosh": "whoosh_l", "anim": "alp", "heavy": false,
		"knockdown": false, "air": true
	},
	"ahp": {
		"label": "Air Punch", "startup": 0.11, "active": 0.14, "recovery": 0.12,
		"dmg": 11.0, "hitstun": 0.34, "blockstun": 0.2, "push_hit": 130.0, "push_block": 95.0,
		"hit_level": "overhead", "box": [42.0, -196.0, 124.0, 112.0], "chip": 0.0,
		"meter_gain": 9.0, "sfx": "hit_h", "whoosh": "whoosh_h", "anim": "ahp", "heavy": true,
		"knockdown": false, "air": true
	},
	"alk": {
		"label": "Air Kick", "startup": 0.09, "active": 0.16, "recovery": 0.10,
		"dmg": 6.0, "hitstun": 0.40, "blockstun": 0.20, "push_hit": 80.0, "push_block": 65.0,
		"hit_level": "overhead", "box": [48.0, -158.0, 120.0, 90.0], "chip": 0.0,
		"meter_gain": 6.0, "sfx": "hit_l", "whoosh": "whoosh_l", "anim": "alk", "heavy": false,
		"knockdown": false, "air": true
	},
	"ahk": {
		"label": "Air Heavy Kick", "startup": 0.14, "active": 0.17, "recovery": 0.12,
		"dmg": 12.0, "hitstun": 0.38, "blockstun": 0.22, "push_hit": 170.0, "push_block": 115.0,
		"hit_level": "overhead", "box": [44.0, -178.0, 142.0, 106.0], "chip": 0.0,
		"meter_gain": 10.0, "sfx": "hit_h", "whoosh": "whoosh_h", "anim": "ahk", "heavy": true,
		"knockdown": true, "air": true
	}
}

# Signature special projectile tuning (single hit).
const SPECIALS := {
	"kaito": {"style": "sunfire", "startup_l": 0.18, "startup_h": 0.23, "recovery": 0.30, "speed_l": 520.0, "speed_h": 760.0, "dmg_l": 9.0, "dmg_h": 12.0, "size_l": [58.0, 52.0], "size_h": [78.0, 64.0], "chip_l": 1.5, "chip_h": 2.5, "height": 198.0, "sfx": "fireball"},
	"titan": {"style": "quake", "startup_l": 0.22, "startup_h": 0.27, "recovery": 0.34, "speed_l": 390.0, "speed_h": 520.0, "dmg_l": 10.0, "dmg_h": 13.0, "size_l": [76.0, 96.0], "size_h": [100.0, 120.0], "chip_l": 2.0, "chip_h": 3.0, "height": 62.0, "sfx": "fireball"},
	"reina": {"style": "gale", "startup_l": 0.14, "startup_h": 0.18, "recovery": 0.24, "speed_l": 690.0, "speed_h": 930.0, "dmg_l": 7.0, "dmg_h": 9.0, "size_l": [62.0, 50.0], "size_h": [78.0, 60.0], "chip_l": 1.0, "chip_h": 2.0, "height": 196.0, "sfx": "fireball"},
	"volt": {"style": "bolt", "startup_l": 0.16, "startup_h": 0.20, "recovery": 0.26, "speed_l": 610.0, "speed_h": 840.0, "dmg_l": 8.0, "dmg_h": 10.0, "size_l": [52.0, 54.0], "size_h": [66.0, 66.0], "chip_l": 1.5, "chip_h": 2.0, "height": 198.0, "sfx": "fireball"},
}

# Super projectile tuning (multi-hit, stays on contact until it burns out).
const SUPERS := {
	"kaito": {"style": "super_sunfire", "dmg": 5.5, "hits": 6, "speed": 460.0, "size": [150.0, 132.0], "height": 188.0, "cooldown": 0.13, "chip": 1.2},
	# Titan's four-frame super reaches its palm-blast pose at 75% of the 0.72s clip.
	# Startup 0.50 / atk_speed 0.92 = 0.543s and recovery 0.18 keep that 0.72s total,
	# so the quake spawns on the blast pose instead of during the charge poses.
	"titan": {"style": "super_quake", "dmg": 7.0, "hits": 5, "speed": 350.0, "size": [152.0, 226.0], "height": 112.0, "cooldown": 0.16, "chip": 1.5, "startup": 0.50, "recovery": 0.18},
	"reina": {"style": "super_gale", "dmg": 4.5, "hits": 7, "speed": 540.0, "size": [144.0, 112.0], "height": 190.0, "cooldown": 0.10, "chip": 1.0},
	"volt": {"style": "super_storm", "dmg": 5.2, "hits": 6, "speed": 480.0, "size": [150.0, 172.0], "height": 182.0, "cooldown": 0.12, "chip": 1.2},
}


static func get_char(id: String) -> Dictionary:
	for c in CHARACTERS:
		if c["id"] == id:
			return c
	return CHARACTERS[0]


static func get_char_index(id: String) -> int:
	for i in CHARACTERS.size():
		if CHARACTERS[i]["id"] == id:
			return i
	return 0


static func aura_colors(data: Dictionary) -> Array:
	# Full-meter aura colours for any character. Optional "aura_color" / "aura_color2"
	# keys in CHARACTERS tune the glow; without them it reuses the move effect colours,
	# so new fighters get the aura with no extra data.
	var primary: Color = data.get("aura_color", data.get("effect", Color("ffd23f")))
	var highlight: Color = data.get("aura_color2", data.get("effect2", Color("fff3d6")))
	return [primary, highlight]


static func get_stage(index: int) -> Dictionary:
	return STAGES[posmod(index, STAGES.size())]


static func get_attack(key: String) -> Dictionary:
	if ATTACKS.has(key):
		return ATTACKS[key]
	return ATTACKS["lp"]


static func make_projectile_attack(char_id: String, heavy: bool) -> Dictionary:
	var s: Dictionary = SPECIALS.get(char_id, SPECIALS["kaito"])
	var data := {
		"startup": s["startup_h"] if heavy else s["startup_l"],
		"recovery": s["recovery"],
		"dmg": s["dmg_h"] if heavy else s["dmg_l"],
		"chip": s["chip_h"] if heavy else s["chip_l"],
		"hitstun": 0.38,
		"blockstun": 0.23,
		"push_hit": 170.0 if heavy else 135.0,
		"push_block": 120.0 if heavy else 95.0,
		"hit_level": "mid",
		"meter_gain": 7.0,
		"knockdown": false,
		"heavy": heavy,
		"is_super": false,
		"sfx": "hit_h" if heavy else "hit_l",
		"whoosh": s["sfx"],
		"anim": "fireball",
		"style": s["style"],
		"speed": s["speed_h"] if heavy else s["speed_l"],
		"size": s["size_h"] if heavy else s["size_l"],
		"height": s["height"],
		"hits": 1,
		"cooldown": 0.0
	}
	return data


static func make_dp_attack(heavy: bool) -> Dictionary:
	return {
		"startup": 0.07,
		"active": 0.30,
		"recovery": 0.20,
		"dmg": 17.0 if heavy else 14.0,
		"chip": 2.0,
		"hitstun": 0.5,
		"blockstun": 0.26,
		"push_hit": 150.0,
		"push_block": 110.0,
		"hit_level": "mid",
		"meter_gain": 10.0,
		"knockdown": true,
		"heavy": true,
		"is_super": false,
		"sfx": "hit_h",
		"whoosh": "dp",
		"anim": "dp",
		"box": [0.0, -356.0, 132.0, 250.0]
	}


static func make_super_attack(char_id: String) -> Dictionary:
	var s: Dictionary = SUPERS.get(char_id, SUPERS["kaito"])
	return {
		"startup": float(s.get("startup", 0.28)),
		"recovery": float(s.get("recovery", 0.42)),
		"dmg": s["dmg"],
		"chip": s["chip"],
		"hitstun": 0.42,
		"blockstun": 0.2,
		"push_hit": 120.0,
		"push_block": 80.0,
		"hit_level": "mid",
		"meter_gain": 0.0,
		"knockdown": true,
		"heavy": true,
		"is_super": true,
		"sfx": "hit_h",
		"whoosh": "fireball",
		"anim": "super",
		"style": s["style"],
		"speed": s["speed"],
		"size": s["size"],
		"height": s["height"],
		"hits": s["hits"],
		"cooldown": s["cooldown"]
	}
