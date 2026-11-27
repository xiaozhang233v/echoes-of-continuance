class_name FoundationFace
extends Node2D
## Reuses the original kit's painted concrete at one source pixel per pixel.
## Only panel placement, source selection and restrained tint vary. The field
## is keyed to world coordinates so adjoining runs and both layers register.

const RIM := 7
const ROW_HEIGHT := 64
const CHUNK_WIDTH := 512
var area := Rect2()
var memory := false
var top_lip := 0.0
var source_texture: Texture2D


func _ready() -> void:
	var surface := ShaderMaterial.new()
	surface.shader = preload("res://core/shaders/foundation_grain.gdshader")
	material = surface
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


static func noise(a: int, b: int) -> float:
	var value := (a * 521288629 ^ b * 1597334677 ^ 1779033703) & 0x7fffffff
	value = ((value ^ (value >> 16)) * 73244475) & 0x7fffffff
	value = ((value ^ (value >> 16)) * 73244475) & 0x7fffffff
	return float((value ^ (value >> 16)) & 0x00ffffff) / 16777215.0


## Whole panels are selected before clipping to an individual floor run.
func panels() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var visible_area := Rect2(area.position + Vector2(0, top_lip), area.size - Vector2(0, top_lip))
	if not visible_area.has_area() or source_texture == null:
		return result
	var source_width := source_texture.get_width()
	for row in range(floori(visible_area.position.y / ROW_HEIGHT), ceili(visible_area.end.y / ROW_HEIGHT)):
		var shift := floorf(noise(row, 41) * 239.0)
		for chunk in range(floori((visible_area.position.x - shift) / CHUNK_WIDTH), ceili((visible_area.end.x - shift) / CHUNK_WIDTH)):
			var origin := chunk * CHUNK_WIDTH + shift
			var start := origin
			var count := 3 + int(noise(row, chunk + 103) > 0.42)
			for index in count:
				var stop := origin + CHUNK_WIDTH if index == count - 1 else origin + floorf((index + 1) * float(CHUNK_WIDTH) / count + (noise(chunk * 7 + index, row) - 0.5) * 38.0)
				var full := Rect2(start, row * ROW_HEIGHT, stop - start, ROW_HEIGHT)
				start = stop
				var clipped := full.intersection(visible_area)
				if not clipped.has_area():
					continue
				var seed := chunk * 11 + index
				var sample_x := floorf(noise(seed, row + 179) * (source_width - full.size.x))
				var flip := noise(seed, row + 307) > 0.5
				var offset := clipped.position - full.position
				var source_x := sample_x + (full.size.x - offset.x - clipped.size.x if flip else offset.x)
				var source := Rect2(source_x, RIM + offset.y, clipped.size.x, clipped.size.y)
				result.append({"world_rect": full, "clip": clipped, "source": source, "flip": flip, "tone": 0.94 + noise(seed, row + 87) * 0.11})
	return result


func _draw() -> void:
	var visible_area := Rect2(area.position + Vector2(0, top_lip), area.size - Vector2(0, top_lip))
	if not visible_area.has_area() or source_texture == null:
		return
	# Opaque backing keeps chipped source-alpha pixels from exposing void.
	draw_rect(Rect2(Vector2(0, top_lip), visible_area.size), Color("41474a") if not memory else Color("747b7d"))
	for panel in panels():
		var clipped: Rect2 = panel.clip
		var local := Rect2(clipped.position - area.position, clipped.size)
		var source: Rect2 = panel.source
		var tone: float = panel.tone
		if panel.flip:
			draw_set_transform(Vector2(local.end.x, 0), 0, Vector2(-1, 1))
			draw_texture_rect_region(source_texture, Rect2(0, local.position.y, local.size.x, local.size.y), source, Color(tone, tone, tone, 1))
			draw_set_transform(Vector2.ZERO)
		else:
			draw_texture_rect_region(source_texture, local, source, Color(tone, tone, tone, 1))
		# Fine mortar and contact shading, without boxing every stone in black.
		var full: Rect2 = panel.world_rect
		if clipped.position.x == full.position.x:
			draw_line(local.position, Vector2(local.position.x, local.end.y), Color(0.06, 0.08, 0.09, 0.30), 1)
		if clipped.end.y == full.end.y:
			draw_line(Vector2(local.position.x, local.end.y - 1), local.end - Vector2(0, 1), Color(0.04, 0.06, 0.07, 0.26), 1)
