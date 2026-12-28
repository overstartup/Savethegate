extends SceneTree
## Checks the rules without a window: GODOT --headless --path . --script tools/check.gd

var _bad := 0


func _expect(what: String, got: Variant, want: Variant) -> void:
	if got == want: return
	_bad += 1
	printerr("WRONG %s: got %s, want %s" % [what, got, want])


func _init() -> void:
	Save.file = "user://check.dat"
	for name: String in [Save.file, Save.file + ".old"]: if FileAccess.file_exists(name): DirAccess.remove_absolute(name)
	Save.start()
	# the same daily challenge as in the old game
	for day: Array in [["2026-12-27", "glass", [11, 12, 13]], ["2026-12-28", "speed", [0, 1, 2]], ["2027-01-05", "glass", [21, 22, 23]]]:
		var c := Save.challenge(day[0])
		_expect(day[0], [c.twist, c.levels], [day[1], day[2]])
	_expect("first try pays", Save.challenge_done("2026-12-28", 100).coins, 150)
	_expect("worse try pays nothing", Save.challenge_done("2026-12-28", 90).coins, 0)
	_expect("better try pays", Save.challenge_done("2026-12-28", 110).coins, 50)
	# Armory: pay, never below zero, cap at the rank
	Save.data.coins = 0
	var hero := Save.unit("hero")
	_expect("no coins", Save.buy_stat("hero", hero.stats[0]), "poor")
	Save.data.coins = 1 << 30
	for i in 5: _expect("buy %d" % i, Save.buy_stat("hero", hero.stats[0]), "")
	_expect("cap", Save.buy_stat("hero", hero.stats[0]), "capped")
	_expect("rank 1", Save.rank("hero"), 1)
	for s: Dictionary in hero.stats: while Save.buy_stat("hero", s) == "": pass
	_expect("costs rise", Save.cost(hero.stats[0], 3) > Save.cost(hero.stats[0], 0), true)
	_expect("spent", Save.data.coins < 1 << 30, true)
	# stars and chest
	for i in 3: Save.data.stars[i] = 3
	_expect("9 stars", Save.open_chest(), 0)
	Save.data.stars[3] = 1
	_expect("10 stars", Save.open_chest(), 150)
	_expect("only once", Save.open_chest(), 0)
	# free rewards pay once
	_expect("login", Save.claim_login() > 0, true)
	_expect("login twice", Save.claim_login(), 0)
	_expect("gift", Save.claim_gift() > 0, true)
	_expect("gift twice", Save.claim_gift(), 0)
	while Save.video_watched() > 0: pass
	_expect("videos used up", Save.videos().left, 0)
	var m: Dictionary = Save.missions()[0]
	_expect("mission too early", Save.claim_mission(m), 0)
	for i in m.goal: Save.track(m.key)
	_expect("mission", Save.claim_mission(m) > 0, true)
	_expect("mission twice", Save.claim_mission(m), 0)
	# enemies surround the hero: two from the same side end up opposite each other, four a quarter apart
	var two := Wits.places([0.1, 0.3])
	_expect("two sides", is_equal_approx(absf(angle_difference(two[0], two[1])), PI), true)
	var four := Wits.places([-3.0, 0.0, 0.1, 0.2])
	for i in 4: _expect("four sides %d" % i, is_equal_approx(absf(angle_difference(four[i], four[(i + 1) % 4])), PI / 2.0), true)
	# nobody in a flock stands in another
	for shape: String in Wits.SHAPES:
		var flock := Wits.slots(shape, 8)
		for i in 8: for j in i: _expect("%s %d %d" % [shape, i, j], flock[i].distance_to(flock[j]) > 0.9, true)
	# what is saved comes back, also from the older copy
	var coins: int = Save.data.coins
	Save.write()
	Save.start()
	_expect("saved", Save.data.coins, coins)
	DirAccess.remove_absolute(Save.file)
	Save.start()
	_expect("older copy", Save.data.coins > 0, true)
	print("rules: %s" % ("all good" if _bad == 0 else "%d wrong" % _bad))
	quit(_bad)
