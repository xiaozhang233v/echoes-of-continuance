class_name RoofStructure
extends Node2D
## Both eras sample the same world-aligned panels. Present adds a Wang damage row.

const TILES: JSON = preload("res://assets/environment/kit_v1/ceiling_tiles.json")
const PLENUM_HEIGHT := 348

static var structure_sequence := PackedInt32Array()
static var damage_sequence := PackedInt32Array()

var size := Vector2.ZERO
var memory := false
var is_cut := false
var texture: Texture2D


class DamageLayer extends Node2D:
	var texture: Texture2D

	func _draw() -> void:
		var roof := get_parent() as RoofStructure
		roof._draw_tiles(self, texture, true)


static func build_sequence(layer: Dictionary, world_end: int) -> PackedInt32Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(layer.seed)
	var entries: Array = layer.get("tiles", [])
	var order := PackedInt32Array()
	var last_used := {}
	var next_left := -1
	for _x in range(0, world_end, int(layer.width)):
		var candidates := PackedInt32Array()
		var weights := PackedFloat32Array()
		for tile_id in int(layer.count):
			var gap := int(layer.repeat_gap)
			var weight := 1.0
			if not entries.is_empty():
				var tile: Dictionary = entries[tile_id]
				if (next_left == -1 and tile.hole) or (next_left != -1 and int(tile.left) != next_left):
					continue
				if tile.hole:
					gap = int(layer.hole_repeat_gap)
					weight = float(layer.hole_weight)
				var right := int(tile.right)
				var crack_count := (right & 1) + ((right >> 1) & 1)
				weight *= pow(float(layer.right_bit_weight), crack_count)
			if last_used.has(tile_id) and order.size() - int(last_used[tile_id]) <= gap:
				continue
			candidates.append(tile_id)
			weights.append(weight)
		var chosen := candidates[rng.rand_weighted(weights)]
		last_used[chosen] = order.size()
		order.append(chosen)
		if not entries.is_empty():
			next_left = int(entries[chosen].right)
	return order


func _ready() -> void:
	if structure_sequence.is_empty():
		var world_end := 0
		for room: Dictionary in SliceLayout.ROOMS.values():
			world_end = maxi(world_end, int(room.x1))
		structure_sequence = build_sequence(TILES.data.structure, world_end)
		damage_sequence = build_sequence(TILES.data.damage, world_end)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var era := &"memory" if memory else &"present"
	texture = KitCatalog.texture(KitCatalog.file("ceiling_tiles_a.png", era))
	if not memory:
		for kind: String in ["shade", "cover"]:
			var layer := DamageLayer.new()
			layer.name = "Damage" + kind.capitalize()
			layer.texture = KitCatalog.texture(KitCatalog.file("ceiling_damage_%s_a.png" % kind, era))
			if kind == "shade":
				layer.material = SliceBuilder.decal_material()
			add_child(layer)


func source_row(local_y: int) -> int:
	return PLENUM_HEIGHT + local_y if is_cut else posmod(local_y - int(size.y), PLENUM_HEIGHT)


## The source extends to the next tile edge, clipped to this roof and its row band.
func source_region_at(at: Vector2i, damage := false) -> Rect2i:
	if damage and (memory or (not is_cut and at.y < int(size.y) - PLENUM_HEIGHT)):
		return Rect2i()
	var layer: Dictionary = TILES.data.damage if damage else TILES.data.structure
	var order := damage_sequence if damage else structure_sequence
	var width := int(layer.width)
	var height := int(layer.height)
	var columns := int(layer.columns)
	var world_x := int(global_position.x) + at.x
	@warning_ignore("integer_division")
	var tile_id := order[world_x / width]
	var column := world_x % width
	var row := source_row(at.y)
	@warning_ignore("integer_division")
	var origin := Vector2i(tile_id % columns * width + column, tile_id / columns * height + row)
	var band_end := height if is_cut else PLENUM_HEIGHT
	return Rect2i(origin, Vector2i(mini(int(size.x) - at.x, width - column),
		mini(int(size.y) - at.y, band_end - row)))


func _draw_tiles(item: CanvasItem, atlas: Texture2D, damage: bool) -> void:
	var at := Vector2i.ZERO
	if damage and not is_cut:
		at.y = maxi(0, int(size.y) - PLENUM_HEIGHT)
	while at.x < int(size.x) and at.y < int(size.y):
		var source := source_region_at(at, damage)
		item.draw_texture_rect_region(atlas, Rect2(at, source.size), Rect2(source))
		at.x += source.size.x
		if at.x == int(size.x):
			at.x = 0
			at.y += source.size.y


func _draw() -> void:
	if not is_cut:
		draw_rect(Rect2(Vector2.ZERO, size), Color("637078") if memory else Color("3c474e"))
	_draw_tiles(self, texture, false)
