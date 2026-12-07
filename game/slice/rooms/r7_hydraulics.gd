extends SliceRoom
## R7 Hydraulics: P4, power -> bridge -> pin -> gate, on three floors.
## F1 holds the power lever and a Memory-only readable wall display. West stairs
## lead to the distributor and permanent pin on F2 west. The pin interlocks
## the gate supply and keeps the Present bridge up through power loss.
## The Memory machine is idle. Its intact stairs reach F2 and F3.

const F1 := 600.0
const F2 := 300.0
const F3 := 0.0
const POWER := 15780.0
const BOARD_AT := Vector2(15857.0, 495.0)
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
const GATE_SPEED := 200.0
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
var memory_gate: StaticBody2D
var memory_gate_art: Sprite2D
## Dormant until Elias arrives on F2 east in this enemy's world.
var arc: HoundVariant
var controls: Dictionary = {}
var memory_controls: Dictionary = {}
var bus_line: PowerLine
var bridge_line: PowerLine
var gate_line: PowerLine
var memory_bus_line: PowerLine
var memory_bridge_line: PowerLine
var memory_gate_line: PowerLine
var memory_bridge: StaticBody2D
var _gate_hint_shown := false
var _gate_waiting_for_camera := false
var _bus_pulsing := false
var _pin_tween: Tween
var _result_origin := Vector2.ZERO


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
	# The bridge slot in both layers: its floor at the collision height
	# (lead 2026-10-28), the Present deck rests in it when lowered, and its
	# back is a dark fill like R4's crack.
	b.recess(Rect2(BRIDGE.x,F1,BRIDGE.y-BRIDGE.x,40),SliceBuilder.BOTH)
	b.floor_run(BRIDGE.x, BRIDGE.y, F1 + 40, 3, 200)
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
	memory_controls.power[1].hide()
	memory_controls.distributor[0].hide()
	_build_lines()
	var power := interactable(&"power", Vector2(POWER, F1 - 60), "", _operate.bind(&"power"), 1, 90)
	power.highlight_art.assign(controls.power)
	var instructions := interactable(&"instructions", BOARD_AT + Vector2(0, 15), "Read the maintenance display", _read_board, 2, 70)
	for layer in [SliceBuilder.PRESENT,SliceBuilder.MEMORY]:
		var board := ChalkInstructionBoard.new()
		board.position=BOARD_AT
		board.damaged=layer==SliceBuilder.PRESENT
		board.add_to_group(layer)
		board.z_index=-1
		world.add_child(board)
		if layer == SliceBuilder.MEMORY:
			instructions.highlight_art.append(board)
	# West stairs: Memory only (broken in the Present).
	_stairs(WEST_STAIRS, F1, F2, true)
	_landing(F2_WEST, F2)
	var distributor := interactable(&"distributor", Vector2(DISTRIBUTOR, F2 - 60), "", _operate.bind(&"distributor"), 1, 60)
	distributor.highlight_art.assign(controls.distributor)
	b.piece("tower_pin_a.png", Vector2(PIN, F2), "bc", SliceBuilder.BOTH, -1)
	var pin := interactable(&"pin", Vector2(PIN, F2 - 50), "", _operate.bind(&"pin"), 1, 60)
	pin.highlight_art.append(controls.pin)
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
	bridge.position = Vector2(BRIDGE.x, F2 if bridge_supported() else F1)
	bridge.set_meta("rect", Rect2(bridge.position, deck_box.size))
	world.add_child(bridge)
	bridge_art = Node2D.new()
	bridge_art.add_to_group(SliceBuilder.PRESENT)
	bridge.add_child(bridge_art)
	_build_deck(bridge_art)
	memory_bridge = world.add_solid(Rect2(BRIDGE.x, F1, BRIDGE.y - BRIDGE.x, 30), 2)
	memory_bridge.add_to_group(SliceBuilder.MEMORY)
	_build_deck(memory_bridge, &"memory")
	_landing(F2_EAST, F2)
	arc = enemy(ARC, Vector2(F2_EAST.x + 220, F2 - 40), &"c4")
	arc.sleep()
	_stairs(EAST_STAIRS, F2, F3, true)
	_landing(F3_SPAN, F3)
	# Exit gate: Present mover; Memory keeps its existing collision.
	gate = AnimatableBody2D.new()
	gate.collision_layer = 0 if gate_supplied() else 1
	gate.collision_mask = 0
	var gate_shape := CollisionShape2D.new()
	var gate_box := RectangleShape2D.new()
	gate_box.size = GATE.size
	gate_shape.shape = gate_box
	gate_shape.position = GATE.size / 2.0
	gate.add_child(gate_shape)
	gate.position = GATE.position - Vector2(0, GATE.size.y if gate_supplied() else 0.0)
	world.add_child(gate)
	gate_art = b.state_piece("prop_blast_door_closed_c.png", Vector2(GATE.get_center().x, F3), "bc", SliceBuilder.PRESENT, 3)
	SlidingDoor.clip(gate_art, GATE.position.y, gate.position.y + GATE.size.y)
	memory_gate = world.add_solid(GATE, 2)
	memory_gate_art=b.state_piece("prop_blast_door_closed_c.png",Vector2(GATE.get_center().x,F3),"bc",SliceBuilder.MEMORY,3)
	for i in 3:
		var lamp_x := x0 + 300 + i * 1100 - (WEST_SHIFT if i == 1 else 0.0)
		b.lamp(Vector2(lamp_x, F1 - 230), SliceBuilder.PRESENT, true, 71 + i)
		b.lamp(Vector2(lamp_x, F1 - 230), SliceBuilder.MEMORY, true)
	b.lamp(Vector2(F3_SPAN.x + 100, F3 - 230), SliceBuilder.PRESENT, true, 75)
	checkpoint_trigger(&"r7_entry", Vector2(x0 + 120, F1 - 60), Rect2(x0 + 40, F1 - 300, 60, 300))
	var landing := checkpoint_trigger(&"r7_f2", Vector2(DISTRIBUTOR, F2 - 60), Rect2(F2_WEST.x, F2 - 120, F2_WEST.y - F2_WEST.x, 120))
	landing.id = &"r7_f2"
	_refresh_facilities()


func _landing(span: Vector2, floor_y: float) -> void:
	var rect := Rect2(span.x, floor_y, span.y - span.x, 40)
	b.block(rect, 1)
	world.add_solid(rect, 2)
	for x in range(int(span.x), int(span.y), 300):
		# The first piece on each F2 landing crosses a hydraulic column.
		var z := -7 if floor_y == F2 and x == span.x else -1
		var platform := b.piece("gantry_platform_a.png", Vector2(x, floor_y - 25), "tl", SliceBuilder.MEMORY, z) as Sprite2D
		var width := span.y - x
		if width < platform.texture.get_width():
			platform.region_enabled = true
			platform.region_rect = Rect2(0, 0, width, platform.texture.get_height())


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
	ramp.points = PackedVector2Array([Vector2(span.x,from_y),Vector2(span.y,to_y),Vector2(span.y,to_y+6),Vector2(span.x,from_y+6)])
	shape.one_way_collision=true
	shape.one_way_collision_margin=2.0
	shape.shape = ramp
	body.add_child(shape)
	body.set_meta("rect", Rect2(span.x, to_y, span.y - span.x, from_y - to_y))
	body.set_meta("one_way_stair",true)
	body.set_meta("stair_span",span)
	body.set_meta("stair_heights",Vector2(from_y,to_y))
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
	for spec in [["power", "prop_lever_%s_b.png", Vector2(POWER, F1 - 30), ["up", "down"]], ["distributor", "prop_lever_%s_a.png", Vector2(DISTRIBUTOR, F2 - 25), ["down", "up"]]]:
		art[spec[0]] = [b.state_piece(spec[1] % spec[3][0], spec[2], "bc", layer, 0), b.state_piece(spec[1] % spec[3][1], spec[2], "bc", layer, 0)]
	b.sign(tr("R7_LABEL_BRIDGE"), Vector2(DISTRIBUTOR - 32, F2 - 150), layer, 11)
	b.sign(tr("R7_LABEL_GATE"), Vector2(DISTRIBUTOR - 32, F2 - 18), layer, 11)
	var pin_holder := Node2D.new()
	pin_holder.add_to_group(layer)
	pin_holder.z_index = 2
	world.add_child(pin_holder)
	var rod := LockingPin.new()
	rod.memory = layer == SliceBuilder.MEMORY
	rod.position = Vector2(PIN - 32, F2 - 8)
	pin_holder.add_child(rod)
	art["pin"] = rod
	art["power_indicator"] = b.indicator(Vector2(POWER,F1-12),layer)
	art["bridge_indicator"] = b.indicator(Vector2(DISTRIBUTOR-17,F2-7),layer)
	art["gate_indicator"] = b.indicator(Vector2(DISTRIBUTOR+17,F2-7),layer)
	art["pin_indicator"] = b.indicator(Vector2(PIN,F2-24),layer)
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
	# Timing callbacks remain; the visual feedback is now the local pilot lamps.
	for line in [bus_line,bridge_line,gate_line,memory_bus_line,memory_bridge_line,memory_gate_line]:
		line.modulate.a = 0.0
		line.set_meta("logic_only",true)
	bus_line.pulse_finished.connect(func() -> void:
		_bus_pulsing = false
		_refresh_facilities())


## The fixed pin supports the bridge independently of electrical power.
func bridge_supported() -> bool:
	return latched or (power_on and to_bridge)


## The gate cannot take the bridge supply until the load pin is inserted.
func gate_supplied() -> bool:
	return power_on and not to_bridge and latched


func _operate(_spot: SliceInteractable, id: StringName) -> void:
	if world.current_layer != 0:
		return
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
				_animate_pin()
	if message.is_empty():
		if not power_on:
			message = tr("R7_POWER_OFF_LOCKED" if latched else "R7_POWER_OFF")
		elif to_bridge:
			message = tr("R7_SUPPLY_BRIDGE")
		else:
			message = tr("R7_SUPPLY_GATE" if latched else "R7_GATE_INTERLOCKED")
	_result_origin = world.player.global_position
	world.hud.show_head(&"r7_result", message)
	_refresh_facilities()
	world.progress_changed.emit()


func _refresh_facilities() -> void:
	controls.power_indicator.set_state(&"pending" if _bus_pulsing else (&"on" if power_on else &"off"))
	controls.bridge_indicator.set_state(&"locked" if latched else (&"on" if power_on and to_bridge else &"off"))
	controls.gate_indicator.set_state(&"on" if gate_supplied() else &"off")
	controls.pin_indicator.set_state(&"locked" if latched else &"off")
	controls.power[0].visible = not power_on
	controls.power[1].visible = power_on
	controls.distributor[0].visible = not to_bridge
	controls.distributor[1].visible = to_bridge
	bus_line.set_lit(power_on and not _bus_pulsing)
	bridge_line.set_lit(power_on and to_bridge)
	gate_line.set_lit(gate_supplied())
	if not is_instance_valid(_pin_tween) or not _pin_tween.is_running():
		controls.pin.position.x = PIN - 32 + (PIN_TRAVEL if latched else 0.0)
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


func _animate_pin() -> void:
	_pin_tween = create_tween()
	_pin_tween.tween_property(controls.pin, "position:x", PIN - 32 + PIN_TRAVEL, PIN_SECONDS)
	_pin_tween.tween_callback(func() -> void:
		if world.current_layer == 0:
			world.fx.sparks(Vector2(BRIDGE.x, F2 - 4), Vector2.RIGHT, 0.35)
			world.shake(0.1))
	_pin_tween.tween_property(bridge_art, "position:y", 5.0, 0.08)
	_pin_tween.tween_property(bridge_art, "position:y", 2.0, 0.12)


func _read_board(_spot: SliceInteractable) -> void:
	if world.current_layer==1:
		world.open_card("LIFT / LOCK / EXIT","__HYDRAULICS_BOARD__")

func _advance_deck(body: AnimatableBody2D, goal: float, layer: int, delta: float) -> void:
	var next_y := move_toward(body.position.y,goal,BRIDGE_SPEED*delta)
	var crush := world.current_layer==layer and next_y>body.position.y and Rect2(Vector2(BRIDGE.x,next_y),Vector2(BRIDGE.y-BRIDGE.x,30)).intersects(world.player.hurt_rect())
	if not crush: body.position.y=next_y
	body.set_meta("rect",Rect2(body.position,Vector2(BRIDGE.y-BRIDGE.x,30)))

func _advance_gate(body: AnimatableBody2D, art: Sprite2D, supplied: bool, layer: int, delta: float) -> void:
	var goal := GATE.position.y-GATE.size.y if supplied else GATE.position.y
	var next_y := move_toward(body.position.y,goal,GATE_SPEED*delta)
	if world.current_layer == layer and next_y > body.position.y and Rect2(Vector2(GATE.position.x, next_y), GATE.size).intersects(world.player.hurt_rect()):
		return
	body.collision_layer = 0 if supplied else 1
	body.position.y = next_y
	SlidingDoor.clip(art, GATE.position.y, next_y + GATE.size.y)

func checkpoint_state() -> Dictionary:
	return {"power_on": power_on, "to_bridge": to_bridge, "latched": latched}


func restore_checkpoint_state(state: Dictionary) -> void:
	power_on = state.power_on
	to_bridge = state.to_bridge
	latched = state.latched
	_gate_hint_shown = gate_supplied()


func _physics_process(delta: float) -> void:
	if world==null: return
	if world.hud.head_id() == &"r7_result" and world.player.global_position.distance_to(_result_origin) > 200.0:
		world.hud.clear_head(&"r7_result")
	_advance_deck(bridge,F2 if bridge_supported() else F1,0,delta)
	if gate_supplied() and world.current_layer==0 and not _gate_hint_shown:
		_gate_hint_shown=true
		_gate_waiting_for_camera = true
		hint_camera(GATE.get_center(), 0.8, func() -> void: _gate_waiting_for_camera = false, _gate_still_opening)
	_advance_gate(gate, gate_art, gate_supplied() and not _gate_waiting_for_camera, 0, delta)
	var feet := world.player.global_position.y+world.player.body_size.y/2
	if is_instance_valid(arc) and arc.action_state()==&"dormant" and world.current_layer==0 and world.player.global_position.x>=F2_EAST.x and world.player.global_position.x<=F2_EAST.y and absf(feet-F2)<40:
		arc.wake()
		world.enter_encounter(&"c4")
	_refresh_facilities()

func _gate_still_opening() -> bool:
	return gate_supplied() and gate.position.y > GATE.position.y - GATE.size.y

func reset_room() -> void:
	super()
	power_on = false
	to_bridge = false
	latched = false
	_gate_hint_shown = false
	_bus_pulsing = false
	bus_line.cancel_pulse()
	if is_instance_valid(_pin_tween):
		_pin_tween.kill()
	_reset_mover(bridge, Vector2(BRIDGE.x, F1))
	bridge.set_meta("rect", Rect2(bridge.position, Vector2(BRIDGE.y - BRIDGE.x, 30)))
	_reset_mover(gate, GATE.position)
	gate.collision_layer = 1
	SlidingDoor.clip(gate_art, GATE.position.y, F3)
	arc.sleep()
	_refresh_facilities()


## A reset teleports the mover even while the physics callbacks are frozen.
func _reset_mover(body: AnimatableBody2D, at: Vector2) -> void:
	body.sync_to_physics = false
	body.position = at
	body.reset_physics_interpolation()
	body.sync_to_physics = true
