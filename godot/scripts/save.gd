class_name Save
## The rules (data/book.json, copied from the old game by tools/book.mjs) and everything the player owns.

const RANK_STEP := 5
const TWISTS := ["bombs", "speed", "boss", "glass", "nolvl"]

static var book: Dictionary = load("res://data/book.json").data
static var file := "user://save.dat"
static var data := {}


static func start() -> void:
	data = { coins = 0, name = "", hero = 0, units = {}, furthest = 0, stars = {}, chests = 0, best = 0, runs = [], muted = false, lang = "",
		no_ads = false, player_id = 0, recovery = "", rewards = {}, challenge = {}, tips = {}, twists = {}, paid = [], since_ad = 0, device = "" }
	for name: String in [file, file + ".old"]: # the older copy, if the newer one was cut off
		if not FileAccess.file_exists(name): continue
		var stored: Variant = FileAccess.open(name, FileAccess.READ).get_var()
		if not stored is Dictionary: continue
		for key: String in data: if stored.has(key) and typeof(stored[key]) == typeof(data[key]): data[key] = stored[key]
		break
	Words.use(data.lang)
	AudioServer.set_bus_mute(0, data.muted)


static func write() -> void:
	var out := FileAccess.open(file + ".new", FileAccess.WRITE)
	if not out:
		push_error("cannot save: %s" % error_string(FileAccess.get_open_error()))
		return
	out.store_var(data)
	out.close()
	if FileAccess.file_exists(file): DirAccess.rename_absolute(file, file + ".old")
	DirAccess.rename_absolute(file + ".new", file)


static func earn(coins: int) -> void:
	data.coins += coins


static func spend(coins: int) -> bool:
	if data.coins < coins: return false
	data.coins -= coins
	return true


# ------------------------------------------------------------------ levels and stars

## Marching levels and gate levels take turns; the last one of a stage marches to its boss. By the sea the first and the last hold the gate.
static func marches(level: int) -> bool:
	return level % 10 in [0, 2, 4, 6, 9] and level not in [0, 9]


## Seconds for the third star.
static func par(level: int) -> int:
	var time: Array = book.waves.levelTime
	return int(roundf(((time[0] + time[1] * (level % 10)) * 1.2 + 15.0 + (30.0 if book.levels[level].boss else 0.0)) / 5.0) * 5.0)


static func stars(stage := -1) -> int:
	var sum := 0
	for level: int in data.stars: if stage < 0 or level / 10 == stage: sum += data.stars[level]
	return sum


## need: stars missing until the next chest; 0 when one is ready.
static func chest() -> Dictionary:
	var c: Dictionary = book.economy.starChest
	var every := int(c.every)
	var need := maxi((data.chests + 1) * every - stars(), 0)
	return { need = need, have = clampi(every - need, 0, every), every = every, coins = int(c.coins + c.growth * data.chests) }


static func open_chest() -> int:
	var c := chest()
	if c.need > 0: return 0
	data.chests += 1
	earn(c.coins)
	write()
	return c.coins


static func add_run(score: int, stage: int) -> void:
	data.runs.append({ name = data.name, score = score, stage = stage })
	data.runs.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.score > b.score)
	data.runs.resize(mini(data.runs.size(), 20))
	data.best = maxi(data.best, score)


# ------------------------------------------------------------------ Armory

static func unit(id: String) -> Dictionary:
	for u: Dictionary in book.units: if u.id == id: return u
	return {}


static func level_of(id: String, stat: String) -> int:
	return data.units.get(id, {}).get(stat, 0)


## A multiplier (1.15), or a plain sum for stats counted in hits or seconds.
static func bonus(id: String, stat: String) -> float:
	for s: Dictionary in unit(id).stats:
		if s.id == stat: return s.per * level_of(id, stat) + (0.0 if s.add else 1.0)
	return 1.0


## Goes up once every stat has reached the present cap.
static func rank(id: String) -> int:
	var lowest := 1 << 30
	for s: Dictionary in unit(id).stats: lowest = mini(lowest, level_of(id, s.id))
	return 1 + lowest / RANK_STEP


## 0..1: how far to the next rank.
static func rank_part(id: String) -> float:
	var base := (rank(id) - 1) * RANK_STEP
	var done := 0
	var stats: Array = unit(id).stats
	for s: Dictionary in stats: done += mini(RANK_STEP, level_of(id, s.id) - base)
	return float(done) / (stats.size() * RANK_STEP)


static func cost(stat: Dictionary, level: int) -> int:
	return int(roundf(1.5 * stat.base * pow(1.0 + 0.35 * level, 2.0) / 5.0) * 5.0)


## "capped", "poor", or "" when bought.
static func buy_stat(id: String, stat: Dictionary) -> String:
	var level := level_of(id, stat.id)
	if level >= rank(id) * RANK_STEP: return "capped"
	if not spend(cost(stat, level)): return "poor"
	data.units.get_or_add(id, {})[stat.id] = level + 1
	write()
	return ""


## How much stronger the Armory makes the hero: enemies grow a little with it.
static func armory_power() -> float:
	return bonus("hero", "power") * bonus("hero", "fireRate")


# ------------------------------------------------------------------ free rewards

static func now() -> int:
	return int(Time.get_unix_time_from_system())


## The day changes at the player's own midnight.
static func today() -> int:
	return (now() + int(Time.get_time_zone_from_system().bias) * 60) / 86400


static func login() -> Dictionary:
	var r: Dictionary = data.rewards
	var taken: bool = r.get("login_day", 0) == today()
	var streak: int = r.get("streak", 0) if taken or r.get("login_day", 0) == today() - 1 else 0
	var index := (streak - 1) % 7 if taken else streak % 7
	return { ready = not taken, index = index, streak = streak, coins = int(book.economy.dailyLogin[index]) }


static func claim_login() -> int:
	var l := login()
	if not l.ready: return 0
	data.rewards.streak = l.streak + 1
	data.rewards.login_day = today()
	return _paid(l.coins)


## Seconds until the next free gift.
static func gift_wait() -> int:
	return clampi(data.rewards.get("gift_at", 0) + int(book.economy.giftHours * 3600) - now(), 0, int(book.economy.giftHours * 3600))


static func claim_gift() -> int:
	if gift_wait() > 0: return 0
	data.rewards.gift_at = now()
	return _paid(int(book.economy.giftCoins))


static func videos() -> Dictionary:
	var used: int = data.rewards.get("videos", 0) if data.rewards.get("video_day", 0) == today() else 0
	var ladder: Array = book.economy.videoCoins
	return { left = ladder.size() - used, coins = int(ladder[mini(used, ladder.size() - 1)]) }


static func video_watched() -> int:
	var v := videos()
	if v.left <= 0: return 0
	data.rewards.videos = book.economy.videoCoins.size() - v.left + 1
	data.rewards.video_day = today()
	return _paid(v.coins)


## Three missions a day, the same all day.
static func missions() -> Array:
	var r: Dictionary = data.rewards
	if r.get("mission_day", 0) != today():
		var rng := RandomNumberGenerator.new()
		rng.seed = today()
		var keys: Array = book.missions.keys()
		r.missions = []
		while r.missions.size() < int(book.economy.missionsPerDay):
			var key: String = keys.pop_at(rng.randi() % keys.size())
			var goals: Array = book.missions[key].goals
			r.missions.append({ key = key, goal = int(goals[rng.randi() % goals.size()]), done = 0, claimed = false })
		r.mission_day = today()
	return r.missions


static func track(key: String) -> void:
	for m: Dictionary in missions(): if m.key == key: m.done = mini(m.done + 1, m.goal)


static func claim_mission(m: Dictionary) -> int:
	if m.claimed or m.done < m.goal: return 0
	m.claimed = true
	return _paid(int(book.missions[m.key].coins))


static func rewards_waiting() -> int:
	return int(login().ready) + int(gift_wait() == 0) + missions().filter(func(m: Dictionary) -> bool: return not m.claimed and m.done >= m.goal).size()


static func _paid(coins: int) -> int:
	earn(coins)
	write()
	return coins


static func invite_code() -> String:
	if data.player_id == 0: return ""
	var n: int = data.player_id * 7919 + 12345
	var text := ""
	while n > 0:
		text = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ"[n % 36] + text
		n /= 36
	return "G" + text


# ------------------------------------------------------------------ Daily Challenge: the same for everyone, made from the date

static func challenge(day := "") -> Dictionary:
	if day == "": day = Time.get_date_string_from_system()
	var h := 2166136261
	for c in ("gatewall-daily-" + day).to_ascii_buffer(): h = ((h ^ c) * 16777619) & 0xFFFFFFFF
	var twist: String = TWISTS[h % TWISTS.size()]
	var stage := h / 7 % 4 # only the first stages, so a new player has a fair shot
	var from := h / 131 % 3
	var levels: Array = [3, 6, 9] if twist == "boss" else [from, from + 1, from + 2]
	var mine: Dictionary = data.challenge if data.challenge.get("day", "") == day else {}
	return { day = day, twist = twist, stage = stage, levels = levels.map(func(l: int) -> int: return stage * 10 + l), best = mine.get("best", 0), plays = mine.get("plays", 0) }


static func challenge_done(day: String, score: int) -> Dictionary:
	var c := challenge(day)
	var rules: Dictionary = book.economy.challenge
	var first: bool = c.plays == 0
	var better: bool = score > c.best
	var coins := int(rules.first) if first else int(rules.beatBest) if better else 0
	data.challenge = { day = day, best = maxi(score, c.best), plays = c.plays + 1 }
	_paid(coins)
	return { coins = coins, first = first, better = better, before = c.best, best = data.challenge.best }
