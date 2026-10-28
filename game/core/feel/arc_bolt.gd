class_name ArcBolt
extends RefCounted
## Jagged electric arcs for pixel art (lead 2026-10-27: effects must read
## real, no clean rings). Midpoint displacement between two points, rounded
## to whole pixels, with an occasional fork. Drawn as a 1 px white-hot core
## over a 3 px amber glow: enemy electricity stays amber (enemy colour rule).

const CORE := Color("fff3d0")
const GLOW := Color(0.91, 0.64, 0.23, 0.45)


## Points of one arc from [param from] to [param to]. [param roughness] is
## the sideways kick as a share of each segment's length.
static func path(from: Vector2, to: Vector2, rng: RandomNumberGenerator, levels := 4, roughness := 0.28) -> PackedVector2Array:
	var points := PackedVector2Array([from, to])
	for level in levels:
		var next := PackedVector2Array()
		for i in points.size() - 1:
			var a := points[i]
			var b := points[i + 1]
			var normal := (b - a).orthogonal().normalized()
			next.append(a)
			next.append((a + b) / 2.0 + normal * rng.randf_range(-1.0, 1.0) * a.distance_to(b) * roughness)
		next.append(points[points.size() - 1])
		points = next
	for i in points.size():
		points[i] = points[i].round()
	return points


## One strike: the main arc plus, at [param fork_chance], a shorter branch
## leaving it part-way along.
static func strike(from: Vector2, to: Vector2, rng: RandomNumberGenerator, fork_chance := 0.5) -> Array[PackedVector2Array]:
	var arcs: Array[PackedVector2Array] = [path(from, to, rng)]
	if rng.randf() < fork_chance:
		var main := arcs[0]
		var start := main[rng.randi_range(main.size() / 4, main.size() / 2)]
		var away := (to - from).rotated(rng.randf_range(-0.9, 0.9)) * rng.randf_range(0.3, 0.55)
		arcs.append(path(start, start + away, rng, 3, 0.32))
	return arcs


## Arcs that crawl along a floor at y = [param floor_y]: a jagged path
## lifted into a low arch between two floor points.
static func crawl(x0: float, x1: float, floor_y: float, lift: float, rng: RandomNumberGenerator) -> PackedVector2Array:
	var points := path(Vector2(x0, floor_y), Vector2(x1, floor_y), rng, 3, 0.35)
	var last := float(points.size() - 1)
	for i in points.size():
		points[i].y = roundf(minf(points[i].y, floor_y) - sin(PI * i / last) * lift)
	return points


## Draws [param arcs] on [param canvas]: all glows first, then the cores.
static func draw(canvas: CanvasItem, arcs: Array[PackedVector2Array], strength := 1.0) -> void:
	for arc in arcs:
		canvas.draw_polyline(arc, Color(GLOW, GLOW.a * strength), 3.0)
	for arc in arcs:
		canvas.draw_polyline(arc, Color(CORE, strength), 1.0)
