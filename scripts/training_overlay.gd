class_name TrainingOverlay
extends Node2D
## Training-mode box viewer. Draws hurtboxes, pushboxes, active attack hitboxes and
## projectile hitboxes above the fighters while the hitbox toggle is on.

var battle = null


func _process(_delta: float) -> void:
	refresh()


func refresh() -> void:
	if battle == null:
		visible = false
		return
	var on: bool = str(battle.mode) == "training" and bool(battle.training_hitboxes) and float(battle.super_freeze) <= 0.0
	visible = on
	if visible:
		queue_redraw()


func boxes() -> Array:
	# Current boxes in world space: [{ "rect": Rect2, "kind": "hurt"/"push"/"hit"/"proj" }].
	var out: Array = []
	if battle == null or battle.p1 == null or battle.p2 == null:
		return out
	if str(battle.mode) != "training" or not bool(battle.training_hitboxes):
		return out
	for f in [battle.p1, battle.p2]:
		var hurt: Rect2 = f.get_hurtbox()
		if hurt.size.x > 0.1 and hurt.size.y > 0.1:
			out.append({"rect": hurt, "kind": "hurt"})
		var hw := float(f.data.get("push_w", 34.0))
		var ph := 190.0 * float(f.height_scale)
		out.append({"rect": Rect2(float(f.x) - hw, GameData.GROUND_Y - float(f.air_height) - ph, hw * 2.0, ph), "kind": "push"})
		var hit: Rect2 = f.get_active_hitbox()
		if hit.size.x > 0.1 and hit.size.y > 0.1:
			out.append({"rect": hit, "kind": "hit"})
	for proj in battle.projectiles:
		if proj == null or not is_instance_valid(proj) or not proj.alive:
			continue
		var pb: Rect2 = proj.get_hitbox()
		if pb.size.x > 0.1 and pb.size.y > 0.1:
			out.append({"rect": pb, "kind": "proj"})
	return out


func _draw() -> void:
	if battle == null or str(battle.mode) != "training" or not bool(battle.training_hitboxes):
		return
	for entry in boxes():
		var rect: Rect2 = entry["rect"]
		match str(entry["kind"]):
			"hurt":
				draw_rect(rect, Color(0.25, 1.0, 0.55, 0.14), true)
				draw_rect(rect, Color(0.35, 1.0, 0.62, 0.95), false, 2.0)
			"push":
				draw_rect(rect, Color(1.0, 1.0, 1.0, 0.05), true)
				draw_rect(rect, Color(1.0, 1.0, 1.0, 0.42), false, 1.5)
			"hit":
				draw_rect(rect, Color(1.0, 0.24, 0.24, 0.26), true)
				draw_rect(rect, Color(1.0, 0.36, 0.3, 1.0), false, 2.5)
			"proj":
				draw_rect(rect, Color(1.0, 0.35, 0.25, 0.22), true)
				draw_rect(rect, Color(1.0, 0.55, 0.3, 0.95), false, 2.0)
