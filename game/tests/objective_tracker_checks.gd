extends "res://tests/action_checks.gd"

func press_toggle(echo: bool = false) -> void:
	var key := InputEventKey.new()
	key.physical_keycode = KEY_T
	key.keycode = KEY_T
	key.pressed = true
	key.echo = echo
	root.push_input(key,true)
	key = key.duplicate()
	key.pressed = false
	key.echo = false
	root.push_input(key,true)

func run() -> void:
	await reset_world()
	check(world.has_method("objective_state"),"live world provides task identities and completion states")
	if not world.has_method("objective_state"):
		print("OBJECTIVE TRACKER CHECKS FAILED")
		quit(1)
		return
	world.anchor_acquired = true
	world.progress.local_power_restored = true
	world.checkpoint_id = "pressure"
	world.player.position = Vector2(3160,586)
	world.player.set_physics_process(false)
	world.hud.set_task_state(world.objective_state(),true)
	var tracker = world.hud.objective_panel
	await frames(3)
	check(tracker.displayed.id == "pressure_supply" and tracker.rows.size() == 3,"parallel pump objectives are present during normal world updates")
	check(tracker.rows.all(func(row): return row.marker.completion == 0),"unfinished tasks have hollow markers")
	world.activate_item(&"valve_a")
	await frames(6)
	world.activate_item(&"valve_b")
	await frames(40)
	check(tracker.rows[0].marker.pulse == 0,"another parallel completion cannot leave the first marker glow frozen")
	world.activate_item(&"valve_a")
	await frames(5)
	world.activate_item(&"valve_a")
	await frames(4)
	world.activate_item(&"valve_a")
	await frames(35)
	check(not tracker.rows[0].completed and tracker.rows[0].marker.pulse == 0,"quickly undoing a completed task clears its success glow")
	world.activate_item(&"valve_b")
	await frames(30)
	world.activate_item(&"valve_a")
	await frames(24)
	check(tracker.rows[0].marker.completion == 1,"real valve completion fills its marker")
	check(tracker.rows[0].modulate.a > 0.4 and tracker.rows[0].modulate.a < 0.55,"completed task fades while parallel requirements remain")
	check(tracker.rows[1].modulate.a == 1 and tracker.rows[1].marker.completion == 0,"unfinished parallel task stays legible and hollow")
	var row_before = tracker.rows[0]
	await frames(20)
	check(tracker.rows[0] == row_before and tracker.displayed.id == "pressure_supply","repeated world updates do not recreate rows or skip unfinished tasks")
	world.activate_item(&"pump")
	world.activate_item(&"valve_b")
	await frames(14)
	check(tracker.transitioning and tracker.displayed.id == "pressure_supply","all requirements complete before the next stage transition")
	check(tracker.rows.all(func(row): return row.marker.completion == 1),"outgoing tasks visibly show filled completion markers")
	world.pause_game()
	var frozen_fade: float = tracker.content_alpha
	var frozen_offset: float = tracker.slide_offset
	press_toggle()
	await frames(20)
	check(tracker.content_alpha == frozen_fade and tracker.slide_offset == frozen_offset and not tracker.collapsed,"pause freezes transition and ignores the tracker hotkey")
	world.resume_game()
	await frames(60)
	check(tracker.displayed.id == "bridge" and tracker.rows.size() == 1 and not tracker.transitioning,"next objective settles after the completion transition")
	check(tracker.rows[0].marker.completion == 0 and is_equal_approx(tracker.content_alpha,1),"new task starts hollow and fully visible")
	world.activate_item(&"valve_a")
	await frames(3)
	check(tracker.displayed.id == "pressure_supply" and tracker.rows[0].marker.completion == 0,"reopening the leaking line restores the unmet task instead of faking completion")
	var view_before := root.canvas_transform
	var position_before: Vector2 = world.player.position
	var width_before: float = tracker.size.x
	var header_stable := true
	press_toggle()
	for i in 20:
		await frames(1)
		header_stable = header_stable and tracker.size.x == width_before and tracker.title_label.visible and tracker.title_label.modulate.a == 1
	check(tracker.collapsed and tracker.size.y <= 30 and not tracker.scroll.visible and header_stable,"T folds vertically while retaining full width and the OBJECTIVES header throughout")
	press_toggle(true)
	await frames(2)
	check(tracker.collapsed,"key-repeat events do not toggle the list repeatedly")
	world.activate_item(&"valve_a")
	await frames(3)
	press_toggle()
	await frames(20)
	check(not tracker.collapsed and tracker.displayed.id == "bridge" and tracker.scroll.visible,"reopening displays the latest task completed while hidden")
	check(root.canvas_transform == view_before and world.player.position == position_before,"folding never changes camera or world coordinates")
	world.activate_item(&"valve_a")
	await frames(3)
	world.activate_item(&"valve_a")
	await frames(3)
	world.restore_checkpoint()
	await frames(3)
	check(not tracker.transitioning and tracker.displayed.id == "pressure_supply" and tracker.rows[2].marker.completion == 0,"checkpoint reset clears transition and reflects the stopped pump")
	world.new_game()
	await frames(3)
	check(tracker.displayed.id == "anchor" and tracker.rows[0].marker.completion == 0,"new game clears stale task and marker progress")
	print("OBJECTIVE TRACKER CHECKS PASSED (%d)" % checks if failures.is_empty() else "OBJECTIVE TRACKER CHECKS FAILED %d/%d" % [failures.size(),checks])
	quit(0 if failures.is_empty() else 1)
