class_name Powers
extends Node3D
## In-run growth: gems, what the power cards do, orbit blades, lightning, seekers, frost nova, kill chain with FEVER, gift portals, the hero's rank abilities.

## how often it can be taken, how likely it is dealt, colour
const CARDS := {
	multishot = [1, 4, Color("7fd8ff")], rapid = [5, 4, Color("ffd23d")], power = [5, 4, Color("ff7ad9")], pierce = [3, 3, Color("c8a2ff")],
	orbit = [3, 3, Color("9ae6ff")], chain = [3, 3, Color("bfe9ff")], seeker = [3, 3, Color("ff9a3d")], nova = [2, 2, Color("aef2ff")],
	magnet = [2, 2, Color("ffe680")], treasure = [99, 0, Color("ffd23d")],
}
const CHAIN_TIME := 2.5
const FEVER_AT := 8
const FEVER_TIME := 7.0

var g: Game
var chain := 0
var fever := 0.0
var gift_rate := 1.0 ## from a gift portal
var gift_left := 0.0
var portal := {}

var _chain_left := 0.0
var _fever_ready := true
var _gems: Array[Dictionary] = []
var _blades: Array[Node3D] = []
var _turn := 0.0
var _clock := { chain = 1.5, seeker = 1.0, nova = 3.0, star = 8.0, portal = 6.0 }
var _volleys := 0


## Three different cards, chosen before a level.
static func deal(run: Run, rng: RandomNumberGenerator) -> Array[String]:
	var pool := {}
	for key: String in CARDS:
		if CARDS[key][1] > 0 and run.has(key) < CARDS[key][0]: pool[key] = CARDS[key][1]
	var hand: Array[String] = []
	while hand.size() < 3 and pool.size() > 0:
		var sum := 0
		for key: String in pool: sum += pool[key]
		var at := rng.randi() % sum
		for key: String in pool:
			at -= pool[key]
			if at < 0:
				hand.append(key)
				pool.erase(key)
				break
	while hand.size() < 3: hand.append("treasure")
	return hand


func rate() -> float:
	return (1.0 + 0.2 * g.run.has("rapid")) * (1.4 if fever > 0.0 else 1.0) * (gift_rate if gift_left > 0.0 else 1.0)


func tick(delta: float) -> void:
	_run_gems(delta)
	_chain_left -= delta
	if _chain_left <= 0.0:
		chain = 0
		_fever_ready = true
	fever = maxf(fever - delta, 0.0)
	gift_left = maxf(gift_left - delta, 0.0)
	_run_blades(delta)
	if g.over and not portal.is_empty(): portal.node.visible = false
	if g.over or g.hero.dead > 0.0: return
	for key: String in _clock: _clock[key] -= delta
	_run_portal(delta)
	var n := g.run.has("chain")
	if n and _clock.chain <= 0.0:
		_clock.chain = 2.0 - 0.45 * (n - 1) if zap(g.hero.pos, 11.0, 2 + n * 2, 4.5, 2.2 * g.bolt(), Color("bfe9ff")) else 0.3
	n = g.run.has("seeker")
	if n and _clock.seeker <= 0.0 and g.nearest(g.hero.pos, 14.0):
		_clock.seeker = 1.7 - 0.35 * (n - 1)
		for i in n:
			g.shoot(g.hero.pos, Vector3(0, 0, 1).rotated(Vector3.UP, g.hero.facing + (i - (n - 1) * 0.5) * 0.9), 11.0, 2.5 * g.bolt(), true, { homing = true, color = Color("ff9a3d"), ball = true })
	n = g.run.has("nova")
	if n and _clock.nova <= 0.0 and g.nearest(g.hero.pos, 4.3 + 1.9 * (n - 1)):
		_clock.nova = 6.5 - 1.5 * (n - 1)
		var wide := 4.3 + 1.9 * (n - 1)
		g.ring(g.hero.pos, wide, Color("aef2ff"))
		g.sound("freeze", -6.0)
		for foe in g.around(g.hero.pos, wide):
			foe.slowed = maxf(foe.slowed, 2.6)
			g.hit(foe, 1.2 * g.bolt(), (foe.pos - g.hero.pos).normalized() * 3.0)
	if g.rank.hero >= 5 and _clock.star <= 0.0 and g.nearest(g.hero.pos, 14.0):
		_clock.star = 8.0
		g.ring(g.hero.pos, 3.0, Color("ffd23d"))
		g.sound("power_1", -4.0)
		for i in 10: g.shoot(g.hero.pos, Vector3(0, 0, 1).rotated(Vector3.UP, g.hero.facing - 1.0 + 2.0 * i / 9.0), 17.0, 1.2 * g.bolt(), true, { pierce = 1, color = Color("ffd23d") })


## True for the volley that pierces and hits harder (hero rank 3: every fifth).
func strong_volley() -> bool:
	_volleys += 1
	return g.rank.hero >= 3 and _volleys % 5 == 0


## Lightning leaps from foe to foe. False when nobody is near enough.
func zap(from: Vector3, within: float, jumps: int, hop: float, damage: float, color: Color) -> bool:
	var next := g.nearest(from, within)
	if not next: return false
	var met: Array[Unit] = []
	while next and met.size() < jumps:
		g.beam(from + Vector3(0, 1.3 if met.is_empty() else 1.0, 0), next.pos + Vector3.UP, color)
		met.append(next)
		from = next.pos
		var best := hop
		next = null
		for foe in g.foes:
			if foe.dead > 0.0 or foe in met: continue
			var far := foe.pos.distance_to(from) - foe.radius
			if far < best:
				best = far
				next = foe
	for foe in met: g.hit(foe, damage, Vector3.ZERO)
	g.sound("power_0", -8.0)
	return true


# ------------------------------------------------------------------ kills

func killed(foe: Unit) -> void:
	chain += 1
	_chain_left = CHAIN_TIME
	g.run.best_chain = maxi(g.run.best_chain, chain)
	if chain == 7: g.say(Words.t("g.unstoppable"), Words.t("g.chain20"))
	if chain >= FEVER_AT and _fever_ready:
		_fever_ready = false
		fever = FEVER_TIME
		g.say(Words.t("g.fever"))
		g.sound("power_2")
	# One big 3D enemy stands for three small flat ones, so it is worth three gems.
	var worth := 3.0 * (40.0 if foe.boss else 10.0 if foe.elite else 3.0 if foe.kind in ["turtle", "shark"] else 2.0 if foe.kind == "pirate" else 1.0)
	var pieces := 8 if foe.boss else 4 if foe.elite else 1
	for i in pieces:
		var node := Helpers.model("gem", 1.4 if foe.boss or foe.elite else 1.0)
		add_child(node)
		var off := Vector3(sin(i * TAU / pieces), 0, cos(i * TAU / pieces)) * (0.0 if pieces == 1 else 1.0)
		_gems.append({ node = node, at = foe.pos + off, worth = worth / pieces, time = 0.0, fast = 0.0 })


func _run_gems(delta: float) -> void:
	var pull := 2.6 + 2.4 * g.run.has("magnet")
	var calm := not g.over and g.foes.all(func(u: Unit) -> bool: return u.dead > 0.0 or not u.awake)
	for gem in _gems:
		gem.time += delta
		var to: Vector3 = g.hero.pos - gem.at
		if g.hero.dead == 0.0 and gem.time > 0.35 and (gem.fast > 0.0 or calm or g.over or to.length() < pull):
			gem.fast += 30.0 * delta
			gem.at += to.limit_length(gem.fast * delta)
			if to.length() < 0.5:
				gem.worth = _gain(gem.worth)
				gem.node.queue_free()
				continue
		gem.node.position = g.lift(gem.at) + Vector3(0, 0.55 + 0.12 * sin(gem.time * 4.0), 0)
		gem.node.rotation.y = gem.time * 2.5
	_gems = _gems.filter(func(gem: Dictionary) -> bool: return gem.worth > 0.0)


func _gain(worth: float) -> float:
	var run := g.run
	run.xp += worth * Save.bonus("hero", "xp")
	g.sound("coin", -14.0)
	while run.xp >= run.need():
		run.xp -= run.need()
		g.gifts.send()
	return 0.0


# ------------------------------------------------------------------ blades and gifts

func _run_blades(delta: float) -> void:
	var n := g.run.has("orbit")
	while _blades.size() < n:
		var blade := MeshInstance3D.new()
		blade.mesh = PrismMesh.new()
		blade.mesh.size = Vector3(0.5, 0.9, 0.08)
		blade.material_override = g.shine(Color("9ae6ff"))
		add_child(blade)
		_blades.append(blade)
	_turn += delta * 3.6
	for i in _blades.size():
		var a := _turn + TAU * i / _blades.size()
		var at := g.hero.pos + Vector3(sin(a), 0, cos(a)) * 1.9
		_blades[i].visible = g.hero.dead == 0.0
		_blades[i].position = g.lift(at) + Vector3(0, 1.0, 0)
		_blades[i].rotation = Vector3(PI / 2.0, a + PI / 2.0, 0)
		if g.hero.dead > 0.0: continue
		for foe in g.around(at, 0.55):
			if foe.bladed > g.time: continue
			foe.bladed = g.time + 0.3
			g.hit(foe, 0.9 * g.bolt(), (foe.pos - g.hero.pos).normalized() * 2.0)
		g.eat_shots(at, 0.6)


## A glowing arch on the road: run through it for faster attacks, or for blood when you need it.
func _run_portal(delta: float) -> void:
	if portal.is_empty():
		if _clock.portal > 0.0: return
		_clock.portal = g.rng.randf_range(9.0, 14.0)
		var z := g.hero.pos.z + (g.rng.randf_range(-7.0, -4.0) if g.mode == Game.Mode.MARCH else g.rng.randf_range(-3.0, 3.0))
		if g.mode == Game.Mode.DEFEND: z = clampf(z, -14.0, -3.0)
		elif z < g.road_end + 6.0: return
		var blood: bool = g.hero.hp < g.hero.hp_max * 0.8 and g.rng.randf() < Save.book.gate.bloodGiftChance
		var times: float = Save.book.gate.multipliers[g.rng.randi() % 2]
		var node := MeshInstance3D.new()
		node.mesh = TorusMesh.new()
		node.mesh.inner_radius = 0.95
		node.mesh.outer_radius = 1.12
		node.material_override = g.shine(Color("ff5c7a") if blood else Color("ffd23d"))
		node.rotation.x = PI / 2.0
		var veil := MeshInstance3D.new() # a thin shining skin in the arch, and what it gives in the middle
		veil.mesh = CylinderMesh.new()
		veil.mesh.top_radius = 1.0
		veil.mesh.bottom_radius = 1.0
		veil.mesh.height = 0.02
		veil.material_override = g.shine(Color(1.0, 0.4, 0.5, 0.28) if blood else Color(1.0, 0.85, 0.35, 0.28))
		node.add_child(veil)
		var thing := Helpers.model("heart" if blood else "flask", 1.5)
		thing.rotation.x = -PI / 2.0
		node.add_child(thing)
		add_child(node)
		portal = { node = node, at = Vector3(g.center(z) + g.rng.randf_range(-2.8, 2.8), 0, z), blood = blood, times = times, left = 10.0 }
		node.position = g.lift(portal.at) + Vector3(0, 1.1, 0)
	portal.left -= delta
	portal.node.scale = Vector3.ONE * (1.0 + 0.06 * sin(g.time * 6.0)) * minf(portal.left, 1.0)
	if g.hero.pos.distance_to(portal.at) < 1.2:
		if portal.blood:
			g.heal(Save.book.gate.bloodGiftHeal)
			g.say(Words.t("g.bloodRestored"))
		else:
			gift_rate = portal.times
			gift_left = 8.0
			g.say(Words.t("g.magicMult").replace("{n}", str(portal.times)))
		g.burst(portal.at + Vector3.UP, Color("ffe680"), 26, 5.0, 0.12)
		g.sound("reward")
		portal.left = 0.0
	if portal.left <= 0.0:
		portal.node.queue_free()
		portal = {}
