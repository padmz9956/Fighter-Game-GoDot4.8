extends Node


func _ready() -> void:
	var d: Node = load("res://tests/gui_flow.gd").new()
	d.name = "FlowDriver"
	get_tree().root.add_child.call_deferred(d)
