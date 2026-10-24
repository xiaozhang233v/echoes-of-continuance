class_name Opening
extends Node2D
signal layer_changed(layer: int)
signal switch_rejected(reason: StringName)
enum Layer { PRESENT, MEMORY }
const Layout = preload("res://opening/facility_layout.gd")
var testing := false
var player: CharacterBody2D
var bodies: Array[StaticBody2D] = []
var units: Array[CharacterBody2D] = []
var interactables: Array[Area2D] = []
var progress := {"anchor_acquired":false,"log_read":false,"local_power_restored":false,"exit_opened":false}
var anchor_acquired: bool:
	get: return progress.anchor_acquired
	set(value): progress.anchor_acquired = value
var current_layer: Layer = Layer.PRESENT
var data_available := true
var access_allowed := true
var cooldown_remaining := 0.0
var transition_flash := 0.0
var denied_flash := 0.0
var blocked_rect := Rect2()
var checkpoint_id := "pod"
var save_path := "user://checkpoint.json"
var carrier: Node2D
var pressure: Node2D
var stairs: Node2D
var gate: StaticBody2D
var hud: CanvasLayer
var scenery: Node2D
var camera: Camera2D
var death_timer := -1.0
var elapsed := 0.0
var finished := false
var last_interaction := false
var last_switch := false
var last_attack := false
var last_dodge := false
var last_push := false
var pending_actions: Dictionary[StringName,float] = {}
const CHECKPOINTS := {"pod":Vector2(-2070,575),"anchor":Vector2(180,575),"exit":Vector2(2860,575),"pressure":Vector2(3160,575)}

func _ready() -> void:
	var verify_route := OS.get_cmdline_user_args().has("--verify-route")
	if verify_route: testing = true
	configure_input()
	build_world()
	pressure = load("res://opening/pressure_bridge.gd").new()
	add_child(pressure)
	pressure.setup(self)
	carrier = load("res://opening/moving_carrier.gd").new()
	add_child(carrier)
	carrier.setup(self)
	player = load("res://player/player.tscn").instantiate()
	player.position = CHECKPOINTS.pod
	add_child(player)
	player.died.connect(func(): death_timer = 0.65)
	stairs = load("res://opening/service_stairs.gd").new()
	stairs.name = "ServiceStairs"
	add_child(stairs)
	stairs.setup(self)
	camera = Camera2D.new()
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	camera.position = Vector2(0,-175)
	camera.limit_left = int(Layout.START_X)
	camera.limit_top = 0
	camera.limit_right = 5200
	camera.limit_bottom = 720
	camera.position_smoothing_enabled = not testing
	camera.position_smoothing_speed = 6.0
	player.add_child(camera)
	update_camera_framing()
	scenery = load("res://opening/scenery.tscn").instantiate()
	scenery.world = self
	scenery.z_index = -10
	add_child(scenery)
	add_interactable("log",Layout.LOG_POSITION,0,"READ_RECORD")
	add_interactable("anchor",Layout.ANCHOR_POSITION,0,"TAKE_ANCHOR")
	add_interactable("circuit",Layout.CIRCUIT_POSITION,0,"RESTORE_CIRCUIT")
	add_interactable("exit",Vector2(5090,400),0,"LEAVE_FACILITY")
	var unit = load("res://opening/maintenance_unit.tscn").instantiate()
	unit.position = Vector2(1910,586)
	unit.home_x = 1910
	unit.world = self
	add_child(unit)
	units.append(unit)
	hud = load("res://ui/hud.tscn").instantiate()
	add_child(hud)
	layer_changed.connect(hud.pulse_layer_switch)
	hud.new_game_requested.connect(new_game)
	hud.continue_requested.connect(continue_game)
	hud.resume_requested.connect(resume_game)
	hud.quit_requested.connect(func(): get_tree().quit())
	if not testing:
		hud.show_title(not load("res://save_game.gd").read_checkpoint(save_path).is_empty())
		get_tree().paused = true

	if verify_route:
		add_child(load("res://verification.gd").new())

func update_camera_framing() -> void:
	var wide := smoothstep(-600,1100,player.position.x)
	camera.zoom = Vector2.ONE * lerpf(2.0,1.0,wide)
	camera.position.y = lerpf(-44,-140,wide)

func configure_input() -> void:
	var bindings := {"move_left":[KEY_A,KEY_LEFT],"move_right":[KEY_D,KEY_RIGHT],"jump":[KEY_SPACE],"interact":[KEY_E],"switch_layer":[KEY_Q],"attack":[KEY_J],"dodge":[KEY_SHIFT],"push":[KEY_K],"pause":[KEY_ESCAPE],"toggle_objectives":[KEY_T],"stairs_down":[KEY_S,KEY_DOWN]}
	for action in bindings:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action)
		for key in bindings[action]:
			var event := InputEventKey.new()
			event.physical_keycode = key
			InputMap.action_add_event(action,event)

func build_world() -> void:
	# One structural floor plan, with missing covers only in the damaged Present.
	var left := Layout.START_X
	for bay in Layout.FLOOR_BAYS:
		var opening: Rect2 = bay.rect
		create_floor(Rect2(left,610,opening.position.x - left,110),3)
		var cover := create_floor(Rect2(opening.position,Vector2(opening.size.x,18)),2)
		cover.set_meta("structure_id",bay.id)
		cover.set_meta("floor_cover",true)
		left = opening.end.x
	create_floor(Rect2(left,610,3800 - left,110),3)
	create_slab(Layout.BEAM_FALL,1,&"CL-05")
	# R-01 is the same surviving loading approach in both eras.
	create_ramp(Layout.TRANSFER_RAMP,3,40).set_meta("structure_id",&"R-01")
	create_slab(Layout.CEILING_FALL,1,&"CL-04")
	create_slab(Layout.CARRIER_FALL,1,&"TR-02")
	# Shared raised electrical service bay: the operational shuttle is its access route.
	create_floor(Layout.ELECTRICAL_LANDING,3).set_meta("structure_id",&"E-01")
	create_slab(Layout.WEST_FALL,1,&"R-02")
	create_slab(Layout.EAST_FALL,1,&"S-03")
	create_slab(Layout.HATCH_FALL,1,&"H-01")
	create_floor(Rect2(Layout.START_X - 40,0,40,900),3)
	create_floor(Rect2(5200,-200,40,1100),3)
	gate = create_floor(Rect2(3050,320,28,290),1)
	gate.set_meta("gate",true)
	var memory_gate := create_floor(Rect2(3050,320,28,290),2)
	memory_gate.set_meta("gate",true)

func create_floor(rect: Rect2, layer: int, movable: bool = false) -> StaticBody2D:
	var body: StaticBody2D
	if movable:
		var moving := AnimatableBody2D.new()
		body = moving
	else:
		body = StaticBody2D.new()
	body.position = rect.position
	body.collision_layer = layer
	body.collision_mask = 4
	body.set_meta("layer",layer)
	body.set_meta("size",rect.size)
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = rect.size
	shape.shape = box
	shape.position = rect.size / 2
	body.add_child(shape)
	add_child(body)
	bodies.append(body)
	return body

func create_ramp(rect: Rect2, layer: int, landing: float = 0) -> StaticBody2D:
	var body := create_floor(rect,layer)
	var points := PackedVector2Array([Vector2(0,rect.size.y),Vector2(rect.size.x - landing,0)])
	if landing > 0: points.append(Vector2(rect.size.x,0))
	points.append(rect.size)
	var shape := ConvexPolygonShape2D.new()
	shape.points = points
	var collider: CollisionShape2D = body.get_child(0)
	collider.shape = shape
	collider.position = Vector2.ZERO
	body.set_meta("ramp",points)
	return body

func create_slab(vertices: Array, layer: int, identity: StringName) -> StaticBody2D:
	var bounds := Rect2(vertices[0],Vector2.ZERO)
	for point: Vector2 in vertices: bounds = bounds.expand(point)
	var body := create_floor(bounds,layer)
	var points := PackedVector2Array()
	for point: Vector2 in vertices: points.append(point - bounds.position)
	var collision := ConvexPolygonShape2D.new()
	collision.points = points
	var collider: CollisionShape2D = body.get_child(0)
	collider.shape = collision
	collider.position = Vector2.ZERO
	body.set_meta("slab",points)
	body.set_meta("structure_id",identity)
	return body

func add_interactable(id: StringName, at: Vector2, layer: int, prompt: StringName) -> void:
	var item = load("res://opening/interactable.gd").new()
	item.interaction_id = id
	item.layer_id = layer
	item.prompt_key = prompt
	item.position = at
	item.world = self
	add_child(item)
	interactables.append(item)

func _physics_process(delta: float) -> void:
	elapsed += delta
	stairs.advance()
	update_camera_framing()
	pressure.advance(delta)
	carrier.advance(delta)
	camera.position.x = move_toward(camera.position.x,320.0 if player.position.x >= 3120 and stairs.route == 0 else 0.0,600 * delta)
	cooldown_remaining = maxf(0, cooldown_remaining - delta)
	transition_flash = maxf(0, transition_flash - delta)
	denied_flash = maxf(0, denied_flash - delta)
	if death_timer >= 0:
		death_timer -= delta
		if death_timer <= 0:
			restore_checkpoint()
	elif player.position.y > 820:
		player.invulnerability = 0
		player.cancel_dodge()
		player.take_damage(player.health)
	var switch_down := Input.is_action_pressed("switch_layer")
	var interact_down := Input.is_action_pressed("interact")
	var attack_down := Input.is_action_pressed("attack")
	var dodge_down := Input.is_action_pressed("dodge")
	var push_down := Input.is_action_pressed("push")
	var interact_pressed := interact_down and not last_interaction or pending_actions.has(&"interact")
	var switch_pressed := switch_down and not last_switch or pending_actions.has(&"switch_layer")
	var attack_pressed := attack_down and not last_attack or pending_actions.has(&"attack")
	var dodge_pressed := dodge_down and not last_dodge or pending_actions.has(&"dodge")
	var push_pressed := push_down and not last_push or pending_actions.has(&"push")
	var attack_direction: float = pending_actions.get(&"attack",0.0)
	var dodge_direction: float = pending_actions.get(&"dodge",0.0)
	var push_direction: float = pending_actions.get(&"push",0.0)
	pending_actions.clear()
	last_dodge = dodge_down
	last_push = push_down
	last_switch = switch_down
	last_interaction = interact_down
	last_attack = attack_down
	# Resolve one discrete action per frame: successful interaction, switch, dodge, push, attack.
	if interact_pressed and interact():
		pass
	elif switch_pressed:
		try_switch_layer()
	elif dodge_pressed:
		player.request_dodge(dodge_direction)
	elif push_pressed:
		player.request_push(push_direction)
	elif attack_pressed:
		player.request_attack(attack_direction)
	if get_tree().paused:
		return
	resolve_player_attack()
	if progress.anchor_acquired and checkpoint_id == "pod" and player.position.x > Layout.ANCHOR_POSITION.x + 90 and player.position.x < Layout.WING_END and player.is_on_floor():
		checkpoint_id = "anchor"
		persist()
	if progress.local_power_restored and player.position.x > 2800 and checkpoint_id in ["pod","anchor"] and player.is_on_floor():
		checkpoint_id = "exit"
		persist()
	if progress.local_power_restored and player.position.x >= 3120 and checkpoint_id != "pressure" and player.is_on_floor():
		checkpoint_id = "pressure"
		persist()
	if is_instance_valid(hud):
		hud.set_status(player.health,current_layer,cooldown_remaining)
		var target := nearest_interactable()
		var route_hint: String = stairs.prompt()
		hud.set_prompt(route_hint if not route_hint.is_empty() else (pressure.prompt(target.interaction_id) if target and pressure.CONTROLS.has(target.interaction_id) else (tr(target.prompt_key) if target else "")),route_hint.is_empty())
		hud.set_task_state(objective_state())
		hud.set_transition(transition_flash / 0.2, denied_flash / 0.4)
	queue_redraw()
	if is_instance_valid(scenery):
		scenery.queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		pause_game()
		get_viewport().set_input_as_handled()
	elif not get_tree().paused and not finished and player.health > 0:
		for action in [&"interact",&"switch_layer",&"dodge",&"push",&"attack",&"stairs_down"]:
			if event.is_action_pressed(action):
				if not pending_actions.has(action):
					var axis := Input.get_axis("move_left","move_right")
					# Keep the direction at the press, even if released before physics.
					pending_actions[action] = axis if axis != 0 else float(player.facing)
				get_viewport().set_input_as_handled()

func try_switch_layer() -> bool:
	var reason: StringName = &""
	if player.health <= 0 or death_timer >= 0 or finished or get_tree().paused:
		reason = &"SWITCH_UNAVAILABLE"
	elif not anchor_acquired:
		reason = &"ANCHOR_REQUIRED"
	elif not data_available:
		reason = &"NO_MEMORY_DATA"
	elif not access_allowed:
		reason = &"ACCESS_DENIED"
	elif cooldown_remaining > 0:
		reason = &"ANCHOR_COOLING"
	if reason != &"":
		reject_switch(reason)
		return false
	var target := 1 - current_layer
	var collider: CollisionShape2D = player.get_node("BodyShape")
	var query := PhysicsShapeQueryParameters2D.new()
	# Use a subpixel contact tolerance: touching a floor is not penetration.
	var probe := collider.shape.duplicate() as RectangleShape2D
	probe.size -= Vector2(0.04,0.04)
	query.shape = probe
	query.transform = collider.global_transform
	query.collision_mask = 1 << target
	# Shared one-way stairs permit head/body overlap from below in either era.
	# They cannot become a new target-era obstruction when Q leaves them unchanged.
	var excluded: Array[RID] = [player.get_rid()]
	for body in stairs.solids: excluded.append(body.get_rid())
	query.exclude = excluded
	query.margin = 0.0
	var hits := get_world_2d().direct_space_state.intersect_shape(query,4)
	var target_rect := Rect2(player.position - Vector2(11.98,23.98),Vector2(23.96,47.96))
	if not hits.is_empty() or pressure.blocks_switch(target_rect,target) or carrier.blocks_switch(target_rect,target):
		blocked_rect = Rect2(player.position - Vector2(18,28),Vector2(36,56))
		reject_switch(&"DESTINATION_BLOCKED")
		return false
	current_layer = target as Layer
	player.collision_mask = 1 << target
	player.current_layer = target
	player.cancel_attack()
	player.cancel_push()
	cooldown_remaining = 1.0
	transition_flash = 0.2
	layer_changed.emit(current_layer)
	if not testing:
		hud.show_message(&"ENTER_MEMORY" if target == 1 else &"ENTER_PRESENT")
	return true

func reject_switch(reason: StringName) -> void:
	switch_rejected.emit(reason)
	if reason == &"DESTINATION_BLOCKED":
		denied_flash = 0.4
	if is_instance_valid(hud) and not testing:
		hud.show_message(reason)

func nearest_interactable() -> Area2D:
	var nearest: Area2D = null
	var distance := INF
	for item in interactables:
		if not can_interact_with(item):
			continue
		var d: float = item.position.distance_squared_to(player.position)
		if d <= 72 * 72 and (d < distance or (is_equal_approx(d,distance) and (nearest == null or str(item.interaction_id) < str(nearest.interaction_id)))):
			nearest = item
			distance = d
	return nearest

func has_line_of_sight(destination: Vector2) -> bool:
	var ray := PhysicsRayQueryParameters2D.create(player.global_position,destination,1 << current_layer)
	var ignored: Array[RID] = [player.get_rid()]
	for body in player.get_collision_exceptions():
		ignored.append(body.get_rid())
	for unit in units:
		if is_instance_valid(unit): ignored.append(unit.get_rid())
	ray.exclude = ignored
	return get_world_2d().direct_space_state.intersect_ray(ray).is_empty()

func can_interact_with(item: Area2D) -> bool:
	return player.can_act() and player.combo_step == 0 and not finished and item.available() and player.global_position.distance_squared_to(item.global_position) <= 72 * 72 and has_line_of_sight(item.global_position)

func interact() -> bool:
	if not player.can_act() or player.combo_step > 0 or finished:
		return false
	var item := nearest_interactable()
	return item.interact(player) if item else false

func activate_item(id: StringName) -> bool:
	if pressure.CONTROLS.has(id):
		var message: StringName = pressure.operate(id)
		if persist(false) == OK: hud.show_message(message)
		return true
	match id:
		&"anchor":
			anchor_acquired = true
			checkpoint_id = "anchor"
			show_log("ANCHOR_TITLE","ANCHOR_TEXT")
		&"log":
			progress.log_read = true
			show_log("RECORD_TITLE","RECORD_TEXT")
		&"circuit":
			progress.local_power_restored = true
			gate.collision_layer = 0
			show_log("CIRCUIT_TITLE","CIRCUIT_TEXT")
		&"exit":
			if not pressure.gate_supplied():
				hud.show_message(&"PB_EXIT_NEEDS_PRESSURE")
				return false
			if not progress.local_power_restored:
				hud.show_message(&"RESTORE_POWER_FIRST")
				return false
			progress.exit_opened = true
			finished = true
			if not testing:
				hud.show_ending()
				get_tree().paused = true
		_:
			return false
	persist()
	return true

func show_log(title: String, body: String) -> void:
	if not testing:
		pending_actions.clear()
		player.synchronize_input()
		stairs.synchronize_input()
		hud.show_log(tr(title),tr(body))
		get_tree().paused = true

func objective_key() -> String:
	if not anchor_acquired: return "OBJECTIVE_ANCHOR"
	if not progress.local_power_restored: return "OBJECTIVE_CIRCUIT"
	return "OBJECTIVE_PRESSURE" if checkpoint_id == "pressure" else "OBJECTIVE_EXIT"

func objective_state() -> Dictionary:
	if not anchor_acquired:
		return task_stage("anchor",0,[["anchor","OBJECTIVE_ANCHOR",false]])
	if not progress.local_power_restored:
		return task_stage("circuit",1,[["circuit","OBJECTIVE_CIRCUIT",false]])
	if checkpoint_id != "pressure":
		return task_stage("shaft",2,[["shaft","OBJECTIVE_EXIT",false]])
	if not pressure.has_pressure():
		return task_stage("pressure_supply",3,[
			["isolate","TASK_ISOLATE",not pressure.a_open],
			["bypass","TASK_BYPASS",pressure.b_open],
			["pump","TASK_PUMP",pressure.pump_on]])
	if not pressure.latched:
		return task_stage("bridge",4,[["pin","TASK_BRIDGE",false]])
	if not pressure.gate_supplied():
		return task_stage("gate",5,[["gate","TASK_GATE",false]])
	return task_stage("leave",6,[["leave","TASK_LEAVE",progress.exit_opened]])

func task_stage(id: String, rank: int, entries: Array) -> Dictionary:
	var tasks: Array[Dictionary] = []
	for entry in entries: tasks.append({"id":entry[0],"text":tr(entry[1]),"done":entry[2]})
	return {"id":id,"rank":rank,"tasks":tasks}

func resolve_player_attack() -> void:
	if (not player.attack_active() and not player.push_active()) or player.health <= 0:
		return
	for unit in units:
		if unit.health <= 0 or unit.layer_id != current_layer:
			continue
		var offset: Vector2 = unit.position - player.position
		if offset.x * player.facing >= -10 and offset.x * player.facing <= 82 and absf(offset.y) < 48 and not player.hit_targets.has(unit.get_instance_id()) and has_line_of_sight(unit.global_position):
			player.hit_targets.append(unit.get_instance_id())
			if player.push_active():
				unit.stagger(player.global_position)
			else:
				unit.take_damage(2 if player.combo_step == 3 else 1)

func persist(notify: bool = true) -> Error:
	if testing:
		return OK
	var error: int = load("res://save_game.gd").write_checkpoint({"version":2,"checkpoint_id":checkpoint_id,"flags":progress,"pressure":pressure.snapshot()},save_path)
	if notify or error != OK:
		hud.show_message(&"CHECKPOINT_SAVED" if error == OK else &"SAVE_FAILED")
	return error

func new_game() -> void:
	progress = {"anchor_acquired":false,"log_read":false,"local_power_restored":false,"exit_opened":false}
	checkpoint_id = "pod"
	pressure.restore_state({})
	restore_checkpoint()
	resume_game()
	if persist() == OK:
		hud.show_message(&"AWAKENING")

func continue_game() -> void:
	var data: Dictionary = load("res://save_game.gd").read_checkpoint(save_path)
	if data.is_empty():
		new_game()
		return
	progress = data.flags.duplicate()
	checkpoint_id = data.checkpoint_id
	pressure.restore_state(data.pressure)
	restore_checkpoint()
	resume_game()
	if progress.exit_opened:
		finished = true
		if not testing:
			hud.show_ending()
			get_tree().paused = true

func restore_checkpoint() -> void:
	pending_actions.clear()
	death_timer = -1
	finished = false
	current_layer = Layer.PRESENT
	gate.collision_layer = 0 if progress.local_power_restored else 1
	player.position = CHECKPOINTS[checkpoint_id]
	player.reset_physics_interpolation()
	pressure.restore_state(pressure.snapshot())
	carrier.reset()
	stairs.reset()
	camera.position.x = 320.0 if checkpoint_id == "pressure" else 0.0
	player.velocity = Vector2.ZERO
	player.discard_platform_motion = true
	player.health = player.MAX_HEALTH
	player.current_layer = 0
	player.collision_mask = 1
	player.invulnerability = 1.0
	player.cancel_attack()
	player.cancel_dodge()
	player.cancel_push()
	player.dodge_cooldown_remaining = 0
	player.push_cooldown_remaining = 0
	player.hurt_remaining = 0
	player.coyote_remaining = 0
	player.controls_enabled = true
	player.synchronize_input()
	stairs.synchronize_input()
	last_interaction = Input.is_action_pressed("interact")
	last_switch = Input.is_action_pressed("switch_layer")
	last_attack = Input.is_action_pressed("attack")
	last_dodge = Input.is_action_pressed("dodge")
	last_push = Input.is_action_pressed("push")
	cooldown_remaining = 0
	hud.reset_layer_switch_feedback()
	hud.set_task_state(objective_state(),true)
	update_camera_framing()
	camera.reset_smoothing()
	for unit in units:
		unit.reset_unit()
	if not testing:
		hud.show_message(&"PB_RECOVERED" if checkpoint_id == "pressure" else &"CHECKPOINT_RESTORED")

func resume_game() -> void:
	pending_actions.clear()
	hud.close_modal()
	# Held keys at resume must be released before a new interaction fires.
	last_interaction = Input.is_action_pressed("interact")
	last_switch = Input.is_action_pressed("switch_layer")
	last_attack = Input.is_action_pressed("attack")
	last_dodge = Input.is_action_pressed("dodge")
	last_push = Input.is_action_pressed("push")
	player.synchronize_input()
	stairs.synchronize_input()
	if get_tree().paused and Engine.is_in_physics_frame():
		# Pausing after physics integration can leave a synced mover's callback queued.
		# Reattach the same bodies before unpausing to clear that queue without moving them.
		for body in bodies:
			if is_instance_valid(body) and not body.is_queued_for_deletion() and body is AnimatableBody2D:
				PhysicsServer2D.body_set_space(body.get_rid(),RID())
				PhysicsServer2D.body_set_space(body.get_rid(),get_world_2d().space)
	get_tree().paused = false

func pause_game() -> void:
	pending_actions.clear()
	player.synchronize_input()
	stairs.synchronize_input()
	hud.show_pause()
	get_tree().paused = true

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and not testing and is_instance_valid(hud) and not get_tree().paused:
		pause_game()

func _draw() -> void:
	if denied_flash > 0:
		draw_rect(blocked_rect,Color(1,0.5,0.35,denied_flash / 0.4),false,2)


