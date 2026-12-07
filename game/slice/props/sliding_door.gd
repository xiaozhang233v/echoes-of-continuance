extends RefCounted
## Both era sprites slide behind the same door head. The combat unlock lasts
## for the lifetime of the room, independently of its repeatable encounters.

var room: SliceRoom
var body: StaticBody2D
var art: Node2D
var unlocked := false
var _opening: Rect2
var _slide: Tween
var _fights_cleared: Callable


func _init(owner_room: SliceRoom, x: float, texture: String, fights_cleared := Callable()) -> void:
	room = owner_room
	_fights_cleared = fights_cleared
	_opening = Rect2(x - 20, room.ground - SliceLayout.DOOR_HEIGHT, 40, SliceLayout.DOOR_HEIGHT)
	body = room.world.add_solid(_opening, 3)
	art = room.b.piece(texture, Vector2(x, room.ground), "bc", SliceBuilder.BOTH, 3)
	_draw_bottom(room.ground)


## These kit sprites are top-left anchored. Keep the bottom of the texture
## while its top passes behind the lintel, including on the way back down.
static func clip(sprite: Sprite2D, head_y: float, bottom_y: float) -> void:
	var size := sprite.texture.get_size()
	var height := clampf(bottom_y - head_y, 0.0, size.y)
	sprite.region_enabled = true
	sprite.region_rect = Rect2(0, size.y - height, size.x, height)
	sprite.position.y = maxf(head_y, bottom_y - height)


func _draw_bottom(bottom_y: float) -> void:
	for sprite: Sprite2D in art.get_children():
		clip(sprite, _opening.position.y, bottom_y)
	art.visible = bottom_y > _opening.position.y


func check_fights(animate := true) -> void:
	if not unlocked and _fights_cleared.is_valid() and _fights_cleared.call():
		open(animate)


func open(animate := true) -> void:
	if unlocked:
		return
	unlocked = true
	var world := room.world
	if not animate or world.testing or world.reduced_motion or world.current_room != room.room_id or world.player.health <= 0:
		finish_opening()
		return
	room.hint_camera(_opening.get_center(), 0.8, _start_slide, art.is_visible)


func _start_slide() -> void:
	body.collision_layer = 0
	_slide = art.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_slide.tween_method(_draw_bottom, _opening.end.y, _opening.position.y, 1.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func finish_opening() -> void:
	if unlocked:
		if _slide:
			_slide.kill()
		body.collision_layer = 0
		_draw_bottom(_opening.position.y)


func reset_closed() -> void:
	finish_opening()
	unlocked = false
	body.collision_layer = 3
	_draw_bottom(_opening.end.y)
