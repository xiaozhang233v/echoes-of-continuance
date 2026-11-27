extends SceneTree
## Checks original-art sampling, complete coverage and shared floor seams.
var checks := 0
var failures: Array[String] = []

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures.append(label)
		print("FAIL: ", label)

func face(rect: Rect2, lip: float, memory := false) -> FoundationFace:
	var item := FoundationFace.new()
	item.area = rect
	item.top_lip = lip
	item.memory = memory
	item.source_texture = KitCatalog.texture(KitCatalog.file("floor_slab_a.png", &"memory" if memory else &"present"))
	return item

func run() -> void:
	var slab := face(Rect2(-40, 600, 1760, 72), 7)
	var fill := face(Rect2(-40, 672, 1760, 168), 0)
	var memory := face(slab.area, 7, true)
	var first := slab.panels()
	check(first == slab.panels(), "repeated sampling is stable")
	var other := memory.panels()
	check(first.size() == other.size(), "both layers use the same panel count")
	var variants := {}
	for item in [slab, fill, memory]:
		var panels: Array[Dictionary] = item.panels()
		var covered := 0.0
		var source_bounds := Rect2(Vector2.ZERO, item.source_texture.get_size())
		for i in panels.size():
			var panel: Dictionary = panels[i]
			var clip: Rect2 = panel.clip
			var source: Rect2 = panel.source
			covered += clip.get_area()
			check(source_bounds.encloses(source), "original-art crop stays inside its texture")
			check(source.size == clip.size, "source pixels are not stretched")
			for j in range(i + 1, panels.size()):
				check(not clip.intersects(panels[j].clip), "panels do not overlap or darken each other")
		check(is_equal_approx(covered, item.area.size.x * (item.area.size.y - item.top_lip)), "every visible foundation pixel is covered")
	for i in first.size():
		check(first[i].clip == other[i].clip and first[i].source == other[i].source and first[i].flip == other[i].flip, "layer switch preserves spatial registration")
		variants[str(first[i].source.position.x) + ":" + str(first[i].flip)] = true
	check(variants.size() > 6, "source samples vary instead of repeating one painted block")
	# The slab/fill boundary cuts a shared row; source x and tint must agree.
	var seam_checks := 0
	for a in slab.panels():
		if not is_equal_approx(a.clip.end.y, 672):
			continue
		for b in fill.panels():
			if a.world_rect == b.world_rect:
				seam_checks += 1
				check(a.source.position.x == b.source.position.x and a.flip == b.flip and a.tone == b.tone, "adjacent floor nodes sample one continuous panel")
				check(is_equal_approx(a.source.end.y, b.source.position.y), "source rows meet without a gap")
	check(seam_checks > 6, "slab/fill seam was actually exercised")
	var world = load("res://slice/vertical_slice.tscn").instantiate()
	world.testing = true
	root.add_child(world)
	var misplaced_heap := false
	for node in world.find_children("*", "Sprite2D", true, false):
		if node.texture and node.texture.resource_path.ends_with("fg_heap_a.png") and node.global_position.x < 80 and node.global_position.y > 620:
			misplaced_heap = true
	check(not misplaced_heap, "R1 has no foreground heap painted over the foundation")
	world.queue_free()
	slab.free()
	fill.free()
	memory.free()
	await process_frame
	print("FOUNDATION TEXTURE CHECKS ", "PASSED" if failures.is_empty() else "FAILED", " (", checks, "), failures=", failures.size())
	quit(0 if failures.is_empty() else 1)
