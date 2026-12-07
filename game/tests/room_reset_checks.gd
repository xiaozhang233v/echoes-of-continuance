extends "res://tests/hound_interaction_checks.gd"
## Compare a death to a fresh room entry, including persistent room mechanisms.

var slice: VerticalSlice


func start_room(id: StringName) -> void:
	if is_instance_valid(world):
		world.queue_free()
		await frames(2)
	slice = load("res://slice/vertical_slice.tscn").instantiate()
	world = slice
	slice.testing = true
	root.add_child(slice)
	slice.begin_at(id)
	await frames(30)


func fingerprint(w: VerticalSlice) -> Dictionary:
	var room: SliceRoom = w.rooms[w.current_room]
	var triggers := []
	var spots := []
	var enemies := []
	var solids := []
	for zone in w.triggers:
		if room.is_ancestor_of(zone):
			triggers.append(zone.fired)
	for spot in w.interactables:
		if room.is_ancestor_of(spot):
			spots.append([spot.id, spot.enabled])
	for enemy in w.enemies:
		if enemy.home.x >= room.x0 and enemy.home.x < room.x1:
			enemies.append([enemy.visible, enemy.health, enemy.position.round()])
	# add_solid parents room geometry directly to the world.
	for body in w.find_children("*", "StaticBody2D", true, false):
		var x: float = body.global_position.x
		if body.has_meta("rect"):
			x = body.get_meta("rect").get_center().x
		if room.is_ancestor_of(body) or (x >= room.x0 and x < room.x1):
			solids.append(body.collision_layer)
	var cleared := w.cleared_encounters.keys()
	cleared.sort()
	return {"room": w.current_room, "anchor": w.anchor_acquired, "cleared": cleared,
		"triggers": triggers, "spots": spots, "enemies": enemies, "solids": solids,
		"p1": w.rooms[&"r3"].p1_done, "panel": w.rooms[&"r5"].is_powered,
		"service": w.rooms[&"r6"].powered, "backdrop_memory": w.backdrop.memory,
		"hint": w.hud.head_id()}


func entry(id: StringName) -> Vector2:
	var data := SliceLayout.room(id)
	return Vector2(data.x0 + 140, data.ground - world.player.body_size.y / 2.0)


func kill_player() -> void:
	world.player.invulnerability = 0.0
	world.player.take_damage(world.player.health)
	check(world.player.health == 0, "lethal damage starts death")


func wait_for_respawn(id: StringName) -> void:
	var phases := []
	var black_positions := []
	world.respawned.connect(func(_checkpoint: StringName) -> void:
		check(world.hud.anchor_owned == world.anchor_acquired, "%s HUD shows reset progress at black" % id)
		black_positions.append([world.hud.wipe, world.player.position]), CONNECT_ONE_SHOT)
	for tick in 240:
		await physics_frame
		var wipe := world.hud.wipe
		if wipe > 0.0:
			var phase := 1 if wipe <= 1.0 else 2
			if phases.is_empty() or phases.back() != phase:
				phases.append(phase)
		if world.player.health == world.player.MAX_HEALTH and not world.room_wipe_active:
			break
	check(phases == [1, 2], "%s death covers then reveals the room once" % id)
	check(black_positions == [[1.0, entry(id)]], "%s full black frame revives Elias at entry" % id)
	check(world.player.health == world.player.MAX_HEALTH and world.hud.health == world.player.health,
		"%s respawn refills Elias and his HUD" % id)
	check(world.current_room == id and not world.gameplay_frozen, "%s resumes gameplay" % id)


func test_death_matches_begin_at(id: StringName) -> void:
	await start_room(id)
	var baseline := fingerprint(slice)
	await start_room(id)
	var room = slice.rooms[id]
	if id == &"r3":
		for spot in world.interactables:
			if spot.id == &"anchor":
				spot.used.emit(spot)
		room._p1_complete(null)
		check(world.anchor_acquired and room.p1_done, "R3 anchor and trial completed before death")
		check(world.try_switch_layer() and slice.backdrop.memory, "R3 death starts in Memory")
	else:
		for breaker in [&"a", &"c", &"lever"]:
			room._operate(null, breaker)
		check(await until(func() -> bool: return room.is_powered, 120) >= 0
			and slice.rooms[&"r6"].powered, "R5 panel powered the service passage before death")
	kill_player()
	await wait_for_respawn(id)
	await frames(30)
	check(fingerprint(slice) == baseline, "%s death restores fresh-entry fingerprint" % id)
	check(world.hud.head_id() == (&"past" if id == &"r5" else &"") and not world.hud.is_card_open(),
		"%s clears obsolete room feedback" % id)


func test_enemy_revives_on_death() -> void:
	await start_room(&"r2")
	var scout: HoundVariant = slice.rooms[&"r2"].scout
	var full_health := scout.health
	scout.take_hit(scout.health, world.player.position)
	check(await until(func() -> bool: return scout.action_state() == &"gone", 240) >= 0,
		"R2 scout is defeated before player death")
	world.enter_encounter(scout.encounter)
	await frames(2)
	check(world.cleared_encounters.has(scout.encounter), "R2 encounter was marked cleared")
	kill_player()
	await wait_for_respawn(&"r2")
	check(scout.visible and scout.health == full_health and scout.position.distance_to(scout.home) < 4.0,
		"R2 scout revives at home")
	check(not world.cleared_encounters.has(scout.encounter), "R2 encounter can be replayed")


func fall_into_crack(direction: int) -> void:
	var room = slice.rooms[&"r4"]
	world.player.position = Vector2((room.CRACK.x + room.CRACK.y) / 2.0, room.ground + 65)
	world.player.velocity = Vector2(direction * 100, 100)
	await physics_frame


func test_pit() -> void:
	await start_room(&"r4")
	var room = slice.rooms[&"r4"]
	var marker: SliceTrigger
	for zone in world.triggers:
		if zone.get_parent() == room and zone.once:
			marker = zone
			break
	marker.fired = true
	for direction in [1, -1]:
		var health := world.player.health
		await fall_into_crack(direction)
		var safe_x: float = room.CRACK.x - 80 if direction > 0 else room.CRACK.y + 80
		check(world.player.health == health - 1 and world.hud.health == health - 1,
			"shallow fall costs one point, including the HUD")
		check(absf(world.player.position.x - safe_x) < 1.0 and marker.fired,
			"shallow fall returns to the approach bank and preserves room progress")
		for i in 20:
			check(not world.room_wipe_active and world.hud.wipe == 0.0,
				"nonlethal fall leaves the screen uncovered")
			await physics_frame
	world.player.health = 1
	await fall_into_crack(1)
	check(world.player.health == 0, "last hit point in the pit starts a death")
	await wait_for_respawn(&"r4")
	check(not marker.fired and world.anchor_acquired, "R4 resets and retains the R3 anchor")


func test_death_during_door_wipe() -> void:
	await start_room(&"r1")
	world.player.position = entry(&"r2")
	await frames(2)
	check(world.room_wipe_active, "door is already covering when lethal damage arrives")
	world.respawn_delay = 0.0
	kill_player()
	var respawns := []
	world.respawned.connect(func(id: StringName) -> void: respawns.append([id, world.hud.wipe]))
	var doors := []
	world.room_changed.connect(func(from: StringName, to: StringName) -> void:
		doors.append([from, to, world.hud.wipe, respawns.size()]))
	await frames(90)
	check(doors == [[&"r1", &"r2", 1.0, 0]] and respawns == [[&"r2_entry", 1.0]],
		"door reaches black once before the queued death reaches black in R2")
	check(world.player.health == world.player.MAX_HEALTH and not world.room_wipe_active and not world.gameplay_frozen,
		"death during a door wipe resolves once and releases gameplay")
	check(world.player.position.distance_to(entry(world.current_room)) < 2.0,
		"queued death uses the current room entry")
	await start_room(&"r1")
	kill_player()
	world.player.position = entry(&"r2")
	await wait_for_respawn(&"r1")


func test_begin_at_reveals() -> void:
	world.queue_free()
	await frames(2)
	slice = load("res://slice/vertical_slice.tscn").instantiate()
	world = slice
	root.add_child(slice)
	check(world.current_room == &"r1" and world.camera.bounds == slice.rooms[&"r1"].frame_rect
		and world.hud.wipe == 0.0, "R1 is framed before its opening is first rendered")
	await frames(3)
	check(not world.player.controls_enabled, "the ordinary R1 introduction has locked movement")
	slice.begin_at(&"r5")
	check(world.room_wipe_active and world.hud.wipe == 1.0
		and world.current_room == &"r5", "begin_at starts fully black at its requested room")
	await frames(30)
	check(world.hud.wipe == 0.0 and not world.gameplay_frozen,
		"begin_at reveals the room and resumes gameplay")
	check(world.player.controls_enabled and world.player.move_speed_scale == 1.0,
		"begin_at releases movement locks from the previous room")


func test_begin_at_rewinds_shared_progress() -> void:
	await start_room(&"r3")
	var pickup: SliceInteractable
	for spot in world.interactables:
		if spot.id == &"anchor":
			pickup = spot
	pickup.used.emit(pickup)
	slice.begin_at(&"r2")
	check(not world.anchor_acquired and pickup.enabled and slice.rooms[&"r3"].bench.visible,
		"loading before R3 puts the collected anchor back on the bench")
	slice.begin_at(&"r6")
	check(world.anchor_acquired and not pickup.enabled and slice.rooms[&"r3"].bench_empty.visible,
		"loading after R3 gives Elias the anchor and leaves the bench empty")
	slice.begin_at(&"r4")
	check(not slice.rooms[&"r5"].is_powered and not slice.rooms[&"r6"].powered,
		"loading before R5 restores the power puzzle and its downstream supply")


func run() -> void:
	await test_death_matches_begin_at(&"r3")
	await test_death_matches_begin_at(&"r5")
	await test_enemy_revives_on_death()
	await test_pit()
	await test_death_during_door_wipe()
	await test_begin_at_reveals()
	await test_begin_at_rewinds_shared_progress()
	await test_room_mechanisms()
	await test_room_hazards_clear()
	world.queue_free()
	await process_frame
	print("ROOM RESET CHECKS ", "PASSED" if failures.is_empty() else "FAILED",
		" (", checks, "), failures=", failures.size())
	quit(0 if failures.is_empty() else 1)


func test_room_mechanisms() -> void:
	await start_room(&"r1")
	var ward = slice.rooms[&"r1"]
	ward._read_label(null)
	world.respawn()
	check(not ward.label_read and ward.intro_done and ward.pod_open.visible,
		"R1 restores the label and respects skip-intro on reset")

	slice.begin_at(&"r2")
	var corridor = slice.rooms[&"r2"]
	var initial_count := world.enemies.size()
	corridor._spring(null)
	world.respawn()
	check(not corridor.sprung and corridor.vent_intact.visible and not corridor.vent_burst.visible
		and corridor.hound == null and world.enemies.size() == initial_count,
		"R2 rewinds the vent ambush to the intact vent")
	corridor._spring(null)
	check(corridor.sprung and is_instance_valid(corridor.hound) and world.enemies.size() == initial_count + 1,
		"R2 can spring the vent again with exactly one ambusher")

	slice.begin_at(&"r6")
	var service = slice.rooms[&"r6"]
	service.hatch.open()
	service.memory_hatch.open()
	world.respawn()
	check(not service.hatch.is_open and not service.memory_hatch.is_open
		and service.hatch.lid.collision_layer == 1 and service.memory_hatch.lid.collision_layer == 2,
		"R6 resets both hatches and their collision")
	check(slice.rooms[&"r5"].is_powered and service.powered and service.puddle.powered,
		"R6 retains the power supplied by R5")

	slice.begin_at(&"r7")
	var hydraulics = slice.rooms[&"r7"]
	hydraulics._operate(null, &"power")
	hydraulics._operate(null, &"distributor")
	await until(func() -> bool: return is_equal_approx(hydraulics.bridge.position.y, hydraulics.F2), 180)
	hydraulics._operate(null, &"pin")
	hydraulics._operate(null, &"distributor")
	check(hydraulics.gate_supplied(), "R7 Present circuit and deck solved before reset")
	world.respawn()
	check(not hydraulics.power_on and not hydraulics.latched and not hydraulics.to_bridge
		and hydraulics.bridge.position.y == hydraulics.F1 and hydraulics.gate.position == hydraulics.GATE.position
		and hydraulics.memory_bridge.position == Vector2(hydraulics.BRIDGE.x, hydraulics.F1)
		and hydraulics.memory_gate.position == hydraulics.GATE.position,
		"R7 resets Present controls and restores the lowered bridge and closed gate in both layers")

	slice.begin_at(&"r8")
	var overlook = slice.rooms[&"r8"]
	overlook._on_step({"type": &"footstep"})
	overlook._end(null)
	check(overlook.ended and overlook._prints.get_child_count() > 0, "R8 has footprints and an active ending")
	world.respawn()
	await frames(2)
	check(not overlook.ended and not world.hud.ending and overlook._prints.get_child_count() == 0
		and world.player.controls_enabled, "R8 clears footprints and ending and restores control")


func test_room_hazards_clear() -> void:
	await start_room(&"r6")
	var at := entry(&"r6") + Vector2(300, -60)
	var next_room_smoke := world.add_smoke(entry(&"r7"), 50, 4)
	var hazards: Array[Node] = [
		world.add_smoke(at, 50, 4), world.add_arc_field(at, 50, 4, 1, 1.0, 0)]
	for shot in [HoundVariant.Slug.new(), HoundVariant.Canister.new(), PulseBolt.new()]:
		if shot is HoundVariant.Slug or shot is HoundVariant.Canister:
			var shell := shot is HoundVariant.Slug
			var actor: HoundVariant = slice.rooms[&"r6"].gun if shell else slice.rooms[&"r2"].scout
			shot.art = actor.manifest.raw.projectiles["shell" if shell else "canister"]
			shot.base_dir = actor.manifest.base_path
		shot.world = world
		shot.position = at
		world.add_child(shot)
		hazards.append(shot)
	world.respawn()
	check(hazards.all(func(node): return node.is_queued_for_deletion()),
		"R6 reset removes smoke, arc fields, shells, canisters and pulse bolts")
	check(not next_room_smoke.is_queued_for_deletion(), "R6 reset preserves R7 hazards")
	var hound: PatrolHound = slice.rooms[&"r6"].hounds[0]
	hound.wake()
	hound.holding_slot = world.claim_melee_slot(hound)
	hound._start_tell(world.player)
	slice.rooms[&"r5"].reset_room()
	check(hound.action_state() == &"dormant" and not hound.holding_slot and world.melee_slot == null,
		"R5 power loss returns C2 to dormancy and releases the active attack slot")
