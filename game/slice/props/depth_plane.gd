class_name DepthPlane
extends Node2D
## Sheared floor or ceiling slab for one era.

const CEILING_DEPTH := 22.0

var area := Rect2()
var front_y: float
var back_y: float
var group: StringName
var _slab: Texture2D
var _surface := ShaderMaterial.new()


func setup(left: float, right: float, edge_y: float, slab: Texture2D, layer_group: StringName, ceiling := false) -> void:
	front_y = edge_y
	back_y = front_y + (CEILING_DEPTH if ceiling else SliceLayout.DEPTH_OFFSET.y)
	group = layer_group
	_slab = slab
	area = Rect2(left, minf(front_y, back_y), right - left, absf(front_y - back_y))
	z_index = -1 if ceiling else -2
	add_to_group(group)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_surface.shader = preload("res://core/shaders/depth_plane.gdshader")
	_surface.set_shader_parameter("ceiling", ceiling)
	_surface.set_shader_parameter("top_y", area.position.y)
	_surface.set_shader_parameter("depth_offset_x", SliceLayout.DEPTH_OFFSET.x)
	_surface.set_shader_parameter("tex_origin", Vector2.ZERO)
	_surface.set_shader_parameter("source_rows", area.size.y)
	_surface.set_shader_parameter("front_light", 1.05 if ceiling else 1.0)
	_surface.set_shader_parameter("back_light", 0.60 if ceiling else 0.78)
	material = _surface


func copy_floor_edges(source: ShaderMaterial) -> void:
	for key: StringName in [
		"edge_left_x", "edge_right_x", "surface_y",
		"edge_left_profile0", "edge_left_profile1", "edge_right_profile0", "edge_right_profile1",
		"edge_left_setback", "edge_right_setback",
	]:
		_surface.set_shader_parameter(key, source.get_shader_parameter(key))


func set_decal(texture: Texture2D, left: float) -> void:
	_surface.set_shader_parameter("decal", texture)
	_surface.set_shader_parameter("decal_x", left)
	_surface.set_shader_parameter("has_decal", true)


func _draw() -> void:
	draw_texture_rect(_slab, area, false)
