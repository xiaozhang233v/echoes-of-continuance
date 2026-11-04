extends SceneTree
## Preview-only fallback for compose_frame.py when NumPy/Pillow are unavailable.
## Run Godot with --headless --path game --script ../assets/environment/kit_v1/source/scripts/refresh_kit_sheets.gd
## Reads existing pieces; writes only the two kit sheets. No asset rebuilding.
const WIDTH := 2400
const GROUPS := [
	["wall_", "column"], ["ceiling", "girder", "duct", "fixture"],
	["floor", "platform", "oneway", "stairs", "ramp"],
	["prop_pod", "prop_anchor", "prop_stool", "prop_console", "prop_terminal", "prop_junction", "prop_power", "prop_breaker", "prop_lever"],
	["prop_lamp", "prop_beacon", "prop_locker", "prop_cart", "prop_gurney", "prop_cabinet"],
	["prop_pipe", "prop_cables", "prop_drum", "prop_vines", "prop_moss", "prop_weeds", "prop_tree", "prop_roots"],
	["prop_rubble", "prop_panel", "prop_chair", "prop_grille", "prop_crate", "decal", "fx_", "prop_blast", "prop_door", "collapse", "prop_argus", "prop_vent", "hatch", "gantry", "tower", "bridge", "prop_pin"],
	["far_tower", "far_"], ["mid_"], ["sky", "light", "fg_"], [""]
]


func _initialize() -> void:
	var kit: String = get_script().resource_path.get_base_dir().path_join("../..").simplify_path()
	var elias := Image.load_from_file(kit.path_join("source/refs/elias120_idle_0.png"))
	elias.convert(Image.FORMAT_RGBA8)
	for layer in ["present", "memory"]:
		var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(kit.path_join(layer + "/manifest.json")))
		var prefix := "env_outerlab_%s_" % ("pre" if layer == "present" else "mem")
		var remaining: Array = manifest.pieces.duplicate()
		var rows: Array = []
		for group in GROUPS:
			var line: Array = []
			var x := elias.get_width() + 16
			var height := elias.get_height()
			for piece: Dictionary in remaining.duplicate():
				var name: String = piece.file.trim_prefix(prefix).trim_suffix(".png")
				if not group.any(func(start: String) -> bool: return name.begins_with(start)):
					continue
				remaining.erase(piece)
				var im := Image.load_from_file(kit.path_join(layer).path_join(piece.file))
				im.convert(Image.FORMAT_RGBA8)
				if name.begins_with("sky") or name.ends_with("strip_a"):
					im.resize(im.get_width() / 3, im.get_height() / 3, Image.INTERPOLATE_NEAREST)
				if x + im.get_width() > WIDTH and not line.is_empty():
					rows.append({"items": line, "height": height})
					line = []
					x = elias.get_width() + 16
					height = elias.get_height()
				line.append({"x": x, "image": im})
				x += im.get_width() + 10
				height = maxi(height, im.get_height())
			if not line.is_empty():
				rows.append({"items": line, "height": height})
		var total := 0
		for row: Dictionary in rows: total += row.height + 18
		var sheet := Image.create(WIDTH, total, false, Image.FORMAT_RGBA8)
		sheet.fill(Color8(40, 40, 40))
		var y := 0
		for row: Dictionary in rows:
			sheet.fill_rect(Rect2i(0, y, WIDTH, row.height + 12), Color8(104, 104, 104))
			sheet.blend_rect(elias, Rect2i(Vector2i.ZERO, elias.get_size()), Vector2i(0, y + row.height + 6 - elias.get_height()))
			for item: Dictionary in row.items:
				var im: Image = item.image
				sheet.blend_rect(im, Rect2i(Vector2i.ZERO, im.get_size()), Vector2i(item.x, y + row.height + 6 - im.get_height()))
			y += row.height + 18
		var output := kit.path_join("previews/%s_kit_sheet.png" % ("pre" if layer == "present" else "mem"))
		var err := sheet.save_png(output)
		if err != OK:
			push_error("Cannot save %s: %s" % [output, error_string(err)])
			quit(1)
			return
		print("KIT_SHEET %s %s" % [output, sheet.get_size()])
	quit()
