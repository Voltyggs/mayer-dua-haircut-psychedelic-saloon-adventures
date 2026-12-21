extends Control

const button_size = Vector2(360, 72)
const title_text = "Mayer dua haircut psychedelic saloon adventures"
const subtitle_text = "What am I doing with my life br"

var palette : Dictionary = {}

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	palette = _make_palette()
	_build_ui()
	
func _make_palette() -> Dictionary:
	var preset : Dictionary = backgrounds.presets[clampi(Globals.background_index, 0, backgrounds.count() - 1)]
	var top : Color = preset["top"]
	var bottom : Color = preset["bottom"]
	var text : Color = top.lerp(Color.WHITE, .85)
	return{
		"border" : bottom.lightened(.35),
		"button" : bottom.lightened(.15),
		"button_hover" : bottom.lightened(.3),
		"text" : text,
		"text_off" : text.lerp(top, .55)
	}
	
func _draw() -> void:
	backgrounds.draw(self, size, Globals.background_index)

func _build_ui() -> void:
	var title := _label(title_text, 64)
	title.position = Vector2(40, 110)
	title.size = Vector2(1200, 150)
	title.custom_minimum_size = title.size
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.autowrap_mode =TextServer.AUTOWRAP_WORD_SMART
	add_child(title)
	
	var subtitle := _label(subtitle_text, 26) 
	subtitle.position = Vector2(40, 270)
	subtitle.size = Vector2(1200, 40)
	subtitle.custom_minimum_size = subtitle.size
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(subtitle)
	
	var column := VBoxContainer.new()
	column.position = Vector2(460, 340)
	column.add_theme_constant_override("separation", 18)
	add_child(column)
	
	column.add_child(_button("Start game", 30, _on_start_pressed))
	column.add_child(_button("Options", 30, _on_options_pressed))
	column.add_child(_button("Exit", 30, _on_exit_pressed))

func _label(text: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", palette["text"])
	return label

func _button(text: String, font_size: int, callback: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = button_size
	button.add_theme_font_size_override("font_size", font_size)
	button.add_theme_color_override("font_color", palette["text"])
	button.add_theme_color_override("font_hover_color", palette["text"])
	button.add_theme_color_override("font_pressed_color", palette["text"])
	button.add_theme_color_override("font_focus_color", palette["text"])
	button.add_theme_stylebox_override("normal", _box(palette["button"], 14))
	button.add_theme_stylebox_override("hover", _box(palette["button_hover"], 14))
	button.add_theme_stylebox_override("pressed", _box(palette["button_hover"], 14))
	button.add_theme_stylebox_override("focus", _box(palette["button_hover"], 14))
	button.pressed.connect(callback)
	return button
	
func _box(color: Color, radius: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(radius)
	return style

func _on_start_pressed() -> void:
	get_tree().change_scene_to_file("res://track_browser.tscn")
	
func _on_options_pressed() -> void:
	get_tree().change_scene_to_file("res://options.tscn")
	
func _on_exit_pressed() -> void:
	get_tree().quit()
