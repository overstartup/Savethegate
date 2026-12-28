class_name Shore
extends Node3D
## Stage 1: a sunny beach. Holding, the sea lies ahead and the enemies wade out of it; marching, the hero runs along the coast with the sea at his right hand.

const DIR := "res://assets/beach/"
const SEA := -0.05
const WADE := -0.62 ## nobody sinks deeper than this below the waterline

var march := false
var _time := 0.0
var _sea: MeshInstance3D
var _gulls: Array[Dictionary] = []
var fleet: Array[Vessel] = []
var _leap := 2.0


## Same as in shore.gdshaderinc.
static func out_at(p: Vector2, along: bool) -> float:
	if along: return p.x - 3.0 * sin(p.y * 0.06) - 1.5 + 0.7 * sin(p.y * 0.31) + 0.3 * sin(p.y * 0.83)
	return -6.5 - p.y + 0.7 * sin(p.x * 0.4) + 0.3 * sin(p.x * 0.9 + 1.0)


static func floor_at(p: Vector2, along: bool) -> float:
	var s := out_at(p, along)
	var h := maxf(-0.05 * s if s < 0.0 else -0.1 * s, -0.95)
	var deep := s - 4.5 if along else maxf(absf(p.x) - 7.0, -p.y - 26.0)
	h -= 3.2 * smoothstep(0.0, 14.0, deep) * smoothstep(0.0, 3.0, s)
	var dune := -s - 8.0 if along else maxf(absf(p.x) - 9.0, p.y - 4.0)
	return h + 2.2 * smoothstep(0.0, 14.0, dune) * smoothstep(0.0, 4.0, -s)


func _ground(x: float, z: float) -> Vector3:
	return Vector3(x, floor_at(Vector2(x, z), march), z)


func setup(along: bool, rng: RandomNumberGenerator) -> Shore:
	march = along
	var noise := NoiseTexture2D.new()
	noise.seamless = true
	noise.generate_mipmaps = true
	noise.noise = FastNoiseLite.new()
	noise.noise.frequency = 0.02
	_light(noise)
	_land(noise)
	_water(noise)
	_trees(rng)
	_reef(rng)
	_far(rng)
	_birds()
	return self


func _paint(shader: String, noise: Texture2D) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = load("res://assets/shaders/%s.gdshader" % shader)
	material.set_shader_parameter("noise", noise)
	if shader in ["sand", "sea"]: material.set_shader_parameter("march", march)
	return material


func _light(noise: Texture2D) -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, 38, 0)
	sun.light_color = Color(1.0, 0.95, 0.82)
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 60.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	add_child(sun)
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	e.sky = Sky.new()
	e.sky.sky_material = _paint("beach_sky", noise)
	e.sky.radiance_size = Sky.RADIANCE_SIZE_32
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.66, 0.82, 1.0)
	e.ambient_light_energy = 0.5
	e.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.fog_enabled = true
	e.fog_mode = Environment.FOG_MODE_DEPTH
	e.fog_light_color = Color(0.60, 0.86, 0.98)
	e.fog_depth_begin = 70.0
	e.fog_depth_end = 420.0
	e.fog_density = 0.85
	e.fog_sky_affect = 0.0
	e.glow_enabled = true
	e.glow_intensity = 0.4
	e.glow_bloom = 0.0
	e.glow_hdr_threshold = 1.1
	e.adjustment_enabled = true
	e.adjustment_saturation = 1.18
	e.adjustment_contrast = 1.08
	var world := WorldEnvironment.new()
	world.environment = e
	add_child(world)


func _land(noise: Texture2D) -> void:
	var material := _paint("sand", noise)
	for part in 9 if march else 3: # in pieces, so what is out of sight is not drawn
		var plane := MeshInstance3D.new()
		plane.mesh = PlaneMesh.new()
		plane.mesh.size = Vector2(90, 30)
		plane.mesh.subdivide_width = 90
		plane.mesh.subdivide_depth = 34
		plane.position.z = 25.0 - part * 30.0
		plane.material_override = material
		plane.custom_aabb = AABB(Vector3(-45, -5, -15), Vector3(90, 9, 30))
		plane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(plane)


## One net, fine near the camera and wide toward the horizon.
func _water(noise: Texture2D) -> void:
	const N := 72
	const WIDE := 600.0
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var at := func(i: int) -> float:
		var u := i * 2.0 / N - 1.0
		return u * 34.0 + signf(u) * absf(u) ** 7 * (WIDE - 34.0)
	for i in N + 1: for j in N + 1: st.add_vertex(Vector3(at.call(i), 0, at.call(j)))
	for i in N: for j in N:
		var k := i * (N + 1) + j
		for c: int in [k, k + 1, k + N + 1, k + 1, k + N + 2, k + N + 1]: st.add_index(c)
	_sea = MeshInstance3D.new()
	_sea.mesh = st.commit()
	_sea.material_override = _paint("sea", noise)
	_sea.material_override.render_priority = -10 # under every light, ring and shadow of the fight
	_sea.custom_aabb = AABB(Vector3(-WIDE, -2, -WIDE), Vector3(WIDE * 2.0, 4, WIDE * 2.0))
	_sea.position.z = -14.0
	add_child(_sea)


func put(model: String, at: Vector3, turn: float, big: float, dir := DIR) -> Node3D:
	var node: Node3D = load(dir + model + ".glb").instantiate()
	node.position = at
	node.rotation.y = turn
	node.scale = Vector3.ONE * big
	for mesh: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false): mesh.material_override = _windy() if model.begins_with("palm") else Creature.clay(model != "gull")
	add_child(node)
	return node


static var _wind: ShaderMaterial
static func _windy() -> ShaderMaterial:
	if not _wind:
		_wind = Creature.clay(false)
		_wind.set_shader_parameter("sway", 0.005)
	return _wind


## Palms, rocks and small things on the sand.
func _trees(rng: RandomNumberGenerator) -> void:
	if not march:
		for p: Array in [[-7.4, -3.4, 1, 0.3, 0.95], [-9.8, -1.2, 2, 2.0, 1.1], [8.0, -2.8, 1, 2.7, 1.0], [10.2, -4.2, 2, 4.0, 1.05], [-11.0, 7.0, 1, 0.2, 1.3], [-5.0, 9.0, 2, 1.0, 1.2], [4.5, 8.5, 1, 3.0, 1.3], [11.0, 6.0, 2, 2.0, 1.4], [0.5, 13.0, 2, 5.0, 1.4], [-8.0, 14.0, 1, 1.0, 1.5], [8.0, 14.0, 1, 2.6, 1.5]]:
			put("palm_%d" % p[2], _ground(p[0], p[1]), p[3], p[4])
		for p: Array in [[-7.8, -6.8, 1, 1.0], [8.2, -7.4, 3, 1.1], [-8.6, -12.0, 2, 1.2], [9.4, -14.5, 1, 1.3], [-10.5, -21.0, 1, 1.7], [11.5, -25.0, 2, 1.8]]:
			put("rock_%d" % p[2], _ground(p[0], p[1]).max(Vector3(-99, -0.9, -99)) + Vector3(0, 0.1, 0), p[0], p[3])
		for i in 9: put(["starfish", "shell"][i % 2], _ground(rng.randf_range(-5.5, 5.5), rng.randf_range(-6.0, -1.6)) + Vector3(0, 0.03, 0), rng.randf() * TAU, [0.8, 0.45][i % 2], DIR if i % 2 == 0 else Rift.DIR)
		return
	for z in range(6, -204, -7):
		var x := Game.road_x(z)
		var at := z + rng.randf_range(-2.0, 2.0)
		if rng.randf() < 0.75: put("palm_%d" % rng.randi_range(1, 2), _ground(x - rng.randf_range(9.5, 11.5), at), rng.randf() * TAU, rng.randf_range(0.9, 1.3))
		put("palm_%d" % rng.randi_range(1, 2), _ground(x - rng.randf_range(12.0, 18.0), at + 3.0), rng.randf() * TAU, rng.randf_range(1.1, 1.6))
		if rng.randf() < 0.5: put("rock_%d" % rng.randi_range(1, 3), _ground(x - rng.randf_range(7.0, 8.0), at - 3.0) + Vector3(0, 0.1, 0), rng.randf() * TAU, rng.randf_range(0.5, 1.1))
		if rng.randf() < 0.45: put("rock_%d" % rng.randi_range(1, 3), Vector3(x + rng.randf_range(9.5, 14.0), -0.4, at), rng.randf() * TAU, rng.randf_range(0.9, 1.7))
		put(["starfish", "shell"][absi(z) % 2], _ground(x + rng.randf_range(-5.0, 1.0), at) + Vector3(0, 0.03, 0), rng.randf() * TAU, [0.8, 0.45][absi(z) % 2], DIR if z % 2 == 0 else Rift.DIR)


## Coral and fish in the clear water.
func _reef(rng: RandomNumberGenerator) -> void:
	const CORALS := ["coral_red", "tubes", "brain", "feather_red", "coral_blue", "flower", "anemone"]
	const TINTS := [Color("ffa63a"), Color("4aa8ff"), Color("ff7ac0"), Color("ffe24a")]
	var spots: Array[Vector2] = []
	if march: for z in range(0, -200, -8): spots.append(Vector2(Game.road_x(z) + rng.randf_range(6.2, 9.0), z))
	else: for i in 14: spots.append(Vector2((1.0 if i % 2 else -1.0) * rng.randf_range(6.0, 9.5), -10.0 - i * 1.7))
	for i in spots.size(): Rift.put(self, CORALS[i % CORALS.size()], _ground(spots[i].x, spots[i].y), rng.randf() * TAU, rng.randf_range(0.7, 1.1))
	var schools := 14 if march else 8
	for i in schools:
		var school := FishSchool.new()
		school.tint = TINTS[i % 4]
		school.big = 1.5
		var z := -4.0 - i * 14.0 if march else -11.5 - i * 2.4
		school.home = Vector3((Game.road_x(z) + 5.5) if march else 0.0, SEA - 0.16, z)
		school.wide = 3.2 if march else 7.5
		add_child(school)


## What lies toward the horizon: islands, the lighthouse, the raiders' fleet.
func _far(rng: RandomNumberGenerator) -> void:
	var fleet: Array[Vector3] = []
	var islands: Array[Vector3] = []
	if march:
		for z in range(-10, -230, -45):
			islands.append(Vector3(38.0 + rng.randf() * 14.0, -0.6, z))
			fleet.append(Vector3(26.0 + rng.randf() * 6.0, 0, z - 22.0))
		islands.append(Vector3(14, -0.6, -290))
	else:
		islands = [Vector3(-34, -0.6, -78), Vector3(30, -0.6, -105), Vector3(-8, -0.6, -170)]
		fleet = [Vector3(-7, 0, -66), Vector3(5, 0, -80), Vector3(15, 0, -64)]
	for i in islands.size():
		var at := islands[i]
		put("rock_%d" % (1 + i % 3), at, i * 1.3, 8.0)
		put("rock_1", at + Vector3(7, 0, 2), i * 2.0, 5.0)
		if i % 3 == 0: put("lighthouse", at + Vector3(0, 6.0, 1), 0.0, 1.5)
		else: for j in 3: put("palm_%d" % (1 + j % 2), at + Vector3(j * 2.6 - 2.6, 4.6, 1.5), j * 2.0, 1.6)
	for i in fleet.size():
		var ship := Vessel.new().setup(false)
		ship.position = fleet[i]
		ship.rotation.y = 0.4 - 0.5 * i
		ship.scale = Vector3.ONE * 2.2
		add_child(ship)
		self.fleet.append(ship)


func _birds() -> void:
	for i in 5:
		var node := put("gull", Vector3.ZERO, 0.0, 1.5)
		_gulls.append({ node = node, wings = [node.find_child("wing_l"), node.find_child("wing_r")], at = i * 1.9, high = 5.5 + i * 0.9, wide = 9.0 + i * 3.0 })


func _process(delta: float) -> void:
	_time += delta
	var cam := get_viewport().get_camera_3d()
	var here := cam.global_position.z if cam else 0.0
	if march: _sea.position = Vector3(0, 0, snappedf(here - 20.0, 2.0))
	for ship in fleet: ship.go(0.0, delta)
	for i in _gulls.size():
		var b := _gulls[i]
		var a: float = _time * 0.32 + b.at
		b.node.position = Vector3(sin(a) * b.wide, b.high + 0.5 * sin(a * 2.3), here - 46.0 - i * 4.0 + cos(a) * 7.0)
		b.node.rotation = Vector3(0, a - PI / 2.0 + PI, 0.25)
		var beat := sin(_time * 7.0 + i) * 0.55 * smoothstep(-0.4, 0.5, sin(_time * 0.8 + i * 2.0)) + 0.1
		b.wings[0].rotation.z = beat
		b.wings[1].rotation.z = -beat
	_leap -= delta
	if _leap > 0.0: return
	_leap = randf_range(1.2, 3.2)
	var z := here - randf_range(26.0, 44.0)
	_jump(Vector3(Game.road_x(z) + randf_range(6.0, 13.0) if march else randf_range(5.0, 12.0) * (1.0 if randf() < 0.5 else -1.0), SEA, z))


## A fish leaps out of the water.
func _jump(from: Vector3) -> void:
	var fish := put("fish", from, 0.0, 2.6, Rift.DIR)
	var way := Vector3(randf_range(-1, 1), 0, randf_range(-0.6, 0.6)).normalized() * 2.6
	splash(self, from, 0.7)
	var t := fish.create_tween()
	t.tween_method(func(k: float) -> void:
		fish.position = from + way * k + Vector3.UP * (sin(k * PI) * 1.5 - 0.25)
		fish.rotation = Vector3(-1.1 * cos(k * PI), atan2(way.x, way.z), 0), 0.0, 1.0, 0.95)
	t.tween_callback(func() -> void: splash(self, from + way, 0.9))
	t.tween_callback(fish.queue_free)


static var _drop: SphereMesh
## Drops fly up where something hits the water.
static func splash(root: Node3D, at: Vector3, big: float) -> void:
	if not _drop:
		_drop = SphereMesh.new()
		_drop.radius = 0.09
		_drop.height = 0.18
		_drop.radial_segments = 6
		_drop.rings = 3
		_drop.material = Game.shine(Color(0.9, 0.99, 1.0, 0.9))
	var p := CPUParticles3D.new()
	p.mesh = _drop
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.one_shot = true
	p.explosiveness = 0.95
	p.amount = int(10 + 8 * big)
	p.lifetime = 0.6
	p.direction = Vector3.UP
	p.spread = 32.0
	p.initial_velocity_min = 2.0 * big
	p.initial_velocity_max = 5.0 * big
	p.gravity = Vector3(0, -13, 0)
	p.scale_amount_min = 0.5 * big
	p.scale_amount_max = 1.5 * big
	p.position = Vector3(at.x, SEA, at.z)
	root.add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)


## The foam ring around one fighter.
static func wake(root: Node3D) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = PlaneMesh.new()
	node.material_override = _foam()
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(node)
	node.set_instance_shader_parameter("phase", randf() * 6.0)
	return node


static var _ring: ShaderMaterial
static func _foam() -> ShaderMaterial:
	if not _ring:
		_ring = ShaderMaterial.new()
		_ring.shader = preload("res://assets/shaders/wake.gdshader")
		_ring.render_priority = -5
	return _ring
