extends Node3D
## A Void Reaper drone: patrols, chases you and fires.

const HULL := Color("2b2230")
const PLATE := Color("5a3048")
const RED := Color("ff3355")

const SIGHT := 18.0
const SPEED := 4.0
const SAFE_RADIUS := 14.0 # Pirates stay away from your ship.

var health := 100
var home := Vector3.ZERO

var _cooldown := 1.5
var _time := 0.0
var _ring: MeshInstance3D


func _ready() -> void:
	home = position
	_time = randf() * TAU
	var core := SphereMesh.new()
	core.radius = 0.5
	core.height = 0.8
	_part(core, HULL, Vector3.ZERO)
	var eye := SphereMesh.new()
	eye.radius = 0.17
	eye.height = 0.34
	_part(eye, RED, Vector3(0, 0, -0.45), 3.0)
	for side in [-1.0, 1.0]:
		var wing := PrismMesh.new()
		wing.size = Vector3(0.7, 1.1, 0.12)
		var part := _part(wing, PLATE, Vector3(side * 0.85, 0, 0.1))
		part.rotation.z = -side * PI / 2.0
		var engine := CylinderMesh.new()
		engine.top_radius = 0.13
		engine.bottom_radius = 0.18
		engine.height = 0.6
		_part(engine, HULL, Vector3(side * 0.55, 0, 0.35)).rotation.x = PI / 2.0
		var flame := SphereMesh.new()
		flame.radius = 0.11
		flame.height = 0.22
		_part(flame, Color("ff8a3d"), Vector3(side * 0.55, 0, 0.7), 4.0)
		var spike := CylinderMesh.new()
		spike.top_radius = 0.0
		spike.bottom_radius = 0.09
		spike.height = 0.5
		_part(spike, PLATE, Vector3(side * 0.22, 0.5, 0)).rotation.z = -side * 0.4
	var torus := TorusMesh.new()
	torus.inner_radius = 0.66
	torus.outer_radius = 0.72
	_ring = _part(torus, RED, Vector3.ZERO, 1.2)


## Moves the drone. Returns true when it wants to fire.
func think(delta: float, target: Vector3, ground: float) -> bool:
	_time += delta
	_ring.rotation = Vector3(sin(_time) * 0.4, _time * 2.0, 0)
	var chasing := position.distance_to(target) < SIGHT and Vector2(target.x, target.z).length() > SAFE_RADIUS
	var goal := target if chasing else home + Vector3(sin(_time * 0.4), 0, cos(_time * 0.4)) * 5.0
	var flat := Vector3(goal.x - position.x, 0, goal.z - position.z)
	if flat.length() > (8.0 if chasing else 0.5):
		position += flat.normalized() * (SPEED if chasing else 1.5) * delta
	position.y = lerpf(position.y, ground + 2.2 + sin(_time * 2.0) * 0.25, 3.0 * delta)
	var aim := target if chasing else goal
	if aim.distance_to(position) > 0.5:
		look_at(Vector3(aim.x, position.y, aim.z))
	_cooldown -= delta
	if chasing and _cooldown <= 0.0:
		_cooldown = 1.8
		return true
	return false


func _part(mesh: PrimitiveMesh, color: Color, spot: Vector3, glow := 0.0) -> MeshInstance3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = 0.7
	material.roughness = 0.35
	if glow > 0.0:
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = glow
	mesh.material = material
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = spot
	add_child(instance)
	return instance
