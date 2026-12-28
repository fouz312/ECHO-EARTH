extends Node3D
## The explorer's armoured suit: helmet, plates, and bending knees and elbows.

const ARMOUR := Color("c3cddd")
const SUIT := Color("1b2038")
const TRIM := Color("c4572e")
const CYAN := Color("4de8ff")
const PURPLE := Color("9b6bff")

var _hips: Array[Node3D] = []
var _knees: Array[Node3D] = []
var _shoulders: Array[Node3D] = []
var _elbows: Array[Node3D] = []
var _time := 0.0


func _ready() -> void:
	# Body
	_capsule(self, 0.22, 0.6, SUIT, Vector3(0, 1.08, 0))
	_box(self, Vector3(0.48, 0.34, 0.3), ARMOUR, Vector3(0, 1.3, 0))
	_box(self, Vector3(0.36, 0.14, 0.27), ARMOUR, Vector3(0, 1.04, 0))
	_box(self, Vector3(0.42, 0.09, 0.31), TRIM, Vector3(0, 0.92, 0))
	_box(self, Vector3(0.1, 0.07, 0.05), CYAN, Vector3(0, 0.92, -0.17), 2.0)
	_ball(self, 0.07, PURPLE, Vector3(0, 1.3, -0.15), 2.5)
	# Helmet
	_capsule(self, 0.09, 0.2, SUIT, Vector3(0, 1.52, 0))
	_ball(self, 0.23, ARMOUR, Vector3(0, 1.72, 0))
	_ball(self, 0.17, CYAN, Vector3(0, 1.72, -0.09), 0.9).scale = Vector3(1.1, 0.7, 1.0)
	_box(self, Vector3(0.07, 0.05, 0.36), TRIM, Vector3(0, 1.95, 0.02))
	for side in [-1.0, 1.0]:
		_box(self, Vector3(0.07, 0.16, 0.14), SUIT, Vector3(side * 0.23, 1.72, 0))
	_box(self, Vector3(0.015, 0.2, 0.015), ARMOUR, Vector3(0.25, 1.89, 0.03))
	# Backpack with two thrusters
	_box(self, Vector3(0.38, 0.46, 0.18), SUIT, Vector3(0, 1.24, 0.25))
	_box(self, Vector3(0.22, 0.05, 0.03), CYAN, Vector3(0, 1.38, 0.35), 2.0)
	for side in [-1.0, 1.0]:
		_capsule(self, 0.07, 0.4, ARMOUR, Vector3(side * 0.16, 1.2, 0.34))
		_ball(self, 0.045, PURPLE, Vector3(side * 0.16, 0.99, 0.34), 3.0)

	for side in [-1.0, 1.0]:
		var hip := _joint(self, Vector3(side * 0.13, 0.9, 0))
		_capsule(hip, 0.11, 0.46, SUIT, Vector3(0, -0.2, 0))
		_box(hip, Vector3(0.17, 0.26, 0.08), ARMOUR, Vector3(0, -0.19, -0.09))
		var knee := _joint(hip, Vector3(0, -0.42, 0))
		_ball(knee, 0.09, TRIM, Vector3(0, 0, -0.05))
		_capsule(knee, 0.095, 0.44, SUIT, Vector3(0, -0.2, 0))
		_box(knee, Vector3(0.18, 0.24, 0.2), ARMOUR, Vector3(0, -0.28, 0))
		_box(knee, Vector3(0.19, 0.12, 0.3), ARMOUR, Vector3(0, -0.42, -0.05))
		_box(knee, Vector3(0.2, 0.035, 0.31), CYAN, Vector3(0, -0.47, -0.05), 1.2)
		_hips.append(hip)
		_knees.append(knee)

		var shoulder := _joint(self, Vector3(side * 0.33, 1.42, 0))
		_ball(shoulder, 0.14, ARMOUR, Vector3(side * 0.02, 0, 0))
		_box(shoulder, Vector3(0.2, 0.04, 0.22), TRIM, Vector3(side * 0.03, 0.12, 0))
		_capsule(shoulder, 0.08, 0.34, SUIT, Vector3(0, -0.17, 0))
		var elbow := _joint(shoulder, Vector3(0, -0.32, 0))
		_ball(elbow, 0.075, SUIT, Vector3.ZERO)
		_capsule(elbow, 0.085, 0.3, ARMOUR, Vector3(0, -0.15, 0))
		_box(elbow, Vector3(0.11, 0.05, 0.12), CYAN, Vector3(0, -0.12, -0.05), 1.5)
		_ball(elbow, 0.075, SUIT, Vector3(0, -0.33, 0))
		_shoulders.append(shoulder)
		_elbows.append(elbow)


func animate(delta: float, speed: float, on_floor: bool) -> void:
	_time += delta * speed * 1.6
	var amount := minf(speed / 7.0, 1.0)
	for i in 2:
		var phase := _time + PI * i
		var swing := sin(phase) * amount
		var bend := maxf(cos(phase), 0.0) * amount * 1.3
		if not on_floor:
			swing = 0.5 if i == 0 else -0.2
			bend = 0.9
		_hips[i].rotation.x = swing
		_knees[i].rotation.x = -bend
		_shoulders[i].rotation.x = -swing * 0.8
		_elbows[i].rotation.x = 0.2 + amount * 0.7


func _joint(parent: Node3D, spot: Vector3) -> Node3D:
	var joint := Node3D.new()
	joint.position = spot
	parent.add_child(joint)
	return joint


func _capsule(parent: Node3D, radius: float, height: float, color: Color, spot: Vector3) -> void:
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = height
	_part(parent, mesh, color, spot, 0.0)


func _ball(parent: Node3D, radius: float, color: Color, spot: Vector3, glow := 0.0) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	return _part(parent, mesh, color, spot, glow)


func _box(parent: Node3D, size: Vector3, color: Color, spot: Vector3, glow := 0.0) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	_part(parent, mesh, color, spot, glow)


func _part(parent: Node3D, mesh: PrimitiveMesh, color: Color, spot: Vector3, glow: float) -> MeshInstance3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = 0.25
	material.roughness = 0.35
	# A faint self-light keeps the suit visible on the dark side.
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = glow if glow > 0.0 else 0.25
	mesh.material = material
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = spot
	parent.add_child(instance)
	return instance
