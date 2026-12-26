extends Control

const panel_size := Vector2(460, 420)
const button_size := Vector2(340, 58)

var palette : Dictionary = {}
var card : Panel
var buttons : Array[Button] = []

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	palette = _make_palette()
	_build_ui()
	visibility_changed.connect(_on_visibility_changed)
	hide()
	
func _make_palette() -> Dictionary:
	var preset: Dictionary = backgrounds.presets[clampi(Globals.background_index, 0, backgrounds.count() -1)]
	var top : Color = preset["top"]
	var bottom : Color = preset["bottom"]
	var text : Color = top.lerp(Color.WHITE, .9)
	return {
		"dim" : Color(top.darkened(.5), .72),
		"card" : Color(top.darkened(.35), .92),
		"border" : bottom.lightened(.3),
		"accent" : bottom.lightened(.6),
		"text" : text,
		"text_dim" : text.lerp(top, .35),
		"button" : bottom.lightened(.08),
		"button_hover" : bottom.lightened(.2),
		"button_border" : bottom.lightened(.2)
	}

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), palette["dim"])

func _build_ui() -> void:
	card = Panel.new()
	card.position = Vector2(410, 150)
	card.size = panel_size
	card.pivot_offset = panel_size / 2.0
	card.add_theme_stylebox_override("panel", _style(palette["card"], 20, palette["border"], 2))
	add_child(card)
	
	var strip := ColorRect.new()
	strip.position = Vector2(0, 0)
	strip.size = Vector2(panel_size.x, 3)
	strip.color = palette["accent"]
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(strip)
	
	_text_block(card, "Paused", Vector2(40, 34), Vector2(380, 50), 40, palette["text"])
	
	var rule := ColorRect.new()
	rule.position = Vector2(40, 92)
	rule.size = Vector2( 90, 4)
	rule.color = palette["accent"]
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(rule)
	
	_text_block(card, _track_text(), Vector2(40, 110), Vector2(380, 30), 20, palette["text_dim"])
	
	var column := VBoxContainer.new()
	column.position = Vector2(60, 160)
	column.add_theme_constant_override("separation", 14)
	card.add_child(column)
	column.add_child(_button("Resume", _on_resume_pressed))
	column.add_child(_button("Restart", _on_restart_pressed))
	column.add_child(_button("Quit to menu", _on_quit_pressed))
	
	_text_block(card, "Esc to resume", Vector2(40, 372), Vector2(380, 24), 16, palette["text_dim"])
	
func _track_text() -> String:
	var track_name := str(Globals.selected_track.get("name", ""))
	var bpm := int(Globals.selected_track.get("bpm", Globals.bpm))
	if track_name == "":
		return "BPM %d" % bpm
	return "%s | BPM %d" % [track_name, bpm]
	
func _on_visibility_changed() -> void:
	if not visible:
		return
	card.modulate.a = 0.0
	card.scale = Vector2(0.96, 0.96)
	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(card, "modulate:a", 1.0, 0.18)
	tween.tween_property(card, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	if buttons.size() > 0:
		buttons[0].grab_focus()

func _text_block(parent: Node, text: String, pos: Vector2, box: Vector2, font_size: int, color: Color) -> Label:
	var label = Label.new()
	label.text = text
	label.position = pos
	label.size = box
	label.custom_minimum_size = box
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label

func _button(text: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.custom_minimum_size = button_size
	button.add_theme_font_size_override("font_size", 24)
	button.add_theme_color_override("font_color", palette["text"])
	button.add_theme_color_override("font_hover_color", palette["text"])
	button.add_theme_color_override("font_pressed_color", palette["text"])
	button.add_theme_color_override("font_focus_color", palette["text"])
	button.add_theme_stylebox_override("normal", _button_style(palette["button"], palette["button_border"], 1))
	button.add_theme_stylebox_override("hover", _button_style(palette["button_hover"], palette["accent"], 5))
	button.add_theme_stylebox_override("pressed", _button_style(palette["button_hover"], palette["accent"], 5))
	button.add_theme_stylebox_override("focus", _button_style(palette["button_hover"], palette["accent"], 5))
	button.pressed.connect(callback)
	buttons.append(button)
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

func _on_resume_pressed() -> void:
	get_tree().paused = false
	hide()

func _on_restart_pressed() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()
	
func _on_quit_pressed() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://Main menu.tscn")

func _input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel"):
		return
	get_viewport().set_input_as_handled()
	if visible:
		_on_resume_pressed()
	else:
		get_tree().paused = true
		show()
