extends SliceRoom
## R4 Collapsed transfer: P2, space and momentum (level doc P2).
## 1. Safe intro: a 1.2 EH crack in the Present floor over a shallow pit (a
##    fall only sends Elias back to this stretch); the Memory floor is whole.
## 2. Normal use: a 3.2 EH fault, wider than a double jump (doc: 2.6 EH, which
##    Elias's measured double jump would clear). Memory has a security
##    partition before it and a closed gate after it, so the route is: jump
##    in the Present, switch to Memory in the air (momentum kept), land on the
##    Memory floor, switch back before the gate onto the far Present ledge.
## 3. Pressure: the transfer platform creaks for 2 s, then drops. Its Memory
##    twin is intact at the same height; switching while it gives way lands
##    Elias on it. In the Present the far side is buried, in Memory a gate
##    closes the far end, so he crosses in Memory and switches back.
## Shared landmark columns stand at the same coordinates in both layers.

const CRACK := Vector2(6720.0, 6864.0)
const FAULT := Vector2(7400.0, 7784.0)
const PARTITION_X := 7330.0
const GATE_X := 7980.0
const PLATFORM := Vector2(8300.0, 8900.0)
const ENTRY_BARRIER_X := 8262.0
const FAR_BURIED := Vector2(8900.0, 8980.0)
const FAR_GATE_X := 9300.0
const CREAK_SECONDS := 2.0
const COLUMNS := [6620.0, 7250.0, 7830.0, 8200.0, 9000.0]

var platform_body: StaticBody2D
var platform_art: Array[Sprite2D] = []
var creak := -1.0
var collapsed := false


func build() -> void:
	var ceiling := ground - SliceLayout.ROOM_HEIGHT
	b.wall(x0, x1, ground, ["wall_bay_plain_a.png", "wall_bay_breach_b.png", "wall_bay_plain_b.png", "wall_bay_window_a.png", "wall_bay_breach_a.png", "wall_bay_plain_a.png", "wall_bay_plain_b.png", "wall_bay_window_b.png", "wall_bay_plain_a.png", "wall_bay_breach_b.png", "wall_bay_plain_b.png", "wall_bay_plain_a.png"], ceiling, true, true, [FAULT.x - 120, PLATFORM.x + 100])
	b.shaft(FAULT.x - 40, ground - 380, 440)
	b.shaft(PLATFORM.x + 180, ground - 380, 440)
	# Floors: shared stretches, Present gaps, Memory-only spans over them.
	b.floor_run(x0, CRACK.x, ground)
	b.floor_run(CRACK.x, CRACK.y, ground, 2)
	b.floor_run(CRACK.y, FAULT.x, ground)
	b.floor_run(FAULT.x, FAULT.y, ground, 2)
	b.floor_run(FAULT.y, PLATFORM.x, ground)
	b.floor_run(PLATFORM.y, x1, ground)
	# Shallow pit under the crack (Present); falling in sends Elias back.
	b.floor_run(CRACK.x, CRACK.y, ground + 120, 1)
	b.tile_rect("floor_fill_a.png", Rect2(CRACK.x, ground, CRACK.y - CRACK.x, 120), SliceBuilder.PRESENT, -9, Color(0.4, 0.38, 0.36))
	trigger(Rect2(CRACK.x, ground + 60, CRACK.y - CRACK.x, 60), func(_t: SliceTrigger) -> void: world.soft_respawn(), 1, false)
	b.piece("floor_end_a.png", Vector2(CRACK.x - 360, ground + 108 - 108), "tl", SliceBuilder.PRESENT, -1)
	b.piece("floor_end_a.png", Vector2(CRACK.y, ground), "tl", SliceBuilder.PRESENT, -1, true)
	b.piece("floor_end_a.png", Vector2(FAULT.x - 360, ground), "tl", SliceBuilder.PRESENT, -1)
	b.piece("floor_end_a.png", Vector2(FAULT.y, ground), "tl", SliceBuilder.PRESENT, -1, true)
	# Memory partition before the fault and the gate after it.
	b.memory_barrier(Rect2(PARTITION_X, ceiling, 40, ground - ceiling), "SECURITY")
	b.memory_barrier(Rect2(GATE_X, ceiling, 40, ground - ceiling), "GATE 4")
	# Transfer platform: Present collapses, Memory twin intact at the same height.
	b.piece("gantry_frame_a.png", Vector2((PLATFORM.x + PLATFORM.y) / 2.0, ground + 30), "bc", SliceBuilder.BOTH, -7)
	for i in 2:
		platform_art.append(b.piece("gantry_platform_a.png", Vector2(PLATFORM.x + i * 300.0, ground - 6), "tl", SliceBuilder.PRESENT, -1))
	platform_body = world.add_solid(Rect2(PLATFORM.x, ground, PLATFORM.y - PLATFORM.x, 40), 1)
	b.memory_block(Rect2(PLATFORM.x, ground, PLATFORM.y - PLATFORM.x, 40), -2, true)
	world.add_solid(Rect2(PLATFORM.x, ground, PLATFORM.y - PLATFORM.x, 40), 2)
	b.memory_barrier(Rect2(ENTRY_BARRIER_X, ceiling, 38, ground - ceiling), "PLATFORM LOCKED")
	b.piece("collapse_block_b.png", Vector2(FAR_BURIED.x - 60, ground), "bl", SliceBuilder.PRESENT, 3)
	world.add_solid(Rect2(FAR_BURIED.x, ceiling, FAR_BURIED.y - FAR_BURIED.x, ground - ceiling), 1)
	b.memory_barrier(Rect2(FAR_GATE_X, ceiling, 40, ground - ceiling), "GATE 5")
	trigger(Rect2(PLATFORM.x + 40, ground - 140, PLATFORM.y - PLATFORM.x - 80, 140), _start_creak, 1, false)
	# Landmark columns, same coordinates in both layers.
	for x in COLUMNS:
		b.piece("landmark_column_a.png", Vector2(x, ground), "bc", SliceBuilder.BOTH, -6)
	for x in [x0 + 160, CRACK.y + 320]:
		b.lamp(Vector2(x, ceiling + 70), SliceBuilder.PRESENT, true)
		b.lamp(Vector2(x, ceiling + 70), SliceBuilder.MEMORY, true)
	b.piece("prop_rubble_a.png", Vector2(CRACK.y + 80, ground), "bl", SliceBuilder.PRESENT, -1)
	b.piece("prop_roots_a.png", Vector2(FAULT.y + 120, ground), "bl", SliceBuilder.PRESENT, -1)
	b.piece("fg_girder_a.png", Vector2(FAULT.x + 120, ceiling - 20), "tl", SliceBuilder.PRESENT, 30)
	partition(x1, ground, ceiling)
	b.piece("prop_blast_door_open_c.png", Vector2(x1, ground), "bc", SliceBuilder.BOTH, 3)
	trigger(Rect2(x0 + 40, ground - 300, 60, 300), func(_t: SliceTrigger) -> void: world.set_checkpoint(&"r4_entry", Vector2(x0 + 120, ground - 60)), 3, true)
	trigger(Rect2(CRACK.y + 200, ground - 300, 60, 300), func(_t: SliceTrigger) -> void: world.set_checkpoint(&"r4_fault", Vector2(CRACK.y + 230, ground - 60)), 3, true)
	trigger(Rect2(GATE_X + 60, ground - 300, 60, 300), func(_t: SliceTrigger) -> void: world.set_checkpoint(&"r4_collapse", Vector2(GATE_X + 120, ground - 60)), 1, true)


func entered() -> void:
	world.active_encounter = &""


func _start_creak(_zone: SliceTrigger) -> void:
	if collapsed or creak >= 0.0:
		return
	creak = CREAK_SECONDS
	world.hud.show_message("The platform shifts under him…", 1.6)


func _physics_process(delta: float) -> void:
	if world == null or creak < 0.0 or collapsed:
		return
	creak -= delta
	# Creak: tremors and dust from the frame while the timer runs.
	if Engine.get_physics_frames() % 12 == 0:
		world.shake(0.12)
		world.fx.dust(Vector2(randf_range(PLATFORM.x, PLATFORM.y), ground), 0.5)
	for art in platform_art:
		art.position.y = ground - 6 + (1.0 if Engine.get_physics_frames() % 4 < 2 else 0.0)
	if creak <= 0.0:
		_collapse()


func _collapse() -> void:
	collapsed = true
	creak = -1.0
	platform_body.collision_layer = 0
	world.shake(0.6)
	world.fx.debris(Vector2((PLATFORM.x + PLATFORM.y) / 2.0, ground), Vector2.UP, 2.0)
	for art in platform_art:
		var tween := art.create_tween()
		tween.tween_property(art, "position:y", art.position.y + 700.0, 0.9).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tween.parallel().tween_property(art, "modulate:a", 0.0, 0.9)


func on_respawn(_checkpoint: StringName) -> void:
	creak = -1.0
	collapsed = false
	platform_body.collision_layer = 1
	for i in platform_art.size():
		platform_art[i].position.y = ground - 6
		platform_art[i].modulate.a = 1.0
