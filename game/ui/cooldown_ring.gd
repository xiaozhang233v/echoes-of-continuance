extends Control
## Render-only feedback driven by the existing layer cooldown and successful switch signal.
var readiness := 1.0:
	set(value):
		readiness = clampf(value,0,1)
		queue_redraw()
var pulse_scale := 1.0:
	set(value):
		pulse_scale = value
		queue_redraw()
var wave_progress := 1.0:
	set(value):
		wave_progress = value
		queue_redraw()
var pulse_tween: Tween
const CYAN := Color("84dcd4")

func trigger() -> void:
	reset_feedback()
	readiness = 0
	wave_progress = 0
	pulse_tween = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_STOP).set_parallel(true)
	pulse_tween.tween_property(self,"pulse_scale",1.12,0.11).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	pulse_tween.tween_property(self,"pulse_scale",1.0,0.24).from(1.12).set_delay(0.11).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	pulse_tween.tween_property(self,"wave_progress",1.0,0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func reset_feedback() -> void:
	if pulse_tween and pulse_tween.is_valid(): pulse_tween.kill()
	pulse_scale = 1.0
	readiness = 1.0
	wave_progress = 1.0

func _draw() -> void:
	var center := size * 0.5
	var radius := 20.0 * pulse_scale
	if wave_progress < 1.0:
		var wave_radius := lerpf(22.0,46.0,wave_progress)
		var fade := 1.0 - wave_progress
		draw_arc(center,wave_radius,0,TAU,96,Color(CYAN,fade * 0.10),10,true)
		draw_arc(center,wave_radius,0,TAU,96,Color(CYAN,fade * 0.22),5,true)
		draw_arc(center,wave_radius,0,TAU,96,Color(CYAN,fade * 0.80),1.5,true)
	draw_arc(center,radius,0,TAU,80,Color(0.015,0.025,0.03,0.92),8,true)
	draw_arc(center,radius,0,TAU,80,Color("37545b"),6,true)
	if readiness > 0:
		draw_arc(center,radius,-PI / 2,-PI / 2 + TAU * readiness,maxi(2,ceili(80 * readiness)),CYAN,5,true)
	# Miniature of the Echo Anchor on the workbench: metal ring and luminous square core.
	draw_circle(center,12,Color(0.015,0.025,0.03,0.72))
	draw_arc(center,10,0,TAU,40,Color("b89772"),2.5,true)
	draw_arc(center,7,-PI * 0.8,PI * 0.6,28,Color(CYAN,0.85),1.5,true)
	draw_rect(Rect2(center - Vector2(2.5,2.5),Vector2(5,5)),Color("d5eee2"))
	for side in [-1,1]:
		draw_line(center + Vector2(side * 9,0),center + Vector2(side * 13,0),Color("b89772"),2,true)
