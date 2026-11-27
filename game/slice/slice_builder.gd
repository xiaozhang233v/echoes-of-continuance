class_name SliceBuilder
extends RefCounted
## Graybox dressing for the vertical slice from environment kit v1 (one art
## px = one canvas px). Every Present piece is placed with its Memory twin at
## the same anchor (KitCatalog twin_of), so the layers line up piece for
## piece. Present light fixtures carry their own flicker rhythm; Memory is
## even, unlit fixtures, no pools, no shafts (kit readme, lead 2026-10-27).
## Every node is a child of the world; layer-only art joins the present_only
## / memory_only groups that SliceWorld toggles. Pieces are short names
## ("wall_bay_plain_a.png").

const BOTH := &""
const PRESENT := &"present_only"
const MEMORY := &"memory_only"
const FALLBACK_MEMORY_BAY := "wall_bay_plain_a.png"
## Bays sit this far under the ground line, behind the floor's top lip (kit readme).
const BAY_SINK := 4
## Kit columns stacked on each other lap by this much (kit readme: upper rows lap 8 px).
const COLUMN_LAP := 8.0

var world: SliceWorld
## Bay rows by "group|ground|x" of their right end: a row starting there needs no joint of its own.
var _row_ends: Dictionary = {}
## Pillars by "x|ground": the y their stack reaches.
var _pillars: Dictionary = {}


func _init(owner_world: SliceWorld) -> void:
	world = owner_world


## Texture of a short piece name in a layer (Present by default).
func tex(short: String, layer := &"present") -> Texture2D:
	var texture := KitCatalog.texture(KitCatalog.file(short, layer))
	if texture == null:
		push_warning("SliceBuilder: missing kit piece %s (%s)" % [short, layer])
	return texture


## Full file to draw for [param short] in a group's layer.
func _file_for(short: String, group: StringName) -> String:
	var present := KitCatalog.file(short, &"present")
	if group != MEMORY:
		return present
	var twin := KitCatalog.twin(present)
	if not twin.is_empty():
		return twin
	var memory := KitCatalog.file(short, &"memory")
	return memory if KitCatalog.texture(memory) else present


func _grouped(node: CanvasItem, group: StringName, z: int, parent: Node = null) -> CanvasItem:
	node.z_index = z
	if group != BOTH:
		node.add_to_group(group)
	(parent if parent else world).add_child(node)
	return node


func _anchor_offset(size: Vector2, anchor: String) -> Vector2:
	match anchor:
		"bl": return Vector2(0, -size.y)
		"bc": return Vector2(-size.x / 2.0, -size.y)
		"c": return -size / 2.0
		"tc": return Vector2(-size.x / 2.0, 0)
	return Vector2.ZERO


func _one(file: String, at: Vector2, anchor: String, group: StringName, z: int, flip: bool, tint: Color, parent: Node = null) -> Node2D:
	var node: Node2D
	var size := Vector2(16, 16)
	if KitCatalog.flickers(file):
		var lit := FlickerSprite.new()
		lit.setup(file, flip)
		lit.phase = int(absf(at.x * 7.0 + at.y * 3.0)) % 997
		size = lit.size()
		node = lit
	else:
		var sprite := Sprite2D.new()
		sprite.texture = KitCatalog.texture(file)
		sprite.centered = false
		sprite.flip_h = flip
		sprite.material = EnvironmentSurface.material_for(file)
		if sprite.texture: size = sprite.texture.get_size()
		node = sprite
	node.modulate = tint
	if z <= -2 and ("prop_cabinet" in file or "prop_gurney" in file or "prop_stool" in file or "prop_cart" in file or "prop_lockers" in file):
		node.self_modulate = Color(0.75, 0.78, 0.80, 1)
	node.position = (at + _anchor_offset(size, anchor)).round()
	_grouped(node, group, z, parent)
	return node


## Places a piece. [param anchor]: "bl" bottom-left, "bc" bottom-centre,
## "tl" top-left, "c" centre, "tc" top-centre. BOTH places the Present piece
## and its Memory twin under one holder (toggle the holder to hide both).
func piece(short: String, at: Vector2, anchor := "bl", group := PRESENT, z := -4, flip := false, tint := Color.WHITE) -> Node2D:
	if group != BOTH:
		return _one(_file_for(short, group), at, anchor, group, z, flip, tint)
	var holder := Node2D.new()
	holder.z_index = z
	if z <= -2 and ("prop_cabinet" in short or "prop_gurney" in short or "prop_stool" in short or "prop_cart" in short or "prop_lockers" in short):
		holder.modulate = Color(0.75, 0.78, 0.80, 1)
	world.add_child(holder)
	var present := KitCatalog.file(short, &"present")
	var twin := KitCatalog.twin(present)
	if twin.is_empty():
		_one(present, at, anchor, BOTH, 0, flip, tint, holder)
	else:
		_one(present, at, anchor, PRESENT, 0, flip, tint, holder)
		_one(twin, at, anchor, MEMORY, 0, flip, tint, holder)
	return holder


## Single-layer state art: the parent follows the layer, while the returned
## child keeps its own visible state across layer changes.
func state_piece(short: String, at: Vector2, anchor := "bl", group := PRESENT, z := -4) -> Node2D:
	var holder := Node2D.new()
	_grouped(holder, group, z)
	return _one(_file_for(short, group), at, anchor, BOTH, 0, false, Color.WHITE, holder)


## A layer-owned, collision-free cable through world-space [param points].
func power_line(points: PackedVector2Array, layer_group := PRESENT, z := 0) -> PowerLine:
	var line := PowerLine.new()
	line.points = points
	_grouped(line, layer_group, z)
	return line


## Tiles start at the texture column of their world x, so runs that meet
## (room to room, either side of a gap) continue one repeat without a break.
func _tile(file: String, rect: Rect2, group: StringName, z: int, tint: Color, top_row := 0) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = KitCatalog.texture(file)
	sprite.centered = false
	sprite.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	sprite.region_enabled = true
	sprite.position = rect.position.round()
	var phase := posmod(int(sprite.position.x), sprite.texture.get_width()) if sprite.texture else 0
	sprite.region_rect = Rect2(Vector2(phase, top_row), rect.size)
	sprite.modulate = tint
	_grouped(sprite, group, z)
	if "floor_slab_" in file or "floor_fill_" in file:
		EnvironmentSurface.foundation(sprite, file, rect)
	else:
		sprite.material = EnvironmentSurface.material_for(file)
	return sprite


## A strip repeated across [x0, x1) with its top at [param top]. BOTH tiles
## the Present strip and its Memory twin.
func tile_x(short: String, x0: float, x1: float, top: float, group := PRESENT, z := -4, tint := Color.WHITE) -> Sprite2D:
	var texture := tex(short)
	var h := float(texture.get_height()) if texture else 16.0
	return tile_rect(short, Rect2(x0, top, x1 - x0, h), group, z, tint)


## A fill tile repeated over [param rect] (per layer as for tile_x).
## [param top_row]: the texture row drawn at the rect's top (a strip's lower rows).
func tile_rect(short: String, rect: Rect2, group := PRESENT, z := -4, tint := Color.WHITE, top_row := 0) -> Sprite2D:
	if group == BOTH:
		_tile(_file_for(short, MEMORY), rect, MEMORY, z, tint, top_row)
		return _tile(_file_for(short, PRESENT), rect, PRESENT, z, tint, top_row)
	return _tile(_file_for(short, group), rect, group, z, tint, top_row)


## Back wall in both layers from the ground line up: kit bays with joints,
## the upper band row (with optional upper breaches at [param breaches] x,
## a wall_column_upper_a over each side as the kit readme asks), and the
## ceiling slab (art + collision) at [param ceiling_y]. Without the band row,
## a ceiling lower than the band leaves a strip over the bays: it shows the
## band's lowest rows, so the wall reaches the ceiling either way.
## Returns the Present strip (its [member KitStrip.lights] drive sequences).
func wall(x0: float, x1: float, ground: float, pattern: Array, ceiling_y: float, band := true, with_ceiling := true, breaches: Array = []) -> KitStrip:
	var present := _strip(x0, x1, ground, pattern.map(func(p: String) -> String: return KitCatalog.file(p, &"present")), PRESENT)
	var twins := pattern.map(func(p: String) -> String:
		var t := KitCatalog.twin(KitCatalog.file(p, &"present"))
		return t if not t.is_empty() else KitCatalog.file(FALLBACK_MEMORY_BAY, &"memory"))
	_strip(x0, x1, ground, twins, MEMORY)
	var bay_top := ground - 240.0
	if band and ceiling_y < bay_top:
		var band_top := bay_top - 192.0
		var breach_width := float(tex("wall_upper_breach_a.png").get_width())
		var cursor := x0
		for bx: float in breaches:
			if bx > cursor:
				tile_x("wall_upper_band_a.png", cursor, bx, band_top, BOTH, -9)
			piece("wall_upper_breach_a.png", Vector2(bx, bay_top + 8.0), "bl", BOTH, -9)
			for edge: float in [bx, bx + breach_width]:
				piece("wall_column_upper_a.png", Vector2(edge, bay_top + 8.0), "bc", BOTH, -6)
			cursor = bx + breach_width
		if cursor < x1:
			tile_x("wall_upper_band_a.png", cursor, x1, band_top, BOTH, -9)
	elif ceiling_y < bay_top:
		var band_h := float(tex("wall_upper_band_a.png").get_height())
		var rows := minf(bay_top + 8.0 - ceiling_y, band_h)
		tile_rect("wall_upper_band_a.png", Rect2(x0, bay_top + 8.0 - rows, x1 - x0, rows), BOTH, -9, Color.WHITE, int(band_h - rows))
	var fill_bottom := (bay_top - 192.0) if band and ceiling_y < bay_top else bay_top
	var fill := Rect2(x0, ceiling_y - 400.0, x1 - x0, maxf(0.0, fill_bottom - (ceiling_y - 400.0)))
	dark_fill(fill, PRESENT, -10)
	dark_fill(fill, MEMORY, -10)
	if with_ceiling:
		ceiling(x0, x1, ceiling_y)
	return present


func _strip(x0: float, x1: float, ground: float, files: Array, group: StringName) -> KitStrip:
	var strip := KitStrip.new()
	strip.position = Vector2(x0, ground)
	strip.width = x1 - x0
	strip.bay_pattern = PackedStringArray(files)
	strip.joint_piece = KitCatalog.file("wall_joint_a.png", &"present" if group == PRESENT else &"memory")
	strip.phase_seed = int(x0) % 13
	strip.sink = BAY_SINK
	# A row continuing another on the same ground: the earlier row's end joint covers the join.
	strip.start_joint = not _row_ends.has("%s|%d|%d" % [group, ground, x0])
	_row_ends["%s|%d|%d" % [group, ground, x1]] = true
	_grouped(strip, group, -8)
	return strip


## Ceiling slab: art in both layers, solid in both.
func ceiling(x0: float, x1: float, y: float) -> void:
	tile_x("ceiling_slab_a.png", x0, x1, y - 52.0, BOTH, -3)
	dark_fill(Rect2(x0, y - 400.0, x1 - x0, 348.0), PRESENT, -10)
	dark_fill(Rect2(x0, y - 400.0, x1 - x0, 348.0), MEMORY, -10)
	world.add_solid(Rect2(x0, y - 60.0, x1 - x0, 60.0), 3)


## Walkable floor: kit slab and fill per layer in [param bits], collision on
## the same bits.
func floor_run(x0: float, x1: float, ground: float, bits := 3, depth := 240.0) -> void:
	var lip := _height("floor_slab_a.png", 72.0)
	for layer in [[1, PRESENT], [2, MEMORY]]:
		if bits & layer[0]:
			tile_x("floor_slab_a.png", x0, x1, ground, layer[1], -2)
			tile_rect("floor_fill_a.png", Rect2(x0, ground + lip, x1 - x0, depth - lip), layer[1], -2)
	world.add_solid(Rect2(x0, ground, x1 - x0, depth), bits)


## Height of a piece (fills start under a slab, not over its last row).
func _height(short: String, fallback: float) -> float:
	var texture := tex(short)
	return float(texture.get_height()) if texture else fallback


## Raised walkable block (platform, ledge) drawn per layer in [param bits].
func block(rect: Rect2, bits := 3) -> StaticBody2D:
	for layer in [[1, PRESENT], [2, MEMORY]]:
		if bits & layer[0]:
			_block_art(rect, layer[1])
	return world.add_solid(rect, bits)


func _block_art(rect: Rect2, group: StringName) -> void:
	tile_x("floor_slab_b.png", rect.position.x, rect.end.x, rect.position.y, group, -2)
	var lip := _height("floor_slab_b.png", 44.0)
	if rect.size.y > lip:
		tile_rect("floor_fill_a.png", Rect2(rect.position.x, rect.position.y + lip, rect.size.x, rect.size.y - lip), group, -2)


## A structural pillar centred on [param x] in both layers, from the ground
## line up to [param top]: wall_column_a, then wall_column_upper_a stacked on
## it, each lapping the one below by COLUMN_LAP (kit readme), the last one
## cut to end at [param top]. It dresses room partitions and the steps where
## a ceiling drops, in front of ceiling slabs and behind props and Elias.
## A later call at the same spot only adds what is above the first.
func pillar(x: float, ground: float, top: float, z := -2) -> void:
	var key := "%d|%d" % [x, ground]
	var reach: float = _pillars.get(key, INF)
	if reach == INF:
		reach = _column("wall_column_a.png", x, ground, _height("wall_column_a.png", 240.0), z)
	var upper := _height("wall_column_upper_a.png", 200.0)
	while reach > top:
		var bottom := reach + COLUMN_LAP
		reach = _column("wall_column_upper_a.png", x, bottom, minf(upper, bottom - top), z)
	_pillars[key] = reach


## One column piece in both layers, bottom-centred at ([param x], [param bottom]),
## showing its lowest [param rows] rows. Returns the y of its top.
func _column(short: String, x: float, bottom: float, rows: float, z: int) -> float:
	for group: StringName in [PRESENT, MEMORY]:
		var sprite := Sprite2D.new()
		sprite.texture = KitCatalog.texture(_file_for(short, group))
		sprite.centered = false
		var size := sprite.texture.get_size() if sprite.texture else Vector2(60, rows)
		if rows < size.y:
			sprite.region_enabled = true
			sprite.region_rect = Rect2(0, size.y - rows, size.x, rows)
		sprite.position = Vector2(x - size.x / 2.0, bottom - rows).round()
		_grouped(sprite, group, z)
	return bottom - rows


func dark_fill(rect: Rect2, group := PRESENT, z := -10) -> void:
	var fill := ColorRect.new()
	fill.position = rect.position
	fill.size = rect.size
	# Present: cold near-black (lead 2026-10-27); Memory: deep Archive Blue.
	fill.color = Color("14171a") if group != MEMORY else Color("0f2230")
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_grouped(fill, group, z)


## Memory-only art for a rect: a walkable slab, or a ceiling band.
func memory_block(rect: Rect2, z := -2, walkable := true) -> void:
	if walkable:
		_block_art(rect, MEMORY)
	else:
		tile_rect("ceiling_slab_a.png", rect, MEMORY, z)


## A Memory-only passive barrier: the kit's closed security gate (304 px)
## standing on the floor; collision never extends above the visible gate.
func memory_barrier(rect: Rect2, _label := "") -> StaticBody2D:
	var file := KitCatalog.file("prop_security_gate_closed_a.png", &"memory")
	_one(file, Vector2(rect.get_center().x, rect.end.y), "bc", MEMORY, 2, false, Color.WHITE)
	var height := minf(rect.size.y, KitCatalog.texture(file).get_height())
	rect.position.y = rect.end.y - height
	rect.size.y = height
	return world.add_solid(rect, 2)


## Human-written wall text (allowed by the art bible: a person made this).
func sign(text: String, at: Vector2, group := MEMORY, size := 12) -> void:
	var label := Label.new()
	label.text = text
	label.position = at
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", Color("e4dccb") if group == MEMORY else Color("b8b6ae"))
	_grouped(label, group, 3)


## A hanging lamp: Present fails on its own rhythm (art, pool and light
## together); Memory shows the intact fixture, unlit.
func lamp(at: Vector2, group := PRESENT, on := true, _flicker_seed := 1) -> KitLamp:
	var light := KitLamp.new()
	light.position = at
	light.memory = group == MEMORY
	light.lit = on
	_grouped(light, group, -1)
	return light


## Cold daylight through an upper breach at [param x] (Present only).
func shaft(x: float, top: float, length: float) -> LightShaft:
	var beam := LightShaft.new()
	beam.position = Vector2(x, top)
	beam.length = length
	_grouped(beam, PRESENT, 6)
	return beam
