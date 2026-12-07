extends SceneTree
## Windowed, deterministic old/new motion evidence with the real texel-1 player.
## Copy this same script to the 98c5274 project before capturing that project.
##   godot --path game -s res://tests/capture_motion_compare.gd -- --out=<absolute directory> --label=new
const DT := 1.0 / 60.0
const FLOOR_Y := 600.0
const ORIGIN_X := 420.0

var stage: Node2D
var player: EchoPlayer
var caption: Label
var out_dir := ""
var label := "new"
var samples: Array[String] = ["scenario,frame,x,y,vx,vy,clip,clip_tick,facing,rate"]


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Motion evidence requires a real window renderer.")
		quit(1)
		return
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="): out_dir = arg.trim_prefix("--out=")
		elif arg.begins_with("--label="): label = arg.trim_prefix("--label=")
	if out_dir.is_empty():
		out_dir = ProjectSettings.globalize_path("res://../production/qa/evidence/slice-review-2026-11-03/stage-2/frames-" + label)
	DirAccess.make_dir_recursive_absolute(out_dir)
	root.size = Vector2i(1280, 720)
	SliceWorld.new().configure_input()
	build_stage()
	# Let the actual window render before sampling any action.
	for i in 60: await process_frame
	await capture("run-start", 36)
	await capture("run-stop", 36)
	await capture("turn", 36)
	await capture("light-land", 48)
	await capture("heavy-land", 64)
	await capture("jump", 76)
	var log_file := FileAccess.open(out_dir.path_join("samples.csv"), FileAccess.WRITE)
	log_file.store_string("\n".join(samples) + "\n")
	print("CAPTURE_MOTION_COMPARE %s: %d rendered frames -> %s" % [label, samples.size() - 1, out_dir])
	quit()


func build_stage() -> void:
	stage = Node2D.new()
	root.add_child(stage)
	var background := Polygon2D.new()
	background.polygon = PackedVector2Array([Vector2.ZERO, Vector2(1280, 0), Vector2(1280, 720), Vector2(0, 720)])
	background.color = Color("172332")
	stage.add_child(background)
	for x in range(0, 1281, 40):
		var line := Line2D.new()
		line.points = PackedVector2Array([Vector2(x, 140), Vector2(x, FLOOR_Y)])
		line.default_color = Color("25384b")
		line.width = 1.0
		stage.add_child(line)
	for y in range(160, 601, 40):
		var line := Line2D.new()
		line.points = PackedVector2Array([Vector2(0, y), Vector2(1280, y)])
		line.default_color = Color("25384b")
		line.width = 1.0
		stage.add_child(line)
	var floor_art := Polygon2D.new()
	floor_art.polygon = PackedVector2Array([Vector2(0, FLOOR_Y), Vector2(1280, FLOOR_Y), Vector2(1280, 720), Vector2(0, 720)])
	floor_art.color = Color("344454")
	stage.add_child(floor_art)
	var floor_body := StaticBody2D.new()
	floor_body.collision_layer = 1
	var shape := CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	rectangle.size = Vector2(3000, 80)
	shape.shape = rectangle
	floor_body.position = Vector2(640, FLOOR_Y + 40)
	floor_body.add_child(shape)
	stage.add_child(floor_body)
	var origin := Line2D.new()
	origin.points = PackedVector2Array([Vector2(ORIGIN_X, 160), Vector2(ORIGIN_X, FLOOR_Y)])
	origin.default_color = Color("c58b56")
	origin.width = 2.0
	stage.add_child(origin)
	caption = Label.new()
	caption.position = Vector2(32, 24)
	caption.add_theme_font_size_override("font_size", 22)
	stage.add_child(caption)
	var legend := Label.new()
	legend.position = Vector2(32, 645)
	legend.add_theme_font_size_override("font_size", 20)
	legend.text = "Real player_texel1 | fixed camera | 40 px grid | 60 physics ticks/s"
	stage.add_child(legend)


func reset_player() -> void:
	for action in ["move_left", "move_right", "jump", "attack", "dodge", "push", "pulse"]:
		Input.action_release(action)
	if is_instance_valid(player):
		player.queue_free()
		await process_frame
	player = load("res://player/player_texel1.tscn").instantiate()
	stage.add_child(player)
	player.set_physics_process(false)
	player.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	player.position = Vector2(ORIGIN_X, FLOOR_Y - player.body_size.y / 2.0)
	player.velocity = Vector2.ZERO
	for i in 6:
		await physics_frame
		player._physics_process(DT)


func axis(direction: int) -> void:
	Input.action_release("move_left")
	Input.action_release("move_right")
	if direction != 0:
		Input.action_press("move_right" if direction > 0 else "move_left")


func capture(scenario: String, frames: int) -> void:
	await reset_player()
	if scenario in ["run-stop", "turn"]:
		axis(1)
		for i in 36:
			await physics_frame
			player._physics_process(DT)
		# Preserve the run state while aligning both takes to the same origin.
		player.position.x = ORIGIN_X
	if scenario == "light-land":
		player.position.y -= 48.0
		player.velocity = Vector2(player.speed, 120)
		player.was_on_floor = false
		player.air_apex_y = player.position.y
		axis(1)
	elif scenario == "heavy-land":
		player.position.y = 125.0
		player.velocity = Vector2.ZERO
		player.was_on_floor = false
		player.air_apex_y = player.position.y
	elif scenario == "jump":
		Input.action_press("jump")
	for i in frames:
		if scenario == "run-start": axis(1)
		elif scenario == "run-stop": axis(0)
		elif scenario == "turn":
			if i in [0, 7]: axis(-1)
			elif i in [3, 10]: axis(1)
		elif scenario == "heavy-land" and player.visual.clip_name == &"heavy_land":
			axis(1)
		await physics_frame
		player._physics_process(DT)
		caption.text = "%s | %s | tick %02d\nclip %s : %d  rate %.2f  facing %d\nx %.2f  y %.2f  vx %.2f  vy %.2f" % [label.to_upper(), scenario, i, player.visual.clip_name, player.visual.tick, player.visual.rate, player.facing, player.position.x - ORIGIN_X, FLOOR_Y - player.body_size.y / 2.0 - player.position.y, player.velocity.x, player.velocity.y]
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		var path := out_dir.path_join("%s-%03d.png" % [scenario, i])
		if image.save_png(path) != OK:
			push_error("Cannot save " + path)
			quit(1)
			return
		samples.append("%s,%d,%.4f,%.4f,%.4f,%.4f,%s,%d,%d,%.4f" % [scenario, i, player.position.x, player.position.y, player.velocity.x, player.velocity.y, player.visual.clip_name, player.visual.tick, player.facing, player.visual.rate])
