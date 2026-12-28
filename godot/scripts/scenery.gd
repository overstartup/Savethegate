class_name Scenery
## Ground, light, trees, castle. Same look for both kinds of level.

const TREES := ["CommonTree_1", "CommonTree_2", "CommonTree_3", "CommonTree_4", "Pine_1", "Pine_2", "Pine_3"]
const SMALL := ["Bush_Common", "Bush_Common_Flowers", "Fern_1", "Rock_Medium_1", "Rock_Medium_2", "Rock_Medium_3", "Plant_1", "Mushroom_Common"]
const GRASS := ["Grass_Common_Short", "Grass_Common_Tall", "Grass_Wispy_Short", "Flower_3_Group", "Flower_4_Group"]


static var _stone := Color.WHITE


static func light(root: Node3D) -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, 38, 0)
	sun.light_color = Color(1.0, 0.94, 0.82)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 42.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	root.add_child(sun)
	var world := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.56, 0.76, 0.92)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.70, 0.78, 0.95)
	e.ambient_light_energy = 0.45
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.fog_enabled = true
	e.fog_light_color = Color(0.62, 0.78, 0.90)
	e.fog_density = 0.0035
	e.adjustment_enabled = true
	e.adjustment_saturation = 1.18
	e.adjustment_contrast = 1.08
	world.environment = e
	root.add_child(world)


static func build(root: Node3D, mode: int, rng: RandomNumberGenerator) -> void:
	light(root)
	var march := mode == Game.Mode.MARCH
	var bend := Game.BEND if march else 0.0
	ground(root, bend)
	var last := -130 if march else -40
	for z in range(14, last, -3):
		for side: float in [-1.0, 1.0]:
			var mid := sin(z * 0.06) * bend
			if z > -2 and not march: continue
			_put(root, "nature", TREES[rng.randi() % TREES.size()], Vector3(mid + side * rng.randf_range(7.4 if march else 6.6, 13.0), 0, z + rng.randf_range(-1, 1)), rng.randf() * TAU, rng.randf_range(0.75, 1.15))
			if rng.randf() < 0.75: _put(root, "nature", SMALL[rng.randi() % SMALL.size()], Vector3(mid + side * rng.randf_range(6.6, 8.6) * (1.0 if march else 0.8), 0, z + rng.randf_range(-1.5, 1.5)), rng.randf() * TAU, rng.randf_range(0.7, 1.1))
	for from in range(10, last, -20): _grass(root, from, bend, rng)
	if march:
		for camp_z: float in [-17.0, -33.0, -49.0, -65.0, -81.0]:
			var x := Game.road_x(camp_z)
			_put(root, "castle", "flag-wide", Vector3(x - 5.6, 0, camp_z - 2.0), 0.0, 3.0)
			_put(root, "pirate", "barrel", Vector3(x + 6.2, 0, camp_z + 0.5), rng.randf() * TAU, 0.7)
			_put(root, "pirate", "crate", Vector3(x + 6.4, 0, camp_z - 1.2), rng.randf() * TAU, 0.8)
		_put(root, "castle", "siege-ram", Vector3(Game.road_x(-42) - 7.4, 0, -42), 0.7, 3.0)
		_put(root, "castle", "siege-catapult-demolished", Vector3(Game.road_x(-73) + 7.6, 0, -73), -0.8, 3.0)
		_put(root, "castle", "siege-tower-demolished", Vector3(Game.road_x(-90) - 8.2, 0, -90), 0.5, 3.0)
		castle(root, Vector3(Game.road_x(-114), 0, -114))
	else:
		castle(root, Vector3(0, 0, 4.4))


static func ground(root: Node3D, bend: float) -> void:
	var noise := NoiseTexture2D.new()
	noise.seamless = true
	noise.generate_mipmaps = true
	noise.noise = FastNoiseLite.new()
	noise.noise.frequency = 0.02
	var material := ShaderMaterial.new()
	material.shader = preload("res://assets/shaders/ground.gdshader")
	material.set_shader_parameter("noise", noise)
	material.set_shader_parameter("bend", bend)
	var plane := MeshInstance3D.new()
	plane.mesh = PlaneMesh.new()
	plane.mesh.size = Vector2(90, 220)
	plane.position.z = -60
	plane.material_override = material
	root.add_child(plane)


## A gate between two towers, with walls to both sides. The kit's pieces are 1 m wide: three times bigger here.
static func castle(root: Node3D, at: Vector3, tint := Color(0.60, 0.60, 0.72)) -> void:
	_stone = tint
	const S := 3.0
	for side: float in [-1.0, 1.0]:
		var x := side * 3.3
		_put(root, "castle", "tower-square-base", at + Vector3(x, 0, 0), 0.0, S)
		_put(root, "castle", "tower-square-top", at + Vector3(x, 1.01 * S, 0), 0.0, S)
		_put(root, "castle", "flag", at + Vector3(x, 1.3 * S, 0), 0.0, 2.6)
		for i in 5: _put(root, "castle", "wall", at + Vector3(side * (6.3 + i * S), 0, 0), PI / 2.0, S)
	_put(root, "castle", "wall-narrow-gate", at, PI / 2.0, S * 1.2)
	_put(root, "castle", "metal-gate", at, PI / 2.0, S * 1.2)


static func _put(root: Node3D, kit: String, model: String, at: Vector3, turn: float, big: float) -> void:
	var node: Node3D = load("res://assets/%s/%s.%s" % [kit, model, "gltf" if kit == "nature" else "glb"]).instantiate()
	node.position = at
	node.rotation.y = turn
	node.scale = Vector3.ONE * big
	if kit == "castle": _paint(node, _stone)
	root.add_child(node)


## The kit is very pale: darker stone. One painted copy per material.
static func _paint(node: Node3D, tint: Color) -> void:
	for mesh: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		for i in mesh.mesh.get_surface_count():
			var material: StandardMaterial3D = mesh.mesh.surface_get_material(i)
			if material and material.albedo_color != tint: material.albedo_color = tint # shared by all pieces of this kind


## One draw per kind and 20 m of road, so what is behind the camera costs nothing.
static func _grass(root: Node3D, from: float, bend: float, rng: RandomNumberGenerator) -> void:
	for model: String in GRASS:
		var source: Node = load("res://assets/nature/%s.gltf" % model).instantiate()
		var mesh: Mesh = source.find_children("*", "MeshInstance3D", true, false)[0].mesh
		source.free()
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = mesh
		many.instance_count = 9 if model.begins_with("Flower") else 40
		for i in many.instance_count:
			var z := from - rng.randf() * 20.0
			var x := sin(z * 0.06) * bend + (1.0 if rng.randf() < 0.5 else -1.0) * rng.randf_range(4.2, 11.0)
			many.set_instance_transform(i, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.6, 1.1)), Vector3(x, 0, z)))
		var node := MultiMeshInstance3D.new()
		node.multimesh = many
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(node)
