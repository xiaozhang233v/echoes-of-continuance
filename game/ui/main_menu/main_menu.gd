extends Control

const DisplaySettings := preload("res://ui/display_settings.gd")
const MenuNavigation := preload("res://ui/menu_navigation.gd")
const SliceSave := preload("res://slice/slice_save.gd")

@export_file("*.tscn") var campaign_scene_path: String

@onready var _display = get_node("/root/PixelDisplay")
@onready var _main: VBoxContainer = %MainActions
@onready var _settings: DisplaySettings = %DisplaySettings
@onready var _continue_game: Button = %ContinueGame
@onready var _new_game: Button = %NewGame
@onready var _settings_button: Button = %Settings
@onready var _status: Label = %Status
@onready var _fade: ColorRect = %Fade
@onready var _music: AudioStreamPlayer = $TitleMusic

var save_path := SliceSave.PATH
var _saved: Dictionary
var _starting := false
var _navigation := MenuNavigation.new()


func _enter_tree() -> void:
	_navigation.enable()


func _exit_tree() -> void:
	_navigation.disable()


func _ready() -> void:
	if DisplayServer.get_name() != "headless":
		_music.play()
	_settings.status_changed.connect(func(message: String) -> void: _status.text = message)
	_saved = SliceSave.read(save_path)
	_continue_game.visible = not _saved.is_empty()
	if _saved.is_empty():
		if FileAccess.file_exists(save_path):
			_status.text = tr("The checkpoint could not be read.")
		_new_game.grab_focus()
	else:
		var room_id := StringName(_saved.checkpoint.get_slice("_", 0))
		%SaveDetails.text = tr("Slice complete · %s" if _saved.finished else "Checkpoint · %s") % tr(SliceLayout.room(room_id).name)
		%SaveDetails.show()
		_new_game.focus_neighbor_top = NodePath("../ContinueGame")
		%Quit.focus_neighbor_bottom = NodePath("../ContinueGame")
		_continue_game.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel"):
		return
	if _settings.visible:
		_settings.close()
		get_viewport().set_input_as_handled()
	elif %NewGameConfirmation.visible and not _starting:
		_cancel_new_game()
		get_viewport().set_input_as_handled()


func _request_new_game() -> void:
	if not FileAccess.file_exists(save_path):
		_start_game(false)
		return
	_main.hide()
	%SaveDetails.hide()
	_status.text = ""
	%NewGameConfirmation.show()
	%CancelNewGame.grab_focus()


func _cancel_new_game() -> void:
	%NewGameConfirmation.hide()
	_main.show()
	%SaveDetails.visible = not _saved.is_empty()
	_new_game.grab_focus()


func _start_game(continue_saved: bool) -> void:
	if _starting:
		return
	var scene := load(campaign_scene_path) as PackedScene
	var campaign := scene.instantiate() as VerticalSlice if scene != null else null
	if campaign == null:
		_status.text = tr("Could not start the game.")
		return
	campaign.save_enabled = true
	campaign.save_path = save_path
	if continue_saved:
		campaign.resume_data = _saved
	_starting = true
	_status.text = ""
	for button: Button in _main.get_children():
		button.disabled = true
	%CancelNewGame.disabled = true
	%ConfirmNewGame.disabled = true
	_fade.mouse_filter = Control.MOUSE_FILTER_STOP
	var music_level := _music.volume_db
	var transition := create_tween().set_parallel()
	transition.tween_property(_fade, "color:a", 1.0, 0.32)
	transition.tween_property(_music, "volume_db", -55.0, 0.32)
	await transition.finished
	var error: Error = _display.change_scene_to_node_from(self, campaign)
	if error != OK:
		campaign.free()
		_music.volume_db = music_level
		_fade.color.a = 0.0
		_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		for button: Button in _main.get_children():
			button.disabled = false
		%CancelNewGame.disabled = false
		%ConfirmNewGame.disabled = false
		_starting = false
		if %NewGameConfirmation.visible:
			%CancelNewGame.grab_focus()
		elif continue_saved:
			_continue_game.grab_focus()
		else:
			_new_game.grab_focus()
		_status.text = tr("Could not start the game.")


func _open_settings() -> void:
	_status.text = ""
	_main.hide()
	%SaveDetails.hide()
	_settings.open()


func _get_back() -> void:
	_main.show()
	%SaveDetails.visible = not _saved.is_empty()
	_settings_button.grab_focus()


func _quit_game() -> void:
	get_tree().quit()
