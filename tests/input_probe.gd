extends SceneTree
func _initialize() -> void:
	var ev := InputEventKey.new()
	ev.keycode = KEY_D
	ev.physical_keycode = KEY_D
	ev.pressed = true
	Input.parse_input_event(ev)
	await process_frame
	print("[IN] after parse press: is_key_pressed(D)=", Input.is_key_pressed(KEY_D), " physical=", Input.is_physical_key_pressed(KEY_D))
	var ev2 := InputEventKey.new()
	ev2.keycode = KEY_D
	ev2.physical_keycode = KEY_D
	ev2.pressed = false
	Input.parse_input_event(ev2)
	await process_frame
	print("[IN] after parse release: is_key_pressed(D)=", Input.is_key_pressed(KEY_D))
	quit()
