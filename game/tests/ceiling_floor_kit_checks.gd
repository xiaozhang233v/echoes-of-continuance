extends "res://tests/hound_interaction_checks.gd"
## Headless checks against the imported strips and the built eight-room slice.

const STRIPS := {"ceiling_cut_a": 53, "floor_front_a": 73, "floor_base_a": 240}
const PRESENT := SliceBuilder.PRESENT
const MEMORY := SliceBuilder.MEMORY


func test_textures() -> void:
	for era: StringName in [&"memory", &"present"]:
		for short: String in STRIPS:
			var file := KitCatalog.file(short + ".png", era)
			var texture := KitCatalog.texture(file)
			check(texture != null and texture.get_size() == Vector2(1600, STRIPS[short]), "%s dimensions" % file)
			if not texture:
				continue
			var image := texture.get_image()
			var jumps := PackedFloat32Array()
			# Compare the total RGBA change across the join with ordinary column boundaries.
			for x in image.get_width():
				var previous := posmod(x - 1, image.get_width())
				var jump := 0.0
				for y in image.get_height():
					var a := image.get_pixel(previous, y)
					var b := image.get_pixel(x, y)
					jump += absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b) + absf(a.a - b.a)
				jumps.append(jump)
			var seam := jumps[0]
			jumps.remove_at(0)
			jumps.sort()
			check(seam <= jumps[floori(0.99 * (jumps.size() - 1))], "%s wrap within the 99th percentile of internal joins" % file)
			check(EnvironmentSurface.material_for(file).get_shader_parameter("contrast") == 1.0, "%s uses neutral contrast" % file)


func build_slice() -> VerticalSlice:
	var slice: VerticalSlice = load("res://slice/vertical_slice.tscn").instantiate()
	slice.testing = true
	root.add_child(slice)
	return slice


func short_name(sprite: Sprite2D) -> String:
	if not sprite.texture:
		return ""
	return sprite.texture.resource_path.get_file().get_basename().trim_prefix("env_outerlab_pre_").trim_prefix("env_outerlab_mem_")


func in_era(node: Node, group: StringName) -> bool:
	while node:
		if node.is_in_group(group):
			return true
		node = node.get_parent()
	return false


func world_rect(sprite: Sprite2D) -> Rect2:
	return sprite.global_transform * sprite.get_rect()


func draw_z(item: CanvasItem) -> int:
	var parent := item.get_parent() as CanvasItem
	return item.z_index + draw_z(parent) if item.z_as_relative and parent else item.z_index


func check_overlay(base: Node2D, overlays: Array, bounds: Rect2, region: Rect2, label: String, expected_z: int) -> void:
	var matched := 0
	for overlay: Sprite2D in overlays:
		if world_rect(overlay) == bounds:
			matched += 1
			check(overlay.region_enabled and overlay.region_rect == region, "%s samples the matching tiled region" % label)
			check(draw_z(overlay) == expected_z and overlay.is_greater_than(base) and not overlay.show_behind_parent,
				"%s draws after its base at z=%d" % [label, expected_z])
	check(matched == 1, "%s has exactly one overlay at %s" % [label, bounds])


func test_room_art(slice: VerticalSlice, sprites: Array[Node], id: StringName) -> void:
	var room: SliceRoom = slice.rooms[id]
	for era: StringName in [&"present", &"memory"]:
		var group := PRESENT if era == &"present" else MEMORY
		var found := {"floor_front_a": 0, "floor_base_a": 0}
		for sprite: Sprite2D in sprites:
			var short := short_name(sprite)
			var x := world_rect(sprite).get_center().x
			if x < room.x0 or x >= room.x1 or not found.has(short) or not in_era(sprite, group):
				continue
			found[short] += 1
			var texture := KitCatalog.texture(KitCatalog.file(short + ".png", era))
			check(sprite.texture == texture, "%s %s uses its %s texture" % [id, era, short])
			var face := sprite.get_node_or_null("FoundationFace") as FoundationFace
			check(face != null and face.source_texture == texture, "%s %s %s is rendered by its foundation" % [id, era, short])
			if id == &"r1" and era == &"present":
				check(sprite.modulate.is_equal_approx(Color.WHITE), "R1 Present floor tile is white")
		for short: String in found:
			# R7 has the two banks and the floor of the bridge slot.
			var expected := 3 if id == &"r7" else 1
			check(found[short] == expected, "%s has %d %s in %s" % [id, expected, short, era])
		var roof_count := 0
		var cut_count := 0
		for roof: RoofStructure in slice.find_children("*", "RoofStructure", true, false):
			if roof.global_position.x == room.x0 and in_era(roof, group):
				if roof.is_cut:
					cut_count += 1
				else:
					roof_count += 1
				check(roof.texture == KitCatalog.texture(KitCatalog.file("ceiling_tiles_a.png", era)), "%s %s uses its ceiling atlas" % [id, era])
		check(roof_count == 1 and cut_count == 1, "%s has one %s roof and cut" % [id, era])


func test_effects(slice: VerticalSlice, sprites: Array[Node]) -> void:
	var decal_material: Material = SliceBuilder.decal_material()
	var shader_material := decal_material as ShaderMaterial
	var shader := shader_material.shader if shader_material else null
	check(shader != null and shader.resource_path == "res://core/shaders/decal_multiply.gdshader",
		"decals use the decal_multiply shader")
	var source := shader.code.replace(" ", "") if shader else ""
	check(source.contains("render_modeblend_mul,unshaded;"), "decals use unshaded multiply blending")
	check(source.contains("COLOR=vec4(mix(vec3(1.0),tex.rgb,tex.a),1.0)"),
		"decal alpha mixes transparent texels to white")
	var cuts: Array[RoofStructure] = []
	var stains: Array[Sprite2D] = []
	var mud: Array[Sprite2D] = []
	var vines: Array[Sprite2D] = []
	var present_effects: Array[Sprite2D] = []
	for sprite: Sprite2D in sprites:
		var short := short_name(sprite)
		if short == "ceiling_vines_a":
			vines.append(sprite)
		elif short.begins_with("ceiling_stain_"):
			stains.append(sprite)
		elif short.begins_with("floor_mud_"):
			mud.append(sprite)
		else:
			continue
		present_effects.append(sprite)
		check(in_era(sprite, PRESENT) and not in_era(sprite, MEMORY), "%s is exclusive to Present" % short)
		if short.begins_with("ceiling_stain_") or short.begins_with("floor_mud_"):
			check(sprite.material == decal_material, "%s uses the shared decal material" % short)
	check(not vines.is_empty(), "Present has ceiling vines")
	for roof: RoofStructure in slice.find_children("*", "RoofStructure", true, false):
		if in_era(roof, MEMORY):
			continue
		if roof.is_cut:
			cuts.append(roof)
		var atlas_region := roof.source_region_at(Vector2i.ZERO)
		var top_row := 348 if roof.is_cut else posmod(-int(roof.size.y), 348)
		check(atlas_region.position.x % 160 == posmod(int(roof.global_position.x), 160) and atlas_region.position.y % 401 == top_row,
			"ceiling samples from world x and bottom-aligns the plenum to the cut")
	for cut in cuts:
		var vine_bounds := Rect2(cut.global_position + Vector2(0, 52), Vector2(cut.size.x, 64))
		var vine_region := Rect2(Vector2(posmod(int(cut.global_position.x), 1600), 0), vine_bounds.size)
		check_overlay(cut, vines, vine_bounds, vine_region, "ceiling vines", maxi(draw_z(cut), 0))

	for layer in [1, 0]:
		slice.current_layer = layer
		slice.apply_layer()
		for effect in present_effects:
			check(effect.is_visible_in_tree() == (layer == 0), "%s visibility after switching to layer %d" % [short_name(effect), layer])

	var assigned := 0
	for room: SliceRoom in slice.rooms.values():
		var length := 0.0
		var count := 0
		for cut in cuts:
			var rect := Rect2(cut.global_position, cut.size)
			if rect.get_center().x < room.x0 or rect.get_center().x >= room.x1:
				continue
			length += rect.size.x
			var positions := PackedFloat32Array()
			for stain in stains:
				var bounds := world_rect(stain)
				var center := bounds.get_center()
				if center.x < rect.position.x or center.x >= rect.end.x:
					continue
				var variant := short_name(stain).right(1)
				var height_above_cut := rect.position.y - center.y
				var in_band := height_above_cut >= 35.5 and height_above_cut <= 98.5
				if variant in ["a", "b", "c", "d"]:
					in_band = absf(bounds.position.y - rect.position.y - 4) <= 0.5
				check(in_band and draw_z(stain) == draw_z(cut) + 1, "%s stain %s ceiling band and draw order" % [room.room_id, variant])
				positions.append(center.x)
			check_spacing(positions, 130, "%s stain" % room.room_id)
			count += positions.size()
		var density := count * 1280.0 / maxf(1.0, length)
		check(length > 0 and density >= 3 and density <= 7, "%s stains per 1280 px of ceiling (%.2f)" % [room.room_id, density])
		assigned += count
	check(assigned == stains.size(), "every stain has a ceiling run")

	var depth: RoomDepth = slice.rooms[&"r1"].depth
	var plane := depth.get_node("PresentFloor") as DepthPlane
	check(plane.modulate.is_equal_approx(Color(1.22, 1.22, 1.22)), "R1 Present walkway modulate")
	var mud_x := PackedFloat32Array()
	for decal in mud:
		if not depth.is_ancestor_of(decal):
			continue
		var bounds := world_rect(decal)
		check(plane.area.encloses(bounds), "mud stays inside the R1 walkway")
		check(draw_z(decal) == draw_z(plane) + 1, "mud draws just above the floor plane")
		mud_x.append(bounds.get_center().x)
	check(mud_x.size() >= 2, "R1 Present walkway has spaced mud decals")
	check_spacing(mud_x, 250, "R1 mud")


func check_spacing(xs: PackedFloat32Array, minimum: float, label: String) -> void:
	xs.sort()
	for i in range(1, xs.size()):
		check(xs[i] - xs[i - 1] >= minimum, "%s spacing >= %.0f" % [label, minimum])


func stain_snapshot(sprites: Array[Node]) -> Array:
	var placements := []
	for sprite: Sprite2D in sprites:
		var short := short_name(sprite)
		if short.begins_with("ceiling_stain_"):
			placements.append([short, world_rect(sprite), sprite.flip_h])
	return placements


func run() -> void:
	test_textures()
	var slice := build_slice()
	var sprites := slice.find_children("*", "Sprite2D", true, false)
	for id: StringName in [&"r1", &"r7"]:
		test_room_art(slice, sprites, id)
	test_effects(slice, sprites)
	var first := stain_snapshot(sprites)
	slice.free()
	slice = build_slice()
	check(stain_snapshot(slice.find_children("*", "Sprite2D", true, false)) == first, "stain placements repeat after a full rebuild")
	print("CEILING FLOOR KIT CHECKS ", "PASSED" if failures.is_empty() else "FAILED", " (", checks, "), failures=", failures.size())
	quit(0 if failures.is_empty() else 1)
