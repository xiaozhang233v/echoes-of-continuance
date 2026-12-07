extends RefCounted

const PATH := "user://slice_checkpoint.json"
const VERSION := 1
const CHECKPOINTS := [
	"r1_start", "r1_label", "r2_entry", "r3_entry", "r3_anchor", "r3_exit",
	"r4_entry", "r4_fault", "r4_collapse", "r5_entry", "r5_power",
	"r6_entry", "r6_c3", "r7_entry", "r7_f2", "r8_entry",
]
const ENCOUNTERS := [&"c1", &"c2", &"c3", &"c4"]
const R7_FLAGS := ["power_on", "to_bridge", "latched"]


static func read(path: String = PATH) -> Dictionary:
	var data := SaveGame.read_json(path)
	if not valid(data):
		return {}
	data.r5_step = int(data.r5_step)
	return data


static func write(data: Dictionary, path: String = PATH) -> Error:
	return SaveGame.write_json(data, path) if valid(data) else ERR_INVALID_DATA


static func valid(data: Dictionary) -> bool:
	var checkpoint: Variant = data.get("checkpoint")
	var version: Variant = data.get("version")
	if not (version is int or version is float) or version != VERSION or not checkpoint is String or not CHECKPOINTS.has(checkpoint):
		return false
	for key: String in ["label_read", "anchor_acquired", "finished"]:
		if not data.get(key) is bool:
			return false
	var step: Variant = data.get("r5_step")
	var cleared: Variant = data.get("cleared")
	var hydraulic: Variant = data.get("r7")
	if not (step is int or step is float) or not is_finite(float(step)) or step < 0 or step > 3 or step != int(step) or not cleared is Array or not hydraulic is Dictionary:
		return false
	for id: Variant in cleared:
		if not id is String or not ENCOUNTERS.has(StringName(id)):
			return false
	for key: String in R7_FLAGS:
		if not hydraulic.get(key) is bool:
			return false
	var stage := CHECKPOINTS.find(checkpoint)
	return (
		(stage < CHECKPOINTS.find("r3_anchor") or data.anchor_acquired)
		and (stage < CHECKPOINTS.find("r5_power") or step == 3)
		and (not data.finished or checkpoint == "r8_entry")
	)
