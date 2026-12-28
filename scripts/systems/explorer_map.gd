extends CanvasLayer
## Loaded automatically. Records where you have been and draws the map.

const PATH := "user://map.json"
const HALF := 80.0 # Matches the size of AURELIA.
const CELL := 4.0
const CELLS := 40
const SIGHT := 14.0
const LANDMARKS := {"DRIFTER-01": Vector2(0, -18), "Echo City": Vector2(-24, -20)}

var _explored := {} # Cell number -> ground height.
var _world: Node
var _screen: Control
var _open := false
var _timer := 0.0
var _changed := false


func _ready() -> void:
	layer = 5
	process_mode = Node.PROCESS_MODE_ALWAYS # Still works while paused.
	_screen = Control.new()
	_screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_screen.draw.connect(_draw_map)
	add_child(_screen)


func _process(delta: float) -> void:
	var scene := get_tree().current_scene
	var in_world := scene != null and scene.has_method("height_at") and scene.has_node("Player")
	visible = in_world
	if not in_world:
		if _changed:
			_save()
		_world = null
		return
	if scene != _world:
		_world = scene
		_load()
	_timer += delta
	if _timer < 0.2:
		return
	_timer = 0.0
	_reveal()
	_screen.queue_redraw()


func _reveal() -> void:
	var at := _player_spot()
	for x in CELLS:
		for z in CELLS:
			var number := x + z * CELLS
			if _explored.has(number):
				continue
			var middle := Vector2(x, z) * CELL + Vector2.ONE * (CELL / 2.0 - HALF)
			if middle.distance_to(at) < SIGHT:
				_explored[number] = _world.height_at(middle.x, middle.y)
				_changed = true


func _player_spot() -> Vector2:
	var player: Node3D = _world.get_node("Player")
	return Vector2(player.position.x, player.position.z)


# The small map sits top-left. The big one is centred.
func _map_rect() -> Rect2:
	if not _open:
		return Rect2(24, 24, 200, 200)
	var side := _screen.size.y - 140.0
	return Rect2((_screen.size.x - side) / 2.0, 90, side, side)


func _draw_map() -> void:
	if _world == null:
		return
	var rect := _map_rect()
	var font := _screen.get_theme_default_font()
	if _open:
		_screen.draw_rect(Rect2(Vector2.ZERO, _screen.size), Color(0.01, 0.02, 0.05, 0.92))
		var percent := int(100.0 * _explored.size() / (CELLS * CELLS))
		_screen.draw_string(font, Vector2(rect.position.x, 60), "AURELIA   %d%% explored" % percent,
			HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 36, Color("d8f8ff"))
	_screen.draw_rect(rect, Color(0.03, 0.04, 0.09, 0.85))
	var cell := rect.size.x / CELLS
	for number: int in _explored:
		var corner := rect.position + Vector2(number % CELLS, number / CELLS) * cell
		var color := Color("1d5f6b").lerp(Color("7a5fd0"), clampf(_explored[number] / 10.0, 0.0, 1.0))
		_screen.draw_rect(Rect2(corner, Vector2.ONE * (cell + 0.5)), color)
	var scale_factor := rect.size.x / (HALF * 2.0)
	for title: String in LANDMARKS:
		var spot: Vector2 = LANDMARKS[title]
		var number := int((spot.x + HALF) / CELL) + int((spot.y + HALF) / CELL) * CELLS
		if not _explored.has(number):
			continue # Not discovered yet.
		var point := rect.position + (spot + Vector2.ONE * HALF) * scale_factor
		_screen.draw_circle(point, 6.0, Color("ffd166"))
		if _open:
			_screen.draw_string(font, point + Vector2(10, 8), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color("ffd166"))
	var spot_on_map := _player_spot().clamp(Vector2.ONE * -HALF, Vector2.ONE * HALF)
	var me := rect.position + (spot_on_map + Vector2.ONE * HALF) * scale_factor
	_screen.draw_circle(me, 7.0, Color.WHITE)
	_screen.draw_rect(rect, Color("4de8ff"), false, 3.0)
	var hint := "Tap to close" if DisplayServer.is_touchscreen_available() else "M to open / close"
	_screen.draw_string(font, Vector2(rect.position.x, rect.end.y + 30), hint if _open else "MAP",
		HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 22, Color("d8f8ff"))


func _input(event: InputEvent) -> void:
	if _world == null:
		return
	var toggle := false
	if event is InputEventScreenTouch and not event.pressed:
		toggle = _open or _map_rect().has_point(event.position)
	elif event is InputEventKey and event.pressed and not event.echo:
		toggle = event.physical_keycode == KEY_M or (_open and event.physical_keycode == KEY_ESCAPE)
	elif event is InputEventJoypadButton and event.pressed:
		toggle = event.button_index == JOY_BUTTON_BACK
	if not toggle:
		return
	_open = not _open
	get_tree().paused = _open
	_screen.queue_redraw()
	get_viewport().set_input_as_handled()


func _load() -> void:
	_explored.clear()
	_changed = false
	# No saved game means this is a New Game, so the map starts blank.
	if not SaveManager.has_save() or not FileAccess.file_exists(PATH):
		return
	var cells: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if cells is Array:
		for number in cells:
			var x := int(number) % CELLS
			var z := int(number) / CELLS
			var middle := Vector2(x, z) * CELL + Vector2.ONE * (CELL / 2.0 - HALF)
			_explored[int(number)] = _world.height_at(middle.x, middle.y)


func _save() -> void:
	var file := FileAccess.open(PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(_explored.keys()))
		_changed = false


func _notification(what: int) -> void:
	if _changed and what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_WM_GO_BACK_REQUEST]:
		_save()
