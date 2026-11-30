extends SceneTree
## Real R7 bridge / Elias hit-stop regression, including pause ownership.
## godot --headless --max-fps 60 --path game -s res://tests/moving_bridge_hitstop_checks.gd

const R7 = preload("res://slice/rooms/r7_hydraulics.gd")
const HIT_TICKS := 4
const HITS := 20
const LATE_HITS := 10
const TOTAL_HITS := HITS + 4 * (LATE_HITS + 1)
const POSITION_TOLERANCE := 0.1

class BridgeWorld extends SliceWorld:
	var room: SliceRoom

	func build_room() -> void:
		room = R7.new()
		add_child(room)
		room.setup(self, SliceBuilder.new(self), &"r7")

## Sample after gameplay on EVERY physics tick, independently of render FPS.
## A real one-tick jump must fail even if several ticks share a render frame.
class StepSampler extends Node:
	var driver: Object
	func _physics_process(delta: float) -> void: driver.sample_physics(delta)

class LateImpact extends Node:
	signal fired
	var driver: Object
	var armed:=false
	func _physics_process(_delta: float) -> void:
		if not armed: return
		armed=false
		driver.capture_late_pose()
		driver.world.fx.hit_stop(HIT_TICKS)
		fired.emit()

var world: BridgeWorld
var failures: Array[String] = []
var checks := 0
var sampler: StepSampler
var late_impact: LateImpact
var sample_enabled:=false
var previous_player:=Vector2.ZERO
var previous_bodies: Dictionary={}
var late_player:=Vector2.ZERO
var late_bodies: Dictionary={}
var freeze_samples:=0
var max_player_step:=0.0
var max_body_step:=0.0
var late_samples:=0
var injected:=false

func animated_bodies() -> Array:
	return [world.room.bridge,world.room.memory_bridge,world.room.gate,world.room.memory_gate]

func reset_sampler() -> void:
	previous_player=world.player.position
	previous_bodies.clear()
	for body: AnimatableBody2D in animated_bodies(): previous_bodies[body]=body.global_position

func capture_late_pose() -> void:
	late_player=world.player.position
	late_bodies.clear()
	for body: AnimatableBody2D in animated_bodies(): late_bodies[body]=body.global_position

func sample_physics(delta: float) -> void:
	if not sample_enabled or not is_instance_valid(world): return
	# Negative controls deliberately introduce a real fault. The same strict
	# sampler must reject it; these options are only read by this test script.
	if not injected and not late_bodies.is_empty() and world.gameplay_frozen:
		if OS.get_cmdline_user_args().has("--inject-player-jump"):
			world.player.position.y-=64
			injected=true
		elif OS.get_cmdline_user_args().has("--inject-platform-jump"):
			world.room.bridge.global_position.y-=64
			injected=true
	var step:=world.player.position.distance_to(previous_player)
	max_player_step=maxf(max_player_step,step)
	check(finite_player() and step<=R7.BRIDGE_SPEED*delta+2.0,"physics %d: rider has no single-tick teleport (%.3f px)" % [Engine.get_physics_frames(),step])
	previous_player=world.player.position
	for body: AnimatableBody2D in animated_bodies():
		var movement:=body.global_position.distance_to(previous_bodies[body])
		max_body_step=maxf(max_body_step,movement)
		# Doors have a different authored speed. All four bodies freeze together.
		var speed: float=R7.BRIDGE_SPEED if body==world.room.bridge or body==world.room.memory_bridge else R7.GATE_SPEED
		check(body.global_position.is_finite() and movement<=speed*delta+0.1,"physics %d: animated body has no single-tick teleport (%.3f px)" % [Engine.get_physics_frames(),movement])
		previous_bodies[body]=body.global_position
	if world.gameplay_frozen:
		freeze_samples+=1
		if not late_bodies.is_empty():
			late_samples+=1
			check(world.player.position.distance_to(late_player)<=POSITION_TOLERANCE,"late-physics impact holds rider at the contact pose")
			for body: AnimatableBody2D in animated_bodies():
				check(body.global_position.distance_to(late_bodies[body])<=POSITION_TOLERANCE,"late-physics impact cancels the animated body's queued move")


func _initialize() -> void:
	call_deferred("run")


func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures.append(label)
		print("FAIL: " + label)


func frames(count: int) -> void:
	for i in count:
		await physics_frame
		await process_frame


func finite_player() -> bool:
	return world.player.position.is_finite() and world.player.velocity.is_finite()


func run() -> void:
	print("MOVING BRIDGE HITSTOP: staging actual R7 room")
	world = BridgeWorld.new()
	world.testing = true
	world.spawn_point = Vector2((R7.BRIDGE.x + R7.BRIDGE.y) / 2.0, R7.F1 - 60)
	world.bounds = Rect2(15000, -800, 3500, 1800)
	root.add_child(world)
	world.player.position.y = R7.F1 - world.player.body_size.y / 2.0
	world.player.invulnerability = 1000.0
	world.fx.hit_stop_enabled = true
	# Deliberately disabled before the freeze: thaw must not wake it.
	world.room.arc.set_physics_process(false)
	await frames(5)
	check(world.player.is_on_floor(), "Elias settles on the real bridge")
	sampler=StepSampler.new()
	sampler.driver=self
	sampler.process_physics_priority=1000
	root.add_child(sampler)
	late_impact=LateImpact.new()
	late_impact.driver=self
	late_impact.process_physics_priority=10
	root.add_child(late_impact)
	reset_sampler()
	sample_enabled=true
	world.room.power_on = true
	world.room.to_bridge = true
	var bridge_start: Vector2 = world.room.bridge.position
	await frames(5)
	check(world.room.bridge.position.y < bridge_start.y and world.player.is_on_floor(), "the pressure bridge carries Elias while rising")
	print("MOVING BRIDGE HITSTOP: testing %d impacts" % HITS)
	for hit in HITS:
		await hit_on_bridge(hit)
		if not finite_player():
			# Stop at the first corrupted transform rather than flooding engine errors.
			break
	await test_late_impacts()
	await test_card_overlap()
	check(not world.room.arc.is_physics_processing(), "thaw preserves an actor disabled before hit-stop")
	check(world.player.is_physics_processing() and world.room.is_physics_processing(), "thaw restores active Elias and moving-room callbacks")
	check(is_equal_approx(Engine.time_scale, 1.0), "the global clock returns to normal")
	print("PHYSICS STEP AUDIT max_rider=%.3f max_body=%.3f late_hold_samples=%d" % [max_player_step,max_body_step,late_samples])
	sample_enabled=false
	sampler.queue_free()
	late_impact.queue_free()
	world.queue_free()
	await process_frame
	if failures.is_empty():
		print("MOVING BRIDGE HITSTOP CHECKS PASSED (%d; %d impacts)" % [checks, TOTAL_HITS])
		quit(0)
	else:
		print("MOVING BRIDGE HITSTOP CHECKS FAILED %d/%d" % [failures.size(), checks])
		quit(1)


func hit_on_bridge(hit: int) -> void:
	# Combat triggers hit-stop on the physics tick, after the server sync.
	await physics_frame
	var player_at := world.player.position
	var bridge_at: Vector2 = world.room.bridge.position
	var visual_tick: int = world.player.visual.tick
	world.hud.show_message("hit-stop regression", 5.0)
	world.camera.trauma = 0.5
	world.fx.hit_stop(HIT_TICKS)
	check(Engine.time_scale > 0.0, "impact %d keeps a positive physics timestep" % (hit + 1))
	check(world.get("gameplay_frozen") == true, "impact %d freezes gameplay" % (hit + 1))
	# A projectile created later in the impact callback must join the freeze.
	var bolt: PulseBolt
	var flash: PointLight2D
	if hit == 0:
		world.fx.flash_light(player_at, Color.WHITE, 1.0, 1.0)
		flash = world.fx.get_children().back()
		bolt = PulseBolt.new()
		bolt.world = world
		bolt.position = Vector2(R7.BRIDGE.x + 50, R7.F1 - 150)
		bolt.velocity = Vector2(100, 0)
		bolt.life = 5.0
		world.add_child(bolt)
	var previous := player_at
	var previous_tick:=Engine.get_physics_frames()
	var start_render:=Engine.get_process_frames()
	var samples_at_start:=freeze_samples
	while Time.get_ticks_usec() < world.fx._stop_until_usec:
		await frames(1)
		check(finite_player(), "impact %d keeps position and velocity finite" % (hit + 1))
		if not finite_player():
			return
		var ticks_advanced:=Engine.get_physics_frames()-previous_tick
		var max_step: float = ticks_advanced*(R7.BRIDGE_SPEED / Engine.physics_ticks_per_second + 2.0)
		check(world.player.position.distance_to(previous) <= max_step, "impact %d has no teleport" % (hit + 1))
		previous = world.player.position
		previous_tick=Engine.get_physics_frames()
		if Time.get_ticks_usec() < world.fx._stop_until_usec:
			check(world.player.position.distance_to(player_at) <= POSITION_TOLERANCE and world.room.bridge.position.distance_to(bridge_at) <= POSITION_TOLERANCE, "impact %d holds Elias and the bridge (Elias %.3f px, bridge %.3f px)" % [hit + 1, world.player.position.distance_to(player_at), world.room.bridge.position.distance_to(bridge_at)])
			check(world.player.visual.tick == visual_tick, "impact %d holds the character animation" % (hit + 1))
			if is_instance_valid(bolt):
				check(is_equal_approx(bolt.life, 5.0), "a projectile spawned during hit-stop stays frozen")
				if Engine.get_process_frames()>start_render:
					check(is_instance_valid(flash) and flash.energy < 1.0, "impact FX continue during the gameplay hold")
	check(freeze_samples>samples_at_start, "impact %d has an observable physics hold" % (hit + 1))
	check(world.hud.message_time < 5.0 and world.camera.trauma < 0.5, "impact %d lets HUD and camera advance" % (hit + 1))
	if is_instance_valid(bolt):
		bolt.queue_free()
	await frames(2)
	var resume_ticks:=Engine.get_physics_frames()-previous_tick
	check(finite_player() and world.player.position.distance_to(previous) <= resume_ticks * (R7.BRIDGE_SPEED / Engine.physics_ticks_per_second + 2.0), "impact %d resumes without a jump" % (hit + 1))
	check((world.room.bridge.position.y < bridge_at.y or is_equal_approx(bridge_at.y,R7.F2)) and world.player.is_on_floor(), "impact %d resumes moving or remains at the upper stop with Elias aboard" % (hit + 1))

func test_late_impacts() -> void:
	# Reproduce an enemy hit AFTER the room queued this tick's platform move.
	# Cover both worlds, ascent/descent, and arrival at either terminal stop.
	for layer in 2:
		for rising in [true,false]:
			sample_enabled=false
			late_bodies.clear()
			world.room.set_physics_process(false)
			world.player.set_physics_process(false)
			world.current_layer=layer
			world.player.current_layer=layer
			world.player.collision_mask=world.body_mask(layer)
			world.apply_layer()
			world.layer_changed.emit(layer)
			var body: AnimatableBody2D=world.room.bridge if layer==0 else world.room.memory_bridge
			body.position.y=R7.F1 if rising else R7.F2
			await frames(3)
			world.player.position=Vector2((R7.BRIDGE.x+R7.BRIDGE.y)/2,body.position.y-world.player.body_size.y/2)
			world.player.velocity=Vector2.ZERO
			world.player.discard_platform_motion=true
			world.player.set_physics_process(true)
			await frames(4)
			check(world.player.is_on_floor(),"late-hit fixture settles in world %d, rising=%s" % [layer,rising])
			world.room.power_on=rising if layer==0 else false
			world.room.to_bridge=rising if layer==0 else false
			world.room.latched=false
			world.room.memory_power_on=rising if layer==1 else false
			world.room.memory_to_bridge=rising if layer==1 else false
			world.room.memory_latched=false
			world.room.set_physics_process(true)
			reset_sampler()
			sample_enabled=true
			for impact in LATE_HITS:
				late_impact.armed=true
				await late_impact.fired
				var initial_y:=body.position.y
				while world.gameplay_frozen: await physics_frame
				late_bodies.clear()
				await frames(2)
				var goal: float=R7.F2 if rising else R7.F1
				var progressed:=body.position.y<initial_y if rising else body.position.y>initial_y
				check(world.player.is_on_floor() and (progressed or is_equal_approx(body.position.y,goal)),"late hit %d resumes safely in world %d, rising=%s" % [impact,layer,rising])
			var endpoint: float=R7.F2 if rising else R7.F1
			var travel_steps:=0
			while not is_equal_approx(body.position.y,endpoint) and travel_steps<100:
				travel_steps+=1
				await physics_frame
			await frames(2)
			check(is_equal_approx(body.position.y,endpoint) and world.player.is_on_floor(),"bridge reaches its terminal stop with the rider in world %d, rising=%s" % [layer,rising])
			late_impact.armed=true
			await late_impact.fired
			while world.gameplay_frozen: await physics_frame
			late_bodies.clear()
			await frames(2)
			check(is_equal_approx(body.position.y,endpoint) and world.player.is_on_floor(),"impact at the terminal stop does not demand extra platform travel")
			print("LATE IMPACT CASE world=",layer," rising=",rising," final_y=",body.position.y)


func test_card_overlap() -> void:
	world.testing = false
	world.open_card("Paused", "Hit-stop must not close this card.")
	check(paused and world.paused_by_card, "a reading card owns the pause")
	world.fx.hit_stop(HIT_TICKS)
	var deadline := Time.get_ticks_usec() + 250000
	while Time.get_ticks_usec() < deadline:
		await process_frame
	check(paused and world.paused_by_card, "hit-stop expiry preserves the card pause")
	check(world.get("gameplay_frozen") != true, "hit-stop expires while a card is open")
	world.hud.close_card()
	check(not paused and not world.paused_by_card, "closing the card resumes normally")
	await frames(2)
