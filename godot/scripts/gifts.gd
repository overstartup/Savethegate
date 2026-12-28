class_name Gifts
extends Node3D
## Small help in the middle of a fight, without a window: beaten enemies leave blood for a hurt hero, and a full gem bar sends a gift from the sky. He only has to run over it.

const COLORS := { blood = Color("ff3d55"), shield = Color("58b8ee"), coins = Color("ffc62e"), magic = Color("b6ff5a") }
const STAY := 14.0

var g: Game
var _all: Array[Dictionary] = []
var _rest := 0.0 ## seconds until enemies may leave blood again


## What the sky sends. blood: 0..1, what the hero has left; roll: any number.
static func choose(blood: float, roll: int) -> String:
	return "blood" if blood < 0.6 else ["shield", "coins", "magic"][posmod(roll, 3)]


func killed(foe: Unit) -> void:
	var left := g.hero.hp / g.hero.hp_max
	if g.over or left > 0.75 or _rest > 0.0 or g.rng.randf() > (1.0 if foe.elite or foe.boss else 0.3): return
	_rest = 6.0
	drop("blood", foe.pos)


## The gem bar is full.
func send() -> void:
	if g.over: return
	var at := g.hero.pos + Vector3(g.rng.randf_range(-1.8, 1.8), 0, -3.2)
	at.z = clampf(at.z, -15.0, -2.0) if g.mode == Game.Mode.DEFEND else maxf(at.z, g.road_end + 4.0)
	drop(choose(g.hero.hp / g.hero.hp_max, g.rng.randi()), at, 7.0)
	g.sound("gift", -5.0)


func drop(kind: String, at: Vector3, high := 1.6) -> void:
	at.x = clampf(at.x, g.center(at.z) - Game.ROAD_HALF + 0.8, g.center(at.z) + Game.ROAD_HALF - 0.8)
	var node := Node3D.new()
	var thing := Helpers.model({ blood = "heart", shield = "shield", coins = "coin", magic = "flask" }[kind], 1.25)
	node.add_child(thing)
	var beam := MeshInstance3D.new() # a column of light: it is seen between many enemies
	beam.mesh = CylinderMesh.new()
	beam.mesh.top_radius = 0.34
	beam.mesh.bottom_radius = 0.5
	beam.mesh.height = 3.4
	beam.mesh.cap_top = false
	beam.mesh.cap_bottom = false
	beam.position.y = 1.2
	beam.material_override = Game.shine(Color(COLORS[kind], 0.2))
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(beam)
	add_child(node)
	_all.append({ node = node, thing = thing, kind = kind, at = at, high = high, time = 0.0 })


func tick(delta: float) -> void:
	_rest -= delta
	for one in _all:
		one.time += delta
		one.high = move_toward(one.high, 0.0, delta * 8.0)
		var to: Vector3 = g.hero.pos - one.at
		if one.time > 0.4 and g.hero.dead == 0.0 and to.length() < 2.4: one.at += to.limit_length(9.0 * delta)
		var fade := clampf(STAY - one.time, 0.0, 1.0)
		one.node.position = g.lift(one.at) + Vector3(0, 0.75 + one.high + 0.14 * sin(one.time * 3.5), 0)
		one.node.scale = Vector3.ONE * (0.2 + 0.8 * minf(one.time * 4.0, 1.0)) * maxf(fade, 0.01)
		one.thing.rotation.y = sin(one.time * 2.0) * 0.6
		if g.hero.dead == 0.0 and one.high < 0.6 and to.length() < 0.8:
			_take(one.kind)
			one.time = STAY
		if one.time >= STAY: one.node.queue_free()
	_all = _all.filter(func(one: Dictionary) -> bool: return one.time < STAY)


func _take(kind: String) -> void:
	var text := ""
	match kind:
		"blood":
			g.heal(Save.book.gate.bloodGiftHeal)
			text = Words.t("g.bloodRestored")
		"shield":
			g.helpers.shield_left += 4.0
			text = Words.t("g.shieldUp")
		"coins": g.pay(6 + 2 * g.stage)
		"magic":
			g.powers.gift_rate = 2.0
			g.powers.gift_left = 7.0
			text = Words.t("g.magicMult", { n = 2 })
	if text: g.floaters.append({ at = g.lift(g.hero.pos) + Vector3(0, 2.8, 0), text = text, color = Color(COLORS[kind]).lightened(0.3), time = 0.0, big = false })
	g.burst(g.hero.pos + Vector3.UP, COLORS[kind], 26, 5.0, 0.12)
	g.ring(g.hero.pos, 2.0, COLORS[kind])
	g.sound("reward", -4.0)
