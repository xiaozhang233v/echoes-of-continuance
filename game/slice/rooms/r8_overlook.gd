extends SliceRoom
## R8 Outer overlook: the empty city (level doc R8). The window wall fills
## half the screen with the ruined city and the settlement's few warm lights
## (kit far strip). Elias leaves the only footprints in the dust. A wall
## ARGUS camera slowly turns to him with its lens unlit (observing, no
## magenta). Walking on ends the slice: a fade to Charcoal and the end card.

const CAMERA_X := 19020.0
const END_X := 19330.0
## Wide framed opening; the outside columns leave 900 px fully clear.
const OVERLOOK := Vector2(18336.0, 19296.0)

var argus: ArgusCamera
var ended := false
var _prints: Node2D


func build() -> void:
	var ceiling := ground - SliceLayout.ROOM_HEIGHT
	# One broad opening replaces three separate windows. All crops remain
	# native-pixel pieces of the existing overlook bay, with no middle mullions.
	# This abandoned overlook has no working wall lamps. Keep the unlit
	# housings, but disable their emissive layers only in this Present room.
	for run in [Vector2(x0,OVERLOOK.x),Vector2(OVERLOOK.y,x1)]:
		var strip := b.wall(run.x,run.y,ground,["wall_bay_plain_a.png" if run.x==x0 else "wall_bay_plain_b.png"],ceiling,true,false)
		for lamp in strip.lights:
			lamp.set_powered(false)
	b.ceiling(x0, x1, ceiling)
	for group: StringName in [SliceBuilder.PRESENT, SliceBuilder.MEMORY]:
		b.roof_fill(Rect2(OVERLOOK.x, ceiling - 452, OVERLOOK.y - OVERLOOK.x, 400), group)
		b.tile_rect("wall_upper_band_a.png", Rect2(OVERLOOK.x, ceiling, OVERLOOK.y - OVERLOOK.x, 172), group, -9)
		b.tile_rect("wall_upper_band_a.png", Rect2(OVERLOOK.x, -64, OVERLOOK.y - OVERLOOK.x, 68), group, -8, Color.WHITE, 132)
		# Crop the bay's transparent pane. It retains the opening metadata used
		# by the seam audit while showing the existing parallax city behind it.
		for dx in range(0, int(OVERLOOK.y - OVERLOOK.x), 84):
			for pane_y in range(-260, -64, 48):
				var pane := b.tile_rect("wall_bay_overlook_a.png", Rect2(OVERLOOK.x + dx, pane_y, minf(84, OVERLOOK.y - OVERLOOK.x - dx), minf(48, -64 - pane_y)), group, -8)
				pane.region_rect.position = Vector2(58, 111)
	for edge in [OVERLOOK.x, OVERLOOK.y]:
		b.pillar(edge, ground, ceiling, -6)
	# The shared city planes now provide the whole outlook, including warm
	# inhabited windows. Old flat tower/settlement stamps floated over the
	# detailed panorama and are no longer placed inside the window.
	b.floor_run(x0, x1, ground)
	world.add_solid(Rect2(x1, ceiling - 400, 60, ground - ceiling + 400), 3)
	var fissure:=FloorFissure.new()
	fissure.position=Vector2(x0+120,ground)
	fissure.width=200
	fissure.z_index=-1
	fissure.add_to_group(SliceBuilder.PRESENT)
	world.add_child(fissure)
	argus = ArgusCamera.new()
	argus.position = Vector2(CAMERA_X, ground - 300)
	argus.side_piece = b.tex("prop_argus_cam_side_a.png")
	argus.turned_piece = b.tex("prop_argus_cam_turned_a.png")
	world.add_child(argus)
	argus.setup(world)
	_prints = Node2D.new()
	_prints.z_index = -1
	_prints.add_to_group(SliceBuilder.PRESENT)
	world.add_child(_prints)
	trigger(Rect2(x0 + 40, ground - 300, 60, 300), func(_t: SliceTrigger) -> void: world.set_checkpoint(&"r8_entry", Vector2(x0 + 120, ground - 60)), 3, true)
	trigger(Rect2(END_X, ground - 300, 60, 300), _end, 3, true)


func entered() -> void:
	world.active_encounter = &""
	world.hud.hint = ""
	if not world.player.animation_event.is_connected(_on_step):
		world.player.animation_event.connect(_on_step)


func reset_room() -> void:
	super()
	ended = false
	world.hud.ending = false
	world.hud.fade = 0.0
	world.hud.fade_target = 0.0
	world.player.controls_enabled = true
	argus.aim = 0.0
	for mark in _prints.get_children():
		mark.queue_free()


## Elias's own footprints, the only ones here.
func _on_step(event: Dictionary) -> void:
	if event.type != &"footstep" or world.current_room != room_id or world.current_layer != 0:
		return
	var feet: Vector2 = world.player.global_position + Vector2(-world.player.facing * 6, world.player.body_size.y / 2.0)
	var mark := ColorRect.new()
	mark.color = Color(0.12, 0.1, 0.09, 0.7)
	mark.size = Vector2(6, 2)
	mark.position = feet.round() + Vector2(-3, -1)
	_prints.add_child(mark)


func _end(_zone: SliceTrigger) -> void:
	if ended:
		return
	ended = true
	world.player.controls_enabled = false
	world.hud.ending = true
	world.hud.fade_target = 1.0
