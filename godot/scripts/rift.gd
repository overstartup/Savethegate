class_name Rift
## Stage 1, Abyssal Rift: a drowned temple road that sinks down to Krakoth's hall.

const DIR := "res://assets/stage1/"
const CORALS := ["flower", "feather_red", "feather_violet", "flower", "feather_red", "feather_blue", "tubes", "coral_red", "brain", "coral_blue", "anemone"]
const EDGE := 6.5 ## here the ridge ends and the cliff begins
## Mouths in the road that blow hot water, as [z, how far from the middle of the road].
const VENTS := [[-22.0, 2.4], [-43.0, -2.8], [-65.0, 2.6], [-78.0, -2.4], [-94.0, 0.5], [-108.0, -2.6], [-124.0, 2.4], [-141.0, -2.4], [-158.0, 2.6]]


## shortcut: other stages get their colours here until they have scenery of their own.
static func light(root: Node3D, stage := 0) -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-58, 32, 0)
	sun.light_color = Color(0.78, 0.97, 1.0)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 52.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	root.add_child(sun)
	var world := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.012, 0.07, 0.17)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.38, 0.52, 0.95)
	e.ambient_light_energy = 0.55
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.fog_enabled = true
	e.fog_mode = Environment.FOG_MODE_DEPTH
	e.fog_light_color = Color(0.015, 0.11, 0.24)
	e.fog_depth_begin = 32.0
	e.fog_depth_end = 72.0
	e.fog_density = 0.95
	e.glow_enabled = true
	e.glow_intensity = 0.55
	e.glow_bloom = 0.03
	e.glow_hdr_threshold = 1.0
	e.adjustment_enabled = true
	e.adjustment_saturation = 1.2
	e.adjustment_contrast = 1.06
	if stage > 0:
		var tint: Dictionary = Save.book.stages[stage].tint
		var main_color := Color(tint.primary)
		e.background_color = main_color.darkened(0.6)
		e.fog_light_color = main_color.darkened(0.45)
		e.ambient_light_color = main_color.lightened(0.35)
		sun.light_color = Color(tint.glow).lightened(0.5)
	world.environment = e
	root.add_child(world)


static func build(root: Node3D, march: bool, rng: RandomNumberGenerator, stage := 0) -> void:
	light(root, stage)
	ground(root, march)
	var last := -204 if march else -50
	_garden(root, march, last, rng)
	_ruins(root, march, last, rng)
	_abyss(root, march, last, rng)
	_kelp(root, march, last, rng)
	_rays(root, march, last, rng)
	_fish(root, march, last, rng)
	if march:
		for flight: float in [-24.0, -57.0]: _stairs(root, flight)
		for v: Array in VENTS: put(root, "vent", _side(v[1], v[0], true), rng.randf() * TAU, 1.0)
		var ship: Node3D = load("res://assets/stage1/ship-wreck.glb").instantiate()
		ship.position = _side(-14.5, -50.0, true) + Vector3(0, -1.6, 0)
		ship.rotation = Vector3(0.1, 0.7, 0.28)
		root.add_child(ship)
		_tint(ship, Color(0.42, 0.62, 0.62))
		for i in 7: _prop(root, ["chest", "barrel", "crate", "cannon"][i % 4], _side((1.0 if i % 2 else -1.0) * rng.randf_range(EDGE - 0.6, EDGE), -46.0 - i * 1.6, true), rng.randf() * TAU, 0.7)


## Coral grows in thick beds along both edges, big ones behind, and hangs over the cliff.
static func _garden(root: Node3D, march: bool, last: int, rng: RandomNumberGenerator) -> void:
	for z in range(8, last, -11):
		for side: float in [-1.0, 1.0]:
			if z > -3 and not march: continue
			if rng.randf() < 0.2: continue # wide gaps: the fight, the ships and the deep must be seen
			var bed := z + rng.randf_range(-1.0, 1.0)
			var first := rng.randi()
			for i in 3: # one big, two around it
				var at := _side(side * (EDGE + (0.35 if i == 0 else rng.randf_range(-0.2, 0.5))), bed + (0.0 if i == 0 else (i - 1.5) * 1.5), march)
				put(root, CORALS[(first + i * 3) % CORALS.size()], at, rng.randf() * TAU, rng.randf_range(1.15, 1.5) if i == 0 else rng.randf_range(0.5, 0.85))
			var hang := put(root, ["feather_red", "feather_violet", "feather_blue"][first % 3], _side(side * (EDGE + 1.5), bed + 2.0, march) + Vector3(0, -2.4, 0), rng.randf() * TAU, 1.2)
			hang.rotation.z = -side * 0.9


## Temple fronts of three columns stand beside the road, as in the stage picture; between them single columns.
static func _ruins(root: Node3D, march: bool, last: int, rng: RandomNumberGenerator) -> void:
	var side := 1.0
	for z in range(-12, last, -30):
		side = -side
		for i in 3: put(root, "column", _side(side * (EDGE + 0.5), z - (i - 1) * 1.6, march), rng.randf(), 0.7)
		for i in 2: put(root, "lintel", _side(side * (EDGE + 0.5), z - (i - 0.5) * 1.6, march) + Vector3(0, 2.98, 0), PI / 2.0, 0.62)
		put(root, "slab", _side(side * (EDGE + 0.3), z, march), PI / 2.0 * side, 0.85)
		var broken := put(root, "column_broken", _side(-side * (EDGE + 0.1), z - 14.0, march), rng.randf(), 1.0)
		broken.rotation.z = side * 0.1
		put(root, "column_broken", _side(-side * (EDGE + 0.1), z - 16.2, march) + Vector3(0, 0.4, 0), rng.randf() * TAU, 0.8).rotation.x = PI / 2.0


## Pillars of rock with coral rise out of the deep on both sides.
static func _abyss(root: Node3D, march: bool, last: int, rng: RandomNumberGenerator) -> void:
	for z in range(4, last, -17):
		for side: float in [-1.0, 1.0]:
			if rng.randf() < 0.2: continue
			var at := _side(side * rng.randf_range(13.0, 17.0), z + rng.randf_range(-3, 3), march) + Vector3(0, rng.randf_range(-3.5, -0.6), 0)
			var big := rng.randf_range(0.7, 1.25)
			put(root, "cliff", at, rng.randf() * TAU, big)
			for i in 3: put(root, CORALS[rng.randi() % CORALS.size()], at + Vector3(sin(i * 2.1), 0, cos(i * 2.1)) * big, rng.randf() * TAU, 0.9)


static func _side(off: float, z: float, march: bool) -> Vector3:
	if not march: return Vector3(off, 0, z)
	return Vector3(Game.road_x(z) + off, Game.height(z), z)


static func ground(root: Node3D, march: bool) -> void:
	var noise := NoiseTexture2D.new()
	noise.seamless = true
	noise.generate_mipmaps = true
	noise.noise = FastNoiseLite.new()
	noise.noise.frequency = 0.02
	var material := ShaderMaterial.new()
	material.shader = preload("res://assets/shaders/seabed.gdshader")
	material.set_shader_parameter("noise", noise)
	material.set_shader_parameter("bend", Game.BEND if march else 0.0)
	material.set_shader_parameter("sink", 1.0 if march else 0.0)
	for part in 9 if march else 4: # in pieces, so what is out of sight is not drawn
		var plane := MeshInstance3D.new()
		plane.mesh = PlaneMesh.new()
		plane.mesh.size = Vector2(64, 30)
		plane.mesh.subdivide_width = 84
		plane.mesh.subdivide_depth = 40
		plane.position.z = 10.0 - part * 30.0
		plane.material_override = material
		plane.custom_aabb = AABB(Vector3(-32, -19, -15), Vector3(64, 21, 30))
		plane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(plane)


static func put(root: Node3D, model: String, at: Vector3, turn: float, big: float) -> Node3D:
	var node: Node3D = load(DIR + model + ".glb").instantiate()
	node.position = at
	node.rotation.y = turn
	node.scale = Vector3.ONE * big
	for mesh: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = _swaying() if model == "anemone" else Creature.clay()
	root.add_child(node)
	return node


static var _sway: ShaderMaterial
static func _swaying() -> ShaderMaterial:
	if not _sway:
		_sway = Creature.clay(false)
		_sway.set_shader_parameter("sway", 0.16)
	return _sway


static func _prop(root: Node3D, model: String, at: Vector3, turn: float, big: float) -> void:
	var node: Node3D = load(DIR + model + ".glb").instantiate()
	node.position = at
	node.rotation = Vector3(0.15, turn, 0.2)
	node.scale = Vector3.ONE * big
	_tint(node, Color(0.5, 0.7, 0.68))
	root.add_child(node)


static func _tint(node: Node3D, tint: Color) -> void:
	for mesh: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		for i in mesh.mesh.get_surface_count():
			var material := mesh.mesh.surface_get_material(i) as StandardMaterial3D
			if material: material.albedo_color = tint


static func _stairs(root: Node3D, from: float) -> void:
	for i in 8:
		var material := StandardMaterial3D.new() # each step a little different
		material.albedo_color = Color(0.13, 0.31, 0.32) * (1.0 + 0.14 * sin(i * 2.3))
		material.roughness = 0.9
		var z := from - 0.31 - i * 0.625
		var step := MeshInstance3D.new()
		step.mesh = BoxMesh.new()
		step.mesh.size = Vector3(12.6 - 0.12 * (i % 3), 0.5, 0.66)
		step.material_override = material
		step.position = Vector3(Game.road_x(z), Game.height(z) - 0.14, z)
		root.add_child(step)


static func bubbles(amount: int, box: Vector3, rise: float, size: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.mesh = SphereMesh.new()
	p.mesh.radius = size
	p.mesh.height = size * 2.0
	p.mesh.radial_segments = 8
	p.mesh.rings = 4
	p.material_override = Game.shine(Color(0.7, 0.95, 1.0, 0.38))
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.amount = amount
	p.lifetime = 5.0
	p.preprocess = 5.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = box
	p.direction = Vector3.UP
	p.spread = 8.0
	p.gravity = Vector3.ZERO
	p.initial_velocity_min = rise * 0.6
	p.initial_velocity_max = rise
	p.scale_amount_min = 0.4
	p.scale_amount_max = 1.3
	return p


static func _kelp(root: Node3D, march: bool, last: int, rng: RandomNumberGenerator) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for blade in 3:
		var turn := Basis(Vector3.UP, blade * 1.05)
		for j in 8:
			var corner: Array[Vector3] = []
			for up in 2:
				var t := (j + up) / 8.0
				var wide := 0.17 * sin(clampf(t * 1.1 + 0.12, 0, 1) * PI) + 0.02
				for s: float in [-1.0, 1.0]: corner.append(turn * Vector3(s * wide + 0.1 * sin(t * 9.0 + blade), t * (2.6 + blade * 0.5), 0.06 * cos(t * 7.0)))
			for k: int in [0, 1, 3, 0, 3, 2, 0, 3, 1, 0, 2, 3]:
				var t := (j + int(k > 1)) / 8.0
				st.set_color(Color(0.08 + 0.32 * t, 0.36 + 0.42 * t, 0.22 + 0.08 * t, 0.12))
				st.set_normal(Vector3(0, 0.8, 0.6))
				st.add_vertex(corner[k])
	var mesh := st.commit()
	var material := Creature.clay(false)
	material.set_shader_parameter("sway", 0.055)
	for from in range(8, last, -20):
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = mesh
		many.instance_count = 9
		for i in many.instance_count:
			var z := from - rng.randf() * 20.0
			var at := _side((1.0 if rng.randf() < 0.5 else -1.0) * rng.randf_range(EDGE - 0.1, EDGE + 0.8), z, march)
			many.set_instance_transform(i, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.5, 1.2)), at))
		var node := MultiMeshInstance3D.new()
		node.multimesh = many
		node.material_override = material
		root.add_child(node)


static func _rays(root: Node3D, march: bool, last: int, rng: RandomNumberGenerator) -> void:
	var material := ShaderMaterial.new()
	material.shader = preload("res://assets/shaders/ray.gdshader")
	for z in range(0, last, -14):
		var ray := MeshInstance3D.new()
		ray.mesh = QuadMesh.new()
		ray.mesh.size = Vector2(rng.randf_range(1.5, 3.5), 15)
		ray.material_override = material
		ray.position = _side(rng.randf_range(-7, 7), z, march) + Vector3(0, 5.5, 0)
		ray.rotation = Vector3(-0.35, 0.0, 0.32)
		ray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(ray)


static func _fish(root: Node3D, march: bool, last: int, rng: RandomNumberGenerator) -> void:
	for z in range(-6, last, -13):
		var school := FishSchool.new()
		school.position = _side((1.0 if rng.randf() < 0.5 else -1.0) * rng.randf_range(11.5, 14.0), z, march) + Vector3(0, rng.randf_range(1.6, 3.0), 0)
		root.add_child(school)


static func arena(root: Node3D) -> void: ## behind the hero in the menu
	light(root)
	ground(root, false)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for side: float in [-1.0, 1.0]:
		put(root, "column", Vector3(side * 3.0, 0, -5), 0.0, 1.0)
		put(root, "column_broken", Vector3(side * 5.0, 0, -8), 0.0, 1.0)
		put(root, "coral_red", Vector3(side * 2.4, 0, -2.6), side, 1.0)
		put(root, "tubes", Vector3(side * 3.6, 0, -3.0), side, 1.0)
		put(root, "anemone", Vector3(side * 1.9, 0, -1.4), side, 0.7)
	put(root, "lintel", Vector3(0, 4.5, -5), 0.0, 1.5)
	_kelp(root, false, -10, rng)
	_rays(root, false, -10, rng)
	var air := bubbles(24, Vector3(4, 1, 3), 0.7, 0.05)
	air.position = Vector3(0, 0, -2)
	root.add_child(air)
