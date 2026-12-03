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
var damaged_left := false
var damaged_right := false
var surface_y := 0.0


func _ready() -> void:
	var surface := ShaderMaterial.new()
	surface.shader = preload("res://core/shaders/foundation_grain.gdshader")
	material = surface
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_refresh_damage()


func break_edge(left: bool, at_y: float) -> void:
	damaged_left = damaged_left or left
	damaged_right = damaged_right or not left
	surface_y = at_y
	_refresh_damage()


## The visible cut is authored by both the concrete and retained-rim shaders.
## Expose their actual state to the seam audit instead of a coordinate waiver.
func has_finished_edge(left: bool) -> bool:
	if not (damaged_left if left else damaged_right):
		return false
	var slab := get_parent() as Sprite2D
	if not slab or not slab.material is ShaderMaterial or not material is ShaderMaterial:
		return false
	var key := "edge_left_x" if left else "edge_right_x"
	var edge := area.position.x if left else area.end.x
	for surface in [material, slab.material]:
		if not is_equal_approx(float(surface.get_shader_parameter(key)), edge):
			return false
	return is_equal_approx(surface_y, area.position.y)


func _refresh_damage() -> void:
	if material is ShaderMaterial:
		material.set_shader_parameter("road_y",area.position.y)
		material.set_shader_parameter("memory",memory)
	# The original slab sprite retains its first seven rows. It must be cut
	# too, or a straight rim survives over the clipped paving and concrete.
	var slab := get_parent() as Sprite2D
	for surface in [material,slab.material if slab else null]:
		if surface is ShaderMaterial:
			surface.set_shader_parameter("edge_left_x", area.position.x if damaged_left else -1000000.0)
			surface.set_shader_parameter("edge_right_x", area.end.x if damaged_right else 1000000.0)
			surface.set_shader_parameter("surface_y", surface_y)
			for left in [true,false]:
				var edge_x: float=area.position.x if left else area.end.x
				var profile:=fracture_profile(edge_x,left)
				var prefix:="edge_left_" if left else "edge_right_"
				surface.set_shader_parameter(prefix+"profile0",Vector4(profile[0],profile[1],profile[2],profile[3]))
				surface.set_shader_parameter(prefix+"profile1",Vector4(profile[4],profile[5],profile[6],profile[7]))
				surface.set_shader_parameter(prefix+"setback",55.0+noise(floori(edge_x),539)*25.0)


func _draw_road() -> void:
	if top_lip <= 0:
		return
	var width := area.size.x
	# A shallow horizontal plane, not upright wall-panel artwork behind Elias.
	# The far edge blends into the room; only the near lip catches the light.
	# Project original aggregate, wear and cracks into a thin horizontal
	# plane. Compressing 56 source rows avoids another upright wall strip.
	# One oblique projection for the whole slice: the back edge moves 18 px
	# right and 26 px up. Junctions, hatch lids and offices use the same axis.
	var points := road_points(width)
	var uv := PackedVector2Array([Vector2(area.position.x/256,0.8),Vector2(area.end.x/256,0.8),Vector2(area.end.x/256,0.12),Vector2(area.position.x/256,0.12)])
	draw_polygon(points,PackedColorArray([Color.WHITE]),uv,source_texture)
	var first := floorf(area.position.x / 192.0) * 192.0 - area.position.x
	for x in range(int(first),ceili(width),192):
		if memory and x >= 0 and x <= width:
			draw_line(Vector2(x+18,-22),Vector2(x,4),Color(0.07,0.08,0.08,0.45),1)
	for x in range(35,ceili(width)-30,87):
		var seed := floori(area.position.x)+x
		var y := -17+noise(seed,29)*14
		var shift := 18*(4-y)/26
		var start := Vector2(x+shift,y)
		draw_polyline(PackedVector2Array([start,start+Vector2(6,-2),start+Vector2(10,1),start+Vector2(15,0)]),Color(0.08,0.09,0.10,0.25),1)
	draw_line(Vector2(18,-22),Vector2(width+18,-22),Color(0.26,0.29,0.30,0.6),1)
	draw_line(Vector2(0,3),Vector2(width,3),Color(0.05,0.07,0.08,0.38),1)


static func road_points(width: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(0,4),Vector2(width,4),Vector2(width+18,-22),Vector2(18,-22)])


static func noise(a: int, b: int) -> float:
	var value := (a * 521288629 ^ b * 1597334677 ^ 1779033703) & 0x7fffffff
	value = ((value ^ (value >> 16)) * 73244475) & 0x7fffffff
	value = ((value ^ (value >> 16)) * 73244475) & 0x7fffffff
	return float((value ^ (value >> 16)) & 0x00ffffff) / 16777215.0


## Stable per-bank geometry, shared by slab, fill, shaders and broken-face art.
static func fracture_profile(edge_x: float,left: bool) -> PackedFloat32Array:
	var result:=PackedFloat32Array()
	for i in 8:
		result.append(14.0+floorf(noise(floori(edge_x),601+i*37+(103 if left else 0))*27.0))
	# A dominant snapped-out chunk followed by smaller chips gives the face
	# a fracture hierarchy rather than eight equally sized serrations.
	var bite:=1+floori(noise(floori(edge_x),727+(47 if left else 0))*4)
	result[bite]=minf(54,result[bite]+14)
	result[bite+1]=maxf(12,result[bite+1]-8)
	return result


static func fracture_inset(edge_x: float,left: bool,depth: float) -> float:
	var profile:=fracture_profile(edge_x,left)
	var stops:=[18.0,34.0,57.0,82.0,112.0,150.0,200.0,260.0]
	if depth<=stops[0]: return profile[0]
	for i in range(1,stops.size()):
		if depth<=stops[i]: return lerpf(profile[i-1],profile[i],inverse_lerp(stops[i-1],stops[i],depth))
	return profile[7]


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
	_draw_road()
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
