class_name SliceWorld
extends Node2D
## Gameplay host for vertical-slice rooms on the texel-1 world canvas
## (1280x720, 1 art px = 1 canvas px). A room scene extends this, builds its
## geometry/lights in build_room(), and places enemies as children.
##
## Owns: input bindings and tap retention (same priority as the v0.28 opening:
## interact, switch, dodge, push, then pulse, attack), the two layers (Present 0 /
## Memory 1), the layer-switch seam and refusal outline, strike/push
## resolution from Elias's manifest hit points, the one-attacker melee slot,
## explosions, checkpoints with per-encounter restarts, interactables,
## triggers, the HUD, and impact feel (hit-stop, slow motion, shake, sparks,
## dust). Values are exported; nothing about Elias's size is fixed.

signal layer_changed(layer: int)
signal switch_rejected(reason: StringName)
## Elias came back at [param checkpoint]; rooms reset their stage state.
signal respawned(checkpoint: StringName)
signal checkpoint_reached(checkpoint: StringName)
signal room_changed(from: StringName, to: StringName)
signal progress_changed

const PLAYER_SCENE := preload("res://player/player_texel1.tscn")
const PAUSE_MENU_SCENE := preload("res://ui/pause_menu.tscn")
const PauseMenu := preload("res://ui/pause_menu.gd")

@export var spawn_point := Vector2(200, 560)
@export var bounds := Rect2(0, 0, 2560, 720)
## Bodies falling below this are lost (y, canvas px).
@export var kill_y := 900.0
@export var switch_cooldown := 1.0
## Q works only once the Echo Anchor is owned (the sandbox starts with it).
@export var anchor_acquired := true
@export var respawn_delay := 0.9
@export var room_wipe_cover := 0.12
@export var room_wipe_reveal := 0.12
## Present: warm, low-key. Memory: cool, even (art bible section 2/4).
@export var present_ambient := Color(0.5, 0.45, 0.4)
@export var memory_ambient := Color(0.66, 0.74, 0.82)
@export var interact_radius := 110.0
## Destination overlap at the feet that a switch resolves by lifting Elias
## onto the floor instead of refusing (0 = strict, the v0.28 rule).
@export var switch_step_up := 0.0
@export_group("Combat feel")
@export var hit_stop_ticks := PackedInt32Array([3, 4, 7])
@export var weak_hit_stop_bonus := 2
@export var kill_hit_stop_ticks := 8
@export var push_hit_stop_ticks := 2
@export var blocked_hit_stop_ticks := 2
@export var hit_trauma := PackedFloat32Array([0.22, 0.22, 0.45])
@export var strike_spark_strength := PackedFloat32Array([1.6, 1.6, 2.4])
@export var weak_spark_bonus := 0.6
@export var explosion_trauma := 0.75
## First weak-point hit of the session: a short slow motion ("this is it").
@export var first_weak_hit_slow_motion := 0.25
@export var first_weak_hit_time_scale := 0.3
## Extra reach of a strike box past the manifest hit point (art px).
@export var strike_pad := Vector2(14, 26)
## Quick spec hound-interaction-pass-2026-10-28: hit-stop and sparks when
## Elias throws a pinning hound off (G3), and the dust of a push that meets
## a weak-point window and moves nothing (G10).
@export var pin_break_hit_stop_ticks := 4
@export var pin_break_spark := 0.6
@export var brace_dust := 0.4
## Quick spec plunge-and-pulse-moves-2026-10-28: weight of a plunge's hit and
## of a pulse bolt's (a kill uses kill_hit_stop_ticks, a weak point adds
## weak_hit_stop_bonus, as for strikes).
@export var plunge_hit_stop_ticks := 7
@export var plunge_trauma := 0.45
@export var pulse_hit_stop_ticks := 2
@export var pulse_trauma := 0.12
@export var pulse_spark := 0.5

## The landing box reaches this far below the feet, into a head under them.
const PLUNGE_FEET_PAD := 8.0
const PULSE_CYAN := Color("3fe0f5")

var testing := false
var reduced_motion := false
var reduced_flash := false
var player: EchoPlayer
var camera: GameCamera
var fx: FeelFx
var seam: LayerSeam
var refusal: RefusalOutline
var ambient: CanvasModulate
var hud: SliceHud
var pause_menu: PauseMenu
var current_layer := 0
var cooldown_remaining := 0.0
var death_timer := -1.0
## Every enemy (hounds, bulwarks): shared combat interface.
var enemies: Array[Node] = []
## Patrol hounds only (tests and hound-specific rules).
var hounds: Array[PatrolHound] = []
var interactables: Array[SliceInteractable] = []
var triggers: Array[SliceTrigger] = []
var melee_slot: Node = null
## Room Elias is in (set by room entry triggers).
var current_room: StringName = &""
var checkpoint_id: StringName = &"start"
var checkpoint_position := Vector2.ZERO
var checkpoint_positions: Dictionary[StringName, Vector2] = {}
## Encounter Elias is currently in; its enemies reset when he dies.
var active_encounter: StringName = &""
## Encounters whose enemies are all gone; they never restart.
var cleared_encounters: Dictionary = {}
var first_weak_hit_done := false
var pending_actions: Dictionary[StringName, float] = {}
var last_interact := false
var last_switch := false
var last_attack := false
var last_dodge := false
var last_push := false
var last_pulse := false
var elapsed := 0.0
var paused_by_card := false
## Hit-stop holds gameplay callbacks without pausing feedback or removing bodies.
var gameplay_frozen := false
var room_wipe_active := false
var _hit_stop_active := false
var _wipe_owns_pause := false
var _frozen_callbacks: Array[Node] = []
var _focus: SliceInteractable


func _ready() -> void:
	if OS.get_cmdline_user_args().has("--testing"):
		testing = true
	reduced_motion = bool(ProjectSettings.get_setting("game/accessibility/reduced_motion", false))
	reduced_flash = bool(ProjectSettings.get_setting("game/accessibility/reduced_flash", false))
	process_mode = Node.PROCESS_MODE_PAUSABLE
	configure_input()
	ambient = CanvasModulate.new()
	ambient.name = "Ambient"
	add_child(ambient)
	build_room()
	fx = FeelFx.new()
	fx.name = "FeelFx"
	fx.z_index = 20
	fx.hit_stop_enabled = not testing
	fx.reduced_flash = reduced_flash
	fx.layer_provider = func() -> int: return current_layer
	fx.hit_stop_changed.connect(_on_hit_stop_changed)
	add_child(fx)
	refusal = RefusalOutline.new()
	add_child(refusal)
	player = PLAYER_SCENE.instantiate()
	player.position = spawn_point
	add_child(player)
	player.collision_mask = body_mask(current_layer)
	checkpoint_position = spawn_point
	player.died.connect(func() -> void:
		death_timer = respawn_delay
		hud.clear_head())
	player.animation_event.connect(_on_player_event)
	player.landed.connect(_on_player_landed)
	player.plunge_struck.connect(_on_plunge_struck)
	player.pulse_fired.connect(_on_pulse_fired)
	player.health_changed.connect(func(value: int) -> void: hud.health = value)
	attach_shadow(player, player.body_size.x, player.body_size.y / 2.0)
	camera = GameCamera.new()
	camera.name = "Camera"
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	camera.target = player
	camera.limit_left = int(bounds.position.x)
	camera.limit_top = int(bounds.position.y)
	camera.limit_right = int(bounds.end.x)
	camera.limit_bottom = int(bounds.end.y)
	add_child(camera)
	camera.make_current()
	camera.snap_to_target()
	for child in find_children("*", "", true, false):
		register(child)
	seam = LayerSeam.new()
	seam.reduced_flash = reduced_flash
	add_child(seam)
	hud = SliceHud.new()
	hud.name = "Hud"
	add_child(hud)
	hud.card_closed.connect(_on_card_closed)
	pause_menu = PAUSE_MENU_SCENE.instantiate()
	pause_menu.resume_requested.connect(_resume_play)
	pause_menu.title_requested.connect(_return_to_title)
	var pause_layer := CanvasLayer.new()
	pause_layer.name = "PauseLayer"
	pause_layer.layer = hud.layer + 1
	add_child(pause_layer)
	pause_layer.add_child(pause_menu)
	player.pulse_refused.connect(hud.pulse_empty)
	hud.health = player.health
	hud.max_health = player.MAX_HEALTH
	apply_layer()


## Override: build floors, walls, lights and props. Bodies use collision
## layer bit 1 (Present), bit 2 (Memory) or 3 (both).
func build_room() -> void:
	pass


## Picks up enemies, interactables and triggers added to the room (also
## call it for anything spawned later).
func register(node: Node) -> void:
	if node is PatrolHound and not hounds.has(node):
		hounds.append(node)
	if node.has_method("is_hittable") and node.has_method("take_hit") and not enemies.has(node):
		enemies.append(node)
		node.setup(self)
		node.z_index = 1
		if node.is_inside_tree():
			_shadow_enemy.call_deferred(node)
	elif node is SliceInteractable and not interactables.has(node):
		interactables.append(node)
	elif node is SliceTrigger and not triggers.has(node):
		triggers.append(node)


## Floor contact shadow under a body (characters sit in the room).
func attach_shadow(body: CollisionObject2D, width: float, half_height: float) -> ContactShadow:
	var shadow := ContactShadow.new()
	shadow.name = "ContactShadow"
	body.add_child(shadow)
	shadow.setup(body, width, half_height)
	return shadow


func _shadow_enemy(enemy: Node) -> void:
	if is_instance_valid(enemy) and enemy.get_node_or_null("ContactShadow") == null:
		attach_shadow(enemy, enemy.body_size.x * 0.8, enemy.body_size.y / 2.0)


func configure_input() -> void:
	var bindings := {"move_left":[KEY_A,KEY_LEFT],"move_right":[KEY_D,KEY_RIGHT],"move_down":[KEY_S,KEY_DOWN],"jump":[KEY_SPACE],"interact":[KEY_E],"switch_layer":[KEY_Q],"attack":[KEY_J],"dodge":[KEY_SHIFT],"push":[KEY_K],"pulse":[KEY_L],"pause":[KEY_ESCAPE]}
	for action: String in bindings:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action)
		for key: Key in bindings[action]:
			var event := InputEventKey.new()
			event.physical_keycode = key
			InputMap.action_add_event(action, event)


## Solid rectangle on [param layer_bits] (1 Present, 2 Memory, 3 both).
func add_solid(rect: Rect2, layer_bits: int = 3) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.position = rect.position
	body.collision_layer = layer_bits
	body.collision_mask = 0
	body.set_meta("rect", rect)
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = rect.size
	shape.shape = box
	shape.position = rect.size / 2.0
	body.add_child(shape)
	add_child(body)
	return body


func _physics_process(delta: float) -> void:
	if death_timer >= 0.0:
		death_timer = maxf(0.0, death_timer - delta)
		# A death during a door wipe waits for its reveal. Only one wipe owns the screen.
		if death_timer == 0.0 and not room_wipe_active:
			death_timer = -1.0
			play_room_wipe(respawn)
	if gameplay_frozen:
		# Includes projectiles added later in the callback that caused the hit.
		_freeze_gameplay_callbacks()
		_update_hud()
		return
	elapsed += delta
	cooldown_remaining = maxf(0.0, cooldown_remaining - delta)
	if player.position.y > kill_y and player.health > 0:
		player.invulnerability = 0
		player.cancel_dodge()
		player.release_pin()
		player.take_damage(player.health)
	var interact_down := Input.is_action_pressed("interact")
	var switch_down := Input.is_action_pressed("switch_layer")
	var attack_down := Input.is_action_pressed("attack")
	var dodge_down := Input.is_action_pressed("dodge")
	var push_down := Input.is_action_pressed("push")
	var pulse_down := Input.is_action_pressed("pulse")
	var interact_pressed := interact_down and not last_interact or pending_actions.has(&"interact")
	var switch_pressed := switch_down and not last_switch or pending_actions.has(&"switch_layer")
	var attack_pressed := attack_down and not last_attack or pending_actions.has(&"attack")
	var dodge_pressed := dodge_down and not last_dodge or pending_actions.has(&"dodge")
	var push_pressed := push_down and not last_push or pending_actions.has(&"push")
	var pulse_pressed := pulse_down and not last_pulse or pending_actions.has(&"pulse")
	var attack_direction: float = pending_actions.get(&"attack", 0.0)
	var dodge_direction: float = pending_actions.get(&"dodge", 0.0)
	var push_direction: float = pending_actions.get(&"push", 0.0)
	var pulse_direction: float = pending_actions.get(&"pulse", 0.0)
	pending_actions.clear()
	last_interact = interact_down
	last_switch = switch_down
	last_attack = attack_down
	last_dodge = dodge_down
	last_push = push_down
	last_pulse = pulse_down
	# One discrete action per frame, same priority as the opening.
	if interact_pressed and interact():
		pass
	elif switch_pressed:
		try_switch_layer()
	elif dodge_pressed:
		player.request_dodge(dodge_direction)
	elif push_pressed:
		player.request_push(push_direction)
	elif pulse_pressed:
		player.request_pulse(pulse_direction)
	elif attack_pressed:
		# Down + attack in the air is the plunge; otherwise a strike.
		if not (Input.is_action_pressed("move_down") and player.request_plunge()):
			player.request_attack(attack_direction)
	resolve_player_attack()
	_check_encounter_cleared()
	var body := player.hurt_rect()
	for trigger in triggers:
		if is_instance_valid(trigger):
			trigger.test(body, current_layer)
			if room_wipe_active:
				break
	_update_hud()


func play_room_wipe(at_black: Callable, cover := true) -> void:
	if room_wipe_active:
		return
	room_wipe_active = true
	_set_gameplay_frozen(true)
	# Room timers and bound tweens (power pulses, moving platforms) also
	# stop. The HUD and hit-stop clock already process while the tree pauses.
	var tree := get_tree()
	_wipe_owns_pause = not tree.paused
	tree.paused = true
	pending_actions.clear()
	var jump_input := player.is_processing_unhandled_input()
	player.set_process_unhandled_input(false)
	if cover:
		await _advance_wipe(0.0, room_wipe_cover)
	if is_inside_tree():
		hud.wipe = 1.0
		at_black.call()
		if is_inside_tree():
			_freeze_gameplay_callbacks()
			await _advance_wipe(1.0, room_wipe_reveal)
	hud.wipe = 0.0
	player.set_process_unhandled_input(jump_input)
	player.previous_jump = Input.is_action_pressed("jump")
	_sync_action_buttons()
	room_wipe_active = false
	if _wipe_owns_pause and is_inside_tree():
		tree.paused = false
	_wipe_owns_pause = false
	_set_gameplay_frozen(_hit_stop_active)


func _exit_tree() -> void:
	if _wipe_owns_pause:
		get_tree().paused = false


func _enter_tree() -> void:
	# PixelDisplay reparents the live scene on startup, including --start.
	if _wipe_owns_pause:
		get_tree().paused = true


func _advance_wipe(start: float, duration: float) -> void:
	var elapsed_seconds := 0.0
	hud.wipe = start
	while elapsed_seconds < duration:
		await get_tree().process_frame
		if not is_inside_tree():
			return
		var delta := get_process_delta_time()
		# The world's physics callback normally counts down to the death wipe.
		# While it is paused a pending death can still become due.
		if death_timer >= 0.0:
			death_timer = maxf(0.0, death_timer - delta)
		elapsed_seconds += delta / Engine.time_scale
		hud.wipe = start + minf(elapsed_seconds / duration, 1.0)


func _on_hit_stop_changed(frozen: bool) -> void:
	_hit_stop_active = frozen
	_set_gameplay_frozen(room_wipe_active or frozen)


func _set_gameplay_frozen(frozen: bool) -> void:
	gameplay_frozen = frozen
	if frozen:
		_freeze_gameplay_callbacks()
	else:
		for node in _frozen_callbacks:
			if is_instance_valid(node):
				node.set_physics_process(true)
		_frozen_callbacks.clear()


func _freeze_gameplay_callbacks() -> void:
	# Gameplay actors and rooms are direct children. Their visuals are owner-stepped.
	# Disable callbacks only: process_mode would also remove body collisions.
	for node in get_children():
		if node == fx or node == camera or node is EffectSprite or node is AmberLamp or node is FlickerSprite or node is ArgusCamera:
			continue
		if node is AnimatableBody2D:
			# sync_to_physics may still have a move queued by an earlier room
			# callback this tick. Stopping callbacks alone lets that move commit
			# after the rider freezes. Replace the pending target with the held
			# scene pose so platform and rider stop on the same contact frame.
			PhysicsServer2D.body_set_state(node.get_rid(),PhysicsServer2D.BODY_STATE_TRANSFORM,node.global_transform)
		if node.is_physics_processing():
			_frozen_callbacks.append(node)
			node.set_physics_process(false)


func _unhandled_input(event: InputEvent) -> void:
	if room_wipe_active:
		return
	if event.is_action_pressed("pause") and not get_tree().paused:
		_pause_play()
		pause_menu.open()
		pause_menu.set_checkpoint_status(checkpoint_status())
		get_viewport().set_input_as_handled()
		return
	if player == null or player.health <= 0:
		return
	for action: StringName in [&"interact", &"switch_layer", &"dodge", &"push", &"pulse", &"attack"]:
		if event.is_action_pressed(action):
			if action == &"attack" and not player.air_moves_enabled and (not player.is_on_floor() or player.head_slide != 0):
				return
			if not pending_actions.has(action):
				var axis := Input.get_axis("move_left", "move_right")
				# Keep the direction at the press, even if released before physics.
				pending_actions[action] = axis if axis != 0 else float(player.facing)
			get_viewport().set_input_as_handled()


## Reading cards freeze the world until E or Esc.
func open_card(title: String, body: String) -> void:
	hud.show_card(title, body)
	if testing:
		return
	paused_by_card = true
	_pause_play()


func _pause_play() -> void:
	pending_actions.clear()
	player.synchronize_input()
	get_tree().paused = true


func _on_card_closed() -> void:
	if not paused_by_card:
		return
	paused_by_card = false
	_resume_play()


func _resume_play() -> void:
	get_tree().paused = false
	_sync_action_buttons()
	player.synchronize_input()


func _return_to_title() -> void:
	var tree := get_tree()
	var from_pause := pause_menu.visible
	if from_pause:
		pause_menu.close()
	var path := String(ProjectSettings.get_setting("application/run/main_scene"))
	var error: Error = get_node("/root/PixelDisplay").change_scene_from(self, path)
	if error == OK:
		tree.paused = false
	elif from_pause:
		pause_menu.open()
		pause_menu.show_status(tr("Could not return to the title."))


func checkpoint_status() -> String:
	return ""


func _sync_action_buttons() -> void:
	last_interact = Input.is_action_pressed("interact")
	last_switch = Input.is_action_pressed("switch_layer")
	last_attack = Input.is_action_pressed("attack")
	last_dodge = Input.is_action_pressed("dodge")
	last_push = Input.is_action_pressed("push")
	last_pulse = Input.is_action_pressed("pulse")


func nearest_interactable() -> SliceInteractable:
	if not player.can_act() or player.combo_step > 0:
		return null
	var best: SliceInteractable = null
	var best_d := INF
	for item in interactables:
		if not is_instance_valid(item) or not item.usable_from(player.global_position, current_layer):
			continue
		var d := item.global_position.distance_squared_to(player.global_position)
		if d < best_d and has_clear_line(player.global_position, item.global_position, current_layer):
			best = item
			best_d = d
	return best


func interact() -> bool:
	var item := nearest_interactable()
	if item == null:
		return false
	item.used.emit(item)
	return true


func try_switch_layer() -> bool:
	var reason: StringName = &""
	var blocking: Array[Rect2] = []
	if player.health <= 0 or death_timer >= 0.0:
		reason = &"SWITCH_UNAVAILABLE"
	elif not anchor_acquired:
		reason = &"ANCHOR_REQUIRED"
	elif cooldown_remaining > 0.0:
		reason = &"ANCHOR_COOLING"
	var lift := 0.0
	if reason == &"":
		blocking = destination_blockers(1 - current_layer)
		if not blocking.is_empty():
			# A floor just under the feet is a landing, not an obstruction;
			# an enemy's body never is (nobody stands on a head).
			lift = step_up_clearance(1 - current_layer) if blocking_enemies(1 - current_layer).is_empty() else -1.0
			if lift < 0.0:
				reason = &"DESTINATION_BLOCKED"
	if reason != &"":
		if reason == &"DESTINATION_BLOCKED":
			refusal.show_rects(blocking)
			hud.pulse_refusal()
		switch_rejected.emit(reason)
		return false
	# Snapshot the old layer before anything changes on screen.
	seam.begin(get_viewport().get_canvas_transform() * player.global_position)
	current_layer = 1 - current_layer
	if lift > 0.0:
		player.position.y -= lift
		player.velocity.y = minf(player.velocity.y, 0.0)
		player.reset_physics_interpolation()
	player.collision_mask = body_mask(current_layer)
	player.current_layer = current_layer
	player.cancel_attack()
	player.cancel_push()
	player.cancel_pulse()
	player.release_pin()
	cooldown_remaining = switch_cooldown
	apply_layer()
	layer_changed.emit(current_layer)
	return true


## Smallest upward lift (<= switch_step_up) that clears Elias's body on
## [param target], or -1 when no lift within the limit clears it.
func step_up_clearance(target: int) -> float:
	var lift := 2.0
	while lift <= switch_step_up:
		if destination_blockers(target, Vector2(0, -lift)).is_empty():
			return lift
		lift += 2.0
	return -1.0


## Rectangles of solids on [param target] that Elias's body would occupy
## (shifted by [param offset]). Enemy bodies count: switching into one is
## refused and its body box is outlined (2026-10-28).
func destination_blockers(target: int, offset := Vector2.ZERO) -> Array[Rect2]:
	var found: Array[Rect2] = []
	for body in _bodies_at_destination(body_mask(target), offset):
		if body is Node and body.has_meta("rect"):
			found.append(body.get_meta("rect"))
		elif body is Node and body.has_method("hurtbox"):
			found.append(body.hurtbox())
		elif body is Node2D:
			found.append(Rect2(body.global_position - Vector2(24, 24), Vector2(48, 48)))
	return found


## Live enemy bodies on [param target] that Elias's body would occupy.
func blocking_enemies(target: int) -> Array[Node]:
	var found: Array[Node] = []
	for body in _bodies_at_destination(EnemyBody.layer_bit(target)):
		if body is Node:
			found.append(body)
	return found


## Colliders on [param mask] overlapping Elias's body shape moved by
## [param offset].
func _bodies_at_destination(mask: int, offset := Vector2.ZERO) -> Array[Object]:
	var found: Array[Object] = []
	var collider: CollisionShape2D = player.get_node("BodyShape")
	var probe := collider.shape.duplicate() as RectangleShape2D
	# Touching a floor is not penetration.
	probe.size -= Vector2(0.04, 0.04)
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = probe
	query.transform = collider.global_transform.translated(offset)
	query.collision_mask = mask
	query.exclude = [player.get_rid()]
	query.margin = 0.0
	for hit in get_world_2d().direct_space_state.intersect_shape(query, 8):
		if hit.collider is Node and hit.collider.has_meta("one_way_stair"):
			var span: Vector2=hit.collider.get_meta("stair_span")
			var heights: Vector2=hit.collider.get_meta("stair_heights")
			var ratio := clampf((player.global_position.x+offset.x-span.x)/(span.y-span.x),0,1)
			var stair_y := lerpf(heights.x,heights.y,ratio)
			if player.hurt_rect().end.y+offset.y>stair_y+5:
				continue
		found.append(hit.collider)
	return found


## Elias's collision mask in [param layer]: its solids and its enemy bodies.
func body_mask(layer: int) -> int:
	return (1 << layer) | EnemyBody.layer_bit(layer)


## Room x range an enemy spawned at [param at] hunts in and never leaves.
## The sandbox is one room; the slice overrides this per SliceLayout room.
func chase_span(_at: Vector2) -> Vector2:
	return Vector2(bounds.position.x, bounds.end.x)


## Shows the active layer's art and lights, sets its ambient.
func apply_layer() -> void:
	ambient.color = present_ambient if current_layer == 0 else memory_ambient
	if is_instance_valid(fx):
		if fx.visible_layer != current_layer and is_instance_valid(camera):
			camera.trauma = 0.0
			camera.offset = Vector2.ZERO
		fx.show_layer(current_layer)
	for node in get_tree().get_nodes_in_group(&"present_only"):
		if is_ancestor_of(node): node.visible = current_layer == 0
	for node in get_tree().get_nodes_in_group(&"memory_only"):
		if is_ancestor_of(node): node.visible = current_layer == 1
	for enemy in enemies:
		if is_instance_valid(enemy) and enemy.has_method("refresh_visibility"):
			enemy.refresh_visibility()
	for hound in hounds:
		if is_instance_valid(hound): hound.visible = hound.layer_id == current_layer and hound.state != PatrolHound.State.GONE


## Strike/push boxes from the manifest's hit points, in world space.
func strike_box() -> Rect2:
	var scale_px: float = player.visual.art_scale if player.visual else 1.0
	var point := player.active_hit_point() * scale_px
	var feet := player.global_position + Vector2(0, player.body_size.y / 2.0)
	var reach := (absf(point.x) + strike_pad.x * scale_px)
	var top := feet.y + point.y - strike_pad.y * scale_px
	var bottom := minf(feet.y, feet.y + point.y + strike_pad.y * scale_px * 1.6)
	var near := player.global_position.x - player.facing * player.body_size.x * 0.25
	var far := player.global_position.x + player.facing * reach
	return Rect2(Vector2(minf(near, far), top), Vector2(absf(far - near), bottom - top))


func resolve_player_attack() -> void:
	if (not player.attack_active() and not player.push_active()) or player.health <= 0:
		return
	var box := strike_box()
	var bounced := false
	for enemy in enemies:
		if not is_instance_valid(enemy) or not enemy.is_hittable() or enemy.layer_id != current_layer:
			continue
		var hurt: Rect2 = enemy.hurtbox()
		if player.hit_targets.has(enemy.get_instance_id()) or not box.intersects(hurt):
			continue
		if not has_clear_line(player.global_position, hurt.get_center(), current_layer):
			continue
		player.hit_targets.append(enemy.get_instance_id())
		var contact := strike_contact(hurt)
		if player.push_active():
			bounced = _resolve_push(enemy, contact) or bounced
			continue
		var step := clampi(player.combo_step, 1, 3) - 1
		var weak: bool = enemy.weak_point_open()
		var landed: bool = enemy.take_hit(player.strike_damage_now(), player.global_position)
		if not landed:
			# Armour: a dull clank, white sparks, a little push-back on Elias.
			fx.hit_stop(blocked_hit_stop_ticks)
			fx.sparks(contact, Vector2(-player.facing, -0.6), 0.6)
			player.recoil_from_block()
			shake(0.12)
			continue
		var killed: bool = enemy.health <= 0
		var stop: int = hit_stop_ticks[step] + (weak_hit_stop_bonus if weak else 0)
		fx.hit_stop(kill_hit_stop_ticks if killed else stop)
		fx.sparks(contact, Vector2(player.facing, -0.4), strike_spark_strength[step] + (weak_spark_bonus if weak else 0.0))
		if killed or step == 2:
			fx.debris(contact, Vector2(player.facing, 0), 1.2 if killed else 0.8)
		shake(hit_trauma[step] + (0.25 if killed else 0.0))
		_first_weak_hit(weak)
	# A push that bounced off ends once this tick's targets are resolved.
	if bounced:
		player.cancel_push()


## What a push did (quick spec hound-interaction-pass G7, G10-G12). Off a
## shield or a sleeping body it bounces like a strike off armour; against a
## weak-point window it moves nothing and gets no hit-stop, so it reads as
## not having pushed; a push that breaks a Scout gets the kill feel. True
## when it bounced.
func _resolve_push(enemy: Node, contact: Vector2) -> bool:
	var result: StringName = enemy.stagger(player.global_position)
	match result:
		&"block":
			fx.hit_stop(blocked_hit_stop_ticks)
			fx.sparks(contact, Vector2(-player.facing, -0.6), 0.6)
			player.recoil_from_block()
			shake(0.12)
			return true
		&"brace":
			fx.dust(contact, brace_dust)
		&"stagger":
			if enemy.health <= 0:
				fx.hit_stop(kill_hit_stop_ticks)
				fx.debris(contact, Vector2(player.facing, 0), 1.2)
				shake(0.15 + 0.25)
			else:
				fx.hit_stop(push_hit_stop_ticks)
				fx.dust(contact, 0.6)
				shake(0.15)
	return false


## Elias threw a pinning hound off with K: a short hit-stop and sparks where
## it was thrown from (quick spec hound-interaction-pass G3).
func pin_broken(at: Vector2, direction: Vector2) -> void:
	fx.hit_stop(pin_break_hit_stop_ticks)
	fx.sparks(at, direction, pin_break_spark)


## The first weak-point hit of the session gets a short slow motion.
func _first_weak_hit(weak: bool) -> void:
	if weak and not first_weak_hit_done:
		first_weak_hit_done = true
		fx.slow_motion(first_weak_hit_slow_motion, first_weak_hit_time_scale)


## Box of a plunge that struck at [param feet]: plunge_reach to each side and
## above the feet, and a little below them (into a head he lands on).
func plunge_box(feet: Vector2) -> Rect2:
	var reach := player.plunge_reach
	return Rect2(feet.x - reach.x, feet.y - reach.y, reach.x * 2.0, reach.y + PLUNGE_FEET_PAD)


## The plunge landed on the floor or on a head (quick spec plunge-and-pulse
## P1, P3): every enemy in its box takes one hit through take_hit, so
## armour, weak points and sleep answer as they do to a strike; a blocked
## hit only clanks (Elias lands or bounces regardless).
func _on_plunge_struck(feet: Vector2) -> void:
	if player.health <= 0:
		return
	var box := plunge_box(feet)
	for enemy in enemies:
		if not is_instance_valid(enemy) or not enemy.is_hittable() or enemy.layer_id != current_layer:
			continue
		var hurt: Rect2 = enemy.hurtbox()
		if not box.intersects(hurt) or not has_clear_line(feet + Vector2(0, -8), hurt.get_center(), current_layer):
			continue
		var contact := Vector2(clampf(feet.x, hurt.position.x + 4.0, hurt.end.x - 4.0), clampf(feet.y - 12.0, hurt.position.y + 4.0, hurt.end.y - 4.0))
		var side := signf(hurt.get_center().x - feet.x)
		if side == 0.0: side = float(player.facing)
		var weak: bool = enemy.weak_point_open()
		if not enemy.take_hit(player.plunge_damage, feet):
			fx.hit_stop(blocked_hit_stop_ticks)
			fx.sparks(contact, Vector2(-side, -0.6), 0.6)
			shake(0.12)
			continue
		var killed: bool = enemy.health <= 0
		fx.hit_stop(kill_hit_stop_ticks if killed else plunge_hit_stop_ticks + (weak_hit_stop_bonus if weak else 0))
		fx.sparks(contact, Vector2(side, -0.6), 1.4)
		fx.debris(contact, Vector2(side, 0), 1.2 if killed else 0.8)
		shake(plunge_trauma + (0.25 if killed else 0.0))
		_first_weak_hit(weak)


## The pulse's fire tick (P2): an enemy right under the bracer is hit at once;
## otherwise a bolt leaves toward the auto-aim's target, or straight ahead.
func _on_pulse_fired(muzzle: Vector2) -> void:
	var side := player.facing
	var close := pulse_point_blank(muzzle)
	if close != null:
		var hurt: Rect2 = close.hurtbox()
		pulse_hit(close, Vector2(clampf(muzzle.x, hurt.position.x + 4.0, hurt.end.x - 4.0), hurt.position.y + 4.0), side)
		return
	var bolt := PulseBolt.new()
	bolt.world = self
	bolt.layer_id = current_layer
	bolt.position = muzzle
	bolt.velocity = pulse_direction(muzzle) * player.pulse_speed
	bolt.life = player.pulse_life
	bolt.side = side
	bolt.art = player.visual.manifest.projectiles.get("pulse_bolt", {}) if player.visual and player.visual.manifest else {}
	add_child(bolt)


## Awake enemies a pulse may aim at: hittable, in this layer, not asleep.
func _pulse_candidates() -> Array[Node]:
	var found: Array[Node] = []
	for enemy in enemies:
		if is_instance_valid(enemy) and enemy.is_hittable() and enemy.layer_id == current_layer and enemy.action_state() != &"dormant":
			found.append(enemy)
	return found


## Auto-aim (P2): toward the centre of the nearest awake enemy ahead of Elias,
## within the bolt's range, inside the aim cone and in clear sight; straight
## ahead when there is none.
func pulse_direction(muzzle: Vector2) -> Vector2:
	var forward := float(player.facing)
	var reach := player.pulse_speed * player.pulse_life
	var best := Vector2.ZERO
	var best_distance := INF
	for enemy in _pulse_candidates():
		var centre: Vector2 = enemy.hurtbox().get_center()
		var to := centre - muzzle
		if (centre.x - player.global_position.x) * forward <= 0.0 or to.x * forward <= 0.0 or to.length() > reach:
			continue
		var angle := rad_to_deg(atan2(to.y, absf(to.x)))
		if angle > player.pulse_aim_down or angle < -player.pulse_aim_up:
			continue
		if to.length() < best_distance and has_clear_line(muzzle, centre, current_layer):
			best = to
			best_distance = to.length()
	return best.normalized() if best_distance < INF else Vector2(forward, 0)


## An awake enemy so close that it stands under the bracer (between Elias and
## the muzzle): the bolt cannot fly down onto it, so it is hit at once.
func pulse_point_blank(muzzle: Vector2) -> Node:
	var near := minf(player.global_position.x, muzzle.x)
	var far := maxf(player.global_position.x, muzzle.x)
	var feet := player.global_position.y + player.body_size.y / 2.0
	var best: Node = null
	var best_distance := INF
	for enemy in _pulse_candidates():
		var hurt: Rect2 = enemy.hurtbox()
		var distance := absf(hurt.get_center().x - player.global_position.x)
		var under := hurt.position.y > muzzle.y and hurt.position.y < feet
		if hurt.end.x >= near and hurt.position.x <= far and under and distance < best_distance:
			best = enemy
			best_distance = distance
	return best


## First enemy (awake or asleep) whose body holds [param at] in [param layer].
func pulse_target_at(at: Vector2, layer: int) -> Node:
	for enemy in enemies:
		if is_instance_valid(enemy) and enemy.is_hittable() and enemy.layer_id == layer and enemy.hurtbox().has_point(at):
			return enemy
	return null


## A pulse bolt reached [param enemy] at [param at], shot from side
## [param side] (P3): one hit through take_hit; off a shield or a sleeping
## body it only sparks white.
func pulse_hit(enemy: Node, at: Vector2, side: int) -> void:
	var weak: bool = enemy.weak_point_open()
	if not enemy.take_hit(player.pulse_damage, at - Vector2(side * 64.0, 0)):
		fx.sparks(at, Vector2(-side, -0.6), 0.6)
		return
	var killed: bool = enemy.health <= 0
	fx.hit_stop(kill_hit_stop_ticks if killed else pulse_hit_stop_ticks + (weak_hit_stop_bonus if weak else 0))
	fx.sparks(at, Vector2(side, -0.4), pulse_spark)
	fx.flash_light(at, PULSE_CYAN, 1.2, 0.06, 0.4)
	if killed:
		fx.debris(at, Vector2(side, 0), 1.2)
	shake(pulse_trauma + (0.25 if killed else 0.0))
	_first_weak_hit(weak)


## A bolt that hit a wall or ran out: a cyan blink where it ended.
func pulse_fizzle(at: Vector2) -> void:
	fx.flash_light(at, PULSE_CYAN, 0.6, 0.06, 0.3)


## World point where the active strike meets [param hurt]: the manifest's
## hit point for this strike, pulled inside the target's box.
func strike_contact(hurt: Rect2) -> Vector2:
	var scale_px: float = player.visual.art_scale if player.visual else 1.0
	var point := player.active_hit_point() * scale_px
	var feet := player.global_position + Vector2(0, player.body_size.y / 2.0)
	var blade := feet + Vector2(point.x * player.facing, point.y)
	var inner := hurt.grow(-4.0)
	return Vector2(clampf(blade.x, inner.position.x, inner.end.x), clampf(blade.y, inner.position.y, inner.end.y))


## Ray between two points on [param layer]; true when no solid is in the way.
## A Scout's smoke canister at [param at] (blocks sight for [param seconds]).
func add_smoke(at: Vector2, radius: float, seconds: float, source_layer := -1) -> SmokeCloud:
	var cloud := SmokeCloud.new()
	cloud.layer_id = current_layer if source_layer < 0 else source_layer
	cloud.add_to_group(&"present_only" if cloud.layer_id == 0 else &"memory_only")
	cloud.visible = cloud.layer_id == current_layer
	cloud.position = at
	cloud.radius = radius
	cloud.seconds = seconds
	add_child(cloud)
	return cloud


## An Arc hound's death field (hurts and paralyses for [param seconds]).
func add_arc_field(at: Vector2, radius: float, seconds: float, damage: int, paralyse: float, layer: int) -> ArcField:
	var field := ArcField.new()
	field.world = self
	field.position = at
	field.radius = radius
	field.seconds = seconds
	field.damage = damage
	field.paralyse = paralyse
	field.layer_id = layer
	field.add_to_group(&"present_only" if layer == 0 else &"memory_only")
	field.visible = layer == current_layer
	add_child(field)
	return field


## Enemy bodies (a Bulwark is solid) never block sight; smoke does.
func has_clear_line(from: Vector2, to: Vector2, layer: int) -> bool:
	for cloud in get_children():
		if cloud is SmokeCloud and cloud.layer_id == layer and cloud.blocks(from, to):
			return false
	var ray := PhysicsRayQueryParameters2D.create(from, to, 1 << layer)
	var ignored: Array[RID] = [player.get_rid()]
	for enemy in enemies:
		if is_instance_valid(enemy) and enemy is CollisionObject2D:
			ignored.append(enemy.get_rid())
	ray.exclude = ignored
	return get_world_2d().direct_space_state.intersect_ray(ray).is_empty()


## Melee tell slot (GDD C1 rule 10): one attacker at a time.
func claim_melee_slot(enemy: Node) -> bool:
	_validate_melee_slot()
	if melee_slot == null or not is_instance_valid(melee_slot) or melee_slot == enemy:
		melee_slot = enemy
		return true
	return false


func release_melee_slot(enemy: Node) -> void:
	if melee_slot == enemy:
		melee_slot = null


## True when no enemy holds the melee slot (a waiting hound closes in).
func melee_slot_free() -> bool:
	_validate_melee_slot()
	return melee_slot == null or not is_instance_valid(melee_slot)


func _validate_melee_slot() -> void:
	if not is_instance_valid(melee_slot):
		melee_slot=null
	elif melee_slot.has_method("action_state") and (melee_slot.get("layer_id")!=current_layer or not melee_slot.action_state() in [&"tell",&"attack",&"bash",&"pin"]):
		melee_slot=null


func shake(amount: float, source_layer := -1) -> void:
	if source_layer >= 0 and source_layer != current_layer:
		return
	if is_instance_valid(camera) and not reduced_motion:
		camera.add_trauma(amount)


func dust(at: Vector2, strength: float = 1.0) -> void:
	fx.dust(at, strength)


func impact(at: Vector2, direction: Vector2, strength: float = 1.0) -> void:
	fx.sparks(at, direction, strength)
	shake(0.3 * strength)


## Explosion from a dead machine's overload: VFX from its manifest, blast
## damage to Elias (it knocks him down: GDD C2, quick spec
## hound-interaction-pass G6) and other enemies in radius, light, sparks,
## debris, shake.
func hound_exploded(source: Node, at: Vector2, radius: float, damage: int) -> void:
	var effect: Dictionary = source.manifest.effects.get("explode", {}) if source.get("manifest") else {}
	if effect.is_empty() and not hounds.is_empty():
		effect = hounds[0].manifest.effects.get("explode", {})
	if not effect.is_empty():
		var sprite := EffectSprite.new()
		sprite.setup(effect)
		sprite.position = at
		sprite.z_index = 15
		sprite.add_to_group(&"present_only" if source.layer_id == 0 else &"memory_only")
		add_child(sprite)
		sprite.visible = source.layer_id == current_layer
	fx.in_layer(source.layer_id,func() -> void:
		fx.flash_light(at + Vector2(0, -20), Color("e8a23a"), 2.4, 0.45, 1.1)
		fx.sparks(at + Vector2(0, -10), Vector2.UP, 1.8)
		fx.debris(at + Vector2(0, -10), Vector2.UP, 1.6))
	if source.layer_id != current_layer:
		return
	fx.hit_stop(4)
	shake(explosion_trauma)
	if player.hurt_rect().grow(radius).has_point(at):
		player.knockdown(damage, at)
	for enemy in enemies:
		if enemy != source and is_instance_valid(enemy) and enemy.layer_id == source.layer_id and enemy.is_hittable() and enemy.hurtbox().grow(radius).has_point(at):
			enemy.take_hit(damage, at)


## Makes [param id] the encounter a death restarts (unless already cleared).
func enter_encounter(id: StringName) -> void:
	active_encounter = &"" if cleared_encounters.has(id) else id


func _check_encounter_cleared() -> void:
	if active_encounter == &"":
		return
	for enemy in enemies:
		if is_instance_valid(enemy) and enemy.get("encounter") == active_encounter and enemy.action_state() != &"gone":
			return
	cleared_encounters[active_encounter] = true
	active_encounter = &""
	progress_changed.emit()


## A shallow fall costs one pip and returns Elias to the bank he came from.
func soft_respawn(safe_at: Vector2) -> void:
	if player.health <= 0:
		return
	player.health -= 1
	player.health_changed.emit(player.health)
	if player.health == 0:
		player.release_pin()
		player.died.emit()
		return
	_place_player(safe_at)


## Records checkpoint progress for room scripts and HUD listeners.
func set_checkpoint(id: StringName, at: Vector2) -> void:
	if checkpoint_id == id:
		return
	checkpoint_id = id
	checkpoint_position = at
	checkpoint_reached.emit(id)


func reach_checkpoint(id: StringName) -> void:
	set_checkpoint(id, checkpoint_positions[id])


func _place_player(at: Vector2) -> void:
	player.release_pin()
	player.position = at
	player.velocity = Vector2.ZERO
	player.cancel_attack()
	player.cancel_dodge()
	player.cancel_push()
	player.cancel_plunge()
	player.cancel_pulse()
	player.end_reaction()
	player.hurt_remaining = 0
	player.recoil_remaining = 0
	player.head_slide = 0
	player.air_apex_y = at.y
	player.synchronize_input()
	player.reset_physics_interpolation()
	if player.visual: player.visual.play(&"idle", true)


func respawn() -> void:
	death_timer = -1.0
	hud.clear_head()
	var previous_layer := current_layer
	current_layer = 0
	player.current_layer = 0
	player.collision_mask = body_mask(0)
	_place_player(checkpoint_position)
	player.health = player.MAX_HEALTH
	player.invulnerability = 1.0
	player.refill_pulse()
	pending_actions.clear()
	cooldown_remaining = 0
	melee_slot = null
	# Worlds without rooms still use their active encounter checkpoint.
	for enemy in enemies:
		if is_instance_valid(enemy) and active_encounter != &"" and enemy.get("encounter") == active_encounter:
			enemy.reset_enemy()
	apply_layer()
	if previous_layer != current_layer:
		layer_changed.emit(current_layer)
	hud.health = player.health
	hud.fade_target = 0.0
	_update_hud()
	camera.snap_to_target()
	respawned.emit(checkpoint_id)


func _on_player_event(event: Dictionary) -> void:
	var feet := player.global_position + Vector2(0, player.body_size.y / 2.0)
	match event.type:
		&"footstep":
			fx.dust(feet + Vector2(-player.facing * 6, 0), 0.3)
		&"camera_shake":
			if float(event.get("amount", 0)) > 0: shake(0.18 * float(event.amount))
		&"land_impact":
			fx.dust(feet, 1.4)
		&"vfx_replaced":
			_replace_vfx(event.clip, feet)


## Physical stand-ins for Elias's stylised ring and wave VFX strips.
func _replace_vfx(clip: StringName, feet: Vector2) -> void:
	match clip:
		&"double_jump":
			var effect: Dictionary = player.visual.manifest.effects.get("double_jump_cloud", {})
			if not effect.is_empty():
				var cloud := FeelFx.StripFx.new()
				cloud.setup(effect, false, player.facing < 0, false)
				fx.add_child(cloud)
				# D2's source foot boundary is y158; its baked lift is 1 px.
				cloud.global_position = player.visual.global_position + Vector2(0, -player.visual.art_scale)
		&"heavy_land":
			fx.ground_plume(feet, 1.0)
		&"plunge_land":
			fx.ground_plume(feet, 1.6)
			fx.dust(feet, 1.2)
			fx.debris(feet, Vector2.UP, 1.0)
		&"push", &"pin_break":
			var ahead := player.facing * player.body_size.x * 0.6
			fx.gust(feet + Vector2(ahead, 0), feet + Vector2(ahead, -player.body_size.y * 0.5), Vector2(player.facing, 0))


func _on_player_landed(drop: float) -> void:
	if drop > player.body_size.y * 0.5:
		fx.dust(player.global_position + Vector2(0, player.body_size.y / 2.0), clampf(drop / (player.body_size.y * 2.0), 0.4, 1.2))


func _update_hud() -> void:
	hud.anchor_owned = anchor_acquired
	hud.switch_ready = 1.0 - cooldown_remaining / maxf(switch_cooldown, 0.001)
	hud.pulse_shown = player.pulses
	hud.pulse_charges = player.pulse_left
	hud.pulse_max = player.pulse_charges
	hud.pulse_progress = player.pulse_recharge_progress()
	var next_focus := nearest_interactable()
	if _focus != next_focus and is_instance_valid(_focus):
		_focus.set_highlighted(false)
	_focus = next_focus


func _process(_delta: float) -> void:
	hud.head_anchor = player.global_position - Vector2(0, player.body_size.y / 2.0 + 36.0)
	hud.focus_prompt = ("[ E ]  " + _focus.prompt) if _focus else ""
	if _focus:
		_focus.set_highlighted(true)
		hud.focus_anchor = _focus.prompt_anchor()


## A manifest effect strip (frames left to right) played once on 60 Hz ticks.
class EffectSprite extends Sprite2D:
	var frame_ticks := PackedInt32Array()
	var frame_size := Vector2.ZERO
	var _tick := 0

	func setup(effect: Dictionary) -> void:
		texture = load(effect.texture)
		frame_ticks = effect.frame_ticks
		frame_size = effect.frame_size
		centered = false
		region_enabled = true
		offset = -effect.pivot
		var unshaded := CanvasItemMaterial.new()
		unshaded.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		material = unshaded
		_show(0)

	func _physics_process(_delta: float) -> void:
		_tick += 1
		var elapsed := 0
		for i in frame_ticks.size():
			if _tick < elapsed + frame_ticks[i]:
				_show(i)
				return
			elapsed += frame_ticks[i]
		queue_free()

	func _show(index: int) -> void:
		region_rect = Rect2(Vector2(index * frame_size.x, 0), frame_size)
