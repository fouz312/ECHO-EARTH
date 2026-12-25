extends Node
## Loaded automatically. Gives every button and label the neon logo style.


func _ready() -> void:
	get_tree().root.theme = _make_theme()


func _make_theme() -> Theme:
	var result := Theme.new()
	var looks := {"normal": "4de8ff", "hover": "9b6bff", "pressed": "9b6bff", "focus": "c9a8ff"}
	for state: String in looks:
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.04, 0.08, 0.18, 0.9)
		style.draw_center = state != "focus"
		style.border_color = Color(looks[state])
		style.set_border_width_all(3)
		style.set_corner_radius_all(14)
		style.shadow_color = Color(Color(looks[state]), 0.35)
		style.shadow_size = 0 if state == "focus" else 10
		result.set_stylebox(state, "Button", style)
	result.set_color("font_color", "Button", Color("d8f8ff"))
	result.set_color("font_color", "Label", Color("d8f8ff"))
	return result
