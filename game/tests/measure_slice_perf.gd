extends "res://tests/capture_feel_round.gd"
## Windowed wall-clock sampling; do not use --fixed-fps or --headless.
## godot --path game --windowed -s res://tests/measure_slice_perf.gd
## Reuses capture staging, leaving normal AI, hit-stop and rendering enabled.
## Excludes loading/warm-up and CSV I/O. Frame-post-draw intervals include the
## harness and OS scheduling, not GPU execution time or display scan-out.

const SAMPLE_SECONDS := 5.0
const INPUT_TRIALS := 3
const ACTIONS := [&"move_left", &"move_right", &"jump", &"attack", &"dodge", &"push", &"pulse", &"switch_layer", &"interact"]

var frame_rows: Array[PackedStringArray] = []
var summary_rows: Array[PackedStringArray] = []
var input_rows: Array[PackedStringArray] = []
var failed := false


## Runs eight idle/walk samples, three real event samples and idle input trials.
func run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Performance evidence requires a real window renderer.")
		quit(1)
		return
	out_dir = ProjectSettings.globalize_path("res://../production/qa/evidence/slice-review-2026-11-03/stage-5")
	DirAccess.make_dir_recursive_absolute(out_dir)
	root.size = Vector2i(1280, 720)
	display = root.get_node("PixelDisplay")
	var input_setup := SliceWorld.new()
	input_setup.configure_input()
	input_setup.free()
	print("MEASURE_SLICE_PERF engine=%s display=%s window=%s vsync=%s physics_hz=%s gpu=%s" % [Engine.get_version_info().string, DisplayServer.get_name(), root.size, DisplayServer.window_get_vsync_mode(), Engine.physics_ticks_per_second, RenderingServer.get_video_adapter_name()])
	for id: StringName in SliceLayout.ROOMS:
		await load_slice(id)
		place(SliceLayout.room(id).x0 + 200.0, SliceLayout.room(id).ground)
		await physics(60)
		await _sample(id, "idle_walk")
	for id: StringName in [&"r4", &"r6", &"r7"]:
		await load_slice(id)
		world.player.invulnerability = 60.0
		var room: Node = world.rooms[id]
		if id == &"r4":
			place(room.PLATFORM.x - 100.0, room.ground)
			await physics(60)
			place(room.PLATFORM.x + 240.0, room.ground)
		elif id == &"r6":
			await until(func() -> bool: return room.hounds[1].action_state() != &"dormant", 600)
			place(room.PUDDLE.y + 100.0, room.ground)
			world.enter_encounter(&"c2")
		elif id == &"r7":
			room._operate(null, &"power")
			room._operate(null, &"distributor")
			await until(func() -> bool: return is_equal_approx(room.bridge.position.y, room.F2), 240)
			room._operate(null, &"pin")
			room._operate(null, &"distributor")
			await physics(100)
			place(room.F2_EAST.x + 80.0, room.F2)
		await _sample(id, "collapse" if id == &"r4" else "combat")
	await _measure_inputs()
	_write_csv("frame-times.csv", ["room", "scenario", "frame", "elapsed_s", "frame_ms", "physics_frame", "player_x", "player_y", "layer", "gameplay_frozen", "time_scale", "enemy_attacking", "fx_nodes"], frame_rows)
	_write_csv("frame-summary.csv", ["room", "scenario", "frames", "duration_s", "mean_ms", "p95_ms", "worst_ms", "over_16_7_ms", "over_33_3_ms", "walk_distance_px", "frozen_frames", "enemy_attack_frames", "peak_fx_nodes", "event_observed"], summary_rows)
	_write_csv("input-latency.csv", ["action", "trial", "physics_frames", "observation_ms", "before", "after", "success"], input_rows)
	_clear_input()
	world.queue_free()
	await process_frame
	print("MEASURE_SLICE_PERF %s: %d scenarios, %d input trials -> %s" % ["FAILED" if failed else "COMPLETE", summary_rows.size(), input_rows.size(), out_dir])
	quit(1 if failed else 0)


## Capture helper placement, retaining production enemy body collisions.
func place(x: float, ground: float, facing := 1, layer := 0) -> void:
	super.place(x, ground, facing, layer)
	world.player.collision_mask = world.body_mask(layer)


func _clear_input() -> void:
	for action: StringName in ACTIONS:
		Input.action_release(action)


func _held(action: StringName, down: bool) -> void:
	if down:
		Input.action_press(action)
	else:
		Input.action_release(action)


func _sample(id: StringName, scenario: String) -> void:
	_clear_input()
	var durations: Array[float] = []
	var room: Node = world.rooms[id]
	var origin := world.player.position.x
	var previous_x := origin
	var distance := 0.0
	var direction := 1
	var frozen_frames := 0
	var attack_frames := 0
	var peak_fx := 0
	var over_16 := 0
	var over_33 := 0
	await RenderingServer.frame_post_draw
	var start := Time.get_ticks_usec()
	var previous := start
	var elapsed := 0.0
	while elapsed < SAMPLE_SECONDS:
		if scenario == "idle_walk":
			if world.player.position.x > origin + 65.0: direction = -1
			if world.player.position.x < origin - 65.0: direction = 1
			_held(&"move_right", elapsed >= 1.0 and elapsed < 4.0 and direction > 0)
			_held(&"move_left", elapsed >= 1.0 and elapsed < 4.0 and direction < 0)
		elif scenario == "collapse":
			# The actual trigger starts the creak; switch after the floor gives way.
			_held(&"switch_layer", room.collapsed and world.current_layer == 0)
		else:
			# Let the 2-HP Arc discharge: repeated strikes kill/stagger it first.
			# R6 uses attack/pulse input; invulnerability prevents a reset.
			_held(&"attack", id == &"r6" and fmod(elapsed, 0.65) < 0.12)
			_held(&"push", world.player.pinned_by != null)
			_held(&"pulse", id == &"r6" and fmod(elapsed, 1.7) > 1.4)
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		var milliseconds := (now - previous) / 1000.0
		previous = now
		elapsed = (now - start) / 1000000.0
		durations.append(milliseconds)
		over_16 += int(milliseconds > 16.7)
		over_33 += int(milliseconds > 33.3)
		distance += absf(world.player.position.x - previous_x)
		previous_x = world.player.position.x
		var attacking := false
		for enemy in world.enemies:
			if is_instance_valid(enemy) and enemy.visible and world.chase_span(enemy.global_position) == world.chase_span(world.player.global_position) and enemy.action_state() == &"attack":
				attacking = true
		var fx_count := world.fx.get_child_count()
		peak_fx = maxi(peak_fx, fx_count)
		frozen_frames += int(world.gameplay_frozen)
		attack_frames += int(attacking)
		frame_rows.append(PackedStringArray([str(id), scenario, str(durations.size()), "%.6f" % elapsed, "%.3f" % milliseconds, str(Engine.get_physics_frames()), "%.2f" % world.player.position.x, "%.2f" % world.player.position.y, str(world.current_layer), str(int(world.gameplay_frozen)), "%.3f" % Engine.time_scale, str(int(attacking)), str(fx_count)]))
	_clear_input()
	durations.sort()
	var mean := elapsed * 1000.0 / durations.size()
	var p95 := durations[ceili(durations.size() * 0.95) - 1]
	var observed: bool = distance > 20.0 if scenario == "idle_walk" else (room.collapsed and peak_fx > 0 if scenario == "collapse" else attack_frames > 0)
	failed = failed or not observed
	summary_rows.append(PackedStringArray([str(id), scenario, str(durations.size()), "%.6f" % elapsed, "%.3f" % mean, "%.3f" % p95, "%.3f" % durations.back(), str(over_16), str(over_33), "%.2f" % distance, str(frozen_frames), str(attack_frames), str(peak_fx), str(observed)]))
	print("PERF %s %s mean=%.3f p95=%.3f worst=%.3f >16.7=%d >33.3=%d event=%s" % [id, scenario, mean, p95, durations.back(), over_16, over_33, observed])
	if id == &"r7" and scenario == "combat":
		print("PERF_ARC state=%s health=%s at=%s player=%s gate_supplied=%s encounter=%s attack_frames=%d" % [room.arc.action_state(), room.arc.health, room.arc.position, world.player.position, room.gate_supplied(), world.active_encounter, attack_frames])


func _key(key: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.keycode = key
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _state(action: StringName) -> String:
	match action:
		&"jump": return "rising" if world.player.velocity.y < 0.0 else "grounded"
		&"attack": return str(world.player.combo_step)
		&"slide": return str(world.player.dodge_remaining > 0.0)
		&"switch_layer": return str(world.current_layer)
	return ""


func _measure_inputs() -> void:
	await load_slice(&"r3")
	var bindings := {&"jump": KEY_SPACE, &"attack": KEY_J, &"slide": KEY_SHIFT, &"switch_layer": KEY_Q}
	for action: StringName in bindings:
		for trial in INPUT_TRIALS:
			_clear_input()
			await physics(100)
			place(SliceLayout.room(&"r3").x0 + 300.0, SliceLayout.room(&"r3").ground)
			await physics(4)
			# physics_frame is before node callbacks. Observe again at the next
			# boundary: one counted frame means the first completed physics step.
			await physics_frame
			var before := _state(action)
			var started_frame := Engine.get_physics_frames()
			var started_usec := Time.get_ticks_usec()
			_key(bindings[action], true)
			var ticks := 0
			while _state(action) == before and ticks < 30:
				await physics_frame
				ticks = Engine.get_physics_frames() - started_frame
			var observed_ms := (Time.get_ticks_usec() - started_usec) / 1000.0
			var after := _state(action)
			_key(bindings[action], false)
			var changed := after != before
			failed = failed or not changed
			input_rows.append(PackedStringArray([str(action), str(trial + 1), str(ticks if changed else -1), "%.3f" % observed_ms, before, after, str(changed)]))
			print("INPUT %s trial=%d ticks=%d observation_ms=%.3f %s->%s" % [action, trial + 1, ticks, observed_ms, before, after])


func _write_csv(filename: String, header: PackedStringArray, rows: Array[PackedStringArray]) -> void:
	var file := FileAccess.open(out_dir.path_join(filename), FileAccess.WRITE)
	if file == null:
		failed = true
		push_error("Cannot write " + filename)
		return
	file.store_csv_line(header)
	for row in rows:
		file.store_csv_line(row)
