extends Node
## Boot scene for the windowed playtest (adds a persistent driver to the root).


func _ready() -> void:
	var d: Node = load("res://tests/playtest.gd").new()
	d.name = "PlaytestDriver"
	get_tree().root.add_child.call_deferred(d)
