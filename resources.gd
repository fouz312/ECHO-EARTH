extends Node3D
## Collectable resources and your inventory bag.

const Islands := preload("res://scripts/world/islands.gd")
const PATH := "user://inventory.json"
const TYPES := {"Echo Crystal": "4de8ff", "Star Ore": "ffd166", "Bio Fibre": "66ff99"}

var counts := {}
var _taken: Array = [] # Numbers of the pickups already collected.
var _pickups := {} # Number -> [node, type name]
var _player: Node3D
var _hud: Control
var _open := false
var _message := ""
var _message_time := 0.0


func _ready() -> void:
	_player = get_parent().get_node("Player")
	_load()
	var layer := CanvasLayer.new()
	layer.layer = 3
	add_child(layer)
	_hud = Control.new()
	_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hud.draw.connect(_draw_hud)
	layer.add_child(_hud)
	_spawn.call_deferred()


func _spawn() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 305
	var number := 0
	for i in 40:
		var flat := Vector2.from_angle(random.randf() * TAU) * random.randf_range(10.0, 55.0)
		_add_pickup(number, Vector3(flat.x, get_parent().height_at(flat.x, flat.y), flat.y))
		number += 1
	for title: String in Islands.ISLANDS:
		var island: Array = Islands.ISLANDS[title]
		for i in 8:
			var offset := Vector3(island[1] * random.randf_range(0.35, 0.55), 0, 0)
			_add_pickup(number, island[0] + offset.rotated(Vector3.UP, TAU * i / 8.0))
			number += 1


## A small cluster of three shards.
func _add_pickup(number: int, spot: Vector3) -> void:
	if _taken.has(float(number)) or _taken.has(number):
		return
	var type: String = TYPES.keys()[number % TYPES.size()]
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(TYPES[type])
	material.emission_enabled = true
	material.emission = material.albedo_color
	material.emission_energy_multiplier = 1.3
	var node := Node3D.new()
	node.position = spot + Vector3(0, 0.4, 0)
	for i in 3:
		var mesh := CylinderMesh.new()
		mesh.top_radius = 0.0
		mesh.bottom_radius = 0.13
		mesh.height = 0.75 - i * 0.18
		mesh.radial_segments = 6
		mesh.material = material
		var shard := MeshInstance3D.new()
		shard.mesh = mesh
		shard.position = Vector3(i * 0.18 - 0.18, -i * 0.08, 0)
		shard.rotation.z = (1 - i) * 0.4
		node.add_child(shard)
	add_child(node)
	_pickups[number] = [node, type]


func _process(delta: float) -> void:
	_message_time -= delta
	_hud.queue_redraw()
	for number: int in _pickups.keys():
		var node: Node3D = _pickups[number][0]
		node.rotate_y(delta)
		if _player.visible and node.position.distance_to(_player.position + Vector3(0, 0.6, 0)) < 1.6:
			var type: String = _pickups[number][1]
			counts[type] = int(counts.get(type, 0)) + 1
			_taken.append(number)
			_pickups.erase(number)
			node.queue_free()
			_message = "+1 %s" % type
			_message_time = 2.0
			_save()


func _bag_center() -> Vector2:
	return Vector2(_hud.size.x - 90, 230)


func _input(event: InputEvent) -> void:
	var toggle := false
	if event is InputEventScreenTouch and event.pressed:
		toggle = event.position.distance_to(_bag_center()) < 55.0
	elif event is InputEventKey and event.pressed and not event.echo:
		toggle = event.physical_keycode == KEY_I
	elif event is InputEventJoypadButton and event.pressed:
		toggle = event.button_index == JOY_BUTTON_DPAD_UP
	if toggle:
		_open = not _open


func _draw_hud() -> void:
	var font := _hud.get_theme_default_font()
	var light := Color("d8f8ff")
	_hud.draw_circle(_bag_center(), 48.0, Color(0.03, 0.05, 0.14, 0.5))
	_hud.draw_arc(_bag_center(), 48.0, 0.0, TAU, 48, Color("66ff99"), 3.0, true)
	var label := "BAG" if DisplayServer.is_touchscreen_available() else "I: BAG"
	_hud.draw_string(font, _bag_center() + Vector2(-60, 8), label, HORIZONTAL_ALIGNMENT_CENTER, 120, 22, light)
	if _message_time > 0.0:
		_hud.draw_string(font, Vector2(0, 240), _message, HORIZONTAL_ALIGNMENT_CENTER, _hud.size.x, 28, Color("66ff99"))
	if not _open:
		return
	var rect := Rect2(_hud.size.x / 2.0 - 220, 260, 440, 250)
	_hud.draw_rect(rect, Color(0.02, 0.04, 0.1, 0.93))
	_hud.draw_rect(rect, Color("4de8ff"), false, 3.0)
	var y := rect.position.y + 45
	_hud.draw_string(font, Vector2(rect.position.x, y), "Inventory", HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 32, light)
	for type: String in TYPES:
		y += 46
		_hud.draw_string(font, Vector2(rect.position.x + 40, y), type, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color(TYPES[type]))
		_hud.draw_string(font, Vector2(rect.position.x + 340, y), str(int(counts.get(type, 0))), HORIZONTAL_ALIGNMENT_LEFT, -1, 26, light)


func _load() -> void:
	if not SaveManager.has_save() or not FileAccess.file_exists(PATH):
		return
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if data is Dictionary and data.has_all(["counts", "taken"]):
		counts = data.counts
		_taken = data.taken


func _save() -> void:
	var file := FileAccess.open(PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify({"counts": counts, "taken": _taken}))
