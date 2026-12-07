extends Control

signal resume_requested
signal title_requested

const DisplaySettings := preload("res://ui/display_settings.gd")
const MenuNavigation := preload("res://ui/menu_navigation.gd")

@onready var _heading: Label = %Heading
@onready var _actions: VBoxContainer = %Actions
@onready var _controls: VBoxContainer = %ControlsPage
@onready var _settings: DisplaySettings = %DisplaySettings
@onready var _confirmation: VBoxContainer = %Confirmation
@onready var _status: Label = %Status

var _navigation := MenuNavigation.new()
var _return_focus: Button
var _quit_on_confirm := false


func _ready() -> void:
	%HelpText.text = tr("SLICE_PAUSE_BODY")
	_settings.status_changed.connect(func(message: String) -> void: show_status(message))


func _exit_tree() -> void:
	_navigation.disable()


func open() -> void:
	_navigation.enable()
	_return_focus = %Resume
	show()
	_show_actions()


func close() -> void:
	hide()
	_navigation.disable()


func show_status(message: String) -> void:
	_status.text = message
	_status.visible = not message.is_empty()


func set_checkpoint_status(message: String) -> void:
	%SaveInfo.text = message
	%SaveInfo.visible = _actions.visible and not message.is_empty()


func _unhandled_input(event: InputEvent) -> void:
	if not visible or not event.is_action_pressed("ui_cancel"):
		return
	get_viewport().set_input_as_handled()
	if _actions.visible:
		_resume()
	else:
		_show_actions()


func _show_page(page: Control, heading: String, focus: Control) -> void:
	for candidate: Control in [_actions, _controls, _settings, _confirmation]:
		candidate.visible = candidate == page
	_heading.text = heading
	%KeyboardHint.text = tr("W / S  Select     Enter  Confirm     Esc  Resume") if page == _actions else tr("W / S  Select     Enter  Confirm     Esc  Back")
	%SaveInfo.visible = page == _actions and not %SaveInfo.text.is_empty()
	show_status("")
	if focus != null:
		focus.grab_focus()


func _show_actions() -> void:
	_show_page(_actions, tr("PAUSED"), _return_focus)


func _open_controls() -> void:
	_return_focus = %Controls
	_show_page(_controls, tr("Controls"), %HelpBack)


func _open_settings() -> void:
	_return_focus = %Settings
	_show_page(_settings, tr("Settings"), null)
	_settings.open()


func _confirm_exit(quit_game: bool) -> void:
	_quit_on_confirm = quit_game
	_return_focus = %Quit if quit_game else %Title
	%Confirm.text = _return_focus.text
	%Warning.text = %SaveInfo.text if not %SaveInfo.text.is_empty() else tr("Progress in this run will be lost.")
	_show_page(_confirmation, _return_focus.text, %Cancel)


func _exit_confirmed() -> void:
	if _quit_on_confirm:
		get_tree().quit()
	else:
		title_requested.emit()


func _resume() -> void:
	close()
	resume_requested.emit()
