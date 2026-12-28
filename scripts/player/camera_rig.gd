extends Node3D
## Third-person camera that swings round behind you as you move.

const MOUSE_SPEED := 0.003
const STICK_SPEED := 2.5
const AUTO_ROTATE := true # Change to false to turn auto-rotate off.
const AUTO_SPEED := 1.4
const AUTO_DELAY := 1.5 # Seconds to wait after you move the camera yourself.

var _arm: SpringArm3D
var _idle := AUTO_DELAY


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
	_idle = 0.0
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

	_idle += delta
	var body := get_parent() as CharacterBody3D
	if not AUTO_ROTATE or body == null or _idle < AUTO_DELAY:
		return
	var moving := Vector2(body.velocity.x, body.velocity.z)
	if moving.length() < 1.0:
		return
	var behind := atan2(-moving.x, -moving.y)
	# Follow strongly when walking forward, gently when walking sideways,
	# and not at all when walking towards the camera.
	var difference := angle_difference(rotation.y, behind)
	if absf(difference) < 1.8:
		var strength := 0.25 + 0.75 * maxf(cos(difference), 0.0)
		rotation.y = lerp_angle(rotation.y, behind, AUTO_SPEED * strength * delta)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		turn(event.relative * MOUSE_SPEED)
