extends "res://tests/laboratory_render_checks.gd"

func capture(label: String, layer: int) -> Image:
    world.pressure.queue_redraw()
    return await super.capture(label,layer)

func reset_states(active: bool) -> void:
    world.progress.log_read = active
    world.anchor_acquired = active
    world.progress.local_power_restored = active
    world.progress.exit_opened = false
    world.pressure.restore_state({"a_open":not active,"b_open":active,"latched":active,"to_bridge":false})
    world.pressure.pump_on = active

func run() -> void:
    folder = ProjectSettings.globalize_path("res://../production/qa/evidence/art-v024/props")
    DirAccess.make_dir_recursive_absolute(folder)
    world = load("res://opening/opening.tscn").instantiate()
    world.testing = true
    root.add_child(world)
    await process_frame
    world.new_game()
    world.set_physics_process(false)
    world.player.set_physics_process(false)
    world.player.hide()
    for unit in world.units:
        unit.set_physics_process(false)
        unit.set_process(false)
        unit.hide()
    world.camera.enabled = false
    var camera := Camera2D.new()
    camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
    camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
    root.add_child(camera)
    camera.zoom = Vector2(3,3)
    camera.position_smoothing_enabled = false
    camera.make_current()
    world.elapsed = 12
    world.hud.hide()
    var art = world.get_node("InteractiveScenery")
    check(art.z_index>world.stairs.z_index and art.z_index<=world.player.z_index and art.get_index()<world.player.get_index(),"controls stay readable in front of stairs and behind the player")
    var ids := [&"log",&"anchor",&"circuit",&"valve_a",&"valve_b",&"pump",&"distributor",&"pin",&"exit"]
    for id in ids:
        reset_states(false)
        var at: Vector2 = art.display_state(id,false).at
        world.player.position = at
        world.player.reset_physics_interpolation()
        camera.position = at+Vector2(0,-35)
        camera.reset_physics_interpolation()
        for i in 4: await physics_frame
        camera.force_update_scroll()
        for i in 3: await process_frame
        var bounds := Rect2(at+Vector2(-53,-62),Vector2(106,93))
        if id==&"log": bounds = Rect2(at+Vector2(-20,-43),Vector2(40,73))
        var matrix: Transform2D = world.get_global_transform_with_canvas()
        var before: Image = await capture(str(id)+"-present-before",0)
        var reference: Image = await capture(str(id)+"-memory",1)
        reset_states(true)
        if id==&"distributor": world.pressure.to_bridge = true
        for i in 3: await physics_frame
        var after: Image = await capture(str(id)+"-present-after",0)
        var memory_after: Image = await capture(str(id)+"-memory-after-action",1)
        var change := difference(before,after,bounds)
        print("PROP ",id," state image difference=",change)
        check(change>0.0001,"visible mechanical/indicator change for "+str(id))
        check(difference(reference,memory_after,bounds)<0.000001,"Memory reference is independent of Present actions for "+str(id))
        check(world.get_global_transform_with_canvas()==matrix,"state/era never moves the prop camera "+str(id))
    print("INTERACTIVE RENDER CHECKS PASSED (%d)" % checks if failures.is_empty() else "INTERACTIVE RENDER CHECKS FAILED")
    quit(0 if failures.is_empty() else 1)
