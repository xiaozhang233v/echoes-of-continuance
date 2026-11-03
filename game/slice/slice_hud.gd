class_name SliceHud
extends CanvasLayer
## Slice HUD on the 1280x720 canvas (art bible section 7 palette: Charcoal
## panels, Bone text, cyan only for ready/active, amber for refused/blocked,
## no red, no magenta). Health pips and the Echo Anchor ring top-left, a
## context prompt and tutorial hint at the bottom, short messages at the top,
## a Bone reading card for records, fades for death and the demo ending.

signal card_closed

const CHARCOAL := Color("1b1b20")
const BONE := Color("e4dccb")
const CYAN := Color("3fe0f5")
const AMBER := Color("e8a23a")
const DIM := Color("36373d")

var font: Font = ThemeDB.fallback_font
var health := 5
var max_health := 5
## 0..1 readiness of the layer switch; 1 = ready.
var switch_ready := 1.0
var anchor_owned := true
var prompt := ""
var hint := ""
var message := ""
var message_time := 0.0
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
var card_title := ""
var card_body := ""
var ending := false
var _canvas: Control


func _ready() -> void:
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS
	_canvas = Control.new()
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_hud)
	add_child(_canvas)


func _process(delta: float) -> void:
	message_time = maxf(0.0, message_time - delta)
	refusal_time = maxf(0.0, refusal_time - delta)
	pulse_empty_time = maxf(0.0, pulse_empty_time - delta)
	fade = move_toward(fade, fade_target, delta / 0.5)
	_canvas.queue_redraw()


## The card closes on E or Esc; the HUD keeps processing while paused.
func _input(event: InputEvent) -> void:
	if is_card_open() and (event.is_action_pressed("interact") or event.is_action_pressed("pause")):
		close_card()
		get_viewport().set_input_as_handled()


func show_message(text: String, seconds: float = 2.6) -> void:
	message = text
	message_time = seconds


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
	if message_time > 0.0 and not message.is_empty():
		var alpha := clampf(message_time / 0.4, 0.0, 1.0)
		_centered_text(message, Vector2(size.x / 2, 64), 18, Color(BONE, alpha), true)
	if not hint.is_empty():
		_centered_text(hint, Vector2(size.x / 2, size.y - 92), 16, Color(BONE, 0.92), true)
	if not prompt.is_empty():
		_centered_text(prompt, Vector2(size.x / 2, size.y - 56), 16, BONE, true)
	if not card_title.is_empty():
		_draw_card(size)
	if fade > 0.0:
		_canvas.draw_rect(Rect2(Vector2.ZERO, size), Color(CHARCOAL, fade))
	if ending and fade >= 1.0:
		_centered_text("ECHOES OF CONTINUANCE", Vector2(size.x / 2, size.y / 2 - 10), 26, BONE, false)
		_centered_text("End of the vertical slice", Vector2(size.x / 2, size.y / 2 + 26), 16, Color(BONE, 0.7), false)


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
	_canvas.draw_rect(Rect2(Vector2.ZERO, size), Color(CHARCOAL, 0.55))
	var card := Rect2(size.x / 2 - 300, size.y / 2 - 170, 600, 340)
	_canvas.draw_rect(card, BONE)
	_canvas.draw_rect(card.grow(-6), Color("d6ccb8"), false, 1.0)
	_canvas.draw_string(font, card.position + Vector2(32, 52), card_title, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, CHARCOAL)
	_canvas.draw_multiline_string(font, card.position + Vector2(32, 96), card_body, HORIZONTAL_ALIGNMENT_LEFT, card.size.x - 64, 16, -1, Color(CHARCOAL, 0.9))
	_canvas.draw_string(font, card.end - Vector2(200, 24), "Continue  [ E / Esc ]", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(CHARCOAL, 0.7))
