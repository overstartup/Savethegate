class_name Helpers
extends Node3D
## What the player buys with coins in a fight: bomb, shield, wall, gun (put where the thumb says) and angels that fly beside the hero.

const KINDS: Array[String] = ["bomb", "shield", "wall", "turret", "angel"]
const DIR := "res://assets/helpers/"
const FLIGHT := 0.6
const PRESS := { wall = 17.0, turret = 25.0 } ## life a foe takes from it every second it pushes

var g: Game
var angels: Array[Dictionary] = []
var guns: Array[Dictionary] = []
var walls: Array[Dictionary] = []
var shield_left := 0.0
var placing := {} ## the wall or gun in the player's hand
var hold := false ## the battle waits while walls and guns are placed

var _bombs: Array[Dictionary] = []
var _patches: Array[Dictionary] = []
var _bubble: MeshInstance3D
var _mended := false


static func model(file: String, big := 1.0) -> Node3D:
	var node: Node3D = load(DIR + file + ".glb").instantiate()
	node.scale = Vector3.ONE * big
	for mesh: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false): mesh.material_override = Creature.clay()
	return node


static func price(kind: String) -> int:
	return int(Save.book.helpers[kind].cost)


func _ready() -> void:
	for i in g.run.angels: _add_angel()
	_bubble = MeshInstance3D.new()
	_bubble.mesh = SphereMesh.new()
	_bubble.mesh.radius = 1.35
	_bubble.mesh.height = 2.7
	_bubble.material_override = Game.shine(Color(0.45, 0.85, 1.0, 0.28))
	_bubble.visible = false
	add_child(_bubble)


## "" when bought, "poor" when coins are missing, "busy" while something is still in the hand.
func buy(kind: String) -> String:
	if g.over or g.hero.dead > 0.0 or not placing.is_empty(): return "busy"
	if hold and kind not in ["wall", "turret"]: return "busy"
	if g.run.twist() == "bombs" and kind != "bomb": return "busy"
	if not Save.spend(price(kind)): return "poor"
	Save.track("helpers")
	Save.write()
	match kind:
		"bomb": _throw()
		"shield":
			shield_left += Save.book.helpers.shield.duration + Save.bonus("shield", "duration")
			g.say(Words.t("g.shieldUp"), Words.t("g.seconds", { n = roundi(shield_left) }))
			g.sound("power_2")
			if g.rank.shield >= 5 and not _mended and g.run.hearts < Run.MAX_HEARTS:
				_mended = true
				g.run.hearts += 1
				g.say(Words.t("ab.fx.mend"))
		"angel":
			g.run.angels += 1
			_add_angel()
			g.say(Words.t("g.wardSummoned"))
			g.sound("reward")
		_:
			hold = true
			var node := Node3D.new()
			if kind == "wall":
				var wall := model("wall")
				wall.scale.x = _wall_wide() / 1.9
				node.add_child(wall)
			else: _build_gun(node)
			add_child(node)
			placing = { kind = kind, node = node, at = Vector3.ZERO }
			move_to(g.hero.pos + Vector3(0, 0, -3.0))
	return ""


static func _wall_wide() -> float:
	return 2.6 * Save.bonus("wall", "width")


func _build_gun(node: Node3D) -> void:
	node.add_child(model("gun_base"))
	var head := model("gun")
	head.name = "Head"
	head.position.y = 0.66
	node.add_child(head)


func move_to(at: Vector3) -> void:
	if placing.is_empty(): return
	at.z = clampf(at.z, g.hero.pos.z - 9.0, g.hero.pos.z + 4.0)
	if g.mode == Game.Mode.DEFEND: at.z = clampf(at.z, -20.0, 0.0)
	else: at.z = maxf(at.z, g.road_end + 4.0)
	at.x = clampf(at.x, g.center(at.z) - Game.ROAD_HALF + 0.8, g.center(at.z) + Game.ROAD_HALF - 0.8)
	at.y = 0.0
	placing.at = at
	placing.node.position = g.lift(at)
	if placing.kind == "turret": placing.node.rotation.y = PI


func drop() -> void:
	if placing.is_empty(): return
	var kind: String = placing.kind
	var hp: float = (120.0 if kind == "wall" else 100.0) * Save.bonus(kind, "hp") * (1.0 + Save.book.helpers.stageHp * g.stage)
	var one := { node = placing.node, at = placing.at, hp = hp, hp_max = hp, facing = PI, clock = 0.0 }
	if kind == "wall": walls.append(one)
	else: guns.append(one)
	g.burst(placing.at, Color(0.7, 0.6, 0.45), 16, 3.0, 0.16)
	g.sound("wall")
	placing = {}


## Which button to point at now, or "".
func hint() -> String:
	if g.over or hold: return ""
	var able := func(kind: String) -> bool: return Save.data.coins >= price(kind) and (g.run.twist() != "bombs" or kind == "bomb")
	if g.hero.hp < g.hero.hp_max * 0.35 and shield_left <= 0.0 and able.call("shield"): return "shield"
	var near := 0
	var big := false
	for foe in g.foes:
		if foe.dead > 0.0 or not foe.awake: continue
		var far := foe.pos.distance_to(g.hero.pos)
		if (g.mode == Game.Mode.DEFEND and foe.pos.z > -5.0) or (g.mode == Game.Mode.MARCH and far < 4.0): near += 1
		if far < 9.0 and (foe.elite or foe.heavy): big = true
	if near >= 3 and able.call("bomb"): return "bomb"
	if big and walls.is_empty() and able.call("wall"): return "wall"
	return ""


func tick(delta: float) -> void:
	shield_left = maxf(shield_left - delta, 0.0)
	_bubble.visible = shield_left > 0.0 and g.hero.dead == 0.0
	_bubble.position = g.lift(g.hero.pos) + Vector3(0, 1.0, 0)
	if shield_left < 2.0: _bubble.visible = _bubble.visible and fmod(shield_left, 0.3) > 0.1
	for i in angels.size(): _fly(angels[i], i, delta)
	for gun in guns: _aim(gun, delta)
	for wall in walls: _guard(wall, delta)
	for list: Array[Dictionary] in [guns, walls]:
		for one in list:
			if one.hp > 0.0: continue
			g.burst(one.at + Vector3.UP * 0.5, Color(0.6, 0.45, 0.3), 26, 5.0, 0.2)
			g.sound("shatter", -4.0)
			one.node.queue_free()
	guns = guns.filter(func(one: Dictionary) -> bool: return one.hp > 0.0)
	walls = walls.filter(func(one: Dictionary) -> bool: return one.hp > 0.0)
	_run_bombs(delta)


# ------------------------------------------------------------------ angels

func _add_angel() -> void:
	var node := Angel.new().setup(0.85 + 0.05 * (g.rank.angel - 1))
	add_child(node)
	var guard: float = Save.book.helpers.angel.guard + Save.bonus("angel", "blood")
	angels.append({ node = node, at = g.hero.pos, clock = 0.0, guard = guard, guard_max = guard, stun = 0.0, risen = false, zap = 1.5 * (1 + angels.size() % 2), time = angels.size() * 1.7, facing = PI })


func _fly(a: Dictionary, i: int, delta: float) -> void:
	a.time += delta
	var side := -1.0 if i % 2 else 1.0
	var home := g.hero.pos + Vector3(side * (1.7 + 0.9 * (i / 2 % 4)), 0, 0.7 + 0.7 * (i / 2 % 4))
	a.at = a.at.lerp(home, 1.0 - exp(-7.0 * delta))
	var stunned: bool = a.stun > 0.0
	var high := 0.0 if stunned else 0.75 + 0.14 * sin(a.time * 2.6)
	a.node.position = a.node.position.lerp(g.lift(a.at) + Vector3(0, high, 0), 1.0 - exp(-12.0 * delta))
	a.node.rotation.y = a.facing
	a.node.fly(g.hero.speed_now.length(), stunned, delta)
	if stunned:
		a.stun -= delta
		if g.rank.angel >= 5 and not a.risen and a.stun < _stun() - 0.4: # second wind
			a.risen = true
			a.stun = 0.0
			g.ring(a.at, 3.5, Color("9ae6ff"))
			g.eat_shots(a.at, 3.5)
			for foe in g.around(a.at, 3.5): g.hit(foe, 2.0 * g.bolt(), Vector3.ZERO)
		if a.stun <= 0.0: a.guard = a.guard_max
		return
	var power := g.bolt() * Save.bonus("angel", "power")
	a.clock -= delta
	a.zap -= delta
	var target := g.nearest(a.at, 15.0)
	if not target or g.over: return
	a.facing = Game.turn(a.facing, target.pos - a.at, delta, 12.0)
	if a.clock <= 0.0:
		a.node.body.strike(1.6)
		a.clock = Save.book.helpers.angel.shotInterval / Save.bonus("angel", "fireRate")
		g.shoot(a.at, target.pos - a.at, 17.0, Save.book.helpers.angel.damage * power, true, { color = Color("bdeeff"), small = true })
	if g.rank.angel >= 3 and a.zap <= 0.0:
		a.zap = 3.0 if g.powers.zap(a.at, 11.0, 4, 4.5, 3.0 * power, Color("9ae6ff")) else 0.2


func _stun() -> float:
	return Save.book.helpers.angel.stun / Save.bonus("angel", "recover")


# ------------------------------------------------------------------ guns and walls

func _aim(gun: Dictionary, delta: float) -> void:
	var target := g.nearest(gun.at, 14.0 * Save.bonus("turret", "range"))
	gun.clock -= delta
	if target:
		gun.facing = Game.turn(gun.facing, target.pos - gun.at, delta, Save.book.helpers.turret.turnRate)
		var to: Vector3 = target.pos - gun.at
		if gun.clock <= 0.0 and not g.over and absf(angle_difference(gun.facing, atan2(to.x, to.z))) < 0.25:
			gun.clock = Save.book.helpers.turret.shotInterval / Save.bonus("turret", "fireRate")
			var way := Vector3(sin(gun.facing), 0, cos(gun.facing))
			var power: float = Save.book.helpers.turret.damage * g.bolt() * Save.bonus("turret", "power")
			var look := { color = Color("ffd88a"), ball = true, homing = g.rank.turret >= 5 }
			g.shoot(gun.at + way * 0.9, way, 18.0, power, true, look)
			if g.rank.turret >= 3: g.shoot(gun.at + way * 0.9 + way.cross(Vector3.UP) * 0.3, way, 18.0, power * 0.5, true, look)
			g.sound("step_heavy", -9.0)
			gun.kick = 1.0
	gun.kick = move_toward(gun.get("kick", 0.0), 0.0, delta * 6.0)
	gun.node.rotation.y = gun.facing
	gun.node.get_node("Head").position = Vector3(0, 0.66, -0.16 * gun.kick)
	for foe in g.around(gun.at, 0.75):
		gun.hp -= PRESS.turret * delta * (2.0 if foe.elite or foe.heavy else 1.0)
		foe.pos = gun.at + (foe.pos - gun.at).normalized() * (foe.radius + 0.75)


func _guard(wall: Dictionary, delta: float) -> void:
	var half := _wall_wide() * 0.5
	var thorns: float = Save.book.helpers.wall.thorns * g.bolt() * Save.bonus("wall", "thorns") * (2.0 if g.rank.wall >= 5 else 1.0)
	wall.clock -= delta
	var sting: bool = wall.clock <= 0.0
	if sting: wall.clock = 0.5
	for foe in g.foes:
		if foe.dead > 0.0 or absf(foe.pos.x - wall.at.x) > half + foe.radius * 0.6: continue
		var gap: float = foe.pos.z - wall.at.z
		if g.rank.wall >= 5 and not foe.boss and absf(gap) < 3.0: foe.slowed = maxf(foe.slowed, 0.25)
		if absf(gap) >= foe.radius + 0.35: continue
		foe.pos.z = wall.at.z + (foe.radius + 0.35) * (1.0 if gap > 0.0 else -1.0)
		wall.hp -= PRESS.wall * delta * (2.0 if foe.elite or foe.heavy else 1.0)
		if sting: g.hit(foe, thorns * 0.5, Vector3.ZERO)


## Does something of ours stop this enemy shot? Mirrors send it back.
func stops(at: Vector3) -> bool:
	if shield_left > 0.0 and g.hero.dead == 0.0 and at.distance_to(g.hero.pos) < 1.4:
		if g.rank.shield >= 3: _mirror(at)
		return true
	for wall in walls:
		if absf(at.x - wall.at.x) < _wall_wide() * 0.5 and absf(at.z - wall.at.z) < 0.4:
			wall.hp -= 6.0
			if g.rank.wall >= 3: _mirror(at)
			return true
	for gun in guns:
		if at.distance_to(gun.at) < 0.7:
			gun.hp -= 8.0
			return true
	for a in angels:
		if a.stun > 0.0 or at.distance_to(a.at) > 0.5: continue
		a.guard -= 1.0
		g.burst(a.at + Vector3(0, 1.4, 0), Color("bdeeff"), 8, 3.0, 0.08)
		if a.guard <= 0.0: a.stun = _stun()
		return true
	return false


func _mirror(at: Vector3) -> void:
	var target := g.nearest(at, 14.0)
	if target: g.shoot(at, target.pos - at, 16.0, 0.9 * g.bolt(), true, { color = Color("c9f1ff") })


# ------------------------------------------------------------------ bombs

func _throw() -> void:
	var near: Array[Unit] = g.foes.filter(func(u: Unit) -> bool: return u.dead == 0.0 and u.awake)
	var rank_by := func(u: Unit) -> float: return -u.pos.z if g.mode == Game.Mode.DEFEND else u.pos.distance_to(g.hero.pos)
	near.sort_custom(func(a: Unit, b: Unit) -> bool: return rank_by.call(a) < rank_by.call(b))
	var at := g.hero.pos + Vector3(0, 0, -5.0)
	if near.size() > 0:
		at = Vector3.ZERO
		var few := near.slice(0, 5)
		for u in few: at += u.pos / few.size()
	_toss(at, FLIGHT, true)
	g.sound("swing")


func _toss(at: Vector3, flight: float, big: bool) -> void:
	var node := model("bomb", 1.0 if big else 0.55)
	add_child(node)
	g.mark(at, 3.2 if big else 2.0, flight, 0.0, Color(1.0, 0.6, 0.15, 0.35))
	_bombs.append({ node = node, from = g.hero.pos, at = at, time = 0.0, flight = flight, big = big })


func _run_bombs(delta: float) -> void:
	var landed: Array[Dictionary] = []
	for b in _bombs:
		b.time += delta
		var t: float = minf(b.time / b.flight, 1.0)
		b.node.position = g.lift(b.from.lerp(b.at, t)) + Vector3(0, 1.2 * (1.0 - t) + 4.0 * sin(t * PI) + 0.3, 0)
		b.node.rotation.x -= delta * 9.0
		if t >= 1.0: landed.append(b)
	_bombs = _bombs.filter(func(b: Dictionary) -> bool: return b.time < b.flight)
	for b in landed:
		b.node.queue_free()
		if b.big: _blast(b.at)
		else:
			g.ring(b.at, 2.0, Color("ff8a3d"))
			g.burst(b.at, Color("ffd23d"), 16, 6.0, 0.18)
			g.sound("shatter", -6.0)
			for foe in g.around(b.at, 2.0): g.hit(foe, 8.0 * g.bolt(), (foe.pos - b.at).normalized() * 5.0)
	for p in _patches:
		p.left -= delta
		p.clock -= delta
		p.node.scale = Vector3(2.5, 1, 2.5) * minf(p.left * 2.0, 1.0)
		if p.clock <= 0.0:
			p.clock = 0.25
			g.burst(p.at + Vector3(g.rng.randf_range(-1.6, 1.6), 0, g.rng.randf_range(-1.6, 1.6)), Color("ff8a3d"), 5, 3.5, 0.16)
			for foe in g.around(p.at, 2.5): g.hit(foe, 2.5 * 0.25 * g.bolt(), Vector3.ZERO)
		if p.left <= 0.0: p.node.queue_free()
	_patches = _patches.filter(func(p: Dictionary) -> bool: return p.left > 0.0)


## The bomb has a budget and spends it on the nearest foes: small ones die, big ones take what is left.
func _blast(at: Vector3) -> void:
	var budget: float = 320.0 * Save.bonus("bomb", "power")
	var near := g.around(at, 9.0)
	near.sort_custom(func(a: Unit, b: Unit) -> bool: return a.pos.distance_to(at) < b.pos.distance_to(at))
	var gone := 0
	for foe in near:
		if foe.boss:
			g.hit(foe, 30.0 * g.bolt() * Save.bonus("bomb", "power"), Vector3.ZERO)
			continue
		if budget <= 0.0: break
		var cost: float = Game.FOES[foe.kind].hp * (2.0 if foe.elite else 1.0) * foe.hp / foe.hp_max
		g.hit(foe, foe.hp * minf(budget / cost, 1.0) + 0.01, (foe.pos - at).normalized() * 9.0)
		budget -= cost
		gone += int(foe.dead > 0.0)
	g.ring(at, 6.0, Color(1.0, 0.6, 0.2))
	g.burst(at + Vector3.UP, Color(1.0, 0.7, 0.25), 40, 10.0, 0.3)
	g.burst(at + Vector3.UP, Color(0.35, 0.3, 0.32, 0.8), 24, 6.0, 0.4)
	g.shake = 0.8
	g.sound("shatter")
	g.say(Words.t("g.kaboom"), Words.t("g.destroyedN", { n = gone }) if gone > 0 else "")
	if g.rank.bomb >= 3:
		var disc := MeshInstance3D.new()
		disc.mesh = CylinderMesh.new()
		disc.mesh.top_radius = 1.0
		disc.mesh.bottom_radius = 1.0
		disc.mesh.height = 0.02
		disc.material_override = Game.shine(Color(1.0, 0.4, 0.1, 0.5))
		disc.position = g.lift(at) + Vector3(0, 0.06, 0)
		add_child(disc)
		_patches.append({ node = disc, at = at, left = 4.0, clock = 0.0 })
	if g.rank.bomb >= 5:
		for foe in g.around(at, 14.0).slice(0, 3): _toss(foe.pos, 0.55, false)
