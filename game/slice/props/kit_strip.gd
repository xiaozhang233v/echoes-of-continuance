class_name KitStrip
extends Node2D
## Lays environment-kit pieces along a run: wall bays in a repeating pattern
## with a joint pilaster over every seam and over both ends of the run, or a
## floor strip tiled to a width. Joints draw one z step above the bays, so a
## joint at a run's end also covers the next run's first bay. Bays anchor
## bottom-left on the ground line (node origin), sunk by [member sink]; floor
## strips put their top row on it. Pieces with failing lights become FlickerSprites
## (listed in [member lights], left to right) so rooms can run lights-out and
## lights-on sequences. File names are full kit names (KitCatalog).

@export var bay_pattern: PackedStringArray = []
@export var joint_piece := ""
## A floor strip file; when set the node tiles it instead of bays.
@export var floor_piece := ""
@export var width := 1280.0
@export var tint := Color.WHITE
## Flicker phase seed: neighbouring bays start at different points of their rhythm.
@export var phase_seed := 0
## Px the bays (and joints) sit below the ground line (kit readme: 4, tucked
## under the floor's top lip).
@export var sink := 0
## Joint over x = 0; off when the run before this one already ends here.
@export var start_joint := true
## Joint over x = width, also when the last bay is cut there.
@export var end_joint := true
var lights: Array[FlickerSprite] = []
var _built := false


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	build()


## Local x of each bay seam, starting with 0 (lamps and occluders sit on joints).
func seams() -> PackedFloat32Array:
	var result := PackedFloat32Array([0.0])
	var x := 0.0
	var i := 0
	while x < width and not bay_pattern.is_empty():
		var texture := KitCatalog.texture(bay_pattern[i % bay_pattern.size()])
		if texture == null:
			break
		x += texture.get_width()
		result.append(x)
		i += 1
	return result


## Height of the first bay piece (0 when the kit is missing).
func bay_height() -> float:
	if bay_pattern.is_empty():
		return 0.0
	var texture := KitCatalog.texture(bay_pattern[0])
	return texture.get_height() if texture else 0.0


func _add_piece(file: String, at: Vector2, visible_width: float, z := 0) -> void:
	if KitCatalog.flickers(file):
		var lit := FlickerSprite.new()
		lit.setup(file)
		lit.position = at
		lit.modulate = tint
		lit.phase = 97 * (lights.size() + 1) + phase_seed * 31
		lit.crop(visible_width)
		add_child(lit)
		lights.append(lit)
		return
	var texture := KitCatalog.texture(file)
	if texture == null:
		return
	var sprite := Sprite2D.new()
	sprite.texture = texture
	sprite.material = EnvironmentSurface.material_for(file)
	sprite.centered = false
	sprite.position = at
	sprite.modulate = tint
	sprite.z_index = z
	if visible_width < texture.get_width():
		sprite.region_enabled = true
		sprite.region_rect = Rect2(0, 0, visible_width, texture.get_height())
	add_child(sprite)


func build() -> void:
	if _built:
		return
	_built = true
	if not floor_piece.is_empty():
		var texture := KitCatalog.texture(floor_piece)
		if texture == null:
			return
		var fx := 0.0
		while fx < width:
			_add_piece(floor_piece, Vector2(fx, 0), minf(texture.get_width(), width - fx))
			fx += texture.get_width()
		return
	var x := 0.0
	var i := 0
	while x < width and not bay_pattern.is_empty():
		var file := bay_pattern[i % bay_pattern.size()]
		var texture := KitCatalog.texture(file)
		if texture == null:
			return
		_add_piece(file, Vector2(x, sink - texture.get_height()), minf(texture.get_width(), width - x))
		x += texture.get_width()
		i += 1
	var joint := KitCatalog.texture(joint_piece) if not joint_piece.is_empty() else null
	if joint:
		var at := Array(seams()).filter(func(s: float) -> bool: return s > 0.0 and s < width)
		if start_joint:
			at.push_front(0.0)
		if end_joint:
			at.append(width)
		for seam_x: float in at:
			_add_piece(joint_piece, Vector2(roundf(seam_x - joint.get_width() / 2.0), sink - joint.get_height()), joint.get_width(), 1)
