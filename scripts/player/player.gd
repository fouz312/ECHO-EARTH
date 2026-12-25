extends CharacterBody3D
## Walking, sprinting and jumping for keyboard and touch.

const CameraRig := preload("res://scripts/player/camera_rig.gd")
const TouchControls := preload("res://scripts/player/touch_controls.gd")

const WALK_SPEED := 5.0
const SPRINT_SPEED := 9.0
const JUMP_SPEED := 8.0
const GRAVITY := 20.0

var _rig: CameraRig
var _model: Node3D
var _touch: TouchControls
var _start: Vector3
var _save_timer := 0.0


func _ready() -> void:
	_start = position
	_build_body()

	_rig = CameraRig.new()
	add_child(_rig)
	_rig.ignore_body(self)

	var data := SaveManager.load_game()
	if not data.is_empty():
		position = Vector3(data.x, data.y, data.z)
		_rig.rotation.y = data.yaw

	if DisplayServer.is_touchscreen_available():
		var layer := CanvasLayer.new()
		add_child(layer)
		_touch = TouchControls.new()
		_touch.look.connect(_rig.turn)
		_touch.menu_pressed.connect(_open_menu)
		layer.add_child(_touch)
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _exit_tree() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _physics_process(delta: float) -> void:
	var move := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var sprinting := Input.is_action_pressed("sprint")
	var jumping := Input.is_action_just_pressed("jump")

	if _touch:
		if _touch.move != Vector2.ZERO:
			move = _touch.move
		sprinting = sprinting or _touch.sprinting
		jumping = _touch.take_jump() or jumping

	# Move relative to where the camera is looking.
	var direction := Vector3(move.x, 0, move.y).rotated(Vector3.UP, _rig.rotation.y)
	var speed := SPRINT_SPEED if sprinting else WALK_SPEED
	velocity.x = direction.x * speed
	velocity.z = direction.z * speed

	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	elif jumping:
		velocity.y = JUMP_SPEED

	move_and_slide()

	# Autosave every 5 seconds while standing safely on something.
	_save_timer += delta
	if _save_timer > 5.0 and is_on_floor():
		save_now()

	if direction.length() > 0.1:
		var facing := atan2(-direction.x, -direction.z)
		_model.rotation.y = lerp_angle(_model.rotation.y, facing, 12.0 * delta)

	# Fallen off the world: go back to the start.
	if position.y < -20.0:
		position = _start
		velocity = Vector3.ZERO


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		_open_menu()


func save_now() -> void:
	_save_timer = 0.0
	SaveManager.save_game(position, _rig.rotation.y)


func _notification(what: int) -> void:
	# Save when the app is closed, backed out of or sent to the background.
	if _rig and what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_WM_GO_BACK_REQUEST]:
		save_now()


func _open_menu() -> void:
	save_now()
	get_tree().change_scene_to_file.call_deferred("res://scenes/main_menu.tscn")


func _build_body() -> void:
	var shape := CapsuleShape3D.new()
	shape.radius = 0.4
	shape.height = 1.8
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = 0.9
	add_child(collision)

	_model = Node3D.new()
	add_child(_model)

	var suit := CapsuleMesh.new()
	suit.radius = 0.4
	suit.height = 1.8
	_add_part(suit, Color("e8743b"), Vector3(0, 0.9, 0))

	var visor := BoxMesh.new()
	visor.size = Vector3(0.45, 0.2, 0.2)
	_add_part(visor, Color("6fe7ff"), Vector3(0, 1.45, -0.35))

	var pack := BoxMesh.new()
	pack.size = Vector3(0.5, 0.6, 0.25)
	_add_part(pack, Color("39405a"), Vector3(0, 1.0, 0.45))


func _add_part(mesh: PrimitiveMesh, color: Color, offset: Vector3) -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	mesh.material = material
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.position = offset
	_model.add_child(part)
