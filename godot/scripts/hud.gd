class_name Hud
extends Control
## Everything drawn over the battle: bars, numbers, hearts, the row of helpers, the thumb stick. Reads the thumb.

signal wants(what: String) ## pause, shop

var game: Game
var _cheered := false
var lesson := "" ## the tip a new player sees now
var _finger := false
var _carry := false ## the thumb moves a wall or gun
var _to := Vector2.ZERO
var _moved := 0.0
var _time := 0.0
var _frames := {}
var _top := 0.0 ## height of the phone's camera notch


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	var window := DisplayServer.window_get_size()
	if OS.has_feature("mobile") and window.y > 0: _top = DisplayServer.get_display_safe_area().position.y * size.y / window.y
	if game.run.level == 0 and not Save.data.tips.has("done") and game.run.challenge.is_empty(): lesson = "drag"


func special_spot() -> Vector2:
	return Vector2(size.x - 92, size.y - 262)


func helper_rect(i: int) -> Rect2:
	var wide := (size.x - 24.0 - 4 * 10.0) / 5.0
	return Rect2(12.0 + i * (wide + 10.0), size.y - 150.0, wide, 128.0)


func pause_rect() -> Rect2:
	return Rect2(size.x - 82, _top + 14, 68, 68)


func coins_rect() -> Rect2:
	return Rect2(14, _top + 58, 190, 46)


func continue_rect() -> Rect2:
	return Rect2(size.x * 0.5 - 170, size.y - 262, 340, 84)


func skip_rect() -> Rect2:
	return Rect2(14, _top + 122, 190, 50)


## A touch on a button: true when it was one.
func _press(at: Vector2) -> bool:
	if pause_rect().grow(8).has_point(at):
		wants.emit("pause")
		return true
	if coins_rect().has_point(at):
		wants.emit("shop")
		return true
	if lesson != "" and skip_rect().has_point(at):
		_learned("done")
		return true
	for i in Helpers.KINDS.size():
		if not helper_rect(i).has_point(at): continue
		match game.helpers.buy(Helpers.KINDS[i]):
			"poor": wants.emit("shop")
			"busy": if game.run.twist() == "bombs": game.say(Words.t("dc.locked"))
			_: if lesson == "helper": _learned("done")
		return true
	if game.helpers.hold:
		if game.helpers.placing.is_empty() and continue_rect().has_point(at):
			game.helpers.hold = false
			game.sound("click")
			return true
		return false
	if at.distance_to(special_spot()) < 82.0:
		game.special()
		return true
	return false


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			if _press(event.position): return
			_to = event.position
			_carry = not game.helpers.placing.is_empty()
			_finger = not game.helpers.hold
			if _carry: _carry_to(event.position)
		else:
			if _carry: game.helpers.drop()
			_carry = false
			_finger = false
	elif event is InputEventMouseMotion:
		if _carry: _carry_to(event.position)
		elif _finger:
			_moved += event.relative.length()
			_to = event.position


## The hero runs to the place under the thumb, a little above it so that the thumb does not hide him.
func _pull() -> Vector2:
	var to := _ground(_to - Vector2(0, 90)) - game.hero.pos
	return Vector2(to.x, to.z) / 0.7


func _ground(at: Vector2) -> Vector3:
	var from := game.camera.project_ray_origin(at)
	var way := game.camera.project_ray_normal(at)
	var flat := from + way * ((game.lift(game.hero.pos).y - from.y) / minf(way.y, -0.01))
	return Vector3(flat.x, 0, flat.z)


## The wall stands a little above the thumb, so the thumb does not hide it.
func _carry_to(at: Vector2) -> void:
	game.helpers.move_to(_ground(at - Vector2(0, 70)))


## A second finger is not a mouse: let it reach the buttons while the first one steers.
func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed and event.index > 0 and game.can_process(): _press(event.position)
	if event.is_action_pressed("ui_select") and game.can_process(): game.special()


func _process(delta: float) -> void:
	_time += delta
	var keys := Vector2(
		float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) - float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)),
		float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)) - float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)))
	if not game.has_meta("bot"):
		var pull := _pull() if _finger else Vector2.ZERO
		game.stick = keys.normalized() if keys != Vector2.ZERO else pull if pull.length() > 0.15 else Vector2.ZERO
		if keys != Vector2.ZERO: _moved += 300.0 * delta
	if lesson != "" and game.can_process(): _teach()
	if game.won and not _cheered:
		_cheered = true
		add_child(Triumph.new(Words.t("bz.defeated" if game.boss and game.boss.boss == "final" else "g.levelClear"), Words.t("n.open") if game.mode == Game.Mode.MARCH else Words.t("m.lc.cheer1")))
	queue_redraw()


# ------------------------------------------------------------------ tips for new players

func _learned(next: String) -> void:
	lesson = "" if next == "done" else next
	if next == "done":
		Save.data.tips.done = true
		Save.write()


func _teach() -> void:
	match lesson:
		"drag": if _moved > 250.0: _learned("shoot")
		"shoot": if game.run.kills >= 2: _learned("gate" if game.mode == Game.Mode.DEFEND else "gift")
		"gate": if game.run.kills >= 5: _learned("gift")
		"gift":
			if game.run.kills < 5: return
			var short := Helpers.price("bomb") - int(Save.data.coins)
			if short > 0:
				game.pay(short)
				game.say(Words.t("tu.gift"), Words.t("tu.giftSub", { n = short }))
			_learned("helper")


# ------------------------------------------------------------------ drawing

func _pill(box: Rect2, color: Color, edge := 0, edge_color := Color.WHITE, round_by := -1) -> void:
	var s := Look.box(color, round_by if round_by >= 0 else int(box.size.y * 0.5), edge, edge_color)
	s.corner_detail = 6
	draw_style_box(s, box)


## Frames are drawn in every picture, so each is made only once.
func _frame(what: String, color: Color, round_by: int, rim: float, metal := Carved.RIM) -> Carved:
	if not _frames.has(what):
		_frames[what] = Look.carved(color, round_by, rim, metal)
		_frames[what].gloss = 0.14
	return _frames[what]


func _bar(at: Vector2, wide: float, tall: float, part: float, color: Color) -> void:
	_pill(Rect2(at - Vector2(3, 3), Vector2(wide + 6, tall + 6)), Color(Carved.NIGHT, 0.88))
	if part <= 0.0: return
	var full := maxf(wide * minf(part, 1.0), tall)
	_pill(Rect2(at, Vector2(full, tall)), color)
	_pill(Rect2(at + Vector2(tall * 0.3, tall * 0.14), Vector2(full - tall * 0.6, tall * 0.32)), Color(1, 1, 1, 0.35))


## Centered on at.x; shrinks to fit within the given width.
func _text(at: Vector2, text: String, big: int, color: Color, within := 690.0) -> void:
	var font := Look.title()
	var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, big).x
	if wide > within:
		big = int(big * within / wide)
		wide = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, big).x
	at.x -= wide * 0.5
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, big, maxi(big / 4, 6), Color(Carved.NIGHT, color.a))
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, big, color)


func _heart(at: Vector2, big: float, color: Color) -> void:
	var points := PackedVector2Array()
	for i in 24:
		var a := TAU * i / 24.0
		points.append(at + Vector2(16.0 * pow(sin(a), 3.0), -(13.0 * cos(a) - 5.0 * cos(2.0 * a) - 2.0 * cos(3.0 * a) - cos(4.0 * a))) * big / 16.0)
	draw_colored_polygon(points, color)
	points.append(points[0])
	draw_polyline(points, Color.WHITE if color.a == 1.0 else Color(1, 1, 1, 0.45), 2.5, true)
	if color.a == 1.0: draw_circle(at + Vector2(-0.42, -0.36) * big, big * 0.2, Color(1, 1, 1, 0.75), true, -1, true)


func _draw() -> void:
	if _cheered: return # the victory has the screen for itself
	var cam := game.camera
	for foe in game.foes:
		if foe.dead > 0.0 or foe.boss or foe.hp >= foe.hp_max or not foe.body.visible: continue
		var at := cam.unproject_position(foe.body.position + Vector3(0, 2.05 * foe.body.size, 0))
		_bar(at - Vector2(28, 0), 56, 7, foe.hp / foe.hp_max, Color(1.0, 0.6, 0.15) if foe.elite else Color(0.95, 0.25, 0.3))
	for one: Dictionary in game.helpers.walls + game.helpers.guns:
		if one.hp < one.hp_max: _bar(cam.unproject_position(game.lift(one.at) + Vector3(0, 1.8, 0)) - Vector2(28, 0), 56, 7, one.hp / one.hp_max, Color("c8a06a"))
	if game.hero.dead == 0.0:
		var part := game.hero.hp / game.hero.hp_max
		_bar(cam.unproject_position(game.lift(game.hero.pos) + Vector3(0, 2.35, 0)) - Vector2(42, 0), 84, 11, part, Color(0.3, 0.9, 0.4) if part > 0.35 else Color(1.0, 0.3, 0.25))
	for f in game.floaters:
		var up: float = f.time
		_text(cam.unproject_position(f.at + Vector3(0, up * 1.3, 0)), f.text, 40 if f.big else 27, Color(f.color, 1.0 - maxf(up - 0.4, 0.0) * 2.5))
	_draw_top()
	_draw_middle()
	_draw_bottom()


func _draw_top() -> void:
	var mid := size.x * 0.5
	var run := game.run
	_text(Vector2(100, _top + 46), Look.number(run.score), 38, Look.GOLD, 170)
	var purse := coins_rect()
	draw_style_box(_frame("purse", Color("0f3a68"), 20, 3.0), purse)
	draw_texture_rect(Look.icon("coin"), Rect2(purse.position + Vector2(6, 4), Vector2(38, 38)), false)
	_text(purse.position + Vector2(94, 33), Look.number(Save.data.coins), 26, Color.WHITE, 90)
	draw_circle(purse.position + Vector2(168, 23), 18, Look.GREEN, true, -1, true)
	draw_rect(Rect2(purse.position + Vector2(159, 20), Vector2(18, 6)), Color.WHITE)
	draw_rect(Rect2(purse.position + Vector2(165, 14), Vector2(6, 18)), Color.WHITE)

	var head := Words.t("m.hud.where", { s = game.stage + 1, l = game.lis + 1, n = 10 })
	if not run.challenge.is_empty(): head = Words.t("dc.levelOf", { i = run.challenge.step + 1, n = run.challenge.levels.size() })
	_text(Vector2(mid, _top + 40), head, 28, Color.WHITE, 270)
	_text(Vector2(mid, _top + 68), Words.t(Save.book.levels[run.level].name), 21, Color("bfe4ff"), 270)
	_bar(Vector2(mid - 130, _top + 82), 260, 10, game.progress, Look.GOLD)
	if game.mode == Game.Mode.DEFEND and game.wave >= 0: _text(Vector2(mid, _top + 120), Words.t("m.hud.wave", { a = game.wave + 1, b = game.waves.size() }), 21, Color.WHITE)

	var stop := pause_rect()
	draw_style_box(_frame("stop", Look.STEEL, 20, 4.0), stop)
	for x: float in [21.0, 37.0]: _pill(Rect2(stop.position + Vector2(x, 20), Vector2(10, 28)), Color.WHITE, 0, Color.WHITE, 5)
	var hearts := 1 if run.twist() == "glass" else Run.MAX_HEARTS
	for i in hearts:
		var full := i < run.hearts
		_heart(Vector2(size.x - 34 - (hearts - 1 - i) * 38, _top + 110), 15.0, Color("ff4a6a") if full else Color(0.25, 0.2, 0.35, 0.8))


func _draw_middle() -> void:
	var mid := size.x * 0.5
	var boss := game.boss
	if boss and boss.awake and boss.dead == 0.0:
		_text(Vector2(mid, _top + 186), game.boss_name(), 28, Color(1.0, 0.6, 0.9))
		_bar(Vector2(mid - 210, _top + 198), 420, 20, boss.hp / boss.hp_max, Color(0.85, 0.15, 0.6))
	if game.message_time > 0.0 and not game.helpers.hold:
		var show := minf(game.message_time * 2.0, 1.0)
		_text(Vector2(mid, size.y * 0.3), game.message, 50, Color(1.0, 0.9, 0.5, show))
		if game.message_sub: _text(Vector2(mid, size.y * 0.3 + 42), game.message_sub, 27, Color(1, 1, 1, show))
	var powers := game.powers
	var line := _top + 252.0
	if powers.fever > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(1.0, 0.6, 0.1, 0.07 + 0.03 * sin(_time * 9.0)))
		_text(Vector2(mid, line), Words.t("g.feverTimer", { n = ceili(powers.fever) }), 34, Color(1.0, 0.65, 0.2))
		line += 36
	elif powers.chain >= 3:
		_text(Vector2(mid, line), "%s ×%d" % [Words.t("m.hud.combo"), powers.chain], 30, Look.GOLD)
		line += 36
	if powers.gift_left > 0.0:
		_text(Vector2(mid, line), Words.t("m.hud.magic").replace("{x}", "×" + str(powers.gift_rate)).replace("{s}", str(ceili(powers.gift_left))), 24, Color("9ae6ff"))
		line += 30
	if game.helpers.shield_left > 0.0: _text(Vector2(mid, line), Words.t("m.hud.shield", { s = ceili(game.helpers.shield_left) }).replace("🛡 ", ""), 24, Color("7fd8ff"))
	if _finger:
		draw_circle(_to, 58, Color(1, 1, 1, 0.12))
		draw_arc(_to, 58, 0, TAU, 40, Color(1, 1, 1, 0.4), 3.0, true)


func _draw_bottom() -> void:
	var mid := size.x * 0.5
	var run := game.run
	if run.twist() != "nolvl":
		_bar(Vector2(46, size.y - 172), size.x - 66, 12, run.xp / run.need(), Color("6fb0ff"))
		draw_circle(Vector2(32, size.y - 166), 24, Color.WHITE, true, -1, true)
		draw_circle(Vector2(32, size.y - 166), 21, Look.STEEL, true, -1, true)
		var gift := Vector2(32, size.y - 166) # a full bar sends a gift
		draw_rect(Rect2(gift + Vector2(-11, -5), Vector2(22, 16)), Color("ff4a6a"))
		draw_rect(Rect2(gift + Vector2(-13, -10), Vector2(26, 6)), Color("ff7a90"))
		draw_rect(Rect2(gift + Vector2(-3, -10), Vector2(6, 21)), Look.GOLD)
		for side: float in [-1.0, 1.0]: draw_arc(gift + Vector2(side * 5, -14), 4.5, 0, TAU, 14, Look.GOLD, 3.0, true)
	var point := game.helpers.hint() if lesson != "helper" else "bomb"
	for i in Helpers.KINDS.size(): _draw_helper(Helpers.KINDS[i], helper_rect(i), point)
	if game.helpers.hold:
		if game.helpers.placing.is_empty():
			draw_style_box(_frame("go", Look.GREEN, 24, 5.0), continue_rect())
			_text(continue_rect().get_center() + Vector2(0, 14), Words.t("n.continue"), 40, Color.WHITE, 300)
			_text(Vector2(mid, size.y * 0.3), Words.t("m.place.hint"), 28, Color.WHITE)
		else: _text(Vector2(mid, size.y * 0.3), Words.t("g.dragToPlace"), 46, Look.GOLD)
	else: _draw_special()
	if lesson in ["drag", "shoot", "gate", "helper"]:
		var key := { drag = "tu.drag", shoot = "tu.shoot", gate = "tu.gate", helper = "tu.helper" }[lesson] as String
		var sub := { drag = "n.moveHint", shoot = "n.shootHint", gate = "tu.gateSub", helper = "tu.helperSub" }[lesson] as String
		var y := size.y - 340.0
		draw_style_box(_frame("tip", Look.PANEL, 24, 4.0), Rect2(24, y - 52, size.x - 230, 104))
		_text(Vector2(24 + (size.x - 230) * 0.5, y - 6), Words.t(key), 30, Look.GOLD, size.x - 260)
		_text(Vector2(24 + (size.x - 230) * 0.5, y + 32), Words.t(sub), 23, Color.WHITE, size.x - 260)
		draw_style_box(_frame("skip", Color("0f3a68"), 18, 3.0), skip_rect())
		_text(skip_rect().get_center() + Vector2(0, 8), Words.t("tu.skip"), 22, Color.WHITE, 170)
		if lesson == "drag": draw_circle(Vector2(mid + 110 * sin(_time * 2.2), size.y - 460), 30, Color(1, 1, 1, 0.6))


func _draw_helper(kind: String, box: Rect2, point: String) -> void:
	var cost := Helpers.price(kind)
	var can: bool = Save.data.coins >= cost and (game.run.twist() != "bombs" or kind == "bomb")
	var edge: Color = Color(Save.unit(kind).color) if can else Color("7f93a6")
	if kind == point:
		var pulse := 6.0 + 4.0 * sin(_time * 8.0)
		draw_style_box(Look.box(Color(1.0, 0.85, 0.3, 0.45), 26), box.grow(pulse))
		_text(Vector2(box.get_center().x, box.position.y - 12), Words.t("m.hud.tap"), 26, Look.GOLD, 120)
	draw_style_box(_frame(kind + str(can), Look.PANEL if can else Color("2c4a66"), 20, 4.0, edge), box)
	var big := minf(box.size.x - 26, 84.0)
	draw_texture_rect(Look.icon(kind), Rect2(box.position + Vector2((box.size.x - big) * 0.5, 6), Vector2(big, big)), false, Color.WHITE if can else Color(1, 1, 1, 0.55))
	draw_texture_rect(Look.icon("coin"), Rect2(box.position + Vector2(box.size.x * 0.5 - 40, 92), Vector2(28, 28)), false)
	_text(box.position + Vector2(box.size.x * 0.5 + 16, 116), str(cost), 26, Color.WHITE if can else Color("ffb3bd"), 60)
	if not can:
		draw_circle(box.position + Vector2(box.size.x - 8, 8), 15, Look.RED, true, -1, true)
		draw_rect(Rect2(box.position + Vector2(box.size.x - 16, 5.5), Vector2(16, 5)), Color.WHITE)
		draw_rect(Rect2(box.position + Vector2(box.size.x - 10.5, 0), Vector2(5, 16)), Color.WHITE)


func _draw_special() -> void:
	var spot := special_spot()
	var h := Game.HEROES[game.hero_index]
	var ready := game.special_left <= 0.0
	if ready: SkyBack.glow(self, spot, Vector2(110, 110), Color(h.glow, 0.5 + 0.25 * sin(_time * 5.0)))
	draw_circle(spot, 74, Carved.NIGHT, true, -1, true)
	draw_circle(spot, 71, Carved.RIM, true, -1, true)
	draw_circle(spot, 65, Carved.NIGHT, true, -1, true)
	draw_circle(spot, 63, h.glow.darkened(0.15) if ready else h.glow.lerp(Color("17406e"), 0.75), true, -1, true)
	draw_circle(spot + Vector2(0, -26), 34, Color(1, 1, 1, 0.16), true, -1, true)
	if not ready: draw_arc(spot, 58, -PI / 2.0, -PI / 2.0 + TAU * (1.0 - game.special_left / h.wait), 40, Color(h.glow.lightened(0.5)), 9, true)
	var words := Words.t("n.hero%d.s" % game.hero_index).split(" ")
	for i in words.size(): _text(spot + Vector2(0, 10 + (i - (words.size() - 1) * 0.5) * 28), words[i], 25, Color.WHITE, 112)
