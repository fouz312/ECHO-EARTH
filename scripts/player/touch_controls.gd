extends Control
## Multi-touch: left half is the joystick, right half turns the camera.

signal look(amount: Vector2)
signal menu_pressed

const STICK_RANGE := 100.0
const LOOK_SPEED := 0.006
const BUTTON_SIZE := 70.0
const CYAN := Color("4de8ff")
const PURPLE := Color("9b6bff")

var move := Vector2.ZERO
var sprinting := false

var _jump_queued := false
var _stick_finger := -1
var _look_finger := -1
var _sprint_finger := -1
var _stick_origin := Vector2.ZERO
var _stick_position := Vector2.ZERO


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func take_jump() -> bool:
	var result := _jump_queued
	_jump_queued = false
	return result


func _jump_center() -> Vector2:
	return size - Vector2(130, 130)


func _sprint_center() -> Vector2:
	return size - Vector2(300, 100)


func _menu_center() -> Vector2:
	return Vector2(size.x - 90, 80)


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			_press(event.index, event.position)
		else:
			_release(event.index)
		queue_redraw()
	elif event is InputEventScreenDrag:
		if event.index == _stick_finger:
			_stick_position = event.position
			move = ((_stick_position - _stick_origin) / STICK_RANGE).limit_length(1.0)
			queue_redraw()
		elif event.index == _look_finger:
			look.emit(event.relative * LOOK_SPEED)


func _press(finger: int, at: Vector2) -> void:
	if at.distance_to(_menu_center()) < BUTTON_SIZE:
		menu_pressed.emit()
	elif at.distance_to(_jump_center()) < BUTTON_SIZE:
		_jump_queued = true
	elif at.distance_to(_sprint_center()) < BUTTON_SIZE:
		_sprint_finger = finger
		sprinting = true
	elif at.x < size.x * 0.5 and _stick_finger == -1:
		_stick_finger = finger
		_stick_origin = at
		_stick_position = at
	elif _look_finger == -1:
		_look_finger = finger


func _release(finger: int) -> void:
	if finger == _stick_finger:
		_stick_finger = -1
		move = Vector2.ZERO
	if finger == _look_finger:
		_look_finger = -1
	if finger == _sprint_finger:
		_sprint_finger = -1
		sprinting = false


func _draw() -> void:
	_draw_button(_jump_center(), "JUMP", false)
	_draw_button(_sprint_center(), "RUN", sprinting)
	_draw_button(_menu_center(), "MENU", false)
	if _stick_finger != -1:
		_draw_ring(_stick_origin, STICK_RANGE, PURPLE, 0.25)
		_draw_ring(_stick_origin + move * STICK_RANGE, 45.0, CYAN, 0.6)


func _draw_ring(center: Vector2, radius: float, color: Color, fill: float) -> void:
	draw_circle(center, radius, Color(0.03, 0.05, 0.14, fill))
	draw_arc(center, radius + 4.0, 0.0, TAU, 48, Color(color, 0.25), 10.0, true)
	draw_arc(center, radius, 0.0, TAU, 48, color, 3.0, true)


func _draw_button(center: Vector2, text: String, active: bool) -> void:
	_draw_ring(center, BUTTON_SIZE, PURPLE if active else CYAN, 0.8 if active else 0.45)
	var font := get_theme_default_font()
	draw_string(font, center + Vector2(-BUTTON_SIZE, 9), text,
		HORIZONTAL_ALIGNMENT_CENTER, BUTTON_SIZE * 2.0, 26, Color("d8f8ff"))
