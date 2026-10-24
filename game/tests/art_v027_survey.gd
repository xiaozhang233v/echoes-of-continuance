extends "res://tests/laboratory_render_checks.gd"

func capture(label: String, layer: int) -> Image:
    world.pressure.queue_redraw()
    return await super.capture(label,layer)

func run() -> void:
    var stage := "before" if "--before" in OS.get_cmdline_user_args() else "after"
    folder = ProjectSettings.globalize_path("res://../production/qa/evidence/art-v027/"+stage)
    DirAccess.make_dir_recursive_absolute(folder)
    world = load("res://opening/opening.tscn").instantiate()
    world.testing = true
    root.add_child(world)
    await process_frame
    check(world.scenery.get_node("LabArchitecture").get_script()!=null,"authored architecture script is loaded")
    check(world.scenery.get_node("LabFrontage").get_script()!=null,"foreground glass script is loaded")
    world.new_game()
    world.set_physics_process(false)
    world.player.set_physics_process(false)
    for unit in world.units:
        unit.set_physics_process(false)
        unit.set_process(false)
    world.camera.position_smoothing_enabled = false
    world.elapsed = 12
    world.anchor_acquired = true
    world.hud.hide()
    var locations := [
        ["01-ward-start",Vector2(-2150,586)],["02-ward-mid",Vector2(-1750,586)],
        ["03-ward-end",Vector2(-1300,586)],["04-hall",Vector2(-850,586)],
        ["05-threshold",Vector2(-500,586)],["06-prototype",Vector2(-90,586)],
        ["07-collapse",Vector2(650,586)],["08-transfer",Vector2(1210,586)],
        ["09-power",Vector2(1830,440)],["10-staff",Vector2(2130,586)],
        ["11-inspection",Vector2(2580,586)],["12-service",Vector2(3060,586)],
        ["13-stairs",Vector2(3420,470)],["14-pressure-west",Vector2(3850,406)],
        ["15-bridge",Vector2(4230,406)],["16-pressure-east",Vector2(4700,270)],
        ["17-exit",Vector2(5050,406)],["18-upper-stairs",Vector2(3075,246)]
    ]
    for location in locations:
        world.camera.position.x = 0
        await pose(location[1])
        var before: Transform2D = world.get_global_transform_with_canvas()
        await capture(location[0]+"-present",0)
        await capture(location[0]+"-memory",1)
        check(world.get_global_transform_with_canvas()==before,"survey uses identical framing at "+location[0])
    world.pressure.a_open = false
    world.pressure.b_open = true
    world.pressure.pump_on = true
    world.pressure.to_bridge = false
    for i in 90:
        world.pressure.advance(1.0/60.0)
        await physics_frame
    await pose(Vector2(5050,406))
    await capture("19-exit-powered-present",0)
    world.hud.show()
    world.hud.set_task_state(world.objective_state())
    await pose(Vector2(3900,406))
    world.hud.set_prompt("")
    world.hud.message_label.text = ""
    await capture("20-gameplay-present",0)
    await capture("20-gameplay-memory",1)
    world.hud.hide()
    world.pressure.restore_state({"latched":true,"a_open":false,"b_open":true,"to_bridge":true})
    world.pressure.pump_on = true
    await pose(Vector2(4230,406))
    await capture("21-bridge-raised-present",0)
    world.scenery.get_node("Foreground").hide()
    await pose(Vector2(-500,586))
    await capture("22-threshold-no-columns-present",0)
    await capture("22-threshold-no-columns-memory",1)
    world.scenery.get_node("Foreground").show()
    print("ENVIRONMENT SURVEY PASSED (%d)" % checks if failures.is_empty() else "ENVIRONMENT SURVEY FAILED")
    quit(0 if failures.is_empty() else 1)
