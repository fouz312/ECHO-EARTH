extends Node3D
## Planet AURELIA: hills, a glowing forest and an abandoned Echo city.

const NightSky := preload("res://scripts/world/night_sky.gd")
const AetherRing := preload("res://scripts/world/aether_ring.gd")

const CYAN := Color("4de8ff")
const PURPLE := Color("9b6bff")
const GOLD := Color("ffd166")
const STEEL := Color("56627f")

const HALF_SIZE := 80 # The map is 160 x 160 metres.
const STEP := 2
const FLAT_RADIUS := 42.0
const CITY := Vector3(-24, 0, -20)

var _noise := FastNoiseLite.new()
var _random := RandomNumberGenerator.new()


func _ready() -> void:
	# Fixed seeds: the planet looks the same every time, so saves stay valid.
	_noise.seed = 4892
	_noise.frequency = 0.03
	_random.seed = 4892

	add_child(NightSky.new())
	var ring := AetherRing.new()
	ring.position = Vector3(0, 24, -82)
	add_child(ring)

	_build_terrain()
	_build_forest()
	_build_city()
	_build_landing_site()
	_show_title()


## Ground height at any spot. Flat in the middle, hills further out.
func height_at(x: float, z: float) -> float:
	var distance := Vector2(x, z).length()
	var hills := smoothstep(FLAT_RADIUS, 66.0, distance) * (_noise.get_noise_2d(x, z) * 7.0 + 5.0)
	var rim := smoothstep(68.0, 80.0, distance) * 14.0
	return maxf(hills, 0.0) + rim


func _build_terrain() -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for x in range(-HALF_SIZE, HALF_SIZE, STEP):
		for z in range(-HALF_SIZE, HALF_SIZE, STEP):
			# Two triangles per square.
			for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1),
					Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var px := float(x + corner.x * STEP)
				var pz := float(z + corner.y * STEP)
				var height := height_at(px, pz)
				var color := Color("12343c").lerp(Color("3a2a66"), clampf(height / 10.0, 0.0, 1.0))
				color = color.lightened(_noise.get_noise_2d(px * 4.0, pz * 4.0) * 0.15 + 0.03)
				surface.set_color(color)
				surface.add_vertex(Vector3(px, height, pz))
	surface.index()
	surface.generate_normals()
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = 0.8
	surface.set_material(material)
	var mesh := surface.commit()

	var body := StaticBody3D.new()
	add_child(body)
	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	body.add_child(visual)
	var collision := CollisionShape3D.new()
	collision.shape = mesh.create_trimesh_shape()
	body.add_child(collision)


## MultiMesh draws many copies cheaply, which keeps tablets smooth.
func _build_forest() -> void:
	var spots: Array[Vector3] = []
	while spots.size() < 160:
		var x := _random.randf_range(-62, 62)
		var z := _random.randf_range(-62, 62)
		var distance := Vector2(x, z).length()
		if distance > 24.0 and distance < 66.0 and Vector2(x - CITY.x, z - CITY.z).length() > 17.0:
			spots.append(Vector3(x, height_at(x, z), z))

	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.2
	trunk.bottom_radius = 0.35
	trunk.height = 3.0
	trunk.material = _material(Color("2b2440"))
	_add_copies(trunk, spots, 1.5)

	# Layered, faceted crowns: [offset, size] for each clump of leaves.
	var clumps := [[Vector3(0, 3.4, 0), 1.3], [Vector3(0.9, 2.8, 0.3), 0.8],
		[Vector3(-0.8, 3.0, -0.5), 0.85], [Vector3(0.1, 4.5, 0.1), 0.75]]
	for kind in 2:
		var shade := Color("1f8f8a") if kind == 0 else Color("5b3fa8")
		for i in clumps.size():
			var top := SphereMesh.new()
			top.radius = clumps[i][1]
			top.height = clumps[i][1] * 1.5
			top.radial_segments = 7
			top.rings = 4
			top.material = _material(shade.lightened(i * 0.07), 0.35)
			var moved: Array[Vector3] = []
			for spot in spots.slice(kind * 80, kind * 80 + 80):
				moved.append(spot + clumps[i][0])
			_add_copies(top, moved, 0.0)
	# A branch under each side clump.
	for side in [-1.0, 1.0]:
		var branch := CylinderMesh.new()
		branch.top_radius = 0.07
		branch.bottom_radius = 0.14
		branch.height = 1.4
		branch.material = _material(Color("2b2440"))
		var moved: Array[Vector3] = []
		for spot in spots:
			moved.append(spot + Vector3(side * 0.45, 0, 0))
		_add_tilted(branch, moved, 2.4, -side * 0.8)

	var body := StaticBody3D.new()
	add_child(body)
	var shape := CylinderShape3D.new()
	shape.radius = 0.35
	shape.height = 3.0
	for spot in spots:
		var collision := CollisionShape3D.new()
		collision.shape = shape
		collision.position = spot + Vector3(0, 1.5, 0)
		body.add_child(collision)


func _add_copies(mesh: Mesh, spots: Array[Vector3], lift: float) -> void:
	var copies := MultiMesh.new()
	copies.transform_format = MultiMesh.TRANSFORM_3D
	copies.mesh = mesh
	copies.instance_count = spots.size()
	for i in spots.size():
		copies.set_instance_transform(i, Transform3D(Basis(), spots[i] + Vector3(0, lift, 0)))
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = copies
	add_child(instance)


func _add_tilted(mesh: Mesh, spots: Array[Vector3], lift: float, tilt: float) -> void:
	var copies := MultiMesh.new()
	copies.transform_format = MultiMesh.TRANSFORM_3D
	copies.mesh = mesh
	copies.instance_count = spots.size()
	for i in spots.size():
		copies.set_instance_transform(i, Transform3D(Basis(Vector3.BACK, tilt), spots[i] + Vector3(0, lift, 0)))
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = copies
	add_child(instance)


func _build_city() -> void:
	# Broken towers on a grid, leaving a street through the middle.
	for column in [-9, -4, 4, 9]:
		for row in [-8, 0, 8]:
			var height := _random.randf_range(3.0, 12.0)
			var spot := CITY + Vector3(column, height / 2.0, row)
			_add_box(spot, Vector3(3, height, 3), STEEL.darkened(0.35))
			# Lit windows: a few floors still have power.
			for floor_number in range(1, int(height / 2.0)):
				if _random.randf() > 0.45:
					var color := CYAN if _random.randf() > 0.3 else GOLD
					_add_glow(Vector3(spot.x, floor_number * 2.0, spot.z), Vector3(3.05, 0.25, 1.8), color)
	# Fallen blocks to climb on.
	for i in 3:
		var height := 1.0 + i
		_add_box(CITY + Vector3(0, height / 2.0, -3.0 * i), Vector3(2, height, 2), STEEL)
		_add_glow(CITY + Vector3(0, height, -3.0 * i), Vector3(2, 0.08, 2), PURPLE)


func _build_landing_site() -> void:
	_add_glow(Vector3(0, 0.02, -18), Vector3(12, 0.04, 0.3), CYAN)
	_add_glow(Vector3(0, 0.02, -10), Vector3(12, 0.04, 0.3), CYAN)


func _show_title() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var title := Label.new()
	title.text = "AURELIA"
	title.add_theme_font_size_override("font_size", 64)
	title.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	title.offset_top = 90
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layer.add_child(title)
	var tween := create_tween()
	tween.tween_interval(2.5)
	tween.tween_property(title, "modulate:a", 0.0, 1.5)


func _material(color: Color, glow := 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = 0.3
	material.roughness = 0.5
	if glow > 0.0:
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = glow
	return material


func _box_visual(box_size: Vector3, material: StandardMaterial3D) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = box_size
	mesh.material = material
	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	return visual


## A glowing strip for decoration only (nothing to bump into).
func _add_glow(spot: Vector3, box_size: Vector3, color: Color) -> void:
	var visual := _box_visual(box_size, _material(color, 1.8))
	visual.position = spot
	add_child(visual)


## A solid box you can stand on.
func _add_box(spot: Vector3, box_size: Vector3, color: Color) -> void:
	var body := StaticBody3D.new()
	body.position = spot
	add_child(body)
	body.add_child(_box_visual(box_size, _material(color)))
	var shape := BoxShape3D.new()
	shape.size = box_size
	var collision := CollisionShape3D.new()
	collision.shape = shape
	body.add_child(collision)
