class_name ArcField
extends Node2D
## What an Arc hound leaves where it dies (GDD C2): a 5 s field of arcs that
## hurts and paralyses Elias (his post-hit invulnerability still applies) and
## hurts other enemies, at most once per [member enemy_interval].

var world: Node
var radius := 110.0
var seconds := 5.0
var damage := 1
var paralyse := 0.6
var layer_id := 0
var enemy_interval := 0.8
## Hit-stop and shake when it paralyses Elias: lighter than the discharge
## itself (quick spec hound-interaction-pass-2026-10-28 G1).
var hit_stop_ticks := 3
var trauma := 0.2
var age := 0.0
var _enemy_cooldown: Dictionary = {}
var _rng := RandomNumberGenerator.new()
var _light: PointLight2D
var _arcs: Array[PackedVector2Array] = []
var _embers: PackedVector2Array = []
var _ember_alpha: PackedFloat32Array = []


func _ready() -> void:
	z_index = 6
	_rng.seed = int(absf(global_position.x)) + 7
	var unshaded := CanvasItemMaterial.new()
	unshaded.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = unshaded
	_light = PointLight2D.new()
	_light.texture = preload("res://core/feel/light_radial.tres")
	_light.color = Color("ffe2a8")
	_light.texture_scale = radius / 180.0
	add_child(_light)
	# Scorched, still-glowing spots where the hound's coil burst on the floor.
	for i in 14:
		_embers.append(Vector2(roundf(_rng.randf_range(-radius, radius)), 0))
		_ember_alpha.append(0.0)


func _physics_process(delta: float) -> void:
	age += delta
	if age >= seconds:
		queue_free()
		return
	var active: bool = world.current_layer == layer_id
	visible = active
	if not active:
		return
	var zone := Rect2(global_position - Vector2(radius, 40), Vector2(radius * 2.0, 50))
	var player: EchoPlayer = world.player
	if player.health > 0 and zone.intersects(player.hurt_rect()) and player.invulnerability <= 0.0 and not player.dodge_guarded():
		if player.paralyse(damage, global_position, paralyse):
			world.fx.hit_stop(hit_stop_ticks)
			world.shake(trauma)
			world.fx.crackle(player, player.body_size, player.paralysis_left(paralyse))
	for enemy in world.enemies:
		if not is_instance_valid(enemy) or not enemy.is_hittable() or not zone.intersects(enemy.hurtbox()):
			continue
		var id: int = enemy.get_instance_id()
		if _enemy_cooldown.get(id, 0.0) <= age:
			_enemy_cooldown[id] = age + enemy_interval
			enemy.take_hit(damage, global_position)
	# Arcs crawl between floor points in irregular bursts, not every frame.
	if Engine.get_physics_frames() % 3 == 0:
		_arcs.clear()
		for i in _rng.randi_range(0, 3):
			var x := _rng.randf_range(-radius, radius * 0.7)
			_arcs.append(ArcBolt.crawl(x, x + _rng.randf_range(18.0, 64.0), 0.0, _rng.randf_range(3.0, 16.0), _rng))
		for i in _ember_alpha.size():
			_ember_alpha[i] = _rng.randf_range(0.15, 0.7)
	_light.energy = _rng.randf_range(0.3, 0.9) * clampf(seconds - age, 0.0, 1.0)
	queue_redraw()


func _draw() -> void:
	var fade := clampf(seconds - age, 0.0, 1.0)
	for i in _embers.size():
		draw_rect(Rect2(_embers[i] + Vector2(0, -1), Vector2(2, 1)), Color(ArcBolt.GLOW, _ember_alpha[i] * fade))
	ArcBolt.draw(self, _arcs, fade)
