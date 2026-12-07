extends SliceRoom
## R6 Service passage: C2 lights-on and C3 the shield wall (level doc C2, C3).
## C2: when R5 restores power the lamps come on one by one (0.3 s apart);
## halfway two Patrol Hounds' visors light and they rise. One attacks at a
## time. Pushing a hound into the live puddle stuns it for 1.5 s with its
## weak point open; Elias in the water takes low damage. The second hound
## starts on a 1 EH platform and pounces down from it.
## C3: a Bulwark fills the low corridor (it cannot be jumped). Solution A:
## switch to Memory (no Bulwark there), walk past, switch back behind it and
## strike the vent while it turns. Solution B: lure it onto hatch H-01 and
## pull the wall lever; it drops into the pipe pit and overloads. Memory
## shows the original sign "MAINTENANCE HATCH H-01 · LOAD 400 kg".

const HOUND := preload("res://enemies/hound/hound.tscn")
const BULWARK := preload("res://enemies/bulwark/bulwark.tscn")
const GUN := preload("res://enemies/variants/gun.tscn")
const LAMPS := [12450.0, 13200.0]
const LAMP_STEP := 0.3
const PUDDLE := Vector2(12620.0, 12840.0)
const PLATFORM := Rect2(13300.0, 480.0, 260.0, 120.0)
const C3_X := 13700.0
const LOW_CEILING := 186.0
const HATCH := Vector2(14150.0, 14376.0)
const LEVER_X := 13980.0
const BULWARK_X := 14560.0

var lamps: Array[KitLamp] = []
## The C2 lights in sequence order: wall tube strips and lamps, near to far.
var lights: Array[FlickerSprite] = []
var hounds: Array[PatrolHound] = []
var bulwark: BulwarkHound
## A Gun hound holds the 1 EH platform (proposed: variants into the slice).
var gun: HoundVariant
var hatch: HatchTrap
var memory_hatch: HatchTrap
var puddle: ShockPuddle
var powered := false
var _lights_time := -1.0
var _c3_awake := false


func build() -> void:
	var ceiling := ground - SliceLayout.ROOM_HEIGHT
	var low := ground - LOW_CEILING
	var strip := b.wall(x0, C3_X, ground, ["wall_bay_plain_a.png", "wall_bay_plain_b.png", "wall_bay_window_b.png", "wall_bay_plain_a.png", "wall_bay_breach_a.png", "wall_bay_plain_b.png", "wall_bay_plain_a.png"], ceiling, true, true, [x0 + 1040])
	b.shaft(x0 + 1120, ground - 380, 440)
	# The office's structural floor is also this corridor's ceiling. Keep its
	# collision, but do not draw an outdoor paving/ceiling strip below the room.
	b.wall(C3_X, x1, ground, ["wall_bay_plain_b.png", "wall_bay_plain_a.png", "wall_bay_plain_b.png", "wall_bay_plain_a.png", "wall_bay_plain_b.png", "wall_bay_plain_a.png"], low, false, false)
	world.add_solid(Rect2(C3_X,low-60,x1-C3_X,60),3)
	world.add_solid(Rect2(C3_X, ceiling - 60, x1 - C3_X, low - ceiling + 60), 3)
	b.dark_fill(Rect2(C3_X, ceiling - 400, x1 - C3_X, low - ceiling + 400), SliceBuilder.PRESENT, -10)
	b.dark_fill(Rect2(C3_X, ceiling - 400, x1 - C3_X, low - ceiling + 400), SliceBuilder.MEMORY, -10)
	# Above the low corridor: a mezzanine wall band and ducts, not a black void.
	b.tile_x("wall_upper_band_b.png", C3_X, x1, low - 452.0, SliceBuilder.BOTH, -9, Color(0.55, 0.53, 0.52))
	# Reserve one continuous wall/floor for the offices, without a window band
	# running behind their furniture or three separate pasted-on room shells.
	# Only four pixels bridge the kit band to the modeled ceiling. The former
	# 190px backing kept drawing an entire wall hidden behind each office.
	b.recess(Rect2(C3_X,low-252,x1-C3_X,4),SliceBuilder.BOTH,-8)
	# OfficeGallery supplies one thick floor/beam, with no asphalt lip or gap
	# between a floating furniture image and a separate 2D road underneath.
	for layer in [SliceBuilder.PRESENT,SliceBuilder.MEMORY]:
		var gallery:=OfficeGallery.new()
		gallery.position=Vector2(C3_X,low-62)
		gallery.width=x1-C3_X
		gallery.lower_wall_top=ground-240.0+SliceBuilder.BAY_SINK
		gallery.memory=layer==SliceBuilder.MEMORY
		gallery.z_index=-5
		gallery.add_to_group(layer)
		world.add_child(gallery)
		for i in 3:
			var office := OfficeAlcove.new()
			office.gallery=gallery
			office.position=Vector2(C3_X+32+i*448,low-62)
			office.memory=layer==SliceBuilder.MEMORY
			office.variant=i
			office.z_index=-5
			office.add_to_group(layer)
			world.add_child(office)
	# Where the ceiling drops into the corridor: a pillar up to the mezzanine top.
	b.pillar(C3_X, ground, low - 452.0)
	b.floor_run(x0, HATCH.x, ground)
	b.floor_run(HATCH.y, x1, ground)
	# C2: lamps dark until power; the live puddle; the 1 EH platform.
	for i in LAMPS.size():
		lamps.append(b.lamp(Vector2(LAMPS[i], ceiling + 70), SliceBuilder.PRESENT, false, 61 + i))
		b.lamp(Vector2(LAMPS[i], ceiling + 70), SliceBuilder.MEMORY, true)
	_collect_lights.call_deferred(strip)
	puddle = ShockPuddle.new()
	puddle.position = Vector2(PUDDLE.x, ground)
	puddle.width = PUDDLE.y - PUDDLE.x
	puddle.powered = false
	world.add_child(puddle)
	puddle.setup(world)
	# The electrified service seam is now a crack rather than a water decal.
	# A damaged wall box feeds a cable that visibly ends in the live water.
	b.piece("prop_junction_broken_a.png", Vector2(PUDDLE.x - 12, ground - 120), "bl", SliceBuilder.PRESENT, -1)
	b.piece("prop_cables_hanging_a.png", Vector2(PUDDLE.x + 2, ground - 132), "tl", SliceBuilder.PRESENT, 0)
	b.piece("decal_hazard_floor_a.png", Vector2(PUDDLE.y, ground + 2), "bl", SliceBuilder.PRESENT, 0)
	b.block(PLATFORM, 1)
	world.add_solid(PLATFORM, 2)
	var platform := b.piece("gantry_platform_a.png", PLATFORM.position + Vector2(0, -25), "tl", SliceBuilder.MEMORY, -1) as Sprite2D
	platform.region_enabled = true
	platform.region_rect = Rect2(0, 0, PLATFORM.size.x, platform.texture.get_height())
	# The pack can follow through the service corridor. Passing it must not
	# leave the next defender inert in front of the player.
	var c2_span := Vector2(x0, x1-80)
	for i in 2:
		var at := Vector2(13060.0, ground - 40) if i == 0 else Vector2(PLATFORM.position.x - 120, ground - 40)
		hounds.append(enemy(HOUND, at, &"c2", {"dormant": true, "chase_span": c2_span}))
	gun = enemy(GUN, Vector2(PLATFORM.position.x + 160, PLATFORM.position.y - 40), &"c2", {"chase_span": c2_span})
	# C3: the low corridor, hatch H-01 with its wall lever, the Bulwark.
	hatch = HatchTrap.new()
	hatch.position = Vector2(HATCH.x, ground)
	hatch.width = HATCH.y - HATCH.x
	hatch.add_to_group(SliceBuilder.PRESENT)
	world.add_child(hatch)
	hatch.setup(world, func(piece: String) -> Sprite2D:
		var art := Sprite2D.new()
		art.texture = b.tex(piece)
		art.centered = false
		return art)
	memory_hatch=HatchTrap.new()
	memory_hatch.position=Vector2(HATCH.x,ground)
	memory_hatch.width=HATCH.y-HATCH.x
	memory_hatch.layer_id=1
	memory_hatch.add_to_group(SliceBuilder.MEMORY)
	world.add_child(memory_hatch)
	memory_hatch.setup(world,Callable())
	var hatch_lever := interactable(&"hatch_lever", Vector2(LEVER_X, ground - 70), "Open the refuse hatch", func(_s: SliceInteractable) -> void:
		(memory_hatch if world.current_layer==1 else hatch).open(), 3, 80)
	var lever_art := b.piece("prop_lever_up_a.png", Vector2(LEVER_X, ground - 30), "bc", SliceBuilder.BOTH, 0)
	hatch_lever.highlight_art.assign(lever_art.get_children())
	b.piece("prop_hazard_plate_b.png", Vector2(LEVER_X + 46, ground - 120), "c", SliceBuilder.PRESENT, 0)
	b.sign("REFUSE CHUTE  H-01\nLOAD LIMIT 400 kg", Vector2(HATCH.x + 20, ground - 150), SliceBuilder.MEMORY, 12)
	bulwark = enemy(BULWARK, Vector2(BULWARK_X, ground - 46), &"c3", {"dormant": true,"leash":0.0,"chase_span":Vector2(C3_X+20,x1-80)})
	b.piece("prop_pipe_horizontal_a.png", Vector2(x0 + 700, ground - 140), "bl", SliceBuilder.BOTH, -3)
	partition(x1, ground, low)
	sliding_door = SlidingDoor.new(self, x1, "prop_blast_door_closed_b.png", _exit_fights_cleared)
	world.checkpoint_positions[&"r6_entry"] = Vector2(x0 + 140, ground - 60)
	world.checkpoint_positions[&"r6_c3"] = Vector2(C3_X + 60, ground - 60)
	trigger(Rect2(x0 + 60, ground - 300, 60, 300), func(_t: SliceTrigger) -> void:
		world.reach_checkpoint(&"r6_entry")
		world.enter_encounter(&"c2"), 3, true)
	trigger(Rect2(C3_X, ground - 300, 60, 300), func(_t: SliceTrigger) -> void:
		_enter_c3(), 3, false)


func _collect_lights(strip: KitStrip) -> void:
	lights.assign(strip.lights)
	for lamp in lamps:
		if lamp.flicker: lights.append(lamp.flicker)
	lights.sort_custom(func(a: FlickerSprite, c: FlickerSprite) -> bool: return a.global_position.x < c.global_position.x)
	if not powered:
		for light in lights:
			light.set_powered(false)


## R5 restored power: the lights-on sequence begins.
func power_on() -> void:
	if powered:
		return
	powered = true
	_lights_time = 0.0
	puddle.powered = true


## R5 lost power: rewind only the C2 machinery and its wake-up sequence.
func power_off() -> void:
	powered = false
	_lights_time = -1.0
	puddle.powered = false
	for light in lights:
		light.set_powered(false)
	for hound in hounds:
		if hound.health > 0:
			hound._sleep()


func _exit_fights_cleared() -> bool:
	# Only the active encounter gets a clear flag. A player can reach C3
	# first, leaving a defeated group without a flag.
	if not world.cleared_encounters.has(&"c3") and bulwark.action_state() != &"gone":
		return false
	return world.cleared_encounters.has(&"c2") or (gun.action_state() == &"gone"
		and hounds.all(func(hound: PatrolHound) -> bool: return hound.action_state() == &"gone"))


func _physics_process(delta: float) -> void:
	if world == null:
		return
	sliding_door.check_fights()
	if world.current_room==room_id and not is_instance_valid(_hint_target):
		var in_chute := world.player.position.x>HATCH.x and world.player.position.x<HATCH.y and world.player.hurt_rect().position.y>ground+10
		world.camera.bounds=Rect2(frame_rect.position,frame_rect.size+Vector2(0,560 if in_chute else 0))
	var arrived := world.current_room == room_id and world.current_layer == 0 and world.player.position.x >= C3_X
	_c3_awake = _c3_awake or world.cleared_encounters.has(&"c2") or arrived
	bulwark.dormant = not _c3_awake
	if arrived:
		_enter_c3()
	if _lights_time < 0.0:
		return
	_lights_time += delta
	for i in lights.size():
		if not lights[i].powered and _lights_time >= LAMP_STEP * i:
			lights[i].set_powered(true)
	# Halfway along, the visors light one after the other and they rise.
	var half := lights.size() / 2
	for i in hounds.size():
		if is_instance_valid(hounds[i]) and hounds[i].state == PatrolHound.State.DORMANT and _lights_time >= LAMP_STEP * (half + i) + 0.2:
			hounds[i].wake()
	if _lights_time > LAMP_STEP * lights.size() + 1.0:
		_lights_time = -1.0


func reset_room() -> void:
	super()
	_c3_awake = false
	bulwark.dormant = true
	hatch.close()
	memory_hatch.close()
	var had_power := powered
	power_off()
	if had_power:
		power_on()


func _enter_c3() -> void:
	if not _c3_awake or world.checkpoint_id == &"r6_c3":
		return
	world.reach_checkpoint(&"r6_c3")
	world.enter_encounter(&"c3")
