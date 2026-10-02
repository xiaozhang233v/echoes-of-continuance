extends SceneTree
var failures: Array[String] = []
var checks := 0
var world: Node

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, label: String) -> void:
	checks += 1
	if not condition:
		failures.append(label)
		print("FAIL: " + label)

func frames(count: int) -> void:
	for i in count:
		await physics_frame

func run() -> void:
	if not ResourceLoader.exists("res://opening/opening.tscn"):
		check(false, "playable opening scene must exist")
		finish()
		return
	world = load("res://opening/opening.tscn").instantiate()
	world.testing = true
	root.add_child(world)
	await frames(10)
	await test_player_movement()
	finish()

func test_player_movement() -> void:
	var p = world.player
	var start: Vector2 = p.position
	Input.action_press("move_right")
	await frames(25)
	Input.action_release("move_right")
	await frames(10)
	check(p.position.x > start.x + 60, "right input moves player")
	check(absf(p.velocity.x) < 1.0, "release stops player")
	check(p.is_on_floor(), "player settles on floor")
	Input.action_press("jump")
	await frames(2)
	Input.action_release("jump")
	check(p.velocity.y < 0, "jump leaves floor")
	await frames(8)
	var before: float = p.velocity.y
	Input.action_press("jump")
	await frames(2)
	Input.action_release("jump")
	check(p.velocity.y > before, "air input cannot double jump")
	await frames(70)
	check(p.is_on_floor(), "landing resolves on floor")
	p.position = Vector2(40, 575)
	p.velocity = Vector2.ZERO
	Input.action_press("move_left")
	await frames(25)
	Input.action_release("move_left")
	print("Wall contact x=", p.position.x, "; player half-width=12"); check(p.position.x >= 11.9, "wall prevents leaving room")

func finish() -> void:
	if failures.is_empty():
		print("ALL CHECKS PASSED (%d)" % checks)
	else:
		print("FAILED %d/%d checks" % [failures.size(), checks])
	quit(0 if failures.is_empty() else 1)

