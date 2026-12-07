class_name LightShaft
extends Node2D
## Cold overcast daylight falling through an upper breach, the Present's main
## light (kit readme): the kit's stepped additive shaft art with its top edge
## at the opening, a light that brightens what it crosses, and dust motes
## drifting inside it. Present only (Memory has no shafts and no dust).

@export var width := 150.0
@export var length := 440.0
@export var direction := Vector2(0.62, 1.0)
@export var color := Color("9aa3a6")
@export var light_energy := 0.9
## Used only when the kit shaft art is missing (procedural beam).
@export var beam_alpha := 0.2
@export var dust := true
@export var dust_amount := 60
@export var kit_piece := "light_shaft_a.png"

var light: PointLight2D
var motes: CPUParticles2D
var art: Sprite2D


func _ready() -> void:
	var dir := direction.normalized()
	var centre := dir * length * 0.5
	var texture := KitCatalog.texture(KitCatalog.file(kit_piece, &"present"))
	var additive := CanvasItemMaterial.new()
	additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	additive.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	if texture:
		# The kit art is already the slanted, stepped beam: top edge at the opening.
		art = Sprite2D.new()
		art.texture = texture
		art.centered = false
		art.position = Vector2(-texture.get_width() * 0.25, 0).round()
		art.material = additive
		# The beam reads as light on the wall, not a fog over it.
		art.modulate.a = 0.75
		add_child(art)
		length = texture.get_height()
		centre = Vector2(texture.get_width() * 0.25, length * 0.5)
		dir = centre.normalized()
	else:
		var beam := Polygon2D.new()
		var side := Vector2(-dir.y, dir.x)
		var lit := Color(color.lightened(0.3), beam_alpha)
		beam.polygon = PackedVector2Array([side * width * 0.42, -side * width * 0.42, dir * length - side * width * 0.6, dir * length + side * width * 0.6])
		beam.vertex_colors = PackedColorArray([lit, lit, Color(color, 0.0), Color(color, 0.0)])
		beam.material = additive
		add_child(beam)
	light = PointLight2D.new()
	light.texture = preload("res://core/feel/light_radial.tres")
	light.color = color
	light.energy = light_energy
	light.position = centre
	light.rotation = dir.angle() - PI / 2.0
	light.scale = Vector2(width * 1.4 / 256.0, length * 1.25 / 256.0)
	light.blend_mode = Light2D.BLEND_MODE_ADD
	add_child(light)
	if dust:
		motes = CPUParticles2D.new()
		motes.amount = dust_amount
		motes.lifetime = 7.0
		motes.preprocess = 7.0
		motes.position = centre
		motes.rotation = dir.angle() - PI / 2.0
		motes.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		motes.emission_rect_extents = Vector2(width * 0.42, length * 0.45)
		motes.direction = Vector2(1, 0)
		motes.spread = 180.0
		motes.initial_velocity_min = 2.0
		motes.initial_velocity_max = 7.0
		motes.gravity = Vector2(0, 2.5)
		var ramp := Gradient.new()
		ramp.offsets = PackedFloat32Array([0.0, 0.25, 0.75, 1.0])
		ramp.colors = PackedColorArray([Color(1, 1, 1, 0), Color(0.86, 0.88, 0.9, 0.55), Color(0.86, 0.88, 0.9, 0.45), Color(1, 1, 1, 0)])
		motes.color_ramp = ramp
		motes.material = additive
		add_child(motes)
