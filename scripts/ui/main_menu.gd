extends Node3D
## Main menu. Builds its 3D backdrop and buttons from code.

const STORY := "Year 4892. The Void Reapers hunt the PowerSpheres.\nYour old ship, DRIFTER-01, is waiting."

var _planet: MeshInstance3D
var _info: Label


func _ready() -> void:
	_build_backdrop()
	_build_menu()


func _process(delta: float) -> void:
	_planet.rotate_y(delta * 0.2)


func _build_backdrop() -> void:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("070a18")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("334466")
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-25, -50, 0)
	add_child(sun)

	var camera := Camera3D.new()
	camera.position = Vector3(0, 0, 5)
	add_child(camera)

	_planet = _make_sphere(1.3, Color("2fbf9b"))
	_planet.position = Vector3(1.6, 0, 0)

	# Small moons, parented to the planet so they orbit as it spins.
	for offset in [Vector3(2.0, 0.4, 0), Vector3(-1.7, -0.6, 0.8)]:
		var moon := _make_sphere(0.18, Color("ffd166"))
		moon.reparent(_planet, false)
		moon.position = offset


func _make_sphere(radius: float, color: Color) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	mesh.material = material
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	add_child(instance)
	return instance


func _build_menu() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)

	var box := VBoxContainer.new()
	box.position = Vector2(64, 70)
	box.add_theme_constant_override("separation", 20)
	layer.add_child(box)

	box.add_child(_make_label("ECHO EARTH", 72))
	box.add_child(_make_label("GALACTIC FRONTIER", 34))
	box.add_child(_make_button("Explore", _on_explore_pressed))
	box.add_child(_make_button("Story", _on_story_pressed))
	box.add_child(_make_button("Quit", _on_quit_pressed))
	_info = _make_label("", 24)
	box.add_child(_info)


func _make_label(text: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	return label


func _make_button(text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(320, 80)
	button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	button.add_theme_font_size_override("font_size", 32)
	button.pressed.connect(action)
	return button


func _on_explore_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/world/first_environment.tscn")


func _on_story_pressed() -> void:
	_info.text = "" if _info.text != "" else STORY


func _on_quit_pressed() -> void:
	get_tree().quit()
