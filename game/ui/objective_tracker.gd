extends Control
## Display-only task tracker. The world owns completion and stage progression.
const WIDTH := 216.0
const MAX_HEIGHT := 416.0
const GOLD := Color("f6d56e")

class Marker extends Control:
	var completion := 0.0:
		set(value):
			completion = value
			queue_redraw()
	var pulse := 0.0:
		set(value):
			pulse = value
			queue_redraw()
	func _draw() -> void:
		var center := Vector2(8,12)
		draw_arc(center,4.5,0,TAU,24,Color("f6d56e"),1.5,true)
		if completion > 0:
			draw_circle(center,4.5 * completion,Color("f6d56e"))
		if pulse > 0:
			draw_arc(center,4.5 + (1.0 - pulse) * 3,0,TAU,28,Color(0.96,0.84,0.43,pulse * 0.7),1.5,true)

class TaskRow extends HBoxContainer:
	var id: String
	var completed := false
	var marker: Marker
	var label: Label
	var feedback: Tween
	func _init(task: Dictionary) -> void:
		id = task.id
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_theme_constant_override("separation",6)
		marker = Marker.new()
		marker.custom_minimum_size = Vector2(16,24)
		marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(marker)
		label = Label.new()
		label.size = Vector2(174,24)
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.add_theme_font_size_override("font_size",16)
		label.add_theme_color_override("font_color",Color("f6d56e"))
		label.add_theme_color_override("font_outline_color",Color(0.01,0.018,0.02,0.96))
		label.add_theme_constant_override("outline_size",3)
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(label)
	func apply(task: Dictionary, waiting: bool, animate: bool) -> void:
		var just_completed: bool = task.done and not completed
		completed = task.done
		label.text = task.text
		var opacity := 0.46 if completed and waiting else 1.0
		if feedback and feedback.is_valid(): feedback.kill()
		if not animate:
			marker.completion = 1.0 if completed else 0.0
			marker.pulse = 0
			modulate.a = opacity
			return
		feedback = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_STOP).set_parallel(true)
		feedback.tween_property(marker,"completion",1.0 if completed else 0.0,0.18)
		feedback.tween_property(self,"modulate:a",opacity,0.24)
		if just_completed:
			marker.pulse = 1
		feedback.tween_property(marker,"pulse",0.0,0.45 if just_completed else 0.18)

var rows: Array[TaskRow] = []
var displayed: Dictionary = {}
var requested: Dictionary = {}
var scroll: ScrollContainer
var list: VBoxContainer
var title_label: Label
var toggle_button: Button
var collapsed := false
var transitioning := false
var phase_tween: Tween
var fold_tween: Tween
var expansion := 1.0:
	set(value):
		expansion = value
		_layout()
var content_alpha := 1.0:
	set(value):
		content_alpha = value
		_layout()
var slide_offset := 0.0:
	set(value):
		slide_offset = value
		_layout()

func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_label = Label.new()
	title_label.text = tr("TASK_TRACKER_TITLE")
	title_label.position = Vector2(12,5)
	title_label.add_theme_font_size_override("font_size",11)
	title_label.add_theme_color_override("font_color",Color("c7bb90"))
	title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(title_label)
	toggle_button = Button.new()
	toggle_button.focus_mode = Control.FOCUS_NONE
	toggle_button.add_theme_font_size_override("font_size",11)
	toggle_button.add_theme_color_override("font_color",GOLD)
	toggle_button.add_theme_stylebox_override("normal",StyleBoxEmpty.new())
	var hover := StyleBoxFlat.new()
	hover.bg_color = Color(0.96,0.84,0.43,0.13)
	toggle_button.add_theme_stylebox_override("hover",hover)
	toggle_button.add_theme_stylebox_override("pressed",hover)
	toggle_button.pressed.connect(toggle)
	add_child(toggle_button)
	scroll = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	add_child(scroll)
	var track := StyleBoxFlat.new()
	track.bg_color = Color(0,0,0,0.16)
	track.content_margin_left = 2
	track.content_margin_right = 2
	var grab := track.duplicate()
	grab.bg_color = Color(0.96,0.84,0.43,0.45)
	scroll.get_v_scroll_bar().add_theme_stylebox_override("scroll",track)
	for state in ["grabber","grabber_highlight","grabber_pressed"]:
		scroll.get_v_scroll_bar().add_theme_stylebox_override(state,grab)
	list = VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation",10)
	list.minimum_size_changed.connect(_layout,CONNECT_DEFERRED)
	scroll.add_child(list)
	_layout()
	hide()

func labels() -> Array[Label]:
	var result: Array[Label] = []
	for row in rows: result.append(row.label)
	return result

func _layout() -> void:
	if not is_instance_valid(list): return
	var height := clampf(list.get_combined_minimum_size().y + 44,68,MAX_HEIGHT)
	size = Vector2(WIDTH,lerpf(28,height,expansion))
	scroll.position = Vector2(10 + slide_offset,34)
	scroll.size = Vector2(WIDTH - 20,maxf(0,height - 44))
	scroll.visible = expansion > 0.001
	scroll.modulate.a = expansion * content_alpha
	toggle_button.text = "T  +" if collapsed else "T  -"
	toggle_button.tooltip_text = tr("TASK_SHOW" if collapsed else "TASK_HIDE")
	toggle_button.position = Vector2(size.x - 45,3)
	toggle_button.size = Vector2(39,22)
	queue_redraw()

func _draw() -> void:
	var w := size.x
	var h := size.y
	var outline := PackedVector2Array([Vector2(0,0),Vector2(w - 7,0),Vector2(w,7),Vector2(w,h - 7),Vector2(w - 7,h),Vector2(0,h),Vector2(0,0)])
	draw_colored_polygon(outline,Color(0.008,0.014,0.017,0.42))
	draw_polyline(outline.slice(0,outline.size() - 1),Color(0.78,0.71,0.45,0.26),1,true)
	if expansion > 0.1:
		draw_line(Vector2(10,28),Vector2(w - 10,28),Color(0.96,0.84,0.43,0.13 * expansion),1)

func set_state(state: Dictionary, immediate: bool = false) -> void:
	if not immediate and requested == state: return
	requested = state.duplicate(true)
	if immediate or displayed.is_empty() or collapsed:
		_cancel_transition()
		_render_requested(false)
		return
	if transitioning:
		# A reversed valve or reset must not let an obsolete success animation finish.
		if requested.id == displayed.id or requested.rank < displayed.rank:
			_cancel_transition()
			_render_requested(false)
		return
	_apply_requested()

func _apply_requested() -> void:
	if requested == displayed: return
	if requested.id == displayed.id:
		_render_requested(true)
	elif requested.rank > displayed.rank:
		_advance()
	else:
		_render_requested(false)

func _render_requested(animate: bool) -> void:
	var ids: Array = requested.tasks.map(func(task): return task.id)
	if ids != rows.map(func(row): return row.id):
		for row in rows:
			list.remove_child(row)
			row.queue_free()
		rows.clear()
		for task in requested.tasks:
			var row := TaskRow.new(task)
			list.add_child(row)
			rows.append(row)
		scroll.scroll_vertical = 0
		animate = false
	var waiting: bool = requested.tasks.any(func(task): return not task.done)
	for i in rows.size(): rows[i].apply(requested.tasks[i],waiting,animate)
	displayed = requested.duplicate(true)
	visible = not rows.is_empty()
	_layout.call_deferred()

func _advance() -> void:
	transitioning = true
	for row in rows:
		row.apply({"text":row.label.text,"done":true},false,true)
	phase_tween = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_STOP)
	phase_tween.tween_interval(0.28)
	phase_tween.tween_property(self,"content_alpha",0.0,0.16)
	phase_tween.parallel().tween_property(self,"slide_offset",-8.0,0.16)
	phase_tween.tween_callback(_swap_pending)
	phase_tween.tween_property(self,"content_alpha",1.0,0.24)
	phase_tween.parallel().tween_property(self,"slide_offset",0.0,0.24).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	phase_tween.tween_callback(_finish_transition)

func _swap_pending() -> void:
	_render_requested(false)
	slide_offset = 8

func _finish_transition() -> void:
	transitioning = false
	phase_tween = null
	_apply_requested()

func _cancel_transition() -> void:
	if phase_tween and phase_tween.is_valid(): phase_tween.kill()
	phase_tween = null
	transitioning = false
	content_alpha = 1
	slide_offset = 0

func toggle() -> void:
	if get_tree().paused: return
	collapsed = not collapsed
	_cancel_transition()
	if not requested.is_empty(): _render_requested(false)
	if fold_tween and fold_tween.is_valid(): fold_tween.kill()
	fold_tween = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_STOP)
	fold_tween.tween_property(self,"expansion",0.0 if collapsed else 1.0,0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
