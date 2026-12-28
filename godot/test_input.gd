extends SceneTree
# Real clicks and drags through the window's input: menu button, stick, special, result page, play again.
var main: Node
func _tap(at: Vector2, down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = down
	e.position = at
	e.global_position = at
	root.push_input(e, true)
func _drag(at: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = at
	e.global_position = at
	e.button_mask = MOUSE_BUTTON_MASK_LEFT
	root.push_input(e, true)
func _press(text: String) -> void:
	for b: Button in root.find_children("*", "Button", true, false):
		if b.text.begins_with(text) and not b.is_queued_for_deletion():
			var at := b.get_global_rect().get_center()
			_tap(at, true)
			await create_timer(0.1).timeout
			_tap(at, false)
			await create_timer(0.4).timeout
			return
	print("FAIL no button ", text)
func _check(name: String, ok: bool) -> void: print("ok   " if ok else "FAIL ", name)
func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await create_timer(0.5).timeout
	await _press(">")
	_check("next hero", main.hero == 1)
	await _press("March")
	var g: Game = main.game
	_check("march starts", g.mode == Game.Mode.MARCH and g.hero_index == 1)
	_tap(Vector2(300, 900), true)
	_drag(Vector2(300, 800))
	await create_timer(1.0).timeout
	_check("drag up runs forward", g.hero.pos.z < -4.0)
	_tap(Vector2(300, 800), false)
	await create_timer(0.5).timeout
	_check("release stops", g.hero.speed_now.length() < 0.1)
	var spot: Vector2 = root.find_children("*", "Hud", true, false).size() * Vector2.ZERO
	for c in main.get_children():
		if c is CanvasLayer: for h in c.get_children():
			if h is Hud: spot = h._button()
	_tap(spot, true)
	_tap(spot, false)
	await create_timer(0.1).timeout
	_check("special button", g.special_left > 0.0)
	for u in g._camps[0].units: g._hit(u, 999, Vector3.ZERO)
	await create_timer(0.3).timeout
	_check("cards pause the game", g.process_mode == Node.PROCESS_MODE_DISABLED)
	var before := [g.more_damage, g.more_haste, g.more_shots, g.more_special, g.more_speed, g.hero.hp]
	for b: Button in root.find_children("*", "Button", true, false):
		if not b.is_queued_for_deletion() and not b.text.begins_with("Healing"):
			await _press(b.text)
			break
	_check("card gives its power and goes on", g.process_mode == Node.PROCESS_MODE_INHERIT and before != [g.more_damage, g.more_haste, g.more_shots, g.more_special, g.more_speed, g.hero.hp])
	g._hurt_hero(9999)
	await create_timer(3.2).timeout
	await _press("Play again")
	_check("play again", main.game != g and main.game.hero.hp > 0.0)
	quit()
