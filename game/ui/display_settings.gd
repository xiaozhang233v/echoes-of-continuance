extends VBoxContainer

signal closed
signal status_changed(message: String)

const SCALE_LABELS := ["Sharp", "Integer", "Nearest", "Linear"]

@onready var _display = get_node("/root/PixelDisplay")
@onready var _window_mode: OptionButton = $WindowMode
@onready var _scale_mode: OptionButton = $ScaleMode


func _ready() -> void:
	_window_mode.add_item(tr("Windowed"))
	_window_mode.add_item(tr("Fullscreen"))
	for label: String in SCALE_LABELS:
		_scale_mode.add_item(tr(label))
	_sync_scale_mode(_display.mode)
	_display.mode_changed.connect(_sync_scale_mode)


func open() -> void:
	var mode := get_window().mode
	_window_mode.select(1 if mode == Window.MODE_FULLSCREEN or mode == Window.MODE_EXCLUSIVE_FULLSCREEN else 0)
	show()
	_window_mode.grab_focus()


func close() -> void:
	hide()
	closed.emit()


func _set_window_mode(index: int) -> void:
	get_window().mode = Window.MODE_FULLSCREEN if index == 1 else Window.MODE_WINDOWED
	_save_display()


func _set_scale_mode(index: int) -> void:
	_display.set_mode(_display.MODES[index], false)
	_save_display()


func _sync_scale_mode(mode: StringName) -> void:
	_scale_mode.select(_display.MODES.find(mode))


func _save_display() -> void:
	var error: Error = _display.save_preferences()
	status_changed.emit("" if error == OK else tr("Could not save display settings."))
