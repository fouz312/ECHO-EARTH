extends Node3D
## Third-person camera. A SpringArm stops it passing through walls.

const MOUSE_SPEED := 0.003
const STICK_SPEED := 2.5

var _arm: SpringArm3D


func _ready() -> void:
	position.y = 1.5
	rotation.x = -0.3
	_arm = SpringArm3D.new()
	_arm.spring_length = 6.0
	_arm.margin = 0.3
	add_child(_arm)
	var camera := Camera3D.new()
	_arm.add_child(camera)
	camera.make_current()


func ignore_body(body: CollisionObject3D) -> void:
	_arm.add_excluded_object(body.get_rid())


func turn(amount: Vector2) -> void:
	amount *= GameSettings.sensitivity
	if GameSettings.invert_y:
		amount.y = -amount.y
	rotation.y -= amount.x
	rotation.x = clampf(rotation.x - amount.y, -1.2, 0.4)


func _process(delta: float) -> void:
	# Right stick on a game controller.
	var stick := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y))
	if stick.length() > 0.2:
		turn(stick * STICK_SPEED * delta)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		turn(event.relative * MOUSE_SPEED)
