extends Node3D


var bridge := preload("res://valley/bridge.gd").new()
var palace := preload("res://valley/palace.gd").new()

func build() -> void:
	add_child(bridge)
	add_child(palace)
	bridge.build()
	palace.build()
