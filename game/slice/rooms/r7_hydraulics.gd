extends SliceRoom
## R7 Hydraulics: P4, power -> bridge -> pin -> gate, on three floors.
## F1 holds the power lever and replay terminal. Memory-only west stairs
## lead to the distributor and permanent pin on F2 west. The pin interlocks
## the gate supply and keeps the bridge up through power loss or death.
## Arc wakes only after the gate is supplied and Elias reaches F2 east;
## Memory-only east stairs then lead to the F3 exit. An engineer replays
## the same sequence on a separate, non-colliding Memory bridge (~20 s).

const F1 := 600.0
const F2 := 300.0
const F3 := 0.0
const POWER := 15780.0
const TERMINAL := 15600.0
const WEST_SHIFT := 60.0
## Stair runs match the kit stairs (1 EH up per 174 px): 300 px up over 435.
const WEST_STAIRS := Vector2(15960.0 - WEST_SHIFT, 16395.0 - WEST_SHIFT)
const F2_WEST := Vector2(16395.0 - WEST_SHIFT, 16620.0 - WEST_SHIFT)
const DISTRIBUTOR := 16470.0 - WEST_SHIFT
const BRIDGE := Vector2(16620.0 - WEST_SHIFT, 17130.0)
const F2_EAST := Vector2(17130.0, 17460.0)
const EAST_STAIRS := Vector2(17460.0, 17895.0)
const F3_SPAN := Vector2(17895.0, 18176.0)
const PIN := 16585.0 - WEST_SHIFT
const GATE := Rect2(18136.0, F3 - 200.0, 30.0, 200.0)
const BRIDGE_SPEED := 300.0
const ARC := preload("res://enemies/variants/arc.tscn")
const GATE_SPEED := 400.0
const BUS_SECONDS := 0.8
const PIN_SECONDS := 0.2
const PIN_TRAVEL := 52.0

var power_on := false
var to_bridge := false
var latched := false
var bridge: AnimatableBody2D
var gate: AnimatableBody2D
var bridge_art: Node2D
var gate_art: Sprite2D
var engineer: BehaviorModel
## Dormant until the puzzle is complete and Elias arrives on F2 east.
var arc: HoundVariant
var controls: Dictionary = {}
var memory_controls: Dictionary = {}
var bus_line: PowerLine
var bridge_line: PowerLine
var gate_line: PowerLine
var memory_bus_line: PowerLine
var memory_bridge_line: PowerLine
var memory_gate_line: PowerLine
var memory_bridge: Node2D
var _memory_step := 0
var _first_memory_seen := false
var _gate_hint_shown := false
var _bus_pulsing := false
var _memory_bus_pulsing := false
var _pin_tween: Tween
var _memory_pin_tween: Tween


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
		b.piece("tower_floor_a.png", Vector2((BRIDGE.x + BRIDGE.y) / 2.0, F1 - i * 181.0), "bc", SliceBuilder.PRESENT, -7, false, Color(1.0, 0.8, 0.68))
		b.piece("tower_floor_a.png", Vector2((BRIDGE.x + BRIDGE.y) / 2.0, F1 - i * 181.0), "bc", SliceBuilder.MEMORY, -7)
	b.piece("tower_winch_a.png", Vector2((BRIDGE.x + BRIDGE.y) / 2.0, F1 - 3 * 181.0), "bc", SliceBuilder.BOTH, -7)
	# Paired hydraulic columns flank the engineered slot. Their native kit
	# frames show guides and fixing bolts; no collision or facility state changes.
	for column_x in [BRIDGE.x - 66.0, BRIDGE.y + 66.0]:
		for i in 3:
			b.piece("tower_floor_a.png", Vector2(column_x, F1 - i * 181.0), "bc", SliceBuilder.PRESENT, -6, false, Color(1.0, 0.8, 0.68))
			b.piece("tower_floor_a.png", Vector2(column_x, F1 - i * 181.0), "bc", SliceBuilder.MEMORY, -6)
		for i in 2:
			b.piece("prop_pipe_vertical_b.png", Vector2(column_x - 28, F1 - i * 160.0), "bl", SliceBuilder.BOTH, -5)
	# All three facilities share their state with art, lines and prompts.
	controls = _build_controls(SliceBuilder.PRESENT)
	memory_controls = _build_controls(SliceBuilder.MEMORY)
	_build_lines()
	interactable(&"power", Vector2(POWER, F1 - 60), "", _operate.bind(&"power"), 1, 90)
	b.piece("prop_terminal_wall_b.png", Vector2(TERMINAL, F1 - 40), "bc", SliceBuilder.BOTH, -1)
	interactable(&"replay", Vector2(TERMINAL, F1 - 70), tr("R7_REPLAY"), _replay, 2, 90)
	# West stairs: Memory only (broken in the Present).
	_stairs(WEST_STAIRS, F1, F2, true)
	b.block(Rect2(F2_WEST.x, F2, F2_WEST.y - F2_WEST.x, 40), 3)
	interactable(&"distributor", Vector2(DISTRIBUTOR, F2 - 60), "", _operate.bind(&"distributor"), 1, 60)
	b.piece("tower_pin_a.png", Vector2(PIN, F2), "bc", SliceBuilder.BOTH, -1)
	interactable(&"pin", Vector2(PIN, F2 - 50), "", _operate.bind(&"pin"), 1, 60)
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
	_build_deck(bridge_art)
	memory_bridge = Node2D.new()
	memory_bridge.position = Vector2(BRIDGE.x, F1)
	memory_bridge.add_to_group(SliceBuilder.MEMORY)
	world.add_child(memory_bridge)
	_build_deck(memory_bridge, &"memory")
	b.memory_barrier(Rect2((BRIDGE.x + BRIDGE.y) / 2.0 - 30, top, 60, F1 - top), tr("R7_MEMORY_BARRIER"))
	b.memory_barrier(Rect2((BRIDGE.x + BRIDGE.y) / 2.0 - 30, -8, 60, 304), "")
	b.block(Rect2(F2_EAST.x, F2, F2_EAST.y - F2_EAST.x, 40), 3)
	arc = enemy(ARC, Vector2(F2_EAST.x + 220, F2 - 40), &"c4")
	arc.sleep()
	_stairs(EAST_STAIRS, F2, F3, true)
	b.block(Rect2(F3_SPAN.x, F3, F3_SPAN.y - F3_SPAN.x, 40), 3)
	# Exit gate: Present mover; Memory keeps its existing collision.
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
	gate_art = b.state_piece("prop_blast_door_closed_c.png", Vector2(GATE.get_center().x, F3), "bc", SliceBuilder.PRESENT, 3)
	b.memory_barrier(GATE, "")
	# A compact demonstration stays on F1 and F2 west: no return journey
	# across the bridge or climb to the old F3 pin.
	engineer = BehaviorModel.new()
	engineer.label = tr("R7_ENGINEER")
	engineer.walk_speed = 200.0
	engineer.routine = [
		{"x": POWER, "y": F1, "wait": 2.0, "pose": "lever", "action": &"power"},
		{"x": WEST_STAIRS.x, "y": F1, "wait": 0.1},
		{"x": WEST_STAIRS.y, "y": F2, "wait": 0.1},
		{"x": DISTRIBUTOR, "y": F2, "wait": 2.5, "pose": "reach", "action": &"bridge"},
		{"x": PIN - 30, "y": F2, "wait": 2.0, "pose": "reach", "action": &"pin"},
		{"x": DISTRIBUTOR, "y": F2, "wait": 3.0, "pose": "reach", "action": &"gate"},
		{"x": WEST_STAIRS.y, "y": F2, "wait": 0.1},
		{"x": WEST_STAIRS.x, "y": F1, "wait": 2.0, "action": &"reset"},
	]
	engineer.acted.connect(_memory_action)
	world.add_child(engineer)
	world.layer_changed.connect(_on_layer_changed)
	for i in 3:
		var lamp_x := x0 + 300 + i * 1100 - (WEST_SHIFT if i == 1 else 0.0)
		b.lamp(Vector2(lamp_x, F1 - 230), SliceBuilder.PRESENT, true, 71 + i)
		b.lamp(Vector2(lamp_x, F1 - 230), SliceBuilder.MEMORY, true)
	b.lamp(Vector2(F3_SPAN.x + 100, F3 - 230), SliceBuilder.PRESENT, true, 75)
	trigger(Rect2(x0 + 40, F1 - 300, 60, 300), func(_t: SliceTrigger) -> void:
		world.set_checkpoint(&"r7_entry", Vector2(x0 + 120, F1 - 60)), 3, true)
	var landing := trigger(Rect2(F2_WEST.x, F2 - 120, F2_WEST.y - F2_WEST.x, 120), func(_t: SliceTrigger) -> void:
		world.set_checkpoint(&"r7_f2", Vector2(DISTRIBUTOR, F2 - 60)), 3, true)
	landing.id = &"r7_f2"
	_refresh_facilities()


func _build_deck(holder: Node2D, layer := &"present") -> void:
	for i in ceili((BRIDGE.y - BRIDGE.x) / 200.0):
		var deck := Sprite2D.new()
		deck.texture = b.tex("bridge_deck_a.png", layer)
		deck.centered = false
		deck.position = Vector2(i * 200.0 - 24.0, -6)
		# Keep the same end overhang while covering the widened bridge collider.
		var width := minf(deck.texture.get_width(), BRIDGE.y - BRIDGE.x + 24.0 - deck.position.x)
		if width < deck.texture.get_width():
			deck.region_enabled = true
			deck.region_rect = Rect2(0, 0, width, deck.texture.get_height())
		holder.add_child(deck)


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
	# Present: steep fallen slabs end in exposed steel rather than the kit's
	# shallow, walkable ramp silhouette. The missing flight stays plainly open.
	b.piece("prop_panel_fallen_a.png", Vector2(span.x + 60, from_y), "bl", SliceBuilder.PRESENT, -1)
	b.piece("girder_broken_b.png", Vector2(span.y - 92, to_y + 112), "bl", SliceBuilder.PRESENT, -1)
	b.piece("prop_rubble_b.png", Vector2(span.x + 200, from_y), "bl", SliceBuilder.PRESENT, 0)


func _build_controls(layer: StringName) -> Dictionary:
	var art := {}
	for spec in [["power", "prop_lever_%s_b.png", Vector2(POWER, F1 - 30), ["up", "down"]], ["lamp", "prop_junction_%s_b.png", Vector2(POWER + 80, F1 - 35), ["off", "on"]], ["distributor", "prop_lever_%s_a.png", Vector2(DISTRIBUTOR, F2 - 25), ["down", "up"]]]:
		art[spec[0]] = [b.state_piece(spec[1] % spec[3][0], spec[2], "bc", layer, 0), b.state_piece(spec[1] % spec[3][1], spec[2], "bc", layer, 0)]
	# This indicator stays steady while the equipment has power.
	if art.lamp[1] is FlickerSprite:
		art.lamp[1].rhythm = []
	b.sign(tr("R7_LABEL_BRIDGE"), Vector2(DISTRIBUTOR - 32, F2 - 150), layer, 11)
	b.sign(tr("R7_LABEL_GATE"), Vector2(DISTRIBUTOR - 32, F2 - 18), layer, 11)
	var pin_holder := Node2D.new()
	pin_holder.add_to_group(layer)
	pin_holder.z_index = 2
	world.add_child(pin_holder)
	var rod := ColorRect.new()
	rod.position = Vector2(PIN - 32, F2 - 8)
	rod.size = Vector2(52, 8)
	rod.color = Color("8a959b")
	rod.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pin_holder.add_child(rod)
	var edge := ColorRect.new()
	edge.size = Vector2(rod.size.x, 1)
	edge.color = Color("c7d0d5")
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rod.add_child(edge)
	art["pin"] = rod
	return art


func _build_lines() -> void:
	# Horizontal cable runs stay above head height; risers hug the shaft
	# walls and the tower, away from either stair flight's standing space.
	var bus := PackedVector2Array([Vector2(POWER, F1 - 120), Vector2(POWER, F1 - 180), Vector2(POWER + 70, F1 - 180), Vector2(POWER + 70, F2 - 190), Vector2(DISTRIBUTOR, F2 - 190), Vector2(DISTRIBUTOR, F2 - 120)])
	var to_winch := PackedVector2Array([Vector2(DISTRIBUTOR, F2 - 120), Vector2(DISTRIBUTOR, F2 - 190), Vector2((BRIDGE.x + BRIDGE.y) / 2.0, F2 - 190), Vector2((BRIDGE.x + BRIDGE.y) / 2.0, F1 - 3 * 181.0)])
	var to_gate := PackedVector2Array([Vector2(DISTRIBUTOR, F2 - 120), Vector2(DISTRIBUTOR + 35, F2 - 120), Vector2(DISTRIBUTOR + 35, F3 - 230), Vector2(GATE.position.x - 24, F3 - 230), GATE.position + Vector2(-24, 0)])
	bus_line = b.power_line(bus, SliceBuilder.PRESENT, -2)
	bridge_line = b.power_line(to_winch, SliceBuilder.PRESENT, -2)
	gate_line = b.power_line(to_gate, SliceBuilder.PRESENT, -2)
	memory_bus_line = b.power_line(bus, SliceBuilder.MEMORY, -2)
	memory_bridge_line = b.power_line(to_winch, SliceBuilder.MEMORY, -2)
	memory_gate_line = b.power_line(to_gate, SliceBuilder.MEMORY, -2)
	bus_line.pulse_finished.connect(func() -> void:
		_bus_pulsing = false
		_refresh_facilities())
	memory_bus_line.pulse_finished.connect(func() -> void:
		_memory_bus_pulsing = false
		_refresh_memory())


## The fixed pin supports the bridge independently of electrical power.
func bridge_supported() -> bool:
	return latched or (power_on and to_bridge)


## The gate cannot take the bridge supply until the load pin is inserted.
func gate_supplied() -> bool:
	return power_on and not to_bridge and latched


func _operate(_spot: SliceInteractable, id: StringName) -> void:
	var message := ""
	match id:
		&"power":
			power_on = not power_on
			_bus_pulsing = power_on
			if power_on:
				bus_line.run_pulse(BUS_SECONDS)
			else:
				bus_line.cancel_pulse()
		&"distributor":
			if to_bridge and not latched:
				message = tr("R7_FIX_BRIDGE_FIRST")
				world.fx.sparks(Vector2(DISTRIBUTOR, F2 - 60), Vector2.UP, 0.3)
			else:
				to_bridge = not to_bridge
		&"pin":
			if latched:
				message = tr("R7_PIN_LOCKED")
			elif not power_on or not is_equal_approx(bridge.position.y, F2):
				message = tr("R7_BRIDGE_NOT_RAISED")
			else:
				latched = true
				message = tr("R7_PIN_INSERTED")
				_animate_pin(false)
	if message.is_empty():
		if not power_on:
			message = tr("R7_POWER_OFF_LOCKED" if latched else "R7_POWER_OFF")
		elif to_bridge:
			message = tr("R7_SUPPLY_BRIDGE")
		else:
			message = tr("R7_SUPPLY_GATE" if latched else "R7_GATE_INTERLOCKED")
	world.hud.show_message(message, 2.0)
	_refresh_facilities()


func _refresh_facilities() -> void:
	_refresh_control_art(controls, power_on, to_bridge, latched, _pin_tween)
	bus_line.set_lit(power_on and not _bus_pulsing)
	bridge_line.set_lit(power_on and to_bridge)
	gate_line.set_lit(gate_supplied())
	if not is_instance_valid(_pin_tween) or not _pin_tween.is_running():
		bridge_art.position.y = 2.0 if latched else 0.0
	for spot in world.interactables:
		if spot.get_parent() != self:
			continue
		match spot.id:
			&"power": spot.prompt = tr("R7_POWER_STOP" if power_on else "R7_POWER_START")
			&"distributor":
				if to_bridge:
					spot.prompt = tr("R7_DISTRIBUTOR_TO_GATE" if latched else "R7_DISTRIBUTOR_NEEDS_PIN")
				else:
					spot.prompt = tr("R7_DISTRIBUTOR_TO_BRIDGE")
			&"pin":
				spot.prompt = tr("R7_PIN_LOCKED" if latched else ("R7_PIN_INSERT" if power_on and is_equal_approx(bridge.position.y, F2) else "R7_PIN_WAIT"))


func _refresh_control_art(art: Dictionary, supplied: bool, bridge_selected: bool, pinned: bool, animation: Tween) -> void:
	for id: String in ["power", "lamp", "distributor"]:
		var on := bridge_selected if id == "distributor" else supplied
		art[id][0].visible = not on
		art[id][1].visible = on
	if not is_instance_valid(animation) or not animation.is_running():
		art.pin.position.x = PIN - 32 + (PIN_TRAVEL if pinned else 0.0)


func _animate_pin(memory: bool) -> void:
	var art := memory_controls if memory else controls
	var animation := create_tween()
	animation.tween_property(art.pin, "position:x", PIN - 32 + PIN_TRAVEL, PIN_SECONDS)
	if memory:
		_memory_pin_tween = animation
	else:
		_pin_tween = animation
		animation.tween_callback(func() -> void:
			if world.current_layer == 0:
				world.fx.sparks(Vector2(BRIDGE.x, F2 - 4), Vector2.RIGHT, 0.35)
				world.shake(0.1))
		animation.tween_property(bridge_art, "position:y", 5.0, 0.08)
		animation.tween_property(bridge_art, "position:y", 2.0, 0.12)


## Restart from the power lever whenever Elias enters this room.
func entered() -> void:
	_replay(null)


func _replay(_spot: SliceInteractable) -> void:
	_memory_action(&"reset")
	engineer.restart()


func _on_layer_changed(layer: int) -> void:
	if world.current_room == room_id and layer == 1 and not _first_memory_seen:
		_first_memory_seen = true
		_replay(null)


func _memory_action(action: StringName) -> void:
	match action:
		&"power":
			_memory_step = 1
			_memory_bus_pulsing = true
			memory_bus_line.run_pulse(BUS_SECONDS)
		&"bridge": _memory_step = 2
		&"pin":
			_memory_step = 3
			_animate_pin(true)
		&"gate": _memory_step = 4
		&"reset":
			_memory_step = 0
			_memory_bus_pulsing = false
			memory_bus_line.cancel_pulse()
			if is_instance_valid(_memory_pin_tween):
				_memory_pin_tween.kill()
			memory_bridge.position.y = F1
	_refresh_memory()


func _refresh_memory() -> void:
	_refresh_control_art(memory_controls, _memory_step > 0, _memory_step in [2, 3], _memory_step >= 3, _memory_pin_tween)
	memory_bus_line.set_lit(_memory_step > 0 and not _memory_bus_pulsing)
	memory_bridge_line.set_lit(_memory_step in [2, 3])
	memory_gate_line.set_lit(_memory_step == 4)


func _physics_process(delta: float) -> void:
	if world == null:
		return
	var bridge_goal := F2 if bridge_supported() else F1
	var next_bridge_y := move_toward(bridge.position.y, bridge_goal, BRIDGE_SPEED * delta)
	# A descending, unlatched bridge waits for Elias in the Present layer.
	var under_bridge := world.current_layer == 0 and next_bridge_y > bridge.position.y and Rect2(Vector2(BRIDGE.x, next_bridge_y), Vector2(BRIDGE.y - BRIDGE.x, 30)).intersects(world.player.hurt_rect())
	if not under_bridge:
		bridge.position.y = next_bridge_y
	bridge.set_meta("rect", Rect2(bridge.position, Vector2(BRIDGE.y - BRIDGE.x, 30)))
	memory_bridge.position.y = move_toward(memory_bridge.position.y, F2 if _memory_step >= 2 else F1, BRIDGE_SPEED * delta)
	var gate_goal := GATE.position.y - GATE.size.y if gate_supplied() else GATE.position.y
	var next_y := move_toward(gate.position.y, gate_goal, GATE_SPEED * delta)
	# A closing gate waits for Elias to clear it; it never crushes him.
	if not (world.current_layer == 0 and next_y > gate.position.y and Rect2(Vector2(GATE.position.x, next_y), GATE.size).intersects(world.player.hurt_rect())):
		gate.position.y = next_y
	gate_art.position.y = gate.position.y - GATE.position.y + F3 - gate_art.texture.get_height()
	if gate_supplied() and not _gate_hint_shown:
		_gate_hint_shown = true
		hint_camera(GATE.get_center(), 1.4)
	var feet := world.player.global_position.y + world.player.body_size.y / 2.0
	if is_instance_valid(arc) and arc.action_state() == &"dormant" and gate_supplied() and world.current_layer == 0 and world.player.global_position.x >= F2_EAST.x and world.player.global_position.x <= F2_EAST.y and absf(feet - F2) < 40.0:
		arc.wake()
		world.enter_encounter(&"c4")
	_refresh_facilities()


## Recovery preserves all three mechanism states; an uncleared Arc sleeps.
func on_respawn(_checkpoint: StringName) -> void:
	if is_instance_valid(arc) and not world.cleared_encounters.has(&"c4"):
		arc.sleep()
	_refresh_facilities()
