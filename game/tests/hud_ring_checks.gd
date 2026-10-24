extends "res://tests/action_checks.gd"

func run() -> void:
	await reset_world()
	var ring = world.hud.get("cooldown_ring")
	check(ring != null,"HUD has a visible ring for layer-switch feedback")
	if ring != null:
		check(ring.get("wave_progress") != null,"switch feedback includes an outward light wave")
		if ring.get("wave_progress") == null:
			print("HUD RING CHECKS FAILED")
			quit(1)
			return
		world.anchor_acquired = true
		world.player.position = Vector2(720,586)
		world.player.velocity = Vector2.ZERO
		await frames(4)
		check(world.try_switch_layer(),"a real successful switch drives HUD feedback")
		await frames(8)
		check(ring.pulse_scale > 1.03 and ring.pulse_scale < 1.2,"successful switch briefly expands the ring")
		check(ring.readiness > 0 and ring.readiness < 0.3,"ring shows the active gameplay cooldown rather than a separate timer")
		check(ring.wave_progress > 0 and ring.wave_progress < 1,"successful switch launches the expanding wave")
		world.pause_game()
		var paused_wave: float = ring.wave_progress
		var paused_scale: float = ring.pulse_scale
		var paused_readiness: float = ring.readiness
		await frames(15)
		check(is_equal_approx(ring.pulse_scale,paused_scale) and ring.readiness == paused_readiness and ring.wave_progress == paused_wave,"pause freezes both ring pulse and cooldown")
		world.resume_game()
		await frames(24)
		check(is_equal_approx(ring.pulse_scale,1.0),"ring contracts back to its normal radius")
		check(not world.try_switch_layer(),"switching again while cooling is rejected")
		await frames(8)
		check(is_equal_approx(ring.pulse_scale,1.0) and is_equal_approx(ring.wave_progress,1.0),"rejected switch does not produce a success pulse")
		await frames(40)
		check(is_equal_approx(ring.readiness,1.0),"ring is full when gameplay switching becomes ready")
		check(world.try_switch_layer(),"the next valid layer switch succeeds")
		await frames(8)
		check(ring.pulse_scale > 1.03,"each subsequent successful switch also pulses")
		world.restore_checkpoint()
		await frames(3)
		check(is_equal_approx(ring.pulse_scale,1.0) and is_equal_approx(ring.readiness,1.0) and is_equal_approx(ring.wave_progress,1.0),"checkpoint restoration clears stale pulse and cooldown feedback")
	print("HUD RING CHECKS PASSED (%d)" % checks if failures.is_empty() else "HUD RING CHECKS FAILED %d/%d" % [failures.size(),checks])
	quit(0 if failures.is_empty() else 1)
