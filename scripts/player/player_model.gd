extends Node3D
## The explorer's armoured suit, with a simple walking animation.

const SILVER := Color("b8c4d6")
const NAVY := Color("1b2546")
const CYAN := Color("4de8ff")
const PURPLE := Color("9b6bff")

var _limbs: Array[Node3D] = []
var _time := 0.0


func _ready() -> void:
	_part(self, _capsule(0.32, 0.85), SILVER, Vector3(0, 1.1, 0))
	_part(self, _sphere(0.26), SILVER, Vector3(0, 1.66, 0))
	_part(self, _box(Vector3(0.36, 0.12, 0.1)), CYAN, Vector3(0, 1.68, -0.22), true)
	_part(self, _sphere(0.09), PURPLE, Vector3(0, 1.22, -0.31), true)
	_part(self, _box(Vector3(0.46, 0.55, 0.22)), NAVY, Vector3(0, 1.18, 0.36))
	_part(self, _box(Vector3(0.3, 0.06, 0.04)), CYAN, Vector3(0, 1.3, 0.49), true)
	# Legs first, then arms. Each swings from its top end.
	_limb(Vector3(-0.17, 0.8, 0), 0.14, 0.8)
	_limb(Vector3(0.17, 0.8, 0), 0.14, 0.8)
	_limb(Vector3(-0.44, 1.4, 0), 0.1, 0.7)
	_limb(Vector3(0.44, 1.4, 0), 0.1, 0.7)


func animate(delta: float, speed: float, on_floor: bool) -> void:
	_time += delta * speed * 1.8
	var swing := sin(_time) * minf(speed / 7.0, 1.0)
	if not on_floor:
		swing = 0.6
	var directions := [1.0, -1.0, -1.0, 1.0]
	for i in _limbs.size():
		_limbs[i].rotation.x = swing * directions[i]


func _limb(joint: Vector3, radius: float, length: float) -> void:
	var pivot := Node3D.new()
	pivot.position = joint
	add_child(pivot)
	_part(pivot, _capsule(radius, length), NAVY, Vector3(0, -length / 2.0, 0))
	_part(pivot, _sphere(radius * 1.1), SILVER, Vector3(0, -length + radius, 0))
	_limbs.append(pivot)


func _capsule(radius: float, height: float) -> CapsuleMesh:
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = height
	return mesh


func _sphere(radius: float) -> SphereMesh:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	return mesh


func _box(box_size: Vector3) -> BoxMesh:
	var mesh := BoxMesh.new()
	mesh.size = box_size
	return mesh


func _part(parent: Node3D, mesh: PrimitiveMesh, color: Color, offset: Vector3, glow := false) -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = 0.5
	material.roughness = 0.35
	if glow:
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = 2.0
	mesh.material = material
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = offset
	parent.add_child(instance)
