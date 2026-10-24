extends "res://tests/action_checks.gd"

func layout_frames() -> void:
	for i in 12: await process_frame

func run() -> void:
	await reset_world()
	world.set_physics_process(false)
	world.player.set_physics_process(false)
	var hud = world.hud
	check(hud.has_method("set_objectives"),"task sidebar accepts several independent objective texts")
	if hud.has_method("set_objectives"):
		var view_before := root.canvas_transform
		var player_before: Vector2 = world.player.position
		var tasks: Array[String] = [
			"BRANCH ONE / Investigate the recovery ward. Read the damaged records and compare the intact equipment with its physical remains.",
			"BRANCH TWO / Follow the maintenance route. Locate the local circuit and trace its cable to the isolated gate mechanism.",
			"BRANCH THREE / Inspect the security station. Find the surviving evidence and return after checking the other two routes."]
		hud.set_objectives(tasks)
		await layout_frames()
		check(hud.objective_labels.size() == 3,"all three branch instructions remain present")
		var panel: Rect2 = hud.objective_panel.get_global_rect()
		check(panel.position.x <= 24 and panel.position.y > 100 and panel.position.y < 240,"task list occupies the far-left upper-middle screen area")
		check(panel.size.x >= 1280.0 / 6 and panel.size.x <= 1280.0 / 5,"long text wraps inside the requested narrow screen fraction")
		var previous_bottom := -INF
		var no_overlap := true
		for label: Label in hud.objective_labels:
			var box := label.get_global_rect()
			no_overlap = no_overlap and box.position.y >= previous_bottom and box.size.x <= panel.size.x - 16
			previous_bottom = box.end.y
		check(no_overlap,"wrapped branch entries do not overlap or widen the task panel")
		check(panel.end.y < 610,"multi-branch task list leaves the health and cooldown area clear")
		var multi_height := panel.size.y
		var long_tasks: Array[String] = []
		for task in tasks: long_tasks.append(task + " " + "Additional route details remain readable through scrolling. ".repeat(12))
		hud.set_objectives(long_tasks)
		await layout_frames()
		var scroll: ScrollContainer = hud.objective_scroll
		var bar := scroll.get_v_scroll_bar()
		check(bar.max_value > bar.page,"overflow has a real scrollable path instead of clipped text")
		var wheel := InputEventMouseButton.new()
		wheel.position = scroll.get_global_rect().get_center()
		wheel.global_position = wheel.position
		wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
		wheel.pressed = true
		root.push_input(wheel,true)
		wheel = wheel.duplicate()
		wheel.pressed = false
		root.push_input(wheel,true)
		await layout_frames()
		check(scroll.scroll_vertical > 0,"mouse-wheel input reaches the task list through the HUD overlay")
		scroll.scroll_vertical = 100000
		await layout_frames()
		var last: Label = hud.objective_labels.back()
		check(last.get_global_rect().end.y <= scroll.get_global_rect().end.y + 2,"scrolling reaches the final lines of the third branch")
		var short_tasks: Array[String] = ["Return to the cabinet."]
		hud.set_objectives(short_tasks)
		await layout_frames()
		check(hud.objective_panel.size.y < multi_height and hud.objective_scroll.scroll_vertical == 0,"shorter task content shrinks the sidebar and resets stale scrolling")
		check(root.canvas_transform == view_before and world.player.position == player_before,"task layout does not move the camera or gameplay scene")
	print("OBJECTIVE LAYOUT CHECKS PASSED (%d)" % checks if failures.is_empty() else "OBJECTIVE LAYOUT CHECKS FAILED %d/%d" % [failures.size(),checks])
	quit(0 if failures.is_empty() else 1)
