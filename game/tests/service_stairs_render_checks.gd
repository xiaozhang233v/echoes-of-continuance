extends "res://tests/service_stairs_checks.gd"
var folder := ProjectSettings.globalize_path("res://../production/qa/evidence/service-stairs-v022")

func capture_pair(label: String) -> void:
	world.set_physics_process(false)
	world.player.set_physics_process(false)
	world.camera.force_update_scroll()
	var before: Vector2 = world.player.position
	var canvas: Transform2D = world.get_global_transform_with_canvas()
	for era in 2:
		world.cooldown_remaining = 0
		if world.current_layer != era: check(world.try_switch_layer(),"Q captures era %d at %s" % [era,label])
		world.player.queue_redraw()
		world.scenery.queue_redraw()
		world.get_node("InteractiveScenery").queue_redraw()
		world.hud.set_status(world.player.health,era,0)
		world.hud.set_transition(0,0)
		for i in 8: await process_frame
		await RenderingServer.frame_post_draw
		check(not world.hud.prompt_label.text.begins_with("[ E ]"),"stairs show navigation keys instead of an interaction key")
		check(not world.hud.prompt_label.text.contains("STAIRS_"),"stair instructions are translated")
		var frame: Image = root.get_texture().get_image()
		var name := label+("-present" if era==0 else "-memory")
		check(frame.save_png(folder+"/"+name+".png")==OK,"save "+name)
		check(world.player.position==before and world.get_global_transform_with_canvas()==canvas,"same player and camera coordinates in "+name)
	world.player.set_physics_process(true)
	world.set_physics_process(true)
	await frames(3)

func run() -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	await reset_world()
	world.anchor_acquired = true
	world.progress.local_power_restored = true
	world.gate.collision_layer = 0
	world.player.position = Vector2(3115,586)
	world.player.velocity = Vector2.ZERO
	world.player.reset_physics_interpolation()
	world.camera.position_smoothing_enabled = false
	await frames(15)
	await board_stairs()
	check(await walk(3330),"rendered lower flight can be walked")
	await capture_pair("lower")
	check(await walk(3570),"rendered turning platform is reachable")
	await capture_pair("turn")
	check(await walk(3300),"rendered upper flight can be walked")
	await capture_pair("return")
	check(await walk(3075),"rendered upper platform is reachable")
	await capture_pair("top")
	check(await walk(3570),"rendered return flight can be descended")
	await tap_drop()
	await frames(65)
	check(await walk(3260),"rendered S drop returns to the ground")
	await capture_pair("ground")
	print("SERVICE STAIRS RENDER CHECKS PASSED (%d)" % checks if failures.is_empty() else "SERVICE STAIRS RENDER CHECKS FAILED %d/%d" % [failures.size(),checks])
	quit(0 if failures.is_empty() else 1)
