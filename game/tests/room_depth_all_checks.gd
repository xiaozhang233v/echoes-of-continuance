extends "res://tests/ceiling_floor_kit_checks.gd"
## Check the depth geometry against the authored runs in the built slice.

const FRACTURE_UNIFORMS := [
	"edge_left_x", "edge_right_x", "surface_y",
	"edge_left_profile0", "edge_left_profile1", "edge_right_profile0", "edge_right_profile1",
	"edge_left_setback", "edge_right_setback",
]


func spans_in_room(spans: Array, room: SliceRoom) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for span: Dictionary in spans:
		var center := (float(span.x0) + float(span.x1)) * 0.5
		if center >= room.x0 and center < room.x1:
			result.append(span)
	return result


func matching_plane(planes: Array[DepthPlane], group: StringName, x0: float, x1: float, y: float) -> DepthPlane:
	for plane in planes:
		if plane.group == group and plane.area.position.x == x0 and plane.area.end.x == x1 and plane.front_y == y:
			return plane
	return null


func test_room_spans(room: SliceRoom, floors: Array, ceilings: Array) -> void:
	var depth := room.depth
	var floor_count := 0
	check(not floors.is_empty() and not ceilings.is_empty(), "%s records floor and ceiling runs" % room.room_id)
	for span: Dictionary in floors:
		for bit: int in [1, 2]:
			var group := PRESENT if bit == 1 else MEMORY
			var plane := matching_plane(depth.planes, group, span.x0, span.x1, span.ground)
			var expected := (int(span.bits) & bit) != 0
			floor_count += int(expected)
			check((plane != null) == expected, "%s floor %s at [%s, %s) respects era bits %d" % [room.room_id, group, span.x0, span.x1, span.bits])
			if plane:
				var tint := Color(1.22, 1.22, 1.22) if bit == 1 else Color.WHITE
				check(plane.modulate.is_equal_approx(tint), "%s %s walkway tint" % [room.room_id, group])
				check(plane.area.position.y == span.ground - 26 and plane.area.end.y == span.ground, "%s walkway band" % room.room_id)
	check(depth.planes.size() == floor_count, "%s has exactly one floor per run and included era" % room.room_id)
	for span: Dictionary in ceilings:
		for group: StringName in [PRESENT, MEMORY]:
			var plane := matching_plane(depth.ceilings, group, span.x0, span.x1, span.y)
			check(plane != null, "%s %s ceiling exactly covers [%s, %s) at %s" % [room.room_id, group, span.x0, span.x1, span.y])
			if plane:
				check(plane.area.position.y == span.y and plane.area.end.y == span.y + 22 and plane.material.get_shader_parameter("ceiling") == true,
					"%s %s draws the 22-pixel underside" % [room.room_id, group])
		var shadows := 0
		for child in depth.get_children():
			if child is RoomDepth.WallTopShadow and child.position == Vector2(span.x0, span.y) and child.width == span.x1 - span.x0:
				if not in_era(child, PRESENT) and not in_era(child, MEMORY):
					shadows += 1
		check(shadows == 1, "%s ceiling [%s, %s) has one shared shadow" % [room.room_id, span.x0, span.x1])
	check(depth.ceilings.size() == 2 * ceilings.size(), "%s has exactly two undersides per ceiling run" % room.room_id)
	for plane: DepthPlane in depth.planes + depth.ceilings:
		var origin: Variant = plane.material.get_shader_parameter("tex_origin")
		check(origin is Vector2 and origin.x == 0, "%s %s samples at world x" % [room.room_id, plane.name])


func test_faces(slice: VerticalSlice) -> void:
	var r4 = slice.rooms[&"r4"]
	var fractured_edges := {}
	for face: FoundationFace in slice.find_children("FoundationFace", "", true, false):
		var sprite := face.get_parent()
		if not sprite.has_meta("walkable_surface_y"):
			continue
		check(not face.draw_road, "floor face %s hides its road" % face.area)
		if face.memory or face.top_lip == 0 or not (face.damaged_left or face.damaged_right):
			continue
		if not r4.depth:
			continue
		var plane := matching_plane(r4.depth.planes, PRESENT, face.area.position.x, face.area.end.x, sprite.get_meta("walkable_surface_y"))
		check(plane != null, "R4 broken bank %s has a matching Present plane" % face.area)
		if not plane:
			continue
		if face.damaged_left:
			fractured_edges[face.area.position.x] = true
		if face.damaged_right:
			fractured_edges[face.area.end.x] = true
		for key: String in FRACTURE_UNIFORMS:
			var value: Variant = face.material.get_shader_parameter(key)
			check(value != null and plane.material.get_shader_parameter(key) == value, "R4 bank %s uses the face's %s" % [face.area, key])
		check(plane.material.shader.code.contains("fractured_floor_cut"), "R4 walkway uses the fracture cut")
	for edge in [r4.CRACK.x, r4.CRACK.y, r4.FAULT.x, r4.FAULT.y]:
		check(fractured_edges.has(edge), "R4 depth follows the fractured bank at %s" % edge)


func mud_snapshot(slice: VerticalSlice, verify: bool) -> Array:
	var placements := []
	var positions := {}
	for sprite: Sprite2D in slice.find_children("*", "Sprite2D", true, false):
		if not short_name(sprite).begins_with("floor_mud_"):
			continue
		placements.append([sprite.global_position, world_rect(sprite)])
		if not verify:
			continue
		check(in_era(sprite, PRESENT) and not in_era(sprite, MEMORY), "mud at %s belongs only to Present" % sprite.global_position)
		var owner_plane: DepthPlane
		for room: SliceRoom in slice.rooms.values():
			if not room.depth or not room.depth.is_ancestor_of(sprite):
				continue
			for plane in room.depth.planes:
				if plane.group == PRESENT and plane.area.encloses(world_rect(sprite)):
					owner_plane = plane
					break
		check(owner_plane != null, "mud at %s fits its Present walkway band" % sprite.global_position)
		if owner_plane:
			if not positions.has(owner_plane):
				positions[owner_plane] = PackedFloat32Array()
			positions[owner_plane].append(sprite.global_position.x)
	if verify:
		for room: SliceRoom in slice.rooms.values():
			if not room.depth:
				continue
			for plane in room.depth.planes:
				if plane.group == PRESENT and plane.area.size.x >= 250:
					check(positions.has(plane), "%s Present walkway at %s has mud" % [room.room_id, plane.area])
		for plane: DepthPlane in positions:
			check_spacing(positions[plane], 250, "mud in %s" % plane.area)
	return placements


func test_join_and_visibility(slice: VerticalSlice, floors: Array) -> void:
	var r1: SliceRoom = slice.rooms[&"r1"]
	var r2: SliceRoom = slice.rooms[&"r2"]
	var west := spans_in_room(floors, r1)
	var east := spans_in_room(floors, r2)
	if not west.is_empty() and not east.is_empty() and r1.depth and r2.depth:
		var a: Dictionary = west.back()
		var b: Dictionary = east.front()
		check(a.x1 == b.x0 and a.x1 == r2.x0, "R1's last walkway meets R2's first at the doorway")
		for group: StringName in [PRESENT, MEMORY]:
			check(matching_plane(r1.depth.planes, group, a.x0, a.x1, a.ground) != null and matching_plane(r2.depth.planes, group, b.x0, b.x1, b.ground) != null,
				"%s has walkway planes on both sides of the R1/R2 doorway" % group)
	if not r1.depth:
		return
	slice.camera.set_physics_process(false)
	slice.camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	slice.camera.offset = Vector2.ZERO
	slice.camera.global_position.x = (r2.x0 + r2.x1) * 0.5
	slice.camera.force_update_scroll()
	var cam_x := slice.camera.get_screen_center_position().x
	check(cam_x >= r2.x0 and cam_x < r2.x1, "camera reached R2")
	for layer: int in [0, 1]:
		slice.current_layer = layer
		slice.apply_layer()
		r1.depth._process(0)
		var group := PRESENT if layer == 0 else MEMORY
		for plane in r1.depth.planes:
			check(plane.is_visible_in_tree() == (plane.group == group), "R1 %s walkway follows the era with the camera in R2" % plane.name)
		check(not r1.depth.back_wall.is_visible_in_tree(), "R1 back wall is hidden from R2")
		for volume in r1.depth.volumes:
			check(not volume.is_visible_in_tree(), "R1 volume %s stays hidden in R2 on layer %d" % [volume.rect, layer])
	slice.camera.global_position.x = (r1.x0 + r1.x1) * 0.5
	slice.camera.force_update_scroll()
	for layer: int in [1, 0]:
		slice.current_layer = layer
		slice.apply_layer()
		r1.depth._process(0)
		var group := PRESENT if layer == 0 else MEMORY
		for volume in r1.depth.volumes:
			check(volume.is_visible_in_tree() == (volume.group == group or volume.group == SliceBuilder.BOTH),
				"R1 volume %s follows layer %d on return" % [volume.rect, layer])


func run() -> void:
	var slice := build_slice()
	var floors: Array = slice.builder.get("floor_spans") if "floor_spans" in slice.builder else []
	var ceilings: Array = slice.builder.get("ceiling_spans") if "ceiling_spans" in slice.builder else []
	for id: StringName in SliceLayout.ROOMS:
		var room: SliceRoom = slice.rooms[id]
		check(room.depth != null, "%s has RoomDepth" % id)
		if room.depth:
			test_room_spans(room, spans_in_room(floors, room), spans_in_room(ceilings, room))
	test_faces(slice)
	var first := mud_snapshot(slice, true)
	test_join_and_visibility(slice, floors)
	slice.free()
	slice = build_slice()
	check(first == mud_snapshot(slice, false), "mud placements repeat after a full rebuild")
	slice.free()
	print("ROOM DEPTH ALL CHECKS ", "PASSED" if failures.is_empty() else "FAILED", " (", checks, "), failures=", failures.size())
	quit(0 if failures.is_empty() else 1)
