class_name SaveGame
extends RefCounted
const FLAGS := ["anchor_acquired","log_read","local_power_restored","exit_opened"]
const CHECKPOINTS := ["pod","anchor","exit","pressure"]
const PRESSURE_DEFAULT := {"a_open":true,"b_open":false,"to_bridge":false,"latched":false}

static func valid(data: Variant) -> bool:
	if not data is Dictionary: return false
	var version: Variant = data.get("version")
	if not (version is int or version is float): return false
	if (version != 1 and version != 2) or not CHECKPOINTS.has(data.get("checkpoint_id")):
		return false
	var flags: Variant = data.get("flags")
	if not flags is Dictionary or flags.size() != FLAGS.size(): return false
	for key in FLAGS:
		if not flags.get(key) is bool: return false
	if data.checkpoint_id != "pod" and not flags.anchor_acquired: return false
	if flags.local_power_restored and not flags.anchor_acquired: return false
	if data.checkpoint_id in ["exit","pressure"] and not flags.local_power_restored: return false
	if flags.exit_opened and not flags.local_power_restored: return false
	if data.version == 1:
		return data.checkpoint_id != "pressure"
	var pressure: Variant = data.get("pressure")
	if not pressure is Dictionary or pressure.size() != PRESSURE_DEFAULT.size(): return false
	for key in PRESSURE_DEFAULT:
		if not pressure.get(key) is bool: return false
	if pressure != PRESSURE_DEFAULT and not flags.local_power_restored: return false
	return true

static func normalize(data: Dictionary) -> Dictionary:
	var flags: Dictionary = data.flags.duplicate()
	if data.version == 1: flags.exit_opened = false
	return {"version":2,"checkpoint_id":data.checkpoint_id,"flags":flags,
		"pressure":data.pressure.duplicate() if data.version == 2 else PRESSURE_DEFAULT.duplicate()}

static func write_checkpoint(data: Dictionary, path: String = "user://checkpoint.json") -> Error:
	if not valid(data): return ERR_INVALID_DATA
	return write_json(normalize(data), path)


static func read_checkpoint(path: String = "user://checkpoint.json") -> Dictionary:
	var data := read_json(path)
	return normalize(data) if valid(data) else {}


static func write_json(data: Dictionary, path: String) -> Error:
	var temp := "%s.%d.%d.tmp" % [path, OS.get_process_id(), Time.get_ticks_usec()]
	var file := FileAccess.open(temp,FileAccess.WRITE)
	if file == null: return FileAccess.get_open_error()
	file.store_string(JSON.stringify(data))
	file.flush()
	var error := file.get_error()
	file.close()
	var absolute_temp := ProjectSettings.globalize_path(temp)
	if error == OK:
		error = DirAccess.rename_absolute(absolute_temp, ProjectSettings.globalize_path(path))
	if error != OK:
		DirAccess.remove_absolute(absolute_temp)
	return error


static func read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path): return {}
	var file := FileAccess.open(path,FileAccess.READ)
	if file == null or file.get_length() > 16384: return {}
	var parser := JSON.new()
	var error := parser.parse(file.get_as_text())
	file.close()
	return parser.data if error == OK and parser.data is Dictionary else {}
