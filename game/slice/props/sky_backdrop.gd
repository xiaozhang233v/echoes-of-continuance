class_name SkyBackdrop
extends CanvasLayer
## Far sky and hazy ruined city seen through breaches. Lives on its own canvas
## layer so the room's CanvasModulate does not darken it. Planes stack in haze,
## each further one lighter and less saturated (art bible section 2, item 2).
## Present: pale cold overcast, no sun. Memory: even, cool mid-morning.

@export var present_sky := PackedColorArray([Color("6f777b"), Color("9aa3a6"), Color("b4b8b4")])
@export var memory_sky := PackedColorArray([Color("7d9db3"), Color("a9c1cf"), Color("c7d6dc")])
## Parallax factor of each city plane (far to near).
@export var parallax := PackedFloat32Array([0.08, 0.16, 0.28])
@export var seed := 7

var world: Node2D
var memory := false
var _canvas: Node2D
var _planes: Array[PackedVector2Array] = []


func _ready() -> void:
	layer = -10
	_canvas = Node2D.new()
	_canvas.draw.connect(_draw_sky)
	add_child(_canvas)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	for plane in parallax.size():
		var points := PackedVector2Array()
		var x := -300.0
		var base := 430.0 + plane * 30.0
		points.append(Vector2(x, 900))
		while x < 3000.0:
			# Towers: narrow and tall, a few stumps; broken crowns and spires.
			var w := roundf(rng.randf_range(16, 46) * (1.0 + plane * 0.35))
			var h := roundf(rng.randf_range(50, 250) * (0.75 + plane * 0.12))
			if rng.randf() < 0.22:
				h *= 0.3
			var top := base - h
			points.append(Vector2(x, top + rng.randf_range(0, 8)))
			if rng.randf() < 0.25:
				points.append(Vector2(x + w * 0.5, top - rng.randf_range(10, 34)))
			elif rng.randf() < 0.3:
				points.append(Vector2(x + w * 0.3, top + rng.randf_range(8, 20)))
			points.append(Vector2(x + w, top + rng.randf_range(-4, 12)))
			var gap := roundf(rng.randf_range(2, 18))
			points.append(Vector2(x + w, base - rng.randf_range(10, 40)))
			points.append(Vector2(x + w + gap, base - rng.randf_range(10, 40)))
			x += w + gap
		points.append(Vector2(x, 900))
		_planes.append(points)


func _process(_delta: float) -> void:
	_canvas.queue_redraw()


func _draw_sky() -> void:
	var colors := memory_sky if memory else present_sky
	var size := Vector2(get_viewport().get_visible_rect().size)
	var steps := 24
	for i in steps:
		var t := float(i) / (steps - 1)
		var c := colors[0].lerp(colors[1], t * 1.4) if t < 0.7 else colors[1].lerp(colors[2], (t - 0.7) / 0.3)
		_canvas.draw_rect(Rect2(0, floorf(size.y * i / steps), size.x, ceilf(size.y / steps) + 1), c)
	var cam_x := 0.0
	var camera := get_viewport().get_camera_2d()
	if camera:
		cam_x = camera.get_screen_center_position().x
	for plane in _planes.size():
		# Plane 0 is furthest: closest to the sky tone. Nearer planes darken.
		var depth := float(plane + 1) / _planes.size()
		var tone := colors[1].lerp(Color("2f3133") if not memory else Color("4a6575"), 0.18 + 0.5 * depth)
		var shift := Vector2(-roundf(cam_x * parallax[plane]), 0)
		var shape := PackedVector2Array()
		for point in _planes[plane]:
			shape.append(point + shift)
		_canvas.draw_colored_polygon(shape, tone)
