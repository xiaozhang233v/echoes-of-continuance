extends SceneTree
## Run-and-observe capture for the slice engine foundation (sandbox room).
## Windowed, never headless. Saves PNGs of the real window output (after the
## PixelDisplay upscale) to production/qa/evidence/slice-foundation/.
##
##   godot --path game --windowed -s res://tests/capture_slice.gd -- --window=1920x1080 [--only=combat]
##
## Staging: the combat sequence gives Elias brief invulnerability while the
## hound is in the air so the pounce whiffs on cue; everything else is the
## real game reacting to injected key presses.

var out_dir := ""
var only := ""
var world: SliceWorld
var display: Node
var shots := 0


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	var window := Vector2i(1920, 1080)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--window="):
			var parts := arg.trim_prefix("--window=").split("x")
			window = Vector2i(int(parts[0]), int(parts[1]))
		elif arg.begins_with("--only="):
			only = arg.trim_prefix("--only=")
		elif arg.begins_with("--out="):
			out_dir = arg.trim_prefix("--out=")
	if out_dir.is_empty():
		out_dir = ProjectSettings.globalize_path("res://").path_join("../production/qa/evidence/slice-foundation")
	DirAccess.make_dir_recursive_absolute(out_dir)
	root.get_window().size = window
	display = root.get_node("PixelDisplay")
	if only.is_empty() or only == "scale":
		await shot_scale_modes()
	if only.is_empty() or only == "combat":
		await shot_combat()
	if only.is_empty() or only == "seam":
		await shot_seam()
	if only.is_empty() or only == "move":
		await shot_movement()
	print("CAPTURE_SLICE saved %d images to %s" % [shots, out_dir])
	quit()


func load_world() -> SliceWorld:
	if is_instance_valid(world):
		world.queue_free()
		await process_frame
	Engine.time_scale = 1.0
	release_all()
	world = load("res://slice/sandbox.tscn").instantiate()
	if display.container == null:
		root.add_child(world)
		current_scene = world
		display.adopt(world)
	else:
		display.viewport.add_child(world)
	await physics(4)
	return world


func physics(count: int) -> void:
	for i in count:
		await physics_frame


func until(condition: Callable, limit: int = 600) -> bool:
	for i in limit:
		if condition.call():
			return true
		await physics_frame
	print("CAPTURE_SLICE timeout waiting")
	return false


func save(shot_name: String) -> void:
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var path := out_dir.path_join(shot_name + ".png")
	image.save_png(path)
	shots += 1
	print("saved ", path, " ", image.get_size())


func press(action: StringName) -> void:
	Input.action_press(action)


func release(action: StringName) -> void:
	Input.action_release(action)


func release_all() -> void:
	for action in [&"move_left", &"move_right", &"jump", &"attack", &"dodge", &"push", &"switch_layer"]:
		if InputMap.has_action(action):
			Input.action_release(action)


func tap(action: StringName) -> void:
	Input.action_press(action)
	await physics(2)
	Input.action_release(action)


func place_player(x: float, facing: int) -> void:
	var p := world.player
	p.position = Vector2(x, 600 - p.body_size.y / 2.0)
	p.velocity = Vector2.ZERO
	p.facing = facing
	p.reset_physics_interpolation()
	world.camera.snap_to_target()


## 1. Same frame through each upscale mode at the review window size.
func shot_scale_modes() -> void:
	await load_world()
	place_player(470, 1)
	for hound in world.hounds:
		hound.set_physics_process(false)
	await physics(50)
	for mode: StringName in [&"sharp", &"integer", &"nearest", &"linear"]:
		display.set_mode(mode)
		display._label.visible = false
		await physics(2)
		await save("01-scale-%s" % mode)
	display.set_mode(&"sharp")
	display._label.visible = false


## 2. Patrol Hound: tell, pounce, whiff weak point, three-hit kill, overload,
## explosion; then a pin and push-break.
func shot_combat() -> void:
	await load_world()
	var hound: PatrolHound = world.hounds[0]
	world.hounds[1].set_physics_process(false)
	world.hounds[1].hide()
	place_player(1140, 1)
	await physics(10)
	await until(func() -> bool: return hound.action_state() == &"tell")
	await until(func() -> bool: return hound.visual.event_active(&"flash_amber"))
	await physics(2)
	await save("02-hound-windup-amber-tell")
	await until(func() -> bool: return hound.airborne_attack)
	world.player.invulnerability = 0.9
	await physics(9)
	await save("03-hound-pounce-airborne")
	await until(func() -> bool: return hound.action_state() == &"whiff")
	world.player.facing = 1 if hound.global_position.x > world.player.global_position.x else -1
	await physics(4)
	await save("04-hound-whiff-weak-point")
	await tap(&"attack")
	await until(func() -> bool: return world.player.attack_active())
	await physics(1)
	await save("05-strike-1-spark-hitstop")
	for strike in [2, 3]:
		await until(func() -> bool: return world.player.attack_time >= world.player.strike_buffer_from[world.player.combo_step - 1])
		await tap(&"attack")
		await until(func() -> bool: return world.player.combo_step == strike and world.player.attack_active())
		await physics(1)
		await save("0%d-strike-%d-spark-hitstop" % [strike + 4, strike])
	await until(func() -> bool: return hound.action_state() == &"dead")
	# Elias backs away to watch the overload (GDD anchor moment).
	await until(func() -> bool: return world.player.combo_step == 0 and world.player.can_act())
	var away := &"move_left" if hound.global_position.x >= world.player.global_position.x else &"move_right"
	press(away)
	await physics(45)
	release(away)
	print("CAPTURE_SLICE elias x=%.0f hound x=%.0f" % [world.player.global_position.x, hound.global_position.x])
	await until(func() -> bool: return hound.visual.tick >= 150)
	await until(func() -> bool: return hound.visual.current().frames[hound.manifest.frame_at(&"death", hound.visual.tick)].drawing == "death_overload")
	await save("08-hound-overload-flash")
	await until(func() -> bool: return hound.action_state() == &"gone")
	await physics(3)
	await save("09-hound-explosion")
	await physics(8)
	await save("10-hound-explosion-late")
	# Pin: let the second hound land on Elias, then break it with K.
	await load_world()
	var second: PatrolHound = world.hounds[1]
	world.hounds[0].set_physics_process(false)
	world.hounds[0].hide()
	place_player(2120, 1)
	world.current_layer = 1
	world.player.collision_mask = 2
	world.apply_layer()
	await physics(2)
	world.current_layer = 0
	world.player.collision_mask = 1
	world.apply_layer()
	await until(func() -> bool: return second.action_state() == &"pin" or second.action_state() == &"whiff", 900)
	await physics(10)
	await save("11-hound-pin")
	await tap(&"push")
	await physics(8)
	await save("12-pin-broken-by-push")


## 3. Layer seam sweeping outward from Elias, Present -> Memory.
func shot_seam() -> void:
	await load_world()
	place_player(900, 1)
	for hound in world.hounds:
		hound.set_physics_process(false)
	await physics(40)
	await save("13-present-before-switch")
	world.try_switch_layer()
	# PNG encoding stalls frames, so hold the 0.22 s sweep at fixed points.
	for t in [0.15, 0.35, 0.6]:
		world.seam.hold_at(t)
		await process_frame
		await save("14-seam-sweep-%02d" % int(t * 100))
	world.seam.resume()
	await physics(30)
	await save("15-memory-after-switch")


## 4. Run cycle, jump apex in the light shaft, landing dust.
func shot_movement() -> void:
	await load_world()
	place_player(560, 1)
	for hound in world.hounds:
		hound.set_physics_process(false)
	await physics(10)
	press(&"move_right")
	await physics(40)
	await save("16-run")
	press(&"jump")
	await until(func() -> bool: return world.player.velocity.y > -60.0)
	await save("17-jump-apex-light-shaft")
	release(&"jump")
	await until(func() -> bool: return world.player.is_on_floor())
	await physics(2)
	await save("18-landing-dust")
	release(&"move_right")
	await physics(30)
