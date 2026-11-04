extends SceneTree
## Real window capture. Run with --fixed-fps 60; frames and CSV retain the
## original rendered game state. make_three_hit_evidence.py packages the GIFs.
const OUT := "res://../production/qa/evidence/elias-three-hit-2026-11-04"
var world: SliceWorld
var display: Node
var caption: Label
var samples: Array[String] = ["scenario,frame,clip,tick,drawing,step,attack_tick,active,x,y,enemy_health,enemy_state"]
var failures: Array[String] = []
var out_dir: String
var render_samples: Array[String] = ["scenario,frame,physics_serial"]


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Three-hit evidence requires a real window renderer.")
		quit(1)
		return
	out_dir = ProjectSettings.globalize_path(OUT)
	DirAccess.make_dir_recursive_absolute(out_dir)
	Engine.max_physics_steps_per_frame = 1
	root.size = Vector2i(1280, 720)
	display = root.get_node("PixelDisplay")
	SliceWorld.new().configure_input()
	var only := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--only="): only = arg.trim_prefix("--only=")
	if not only.is_empty():
		for line in FileAccess.get_file_as_string(out_dir.path_join("samples.csv")).split("\n"):
			if not line.is_empty() and not line.begins_with("scenario,") and not line.begins_with(only + ","):
				samples.append(line)
	for spec in [["combo-right", 1, 3, 110], ["combo-left", -1, 3, 110], ["return-1", 1, 1, 48], ["return-2", 1, 2, 74], ["duel", 1, 3, 140]]:
		if only.is_empty() or only == spec[0]:
			await capture(spec[0], spec[1], spec[2], spec[3], spec[0] == "duel")
	var file := FileAccess.open(out_dir.path_join("samples.csv"), FileAccess.WRITE)
	file.store_string("\n".join(samples) + "\n")
	file = FileAccess.open(out_dir.path_join("render-serials%s.csv" % ("-" + only if not only.is_empty() else "")), FileAccess.WRITE)
	file.store_string("\n".join(render_samples) + "\n")
	print("CAPTURE_THREE_HIT %d new rendered frames; %d retained samples; failures=%s -> %s" % [render_samples.size() - 1, samples.size() - 1, failures, out_dir])
	quit(0 if failures.is_empty() else 1)


func stage(direction: int, with_enemy: bool) -> PatrolHound:
	if is_instance_valid(world):
		world.queue_free()
		await process_frame
	Engine.time_scale = 1.0
	for action in ["move_left", "move_right", "jump", "attack", "dodge", "push", "pulse"]:
		Input.action_release(action)
	world = load("res://slice/sandbox.tscn").instantiate()
	# Test mode prevents OS focus changes pausing the capture. The duel below
	# explicitly restores real hit-stop and enemy AI.
	world.testing = true
	root.add_child(world)
	display.adopt(world)
	for i in 3: await physics_frame
	for hound in world.hounds:
		hound.set_physics_process(false)
		hound.position.x += 9000
	var p := world.player
	p.position = Vector2(640, 600 - p.body_size.y / 2.0)
	p.velocity = Vector2.ZERO
	p.facing = direction
	p.reset_physics_interpolation()
	world.camera.snap_to_target()
	var canvas := CanvasLayer.new()
	world.add_child(canvas)
	caption = Label.new()
	caption.position = Vector2(24, 100)
	caption.add_theme_font_size_override("font_size", 20)
	canvas.add_child(caption)
	for i in 6: await physics_frame
	var enemy: PatrolHound = null
	if with_enemy:
		enemy = world.hounds[0]
		enemy.position = Vector2(p.position.x + 70, 600 - enemy.body_size.y / 2.0)
		enemy.home = enemy.position
		enemy.room_span = Vector2.ZERO
		enemy.velocity = Vector2.ZERO
		enemy.set_physics_process(true)
		enemy._land_whiff()
		enemy.reset_physics_interpolation()
		world.fx.hit_stop_enabled = true
		# Retain hit-stop; avoid the once-per-session teaching slow-motion so
		# the 1x recording has a clear 60 Hz reference.
		world.first_weak_hit_slow_motion = 0.0
	return enemy


func capture(scenario: String, direction: int, count: int, budget: int, with_enemy := false) -> void:
	var enemy := await stage(direction, with_enemy)
	var p := world.player
	var directory := out_dir.path_join("frames/" + scenario)
	DirAccess.make_dir_recursive_absolute(directory)
	var queued: Array[int] = []
	var hits: Array[int] = []
	var saw_tail := false
	var saw_idle := false
	var last_serial := -1
	caption.text = "%s | 60 Hz | real game renderer\n%s" % [scenario, "Live hound AI and hit-stop" if with_enemy else "Authored clip and root motion"]
	p.request_attack(float(direction))
	for frame in budget:
		if p.combo_step > 0 and p.combo_step < count and not queued.has(p.combo_step):
			if p.attack_time >= p.strike_buffer_from[p.combo_step - 1]:
				queued.append(p.combo_step)
				p.request_attack(float(direction))
		await physics_frame
		await RenderingServer.frame_post_draw
		var serial := Engine.get_physics_frames()
		if last_serial >= 0 and serial != last_serial + 1:
			failures.append("%s frame %d skipped %d physics steps" % [scenario, frame, serial - last_serial - 1])
		last_serial = serial
		render_samples.append("%s,%d,%d" % [scenario, frame, serial])
		var clip: StringName = p.visual.clip_name
		var tick: int = p.visual.tick
		var drawing: String = p.visual.manifest.raw.clips[str(clip)].frames[p.visual.manifest.frame_at(clip, tick)].drawing
		var active := p.attack_active()
		if active and not hits.has(p.combo_step): hits.append(p.combo_step)
		if p.combo_step == count and drawing == "combo_c6": saw_tail = true
		if p.combo_step == 0 and clip == &"idle_armed": saw_idle = true
		var enemy_health := enemy.health if is_instance_valid(enemy) else -1
		var enemy_state := str(enemy.action_state()) if is_instance_valid(enemy) else "none"
		var image := root.get_texture().get_image()
		if image.save_png(directory.path_join("%03d.png" % frame)) != OK:
			failures.append("Cannot save " + scenario)
			break
		samples.append("%s,%d,%s,%d,%s,%d,%.4f,%s,%.4f,%.4f,%d,%s" % [scenario, frame, clip, tick, drawing, p.combo_step, p.attack_time * 60.0, active, p.position.x, p.position.y, enemy_health, enemy_state])
	if hits.size() != count: failures.append("%s active steps %s" % [scenario, hits])
	if not saw_tail or not saw_idle: failures.append("%s tail=%s idle=%s" % [scenario, saw_tail, saw_idle])
	if with_enemy and enemy.health != 0: failures.append("duel enemy health %d" % enemy.health)
