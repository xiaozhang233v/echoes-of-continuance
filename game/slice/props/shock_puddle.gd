class_name ShockPuddle
extends Node2D
## Electrified water (level doc C2). A hound pushed or knocked into it is
## shocked: a 1.5 s stun with its weak point open (the push's reward).
## Elias standing in it is shocked too, for low damage. Present only; the
## Memory floor here is dry. Live only while [member powered].

@export var width := 220.0
@export var damage := 1
@export var powered := true
## Seconds between arcs drawn across the water.
@export var arc_interval := 0.35

var world: Node
var _arc_time := 0.0
var _rng := RandomNumberGenerator.new()
var _light: PointLight2D
var _arcs: Array[PackedVector2Array] = []
var _arc_life := 0.0


func _ready() -> void:
	_rng.seed = 41
	add_to_group(&"present_only")
	_light = PointLight2D.new()
	_light.texture = preload("res://core/feel/light_radial.tres")
	_light.texture_scale = width / 220.0
	_light.color = Color("ffe2a8")
	_light.energy = 0.0
	_light.position = Vector2(width / 2.0, -10)
	add_child(_light)
	var unshaded := CanvasItemMaterial.new()
	unshaded.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = unshaded


func setup(owner_world: Node) -> void:
	world = owner_world


## World-space rectangle of the water surface (a thin band on the floor).
func water_rect() -> Rect2:
	return Rect2(global_position + Vector2(0, -6), Vector2(width, 10))


func _physics_process(delta: float) -> void:
	if world == null or not powered or world.current_layer != 0:
		_light.energy = 0.0
		return
	var water := water_rect()
	for hound in world.hounds:
		if not is_instance_valid(hound) or not hound.is_hittable():
			continue
		var feet: Rect2 = hound.hurtbox()
		feet = Rect2(feet.position.x, feet.end.y - 4, feet.size.x, 8)
		if feet.intersects(water) and hound.action_state() in [&"stagger", &"hurt"] and hound.is_on_floor():
			hound.shock()
			world.fx.sparks(Vector2(hound.global_position.x, water.position.y), Vector2.UP, 1.2)
	var player: EchoPlayer = world.player
	var elias_feet := player.hurt_rect()
	elias_feet = Rect2(elias_feet.position.x, elias_feet.end.y - 4, elias_feet.size.x, 8)
	if elias_feet.intersects(water) and player.is_on_floor() and player.invulnerability <= 0.0 and player.health > 0:
		player.take_damage(damage, Vector2(player.global_position.x - player.facing, player.global_position.y))
		world.fx.sparks(Vector2(player.global_position.x, water.position.y), Vector2.UP, 0.8)
	_arc_time -= delta
	_arc_life = maxf(0.0, _arc_life - delta)
	if _arc_time <= 0.0:
		_arc_time = arc_interval * _rng.randf_range(0.5, 1.5)
		_arc_life = 0.08
		_arcs.clear()
		for i in 2:
			var arc := PackedVector2Array()
			var x := _rng.randf_range(0, width * 0.6)
			var length := _rng.randf_range(24, width * 0.4)
			for step in 6:
				arc.append(Vector2(x + length * step / 5.0, -2 - _rng.randf_range(0, 7)).round())
			_arcs.append(arc)
	_light.energy = 0.9 if _arc_life > 0.0 else 0.15
	queue_redraw()


func _draw() -> void:
	# Graybox water: a dark band with a cold sheen; arcs are white-hot/amber.
	draw_rect(Rect2(0, -3, width, 5), Color(0.08, 0.09, 0.1, 0.9))
	draw_rect(Rect2(4, -3, width - 8, 1), Color(0.55, 0.58, 0.6, 0.6))
	if powered and _arc_life > 0.0:
		for arc in _arcs:
			draw_polyline(arc, Color("fff3d0"), 1.0)
			draw_polyline(arc, Color(0.91, 0.64, 0.23, 0.5), 2.0)
	if powered:
		for x in range(0, int(width), 24):
			draw_rect(Rect2(x, 3, 12, 2), Color("e8a23a"))
