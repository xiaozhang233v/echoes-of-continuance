extends SceneTree
## Background seam audit for the vertical slice (lead: "Make sure the pieces join cleanly").
## Builds the slice as the game does, then lists, per room and per layer,
## where the assembled background does not join up:
## - gap: pixels in the wall, floor and ceiling bands that no structural kit
##   piece covers (texture alpha via get_image(); a texel under OPAQUE alpha,
##   such as a transparent edge row or column, counts as uncovered unless a
##   piece under it is opaque). Says whether the sky or a flat dark fill shows.
## - subpixel: structural art at a non-integer position, size or scale.
## - bays: bays not 240 tall or not sunk under the floor lip, and bay seams
##   or row ends (cut or not) with no joint or column over them.
## - repeat: tiled strips whose first and last columns (or rows) differ,
##   abutting runs of one strip whose texture phase restarts, and a band cut
##   against a breach with no column over the join.
## - run end: ceiling and floor runs that stop with nothing over the cut end.
## - footprint: background pieces in one layer with no piece of the same
##   kind and rect in the other (the layer seam reveals both at once).
## - boundary: rooms that do not meet, or a floor that stops at a boundary.
## - doubled / same-z: identical pieces stacked, and different pieces
##   overlapping at the same z (draw order then rests on tree order).
## - flicker / backdrop: a cut bay whose lit layer is not cut with it, and a
##   kit backdrop that leaves screen rows bare at some camera position.
## Observations, not verdicts: each line is room, layer, kind and a world
## rect. ACCEPTED lists the ones the lead has looked at and kept; they are
## printed but not counted. Exit code 1 while any other remains. Headless:
##   godot --headless --path game -s res://tests/background_seam_checks.gd
## User args (after "--"): --json=<path> also writes the observations, the
## placed pieces and the room frames (the Python crop sheet reads it).

## Structural kinds by short-name prefix (kit readme, "Assembly").
const KINDS := [
	["wall_bay_", "bay"], ["wall_joint_", "joint"], ["wall_column_", "column"],
	["wall_upper_band_", "band"], ["wall_upper_breach_", "band"],
	["ceiling_cut_", "ceiling"], ["ceiling_slab_", "ceiling"], ["floor_front_", "floor"],
	["floor_slab_", "floor"], ["floor_hatch_", "floor"], ["floor_end_", "floor"],
	["floor_base_", "fill"], ["floor_fill_", "fill"],
]
const LAYERS := ["present", "memory"]
const SKY := Color8(255, 0, 0)
const DARK := Color8(128, 0, 0)
const CLEAR := Color(0, 0, 0, 0)
## Below this alpha a texel is a hole.
const OPAQUE := 250
## Gap search cell (px).
const CELL := 16
## A wrap step is noted when it is SEAM_RATIO times the texture's median
## neighbouring step and at least SEAM_MIN (mean |dRGB|, 0..255).
const SEAM_RATIO := 2.0
const SEAM_MIN := 6.0
## Bays sit this far below the ground line (kit readme: under the floor lip).
const BAY_SINK := 4
## Solids at least this deep on a bay ground are floor (thinner ones are
## platforms over a void, which the void under them shows on purpose).
const FLOOR_DEPTH := 120.0
## Observations the lead kept on purpose: room, layers, kind and a world rect
## that encloses them, with the reason.
## Keep the same roof/slot exceptions attached to their resized geometry.
const R4 := preload("res://slice/rooms/r4_transfer.gd")
const R7 := preload("res://slice/rooms/r7_hydraulics.gd")
const ACCEPTED := [
	{"room": "r4", "layers": ["present"], "kind": "bays", "rect": Rect2i(int(R4.LOST_PIER_X - 19),360,38,244),
		"why": "user 2026-11-29: the later ruined layer loses this middle pier; the intact Memory retains it, and the top mounting plate and grounded stump register the loss"},
	{"room": "r4", "layers": ["present"], "kind": "footprint", "rect": Rect2i(int(R4.LOST_PIER_X - 19),360,38,244),
		"why": "user 2026-11-29: only this pier's broken mounting plate is asymmetric; this is deliberate temporal damage, not an unfilled wall seam"},
	{"room": "r4", "layers": ["memory"], "kind": "footprint", "rect": Rect2i(int(R4.FAULT.x + 70), 116, int(R4.FAULT.y - R4.FAULT.x - 110), 53),
		"why": "stage 4 execution sheet: the roof above the fault is broken only in Present; Memory keeps its intact ceiling"},
	{"room": "r7", "layers": ["present", "memory"], "kind": "run end", "rect": Rect2i(int(R7.BRIDGE.x - 20), 590, int(R7.BRIDGE.y - R7.BRIDGE.x + 40), 140),
		"why": "lead 2026-10-28: the bridge slot floor is drawn at its collision height (F1 + 40); the slot walls are the slab's cut ends"},
]
const X0 := -1024
const XN := 21504
const NONE := -999999

var world: VerticalSlice
var items: Array[Dictionary] = []
var solids: Array[Dictionary] = []
var observations: Array[Dictionary] = []
var accepted: Array[Dictionary] = []
var _textures: Dictionary = {}
## Per layer, per world x (from X0): lowest ceiling top, lowest bay ground,
## highest wall art top, floor under the bays.
var _ceiling: Array[PackedInt32Array] = []
var _ground: Array[PackedInt32Array] = []
var _wall_top: Array[PackedInt32Array] = []
var _floor: Array[PackedByteArray] = []


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	var json_path := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--json="):
			json_path = arg.trim_prefix("--json=")
	SliceWorld.new().configure_input()
	world = load("res://slice/vertical_slice.tscn").instantiate()
	world.testing = true
	root.add_child(world)
	for i in 4:
		await physics_frame
	collect()
	build_columns()
	for id: StringName in SliceLayout.ROOMS:
		for layer in 2:
			audit_gaps(id, layer)
	audit_subpixel()
	audit_bays()
	audit_repeats()
	audit_footprints()
	audit_boundaries()
	audit_run_ends()
	audit_stacking()
	audit_flicker_crops()
	audit_backdrop()
	audit_recess_rooms()
	report()
	if not json_path.is_empty():
		write_json(json_path)
	quit(0 if observations.is_empty() else 1)


# --- collection -------------------------------------------------------------

func kind_of(short: String) -> String:
	for pair: Array in KINDS:
		if short.begins_with(pair[0]):
			return pair[1]
	return "prop"


func short_of(file: String) -> String:
	var name := file.get_basename().trim_prefix("env_outerlab_pre_").trim_prefix("env_outerlab_mem_")
	return name.trim_suffix("_off")


func z_of(node: Node) -> int:
	var z := 0
	var n := node
	while n is CanvasItem:
		z += (n as CanvasItem).z_index
		if not (n as CanvasItem).z_as_relative:
			break
		n = n.get_parent()
	return z


func tint_of(node: Node) -> Color:
	var c := Color.WHITE
	if node is CanvasItem:
		c = (node as CanvasItem).self_modulate
	var n := node
	while n is CanvasItem:
		c *= (n as CanvasItem).modulate
		n = n.get_parent()
	return c


func strip_of(node: Node) -> KitStrip:
	var n := node.get_parent()
	while n and n != world:
		if n is KitStrip:
			return n
		n = n.get_parent()
	return null


func under_canvas_layer(node: Node) -> bool:
	var n := node.get_parent()
	while n and n != world:
		if n is CanvasLayer:
			return true
		n = n.get_parent()
	return false


func collect() -> void:
	var order := 0
	for node in world.find_children("*", "", true, false):
		order += 1
		if under_canvas_layer(node):
			continue
		if node is RoofStructure and node.is_cut:
			var cut_rect: Rect2 = node.global_transform * Rect2(Vector2.ZERO, node.size)
			items.append({"node": node, "kind": "ceiling", "file": node.texture.resource_path, "short": "ceiling_tiles_a",
				"rectf": cut_rect, "rect": Rect2i(cut_rect), "region": Rect2(), "flip": false, "tex_size": node.texture.get_size(),
				"tiled": false, "z": z_of(node), "order": order, "structural": true, "opening": false,
				"tint": tint_of(node), "strip": null, "vis": [false, false]})
			continue
		if node is OfficeGallery:
			# Coverage is derived from the actual closed 3D building section,
			# not an accepted-gap exemption or an obsolete hidden 2D wall.
			var face: Rect2=node.opaque_section_rect()
			var start:=face.position.ceil()
			var r:=Rect2(start,face.end.floor()-start)
			items.append({"node":node,"kind":"recess","file":"","short":"modeled_office_structure",
				"rectf":r,"rect":Rect2i(r),"region":Rect2(),"flip":false,"tex_size":Vector2i(r.size),
				"tiled":false,"z":z_of(node),"order":order,"structural":true,"opening":false,
				"tint":Color.WHITE,"strip":null,"vis":[false,false],"procedural":true})
			continue
		if node is CollisionObject2D and node.has_meta("rect"):
			solids.append({"rect": Rect2(node.get_meta("rect")), "bits": (node as CollisionObject2D).collision_layer})
			continue
		if node is ColorRect and node.size.x >= 16 and node.size.y >= 16:
			var fill := node as ColorRect
			items.append({"node": fill, "kind": "dark", "file": "", "short": "dark fill #" + fill.color.to_html(false), "color": fill.color,
				"rectf": Rect2(fill.global_position, fill.size), "rect": Rect2i(Rect2(fill.global_position, fill.size)),
				"z": z_of(fill), "order": order, "structural": true, "opening": false, "tiled": false, "strip": null, "vis": [false, false]})
			continue
		if not (node is Sprite2D) or (node as Sprite2D).texture == null:
			continue
		var sprite := node as Sprite2D
		var path := sprite.texture.resource_path
		var shaft_wall := sprite.has_meta("shaft_wall")
		if (not path.contains("/kit_v1/") and not shaft_wall) or path.contains("_emit") or path.get_file().contains("_light_"):
			continue
		var short := short_of(path.get_file())
		var kind := "recess" if shaft_wall else kind_of(short)
		var local := sprite.get_rect()
		var rectf := Rect2(sprite.global_position + local.position * sprite.global_scale, local.size * sprite.global_scale)
		var tex_size := Vector2i(sprite.texture.get_size())
		var region := sprite.region_rect if sprite.region_enabled else Rect2(Vector2.ZERO, Vector2(tex_size))
		if kind == "ceiling" and rectf.size.x < rectf.size.y:
			kind = "partition"
		var info := KitCatalog.info(path.get_file().replace("_off.png", ".png"))
		items.append({"node": sprite, "kind": kind, "file": path, "short": short, "rectf": rectf, "rect": Rect2i(rectf),
			"region": region, "flip": sprite.flip_h, "tex_size": tex_size,
			"tiled": sprite.region_enabled and sprite.texture_repeat == CanvasItem.TEXTURE_REPEAT_ENABLED and (region.size.x > tex_size.x or region.size.y > tex_size.y),
			"z": z_of(sprite), "order": order, "structural": kind != "prop", "opening": bool(info.get("opening", false)),
			"tint": tint_of(sprite), "strip": strip_of(sprite), "vis": [false, false]})
	for layer in 2:
		world.current_layer = layer
		world.apply_layer()
		for item in items:
			item.vis[layer] = (item.node as CanvasItem).is_visible_in_tree()
	world.current_layer = 0
	world.apply_layer()
	items.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.z < b.z or (a.z == b.z and a.order < b.order))


func texture_info(path: String, flip: bool) -> Dictionary:
	var key := path + ("|flip" if flip else "")
	if _textures.has(key):
		return _textures[key]
	var texture: Texture2D = load(path)
	var image := texture.get_image()
	if image == null or image.is_empty():
		image = Image.load_from_file(ProjectSettings.globalize_path(path))
	if image.is_compressed():
		image.decompress()
	image.convert(Image.FORMAT_RGBA8)
	if flip:
		image.flip_x()
	var data := image.get_data()
	var mask_data := PackedByteArray()
	mask_data.resize(data.size())
	var holes := 0
	for i in range(3, data.size(), 4):
		if data[i] >= OPAQUE:
			mask_data[i] = 255
		else:
			holes += 1
	var w := image.get_width()
	var h := image.get_height()
	var info := {"image": image, "w": w, "h": h, "solid": holes == 0,
		"mask": Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, mask_data),
		"clear": Image.create_empty(w, h, false, Image.FORMAT_RGBA8)}
	_textures[key] = info
	return info


func layer_solids(layer: int) -> Array[Rect2]:
	var result: Array[Rect2] = []
	for solid in solids:
		if solid.bits & (1 << layer):
			result.append(solid.rect)
	return result


## Per-x geometry of each layer: lowest ceiling top, lowest bay ground,
## highest wall art top, and whether a floor solid sits on that ground.
func build_columns() -> void:
	for layer in 2:
		var ceiling := PackedInt32Array()
		var ground := PackedInt32Array()
		var wall_top := PackedInt32Array()
		var floor := PackedByteArray()
		for a: PackedInt32Array in [ceiling, ground]:
			a.resize(XN - X0)
			a.fill(NONE)
		wall_top.resize(XN - X0)
		wall_top.fill(-NONE)
		floor.resize(XN - X0)
		for item in items:
			if not item.vis[layer]:
				continue
			var r: Rect2i = item.rect
			var a0 := clampi(r.position.x - X0, 0, XN - X0)
			var a1 := clampi(r.end.x - X0, 0, XN - X0)
			match item.kind:
				"ceiling":
					for i in range(a0, a1):
						ceiling[i] = maxi(ceiling[i], r.position.y)
				"bay", "band", "joint", "column":
					for i in range(a0, a1):
						wall_top[i] = mini(wall_top[i], r.position.y)
		for strip: KitStrip in world.find_children("*", "KitStrip", true, false):
			if not _strip_in(strip, layer):
				continue
			var s0 := clampi(int(strip.global_position.x) - X0, 0, XN - X0)
			var s1 := clampi(int(strip.global_position.x + strip.width) - X0, 0, XN - X0)
			for i in range(s0, s1):
				ground[i] = maxi(ground[i], int(strip.global_position.y))
		for rect in layer_solids(layer):
			# A floor is a deep solid on the bay ground; thin platforms span voids.
			if rect.size.y < FLOOR_DEPTH:
				continue
			var a0 := clampi(int(rect.position.x) - X0, 0, XN - X0)
			var a1 := clampi(int(rect.end.x) - X0, 0, XN - X0)
			for i in range(a0, a1):
				if ground[i] != NONE and rect.position.y >= ground[i] - 2 and rect.position.y <= ground[i] + 48:
					floor[i] = 1
		_ceiling.append(ceiling)
		_ground.append(ground)
		_wall_top.append(wall_top)
		_floor.append(floor)


func _strip_in(strip: KitStrip, layer: int) -> bool:
	if strip.is_in_group(SliceBuilder.PRESENT):
		return layer == 0
	if strip.is_in_group(SliceBuilder.MEMORY):
		return layer == 1
	return true


func room_at(x: float) -> StringName:
	for id: StringName in SliceLayout.ROOMS:
		var r := SliceLayout.room(id)
		if x >= r.x0 and x < r.x1:
			return id
	return &"outside"


func note(room: StringName, layer: String, kind: String, rect: Rect2i, text: String) -> void:
	var entry := {"room": str(room), "layer": layer, "kind": kind, "rect": [rect.position.x, rect.position.y, rect.size.x, rect.size.y], "text": text}
	for keep: Dictionary in ACCEPTED:
		if keep.room == entry.room and layer in keep.layers and keep.kind == kind and (keep.rect as Rect2i).encloses(rect):
			entry.text += "  [accepted: %s]" % keep.why
			accepted.append(entry)
			return
	observations.append(entry)


# --- gaps -------------------------------------------------------------------

## Paints [param item] onto [param canvas] (top-left at world [param origin]):
## kit art clears its opaque texels (covered), openings clear their rect,
## dark fills paint DARK. Later items overwrite earlier ones (draw order).
func paint(canvas: Image, origin: Vector2i, item: Dictionary) -> void:
	var rect: Rect2i = item.rect
	var local := Rect2i(rect.position - origin, rect.size)
	var clip := local.intersection(Rect2i(Vector2i.ZERO, canvas.get_size()))
	if clip.size.x <= 0 or clip.size.y <= 0:
		return
	if item.kind == "dark":
		canvas.fill_rect(clip, DARK)
		return
	if item.get("procedural",false):
		if item.node.has_complete_backing(): canvas.fill_rect(clip,CLEAR)
		return
	var info := texture_info(item.file, item.flip)
	if item.opening or info.solid:
		canvas.fill_rect(clip, CLEAR)
		return
	var tw: int = info.w
	var th: int = info.h
	var region: Rect2 = item.region
	var y := -posmod(int(region.position.y), th)
	while y < rect.size.y:
		var x := -posmod(int(region.position.x), tw)
		while x < rect.size.x:
			var sx := maxi(0, -x)
			var sy := maxi(0, -y)
			var ex := mini(tw, rect.size.x - x)
			var ey := mini(th, rect.size.y - y)
			var dst := local.position + Vector2i(x + sx, y + sy)
			if ex > sx and ey > sy and Rect2i(dst, Vector2i(ex - sx, ey - sy)).intersects(clip):
				canvas.blit_rect_mask(info.clear, info.mask, Rect2i(sx, sy, ex - sx, ey - sy), dst)
			x += tw
		y += th


## Rows of the room's frame that the background must cover, as world rects:
## from the lowest ceiling slab (or the top of the wall art) down to the
## floor (frame bottom) where a floor solid sits on the bay ground, else to
## the bay ground (pits and drops show the void on purpose).
func interior(frame: Rect2i, layer: int) -> Array[Rect2i]:
	var runs: Array[Rect2i] = []
	var current := Rect2i()
	var open := false
	for x in range(frame.position.x, frame.end.x):
		var i := x - X0
		var g: int = _ground[layer][i]
		var top: int = _ceiling[layer][i] if _ceiling[layer][i] != NONE else _wall_top[layer][i]
		var valid := g != NONE and top != -NONE
		var bottom := frame.end.y if _floor[layer][i] else g
		top = maxi(top, frame.position.y)
		bottom = mini(bottom, frame.end.y)
		valid = valid and bottom > top
		if open and valid and current.position.y == top and current.end.y == bottom and current.end.x == x:
			current.size.x += 1
			continue
		if open:
			runs.append(current)
			open = false
		if valid:
			current = Rect2i(x, top, 1, bottom - top)
			open = true
	if open:
		runs.append(current)
	return runs


func band_label(rect: Rect2i, layer: int) -> String:
	var i := clampi(rect.get_center().x - X0, 0, XN - X0 - 1)
	var g: int = _ground[layer][i]
	var top: int = _ceiling[layer][i]
	var cy := rect.get_center().y
	if top != NONE and cy < top + 53:
		return "ceiling"
	if g == NONE:
		return "wall"
	if cy >= g:
		return "floor"
	if cy >= g - 240:
		return "wall bays"
	return "upper wall"


func audit_gaps(id: StringName, layer: int) -> void:
	var frame := Rect2i(world.rooms[id].frame_rect)
	var origin := frame.position
	var canvas := Image.create_empty(frame.size.x, frame.size.y, false, Image.FORMAT_RGBA8)
	canvas.fill(SKY)
	for item in items:
		if item.structural and item.vis[layer] and (item.rect as Rect2i).intersects(frame):
			paint(canvas, origin, item)
	var inside := Image.create_empty(frame.size.x, frame.size.y, false, Image.FORMAT_RGBA8)
	for run in interior(frame, layer):
		var local := Rect2i(run.position - origin, run.size)
		inside.blit_rect(canvas, local, local.position)
	var cols := ceili(frame.size.x / float(CELL))
	var rows := ceili(frame.size.y / float(CELL))
	var flagged := PackedByteArray()
	flagged.resize(cols * rows)
	for cy in rows:
		for cx in cols:
			var cell := Rect2i(cx * CELL, cy * CELL, mini(CELL, frame.size.x - cx * CELL), mini(CELL, frame.size.y - cy * CELL))
			if not inside.get_region(cell).is_invisible():
				flagged[cy * cols + cx] = 1
	for start in cols * rows:
		if flagged[start] != 1:
			continue
		var lo := Vector2i(start % cols, start / cols)
		var hi := lo
		var stack: Array[int] = [start]
		flagged[start] = 2
		while not stack.is_empty():
			var c: int = stack.pop_back()
			var p := Vector2i(c % cols, c / cols)
			lo = Vector2i(mini(lo.x, p.x), mini(lo.y, p.y))
			hi = Vector2i(maxi(hi.x, p.x), maxi(hi.y, p.y))
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var q := p + d
				if q.x >= 0 and q.y >= 0 and q.x < cols and q.y < rows and flagged[q.y * cols + q.x] == 1:
					flagged[q.y * cols + q.x] = 2
					stack.append(q.y * cols + q.x)
		var box := Rect2i(lo * CELL, (hi - lo + Vector2i.ONE) * CELL).intersection(Rect2i(Vector2i.ZERO, frame.size))
		var region := inside.get_region(box)
		var used := region.get_used_rect()
		region.convert(Image.FORMAT_R8)
		var data := region.get_data()
		var sky := data.count(255)
		var dark := data.count(128)
		var world_rect := Rect2i(origin + box.position + used.position, used.size)
		note(id, LAYERS[layer], "gap", world_rect, "%s: %d px uncovered (%d show the sky, %d a flat dark fill)" % [band_label(world_rect, layer), sky + dark, sky, dark])


# --- other checks -----------------------------------------------------------

func audit_subpixel() -> void:
	for item in items:
		if not item.structural:
			continue
		var r: Rect2 = item.rectf
		var node: CanvasItem = item.node
		var off := not (is_equal_approx(r.position.x, roundf(r.position.x)) and is_equal_approx(r.position.y, roundf(r.position.y)) and is_equal_approx(r.size.x, roundf(r.size.x)) and is_equal_approx(r.size.y, roundf(r.size.y)))
		var scaled := node is Node2D and (not (node as Node2D).global_scale.is_equal_approx(Vector2.ONE) or not is_zero_approx((node as Node2D).global_rotation))
		if off or scaled:
			note(room_at(r.position.x), _layer_name(item), "subpixel", item.rect, "%s at %s%s" % [item.short, r, " (scaled or rotated)" if scaled else ""])


func _layer_name(item: Dictionary) -> String:
	if item.vis[0] and item.vis[1]:
		return "both"
	return "present" if item.vis[0] else ("memory" if item.vis[1] else "hidden")


## Bay rows: every bay 240 tall and sunk BAY_SINK under its ground line,
## and a joint (or column) over every seam and over both ends of the row.
func audit_bays() -> void:
	for strip: KitStrip in world.find_children("*", "KitStrip", true, false):
		var layer := _strip_layer(strip)
		var ground := int(strip.global_position.y)
		var x0 := int(strip.global_position.x)
		var end := x0 + int(strip.width)
		var room := room_at(x0)
		var sinks := {}
		for child in strip.get_children():
			var sprite: Sprite2D = child if child is Sprite2D else (child._base if child is FlickerSprite else null)
			if sprite == null or short_of(sprite.texture.resource_path.get_file()).begins_with("wall_joint"):
				continue
			var rect := Rect2(child.global_position, sprite.get_rect().size)
			if int(rect.size.y) != 240:
				note(room, LAYERS[layer], "bays", Rect2i(rect), "%s is %d px tall (bays are 240)" % [short_of(sprite.texture.resource_path.get_file()), rect.size.y])
			sinks[int(rect.end.y) - ground] = true
		for sink: int in sinks:
			if sink != BAY_SINK:
				note(room, LAYERS[layer], "bays", Rect2i(x0, ground - 8, int(strip.width), 16), "bay bottoms end %d px below the ground line (kit readme: %d, under the floor lip)" % [sink, BAY_SINK])
		var edges: Array[int] = [x0]
		for seam in strip.seams():
			if seam > 0.0 and seam < strip.width:
				edges.append(x0 + int(seam))
		edges.append(end)
		for x in edges:
			var need := Rect2i(x - 2, ground - 232, 4, 224)
			var covered := items.any(func(o: Dictionary) -> bool:
				return o.vis[layer] and o.kind in ["joint", "column"] and (o.rect as Rect2i).encloses(need))
			if not covered:
				var what := "row starts" if x == x0 else ("row ends" if x == end else "seam")
				var cut := ""
				if x == end and strip.seams()[strip.seams().size() - 1] > strip.width + 0.5:
					cut = " (cut %d px into the last bay)" % int(strip.width - strip.seams()[strip.seams().size() - 2])
				note(room, LAYERS[layer], "bays", Rect2i(x - 19, ground - 240, 38, 240), "bay %s at x %d%s with no joint over it" % [what, x, cut])


func _strip_layer(strip: KitStrip) -> int:
	return 0 if strip.is_in_group(SliceBuilder.PRESENT) else 1


## Repeat seams of tiled strips and phase restarts where runs abut.
func audit_repeats() -> void:
	var seen := {}
	for item in items:
		if not item.structural or item.kind == "dark" or not item.tiled:
			continue
		var info := texture_info(item.file, false)
		var region: Rect2 = item.region
		for axis in 2:
			var span: int = info.w if axis == 0 else info.h
			if region.size[axis] <= span:
				continue
			var key := "%s|%d|%s" % [item.file, axis, _layer_name(item)]
			var step := _wrap_step(info.image, axis)
			if step.x >= SEAM_MIN and step.x >= SEAM_RATIO * step.y:
				if not seen.has(key):
					seen[key] = true
					note(room_at(item.rect.position.x), _layer_name(item), "repeat", item.rect, "%s repeats %s: its %s differ by %.1f (median neighbouring step %.1f); first such run, every repeat shows it" % [item.short, "across" if axis == 0 else "downwards", "first and last columns" if axis == 0 else "top and bottom rows", step.x, step.y])
	# Phase: abutting runs of the same strip in the same layer.
	var runs: Dictionary = {}
	for item in items:
		if not item.node is Sprite2D or not item.structural or not item.node.region_enabled:
			continue
		if item.kind in ["bay", "joint", "column"]:
			continue
		var key := "%s|%d|%d|%s" % [item.file, item.rect.position.y, item.rect.size.y, _layer_name(item)]
		if not runs.has(key):
			runs[key] = []
		runs[key].append(item)
	for key: String in runs:
		var list: Array = runs[key]
		for a: Dictionary in list:
			for b: Dictionary in list:
				if a == b or a.rect.end.x != b.rect.position.x:
					continue
				var tw: int = a.tex_size.x
				var end_phase := posmod(int(a.region.position.x + a.region.size.x), tw)
				var start_phase := posmod(int(b.region.position.x), tw)
				if end_phase != start_phase:
					note(room_at(b.rect.position.x), _layer_name(b), "repeat", Rect2i(b.rect.position.x - 8, b.rect.position.y, 16, b.rect.size.y), "%s run ends at column %d of the texture and the next run starts at column %d (x %d)" % [a.short, end_phase, start_phase, b.rect.position.x])
	# Strips cut against a different piece in the same row (band next to a
	# breach): the kit readme puts a wall_column_upper_a over each such join.
	for a in items:
		if a.kind != "band" or not a.node.region_enabled:
			continue
		for b in items:
			if b == a or b.kind != "band" or _layer_name(b) != _layer_name(a) or b.rect.position.y != a.rect.position.y or a.file == b.file:
				continue
			var x: int = -1
			if a.rect.end.x == b.rect.position.x:
				x = b.rect.position.x
			elif b.rect.end.x == a.rect.position.x and not b.node.region_enabled:
				x = a.rect.position.x
			if x < 0 or _column_over(Rect2i(x - 2, a.rect.position.y, 4, a.rect.size.y), a):
				continue
			var cut := posmod(int(a.region.position.x + (a.region.size.x if x == a.rect.end.x else 0.0)), a.tex_size.x)
			note(room_at(x), _layer_name(a), "repeat", Rect2i(x - 8, a.rect.position.y, 16, a.rect.size.y), "%s (at column %d) meets %s at x %d with no column over the join" % [a.short, cut, b.short, x])


## True when a column piece drawn above [param under] covers [param rect] in its layers.
func _column_over(rect: Rect2i, under: Dictionary) -> bool:
	return items.any(func(o: Dictionary) -> bool:
		return o.kind == "column" and o.z > under.z and o.vis == under.vis and (o.rect as Rect2i).encloses(rect))


## Mean |dRGB| across the wrap (x) and the median between neighbours (y).
func _wrap_step(image: Image, axis: int) -> Vector2:
	var n := image.get_width() if axis == 0 else image.get_height()
	var m := image.get_height() if axis == 0 else image.get_width()
	var steps: Array[float] = []
	for k in n:
		var total := 0.0
		for j in m:
			var a := image.get_pixel(k, j) if axis == 0 else image.get_pixel(j, k)
			var b := image.get_pixel((k + 1) % n, j) if axis == 0 else image.get_pixel(j, (k + 1) % n)
			total += (absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b)) / 3.0
		steps.append(total / m * 255.0)
	var wrap: float = steps[n - 1]
	var inner := steps.slice(0, n - 1)
	inner.sort()
	return Vector2(wrap, inner[inner.size() / 2])


## Background pieces in one layer without a piece of the same kind and rect
## in the other. Rects over layer-only solids are gameplay differences.
func audit_footprints() -> void:
	var by_rect: Array[Dictionary] = [{}, {}]
	for item in items:
		if not item.structural or item.kind in ["dark", "partition"]:
			continue
		for layer in 2:
			if item.vis[layer] and not item.vis[1 - layer]:
				by_rect[layer]["%s|%s" % [item.kind, item.rect]] = item
	var only: Array[Rect2] = []
	for solid in solids:
		if solid.bits == 1 or solid.bits == 2:
			only.append(solid.rect)
	for layer in 2:
		for key: String in by_rect[layer]:
			if by_rect[1 - layer].has(key):
				continue
			var item: Dictionary = by_rect[layer][key]
			var r := Rect2(item.rect)
			if item.kind in ["floor", "fill"]:
				var ground: int = _ground[layer][clampi(item.rect.position.x + 1 - X0, 0, XN - X0 - 1)]
				if absi(item.rect.position.y - ground) > 2 and item.kind == "floor":
					continue
				if item.kind == "fill" and absi(item.rect.position.y - ground - 72) > 2:
					continue
			if only.any(func(s: Rect2) -> bool: return s.grow(2).intersects(r)):
				continue
			note(room_at(r.position.x), LAYERS[layer], "footprint", item.rect, "%s has no %s piece of the same kind and rect in %s" % [item.short, item.kind, LAYERS[1 - layer]])


## Room-to-room joins: the floor either side of each boundary, per layer.
## (Bay rows: audit_bays; ceiling and floor run ends: audit_run_ends.)
func audit_boundaries() -> void:
	var ids: Array = SliceLayout.ROOMS.keys()
	for k in ids.size() - 1:
		var left := SliceLayout.room(ids[k])
		var right := SliceLayout.room(ids[k + 1])
		if left.x1 != right.x0:
			note(StringName("%s|%s" % [ids[k], ids[k + 1]]), "both", "boundary", Rect2i(int(left.x1), 0, int(right.x0 - left.x1), 1), "rooms do not meet: %d then %d" % [left.x1, right.x0])
			continue
		var x := int(left.x1)
		for layer in 2:
			if _floor[layer][x - 1 - X0] != _floor[layer][x - X0]:
				note(StringName("%s|%s" % [ids[k], ids[k + 1]]), LAYERS[layer], "boundary", Rect2i(x - 32, _ground[layer][x - 1 - X0], 64, 80), "floor %s at the boundary x %d" % ["ends" if _floor[layer][x - 1 - X0] else "starts", x])


## Ceiling and main floor runs that end without the same row going on and
## with nothing drawn over the cut end (a step to a lower ceiling, a pit
## edge). A floor piece or platform starting at the cut on the same top
## line joins it (kit readme: a hatch replaces a floor tile). Ends whose
## next column is outside every room frame are never on screen.
func audit_run_ends() -> void:
	var original_layer := world.current_layer
	var frames: Array[Rect2i] = []
	for id: StringName in SliceLayout.ROOMS:
		frames.append(Rect2i(world.rooms[id].frame_rect))
	for layer in 2:
		# Authored caps have their own visibility (open hatch, temporal cuts).
		world.current_layer = layer
		world.apply_layer()
		var rows: Dictionary = {}
		for item in items:
			# The atlas cut and the clean R4 infill form one ceiling run in Memory.
			var run_name: String = "ceiling_cut_a" if item.node is RoofStructure else item.short
			if item.vis[layer] and item.kind in ["ceiling", "floor"] and run_name in ["floor_front_a", "ceiling_cut_a", "ceiling_slab_b"] and (item.node is RoofStructure or item.node.region_enabled):
				var key := "%s|%d|%d" % [run_name, item.rect.position.y, item.rect.size.y]
				if not rows.has(key):
					rows[key] = []
				rows[key].append(item)
		for key: String in rows:
			var list: Array = rows[key]
			for run: Dictionary in list:
				var r: Rect2i = run.rect
				for side in [-1, 1]:
					var edge := r.position.x if side < 0 else r.end.x
					var outside := edge - 1 if side < 0 else edge
					if list.any(func(o: Dictionary) -> bool: return (o.rect.end.x == edge if side < 0 else o.rect.position.x == edge)):
						continue
					if not frames.any(func(f: Rect2i) -> bool: return f.has_point(Vector2i(outside, r.get_center().y))):
						continue
					var joined := items.any(func(o: Dictionary) -> bool:
						return o != run and o.vis[layer] and (o.kind == "floor" or o.short.begins_with("gantry_platform") or o.short.begins_with("bridge_deck")) 							and absi((o.rect.end.x if side < 0 else o.rect.position.x) - edge) <= 2 and absi(o.rect.position.y + (25 if o.short.begins_with("gantry_platform") else 0) - r.position.y) <= 8)
					var cut := Rect2i(edge - 2 if side > 0 else edge, r.position.y, 2, r.size.y)
					var covered := items.any(func(o: Dictionary) -> bool:
						return o != run and o.structural and o.vis[layer] and o.z > run.z and (o.rect as Rect2i).encloses(cut))
					if not joined and not covered and not procedural_end_finished(run, side, layer):
						note(room_at(edge - 1 if side > 0 else edge), LAYERS[layer], "run end", cut.grow_individual(8, 0, 8, 0), "%s run %s at x %d with nothing drawn over the cut end" % [run.short, "starts" if side < 0 else "ends", edge])
	world.current_layer = original_layer
	world.apply_layer()


## Check the real geometry/material state of authored cuts and fixed jambs.
## Disabling either component must expose the unfinished end again.
func procedural_end_finished(run: Dictionary, side: int, layer: int) -> bool:
	if run.kind != "floor":
		return false
	var face := run.node.get_node_or_null("FoundationFace") as FoundationFace
	if face and face.is_visible_in_tree() and face.has_finished_edge(side < 0):
		return true
	var r: Rect2i = run.rect
	var edge := r.position.x if side < 0 else r.end.x
	var cut := Rect2(Vector2(edge-2 if side>0 else edge, r.position.y), Vector2(2,r.size.y))
	for hatch: HatchTrap in world.find_children("*", "HatchTrap", true, false):
		if hatch.layer_id != layer or not hatch.is_visible_in_tree() or not is_instance_valid(hatch.chute) or not hatch.chute.is_visible_in_tree():
			continue
		var trim := hatch.chute.edge_trim_rect(side > 0)
		trim.position += hatch.chute.global_position
		if trim.encloses(cut):
			return true
	return false


## Doubled pieces and different pieces overlapping at the same z.
func audit_stacking() -> void:
	for layer in 2:
		var seen := {}
		var by_z: Dictionary = {}
		for item in items:
			if not item.structural or not item.vis[layer]:
				continue
			var key := "%s|%s|%s" % [item.file if item.kind != "dark" else item.short, item.rect, item.region if item.kind != "dark" else ""]
			if seen.has(key):
				seen[key].append(item)
			else:
				seen[key] = [item]
			if not by_z.has(item.z):
				by_z[item.z] = []
			by_z[item.z].append(item)
		for key: String in seen:
			var list: Array = seen[key]
			if list.size() > 1 and _owned_by(list[0], layer):
				note(room_at(list[0].rect.position.x), LAYERS[layer], "doubled", list[0].rect, "%s placed %d times at the same rect" % [list[0].short, list.size()])
		for z: int in by_z:
			var list: Array = by_z[z]
			for i in list.size():
				for j in range(i + 1, list.size()):
					var a: Dictionary = list[i]
					var b: Dictionary = list[j]
					if a.strip != null and a.strip == b.strip:
						continue
					if a.file == b.file and a.short == b.short:
						continue
					if a.kind == "dark" and b.kind == "dark":
						continue
					# Kit columns stacked on one centre lap the one below on purpose.
					if a.kind == "column" and b.kind == "column" and a.rect.get_center().x == b.rect.get_center().x:
						continue
					var overlap: Rect2i = (a.rect as Rect2i).intersection(b.rect)
					if overlap.size.x > 0 and overlap.size.y > 0 and _owned_by(a, layer):
						note(room_at(overlap.position.x), LAYERS[layer], "same-z", overlap, "z %d: %s and %s overlap (order rests on tree order)" % [z, a.short, b.short])


## Pieces visible in both layers are reported once, under the Present.
func _owned_by(item: Dictionary, layer: int) -> bool:
	return layer == 0 or not item.vis[0]


## A cut bay's lit layer must be cut with it.
func audit_flicker_crops() -> void:
	for lit: FlickerSprite in world.find_children("*", "FlickerSprite", true, false):
		var base: Sprite2D = lit._base
		var emit: Sprite2D = lit._emit
		if base.region_enabled != emit.region_enabled or (base.region_enabled and base.region_rect != emit.region_rect) or base.texture.get_size() != emit.texture.get_size():
			note(room_at(lit.global_position.x), "present", "flicker", Rect2i(Rect2(lit.global_position, lit.size())), "%s: lit layer not cut like its base" % short_of(lit.file.get_file()))


## The kit backdrop must fill the screen at every camera position a room allows.
func audit_backdrop() -> void:
	var backdrop: KitBackdrop = world.backdrop
	for id: StringName in SliceLayout.ROOMS:
		var frame: Rect2 = world.rooms[id].frame_rect
		var ys := [frame.position.y + 360.0, frame.end.y - 360.0]
		for kit_layer: StringName in backdrop._sets:
			for entry: Dictionary in backdrop._sets[kit_layer]:
				if entry.top != 0.0:
					continue
				for cy: float in ys:
					var top := roundf(entry.top - (cy - 360.0) * entry.factor * 0.4)
					var sprite: Sprite2D = entry.sprite
					if top > 0.0 or top + sprite.region_rect.size.y < 720.0 or sprite.region_rect.size.x < 1280.0 + entry.width - 1.0:
						note(id, str(kit_layer), "backdrop", Rect2i(0, int(top), 1280, int(sprite.region_rect.size.y)), "%s leaves screen rows uncovered at camera y %d" % [sprite.texture.resource_path.get_file(), cy])


func audit_recess_rooms() -> void:
	for item in items:
		if item.get("procedural",false) and not item.node.has_complete_backing():
			note(room_at(item.rect.position.x),_layer_name(item),"backing",item.rect,"modeled service bay has no opaque oversized rear wall")


# --- output -----------------------------------------------------------------

func report() -> void:
	observations.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a.room != b.room: return a.room < b.room
		if a.layer != b.layer: return a.layer > b.layer
		if a.kind != b.kind: return a.kind < b.kind
		return a.rect[0] < b.rect[0])
	var counts := {}
	for o in observations:
		print("%-6s %-8s %-10s rect(%d,%d %dx%d)  %s" % [o.room, o.layer, o.kind, o.rect[0], o.rect[1], o.rect[2], o.rect[3], o.text])
		counts[o.kind] = counts.get(o.kind, 0) + 1
	for o in accepted:
		print("%-6s %-8s %-10s rect(%d,%d %dx%d)  %s" % [o.room, o.layer, o.kind, o.rect[0], o.rect[1], o.rect[2], o.rect[3], o.text])
	print("BACKGROUND SEAM AUDIT: %d observations %s, %d accepted" % [observations.size(), counts, accepted.size()])


func write_json(path: String) -> void:
	var pieces := []
	for item in items:
		var entry := {"kind": item.kind, "short": item.short, "rect": [item.rect.position.x, item.rect.position.y, item.rect.size.x, item.rect.size.y],
			"z": item.z, "order": item.order, "vis": item.vis}
		if item.kind == "dark":
			entry.color = item.color.to_html(false)
		else:
			entry.file = ProjectSettings.globalize_path(item.file)
			entry.region = [item.region.position.x, item.region.position.y]
			entry.flip = item.flip
			entry.tint = [item.tint.r, item.tint.g, item.tint.b, item.tint.a]
			entry.opening = item.opening
		pieces.append(entry)
	var frames := {}
	for id: StringName in SliceLayout.ROOMS:
		var f: Rect2 = world.rooms[id].frame_rect
		frames[str(id)] = [f.position.x, f.position.y, f.size.x, f.size.y]
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify({"observations": observations, "accepted": accepted, "pieces": pieces, "frames": frames,
		"ambient": [world.present_ambient.to_html(false), world.memory_ambient.to_html(false)]}))
	file.close()
	print("BACKGROUND SEAM AUDIT json -> ", path)
