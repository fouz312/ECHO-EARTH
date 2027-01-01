extends Node3D
## Your explorer model, with idle, walk, run and jump animations.

const EchoAssets := preload("res://scripts/echo_assets.gd")
const MODEL := "player_explorer_outfit" # Try "player_spacesuit" too.

var _model: Node3D
var _current := "idle"


func _ready() -> void:
	_model = EchoAssets.spawn(MODEL)
	_model.rotation.y = PI # The models face the other way to the game.
	add_child(_model)


func animate(_delta: float, speed: float, on_floor: bool) -> void:
	var wanted := "idle"
	if not on_floor:
		wanted = "jump"
	elif speed > 7.0:
		wanted = "run"
	elif speed > 0.3:
		wanted = "walk"
	if wanted != _current:
		_current = wanted
		EchoAssets.play(_model, wanted, wanted != "jump")
