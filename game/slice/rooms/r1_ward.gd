extends SliceRoom
## R1 Treatment ward: awakening and Present basics (level doc R1).
## Opening: the corridor lamps go out one by one; the pod's cold-white glow
## with cyan indicators is the only key light; the lid opens and Elias's
## first steps are weak. Teaching, each once and safe: move, jump the toppled
## locker, slide (Shift) under the sparking cable bundle (touching it only
## bounces him back), read the pod's medical label (E).
## GRAYBOX NOTE: there is no crouch-walk clip, so "duck under the cables" is
## taught with the slide; the doc says crouch.

const POD_X := 160.0
const SPAWN_X := 400.0
const LOCKER_X := 760.0
const CABLE_X := 1180.0
const CABLE_GAP := 92.0
const LAMPS := [700.0, 1420.0]
## Seconds between each lamp going out at the start.
const LAMP_OUT_STEP := 0.45
const WEAK_STEPS_SECONDS := 2.5
const WEAK_STEP_SCALE := 0.4
const CABLE_SPARK_SECONDS := 1.1
const BACK_ROW_TINT := Color(0.82, 0.82, 0.82)

var lamps: Array[KitLamp] = []
## Every failing light in the ward, nearest the pod first (strip tubes + lamps).
var lights: Array[FlickerSprite] = []
var pod_closed: Node2D
var pod_open: Node2D
var pod_light: PointLight2D
var label_read := false
var intro_time := 0.0
var intro_done := false
var _intro_skipped := false
var _cable_bounce := 0.0
var _cable_spark := 0.0
var _move_distance := 0.0
var _jumped := false
var _was_in_control := false


func build() -> void:
	var ceiling := ground - SliceLayout.ROOM_HEIGHT
	var locker_rect := Rect2(LOCKER_X, ground - 93, 94, 93)
	var cable_rect := Rect2(CABLE_X, ceiling, 56, ground - CABLE_GAP - ceiling)
	b.ceiling(x0, x1, ceiling, 1, [Vector2(cable_rect.position.x - 24, cable_rect.end.x + 24)])  # The front cut covers the hanging rods at z = 0.
	b.floor_run(x0 - 40, x1, ground)
	world.add_solid(Rect2(x0 - 40, ceiling - 400, 40, ground - ceiling + 400), 3)
	b.dark_fill(Rect2(x0 - 400, ceiling - 400, 400, 1400), SliceBuilder.PRESENT, 4)
	b.dark_fill(Rect2(x0 - 400, ceiling - 400, 400, 1400), SliceBuilder.MEMORY, 4)
	world.add_solid(locker_rect, 3).set_meta("natural_prop_depth", true)
	world.add_solid(cable_rect, 1).set_meta("natural_prop_depth", true)
	b.pillar(x0, ground, ceiling, 0)
	partition(x1, ground, ceiling, true, 3, 0)
	b.piece("prop_blast_door_open_a.png", Vector2(x1, ground), "bc", SliceBuilder.BOTH, 3)
	var table := b.memory_block(locker_rect, 0)
	# The Memory table already has a projected top on its volume.
	for tile in table:
		tile.get_node("FoundationFace").draw_road = false
	interactable(&"pod_label", Vector2(POD_X + 90, ground - 50), "Read the pod's medical label", _read_label, 1, 130)
	trigger(Rect2(CABLE_X - 6, cable_rect.end.y - 8, 68, 30), _touch_cable, 1, false)
	world.spawn_point = Vector2(SPAWN_X, ground - 60)
	world.checkpoint_position = world.spawn_point
	world.checkpoint_id = &"r1_start"
	world.checkpoint_positions[&"r1_start"] = world.spawn_point
	world.checkpoint_positions[&"r1_label"] = Vector2(POD_X + 260, ground - 60)

	enable_depth()
	_build_back_wall(ceiling)
	_build_volumes(ceiling, locker_rect, cable_rect, table)
	depth.set_floor_decal(SliceBuilder.PRESENT, b.tex("decal_hazard_floor_a.png"), CABLE_X - 22)


func _build_volumes(ceiling: float, locker_rect: Rect2, cable_rect: Rect2, table: Array[CanvasItem]) -> void:
	for era: StringName in [SliceBuilder.PRESENT, SliceBuilder.MEMORY]:
		depth.add_volume(Rect2(x0 - SliceLayout.WALL, ceiling, SliceLayout.WALL, ground - ceiling), [], era)
		depth.add_volume(Rect2(x1 - SliceLayout.WALL / 2, ceiling, SliceLayout.WALL, ground - ceiling), [], era, SliceLayout.DOOR_HEIGHT)

	b.piece("prop_locker_oblique_a.png", Vector2(LOCKER_X, ground), "bl", SliceBuilder.PRESENT, 0)
	b.piece("prop_cabinet_oblique_a.png", Vector2(LOCKER_X + 18, ground - 49), "bl", SliceBuilder.PRESENT, 0)
	depth.add_volume(locker_rect, table, SliceBuilder.MEMORY)

	var cable_front: Array[CanvasItem] = [
		b.piece("prop_pipe_vertical_a.png", cable_rect.position, "tl", SliceBuilder.PRESENT, 0),
		b.piece("duct_b.png", cable_rect.position + Vector2(-18, 140), "tl", SliceBuilder.PRESENT, 0),
	]
	for i in 2:
		var short := "prop_cables_hanging_a.png" if i == 0 else "prop_cables_hanging_b.png"
		cable_front.append(b.piece(short, Vector2(CABLE_X + 4 + i * 24, cable_rect.end.y), "bl", SliceBuilder.PRESENT, 0))
	var pipe := b.tex("prop_pipe_vertical_a.png").get_image()
	var hanging := b.tex("prop_cables_hanging_a.png").get_image()
	var cable_side := Image.create_empty(pipe.get_width(), int(cable_rect.size.y), false, Image.FORMAT_RGBA8)
	var hanging_y := cable_side.get_height() - hanging.get_height()
	for y in range(0, hanging_y, pipe.get_height()):
		var rows := mini(pipe.get_height(), hanging_y - y)
		cable_side.blit_rect(pipe, Rect2i(0, 0, pipe.get_width(), rows), Vector2i(0, y))
	var hanging_x := floori((cable_side.get_width() - hanging.get_width()) * 0.5)
	cable_side.blit_rect(hanging, Rect2i(Vector2i.ZERO, hanging.get_size()), Vector2i(hanging_x, hanging_y))
	depth.add_volume(cable_rect, cable_front, SliceBuilder.PRESENT, 0.0, ImageTexture.create_from_image(cable_side))


func _build_back_wall(ceiling: float) -> void:
	var back := SliceBuilder.new(world, depth.back_wall)
	var strip := back.wall(x0, x1 + 40, ground, ["wall_bay_plain_a.png", "wall_bay_window_a.png", "wall_bay_plain_b.png", "wall_bay_door_b.png", "wall_bay_window_b.png", "wall_bay_plain_a.png"], ceiling, true, false)
	# Cover the left margin exposed by the back wall's fixed offset.
	var bay_top := ground - strip.bay_height() + strip.sink
	back.tile_rect("wall_bay_plain_a.png", Rect2(x0 - 40, bay_top, 40, strip.bay_height()), SliceBuilder.BOTH, -8)
	back.tile_x("wall_upper_band_a.png", x0 - 40, x0, ceiling, SliceBuilder.BOTH, -9)
	var back_ground := depth.back_point(Vector2(x0, ground)).y
	var lift := back_ground - ground
	pod_closed = _back_piece(back, "prop_pod_closed_a.png", Vector2(POD_X, back_ground), -1)
	pod_open = _back_piece(back, "prop_pod_open_a.png", Vector2(POD_X, back_ground), -1)
	pod_open.hide()
	var glow := back.piece("light_pod_a.png", Vector2(POD_X + 90, back_ground - 60), "c", SliceBuilder.PRESENT, -1)
	var additive := CanvasItemMaterial.new()
	additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	additive.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	glow.material = additive
	pod_light = PointLight2D.new()
	pod_light.texture = preload("res://core/feel/light_radial.tres")
	pod_light.texture_scale = 1.1
	pod_light.color = Color("dfeff2")
	pod_light.energy = 1.1
	pod_light.position = Vector2(POD_X + 90, back_ground - 70)
	pod_light.add_to_group(SliceBuilder.PRESENT)
	depth.back_wall.add_child(pod_light)

	for i in LAMPS.size():
		var at := Vector2(LAMPS[i], ceiling + lift + 70)
		var lamp := back.lamp(at, SliceBuilder.PRESENT, true, 3 + i)
		lamp.z_index = -depth.back_wall.z_index  # Draw the fixture at room z = 0.
		lamps.append(lamp)
		back.lamp(at, SliceBuilder.MEMORY).z_index = lamp.z_index
	_collect_lights.call_deferred(strip)

	for bed_x: float in [440.0, 900.0, 1430.0]:
		_back_piece(back, "prop_gurney_a.png", Vector2(bed_x, back_ground), -2)
		_back_piece(back, "girder_beam_a.png", Vector2(bed_x - 24, ceiling + lift + 128), -3)
	_back_piece(back, "prop_stool_a.png", Vector2(1040, back_ground), -2)
	_back_piece(back, "prop_cart_a.png", Vector2(1560, back_ground), -2)
	_back_piece(back, "prop_weeds_a.png", Vector2(1320, back_ground), -1, SliceBuilder.PRESENT)
	_back_piece(back, "prop_pipe_vertical_a.png", Vector2(CABLE_X, ceiling + lift), -1, SliceBuilder.MEMORY, "tl")
	_back_piece(back, "duct_b.png", Vector2(CABLE_X - 18, ceiling + lift + 140), -1, SliceBuilder.MEMORY, "tl")

	back.piece("prop_hazard_plate_a.png", Vector2(CABLE_X - 60, back_ground - 150), "c", SliceBuilder.PRESENT, -1)
	for era: StringName in [SliceBuilder.PRESENT, SliceBuilder.MEMORY]:
		var tint := Color(1.0, 0.8, 0.68) if era == SliceBuilder.PRESENT else Color.WHITE
		var monitor := back.piece("prop_terminal_wall_a.png", Vector2(936, back_ground - 130), "bl", era, -2, false, tint)
		monitor.material.set_shader_parameter("terminal_housing_brightness", BACK_ROW_TINT.r)


func _back_piece(back: SliceBuilder, short: String, at: Vector2, z: int, era := SliceBuilder.BOTH, anchor := "bl") -> Node2D:
	# Place at a neutral z so legacy flat-room shading and its -7 px lift
	# don't compound the explicit back-row tint and rear floor height.
	var art := back.piece(short, at, anchor, era, 0, false, BACK_ROW_TINT)
	art.z_index = z
	return art


func _collect_lights(strip: KitStrip) -> void:
	lights.assign(strip.lights)
	for lamp in lamps:
		if lamp.flicker: lights.append(lamp.flicker)
	lights.sort_custom(func(a: FlickerSprite, c: FlickerSprite) -> bool: return a.global_position.x < c.global_position.x)


func _physics_process(delta: float) -> void:
	if world == null:
		return
	_cable_bounce = maxf(0.0, _cable_bounce - delta)
	if world.current_room == room_id:
		var p := world.player
		# The player moves after this room's callback. Its delta belongs to the last tick.
		if _was_in_control and (not intro_done or world.hud.head_id() == &"move"):
			_move_distance += absf(p.get_position_delta().x)
			_jumped = _jumped or p.velocity.y < 0.0
			if _move_distance >= 120.0 and _jumped:
				world.hud.clear_head(&"move")
		if p.body_low or p.global_position.x > CABLE_X + 56:
			world.hud.clear_head(&"slide")
	if world.current_room == room_id and world.current_layer == 0:
		_cable_spark -= delta
		if _cable_spark <= 0.0:
			_cable_spark = CABLE_SPARK_SECONDS
			world.fx.sparks(Vector2(CABLE_X + 28, ground - CABLE_GAP), Vector2(0.3, 0.5), 0.25)
	if not intro_done:
		_advance_intro(delta)
	_was_in_control = world.current_room == room_id and world.player.can_act()


func _advance_intro(delta: float) -> void:
	intro_time += delta
	# Lights fail one after another, nearest the pod first; the last one
	# keeps flickering.
	for i in lights.size() - 1:
		if intro_time >= 0.6 + LAMP_OUT_STEP * i and lights[i].powered:
			lights[i].set_powered(false)
			world.fx.sparks(lights[i].global_position + Vector2(lights[i].size().x / 2.0, 20), Vector2.DOWN, 0.3)
	if intro_time >= 0.6 + LAMP_OUT_STEP * maxf(lights.size() - 1, 1) and pod_closed.visible:
		pod_closed.visible = false
		pod_open.visible = true
		world.fx.dust(Vector2(POD_X + 90, ground), 1.2)
	# Weak first steps, easing to full speed.
	var weak := clampf((intro_time - 1.8) / WEAK_STEPS_SECONDS, 0.0, 1.0)
	world.player.move_speed_scale = lerpf(WEAK_STEP_SCALE, 1.0, weak)
	world.player.controls_enabled = intro_time >= 1.8
	if intro_time >= 1.8 + WEAK_STEPS_SECONDS:
		intro_done = true
		world.player.move_speed_scale = 1.0
		if world.current_room == room_id and world.player.health > 0 and world.hud.head_id() != &"slide":
			if _move_distance < 120.0 or not _jumped:
				world.hud.show_head(&"move", "A / D  move     Space  jump")


func skip_intro() -> void:
	_intro_skipped = true
	intro_time = 99.0
	for i in lights.size() - 1:
		lights[i].set_powered(false)
	pod_closed.visible = false
	pod_open.visible = true
	world.player.controls_enabled = true
	world.player.move_speed_scale = 1.0
	intro_done = true


func _touch_cable(_zone: SliceTrigger) -> void:
	var p := world.player
	if p.health <= 0 or p.body_low or _cable_bounce > 0.0:
		return
	# Teaching hazard: a spark and a push back, no damage.
	_cable_bounce = 0.6
	p.velocity.x = -signf(CABLE_X + 28 - p.global_position.x) * 260.0
	world.fx.sparks(Vector2(CABLE_X + 28, ground - CABLE_GAP), Vector2(-p.facing, 0.2), 0.6)
	world.hud.show_head(&"slide", tr("R1_SLIDE_HINT"))


func _read_label(_spot: SliceInteractable) -> void:
	world.open_card("Medical label · Pod 04", "Long-term care. Neural suspension.\nCognitive continuity: not assessed.\nWake protocol: manual.\n\nThe patient name field has been left blank.")
	if not label_read:
		label_read = true
		world.reach_checkpoint(&"r1_label")
		world.progress_changed.emit()


func reset_room() -> void:
	super()
	label_read = false
	_cable_bounce = 0.0
	_cable_spark = 0.0
	_move_distance = 0.0
	_jumped = false
	_was_in_control = false
	if _intro_skipped:
		# A skipped introduction leaves its original lighting in place.
		world.player.controls_enabled = true
		world.player.move_speed_scale = 1.0
	else:
		intro_time = 0.0
		intro_done = false
		for light in lights:
			light.set_powered(true)
		pod_closed.show()
		pod_open.hide()
		world.player.controls_enabled = false
		world.player.move_speed_scale = WEAK_STEP_SCALE
