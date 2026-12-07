extends "res://tests/hound_interaction_checks.gd"
## R1 geometry and layering at the three capture positions.

const OFFSET := Vector2(18, -26)

# Measured on the original room (c1e42a3), including its two boundary walls.
const COLLIDERS := {
	Rect2(0, 108, 1664, 60): 3,
	Rect2(-40, 600, 1704, 240): 3,
	Rect2(-40, -232, 40, 832): 3,
	Rect2(760, 507, 94, 93): 3,
	Rect2(1180, 168, 56, 340): 1,
	Rect2(1644, 108, 40, 292): 3,
}


class VolumeDrawProbe extends DepthVolume:
	var drew_partition := false
	var drawn_tops: Dictionary[Rect2, PackedVector2Array] = {}

	func _draw_partition_details() -> void:
		drew_partition = true
		super()

	func _draw_prop_edges(box: Rect2, top_face: PackedVector2Array, side_face: PackedVector2Array) -> void:
		drawn_tops[box] = top_face
		super(box, top_face, side_face)


func test_colliders_unchanged() -> void:
	var remaining := COLLIDERS.duplicate()
	for body: StaticBody2D in world.find_children("*", "StaticBody2D", true, false):
		var rect: Rect2 = body.get_meta("rect", Rect2())
		if rect == Rect2():
			check(body.global_position.x < 0 or body.global_position.x >= 1664, "R1 static collider has a recorded rect")
			continue
		if rect.position.x >= 1664 or rect.end.x < 0:
			continue
		check(remaining.get(rect) == body.collision_layer, "original R1 collider %s, bits %d" % [rect, body.collision_layer])
		remaining.erase(rect)
	check(remaining.is_empty(), "all six original R1 colliders are present")


func test_r1_road_off() -> void:
	var checked := [0, 0]
	for node in world.find_children("*", "", true, false):
		if node is FoundationFace and node.get_parent().has_meta("walkable_surface_y"):
			var x: float = node.area.get_center().x
			if x < 0 or x >= SliceLayout.room(&"r2").x1:
				continue
			var r2 := x >= 1664
			check(not node.draw_road, "the walkway plane replaces the fixed road at x=%s" % x)
			checked[int(r2)] += 1
	check(checked[0] >= 2 and checked[1] >= 2, "both eras checked on each side of the R1 door")


func test_back_row_classification(r1: SliceRoom, depth) -> void:
	var rear := {"prop_pod_closed_a": 2, "prop_pod_open_a": 2, "light_pod_a": 1,
		"prop_gurney_a": 6, "girder_beam_a": 6, "prop_terminal_wall_a": 2,
		"prop_cart_a": 2, "prop_stool_a": 2, "prop_weeds_a": 1, "prop_hazard_plate_a": 1}
	var front := {"prop_locker_oblique_a": 1, "prop_cabinet_oblique_a": 1,
		"prop_cables_hanging_a": 1, "prop_cables_hanging_b": 1, "prop_blast_door_open_a": 2}
	var pipes := {"prop_pipe_vertical_a": 2, "duct_b": 2}
	for node in world.find_children("*", "", true, false):
		if not node.has_meta("authored_kit_file") or node.get_meta("placement_anchor").x > 1664:
			continue
		var file: String = node.get_meta("authored_kit_file")
		var short := file.get_basename().trim_prefix("env_outerlab_mem_").trim_prefix("env_outerlab_pre_")
		var memory := file.begins_with("env_outerlab_mem_")
		var is_rear: bool = depth.back_wall.is_ancestor_of(node)
		if rear.has(short):
			check(is_rear, "%s is on the back wall" % file)
			if short in ["prop_pod_closed_a", "prop_pod_open_a", "prop_gurney_a", "prop_cart_a", "prop_stool_a", "prop_weeds_a"]:
				check(node.get_meta("placement_anchor").y == depth.ground - 26, "%s stands on the rear floor edge" % file)
			rear[short] -= 1
		elif front.has(short):
			check(not is_rear and (not memory or short == "prop_blast_door_open_a"), "%s belongs in the front row in its era" % file)
			if short in ["prop_locker_oblique_a", "prop_cabinet_oblique_a"]:
				check(node is Sprite2D and not node.flip_h, "%s uses its baked orientation" % file)
				var anchor := Vector2(r1.LOCKER_X, depth.ground)
				if short == "prop_cabinet_oblique_a":
					anchor += Vector2(18, -49)
				check(node.get_meta("placement_anchor") == anchor, "%s has the expected anchor" % file)
			front[short] -= 1
		elif pipes.has(short):
			check(is_rear == memory, "%s follows its era's collision" % file)
			pipes[short] -= 1
	for counts in [rear, front, pipes]:
		for key in counts:
			check(counts[key] == 0, "expected R1 placements for %s" % key)
	for pod in [r1.pod_closed, r1.pod_open, r1.pod_light]:
		check(depth.back_wall.is_ancestor_of(pod), "intro references the back-wall pod")
	check(r1.lamps.size() == 2 and not r1.lights.is_empty(), "ward lamps and strip lights remain wired")
	for light in r1.lights + r1.lamps:
		check(depth.back_wall.is_ancestor_of(light), "intro light is attached to the back wall")
	for volume in depth.volumes:
		for source in volume.front_source:
			check(not depth.back_wall.is_ancestor_of(source), "volume fronts stay fixed in world coordinates")


func test_edge_drawing(depth: RoomDepth, volume: DepthVolume) -> void:
	var probe := VolumeDrawProbe.new()
	depth.add_child(probe)
	probe.setup(depth, volume.rect, volume.front_source, volume.group, volume.opening_height)
	await process_frame
	await process_frame
	if volume.front_source.is_empty():
		check(probe.drew_partition and probe.drawn_tops.is_empty(), "partition draws its panel details without prop edges")
	else:
		check(probe.drawn_tops.keys() == volume.boxes and not probe.drew_partition, "table draws its pieces in order with separate edges")
		for piece in volume._pieces:
			check(probe.drawn_tops.get(piece.bounds) == piece.top, "each table piece draws edges along its own top")
	probe.free()


func test_cable_side(volume: DepthVolume) -> void:
	check(volume.boxes.is_empty() and not volume.draws_dark_edges, "cable uses its textured outline without dark edge lines")
	var texture := volume._side_texture
	check(texture != null, "cable has its supplied right-face texture")
	if texture == null:
		return
	var height := int(volume.rect.size.y)
	check(texture.get_width() == 58 and texture.get_height() == height, "cable side is 58 px wide and fills its rect height")
	var pixels := texture.get_image()
	check(pixels != null and pixels.get_size() == Vector2i(58, height), "cable side exposes the composed pixels")
	if pixels == null or pixels.get_size() != Vector2i(58, height):
		return
	check(pixels.get_pixel(0, height - 68).a == 0.0, "gutter beside the hanging cable is transparent")
	var pipe := KitCatalog.texture(KitCatalog.file("prop_pipe_vertical_a.png", &"present")).get_image()
	check(pixels.get_pixel(28, 24) == pipe.get_pixel(28, 24) and pixels.get_pixel(28, 167 + 24) == pipe.get_pixel(28, 24), "pipe repeats from the top at full width")
	var cable := KitCatalog.texture(KitCatalog.file("prop_cables_hanging_a.png", &"present")).get_image()
	check(pixels.get_pixel(28, height - 135 + 24) == cable.get_pixel(17, 24), "hanging cable occupies the centre of the bottom 135 pixels")


func test_floor_planes(depth: RoomDepth) -> void:
	var eras := []
	for plane in depth.planes:
		eras.append(plane.group)
		check(plane.front_y == depth.ground and plane.back_y == depth.ground - 26, "floor reaches the rear edge in %s" % plane.group)
		check(plane.area.position.y == plane.back_y and plane.area.end.y == plane.front_y, "floor quad spans exactly 26 rows")
		check(plane.area.position.x == depth.x0 - 40 and plane.area.end.x == depth.x1, "floor covers the R1 floor run up to the R2 doorway")
		check(plane.is_in_group(plane.group), "floor participates in era switching")
		var material := plane.material as ShaderMaterial
		check(material.get_shader_parameter("source_rows") == 26.0, "floor samples the first 26 slab rows")
		var era := &"present" if plane.group == SliceBuilder.PRESENT else &"memory"
		check(plane._slab == KitCatalog.texture(KitCatalog.file("floor_slab_a.png", era)), "%s walkway samples its original slab" % era)
		var tint := Color(1.22, 1.22, 1.22) if plane.group == SliceBuilder.PRESENT else Color.WHITE
		check(plane.modulate.is_equal_approx(tint), "floor plane has the specified tint in %s" % plane.group)
	check(eras.size() == 2 and eras.count(SliceBuilder.PRESENT) == 1 and eras.count(SliceBuilder.MEMORY) == 1, "each era has exactly one floor plane")


func test_floor_tiles(depth: RoomDepth) -> void:
	for group: StringName in [SliceBuilder.PRESENT, SliceBuilder.MEMORY]:
		var era := &"present" if group == SliceBuilder.PRESENT else &"memory"
		var tiles := [KitCatalog.texture(KitCatalog.file("floor_front_a.png", era)),
			KitCatalog.texture(KitCatalog.file("floor_base_a.png", era))]
		for node in get_nodes_in_group(group):
			if node is Sprite2D and node.global_position.x == depth.x0 - 40 and node.get_meta("walkable_surface_y", -1) == depth.ground:
				check(tiles.has(node.texture), "R1 floor run uses its %s front and base" % era)
				tiles.erase(node.texture)
				check(node.modulate.is_equal_approx(Color.WHITE), "%s floor tile keeps its original colour" % node.texture.resource_path.get_file())
		check(tiles.is_empty(), "checked both R1 floor tiles in %s" % era)


func effective_z(item: CanvasItem) -> int:
	var parent := item.get_parent() as CanvasItem
	if item.z_as_relative and parent:
		return item.z_index + effective_z(parent)
	return item.z_index


func test_ceiling_planes(depth: RoomDepth) -> void:
	var ceiling := depth.ground - SliceLayout.ROOM_HEIGHT
	var ceilings = depth.get("ceilings")
	var shadow := depth.get_node_or_null("WallTopShadow") as CanvasItem
	check(shadow != null, "R1 has a wall-top shadow")
	if shadow:
		check(not shadow.is_in_group(SliceBuilder.PRESENT) and not shadow.is_in_group(SliceBuilder.MEMORY), "wall-top shadow belongs to both eras")
	check(ceilings is Array and ceilings.size() == 2, "R1 has two ceiling planes")
	if not ceilings is Array:
		return
	var eras := []
	for plane: DepthPlane in ceilings:
		eras.append(plane.group)
		var era := &"present" if plane.group == SliceBuilder.PRESENT else &"memory"
		check(plane.front_y == ceiling and plane.back_y == ceiling + 22, "%s ceiling reaches the rear edge" % era)
		check(plane.area == Rect2(depth.x0, ceiling, depth.x1 - depth.x0, 22), "%s ceiling spans 22 rows across the R1 ceiling run" % era)
		check(depth.is_ancestor_of(plane) and plane.is_in_group(plane.group), "%s ceiling follows the room and era visibility" % era)
		check(plane._slab == KitCatalog.texture(KitCatalog.file("ceiling_cut_a.png", era)), "%s underside uses its own ceiling cut" % era)
		var material := plane.material as ShaderMaterial
		check(material != null and material.get_shader_parameter("source_rows") == 22.0, "%s ceiling renders 22 rows" % era)
	check(eras.count(SliceBuilder.PRESENT) == 1 and eras.count(SliceBuilder.MEMORY) == 1, "each era has one ceiling plane")
	var lamps := depth.back_wall.find_children("*", "KitLamp", true, false)
	var memory_count := 0
	for lamp: KitLamp in lamps:
		memory_count += int(lamp.memory)
		for plane: DepthPlane in ceilings:
			check(effective_z(lamp) > effective_z(plane), "hanging lamp draws in front of %s" % plane.name)
		if shadow:
			check(effective_z(lamp) > effective_z(shadow), "hanging lamp draws in front of wall-top shadow")
		var era := &"memory" if lamp.memory else &"present"
		var found_cut := false
		for tile in get_nodes_in_group(SliceBuilder.MEMORY if lamp.memory else SliceBuilder.PRESENT):
			if tile is RoofStructure and tile.is_cut and tile.global_position == Vector2(depth.x0, ceiling - 52) and tile.size == Vector2(depth.x1 - depth.x0, 53):
				found_cut = true
				check(effective_z(lamp) < effective_z(tile), "%s lamp at x=%.0f (z=%d) draws behind ceiling cut (z=%d)" % [era, lamp.global_position.x, effective_z(lamp), effective_z(tile)])
		check(found_cut, "found the R1 ceiling cut in %s" % era)
	check(lamps.size() == 4 and memory_count == 2, "checked both hanging lamps in each era")


func check_right_face(points: PackedVector2Array, box: Rect2, opening := 0.0) -> void:
	var upper := Vector2(box.end.x, box.position.y)
	var lower := Vector2(box.end.x, box.end.y - opening)
	check(points.size() == 4 and points.has(upper) and points.has(lower) and points.has(upper + OFFSET) and points.has(lower + OFFSET), "right face projects the full right edge of %s, opening %.0f" % [box, opening])


func test_table(volume: DepthVolume) -> void:
	check(volume.boxes.is_read_only(), "callers can inspect the box list without modifying it")
	check(volume.draws_dark_edges and volume.boxes.size() == 2 and volume.boxes.size() == volume.front_source.size(), "each Memory table tile has its own edged box")
	if volume.boxes.size() != 2:
		return
	var fill := volume._pieces[0]
	var slab := volume._pieces[1]
	check(fill.bounds.position.y > slab.bounds.position.y, "lower table piece draws first")
	var outline := Color("181615")
	for piece in volume._pieces:
		var box: Rect2 = piece.bounds
		check_right_face(piece.side, box)
		var left := box.position
		var right := Vector2(box.end.x, left.y)
		var top: PackedVector2Array = piece.top
		check(top.size() == 4 and top.has(left) and top.has(right) and top.has(left + OFFSET) and top.has(right + OFFSET), "table top projects the upper edge of its own tile")
		var sprite: Sprite2D
		for source: Sprite2D in volume.front_source:
			if source.get_rect().has_point(source.to_local(box.get_center())):
				sprite = source
		check(sprite != null, "table box has a matching front tile")
		if sprite == null:
			continue
		check(not sprite.get_node("FoundationFace").draw_road, "the Memory table keeps its projected top without a second road")
		var pixels := volume._sprite_pixels(sprite)
		var total := 0.0
		var count := 0
		var paint_sum := Color(0, 0, 0, 0)
		var paint_count := 0
		for y in pixels.get_height():
			for x in pixels.get_width():
				var color := pixels.get_pixel(x, y)
				if color.a8 != 255:
					continue
				total += color.get_luminance()
				count += 1
				if absi(color.r8 - outline.r8) > 8 or absi(color.g8 - outline.g8) > 8 or absi(color.b8 - outline.b8) > 8:
					paint_sum += color
					paint_count += 1
		check(total > 0.0 and piece.side_color.get_luminance() >= 0.45 * total / maxi(count, 1), "table side retains at least 45% of its front tile's average luminance")
		if paint_count > 0:
			var mean := paint_sum / float(paint_count)
			check(piece.side_color.is_equal_approx(Color(mean * 0.72, 1.0)), "table side uses the opaque non-outline mean times 0.72")
			check(piece.top_color.is_equal_approx(Color(mean * 1.15, 1.0)), "table top uses the opaque non-outline mean times 1.15")
		elif piece == fill:
			check(fill.side_color.is_equal_approx(slab.side_color) and fill.top_color.is_equal_approx(slab.top_color), "outline-only fill uses the slab's sampled face colours")


func test_volumes(depth: RoomDepth) -> void:
	var r1 = world.rooms[&"r1"]
	var partitions := []
	var tables := 0
	var cables := 0
	for volume in depth.volumes:
		var rect := volume.rect
		if volume.front_source.is_empty():
			partitions.append([volume.group, rect.position.x])
			var doorway := rect.position.x > depth.x0
			check(volume.opening_height == (SliceLayout.DOOR_HEIGHT if doorway else 0.0), "only the right partition has a doorway")
			check_right_face(volume.side, rect, volume.opening_height)
			check(volume.top.is_empty(), "ceiling-height partition exposes no top face")
			check(volume.side_shade == 0.48 and volume._top_tint == 1.16, "partition keeps its original shading")
			if doorway and volume.group == SliceBuilder.PRESENT:
				await test_edge_drawing(depth, volume)
		elif rect.position.x == r1.LOCKER_X and volume.group == SliceBuilder.MEMORY:
			tables += 1
			test_table(volume)
			await test_edge_drawing(depth, volume)
		elif rect.position.x == r1.CABLE_X:
			cables += 1
			check(volume.group == SliceBuilder.PRESENT and volume.top.is_empty(), "ceiling-hung cable exposes no top face in Present")
			check_right_face(volume.side, rect)
			check(volume.side_shade == 0.62, "cable keeps shade 0.62")
			test_cable_side(volume)
		check(volume.group != SliceBuilder.PRESENT or rect.position.x != r1.LOCKER_X, "Present locker and cabinet use only their baked oblique artwork")
	check(tables == 1 and cables == 1 and depth.volumes.size() == 6, "R1 has four partitions, a Memory table and a Present cable")
	for era in [SliceBuilder.PRESENT, SliceBuilder.MEMORY]:
		check(partitions.has([era, depth.x0 - SliceLayout.WALL]) and partitions.has([era, depth.x1 - SliceLayout.WALL / 2]), "both partitions exist in %s" % era)


func volume_geometry(volume: DepthVolume) -> Array:
	var geometry := [volume.side.duplicate(), volume.top.duplicate(), volume.boxes.duplicate()]
	for piece in volume._pieces:
		geometry.append(piece.side.duplicate())
		geometry.append(piece.top.duplicate())
	return geometry


func test_camera_positions(depth: RoomDepth) -> void:
	world.camera.set_physics_process(false)
	world.camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	world.camera.offset = Vector2.ZERO
	var first_geometry := {}
	for cam_x in [640, 832, 1024]:
		world.camera.global_position.x = cam_x
		world.camera.force_update_scroll()
		depth._process(0.0)
		check(is_equal_approx(world.camera.get_screen_center_position().x, cam_x), "camera reached %d" % cam_x)
		check(depth.back_wall.is_visible_in_tree() and depth.back_wall.position == Vector2(18, 0) and depth.back_wall.scale == Vector2.ONE, "back wall keeps its 18-pixel shift and original scale at %d" % cam_x)
		for volume in depth.volumes:
			if cam_x == 640:
				first_geometry[volume] = volume_geometry(volume)
			else:
				check(volume_geometry(volume) == first_geometry[volume], "volume and piece polygons at %s stay fixed at camera %d" % [volume.rect, cam_x])
	world.camera.global_position.x = depth.x1
	world.camera.force_update_scroll()
	depth._process(0.0)
	check(depth.get_node("PresentFloor").is_visible_in_tree() and not depth.back_wall.is_visible_in_tree(), "R1 floor stays visible and the back wall hides when the camera enters R2")
	for volume in depth.volumes:
		check(not volume.is_visible_in_tree(), "R1 volume hides when the camera enters R2")


func run() -> void:
	var slice: VerticalSlice = load("res://slice/vertical_slice.tscn").instantiate()
	world = slice
	slice.testing = true
	root.add_child(slice)
	await frames(5)
	test_colliders_unchanged()
	test_r1_road_off()
	var r1: SliceRoom = slice.rooms[&"r1"]
	var depth = r1.get("depth")
	check(depth != null, "R1 has an active depth shell")
	if depth:
		for sample: Vector2 in [Vector2.ZERO, Vector2(810.5, depth.ground), Vector2(-40, 168)]:
			check(depth.back_point(sample) == sample + OFFSET, "back wall translates %s by (18, -26)" % sample)
		test_floor_planes(depth)
		test_floor_tiles(depth)
		test_ceiling_planes(depth)
		test_back_row_classification(r1, depth)
		await test_volumes(depth)
		test_camera_positions(depth)
	print("R1 DEPTH CHECKS ", "PASSED" if failures.is_empty() else "FAILED", " (", checks, "), failures=", failures.size())
	quit(0 if failures.is_empty() else 1)
