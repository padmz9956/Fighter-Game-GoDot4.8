extends SceneTree
## Builds res://assets/fighters/kaito/kaito_frames.tres (SpriteFrames) from the
## atlas + manifest written by tools/make_sprites.py (config: tools/sprite_configs/kaito.py).
## Run: godot --headless --path . --script res://tools/build_kaito_frames.gd

const MANIFEST := "res://assets/fighters/kaito/kaito_manifest.json"
const SHEET := "res://assets/fighters/kaito/kaito_sheet.png"
const OUT := "res://assets/fighters/kaito/kaito_frames.tres"


func _init() -> void:
	if not FileAccess.file_exists(MANIFEST):
		push_error("manifest missing")
		quit(1)
		return
	var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(MANIFEST))
	var tex: Texture2D = load(SHEET)
	if tex == null:
		push_error("atlas texture missing (run --import first)")
		quit(1)
		return
	var cell: Array = manifest["cell"]
	var cw: float = float(cell[0])
	var ch: float = float(cell[1])
	var frames_def: Dictionary = manifest["frames"]
	var atlas_tex: Dictionary = {}
	for ref in frames_def.keys():
		var c: Array = frames_def[ref]
		var at := AtlasTexture.new()
		at.atlas = tex
		at.region = Rect2(float(c[0]) * cw, float(c[1]) * ch, cw, ch)
		at.filter_clip = true
		atlas_tex[ref] = at
	var sf := SpriteFrames.new()
	for old_name in sf.get_animation_names():
		sf.remove_animation(old_name)
	var anims: Dictionary = manifest["animations"]
	for name in anims.keys():
		var a: Dictionary = anims[name]
		sf.add_animation(str(name))
		sf.set_animation_speed(str(name), float(a["fps"]))
		sf.set_animation_loop(str(name), bool(a["loop"]))
		for ref in a["frames"]:
			if not atlas_tex.has(ref):
				push_error("unknown frame ref %s in %s" % [ref, name])
				quit(1)
				return
			sf.add_frame(str(name), atlas_tex[ref])
	var err := ResourceSaver.save(sf, OUT)
	if err != OK:
		push_error("save failed: %d" % err)
		quit(1)
		return
	print("saved %s: %d animations, %d atlas frames" % [OUT, sf.get_animation_names().size(), atlas_tex.size()])
	quit(0)
