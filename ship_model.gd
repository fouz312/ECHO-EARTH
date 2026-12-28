extends Node3D
## DRIFTER-01: smooth hull, cockpit, swept wings, engines and landing gear.

const HULL := Color("a9b4c6")
const DARK := Color("2a3047")
const RUST := Color("c4572e")
const CYAN := Color("4de8ff")


func _ready() -> void:
	# Hull cross-sections from nose to tail: [z, half width, half height].
	_loft([[-6.0, 0.05, 0.05], [-4.5, 0.7, 0.4], [-2.0, 1.4, 0.8], [1.0, 1.7, 0.95], [3.5, 1.4, 0.8], [4.2, 1.0, 0.55]])
	var glass := SphereMesh.new()
	glass.radius = 0.8
	glass.height = 1.6
	_part(glass, Color("1d6f8a"), Vector3(0, 0.65, -2.2), 0.5).scale = Vector3(0.9, 0.7, 1.9)
	for side in [-1.0, 1.0]:
		var wing := _box(Vector3(4.2, 0.16, 2.0), HULL, Vector3(side * 3.2, -0.1, 1.4))
		wing.rotation = Vector3(0, -side * 0.35, -side * 0.08)
		_box(Vector3(0.3, 0.3, 2.6), RUST, Vector3(side * 5.2, -0.25, 2.3))
		_box(Vector3(0.1, 0.1, 0.3), CYAN, Vector3(side * 5.2, -0.25, 0.9), 3.0)
		_box(Vector3(0.14, 1.5, 1.2), RUST, Vector3(side * 1.1, 1.1, 3.4)).rotation.z = -side * 0.35
		_tube(Vector3(side * 1.9, -0.2, 2.8), 0.6, 2.8, DARK)
		_tube(Vector3(side * 1.9, -0.2, 1.3), 0.66, 0.25, RUST)
		_tube(Vector3(side * 1.9, -0.2, 4.25), 0.45, 0.15, CYAN, 4.0)
		for z in [-2.5, 2.0]:
			_box(Vector3(0.18, 1.0, 0.18), DARK, Vector3(side * 1.1, -1.1, z))
			_box(Vector3(0.6, 0.12, 0.8), DARK, Vector3(side * 1.1, -1.6, z))
	for z in [-0.5, 0.5, 1.5]:
		_box(Vector3(1.2, 0.05, 0.6), DARK, Vector3(0, 0.95, z))


func _loft(sections: Array) -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(-1)
	for i in sections.size() - 1:
		for side in 12:
			for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1),
					Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var s: Array = sections[i + corner.x]
				var angle := TAU * (side + corner.y) / 12.0
				surface.add_vertex(Vector3(cos(angle) * s[1], sin(angle) * s[2], s[0]))
	surface.generate_normals()
	var material := _material(HULL, 0.0)
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	surface.set_material(material)
	var hull := MeshInstance3D.new()
	hull.mesh = surface.commit()
	add_child(hull)


func _box(size: Vector3, color: Color, spot: Vector3, glow := 0.0) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return _part(mesh, color, spot, glow)


func _tube(spot: Vector3, radius: float, length: float, color: Color, glow := 0.0) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius * 0.85
	mesh.height = length
	_part(mesh, color, spot, glow).rotation.x = PI / 2.0


func _material(color: Color, glow: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = 0.35
	material.roughness = 0.35
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = glow if glow > 0.0 else 0.08
	return material


func _part(mesh: PrimitiveMesh, color: Color, spot: Vector3, glow: float) -> MeshInstance3D:
	mesh.material = _material(color, glow)
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = spot
	add_child(instance)
	return instance
