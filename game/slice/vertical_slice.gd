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
const SliceSave := preload("res://slice/slice_save.gd")

var builder: SliceBuilder
var rooms: Dictionary = {}
var backdrop: KitBackdrop
var start_room: StringName = &"r1"
var skip_intro := false
var save_enabled := false
var save_path := SliceSave.PATH
var resume_data: Dictionary
var _last_saved: Dictionary
var _save_error := OK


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
			save_enabled = false
		elif arg == "--skip-intro":
			skip_intro = true
	builder = SliceBuilder.new(self)
	backdrop = KitBackdrop.new()
	add_child(backdrop)
	layer_changed.connect(func(layer: int) -> void: backdrop.memory = layer == 1)
	for id: StringName in ROOM_SCRIPTS:
		var room: SliceRoom = ROOM_SCRIPTS[id].new()
		room.name = str(id).to_upper()
		if id == &"r7" and save_enabled and not testing and not resume_data.is_empty():
			room.restore_checkpoint_state(resume_data.r7)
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
	if save_enabled and not testing:
		_start_checkpoint_session()


func _start_checkpoint_session() -> void:
	if not resume_data.is_empty():
		_restore_checkpoint(resume_data)
		_last_saved = _checkpoint_data()
		resume_data = {}
	checkpoint_reached.connect(func(_id: StringName) -> void: _autosave())
	progress_changed.connect(_autosave)
	hud.replay_action = _replay_saved_session
	hud.enable_return_to_title(_return_to_title)
	_autosave()


func _checkpoint_data() -> Dictionary:
	var cleared: Array[String] = []
	for id: StringName in SliceSave.ENCOUNTERS:
		if cleared_encounters.has(id) or _saved_fight_cleared(id):
			cleared.append(str(id))
	return {
		"version": SliceSave.VERSION,
		"checkpoint": str(checkpoint_id),
		"label_read": rooms[&"r1"].label_read,
		"anchor_acquired": anchor_acquired,
		"r5_step": rooms[&"r5"].checkpoint_step(),
		"r7": rooms[&"r7"].checkpoint_state(),
		"cleared": cleared,
		"finished": rooms[&"r8"].ended,
	}


func _saved_fight_cleared(id: StringName) -> bool:
	var service = rooms[&"r6"]
	match id:
		&"c1":
			return rooms[&"r2"].sliding_door.unlocked
		&"c2":
			return service.sliding_door.unlocked or (service.gun.action_state() == &"gone"
				and service.hounds.all(func(hound: PatrolHound) -> bool: return hound.action_state() == &"gone"))
		&"c3":
			return service.sliding_door.unlocked or service.bulwark.action_state() == &"gone"
	return false


func _autosave() -> void:
	var stage := SliceSave.CHECKPOINTS.find(str(checkpoint_id))
	if stage < 0 or stage < SliceSave.CHECKPOINTS.find(_last_saved.get("checkpoint", "")):
		return
	var data := _checkpoint_data()
	if data == _last_saved:
		return
	_save_error = SliceSave.write(data, save_path)
	if _save_error == OK:
		_last_saved = data
		hud.show_save_notice(tr("Checkpoint saved"))
	else:
		hud.show_save_notice(tr("Could not save progress"), true)


func _restore_checkpoint(data: Dictionary) -> void:
	checkpoint_id = StringName(data.checkpoint)
	checkpoint_position = checkpoint_positions[checkpoint_id]
	current_room = StringName(str(checkpoint_id).get_slice("_", 0))
	if checkpoint_id != &"r1_start":
		rooms[&"r1"].skip_intro()
	_place_player(checkpoint_position)
	camera.bounds = rooms[current_room].frame_rect
	camera.snap_to_target()
	camera.reset_physics_interpolation()
	camera.force_update_scroll()
	rooms[&"r1"].label_read = data.label_read
	rooms[&"r3"].set_anchor_owned(data.anchor_acquired)
	rooms[&"r3"].p1_done = SliceSave.CHECKPOINTS.find(data.checkpoint) >= SliceSave.CHECKPOINTS.find("r3_exit")
	rooms[&"r5"].restore_checkpoint_step(data.r5_step)
	for id: String in data.cleared:
		cleared_encounters[StringName(id)] = true
	if cleared_encounters.has(&"c1"):
		rooms[&"r2"].restore_sprung_vent()
	for enemy in enemies:
		if cleared_encounters.has(enemy.get("encounter")):
			enemy.mark_cleared()
	rooms[&"r6"].sliding_door.check_fights(false)
	rooms[current_room].enter_at_spawn()
	if checkpoint_id == &"r3_anchor":
		hud.show_head(&"switch", "Q  switch layer")
	if checkpoint_id == &"r6_entry":
		enter_encounter(&"c2")
	elif checkpoint_id == &"r6_c3":
		enter_encounter(&"c3")
	if data.finished:
		rooms[&"r8"].ended = true
		player.controls_enabled = false
		hud.ending = true
		hud.fade_target = 1.0
		hud.fade = 1.0
	apply_layer()
	_update_hud()


func _replay_saved_session() -> void:
	var replacement := (load(scene_file_path) as PackedScene).instantiate() as VerticalSlice
	replacement.save_enabled = true
	replacement.save_path = save_path
	var error: Error = get_node("/root/PixelDisplay").change_scene_to_node_from(self, replacement)
	if error != OK:
		replacement.free()


func checkpoint_status() -> String:
	if _save_error != OK:
		return tr("Autosave failed. An older checkpoint may be available.")
	if not _last_saved.is_empty():
		return tr("Saved at the last checkpoint.")
	return ""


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
