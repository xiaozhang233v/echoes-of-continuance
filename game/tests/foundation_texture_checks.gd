extends SceneTree
## Check the source pixels, registration and fracture state used by the floor runs.
var checks := 0
var failures: Array[String] = []

func _initialize() -> void: call_deferred("run")

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures.append(label)
		print("FAIL: ", label)

func run() -> void:
	var world: VerticalSlice = load("res://slice/vertical_slice.tscn").instantiate()
	world.testing = true
	root.add_child(world)
	var builder := SliceBuilder.new(world)
	for group: StringName in [SliceBuilder.PRESENT, SliceBuilder.MEMORY]:
		var era := &"present" if group == SliceBuilder.PRESENT else &"memory"
		var road := KitCatalog.texture(KitCatalog.file("floor_slab_a.png", era))
		# Cross the texture origin and continue at an arbitrary split inside the strip.
		for run: Rect2 in [Rect2(-40, 600, 1800, 72), Rect2(1760, 600, 250, 72)]:
			var phase := 1560.0 if run.position.x == -40 else 160.0
			for short: String in ["floor_front_a.png", "floor_base_a.png"]:
				var front := short == "floor_front_a.png"
				var rect := run if front else Rect2(run.position.x, 672, run.size.x, 168)
				var sprite := builder.tile_rect(short, rect, group)
				var face := sprite.get_node_or_null("FoundationFace") as FoundationFace
				check(face != null, "%s %s uses the fracture-aware foundation" % [era, short])
				if not face:
					continue
				check(face.source_texture == KitCatalog.texture(KitCatalog.file(short, era)), "face samples the matching era's strip")
				check(face.get("road_texture") == road, "road keeps its original slab texture")
				check(face.top_lip == (7 if front else 0), "front retains its rim and base begins at row zero")
				check(face.area == rect and sprite.region_rect == Rect2(Vector2(phase, 0), rect.size), "strip coordinates tile at world x without stretching")
				check(face.texture_repeat == CanvasItem.TEXTURE_REPEAT_ENABLED, "strip covers runs longer than one texture")
				if not front:
					check(face.material.get_shader_parameter("road_y") < rect.position.y - 4, "base starts with its painted panels below the road shader")
				face.break_edge(true, 600)
				check(face.material.get_shader_parameter("edge_left_x") == rect.position.x and sprite.material.get_shader_parameter("edge_left_x") == rect.position.x, "fracture cuts face and retained rim at the same bank")
		var platform := builder.tile_x("floor_slab_b.png", -40, 230, 400, group)
		var platform_face := platform.get_node_or_null("FoundationFace") as FoundationFace
		check(platform_face != null and platform_face.source_texture == road and platform_face.top_lip == 7, "raised platform retains original concrete sampling")
		for short: String in ["ceiling_cut_a.png", "ceiling_tiles_a.png", "floor_front_a.png", "floor_base_a.png"]:
			var material := EnvironmentSurface.material_for(KitCatalog.file(short, era))
			check(material.get_shader_parameter("contrast") == 1.0, "%s %s preserves authored contrast" % [era, short])
	var misplaced_heap := false
	for node in world.find_children("*", "Sprite2D", true, false):
		if node.texture and node.texture.resource_path.ends_with("fg_heap_a.png") and node.global_position.x < 80 and node.global_position.y > 620:
			misplaced_heap = true
	check(not misplaced_heap, "R1 has no foreground heap painted over the foundation")
	world.queue_free()
	await process_frame
	print("FOUNDATION TEXTURE CHECKS ", "PASSED" if failures.is_empty() else "FAILED", " (", checks, "), failures=", failures.size())
	quit(0 if failures.is_empty() else 1)
