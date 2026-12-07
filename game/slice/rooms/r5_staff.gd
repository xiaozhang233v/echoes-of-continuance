extends SliceRoom
## R5 Staff quarters: P3, the shift procedure (level doc P3).
## Memory: three staff behaviour models loop a 20 s handover; one swipes a
## card, closes breaker A (circle), then C (square), then pulls the main
## lever. They cannot see Elias and cannot be interrupted. Present: the same
## panel half-broken, hand-written labels still legible. Closing the breakers
## in the watched order powers the service passage (R6 lights, door). A wrong
## breaker sparks at its contact, then releases closed contacts one by one.
## The main lever sends a visible pulse before powering R6. Each
## breaker has a shape mark and the staff's hand position shows it.

signal powered
signal unpowered

const PANEL_X := 10600.0
## Breaker id -> [shape label, x offset on the panel].
## Spaced 72 px apart under the panel so E picks one without fiddling.
const BREAKERS := {&"a": ["circle", -108.0], &"b": ["triangle", -36.0], &"c": ["square", 36.0], &"d": ["diamond", 108.0]}
const SEQUENCE: Array[StringName] = [&"a", &"c", &"lever"]
const LEVER_X := 10820.0
const DOOR_X := 12032.0
const LOOP_SECONDS := 20.0

@export var power_pulse_seconds := 1.0
@export var reset_step_seconds := 0.18

var progress: Array[StringName] = []
var is_powered := false
var powering := false
var resetting := false
var breaker_art: Dictionary = {}
var memory_breaker_art: Dictionary = {}
var lever_up: Node2D
var lever_down: Node2D
var memory_lever_up: Node2D
var memory_lever_down: Node2D
var power_line: PowerLine
var breaker_lines: Array[PowerLine] = []
var breaker_indicators: Dictionary = {}
var memory_breaker_indicators: Dictionary = {}
var lever_indicator: FacilityIndicator
var memory_lever_indicator: FacilityIndicator
var door_body: StaticBody2D
var door_closed_art: Node2D
var door_open_art: Node2D
var staff: BehaviorModel
var _memory_seen := false
var _memory_progress: Array[StringName] = []
var _operation_version := 0


func build() -> void:
	var ceiling := ground - SliceLayout.ROOM_HEIGHT
	b.wall(x0, x1, ground, ["wall_bay_door_b.png", "wall_bay_plain_a.png", "wall_bay_window_b.png", "wall_bay_plain_b.png", "wall_bay_plain_a.png", "wall_bay_window_a.png", "wall_bay_door_a.png", "wall_bay_plain_b.png", "wall_bay_plain_a.png"], ceiling, true, true, [x0 + 260])
	b.shaft(x0 + 340, ground - 380, 440)
	b.floor_run(x0, x1, ground)
	# Landmark: the power panel, Present (half broken) and Memory (intact).
	b.piece("prop_power_panel_a.png", Vector2(PANEL_X, ground - 70), "bc", SliceBuilder.BOTH, -1)
	for id: StringName in BREAKERS:
		var at := Vector2(PANEL_X + BREAKERS[id][1], ground - 50)
		breaker_art[id] = [b.state_piece("prop_breaker_off_a.png", at, "c", SliceBuilder.PRESENT, 0), b.state_piece("prop_breaker_on_a.png", at, "c", SliceBuilder.PRESENT, 0)]
		memory_breaker_art[id] = [b.state_piece("prop_breaker_off_a.png", at, "c", SliceBuilder.MEMORY, 0), b.state_piece("prop_breaker_on_a.png", at, "c", SliceBuilder.MEMORY, 0)]
		breaker_indicators[id] = b.indicator(Vector2(at.x,ground - 15),SliceBuilder.PRESENT)
		memory_breaker_indicators[id] = b.indicator(Vector2(at.x,ground - 15),SliceBuilder.MEMORY)
		var breaker := interactable(StringName("breaker_" + str(id)), at, "", _operate.bind(id), 1, 60)
		breaker.highlight_art.assign(breaker_art[id])
		b.sign(tr("R5_BREAKER_LABEL") % [str(id).to_upper(), tr("R5_SHAPE_" + str(id).to_upper())], at + Vector2(-26, 46), SliceBuilder.PRESENT, 10)
	lever_up = b.state_piece("prop_lever_up_a.png", Vector2(LEVER_X, ground - 60), "bc", SliceBuilder.PRESENT, 0)
	lever_down = b.state_piece("prop_lever_down_a.png", Vector2(LEVER_X, ground - 60), "bc", SliceBuilder.PRESENT, 0)
	memory_lever_up = b.state_piece("prop_lever_up_a.png", Vector2(LEVER_X, ground - 60), "bc", SliceBuilder.MEMORY, 0)
	memory_lever_down = b.state_piece("prop_lever_down_a.png", Vector2(LEVER_X, ground - 60), "bc", SliceBuilder.MEMORY, 0)
	lever_indicator = b.indicator(Vector2(LEVER_X,ground - 43),SliceBuilder.PRESENT)
	memory_lever_indicator = b.indicator(Vector2(LEVER_X,ground - 43),SliceBuilder.MEMORY)
	var main_lever := interactable(&"main_lever", Vector2(LEVER_X, ground - 100), "", _operate.bind(&"lever"), 1, 80)
	main_lever.highlight_art = [lever_up, lever_down]
	var a := Vector2(PANEL_X + BREAKERS[&"a"][1], ground - 50)
	var c := Vector2(PANEL_X + BREAKERS[&"c"][1], ground - 50)
	var lever := Vector2(LEVER_X, ground - 100)
	var a_to_c := PackedVector2Array([a, Vector2(a.x, ground - 170), Vector2(c.x, ground - 170), c])
	var c_to_lever := PackedVector2Array([c, Vector2(LEVER_X, c.y), lever])
	var route := a_to_c.duplicate()
	route.append_array(c_to_lever.slice(1))
	route.append_array(PackedVector2Array([Vector2(LEVER_X, ground - 260), Vector2(DOOR_X, ground - 260), Vector2(DOOR_X, ground - 150)]))
	power_line = b.power_line(route, SliceBuilder.PRESENT, -1)
	breaker_lines = [b.power_line(a_to_c, SliceBuilder.PRESENT, -1), b.power_line(c_to_lever, SliceBuilder.PRESENT, -1)]
	# Pilot lamps replace the visible routes in this room. Preserve the
	# completion/cancellation clock so puzzle delays and recovery stay intact.
	for line in [power_line] + breaker_lines:
		line.modulate.a = 0.0
		line.set_meta("logic_only",true)
	power_line.pulse_finished.connect(func() -> void:
		if powering:
			_power_on())
	b.piece("prop_junction_broken_a.png", Vector2(PANEL_X - 240, ground - 40), "bc", SliceBuilder.BOTH, -1)
	var terminal := b.piece("prop_terminal_wall_b.png", Vector2(PANEL_X - 380, ground - 70), "bc", SliceBuilder.BOTH, -1)
	var replay := interactable(&"replay", Vector2(PANEL_X - 380, ground - 100), tr("PUZZLE_REPLAY"), _replay, 2, 80)
	replay.highlight_art.assign(terminal.get_children())
	_memory_action(&"reset")
	# Memory staff: the procedure on a fixed 20 s loop, plus two others.
	staff = BehaviorModel.new()
	staff.label = tr("R5_SHIFT_LEAD")
	staff.walk_speed = 150.0
	staff.routine = [
		{"x": PANEL_X - 380, "y": ground, "wait": 1.5, "pose": "card", "action": &"card"},
		{"x": PANEL_X + BREAKERS[&"a"][1], "y": ground, "wait": 2.0, "pose": "reach", "action": &"a"},
		{"x": PANEL_X + BREAKERS[&"c"][1], "y": ground, "wait": 2.0, "pose": "reach", "action": &"c"},
		{"x": LEVER_X - 20, "y": ground, "wait": 2.5, "pose": "lever", "action": &"lever"},
		{"x": PANEL_X - 700, "y": ground, "wait": 4.0, "pose": "stand", "action": &"reset"},
	]
	staff.acted.connect(_memory_action)
	add_staff(staff)
	for i in 2:
		var other := BehaviorModel.new()
		other.label = tr("R5_NIGHT_SHIFT") if i == 0 else tr("R5_ORDERLY")
		other.tint = Color(0.6, 0.68, 0.76).darkened(i * 0.08)
		other.routine = [{"x": x0 + 400 + i * 300, "y": ground, "wait": 3.0, "pose": "stand"}, {"x": x0 + 1200 + i * 200, "y": ground, "wait": 2.0, "pose": "card"}]
		add_staff(other)
	for x in [PANEL_X - 260, x1 - 500]:
		b.lamp(Vector2(x, ceiling + 70), SliceBuilder.PRESENT, true)
		b.lamp(Vector2(x, ceiling + 70), SliceBuilder.MEMORY, true)
	# One freestanding row on the rear edge of the floor, clearly behind
	# the walking lane; preserve identical feet/depth in both eras.
	var lockers := b.piece("prop_lockers_b.png", Vector2(x0 + 300, ground-22), "bl", SliceBuilder.BOTH, -4)
	lockers.position.y=0
	lockers.modulate=Color(0.60,0.65,0.67)
	var single := b.piece("prop_locker_open_a.png", Vector2(x0 + 380, ground-22), "bl", SliceBuilder.BOTH, -4)
	single.modulate=Color(0.60,0.65,0.67)
	b.piece("prop_chair_b.png", Vector2(x0 + 900, ground), "bl", SliceBuilder.BOTH, -2)
	b.piece("prop_weeds_b.png", Vector2(x1 - 600, ground), "bl", SliceBuilder.PRESENT, -1)
	# The service door stays shut in both layers until the power is back.
	partition(DOOR_X, ground, ceiling)
	door_body = world.add_solid(Rect2(DOOR_X - 20, ground - SliceLayout.DOOR_HEIGHT, 40, SliceLayout.DOOR_HEIGHT), 3)
	door_closed_art = b.piece("prop_blast_door_closed_a.png", Vector2(DOOR_X, ground), "bc", SliceBuilder.BOTH, 3)
	door_open_art = b.piece("prop_blast_door_open_a.png", Vector2(DOOR_X, ground), "bc", SliceBuilder.BOTH, 3)
	_set_door_open(false)
	_refresh_panel()
	world.layer_changed.connect(_on_layer_changed)
	trigger(Rect2(x0 + 60, ground - 300, 60, 300), func(_t: SliceTrigger) -> void: world.set_checkpoint(&"r5_entry", Vector2(x0 + 140, ground - 60)), 3, true)


func entered() -> void:
	world.active_encounter = &""
	_replay(null)


func _replay(_spot: SliceInteractable) -> void:
	_memory_action(&"reset")
	staff.restart()


func _on_layer_changed(layer: int) -> void:
	if layer == 1 and world.current_room == room_id and not _memory_seen:
		_memory_seen = true
		_replay(null)


## Memory panel mirrors what the shift lead does in the loop.
func _memory_action(action: StringName) -> void:
	if action == &"reset":
		_memory_progress.clear()
	elif SEQUENCE.has(action) and not _memory_progress.has(action):
		_memory_progress.append(action)
	for id in memory_breaker_art:
		memory_breaker_art[id][0].visible = not _memory_progress.has(id)
		memory_breaker_art[id][1].visible = _memory_progress.has(id)
		memory_breaker_indicators[id].set_state(&"on" if _memory_progress.has(id) else &"off")
	memory_lever_up.visible = not _memory_progress.has(&"lever")
	memory_lever_down.visible = _memory_progress.has(&"lever")
	memory_lever_indicator.set_state(&"on" if _memory_progress.has(&"lever") else &"off")


func _operate(_spot: SliceInteractable, id: StringName) -> void:
	if is_powered or powering or resetting:
		return
	var expected: StringName = SEQUENCE[progress.size()]
	if id != expected:
		# The pressed contact trips; closed contacts visibly release in reverse.
		var at := Vector2(LEVER_X, ground - 100) if id == &"lever" else Vector2(PANEL_X + BREAKERS[id][1], ground - 50)
		world.fx.sparks(at, Vector2.UP, 0.6)
		world.shake(0.1)
		_reset_panel()
		return
	progress.append(id)
	if id == &"lever":
		powering = true
		_refresh_panel()
		power_line.run_pulse(power_pulse_seconds)
	else:
		_refresh_panel()
		world.fx.sparks(Vector2(PANEL_X + BREAKERS[id][1], ground - 50), Vector2.UP, 0.25)


func _reset_panel() -> void:
	resetting = true
	_operation_version += 1
	var version := _operation_version
	_refresh_panel()
	while not progress.is_empty():
		await get_tree().create_timer(reset_step_seconds, false).timeout
		if version != _operation_version:
			return
		progress.pop_back()
		_refresh_panel()
	resetting = false
	_refresh_panel()


func _refresh_panel() -> void:
	for id: StringName in breaker_art:
		var closed := progress.has(id) or (is_powered and SEQUENCE.has(id))
		breaker_art[id][0].visible = not closed
		breaker_art[id][1].visible = closed
		breaker_indicators[id].set_state(&"on" if closed else (&"fault" if resetting else &"off"))
	lever_up.visible = not (is_powered or powering)
	lever_down.visible = is_powered or powering
	lever_indicator.set_state(&"on" if is_powered else (&"pending" if powering else (&"fault" if resetting else &"off")))
	power_line.set_lit(is_powered)
	breaker_lines[0].set_lit(progress.has(&"a") or is_powered)
	breaker_lines[1].set_lit(progress.has(&"c") or is_powered)
	for spot in world.interactables:
		if spot.get_parent() != self:
			continue
		if spot.id == &"main_lever":
			spot.prompt = tr("R5_LEVER_POWERED") if is_powered else tr("R5_LEVER_PULL")
			if powering:
				spot.prompt = tr("R5_LEVER_POWERING")
			elif resetting:
				spot.prompt = tr("R5_LEVER_RESETTING")
		elif str(spot.id).begins_with("breaker_"):
			var id := StringName(str(spot.id).trim_prefix("breaker_"))
			var closed := progress.has(id) or (is_powered and SEQUENCE.has(id))
			spot.prompt = tr("R5_BREAKER_PROMPT") % [str(id).to_upper(), tr("R5_SHAPE_" + str(id).to_upper()), tr("R5_CLOSED") if closed else tr("R5_OPEN")]


func _set_door_open(open: bool) -> void:
	door_body.collision_layer = 0 if open else 3
	door_closed_art.visible = not open
	door_open_art.visible = open


func _power_on() -> void:
	_operation_version += 1
	powering = false
	resetting = false
	is_powered = true
	_refresh_panel()
	world.set_checkpoint(&"r5_power", Vector2(LEVER_X + 120, ground - 60))
	hint_camera(Vector2(DOOR_X, ground - SliceLayout.DOOR_HEIGHT / 2.0), 0.8, _set_door_open.bind(true))
	powered.emit()


func reset_room() -> void:
	super()
	_operation_version += 1
	powering = false
	resetting = false
	is_powered = false
	_set_door_open(false)
	progress.clear()
	power_line.cancel_pulse()
	_memory_seen = false
	_memory_action(&"reset")
	_refresh_panel()
	unpowered.emit()
