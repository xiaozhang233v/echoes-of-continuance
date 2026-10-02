extends CanvasLayer
signal new_game_requested
signal continue_requested
signal resume_requested
signal quit_requested
var root: Control
var status_label: Label
var layer_label: Label
var objective_label: Label
var defense_label: Label
var prompt_label: Label
var message_label: Label
var section_label: Label
var cooldown_bar: ProgressBar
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
const MUTED := Color("839b9f")
const CYAN := Color("84dcd4")
const AMBER := Color("e8b078")

func label_at(parent: Node, text: String, at: Vector2, size: Vector2, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.position = at
	label.size = size
	label.add_theme_font_size_override("font_size",font_size)
	label.add_theme_color_override("font_color",color)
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
	var top := ColorRect.new()
	top.color = Color(0.02,0.035,0.045,0.92)
	top.size = Vector2(1280,91)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(top)
	label_at(root,tr("HUD_BRAND"),Vector2(34,17),Vector2(390,20),13,MUTED)
	section_label = label_at(root,tr("HUD_CHAPTER"),Vector2(34,39),Vector2(520,36),25,PAPER)
	layer_label = label_at(root,tr("LAYER_PRESENT"),Vector2(887,21),Vector2(350,22),17,AMBER)
	layer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	status_label = label_at(root,tr("HUD_VITALS"),Vector2(840,53),Vector2(115,18),11,MUTED)
	for i in 5:
		var pip := ColorRect.new()
		pip.position = Vector2(952 + i * 20,57)
		pip.size = Vector2(14,5)
		pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(pip)
		health_pips.append(pip)
	cooldown_bar = ProgressBar.new()
	cooldown_bar.position = Vector2(1093,53)
	cooldown_bar.size = Vector2(151,10)
	cooldown_bar.show_percentage = false
	cooldown_bar.max_value = 1
	root.add_child(cooldown_bar)
	var fill := StyleBoxFlat.new()
	fill.bg_color = CYAN
	cooldown_bar.add_theme_stylebox_override("fill",fill)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color("203c42")
	cooldown_bar.add_theme_stylebox_override("background",bg)
	objective_label = label_at(root,"",Vector2(35,108),Vector2(720,25),15,PAPER)
	defense_label = label_at(root,"",Vector2(820,108),Vector2(424,25),13,MUTED)
	defense_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	prompt_label = label_at(root,"",Vector2(290,561),Vector2(700,40),19,PAPER)
	prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message_label = label_at(root,"",Vector2(210,616),Vector2(860,35),15,AMBER)
	message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label_at(root,tr("CONTROL_HINT"),Vector2(34,677),Vector2(1210,24),13,MUTED)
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
	if overlay.visible and modal_kind in ["log","pause"] and (event.is_action_pressed("pause") or event.is_action_pressed("interact")):
		resume_requested.emit()
		get_viewport().set_input_as_handled()

func _process(delta: float) -> void:
	if get_tree().paused: return
	message_time = maxf(0,message_time - delta)
	message_label.modulate.a = minf(1,message_time)

func set_status(health: int, layer_id: int, cooldown_ratio: float) -> void:
	layer_label.text = tr("LAYER_PRESENT" if layer_id == 0 else "LAYER_MEMORY")
	layer_label.add_theme_color_override("font_color",AMBER if layer_id == 0 else CYAN)
	for i in health_pips.size():
		health_pips[i].color = PAPER if i < health else Color("2a4046")
	cooldown_bar.value = 1.0 - clampf(cooldown_ratio,0,1)

func set_prompt(value: String) -> void:
	prompt_label.text = "[ E ]   " + value if not value.is_empty() else ""

func set_objective(key: String) -> void:
	objective_label.text = tr(key)

func show_message(key: StringName) -> void:
	message_label.text = tr(key)
	message_time = 3.2
	message_label.modulate.a = 1

func set_transition(amount: float, denied: float) -> void:
	transition.color = Color(0.25,0.65,0.65,amount * 0.12)
	if denied > 0:
		transition.color = Color(0.8,0.3,0.15,denied * 0.025)

func set_defense_status(dodge_cooldown: float, push_cooldown: float) -> void:
	var dodge := tr("READY") if dodge_cooldown <= 0 else "%.1fs" % dodge_cooldown
	var push := tr("READY") if push_cooldown <= 0 else "%.1fs" % push_cooldown
	defense_label.text = tr("DEFENSE_STATUS") % [dodge,push]
