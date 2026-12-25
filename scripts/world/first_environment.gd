extends Node3D
## The landing site: ground, jumping platforms, ruins, rocks and DRIFTER-01.


func _ready() -> void:
	_build_sky()
	_add_box(Vector3(0, -0.5, 0), Vector3(80, 1, 80), Color("3f7d4e"))

	# Steps to jump up.
	for i in 5:
		var height := 1.0 + i
		_add_box(Vector3(8 + i * 3.0, height / 2.0, -8), Vector3(2.5, height, 2.5), Color("8d94a8"))

	# Ancient ruins: a ring of pillars.
	for i in 8:
		var angle := TAU * i / 8.0
		var spot := Vector3(cos(angle) * 6.0 - 14.0, 2.0, sin(angle) * 6.0 - 14.0)
		_add_box(spot, Vector3(1, 4, 1), Color("c9b98f"))

	# Rocks. A fixed seed puts them in the same places every time.
	var random := RandomNumberGenerator.new()
	random.seed = 4892
	for i in 25:
		var side := random.randf_range(1.0, 2.5)
		var spot := Vector3(random.randf_range(-35, 35), side * 0.3, random.randf_range(10, 35))
		_add_box(spot, Vector3(side, side * 0.6, side), Color("66605a"))

	# DRIFTER-01 (placeholder shape until the spaceship stage).
	_add_box(Vector3(0, 1.6, -18), Vector3(4, 2, 8), Color("9aa7b5"))
	_add_box(Vector3(0, 1.4, -18), Vector3(10, 0.4, 3), Color("c4572e"))
	_add_box(Vector3(0, 2.8, -20), Vector3(2, 0.8, 2), Color("6fe7ff"))


func _build_sky() -> void:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("8ec9e8")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("9fb4cc")
	environment.ambient_light_energy = 0.5
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 40, 0)
	sun.shadow_enabled = true
	add_child(sun)


func _add_box(spot: Vector3, box_size: Vector3, color: Color) -> void:
	var body := StaticBody3D.new()
	body.position = spot
	add_child(body)

	var mesh := BoxMesh.new()
	mesh.size = box_size
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	mesh.material = material
	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	body.add_child(visual)

	var shape := BoxShape3D.new()
	shape.size = box_size
	var collision := CollisionShape3D.new()
	collision.shape = shape
	body.add_child(collision)
