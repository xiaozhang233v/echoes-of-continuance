extends "res://tests/capture_three_hit.gd"
## Reuse the existing real-window sandbox staging; only the action sequence
## changes. Run with --fixed-fps 60. Raw frames stay under .scratch.
const MOVE_OUT := "res://../.scratch/elias-move3-capture"


func run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Move evidence requires a real window renderer.")
		quit(1)
		return
	out_dir = ProjectSettings.globalize_path(MOVE_OUT)
	var duel_only := OS.get_cmdline_user_args().has("--duel-only")
	var movement_only := OS.get_cmdline_user_args().has("--movement-only")
	if movement_only:
		out_dir = ProjectSettings.globalize_path("res://../.scratch/elias-move4-capture")
	if duel_only:
		out_dir = ProjectSettings.globalize_path("res://../.scratch/elias-move3-fix-capture")
	DirAccess.make_dir_recursive_absolute(out_dir)
	Engine.max_physics_steps_per_frame = 1
	root.size = Vector2i(1280, 720)
	root.title = "Elias Move Evidence"
	display = root.get_node("PixelDisplay")
	SliceWorld.new().configure_input()
	samples = ["scenario,frame,physics_serial,clip,tick,drawing,x,y,vx,vy,facing,visual_x,visual_y,pivot_x,pivot_y,step,attack_tick,active,enemy_health,enemy_state,spark_nodes,cloud_nodes,cloud_x,cloud_y,feet_y,cloud_tick,cloud_frame,art_scale,enemy_visual_tick,enemy_weak,enemy_x,enemy_vx"]
	var inspect_only := OS.get_cmdline_user_args().has("--inspect-window")
	if not inspect_only:
		for direction in [1, -1]:
			if duel_only: break
			await capture_move("jump", direction, 90)
			await capture_move("run-jump", direction, 100)
			await capture_move("double-jump", direction, 120)
			if movement_only:
				await capture_move("dodge", direction, 65)
				await capture_move("run-stop", direction, 120)
				await capture_move("deflect", direction, 65)
			else:
				await capture_move("combo", direction, 130)
				await capture_move("dodge", direction, 65)
				await capture_move("attack-return", direction, 72)
		if not movement_only: await capture_move("duel", 1, 300)
		var file := FileAccess.open(out_dir.path_join("samples.csv"), FileAccess.WRITE)
		file.store_string("\n".join(samples) + "\n")
		print("CAPTURE_MOVE %d rendered frames; failures=%s -> %s" % [samples.size() - 1, failures, out_dir])
	# Optional visible-window inspection after capture: retain a real airborne
	# state, without altering captured timing or the gameplay implementation.
	if inspect_only or OS.get_cmdline_user_args().has("--hold-window"):
		var close_signal := out_dir.path_join("close-window.ready")
		if FileAccess.file_exists(close_signal): DirAccess.remove_absolute(close_signal)
		await stage(1, false)
		Input.action_press("jump")
		for i in 8: await physics_frame
		Input.action_release("jump")
		world.process_mode = Node.PROCESS_MODE_DISABLED
		caption.text = "Real jump state | paused for pivot inspection"
		await RenderingServer.frame_post_draw
		print("CAPTURE_MOVE_PIVOT_READY")
		while not FileAccess.file_exists(close_signal): await process_frame
	quit(0 if failures.is_empty() else 1)


func capture_move(action: String, direction: int, budget: int) -> void:
	var enemy := await stage(direction, false)
	var p := world.player
	if action == "duel":
		enemy = world.hounds[0]
		enemy.position = Vector2(p.position.x + 240, 600 - enemy.body_size.y / 2.0)
		enemy.home = enemy.position
		enemy.room_span = Vector2.ZERO
		enemy.velocity = Vector2.ZERO
		enemy.set_physics_process(true)
		enemy.reset_physics_interpolation()
		world.fx.hit_stop_enabled = true
		world.first_weak_hit_slow_motion = 0.0
	p.double_jump_enabled = true
	var scenario := action + ("-right" if direction > 0 else "-left")
	var directory := out_dir.path_join("frames/" + scenario)
	DirAccess.make_dir_recursive_absolute(directory)
	caption.text = "%s | 60 Hz | real game renderer" % scenario
	var last_serial := -1
	var second_jump_at := -1
	var seen: Array[StringName] = []
	var queued: Array[int] = []
	var spark_seen := false
	var cloud_seen := false
	var initial_enemy_health := enemy.health if is_instance_valid(enemy) else -1
	var hit_steps: Array[int] = []
	var weak_hit_steps: Array[int] = []
	var duel_started := false
	for frame in budget:
		if action == "run-jump":
			if frame == 0: Input.action_press("move_right" if direction > 0 else "move_left")
			if frame == 12: Input.action_press("jump")
			if frame == 58: Input.action_release("move_right" if direction > 0 else "move_left")
		elif action == "run-stop":
			if frame == 6: Input.action_press("move_right" if direction > 0 else "move_left")
			if frame == 78: Input.action_release("move_right" if direction > 0 else "move_left")
		elif action in ["jump", "double-jump"]:
			if frame == 6: Input.action_press("jump")
			# Release at the first apex so the normal full-height jump remains
			# intact, then press on the following tick for the extra jump.
			if action == "double-jump" and frame > 6 and not p.is_on_floor() and p.velocity.y >= 0 and second_jump_at < 0:
				Input.action_release("jump")
				second_jump_at = frame + 1
			if frame == second_jump_at: Input.action_press("jump")
		elif action == "dodge" and frame == 6:
			p.request_dodge(float(direction))
		elif action == "deflect" and frame == 6:
			p.recoil_from_block()
		elif action == "attack-return" and frame == 6:
			p.request_attack(float(direction))
		elif action in ["combo", "duel"]:
			if action == "combo" and frame == 6: p.request_attack(float(direction))
			if action == "duel" and not duel_started:
				if enemy.airborne_attack: p.invulnerability = 2.0
				if enemy.weak_point_open():
					duel_started = true
					p.invulnerability = 0.0
					direction = 1 if enemy.global_position.x >= p.global_position.x else -1
					p.request_attack(float(direction))
			if p.combo_step > 0 and p.combo_step < 3 and not queued.has(p.combo_step):
				if p.attack_time >= p.strike_buffer_from[p.combo_step - 1]:
					queued.append(p.combo_step)
					p.request_attack(float(direction))
		var before_health := enemy.health if is_instance_valid(enemy) else -1
		var before_weak := enemy.weak_point_open() if is_instance_valid(enemy) else false
		await physics_frame
		await RenderingServer.frame_post_draw
		var serial := Engine.get_physics_frames()
		if last_serial >= 0 and serial != last_serial + 1:
			failures.append("%s frame %d skipped %d physics steps" % [scenario, frame, serial - last_serial - 1])
		last_serial = serial
		var clip: StringName = p.visual.clip_name
		if not seen.has(clip): seen.append(clip)
		var tick: int = p.visual.tick
		var data: Dictionary = p.visual.manifest.raw.clips[str(clip)]
		var drawing: String = data.frames[p.visual.manifest.frame_at(clip, tick)].drawing
		var pivot: Array = data.get("pivot", p.visual.manifest.raw.character_canvas.pivot)
		var spark_nodes := 0
		var cloud_nodes := 0
		var cloud_position := Vector2.ZERO
		var cloud_tick := -1
		var cloud_frame := -1
		for child in world.fx.get_children():
			if child is CPUParticles2D and child.color_ramp == world.fx._spark_ramp:
				spark_nodes += 1
			if child is Sprite2D and child.texture and "double_jump_air" in child.texture.resource_path:
				cloud_nodes += 1
				cloud_position = child.global_position
				cloud_tick = child._tick
				cloud_frame = child.frame_index()
		spark_seen = spark_seen or spark_nodes > 0
		cloud_seen = cloud_seen or cloud_nodes > 0
		var enemy_health := enemy.health if is_instance_valid(enemy) else -1
		var enemy_state := str(enemy.action_state()) if is_instance_valid(enemy) else "none"
		if enemy_health < before_health:
			hit_steps.append(p.combo_step)
			if before_weak: weak_hit_steps.append(p.combo_step)
			if p.combo_step < 3 and (not before_weak or enemy_state == "hurt" or absf(enemy.velocity.x) > 0.01):
				failures.append("%s hit %d must preserve weak recovery without knockback" % [scenario, p.combo_step])
		var image := root.get_texture().get_image()
		if image.save_png(directory.path_join("%03d.png" % frame)) != OK:
			failures.append("Cannot save " + scenario)
			break
		samples.append("%s,%d,%d,%s,%d,%s,%.4f,%.4f,%.4f,%.4f,%d,%.4f,%.4f,%s,%s,%d,%.4f,%s,%d,%s,%d,%d,%.4f,%.4f,%.4f,%d,%d,%.4f,%d,%s,%.4f,%.4f" % [scenario, frame, serial, clip, tick, drawing, p.position.x, p.position.y, p.velocity.x, p.velocity.y, p.facing, p.visual.global_position.x, p.visual.global_position.y, pivot[0], pivot[1], p.combo_step, p.attack_time * 60.0, p.attack_active(), enemy_health, enemy_state, spark_nodes, cloud_nodes, cloud_position.x, cloud_position.y, p.global_position.y + p.body_size.y / 2.0, cloud_tick, cloud_frame, p.visual.art_scale, enemy.visual.tick if is_instance_valid(enemy) else -1, enemy.weak_point_open() if is_instance_valid(enemy) else false, enemy.position.x if is_instance_valid(enemy) else 0.0, enemy.velocity.x if is_instance_valid(enemy) else 0.0])
	var required: Array[StringName]
	match action:
		"jump", "run-jump": required = [&"jump_takeoff", &"jump_rise", &"jump_apex", &"jump_fall", &"jump_land", &"idle"]
		"double-jump": required = [&"double_jump", &"double_jump_rise", &"double_jump_apex", &"jump_fall", &"jump_land", &"idle"]
		"attack-return": required = [&"attack_1", &"idle_armed"]
		"dodge": required = [&"slide", &"idle"]
		"run-stop": required = [&"run_start", &"run", &"run_stop", &"idle"]
		"deflect": required = [&"deflect"]
		_: required = [&"attack_1", &"attack_2", &"attack_3", &"idle_armed"]
	for clip in required:
		if not seen.has(clip): failures.append("%s missing %s (saw %s)" % [scenario, clip, seen])
	if action == "double-jump" and not cloud_seen: failures.append(scenario + " missing double_jump_cloud")
	if action in ["combo", "attack-return"] and spark_seen: failures.append(scenario + " whiff produced sparks")
	if action == "duel" and (not spark_seen or enemy.health >= initial_enemy_health):
		failures.append(scenario + " did not record a damaging hit with sparks")
	if action == "duel" and (hit_steps != [1, 2, 3] or not weak_hit_steps.has(1) or not weak_hit_steps.has(2) or enemy.health != 0):
		failures.append("%s first two weak hits then lethal third: hits=%s weak_hits=%s health=%d" % [scenario, hit_steps, weak_hit_steps, enemy.health])
	for input in ["move_left", "move_right", "jump"]: Input.action_release(input)
