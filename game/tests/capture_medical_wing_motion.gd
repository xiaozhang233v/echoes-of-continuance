extends SceneTree
## Real-input walkthrough of the expanded rooms; the Anchor is earned at its bench.
var world: Node
var folder := ProjectSettings.globalize_path("res://../production/qa/evidence/medical-wing-v019/motion")
func _initialize() -> void: call_deferred("run")
func run() -> void:
 DirAccess.make_dir_recursive_absolute(folder)
 world = load("res://opening/opening.tscn").instantiate()
 world.testing = true
 root.add_child(world)
 await process_frame
 world.new_game()
 world.camera.force_update_scroll()
 world.camera.reset_smoothing()
 world.hud.message_label.text = ""
 var arrival := -1
 for frame in 1200:
  if frame == 25: Input.action_press("move_right")
  if arrival < 0 and world.player.position.x >= world.Layout.ANCHOR_POSITION.x - 12:
   arrival = frame
   Input.action_release("move_right")
   Input.action_press("interact")
  if arrival >= 0 and frame == arrival + 4: Input.action_release("interact")
  if frame == 555: Input.action_press("switch_layer")
  if frame == 558: Input.action_release("switch_layer")
  if frame == 660: Input.action_press("move_left")
  if frame == 1130: Input.action_release("move_left")
  await RenderingServer.frame_post_draw
  if frame % 6 == 0:
   if root.get_texture().get_image().save_png(folder + "/%04d.png" % frame) != OK:
    quit(1)
    return
 Input.action_release("move_right")
 Input.action_release("move_left")
 Input.action_release("interact")
 Input.action_release("switch_layer")
 var passed: bool = world.anchor_acquired and world.current_layer == 1 and arrival > 0
 print("ROOM WALK CAPTURE ","PASSED" if passed else "FAILED"," | pickup_frame=",arrival," | position=",world.player.position)
 quit(0 if passed else 1)
