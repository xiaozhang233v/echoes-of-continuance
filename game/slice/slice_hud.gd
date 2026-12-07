class_name SliceHud
extends CanvasLayer
## Slice HUD on the 1280x720 canvas (art bible section 7 palette: Charcoal
## panels, Bone text, cyan only for ready/active, amber for refused/blocked,
## no red, no magenta). Health pips and the Echo Anchor ring top-left,
## head and interaction hints at their world anchors,
## a Bone reading card for records, fades for death and the demo ending.

signal card_closed

enum EndAction { REPLAY, QUIT, TITLE }

const CHARCOAL := Color("1b1b20")
const BONE := Color("e4dccb")
const CYAN := Color("3fe0f5")
const AMBER := Color("e8a23a")
const DIM := Color("36373d")
const HINT_COLOR := Color(1, 1, 1, 0.85)
const HEAD_FADE := 0.15

var font: Font = ThemeDB.fallback_font
var health := 5
var max_health := 5
## 0..1 readiness of the layer switch; 1 = ready.
var switch_ready := 1.0
var anchor_owned := true
var head_anchor := Vector2.ZERO
var focus_prompt := ""
var focus_anchor := Vector2.ZERO
var _head_id: StringName = &""
var _head_text := ""
var _head_alpha := 0.0
var save_notice := ""
var save_notice_time := 0.0
var save_failed := false
var refusal_time := 0.0
## Pulse charges as three arcs right of the anchor ring (quick spec
## plunge-and-pulse P2): cyan full, dim spent, the one coming back brightens.
var pulse_shown := false
var pulse_charges := 3
var pulse_max := 3
var pulse_progress := 0.0
var pulse_empty_time := 0.0
var fade := 0.0
var fade_target := 0.0
var wipe := 0.0:
	set(value):
		wipe = value
		_wipe_rect.visible = wipe > 0.0
		_wipe_rect.anchor_left = maxf(wipe - 1.0, 0.0)
		_wipe_rect.anchor_right = minf(wipe, 1.0)
var card_title := ""
var card_body := ""
var ending := false
## Optional end actions for embedding/testing; empty calls the SceneTree action.
var replay_action: Callable
var title_action: Callable
var quit_action: Callable
var replay_button: Button
var title_button: Button
var quit_button: Button
var _ending_buttons: Array[Button]
var _canvas: Control
var _wipe_rect := ColorRect.new()


func _ready() -> void:
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS
	_canvas = Control.new()
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_hud)
	add_child(_canvas)
	replay_button = _ending_button(tr("SLICE_REPLAY"), 64.0, EndAction.REPLAY)
	quit_button = _ending_button(tr("QUIT"), 118.0, EndAction.QUIT)
	replay_button.focus_neighbor_bottom = replay_button.get_path_to(quit_button)
	quit_button.focus_neighbor_top = quit_button.get_path_to(replay_button)
	_ending_buttons = [replay_button, quit_button]
	# Last child draws over the ending buttons as well as the painted HUD.
	_wipe_rect.color = Color.BLACK
	_wipe_rect.anchor_bottom = 1.0
	_wipe_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wipe_rect.hide()
	_canvas.add_child(_wipe_rect)


func enable_return_to_title(action: Callable) -> void:
	title_action = action
	title_button = _ending_button(tr("RETURN_TITLE"), 118.0, EndAction.TITLE)
	_canvas.move_child(title_button, _wipe_rect.get_index())
	quit_button.offset_top = 172.0
	quit_button.offset_bottom = 214.0
	replay_button.focus_neighbor_bottom = replay_button.get_path_to(title_button)
	title_button.focus_neighbor_top = title_button.get_path_to(replay_button)
	title_button.focus_neighbor_bottom = title_button.get_path_to(quit_button)
	quit_button.focus_neighbor_top = quit_button.get_path_to(title_button)
	_ending_buttons.insert(1, title_button)


func _process(delta: float) -> void:
	_head_alpha = move_toward(_head_alpha, 0.0 if _head_id == &"" else 1.0, delta / HEAD_FADE)
	if _head_alpha == 0.0 and _head_id == &"":
		_head_text = ""
	save_notice_time = maxf(0.0, save_notice_time - delta)
	refusal_time = maxf(0.0, refusal_time - delta)
	pulse_empty_time = maxf(0.0, pulse_empty_time - delta)
	fade = move_toward(fade, fade_target, delta / 0.5)
	var ready := ending and fade >= 1.0
	var first_ready := ready and not replay_button.visible
	for button in _ending_buttons:
		button.visible = ready
		button.disabled = not ready
	if first_ready:
		replay_button.grab_focus()
	_canvas.queue_redraw()


## The card closes on E or Esc; the HUD keeps processing while paused.
func _input(event: InputEvent) -> void:
	if wipe > 0.0:
		return
	if ending:
		if event is InputEventKey:
			get_viewport().set_input_as_handled()
			if fade >= 1.0 and event.pressed and not event.echo:
				var code: int = event.keycode if event.keycode != 0 else event.physical_keycode
				var focused := _ending_buttons.find(get_viewport().gui_get_focus_owner())
				var index := maxi(0, focused)
				if code == KEY_UP:
					_ending_buttons[maxi(0, index - 1)].grab_focus()
				elif code == KEY_DOWN:
					_ending_buttons[mini(_ending_buttons.size() - 1, index + 1)].grab_focus()
				elif code in [KEY_ENTER, KEY_KP_ENTER]:
					_ending_buttons[index].pressed.emit()
		return
	if is_card_open() and (event.is_action_pressed("interact") or event.is_action_pressed("pause")):
		close_card()
		get_viewport().set_input_as_handled()


func _ending_button(text: String, top: float, action: int) -> Button:
	var button := Button.new()
	button.text = text
	button.set_anchors_preset(Control.PRESET_CENTER)
	button.offset_left = -110.0
	button.offset_right = 110.0
	button.offset_top = top
	button.offset_bottom = top + 42.0
	button.add_theme_font_size_override("font_size", 18)
	button.add_theme_color_override("font_color", BONE)
	for state in ["normal", "hover", "pressed", "focus"]:
		var style := StyleBoxFlat.new()
		style.bg_color = DIM if state in ["hover", "pressed"] else CHARCOAL
		style.border_color = CYAN if state == "focus" else BONE.darkened(0.55)
		style.set_border_width_all(2 if state == "focus" else 1)
		if state == "focus":
			style.draw_center = false
		button.add_theme_stylebox_override(state, style)
	button.visible = false
	button.disabled = true
	button.pressed.connect(_activate_ending.bind(action))
	_canvas.add_child(button)
	return button


func _activate_ending(action: int) -> void:
	if not ending or fade < 1.0 or wipe > 0.0:
		return
	var callback: Callable = [replay_action, quit_action, title_action][action]
	if callback.is_valid():
		callback.call()
	elif action == EndAction.QUIT:
		get_tree().quit()
	elif action == EndAction.REPLAY:
		var scene := get_parent()
		get_node("/root/PixelDisplay").change_scene_from(scene, scene.scene_file_path)


func show_head(id: StringName, text: String) -> void:
	if id == _head_id and text == _head_text:
		return
	_head_id = id
	_head_text = text
	_head_alpha = 0.0


func clear_head(id: StringName = &"") -> void:
	if id == &"" or id == _head_id:
		_head_id = &""


func head_id() -> StringName:
	return _head_id


func head_text() -> String:
	return _head_text if _head_id != &"" else ""


func show_save_notice(text: String, failed := false) -> void:
	save_notice = text
	save_notice_time = 3.5 if failed else 1.8
	save_failed = failed


## Two short dull pulses on the anchor ring (refused switch, art bible 2.4).
func pulse_refusal() -> void:
	refusal_time = 0.5


## The same two dull pulses on the charge arcs: L pressed with none left.
func pulse_empty() -> void:
	pulse_empty_time = 0.5


func is_card_open() -> bool:
	return not card_title.is_empty()


func show_card(title: String, body: String) -> void:
	card_title = title
	card_body = body


func close_card() -> void:
	if card_title.is_empty():
		return
	card_title = ""
	card_body = ""
	card_closed.emit()


func _draw_hud() -> void:
	var size := _canvas.size
	# Health: five Bone pips; a lost pip is dim Charcoal.
	for i in max_health:
		_canvas.draw_rect(Rect2(24 + i * 20, 24, 14, 6), BONE if i < health else DIM)
	# Echo Anchor ring with Q, only once the anchor is owned.
	if anchor_owned:
		var centre := Vector2(24 + max_health * 20 + 22, 27)
		var ring_color := CYAN if switch_ready >= 1.0 else Color(CYAN, 0.35)
		if refusal_time > 0.0:
			var pulse := 1.0 if fmod(refusal_time, 0.25) > 0.12 else 0.3
			ring_color = Color(AMBER, pulse)
		_canvas.draw_arc(centre, 11, 0, TAU, 32, Color(DIM, 0.9), 3.0)
		_canvas.draw_arc(centre, 11, -PI / 2, -PI / 2 + TAU * clampf(switch_ready, 0, 1), 32, ring_color, 3.0)
		_canvas.draw_string(font, centre + Vector2(-4, 5), "Q", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, BONE)
	if pulse_shown and pulse_max > 0:
		_draw_pulse_charges(Vector2(24 + max_health * 20 + 52, 27))
	if save_notice_time > 0.0:
		var width := font.get_string_size(save_notice, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
		_centered_text(save_notice, Vector2(size.x - width / 2.0 - 26.0, 32.0), 14, AMBER if save_failed else BONE, true)
	if not is_card_open():
		var canvas := get_viewport().get_canvas_transform()
		if _head_alpha > 0.0:
			_centered_text(_head_text, canvas * head_anchor, 16, Color(1, 1, 1, 0.6 * _head_alpha), false)
		if not focus_prompt.is_empty():
			_centered_text(focus_prompt, canvas * focus_anchor, 16, HINT_COLOR, false)
	if not card_title.is_empty():
		_draw_card(size)
	if fade > 0.0:
		_canvas.draw_rect(Rect2(Vector2.ZERO, size), Color(CHARCOAL, fade))
	if ending and fade >= 1.0:
		_centered_text(tr("ECHOES OF CONTINUANCE"), Vector2(size.x / 2, size.y / 2 - 10), 26, BONE, false)
		_centered_text(tr("SLICE_END"), Vector2(size.x / 2, size.y / 2 + 26), 16, Color(BONE, 0.7), false)


func _draw_pulse_charges(centre: Vector2) -> void:
	var span := TAU / pulse_max
	var gap := 0.35
	for i in pulse_max:
		var start := -PI / 2 + i * span + gap / 2
		var color := DIM
		if pulse_empty_time > 0.0:
			color = Color(AMBER, 1.0 if fmod(pulse_empty_time, 0.25) > 0.12 else 0.3)
		elif i < pulse_charges:
			color = CYAN
		elif i == pulse_charges:
			_canvas.draw_arc(centre, 7, start, start + span - gap, 12, DIM, 3.0)
			color = Color(CYAN, 0.15 + 0.45 * pulse_progress)
		_canvas.draw_arc(centre, 7, start, start + span - gap, 12, color, 3.0)


func _centered_text(text: String, at: Vector2, font_size: int, color: Color, panel: bool) -> void:
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	if panel:
		_canvas.draw_rect(Rect2(at.x - width / 2 - 12, at.y - font_size - 6, width + 24, font_size + 16), Color(CHARCOAL, 0.85 * color.a))
	_canvas.draw_string(font, Vector2(at.x - width / 2, at.y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


## Records are human-authored, so the card is Bone with Charcoal ink.
func _draw_card(size: Vector2) -> void:
	if card_body=="__HYDRAULICS_BOARD__":
		_canvas.draw_rect(Rect2(Vector2.ZERO,size),Color(0.01,0.02,0.025,0.8))
		var guide_size:=Vector2(minf(size.x-120,1140),minf(size.x-120,1140)*0.43)
		ChalkInstructionBoard.paint(_canvas,Rect2((size-guide_size)/2,guide_size))
		return
	_canvas.draw_rect(Rect2(Vector2.ZERO, size), Color(CHARCOAL, 0.55))
	var card := Rect2(size.x / 2 - 300, size.y / 2 - 170, 600, 340)
	_canvas.draw_rect(card, BONE)
	_canvas.draw_rect(card.grow(-6), Color("d6ccb8"), false, 1.0)
	_canvas.draw_string(font, card.position + Vector2(32, 52), card_title, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, CHARCOAL)
	_canvas.draw_multiline_string(font, card.position + Vector2(32, 96), card_body, HORIZONTAL_ALIGNMENT_LEFT, card.size.x - 64, 16, -1, Color(CHARCOAL, 0.9))
	_canvas.draw_string(font, card.end - Vector2(200, 24), "Continue  [ E / Esc ]", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(CHARCOAL, 0.7))
