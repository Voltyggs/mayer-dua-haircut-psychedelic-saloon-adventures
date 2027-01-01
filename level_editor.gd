extends Control

const peak_count := 240
const samples_per_bucket := 64
const chunk_frames := 8192
const chunks_per_yield := 8
const sample_step := 16

var palette: Dictionary = {}
var track : Dictionary = {}
var content: Control
var name_edit: LineEdit
var author_edit: LineEdit
var cover_rect: TextureRect
var bpm_value: Label
var length_value: Label
var notes_value: Label
var saved_value: Label
var status_label: Label
var wave: Control
var start_button: Button
var stop_button: Button
var record_button: Button
var preview: AudioStreamPlayer
var audio_dialog: FileDialog
var cover_dialog: FileDialog
var peaks := PackedFloat32Array()
var playhead_time := 0.0
var track_length := 0.0
var waveform_job := 0
var wave_loading := false
var decode_progress := 0.0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	track = customtracks.load_track(Globals.editing_track_id)
	if track.is_empty():
		get_tree().change_scene_to_file("res://track_browser.tscn")
		return
	palette = _make_palette()
	preview = AudioStreamPlayer.new()
	add_child(preview)
	_build_ui()
	_build_dialogs()
	name_edit.text = str(track.get("name", ""))
	author_edit.text = str(track.get("auhtor", ""))
	_refresh_all()
	_animate_in()
	
func _process(delta: float) -> void:
	if preview.playing:
		playhead_time = preview.get_playback_position()
		wave.queue_redraw()

func _draw() -> void:
	backgrounds.draw(self, size, Globals.background_index)
	
func _make_palette() -> Dictionary:
	var preset: Dictionary = backgrounds.presets[clampi(Globals.background_index, 0, backgrounds.count() - 1)]
	var top: Color = preset["top"]
	var bottom : Color = preset["bottom"] 
	var text : Color = top.lerp(Color.WHITE, .9)
	return {
		"text": text,
		"text_dim" : text.lerp(top, .35),
		"card" : Color(top.darkened(.35), .92),
		"stat" : Color(top.darkened(.2), .7),
		"border" : bottom.lightened(.3),
		"accent" : bottom.lightened(.6),
		"button" : bottom.lightened(.08),
		"button_hover" : bottom.lightened(.3),
		"button_border" : bottom.lightened(.3),
		"danger": Color(0.48, 0.23, 0.18),
		"danger_border": Color(0.79, 0.48, 0.42),
		"error": Color(1.0, 0.55, 0.5)
	}

func _build_ui() -> void:
	content = Control.new()
	content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	content.pivot_offset = Vector2(640, 360)
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(content)
	
	_panel(Rect2(40, 30, 1200, 660), palette["card"], 20, palette["border"], 2)
	_label("LEVEL EDITOR", Rect2(72, 62, 180, 24), 15, palette["accent"])
	status_label = _label("", Rect2(260, 62, 800, 24), 14, palette["text_dim"])
	_button("Back", Rect2(1100, 50, 120, 40), _on_back_pressed)
	
	_label("TRACK NAME", Rect2(72, 126, 340, 18), 13, palette["text_dim"])
	name_edit = _line_edit(Rect2(72, 146, 340, 42), "Track name")
	_label("AUTHOR NAME", Rect2(72, 208, 340, 18), 13, palette["text_dim"])
	author_edit = _line_edit(Rect2(72, 228, 340, 42), "Simon woof woof barker AKA petric jen 🥁🔥 ayonah sus")
	
	_button("Save", Rect2(72, 300, 340, 46), _on_save_pressed, "primary")
	_button("Import audio", Rect2(72, 360, 340, 46), _on_import_audio_pressed)
	_button("Import cover", Rect2(72, 420, 340, 46), _on_import_cover_pressed)
	start_button = _button("Start preview", Rect2(72, 480, 164, 46), _on_start_pressed)
	stop_button = _button("Stop Preview", Rect2(248, 480, 164, 46), _on_stop_pressed)

	_panel(Rect2(460, 130, 330, 340), palette["stat"], 16, palette["border"], 1)
	cover_rect = TextureRect.new()
	cover_rect.position = Vector2(460, 130)
	cover_rect.size = Vector2(330, 340)
	cover_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	cover_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	cover_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(cover_rect)
		
	_panel(Rect2(820, 130, 400, 340), palette["stat"], 16, palette["border"], 1)
	_label("DETAILS", Rect2(846, 160, 300, 18), 12, palette["accent"])
	bpm_value = _detail_row("BPM", 222)
	length_value = _detail_row("Length", 282)
	notes_value = _detail_row("Notes", 342)
	saved_value = _detail_row("Last saved", 402)
	
	_panel(Rect2(72, 572, 960, 66), Color(0, 0, 0, 0.25), 12, palette["button_border"], 1)
	wave = Control.new()
	wave.position = Vector2(84, 580)
	wave.size = Vector2(936, 50)
	wave.mouse_filter = Control.MOUSE_FILTER_STOP
	wave.draw.connect(_on_wave_draw)
	wave.gui_input.connect(_on_wave_input)
	content.add_child(wave)
	
	record_button = _button("Record", Rect2(1052, 580, 180, 50), _on_record_pressed, "danger", )
	
func _build_dialogs() -> void:
	audio_dialog = FileDialog.new()
	audio_dialog.access = FileDialog.ACCESS_FILESYSTEM
	audio_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	audio_dialog.filters = PackedStringArray(["*.wav, *.ogg, *.mp3 ; Audio files"])
	audio_dialog.file_selected.connect(_on_audio_file_selected)
	add_child(audio_dialog)
	
	cover_dialog = FileDialog.new()
	cover_dialog.access = FileDialog.ACCESS_FILESYSTEM
	cover_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	cover_dialog.filters = PackedStringArray(["*.png, *.jpg, *.jpeg, *.webp ; Images"])
	cover_dialog.file_selected.connect(_on_cover_file_selected)
	add_child(cover_dialog)
	
func _refresh_all() -> void:
	_refresh_cover()
	_rebuild_waveform()
	_refresh_details()
	_refresh_buttons()

func _refresh_cover() -> void:
	var cover_path := str(track.get("cover_path", ""))
	cover_rect.texture = null if cover_path == "" else customtracks.load_cover_texture(cover_path)
	
func _rebuild_waveform() -> void:
	waveform_job += 1
	peaks = PackedFloat32Array()
	playhead_time = 0.0
	wave_loading = false
	decode_progress = 0.0
	var path := str(track.get("stream", ""))
	var stream : AudioStream = null
	if path != "":
		stream = customtracks.load_audio_stream(path)
	track_length = stream.get_length() if stream != null else 0.0
	wave.queue_redraw()
	if stream == null:
		return
	if path.to_lower().ends_with(".wav"):
		peaks = _peaks_from_wav(path, peak_count)
		wave.queue_redraw()
	else:
		_decode_peaks_async(stream, waveform_job)

func _decode_peaks_async(stream: AudioStream, job: int) -> void:
	var rate := AudioServer.get_mix_rate()
	var length := stream.get_length()
	if length <= 0.0:
		_show_status("Could not read waveform", false)
		return
	var total_frames := int(length * rate)
	var frames_per_bucket := float(total_frames) / peak_count
	var result := PackedFloat32Array()
	result.resize(peak_count)
	var playback := stream.instantiate_playback()
	if playback == null:
		_show_status("Could not read waveform", false)
		return
		
	wave_loading = true
	playback.start(0.0)
	var done := 0
	var chunks := 0
	while done < total_frames:
		var want := mini(chunk_frames, total_frames - done)
		var block := playback.mix_audio(1.0, want)
		if block.is_empty():
			break
		for i in range(0, block.size(), sample_step):
			var frame := block[i]
			var amp := maxf(absf(frame.x), abs(frame.y))
			var bucket := mini(peak_count - 1, int((done + i) / frames_per_bucket))
			if amp > result[bucket]:
				result[bucket] = amp
		done += block.size()
		chunks += 1
		if chunks % chunks_per_yield == 0:
			decode_progress = float(done) / float(total_frames)
			wave.queue_redraw()
			await get_tree().process_frame
			if job != waveform_job:
				playback.stop()
				return
	playback.stop()
	if job != waveform_job:
		return
		
	wave_loading = false
	var global_max := 0.0
	for b in peak_count:
		global_max = maxf(global_max, result[b])
	if global_max <= 0.0:
		_show_status("Could not read the waveform", false)
		wave.queue_redraw()
		return
	for b in peak_count:
		result[b] = result[b] / global_max
	peaks = result
	wave.queue_redraw()
	
func _refresh_details() -> void:
	bpm_value.text = _bpm_text()
	length_value.text = _length_text()
	notes_value.text = str(_note_count())
	saved_value.text = _last_saved_text()
	
func _bpm_text() -> String:
	var bpm := float(track.get("bpm", 0.0))
	if bpm <= 0.0:
		return "---"
	return str(int(round(bpm)))

func _length_text() -> String:
	if track_length <= 0.0:
		return "---"
	var total_seconds := int(track_length)
	return "%d:%02d" % [total_seconds / 60, total_seconds % 60]
	
func _last_saved_text() -> String:
	var path := customtracks.folder_for(str(track["id"])) + "/track.json"
	if not FileAccess.file_exists(path):
		return "never"
	var local_unix := FileAccess.get_modified_time(path) + _local_offset_seconds()
	var dt := Time.get_datetime_dict_from_unix_time(local_unix)
	return "%04d-%02d-%02d %02d:%02d" % [dt["year"], dt["month"], dt["day"], dt["hour"], dt["minute"]]

func _local_offset_seconds() -> int:
	var local := Time.get_datetime_dict_from_system(false)
	var utc := Time.get_datetime_dict_from_system(true)
	return Time.get_unix_time_from_datetime_dict(local) - Time.get_unix_time_from_datetime_dict(utc)

func _note_count() -> int:
	var total := 0
	for lane in track.get("notes", []):
		total += lane.size()
	for lane in track.get("longnotes", []):
		total += lane.size()
	return total

func _refresh_buttons() -> void:
	var has_audio := str(track.get("stream", "")) != ""
	start_button.disabled = not has_audio
	stop_button.disabled = not has_audio
	record_button.disabled = not has_audio

func _commit_fields() -> void:
	var entered := name_edit.text.strip_edges()
	track["name"] = entered if entered != "" else "Untitled"
	track["author"] = author_edit.text.strip_edges()

func _show_status(text: String, ok : bool) -> void:
	status_label.text = text
	status_label.add_theme_color_override("font_color", palette["accent"] if ok else palette["error"])

func _on_save_pressed() -> void:
	_commit_fields()
	if customtracks.save_track(track):
		_refresh_details()
		_show_status("Saved", true)
	else:
		_show_status("Could not save the track", false)

func _on_import_audio_pressed() -> void:
	audio_dialog.popup_centered(Vector2i(700, 500))

func _on_audio_file_selected(path: String) -> void:
	_commit_fields()
	if customtracks.import_audio_file(track, path):
		customtracks.save_track(track)
		preview.stop()
		preview.stream = null
		_refresh_all()
		_show_status("Audio imported", true)
	else:
		_show_status("Could not import that file", false)

func _on_import_cover_pressed() -> void:
	cover_dialog.popup_centered(Vector2i(700, 500))

func _on_cover_file_selected(path: String) -> void:
	_commit_fields()
	if customtracks.import_cover_file(track, path):
		customtracks.save_track(track)
		_refresh_cover()
		_show_status("Cover imported", true)
	else:
		_show_status("Could not import that image", false)

func _on_start_pressed() -> void:
	if str(track.get("stream", "")) == "":
		return
	if preview.stream == null:
		preview.stream = Globals.streams_for(str(track["stream"]))
		return
	playhead_time = 0.0
	preview.play(0.0)
	_show_status("Playing", true)
	
func _on_stop_pressed() -> void:
	preview.stop()
	_show_status("Stopped", true)
	
func _on_record_pressed() -> void:
	_commit_fields()
	customtracks.save_track(track)
	preview.stop()
	if ResourceLoader.exists("res://track_recorder.tscn"):
		get_tree().change_scene_to_file("res://track_recorder.tscn")
	else:
		_show_status("The recorder isn't built yet", false)

func _on_back_pressed() -> void:
	preview.stop()
	get_tree().change_scene_to_file("res://track_browser.tscn")
	
func _on_wave_draw() -> void:
	var area := wave.size
	var mid := area.y * 0.5
	var accent : Color = palette["accent"]
	if peaks.is_empty():
		wave.draw_line(Vector2(0, mid), Vector2(area.x, mid), palette["text_dim"], 1.0)
	else:
		var bar_width := area.x / peaks.size()
		for i in peaks.size():
			var half := maxf(1.5, peaks[i] * mid)
			wave.draw_rect(Rect2(i * bar_width, mid - half, maxf(1.0, bar_width - 1.5), half * 2.0), Color(accent.r, accent.g, accent.b, 0.8))
	if track_length > 0.0:
		var x := clampf(playhead_time / track_length, 0.0, 1.0) * area.x
		wave.draw_line(Vector2(x, 0), Vector2(x, area.y), palette["text"], 2.0)

func _on_wave_input(event: InputEvent) -> void:
	var mouse := event as InputEventMouseButton
	if mouse == null or not mouse.pressed or mouse.button_index != MOUSE_BUTTON_LEFT:
		return
	if track_length <= 0.0 or str(track.get("stream", "")) == "":
		return
	var target := clampf(mouse.position.x / wave.size.x, 0.0, 1.0) * track_length
	if preview.stream == null:
		preview.stream = Globals.streams_for(str(track["stream"]))
	preview.play(target)
	playhead_time = target
	wave.queue_redraw()
	
func _peaks_from_wav(path: String, count: int) -> PackedFloat32Array:
	var result := PackedFloat32Array()
	result.resize(count)
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return result
	var data := file.get_buffer(file.get_length())
	file.close()
	if data.size() < 12 or data.slice(0, 4).get_string_from_ascii() != "RIFF" or data.slice(8, 12).get_string_from_ascii() != "WAVE":
		return result

	var format_tag := 1
	var channels := 1 
	var bits := 16
	var pcm_start := -1
	var pcm_size := 0
	var pos := 12
	while pos + 8 <= data.size():
		var chunk_id := data.slice(pos, pos + 4).get_string_from_ascii()
		var chunk_size := data.decode_u32(pos + 4)
		var body := pos + 8 
		if chunk_id == "fmt ":
			format_tag = data.decode_u16(body)
			channels = data.decode_u16(body + 2)
			bits = data.decode_u16(body + 14)
		elif chunk_id == "data":
			pcm_start = body
			pcm_size = mini(chunk_size, data.size() - body)
			break
		pos = body + chunk_size + (chunk_size % 2)
	
	if pcm_start < 0 or channels < 1 or bits < 8:
		return result
	var bytes_per_sample := bits / 8
	var frame_size := bytes_per_sample * channels
	var frames := pcm_size / frame_size
	if frames <= 0:
		return result
		
	var frames_per_bucket := float(frames) / count
	var global_max := 0.0
	for b in count:
		var first := int(b * frames_per_bucket)
		var last := mini(frames, int((b + 1) * frames_per_bucket))
		var step := maxi(1, (last - first) / samples_per_bucket)
		var peak := 0.0
		for f in range(first, last, step):
			var offset := pcm_start + f * frame_size
			for c in channels:
				var sample := _read_sample(data, offset + c * bytes_per_sample, bits, format_tag)
				peak = maxf(peak, absf(sample))
		result[b] = peak
		global_max = maxf(global_max, peak)
	if global_max > 0.0:
		for b in count:
			result[b] = result[b] / global_max
	return result

func _read_sample(data: PackedByteArray, offset: int, bits: int, format_tag: int) -> float:
	if offset + bits / 8 > data.size():
		return 0.0
	if format_tag == 3 and bits == 32:
		return data.decode_float(offset)
	match bits:
		8:
			return(data[offset] - 128) / 128.0
		16:
			return data.decode_s16(offset) / 32768.0
		24:
			var value := data[offset] | (data[offset + 1] << 8) | (data[offset + 2] << 16)
			if value & 0x800000:
				value -= 0x1000000
			return value / 8388608.0
		32:
			return data.decode_s32(offset) / 2147483648.0
	
	return 0.0

func _animate_in() -> void:
	content.modulate.a = 0.0
	content.scale = Vector2(0.96, 0.96)
	var intro := create_tween().set_parallel()
	intro.tween_property(content, "modulate:a", 1.0, 0.2)
	intro.tween_property(content, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	
func _panel(rect: Rect2, color: Color, radius: int, border: Color, border_width: int) -> Panel:
	var panel := Panel.new()
	panel.position = rect.position
	panel.size = rect.size
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", _style(color, radius, border, border_width))
	content.add_child(panel)
	return panel

func _label(text: String, rect: Rect2, font_size: int, color: Color, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var label := Label.new()
	label.text = text
	label.position = rect.position
	label.size = rect.size
	label.horizontal_alignment = align
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	content.add_child(label)
	return label
	
func _detail_row(title: String, y: float) -> Label:
	_label(title, Rect2(846, y - 20, 200, 26), 14, palette["text_dim"])
	var value := _label("", Rect2(994, y - 22, 200, 30), 22, palette["text"], HORIZONTAL_ALIGNMENT_RIGHT)
	_panel(Rect2(846, y + 20, 348, 1), palette["border"], 0, palette["border"], 0)
	return value
	
func _line_edit(rect: Rect2, placeholder: String) -> LineEdit:
	var edit := LineEdit.new()
	edit.position = rect.position
	edit.size = rect.size
	edit.placeholder_text = placeholder
	edit.add_theme_font_size_override("font_size", 17)
	edit.add_theme_color_override("font_color", palette["text"])
	edit.add_theme_color_override("font_placeholder_color", palette["text_dim"])
	edit.add_theme_stylebox_override("normal", _box_style(palette["button"], palette["button_border"]))
	edit.add_theme_stylebox_override("focus", _box_style(palette["button_hover"], palette["accent"]))
	content.add_child(edit)
	return edit
	
func _button(text: String, rect: Rect2, callback: Callable, kind := "") -> Button:
	var button := Button.new()
	button.text = text
	button.position = rect.position
	button.size = rect.size
	button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.add_theme_font_size_override("font_size", 17)
	button.add_theme_color_override("font_color", palette["text"])
	button.add_theme_color_override("font_hover_color", palette["text"])
	button.add_theme_color_override("font_pressed_color", palette["text"])
	button.add_theme_color_override("font_focus_color", palette["text"])
	button.add_theme_color_override("font_hover_color", palette["text"])
	button.add_theme_color_override("font_disabled_color", palette["text_dim"])
	
	var fill : Color = palette["button"]
	var edge : Color = palette["button_border"]
	if kind == "primary":
		fill = palette["button_hover"]
		edge = palette["accent"]
	elif kind == "danger":
		fill = palette["danger"]
		edge = palette["danger_border"]
	button.add_theme_stylebox_override("normal", _box_style(fill, edge))
	button.add_theme_stylebox_override("hover", _box_style(palette["button_hover"], palette["accent"], 2))
	button.add_theme_stylebox_override("pressed", _box_style(palette["button_hover"], palette["accent"], 2))
	button.add_theme_stylebox_override("focus", _box_style(palette["button_hover"], palette["accent"], 2))
	button.add_theme_stylebox_override("disabled", _box_style(palette["stat"], palette["button_border"]))
	button.pressed.connect(callback)
	content.add_child(button)
	return button
	
func _box_style(color: Color, border: Color, border_width: int = 1) -> StyleBoxFlat:
	var style := _style(color, 10, border, border_width)
	style.content_margin_left = 16
	style.content_margin_right = 16
	return style

func _style(color: Color, radius: int, border: Color, border_width: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(radius)
	style.set_border_width_all(border_width)
	style.border_color = border
	return style
