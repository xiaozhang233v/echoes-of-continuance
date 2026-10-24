extends CanvasLayer
signal new_game_requested
signal continue_requested
signal resume_requested
signal quit_requested
var root: Control
var objective_panel: Control
var objective_scroll: ScrollContainer
var objective_labels: Array[Label]:
	get: return objective_panel.labels()
var prompt_label: Label
var message_label: Label
var cooldown_ring: Control
var overlay: ColorRect
var modal: PanelContainer
var modal_title: Label
var modal_body: Label
var buttons: VBoxContainer
var message_time := 0.0
var modal_kind := ""
var health_pips: Array[ColorRect] = []
var transition: ColorRect
const PAPER := Color("e5e9de")
const CYAN := Color("84dcd4")
const AMBER := Color("e8b078")

func label_at(parent: Node, text: String, at: Vector2, size: Vector2, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.position = at
	label.size = size
	label.add_theme_font_size_override("font_size",font_size)
	label.add_theme_color_override("font_color",color)
	label.add_theme_color_override("font_outline_color",Color(0.025,0.04,0.045,0.95))
	label.add_theme_constant_override("outline_size",3)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 10
	root = Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	# Vital signs sit low and left; only the objective has a local translucent backplate.
	label_at(root,"HP",Vector2(114,639),Vector2(28,19),12,PAPER)
	for i in 5:
		var pip := ColorRect.new()
		pip.position = Vector2(114 + i * 48,664)
		pip.size = Vector2(38,8)
		pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var edge := ColorRect.new()
		edge.position = pip.position - Vector2.ONE
		edge.size = pip.size + Vector2(2,2)
		edge.color = Color(0.025,0.04,0.045,0.85)
		edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(edge)
		root.add_child(pip)
		health_pips.append(pip)
	cooldown_ring = load("res://ui/cooldown_ring.gd").new()
	cooldown_ring.position = Vector2(28,614)
	cooldown_ring.size = Vector2(72,72)
	cooldown_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(cooldown_ring)
	var ring_key := label_at(root,"Q",Vector2(28,680),Vector2(72,20),14,CYAN)
	ring_key.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ring_key.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	objective_panel = load("res://ui/objective_tracker.gd").new()
	objective_panel.position = Vector2(16,164)
	root.add_child(objective_panel)
	objective_scroll = objective_panel.scroll
	prompt_label = label_at(root,"",Vector2(290,561),Vector2(700,40),19,PAPER)
	prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message_label = label_at(root,"",Vector2(210,616),Vector2(860,35),15,AMBER)
	message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	transition = ColorRect.new()
	transition.size = Vector2(1280,720)
	transition.mouse_filter = Control.MOUSE_FILTER_IGNORE
	transition.color = Color(0.3,0.8,0.8,0)
	root.add_child(transition)
	overlay = ColorRect.new()
	overlay.color = Color(0.015,0.027,0.038,0.87)
	overlay.size = Vector2(1280,720)
	root.add_child(overlay)
	modal = PanelContainer.new()
	modal.position = Vector2(280,137)
	modal.size = Vector2(720,450)
	var style := StyleBoxFlat.new()
	style.bg_color = Color("0b1a22")
	style.border_color = Color("365056")
	style.set_border_width_all(1)
	style.content_margin_left = 40
	style.content_margin_right = 40
	style.content_margin_top = 28
	style.content_margin_bottom = 28
	modal.add_theme_stylebox_override("panel",style)
	overlay.add_child(modal)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation",18)
	modal.add_child(column)
	var eyebrow := Label.new()
	eyebrow.text = tr("MODAL_EYEBROW")
	eyebrow.add_theme_font_size_override("font_size",11)
	eyebrow.add_theme_color_override("font_color",CYAN)
	column.add_child(eyebrow)
	modal_title = Label.new()
	modal_title.add_theme_font_size_override("font_size",35)
	modal_title.add_theme_color_override("font_color",PAPER)
	modal_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(modal_title)
	modal_body = Label.new()
	modal_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	modal_body.add_theme_font_size_override("font_size",17)
	modal_body.add_theme_color_override("font_color",Color("a8bab9"))
	modal_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(modal_body)
	buttons = VBoxContainer.new()
	buttons.add_theme_constant_override("separation",8)
	column.add_child(buttons)
	overlay.hide()

func clear_buttons() -> void:
	for button in buttons.get_children():
		buttons.remove_child(button)
		button.queue_free()

func button(text: String, action: Callable) -> void:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0,38)
	b.add_theme_font_size_override("font_size",16)
	var style := StyleBoxFlat.new()
	style.bg_color = Color("18373d")
	style.border_color = Color("477779")
	style.set_border_width_all(1)
	b.add_theme_stylebox_override("normal",style)
	var hover := style.duplicate()
	hover.bg_color = Color("2a5257")
	b.add_theme_stylebox_override("hover",hover)
	b.add_theme_stylebox_override("focus",hover)
	b.pressed.connect(action)
	buttons.add_child(b)
	if buttons.get_child_count() == 1: b.grab_focus()

func show_modal(kind: String, title: String, body: String) -> void:
	modal_kind = kind
	modal_title.text = title
	modal_body.text = body
	clear_buttons()
	overlay.show()

func show_title(has_save: bool) -> void:
	show_modal("title",tr("TITLE"),tr("TITLE_BODY"))
	if has_save:
		button(tr("CONTINUE"),func(): continue_requested.emit())
	button(tr("NEW_GAME"),func(): new_game_requested.emit())
	button(tr("QUIT"),func(): quit_requested.emit())

func show_pause() -> void:
	show_modal("pause",tr("PAUSED"),tr("PAUSE_BODY"))
	button(tr("RESUME"),func(): resume_requested.emit())
	button(tr("RETURN_TITLE"),func(): show_title(not load("res://save_game.gd").read_checkpoint().is_empty()))
	button(tr("QUIT"),func(): quit_requested.emit())

func show_log(title: String, body: String) -> void:
	show_modal("log",title,body)
	button(tr("CLOSE"),func(): resume_requested.emit())

func show_ending() -> void:
	show_modal("ending",tr("ENDING_TITLE"),tr("ENDING_BODY"))
	button(tr("PLAY_AGAIN"),func(): new_game_requested.emit())
	button(tr("QUIT"),func(): quit_requested.emit())

func close_modal() -> void:
	overlay.hide()
	modal_kind = ""

func _unhandled_input(event: InputEvent) -> void:
	if not get_tree().paused and not overlay.visible and event.is_action_pressed("toggle_objectives") and not event.is_echo():
		objective_panel.toggle()
		get_viewport().set_input_as_handled()
		return
	if overlay.visible and modal_kind in ["log","pause"] and (event.is_action_pressed("pause") or event.is_action_pressed("interact")):
		resume_requested.emit()
		get_viewport().set_input_as_handled()

func _process(delta: float) -> void:
	if get_tree().paused: return
	message_time = maxf(0,message_time - delta)
	message_label.modulate.a = minf(1,message_time)

func set_status(health: int, _layer_id: int, cooldown_ratio: float) -> void:
	for i in health_pips.size():
		health_pips[i].color = PAPER if i < health else Color("2a4046")
	cooldown_ring.readiness = 1.0 - clampf(cooldown_ratio,0,1)

func set_prompt(value: String, interaction: bool = true) -> void:
	prompt_label.text = (("[ E ]   " if interaction else "") + value) if not value.is_empty() else ""

func set_objective(key: String) -> void:
	set_objectives([tr(key)])

func set_objectives(texts: Array[String]) -> void:
	var tasks: Array[Dictionary] = []
	for i in texts.size():
		if not texts[i].is_empty(): tasks.append({"id":"preview_%d" % i,"text":texts[i],"done":false})
	set_task_state({"id":"preview","rank":0,"tasks":tasks},true)

func set_task_state(state: Dictionary, immediate: bool = false) -> void:
	objective_panel.set_state(state,immediate)

func pulse_layer_switch(_layer_id: int) -> void:
	cooldown_ring.trigger()

func reset_layer_switch_feedback() -> void:
	cooldown_ring.reset_feedback()

func show_message(key: StringName) -> void:
	if key in [&"ENTER_MEMORY",&"ENTER_PRESENT"]:
		message_label.text = ""
		message_time = 0
		return
	if key == &"CHECKPOINT_SAVED": return
	message_label.text = tr(key)
	message_time = 3.2
	message_label.modulate.a = 1

func set_transition(amount: float, denied: float) -> void:
	transition.color = Color(0.25,0.65,0.65,amount * 0.12)
	if denied > 0:
		transition.color = Color(0.8,0.3,0.15,denied * 0.025)
