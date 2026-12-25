extends Node
## Boot scene for the end-to-end scene-transition test (adds a persistent driver).


func _ready() -> void:
	var d: Node = load("res://tests/e2e_runner.gd").new()
	d.name = "E2EDriver"
	get_tree().root.add_child.call_deferred(d)
