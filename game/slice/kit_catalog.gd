class_name KitCatalog
extends RefCounted
## The environment kit's two manifests (assets/environment/kit_v1, mirrored
## into res:// by tools/sync_art.py), read once. Answers: a piece's size, its
## Memory twin, and its light states and flicker rhythm.
## Flicker: a cycle of [state, physics frames] with state on / dim / off
## (kit readme: on 1.0, dim ~0.45, off 0), drawn as the "_off" art plus the
## "_emit" layer (lit pixels only) at that alpha.

const DIR := "res://assets/environment/kit_v1/"
const PREFIX := {&"present": "env_outerlab_pre_", &"memory": "env_outerlab_mem_"}
const LEVELS := {"on": 1.0, "dim": 0.45, "off": 0.0}

static var _pieces: Dictionary = {}
static var _twins: Dictionary = {}
static var _loaded := false


static func _load() -> void:
	if _loaded:
		return
	_loaded = true
	for layer: StringName in PREFIX:
		var path := DIR + str(layer) + "/manifest.json"
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if typeof(data) != TYPE_DICTIONARY:
			push_warning("KitCatalog: no manifest at %s" % path)
			continue
		for piece: Dictionary in data.get("pieces", []):
			_pieces[piece.file] = piece
			if piece.has("twin_of"):
				_twins[piece.twin_of] = piece.file


## Full file name of [param short] ("wall_bay_plain_a.png") in [param layer].
static func file(short: String, layer: StringName) -> String:
	return PREFIX[layer] + short


static func path(full_file: String) -> String:
	var layer := "memory" if full_file.begins_with(PREFIX[&"memory"]) else "present"
	return DIR + layer + "/" + full_file


static func texture(full_file: String) -> Texture2D:
	var p := path(full_file)
	return load(p) if ResourceLoader.exists(p) else null


static func info(full_file: String) -> Dictionary:
	_load()
	return _pieces.get(full_file, {})


## Memory twin of a Present piece ("" when the kit has none).
static func twin(present_file: String) -> String:
	_load()
	return _twins.get(present_file, "")


## True when the piece has lit/off/emit states and a flicker rhythm.
static func flickers(full_file: String) -> bool:
	var piece := info(full_file)
	return piece.has("states") and piece.has("flicker")


## Light level 0..1 of a flicker rhythm at [param frame] (wraps).
static func level_at(rhythm: Array, frame: int) -> float:
	var total := 0
	for step: Array in rhythm:
		total += int(step[1])
	if total <= 0:
		return 1.0
	var t := posmod(frame, total)
	for step: Array in rhythm:
		if t < int(step[1]):
			return LEVELS.get(step[0], 1.0)
		t -= int(step[1])
	return 1.0
