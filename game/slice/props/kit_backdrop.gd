class_name KitBackdrop
extends CanvasLayer
## Detailed city panoramas and a transparent near-city plane, registered to
## the same camera coordinates in both worlds. Windows sample these planes
## directly when stacked-room backing panels would hide the normal canvas.
## The own canvas layer keeps exterior light independent of room ambient.
const PANORAMA := preload("res://core/shaders/city_panorama.gdshader")

var memory := false:
	set(value):
		memory = value
		_refresh()
var _sets: Dictionary = {&"present": [], &"memory": []}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = -10
	for kit_layer: StringName in _sets:
		# Full-height panorama, shared world coordinates across every opening.
		var city := Sprite2D.new()
		city.name = "CityPanorama"
		city.texture = load("res://assets/environment/visual_v2/city_%s.png" % kit_layer)
		city.centered = false
		city.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		city.region_enabled = true
		city.region_rect = Rect2(0, 128, 1280 + 3884, 1600)
		var surface := ShaderMaterial.new()
		surface.shader = PANORAMA
		surface.set_shader_parameter("memory", kit_layer == &"memory")
		city.material = surface
		add_child(city)
		_sets[kit_layer].append({"sprite": city, "factor": 0.12, "top": -80.0, "width": 3884.0, "vertical": 0.05})
		# A transparent connected near-city plane extends beneath the window,
		# rather than placing small free-floating tower stamps over the skyline.
		var near_city := Sprite2D.new()
		near_city.name = "NearCityPlane"
		near_city.texture = load("res://assets/environment/visual_v2/city_near.png")
		near_city.centered = false
		near_city.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		near_city.region_enabled = true
		near_city.region_rect = Rect2(0, 0, 1280 + 3884, 1600)
		var near_surface := ShaderMaterial.new()
		near_surface.shader = PANORAMA
		near_surface.set_shader_parameter("memory", kit_layer == &"memory")
		near_city.material = near_surface
		near_city.modulate = Color(0.72, 0.77, 0.81) if kit_layer == &"present" else Color(0.88, 0.92, 0.95)
		add_child(near_city)
		_sets[kit_layer].append({"sprite": near_city, "factor": 0.28, "top": 220.0, "width": 3884.0, "vertical": 0.12})
	_refresh()


func _refresh() -> void:
	for kit_layer: StringName in _sets:
		for entry: Dictionary in _sets[kit_layer]:
			entry.sprite.visible = (kit_layer == &"memory") == memory


func _process(_delta: float) -> void:
	var centre := Vector2(640, 360)
	var camera := get_viewport().get_camera_2d()
	if camera:
		centre = camera.get_screen_center_position()
	EnvironmentSurface.update_camera(centre)
	for entry: Dictionary in _sets[&"memory" if memory else &"present"]:
		var sprite: Sprite2D = entry.sprite
		var factor: float = entry.factor
		var shift := fposmod(centre.x * factor, entry.width)
		# Vertical drift is a fraction of the horizontal factor: planes far off.
		var drift := (centre.y - 360.0) * float(entry.get("vertical", factor * 0.4))
		sprite.position = Vector2(-roundf(shift), roundf(entry.top - drift))
