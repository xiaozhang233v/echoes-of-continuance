extends SceneTree
## ONE windowed launch that captures the background seam sweep and quits by
## itself (the lead's rule: no repeated windows): every room in both layers
## (its camera frame tiled with 1280x720 views), every room-to-room boundary
## in both layers, and the layer seam held mid-reveal at three joins.
## Headless, it runs the same staging and prints the shot list without
## saving, so the script can be fixed without opening a window.
##   godot --path game --windowed -s res://tests/capture_seam_sweep.gd -- --window=1280x720
## Output: production/qa/evidence/slice-seam-sweep/NN-name.png
## Staging: one slice, intro skipped, the Anchor taken and R5's power on (R6
## lit); enemies frozen; the camera's follow is off and each shot sets its
## centre; Elias is parked out of view except in the seam shots.

const VIEW := Vector2(1280, 720)
## Seam shots: [name, Elias x, his floor, camera centre, from layer].
const SEAMS := [
	["seam-r1-r2-pillar", 1590.0, 600.0, Vector2(1664, 360), 0],
	["seam-r3-corridor-step", 6250.0, 600.0, Vector2(6100, 360), 0],
	["seam-r7-shaft", 15560.0, 600.0, Vector2(15744, 200), 1],
]

var out_dir := ""
var world: VerticalSlice
var display: Node
var shots: Array[String] = []
var headless := false


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	headless = DisplayServer.get_name() == "headless"
	var window := Vector2i(1280, 720)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--window="):
			var parts := arg.trim_prefix("--window=").split("x")
			window = Vector2i(int(parts[0]), int(parts[1]))
		elif arg.begins_with("--out="):
			out_dir = arg.trim_prefix("--out=")
	if out_dir.is_empty():
		out_dir = ProjectSettings.globalize_path("res://").path_join("../production/qa/evidence/slice-seam-sweep")
	if not headless:
		DirAccess.make_dir_recursive_absolute(out_dir)
		root.get_window().size = window
	display = root.get_node("PixelDisplay")
	SliceWorld.new().configure_input()
	await load_slice()
	for id: StringName in SliceLayout.ROOMS:
		for layer in 2:
			var frame: Rect2 = world.rooms[id].frame_rect
			var k := 0
			for centre in views(frame):
				k += 1
				await shoot("%s-%s-%d" % [id, layer_name(layer), k], centre, layer)
	var ids: Array = SliceLayout.ROOMS.keys()
	for i in ids.size() - 1:
		var left := SliceLayout.room(ids[i])
		var right := SliceLayout.room(ids[i + 1])
		for layer in 2:
			await shoot("boundary-%s-%s-%s" % [ids[i], ids[i + 1], layer_name(layer)], Vector2(left.x1, right.ground - 240.0), layer)
	for spec: Array in SEAMS:
		await shoot_seam(spec[0], spec[1], spec[2], spec[3], spec[4])
	print("CAPTURE_SEAM_SWEEP %d shots %s -> %s" % [shots.size(), "planned (headless)" if headless else "saved", out_dir])
	quit()


func load_slice() -> void:
	for action in ["move_left", "move_right", "jump", "attack", "dodge", "push", "switch_layer", "interact"]:
		Input.action_release(action)
	world = load("res://slice/vertical_slice.tscn").instantiate()
	world.skip_intro = true
	if headless:
		root.add_child(world)
	else:
		root.add_child(world)
		current_scene = world
		display.adopt(world)
	await physics(3)
	world.anchor_acquired = true
	world.rooms[&"r5"]._power_on()
	for enemy in world.enemies:
		if is_instance_valid(enemy): enemy.set_physics_process(false)
	world.camera.set_physics_process(false)
	park()
	# R6's lights come on one by one after the power: let them all settle.
	await physics(240)
	world.hud.clear_head()


func physics(count: int) -> void:
	for i in count:
		await physics_frame


## Camera centres that tile [param frame] with screen-sized views.
func views(frame: Rect2) -> Array[Vector2]:
	var result: Array[Vector2] = []
	for y in spread(frame.position.y + VIEW.y / 2.0, frame.end.y - VIEW.y / 2.0, VIEW.y):
		for x in spread(frame.position.x + VIEW.x / 2.0, frame.end.x - VIEW.x / 2.0, VIEW.x):
			result.append(Vector2(x, y))
	return result


func spread(lo: float, hi: float, step: float) -> Array[float]:
	var count := maxi(1, ceili((hi - lo) / step - 0.001) + 1)
	var result: Array[float] = []
	for i in count:
		result.append(lo if count == 1 else lerpf(lo, hi, float(i) / (count - 1)))
	return result


func layer_name(layer: int) -> String:
	return "present" if layer == 0 else "memory"


func set_layer(layer: int) -> void:
	world.current_layer = layer
	world.player.current_layer = layer
	world.player.collision_mask = 1 << layer
	world.apply_layer()
	world.backdrop.memory = layer == 1


## Elias out of the way: standing at R1's spawn, hidden.
func park() -> void:
	place(SliceLayout.room(&"r1").x0 + 400.0, 600.0)
	world.player.visible = false


func place(x: float, ground: float) -> void:
	var p := world.player
	p.position = Vector2(x, ground - p.body_size.y / 2.0)
	p.velocity = Vector2.ZERO
	p.reset_physics_interpolation()


func look(centre: Vector2) -> void:
	world.camera.global_position = centre
	world.camera.offset = Vector2.ZERO
	world.camera.reset_smoothing()
	world.camera.force_update_scroll()


func shoot(shot: String, centre: Vector2, layer: int) -> void:
	set_layer(layer)
	look(centre)
	await physics(3)
	await save(shot, centre, layer)


## The reveal from [param from_layer] held at 40 %, Elias at the join.
func shoot_seam(shot: String, x: float, ground: float, centre: Vector2, from_layer: int) -> void:
	set_layer(from_layer)
	world.player.visible = true
	place(x, ground)
	look(centre)
	await physics(20)
	world.cooldown_remaining = 0.0
	if not world.try_switch_layer():
		print("CAPTURE_SEAM_SWEEP switch refused at ", shot)
	world.seam.hold_at(0.4)
	await process_frame
	await save(shot, centre, from_layer)
	world.seam.resume()
	await physics(60)
	park()


func save(shot: String, centre: Vector2, layer: int) -> void:
	shots.append(shot)
	if headless:
		print("shot %02d %s  centre %s  layer %s" % [shots.size(), shot, centre, layer_name(layer)])
		return
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	image.save_png(out_dir.path_join("%02d-%s.png" % [shots.size(), shot]))
