extends SceneTree
## Real R7 bridge / Elias hit-stop regression, including pause ownership.
## godot --headless --path game -s res://tests/moving_bridge_hitstop_checks.gd

const R7 = preload("res://slice/rooms/r7_hydraulics.gd")
const HIT_TICKS := 4
const HITS := 20
const POSITION_TOLERANCE := 0.1

class BridgeWorld extends SliceWorld:
	var room: SliceRoom

	func build_room() -> void:
		room = R7.new()
		add_child(room)
		room.setup(self, SliceBuilder.new(self), &"r7")

var world: BridgeWorld
var failures: Array[String] = []
var checks := 0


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
	world.room.a_open = false
	world.room.b_open = true
	world.room.pump_on = true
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
	await test_card_overlap()
	check(not world.room.arc.is_physics_processing(), "thaw preserves an actor disabled before hit-stop")
	check(world.player.is_physics_processing() and world.room.is_physics_processing(), "thaw restores active Elias and moving-room callbacks")
	check(is_equal_approx(Engine.time_scale, 1.0), "the global clock returns to normal")
	world.queue_free()
	await process_frame
	if failures.is_empty():
		print("MOVING BRIDGE HITSTOP CHECKS PASSED (%d; %d impacts)" % [checks, HITS])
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
	var held_frames := 0
	while Time.get_ticks_usec() < world.fx._stop_until_usec:
		await frames(1)
		check(finite_player(), "impact %d keeps position and velocity finite" % (hit + 1))
		if not finite_player():
			return
		var max_step: float = R7.BRIDGE_SPEED / Engine.physics_ticks_per_second + 2.0
		check(world.player.position.distance_to(previous) <= max_step, "impact %d has no teleport" % (hit + 1))
		previous = world.player.position
		if Time.get_ticks_usec() < world.fx._stop_until_usec:
			held_frames += 1
			check(world.player.position.distance_to(player_at) <= POSITION_TOLERANCE and world.room.bridge.position.distance_to(bridge_at) <= POSITION_TOLERANCE, "impact %d holds Elias and the bridge (Elias %.3f px, bridge %.3f px)" % [hit + 1, world.player.position.distance_to(player_at), world.room.bridge.position.distance_to(bridge_at)])
			check(world.player.visual.tick == visual_tick, "impact %d holds the character animation" % (hit + 1))
			if is_instance_valid(bolt):
				check(is_equal_approx(bolt.life, 5.0), "a projectile spawned during hit-stop stays frozen")
				check(is_instance_valid(flash) and flash.energy < 1.0, "impact FX continue during the gameplay hold")
	check(held_frames > 0, "impact %d has an observable hold" % (hit + 1))
	check(world.hud.message_time < 5.0 and world.camera.trauma < 0.5, "impact %d lets HUD and camera advance" % (hit + 1))
	if is_instance_valid(bolt):
		bolt.queue_free()
	await frames(2)
	check(finite_player() and world.player.position.distance_to(previous) <= 2.0 * (R7.BRIDGE_SPEED / Engine.physics_ticks_per_second + 2.0), "impact %d resumes without a jump" % (hit + 1))
	check(world.room.bridge.position.y < bridge_at.y and world.player.is_on_floor(), "impact %d resumes moving with Elias aboard" % (hit + 1))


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
