extends Node3D
## Pirates, your blaster, health and weapon drops.

const Pirate := preload("res://scripts/combat/pirate.gd")
const PATH := "user://weapons.json"
const DROP_CHANCE := 0.4
const RANGE := 30.0
# name: [damage, seconds between shots, colour]
const WEAPONS := {
	"Salvage Pistol": [25, 0.45, "4de8ff"],
	"Pulse Rifle": [20, 0.2, "66ff99"],
	"Scatter Cannon": [55, 0.7, "ffd166"],
	"Void Lance": [100, 1.1, "c07bff"],
}

var health := 100.0
var owned: Array = ["Salvage Pistol"]
var current := "Salvage Pistol"

var _planet: Node3D
var _player: CharacterBody3D
var _pirates: Array = []
var _bolts: Array = [] # Each is [mesh, velocity, seconds left].
var _drops: Array = [] # Each is [mesh, weapon name].
var _cooldown := 0.0
var _hurt_timer := 0.0
var _hud: Control
var _message := ""
var _message_time := 0.0


func _ready() -> void:
	_planet = get_parent()
	_player = _planet.get_node("Player")
	_load()
	var layer := CanvasLayer.new()
	add_child(layer)
	_hud = Control.new()
	_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hud.draw.connect(_draw_hud)
	layer.add_child(_hud)
	# Wait until the planet knows its ground heights.
	_spawn_all.call_deferred()


func _spawn_all() -> void:
	for spot: Vector2 in [Vector2(28, 10), Vector2(34, -24), Vector2(-30, 24),
			Vector2(8, 40), Vector2(-44, -6), Vector2(-24, -34)]:
		_spawn(Vector3(spot.x, _planet.height_at(spot.x, spot.y) + 2.2, spot.y))


func _spawn(spot: Vector3) -> void:
	var pirate := Pirate.new()
	pirate.position = spot
	add_child(pirate)
	_pirates.append(pirate)


func _physics_process(delta: float) -> void:
	_cooldown -= delta
	_hurt_timer += delta
	_message_time -= delta
	if _hurt_timer > 5.0:
		health = minf(health + 10.0 * delta, 100.0)
	var chest := _player.position + Vector3(0, 1.1, 0)
	for pirate in _pirates:
		var ground: float = _planet.height_at(pirate.position.x, pirate.position.z)
		if pirate.think(delta, _player.position, ground) and _can_see(pirate.position, chest):
			var direction: Vector3 = pirate.position.direction_to(chest)
			var bolt := _beam(Vector3(0.14, 0.14, 0.7), Color("ff3355"), pirate.position)
			bolt.look_at(chest)
			_bolts.append([bolt, direction * 18.0, 2.0])
	_move_bolts(delta, chest)
	_check_drops(delta)
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		fire()
	elif Input.is_physical_key_pressed(KEY_F) or Input.is_joy_button_pressed(0, JOY_BUTTON_RIGHT_SHOULDER):
		fire()
	_hud.queue_redraw()


func _can_see(from: Vector3, to: Vector3) -> bool:
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.exclude = [_player.get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()


## Shoots the nearest pirate you can see (auto-aim suits touch screens).
func fire() -> void:
	if _cooldown > 0.0:
		return
	var weapon: Array = WEAPONS[current]
	_cooldown = weapon[1]
	var muzzle := _player.position + Vector3(0, 1.3, 0)
	var target: Node3D = null
	var best := RANGE
	for pirate in _pirates:
		var distance: float = muzzle.distance_to(pirate.position)
		if distance < best and _can_see(muzzle, pirate.position):
			best = distance
			target = pirate
	if target == null:
		_say("No target in range")
		return
	var beam := _beam(Vector3(0.07, 0.07, best), Color(weapon[2]), muzzle.lerp(target.position, 0.5))
	beam.look_at(target.position)
	get_tree().create_timer(0.08).timeout.connect(beam.queue_free)
	target.health -= weapon[0]
	if target.health <= 0:
		_defeat(target)


func _defeat(pirate: Node3D) -> void:
	_pirates.erase(pirate)
	_say("Pirate destroyed")
	var missing := WEAPONS.keys().filter(func(title: String) -> bool: return not owned.has(title))
	if not missing.is_empty() and randf() < DROP_CHANCE:
		var title: String = missing.pick_random()
		var ground: float = _planet.height_at(pirate.position.x, pirate.position.z)
		var crate := _beam(Vector3(0.6, 0.3, 0.3), Color(WEAPONS[title][2]),
			Vector3(pirate.position.x, ground + 0.8, pirate.position.z))
		_drops.append([crate, title])
		_say("The pirate dropped a %s!" % title)
	# A replacement arrives at the same patrol point later.
	var home: Vector3 = pirate.home
	get_tree().create_timer(30.0, false).timeout.connect(_spawn.bind(home))
	pirate.queue_free()


func _move_bolts(delta: float, chest: Vector3) -> void:
	for bolt in _bolts.duplicate():
		bolt[0].position += bolt[1] * delta
		bolt[2] -= delta
		var hit: bool = bolt[0].position.distance_to(chest) < 0.7
		if hit:
			health -= 8.0
			_hurt_timer = 0.0
		if hit or bolt[2] <= 0.0:
			bolt[0].queue_free()
			_bolts.erase(bolt)
	if health <= 0.0:
		health = 100.0
		_player.position = Vector3(0, 0.1, 0)
		_player.velocity = Vector3.ZERO
		_say("Your suit failed. Recovered at your ship.")


func _check_drops(delta: float) -> void:
	for drop in _drops.duplicate():
		drop[0].rotate_y(delta * 2.0)
		if drop[0].position.distance_to(_player.position + Vector3(0, 0.8, 0)) < 1.8:
			owned.append(drop[1])
			current = drop[1]
			_say("Picked up %s" % current)
			_save()
			drop[0].queue_free()
			_drops.erase(drop)


func swap_weapon() -> void:
	current = owned[(owned.find(current) + 1) % owned.size()]
	_say("Equipped %s" % current)
	_save()


func _beam(size: Vector3, color: Color, spot: Vector3) -> MeshInstance3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = 3.0
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = material
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = spot
	add_child(instance)
	return instance


func _say(text: String) -> void:
	_message = text
	_message_time = 2.5


func _fire_center() -> Vector2:
	return _hud.size - Vector2(130, 310)


func _swap_center() -> Vector2:
	return _hud.size - Vector2(300, 260)


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed:
		if event.position.distance_to(_fire_center()) < 70.0:
			fire()
		elif event.position.distance_to(_swap_center()) < 60.0:
			swap_weapon()
	elif event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_Q:
		swap_weapon()
	elif event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_Y:
		swap_weapon()


func _draw_hud() -> void:
	var font := _hud.get_theme_default_font()
	var light := Color("d8f8ff")
	var left := _hud.size.x / 2.0 - 160.0
	_hud.draw_rect(Rect2(left, 24, 320, 18), Color(0.03, 0.05, 0.14, 0.8))
	_hud.draw_rect(Rect2(left, 24, 3.2 * health, 18), Color("ff5577").lerp(Color("4de8ff"), health / 100.0))
	_hud.draw_string(font, Vector2(left, 70), current, HORIZONTAL_ALIGNMENT_CENTER, 320, 24, light)
	if _message_time > 0.0:
		_hud.draw_string(font, Vector2(left - 200, 190), _message, HORIZONTAL_ALIGNMENT_CENTER, 720, 30, Color("ffd166"))
	if not DisplayServer.is_touchscreen_available():
		_hud.draw_string(font, Vector2(24, _hud.size.y - 30), "Click or F: fire    Q: swap weapon",
			HORIZONTAL_ALIGNMENT_LEFT, -1, 22, light)
		return
	for button in [[_fire_center(), 70.0, "FIRE", Color("ff5577")], [_swap_center(), 55.0, "SWAP", Color("ffd166")]]:
		_hud.draw_circle(button[0], button[1], Color(0.03, 0.05, 0.14, 0.45))
		_hud.draw_arc(button[0], button[1], 0.0, TAU, 48, button[3], 3.0, true)
		_hud.draw_string(font, button[0] + Vector2(-70, 9), button[2], HORIZONTAL_ALIGNMENT_CENTER, 140, 26, light)


# No saved game means New Game, so only the starting pistol is kept.
func _load() -> void:
	if not SaveManager.has_save() or not FileAccess.file_exists(PATH):
		return
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if data is Dictionary and data.has_all(["owned", "current"]):
		owned = data.owned.filter(func(title: String) -> bool: return WEAPONS.has(title))
		if owned.has(data.current):
			current = data.current


func _save() -> void:
	var file := FileAccess.open(PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify({"owned": owned, "current": current}))
