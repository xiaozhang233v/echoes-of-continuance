class_name SliceInteractable
extends Node2D
## Something Elias can use with E: a record to read, the Echo Anchor, a
## breaker, a lever. SliceWorld picks the nearest usable one in range and
## line of sight, shows its prompt, and emits [signal used] on E.

signal used(interactable: SliceInteractable)

@export var id: StringName = &""
@export var prompt := "Use"
@export var radius := 110.0
## Layers it can be used from: 1 Present, 2 Memory, 3 both.
@export var layers := 1
@export var enabled := true
var highlight_art: Array[CanvasItem] = []


## True when Elias (at [param at], on [param layer]) can use it now.
func usable_from(at: Vector2, layer: int) -> bool:
	return enabled and (layers & (1 << layer)) != 0 and at.distance_to(global_position) <= radius


func prompt_anchor() -> Vector2:
	var bounds := Rect2()
	for art in highlight_art:
		if art.is_visible_in_tree():
			var rect: Rect2 = art.get_global_transform() * art.get_rect()
			bounds = bounds.merge(rect) if bounds.has_area() else rect
	if bounds.has_area():
		return Vector2(bounds.get_center().x, bounds.position.y - 10.0)
	return global_position + Vector2.UP * 40.0


func set_highlighted(on: bool) -> void:
	for art in highlight_art:
		var active := on and art.is_visible_in_tree()
		if art is Sprite2D:
			var outline := art.get_node_or_null("FocusOutline") as Sprite2D
			if active and outline == null:
				outline = Sprite2D.new()
				outline.name = "FocusOutline"
				outline.texture = art.texture
				outline.centered = false
				outline.flip_h = art.flip_h
				outline.flip_v = art.flip_v
				# Leave room for the outer pixel even on tightly cropped sprites.
				var rect: Rect2 = art.get_rect()
				outline.position = rect.position - Vector2.ONE
				outline.scale = (rect.size + Vector2(2, 2)) / rect.size
				var shader_material := ShaderMaterial.new()
				shader_material.shader = preload("res://core/shaders/interact_outline.gdshader")
				outline.material = shader_material
				art.add_child(outline)
			if outline:
				outline.visible = active
		else:
			var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.001 * TAU * 1.2)
			art.modulate = Color.WHITE.lerp(Color(0.8, 1.15, 1.2), pulse) if active else Color.WHITE
