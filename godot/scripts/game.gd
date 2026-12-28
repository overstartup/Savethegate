class_name Game
extends Node3D
## One level. MARCH: the hero fights down the road, camp by camp. DEFEND: the hero holds the gate against waves.

signal finished(won: bool)

enum Mode { MARCH, DEFEND }

const BEND := 3.0
const ROAD_HALF := 5.0
const LINE := -0.8 ## an enemy who comes this far has broken through the gate
## file, glow, blood, damage and seconds per shot, reach, speed of the shot, strike second of the animation, the weapon that flies (its own model, or a crystal), turns per second in flight, foes it passes, seconds of the special.
const HEROES: Array[Dictionary] = [
	{ file = "Ranger", glow = Color(0.25, 0.75, 0.35), hp = 125.0, damage = 6.8, rest = 0.24, reach = 19.0, fast = 26.0, strike = 0.12, throws = "", spin = 0.0, pierce = 0, wait = 6.0 },
	{ file = "Warlord", glow = Color(1.0, 0.45, 0.2), hp = 160.0, damage = 15.0, rest = 0.55, reach = 16.0, fast = 18.0, strike = 0.42, throws = "2H_Axe", spin = 2.6, pierce = 1, wait = 7.0 },
	{ file = "FrostMage", glow = Color(0.3, 0.7, 1.0), hp = 130.0, damage = 11.5, rest = 0.38, reach = 17.0, fast = 20.0, strike = 0.12, throws = "crystal", spin = 0.0, pierce = 0, wait = 9.0 },
	{ file = "Nightfall", glow = Color(0.45, 0.62, 1.0), hp = 135.0, damage = 6.6, rest = 0.21, reach = 16.0, fast = 24.0, strike = 0.25, throws = "Knife", spin = 0.0, pierce = 0, wait = 5.0 },
]
## body: animal (moved by code) or the hero whose skeleton and moves it borrows.
## fires: seconds between two shots down the lane. sway: how far and how fast it swings from side to side. trick: its own sudden move, aside and ahead.
const FOES := {
	crab = { size = 0.72, hp = 30.0, speed = 2.7, reach = 1.5, damage = 7.0, windup = 0.42, rest = 1.3, radius = 0.6, sway = [0.9, 1.5], trick = Vector2(14, 7) },
	jelly = { size = 0.95, hp = 34.0, speed = 2.3, reach = 1.7, damage = 9.0, windup = 0.6, rest = 1.7, radius = 0.5, sway = [0.7, 1.0], trick = Vector2(9, 5) },
	lanternfin = { size = 0.95, hp = 32.0, speed = 3.0, reach = 9.0, damage = 8.0, windup = 0.7, rest = 2.3, radius = 0.5, shoots = true, fires = 2.4, sway = [1.6, 1.2], trick = Vector2(17, -2) },
	pirate = { size = 1.12, hp = 52.0, speed = 2.4, reach = 1.9, damage = 10.0, windup = 0.5, rest = 1.4, radius = 0.45, fires = 3.0, sway = [0.5, 0.8], trick = Vector2(12, 0) },
	turtle = { size = 1.25, hp = 170.0, speed = 1.5, reach = 2.7, damage = 20.0, windup = 0.9, rest = 2.4, radius = 1.0, fires = 4.0, sway = [0.8, 0.5] },
	kraken = { size = 2.1, hp = 800.0, speed = 2.6, reach = 4.0, damage = 28.0, windup = 1.0, rest = 2.4, radius = 1.15 },
	shark = { size = 1.3, hp = 135.0, speed = 2.4, reach = 2.5, damage = 17.0, windup = 0.75, rest = 2.0, radius = 0.8, sway = [0.6, 0.7] },
	ship = { size = 1.0, hp = 60.0, speed = 2.0, reach = 13.0, damage = 9.0, windup = 0.5, rest = 1.8, radius = 1.0 },
}
const FOLDER := "res://assets/stage1"
## The six parts enemies play in every stage. shortcut: stages 2-12 borrow Stage 1's creatures until their own are sculpted.
const ROLES := { goblin = "crab", slime = "jelly", slimeSmall = "jelly small", imp = "lanternfin", skeleton = "pirate", troll = "turtle", ogre = "shark" }

var run: Run
var stage := 0
var lis := 0 ## level in its stage, 0..9
var mode := Mode.MARCH
var hero_index := 0
var hero: Unit
var foes: Array[Unit] = []
var stick := Vector2.ZERO ## what the thumb asks for, -1..1
var special_left := 0.0
var progress := 0.0
var over := false
var won := false
var message := ""
var message_sub := ""
var message_time := 0.0
var floaters: Array[Dictionary] = [] ## rising damage numbers
var boss: Unit
var camera := Camera3D.new()
var road_end := -186.0
var gate := Gate.new()
var helpers := Helpers.new()
var powers := Powers.new()
var gifts := Gifts.new()
var trouble := Trouble.new()
var shore: Shore ## Stage 1 is fought on a beach, the other stages in the rift
var rank := {}    ## Armory rank of every unit
var time := 0.0   ## seconds fought in this level
var safe := 0.0   ## seconds in which nothing hurts the hero
var shake := 0.0
var lost_heart := false
var revived := false
var wave := -1
var waves: Array = []
var rng := RandomNumberGenerator.new()

var _shots: Array[Dictionary] = []
var _marks: Array[Dictionary] = []
var _camps: Array[Dictionary] = []
var _wave_wait := 2.0
var _queue: Array[Dictionary] = []
var _queue_wait := 0.0
var _slow := 0.0  ## seconds of slow motion after a big kill
var _unhurt := 0.0
var _look := Vector3.ZERO
var _step_clock := 0.0
var _legs := PI ## where the hero's hips point; his chest looks at the enemy, his feet go where the thumb sends them
var _backwards := false
var _end_wait := 0.0
var _sounds := {}
var _air: CPUParticles3D
var _vent_clock := 0.0
var _plan_clock := 0.0
var _swing := 0.0 ## 0..1: after a won defence the camera flies round to the front of the gate


static func road_x(z: float) -> float:
	return sin(z * 0.06) * BEND


## The road goes down two flights of steps. Fights are reckoned flat; only what is shown stands at this height.
static func height(z: float) -> float:
	return -2.0 * (clampf((-24.0 - z) / 5.0, 0.0, 1.0) + clampf((-57.0 - z) / 5.0, 0.0, 1.0))


func lift(at: Vector3) -> Vector3:
	if shore: return Vector3(at.x, at.y + maxf(Shore.floor_at(Vector2(at.x, at.z), shore.march), Shore.SEA), at.z)
	return at + Vector3.UP * height(at.z) if mode == Mode.MARCH else at


## Where a body stands: on the sand, or in the water up to its hips.
func stand(u: Unit) -> Vector3:
	if not shore: return lift(u.pos)
	var low := 0.05 if u.kind == "ship" else -0.2 if u.kind == "jelly" else Shore.WADE
	return Vector3(u.pos.x, maxf(Shore.floor_at(Vector2(u.pos.x, u.pos.z), shore.march), low) - u.rise, u.pos.z)


func center(z: float) -> float:
	return road_x(z) if mode == Mode.MARCH else 0.0


func _ready() -> void:
	stage = run.level / 10
	lis = run.level % 10
	mode = Mode.MARCH if Save.marches(run.level) else Mode.DEFEND
	hero_index = run.hero
	rng.seed = 7 + run.level * 31
	for u: Dictionary in Save.book.units: rank[u.id] = Save.rank(u.id)
	if stage == 0:
		shore = Shore.new()
		add_child(shore)
		shore.setup(mode == Mode.MARCH, rng)
		gate.low = mode == Mode.DEFEND
	else: Rift.build(self, mode == Mode.MARCH, rng, stage)
	add_child(gate)
	gate.position = lift(Vector3(center(road_end), 0, road_end)) if mode == Mode.MARCH else Vector3(0, 0, 1.9)
	if gate.low: gate.position = Vector3(0, 0.25, 0.4)
	elif mode == Mode.DEFEND: gate.scale = Vector3(0.86, 0.66, 0.72) # a low wall at the lower edge of the screen, not in the way
	_air = Rift.bubbles(40, Vector3(10, 1, 14), 1.1, 0.07)
	_air.visible = not shore
	add_child(_air)
	var h := HEROES[hero_index]
	hero = Unit.new()
	hero.kind = "hero"
	hero.body = Figure.new().setup(h.file, h.glow, 1.65 if shore else 1.35)
	add_child(hero.body)
	hero.hp_max = h.hp * Save.bonus("hero", "blood")
	hero.hp = hero.hp_max
	hero.damage = h.damage
	hero.rest = h.rest
	hero.reach = h.reach
	hero.strike_at = h.strike
	hero.speed = 8.0 * Save.bonus("hero", "speed")
	hero.facing = PI
	hero.awake = true
	hero.pos = Vector3(0, 0, -6.5 if mode == Mode.DEFEND else 0.0)
	if rank.hero > 1: _halo()
	camera.fov = 60.0 if shore else 53.0
	camera.far = 900.0
	add_child(camera)
	camera.make_current()
	for part: Node3D in [helpers, powers, gifts, trouble]:
		part.set("g", self)
		add_child(part)
	if message == "": say(Words.t("n.march" if mode == Mode.MARCH else "n.defend"), Words.t(Save.book.levels[run.level].name))
	_people()
	_look = hero.pos
	_move_camera(1.0)


## Bronze, silver, gold, legend: the higher the hero's Armory rank, the finer the ring at his feet.
func _halo() -> void:
	var ring_node := MeshInstance3D.new()
	ring_node.mesh = TorusMesh.new()
	ring_node.mesh.inner_radius = 0.62
	ring_node.mesh.outer_radius = 0.7
	ring_node.material_override = shine([Color("d08a4a"), Color("d8e4f0"), Color("ffd23d"), Color("ff7ad9")][mini(rank.hero, 5) - 2])
	ring_node.position.y = 0.06
	hero.body.add_child(ring_node)


# ------------------------------------------------------------------ who comes, and when

func _people() -> void:
	var level: Dictionary = Save.book.levels[run.level]
	var rules: Dictionary = Save.book.waves
	# A flat old enemy is a third of a big 3D one.
	var count := mini(roundi(level.attackers * rules.quotaMult * (1.0 - rules.quotaFalloff * lis) * (rules.bossLevelQuota if level.boss else 1.0) * (lerpf(0.5, 0.36, lis / 9.0) if mode == Mode.MARCH else lerpf(0.55, 0.34, lis / 9.0))), 80)
	var groups := 7 + lis / 3 if mode == Mode.MARCH else int(rules.baseWaves + rules.wavesPerLevel * lis) + (2 if lis < 6 else 1)
	for i in groups:
		var part: Array[String] = []
		for j in maxi(roundi(count * (0.7 + 0.6 * i / maxf(groups - 1, 1)) / groups), 2): part.append(_pick(level.spawns))
		waves.append(part)
	if level.boss: waves[-1] = waves[-1].slice(0, maxi(waves[-1].size() / 2, 2)) + ["boss"]
	if mode == Mode.DEFEND: return
	for i in groups:
		var z := lerpf(-15.0, road_end + 11.0, i / float(groups - 1))
		var camp := { z = z, units = [] as Array[Unit], awake = false, done = false, ambush = [] as Array[String] }
		var size: int = waves[i].size()
		for j in size:
			var kind: String = waves[i][j]
			var a := TAU * j / size + 0.4
			var far := 0.0 if kind == "boss" else 2.4 + 2.2 * (j % 2)
			var at := Vector3(clampf(center(z) + sin(a) * far, center(z) - ROAD_HALF, center(z) + ROAD_HALF), 0, z + cos(a) * far)
			var u := _boss(at) if kind == "boss" else spawn(kind, at)
			u.camp = camp.units
			camp.units.append(u)
		if i > 0 and i % 2 == 0 and "boss" not in waves[i]: # more climb up from the deep once the camp is weak
			for j in maxi(size / (2 if lis < 4 else 3), 2): camp.ambush.append(_pick(level.spawns))
		_camps.append(camp)


func _pick(weights: Dictionary) -> String:
	var sum := 0.0
	for role: String in weights: sum += weights[role]
	var at := rng.randf() * sum
	for role: String in weights:
		at -= weights[role]
		if at <= 0.0: return ROLES.get(role, "crab")
	return "crab"


## Every enemy grows with the stage, the level, the hero's cards and a little with the Armory.
func _toughness() -> float:
	return (1.0 + 1.7 * stage + 0.1 * stage * stage) * (1.0 + 0.05 * run.grade) * (1.0 + 0.1 * (Save.armory_power() - 1.0))


func spawn(what: String, at: Vector3) -> Unit:
	var u := Unit.new()
	var kind := what.get_slice(" ", 0)
	var f: Dictionary = FOES[kind]
	u.pos = at
	u.small = what.ends_with("small")
	u.elite = kind != "ship" and not u.small and lis > 1 and rng.randf() < 0.03 + 0.008 * lis
	var size: float = f.size * (1.36 if shore else 1.18) * (0.62 if u.small else 1.28 if u.elite else 1.0)
	_embody(u, kind, size)
	u.hp *= _toughness() * (1.25 + 0.17 * lis) * (0.4 if u.small else 3.0 if u.elite else 1.0)
	u.damage *= (1.0 + 0.45 * stage) * (1.2 + 0.02 * lis) * (1.3 if u.elite else 1.0)
	u.speed *= (0.95 + 0.02 * lis)
	u.hp_max = u.hp
	if u.elite:
		var mark_node := MeshInstance3D.new()
		mark_node.mesh = TorusMesh.new()
		mark_node.mesh.inner_radius = u.radius + 0.1
		mark_node.mesh.outer_radius = u.radius + 0.2
		mark_node.material_override = shine(Color(1.0, 0.35, 0.1))
		mark_node.position.y = 0.06
		u.body.add_child(mark_node)
	return u


func _embody(u: Unit, kind: String, size: float) -> void:
	u.kind = kind
	var f: Dictionary = FOES[kind]
	if kind == "ship": u.body = Vessel.new().setup(stage == 8, 0.95 if shore else 0.62)
	else: u.body = Beast.new().setup(kind, size)
	for number in ["hp", "speed", "reach", "damage", "windup", "rest"]: u.set(number, f[number])
	u.radius = f.radius * size / f.size * (1.2 if kind == "ship" and shore else 1.0)
	u.reach += u.radius - f.radius
	u.strike_at = 1.0
	u.shoots = f.get("shoots", false)
	u.fires = f.get("fires", 0.0) / (1.0 + 0.09 * lis + 0.25 * stage) # later ones fire more often
	u.volley = u.fires * rng.randf_range(0.4, 1.2)
	u.lane = u.pos.x - center(u.pos.z)
	u.sway = rng.randf() * TAU
	u.anchor = u.pos.z
	u.heavy = kind in ["turtle", "shark", "kraken"]
	u.cooldown = rng.randf_range(0.2, 0.8)
	add_child(u.body)
	u.body.position = lift(u.pos)
	foes.append(u)


## The last level of a stage has its great boss, the seventh a warlord, others a captain with a crown.
func _boss(at: Vector3) -> Unit:
	var u := Unit.new()
	u.pos = at
	u.boss = "final" if lis == 9 else "warlord" if lis == 6 else "captain"
	var kind: String = { final = "kraken", warlord = "pirate", captain = "crab" }[u.boss]
	_embody(u, kind, { final = 2.7 if shore else 2.1, warlord = 1.75, captain = 1.35 }[u.boss])
	u.hp = (260.0 + 60.0 * lis) * _toughness() * { final = 1.2, warlord = 0.95, captain = 0.9 }[u.boss]
	u.hp_max = u.hp
	u.damage = (28.0 if u.boss == "final" else 15.0) * (1.0 + 0.45 * stage)
	u.heavy = true
	u.windup = maxf(u.windup, 0.8)
	u.volley = 3.0
	if u.boss != "final":
		var crown := Helpers.model("crown", 1.5)
		crown.position.y = Beast.TALL * u.body.size + (0.35 if kind == "crab" else 0.1)
		u.body.add_child(crown)
	boss = u
	return u


func boss_name() -> String:
	var cast: Dictionary = Save.book.stages[stage].cast
	return Words.t("d.boss." + cast.ogreBoss if boss.boss == "final" else "bz.cap." + (cast.skeleton if boss.boss == "warlord" else cast.goblin))


func _process(delta: float) -> void:
	delta = minf(delta, 0.05) * (2.0 if run.twist() == "speed" else 1.0)
	message_time -= delta
	if helpers.hold:
		_move_camera(delta)
		return
	if _slow > 0.0:
		_slow -= delta
		delta *= 0.3
	special_left = maxf(special_left - delta, 0.0)
	safe = maxf(safe - delta, 0.0)
	if not over: time += delta
	_hero(delta)
	if mode == Mode.MARCH: _march()
	else: _defend(delta)
	_plan_clock -= delta
	if _plan_clock <= 0.0:
		_plan_clock = 0.25
		Wits.plan(self)
	for foe in foes.duplicate(): _foe(foe, delta)
	_push_apart()
	helpers.tick(delta)
	powers.tick(delta)
	gifts.tick(delta)
	trouble.tick(delta)
	for u: Unit in foes + [hero]: _place(u, delta)
	_fly_shots(delta)
	_run_marks(delta)
	if mode == Mode.MARCH and not shore: _vents(delta)
	for f in floaters: f.time += delta
	floaters = floaters.filter(func(f: Dictionary) -> bool: return f.time < 0.8)
	for foe in foes:
		if foe.dead > 2.2: foe.body.queue_free()
	foes = foes.filter(func(foe: Unit) -> bool: return foe.dead <= 2.2)
	_move_camera(delta)
	if over:
		_end_wait -= delta
		if _end_wait <= 0.0:
			set_process(false)
			finished.emit(won)


# ------------------------------------------------------------------ hero

## One old "bolt" of damage: helpers and powers are counted in it.
func bolt() -> float:
	return 4.4 * strength() / hero.damage


func strength() -> float:
	return hero.damage * Save.bonus("hero", "power") * (1.0 + 0.28 * run.has("power"))


func haste() -> float:
	return Save.bonus("hero", "fireRate") * powers.rate() * (1.4 if trouble.feather_left > 0.0 else 1.0)


func heal(part: float) -> void:
	if hero.dead == 0.0: hero.hp = minf(hero.hp + hero.hp_max * part, hero.hp_max)


func pay(coins: int) -> void:
	Save.earn(coins)
	floaters.append({ at = lift(hero.pos) + Vector3(0, 2.6, 0), text = Words.t("g.coinsPlus", { n = coins }), color = Color("ffd23d"), time = 0.0, big = false })


func _hero(delta: float) -> void:
	if hero.dead > 0.0:
		hero.dead += delta
		return
	_unhurt += delta
	if _unhurt > 3.5 and not over: heal(0.02 * delta)
	if over: # won: through the open gate
		var door := gate.position - hero.pos
		stick = Vector2(door.x, door.z - 3.0).normalized() if won and mode == Mode.MARCH and door.z < 1.5 else Vector2.ZERO
	var wish := Vector3(stick.x, 0, stick.y).limit_length(1.0) * hero.speed * (0.0 if trouble.rooted > 0.0 else 1.0)
	hero.speed_now = hero.speed_now.lerp(wish, 1.0 - exp(-12.0 * delta))
	if wish == Vector3.ZERO and hero.speed_now.length() < 0.25: hero.speed_now = Vector3.ZERO
	var before := hero.pos
	hero.pos += hero.speed_now * delta
	hero.pos.z = clampf(hero.pos.z, road_end + (-2.0 if won else 3.0), 2.0) if mode == Mode.MARCH else clampf(hero.pos.z, -19.0, -2.6)
	hero.pos.x = clampf(hero.pos.x, center(hero.pos.z) - ROAD_HALF, center(hero.pos.z) + ROAD_HALF)
	hero.speed_now = (hero.pos - before) / delta # at the edge of the level the legs stop too

	# the upper body aims, the legs run where the thumb sends them
	var target := _prey() if not over else null
	if target: hero.facing = turn(hero.facing, target.pos - hero.pos, delta, 18.0)
	elif hero.speed_now.length() > 0.4: hero.facing = turn(hero.facing, hero.speed_now, delta, 12.0)
	else: hero.facing = turn(hero.facing, Vector3(center(hero.pos.z - 6.0) - hero.pos.x, 0, -6.0), delta, 8.0)
	var legs := hero.facing
	if hero.speed_now.length() > 0.4: # the hips turn a little toward the way, never so far that the waist looks broken
		var way := angle_difference(hero.facing, atan2(hero.speed_now.x, hero.speed_now.z))
		_backwards = absf(way) > PI * (0.5 if _backwards else 0.62)
		legs += clampf(wrapf(way + PI, -PI, PI) if _backwards else way, -0.8, 0.8)
	_legs = lerp_angle(_legs, legs, 1.0 - exp(-14.0 * delta))

	hero.cooldown -= delta * haste()
	if hero.winding > 0.0:
		hero.winding -= delta
		if hero.winding <= 0.0: _hero_shot(target)
	elif hero.cooldown <= 0.0 and target:
		hero.winding = minf(hero.rest / haste() * 0.4, 0.16)
		hero.cooldown = hero.rest
		hero.body.strike(hero.strike_at / hero.winding)

	_step_clock += hero.speed_now.length() * delta
	if _step_clock > 2.6: # not every step: it would rattle
		_step_clock = 0.0
		sound("step_heavy" if hero_index == 1 else "step_light", -12.0)
		if shore and hero.body.position.y < Shore.SEA - 0.05: Shore.splash(self, hero.pos, 0.6)
		else: burst(hero.pos, Color(0.95, 0.82, 0.6, 0.7), 4, 1.0, 0.12)


## Whom he shoots at: the nearest; where the gate must be held, whoever is closest to breaking through.
func _prey() -> Unit:
	var best := nearest(hero.pos, hero.reach)
	if mode == Mode.MARCH or not best or best.pos.distance_to(hero.pos) < 3.5: return best
	for foe in around(hero.pos, hero.reach): if foe.kind != "ship" and (best.kind == "ship" or foe.pos.z > best.pos.z + 0.5): best = foe
	return best


func _hero_shot(target: Unit) -> void:
	var h := HEROES[hero_index]
	var strong := powers.strong_volley()
	var power := strength() * (1.5 if strong else 1.0)
	var glow: Color = Color("ffd23d") if strong else Color("ffe04a") if hero_index == 0 else h.glow.lightened(0.35)
	var look := { crit = true, pierce = run.has("pierce") + h.pierce + (2 if strong else 0), color = glow, slows = hero_index == 2, throws = h.throws }
	var ahead := Vector3(sin(hero.facing), 0, cos(hero.facing))
	if target: ahead = (target.pos + target.speed_now * hero.pos.distance_to(target.pos) / h.fast - hero.pos).normalized()
	sound("power_0" if hero_index == 2 else "swing", -11.0)
	flash(hero.pos + ahead * 1.0 + Vector3(0, 1.5 if shore else 1.2, 0), glow, 0.8)
	var twins := run.has("multishot")
	for i in 1 + twins: shoot(hero.pos + ahead * 0.6 + ahead.cross(Vector3.UP) * (i - twins * 0.5) * 0.6, ahead, h.fast, power * (0.75 if twins else 1.0), true, look)


func special() -> void:
	if special_left > 0.0 or over or hero.dead > 0.0 or helpers.hold: return
	special_left = HEROES[hero_index].wait
	hero.body.strike(1.6)
	var power := strength()
	match hero_index:
		0:
			sound("power_1")
			for i in 13: shoot(hero.pos, Vector3(0, 0, 1).rotated(Vector3.UP, hero.facing + (i - 6) * 0.13), 21.0, power * 1.6, true, { pierce = 9 })
		1:
			sound("shatter")
			ring(hero.pos, 5.0, Color(1.0, 0.45, 0.15))
			shake = 0.5
			for i in 14: shoot(hero.pos, Vector3(0, 0, 1).rotated(Vector3.UP, hero.facing + i * TAU / 14.0), 17.0, power * 1.7, true, { pierce = 9, throws = "2H_Axe", color = Color(1.0, 0.6, 0.25) })
		2:
			sound("freeze")
			ring(hero.pos, 8.0, Color(0.5, 0.85, 1.0))
			for foe in around(hero.pos, 8.0):
				foe.frozen = 1.2 if foe.boss else 2.8
				foe.winding = 0.0
				foe.body.set_frost(1.0)
				hit(foe, power, Vector3.ZERO)
		3:
			sound("leap")
			var ahead := Vector3(sin(hero.facing), 0, cos(hero.facing))
			var from := hero.pos
			hero.pos += ahead * 6.0
			safe = maxf(safe, 0.8)
			for i in 6: burst(from.lerp(hero.pos, i / 5.0) + Vector3(0, 0.8, 0), Color(0.4, 0.6, 1.0, 0.8), 6, 1.5, 0.2)
			for foe in foes:
				if foe.dead == 0.0 and Geometry3D.get_closest_point_to_segment(foe.pos, from, hero.pos).distance_to(foe.pos) < 1.7 + foe.radius: hit(foe, power * 2.6, Vector3.ZERO)


# ------------------------------------------------------------------ the two kinds of level

func _march() -> void:
	progress = clampf(hero.pos.z / (road_end + 10.0), 0.0, 1.0)
	for i in _camps.size():
		var camp := _camps[i]
		if camp.done: continue
		if hero.pos.z < camp.z + 19.0 and not camp.awake:
			camp.awake = true
			for u: Unit in camp.units: u.awake = true
			if boss in camp.units: _warn()
		var left: int = camp.units.filter(func(u: Unit) -> bool: return u.dead == 0.0).size()
		if camp.awake and not camp.ambush.is_empty() and left <= camp.units.size() / 3: _ambush(camp)
		elif left == 0:
			camp.done = true
			heal(0.12)
			if i == _camps.size() - 1: _finish(true)


## They climb over the edges on both sides of the hero, one pair behind him.
func _ambush(camp: Dictionary) -> void:
	sound("wall", -4.0)
	shake = maxf(shake, 0.3)
	for i in camp.ambush.size():
		var z := clampf(hero.pos.z + [-1.0, 5.0, -5.0][(i / 2) % 3], road_end + 5.0, 0.0)
		var at := Vector3(center(z) + (1.0 if i % 2 else -1.0) * ROAD_HALF, 0, z)
		ring(at, 1.8, Color(0.6, 0.95, 1.0))
		burst(at, Color(0.7, 0.95, 1.0, 0.7), 16, 6.0, 0.16)
		var u := spawn(camp.ambush[i], at)
		u.awake = true
		u.cooldown = 1.0
		u.camp = camp.units
		camp.units.append(u)
	camp.ambush.clear()


func _warn() -> void:
	say(Words.t({ final = "bz.warning", warlord = "bz.lordIncoming", captain = "bz.capIncoming" }[boss.boss]), boss_name())
	message_time = 3.0
	shake = 0.6
	sound("shatter")


func _defend(delta: float) -> void:
	progress = clampf((wave + 1.0) / waves.size(), 0.0, 1.0)
	if over: return
	var alive := 0
	for u in foes: if u.dead == 0.0: alive += u.crew.size() if u.kind == "ship" else 1
	if _queue.size() > 0:
		_queue_wait -= delta
		if _queue_wait <= 0.0 and alive < mini(13, 7 + lis / 3 + stage / 2):
			var flock: Dictionary = _queue.pop_front()
			_queue_wait = flock.wait
			_release(flock)
	elif alive <= (0 if wave + 1 >= waves.size() else 2):
		_wave_wait -= delta
		if _wave_wait > 0.0: return
		_wave_wait = 2.0
		if wave + 1 >= waves.size():
			_finish(true)
			return
		wave += 1
		if wave > 0: heal(0.15) # a breath between waves
		_line_up(waves[wave])


## A wave comes in small flocks, mostly of one kind each, with a breath between them.
func _line_up(kinds: Array) -> void:
	var left: Array = kinds.filter(func(k: String) -> bool: return k != "boss")
	left.sort()
	while left.size() > 0:
		var n := mini(rng.randi_range(2, 4 + lis / 3), left.size())
		_queue.append({ kinds = left.slice(0, n), wait = rng.randf_range(1.6, 2.6) + 0.35 * n })
		left = left.slice(n)
	for i in range(_queue.size() - 1, 0, -1): # shuffled, but always in the same way
		var j := rng.randi() % (i + 1)
		var one := _queue[i]
		_queue[i] = _queue[j]
		_queue[j] = one
	if "boss" in kinds: _queue.append({ kinds = ["boss"], wait = 1.5 })


func _release(flock: Dictionary) -> void:
	if flock.kinds[0] == "boss":
		_boss(Vector3(0, 0, -30.0)).awake = true
		if shore: boss.rise = 5.0
		boss.anchor = -18.0
		_warn()
		return
	if shore and trouble.land(flock.kinds): return
	var slots := Wits.slots(Wits.SHAPES[rng.randi() % (3 if lis < 2 else Wits.SHAPES.size())], flock.kinds.size())
	var wide := 0.0
	for s in slots: wide = maxf(wide, absf(s.x))
	var room := maxf(ROAD_HALF - 0.8 - wide, 0.0)
	var x := rng.randf_range(-room, room)
	var sway := rng.randf() * TAU
	var pace := 99.0
	var units: Array[Unit] = []
	for i in slots.size():
		var at := Vector3(clampf(x + slots[i].x, -ROAD_HALF, ROAD_HALF), 0, -26.0 + slots[i].y)
		var u := spawn(flock.kinds[i], at)
		u.awake = true
		u.sway = sway # the flock swings as one body
		pace = minf(pace, u.speed)
		units.append(u)
		if shore: # they rise out of the sea
			u.rise = 3.0 + 0.5 * i
			continue
		u.body.scale = Vector3.ONE * 0.05
		u.body.create_tween().tween_property(u.body, "scale", Vector3.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		burst(at + Vector3.UP * 0.6, Color(0.7, 0.95, 1.0, 0.7), 8, 4.0, 0.14)
	for u in units: u.speed = pace
	if not shore: ring(Vector3(x, 0, -26.0), wide + 1.6, Color(0.6, 0.95, 1.0))


func _finish(victory: bool) -> void:
	if over: return
	over = true
	won = victory
	_end_wait = 1.8
	if won:
		message_time = 0.0 # the display shows its own big words
		_end_wait = 4.0
		if mode == Mode.MARCH:
			gate.open()
		else:
			if hero.dead == 0.0: hero.body.cheer()
			gate.celebrate()
		for foe in foes: if foe.dead == 0.0 and foe.kind != "ship": hit(foe, foe.hp + 1.0, Vector3.ZERO)
	sound("triumph" if won else "shatter")


## Back on his feet with full blood and a whole gate; the enemies near him are thrown back.
func revive() -> void:
	revived = true
	over = false
	hero.dead = 0.0
	hero.hp = hero.hp_max
	hero.body.rise()
	run.hearts = 1 if run.twist() == "glass" else Run.MAX_HEARTS
	safe = 2.0
	eat_shots(hero.pos, 60.0)
	ring(hero.pos, 7.0, Color(0.5, 0.9, 1.0))
	for foe in foes:
		foe.winding = 0.0
		if foe.dead == 0.0 and (foe.pos.distance_to(hero.pos) < 7.0 or (mode == Mode.DEFEND and foe.pos.z > -5.0)): foe.pos.z -= 6.0
	sound("reward")
	set_process(true)


# ------------------------------------------------------------------ enemies

func _foe(foe: Unit, delta: float) -> void:
	if foe.dead > 0.0:
		foe.dead += delta
		return
	if foe.frozen > 0.0:
		foe.frozen -= delta
		foe.speed_now = Vector3.ZERO
		if foe.frozen <= 0.0: foe.body.set_frost(0.0)
		return
	foe.slowed -= delta
	if foe.leap > 0.0:
		trouble.jump(foe, delta)
		return
	if foe.kind == "ship":
		trouble.sail(foe, delta)
		return
	foe.cooldown -= delta
	foe.nimble -= delta
	foe.rush_wait -= delta
	if foe.rush > 0.0:
		_storm(foe, delta)
		return
	Wits.dodge(self, foe, _shots)
	if foe.boss and foe.awake: _rage(foe, delta)
	if foe.fires > 0.0 and not foe.boss and foe.awake: _fire(foe, delta)
	var to := hero.pos - foe.pos
	var far := to.length()
	var wish := Vector3.ZERO
	if foe.winding > 0.0:
		foe.winding -= delta
		if foe.winding <= 0.0: _foe_blow(foe)
	elif foe.awake and not over:
		if foe.boss: # it holds its place far up the lane, swings from side to side and fires
			var post := Vector3(center(foe.anchor) + sin(time * 0.8) * 3.0, 0, foe.anchor + sin(time * 0.9) * 0.8) - foe.pos
			if post.length() > 0.2: wish = post.limit_length(1.0)
		elif mode == Mode.DEFEND: # down the lane to the gate
			var swing: Array = FOES[foe.kind].sway
			wish = Vector3(clampf(foe.lane + sin(time * swing[1] + foe.sway) * swing[0] - foe.pos.x, -0.9, 0.9), 0, 1.0)
		elif foe.shoots:
			if far > 11.0: wish = to.normalized()
			elif far < 5.0: wish = -to.normalized() * 0.6 # keeps its distance
			else: wish = to.normalized().cross(Vector3.UP) * 0.6 * signf(sin(time * 0.7 + foe.sway)) # never an easy target
		else:
			var step := Wits.spot(self, foe) - foe.pos
			if step.length() > 0.3 and (far > foe.reach * 0.75 or not foe.bold): wish = step.normalized() * minf(step.length(), 1.0)
		if (foe.kind == "shark" or foe.boss == "captain") and foe.rush_wait <= 0.0 and far > 3.5 and far < 11.0 and to.z > 0.0:
			_aim_storm(foe, to.normalized())
			wish = Vector3.ZERO
		elif FOES[foe.kind].has("trick") and foe.rush_wait <= 0.0 and foe.pos.distance_to(hero.pos) < 18.0:
			foe.rush_wait = rng.randf_range(3.0, 6.0)
			var trick: Vector2 = FOES[foe.kind].trick
			foe.knock += Vector3(trick.x * (1.0 if foe.pos.x < center(foe.pos.z) else -1.0), 0, trick.y)
			burst(foe.pos, Color(0.75, 0.9, 1.0, 0.6), 5, 2.0, 0.12)
		elif foe.cooldown <= 0.0 and not foe.shoots and far < foe.reach and (foe.bold or mode == Mode.DEFEND):
			foe.cooldown = foe.rest
			foe.winding = foe.windup
			foe.storming = false
			foe.body.strike(foe.strike_at / foe.windup)
			foe.facing = atan2(to.x, to.z)
			wish = Vector3.ZERO
			if foe.heavy:
				mark(foe.pos + to.normalized() * foe.reach * 0.6, foe.reach * 0.75, foe.windup)
				foe.charge = 1.0
	var pace := foe.speed * (0.5 if foe.slowed > 0.0 else 1.0)
	if foe.kind == "jelly": pace *= foe.body.push()
	foe.speed_now = foe.speed_now.lerp(wish * pace, 1.0 - exp(-(14.0 if foe.kind == "jelly" else 7.0) * delta))
	if foe.awake and foe.winding <= 0.0: # looks where it goes; bosses and those who stand look at the hero
		foe.facing = turn(foe.facing, foe.speed_now if foe.speed_now.length() > 0.5 and not foe.boss and not foe.shoots else to, delta, 7.0)
	foe.knock = foe.knock.lerp(Vector3.ZERO, 1.0 - exp(-7.0 * delta))
	foe.pos += (foe.speed_now + foe.knock + Vector3(0.0 if foe.boss else trouble.gust, 0, 0)) * delta
	foe.pos.x = clampf(foe.pos.x, center(foe.pos.z) - ROAD_HALF - 0.4, center(foe.pos.z) + ROAD_HALF + 0.4)
	if mode == Mode.DEFEND and foe.pos.z > LINE and not over: _breach(foe)


## Shoots down the lane while it walks; the blow of its body half a second before warns.
func _fire(foe: Unit, delta: float) -> void:
	if over or foe.winding > 0.0 or foe.pos.distance_to(hero.pos) > 21.0 or foe.pos.z > hero.pos.z - 1.0: return
	foe.volley -= delta
	if foe.volley < 0.45 and not foe.loading:
		foe.loading = true
		foe.body.strike(foe.strike_at / 0.45)
	if foe.volley > 0.0: return
	foe.volley = foe.fires * rng.randf_range(0.8, 1.2)
	foe.loading = false
	var way := Wits.aim(self, foe.pos, 8.5) - foe.pos
	var look := { color = Color("ff5a3c"), big = foe.heavy }
	shoot(foe.pos + way.normalized() * 0.6, way, 6.5 if foe.heavy else 8.5, foe.damage, false, look)
	sound("swing", -12.0)


## Bosses fire volleys; below half of their life they rage and call for help.
func _rage(foe: Unit, delta: float) -> void:
	trouble.volley(foe, delta)
	if foe.boss != "final" or foe.hp > foe.hp_max * 0.5: return
	if foe.help == 0.0: say(Words.t("bz.enraged"), Words.t("bz.enragedSub") if mode == Mode.DEFEND else "")
	foe.help -= delta
	if foe.help > 0.0 or over: return
	foe.help = 10.0
	for side: float in [-3.0, 3.0]:
		if foes.size() < 6:
			var one := spawn("crab", foe.pos + Vector3(side, 0, 1.0))
			one.awake = true


## A red lane shows where it will storm along: time to leave it.
func _aim_storm(foe: Unit, way: Vector3) -> void:
	foe.storming = true
	foe.rush_wait = 6.0
	foe.winding = 0.95
	foe.cooldown = foe.rest
	foe.facing = atan2(way.x, way.z)
	foe.body.strike(1.0 / 1.35)
	for i in 5: mark(foe.pos + way * (1.2 + i * 1.9), 1.05, 0.95)
	sound("power_2", -8.0)


func _storm(foe: Unit, delta: float) -> void:
	foe.rush -= delta
	var way := Vector3(sin(foe.facing), 0, cos(foe.facing))
	foe.speed_now = way * 15.0
	foe.pos += foe.speed_now * delta
	foe.pos.x = clampf(foe.pos.x, center(foe.pos.z) - ROAD_HALF - 0.4, center(foe.pos.z) + ROAD_HALF + 0.4)
	if foe.boss and mode == Mode.DEFEND: foe.pos.z = minf(foe.pos.z, -2.0)
	if hero.pos.distance_to(foe.pos) < foe.radius + 0.9:
		hurt_hero(foe.damage)
		foe.rush = 0.0
	if foe.rush <= 0.0:
		foe.speed_now = Vector3.ZERO
		foe.cooldown = 1.3 # out of breath: now hit it


func _foe_blow(foe: Unit) -> void:
	var ahead := Vector3(sin(foe.facing), 0, cos(foe.facing))
	if foe.storming:
		foe.storming = false
		foe.rush = 0.62
		sound("leap")
		return
	if foe.charge > 0.0: # the heavy ones hit the marked spot, not whoever stands near
		foe.charge = 0.0
		shake = 0.45 if foe.boss else 0.2
		sound("wall", -2.0)
		var spot := foe.pos + ahead * foe.reach * 0.6
		ring(spot, foe.reach * 0.75, Color(1.0, 0.3, 0.2))
		burst(spot, Color(0.7, 0.55, 0.4), 16, 4.0, 0.2)
		if hero.pos.distance_to(spot) < foe.reach * 0.75 + 0.3: hurt_hero(foe.damage)
	elif hero.pos.distance_to(foe.pos) < foe.reach + 0.4: hurt_hero(foe.damage)


## The great boss calls the deep: water bursts around the hero.
func call_deep(foe: Unit) -> void:
	for i in 4:
		var spot := hero.pos + Vector3(sin(i * TAU / 3.0), 0, cos(i * TAU / 3.0)) * (0.0 if i == 3 else 3.6)
		mark(spot, 1.4, 1.5, foe.damage * 0.55)
		Beast.burst_out(self, lift(spot), 1.5)


## Everyone who gets through costs one heart. The gate's light throws the others back.
func _breach(foe: Unit) -> void:
	foe.dead = 9.0 # gone: no reward
	gate.shudder()
	burst(Vector3(foe.pos.x, 1.0, LINE), Color(1.0, 0.45, 0.35), 26, 6.0, 0.2)
	if safe > 0.0: return
	lost_heart = true
	run.hearts -= 1
	safe = maxf(safe, 0.6)
	shake = 0.6
	sound("shatter", -2.0)
	ring(Vector3(0, 0, 0.5), 6.0, Color(1.0, 0.4, 0.4))
	for other in around(Vector3(0, 0, LINE), 6.0): if not other.boss: other.knock += Vector3(0, 0, -20.0)
	if run.hearts == 1: say(Words.t("g.lastGate"), Words.t("g.protectGate"))
	if run.hearts <= 0: _finish(false)


func hurt_hero(amount: float) -> void:
	if over or hero.dead > 0.0 or safe > 0.0 or helpers.shield_left > 0.0: return
	_unhurt = 0.0
	hero.hp -= amount
	hero.body.hurt()
	shake = maxf(shake, 0.25)
	sound("hit")
	floaters.append({ at = lift(hero.pos) + Vector3(0, 2.2, 0), text = "-%d" % ceili(amount), color = Color(1.0, 0.3, 0.25), time = 0.0, big = true })
	if hero.hp <= 0.0:
		hero.dead = 0.01
		hero.speed_now = Vector3.ZERO
		hero.body.fall()
		_finish(false)


## ours: a blow of the hero himself, which can be a lucky one.
func hit(foe: Unit, amount: float, knock: Vector3, lucky := false) -> void:
	if foe.dead > 0.0: return
	var crit := lucky and rng.randf() < 0.1
	if crit:
		amount *= 2.0
		Save.track("crits")
	foe.awake = true
	foe.hp -= amount
	foe.knock += knock * (0.0 if foe.boss else 0.12 if foe.radius > 0.7 else 1.0)
	foe.body.hurt()
	if knock != Vector3.ZERO: sound("hit", -7.0)
	burst(foe.pos + Vector3(0, 1.0, 0), Color(1.0, 0.9, 0.6), 6, 4.0, 0.08)
	if floaters.size() < 24: floaters.append({ at = lift(foe.pos) + Vector3(rng.randf_range(-0.4, 0.4), 2.1 * foe.body.size, 0), text = str(ceili(amount)), color = Color("ffd23d") if crit else Color.WHITE, time = 0.0, big = crit or amount > 6.0 * bolt() })
	if foe.hp > 0.0: return
	foe.dead = 0.01
	foe.body.visible = true
	foe.body.fall()
	while foe.crew: trouble.overboard(foe) # a sinking ship: whoever is aboard swims ashore
	sound("coin", -8.0)
	burst(foe.pos + Vector3(0, 0.8, 0), Color(0.65, 0.95, 1.0, 0.7), 18, 5.0, 0.14)
	_reward(foe)
	if foe.kind == "jelly" and not foe.small and not over: # a big jelly falls apart into two small ones
		for side: float in [-0.6, 0.6]:
			var part := spawn("jelly small", foe.pos + Vector3(side, 0, 0))
			part.awake = true
			part.camp = foe.camp
			foe.camp.append(part)


func _reward(foe: Unit) -> void:
	powers.killed(foe)
	gifts.killed(foe)
	run.kills += 1
	Save.track("kills")
	var points := { crab = 20, jelly = 30, lanternfin = 40, pirate = 50, turtle = 100, shark = 120, ship = 90, kraken = 1000 }
	run.score += (int(points[foe.kind]) if not foe.boss else 1000 if foe.boss == "final" else 400) * (4 if foe.elite else 1) + (powers.chain if powers.chain >= 3 else 0)
	var rules: Dictionary = Save.book.economy
	var coins := 3 if foe.elite else 0
	if rng.randf() < rules.coinDropChance * 3.0: coins += rng.randi_range(rules.coinDropAmount[0], rules.coinDropAmount[1])
	if foe.boss:
		Save.track("boss")
		coins = roundi((rules.bossBonus.base + rules.bossBonus.perStage * stage) * (rules.bossBonus.finalMult if foe.boss == "final" else rules.bossBonus.miniShare))
		say(Words.t("bz.defeated" if foe.boss == "final" else "bz.capDefeated"), Words.t("bz.coins", { n = coins }))
	if foe.boss or foe.elite:
		_slow = 0.35 if foe.elite else 0.8
		shake = 0.7
	if coins > 0: pay(coins)


# ------------------------------------------------------------------ shared by all parts

func say(text: String, sub := "") -> void:
	message = text
	message_sub = sub
	message_time = 2.4


func nearest(from: Vector3, within: float) -> Unit:
	var best: Unit = null
	for foe in foes:
		if foe.dead > 0.0: continue
		var far := foe.pos.distance_to(from) - foe.radius
		if far < within:
			within = far
			best = foe
	return best


func around(from: Vector3, within: float) -> Array[Unit]:
	return foes.filter(func(foe: Unit) -> bool: return foe.dead == 0.0 and foe.pos.distance_to(from) - foe.radius < within)


static func turn(facing: float, to: Vector3, delta: float, quick: float) -> float:
	return lerp_angle(facing, atan2(to.x, to.z), 1.0 - exp(-quick * delta))


func _push_apart() -> void:
	var all: Array = foes.filter(func(u: Unit) -> bool: return u.dead == 0.0)
	if hero.dead == 0.0: all.append(hero)
	for i in all.size():
		for j in range(i + 1, all.size()):
			var a: Unit = all[i]
			var b: Unit = all[j]
			var gap := b.pos - a.pos
			var short := a.radius + b.radius - gap.length()
			if short <= 0.0: continue
			var way := gap.normalized() if gap.length() > 0.01 else Vector3.RIGHT
			var share := a.radius ** 3 / (a.radius ** 3 + b.radius ** 3) # the bigger one hardly moves
			a.pos -= way * short * (1.0 - share)
			b.pos += way * short * share


func _place(u: Unit, delta: float) -> void:
	if u.dead > 0.0:
		u.body.position = stand(u) + Vector3.DOWN * maxf(u.dead - 1.4, 0.0) * 2.0 * float(u != hero)
		if shore: _wade(u, delta)
		return
	u.body.position = stand(u)
	if shore: _wade(u, delta)
	u.body.rotation.y = _legs if u == hero else u.facing
	if u == hero:
		u.body.twist = angle_difference(_legs, u.facing)
		u.body.go(u.speed_now.length(), delta, angle_difference(_legs, atan2(u.speed_now.x, u.speed_now.z)))
	elif u.frozen <= 0.0: u.body.go(u.speed_now.length(), delta)


## Rises out of the sea, drags foam along, splashes when it surfaces.
func _wade(u: Unit, delta: float) -> void:
	if u.rise > 0.0:
		u.rise = maxf(u.rise - delta * 4.5, 0.0)
		if u.rise < 0.9 and not u.surfaced:
			u.surfaced = true
			Shore.splash(self, u.pos, 1.0 + u.radius)
	if not u.wake: u.wake = Shore.wake(u.body)
	var wet := clampf((Shore.SEA - 0.02 - stand(u).y) * 6.0 + float(u.kind == "ship"), 0.0, 1.0) * float(u.dead < 1.2 and u.rise < 1.2)
	u.wake.visible = wet > 0.02
	if not u.wake.visible: return
	u.wake.global_position = Vector3(u.pos.x, Shore.SEA + 0.04, u.pos.z)
	u.wake.scale = Vector3.ONE * (u.radius * 1.7 + 0.55 + 0.04 * u.speed_now.length())
	u.wake.set_instance_shader_parameter("strong", wet)


func _move_camera(delta: float) -> void:
	var ahead := Vector3(0, 0, -8.0 if shore else -6.4)
	var want := Vector3(lerpf(center(hero.pos.z - 4.0), hero.pos.x, 0.6), 0, hero.pos.z) + ahead
	if mode == Mode.DEFEND: want = Vector3(hero.pos.x * 0.12, 0, -13.6 if shore else -7.0) # stands still: the whole lane, from the gate to where they come from
	if mode == Mode.MARCH: want.z = maxf(want.z, road_end + 5.0) # the gate at the end is seen from the front
	_look = _look.lerp(want, 1.0 - exp(-5.0 * delta))
	shake = move_toward(shake, 0.0, delta * 1.4)
	var jolt := Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), 0) * shake * 0.35
	var back := Vector3(0, 11.2, 23.6) if shore else Vector3(0, 18.0, 15.0) # by the sea one looks out to the horizon
	var ground := lift(_look) if not shore else _look
	_air.position = ground + Vector3(0, 0, -4)
	camera.position = ground + back + jolt
	camera.look_at(ground + jolt * 0.5 + Vector3(0, 0.6, 0))
	if not won or mode == Mode.MARCH: return
	_swing = move_toward(_swing, 1.0, delta / 2.2)
	var part := smoothstep(0.0, 1.0, _swing)
	var target := ground.lerp(gate.position + Vector3(0, 1.4, -2.0), part)
	camera.position = target + back.lerp(Vector3(0, 7.5, 15.5), part).rotated(Vector3.UP, PI * part)
	camera.look_at(target)


static var _shapes := {}

## look: color, ball, small, big, throws (the weapon that flies), pierce (foes it passes), homing, slows, crit.
func shoot(from: Vector3, way: Vector3, fast: float, damage: float, ours: bool, look := {}) -> void:
	if not _shapes.has("ball"):
		for shape: String in ["ball", "bolt", "small"]:
			_shapes[shape] = SphereMesh.new() if shape == "ball" else BoxMesh.new()
			if shape != "ball": _shapes[shape].size = { bolt = Vector3(0.17, 0.17, 1.1), small = Vector3(0.09, 0.09, 0.6) }[shape]
		_shapes.ball.radius = 0.2
		_shapes.ball.height = 0.4
		_shapes.ball.radial_segments = 12
		_shapes.ball.rings = 6
	var color: Color = look.get("color", Color("fff0b0") if ours else Color(1.0, 0.35, 0.1))
	var node := MeshInstance3D.new()
	node.mesh = _shapes["ball" if look.get("ball", not ours) else "small" if look.has("small") else "bolt"]
	node.material_override = _shapes.get_or_add(color, shine(color))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	if look.get("big", false): node.scale = Vector3.ONE * 1.7
	if look.get("throws", "") != "": _arm(node, look.throws)
	if ours: _trail(node, color, 1.2 if look.has("small") else 3.2, 0.17 if look.has("small") else 0.42 if look.get("throws", "") != "2H_Axe" else 0.7)
	if not ours: # a halo, so nobody overlooks it
		var halo := MeshInstance3D.new()
		halo.mesh = _shapes.ball
		halo.scale = Vector3.ONE * 1.9
		halo.material_override = _shapes.get_or_add([color], shine(Color(color, 0.3)))
		halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(halo)
	way.y = 0.0
	from.y = 0.0
	way = way.normalized() * fast
	node.position = lift(from) + Vector3(0, look.get("high", 1.2), 0)
	node.rotation.y = atan2(way.x, way.z)
	var shot := { node = node, at = from, way = way, damage = damage, ours = ours, left = (20.0 if ours else 26.0) / fast, met = [], pierce = 0 }
	shot.merge(look, true)
	_shots.append(shot)


## A tail of light that grows thin behind the shot.
func _trail(node: Node3D, color: Color, long: float, wide: float) -> void:
	if not _shapes.has("trail"):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for flat: Vector3 in [Vector3.RIGHT, Vector3.UP]:
			for side: float in [-1.0, 1.0]: # bright along the middle, nothing at the rim and the end
				for corner: Array in [[Vector3.ZERO, 0.95], [flat * side, 0.0], [Vector3(0, 0, -1), 0.0], [Vector3.ZERO, 0.95], [flat * side, 0.0], [Vector3(0, 0, 0.18), 0.0]]:
					st.set_color(Color(1, 1, 1, corner[1]))
					st.add_vertex(corner[0])
		_shapes.trail = st.commit()
	var key := "trail" + color.to_html()
	if not _shapes.has(key):
		var light := shine(Color(color, 0.95))
		light.vertex_color_use_as_albedo = true
		light.cull_mode = BaseMaterial3D.CULL_DISABLED
		_shapes[key] = light
	var tail := MeshInstance3D.new()
	tail.mesh = _shapes.trail
	tail.material_override = _shapes[key]
	tail.scale = Vector3(wide, wide, long)
	tail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(tail)


## A short white flash where a shot leaves or lands.
func flash(at: Vector3, color: Color, big: float) -> void:
	var node := MeshInstance3D.new()
	if not _shapes.has("star"):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 16:
			for k in 3:
				var a := (i + (k - 1 if k > 0 else 0)) * TAU / 16.0
				st.add_vertex(Vector3.ZERO if k == 0 else Vector3(sin(a), cos(a), 0) * (1.0 if (i + k - 1) % 2 else 0.38))
		_shapes.star = st.commit()
	node.mesh = _shapes.star
	var light := shine(Color(color.lightened(0.5), 0.95))
	light.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	light.billboard_keep_scale = true
	light.cull_mode = BaseMaterial3D.CULL_DISABLED
	light.no_depth_test = true
	node.material_override = light
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.position = lift(at)
	node.scale = Vector3.ONE * big * 0.5
	add_child(node)
	var t := node.create_tween().set_parallel()
	t.tween_property(node, "scale", Vector3.ONE * big, 0.07)
	t.tween_property(light, "albedo_color:a", 0.0, 0.13)
	t.chain().tween_callback(node.queue_free)


## The hero's own weapon flies, with a streak of light behind it.
func _arm(node: MeshInstance3D, what: String) -> void:
	var thing := MeshInstance3D.new()
	if what == "crystal":
		if not _shapes.has(what):
			_shapes[what] = SphereMesh.new()
			_shapes[what].radius = 0.2
			_shapes[what].height = 1.0
			_shapes[what].radial_segments = 5
			_shapes[what].rings = 1
		thing.mesh = _shapes[what]
		thing.material_override = node.material_override
		thing.rotation.x = PI / 2.0
	else:
		var weapon: MeshInstance3D = hero.body.find_children(what, "MeshInstance3D", true, false)[0]
		thing.mesh = weapon.mesh
		thing.material_override = weapon.material_override
		thing.scale = Vector3.ONE * (0.95 if what == "2H_Axe" else 1.25)
		thing.rotation = Vector3(PI / 2.0, 0, 0) # flat, so it is seen from above
	thing.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if what != "crystal": node.mesh = null
	var turning := Node3D.new()
	node.add_child(turning)
	turning.add_child(thing)


func eat_shots(at: Vector3, wide: float) -> void:
	for s in _shots: if not s.ours and at.distance_to(s.at) < wide: s.left = 0.0


func shots_near(at: Vector3, wide: float) -> int:
	return _shots.filter(func(s: Dictionary) -> bool: return not s.ours and at.distance_to(s.at) < wide).size()


func _fly_shots(delta: float) -> void:
	for i in _shots.size(): # what is added meanwhile flies from the next frame on
		var s := _shots[i]
		if s.get("homing", false):
			var target := nearest(s.at, 7.0)
			if target:
				var a := rotate_toward(atan2(s.way.x, s.way.z), atan2(target.pos.x - s.at.x, target.pos.z - s.at.z), delta * 6.0)
				s.way = Vector3(sin(a), 0, cos(a)) * s.way.length()
				s.node.rotation.y = a
		s.at += s.way * delta
		s.left -= delta
		if trouble.bend(s, delta): s.left = 0.0
		elif s.ours: _strike_foes(s)
		elif helpers.stops(s.at): s.left = 0.0
		elif hero.dead == 0.0 and hero.pos.distance_to(s.at) < 0.6:
			hurt_hero(s.damage)
			s.left = 0.0
		if s.get("throws", "") == "2H_Axe": s.node.get_child(0).rotation.y += TAU * HEROES[1].spin * delta
		s.node.position = lift(s.at) + Vector3(0, s.get("high", 1.2), 0)
		if s.left <= 0.0:
			if shore and s.met.is_empty() and Shore.floor_at(Vector2(s.at.x, s.at.z), shore.march) < Shore.SEA: Shore.splash(self, s.at, 0.8)
			s.node.queue_free()
	_shots = _shots.filter(func(s: Dictionary) -> bool: return s.left > 0.0)


func _strike_foes(s: Dictionary) -> void:
	for foe in foes:
		if foe.dead > 0.0 or foe in s.met or foe.pos.distance_to(s.at) > foe.radius + (0.55 if s.get("throws", "") == "2H_Axe" else 0.35): continue
		if s.get("slows", false): foe.slowed = maxf(foe.slowed, 1.6)
		s.met.append(foe)
		flash(s.at + Vector3(0, 1.2, 0), s.get("color", Color("fff0b0")), 0.75)
		hit(foe, s.damage, s.way.normalized() * 3.0, s.get("crit", false))
		if s.met.size() > s.pierce:
			s.left = 0.0
			return


## A streak of light between two points.
func beam(from: Vector3, to: Vector3, color: Color) -> void:
	var node := MeshInstance3D.new()
	node.mesh = BoxMesh.new()
	node.mesh.size = Vector3(0.11, 0.11, 1.0)
	node.material_override = shine(color)
	add_child(node)
	from = lift(from)
	to = lift(to)
	node.position = (from + to) * 0.5
	if from.distance_to(to) > 0.05: node.look_at(to)
	node.scale.z = maxf(from.distance_to(to), 0.05)
	var tween := node.create_tween()
	tween.tween_property(node, "scale:x", 0.05, 0.22)
	tween.tween_callback(node.queue_free)


## A red circle on the ground: a heavy blow lands here.
func mark(at: Vector3, wide: float, seconds: float, blast := 0.0, color := Color(1.0, 0.12, 0.08, 0.38)) -> void:
	var disc := MeshInstance3D.new()
	disc.mesh = CylinderMesh.new()
	disc.mesh.top_radius = 1.0
	disc.mesh.bottom_radius = 1.0
	disc.mesh.height = 0.02
	disc.material_override = shine(color)
	disc.position = lift(at) + Vector3(0, 0.05, 0)
	add_child(disc)
	_marks.append({ node = disc, wide = wide, left = seconds, all = seconds, at = at, blast = blast })


func _run_marks(delta: float) -> void:
	for m in _marks:
		m.left -= delta
		var full: float = m.wide * (1.0 - 0.75 * maxf(m.left, 0.0) / m.all)
		m.node.scale = Vector3(full, 1, full)
		if m.left > 0.0: continue
		m.node.queue_free()
		if m.blast > 0.0: _erupt(m.at, m.wide, m.blast)
	_marks = _marks.filter(func(m: Dictionary) -> bool: return m.left > 0.0)


## Water shoots up: it hurts everyone who stands there.
func _erupt(at: Vector3, wide: float, damage: float) -> void:
	if at.distance_to(hero.pos) < 20.0: sound("power_2", -8.0)
	ring(at, wide, Color(0.6, 0.95, 1.0))
	var jet := Rift.bubbles(26, Vector3(wide * 0.4, 0.1, wide * 0.4), 9.0, 0.17)
	jet.preprocess = 0.0
	jet.lifetime = 0.55
	jet.one_shot = true
	jet.explosiveness = 0.75
	jet.position = lift(at)
	add_child(jet)
	jet.finished.connect(jet.queue_free)
	if hero.pos.distance_to(at) < wide + 0.3: hurt_hero(damage)
	for foe in around(at, wide): if not foe.boss: hit(foe, foe.hp_max * 0.4, (foe.pos - at).normalized() * 6.0)


func _vents(delta: float) -> void:
	_vent_clock -= delta
	if _vent_clock > 0.0 or over: return
	_vent_clock = 3.4
	for vent: Array in Rift.VENTS:
		if absf(vent[0] - hero.pos.z) < 18.0: mark(Vector3(center(vent[0]) + vent[1], 0, vent[0]), 1.6, 1.1, 14.0)


static func shine(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color
	if color.a < 1.0: material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return material


func ring(at: Vector3, wide: float, color: Color) -> void:
	var ring := MeshInstance3D.new()
	ring.mesh = TorusMesh.new()
	ring.mesh.inner_radius = 0.86
	ring.mesh.outer_radius = 1.0
	var material := shine(Color(color, 0.85))
	ring.material_override = material
	ring.position = lift(at) + Vector3(0, 0.15, 0)
	ring.scale = Vector3(0.3, 0.3, 0.3)
	add_child(ring)
	var tween := ring.create_tween().set_parallel()
	tween.tween_property(ring, "scale", Vector3(wide, 0.6, wide), 0.35).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(material, "albedo_color:a", 0.0, 0.45)
	tween.chain().tween_callback(ring.queue_free)


func burst(at: Vector3, color: Color, amount: int, fast: float, big: float) -> void:
	var p := CPUParticles3D.new()
	p.mesh = SphereMesh.new()
	p.mesh.radius = big
	p.mesh.height = big * 2.0
	p.mesh.radial_segments = 6
	p.mesh.rings = 3
	p.material_override = shine(color)
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = amount
	p.lifetime = 0.5
	p.spread = 80.0
	p.direction = Vector3.UP
	p.initial_velocity_min = fast * 0.4
	p.initial_velocity_max = fast
	p.gravity = Vector3(0, -7, 0)
	var shrink := Curve.new()
	shrink.add_point(Vector2(0, 1))
	shrink.add_point(Vector2(1, 0))
	p.scale_amount_curve = shrink
	p.position = lift(at)
	add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)


## Sounds with several takes are named hit_1, hit_2, ...
func sound(what: String, loud := 0.0) -> void:
	var file := "res://assets/sfx/%s.ogg" % what
	if not ResourceLoader.exists(file): file = "res://assets/sfx/%s_%d.ogg" % [what, rng.randi_range(1, 3)]
	var player: AudioStreamPlayer = _sounds.get(what)
	if not player:
		player = AudioStreamPlayer.new()
		player.max_polyphony = 4
		add_child(player)
		_sounds[what] = player
	player.stream = load(file)
	player.volume_db = loud
	player.pitch_scale = rng.randf_range(0.93, 1.07)
	player.play()
