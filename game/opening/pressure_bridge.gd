extends Node2D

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
	for rect in [Rect2(3720,565,80,45),Rect2(3800,520,80,90),Rect2(3880,475,80,135)]:
		world.create_floor(rect,2)
	for rect in [Rect2(4520,385,80,45),Rect2(4600,340,80,90),Rect2(4680,295,80,135)]:
		world.create_floor(rect,2)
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
	snap_mover(bridge,bridge_next_y)
	snap_mover(door,door_next_y)
	queue_redraw()

func snap_mover(body: AnimatableBody2D, y: float) -> void:
	body.sync_to_physics = false
	body.position.y = y
	# Cancel an already queued transform even when the node is visually at this same position.
	PhysicsServer2D.body_set_state(body.get_rid(),PhysicsServer2D.BODY_STATE_TRANSFORM,body.global_transform)
	body.sync_to_physics = true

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
	var accent := Color("87d8cf") if memory else Color("edbd84")
	draw_rect(Rect2(3120,142,2080,758),Color("0d202a"))
	for x in range(3140,5200,160):
		draw_line(Vector2(x,170),Vector2(x,720),Color("1c343e"),2)
	for body in world.bodies:
		if not is_instance_valid(body) or body.is_queued_for_deletion() or body.has_meta("pressure_mover"): continue
		var rect := Rect2(body.position,body.get_meta("size"))
		if rect.end.x <= 3120 or int(body.get_meta("layer")) & (1 << world.current_layer) == 0: continue
		rect.position.x = maxf(3120,rect.position.x)
		rect.size.x = body.position.x + float(body.get_meta("size").x) - rect.position.x
		draw_rect(rect,Color("314b53"))
		draw_line(rect.position,Vector2(rect.end.x,rect.position.y),accent,3)
	word("PB_ROOM",Vector2(3145,210),20,accent)
	word("PB_EXIT_DIRECTION",Vector2(3145,240),14,accent)
	word("PB_WEST_STAIRS" if memory else "PB_BROKEN_STAIRS",Vector2(3625,465))
	word("PB_CENTRAL_BARRIER",Vector2(4110,305),12)
	word("PB_SERVICE_UP" if memory else "PB_BROKEN_EAST",Vector2(4450,462),14,accent)
	word("PB_SERVICE",Vector2(4710,170),15,accent)
	word("PB_EXIT_LABEL",Vector2(4970,340),16,accent)
	# Intact Memory routes and the visible Present rupture share the same coordinates.
	for id in [&"valve_a",&"valve_b",&"pump"]:
		var at: Vector2 = CONTROLS[id]
		draw_rect(Rect2(at - Vector2(27,35),Vector2(54,65)),Color("38535a"))
		word("PB_A" if id == &"valve_a" else ("PB_B" if id == &"valve_b" else "PB_PUMP"),at + Vector2(-68,-57),13,accent)
		var opened: bool = a_open if id == &"valve_a" else b_open
		if id == &"pump": opened = pump_on
		if memory: opened = id != &"valve_b"
		draw_line(at + Vector2(-14,0),at + Vector2(14,-16 if opened else 16),accent,5)
		word(("PB_RUNNING" if opened else "PB_STOPPED") if id == &"pump" else ("PB_OPEN" if opened else "PB_CLOSED"),at + Vector2(-26,19),11)
	draw_polyline(PackedVector2Array([Vector2(3620,540),Vector2(3620,498),Vector2(3260,498),Vector2(3260,540)]),accent,3)
	draw_polyline(PackedVector2Array([Vector2(3440,540),Vector2(3440,480),Vector2(3980,480),Vector2(3980,405)]),accent,3)
	draw_line(Vector2(3260,498),Vector2(3260,450),accent,3)
	draw_line(Vector2(3260,450),Vector2(3350,450),accent,3)
	draw_line(Vector2(3372 if not memory else 3350,450),Vector2(3980,450),accent,3)
	if not memory:
		for i in 3:
			draw_line(Vector2(3347 + i * 7,443),Vector2(3350 + i * 7,458),Color("ff9977"),2)
		if pump_on and a_open:
			draw_line(Vector2(3360,453),Vector2(3370,484),Color("a5e1e6"),3)
		word("PB_RUPTURE",Vector2(3300,430),12)
	else:
		word("PB_OLD_ROUTES",Vector2(3145,390),14)
	var valve_at: Vector2 = CONTROLS.distributor
	draw_rect(Rect2(valve_at - Vector2(27,33),Vector2(54,57)),Color("4a6063"))
	var draw_to_bridge := to_bridge and not memory
	draw_line(valve_at, valve_at + Vector2(22,-20 if draw_to_bridge else 20),accent,5)
	word("PB_SINGLE",valve_at + Vector2(-70,-49),13,accent)
	word("PB_BRIDGE" if draw_to_bridge else "PB_GATE",valve_at + Vector2(-22,20),12)
	word("PB_REFERENCE" if memory else ("PB_PRESSURE" if has_pressure() else "PB_NO_PRESSURE"),valve_at + Vector2(-76,50),12)
	var bridge_y := UP_Y if memory else bridge.position.y
	draw_rect(Rect2(4100,bridge_y,320,20),Color("78979a") if memory else Color("68858d"))
	if memory:
		# The central partition remains solid even when the archive bridge is visible.
		draw_rect(Rect2(4100,280,320,440),Color("506f75"))
		word("PB_NO_ACCESS",Vector2(4085,340),12)
	for i in range(0,320,32):
		draw_line(Vector2(4100 + i,bridge_y + 2),Vector2(4118 + i,bridge_y + 16),accent,2)
	# A continuous rod/crossmember visually connects the bridge to the captive pin.
	draw_line(Vector2(4406,bridge_y),Vector2(4406,bridge_y - 220),accent,5)
	draw_line(Vector2(4406,bridge_y - 220),Vector2(4830,bridge_y - 220),accent,5)
	draw_rect(Rect2(4815,194,30,42),Color("466069"))
	draw_arc(Vector2(4830,bridge_y - 220),8,0,TAU,20,Color("e1e6cd"),2)
	draw_line(Vector2(4855,210),Vector2(4815 if latched or memory else 4840,210),Color("e1e6cd"),6)
	word("PB_PIN_LOCKED" if latched or memory else "PB_TOP_STOP",Vector2(4710,280),13,accent)
	if memory:
		word("PB_LOAD_NOTE",Vector2(4590,195),12)
		word("PB_NO_ACCESS",Vector2(4840,370),12)
		draw_rect(GATE_RECT,Color("557177"))
	else:
		draw_rect(Rect2(door.position,GATE_RECT.size),Color("7e9495"))
	draw_line(Vector2(4893,0),Vector2(4893,430),accent,3)
	draw_rect(Rect2(5070,370,40,60),Color("406368"))
