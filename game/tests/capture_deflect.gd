extends SceneTree
## Real-window Bulwark front-block evidence; run with --fixed-fps 60.
## Raw renders stay in .scratch; make_deflect_evidence.py packages them.
const OUT := "res://../.scratch/elias-deflect-2026-11-04"
const BULWARK := preload("res://enemies/bulwark/bulwark.tscn")
var world: SliceWorld
var display: Node
var out_dir: String
var failures: Array[String] = []
var samples: Array[String] = ["scenario,frame,physics_serial,clip,tick,drawing,x,y,vx,visual_x,visual_y,art_scale,reaction,enemy_health,enemy_clip,frozen,fx_children"]


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Deflect evidence requires a real window renderer.")
		quit(1)
		return
	out_dir = ProjectSettings.globalize_path(OUT)
	DirAccess.make_dir_recursive_absolute(out_dir)
	Engine.max_physics_steps_per_frame = 1
	root.size = Vector2i(1280, 720)
	display = root.get_node("PixelDisplay")
	SliceWorld.new().configure_input()
	for direction in [1, -1]:
		await capture(direction)
	var file := FileAccess.open(out_dir.path_join("samples.csv"), FileAccess.WRITE)
	file.store_string("\n".join(samples) + "\n")
	print("CAPTURE_DEFLECT %d rendered frames; failures=%s -> %s" % [samples.size() - 1, failures, out_dir])
	quit(0 if failures.is_empty() else 1)


func stage(direction: int) -> BulwarkHound:
	if is_instance_valid(world):
		world.queue_free()
		await process_frame
	Engine.time_scale = 1.0
	for action in ["move_left", "move_right", "jump", "attack", "dodge", "push", "pulse"]:
		Input.action_release(action)
	world = load("res://slice/sandbox.tscn").instantiate()
	# Keep OS focus from pausing capture, then restore normal impact feedback.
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
	var enemy: BulwarkHound = BULWARK.instantiate()
	# Hold the normal guard state so the entire recoil/return can be observed.
	# Physics, collision, block animation and feedback continue normally.
	enemy.detect_range = 0.0
	enemy.facing = -direction
	enemy.position = Vector2(p.position.x + direction * 120.0, 560)
	world.add_child(enemy)
	world.register(enemy)
	enemy.position.y = 600 - enemy.body_size.y / 2.0
	enemy.home = enemy.position
	enemy.reset_physics_interpolation()
	for i in 6: await physics_frame
	world.fx.hit_stop_enabled = true
	world.first_weak_hit_slow_motion = 0.0
	return enemy


func capture(direction: int) -> void:
	var enemy := await stage(direction)
	var p := world.player
	var scenario := "deflect-right" if direction > 0 else "deflect-left"
	var directory := out_dir.path_join("frames/" + scenario)
	DirAccess.make_dir_recursive_absolute(directory)
	var last_serial := -1
	var deflect_ticks: Array[int] = []
	var saw_idle := false
	var saw_feedback := false
	var saw_block := false
	var budget: int = p.visual.manifest.clip(&"attack_1").ticks + p.visual.manifest.clip(&"deflect").ticks + world.blocked_hit_stop_ticks + 24
	for frame in budget:
		if frame == 6:
			p.request_attack(float(direction))
		await physics_frame
		await RenderingServer.frame_post_draw
		var serial := Engine.get_physics_frames()
		if last_serial >= 0 and serial != last_serial + 1:
			failures.append("%s frame %d skipped %d physics steps" % [scenario, frame, serial - last_serial - 1])
		last_serial = serial
		var clip: StringName = p.visual.clip_name
		var tick: int = p.visual.tick
		var drawing: String = p.visual.manifest.raw.clips[str(clip)].frames[p.visual.manifest.frame_at(clip, tick)].drawing
		if clip == &"deflect":
			if not deflect_ticks.has(tick): deflect_ticks.append(tick)
			if world.fx.get_child_count() > 0: saw_feedback = true
		if not deflect_ticks.is_empty() and clip == &"idle_armed": saw_idle = true
		if enemy.visual.clip_name == &"block": saw_block = true
		var image := root.get_texture().get_image()
		if image.save_png(directory.path_join("%03d.png" % frame)) != OK:
			failures.append("Cannot save " + scenario)
			break
		samples.append("%s,%d,%d,%s,%d,%s,%.4f,%.4f,%.4f,%.4f,%.4f,%.4f,%s,%d,%s,%s,%d" % [scenario, frame, serial, clip, tick, drawing, p.position.x, p.position.y, p.velocity.x, p.visual.global_position.x, p.visual.global_position.y, p.visual.art_scale, p.reaction, enemy.health, enemy.visual.clip_name, world.gameplay_frozen, world.fx.get_child_count()])
	if deflect_ticks.size() != p.visual.manifest.clip(&"deflect").ticks:
		failures.append("%s captured deflect ticks %s" % [scenario, deflect_ticks])
	if not saw_idle or not saw_feedback or not saw_block:
		failures.append("%s idle=%s feedback=%s block=%s" % [scenario, saw_idle, saw_feedback, saw_block])
	if enemy.health != enemy.max_health or p.health != p.MAX_HEALTH:
		failures.append("%s unexpected damage" % scenario)
