extends Node3D
## Board DRIFTER-01, fly it, and land on any island.

const ShipModel := preload("res://scripts/ship/ship_model.gd")
const Islands := preload("res://scripts/world/islands.gd")
const PATH := "user://ship.json"
const SPEED := 45.0
const CLIMB := 18.0
const HEIGHT := 1.7 # Ship centre above the ground when parked.

var flying := false

var _player: CharacterBody3D
var _solid: CollisionShape3D
var _camera := Camera3D.new()
var _hud: Control
var _fingers := {} # Finger number -> "stick", "up", "down" or "".
var _stick := Vector2.ZERO
var _stick_origin := Vector2.ZERO
var _speed := 0.0
var _message := ""
var _save_timer := 0.0


func _ready() -> void:
	_player = get_parent().get_node("Player")
	position = Vector3(0, HEIGHT, -18)
	if SaveManager.has_save() and FileAccess.file_exists(PATH):
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		if data is Dictionary and data.has_all(["x", "y", "z", "yaw"]):
			position = Vector3(data.x, data.y, data.z)
			rotation.y = data.yaw
			# You closed the game in mid-flight, so carry on flying.
			if data.get("flying", false):
				board.call_deferred(true)
	add_child(ShipModel.new())
	var body := StaticBody3D.new()
	_solid = CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(3.4, 2.0, 9.0)
	_solid.shape = shape
	body.add_child(_solid)
	add_child(body)
	_camera.top_level = true
	_camera.far = 2000.0
	add_child(_camera)
	var layer := CanvasLayer.new()
	layer.layer = 2
	add_child(layer)
	_hud = Control.new()
	_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hud.draw.connect(_draw_hud)
	layer.add_child(_hud)


func _near() -> bool:
	return _player.position.distance_to(position) < 8.0


func _physics_process(delta: float) -> void:
	_hud.queue_redraw()
	if not flying:
		return
	_save_timer += delta
	if _save_timer > 3.0:
		_save_state()
	var move := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if _stick != Vector2.ZERO:
		move = _stick
	var climb := float(Input.is_action_pressed("jump") or _fingers.values().has("up")) \
		- float(Input.is_action_pressed("sprint") or _fingers.values().has("down"))
	rotation.y -= move.x * 1.4 * delta
	_speed = move_toward(_speed, -move.y * SPEED, 25.0 * delta)
	position -= basis.z * _speed * delta
	position.y = clampf(position.y + climb * CLIMB * delta, HEIGHT, 200.0)
	# Never sink into whatever is underneath.
	var ground: Variant = _surface_below(position + Vector3(0, 3, 0))
	if ground != null:
		position.y = maxf(position.y, ground.y + HEIGHT)
	_player.position = position # Keeps the map up to date.
	var behind := position + basis * Vector3(0, 5, 15)
	_camera.position = _camera.position.lerp(behind, 1.0 - exp(-8.0 * delta))
	_camera.look_at(position + Vector3(0, 1, 0))


func _surface_below(from: Vector3) -> Variant:
	var query := PhysicsRayQueryParameters3D.create(from, from + Vector3(0, -400, 0))
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return hit.get("position")


func board(resuming := false) -> void:
	if not resuming:
		_player.save_now()
	flying = true
	_message = ""
	_solid.disabled = true
	_set_on_foot(false)
	_camera.position = position + basis * Vector3(0, 5, 15)
	_camera.make_current()
	if not resuming:
		position.y += 2.0
	_save_state()


func land() -> void:
	var ground: Variant = _surface_below(position)
	if ground == null:
		_message = "Nothing to land on. Fly over solid ground."
		return
	position.y = ground.y + HEIGHT
	flying = false
	_speed = 0.0
	_stick = Vector2.ZERO
	_fingers.clear()
	_message = ""
	# Step out beside the ship, on whichever side has ground.
	var exit_spot := position
	for side in [-3.5, 3.5]:
		var spot: Vector3 = position + basis.x * side
		var floor_spot: Variant = _surface_below(spot + Vector3(0, 2, 0))
		if floor_spot != null and absf(floor_spot.y - ground.y) < 3.0:
			exit_spot = floor_spot
			break
	_player.position = exit_spot + Vector3(0, 0.2, 0)
	_player.velocity = Vector3.ZERO
	_solid.disabled = false
	_set_on_foot(true)
	_player._safe = _player.position
	_player.save_now()
	_save_state()


func _save_state() -> void:
	_save_timer = 0.0
	var file := FileAccess.open(PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify({"x": position.x, "y": position.y, "z": position.z, "yaw": rotation.y, "flying": flying}))


func _notification(what: int) -> void:
	# Save when the app is closed, backed out of or sent to the background.
	if flying and what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_WM_GO_BACK_REQUEST]:
		_save_state()


func _open_menu() -> void:
	_save_state()
	get_tree().change_scene_to_file.call_deferred("res://scenes/main_menu.tscn")


## Switches the explorer and combat on or off.
func _set_on_foot(on: bool) -> void:
	_player.visible = on
	var mode := Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED
	_player.process_mode = mode
	if _player._touch:
		_player._touch.get_parent().visible = on
		_player._touch.move = Vector2.ZERO
		_player._touch.sprinting = false
	var combat := get_parent().get_node_or_null("Combat")
	if combat:
		combat.process_mode = mode
		combat._hud.get_parent().visible = on
	if on:
		_player._rig._arm.get_child(0).make_current()


func _buttons() -> Dictionary:
	var size := _hud.size
	if not flying:
		return {"board": [Vector2(size.x / 2.0, size.y - 90), "BOARD"]} if _near() else {}
	return {"up": [size - Vector2(130, 270), "UP"], "down": [size - Vector2(130, 120), "DOWN"],
		"land": [Vector2(size.x / 2.0, size.y - 90), "LAND"],
		"menu": [Vector2(size.x - 90, 80), "MENU"]}


func _input(event: InputEvent) -> void:
	var use := false
	if event is InputEventScreenTouch:
		if not event.pressed:
			if _fingers.get(event.index) == "stick":
				_stick = Vector2.ZERO
			_fingers.erase(event.index)
			return
		var hit := ""
		for title: String in _buttons():
			if event.position.distance_to(_buttons()[title][0]) < 70.0:
				hit = title
		if hit == "menu":
			_open_menu()
		elif hit == "board" or hit == "land":
			use = true
		elif flying:
			if hit == "" and event.position.x < _hud.size.x / 2.0:
				hit = "stick"
				_stick_origin = event.position
			_fingers[event.index] = hit
	elif flying and event.is_action_pressed("pause"):
		_open_menu()
	elif event is InputEventScreenDrag and _fingers.get(event.index) == "stick":
		_stick = ((event.position - _stick_origin) / 100.0).limit_length(1.0)
	elif event is InputEventKey and event.pressed and not event.echo:
		use = event.physical_keycode == KEY_E
	elif event is InputEventJoypadButton and event.pressed:
		use = event.button_index == JOY_BUTTON_X
	if use:
		if flying:
			land()
		elif _near():
			board()


func _draw_hud() -> void:
	var font := _hud.get_theme_default_font()
	var light := Color("d8f8ff")
	var touch := DisplayServer.is_touchscreen_available()
	for title: String in _buttons():
		var button: Array = _buttons()[title]
		if touch:
			_hud.draw_circle(button[0], 65.0, Color(0.03, 0.05, 0.14, 0.5))
			_hud.draw_arc(button[0], 65.0, 0.0, TAU, 48, Color("4de8ff"), 3.0, true)
		if touch or title == "board" or title == "land":
			var text: String = button[1] if touch else "E: " + button[1]
			_hud.draw_string(font, button[0] + Vector2(-80, 9), text, HORIZONTAL_ALIGNMENT_CENTER, 160, 26, light)
	if not flying:
		return
	_hud.draw_string(font, Vector2(0, 150), _message, HORIZONTAL_ALIGNMENT_CENTER, _hud.size.x, 28, Color("ffd166"))
	# Markers that point you to each island.
	for title: String in Islands.ISLANDS:
		var spot: Vector3 = Islands.ISLANDS[title][0] + Vector3(0, 8, 0)
		if _camera.is_position_behind(spot):
			continue
		var at := _camera.unproject_position(spot)
		var text := "%s  %d m" % [title, int(position.distance_to(spot))]
		_hud.draw_circle(at, 5.0, Color("ffd166"))
		_hud.draw_string(font, at + Vector2(-150, -12), text, HORIZONTAL_ALIGNMENT_CENTER, 300, 22, light)
