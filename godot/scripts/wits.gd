class_name Wits
## How enemies think: they surround the hero, take turns, step out of the way of his shots, lead their own, charge and ambush.

const RING := 4.4 ## those who wait for their turn walk around him at this distance
const DODGERS := { crab = 0.3, pirate = 0.35 }


## Places around a circle, one for each angle (sorted): evenly spread, turned so that everyone walks as little as possible.
static func places(angles: Array) -> Array[float]:
	var lean := Vector2.ZERO
	var n := angles.size()
	for i in n: lean += Vector2.from_angle(angles[i] - TAU * i / n)
	var out: Array[float] = []
	for i in n: out.append(wrapf(lean.angle() + TAU * i / n, -PI, PI))
	return out


const SHAPES := ["vee", "line", "file", "arc", "pincer", "diamond"]

## Where the members of a flock walk, seen from its middle; y runs toward the gate.
static func slots(shape: String, n: int) -> Array[Vector2]:
	const GAP := 1.7
	var out: Array[Vector2] = []
	for i in n:
		var side := -1.0 if i % 2 else 1.0
		var pair := (i + 1) / 2
		match shape:
			"vee": out.append(Vector2(side * pair * GAP * 0.8, -pair * GAP * 0.8))
			"line": out.append(Vector2((i - (n - 1) * 0.5) * GAP, 0))
			"file": out.append(Vector2(0, -i * GAP))
			"arc": out.append(Vector2(side * pair * GAP * 0.9, pair * pair * 0.4))
			"pincer": out.append(Vector2(side * 3.9, -(i / 2) * GAP))
			_:
				var k := ceili(sqrt(n))
				out.append(Vector2(i % k - i / k, -(i % k + i / k)) * GAP * 0.75)
	return out


## Called a few times a second: who fights now, who waits, and from which side each one comes.
static func plan(g: Game) -> void:
	var pack: Array[Unit] = g.foes.filter(func(u: Unit) -> bool: return u.dead == 0.0 and u.awake and not u.shoots and u.kind != "ship" and u.pos.distance_to(g.hero.pos) < 8.0)
	pack.sort_custom(func(a: Unit, b: Unit) -> bool: return a.pos.distance_to(g.hero.pos) < b.pos.distance_to(g.hero.pos))
	var turns := 3 + g.lis / 3
	for u in pack:
		u.bold = turns > 0 or u.boss != ""
		turns -= 1
	for group: bool in [true, false]:
		var part := pack.filter(func(u: Unit) -> bool: return u.bold == group)
		part.sort_custom(func(a: Unit, b: Unit) -> bool: return _angle(g, a) < _angle(g, b))
		var spots := places(part.map(func(u: Unit) -> float: return _angle(g, u)))
		for i in part.size(): part[i].side = spots[i]


static func _angle(g: Game, u: Unit) -> float:
	return Vector2(u.pos.x - g.hero.pos.x, u.pos.z - g.hero.pos.z).angle()


## Where a fighter wants to stand: on his side of the hero, reached around him and not through him.
static func spot(g: Game, foe: Unit) -> Vector3:
	var far := foe.pos.distance_to(g.hero.pos)
	if far > 7.0: return Vector3(g.center(g.hero.pos.z) + foe.lane * 0.7, 0, g.hero.pos.z) # comes down its own side of the road first
	var a := rotate_toward(_angle(g, foe), foe.side, 0.8)
	var wide := foe.reach * 0.6 if foe.bold else RING
	var at := g.hero.pos + Vector3(cos(a), 0, sin(a)) * wide
	at.x = clampf(at.x, g.center(at.z) - Game.ROAD_HALF, g.center(at.z) + Game.ROAD_HALF)
	return at


## Where to shoot at a hero who runs. Later levels guess better.
static func aim(g: Game, from: Vector3, fast: float) -> Vector3:
	var time := from.distance_to(g.hero.pos) / fast
	return g.hero.pos + g.hero.speed_now * time * minf(0.35 + 0.07 * g.lis, 0.9)


## A quick step aside when one of the hero's own shots comes near.
static func dodge(g: Game, foe: Unit, shots: Array[Dictionary]) -> void:
	if foe.boss or foe.winding > 0.0 or foe.nimble > 0.0 or not DODGERS.has(foe.kind): return
	for s in shots:
		if not s.ours or not s.get("crit", false): continue
		var to: Vector3 = foe.pos - s.at
		var way: Vector3 = s.way.normalized()
		var ahead := to.dot(way)
		if ahead < 0.5 or ahead > 4.5: continue
		var miss := to - way * ahead
		if miss.length() > 0.8: continue
		foe.nimble = 2.2 # one try, then it needs a breath
		if g.rng.randf() > DODGERS[foe.kind] + 0.015 * g.lis: return
		foe.knock += (miss.normalized() if miss.length() > 0.05 else way.cross(Vector3.UP)) * 11.0
		g.burst(foe.pos, Color(0.75, 0.9, 1.0, 0.6), 5, 2.0, 0.12)
		return
