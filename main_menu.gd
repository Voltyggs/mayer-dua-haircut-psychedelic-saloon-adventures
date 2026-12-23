extends Control

const button_size = Vector2(360, 72)
const title_text = "Mayer dua haircut psychedelic saloon adventures"
const subtitle_text = "What am I doing with my life br"
const tile_size := 56
const tile_gap := 16
const note_count := 28

var scroll_time:= 0.0
var notes: Array = []
var palette : Dictionary = {}

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	palette = _make_palette()
	_make_notes()
	_build_ui()
	
func _process(delta: float) -> void:
	scroll_time += delta
	for n in notes:
		n["y"] += n["speed"] * delta
		if n["y"] > size.y + 20.0:
			n["y"] = -20.0
			n["x"] = randf_range(0.0, size.x)
	queue_redraw()
	
func _make_notes() -> void:
	notes.clear()
	for i in note_count:
		notes.append({
			"x" : randf_range(0.0, 1280.0),
			"y" : randf_range(0.0, 720.0),
			"speed" : randf_range(30.0, 90.0),
			"alpha" : randf_range(0.15, 0.45)
		})

func _draw_notes() -> void:
	var accent: Color = palette["accent"]
	for n in notes:
		draw_rect(Rect2(n["x"], n["y"], 26.0, 8.0), Color(accent.r, accent.g ,accent.b, n["alpha"]))

func _make_palette() -> Dictionary:
	var preset : Dictionary = backgrounds.presets[clampi(Globals.background_index, 0, backgrounds.count() - 1)]
	var top : Color = preset["top"]
	var bottom : Color = preset["bottom"]
	var text : Color = top.lerp(Color.WHITE, .85)
	return{
		"text" : text,
		"text_dim" : text.lerp(top, .45),
		"frame" : Color(top.darkened(.3), .35),
		"frame_border" : bottom.lightened(.2),
		"card" : Color(top.darkened(.35), .2),
		"card_border" : bottom.lightened(.25),
		"button" : bottom.lightened(.08),
		"button_hover" : bottom.lightened(.2),
		"button_border" : bottom.lightened(.2),
		"accent" : bottom.lightened(.3),
		"divider" : bottom.lightened(.6),
		"lanes" : [
			bottom.lightened(.2),
			bottom.lightened(.4),
			bottom.lightened(.6),
			bottom.lightened(.8),
		]
	}
	
func _draw() -> void:
	backgrounds.draw(self, size, Globals.background_index)
	_draw_notes()

func _build_ui() -> void:
	var frame := Panel.new()
	frame.position = Vector2(40, 40)
	frame.size = Vector2(1200, 640)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_theme_stylebox_override("panel", _style(palette["frame"], 20, palette["frame_border"], 1))
	add_child(frame)
	
	var rule := ColorRect.new()
	rule.position = Vector2(80, 110)
	rule.size = Vector2(120, 4)
	rule.color = palette["accent"]
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(rule)
	
	_text_block(title_text, Vector2(85, 135), Vector2(620, 240), 66, Color(0, 0, 0, 0.35))
	_text_block(title_text, Vector2(80, 135), Vector2(620, 240), 66, palette["text"])
	_text_block(subtitle_text, Vector2(80, 400), Vector2(620, 36), 22, palette["text_dim"])
	
	for i in 4:
		var tile := ColorRect.new()
		tile.position = Vector2(80 + i * (tile_size + tile_gap), 440)
		tile.size = Vector2(tile_size, tile_size)
		tile.color = palette["lanes"][i]
		tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(tile)
	
	var divider := ColorRect.new()
	divider.position = Vector2(730, 150)
	divider.size = Vector2(2, 420)
	divider.color = palette["divider"]
	divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(divider)
	
	var column := VBoxContainer.new()
	column.position = Vector2(780, 300)
	column.add_theme_constant_override("separation", 16)
	add_child(column)
	column.add_child(_button("Start game", _on_start_pressed))
	column.add_child(_button("Options", _on_options_pressed))
	column.add_child(_button("Exit", _on_exit_pressed))

	_text_block("Theme: " + backgrounds.name_for(Globals.background_index), Vector2(80, 630), Vector2(500, 28), 18, palette["text_dim"])

func _text_block(text: String, pos: Vector2, box: Vector2, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.position = pos
	label.size = box
	label.custom_minimum_size = box
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	add_child(label)
	return label

func _button(text: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.custom_minimum_size = button_size
	button.add_theme_font_size_override("font_size", 26)
	button.add_theme_color_override("font_color", palette["text"])
	button.add_theme_color_override("font_hover_color", palette["text"])
	button.add_theme_color_override("font_pressed_color", palette["text"])
	button.add_theme_color_override("font_focus_color", palette["text"])
	button.add_theme_stylebox_override("normal", _button_style(palette["button"], palette["button_border"], 1))
	button.add_theme_stylebox_override("hover", _button_style(palette["button_hover"], palette["accent"], 5))
	button.add_theme_stylebox_override("pressed", _button_style(palette["button_hover"], palette["accent"], 5))
	button.add_theme_stylebox_override("focus", _button_style(palette["button_hover"], palette["accent"], 5))
	button.pressed.connect(callback)
	return button
	
func _style(color: Color, radius: int, border: Color, border_width: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(radius)
	style.set_border_width_all(border_width)
	style.border_color = border
	return style
	
func _button_style(color: Color, border: Color, stripe: int) -> StyleBoxFlat:
	var style := _style(color, 10, border, 1)
	style.border_width_left = stripe
	style.content_margin_left = 24
	return style
	
func _style_text() -> String:
	return "Background: " + backgrounds.style_name(Globals.background_style).capitalize()

func _on_style_pressed() -> void:
	Globals.background_style = posmod(Globals.background_style + 1, backgrounds.style_count())
	Globals.save_data()

func _now_text() -> String:
	var track_name := str(Globals.selected_track.get("name", ""))
	if track_name:
		return "no track selected"
	return track_name
	
func _on_start_pressed() -> void:
	get_tree().change_scene_to_file("res://track_browser.tscn")
	
func _on_options_pressed() -> void:
	get_tree().change_scene_to_file("res://options.tscn")
	
func _on_exit_pressed() -> void:
	get_tree().quit()
