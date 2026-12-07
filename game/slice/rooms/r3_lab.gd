extends SliceRoom
## R3 Prototype lab: the Echo Anchor and P1, the first switch (level doc P1).
## The bench's faint cyan reads from the doorway. Taking the Anchor enables Q.
## The lab's far exit is collapsed in the Present but open in Memory. Past it,
## the corridor is packed with fallen slabs in the Present: switching back
## there is refused (dashed amber outline, two dull pulses, no damage, no
## move). Two steps further the Present is clear and the switch works; in
## Memory a closed shutter ends the corridor, so the switch is required.

const BENCH_X := 4500.0
const TRIAL_X := 5120.0
const EXIT_X := 5760.0
const DOORWAY_X := 5700.0
const SLAB_X := 5877.0
const CLEAR_X := 6151.0
const SHUTTER_X := 6330.0
const ANCHOR_LIGHT_ENERGY := 0.8

var bench: Node2D
var bench_empty: Node2D
var bench_light: PointLight2D
var anchor_spot: SliceInteractable
var p1_done := false
var refusal_taught := false
var trial_indicator: Label


func build() -> void:
	var ceiling := ground - SliceLayout.ROOM_HEIGHT
	var corridor_ceiling := ground - SliceLayout.CORRIDOR_HEIGHT
	b.wall(x0, EXIT_X, ground, ["wall_bay_window_a.png", "wall_bay_plain_a.png", "wall_bay_window_b.png", "wall_bay_plain_b.png", "wall_bay_window_a.png", "wall_bay_plain_a.png", "wall_bay_plain_a.png"], ceiling)
	b.wall(EXIT_X, x1, ground, ["wall_bay_plain_b.png", "wall_bay_plain_a.png", "wall_bay_plain_b.png"], corridor_ceiling, false)
	b.floor_run(x0, x1, ground)
	# The lab's ceiling steps down into the exit corridor.
	world.add_solid(Rect2(EXIT_X, ceiling - 60, x1 - EXIT_X, corridor_ceiling - ceiling + 60), 3)
	b.dark_fill(Rect2(EXIT_X, ceiling - 400, x1 - EXIT_X, corridor_ceiling - ceiling + 400), SliceBuilder.PRESENT, -10)
	b.dark_fill(Rect2(EXIT_X, ceiling - 400, x1 - EXIT_X, corridor_ceiling - ceiling + 400), SliceBuilder.MEMORY, -10)
	for group in [SliceBuilder.PRESENT,SliceBuilder.MEMORY]:
		b.roof_fill(Rect2(EXIT_X,ceiling - 400,x1 - EXIT_X,corridor_ceiling - ceiling + 348),group)
	# Above the low corridor: the upper storey's wall band, not a black void.
	b.tile_x("wall_upper_band_b.png", EXIT_X, x1, corridor_ceiling - 252.0, SliceBuilder.BOTH, -9, Color(0.7, 0.68, 0.66))
	# Both ends of the low corridor are steps in the ceiling: pillars up to that band.
	b.pillar(EXIT_X, ground, corridor_ceiling - 252.0)
	b.pillar(x1, ground, corridor_ceiling - 252.0)
	# Landmark: the prototype bench with the Anchor's cyan standby light.
	bench = b.piece("prop_anchor_bench_a.png", Vector2(BENCH_X, ground), "bc", SliceBuilder.BOTH, -1)
	bench_empty = b.piece("prop_anchor_bench_empty_a.png", Vector2(BENCH_X, ground), "bc", SliceBuilder.BOTH, -1)
	bench_empty.visible = false
	bench_light = PointLight2D.new()
	bench_light.texture = preload("res://core/feel/light_radial.tres")
	bench_light.texture_scale = 0.35
	bench_light.color = Color("3fe0f5")
	bench_light.energy = ANCHOR_LIGHT_ENERGY
	bench_light.position = Vector2(BENCH_X, ground - 70)
	world.add_child(bench_light)
	anchor_spot = interactable(&"anchor", Vector2(BENCH_X, ground - 50), "Take the Echo Anchor", _take_anchor, 1, 120)
	# Decorative cyan-screen devices are omitted: cyan only marks an operation.
	for prop in [["prop_stool_a.png", 4380.0], ["prop_chair_a.png", 4960.0], ["prop_console_b.png", 5300.0], ["prop_panel_fallen_a.png", 5520.0]]:
		var group := SliceBuilder.PRESENT if prop[0] == "prop_panel_fallen_a.png" else SliceBuilder.BOTH
		b.piece(prop[0], Vector2(prop[1], ground - (60.0 if prop[0] == "prop_terminal_wall_a.png" else 0.0)), "bl", group, -2)
	for i in 2:
		b.lamp(Vector2(x0 + 360 + i * 900, ceiling + 70), SliceBuilder.PRESENT, true, 31 + i)
		b.lamp(Vector2(x0 + 360 + i * 900, ceiling + 70), SliceBuilder.MEMORY, true)
	# Memory researchers repeat their shift, unaware of Elias.
	var researcher := BehaviorModel.new()
	researcher.label = "researcher"
	researcher.routine = [{"x": 4200.0, "y": ground, "wait": 3.0, "pose": "reach"}, {"x": BENCH_X - 60, "y": ground, "wait": 4.0, "pose": "reach"}, {"x": 5000.0, "y": ground, "wait": 2.0, "pose": "stand"}]
	add_staff(researcher)
	var tech := BehaviorModel.new()
	tech.label = "technician"
	tech.tint = Color(0.58, 0.66, 0.74)
	tech.routine = [{"x": 5300.0, "y": ground, "wait": 5.0, "pose": "reach"}, {"x": 4900.0, "y": ground, "wait": 2.5, "pose": "card"}]
	add_staff(tech)
	# Exit: collapsed in the Present, an open doorway in Memory.
	partition(EXIT_X, ground, ceiling)
	b.piece("collapse_doorway_a.png", Vector2(DOORWAY_X, ground), "bl", SliceBuilder.PRESENT, 3)
	world.add_solid(Rect2(DOORWAY_X, corridor_ceiling, SLAB_X - DOORWAY_X, SliceLayout.CORRIDOR_HEIGHT), 1)
	# Corridor packed with slabs in the Present: the refused-switch zone.
	b.piece("collapse_block_a.png", Vector2(SLAB_X, ground), "bl", SliceBuilder.PRESENT, 3)
	world.add_solid(Rect2(SLAB_X, corridor_ceiling, CLEAR_X - SLAB_X, SliceLayout.CORRIDOR_HEIGHT), 1)
	# A fixed work light and a physical warning make the blocked lower route
	# deliberate. The upper band remains a sealed service space, not a platform.
	var work_lamp := b.lamp(Vector2(DOORWAY_X - 70,corridor_ceiling + 62),SliceBuilder.PRESENT,true)
	work_lamp.flicker.rhythm = []
	b.lamp(Vector2(DOORWAY_X - 70,corridor_ceiling + 62),SliceBuilder.MEMORY,false)
	b.sign(tr("COLLAPSE_SIGN"),Vector2(DOORWAY_X - 115,ground - 174),SliceBuilder.PRESENT,10)
	b.memory_barrier(Rect2(SHUTTER_X, corridor_ceiling, 30, SliceLayout.CORRIDOR_HEIGHT), "SHUTTER CLOSED")
	b.sign("EXIT  →", Vector2(EXIT_X - 90, ground - 250), SliceBuilder.MEMORY, 14)
	trigger(Rect2(x0 + 60, ground - 300, 60, 300), func(_t: SliceTrigger) -> void: world.set_checkpoint(&"r3_entry", Vector2(x0 + 140, ground - 60)), 3, true)
	trigger(Rect2(CLEAR_X + 20, ground - 300, x1 - CLEAR_X - 20, 300), _p1_complete, 1, true)
	world.switch_rejected.connect(_on_rejected)
	trial_indicator = Label.new()
	trial_indicator.text = "Q\n↓"
	trial_indicator.position = Vector2(TRIAL_X - 8, ground - 62)
	trial_indicator.add_theme_color_override("font_color", Color("3fe0f5"))
	trial_indicator.add_theme_font_size_override("font_size", 18)
	trial_indicator.z_index = 3
	trial_indicator.visible = false
	add_child(trial_indicator)
	world.layer_changed.connect(func(_layer: int) -> void: trial_indicator.hide())


func entered() -> void:
	world.active_encounter = &""
	if not world.anchor_acquired:
		world.hud.hint = ""


func reset_room() -> void:
	super()
	set_anchor_owned(false)
	p1_done = false
	refusal_taught = false
	trial_indicator.hide()
	world.hud.hint = ""


func set_anchor_owned(owned: bool) -> void:
	world.anchor_acquired = owned
	anchor_spot.enabled = not owned
	bench.visible = not owned
	bench_empty.visible = owned
	bench_light.energy = 0.0 if owned else ANCHOR_LIGHT_ENERGY


func _take_anchor(_spot: SliceInteractable) -> void:
	if world.anchor_acquired:
		return
	set_anchor_owned(true)
	trial_indicator.show()
	world.open_card("Echo Anchor · prototype", "A wrist unit clamped to the test bench. Its build notes describe a sensor for recorded process data.\n\nThey do not describe what it does when it is worn.")
	world.hud.hint = "Q  switch layer"
	world.set_checkpoint(&"r3_anchor", Vector2(BENCH_X + 80, ground - 60))


func _p1_complete(_zone: SliceTrigger) -> void:
	if p1_done:
		return
	p1_done = true
	world.hud.hint = ""
	world.set_checkpoint(&"r3_exit", Vector2(CLEAR_X + 120, ground - 60))


func _on_rejected(reason: StringName) -> void:
	if world.current_room != room_id or reason != &"DESTINATION_BLOCKED" or refusal_taught:
		return
	refusal_taught = true
	world.hud.show_message(tr("R3_BLOCKED_HINT"), 2.4)
