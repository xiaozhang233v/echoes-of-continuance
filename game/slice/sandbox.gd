extends SliceWorld
## Vertical-slice engine sandbox: one Present corridor on the texel-1 canvas,
## built from the environment kit (assets/environment/kit_v1). It exists to
## show and test the foundation (pixel display, Elias, Patrol Hound, lighting,
## particles, camera, layer seam) until the coordinating session's slice
## layout replaces it. Launch: res://slice/sandbox.tscn

const KIT := "res://assets/environment/kit_v1/present/manifest.json"
const GROUND := 600.0
const WIDTH := 2560.0
const BREACH := Vector2(760, 1080)

@export var lamp_x := PackedFloat32Array([520, 1352, 2172])


func build_room() -> void:
	active_encounter = &"sandbox"
	var sky := SkyBackdrop.new()
	sky.name = "Sky"
	add_child(sky)
	layer_changed.connect(func(layer: int) -> void: sky.memory = layer == 1)
	# Lower storey: the walkable corridor.
	var wall := _strip(Vector2(0, GROUND), WIDTH, ["env_outerlab_pre_wall_bay_plain_a.png", "env_outerlab_pre_wall_bay_window_a.png", "env_outerlab_pre_wall_bay_plain_b.png", "env_outerlab_pre_wall_bay_window_b.png"], Color.WHITE)
	var storey := wall.bay_height() if wall.bay_height() > 0 else 240.0
	var upper_y := GROUND - storey
	# Upper storey seen in section, darker, broken open at the breach.
	_strip(Vector2(0, upper_y), BREACH.x, ["env_outerlab_pre_wall_bay_window_b.png", "env_outerlab_pre_wall_bay_plain_b.png", "env_outerlab_pre_wall_bay_plain_a.png"], Color(0.62, 0.6, 0.58))
	var right_upper := _strip(Vector2(BREACH.y, upper_y), WIDTH - BREACH.y, ["env_outerlab_pre_wall_bay_plain_b.png", "env_outerlab_pre_wall_bay_window_a.png", "env_outerlab_pre_wall_bay_plain_a.png"], Color(0.62, 0.6, 0.58))
	right_upper.z_index = 0
	# Floor slabs between storeys and on the ground.
	_floor(Vector2(0, upper_y - 2), BREACH.x, "env_outerlab_pre_floor_slab_b.png", Color(0.7, 0.68, 0.66))
	_floor(Vector2(BREACH.y, upper_y - 2), WIDTH - BREACH.y, "env_outerlab_pre_floor_slab_b.png", Color(0.7, 0.68, 0.66))
	_floor(Vector2(0, GROUND), WIDTH, "env_outerlab_pre_floor_slab_a.png", Color.WHITE)
	var structure := Node2D.new()
	structure.name = "Structure"
	structure.z_index = -3
	structure.draw.connect(_draw_structure.bind(structure, upper_y))
	add_child(structure)
	# Collision: ground, end walls, a raised slab, Present-only rubble.
	add_solid(Rect2(-40, GROUND, WIDTH + 80, 160), 3)
	add_solid(Rect2(-40, -200, 40, 1000), 3)
	add_solid(Rect2(WIDTH, -200, 40, 1000), 3)
	add_solid(Rect2(1600, 488, 260, 112), 3)
	_floor(Vector2(1600, 488), 260, "env_outerlab_pre_floor_slab_b.png", Color.WHITE)
	var rubble := add_solid(Rect2(2032, 492, 88, 108), 1)
	rubble.add_to_group(&"present_only")
	var rubble_art := Node2D.new()
	rubble_art.draw.connect(_draw_rubble.bind(rubble_art))
	rubble_art.add_to_group(&"present_only")
	add_child(rubble_art)
	_occluder(Rect2(1600, 488, 260, 112))
	_occluder(Rect2(2032, 492, 88, 108), &"present_only")
	# Light: amber failing lamps (Present) / steady cool lights (Memory).
	for i in lamp_x.size():
		var lamp := AmberLamp.new()
		lamp.position = Vector2(lamp_x[i], upper_y + 64)
		lamp.flicker_seed = 11 + i
		lamp.add_to_group(&"present_only")
		add_child(lamp)
		var steady := AmberLamp.new()
		steady.position = lamp.position
		steady.flicker = false
		steady.color = Color("d6e4ee")
		steady.bulb_color = Color("eef6fa")
		steady.energy = 0.55
		steady.cast_shadows = false
		steady.add_to_group(&"memory_only")
		add_child(steady)
	var shaft := LightShaft.new()
	shaft.position = Vector2((BREACH.x + BREACH.y) / 2.0 - 60, upper_y - 30)
	shaft.length = GROUND - shaft.position.y + 40
	shaft.add_to_group(&"present_only")
	add_child(shaft)
	var calm := LightShaft.new()
	calm.position = shaft.position
	calm.length = shaft.length
	calm.dust = false
	calm.beam_alpha = 0.05
	calm.color = Color("c7d6dc")
	calm.light_energy = 0.45
	calm.add_to_group(&"memory_only")
	add_child(calm)
	var foreground := Node2D.new()
	foreground.name = "Foreground"
	foreground.z_index = 30
	foreground.draw.connect(_draw_foreground.bind(foreground))
	add_child(foreground)


func _strip(at: Vector2, run: float, pattern: Array, tint: Color) -> KitStrip:
	var strip := KitStrip.new()
	strip.position = at
	strip.width = run
	strip.bay_pattern = PackedStringArray(pattern)
	strip.joint_piece = "env_outerlab_pre_wall_joint_a.png"
	strip.tint = tint
	strip.z_index = -5
	add_child(strip)
	return strip


func _floor(at: Vector2, run: float, piece: String, tint: Color) -> KitStrip:
	var strip := KitStrip.new()
	strip.position = at
	strip.width = run
	strip.floor_piece = piece
	strip.tint = tint
	strip.z_index = -2
	add_child(strip)
	return strip


func _occluder(rect: Rect2, group: StringName = &"") -> void:
	var occluder := LightOccluder2D.new()
	var polygon := OccluderPolygon2D.new()
	polygon.polygon = PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)])
	occluder.occluder = polygon
	if group != &"":
		occluder.add_to_group(group)
	add_child(occluder)


## Ceiling mass above the upper storey and the jagged breach edges.
func _draw_structure(canvas: Node2D, upper_y: float) -> void:
	var mass := Color("1e1a17")
	var edge := Color("2c2520")
	var top := upper_y - 240.0
	# Earth under the floor slabs.
	canvas.draw_rect(Rect2(-40, GROUND + 40, WIDTH + 80, 200), Color("15120f"))
	canvas.draw_rect(Rect2(-40, -40, BREACH.x + 40, top + 40 + 26), mass)
	canvas.draw_rect(Rect2(BREACH.y, -40, WIDTH - BREACH.y + 40, top + 40 + 26), mass)
	# Broken slab ends hanging into the breach.
	var left := PackedVector2Array([Vector2(BREACH.x - 6, top - 40), Vector2(BREACH.x + 34, top - 40), Vector2(BREACH.x + 22, top + 14), Vector2(BREACH.x + 40, top + 30), Vector2(BREACH.x + 12, top + 64), Vector2(BREACH.x + 20, upper_y - 40), Vector2(BREACH.x + 4, upper_y + 4), Vector2(BREACH.x - 6, upper_y + 4)])
	var right := PackedVector2Array([Vector2(BREACH.y + 6, top - 40), Vector2(BREACH.y - 26, top - 40), Vector2(BREACH.y - 14, top + 22), Vector2(BREACH.y - 38, top + 48), Vector2(BREACH.y - 18, upper_y - 70), Vector2(BREACH.y - 30, upper_y - 18), Vector2(BREACH.y - 8, upper_y + 4), Vector2(BREACH.y + 6, upper_y + 4)])
	canvas.draw_colored_polygon(left, mass)
	canvas.draw_colored_polygon(right, mass)
	canvas.draw_polyline(left, edge, 1.0)
	canvas.draw_polyline(right, edge, 1.0)
	# Rebar stubs.
	for x in [BREACH.x + 30, BREACH.x + 44, BREACH.y - 36, BREACH.y - 50]:
		canvas.draw_line(Vector2(x, upper_y - 2), Vector2(x + 6, upper_y + 16), Color("4a3022"), 1.0)


func _draw_rubble(canvas: Node2D) -> void:
	# A collapsed ceiling slab: broken pieces of the kit's own floor slab,
	# tilted and stacked, so the debris shares the room's texel and palette.
	var slab: Texture2D = load(KIT.get_base_dir().path_join("env_outerlab_pre_floor_slab_b.png"))
	var ink := Color("181615")
	canvas.draw_colored_polygon(PackedVector2Array([Vector2(2022, GROUND), Vector2(2040, 548), Vector2(2070, 530), Vector2(2104, 540), Vector2(2128, GROUND)]), Color("2a231e"))
	if slab:
		for piece in [[Vector2(2028, 556), -0.32, Rect2(0, 0, 70, 30)], [Vector2(2060, 520), 0.42, Rect2(90, 4, 56, 34)], [Vector2(2050, 486), -0.12, Rect2(150, 0, 64, 26)], [Vector2(2086, 560), 0.18, Rect2(30, 8, 44, 30)]]:
			canvas.draw_set_transform(piece[0], piece[1])
			var region: Rect2 = piece[2]
			canvas.draw_texture_rect_region(slab, Rect2(Vector2.ZERO, region.size), region, Color(0.82, 0.78, 0.74))
			canvas.draw_rect(Rect2(Vector2.ZERO, region.size), ink, false, 1.0)
		canvas.draw_set_transform(Vector2.ZERO)
	for bar in [[Vector2(2060, 500), Vector2(2048, 470)], [Vector2(2098, 536), Vector2(2116, 512)]]:
		canvas.draw_line(bar[0], bar[1], Color("4a3022"), 1.0)


## Near-black foreground silhouettes (the frame's dark lower corners).
func _draw_foreground(canvas: Node2D) -> void:
	var ink := Color("0b0a0a")
	canvas.draw_colored_polygon(PackedVector2Array([Vector2(-40, 720), Vector2(-40, 640), Vector2(60, 626), Vector2(150, 612), Vector2(250, 640), Vector2(300, 690), Vector2(330, 720)]), ink)
	canvas.draw_colored_polygon(PackedVector2Array([Vector2(1180, 720), Vector2(1230, 684), Vector2(1300, 676), Vector2(1350, 700), Vector2(1380, 720)]), ink)
	canvas.draw_colored_polygon(PackedVector2Array([Vector2(2300, 720), Vector2(2360, 660), Vector2(2470, 640), Vector2(2600, 630), Vector2(2600, 720)]), ink)
