class_name EnvironmentSurface
extends RefCounted
## Shared environment materials and decoration; no gameplay state.
const SURFACE := preload("res://core/shaders/environment_surface.gdshader")
static var _materials: Dictionary = {}
static var _window_materials: Array[ShaderMaterial] = []


static func material_for(file: String) -> ShaderMaterial:
	if _materials.has(file):
		return _materials[file]
	var material := ShaderMaterial.new()
	material.shader = SURFACE
	if "ceiling_cut_" in file or "ceiling_tiles_" in file or "floor_front_" in file or "floor_base_" in file:
		material.set_shader_parameter("contrast", 1.0)
	var memory := file.begins_with("env_outerlab_mem_")
	material.set_shader_parameter("memory", memory)
	var apertures: Array[Rect2] = []
	if "wall_bay_window_a" in file:
		apertures = [Rect2(58, 89, 194, 76)]
	elif "wall_bay_window_b" in file:
		apertures = [Rect2(49, 87, 149, 71)]
	elif "wall_upper_band" in file:
		apertures = [Rect2(0, 26, 70, 34), Rect2(79, 26, 57, 34), Rect2(170, 26, 62, 34), Rect2(245, 26, 73, 34), Rect2(347, 26, 37, 34)]
	elif "wall_upper_breach" in file and memory:
		apertures = [Rect2(70, 48, 55, 94), Rect2(130, 48, 148, 94), Rect2(284, 48, 63, 94)]
	var values := PackedVector4Array()
	for i in 8:
		var r := apertures[i] if i < apertures.size() else Rect2()
		values.append(Vector4(r.position.x, r.position.y, r.size.x, r.size.y))
	material.set_shader_parameter("openings", values)
	material.set_shader_parameter("opening_count", apertures.size())
	var fill_holes := "breach" in file
	material.set_shader_parameter("fill_holes", fill_holes)
	if not apertures.is_empty() or fill_holes:
		material.set_shader_parameter("distant_city", load("res://assets/environment/visual_v2/city_%s.png" % ("memory" if memory else "present")))
		material.set_shader_parameter("near_city", load("res://assets/environment/visual_v2/city_near.png"))
		_window_materials.append(material)
	_materials[file] = material
	return material


static func update_camera(centre: Vector2) -> void:
	for material in _window_materials:
		material.set_shader_parameter("camera_centre", centre)


static func foundation(sprite: Sprite2D, file: String, rect: Rect2) -> void:
	var material := material_for(file).duplicate() as ShaderMaterial
	var lip := 7.0 if "floor_slab_" in file or "floor_front_" in file else 0.0
	material.set_shader_parameter("hide_surface", true)
	material.set_shader_parameter("keep_top", lip)
	sprite.material = material
	var face := FoundationFace.new()
	face.name = "FoundationFace"
	face.area = rect
	face.top_lip = lip
	face.memory = file.begins_with("env_outerlab_mem_")
	face.painted_strip = "floor_front_" in file or "floor_base_" in file
	face.road_texture = KitCatalog.texture(KitCatalog.file("floor_slab_a.png", &"memory" if face.memory else &"present"))
	face.source_texture = sprite.texture if face.painted_strip else face.road_texture
	face.set_meta("visual_role", "foundation")
	sprite.add_child(face)


static func dress_solids(world: Node) -> void:
	for body in world.get_children():
		if not body is StaticBody2D or not body.has_meta("rect"):
			continue
		# Bounding rectangles are not silhouettes (especially stair ramps).
		# Only explicitly authored solids may request this decorative treatment.
		if not body.get_meta("needs_volume",false):
			continue
		if body.has_meta("natural_prop_depth"):
			continue
		var rect: Rect2 = body.get_meta("rect")
		if rect.size.x < 48 or rect.size.x > 480 or rect.size.y < 32 or rect.size.y > 440:
			continue
		var ground := 600.0
		for id: StringName in SliceLayout.ROOMS:
			var data := SliceLayout.room(id)
			if rect.get_center().x >= data.x0 and rect.get_center().x < data.x1:
				ground = data.ground
				break
		if rect.position.y >= ground - 20 or rect.end.y > ground + 4:
			continue
		for spec in [[1, &"present_only"], [2, &"memory_only"]]:
			if body.collision_layer & spec[0] == 0:
				continue
			var volume := ObstacleVolume.new()
			volume.name = "ObstacleVolume"
			volume.position = rect.position.round()
			volume.size = rect.size
			volume.memory = spec[0] == 2
			volume.z_index = 0
			volume.add_to_group(spec[1])
			volume.set_meta("collision_rect", rect)
			world.add_child(volume)


static func break_floor_edge(world: Node, at_x: float, ground: float, left_bank: bool) -> void:
	for node in world.find_children("*", "", true, false):
		if not node is FoundationFace:
			continue
		var face := node as FoundationFace
		var sprite := face.get_parent() as Sprite2D
		if not sprite or not sprite.is_in_group(&"present_only") or not sprite.has_meta("walkable_surface_y"):
			continue
		if not is_equal_approx(sprite.get_meta("walkable_surface_y"), ground):
			continue
		var edge: float = face.area.end.x if left_bank else face.area.position.x
		if is_equal_approx(edge, at_x):
			face.break_edge(not left_bank, ground)
	var depth := CliffDepth.new()
	depth.position = Vector2(at_x,ground)
	depth.left_bank = left_bank
	depth.z_index = -3
	depth.add_to_group(&"present_only")
	world.add_child(depth)
	var damage := FracturedEdge.new()
	damage.position = Vector2(at_x,ground)
	damage.left_bank = left_bank
	damage.z_index = -1
	damage.add_to_group(&"present_only")
	world.add_child(damage)


## Bespoke props use the original alpha silhouette for shading and shadows.
## The holder and layer groups remain intact, including their visibility.
static func natural_prop(art: Node2D, form := 0) -> void:
	var sprites: Array[Node] = art.find_children("*", "Sprite2D", true, false)
	if art is Sprite2D:
		sprites.push_front(art)
	for node in sprites:
		var sprite := node as Sprite2D
		var material := ShaderMaterial.new()
		material.shader = preload("res://core/shaders/natural_prop_depth.gdshader")
		material.set_shader_parameter("form", form)
		sprite.material = material
		sprite.set_meta("natural_prop_depth", true)
		var shadow := Sprite2D.new()
		shadow.name = "SilhouetteShadow"
		shadow.texture = sprite.texture
		shadow.centered = sprite.centered
		shadow.flip_h = sprite.flip_h
		shadow.offset = sprite.offset
		shadow.position = Vector2(4, 3) if form != 2 else Vector2(3, 2)
		shadow.modulate = Color(0.01, 0.017, 0.022, 0.52 if form != 2 else 0.37)
		var unshaded := CanvasItemMaterial.new()
		unshaded.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		shadow.material = unshaded
		shadow.show_behind_parent = true
		sprite.add_child(shadow)


static func prop_contact_shadow(world: Node, at: Vector2, width: float) -> void:
	var holder := Node2D.new()
	holder.name = "PropContactShadow"
	holder.position = at.round()
	holder.z_index = -1
	world.add_child(holder)
	for pass_index in 3:
		var shape := Polygon2D.new()
		var points := PackedVector2Array()
		for i in 16:
			var angle := TAU * i / 16.0
			points.append(Vector2(cos(angle) * (width / 2 - pass_index * 7), sin(angle) * (4 - pass_index)))
		shape.polygon = points
		shape.color = Color(0.012, 0.02, 0.025, 0.19 + pass_index * 0.08)
		holder.add_child(shape)
