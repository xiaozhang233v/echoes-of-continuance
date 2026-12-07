extends SliceRoom
## R2 Research corridor: C1 vent ambush (level doc C1). Mid-corridor the
## wall vent bursts, a Patrol Hound drops in with sparks and the camera
## shakes while Elias briefly cannot move. First tell: dodge back or jump clear.
## A pin shows "K"; the first kill warns to back off from the overload.
## Flat floor, 4 EH clear on each side, no fall risk. Present only.

const HOUND := preload("res://enemies/hound/hound.tscn")
const SCOUT := preload("res://enemies/variants/scout.tscn")
## A Scout waits at the far end: fragile, quick, throws smoke (lead
## 2026-10-27: variants into the slice; placement proposed, not in the doc).
const SCOUT_X := 3720.0
const VENT_X := 2900.0
const AMBUSH_X := 2560.0
const LOCK_SECONDS := 0.8
const BREACH_X := 2200.0

var hound: PatrolHound
var scout: HoundVariant
var vent_intact: Node2D
var vent_burst: Node2D
var vent_cover: Node2D
var sprung := false
var _lock := 0.0
var _hinted_tell := false
var _hinted_pin := false
var _hinted_blast := false


func build() -> void:
	var ceiling := ground - SliceLayout.ROOM_HEIGHT
	b.wall(x0, x1, ground, ["wall_bay_plain_b.png", "wall_bay_window_a.png", "wall_bay_plain_a.png", "wall_bay_breach_a.png", "wall_bay_window_b.png", "wall_bay_plain_b.png", "wall_bay_plain_a.png", "wall_bay_window_a.png"], ceiling, true, true, [BREACH_X])
	b.shaft(BREACH_X + 80, ground - 380, 440)
	b.floor_run(x0, x1, ground)
	vent_intact = b.state_piece("prop_vent_a.png", Vector2(VENT_X, ground - 236), "bc", SliceBuilder.PRESENT, 0)
	# Keep the very same fixed frame; the old burst bitmap also contained a
	# hanging lid, duplicating the loose grille spawned during the ambush.
	vent_burst = b.state_piece("prop_vent_a.png", Vector2(VENT_X, ground - 236), "bc", SliceBuilder.PRESENT, 0)
	var opening := ShaderMaterial.new()
	opening.shader = preload("res://core/shaders/open_vent.gdshader")
	vent_burst.material = opening
	vent_burst.set_meta("open_vent_frame",true)
	vent_burst.visible = false
	var memory_vent := b.piece("prop_vent_a.png", Vector2(VENT_X, ground - 236), "bc", SliceBuilder.MEMORY, 0)
	memory_vent.modulate=Color(0.82,0.84,0.80)
	for x in [x0 + 300, x1 - 500]:
		b.lamp(Vector2(x, ceiling + 70), SliceBuilder.PRESENT, true)
		b.lamp(Vector2(x, ceiling + 70), SliceBuilder.MEMORY, true)
	b.piece("prop_lockers_a.png", Vector2(x0 + 260, ground), "bl", SliceBuilder.BOTH, -2)
	b.piece("prop_crate_a.png", Vector2(x0 + 1200, ground), "bl", SliceBuilder.PRESENT, -2)
	b.piece("prop_moss_mound_a.png", Vector2(x1 - 520, ground), "bl", SliceBuilder.PRESENT, -2)
	b.piece("prop_vines_a.png", Vector2(x0 + 1700, ceiling + 10), "tl", SliceBuilder.PRESENT, -1)
	# Keep the breach jamb visible; the solid-black foreground cable stamp obscured it.
	partition(x1, ground, ceiling)
	b.piece("prop_blast_door_open_b.png", Vector2(x1, ground), "bc", SliceBuilder.BOTH, 3)
	trigger(Rect2(AMBUSH_X, ground - 300, 40, 300), _spring, 1, true)
	scout = enemy(SCOUT, Vector2(SCOUT_X, ground - 40), &"c1")
	trigger(Rect2(x0 + 60, ground - 300, 60, 300), func(_t: SliceTrigger) -> void: world.set_checkpoint(&"r2_entry", Vector2(x0 + 140, ground - 60)), 3, true)


func entered() -> void:
	if sprung: world.enter_encounter(&"c1")
	world.hud.hint = ""


func _spring(_zone: SliceTrigger) -> void:
	if sprung:
		return
	sprung = true
	world.enter_encounter(&"c1")
	vent_intact.visible = false
	vent_burst.visible = true
	hound = enemy(HOUND, Vector2(VENT_X, ground - 230), &"c1")
	hound.home = Vector2(VENT_X, ground - 40)
	hound.velocity = Vector2(-120, -120)
	world.fx.sparks(Vector2(VENT_X, ground - 210), Vector2(-1, 0.4), 1.4)
	world.fx.debris(Vector2(VENT_X, ground - 210), Vector2(-1, 0.2), 1.0)
	vent_cover = b.piece("prop_grille_a.png", Vector2(VENT_X - 30, ground - 190), "bl", SliceBuilder.PRESENT, -1)
	vent_cover.set_meta("detached_vent_cover",true)
	var fall := vent_cover.create_tween().set_parallel(true)
	fall.tween_property(vent_cover,"position:y",vent_cover.position.y+190,0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fall.tween_property(vent_cover,"position:x",vent_cover.position.x-90,0.6)
	world.shake(0.35)
	world.player.controls_enabled = false
	_lock = LOCK_SECONDS


func _physics_process(delta: float) -> void:
	if world == null or not sprung:
		return
	if _lock > 0.0:
		_lock -= delta
		if _lock <= 0.0:
			world.player.controls_enabled = true
	if not is_instance_valid(hound):
		return
	var state := hound.action_state()
	if state == &"tell" and not _hinted_tell:
		_hinted_tell = true
		world.hud.show_message(tr("R2_POUNCE_HINT"), 1.6)
	elif state == &"pin" and not _hinted_pin:
		_hinted_pin = true
		world.hud.show_message(tr("R2_PIN_HINT"), 2.0)
	elif state == &"dead" and not _hinted_blast:
		_hinted_blast = true
		world.hud.show_message(tr("R2_OVERLOAD_HINT"), 2.4)


func reset_room() -> void:
	super()
	sprung = false
	_lock = 0.0
	_hinted_tell = false
	_hinted_pin = false
	_hinted_blast = false
	vent_intact.show()
	vent_burst.hide()
	if is_instance_valid(vent_cover):
		vent_cover.queue_free()
		vent_cover = null
	# This hound only exists after the vent opens. The next ambush spawns it again.
	if is_instance_valid(hound):
		world.enemies.erase(hound)
		world.hounds.erase(hound)
		hound.queue_free()
		hound = null
	world.player.controls_enabled = true
