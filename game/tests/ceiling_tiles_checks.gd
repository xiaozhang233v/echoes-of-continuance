extends SceneTree
## Checks source pixels, world-wide tile selection and the built eight-room ceiling.

const KIT := "res://assets/environment/kit_v1/"
# Screen RGB (6, 7, 8) divided by Present ambient (0.50, 0.55, 0.61).
const CRACK := Color8(12, 13, 13)
const DAMAGE_ROWS := [266, 368]

var checks := 0
var failures := 0


func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ", label)


func image_at(path: String) -> Image:
	var exists := FileAccess.file_exists(path)
	check(exists, path + " exists")
	if not exists:
		return null
	var image := Image.new()
	var decoded := image.load_png_from_buffer(FileAccess.get_file_as_bytes(path)) == OK
	check(decoded, path + " decodes")
	return image if decoded else null


func check_structure(prefix: String) -> void:
	var atlas := image_at(prefix + "ceiling_tiles_a.png")
	var cut := image_at(prefix + "ceiling_cut_a.png")
	if cut:
		check(cut.get_size() == Vector2i(1600, 53), prefix + "cut dimensions")
	if not atlas:
		return
	check(atlas.get_size() == Vector2i(800, 1604), prefix + "structure dimensions")
	if atlas.get_size() != Vector2i(800, 1604):
		return
	atlas.convert(Image.FORMAT_RGBA8)
	if cut:
		cut.convert(Image.FORMAT_RGBA8)
	var edge := atlas.get_region(Rect2i(0, 0, 1, 401)).get_data()
	for i in 20:
		var x := i % 5 * 160
		var y := floori(i / 5.0) * 401
		for column: int in [x, x + 159]:
			check(atlas.get_region(Rect2i(column, y, 1, 401)).get_data() == edge,
				"%s tile %d edge column %d matches the common join" % [prefix, i, column])
		check(atlas.get_region(Rect2i(x, y + 399, 160, 1)).get_data() == atlas.get_region(Rect2i(x, y + 400, 160, 1)).get_data(),
			"%s tile %d repeats its bottom row" % [prefix, i])
		if i < 10 and cut and cut.get_size() == Vector2i(1600, 53):
			check(atlas.get_region(Rect2i(x, y + 348, 160, 53)).get_data() == cut.get_region(Rect2i(i * 160, 0, 160, 53)).get_data(),
				"%s cut segment %d equals the clean tile" % [prefix, i])


func check_lamps(prefix: String, present: bool) -> void:
	for variant: String in ["a", "b"]:
		var base := prefix + "ceiling_lamp_" + variant
		var lamp := image_at(base + ".png")
		var width := 88 if variant == "a" else 104
		if lamp:
			check(lamp.get_width() == width and lamp.get_height() >= 9, base + " housing dimensions")
		image_at(base + "_emit.png")
		if present:
			var off := image_at(base + "_off.png")
			if lamp and off:
				check(lamp.get_size() == off.get_size(), base + " broken housing dimensions")
		else:
			check(not FileAccess.file_exists(base + "_off.png"), base + " has no broken Memory lamp")
	var cone := image_at(prefix + "light_ceiling_cone_a.png")
	if cone:
		check(cone.get_width() > 104 and absi(cone.get_height() - 110) <= 10, prefix + "downward cone dimensions")


func check_damage_edge(cover: Image, tile: int, right: bool, bits: int) -> void:
	var x := tile % 8 * 224 + (223 if right else 0)
	var y := floori(tile / 8.0) * 401
	for bit in 2:
		var label := "damage tile %d %s bit %d" % [tile, "right" if right else "left", bit]
		var row: int = DAMAGE_ROWS[bit]
		if bits & (1 << bit):
			var crosses := false
			for offset in range(-1, 2):
				if cover.get_pixel(x, y + row + offset) == CRACK:
					crosses = true
			check(crosses, label + " crosses at the declared row")
		else:
			var clean := true
			for dy in range(0 if bit == 0 else 348, 348 if bit == 0 else 401):
				if cover.get_pixel(x, y + dy) == CRACK or cover.get_pixel(x + (-1 if right else 1), y + dy) == CRACK:
					clean = false
					break
			check(clean, label + " has two clean outer columns")


func check_metadata(cover: Image) -> void:
	var path := KIT + "ceiling_tiles.json"
	check(FileAccess.file_exists(path), path + " exists")
	if not FileAccess.file_exists(path):
		return
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	check(data is Dictionary, "ceiling_tiles.json is a dictionary")
	if not data is Dictionary:
		return
	for layer: String in ["structure", "damage"]:
		var meta: Dictionary = data.get(layer, {})
		var structure := layer == "structure"
		check(meta.get("width") == (160 if structure else 224) and meta.get("height") == 401
			and meta.get("columns") == (5 if structure else 8) and meta.get("count") == (20 if structure else 44),
			layer + " layout matches the atlas")
		check(meta.get("seed") is float and meta.get("repeat_gap") == (1 if structure else 6), layer + " seed and repeat gap")
	var damage: Dictionary = data.get("damage", {})
	check(damage.get("hole_weight") == 0.5 and damage.get("right_bit_weight") == 0.55 and damage.get("hole_repeat_gap") == 14,
		"damage selection parameters")
	var tiles: Array = damage.get("tiles", [])
	check(tiles.size() == 44, "one edge record per damage tile")
	var counts := PackedInt32Array()
	counts.resize(16)
	var holes := 0
	for i in tiles.size():
		var tile: Dictionary = tiles[i]
		var left := int(tile.get("left", -1))
		var right := int(tile.get("right", -1))
		var valid: bool = tile.get("hole") is bool and left in range(4) and right in range(4) and left == tile.left and right == tile.right
		check(valid, "damage tile %d has valid edge colours and hole flag" % i)
		if not valid:
			continue
		if tile.hole:
			holes += 1
		else:
			counts[left * 4 + right] += 1
		if cover and i < 44:
			check_damage_edge(cover, i, false, left)
			check_damage_edge(cover, i, true, right)
	check(holes == 12, "12 hole tiles")
	check(counts.count(2) == 16, "two ordinary tiles for each of 16 edge pairs")


func check_sequences() -> void:
	var script: Script = load("res://slice/props/roof_structure.gd")
	var metadata: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(KIT + "ceiling_tiles.json"))
	var end_x := int(SliceLayout.ROOMS[&"r8"].x1)
	for layer: String in ["structure", "damage"]:
		var meta: Dictionary = metadata[layer]
		var cache = script.get(layer + "_sequence")
		check(cache is PackedInt32Array and script.has_method("build_sequence"), layer + " has a world-wide sequence")
		if not (cache is PackedInt32Array and script.has_method("build_sequence")):
			continue
		var size_needed := ceili(float(end_x) / float(meta.width))
		check(cache.size() >= size_needed, layer + " includes the last room")
		check(cache == script.call("build_sequence", meta, end_x), layer + " repeats from its seed on an independent build")
		var last_seen := {}
		var right_edge := -1
		for i in mini(size_needed, cache.size()):
			var id := int(cache[i])
			check(id >= 0 and id < int(meta.count), "%s[%d] is an atlas index" % [layer, i])
			if id < 0 or id >= int(meta.count):
				continue
			var gap := int(meta.repeat_gap)
			if layer == "damage":
				var tile: Dictionary = meta.tiles[id]
				check(i == 0 or right_edge == int(tile.left), "damage joins at world x=%d" % (i * int(meta.width)))
				right_edge = int(tile.right)
				if tile.hole:
					gap = int(meta.hole_repeat_gap)
			check(not last_seen.has(id) or i - int(last_seen[id]) > gap, "%s[%d] respects its %d-cell gap" % [layer, i, gap])
			last_seen[id] = i


func check_runtime_sources(directory: String) -> void:
	for file in DirAccess.get_files_at(directory):
		if file.get_extension() not in ["gd", "tscn", "tres", "json", "gdshader", "godot"]:
			continue
		var path := directory.path_join(file)
		var source := FileAccess.get_file_as_string(path)
		check(not ("ceiling_plenum_a" in source or "ceiling_cut_a_emit" in source), path + " has no retired ceiling references")
	for folder in DirAccess.get_directories_at(directory):
		if not folder.begins_with(".") and folder not in ["tests", "tools"]:
			check_runtime_sources(directory.path_join(folder))


func check_sampled_regions(roof: RoofStructure, cut: bool, label: String) -> void:
	check(roof.has_method("source_region_at"), label + " samples clipped atlas regions")
	if not roof.has_method("source_region_at"):
		return
	for damage: bool in [false, true]:
		if damage and roof.memory:
			continue
		var width := 224 if damage else 160
		var columns := 8 if damage else 5
		var ids: PackedInt32Array = roof.get_script().get("damage_sequence" if damage else "structure_sequence")
		var size := Vector2i(roof.size)
		var world_left := int(roof.global_position.x)
		# Sample the cropped first and last cells plus both sides of the first world-grid join.
		var join := width - posmod(world_left, width)
		for x: int in [0, mini(join - 1, size.x - 1), mini(join, size.x - 1), size.x - 1]:
			var world_x := world_left + x
			var id := ids[floori(float(world_x) / width)]
			var column := posmod(world_x, width)
			for y: int in [0, maxi(0, size.y - 349), maxi(0, size.y - 348), size.y - 1]:
				var got: Rect2i = roof.call("source_region_at", Vector2i(x, y), damage)
				if damage and not cut and y < size.y - 348:
					check(not got.has_area(), label + " omits damage above the bottom block")
					continue
				var row := 348 + y if cut else posmod(y - size.y, 348)
				var source := Vector2i(id % columns * width + column, floori(float(id) / columns) * 401 + row)
				var height := mini(size.y - y, (401 if cut else 348) - row)
				var expected := Rect2i(source, Vector2i(mini(size.x - x, width - column), height))
				check(got == expected, "%s %s samples %s at local (%d,%d)" % [label, "damage" if damage else "panel", expected, x, y])


func check_roofs(slice: VerticalSlice) -> void:
	var roofs := slice.find_children("*", "RoofStructure", true, false)
	var r8: SliceRoom = slice.rooms[&"r8"]
	var r8_cut_top := r8.ground - SliceLayout.ROOM_HEIGHT - 52
	for era: StringName in [&"present", &"memory"]:
		var memory := era == &"memory"
		var group := SliceBuilder.MEMORY if memory else SliceBuilder.PRESENT
		var unmatched: Array[Rect2] = []
		var plenums: Array[Rect2] = []
		for span in slice.builder.ceiling_spans:
			unmatched.append(Rect2(span.x0, span.y - 52, span.x1 - span.x0, 53))
		for roof: RoofStructure in roofs:
			if not roof.is_in_group(group):
				continue
			var bounds := Rect2(roof.global_position, roof.size)
			var cut: bool = roof.get("is_cut") == true
			var label := "%s %s %s" % [era, "cut" if cut else "plenum", bounds]
			check(roof.memory == memory and roof.texture == KitCatalog.texture(KitCatalog.file("ceiling_tiles_a.png", era)), label + " draws its era's panel atlas")
			if cut:
				check(unmatched.has(bounds), label + " covers one ceiling span exactly once")
				unmatched.erase(bounds)
				check(roof.z_index == (1 if bounds.position.x == SliceLayout.ROOMS[&"r1"].x0 else -3), label + " keeps its cut z")
			else:
				plenums.append(bounds)
				if bounds.position.x >= r8.x0 and bounds.position.x < r8.x1:
					check(bounds.end.y == r8_cut_top, "%s R8 bottom %d aligns with cut top %d" % [label, bounds.end.y, r8_cut_top])
			check_sampled_regions(roof, cut, label)
			var shade := roof.get_node_or_null("DamageShade") as Node2D
			var cover := roof.get_node_or_null("DamageCover") as Node2D
			if memory:
				check(shade == null and cover == null, label + " has clean panels")
			else:
				check(shade != null and cover != null, label + " has shade and cover")
				if shade and cover:
					check(shade.material == SliceBuilder.decal_material() and cover.material == null
						and shade.is_greater_than(roof) and cover.is_greater_than(shade), label + " multiplies shade before normal cover")
					check(shade.get("texture") == KitCatalog.texture(KitCatalog.file("ceiling_damage_shade_a.png", era))
						and cover.get("texture") == KitCatalog.texture(KitCatalog.file("ceiling_damage_cover_a.png", era)), label + " uses the two damage atlases")
		for missing: Rect2 in unmatched:
			check(false, "%s missing tiled cut for ceiling span %s" % [era, missing])
		for span in slice.builder.ceiling_spans:
			var plenum := Rect2(span.x0, span.y - 400, span.x1 - span.x0, 348)
			check(plenums.any(func(bounds: Rect2) -> bool: return bounds.encloses(plenum)), "%s tiled plenum covers %s" % [era, plenum])
		for room: SliceRoom in slice.rooms.values():
			check(not room.depth.ceilings.is_empty(), "%s has ceiling undersides" % room.room_id)
			for plane in room.depth.ceilings:
				if plane.group == group:
					check(plane._slab == KitCatalog.texture(KitCatalog.file("ceiling_cut_a.png", era)), "%s %s underside uses clean cut" % [room.room_id, era])


func check_clean_cuts(slice: VerticalSlice, sprites: Array[Node]) -> void:
	var r4: SliceRoom = slice.rooms[&"r4"]
	var gap := Rect2(r4.FAULT.x + 70, r4.ground - SliceLayout.ROOM_HEIGHT - 52, r4.FAULT.y - 40 - (r4.FAULT.x + 70), 53)
	var pieces := {gap: SliceBuilder.MEMORY}
	for edge: float in [gap.position.x, gap.end.x]:
		pieces[Rect2(edge - 8, gap.position.y, 16, 53)] = SliceBuilder.PRESENT
	for sprite: Sprite2D in sprites:
		var bounds := sprite.global_transform * sprite.get_rect()
		if not pieces.has(bounds) or not sprite.is_in_group(pieces[bounds]):
			continue
		var era := &"memory" if pieces[bounds] == SliceBuilder.MEMORY else &"present"
		if sprite.texture == KitCatalog.texture(KitCatalog.file("ceiling_cut_a.png", era)):
			pieces.erase(bounds)
	check(pieces.is_empty(), "R4 gap and both short return caps use the clean strip")
	var block := slice.builder.memory_block(Rect2(50, 50, 112, 24), -2, false)
	check(block.size() == 1 and block[0] is Sprite2D and block[0].texture == KitCatalog.texture(KitCatalog.file("ceiling_cut_a.png", &"memory")),
		"non-walkable memory_block uses the clean Memory cut strip")


func check_lamp_effects(lamp: Sprite2D, era: StringName, short: String, off: bool, label: String) -> void:
	var effects := lamp.find_children("*", "Sprite2D", true, false)
	if off:
		check(effects.is_empty(), label + " broken lamp emits no light")
		return
	var tube_ok := false
	var cone_ok := false
	var housing := lamp.global_transform * lamp.get_rect()
	for effect: Sprite2D in effects:
		var material := effect.material as CanvasItemMaterial
		if material == null or material.light_mode != CanvasItemMaterial.LIGHT_MODE_UNSHADED:
			continue
		var bounds := effect.global_transform * effect.get_rect()
		if not is_equal_approx(bounds.get_center().x, housing.get_center().x) or effect.z_index != 0:
			continue
		if effect.texture == KitCatalog.texture(KitCatalog.file(short + "_emit.png", era)):
			tube_ok = is_equal_approx(bounds.position.y, housing.position.y)
		elif effect.texture == KitCatalog.texture(KitCatalog.file("light_ceiling_cone_a.png", era)):
			cone_ok = material.blend_mode == CanvasItemMaterial.BLEND_MODE_ADD and is_equal_approx(bounds.position.y, housing.position.y + 12)
	check(tube_ok and cone_ok, label + " aligns its unshaded tube and additive cone to the housing")


func check_placed_lamps(slice: VerticalSlice, sprites: Array[Node]) -> void:
	var r1: SliceRoom = slice.rooms[&"r1"]
	var cable_rect := Rect2()
	for volume in r1.depth.volumes:
		if volume.rect.position.x == r1.CABLE_X:
			cable_rect = volume.rect
			break
	check(cable_rect.has_area(), "R1 cable bounds exist")
	var housings: Array[Sprite2D] = []
	for sprite: Sprite2D in sprites:
		if sprite.texture and "_ceiling_lamp_" in sprite.texture.resource_path and not sprite.texture.resource_path.ends_with("_emit.png"):
			housings.append(sprite)
	var present_count := 0
	var off_count := 0
	var assigned := 0
	for span in slice.builder.ceiling_spans:
		var twins: Array = []
		for era: StringName in [&"present", &"memory"]:
			var memory := era == &"memory"
			var group := SliceBuilder.MEMORY if memory else SliceBuilder.PRESENT
			var positions: Array[Vector2] = []
			for lamp in housings:
				var rect := lamp.global_transform * lamp.get_rect()
				var x := rect.position.x
				if not lamp.is_in_group(group) or x < span.x0 or x >= span.x1:
					continue
				assigned += 1
				var width := int(rect.size.x)
				positions.append(Vector2(x, width))
				var off := lamp.texture.resource_path.ends_with("_off.png")
				var label := "%s lamp at %d" % [era, x]
				if span.x0 == r1.x0:
					check(rect.end.x <= cable_rect.position.x - 24 or x >= cable_rect.end.x + 24, label + " clears R1 cable by 24 px")
				var short := "ceiling_lamp_" + ("a" if width == 88 else "b")
				check(width in [88, 104] and lamp.texture == KitCatalog.texture(KitCatalog.file(short + ("_off.png" if off else ".png"), era)),
					label + " uses matching housing")
				check(is_equal_approx(rect.position.y + 4, span.y + 22) and rect.end.x <= span.x1 - 40, label + " mounts to the underside and fits the span")
				check(lamp.z_index == (1 if span.x0 == 0 else 0) and not lamp.is_in_group(&"slice_lamps")
					and lamp.find_children("*", "PointLight2D", true, false).is_empty(), label + " stays above the underside and outside lamp gameplay")
				if memory:
					check(not off, label + " is intact")
				else:
					present_count += 1
					off_count += int(off)
				check_lamp_effects(lamp, era, short, off, label)
			positions.sort()
			if span.x0 == r1.x0:
				check(positions == [Vector2(175, 88), Vector2(575, 88)], era + " keeps the other R1 lamps at their original positions and widths")
			if span.x1 - span.x0 >= 320 + 104 + 40:
				check(not positions.is_empty(), "%s span %s has lamps" % [era, span])
			if not positions.is_empty():
				check(positions.front().x >= span.x0 + 120 and positions.front().x <= span.x0 + 320, "first lamp offset")
			for i in range(1, positions.size()):
				var separation := positions[i].x - positions[i - 1].x
				check(separation >= 360 and separation <= 620, "lamp spacing within span")
			twins.append(positions)
		check(twins[0] == twins[1], "era lamp positions and widths match for %s" % span)
	check(assigned == housings.size(), "every lamp belongs to exactly one span and era")
	check(present_count > 0 and off_count >= present_count * 0.15 and off_count <= present_count * 0.45,
		"Present broken lamps fit 15-45%% (%d/%d)" % [off_count, present_count])
	print("%d ceiling runs, %d lamp positions per era, %d broken in Present" % [slice.builder.ceiling_spans.size(), present_count, off_count])


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	var cover: Image
	for era: String in ["memory", "present"]:
		var present := era == "present"
		var prefix := KIT + era + "/env_outerlab_" + ("pre_" if present else "mem_")
		check_structure(prefix)
		check_lamps(prefix, present)
		for layer: String in ["cover", "shade"]:
			var path := prefix + "ceiling_damage_" + layer + "_a.png"
			if not present:
				check(not FileAccess.file_exists(path), path + " absent in Memory")
				continue
			var atlas := image_at(path)
			if atlas:
				check(atlas.get_size() == Vector2i(1792, 2406), path + " dimensions")
				check(atlas.get_format() == (Image.FORMAT_RGBA8 if layer == "cover" else Image.FORMAT_RGB8), path + " colour format")
				if layer == "cover" and atlas.get_size() == Vector2i(1792, 2406):
					cover = atlas
	check_metadata(cover)
	check_runtime_sources("res://")
	var slice: VerticalSlice = load("res://slice/vertical_slice.tscn").instantiate()
	slice.testing = true
	root.add_child(slice)
	check_sequences()
	check_roofs(slice)
	var sprites := slice.find_children("*", "Sprite2D", true, false)
	check_placed_lamps(slice, sprites)
	check_clean_cuts(slice, sprites)
	slice.free()
	print("CEILING TILES CHECKS ", "PASSED" if failures == 0 else "FAILED", " (", checks, "), failures=", failures)
	quit(0 if failures == 0 else 1)
