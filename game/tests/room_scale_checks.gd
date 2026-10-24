extends SceneTree
var world: Node
var failures: Array[String] = []
var checks := 0
func _initialize() -> void: call_deferred("run")
func check(ok: bool, message: String) -> void:
 checks += 1
 if not ok:
  failures.append(message)
  print("FAIL: ",message)
func run() -> void:
 world = load("res://opening/opening.tscn").instantiate()
 world.testing = true
 root.add_child(world)
 for i in 12: await physics_frame
 var ward: Dictionary = world.Layout.ROOMS[0]
 var lab: Dictionary = world.Layout.ROOMS[1]
 world.camera.force_update_scroll()
 var center: Vector2 = world.camera.get_screen_center_position()
 check(ward.right - ward.left >= 1500, "treatment ward is wider than one complete screen")
 check(lab.right - lab.left >= 1500, "prototype lab is wider than one complete screen")
 check(center.x - 640 / world.camera.zoom.x >= ward.left and center.x + 640 / world.camera.zoom.x <= ward.right, "opening viewport is entirely within the treatment ward")
 check(lab.left - world.player.position.x >= 1200, "player travels a meaningful distance before entering the lab")
 check(is_equal_approx(ward.right,lab.left), "the two walkable rooms share one continuous threshold")
 for item in world.interactables:
  if item.interaction_id == &"log": check(item.position.x > ward.left and item.position.x < ward.right,"medical record belongs to the walkable ward")
  if item.interaction_id == &"anchor": check(item.position.x > lab.left + 250 and item.position.x < lab.right - 250,"workbench interaction belongs inside the lab")
 for room in [ward,lab]:
  for fraction in [0.02,0.5,0.98]:
   var point := Vector2(lerpf(room.left,room.right,fraction),615)
   var supported := false
   for body in world.bodies:
    if body.has_meta("slab") or body.has_meta("ramp"): continue
    if Rect2(body.position,body.get_meta("size")).has_point(point) and int(body.get_meta("layer")) == 3: supported = true
   check(supported,"continuous floor below room at x=%.0f" % point.x)
 var art = load("res://opening/medical_wing_art.gd")
 check(art.bench_rect(false) == art.bench_rect(true),"desk has identical placement and silhouette scale in both eras")
 var constants: Dictionary = art.get_script_constant_map()
 check(constants.has("POD_CENTRES") and constants.get("POD_CENTRES",[]).size() >= 4,"ward contains multiple real treatment stations")
 check(48 * world.camera.zoom.y >= 88 and 48 * world.camera.zoom.y <= 120,"framing gives the current human a readable, bounded screen height")
 check(world.player.is_on_floor(),"new game starts on the physical ward floor")
 print("ROOM SCALE CHECKS PASSED (%d)" % checks if failures.is_empty() else "ROOM SCALE CHECKS FAILED %d/%d" % [failures.size(),checks])
 quit(0 if failures.is_empty() else 1)
