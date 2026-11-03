class_name RefusalOutline
extends Node2D
## Refused layer switch (art bible section 2, item 4): the destination's
## blocking collision shows as a dashed amber outline for about 0.5 s.
## No red, no shake, no pose change.

@export var duration := 0.5
@export var color := Color("e8a23a")
var rects: Array[Rect2] = []
var _time := 0.0


func _ready() -> void:
	z_index = 40
	var unshaded := CanvasItemMaterial.new()
	unshaded.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = unshaded


func show_rects(blocking: Array[Rect2]) -> void:
	rects = blocking
	_time = duration
	queue_redraw()


func _process(delta: float) -> void:
	if _time <= 0.0:
		return
	_time = maxf(0.0, _time - delta)
	queue_redraw()


func _draw() -> void:
	if _time <= 0.0:
		return
	var alpha := clampf(_time / 0.15, 0.0, 1.0)
	for rect in rects:
		var r := Rect2(rect.position.round(), rect.size.round())
		var corners := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
		for i in 4:
			_dashed(corners[i], corners[(i + 1) % 4], Color(color, alpha))


func _dashed(from: Vector2, to: Vector2, c: Color) -> void:
	var length := from.distance_to(to)
	var dir := (to - from) / maxf(length, 1.0)
	var t := 0.0
	while t < length:
		draw_line(from + dir * t, from + dir * minf(t + 6.0, length), c, 2.0)
		t += 10.0
