extends "res://tests/traversal_checks.gd"
## Actual movement runs from the regression route; these are not posed survey frames.
var capture_index := 0
var folder := ProjectSettings.globalize_path("res://../production/qa/evidence/art-v027/traversal")
func run() -> void:
    DirAccess.make_dir_recursive_absolute(folder)
    await super.run()
func walk(x: float, budget: int = 200) -> bool:
    var reached := await super.walk(x,budget)
    if reached:
        world.hud.hide()
        await RenderingServer.frame_post_draw
        var frame: Image = root.get_texture().get_image()
        capture_index += 1
        var name := "%02d-%s-x%d.png" % [capture_index,"present" if world.current_layer==0 else "memory",int(world.player.position.x)]
        check(frame.save_png(folder+"/"+name)==OK,"save real walking frame "+name)
    return reached
