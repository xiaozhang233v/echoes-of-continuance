extends SliceRoom
## R5 Staff quarters: P3, the shift procedure (level doc P3).
## Memory: three staff behaviour models loop a 20 s handover; one swipes a
## card, closes breaker A (circle), then C (square), then pulls the main
## lever. They cannot see Elias and cannot be interrupted. Present: the same
## panel half-broken, hand-written labels still legible. Closing the breakers
## in the watched order powers the service passage (R6 lights, door). A wrong
## breaker sparks and resets the panel, no damage. Not colour-coded: each
## breaker has a shape mark and the staff's hand position shows it.

signal powered

const PANEL_X := 10600.0
## Breaker id -> [shape label, x offset on the panel].
## Spaced 72 px apart under the panel so E picks one without fiddling.
const BREAKERS := {&"a": ["circle", -108.0], &"b": ["triangle", -36.0], &"c": ["square", 36.0], &"d": ["diamond", 108.0]}
const SEQUENCE: Array[StringName] = [&"a", &"c", &"lever"]
const LEVER_X := 10820.0
const DOOR_X := 12032.0
const LOOP_SECONDS := 20.0

var progress: Array[StringName] = []
var is_powered := false
var breaker_art: Dictionary = {}
var memory_breaker_art: Dictionary = {}
var lever_up: Node2D
var lever_down: Node2D
var door_body: StaticBody2D
var door_closed_art: Node2D
var door_open_art: Node2D
var staff: BehaviorModel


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
		interactable(StringName("breaker_" + str(id)), at, "Breaker  " + str(id).to_upper() + " · " + BREAKERS[id][0], _operate.bind(id), 1, 60)
		b.sign(str(id).to_upper() + " " + BREAKERS[id][0], at + Vector2(-26, 46), SliceBuilder.PRESENT, 10)
	lever_up = b.state_piece("prop_lever_up_a.png", Vector2(LEVER_X, ground - 60), "bc", SliceBuilder.PRESENT, 0)
	lever_down = b.state_piece("prop_lever_down_a.png", Vector2(LEVER_X, ground - 60), "bc", SliceBuilder.PRESENT, 0)
	b.piece("prop_lever_up_a.png", Vector2(LEVER_X, ground - 60), "bc", SliceBuilder.MEMORY, 0)
	interactable(&"main_lever", Vector2(LEVER_X, ground - 100), "Main lever", _operate.bind(&"lever"), 1, 80)
	b.piece("prop_junction_broken_a.png", Vector2(PANEL_X - 240, ground - 40), "bc", SliceBuilder.BOTH, -1)
	b.piece("prop_terminal_wall_b.png", Vector2(PANEL_X - 380, ground - 70), "bc", SliceBuilder.BOTH, -1)
	_memory_action(&"reset")
	# Memory staff: the procedure on a fixed 20 s loop, plus two others.
	staff = BehaviorModel.new()
	staff.label = "shift lead"
	staff.walk_speed = 150.0
	staff.routine = [
		{"x": PANEL_X - 380, "y": ground, "wait": 1.5, "pose": "card", "action": &"card"},
		{"x": PANEL_X + BREAKERS[&"a"][1], "y": ground, "wait": 2.0, "pose": "reach", "action": &"a"},
		{"x": PANEL_X + BREAKERS[&"c"][1], "y": ground, "wait": 2.0, "pose": "reach", "action": &"c"},
		{"x": LEVER_X - 20, "y": ground, "wait": 2.5, "pose": "lever", "action": &"lever"},
		{"x": PANEL_X - 700, "y": ground, "wait": 4.0, "pose": "stand", "action": &"reset"},
	]
	staff.acted.connect(_memory_action)
	world.add_child(staff)
	for i in 2:
		var other := BehaviorModel.new()
		other.label = "night shift" if i == 0 else "orderly"
		other.tint = Color(0.6, 0.68, 0.76).darkened(i * 0.08)
		other.routine = [{"x": x0 + 400 + i * 300, "y": ground, "wait": 3.0, "pose": "stand"}, {"x": x0 + 1200 + i * 200, "y": ground, "wait": 2.0, "pose": "card"}]
		world.add_child(other)
	for x in [PANEL_X - 260, x1 - 500]:
		b.lamp(Vector2(x, ceiling + 70), SliceBuilder.PRESENT, true)
		b.lamp(Vector2(x, ceiling + 70), SliceBuilder.MEMORY, true)
	b.piece("prop_lockers_b.png", Vector2(x0 + 300, ground), "bl", SliceBuilder.BOTH, -2)
	b.piece("prop_locker_open_a.png", Vector2(x0 + 380, ground), "bl", SliceBuilder.BOTH, -2)
	b.piece("prop_chair_b.png", Vector2(x0 + 900, ground), "bl", SliceBuilder.BOTH, -2)
	b.piece("prop_weeds_b.png", Vector2(x1 - 600, ground), "bl", SliceBuilder.PRESENT, -1)
	# The service door stays shut in both layers until the power is back.
	partition(DOOR_X, ground, ceiling)
	door_body = world.add_solid(Rect2(DOOR_X - 20, ground - SliceLayout.DOOR_HEIGHT, 40, SliceLayout.DOOR_HEIGHT), 3)
	door_closed_art = b.piece("prop_blast_door_closed_a.png", Vector2(DOOR_X, ground), "bc", SliceBuilder.BOTH, 3)
	door_open_art = b.piece("prop_blast_door_open_a.png", Vector2(DOOR_X, ground), "bc", SliceBuilder.BOTH, 3)
	_refresh_panel()
	trigger(Rect2(x0 + 60, ground - 300, 60, 300), func(_t: SliceTrigger) -> void: world.set_checkpoint(&"r5_entry", Vector2(x0 + 140, ground - 60)), 3, true)


func entered() -> void:
	world.active_encounter = &""


## Memory panel mirrors what the shift lead does in the loop.
func _memory_action(action: StringName) -> void:
	if action == &"reset":
		for id in memory_breaker_art:
			memory_breaker_art[id][0].visible = true
			memory_breaker_art[id][1].visible = false
	elif memory_breaker_art.has(action):
		memory_breaker_art[action][0].visible = false
		memory_breaker_art[action][1].visible = true


func _operate(_spot: SliceInteractable, id: StringName) -> void:
	if is_powered:
		return
	var expected: StringName = SEQUENCE[progress.size()]
	if id != expected:
		# Wrong order: sparks, the panel resets. No damage.
		world.fx.sparks(Vector2(PANEL_X, ground - 120), Vector2.UP, 1.2)
		world.shake(0.1)
		world.hud.show_message("Sparks — the panel trips and resets", 2.0)
		progress.clear()
		_refresh_panel()
		return
	progress.append(id)
	if id == &"lever":
		_power_on()
	else:
		_refresh_panel()


func _refresh_panel() -> void:
	for id: StringName in breaker_art:
		var closed := progress.has(id) or (is_powered and SEQUENCE.has(id))
		breaker_art[id][0].visible = not closed
		breaker_art[id][1].visible = closed
	lever_up.visible = not is_powered
	lever_down.visible = is_powered
	door_body.collision_layer = 0 if is_powered else 3
	door_closed_art.visible = not is_powered
	door_open_art.visible = is_powered
	for spot in world.interactables:
		if spot.get_parent() != self:
			continue
		if spot.id == &"main_lever":
			spot.prompt = "Main lever · power restored" if is_powered else "Main lever · pull"
		elif str(spot.id).begins_with("breaker_"):
			var id := StringName(str(spot.id).trim_prefix("breaker_"))
			var closed := progress.has(id) or (is_powered and SEQUENCE.has(id))
			spot.prompt = "Breaker " + str(id).to_upper() + " · " + BREAKERS[id][0] + " · " + ("closed" if closed else "open")


func _power_on() -> void:
	is_powered = true
	_refresh_panel()
	world.hud.show_message("Power restored to the service passage", 2.6)
	world.set_checkpoint(&"r5_power", Vector2(LEVER_X + 120, ground - 60))
	powered.emit()


func on_respawn(_checkpoint: StringName) -> void:
	if not is_powered:
		progress.clear()
	_refresh_panel()
