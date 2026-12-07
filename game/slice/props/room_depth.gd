class_name RoomDepth
extends Node2D
## Fixed oblique geometry in room coordinates.

var world: SliceWorld
var x0: float
var x1: float
var ground: float
var back_wall := Node2D.new()
var planes: Array[DepthPlane] = []
var ceilings: Array[DepthPlane] = []
var volumes: Array[DepthVolume] = []
var _volume_root: Node2D


class WallTopShadow extends Node2D:
	var width: float
	var wall_fade: ImageTexture
	var beam_fade: ImageTexture

	func _init(left: float, right: float, ceiling_y: float) -> void:
		name = "WallTopShadow"
		position = Vector2(left, ceiling_y)
		width = right - left
		z_index = -2  # Below the ceiling underside (-1).
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		var wall := Image.create_empty(1, 70, false, Image.FORMAT_RGBA8)
		for y in wall.get_height():
			wall.set_pixel(0, y, Color(0, 0, 0, 0.65 * (1.0 - pow(y / 70.0, 0.7))))
		wall_fade = ImageTexture.create_from_image(wall)
		var beam := Image.create_empty(1, 45, false, Image.FORMAT_RGBA8)
		for y in beam.get_height():
			beam.set_pixel(0, y, Color(0, 0, 0, 0.28 * (1.0 - y / 44.0)))
		beam_fade = ImageTexture.create_from_image(beam)

	func _draw() -> void:
		var back_edge := DepthPlane.CEILING_DEPTH
		draw_texture_rect(wall_fade, Rect2(0, back_edge, width, wall_fade.get_height()), false)
		for x in range(60, ceili(width), 240):
			draw_texture_rect(beam_fade, Rect2(x, back_edge, minf(18, width - x), beam_fade.get_height()), false)
		draw_rect(Rect2(0, -1, width, 1), Color(0, 0, 0, 0.5))


func setup(owner_world: SliceWorld, left: float, right: float, floor_y: float,
		floors: Array[Dictionary], ceiling_spans: Array[Dictionary]) -> void:
	world = owner_world
	x0 = left
	x1 = right
	ground = floor_y
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	back_wall.name = "BackWall"
	back_wall.position = Vector2(SliceLayout.DEPTH_OFFSET.x, 0)
	# Keep the overscanned wall behind the adjacent bay, its trim and floor fill.
	back_wall.z_index = -5
	add_child(back_wall)
	for group: StringName in [SliceBuilder.PRESENT, SliceBuilder.MEMORY]:
		var era := &"present" if group == SliceBuilder.PRESENT else &"memory"
		var bit := 1 if group == SliceBuilder.PRESENT else 2
		var slab := KitCatalog.texture(KitCatalog.file("floor_slab_a.png", era))
		for span in floors:
			if (int(span.bits) & bit) == 0:
				continue
			var plane := DepthPlane.new()
			plane.name = str(era).capitalize() + "Floor"
			plane.setup(span.x0, span.x1, span.ground, slab, group)
			if group == SliceBuilder.PRESENT:
				plane.modulate = Color(1.22, 1.22, 1.22)
				_add_floor_mud(plane)
			add_child(plane, true)
			planes.append(plane)
		var cut := KitCatalog.texture(KitCatalog.file("ceiling_cut_a.png", era))
		for span in ceiling_spans:
			var underside := DepthPlane.new()
			underside.name = str(era).capitalize() + "Ceiling"
			underside.setup(span.x0, span.x1, span.y, cut, group, true)
			add_child(underside, true)
			ceilings.append(underside)
	for span in ceiling_spans:
		add_child(WallTopShadow.new(span.x0, span.x1, span.y), true)


func _add_floor_mud(plane: DepthPlane) -> void:
	var rng := RandomNumberGenerator.new()
	var walkway := plane.area
	rng.seed = hash(Vector2i(int(walkway.position.x), int(plane.front_y)))
	var x := walkway.position.x + rng.randf() * 250.0
	while x < walkway.end.x:
		var mud := Sprite2D.new()
		var short := "floor_mud_%s.png" % "abcd"[rng.randi() % 4]
		mud.texture = KitCatalog.texture(KitCatalog.file(short, &"present"))
		var center := Vector2(x, plane.front_y - rng.randf_range(6.0, 20.0))
		# Crop at the walkway edges while keeping the seeded centre and full-size texels.
		var size := mud.texture.get_size()
		var full := Rect2((center - size * 0.5).round(), size)
		var visible_part := full.intersection(walkway)
		mud.position = center.round()
		mud.region_enabled = true
		mud.region_rect = Rect2(visible_part.position - full.position, visible_part.size)
		mud.centered = false
		mud.offset = visible_part.position - mud.position
		mud.z_index = plane.z_index + 1
		mud.material = SliceBuilder.decal_material()
		mud.add_to_group(SliceBuilder.PRESENT)
		add_child(mud)
		x += 250.0 + rng.randf() * 354.0


func back_point(p: Vector2) -> Vector2:
	return p + SliceLayout.DEPTH_OFFSET


func add_volume(rect: Rect2, front_source: Array[CanvasItem], group: StringName, opening_height := 0.0, side_texture: Texture2D = null) -> DepthVolume:
	if _volume_root == null:
		# The camera can hide all volumes while their era groups switch independently.
		_volume_root = Node2D.new()
		_volume_root.name = "Volumes"
		add_child(_volume_root)
	var volume := DepthVolume.new()
	_volume_root.add_child(volume)
	if group != SliceBuilder.BOTH:
		volume.add_to_group(group)
	volume.setup(self, rect, front_source, group, opening_height, side_texture)
	volumes.append(volume)
	return volume


func set_floor_decal(group: StringName, texture: Texture2D, left: float) -> void:
	for plane in planes:
		if plane.group == group:
			plane.set_decal(texture, left)


func _process(_delta: float) -> void:
	if not is_instance_valid(world.camera):
		return
	var cam_x := roundf(world.camera.get_screen_center_position().x)
	var in_room := cam_x >= x0 and cam_x < x1
	back_wall.visible = in_room
	if _volume_root:
		_volume_root.visible = in_room
