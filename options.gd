extends Control

const card_size := Vector2(640, 640)

var palette: Dictionary = {}
var card: PanelContainer
var volume_value : Label
var volume_slider: HSlider
var mute_button: Button
var fullscreen_button: Button
var background_option: OptionButton
var style_option : OptionButton
var swatch: Control
var swatch_label: Label
var back_button : Button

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
		"button" : bottom.lightened(.08),
		"button_hover" : bottom.lightened(.2),
		"button_border" : bottom.lightened(.2),
		"lanes" : [
			bottom.lightened(.2),
			bottom.lightened(.4),
			bottom.lightened(.6),
			bottom.lightened(.8)
		]
	}

func _build_ui() -> void:
	card = PanelContainer.new()
	card.custom_minimum_size = card_size
	card.position = ((get_viewport_rect().size - card_size) / 2.0).floor()
	card.size = card_size
	card.pivot_offset = card_size / 2
	card.add_theme_stylebox_override("panel", _style(palette["card"], 20, palette["border"], 2))
	add_child(card)
	
	var pad := MarginContainer.new()
	pad.add_theme_constant_override("margin_left", 40)
	pad.add_theme_constant_override("margin_top", 40)
	pad.add_theme_constant_override("margin_right", 40)
	pad.add_theme_constant_override("margin_bottom", 40)
	card.add_child(pad)
	
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 18)
	pad.add_child(root)
	
	var header := HBoxContainer.new()
	root.add_child(header)
	var titles := VBoxContainer.new()
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(titles)
	titles.add_child(_label("OPTIONS", 15, palette["accent"]))
	titles.add_child(_label("Settings", 30, palette["text"]))
	titles.add_child(_label("Tune sound, looks and controls", 16, palette["text_dim"]))
	back_button = _make_button("Back", _on_back_pressed, Vector2(160, 44))
	back_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(back_button)
	
	var sound_header := HBoxContainer.new()
	root.add_child(sound_header)
	sound_header.add_child(_label("SOUND", 13, palette["text_dim"]))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sound_header.add_child(spacer)
	volume_value = _label("", 22, palette["text"], HORIZONTAL_ALIGNMENT_RIGHT)
	sound_header.add_child(volume_value)
	
	volume_slider = HSlider.new()
	volume_slider.custom_minimum_size = Vector2(0, 20)
	volume_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	volume_slider.min_value = 0.0
	volume_slider.max_value = 1.0
	volume_slider.step = 0.01
	volume_slider.value = Globals.volume
	volume_slider.value_changed.connect(_on_volume_changed)
	root.add_child(volume_slider)
	_on_volume_changed(Globals.volume)

	var toggles := HBoxContainer.new()
	toggles.add_theme_constant_override("separation", 14)
	root.add_child(toggles)
	var master := AudioServer.get_bus_index("Master")
	mute_button = _toggle("Mute", AudioServer.is_bus_mute(master), _on_mute_toggled)
	var is_fullscreen := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	fullscreen_button = _toggle("Fullscreen", is_fullscreen, _on_fullscreen_toggled)
	toggles.add_child(mute_button)
	toggles.add_child(fullscreen_button)
	
	root.add_child(_label("LOOK", 13, palette["text_dim"]))
	var look := HBoxContainer.new()
	look.add_theme_constant_override("separation", 14)
	root.add_child(look)
	background_option = _dropdown(_background_names(), Globals.background_index, _on_background_selected)
	look.add_child(_field("Background", background_option))
	style_option = _dropdown(_style_names(), Globals.background_style, _on_style_selected)
	look.add_child(_field("Background style", style_option))
	
	swatch = Control.new()
	swatch.custom_minimum_size = Vector2(0, 84)
	swatch.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	swatch.clip_contents = true
	swatch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	swatch.draw.connect(_on_swatch_draw)
	root.add_child(swatch)
	swatch_label = _label("", 16, palette["text"])
	swatch_label.position = Vector2(20, 26)
	swatch.add_child(swatch_label)
	_update_swatch_label()
	
	root.add_child(_label("CONTROLS", 13, palette["text_dim"]))
	var chips := HBoxContainer.new()
	chips.add_theme_constant_override("separation", 12)
	root.add_child(chips)
	for i in 4:
		var chip := PanelContainer.new()
		chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		chip.custom_minimum_size = Vector2(0, 40)
		chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chip.add_theme_stylebox_override("panel", _style(palette["stat"], 8, palette["lanes"][i], 1))
		var key := _label(str(i + 1), 16, palette["text"], HORIZONTAL_ALIGNMENT_CENTER)
		key.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		chip.add_child(key)
		chips.add_child(chip)

	root.add_child(_label("Key rebinding comes later", 13, palette["text_dim"]))
	
func _on_volume_changed(value:float) -> void:
	Globals.volume = value
	Globals._setvolume(value)
	volume_value.text = "%d%%" % int(round(value * 100.0))
	
func _on_mute_toggled(pressed: bool) -> void:
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Master"), pressed)

func _on_fullscreen_toggled(pressed: bool) -> void:
	var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if pressed else DisplayServer.WINDOW_MODE_WINDOWED
	DisplayServer.window_set_mode(mode)

func _on_background_selected(index: int) -> void:
	Globals.background_index = index
	Globals.save_data()
	get_tree().reload_current_scene()
	
func _on_style_selected(index: int) -> void:
	Globals.background_style = index
	Globals.save_data()
	_update_swatch_label()
	swatch.queue_redraw()
	queue_redraw()

func _on_swatch_draw() -> void:
	backgrounds.draw(swatch, swatch.size, Globals.background_index)
	swatch.draw_rect(Rect2(Vector2.ZERO, swatch.size), palette["border"], false, 1.0)

func _update_swatch_label() -> void:
	var theme_name := backgrounds.name_for(Globals.background_index).capitalize()
	var style_name := backgrounds.style_name(Globals.background_style).capitalize()
	swatch_label.text = "Preview: %s, %s" % [theme_name, style_name]
	
func _toggle(label: String, pressed: bool, callback: Callable) -> Button:
	var button := Button.new()
	button.toggle_mode = true
	button.button_pressed = pressed
	button.custom_minimum_size = Vector2(190, 44)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.text = "%s: %s" % [label, "on" if pressed else "off"]
	_style_button(button, 18)
	button.toggled.connect(_on_toggle.bind(button, label, callback))
	return button
	
func _on_toggle(pressed: bool, button: Button, label: String, callback: Callable) -> void:
	button.text = "%s: %s" % [label, "on" if pressed else "off"]
	callback.call(pressed)
	
func _dropdown(names: Array, selected: int, callback: Callable) -> OptionButton:
	var option := OptionButton.new()
	option.add_theme_font_size_override("font_size", 20)
	option.add_theme_color_override("font_color", palette["text"])
	option.add_theme_color_override("font_hover_color", palette["text"])
	option.add_theme_color_override("font_pressed_color", palette["text"])
	option.add_theme_color_override("font_focus_color", palette["text"])
	option.add_theme_stylebox_override("normal", _dropdown_style(palette["button"], palette["button_border"]))
	option.add_theme_stylebox_override("hover", _dropdown_style(palette["button_hover"], palette["accent"]))
	option.add_theme_stylebox_override("pressed", _dropdown_style(palette["button_hover"], palette["accent"]))
	option.add_theme_stylebox_override("focus", _dropdown_style(palette["button_hover"], palette["accent"]))
	for i in names.size():
		option.add_item(names[i], i)
	option.select(selected)
	option.item_selected.connect(callback)
	return option
	
func _background_names() -> Array:
	var names := []
	for i in backgrounds.count():
		names.append(backgrounds.name_for(i).capitalize())
	return names

func _style_names() -> Array:
	var names := []
	for i in backgrounds.style_count():
		names.append(backgrounds.style_name(i).capitalize())
	return names

func _animate_in() -> void:
	card.modulate.a = 0.0
	card.scale = Vector2(0.96, 0.96)
	var intro := create_tween().set_parallel()
	intro.tween_property(card, "modulate:a", 1.0, 0.2)
	intro.tween_property(card, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	
func _style_button(button: Button, font_size: int) -> void: 
	button.add_theme_font_size_override("font_size", font_size)
	button.add_theme_stylebox_override("normal", _button_style(palette["button"], palette["button_border"]))
	button.add_theme_stylebox_override("hover", _button_style(palette["button_hover"], palette["accent"]))
	button.add_theme_stylebox_override("pressed", _button_style(palette["button_hover"], palette["accent"]))
	button.add_theme_stylebox_override("focus", _button_style(palette["button_hover"], palette["accent"]))

	
func _style(color: Color, radius: int, border: Color, border_width: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(radius)
	style.set_border_width_all(border_width)
	style.border_color = border
	return style

func _label(text: String, font_size: int, color: Color, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = align
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label

func _make_button(text: String, callback: Callable, button_size: Vector2) -> Button:
	var button := Button.new()
	button.text = text
	button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.custom_minimum_size = button_size
	_style_button(button, 20)
	button.pressed.connect(callback)
	return button


func _field(label_text: String, control: Control) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 6)
	column.add_child(_label(label_text, 14, palette["text_dim"]))
	column.add_child(control)
	return column

func _button_style(color: Color, border: Color) -> StyleBoxFlat:
	var style := _style(color, 10, border, 1)
	style.content_margin_left = 16
	style.content_margin_right = 16
	return style
	
func _dropdown_style(color: Color, border: Color) -> StyleBoxFlat:
	var style := _style(color, 10, border, 1)
	style.content_margin_left = 18
	style.content_margin_right = 18
	return style

func _on_back_pressed() -> void:
	get_tree().change_scene_to_file("res://Main menu.tscn")
