extends SliceRoom
## R7 Hydraulics: P4, the pressure bridge, three floors up (level doc P4).
## Rules kept from v0.28 (opening/pressure_bridge.gd): useful pressure needs
## the pump running with valve A closed and valve B open; the distributor
## sends it to the bridge or the gate; the bridge rises when supplied or
## latched; the load pin only goes in at the bridge's upper stop and keeps it
## up; the exit gate opens when pressure goes to the gate. Recovery keeps
## valve, distributor and pin positions and stops the pump.
## Layout at 120 px Elias: F1 (pump room) valves and pump; Memory-only west
## stairs to F2 west and the distributor; the bridge spans F2 (Memory has a
## barrier there); Memory-only east stairs to F3 with the pin and the gate.
## Memory engineer demonstrates the order on a ~30 s loop.

const F1 := 600.0
const F2 := 300.0
const F3 := 0.0
const VALVE_A := 15420.0
const VALVE_B := 15600.0
const PUMP := 15780.0
## Stair runs match the kit stairs (1 EH up per 174 px): 300 px up over 435.
const WEST_STAIRS := Vector2(15960.0, 16395.0)
const F2_WEST := Vector2(16395.0, 16620.0)
const DISTRIBUTOR := 16550.0
const BRIDGE := Vector2(16620.0, 17130.0)
const F2_EAST := Vector2(17130.0, 17460.0)
const EAST_STAIRS := Vector2(17460.0, 17895.0)
const F3_SPAN := Vector2(17895.0, 18176.0)
const PIN := 17990.0
const GATE := Rect2(18136.0, F3 - 200.0, 30.0, 200.0)
const BRIDGE_SPEED := 300.0
const ARC := preload("res://enemies/variants/arc.tscn")
const GATE_SPEED := 400.0

var a_open := true
var b_open := false
var pump_on := false
var to_bridge := false
var latched := false
var bridge: AnimatableBody2D
var gate: AnimatableBody2D
var bridge_art: Node2D
var gate_art: Sprite2D
var engineer: BehaviorModel
## An Arc hound guards F2 east (proposed: variants into the slice).
var arc: HoundVariant


func build() -> void:
	var top := F3 - SliceLayout.ROOM_HEIGHT
	frame_rect = Rect2(x0, top - 40, x1 - x0, F1 + 120 - (top - 40))
	# Walls: one tall shaft of bays stacked per floor; the band's lower rows
	# fill each storey up to the next floor, a full band row under the roof.
	for floor_y in [F1, F2, F3]:
		b.wall(x0, x1, floor_y, ["wall_bay_plain_a.png", "wall_bay_plain_b.png", "wall_bay_window_b.png", "wall_bay_plain_a.png", "wall_bay_breach_a.png", "wall_bay_plain_b.png", "wall_bay_plain_a.png", "wall_bay_plain_b.png", "wall_bay_window_a.png", "wall_bay_plain_a.png", "wall_bay_plain_b.png", "wall_bay_plain_a.png"], top if floor_y == F3 else floor_y - 300.0, floor_y == F3, false)
	b.ceiling(x0, x1, top)
	# The shaft's left edge, from R6's doorway pillar up to the roof.
	b.pillar(x0, F1, top)
	# Side walls of the shaft: the R6 door below on the left, R8 above right.
	world.add_solid(Rect2(x0 - 20, top - 60, 40, (F1 - SliceLayout.DOOR_HEIGHT) - (top - 60)), 3)
	world.add_solid(Rect2(x1 - 20, F3 + 40, 40, F1 + 240 - (F3 + 40)), 3)
	world.add_solid(Rect2(GATE.position.x, top - 60, x1 - GATE.position.x, GATE.position.y - (top - 60)), 3)
	b.floor_run(x0, BRIDGE.x, F1)
	b.floor_run(BRIDGE.y, x1, F1)
	world.add_solid(Rect2(BRIDGE.x, F1 + 40, BRIDGE.y - BRIDGE.x, 200), 3)
	# The bridge slot in both layers: its floor at the collision height
	# (lead 2026-10-28), the Present deck rests in it when lowered, and its
	# back is a dark fill like R4's crack.
	b.tile_rect("floor_fill_a.png", Rect2(BRIDGE.x, F1, BRIDGE.y - BRIDGE.x, 40), SliceBuilder.BOTH, -9, Color(0.4, 0.38, 0.36))
	b.tile_x("floor_slab_a.png", BRIDGE.x, BRIDGE.y, F1 + 40, SliceBuilder.BOTH, -2)
	b.tile_rect("floor_fill_a.png", Rect2(BRIDGE.x, F1 + 113, BRIDGE.y - BRIDGE.x, 127), SliceBuilder.BOTH, -2)
	# The pressure bridge tower landmark behind the bridge.
	for i in 3:
		b.piece("tower_floor_a.png", Vector2((BRIDGE.x + BRIDGE.y) / 2.0, F1 - i * 181.0), "bc", SliceBuilder.BOTH, -7)
	b.piece("tower_winch_a.png", Vector2((BRIDGE.x + BRIDGE.y) / 2.0, F1 - 3 * 181.0), "bc", SliceBuilder.BOTH, -7)
	# F1 controls (Present).
	for spec in [[&"valve_a", VALVE_A, "prop_pipe_vertical_a.png"], [&"valve_b", VALVE_B, "prop_pipe_vertical_b.png"], [&"pump", PUMP, "prop_junction_off_b.png"]]:
		b.piece(spec[2], Vector2(spec[1], F1), "bc", SliceBuilder.BOTH, -1)
		interactable(spec[0], Vector2(spec[1], F1 - 60), "", _operate.bind(spec[0]), 1, 90)
	# West stairs: Memory only (broken in the Present).
	_stairs(WEST_STAIRS, F1, F2, true)
	b.block(Rect2(F2_WEST.x, F2, F2_WEST.y - F2_WEST.x, 40), 3)
	b.piece("prop_junction_off_a.png", Vector2(DISTRIBUTOR, F2), "bc", SliceBuilder.BOTH, -1)
	interactable(&"distributor", Vector2(DISTRIBUTOR, F2 - 60), "", _operate.bind(&"distributor"), 1, 90)
	# The bridge (Present mover) and the Memory barrier in the span.
	bridge = AnimatableBody2D.new()
	bridge.collision_layer = 1
	bridge.collision_mask = 0
	bridge.sync_to_physics = true
	var deck_shape := CollisionShape2D.new()
	var deck_box := RectangleShape2D.new()
	deck_box.size = Vector2(BRIDGE.y - BRIDGE.x, 30)
	deck_shape.shape = deck_box
	deck_shape.position = deck_box.size / 2.0
	bridge.add_child(deck_shape)
	bridge.position = Vector2(BRIDGE.x, F1)
	bridge.set_meta("rect", Rect2(BRIDGE.x, F1, BRIDGE.y - BRIDGE.x, 30))
	world.add_child(bridge)
	bridge_art = Node2D.new()
	bridge_art.add_to_group(SliceBuilder.PRESENT)
	bridge.add_child(bridge_art)
	for i in ceili((BRIDGE.y - BRIDGE.x) / 200.0):
		var deck := Sprite2D.new()
		deck.texture = b.tex("bridge_deck_a.png")
		deck.centered = false
		deck.position = Vector2(i * 200.0 - 24.0, -6)
		# Keep the same end overhang while covering the widened bridge collider.
		var width := minf(deck.texture.get_width(), BRIDGE.y - BRIDGE.x + 24.0 - deck.position.x)
		if width < deck.texture.get_width():
			deck.region_enabled = true
			deck.region_rect = Rect2(0, 0, width, deck.texture.get_height())
		bridge_art.add_child(deck)
	b.memory_barrier(Rect2((BRIDGE.x + BRIDGE.y) / 2.0 - 30, top, 60, F1 - top), "BRIDGE SERVICE · CLOSED")
	b.memory_barrier(Rect2((BRIDGE.x + BRIDGE.y) / 2.0 - 30, -8, 60, 304), "")
	b.block(Rect2(F2_EAST.x, F2, F2_EAST.y - F2_EAST.x, 40), 3)
	arc = enemy(ARC, Vector2(F2_EAST.x + 220, F2 - 40), &"c4")
	_stairs(EAST_STAIRS, F2, F3, true)
	b.block(Rect2(F3_SPAN.x, F3, F3_SPAN.y - F3_SPAN.x, 40), 3)
	b.piece("tower_pin_a.png", Vector2(PIN, F3), "bc", SliceBuilder.BOTH, -1)
	interactable(&"pin", Vector2(PIN, F3 - 50), "", _operate.bind(&"pin"), 1, 90)
	# Exit gate: Present mover; Memory keeps it shut.
	gate = AnimatableBody2D.new()
	gate.collision_layer = 1
	gate.collision_mask = 0
	var gate_shape := CollisionShape2D.new()
	var gate_box := RectangleShape2D.new()
	gate_box.size = GATE.size
	gate_shape.shape = gate_box
	gate_shape.position = GATE.size / 2.0
	gate.add_child(gate_shape)
	gate.position = GATE.position
	world.add_child(gate)
	gate_art = b.piece("prop_blast_door_closed_c.png", Vector2(GATE.get_center().x, F3), "bc", SliceBuilder.PRESENT, 3)
	b.memory_barrier(GATE, "")
	# Memory engineer: the full order on a fixed loop.
	engineer = BehaviorModel.new()
	engineer.label = "engineer"
	engineer.walk_speed = 140.0
	engineer.routine = [
		{"x": VALVE_A, "y": F1, "wait": 2.0, "pose": "reach", "action": &"valve_a"},
		{"x": VALVE_B, "y": F1, "wait": 2.0, "pose": "reach", "action": &"valve_b"},
		{"x": PUMP, "y": F1, "wait": 2.0, "pose": "lever", "action": &"pump"},
		{"x": WEST_STAIRS.x, "y": F1, "wait": 0.1},
		{"x": WEST_STAIRS.y, "y": F2, "wait": 0.1},
		{"x": DISTRIBUTOR, "y": F2, "wait": 2.0, "pose": "reach", "action": &"bridge"},
		{"x": PIN - 260, "y": F2, "wait": 0.1},
		{"x": EAST_STAIRS.x, "y": F2, "wait": 0.1},
		{"x": EAST_STAIRS.y, "y": F3, "wait": 0.1},
		{"x": PIN, "y": F3, "wait": 2.0, "pose": "reach", "action": &"pin"},
		{"x": EAST_STAIRS.y, "y": F3, "wait": 0.1},
		{"x": EAST_STAIRS.x, "y": F2, "wait": 0.1},
		{"x": DISTRIBUTOR, "y": F2, "wait": 2.0, "pose": "reach", "action": &"gate"},
		{"x": WEST_STAIRS.y, "y": F2, "wait": 0.1},
		{"x": WEST_STAIRS.x, "y": F1, "wait": 0.1},
	]
	world.add_child(engineer)
	for i in 3:
		b.lamp(Vector2(x0 + 300 + i * 1100, F1 - 230), SliceBuilder.PRESENT, true, 71 + i)
		b.lamp(Vector2(x0 + 300 + i * 1100, F1 - 230), SliceBuilder.MEMORY, true)
	b.lamp(Vector2(F3_SPAN.x + 100, F3 - 230), SliceBuilder.PRESENT, true, 75)
	trigger(Rect2(x0 + 40, F1 - 300, 60, 300), func(_t: SliceTrigger) -> void:
		world.set_checkpoint(&"r7_entry", Vector2(x0 + 120, F1 - 60))
		world.enter_encounter(&"c4"), 3, true)
	_refresh_prompts()


## Memory-only stairs between two floors (a ramp collider and clean steps).
func _stairs(span: Vector2, from_y: float, to_y: float, memory_only: bool) -> void:
	var body := StaticBody2D.new()
	body.collision_layer = 2 if memory_only else 3
	var shape := CollisionShape2D.new()
	var ramp := ConvexPolygonShape2D.new()
	ramp.points = PackedVector2Array([Vector2(span.x, from_y), Vector2(span.y, to_y), Vector2(span.y, from_y)])
	shape.shape = ramp
	body.add_child(shape)
	body.set_meta("rect", Rect2(span.x, to_y, span.y - span.x, from_y - to_y))
	world.add_child(body)
	# Memory: native-pixel flights, with the last half-flight clipped at the
	# existing landing instead of drawing another 87 px over its platform.
	for k in 3:
		var art := b.piece("stairs_concrete_a.png", Vector2(span.x + k * 174.0, from_y - k * 120.0), "bl", SliceBuilder.MEMORY, -3) as Sprite2D
		var width := minf(art.texture.get_width(), span.y - art.position.x)
		if width < art.texture.get_width():
			art.region_enabled = true
			art.region_rect = Rect2(0, 0, width, art.texture.get_height())
	# Present: the flight has collapsed into a slab ramp too steep to climb.
	b.piece("ramp_slab_a.png", Vector2(span.x + 60, from_y), "bl", SliceBuilder.PRESENT, -1)
	b.piece("prop_rubble_b.png", Vector2(span.x + 200, from_y), "bl", SliceBuilder.PRESENT, 0)


func has_pressure() -> bool:
	return pump_on and not a_open and b_open


func bridge_supported() -> bool:
	return latched or (has_pressure() and to_bridge)


func gate_supplied() -> bool:
	return has_pressure() and not to_bridge


func _operate(_spot: SliceInteractable, id: StringName) -> void:
	var message := ""
	match id:
		&"valve_a": a_open = not a_open
		&"valve_b": b_open = not b_open
		&"pump": pump_on = not pump_on
		&"distributor": to_bridge = not to_bridge
		&"pin":
			if latched:
				message = "The pin is locked in"
			elif not is_equal_approx(bridge.position.y, F2):
				message = "The bridge is not at its upper stop"
			else:
				latched = true
				message = "Load pin inserted — the bridge is held"
	if message.is_empty():
		if not pump_on: message = "Pump off"
		elif a_open: message = "Valve A open: the main line leaks"
		elif not b_open: message = "Valve B closed: recirculating"
		else: message = "Pressure to the " + ("bridge" if to_bridge else "gate")
	world.hud.show_message(message, 2.0)
	_refresh_prompts()


func _refresh_prompts() -> void:
	for spot in world.interactables:
		if spot.get_parent() != self:
			continue
		match spot.id:
			&"valve_a": spot.prompt = "Valve A · " + ("open — close it" if a_open else "closed — open it")
			&"valve_b": spot.prompt = "Valve B · " + ("open — close it" if b_open else "closed — open it")
			&"pump": spot.prompt = "Stop the pump" if pump_on else "Start the pump"
			&"distributor": spot.prompt = "Distributor · to " + ("bridge" if to_bridge else "gate") + " — switch"
			&"pin": spot.prompt = "Load pin · locked" if latched else "Insert the load pin"


func _physics_process(delta: float) -> void:
	if world == null:
		return
	var bridge_goal := F2 if bridge_supported() else F1
	bridge.position.y = move_toward(bridge.position.y, bridge_goal, BRIDGE_SPEED * delta)
	bridge.set_meta("rect", Rect2(bridge.position, Vector2(BRIDGE.y - BRIDGE.x, 30)))
	var gate_goal := GATE.position.y - GATE.size.y if gate_supplied() else GATE.position.y
	var next_y := move_toward(gate.position.y, gate_goal, GATE_SPEED * delta)
	# A closing gate waits for Elias to clear it; it never crushes him.
	if not (next_y > gate.position.y and Rect2(Vector2(GATE.position.x, next_y), GATE.size).intersects(world.player.hurt_rect())):
		gate.position.y = next_y
	gate_art.position.y = gate.position.y - GATE.position.y + F3 - gate_art.texture.get_height()


## v0.28 recovery: valves, distributor and pin stay; the pump stops.
func on_respawn(_checkpoint: StringName) -> void:
	pump_on = false
	_refresh_prompts()
