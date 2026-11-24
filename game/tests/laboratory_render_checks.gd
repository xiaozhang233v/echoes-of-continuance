extends SceneTree
var world: Node
var checks := 0
var failures: Array[String] = []
var folder := ProjectSettings.globalize_path("res://../production/qa/evidence/facility-v020")
func _initialize() -> void: call_deferred("run")
func check(ok: bool, label: String) -> void:
    checks += 1
    if not ok:
        failures.append(label)
        print("FAIL: ",label)
func pose(at: Vector2) -> void:
    world.player.position = at
    world.player.reset_physics_interpolation()
    world.update_camera_framing()
    world.camera.force_update_scroll()
    world.camera.reset_smoothing()
    var freight = world.scenery.get_node("Foreground/Freight")
    freight.set_process(true)
    for i in 5: await process_frame
    freight.set_process(false)
func capture(label: String, layer: int) -> Image:
    world.current_layer = layer
    world.player.current_layer = layer
    world.player.collision_mask = 1 << layer
    world.hud.set_status(world.player.health,layer,0)
    world.scenery.queue_redraw()
    world.get_node("InteractiveScenery").queue_redraw()
    world.scenery.get_node("Foreground/Freight").queue_redraw()
    for i in 6: await process_frame
    await RenderingServer.frame_post_draw
    var frame: Image = root.get_texture().get_image()
    check(frame.save_png(folder+"/"+label+".png") == OK,"save "+label)
    return frame
func light(frame: Image, area: Rect2) -> float:
    var transform: Transform2D = world.get_global_transform_with_canvas()
    var total := 0.0
    var count := 0
    for y in range(int(area.position.y),int(area.end.y),4):
        for x in range(int(area.position.x),int(area.end.x),4):
            var p := transform*Vector2(x,y)
            if p.x<0 or p.y<0 or p.x>=frame.get_width() or p.y>=frame.get_height(): continue
            var c := frame.get_pixelv(p)
            total += c.r*0.2126+c.g*0.7152+c.b*0.0722
            count += 1
    return total/maxf(count,1)
func difference(a: Image, b: Image, area: Rect2) -> float:
    var transform: Transform2D = world.get_global_transform_with_canvas()
    var total := 0.0
    var count := 0
    for y in range(int(area.position.y),int(area.end.y),3):
        for x in range(int(area.position.x),int(area.end.x),3):
            var p := transform*Vector2(x,y)
            if p.x<0 or p.y<0 or p.x>=a.get_width() or p.y>=a.get_height(): continue
            var ca := a.get_pixelv(p)
            var cb := b.get_pixelv(p)
            total += Vector3(ca.r,ca.g,ca.b).distance_to(Vector3(cb.r,cb.g,cb.b))
            count += 1
    return total/maxf(count,1)
func run() -> void:
    DirAccess.make_dir_recursive_absolute(folder)
    world = load("res://opening/opening.tscn").instantiate()
    world.testing = true
    world.save_path = "user://facility-v020-render-checkpoint.json"
    root.add_child(world)
    await process_frame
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
    await pose(Vector2(-1990,586))
    var ward_present: Image = await capture("ward-present",0)
    var ward_memory: Image = await capture("ward-memory",1)
    check(light(ward_present,Rect2(-2200,468,270,70))>0.15,"ruined ward retains soft white reserve lighting")
    check(light(ward_memory,Rect2(-2200,468,270,70))>light(ward_present,Rect2(-2200,468,270,70)),"Memory ward is brighter")
    for location in [{"id":"corridor","at":Vector2(-800,586)},{"id":"bench","at":Vector2(-90,586)},{"id":"transfer","at":Vector2(1300,586)},{"id":"cabinet","at":Vector2(1830,440)},{"id":"glass-service","at":Vector2(2710,586)},{"id":"stairs","at":Vector2(3370,586)}]:
        await pose(location.at)
        var before: Transform2D = world.get_global_transform_with_canvas()
        var present: Image = await capture(location.id+"-present",0)
        var memory: Image = await capture(location.id+"-memory",1)
        check(world.get_global_transform_with_canvas() == before,"same camera projection for both eras at "+location.id)
        if location.id == "transfer":
            var region := Rect2(1150,270,430,145)
            var ratio := light(memory,region)/maxf(light(present,region),0.001)
            print("Laboratory luminance ratio: ",ratio)
            check(ratio>3,"Memory lab is bright while Present stays dim")
            check(light(memory,region)>0.45,"Memory lab has a bright neutral-white wall surface")
        if location.id == "glass-service":
            world.scenery.get_node("LabFrontage").hide()
            var no_glass: Image = await capture("glass-service-memory-uncovered",1)
            check(difference(no_glass,memory,Rect2(2350,200,600,300))>0.003,"observation glazing is visibly present in front of the room")
            check(difference(no_glass,memory,Rect2(2400,642,500,70))<0.001,"glass never filters the exterior conveyor")
            world.scenery.get_node("LabFrontage").show()
    await pose(Vector2(1300,586))
    world.hud.show()
    world.hud.set_objective(world.objective_key())
    world.hud.set_prompt("")
    world.hud.message_label.text = ""
    await capture("gameplay-present",0)
    await capture("gameplay-memory",1)
    print("LABORATORY RENDER CHECKS PASSED (%d)" % checks if failures.is_empty() else "LABORATORY RENDER CHECKS FAILED %d/%d" % [failures.size(),checks])
    quit(0 if failures.is_empty() else 1)
