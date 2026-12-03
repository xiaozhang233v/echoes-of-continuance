class_name ShaftRecess
extends Node2D
## Recessed structural backing, never a landing or a foreground black quad.
var size := Vector2.ZERO
var memory := false
var depth_shading := 0.0

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var layer: StringName = &"memory" if memory else &"present"
	# One opaque wall core replaces the two coincident floor/wall sprites.
	# The texture excludes lamps, columns and plinths, with matching wrap edges.
	var surface := Sprite2D.new()
	surface.name = "ShaftWall"
	var file := "shaft_core_%s.png" % layer
	surface.texture = load("res://assets/environment/visual_v2/" + file)
	surface.centered = false
	surface.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	surface.region_enabled = true
	var period := Vector2(surface.texture.get_size())
	var phase := Vector2(fposmod(global_position.x, period.x), fposmod(global_position.y, period.y))
	surface.region_rect = Rect2(phase, size)
	var shading := EnvironmentSurface.material_for(KitCatalog.file("shaft_core.png",layer)).duplicate() as ShaderMaterial
	shading.set_shader_parameter("recess_depth",depth_shading)
	shading.set_shader_parameter("recess_top",global_position.y)
	surface.material = shading
	surface.modulate = Color(0.91,0.93,0.95)
	surface.set_meta("shaft_wall",true)
	add_child(surface)
