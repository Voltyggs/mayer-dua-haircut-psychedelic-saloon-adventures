extends Control

const card_size = Vector2(560, 580)
const bar_width = 480.0
const stat_size = Vector2(150, 56)
const button_size = Vector2(150, 56)

var palette: Dictionary = {}
var card: Panel
var score_value: Label
var accuracy_value: Label
var accuracy_fill: ColorRect
var buttons: Array[Button] = []
var fill_panel : Panel
var thumb: Panel
var bar_track: Panel
var stat_accuracy: Label

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	palette = _make_palette()
	_build_ui()
	_animate_in()
	
func _draw() -> void:
	backgrounds.draw(self, size, Globals.background_index)
	
func _make_palette() -> Dictionary:
	var preset : Dictionary = backgrounds.presets[clampi(Globals.background_index, 0, backgrounds.count() - 1)]
	var top : Color = preset["top"]
	var bottom : Color = preset["bottom"]
	var text : Color = top.lerp(Color.WHITE, .9)
	return {
		"text" : text,
		"text_dim" : text.lerp(top, .35),
		"card" : Color(top.darkened(.35), .92),
		"stat" : Color(top.darkened(.2), .7),
		"border" : bottom.lightened(.3),
		"accent" : bottom.lightened(.6),
		"bar_bg" : Color(1, 1, 1, .12),
		"badge" : bottom.lightened(.15),
		"button" : bottom.lightened(.08),
		"button_hover" : bottom.lightened(.2),
		"button_border" : bottom.lightened(.2),
		"lanes" : [
			bottom.lightened(.2),
			bottom.lightened(.2),
			bottom.lightened(.2),
			bottom.lightened(.8)
		]
	}
	

func _build_ui() -> void:
	card = Panel.new()
	card.position = Vector2(360, 70)
	card.size = card_size
	card.pivot_offset = card_size / 2.0
	card.add_theme_stylebox_override("panel", _style(palette["card"], 20, palette["border"], 2))
	add_child(card)
	
	var strip := ColorRect.new()
	strip.size = Vector2(card_size.x, 3)
	strip.color = palette["accent"]
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(strip)
	
	_text_block(card, "Results", Vector2(40, 30), Vector2(300, 22), 15, palette["accent"])
	_text_block(card, _track_name(), Vector2(40, 54), Vector2(300, 40), 28, palette["text"])
	_text_block(card, _meta_text(), Vector2(40, 98), Vector2(300, 26), 17, palette["text_dim"])
	
	var badge := Panel.new()
	badge.position = Vector2(400, 40)
	badge.size = Vector2(120, 120)
	badge.add_theme_stylebox_override("panel", _style(palette["badge"], 18, palette["accent"], 2))
	card.add_child(badge)
	var grade_text := _grade(Globals.final_accuracy)
	var grade_font := 80 if grade_text.length() <= 2 else 44
	_text_block(badge, grade_text, Vector2(0, 0), Vector2(120, 120), grade_font, palette["text"], HORIZONTAL_ALIGNMENT_CENTER)	
		
	var stats := [
		["Score", "0"],
		["Accuracy", ""],
		["High score", str(Globals.high_score)]
	]
	for i in stats.size():
		var panel := Panel.new()
		panel.position = Vector2(40 + i * 165, 170)
		panel.size = stat_size
		panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_theme_stylebox_override("panel", _style(palette["stat"], 14, palette["border"], 1))
		card.add_child(panel)
		_text_block(panel, stats[i][0], Vector2(10, 4), Vector2(130, 16), 12, palette["text_dim"])
		var value_label = _text_block(panel, stats[i][1], Vector2(10, 22), Vector2(130, 30), 22, palette["text"])
		if i == 0:
			score_value = value_label
		elif i == 1:
			stat_accuracy  = value_label
		
	_build_accuracy_bar()
	
	var row := HBoxContainer.new()
	row.position = Vector2(40, 470)
	row.size = Vector2(480, 56)
	row.add_theme_constant_override("separation", 15)
	card.add_child(row)
	row.add_child(_button("Retry", _on_retry_pressed))
	row.add_child(_button("Tracks", _on_tracks_pressed))
	row.add_child(_button("Menu", _on_menu_pressed))
	
func _animate_in() -> void:
	card.modulate.a = 0.0
	card.scale = Vector2(0.96, 0.96)
	var intro := create_tween().set_parallel()
	intro.tween_property(card, "modulate:a", 1.0, 0.2)
	intro.tween_property(card, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	
	var count := create_tween()
	count.tween_interval(0.25)
	count.tween_method(_set_score_text, 0.0, float(Globals.final_score), 0.9).set_ease(Tween.EASE_OUT)
	
	var acc := create_tween()
	acc.tween_interval(0.25)
	acc.tween_method(_set_accuracy_bar, 0.0, Globals.final_accuracy, 0.9)
	
func _set_score_text(value: float) -> void:
	score_value.text = str(int(round(value))) 
	
func _track_name() -> String:
	return str(Globals.selected_track.get("name", "Track"))
	
func _meta_text() -> String:
	var author := str(Globals.selected_track.get("author", "track"))
	var bpm := int(Globals.selected_track.get("bpm", Globals.bpm))
	var by := "by " + author if author != "" else "built in track"
	return "%s | BPM %d" % [by, bpm]
 
func _grade(accuracy: float) -> String:
	if accuracy >= 100.0:
		return "SSS"
	elif accuracy >= 95.0:
		return "S"
	elif accuracy >= 85.0:
		return "A"
	elif accuracy >= 75.0:
		return "B"
	elif accuracy >= 65.0:
		return "C"
	return "D"

func _text_block(parent: Node, text: String, pos: Vector2, box: Vector2, font_size: int, color: Color, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var label := Label.new()
	label.position = pos
	label.text = text
	label.size = box 
	label.custom_minimum_size = box
	label.horizontal_alignment = align
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label

func _button(text: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.custom_minimum_size = button_size
	button.add_theme_font_size_override("font_size", 22)
	button.add_theme_color_override("font_color", palette["text"])
	button.add_theme_color_override("font_hover_color", palette["text"])
	button.add_theme_color_override("font_pressed_color", palette["text"])
	button.add_theme_color_override("font_focus_color", palette["text"])
	button.add_theme_stylebox_override("normal", _button_style(palette["button"], palette["button_border"]))
	button.add_theme_stylebox_override("hover", _button_style(palette["button_hover"], palette["accent"]))
	button.add_theme_stylebox_override("pressed", _button_style(palette["button_hover"], palette["accent"]))
	button.add_theme_stylebox_override("focus", _button_style(palette["button_hover"], palette["accent"]))
	button.pressed.connect(callback)
	buttons.append(button)
	return button

func _build_accuracy_bar() -> void:
	_text_block(card, "Accuracy", Vector2(40, 284), Vector2(200, 22), 14, palette["text_dim"])
	accuracy_value = _text_block(card, "0.0%", Vector2(300, 278), Vector2(220, 30), 24, palette["text"], HORIZONTAL_ALIGNMENT_RIGHT)

	bar_track = Panel.new()
	bar_track.position = Vector2(40, 318)
	bar_track.size = Vector2(bar_width, 14)
	bar_track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar_track.add_theme_stylebox_override("panel", _style(palette["bar_bg"], 7, Color(0, 0, 0, 0), 0))
	card.add_child(bar_track)
	
	fill_panel = Panel.new()
	fill_panel.position = Vector2(40, 318)
	fill_panel.size = Vector2(0, 14)
	fill_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fill_panel.add_theme_stylebox_override("panel", _style(palette["accent"], 7, Color(0, 0, 0, 0), 0))
	card.add_child(fill_panel)
	
	var scale_marks := [
		[0.0, "D"],
		[65.0, "C"],
		[75.0, "B"],
		[85.0, "A"],
		[95.0, "S"],
		[100.0, "SSS"]
	]
	
	for mark in scale_marks:
		var x := 40.0 + bar_width * float(mark[0]) / 100
		var tick := ColorRect.new()
		tick.position = Vector2(x - 1.0, 336)
		tick.size = Vector2(2, 8)
		tick.color = palette["text_dim"]
		tick.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(tick)
		_text_block(card, str(mark[1]), Vector2(x - 20.0, 346), Vector2(40, 18), 12, palette["text_dim"], HORIZONTAL_ALIGNMENT_CENTER)
		
	thumb = Panel.new()
	thumb.size = Vector2(18, 18)
	thumb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	thumb.add_theme_stylebox_override("panel", _style(palette["text"], 9, palette["accent"], 2))
	card.add_child(thumb)
	_set_accuracy_bar(0.0)
	
func _set_accuracy_bar(value: float) -> void:
	var ratio := clampf(value / 100.0, 0.0, 1.0)
	fill_panel.size.x = bar_width * ratio
	thumb.position = Vector2(40.0 + bar_width * ratio - 9.0, 318.0 - 2.0)
	var text := String.num(value, 1) + "%"
	if accuracy_value:
		accuracy_value.text = text
	if stat_accuracy:
		stat_accuracy.text = text
	
func _style(color: Color, radius: int, border: Color, border_width: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(radius)
	style.set_border_width_all(border_width)
	style.border_color = border
	return style

func _button_style(color: Color, border: Color) -> StyleBoxFlat:
	return _style(color, 10, border, 1)
	
func _on_retry_pressed() -> void:
	get_tree().change_scene_to_file("res://Pre start.tscn")

func _on_tracks_pressed() -> void:
	get_tree().change_scene_to_file("res://track_browser.tscn")

func _on_menu_pressed() -> void:
	get_tree().change_scene_to_file("res://Main menu.tscn")
