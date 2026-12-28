extends Node
## Starts pages and levels and keeps the run. "-- --bot --level=0 --hero=0 --cards=6 --shots=DIR" lets the game play itself.

var game: Game
var run: Run
var cloud := Cloud.new()
var pages := Pages.new()
var hud: Hud
var _layer := CanvasLayer.new()
var _bot := {}
var _rng := RandomNumberGenerator.new()
var _voice := AudioStreamPlayer.new()


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		var pair := arg.trim_prefix("--").split("=")
		_bot[pair[0]] = pair[1] if pair.size() > 1 else ""
	if _bot.has("bot") or _bot.has("test"): Save.file = "user://test.dat" # the player's own save stays untouched
	Save.start()
	for node: Node in [cloud, _layer, pages, _voice]: add_child(node)
	pages.layer = 5
	pages.main = self
	if _bot.has("bot"):
		_play_alone()
		return
	if _bot.get("test", "") == "tap":
		_tap_through()
		return
	if _bot.has("test"):
		_show_pages(_bot.get("shots", "user://pages"))
		return
	if Save.data.name == "": pages.welcome()
	else:
		cloud.sync()
		go("home")


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		if Save.data: Save.write()
		if game and pages.page == "" and not _bot.has("bot"): _pause()
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST: back()


func sound(what: String) -> void:
	_voice.stream = load("res://assets/sfx/%s.ogg" % what)
	_voice.play()


# ------------------------------------------------------------------ pages

func go(page: String) -> void:
	if page.begins_with("unit:"): pages.unit(page.trim_prefix("unit:"))
	else: pages.call(page)


func back() -> void:
	if game:
		if pages.page != "shop": return
		if game.over: pages.gate_down()
		else: resume()
	elif pages.page == "cards": leave()
	elif pages.page != "home" and pages.page != "welcome": go("home")


func _pause() -> void:
	if game.over: return
	game.process_mode = Node.PROCESS_MODE_DISABLED
	pages.pause()


func resume() -> void:
	pages.clear()
	game.process_mode = Node.PROCESS_MODE_INHERIT


# ------------------------------------------------------------------ the run

func start_run(level: int) -> void:
	run = Run.new()
	run.level = level
	run.hero = Save.data.hero
	run.catch_up(_rng)
	_choose()


func start_challenge() -> void:
	run = Run.new()
	run.challenge = Save.challenge()
	run.challenge.step = 0
	run.level = run.challenge.levels[0]
	run.hero = Save.data.hero
	if run.twist() == "glass": run.hearts = 1
	_choose()


func _close() -> void:
	pages.clear()
	if is_instance_valid(hud): hud.queue_free()
	if is_instance_valid(game): game.queue_free()
	hud = null
	game = null


## Before every level the player picks one power. In the fight itself no window opens: gifts lie on the road (gifts.gd).
func _choose() -> void:
	_close()
	if run.twist() == "nolvl":
		_play()
		return
	var hand := Powers.deal(run, _rng)
	if _bot.has("bot"): _pick(hand[0])
	else: pages.cards(hand, _pick)


func _pick(card: String) -> void:
	run.take(card)
	run.veteran = false
	sound("reward")
	_play()


func _play() -> void:
	Isle.keep([])
	_close()
	game = Game.new()
	game.run = run
	add_child(game)
	hud = Hud.new()
	hud.game = game
	hud.wants.connect(func(what: String) -> void:
		if game.over: return
		if what == "pause": _pause()
		else:
			game.process_mode = Node.PROCESS_MODE_DISABLED
			go("shop"))
	_layer.add_child(hud)
	game.finished.connect(_finished)


func _finished(won: bool) -> void:
	if _bot.has("bot"): return
	Save.write()
	if won: _won()
	else: pages.gate_down()


func _won() -> void:
	var rules: Dictionary = Save.book.economy.levelClear
	var coins := int(rules.base + rules.perLevel * game.lis + rules.perStage * game.stage)
	Save.earn(coins)
	Save.track("levels")
	if run.twist() != "glass": run.hearts = mini(run.hearts + 1, Run.MAX_HEARTS)
	var stars := stars_won()
	if run.challenge.is_empty():
		Save.data.stars[run.level] = maxi(stars, Save.data.stars.get(run.level, 0))
		Save.data.furthest = maxi(Save.data.furthest, mini(run.level + 1, 119))
	Save.write()
	cloud.sync()
	pages.level_clear(stars, coins, int(game.time), _next)


func stars_won() -> int:
	if game.revived: return 1
	if game.lost_heart or (game.mode == Game.Mode.MARCH and game.hero.hp < game.hero.hp_max * 0.5): return 1
	return 3 if game.time <= Save.par(run.level) else 2


func _next() -> void:
	Save.data.since_ad += 1
	if Save.data.since_ad >= 2: _ad()
	if not run.challenge.is_empty():
		if run.challenge.step + 1 >= run.challenge.levels.size():
			end_challenge(true)
			return
		run.challenge.step += 1
		run.level = run.challenge.levels[run.challenge.step]
	elif run.level >= 119:
		pages.victory()
		return
	else: run.level += 1
	_choose()


func _ad() -> void:
	Save.data.since_ad = 0
	if not Save.data.no_ads: Market.break_ad()


## cost 0: paid with a video.
func revive(cost: int) -> void:
	if cost == 0: run.video_revives += 1
	elif Save.spend(cost): run.revives += 1
	else: return
	Save.write()
	pages.clear()
	game.revive()


func _end_run() -> void:
	if not run or not run.challenge.is_empty() or run.score == 0: return
	Save.add_run(run.score, run.level / 10 + 1)
	cloud.score(run.score, run.level / 10 + 1)
	run.score = 0 # counted


func end_challenge(won: bool) -> void:
	var result := Save.challenge_done(run.challenge.day, run.score)
	cloud.challenge_score(run.challenge.day, run.score)
	pages.challenge_result(won, result)


func retry() -> void:
	_end_run()
	_ad()
	start_run(run.level)


func leave(to := "home") -> void:
	_end_run()
	Save.write()
	_close()
	run = null
	go(to)


# ------------------------------------------------------------------ a run without a player, for tests

func _play_alone() -> void:
	Save.data.coins = int(_bot.get("coins", "0"))
	Save.data.name = "Bot"
	Save.data.tips.done = true
	Save.data.hero = int(_bot.get("hero", "0"))
	for u: Dictionary in Save.book.units:
		Save.data.units[u.id] = {}
		for s: Dictionary in u.stats: Save.data.units[u.id][s.id] = int(_bot.get("armory", "0"))
	_rng.seed = 3
	start_run(int(_bot.get("level", "0")))
	run.angels = int(_bot.get("angels", "0"))
	game.set_meta("bot", true)
	var bot := Bot.new()
	bot.game = game
	bot.folder = _bot.get("shots", "")
	bot.rich = _bot.has("rich")
	add_child(bot)


## "-- --test --lang=ar --shots=DIR": a picture of every page, with a player who is halfway through Stage 3.
func _show_pages(folder: String) -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	Save.data.merge({ coins = 3456, name = "Mira", furthest = 24, best = 18250, runs = [{ name = "Mira", score = 18250, stage = 3 }], units = { hero = { power = 6, fireRate = 5, speed = 5, blood = 5 } }, rewards = {}, challenge = {} }, true)
	for i in 24: Save.data.stars[i] = 1 + i % 3
	Words.use(_bot.get("lang", "en"))
	var snap := func(name: String) -> void:
		await get_tree().create_timer(1.3).timeout
		get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [folder, name])
	pages.welcome()
	await snap.call("00_welcome")
	for page: String in ["home", "armory", "unit:hero", "unit:angel", "shop", "rewards", "ranks", "settings", "challenge"]:
		go(page)
		await snap.call(page.replace(":", "_"))
	pages.levels(2)
	await snap.call("levels")
	start_run(2)
	await snap.call("x_cards")
	_pick("power")
	await snap.call("w_battle")
	game.process_mode = Node.PROCESS_MODE_DISABLED
	run.score = 4210
	pages.pause()
	await snap.call("x_pause")
	pages.level_clear(2, 55, 83, func() -> void: pass)
	await snap.call("x_clear")
	pages.gate_down()
	await snap.call("x_down")
	pages.victory()
	await snap.call("x_victory")
	go("shop")
	await snap.call("x_buy")
	run.challenge = { step = 1, levels = [1, 2, 3], day = "" }
	pages.challenge_result(true, { better = true, coins = 150, first = true, best = 4210 })
	await snap.call("x_challenge")
	get_tree().quit()


## "-- --test=tap": a new player's first minute, done with real touches from the welcome page to the pause menu.
func _tap_through() -> void:
	DirAccess.remove_absolute(Save.file)
	DirAccess.remove_absolute(Save.file + ".old")
	Save.start()
	var bad: Array[String] = []
	var check := func(what: String, good: bool) -> void:
		print("%s %s" % ["ok   " if good else "WRONG", what])
		if not good: bad.append(what)
	var press := func(at: Vector2, down: bool) -> void:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = at
		e.global_position = at
		get_viewport().push_input(e, true)
		await get_tree().process_frame
	var tap := func(at: Vector2) -> void:
		await press.call(at, true)
		await press.call(at, false)
		await get_tree().create_timer(0.4).timeout
		for i in 15: await get_tree().process_frame
	var button := func(text: String) -> Vector2:
		for b: Button in pages.find_children("*", "Button", true, false): if not b.is_queued_for_deletion() and b.is_visible_in_tree() and (b.text.begins_with(text) or b.name == text): return b.get_global_rect().get_center()
		return Vector2(-1, -1)
	pages.welcome()
	for i in 30: await get_tree().process_frame # the first pictures of a new window are slow
	await tap.call(button.call(Words.t("c.ob.start")))
	check.call("the first page leads to the map", pages.page == "home" and Save.data.name != "")
	await tap.call(button.call(Words.t("m.play.play")))
	check.call("PLAY offers three powers first", pages.page == "cards" and game == null)
	await tap.call(button.call("Card_0"))
	check.call("a power starts level 1", game != null and run.level == 0 and run.grade == 1)
	var from := game.hero.pos
	await press.call(Vector2(300, 800), true)
	var drag := InputEventMouseMotion.new()
	drag.position = Vector2(300, 700)
	drag.global_position = drag.position
	drag.relative = Vector2(0, -100)
	drag.button_mask = MOUSE_BUTTON_MASK_LEFT
	get_viewport().push_input(drag, true)
	await get_tree().create_timer(0.7).timeout
	check.call("a drag up moves the hero forward", game.hero.pos.z < from.z - 1.0)
	await press.call(Vector2(300, 700), false)
	Save.data.coins = 500
	await tap.call(hud.helper_rect(2).get_center())
	check.call("a wall is in the hand and the fight waits", game.helpers.hold and Save.data.coins == 500 - Helpers.price("wall"))
	await tap.call(Vector2(360, 620))
	await tap.call(hud.continue_rect().get_center())
	check.call("a tap puts it down, CONTINUE goes on", not game.helpers.hold and game.helpers.walls.size() == 1)
	await tap.call(hud.helper_rect(3).get_center())
	await tap.call(Vector2(360, 560))
	await tap.call(hud.continue_rect().get_center())
	check.call("a gun stands", game.helpers.guns.size() == 1)
	await tap.call(hud.helper_rect(4).get_center())
	check.call("an angel flies along", run.angels == 1)
	await tap.call(hud.pause_rect().get_center())
	check.call("pause", pages.page == "pause" and not game.can_process())
	await tap.call(button.call(Words.t("n.resume")))
	check.call("resume", pages.page == "" and game.can_process())
	await tap.call(hud.coins_rect().get_center())
	check.call("the purse opens the shop", pages.page == "shop")
	await tap.call(button.call("Sign_cross"))
	check.call("BACK returns to the fight", pages.page == "" and game.can_process())
	game.hurt_hero(100000.0)
	await get_tree().create_timer(3.0).timeout
	check.call("defeat shows the card", pages.page == "down")
	await tap.call(button.call(Words.t("m.go.useCoins")))
	check.call("coins bring the hero back", pages.page == "" and game.hero.hp > 0.0 and run.revives == 1)
	for foe in game.foes: foe.hp = 0.1
	game._finish(true)
	await get_tree().create_timer(5.5).timeout
	check.call("victory shows stars and opens level 2", pages.page == "clear" and Save.data.furthest == 1 and Save.data.stars[0] == 1)
	await tap.call(button.call(Words.t("n.continue")))
	check.call("CONTINUE offers the next powers", pages.page == "cards" and game == null)
	await tap.call(button.call("Card_1"))
	check.call("CONTINUE goes to level 2 with the angel", run.level == 1 and run.angels == 1 and game.mode == Game.Mode.DEFEND)
	print("taps: %s" % ("all good" if bad.is_empty() else "%d wrong" % bad.size()))
	get_tree().quit(bad.size())
