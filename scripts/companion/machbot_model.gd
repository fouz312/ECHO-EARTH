extends Node3D
## MACHBOT model controller for ECHO EARTH.
## Save as: res://scripts/companion/machbot_model.gd
## MACHBOT faces +Z. Its position is the ground point between its feet.

const FOLDER := "res://assets/models/robots/machbot/"
const STATES: Array[String] = ["base", "shield", "engineering", "energy",
		"enhanced", "damaged", "upgraded"]
const WALK_SPEED := 1.12  # metres per second that matches the walk animation

@export var state: String = "base"

var expression := "neutral"
var action := "idle"
var _model: Node3D
var _blink_time := 3.0


func _ready() -> void:
	set_state(state)


## Example: machbot.set_state("upgraded")
func set_state(new_state: String) -> void:
	if not STATES.has(new_state):
		push_warning("Unknown MACHBOT state: " + new_state)
		return
	var file := "machbot_%s.glb" % new_state
	var scene := load(FOLDER + file) as PackedScene
	if scene == null:
		push_error("Missing MACHBOT model: " + FOLDER + file)
		return
	if _model:
		_model.queue_free()
	state = new_state
	_model = scene.instantiate()
	add_child(_model)
	play_action(action)
	set_expression("sad" if state == "damaged" else "neutral")


## Choose: idle, walk, guard. For walk, pass how fast MACHBOT is moving.
func play_action(new_action: String, move_speed: float = WALK_SPEED) -> void:
	if _model == null:
		return
	var player := _model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if player == null or not player.has_animation(new_action):
		push_warning("Unknown MACHBOT action: " + new_action)
		return
	action = new_action
	player.get_animation(new_action).loop_mode = Animation.LOOP_LINEAR
	player.speed_scale = move_speed / WALK_SPEED if new_action == "walk" else 1.0
	if player.current_animation != new_action:
		player.play(new_action, 0.25)


## Choose: neutral, happy, surprised, sad, angry
func set_expression(new_expression: String) -> void:
	expression = new_expression
	_set_eye(expression)


## Upgraded state only: UpgradeEmitter, UpgradeMast, UpgradeCellsL, UpgradeCellsR
func set_upgrade(part_name: String, shown: bool) -> void:
	if _model == null:
		return
	var part := _model.find_child(part_name, true, false) as Node3D
	if part:
		part.visible = shown


func _process(delta: float) -> void:
	_blink_time -= delta
	if _blink_time <= -0.12:
		_set_eye(expression)
		_blink_time = randf_range(2.5, 5.0)
	elif _blink_time <= 0.0:
		_set_eye("blink")


func _set_eye(shape: String) -> void:
	if _model == null:
		return
	var eye := _model.find_child("Eye", true, false) as MeshInstance3D
	if eye == null:
		return
	for i in eye.get_blend_shape_count():
		var matches := String(eye.mesh.get_blend_shape_name(i)) == shape
		eye.set_blend_shape_value(i, 1.0 if matches else 0.0)
