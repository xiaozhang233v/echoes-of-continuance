class_name KitBackdrop
extends CanvasLayer
## Sky, far city and mid ruins from the environment kit, seen through
## breaches and windows. Own canvas layer, so the room's CanvasModulate does
## not darken it. Each layer has its own set: the Present's grey overcast
## ruin, Memory's ordinary steel-blue morning over the intact city (same
## seed, same layout). Parallax factors come from the kit manifests.

const LAYERS := ["sky_a.png", "far_strip_a.png", "mid_strip_a.png"]
## Screen y of each strip's top at a camera centre y of 360.
const TOPS := {"sky_a.png": 0.0, "far_strip_a.png": 230.0, "mid_strip_a.png": 330.0}
const FALLBACK_PARALLAX := {"sky_a.png": 0.0, "far_strip_a.png": 0.12, "mid_strip_a.png": 0.35}

var memory := false:
	set(value):
		memory = value
		_refresh()
var _sets: Dictionary = {&"present": [], &"memory": []}


func _ready() -> void:
	layer = -10
	for kit_layer: StringName in _sets:
		for short: String in LAYERS:
			var file := KitCatalog.file(short, kit_layer)
			var texture := KitCatalog.texture(file)
			if texture == null:
				continue
			var sprite := Sprite2D.new()
			sprite.texture = texture
			sprite.centered = false
			sprite.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
			sprite.region_enabled = true
			sprite.region_rect = Rect2(0, 0, 1280 + texture.get_width(), texture.get_height())
			add_child(sprite)
			var factor: float = float(KitCatalog.info(file).get("parallax", FALLBACK_PARALLAX[short]))
			_sets[kit_layer].append({"sprite": sprite, "factor": factor, "top": TOPS[short], "width": float(texture.get_width())})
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
	for entry: Dictionary in _sets[&"memory" if memory else &"present"]:
		var sprite: Sprite2D = entry.sprite
		var factor: float = entry.factor
		var shift := fposmod(centre.x * factor, entry.width)
		# Vertical drift is a fraction of the horizontal factor: planes far off.
		var drift := (centre.y - 360.0) * factor * 0.4
		sprite.position = Vector2(-roundf(shift), roundf(entry.top - drift))
