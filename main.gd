extends Node
class_name Main

func _ready() -> void:
	newworld()


func newworld() -> void:
	Global.world = load("res://world.tscn").instantiate()
	add_child(Global.world)
	Global.world.generate()
