class_name ShaftRecess
extends Node2D
## Recessed structural backing, never a landing or a foreground black quad.
var size := Vector2.ZERO
var memory := false

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var layer: StringName = &"memory" if memory else &"present"
	# Real sprite surfaces also retain the normal wall's lighting and texture
	# sampling, instead of any opaque fill in a custom drawing batch.
	for short in ["floor_slab_a.png","wall_bay_plain_a.png"]:
		var surface := Sprite2D.new()
		var file := KitCatalog.file(short,layer)
		surface.texture = KitCatalog.texture(file)
		surface.centered = false
		surface.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		surface.region_enabled = true
		surface.region_rect = Rect2(Vector2.ZERO,size)
		surface.material = EnvironmentSurface.material_for(file)
		surface.modulate = Color(0.91,0.93,0.95)
		surface.set_meta("shaft_wall",true)
		add_child(surface)
