extends Node3D
## ORBIT model switcher for ECHO EARTH.
## Save as: res://scripts/companion/orbit_model.gd
## ORBIT faces +Z (the front of the model). Its centre is the energy core.

const FOLDER := "res://assets/models/robots/orbit/"
const STATES: Array[String] = ["base", "scan", "flight", "shield", "repair",
		"portal", "overdrive", "damaged", "upgraded"]

@export var state: String = "base"

var expression := "neutral"
var _model: Node3D
var _blink_time := 3.0


func _ready() -> void:
	set_state(state)


## Example: orbit.set_state("flight")
func set_state(new_state: String) -> void:
	if not STATES.has(new_state):
		push_warning("Unknown ORBIT state: " + new_state)
		return
	var file := "orbit_%s.glb" % new_state
	var scene := load(FOLDER + file) as PackedScene
	if scene == null:
		push_error("Missing ORBIT model: " + FOLDER + file)
		return
	if _model:
		_model.queue_free()
	state = new_state
	_model = scene.instantiate()
	add_child(_model)
	_play_idle()
	set_expression("sad" if state == "damaged" else "neutral")


## Choose: neutral, happy, surprised, sad, angry
func set_expression(new_expression: String) -> void:
	expression = new_expression
	_set_eyes(expression)


func _process(delta: float) -> void:
	_blink_time -= delta
	if _blink_time <= -0.12:
		_set_eyes(expression)
		_blink_time = randf_range(2.5, 5.0)
	elif _blink_time <= 0.0:
		_set_eyes("blink")


func _set_eyes(shape: String) -> void:
	if _model == null:
		return
	for eye in _model.find_children("Eye*", "MeshInstance3D", true, false):
		for i in eye.get_blend_shape_count():
			var matches := String(eye.mesh.get_blend_shape_name(i)) == shape
			eye.set_blend_shape_value(i, 1.0 if matches else 0.0)


func _play_idle() -> void:
	var player := _model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if player and player.has_animation("idle"):
		player.get_animation("idle").loop_mode = Animation.LOOP_LINEAR
		player.play("idle")
