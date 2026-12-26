extends Node3D
## Adds realism to a planet: textured ground, swaying grass and rocks.

const GRASS_SHADER := """
shader_type spatial;
render_mode cull_disabled;

void vertex() {
	vec3 spot = MODEL_MATRIX[3].xyz;
	VERTEX.x += sin(TIME * 1.6 + spot.x * 0.7 + spot.z * 0.5) * 0.12 * (1.0 - UV.y);
}

void fragment() {
	// Cut each card into a pointed blade.
	if (abs(UV.x - 0.5) > UV.y * 0.5) {
		discard;
	}
	ALBEDO = mix(vec3(0.12, 0.55, 0.5), vec3(0.015, 0.07, 0.09), UV.y);
	ROUGHNESS = 0.9;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
}
"""

var _random := RandomNumberGenerator.new()
var _planet: Node3D


func _ready() -> void:
	_planet = get_parent()
	# Wait until the planet has finished building itself.
	_build.call_deferred()


func _build() -> void:
	_random.seed = 77
	_texture_ground()
	_scatter_grass()
	_scatter_rocks()


func _noise_texture(frequency: float, as_normal: bool) -> NoiseTexture2D:
	var noise := FastNoiseLite.new()
	noise.frequency = frequency
	noise.fractal_octaves = 5
	var texture := NoiseTexture2D.new()
	texture.noise = noise
	texture.seamless = true
	texture.as_normal_map = as_normal
	texture.bump_strength = 6.0
	if not as_normal:
		# Keep the colour variation gentle: light grey to white.
		var ramp := Gradient.new()
		ramp.set_color(0, Color(0.45, 0.45, 0.45))
		ramp.set_color(1, Color(1.0, 1.0, 1.0))
		texture.color_ramp = ramp
	return texture


func _stone_material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.albedo_texture = _noise_texture(0.015, false)
	material.normal_enabled = true
	material.normal_texture = _noise_texture(0.03, true)
	material.roughness = 0.75
	material.uv1_triplanar = true
	material.uv1_world_triplanar = true
	material.uv1_scale = Vector3.ONE * 0.18
	return material


func _texture_ground() -> void:
	var material := _stone_material(Color.WHITE)
	material.vertex_color_use_as_albedo = true
	# The terrain is the only hand-built mesh on the planet.
	for body in _planet.get_children():
		if body is StaticBody3D:
			for child in body.get_children():
				if child is MeshInstance3D and child.mesh is ArrayMesh:
					child.material_override = material


## A random open spot away from the city and the ship.
func _open_spot(max_distance: float) -> Vector3:
	while true:
		var flat := Vector2.from_angle(_random.randf() * TAU) * sqrt(_random.randf()) * max_distance
		if flat.distance_to(Vector2(-24, -20)) > 15.0 and flat.distance_to(Vector2(0, -16)) > 8.0:
			return Vector3(flat.x, _planet.height_at(flat.x, flat.y), flat.y)
	return Vector3.ZERO


func _scatter_grass() -> void:
	var blade := QuadMesh.new()
	blade.size = Vector2(0.09, 0.55)
	blade.center_offset = Vector3(0, 0.25, 0)
	var shader := Shader.new()
	shader.code = GRASS_SHADER
	var material := ShaderMaterial.new()
	material.shader = shader
	blade.material = material

	var copies := MultiMesh.new()
	copies.transform_format = MultiMesh.TRANSFORM_3D
	copies.mesh = blade
	copies.instance_count = 6000
	var index := 0
	for clump in 1200:
		var centre := _open_spot(52.0)
		for i in 5:
			var offset := Vector3(_random.randf_range(-0.3, 0.3), -0.03, _random.randf_range(-0.3, 0.3))
			var basis := Basis(Vector3.UP, _random.randf() * TAU).scaled(Vector3.ONE * _random.randf_range(0.6, 1.3))
			copies.set_instance_transform(index, Transform3D(basis, centre + offset))
			index += 1
	_add_copies(copies, false)


func _rock_mesh() -> ArrayMesh:
	var source := SphereMesh.new()
	source.radius = 1.0
	source.height = 2.0
	source.radial_segments = 9
	source.rings = 5
	var arrays := source.get_mesh_arrays()
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var noise := FastNoiseLite.new()
	noise.frequency = 0.9
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(-1) # Flat, sharp faces.
	for i: int in arrays[Mesh.ARRAY_INDEX]:
		var point := points[i]
		surface.add_vertex(point * (1.0 + noise.get_noise_3dv(point) * 0.7))
	surface.generate_normals()
	surface.set_material(_stone_material(Color("4a4f6a")))
	return surface.commit()


func _scatter_rocks() -> void:
	var copies := MultiMesh.new()
	copies.transform_format = MultiMesh.TRANSFORM_3D
	copies.mesh = _rock_mesh()
	copies.instance_count = 140
	for i in 140:
		var size := _random.randf_range(0.12, 0.5)
		var basis := Basis(Vector3.UP, _random.randf() * TAU).scaled(Vector3(size, size * 0.65, size))
		copies.set_instance_transform(i, Transform3D(basis, _open_spot(60.0)))
	_add_copies(copies, true)


func _add_copies(copies: MultiMesh, shadows: bool) -> void:
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = copies
	if not shadows:
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(instance)
