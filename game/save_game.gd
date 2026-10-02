class_name SaveGame
extends RefCounted
const FLAGS := ["anchor_acquired","log_read","local_power_restored","exit_opened"]
const CHECKPOINTS := ["pod","anchor","exit"]

static func valid(data: Variant) -> bool:
	if not data is Dictionary or data.get("version") != 1 or not CHECKPOINTS.has(data.get("checkpoint_id")):
		return false
	var flags: Variant = data.get("flags")
	if not flags is Dictionary or flags.size() != FLAGS.size(): return false
	for key in FLAGS:
		if not flags.get(key) is bool: return false
	if data.checkpoint_id != "pod" and not flags.anchor_acquired: return false
	if flags.local_power_restored and not flags.anchor_acquired: return false
	if data.checkpoint_id == "exit" and not flags.local_power_restored: return false
	if flags.exit_opened and not flags.local_power_restored: return false
	return true

static func write_checkpoint(data: Dictionary, path: String = "user://checkpoint.json") -> Error:
	if not valid(data): return ERR_INVALID_DATA
	var temp := path + ".tmp"
	var file := FileAccess.open(temp,FileAccess.WRITE)
	if file == null: return FileAccess.get_open_error()
	file.store_string(JSON.stringify(data))
	file.flush()
	var error := file.get_error()
	file.close()
	if error != OK: return error
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(temp),ProjectSettings.globalize_path(path))

static func read_checkpoint(path: String = "user://checkpoint.json") -> Dictionary:
	if not FileAccess.file_exists(path): return {}
	var file := FileAccess.open(path,FileAccess.READ)
	if file == null or file.get_length() > 16384: return {}
	var parser := JSON.new()
	var error := parser.parse(file.get_as_text())
	file.close()
	if error != OK or not valid(parser.data): return {}
	return {"version":1,"checkpoint_id":parser.data.checkpoint_id,"flags":parser.data.flags}
