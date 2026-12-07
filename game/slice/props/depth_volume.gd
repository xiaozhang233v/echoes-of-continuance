class_name DepthVolume
extends Node2D
## Projects the painted fronts onto the back wall. The collider also sets
## the width of the shared contact shadow.

const EDGE_TEXELS := 4
const OUTLINE := Color("#181615")
const QUAD_UV := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]

class _Piece:
	var bounds: Rect2
	var side: PackedVector2Array
	var top: PackedVector2Array
	var base_color: Color
	var side_color: Color
	var top_color: Color

var rect: Rect2
var opening_height := 0.0
var group: StringName
var front_source: Array[CanvasItem]
var side := PackedVector2Array()
var top := PackedVector2Array()
var contact_shadow := PackedVector2Array()
var boxes: Array[Rect2]:
	get:
		var bounds: Array[Rect2] = []
		for piece in _pieces:
			bounds.append(piece.bounds)
		bounds.make_read_only()
		return bounds
var draws_dark_edges: bool:
	get:
		return not front_source.is_empty() and _side_texture == null
var side_shade: float:
	get:
		if front_source.is_empty():
			return 0.48
		return 0.62 if _side_texture != null else 0.72
var _top_tint: float:
	get:
		return 1.16 if front_source.is_empty() else 1.15
var _depth: RoomDepth
var _pieces: Array[_Piece] = []
var _side_texture: Texture2D
var _top_texture: Texture2D


func setup(depth: RoomDepth, front: Rect2, sources: Array[CanvasItem], era: StringName, opening := 0.0, side_texture: Texture2D = null) -> void:
	_depth = depth
	rect = front
	front_source = sources
	group = era
	opening_height = opening
	z_index = -1
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_side_texture = side_texture
	if not front_source.is_empty():
		var foot_left := Vector2(rect.position.x, depth.ground)
		var foot_right := Vector2(rect.end.x, depth.ground)
		contact_shadow = PackedVector2Array([foot_left, foot_right, depth.back_point(foot_right), depth.back_point(foot_left)])
	if front_source.is_empty() or side_texture != null:
		side = _side_face(rect, opening_height)
		top = _top_face(rect)
	if front_source.is_empty() and side_texture == null:
		var layer := &"memory" if group == SliceBuilder.MEMORY else &"present"
		var wall := KitCatalog.texture(KitCatalog.file("wall_bay_plain_a.png", layer)).get_image()
		var size := wall.get_size()
		_side_texture = ImageTexture.create_from_image(wall.get_region(Rect2i(size.x - EDGE_TEXELS, 0, EDGE_TEXELS, size.y)))
	elif not front_source.is_empty() and (side_texture == null or not top.is_empty()):
		_make_prop_faces()


func _make_prop_faces() -> void:
	var sprites: Array[Sprite2D] = []
	for source in front_source:
		if source is Sprite2D:
			sprites.append(source)
		else:
			sprites.append_array(source.find_children("*", "Sprite2D", true, false))
	# A supplied side texture keeps the single-volume path and its textured top.
	var face: Image
	if _side_texture != null:
		face = Image.create_empty(int(rect.size.x), int(rect.size.y), false, Image.FORMAT_RGBA8)
	for sprite in sprites:
		if sprite.show_behind_parent or sprite.texture == null:
			continue
		var pixels := _sprite_pixels(sprite)
		if face != null:
			var start := Vector2i(sprite.to_global(sprite.get_rect().position) - rect.position)
			face.blend_rect(pixels, Rect2i(Vector2i.ZERO, pixels.get_size()), start)
		else:
			_add_piece(sprite, pixels)
	if face != null:
		_top_texture = _top_edge_texture(face)
	else:
		# The table's lower fill has only outline texels. Borrow the first
		# sampled piece's paint, or neutral gray if the entire prop is outline.
		var fallback := Color.GRAY
		for piece in _pieces:
			if piece.base_color.a > 0.0:
				fallback = piece.base_color
				break
		for piece in _pieces:
			var paint := piece.base_color if piece.base_color.a > 0.0 else fallback
			piece.side_color = Color(paint * side_shade, 1.0)
			piece.top_color = Color(paint * _top_tint, 1.0)
		_pieces.sort_custom(func(a: _Piece, b: _Piece) -> bool: return a.bounds.position.y > b.bounds.position.y)


func _sprite_pixels(sprite: Sprite2D) -> Image:
	var pixels := sprite.texture.get_image()
	if pixels.is_compressed():
		pixels.decompress()
	pixels.convert(Image.FORMAT_RGBA8)
	if sprite.region_enabled:
		# The table slabs can cross a repeat at the authored tile phase.
		var size := pixels.get_size()
		var region := Rect2i(sprite.region_rect)
		var tile := Image.create_empty(region.size.x, region.size.y, false, Image.FORMAT_RGBA8)
		var start := Vector2i(posmod(region.position.x, size.x), posmod(region.position.y, size.y))
		for y in range(-start.y, region.size.y, size.y):
			for x in range(-start.x, region.size.x, size.x):
				tile.blit_rect(pixels, Rect2i(Vector2i.ZERO, size), Vector2i(x, y))
		pixels = tile
	if sprite.flip_h:
		pixels.flip_x()
	if sprite.flip_v:
		pixels.flip_y()
	return pixels


func _add_piece(sprite: Sprite2D, pixels: Image) -> void:
	var used := pixels.get_used_rect()
	if not used.has_area():
		return
	var local := Rect2(sprite.get_rect().position + Vector2(used.position), Vector2(used.size))
	var bounds := sprite.global_transform * local
	var piece := _Piece.new()
	piece.bounds = Rect2(bounds.position.round(), bounds.end.round() - bounds.position.round())
	if not piece.bounds.has_area():
		return
	piece.side = _side_face(piece.bounds)
	piece.top = _top_face(piece.bounds)
	piece.base_color = _piece_color(pixels, used)
	_pieces.append(piece)


func _piece_color(pixels: Image, used: Rect2i) -> Color:
	var sum := Color(0, 0, 0, 0)
	var count := 0
	for y in range(used.position.y, used.end.y):
		for x in range(used.position.x, used.end.x):
			var color := pixels.get_pixel(x, y)
			if color.a8 != 255:
				continue
			if absi(color.r8 - OUTLINE.r8) <= 8 and absi(color.g8 - OUTLINE.g8) <= 8 and absi(color.b8 - OUTLINE.b8) <= 8:
				continue
			sum += color
			count += 1
	return sum / float(count) if count > 0 else Color.TRANSPARENT


func _top_edge_texture(face: Image) -> Texture2D:
	var edge := Image.create_empty(face.get_width(), EDGE_TEXELS, false, Image.FORMAT_RGBA8)
	for x in face.get_width():
		var y := 0
		while y < face.get_height() and face.get_pixel(x, y).a < 0.1:
			y += 1
		edge.blit_rect(face, Rect2i(x, y, 1, EDGE_TEXELS), Vector2i(x, 0))
	return ImageTexture.create_from_image(edge)


func _top_face(box: Rect2) -> PackedVector2Array:
	if box.position.y <= _depth.ground - SliceLayout.ROOM_HEIGHT:
		return PackedVector2Array()
	var right := Vector2(box.end.x, box.position.y)
	return PackedVector2Array([_depth.back_point(box.position), _depth.back_point(right), right, box.position])


func _side_face(box: Rect2, opening := 0.0) -> PackedVector2Array:
	var edge_top := Vector2(box.end.x, box.position.y)
	var bottom := Vector2(box.end.x, box.end.y - opening)
	return PackedVector2Array([edge_top, _depth.back_point(edge_top), _depth.back_point(bottom), bottom])


func _draw() -> void:
	if not contact_shadow.is_empty():
		draw_colored_polygon(contact_shadow, Color(0.025, 0.035, 0.045, 0.55))
	if not front_source.is_empty() and _side_texture == null:
		for piece in _pieces:
			draw_colored_polygon(piece.side, piece.side_color)
			if not piece.top.is_empty():
				draw_colored_polygon(piece.top, piece.top_color)
			_draw_prop_edges(piece.bounds, piece.top, piece.side)
		return
	if not side.is_empty():
		draw_polygon(side, [Color(side_shade, side_shade, side_shade)], QUAD_UV, _side_texture)
		if front_source.is_empty():
			_draw_partition_details()
	if not top.is_empty():
		# The derived strip starts at the front lip (bottom of this quad).
		draw_polygon(top, [Color(_top_tint, _top_tint, _top_tint)], [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)], _top_texture)
	if not front_source.is_empty():
		_draw_prop_edges(rect, top, side)


func _draw_prop_edges(box: Rect2, top_face: PackedVector2Array, side_face: PackedVector2Array) -> void:
	var light := Color(0.86, 0.90, 0.89, 0.55)
	var dark := Color(0.03, 0.04, 0.05, 0.85)
	draw_rect(Rect2(box.position - Vector2(0, 1), Vector2(box.size.x, 1)), Color(0.78, 0.83, 0.82, 0.7))
	if not top_face.is_empty():
		draw_line(top_face[0], top_face[1], light, 1)
	if not side_face.is_empty():
		if draws_dark_edges:
			draw_line(side_face[1], side_face[2], dark, 1)
			draw_line(side_face[2], side_face[3].round(), dark, 1)
		if not top_face.is_empty():
			draw_line(side_face[0].round(), side_face[1], light, 1)


func _draw_partition_details() -> void:
	var height := side[3].y - side[0].y
	for y in range(64, int(height), 64):
		var amount := y / height
		draw_line(side[0].lerp(side[3], amount).round(), side[1].lerp(side[2], amount).round(), Color(0.05, 0.08, 0.1, 0.82), 1)
	if opening_height > 0:
		# Trace the lintel and the shallow front and rear jambs around the
		# opening, leaving the passage itself clear below the panel.
		var trim := Color(0.26, 0.31, 0.32)
		draw_line(side[3], side[2], trim, 3)
		draw_line(side[3], Vector2(side[3].x, rect.end.y), trim, 3)
		draw_line(side[2], side[2] + Vector2.DOWN * opening_height, trim.darkened(0.32), 3)
