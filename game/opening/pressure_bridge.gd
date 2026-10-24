extends Node2D

const Layout = preload("res://opening/facility_layout.gd")
const UP_Y := 430.0
const DOWN_Y := 680.0
const BRIDGE_RECT := Rect2(4100,680,320,20)
const GATE_RECT := Rect2(4900,0,28,430)
const CONTROLS := {
	&"valve_a":Vector2(3260,580), &"valve_b":Vector2(3440,580),
	&"pump":Vector2(3620,580), &"distributor":Vector2(3990,400),
	&"pin":Vector2(4830,220)
}
var world: Node2D
var bridge: AnimatableBody2D
var door: AnimatableBody2D
var bridge_next_y := DOWN_Y
var door_next_y := 0.0
var draw_from := Vector2(DOWN_Y,0)
var draw_to := Vector2(DOWN_Y,0)
var a_open := true
var b_open := false
var pump_on := false
var to_bridge := false
var latched := false
var font := ThemeDB.fallback_font

func setup(owner_world: Node2D) -> void:
	world = owner_world
	z_index = -5
	for rect in [
		Rect2(3800,610,300,290), Rect2(3960,430,140,16),
		Rect2(4420,430,780,470), Rect2(4760,250,130,16),
		Rect2(4070,-200,370,480), Rect2(3120,-200,2080,210)
	]:
		world.create_floor(rect,3)
	world.create_slab(Layout.WEST_RAMP,2,&"R-02")
	for rect in Layout.EAST_STEPS:
		world.create_floor(rect,2).set_meta("structure_id",&"S-03")
	world.create_floor(Rect2(4100,280,320,620),2)
	var memory_door = world.create_floor(GATE_RECT,2)
	memory_door.set_meta("pressure_mover",true)
	bridge = world.create_floor(BRIDGE_RECT,1,true)
	door = world.create_floor(GATE_RECT,1,true)
	bridge.set_meta("pressure_mover",true)
	door.set_meta("pressure_mover",true)
	for id in CONTROLS:
		world.add_interactable(id,CONTROLS[id],0,&"")
	restore_state({})

func has_pressure() -> bool:
	return pump_on and not a_open and b_open

func bridge_supported() -> bool:
	return latched or (has_pressure() and to_bridge)

func gate_supplied() -> bool:
	return has_pressure() and not to_bridge

func operate(id: StringName) -> StringName:
	if world.current_layer != 0: return &"SWITCH_UNAVAILABLE"
	match id:
		&"valve_a": a_open = not a_open
		&"valve_b": b_open = not b_open
		&"pump": pump_on = not pump_on
		&"distributor": to_bridge = not to_bridge
		&"pin":
			if latched: return &"PB_LOCKED"
			if not is_equal_approx(bridge.position.y,UP_Y): return &"PB_NOT_ALIGNED"
			latched = true
			return &"PB_PIN_INSERTED"
		_: return &""
	if id == &"distributor" and not has_pressure(): return &"PB_SELECT_BRIDGE" if to_bridge else &"PB_SELECT_GATE"
	if not pump_on: return &"PB_PUMP_OFF"
	if a_open: return &"PB_LEAK"
	if not b_open: return &"PB_RECIRCULATING"
	return &"PB_SUPPLY_BRIDGE" if to_bridge else &"PB_SUPPLY_GATE"

func advance(delta: float) -> void:
	draw_from = draw_to
	draw_to = Vector2(bridge.position.y,door.position.y)
	bridge_next_y = move_toward(bridge.position.y,UP_Y if bridge_supported() else DOWN_Y,400 * delta)
	bridge.position.y = bridge_next_y
	var next_y := move_toward(door.position.y,-GATE_RECT.size.y if gate_supplied() else 0.0,600 * delta)
	var next_rect := Rect2(Vector2(GATE_RECT.position.x,next_y),GATE_RECT.size)
	# A closing gate waits for the body to clear; it never embeds or crushes Elias.
	door_next_y = door.position.y
	if not (world.current_layer == 0 and next_y > door.position.y and next_rect.intersects(player_rect())):
		door_next_y = next_y
		door.position.y = door_next_y
	queue_redraw()

func visual_heights() -> Vector2:
	return draw_from.lerp(draw_to,Engine.get_physics_interpolation_fraction())

func player_rect() -> Rect2:
	return Rect2(world.player.position - Vector2(12,24),Vector2(24,48))

func blocks_switch(rect: Rect2, target: int) -> bool:
	if target != 0: return false
	# Synced bodies publish their new transform on the physics step. Reserve both poses for Q.
	for y in [bridge.position.y,bridge_next_y]:
		if rect.intersects(Rect2(Vector2(BRIDGE_RECT.position.x,y),BRIDGE_RECT.size)): return true
	for y in [door.position.y,door_next_y]:
		if rect.intersects(Rect2(Vector2(GATE_RECT.position.x,y),GATE_RECT.size)): return true
	return false

func snapshot() -> Dictionary:
	return {"a_open":a_open,"b_open":b_open,"to_bridge":to_bridge,"latched":latched}

func restore_state(saved: Dictionary) -> void:
	a_open = saved.get("a_open",true)
	b_open = saved.get("b_open",false)
	to_bridge = saved.get("to_bridge",false)
	latched = saved.get("latched",false)
	pump_on = false
	bridge_next_y = UP_Y if latched else DOWN_Y
	door_next_y = 0.0
	draw_to = Vector2(bridge_next_y,door_next_y)
	draw_from = draw_to
	snap_mover(bridge,bridge_next_y)
	snap_mover(door,door_next_y)
	queue_redraw()

func snap_mover(body: AnimatableBody2D, y: float) -> void:
	body.sync_to_physics = false
	body.position.y = y
	# Cancel an already queued transform even when the node is visually at this same position.
	PhysicsServer2D.body_set_state(body.get_rid(),PhysicsServer2D.BODY_STATE_TRANSFORM,body.global_transform)
	body.sync_to_physics = true
	body.reset_physics_interpolation()

func prompt(id: StringName) -> String:
	match id:
		&"valve_a", &"valve_b":
			var opened := a_open if id == &"valve_a" else b_open
			return "%s / %s / %s" % [tr("PB_A" if id == &"valve_a" else "PB_B"),tr("PB_OPEN" if opened else "PB_CLOSED"),tr("PB_CLOSE_ACTION" if opened else "PB_OPEN_ACTION")]
		&"pump": return tr("PB_STOP_PUMP" if pump_on else "PB_START_PUMP")
		&"distributor":
			return tr("PB_ROUTE_PROMPT") % [tr("PB_BRIDGE" if to_bridge else "PB_GATE"),tr("PB_GATE" if to_bridge else "PB_BRIDGE"),tr("PB_PRESSURE" if has_pressure() else "PB_NO_PRESSURE")]
		&"pin": return tr("PB_LOCKED" if latched else "PB_INSERT_PIN")
	return ""

func word(key: String, at: Vector2, size: int = 14, color: Color = Color("c7d4ce")) -> void:
	draw_string(font,at,tr(key),HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)

func _draw() -> void:
	if not is_instance_valid(world): return
	var memory: bool = world.current_layer == 1
	var ink := Color("7a888b") if memory else Color("6c7777")
	# Small wall stencils identify the zone; detailed instructions belong to the nearby control.
	word("PB_ROOM",Vector2(3145,214),14,ink)
	word("PB_EXIT_DIRECTION",Vector2(3145,235),10,ink.darkened(0.1))
	word("PB_SERVICE",Vector2(4690,173),10,ink)
	word("PB_EXIT_LABEL",Vector2(4970,367),10,ink)
	if absf(world.player.position.x-4090)<260 and memory:
		word("PB_NO_ACCESS",Vector2(4138,315),9,ink)
	if absf(world.player.position.x-4560)<220:
		word("PB_SERVICE_UP" if memory else "PB_BROKEN_EAST",Vector2(4450,454),10,ink)
