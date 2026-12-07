extends Control
## Worn enamel lettering over the intact memory-layer registration.

const WORD := "CONTINUANCE"
const TRACKING := 7.0
const ECHO_PERIOD := 5.6
const BONE := Color("#e4e3d9")
const ORCHID := Color("#7c4f7a")
const SHADOW := Color("#110e16b8")
const TRACE := Color("#64bdc5")
const SIGNAL_FRAGMENTS := [
	Rect2(109, 66, 10, 1), Rect2(119, 67, 5, 1), Rect2(128, 82, 11, 1),
	Rect2(282, 79, 17, 1), Rect2(280, 80, 4, 2), Rect2(301, 63, 9, 1),
	Rect2(451, 88, 9, 1), Rect2(467, 65, 13, 1), Rect2(485, 52, 7, 1),
]
const GLYPHS := {
	"C": [40, [
		[8, 0, 36, 0, 40, 4, 40, 8, 12, 8, 8, 12, 8, 42, 12, 46, 40, 46, 40, 50, 36, 54, 8, 54, 0, 46, 0, 8],
	]],
	"O": [43, [
		[8, 0, 35, 0, 43, 8, 35, 12, 31, 8, 12, 8, 8, 12, 0, 8],
		[0, 8, 8, 12, 8, 42, 0, 46],
		[35, 12, 43, 8, 43, 46, 35, 42],
		[0, 46, 8, 42, 12, 46, 31, 46, 35, 42, 43, 46, 35, 54, 8, 54],
	]],
	"N": [43, [
		[0, 4, 4, 0, 8, 0, 35, 39, 35, 0, 43, 0, 43, 50, 39, 54, 35, 54, 8, 15, 8, 54, 0, 54],
	]],
	"T": [41, [
		[0, 0, 41, 0, 41, 4, 37, 8, 25, 8, 25, 54, 17, 54, 17, 8, 0, 8],
	]],
	"I": [9, [
		[4, 0, 9, 0, 9, 50, 5, 54, 0, 54, 0, 4],
	]],
	"U": [42, [
		[0, 0, 8, 0, 8, 42, 12, 46, 30, 46, 34, 42, 34, 0, 42, 0, 42, 46, 34, 54, 8, 54, 0, 46],
	]],
	"A": [45, [
		[0, 54, 15, 5, 20, 0, 25, 0, 45, 54, 37, 54, 22, 12, 8, 54],
		[12, 34, 33, 34, 36, 42, 10, 42],
	]],
	"E": [38, [
		[0, 0, 38, 0, 38, 4, 34, 8, 8, 8, 8, 23, 29, 23, 29, 30, 8, 30, 8, 46, 38, 46, 38, 54, 0, 54],
	]],
}

var _strokes: Array[PackedVector2Array] = []
var _surface_uvs: Array[PackedVector2Array] = []
var _echo_alpha := 0.80
var _echo_time := 0.0


func _ready() -> void:
	var x := 0.0
	for letter: String in WORD.split(""):
		var glyph: Array = GLYPHS[letter]
		for coordinates: Array in glyph[1]:
			var polygon := PackedVector2Array()
			var uvs := PackedVector2Array()
			for point in range(0, coordinates.size(), 2):
				var vertex := Vector2(x + coordinates[point], coordinates[point + 1])
				polygon.append(vertex)
				uvs.append(Vector2(2.0, 0.0) + vertex / Vector2(512.0, 64.0))
			_strokes.append(polygon)
			_surface_uvs.append(uvs)
		x += glyph[0] + TRACKING

	var reduced_motion := bool(ProjectSettings.get_setting("game/accessibility/reduced_motion", false))
	var reduced_flash := bool(ProjectSettings.get_setting("game/accessibility/reduced_flash", false))
	set_process(not reduced_motion and not reduced_flash)


func _process(delta: float) -> void:
	_echo_time = fmod(_echo_time + delta, ECHO_PERIOD)
	_echo_alpha = 0.80 + 0.15 * sin(_echo_time * TAU / ECHO_PERIOD)
	queue_redraw()


func _draw() -> void:
	_draw_letters(Vector2(2, 49), SHADOW)
	_draw_letters(Vector2(4, 46), Color(ORCHID, _echo_alpha * 0.65))
	_draw_letters(Vector2(0, 43), BONE, true)
	draw_set_transform(Vector2.ZERO)
	for fragment: Rect2 in SIGNAL_FRAGMENTS:
		draw_rect(fragment, Color(TRACE, _echo_alpha * 0.57))
	draw_line(Vector2(0, 112), Vector2(215, 112), Color(ORCHID, 0.67))
	draw_line(Vector2(219, 112), Vector2(231, 112), Color(TRACE, _echo_alpha * 0.52))
	draw_polyline(PackedVector2Array([
		Vector2(370, 112), Vector2(455, 112), Vector2(460, 107), Vector2(496, 107)
	]), Color(ORCHID, 0.67))

	var door := PackedVector2Array([Vector2(1, 25), Vector2(1, 9), Vector2(7, 3), Vector2(23, 3), Vector2(23, 25)])
	draw_set_transform(Vector2(4, 3))
	draw_polyline(door, Color(ORCHID, _echo_alpha), 2.0, true)
	draw_set_transform(Vector2.ZERO)
	draw_polyline(door, Color("#c7bdaf"), 2.0, true)


func _draw_letters(origin: Vector2, color: Color, wear := false) -> void:
	draw_set_transform(origin)
	for index in _strokes.size():
		var uvs := _surface_uvs[index] if wear else PackedVector2Array()
		draw_colored_polygon(_strokes[index], color, uvs)
