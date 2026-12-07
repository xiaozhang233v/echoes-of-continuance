class_name VerticalSlice
extends SliceWorld
## The vertical slice, graybox (design/levels/vertical-slice-outer-core.md):
## eight rooms laid out at 1 EH = 120 px from slice_layout.gd, Present dressed
## with environment kit v1, Memory with clean placeholder panels until the
## Memory kit is approved. Launch: res://slice/vertical_slice.tscn
## User args (after "--"): --start=<room id> to begin at a room's entry
## (r1..r8, with the Anchor from r3 on), --skip-intro.

const ROOM_SCRIPTS := {
	&"r1": preload("res://slice/rooms/r1_ward.gd"),
	&"r2": preload("res://slice/rooms/r2_corridor.gd"),
	&"r3": preload("res://slice/rooms/r3_lab.gd"),
	&"r4": preload("res://slice/rooms/r4_transfer.gd"),
	&"r5": preload("res://slice/rooms/r5_staff.gd"),
	&"r6": preload("res://slice/rooms/r6_service.gd"),
	&"r7": preload("res://slice/rooms/r7_hydraulics.gd"),
	&"r8": preload("res://slice/rooms/r8_overlook.gd"),
}

var builder: SliceBuilder
var rooms: Dictionary = {}
var backdrop: KitBackdrop
var start_room: StringName = &"r1"
var skip_intro := false


func _init() -> void:
	bounds = Rect2(-400, -1200, 20200, 2600)
	kill_y = SliceLayout.KILL_Y
	anchor_acquired = false
	switch_step_up = SliceLayout.SWITCH_STEP_UP
	# Lead 2026-10-27: the Present is cold (variant B, overrides the art
	# bible's warm Present); Memory is an even steel-blue top light.
	present_ambient = Color(0.50, 0.55, 0.61)
	# Neutral: the Memory art shows as drawn, not washed by a tint.
	memory_ambient = Color(1, 1, 1)


func build_room() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--start="):
			start_room = StringName(arg.trim_prefix("--start="))
		elif arg == "--skip-intro":
			skip_intro = true
	builder = SliceBuilder.new(self)
	backdrop = KitBackdrop.new()
	add_child(backdrop)
	layer_changed.connect(func(layer: int) -> void: backdrop.memory = layer == 1)
	for id: StringName in ROOM_SCRIPTS:
		var room: SliceRoom = ROOM_SCRIPTS[id].new()
		room.name = str(id).to_upper()
		add_child(room)
		room.setup(self, builder, id)
		rooms[id] = room
	layer_changed.connect(func(_layer: int) -> void:
		if rooms.has(current_room):
			rooms[current_room].update_past_hint())
	rooms[&"r5"].powered.connect(rooms[&"r6"].power_on)
	rooms[&"r5"].unpowered.connect(rooms[&"r6"].power_off)
	# Below every floor: dark earth and shafts, never the sky backdrop.
	for id: StringName in SliceLayout.ROOMS:
		var data := SliceLayout.room(id)
		# From the floor line down: the slabs draw over it, and pits show no sky band.
		var under := Rect2(data.x0 - 40, data.ground, data.x1 - data.x0 + 80, 2000)
		builder.dark_fill(under, SliceBuilder.PRESENT, -11)
		builder.dark_fill(under, SliceBuilder.MEMORY, -11)


func _ready() -> void:
	super._ready()
	EnvironmentSurface.dress_solids(self)
	apply_layer()
	if skip_intro or testing:
		rooms[&"r1"].skip_intro()
	if start_room != &"r1" or OS.get_cmdline_user_args().has("--start=r1"):
		begin_at(start_room)
	else:
		rooms[&"r1"].enter_at_spawn()


## The SliceLayout room around [param at]: enemies hunt only there.
func chase_span(at: Vector2) -> Vector2:
	for id: StringName in SliceLayout.ROOMS:
		var data := SliceLayout.room(id)
		if at.x >= data.x0 and at.x < data.x1:
			return Vector2(data.x0, data.x1)
	return super.chase_span(at)


## Puts Elias at a room's entry with the progress the rooms before it imply.
func begin_at(id: StringName) -> void:
	var order: Array = ROOM_SCRIPTS.keys()
	var index := order.find(id)
	if index < 0:
		return
	if room_wipe_active:
		return
	if rooms.has(current_room):
		rooms[current_room]._restore_hint_camera()
	if id != &"r1" and not rooms[&"r1"].intro_done:
		rooms[&"r1"].skip_intro()
	current_room = id
	# These two rooms grant progress used elsewhere. A load earlier in the
	# route must leave their pickups and mechanisms playable again.
	if index < order.find(&"r3"):
		rooms[&"r3"].reset_room()
	elif index > order.find(&"r3"):
		rooms[&"r3"].set_anchor_owned(true)
		rooms[&"r3"].p1_done = true
	if index < order.find(&"r5"):
		rooms[&"r5"].reset_room()
	elif index > order.find(&"r5") and not rooms[&"r5"].is_powered:
		rooms[&"r5"]._power_on()
	respawn()
	# Mark the entry now, so an explicit start never triggers a second door wipe.
	rooms[id].enter_at_spawn()
	if not testing:
		play_room_wipe(func() -> void: pass, false)


func room_entry(id: StringName) -> Vector2:
	var data := SliceLayout.room(id)
	return Vector2(data.x0 + 140, data.ground - player.body_size.y / 2.0)


func respawn() -> void:
	if rooms.has(current_room):
		var room: SliceRoom = rooms[current_room]
		hud.close_card()
		hud.ending = false
		hud.fade = 0.0
		player.controls_enabled = true
		player.move_speed_scale = 1.0
		room.reset_room()
		checkpoint_position = room_entry(current_room)
		set_checkpoint(StringName(str(current_room) + "_entry"), checkpoint_position)
		camera.bounds = room.frame_rect
	super.respawn()
	if rooms.has(current_room):
		rooms[current_room].update_past_hint()
	camera.reset_physics_interpolation()
	camera.force_update_scroll()
