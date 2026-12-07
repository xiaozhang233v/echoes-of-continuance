extends SliceRoom
## R4 Collapsed transfer: P2, space and momentum (level doc P2).
## 1. Safe intro: a 1.2 EH crack in the Present floor over a shallow pit (a
##    fall costs one hit point and returns him to the approach bank); the
##    Memory floor is whole.
## 2. Normal use: a 4.75 EH fault, wider than a running coyote double jump.
##    Memory has a security
##    partition before it and a closed gate after it, so the route is: jump
##    in the Present, switch to Memory in the air (momentum kept), land on the
##    Memory floor, switch back before the gate onto the far Present ledge.
## 3. Pressure: the transfer platform creaks for 2 s, then drops. Its Memory
##    twin is intact at the same height; switching while it gives way lands
##    Elias on it. In the Present the far side is buried, in Memory a gate
##    closes the far end, so he crosses in Memory and switches back.
## Shared landmark columns stand at the same coordinates in both layers.

const CRACK := Vector2(6720.0, 6864.0)
const EAST_SHIFT := 60.0
const FAULT := Vector2(7400.0, 7910.0 + EAST_SHIFT)
const PARTITION_X := 7330.0
const GATE_X := 8100.0 + EAST_SHIFT
const PLATFORM := Vector2(8300.0 + EAST_SHIFT, 8900.0 + EAST_SHIFT)
const ENTRY_BARRIER_X := 8262.0 + EAST_SHIFT
const FAR_BURIED := Vector2(8900.0 + EAST_SHIFT, 8980.0 + EAST_SHIFT)
const FAR_GATE_X := 9300.0 + EAST_SHIFT
const CREAK_SECONDS := 2.0
const COLUMNS := [6620.0, 7250.0, 7956.0 + EAST_SHIFT, 8200.0 + EAST_SHIFT, 9000.0 + EAST_SHIFT]
## The wall pier visible behind the gantry, lost in the later ruined layer.
const LOST_PIER_X := 8736.0
## The torn silhouette can recede by 54px. Back it past the deepest notch.
const BANK_BACKING_LAP := 64.0

var platform_body: StaticBody2D
var platform_art: Array[Sprite2D] = []
var platform_remains: Node2D
var _collapse_tweens: Array[Tween] = []
var creak := -1.0
var collapsed := false


func build() -> void:
	var ceiling := ground - SliceLayout.ROOM_HEIGHT
	var ruined_wall := b.wall(x0, x1, ground, ["wall_bay_plain_a.png", "wall_bay_breach_b.png", "wall_bay_plain_b.png", "wall_bay_window_a.png", "wall_bay_breach_a.png", "wall_bay_plain_a.png", "wall_bay_plain_b.png", "wall_bay_window_b.png", "wall_bay_plain_a.png", "wall_bay_breach_b.png", "wall_bay_plain_b.png", "wall_bay_plain_a.png"], ceiling, true, false, [FAULT.x + 70, PLATFORM.x + 100])
	# The later ruined layer lost the middle wall pier behind the gantry.
	# Retain its mounting plate and stump to register with the intact Memory.
	for child in ruined_wall.get_children():
		if child is Sprite2D and child.texture and "wall_joint_a.png" in child.texture.resource_path:
			var centre: float = child.global_position.x + child.texture.get_width() / 2.0
			if is_equal_approx(centre,LOST_PIER_X):
				var plate := Sprite2D.new()
				plate.texture = child.texture
				plate.material = child.material
				plate.centered = false
				plate.region_enabled = true
				plate.region_rect = Rect2(0,0,child.texture.get_width(),12)
				plate.position = child.position
				ruined_wall.add_child(plate)
				child.region_enabled = true
				child.region_rect = Rect2(0,child.texture.get_height() - 16,child.texture.get_width(),16)
				child.position.y += child.texture.get_height() - 16
				child.set_meta("broken_support",true)
	# Open the wall's Present roof backing too, revealing the same sky as the breach.
	for node in world.get_children():
		if node is ColorRect and node.is_in_group(SliceBuilder.PRESENT) and node.position == Vector2(x0, ceiling - 400):
			node.size.x = FAULT.x + 70 - x0
			b.dark_fill(Rect2(FAULT.y - 40, node.position.y, x1 - (FAULT.y - 40), node.size.y), SliceBuilder.PRESENT, -10)
	# Split only the ruined ceiling art; retain the existing ceiling collision.
	b.ceiling_run(x0, FAULT.x + 70, ceiling)
	b.ceiling_run(FAULT.y - 40, x1, ceiling)
	b.tile_x("ceiling_cut_a.png", FAULT.x + 70, FAULT.y - 40, ceiling - 52, SliceBuilder.MEMORY, -3)
	# Narrow slab returns close the two exposed roof cuts without filling the gap.
	for edge in [FAULT.x + 70, FAULT.y - 40]:
		b.tile_rect("ceiling_cut_a.png", Rect2(edge - 8, ceiling - 52, 16, 53), SliceBuilder.PRESENT, -2)
	world.add_solid(Rect2(x0, ceiling - 60, x1 - x0, 60), 3)
	b.roof_fill(Rect2(x0,ceiling - 400,FAULT.x + 70 - x0,348),SliceBuilder.PRESENT)
	b.roof_fill(Rect2(FAULT.y - 40,ceiling - 400,x1 - FAULT.y + 40,348),SliceBuilder.PRESENT)
	b.roof_fill(Rect2(x0,ceiling - 400,x1 - x0,348),SliceBuilder.MEMORY)
	b.shaft(FAULT.x + 80, ground - 380, FAULT.y - FAULT.x - 100)
	b.shaft(PLATFORM.x + 180, ground - 380, 440)
	# Floors: shared stretches, Present gaps, Memory-only spans over them.
	b.floor_run(x0, CRACK.x, ground)
	b.floor_run(CRACK.x, CRACK.y, ground, 2)
	b.floor_run(CRACK.y, FAULT.x, ground)
	b.floor_run(FAULT.x, FAULT.y, ground, 2)
	b.floor_run(FAULT.y, PLATFORM.x, ground)
	b.floor_run(PLATFORM.y, x1, ground)
	# Shallow pit under the crack (Present); falling in sends Elias back.
	# Preserve the safe respawn collider without drawing a road inside the pit.
	world.add_solid(Rect2(CRACK.x, ground + 120, CRACK.y - CRACK.x, 240), 1)
	# Overscan behind the chipped banks too: their transparent notches must
	# reveal the recessed wall, never narrow black rectangles below the rim.
	b.recess(Rect2(CRACK.x-BANK_BACKING_LAP,ground,CRACK.y-CRACK.x+2*BANK_BACKING_LAP,600),SliceBuilder.PRESENT,-9,1.0)
	b.recess(Rect2(FAULT.x-BANK_BACKING_LAP,ground,FAULT.y-FAULT.x+2*BANK_BACKING_LAP,600),SliceBuilder.PRESENT,-9,1.0)
	trigger(Rect2(CRACK.x, ground + 60, CRACK.y - CRACK.x, 60), _fall_into_crack, 1, false)
	# Each bank gets its own textured rock section in break_floor_edge below;
	# repeating the same 360px end stamp made all four cliffs look identical.
	# Broken steel interrupts both roof cuts; the pit panels have no flat landing top.
	b.piece("girder_broken_a.png", Vector2(FAULT.x + 62, ceiling - 52), "tl", SliceBuilder.PRESENT, -2)
	b.piece("girder_broken_b.png", Vector2(FAULT.y - 88, ceiling - 52), "tl", SliceBuilder.PRESENT, -2, true)
	# All pit fragments start at least 90 px below ground. Their texture bottoms
	# sit below the normal grounded camera (ground + 120), hiding hard base edges.
	b.piece("prop_panel_fallen_a.png", Vector2(FAULT.x + 135, ground + 100), "tl", SliceBuilder.PRESENT, -4)
	b.piece("prop_panel_fallen_b.png", Vector2(FAULT.x + 180, ground + 165), "tl", SliceBuilder.PRESENT, -4)
	b.piece("girder_broken_b.png", Vector2(FAULT.y - 58, ground + 100), "tl", SliceBuilder.PRESENT, -1, true)
	b.piece("collapse_heap_a.png", Vector2(FAULT.x + 24, ground + 200), "tl", SliceBuilder.PRESENT, -3)
	# Damage follows the actual bank edges. No glowing tape or fake landing.
	for span in [CRACK,FAULT]:
		EnvironmentSurface.break_floor_edge(world,span.x,ground,true)
		EnvironmentSurface.break_floor_edge(world,span.y,ground,false)
	# Memory partition before the fault and the gate after it.
	b.memory_barrier(Rect2(PARTITION_X, ceiling, 40, ground - ceiling), "SECURITY")
	b.memory_barrier(Rect2(GATE_X, ceiling, 40, ground - ceiling), "GATE 4")
	# Transfer platform: Present collapses, Memory twin intact at the same height.
	b.piece("gantry_frame_a.png", Vector2((PLATFORM.x + PLATFORM.y) / 2.0, ground + 30), "bc", SliceBuilder.BOTH, -7)
	for i in 2:
		var at := Vector2(PLATFORM.x + i * 300.0, ground - 6)
		platform_art.append(b.piece("gantry_platform_a.png", at, "tl", SliceBuilder.PRESENT, -1))
		b.piece("gantry_platform_a.png", at, "tl", SliceBuilder.MEMORY, -1)
	platform_body = world.add_solid(Rect2(PLATFORM.x, ground, PLATFORM.y - PLATFORM.x, 40), 1)
	platform_remains = b.state_piece("collapse_heap_a.png", Vector2((PLATFORM.x + PLATFORM.y) / 2.0, ground + 235), "bc", SliceBuilder.PRESENT, -1)
	platform_remains.visible = false
	b.recess(Rect2(PLATFORM.x,ground+40,PLATFORM.y-PLATFORM.x,600),SliceBuilder.BOTH)
	world.add_solid(Rect2(PLATFORM.x, ground, PLATFORM.y - PLATFORM.x, 40), 2)
	b.memory_barrier(Rect2(ENTRY_BARRIER_X, ceiling, 38, ground - ceiling), "PLATFORM LOCKED")
	b.piece("collapse_block_b.png", Vector2(FAR_BURIED.x - 60, ground), "bl", SliceBuilder.PRESENT, 3)
	# Continue the same buried structure to the roof; collision stays unchanged.
	b.tile_rect("collapse_block_b.png", Rect2(FAR_BURIED.x - 60, ceiling, 243, ground - 305 - ceiling), SliceBuilder.PRESENT, 3)
	world.add_solid(Rect2(FAR_BURIED.x, ceiling, FAR_BURIED.y - FAR_BURIED.x, ground - ceiling), 1)
	b.memory_barrier(Rect2(FAR_GATE_X, ceiling, 40, ground - ceiling), "GATE 5")
	trigger(Rect2(PLATFORM.x + 40, ground - 140, PLATFORM.y - PLATFORM.x - 80, 140), _start_creak, 1, false)
	# Landmark columns, same coordinates in both layers.
	for x in COLUMNS:
		b.piece("landmark_column_a.png", Vector2(x, ground), "bc", SliceBuilder.BOTH, -6)
	for x in [x0 + 160, CRACK.y + 320]:
		b.lamp(Vector2(x, ceiling + 70), SliceBuilder.PRESENT, true)
		b.lamp(Vector2(x, ceiling + 70), SliceBuilder.MEMORY, true)
	b.piece("prop_rubble_a.png", Vector2(FAULT.x + 210, ground + 385), "tl", SliceBuilder.PRESENT, -2)
	partition(x1, ground, ceiling)
	b.piece("prop_blast_door_open_c.png", Vector2(x1, ground), "bc", SliceBuilder.BOTH, 3)
	trigger(Rect2(x0 + 40, ground - 300, 60, 300), func(_t: SliceTrigger) -> void: world.set_checkpoint(&"r4_entry", Vector2(x0 + 120, ground - 60)), 3, true)
	trigger(Rect2(CRACK.y + 200, ground - 300, 60, 300), func(_t: SliceTrigger) -> void: world.set_checkpoint(&"r4_fault", Vector2(CRACK.y + 230, ground - 60)), 3, true)
	trigger(Rect2(GATE_X + 60, ground - 300, 60, 300), func(_t: SliceTrigger) -> void: world.set_checkpoint(&"r4_collapse", Vector2(GATE_X + 120, ground - 60)), 1, true)


func entered() -> void:
	world.active_encounter = &""


func _fall_into_crack(_zone: SliceTrigger) -> void:
	var bank := CRACK.x - 80 if world.player.velocity.x >= 0.0 else CRACK.y + 80
	world.soft_respawn(Vector2(bank, ground - 60))
	if world.player.health > 0:
		world.hud.clear_head()
		update_past_hint()


func _start_creak(_zone: SliceTrigger) -> void:
	if collapsed or creak >= 0.0 or world.player.health <= 0:
		return
	creak = CREAK_SECONDS
	world.hud.show_head(&"creak", "The platform shifts under him…")


func _physics_process(delta: float) -> void:
	if world == null or creak < 0.0 or collapsed:
		return
	creak -= delta
	if world.player.global_position.x < PLATFORM.x or world.player.global_position.x > PLATFORM.y:
		world.hud.clear_head(&"creak")
	# Creak: tremors and dust from the frame while the timer runs.
	if Engine.get_physics_frames() % 12 == 0:
		world.shake(0.12,0)
		world.fx.in_layer(0,func() -> void: world.fx.dust(Vector2(randf_range(PLATFORM.x, PLATFORM.y), ground), 0.5))
	for art in platform_art:
		art.position.y = ground - 6 + (1.0 if Engine.get_physics_frames() % 4 < 2 else 0.0)
	if creak <= 0.0:
		_collapse()


func _collapse() -> void:
	collapsed = true
	world.hud.clear_head(&"creak")
	creak = -1.0
	platform_body.collision_layer = 0
	platform_remains.visible = true
	world.shake(0.6,0)
	world.fx.in_layer(0,func() -> void:
		world.fx.debris(Vector2((PLATFORM.x + PLATFORM.y) / 2.0, ground), Vector2.UP, 2.0)
		world.fx.dust(Vector2((PLATFORM.x + PLATFORM.y) / 2.0, ground + 40), 2.0))
	for art in platform_art:
		var tween := art.create_tween()
		_collapse_tweens.append(tween)
		tween.tween_property(art, "position:y", art.position.y + 700.0, 0.9).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tween.parallel().tween_property(art, "modulate:a", 0.0, 0.9)


func reset_room() -> void:
	super()
	for tween in _collapse_tweens:
		if tween.is_valid(): tween.kill()
	_collapse_tweens.clear()
	creak = -1.0
	collapsed = false
	platform_body.collision_layer = 1
	platform_remains.visible = false
	for i in platform_art.size():
		platform_art[i].position.y = ground - 6
		platform_art[i].modulate.a = 1.0
