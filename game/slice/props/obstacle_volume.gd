class_name ObstacleVolume
extends Node2D
## Inset bevels describe the exact existing collision footprint. All detail
## is decorative; it cannot change the shape, step height or player motion.
var size := Vector2.ZERO
var memory := false

func _draw() -> void:
	var edge := Color("abb6b9") if memory else Color("89949b")
	var side := Color("35434a") if memory else Color("202b32")
	draw_rect(Rect2(0, size.y - 3, size.x + 9, 7), Color(0.015, 0.025, 0.03, 0.65))
	draw_colored_polygon(PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), Vector2(size.x - 5, 5), Vector2(5, 5)]), edge.darkened(0.20))
	draw_colored_polygon(PackedVector2Array([Vector2(size.x - 5, 5), Vector2(size.x, 0), size, Vector2(size.x - 5, size.y - 4)]), side)
	draw_line(Vector2(2, 1), Vector2(size.x - 2, 1), edge, 1)
	draw_line(Vector2(1, 4), Vector2(1, size.y - 2), side.darkened(0.35), 2)
	for x in [7.0, size.x - 9.0]:
		draw_rect(Rect2(x, 7, 2, 2), edge.darkened(0.12))
	if size.y > 65:
		for y in range(13, mini(int(size.y) - 4, 38), 8):
			draw_line(Vector2(size.x - 11, y), Vector2(size.x - 7, y + 4), Color("a08352"), 2)
