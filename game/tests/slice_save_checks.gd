extends SceneTree
## godot --headless --path game --fixed-fps 60 -s res://tests/slice_save_checks.gd

const Save := preload("res://slice/slice_save.gd")
const TITLE := preload("res://ui/main_menu/main_menu.tscn")

var save_path := OS.get_temp_dir().path_join("echoes-slice-%d-%d.json" % [OS.get_process_id(), Time.get_ticks_usec()])
var failures := 0
var checks := 0
var display: Node


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	display = root.get_node("PixelDisplay")
	var menu := await open_title()
	check(not menu.get_node("%ContinueGame").is_visible_in_tree() and focus_is(menu, &"NewGame"), "a fresh title hides Continue and starts on New Game")
	await tap(KEY_ENTER)
	var world := await wait_for_slice()
	if world == null:
		finish()
		return
	check(Save.read(save_path).get("checkpoint") == "r1_start", "New Game writes the initial checkpoint (%s)" % error_string(world._save_error))
	world.rooms[&"r1"]._read_label(null)
	world.hud.close_card()
	check(Save.read(save_path).get("label_read") == true, "reading the label saves its milestone")
	world.reach_checkpoint(&"r2_entry")
	world.rooms[&"r2"]._spring(null)
	clear_encounter(world)
	world.reach_checkpoint(&"r3_entry")
	world.rooms[&"r3"]._take_anchor(null)
	world.hud.close_card()
	check(Save.read(save_path).get("anchor_acquired") == true, "taking the Anchor saves ownership")
	world.reach_checkpoint(&"r3_exit")
	world.reach_checkpoint(&"r5_entry")
	var staff = world.rooms[&"r5"]
	staff._operate(null, &"a")
	staff._operate(null, &"c")
	var partial := Save.read(save_path)
	check(partial.get("checkpoint") == "r5_entry" and partial.get("r5_step") == 2, "both valid breakers autosave")
	var invalid := partial.duplicate(true)
	invalid.r5_step = 2.5
	check(Save.write(invalid, save_path) == ERR_INVALID_DATA and Save.read(save_path) == partial, "invalid writes preserve the valid checkpoint")

	menu = await open_title()
	check(menu.get_node("%ContinueGame").is_visible_in_tree() and focus_is(menu, &"ContinueGame") and "Staff quarters" in menu.get_node("%SaveDetails").text, "title shows and focuses Continue with the saved room")
	await tap(KEY_ENTER)
	world = await wait_for_slice()
	if world == null:
		finish()
		return
	staff = world.rooms[&"r5"]
	check(world.checkpoint_id == &"r5_entry" and world.player.position.distance_to(world.checkpoint_position) < 4.0, "Continue returns to the saved checkpoint")
	check(world.anchor_acquired and not world.rooms[&"r3"].anchor_spot.enabled and world.rooms[&"r1"].label_read, "Continue restores the Anchor and label")
	check(world.cleared_encounters.has(&"c1") and world.rooms[&"r2"].scout.action_state() == &"gone" and world.rooms[&"r2"].sprung, "Continue keeps the ambush cleared")
	check(world.rooms[&"r2"].sliding_door.body.collision_layer == 0, "the cleared corridor door restores open")
	check(staff.progress == [&"a", &"c"], "Continue restores partial breaker progress")
	staff._operate(null, &"lever")
	staff._power_on()
	world.reach_checkpoint(&"r6_entry")
	world.enter_encounter(&"c2")
	clear_encounter(world)
	var service = world.rooms[&"r6"]
	service._physics_process(0.0)
	service._enter_c3()
	check(Save.read(save_path).get("checkpoint") == "r6_c3", "clearing C2 unlocks and saves the C3 checkpoint")
	world.reach_checkpoint(&"r7_entry")
	world.reach_checkpoint(&"r7_f2")
	var hydraulics = world.rooms[&"r7"]
	hydraulics._operate(null, &"power")
	hydraulics._operate(null, &"distributor")
	for frame in 84:
		await physics_frame
		if is_equal_approx(hydraulics.bridge.position.y, hydraulics.F2):
			break
	hydraulics._operate(null, &"pin")
	hydraulics._operate(null, &"distributor")
	var locked := Save.read(save_path)
	check(locked.get("r7") == {"power_on": true, "to_bridge": false, "latched": true}, "hydraulics saves power, pin, and gate supply")
	world.reach_checkpoint(&"r6_entry")
	check(Save.read(save_path) == locked, "backtracking preserves the later checkpoint")

	menu = await open_title()
	await tap(KEY_ENTER)
	world = await wait_for_slice()
	if world == null:
		finish()
		return
	hydraulics = world.rooms[&"r7"]
	check(world.checkpoint_id == &"r7_f2" and world.current_layer == 0 and world.player.position.distance_to(world.checkpoint_position) < 4.0, "the F2 checkpoint restores on the Present layer")
	check(hydraulics.latched and hydraulics.gate_supplied() and is_equal_approx(hydraulics.bridge.position.y, hydraulics.F2), "the locked bridge and supplied gate restore together")
	check(world.rooms[&"r5"].is_powered and world.rooms[&"r6"].powered, "R5 keeps R6 powered after reload")
	check(world.rooms[&"r5"].sliding_door.body.collision_layer == 0, "the powered service door restores open")
	await tap(KEY_ESCAPE)
	check(paused and world.pause_menu.get_node("%SaveInfo").is_visible_in_tree(), "Esc pauses and displays the checkpoint status")
	await tap(KEY_ESCAPE)
	check(not paused and not world.pause_menu.visible, "Esc resumes from the pause menu")
	world.reach_checkpoint(&"r8_entry")
	world.rooms[&"r8"]._end(null)
	var completed := Save.read(save_path)
	check(completed.get("finished") == true, "reaching the ending saves completion")
	menu = await open_title()
	await tap(KEY_S)
	await tap(KEY_ENTER)
	check(focus_is(menu, &"CancelNewGame"), "New Game opens a confirmation with Cancel selected")
	await tap(KEY_ESCAPE)
	check(Save.read(save_path) == completed and focus_is(menu, &"NewGame"), "cancelling leaves the completed run on disk")
	await tap(KEY_W)
	await tap(KEY_ENTER)
	world = await wait_for_slice()
	if world == null:
		finish()
		return
	check(world.hud.ending and world.rooms[&"r8"].ended, "Continue restores the completion screen")
	await process_frame
	await tap(KEY_DOWN)
	check(world.hud.title_button.is_visible_in_tree() and focus_is(world.hud.title_button, world.hud.title_button.name), "the saved run can return to the title with the keyboard")
	await tap(KEY_ENTER)
	for frame in 10:
		await process_frame
	check(active_scene() is Control and active_scene().scene_file_path == TITLE.resource_path, "the ending opens the title screen")
	menu = await open_title()
	await tap(KEY_S)
	await tap(KEY_ENTER)
	await tap(KEY_S)
	await tap(KEY_ENTER)
	world = await wait_for_slice()
	if world == null:
		finish()
		return
	check(Save.read(save_path).get("checkpoint") == "r1_start" and not world.anchor_acquired, "confirming New Game replaces the prior checkpoint")

	var corrupt := FileAccess.open(save_path, FileAccess.WRITE)
	corrupt.store_string("{broken")
	corrupt.close()
	menu = await open_title()
	check(not menu.get_node("%ContinueGame").is_visible_in_tree() and not menu.get_node("%Status").text.is_empty(), "an unreadable save hides Continue and reports the issue")
	finish()


func open_title() -> Control:
	var menu := TITLE.instantiate() as Control
	menu.save_path = save_path
	var old_scene := active_scene()
	if old_scene == null:
		change_scene_to_node(menu)
	else:
		display.change_scene_to_node_from(old_scene, menu)
	await scene_changed
	if DisplayServer.get_name() != "headless":
		display.adopt(menu)
	await process_frame
	return menu


func active_scene() -> Node:
	if is_instance_valid(current_scene):
		return current_scene
	if is_instance_valid(display.viewport) and display.viewport.get_child_count() > 0:
		return display.viewport.get_child(0)
	return null


func wait_for_slice() -> VerticalSlice:
	for frame in 300:
		await process_frame
		var world := active_scene() as VerticalSlice
		if world != null:
			return world
	check(false, "the title launches the vertical slice")
	return null


func focus_is(control: Control, expected: StringName) -> bool:
	var focus := control.get_viewport().gui_get_focus_owner()
	return focus != null and focus.name == expected


func tap(key: Key) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = key
		event.physical_keycode = key
		event.pressed = pressed
		Input.parse_input_event(event)
		await process_frame


func clear_encounter(world: VerticalSlice) -> void:
	for enemy in world.enemies:
		if enemy.get("encounter") == world.active_encounter:
			enemy.mark_cleared()
	world._check_encounter_cleared()


func check(condition: bool, description: String) -> void:
	checks += 1
	if not condition:
		failures += 1
	print("PASS " if condition else "FAIL ", description)


func finish() -> void:
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(save_path)
	print("SLICE SAVE CHECKS %d/%d" % [checks - failures, checks])
	quit(1 if failures else 0)
