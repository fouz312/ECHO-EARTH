extends Node3D
## DRIFTER-01, using your ship model.

const EchoAssets := preload("res://scripts/echo_assets.gd")

var _gear: Node3D


func _ready() -> void:
	var model := EchoAssets.spawn("drifter_01_exterior", false)
	model.rotation.y = PI # The models face the other way to the game.
	model.position.y = -1.7 # The model's base sits on the ground.
	add_child(model)
	_gear = model.find_child("LandingGear*", true, false) as Node3D


func _process(_delta: float) -> void:
	# Fold the landing gear away in flight.
	if _gear:
		_gear.visible = not get_parent().flying
