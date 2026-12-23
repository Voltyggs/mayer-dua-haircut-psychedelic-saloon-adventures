class_name backgrounds
extends RefCounted

const style_names := ["plain", "lanes", "floor"]

static var presets := [
	{
	"name" : "forest",
	"top" : Color(.08, .18, .15),
	"bottom" : Color(.17, .38, .31),
	"lane" : Color(1, 1, 1, .12)
},
{
	"name": "midnight",
	"top": Color(.04, .05, .12),
	"bottom" : Color(.12, .14, .32),
	"lane" : Color(.5, .6, 1, .12)
},
{
	"name" : "ember",
	"top" : Color(.22, .07, .05),
	"bottom" : Color(.45, .2, .1),
	"lane" : Color(1, .07, .04, .12)
}
]

static func count() -> int:
	return presets.size()
	
static func name_for(index : int) -> String:
	return str(presets[clampi(index, 0, presets.size() -1)]["name"])
	
static func style_count() -> int:
	return style_names.size()

static func style_name(index: int) -> String:
	return style_names[posmod(index, style_names.size())]
	
static func draw(canvas : CanvasItem, area : Vector2, index : int, scroll := 0.00) -> void:
	var preset : Dictionary = presets[clampi(index, 0, presets.size() - 1)]
	var top: Color = preset["top"]
	var bottom: Color = preset["bottom"]
	var lane: Color = preset["lane"]
	var accent : Color = bottom.lightened(.6)
	_gradient(canvas, area, top, bottom)
	_clouds(canvas, area, scroll)
	var style := posmod(Globals.background_style, style_names.size())
	if style == 1:
		_lanes(canvas, area, lane)
	elif style == 2:
		_floor(canvas, area, accent, lane, scroll)
	
static func _clouds(canvas: CanvasItem, area: Vector2, scroll: float) -> void:
	var layout := [
		[0.12, 0.16, 1.0],
		[0.42, 0.08, 0.7],
		[0.74, 0.20, 1.3],
		[0.93, 0.10, 0.6],
	]
	var puffs := [
		[0.0, 0.0, 60.0],
		[50.0, -12.0, 45.0],
		[-45.0, -8.0, 42.0],
		[90.0, 6.0, 30.0],
	]
	var cloud_color = Color(1, 1, 1, 0.08)
	for c in layout:
		var x := fposmod(c[0] * area.x + scroll * c[2] * 12.0, area.x + 300.0) - 150.0
		var y : float = c[1] * area.y
		for p in puffs:
			canvas.draw_circle(Vector2(x + p[0], y + p[1]), p[2], cloud_color)
	
static func _gradient(canvas: CanvasItem, area: Vector2, top: Color, bottom: Color) -> void:
	var steps := 72
	var strip_height := area.y / steps
	for s in steps:
		var t := float(s) / (steps - 1)
		canvas.draw_rect(Rect2(0, s * strip_height, area.x, strip_height + 1), top.lerp(bottom, t))

static func _lanes(canvas: CanvasItem, area: Vector2, lane: Color) -> void:
	for x in range(0, int(area.x) + 1, 100):
		canvas.draw_rect(Rect2(x, 0, 2, area.y), lane)

static func _floor(canvas: CanvasItem, area: Vector2, accent: Color, lane: Color, scroll: float) -> void:
	var horizon := area.y * 0.6
	var below := area.y - horizon
	for j in 6:
		canvas.draw_rect(Rect2(0, horizon - 12.0 *(j + 1), area.x, 12.0), Color(accent.r, accent.g, accent.b, 0.06))
	canvas.draw_rect(Rect2(0, horizon, area.x, below), Color(0, 0, 0, 0.12))
	var vanish := Vector2(area.x * 0.5, horizon)
	for i in range(-11, 10):
		var bottom_x := area.x * 0.05 + float(i) * area.x * 0.125
		canvas.draw_line(vanish, Vector2(bottom_x, area.y), Color(accent.r, accent.g, accent.b, 0.14), 1.0)
	for k in 12:
		var t := fmod(float(k) / 12.0 + scroll * 0.0625, 1.0)
		var y := horizon + below * t * t
		var fade := sin(t * PI)
		canvas.draw_line(Vector2(0, y), Vector2(area.x, y), Color(accent.r, accent.g, accent.b, 0.14), 1.0)
	canvas.draw_line(Vector2(0, horizon), Vector2(area.x, horizon), Color(accent.r, accent.g, accent.b, 0.45), 2.0)
