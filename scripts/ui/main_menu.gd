extends Control
## Main menu with the logo, save slot buttons, settings and story.

const LOGO := preload("res://assets/branding/logo.png")
const SettingsMenu := preload("res://scripts/ui/settings_menu.gd")
const WORLD := "res://scenes/world/first_environment.tscn"
const STORY := "Year 4892. The Void Reapers hunt the PowerSpheres. Your old ship, DRIFTER-01, is waiting."

var _info: Label
var _new_button: Button
var _confirm_new := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var background := ColorRect.new()
	background.color = LOGO.get_image().get_pixel(60, 60)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.add_theme_constant_override("separation", 12)
	add_child(box)

	var logo := TextureRect.new()
	logo.texture = LOGO
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(logo)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 20)
	box.add_child(row)

	var first: Button
	if SaveManager.has_save():
		first = _add_button(row, "Continue", _play)
	_new_button = _add_button(row, "New Game", _on_new_pressed)
	_add_button(row, "Settings", _on_settings_pressed)
	_add_button(row, "Story", _on_story_pressed)
	_add_button(row, "Quit", get_tree().quit)
	# Lets a keyboard or controller move between buttons.
	(first if first else _new_button).grab_focus()

	_info = Label.new()
	_info.custom_minimum_size.y = 60
	_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_info.add_theme_font_size_override("font_size", 24)
	box.add_child(_info)


func _add_button(row: HBoxContainer, text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(210, 80)
	button.add_theme_font_size_override("font_size", 30)
	button.pressed.connect(action)
	row.add_child(button)
	return button


func _play() -> void:
	get_tree().change_scene_to_file(WORLD)


func _on_new_pressed() -> void:
	# Ask twice before erasing a save.
	if SaveManager.has_save() and not _confirm_new:
		_confirm_new = true
		_new_button.text = "Erase save?"
		_info.text = "Press again to erase your save and start over."
		return
	SaveManager.delete_save()
	_play()


func _on_settings_pressed() -> void:
	var menu := SettingsMenu.new()
	menu.closed.connect(func() -> void: _new_button.grab_focus())
	add_child(menu)


func _on_story_pressed() -> void:
	_info.text = "" if _info.text == STORY else STORY
