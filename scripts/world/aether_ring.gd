extends Node3D
## The emblem from the logo: a rune ring around a slowly turning globe.

const CYAN := Color("4de8ff")
const PURPLE := Color("9b6bff")

const GLOBE_SHADER := """
shader_type spatial;
varying vec3 point;

void vertex() {
	point = normalize(VERTEX);
}

void fragment() {
	float land = sin(point.x * 5.0 + sin(point.y * 7.0)) + sin(point.y * 6.0 + point.z * 4.0)
		+ sin(point.z * 8.0 + sin(point.x * 9.0));
	ALBEDO = mix(vec3(0.03, 0.12, 0.25), vec3(0.75, 0.8, 0.88), step(0.5, land));
	METALLIC = 0.5;
	ROUGHNESS = 0.35;
	EMISSION = ALBEDO * 0.15;
}
"""

var _globe: MeshInstance3D
var _runes: Node3D


func _ready() -> void:
	_add_ring(self, 8.0, 9.2, Color("56627f"), 0.0)
	_add_ring(self, 7.0, 7.3, CYAN, 2.5)
	_add_ring(self, 9.6, 9.8, PURPLE, 2.5)

	_runes = Node3D.new()
	add_child(_runes)
	for i in 24:
		var mark := BoxMesh.new()
		mark.size = Vector3(0.3, 0.7, 0.2)
		mark.material = _material(CYAN if i < 12 else PURPLE, 2.0)
		var rune := MeshInstance3D.new()
		rune.mesh = mark
		rune.position = Vector3(0, 8.6, 0.7).rotated(Vector3.BACK, TAU * i / 24.0)
		rune.rotation.z = TAU * i / 24.0
		_runes.add_child(rune)

	var shader := Shader.new()
	shader.code = GLOBE_SHADER
	var skin := ShaderMaterial.new()
	skin.shader = shader
	var sphere := SphereMesh.new()
	sphere.radius = 4.5
	sphere.height = 9.0
	sphere.material = skin
	_globe = MeshInstance3D.new()
	_globe.mesh = sphere
	add_child(_globe)


func _process(delta: float) -> void:
	_globe.rotate_y(delta * 0.15)
	_runes.rotate_z(delta * 0.1)


func _add_ring(parent: Node3D, inner: float, outer: float, color: Color, glow: float) -> void:
	var torus := TorusMesh.new()
	torus.inner_radius = inner
	torus.outer_radius = outer
	torus.material = _material(color, glow)
	var ring := MeshInstance3D.new()
	ring.mesh = torus
	ring.rotation.x = PI / 2.0
	parent.add_child(ring)


func _material(color: Color, glow: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = 0.5
	material.roughness = 0.35
	if glow > 0.0:
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = glow
	return material
