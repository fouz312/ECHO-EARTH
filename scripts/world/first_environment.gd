extends Node3D
## The landing site at night: starry sky, neon structures and the Aether ring.

const CYAN := Color("4de8ff")
const PURPLE := Color("9b6bff")
const GOLD := Color("ffd166")
const STEEL := Color("56627f")

const SKY_SHADER := """
shader_type sky;

float hash(vec3 p) {
	return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453);
}

void sky() {
	vec3 d = EYEDIR;
	float cloud = sin(d.x * 3.0 + sin(d.y * 5.0)) * sin(d.z * 4.0 + d.y * 2.0);
	vec3 color = vec3(0.008, 0.015, 0.04);
	color += vec3(0.02, 0.09, 0.13) * max(cloud, 0.0);
	color += vec3(0.07, 0.02, 0.13) * max(-cloud, 0.0);
	float star = hash(floor(d * 180.0));
	color += vec3(step(0.996, star)) * (star - 0.996) * 250.0;
	COLOR = color;
}
"""

const GROUND_SHADER := """
shader_type spatial;
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 cell = abs(fract(world.xz / 4.0) - 0.5);
	float line = step(0.485, max(cell.x, cell.y));
	ALBEDO = vec3(0.06, 0.08, 0.14);
	ROUGHNESS = 0.6;
	EMISSION = vec3(0.05, 0.45, 0.6) * line * 0.6;
}
"""

const GLOBE_SHADER := """
shader_type spatial;
varying vec3 point;

void vertex() {
	point = normalize(VERTEX);
}

void fragment() {
	float land = sin(point.x * 5.0 + sin(point.y * 7.0)) + sin(point.y * 6.0 + point.z * 4.0)
		+ sin(point.z * 8.0 + sin(point.x * 9.0));
	float mask = step(0.5, land);
	ALBEDO = mix(vec3(0.03, 0.12, 0.25), vec3(0.75, 0.8, 0.88), mask);
	METALLIC = 0.5;
	ROUGHNESS = 0.35;
	EMISSION = ALBEDO * 0.15;
}
"""

var _rings: Array[Node3D] = []
var _globe: MeshInstance3D


func _ready() -> void:
	_build_sky()
	_build_aether_ring(Vector3(0, 11, -42))

	var ground := _add_box(Vector3(0, -0.5, 0), Vector3(80, 1, 80), STEEL)
	ground.material_override = _shader_material(GROUND_SHADER)

	# Steps to jump up.
	for i in 5:
		var height := 1.0 + i
		var spot := Vector3(8 + i * 3.0, height / 2.0, -8)
		_add_box(spot, Vector3(2.5, height, 2.5), STEEL)
		_add_trim(Vector3(spot.x, height, -8), Vector3(2.5, 0.08, 2.5), CYAN)

	# Ancient ruins: a ring of pillars with glowing caps.
	for i in 8:
		var angle := TAU * i / 8.0
		var spot := Vector3(cos(angle) * 6.0 - 14.0, 2.0, sin(angle) * 6.0 - 14.0)
		_add_box(spot, Vector3(1, 4, 1), STEEL)
		_add_trim(spot + Vector3(0, 2.1, 0), Vector3(1.15, 0.2, 1.15), GOLD)
		_add_trim(spot, Vector3(1.04, 0.1, 1.04), PURPLE)

	# Rocks. A fixed seed puts them in the same places every time.
	var random := RandomNumberGenerator.new()
	random.seed = 4892
	for i in 25:
		var side := random.randf_range(1.0, 2.5)
		var spot := Vector3(random.randf_range(-35, 35), side * 0.3, random.randf_range(10, 35))
		_add_box(spot, Vector3(side, side * 0.6, side), Color("2a2f45"))

	# DRIFTER-01 (placeholder shape until the spaceship stage).
	_add_box(Vector3(0, 1.6, -18), Vector3(4, 2, 8), Color("9aa7b5"))
	_add_box(Vector3(0, 1.4, -18), Vector3(10, 0.4, 3), STEEL)
	_add_box(Vector3(0, 2.8, -20), Vector3(2, 0.8, 2), Color("2a2f45"))
	for x in [-1.2, 1.2]:
		_add_trim(Vector3(x, 1.5, -13.9), Vector3(0.9, 0.9, 0.2), CYAN)


func _process(delta: float) -> void:
	_globe.rotate_y(delta * 0.15)
	_rings[0].rotate_z(delta * 0.1)
	_rings[1].rotate_z(-delta * 0.25)


func _build_sky() -> void:
	var sky := Sky.new()
	sky.sky_material = _shader_material(SKY_SHADER)
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("5566aa")
	environment.ambient_light_energy = 0.7
	environment.glow_enabled = true
	environment.glow_intensity = 0.8
	environment.glow_bloom = 0.05
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, 35, 0)
	sun.light_color = Color("cfe4ff")
	sun.shadow_enabled = true
	add_child(sun)


## The emblem from the logo, floating in the sky.
func _build_aether_ring(center: Vector3) -> void:
	for data in [[8.0, 9.2, STEEL, 0.0], [7.0, 7.3, CYAN, 2.5], [9.6, 9.8, PURPLE, 2.5]]:
		var holder := Node3D.new()
		holder.position = center
		add_child(holder)
		var torus := TorusMesh.new()
		torus.inner_radius = data[0]
		torus.outer_radius = data[1]
		torus.material = _material(data[2], data[3])
		var ring := MeshInstance3D.new()
		ring.mesh = torus
		ring.rotation.x = PI / 2.0 # Stand it upright, facing the player.
		holder.add_child(ring)
		if data[3] == 0.0:
			_rings.push_front(holder)
			# Glowing rune marks around the metal band.
			for i in 24:
				var rune := MeshInstance3D.new()
				var mark := BoxMesh.new()
				mark.size = Vector3(0.3, 0.7, 0.2)
				mark.material = _material(CYAN if i < 12 else PURPLE, 2.0)
				rune.mesh = mark
				rune.position = Vector3(0, 8.6, 0.7).rotated(Vector3.BACK, TAU * i / 24.0)
				rune.rotation.z = TAU * i / 24.0
				holder.add_child(rune)
		else:
			_rings.append(holder)

	var sphere := SphereMesh.new()
	sphere.radius = 4.5
	sphere.height = 9.0
	sphere.material = _shader_material(GLOBE_SHADER)
	_globe = MeshInstance3D.new()
	_globe.mesh = sphere
	_globe.position = center
	add_child(_globe)


func _shader_material(code: String) -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = code
	var material := ShaderMaterial.new()
	material.shader = shader
	return material


func _material(color: Color, glow := 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = 0.5
	material.roughness = 0.35
	if glow > 0.0:
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = glow
	return material


## A glowing strip for decoration only (nothing to bump into).
func _add_trim(spot: Vector3, box_size: Vector3, color: Color) -> void:
	var mesh := BoxMesh.new()
	mesh.size = box_size
	mesh.material = _material(color, 1.8)
	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	visual.position = spot
	add_child(visual)


func _add_box(spot: Vector3, box_size: Vector3, color: Color) -> MeshInstance3D:
	var body := StaticBody3D.new()
	body.position = spot
	add_child(body)

	var mesh := BoxMesh.new()
	mesh.size = box_size
	mesh.material = _material(color)
	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	body.add_child(visual)

	var shape := BoxShape3D.new()
	shape.size = box_size
	var collision := CollisionShape3D.new()
	collision.shape = shape
	body.add_child(collision)
	return visual
