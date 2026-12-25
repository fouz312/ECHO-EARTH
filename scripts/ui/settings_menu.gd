extends PanelContainer
## Settings window, opened from the main menu.

signal closed

var _waiting_action := ""
var _waiting_button: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.02, 0.03, 0.08, 0.97)
	style.set_content_margin_all(48)
	add_theme_stylebox_override("panel", style)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 18)
	add_child(box)
	box.add_child(_label("SETTINGS"))

	box.add_child(_label("Camera speed"))
	var slider := HSlider.new()
	slider.min_value = 0.3
	slider.max_value = 2.0
	slider.step = 0.1
	slider.value = GameSettings.sensitivity
	slider.custom_minimum_size = Vector2(500, 50)
	slider.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	slider.value_changed.connect(func(value: float) -> void:
		GameSettings.sensitivity = value
		GameSettings.save_settings())
	box.add_child(slider)

	var invert := CheckButton.new()
	invert.text = "Invert up/down look"
	invert.add_theme_font_size_override("font_size", 28)
	invert.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	invert.button_pressed = GameSettings.invert_y
	invert.toggled.connect(func(on: bool) -> void:
		GameSettings.invert_y = on
		GameSettings.save_settings())
	box.add_child(invert)

	# Key bindings are only useful with a keyboard.
	if not DisplayServer.is_touchscreen_available():
		var grid := GridContainer.new()
		grid.columns = 4
		box.add_child(grid)
		for action: String in GameSettings.ACTIONS:
			grid.add_child(_label(GameSettings.ACTIONS[action][0]))
			var button := Button.new()
			button.custom_minimum_size = Vector2(180, 50)
			button.text = OS.get_keycode_string(GameSettings.keys[action])
			button.pressed.connect(_wait_for_key.bind(action, button))
			grid.add_child(button)

	var back := Button.new()
	back.text = "Back"
	back.custom_minimum_size = Vector2(320, 70)
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	back.pressed.connect(func() -> void:
		closed.emit()
		queue_free())
	box.add_child(back)
	back.grab_focus()


func _label(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 30)
	return label


func _wait_for_key(action: String, button: Button) -> void:
	if _waiting_button:
		_waiting_button.text = OS.get_keycode_string(GameSettings.keys[_waiting_action])
	_waiting_action = action
	_waiting_button = button
	button.text = "Press a key..."


func _input(event: InputEvent) -> void:
	if _waiting_button == null or not (event is InputEventKey and event.pressed):
		return
	# Escape cancels; it stays reserved for the menu.
	if event.physical_keycode != KEY_ESCAPE:
		GameSettings.set_key(_waiting_action, event.physical_keycode)
	_waiting_button.text = OS.get_keycode_string(GameSettings.keys[_waiting_action])
	_waiting_button = null
	get_viewport().set_input_as_handled()
