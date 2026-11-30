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

var lamps: Array[KitLamp] = []
## Every failing light in the ward, nearest the pod first (strip tubes + lamps).
var lights: Array[FlickerSprite] = []
var pod_closed: Node2D
var pod_open: Node2D
var pod_light: PointLight2D
var label_read := false
var intro_time := 0.0
var intro_done := false
var _cable_bounce := 0.0
var _cable_spark := 0.0


func build() -> void:
	var ceiling := ground - SliceLayout.ROOM_HEIGHT
	var strip := b.wall(x0, x1, ground, ["wall_bay_plain_a.png", "wall_bay_window_a.png", "wall_bay_plain_b.png", "wall_bay_door_b.png", "wall_bay_window_b.png", "wall_bay_plain_a.png"], ceiling)
	b.floor_run(x0 - 40, x1, ground)
	world.add_solid(Rect2(x0 - 40, ceiling - 400, 40, ground - ceiling + 400), 3)
	b.dark_fill(Rect2(x0 - 400, ceiling - 400, 400, 1400), SliceBuilder.PRESENT, 4)
	b.dark_fill(Rect2(x0 - 400, ceiling - 400, 400, 1400), SliceBuilder.MEMORY, 4)
	# Pod (landmark), closed until the intro opens it.
	pod_closed = b.piece("prop_pod_closed_a.png", Vector2(POD_X, ground), "bl", SliceBuilder.BOTH, -1)
	pod_open = b.piece("prop_pod_open_a.png", Vector2(POD_X, ground), "bl", SliceBuilder.BOTH, -1)
	pod_open.visible = false
	var glow := b.piece("light_pod_a.png", Vector2(POD_X + 90, ground - 60), "c", SliceBuilder.PRESENT, -1)
	var additive := CanvasItemMaterial.new()
	additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	additive.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	glow.material = additive
	pod_light = PointLight2D.new()
	pod_light.texture = preload("res://core/feel/light_radial.tres")
	pod_light.texture_scale = 1.1
	pod_light.color = Color("dfeff2")
	pod_light.energy = 1.1
	pod_light.position = Vector2(POD_X + 90, ground - 70)
	pod_light.add_to_group(SliceBuilder.PRESENT)
	world.add_child(pod_light)
	interactable(&"pod_label", Vector2(POD_X + 90, ground - 50), "Read the pod's medical label", _read_label, 1, 130)
	# Jump teaching: a toppled locker with a cabinet on it (about 0.8 EH).
	var locker := b.piece("prop_locker_toppled_a.png", Vector2(LOCKER_X, ground), "bl", SliceBuilder.BOTH, 0)
	var cabinet := b.piece("prop_cabinet_toppled_a.png", Vector2(LOCKER_X + 6, ground - 49), "bl", SliceBuilder.BOTH, 0)
	EnvironmentSurface.natural_prop(locker)
	EnvironmentSurface.natural_prop(cabinet)
	EnvironmentSurface.prop_contact_shadow(world, Vector2(LOCKER_X + 47, ground + 2), 112)
	var locker_body := world.add_solid(Rect2(LOCKER_X, ground - 93, 94, 93), 3)
	locker_body.set_meta("natural_prop_depth", true)
	# Slide teaching: a hanging cable bundle, bottom 0.75 EH above the floor.
	var cable_bottom := ground - CABLE_GAP
	var cable_body := world.add_solid(Rect2(CABLE_X, ceiling, 56, cable_bottom - ceiling), 1)
	cable_body.set_meta("natural_prop_depth", true)
	var pipe := b.piece("prop_pipe_vertical_a.png", Vector2(CABLE_X, ceiling), "tl", SliceBuilder.BOTH, 0)
	var duct := b.piece("duct_b.png", Vector2(CABLE_X - 18, ceiling + 140), "tl", SliceBuilder.BOTH, 0)
	EnvironmentSurface.natural_prop(pipe, 1)
	EnvironmentSurface.natural_prop(duct)
	for i in 2:
		var cables := b.piece("prop_cables_hanging_a.png" if i == 0 else "prop_cables_hanging_b.png", Vector2(CABLE_X + 4 + i * 24, cable_bottom), "bl", SliceBuilder.PRESENT, 1)
		EnvironmentSurface.natural_prop(cables, 2)
	b.piece("prop_hazard_plate_a.png", Vector2(CABLE_X - 60, ground - 150), "c", SliceBuilder.PRESENT, -1)
	b.piece("decal_hazard_floor_a.png", Vector2(CABLE_X - 22, ground + 2), "bl", SliceBuilder.PRESENT, -1)
	trigger(Rect2(CABLE_X - 6, cable_bottom - 8, 68, 30), _touch_cable, 1, false)
	# Memory: the same ward intact; the cable run is in its ceiling duct.
	b.memory_block(Rect2(LOCKER_X, ground - 93, 94, 93), 0, true)
	# Lamps that go out in the intro (the far one stays, flickering).
	for i in LAMPS.size():
		lamps.append(b.lamp(Vector2(LAMPS[i], ceiling + 70), SliceBuilder.PRESENT, true, 3 + i))
		b.lamp(Vector2(LAMPS[i], ceiling + 70), SliceBuilder.MEMORY, true)
	_collect_lights.call_deferred(strip)
	b.piece("prop_cabinet_a.png", Vector2(620, ground), "bl", SliceBuilder.BOTH, -2)
	# Repeated bed stations and a suspended beam read as a ward rail. These
	# remain background dressing; the jump/slide teaching colliders are unchanged.
	for bed_x in [440.0, 900.0, 1430.0]:
		b.piece("prop_gurney_a.png", Vector2(bed_x, ground), "bl", SliceBuilder.BOTH, -2)
		b.piece("girder_beam_a.png", Vector2(bed_x - 24, ceiling + 128), "bl", SliceBuilder.BOTH, -3)
	# Keep only the middle wall monitor in both eras.
	b.piece("prop_terminal_wall_a.png", Vector2(936, ground - 130), "bl", SliceBuilder.PRESENT, -2, false, Color(1.0, 0.8, 0.68))
	b.piece("prop_terminal_wall_a.png", Vector2(936, ground - 130), "bl", SliceBuilder.MEMORY, -2)
	b.piece("prop_stool_a.png", Vector2(1040, ground), "bl", SliceBuilder.BOTH, -2)
	b.piece("prop_cart_a.png", Vector2(1560, ground), "bl", SliceBuilder.BOTH, -2)
	b.piece("prop_weeds_a.png", Vector2(1320, ground), "bl", SliceBuilder.PRESENT, -1)
	# The old foreground heap was placed 120 px below the walkable surface.
	# Its opaque silhouette covered the foundation and looked like a hole.
	partition(x1, ground, ceiling)
	b.piece("prop_blast_door_open_a.png", Vector2(x1, ground), "bc", SliceBuilder.BOTH, 3)
	world.spawn_point = Vector2(SPAWN_X, ground - 60)
	world.checkpoint_position = world.spawn_point
	world.checkpoint_id = &"r1_start"


func _collect_lights(strip: KitStrip) -> void:
	lights.assign(strip.lights)
	for lamp in lamps:
		if lamp.flicker: lights.append(lamp.flicker)
	lights.sort_custom(func(a: FlickerSprite, c: FlickerSprite) -> bool: return a.global_position.x < c.global_position.x)


func entered() -> void:
	if not intro_done and intro_time == 0.0:
		world.hud.hint = ""


func _physics_process(delta: float) -> void:
	if world == null:
		return
	_cable_bounce = maxf(0.0, _cable_bounce - delta)
	if world.current_room == room_id and world.current_layer == 0:
		_cable_spark -= delta
		if _cable_spark <= 0.0:
			_cable_spark = CABLE_SPARK_SECONDS
			world.fx.sparks(Vector2(CABLE_X + 28, ground - CABLE_GAP), Vector2(0.3, 0.5), 0.25)
	if intro_done:
		return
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
		world.hud.hint = "A / D  move     Space  jump"


func skip_intro() -> void:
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
	if p.body_low or _cable_bounce > 0.0:
		return
	# Teaching hazard: a spark and a push back, no damage.
	_cable_bounce = 0.6
	p.velocity.x = -signf(CABLE_X + 28 - p.global_position.x) * 260.0
	world.fx.sparks(Vector2(CABLE_X + 28, ground - CABLE_GAP), Vector2(-p.facing, 0.2), 0.6)
	world.hud.hint = tr("R1_SLIDE_HINT")


func _read_label(_spot: SliceInteractable) -> void:
	world.open_card("Medical label · Pod 04", "Long-term care. Neural suspension.\nCognitive continuity: not assessed.\nWake protocol: manual.\n\nThe patient name field has been left blank.")
	if not label_read:
		label_read = true
		world.set_checkpoint(&"r1_label", Vector2(POD_X + 260, ground - 60))


func on_respawn(_checkpoint: StringName) -> void:
	world.player.move_speed_scale = 1.0
	world.player.controls_enabled = true
