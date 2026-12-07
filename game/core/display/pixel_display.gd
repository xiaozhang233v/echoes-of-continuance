extends Node
## Autoload. Renders whatever scene is running on the fixed texel-1 world
## canvas (project viewport size, 1280x720) inside a SubViewport, then scales
## that image to the window with the chosen filter.
##
## Modes (Display settings, or "--scale=<mode>" after "--" on the command
## line; F9 previews them while playing):
## - sharp:   fit the window, sharp-bilinear edges (even texels at x1.5)
## - integer: largest whole multiple, nearest, black letterbox around it
## - nearest: fit the window, plain nearest (uneven texels at x1.5)
## - linear:  fit the window, plain bilinear (soft)
## Headless runs and SceneTree test scripts (no current scene) are untouched.

signal mode_changed(mode: StringName)

const MODES: Array[StringName] = [&"sharp", &"integer", &"nearest", &"linear"]
const SHADER := preload("res://core/display/canvas_post_upscale.gdshader")
const PREFERENCES_PATH := "user://display.cfg"

var mode: StringName = &"sharp"
var canvas_size := Vector2i(1280, 720)
var container: SubViewportContainer
var viewport: SubViewport
var _label: Label
var _label_time := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	canvas_size = Vector2i(ProjectSettings.get_setting("display/window/size/viewport_width", 1280), ProjectSettings.get_setting("display/window/size/viewport_height", 720))
	mode = StringName(ProjectSettings.get_setting("game/display/scale_mode", "sharp"))
	var preferences := ConfigFile.new()
	if DisplayServer.get_name() != "headless" and preferences.load(PREFERENCES_PATH) == OK:
		var saved_mode: Variant = preferences.get_value("display", "scale", mode)
		if saved_mode is String or saved_mode is StringName:
			mode = StringName(saved_mode)
	var window_size := Vector2i.ZERO
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--scale="):
			mode = StringName(arg.trim_prefix("--scale="))
		elif arg.begins_with("--window="):
			var parts := arg.trim_prefix("--window=").split("x")
			if parts.size() == 2:
				window_size = Vector2i(int(parts[0]), int(parts[1]))
	if not MODES.has(mode):
		mode = &"sharp"
	if DisplayServer.get_name() == "headless":
		return
	if window_size != Vector2i.ZERO:
		# Review captures at a fixed output size ("-- --window=1920x1080").
		get_window().size = window_size
	elif preferences.get_value("display", "fullscreen", false) == true and not OS.get_cmdline_args().has("--windowed"):
		get_window().mode = Window.MODE_FULLSCREEN
	_adopt_scene.call_deferred()


func _adopt_scene() -> void:
	adopt(get_tree().current_scene)


## Moves [param scene] (a direct child of the root) into the texel-1
## SubViewport. Capture scripts call this for scenes they add themselves.
func adopt(scene: Node) -> void:
	var tree := get_tree()
	if scene == null:
		return
	if is_instance_valid(container):
		if scene.get_parent() != viewport:
			_move_to_pixel_viewport(scene)
		_layout()
		return
	var root := tree.root
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	var letterbox := ColorRect.new()
	letterbox.name = "Letterbox"
	letterbox.color = Color.BLACK
	letterbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	letterbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(letterbox)
	root.move_child(letterbox, scene.get_index())
	container = SubViewportContainer.new()
	container.name = "PixelDisplay"
	container.stretch = false
	container.process_mode = Node.PROCESS_MODE_ALWAYS
	container.mouse_filter = Control.MOUSE_FILTER_PASS
	var material := ShaderMaterial.new()
	material.shader = SHADER
	container.material = material
	viewport = SubViewport.new()
	viewport.size = canvas_size
	viewport.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	viewport.snap_2d_transforms_to_pixel = true
	viewport.physics_object_picking = false
	viewport.audio_listener_enable_2d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	container.add_child(viewport)
	root.add_child(container)
	root.move_child(container, scene.get_index())
	_move_to_pixel_viewport(scene)
	_label = Label.new()
	_label.add_theme_font_size_override("font_size", 18)
	_label.position = Vector2(12, 8)
	_label.visible = false
	root.add_child(_label)
	root.size_changed.connect(_layout)
	# Replays load a new root scene; keep using the existing pixel viewport.
	tree.scene_changed.connect(_adopt_scene, CONNECT_DEFERRED)
	_layout()


func _move_to_pixel_viewport(scene: Node) -> void:
	# Control focus belongs to a Viewport and is lost when a scene moves.
	var focused := scene.get_viewport().gui_get_focus_owner()
	scene.reparent(viewport, false)
	if is_instance_valid(focused) and (focused == scene or scene.is_ancestor_of(focused)):
		focused.grab_focus()


## Transfers from a scene inside the pixel viewport using the normal SceneTree lifecycle.
func change_scene_from(scene: Node, path: String) -> Error:
	var replacement := load(path) as PackedScene
	if replacement == null:
		return ERR_CANT_OPEN
	var node := replacement.instantiate()
	if node == null:
		return ERR_CANT_CREATE
	var error := change_scene_to_node_from(scene, node)
	if error != OK:
		node.free()
	return error


func change_scene_to_node_from(scene: Node, replacement: Node) -> Error:
	var tree := get_tree()
	# Reparenting into the pixel viewport clears SceneTree.current_scene.
	if scene.get_parent() != tree.root:
		scene.reparent(tree.root, false)
	tree.current_scene = scene
	return tree.change_scene_to_node(replacement)


## Persists the display choices made in the settings screen.
func save_preferences() -> Error:
	var preferences := ConfigFile.new()
	preferences.set_value("display", "scale", String(mode))
	preferences.set_value("display", "fullscreen", get_window().mode == Window.MODE_FULLSCREEN or get_window().mode == Window.MODE_EXCLUSIVE_FULLSCREEN)
	return preferences.save(PREFERENCES_PATH)


func _layout() -> void:
	if not is_instance_valid(container):
		return
	var window := Vector2(get_tree().root.size)
	var fit := minf(window.x / canvas_size.x, window.y / canvas_size.y)
	var factor := maxf(1.0, floorf(fit)) if mode == &"integer" else fit
	container.size = Vector2(canvas_size)
	container.scale = Vector2(factor, factor)
	container.position = ((window - Vector2(canvas_size) * factor) / 2.0).floor()
	container.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR if mode in [&"sharp", &"linear"] else CanvasItem.TEXTURE_FILTER_NEAREST
	var material := container.material as ShaderMaterial
	material.set_shader_parameter("mode", 0.0 if mode == &"sharp" else 1.0)
	material.set_shader_parameter("scale", factor)


## Current screen pixels per canvas pixel (1.0 when not wrapping).
func scale_factor() -> float:
	return container.scale.x if is_instance_valid(container) else 1.0


## Updates the scaling filter, with an optional on-screen notice for F9.
func set_mode(next: StringName, show_notice := true) -> void:
	if not MODES.has(next):
		return
	mode = next
	_layout()
	mode_changed.emit(mode)
	if show_notice and is_instance_valid(_label):
		_label.text = "Scale: %s  x%.2f   (F9)" % [mode, scale_factor()]
		_label.visible = true
		_label_time = 2.0


func _process(delta: float) -> void:
	if _label_time > 0.0:
		_label_time -= delta
		if _label_time <= 0.0 and is_instance_valid(_label):
			_label.visible = false


func _input(event: InputEvent) -> void:
	if is_instance_valid(container) and event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_F9:
		set_mode(MODES[(MODES.find(mode) + 1) % MODES.size()])
		get_viewport().set_input_as_handled()
