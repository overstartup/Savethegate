class_name Trouble
extends Node3D
## What makes a level harder: raider ships, rolling boulders, bosses that fire volleys, and each stage's own twist.

const TWISTS := ["current", "", "sand", "crystal", "lava", "feather", "spore", "portal", "", "fog", "rock", "vine"]

var g: Game
var twist := ""
var feather_left := 0.0
var rooted := 0.0
var gust := 0.0

var _part := 0.0 ## 0..1: how strong the twist is in this level
var _clock := { ship = 6.0, boulder = 5.0, twist = 3.0, siege = 9.0 }
var _things: Array[Dictionary] = [] ## crystals, feathers, pods, bulbs, star portals
var _boulders: Array[Dictionary] = []
var _zones: Array[Dictionary] = [] ## clouds of spores
var _rocks: Array[Dictionary] = []
var _balls: Array[Dictionary] = [] ## cannon balls of the fleet


func _ready() -> void:
	if g.lis < 1 or g.run.twist() != "": return
	twist = TWISTS[g.stage]
	_part = (g.lis - 1) / 8.0
	if twist != "" and not Save.data.twists.has(twist):
		Save.data.twists[twist] = true
		g.say(Words.t("sx.t." + twist), Words.t("sx.s." + twist))


func tick(delta: float) -> void:
	feather_left = maxf(feather_left - delta, 0.0)
	rooted = maxf(rooted - delta, 0.0)
	_run_things(delta)
	_run_boulders(delta)
	_run_balls(delta)
	if g.over: return
	for key: String in _clock: _clock[key] -= delta
	if g.shore and _clock.siege <= 0.0:
		_clock.siege = g.rng.randf_range(6.5, 9.5)
		_siege()
	if g.run.level >= 1 and _clock.ship <= 0.0 and not (g.shore and g.mode == Game.Mode.DEFEND): # there they bring the waves
		_clock.ship = g.rng.randf_range(12.0, 16.0) if g.shore else g.rng.randf_range(7.0, 11.0)
		if _ships().size() < 2: _launch()
	if Save.book.levels[g.run.level].moving and _clock.boulder <= 0.0:
		_clock.boulder = g.rng.randf_range(7.0, 11.0)
		var node := Helpers.model("boulder", 1.0)
		add_child(node)
		var z := g.hero.pos.z - 17.0
		_boulders.append({ node = node, at = Vector3(g.center(z) + g.rng.randf_range(-4.6, 4.6), 0, z), fast = 3.6 + 1.4 * _part })
	if twist != "": _run_twist()
	gust = move_toward(gust, 0.0, delta * 1.6)


func _launch() -> void:
	var side := -1.0 if g.rng.randf() < 0.5 else 1.0
	if g.shore and g.shore.march: side = 1.0 # the sea lies on the right
	var z := g.hero.pos.z - 24.0
	var ship := g.spawn("ship", Vector3(g.center(z) + side * LANE, 0, z))
	ship.awake = true
	ship.facing = 0.0
	ship.anchor = -13.0 if g.mode == Game.Mode.DEFEND else g.hero.pos.z - 11.0
	if g.shore: for i in 2: ship.crew.append(g._pick(Save.book.levels[g.run.level].spawns))


func _ships() -> Array[Unit]:
	return g.foes.filter(func(u: Unit) -> bool: return u.kind == "ship" and u.dead == 0.0)


## A raider leaves the fleet with a flock aboard, anchors before the beach and lets it jump. False: the flock comes out of the sea instead.
func land(kinds: Array) -> bool:
	var ships := _ships()
	if ships.size() >= 2 or g.rng.randf() > 0.65: return false
	var side := -signf(ships[0].pos.x) if ships else -1.0 if g.rng.randf() < 0.5 else 1.0
	var ship := g.spawn("ship", Vector3(side * 6.5, 0, -58.0))
	ship.awake = true
	ship.facing = 0.0
	ship.anchor = -23.5
	ship.crew = kinds.duplicate()
	return true


## In to the beach, broadside to it while the crew jumps and the guns fire, then back out to sea.
func _raid(ship: Unit, delta: float) -> void:
	var side := signf(ship.pos.x)
	var there := absf(ship.anchor - ship.pos.z) < 2.0
	if there: ship.volley += delta
	var leaves := ship.crew.is_empty() and ship.volley > 7.0 or g.over
	var want := -64.0 if leaves else ship.anchor
	ship.speed_now.z = lerpf(ship.speed_now.z, clampf((want - ship.pos.z) * 0.35, -1.0, 1.0) * 10.0, 1.0 - exp(-2.0 * delta))
	ship.pos.z += ship.speed_now.z * delta
	ship.pos.x = lerpf(ship.pos.x, side * 4.4, 1.0 - exp(-0.8 * delta))
	ship.facing = lerp_angle(ship.facing, PI * side if leaves else side * -1.25 if there else 0.0, 1.0 - exp(-1.8 * delta))
	if leaves:
		if ship.pos.z < -60.0: ship.dead = 9.0 # gone: no reward
		return
	if not there: return
	ship.help -= delta
	if ship.crew and ship.help <= 0.0:
		ship.help = 0.45
		overboard(ship)
	_guns(ship, delta, 2.0)


func _guns(ship: Unit, delta: float, slower := 1.0) -> void:
	ship.cooldown -= delta
	if ship.cooldown > 0.0 or g.over: return
	ship.cooldown = ship.rest * slower
	var way := (g.hero.pos - ship.pos).normalized()
	for spread: float in [-0.12, 0.12]: g.shoot(ship.pos + way * 1.5, way.rotated(Vector3.UP, spread), 7.0, ship.damage, false)
	g.sound("wall", -12.0)
	if not g.shore: return
	ship.body.recoil(-signf(way.x))
	g.flash(ship.pos + way * 1.8 + Vector3(0, 1.5, 0), Color("ffb03a"), 1.6)
	g.burst(ship.pos + way * 1.8 + Vector3(0, 1.4, 0), Color(0.95, 0.95, 0.95, 0.6), 10, 2.0, 0.3)


## The next one of the crew jumps over the rail toward the beach.
func overboard(ship: Unit) -> void:
	var one := g.spawn(ship.crew.pop_front(), ship.pos)
	one.awake = true
	one.leap = 1.0
	one.leap_from = ship.pos
	var z := ship.pos.z + g.rng.randf_range(2.6, 4.2)
	one.leap_to = Vector3(clampf(ship.pos.x + g.rng.randf_range(-2.4, 2.4) - 2.0 * signf(ship.pos.x - g.center(z)), g.center(z) - Game.ROAD_HALF, g.center(z) + Game.ROAD_HALF), 0, z)
	one.lane = one.leap_to.x - g.center(z)
	one.facing = 0.0
	jump(one, 0.0)


func jump(one: Unit, delta: float) -> void:
	one.leap = maxf(one.leap - delta / 0.75, 0.0)
	var k := 1.0 - one.leap
	one.pos = one.leap_from.lerp(one.leap_to, k)
	one.rise = -(2.0 * (1.0 - k) + 7.0 * k * (1.0 - k)) # negative: in the air
	if one.leap > 0.0: return
	one.rise = 0.0
	one.surfaced = true
	Shore.splash(g, one.pos, 1.0 + one.radius)


## A ship of the fleet on the horizon fires: a red disc shows where the ball comes down.
func _siege() -> void:
	var near := g.shore.fleet.filter(func(v: Vessel) -> bool: return absf(v.position.z - g.hero.pos.z + 20.0) < 45.0) if g.shore.march else g.shore.fleet
	if near.is_empty(): return
	var ship: Vessel = near[g.rng.randi() % near.size()]
	var to := g.hero.pos + g.hero.speed_now * 0.7 + Vector3(g.rng.randf_range(-1.5, 1.5), 0, g.rng.randf_range(-1.5, 1.0))
	to.x = clampf(to.x, g.center(to.z) - Game.ROAD_HALF, g.center(to.z) + Game.ROAD_HALF)
	var from := ship.position + (to - ship.position).normalized() * 3.0 + Vector3(0, 3.0, 0)
	ship.recoil(1.0)
	g.flash(from, Color("ffb03a"), 5.0)
	g.burst(from, Color(0.95, 0.95, 0.95, 0.75), 16, 4.0, 0.9)
	g.sound("wall", -5.0)
	const FLIGHT := 2.0
	g.mark(to, 1.5, FLIGHT, (0.09 + 0.01 * g.lis) * g.hero.hp_max)
	var node := MeshInstance3D.new()
	node.mesh = SphereMesh.new()
	node.mesh.radius = 0.42
	node.mesh.height = 0.84
	node.material_override = Game.shine(Color("2b2f3a"))
	add_child(node)
	g._trail(node, Color("ff8a2a"), 3.4, 0.7)
	node.position = from
	_balls.append({ node = node, from = from, to = g.lift(to), left = FLIGHT, all = FLIGHT })


func _run_balls(delta: float) -> void:
	for b in _balls:
		b.left -= delta
		var k: float = 1.0 - maxf(b.left, 0.0) / b.all
		var at: Vector3 = b.from.lerp(b.to, k) + Vector3.UP * 26.0 * k * (1.0 - k)
		if at.distance_to(b.node.position) > 0.01: b.node.look_at_from_position(at, b.node.position) # the trail points back
		if b.left > 0.0: continue
		g.burst(b.to, Color("f2c879"), 18, 7.0, 0.16)
		g.flash(b.to + Vector3(0, 0.8, 0), Color("ffb03a"), 2.2)
		g.shake = maxf(g.shake, 0.25)
		b.node.queue_free()
	_balls = _balls.filter(func(b: Dictionary) -> bool: return b.left > 0.0)


const LANE := 7.3 ## the open water beside the road

## Ships come down the open water beside the road, stay a while at one place with their broadside to him, and fire two shots at a time.
func sail(ship: Unit, delta: float) -> void:
	if g.shore and g.mode == Game.Mode.DEFEND:
		_raid(ship, delta)
		return
	var side := signf(ship.pos.x - g.center(ship.pos.z))
	ship.volley += delta
	var stay := ship.volley < 14.0 and not g.over and g.hero.pos.z > ship.anchor - 3.0
	var want := ship.anchor if stay else g.hero.pos.z + 30.0
	ship.speed_now.z = lerpf(ship.speed_now.z, clampf(want - ship.pos.z, -1.0, 1.0) * ship.speed * 2.6, 1.0 - exp(-2.0 * delta))
	ship.pos.z += ship.speed_now.z * delta
	var turn := side * -0.55 if stay and absf(want - ship.pos.z) < 5.0 else 0.0
	ship.facing = lerp_angle(ship.facing, turn, 1.0 - exp(-1.6 * delta))
	ship.pos.x = lerpf(ship.pos.x, g.center(ship.pos.z) + side * LANE, 0.1)
	ship.help -= delta
	if ship.crew and stay and ship.help <= 0.0 and absf(want - ship.pos.z) < 3.0:
		ship.help = 0.6
		overboard(ship)
	if ship.pos.distance_to(g.hero.pos) < 18.0: _guns(ship, delta)
	if ship.pos.z > g.hero.pos.z + 11.0: ship.dead = 9.0 # gone: no reward


# ------------------------------------------------------------------ bosses

func volley(boss: Unit, delta: float) -> void:
	boss.volley -= delta
	if boss.volley > 0.0 or g.over: return
	var angry := boss.hp < boss.hp_max * 0.5
	boss.turns += 1
	var to := g.hero.pos - boss.pos
	var aim := atan2(to.x, to.z)
	var fire := func(count: int, wide: float, from: float) -> void:
		for i in count: g.shoot(boss.pos, Vector3(0, 0, 1).rotated(Vector3.UP, from + wide * (i / float(maxi(count - 1, 1)) - 0.5)), 6.5, boss.damage * 0.45, false, { color = Color("ff5ad0"), ball = true })
	if boss.boss == "captain":
		fire.call(5, 0.9, aim)
		boss.volley = 3.6
	elif boss.boss == "warlord":
		fire.call(9, 2.0, aim)
		boss.volley = 3.8
	elif angry: # a spiral
		fire.call(4, TAU * 0.75, boss.turns * 0.33)
		boss.volley = 0.28 if boss.turns % 12 else 3.0
	elif boss.turns % 2:
		fire.call(10 + 4 * mini(g.stage, 1), TAU * 0.9, aim)
		boss.volley = 2.8
	else:
		fire.call(3 + 2 * mini(g.stage, 1), 0.5, aim)
		boss.volley = 2.4
	g.sound("power_1", -8.0)
	if boss.boss == "final" and boss.turns % 6 == 0: g.call_deep(boss)


# ------------------------------------------------------------------ boulders

func _run_boulders(delta: float) -> void:
	for b in _boulders:
		b.at.z += b.fast * delta
		b.at.x = clampf(b.at.x, g.center(b.at.z) - 4.0, g.center(b.at.z) + 4.0)
		b.node.position = g.lift(b.at) + Vector3(0, 0.75, 0)
		b.node.rotation.x += b.fast * delta / 0.8
		var to: Vector3 = g.hero.pos - b.at
		if to.length() < 1.25 and g.hero.dead == 0.0: g.hero.pos = b.at + to.normalized() * 1.25
		for wall in g.helpers.walls:
			if absf(b.at.z - wall.at.z) < 0.9 and absf(b.at.x - wall.at.x) < 1.9:
				wall.hp -= 30.0
				b.at.z = 99.0
		if b.at.z > minf(g.hero.pos.z + 9.0, 1.6):
			b.gone = true
			g.burst(b.node.position * Vector3(1, 0, 1), Color(0.35, 0.5, 0.5), 18, 4.0, 0.2)
			b.node.queue_free()
	_boulders = _boulders.filter(func(b: Dictionary) -> bool: return not b.has("gone"))


# ------------------------------------------------------------------ the stage's twist

## Moves our shots in the sea current; feels for boulders, crystals, pods, bulbs and star portals. True: the shot is used up.
func bend(shot: Dictionary, delta: float) -> bool:
	var at: Vector3 = shot.at
	if shot.ours and twist == "current": shot.at.x += sin(g.time * 0.45 + 0.6) * (1.6 + 2.4 * _part) * delta
	for b in _boulders: if at.distance_to(b.at) < 0.85: return true
	if not shot.ours: return false
	for t in _things:
		if at.distance_to(t.at) > 0.75 or shot.get("last") == t: continue
		match t.kind:
			"crystal":
				if shot.get("split", false): continue
				for spread: float in [-0.35, 0.0, 0.35]: g.shoot(at, shot.way.rotated(Vector3.UP, spread), shot.way.length(), shot.damage * 0.6, true, { split = true, color = Color("d8a2ff") })
				return true
			"spore", "vine":
				pop(t)
				return true
			"portal":
				var other: Dictionary = _things.filter(func(o: Dictionary) -> bool: return o.kind == "portal" and o != t).front() if _things.size() > 1 else t
				shot.at = other.at
				shot.last = other
				shot.left += 0.3
	return false


func pop(t: Dictionary) -> void:
	t.left = 0.0
	g.sound("step_light")
	if t.kind != "spore":
		g.burst(t.at + Vector3.UP * 0.5, Color("6ed45a"), 16, 4.0, 0.14)
		return
	g.ring(t.at, 3.2, Color("a8ff9a"))
	var cloud := Rift.bubbles(24, Vector3(2.2, 0.3, 2.2), 0.4, 0.3)
	cloud.material_override = Game.shine(Color(0.6, 1.0, 0.5, 0.22))
	cloud.position = g.lift(t.at) + Vector3(0, 0.5, 0)
	add_child(cloud)
	_zones.append({ node = cloud, at = t.at, left = 4.0 })


func _put(kind: String, shape: Mesh, color: Color, seconds: float, high: float) -> void:
	var z := g.hero.pos.z - g.rng.randf_range(3.0, 9.0)
	if g.mode == Game.Mode.DEFEND: z = g.rng.randf_range(-14.0, -4.0)
	elif z < g.road_end + 5.0: return
	var node := MeshInstance3D.new()
	node.mesh = shape
	node.material_override = Game.shine(color)
	add_child(node)
	var at := Vector3(g.center(z) + g.rng.randf_range(-4.8, 4.8), 0, z)
	node.position = g.lift(at) + Vector3(0, high, 0)
	_things.append({ kind = kind, node = node, at = at, left = seconds })


func _run_twist() -> void:
	if twist == "fog":
		for foe in g.foes: foe.body.visible = foe.boss != "" or foe.dead > 0.0 or foe.pos.distance_to(g.hero.pos) < 7.5 - 1.5 * _part
		return
	if _clock.twist > 0.0: return
	_clock.twist = g.rng.randf_range(4.5, 7.0) - 1.5 * _part
	var ball := SphereMesh.new()
	match twist:
		"sand":
			gust = (3.0 + 1.5 * _part) * (1.0 if g.rng.randf() < 0.5 else -1.0)
			var dust := Rift.bubbles(40, Vector3(7, 1, 7), 0.5, 0.12)
			dust.material_override = Game.shine(Color(0.95, 0.8, 0.5, 0.4))
			dust.direction = Vector3(signf(gust), 0, 0)
			dust.initial_velocity_max = 9.0
			dust.initial_velocity_min = 5.0
			dust.lifetime = 1.4
			dust.one_shot = true
			dust.preprocess = 0.0
			dust.position = g.lift(g.hero.pos) + Vector3(0, 1, -4)
			add_child(dust)
			dust.finished.connect(dust.queue_free)
		"lava", "rock":
			for i in 2 + int(_part * 2.0):
				var at := g.hero.pos + Vector3(g.rng.randf_range(-3.5, 3.5), 0, g.rng.randf_range(-6.0, 1.0)) * (0.0 if i == 0 else 1.0)
				g.mark(at, 1.5, 1.8, 0.2 * g.hero.hp_max, Color(1.0, 0.4, 0.05, 0.45) if twist == "lava" else Color(0.1, 0.08, 0.08, 0.5))
				if twist == "rock":
					var rock := Helpers.model("boulder", 0.8)
					add_child(rock)
					_rocks.append({ node = rock, at = at, left = 1.8 })
		"crystal":
			var prism := PrismMesh.new()
			prism.size = Vector3(0.9, 1.9, 0.9)
			_put("crystal", prism, Color("d8a2ff"), 10.0, 0.9)
		"feather":
			ball.radius = 0.18
			ball.height = 0.9
			_put("feather", ball, Color("ffd84a"), 8.0, 0.9)
		"spore":
			ball.radius = 0.5
			ball.height = 1.0
			_put("spore", ball, Color("a8ff9a"), 12.0, 0.5)
		"vine":
			ball.radius = 0.45
			ball.height = 1.0
			_put("vine", ball, Color("3f9a3a"), 12.0, 0.45)
		"portal":
			if _things.is_empty():
				for i in 2:
					var torus := TorusMesh.new()
					torus.inner_radius = 0.6
					torus.outer_radius = 0.78
					_put("portal", torus, Color("b08aff"), 12.0, 1.1)


func _run_things(delta: float) -> void:
	for t in _things:
		t.left -= delta
		t.node.rotation.y += delta * 1.5
		var near: bool = g.hero.dead == 0.0 and g.hero.pos.distance_to(t.at) < 1.2
		if near and t.kind == "feather":
			feather_left = 3.0
			t.left = 0.0
			g.say(Words.t("sx.fast"))
			g.sound("reward", -4.0)
		elif near and t.kind == "vine" and g.helpers.shield_left <= 0.0:
			rooted = 1.0 + 0.6 * _part
			g.say(Words.t("sx.rooted"))
			pop(t)
		if t.left <= 0.0: t.node.queue_free()
	_things = _things.filter(func(t: Dictionary) -> bool: return t.left > 0.0)
	for r in _rocks:
		r.left -= delta
		r.node.position = g.lift(r.at) + Vector3(0, 0.6 + maxf(r.left, 0.0) * 11.0, 0)
		if r.left <= 0.0: r.node.queue_free()
	_rocks = _rocks.filter(func(r: Dictionary) -> bool: return r.left > 0.0)
	for z in _zones:
		z.left -= delta
		for foe in g.around(z.at, 3.2): foe.slowed = maxf(foe.slowed, 0.3)
		if z.left <= 0.0: z.node.queue_free()
	_zones = _zones.filter(func(z: Dictionary) -> bool: return z.left > 0.0)
