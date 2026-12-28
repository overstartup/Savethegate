class_name Figure
extends Node3D
## One animated character: a model from assets/heroes with its clothes joined into a few meshes.
## Legs follow the real speed over ground, the upper body can strike while the legs run. Front is +Z.

## Meters of ground that pass under the feet of a walker per second of animation (measured with stride.gd).
const WALK_SPEED := 0.98
const LEFT_AHEAD := 0.0 ## part of the run animation at which the left foot is foremost
const LEGS := ["root", "pelvis", "thigh_l", "calf_l", "foot_l", "ball_l", "ball_leaf_l", "thigh_r", "calf_r", "foot_r", "ball_r", "ball_leaf_r"]

static var _loaded := {}

var size := 1.0
var walks := false
var skeleton: Skeleton3D
var _moves: AnimationPlayer
var _tree: AnimationTree
var _attack: AnimationNodeOneShot
var _materials: Array[ShaderMaterial] = []
var _body: MeshInstance3D ## a sculpted monster on this skeleton
var _blend := 0.0
var _flash := 0.0
var _speed := 0.0
var twist := 0.0: ## the chest looks this far to the side of the legs
	set(angle):
		twist = clampf(angle, -1.75, 1.75)
		if not _waist and twist != 0.0 and (_gait or walks): # after the legs
			_waist = Waist.new()
			skeleton.add_child(_waist)
		if _waist: _waist.angle = twist
var _waist: Waist
var _gait: Gait


class Waist extends SkeletonModifier3D:
	var angle := 0.0
	func _process_modification_with_delta(_delta: float) -> void:
		var sk := get_skeleton()
		for name: String in ["spine_01", "spine_02"]:
			var bone := sk.find_bone(name)
			var pose := sk.get_bone_global_pose(bone)
			pose.basis = Basis(Vector3.UP, angle * 0.5) * pose.basis
			sk.set_bone_global_pose(bone, pose)


## file: a model in assets/heroes. walker: heavy ones walk, all others run.
func setup(file: String, glow: Color, new_size := 1.0, walker := false, corrupt := 0.0, costume := "") -> Figure:
	size = new_size
	walks = walker
	var model: Node3D = _load(file).instantiate()
	model.scale = Vector3.ONE * size
	add_child(model)
	_moves = model.find_children("*", "AnimationPlayer", true, false)[0]
	skeleton = model.find_children("*", "Skeleton3D", true, false)[0]
	if costume: _wear(model, costume)
	else: _dress_up(model, file, glow, corrupt)
	_borrow("Run", "Ranger")
	_borrow("Walk", "SnowQueen")
	_moves.get_animation("Idle").loop_mode = Animation.LOOP_LINEAR
	_moves.get_animation("Cheer").loop_mode = Animation.LOOP_LINEAR
	_build_tree()
	return self


static func _load(file: String) -> PackedScene:
	return _loaded.get_or_add(file, load("res://assets/heroes/%s.glb" % file))


## All models have the same bones, so one can move like another.
func _borrow(move: String, from: String) -> void:
	if not _loaded.has(move):
		var other: Node = _load(from).instantiate()
		var player: AnimationPlayer = other.find_children("*", "AnimationPlayer", true, false)[0]
		var copy: Animation = player.get_animation("Move").duplicate(true)
		copy.loop_mode = Animation.LOOP_LINEAR
		_loaded[move] = copy
		other.free()
	var library := _moves.get_animation_library("")
	if not library.has_animation(move): library.add_animation(move, _loaded[move])


func _build_tree() -> void:
	var graph := AnimationNodeBlendTree.new()
	for part: Array in [["idle", "Idle"], ["go", "Walk" if walks else "Run"], ["strike", "Attack"], ["pain", "Hit_A"]]:
		var clip := AnimationNodeAnimation.new()
		clip.animation = part[1]
		graph.add_node(part[0], clip)
	for scale_node in ["pace", "haste"]: graph.add_node(scale_node, AnimationNodeTimeScale.new())
	graph.add_node("legs", AnimationNodeBlend2.new())
	_attack = _one_shot(0.06, 0.16)
	graph.add_node("attack", _attack)
	graph.add_node("hurt", _one_shot(0.04, 0.12))
	for wire: Array in [["pace", 0, "go"], ["haste", 0, "strike"], ["legs", 0, "idle"], ["legs", 1, "pace"], ["hurt", 0, "legs"], ["hurt", 1, "pain"], ["attack", 0, "hurt"], ["attack", 1, "haste"], ["output", 0, "attack"]]:
		graph.connect_node(wire[0], wire[1], wire[2])
	_tree = AnimationTree.new()
	_tree.tree_root = graph
	add_child(_tree)
	_tree.anim_player = _tree.get_path_to(_moves)
	_tree.root_node = _tree.get_path_to(_moves.get_node(_moves.root_node))
	_tree.active = true
	_tree.advance(randf()) # nobody breathes in step


## Plays on the upper body only, so the legs keep running.
func _one_shot(fade_in: float, fade_out: float) -> AnimationNodeOneShot:
	var shot := AnimationNodeOneShot.new()
	shot.fadein_time = fade_in
	shot.fadeout_time = fade_out
	shot.filter_enabled = true
	var clip := _moves.get_animation("Attack")
	for track in clip.get_track_count():
		var path := clip.track_get_path(track)
		shot.set_filter_path(path, not String(path.get_concatenated_subnames()) in LEGS)
	return shot


## Speed over ground in m/s. way: where it goes, seen from the hips. The clip moves the arms, Gait plants the feet in step with it.
func go(speed: float, delta: float, way := 0.0) -> void:
	_speed = speed
	_blend = move_toward(_blend, clampf(speed / 0.8, 0.0, 1.0), delta * 7.0)
	_tree.set("parameters/legs/blend_amount", _blend)
	if walks or (not _gait and speed == 0.0):
		_tree.set("parameters/pace/scale", maxf(speed / (WALK_SPEED * size), 0.35))
		return
	if not _gait:
		_gait = Gait.new()
		skeleton.add_child(_gait)
	_gait.influence = _blend
	_gait.speed = lerpf(_gait.speed, speed / size, 1.0 - exp(-12.0 * delta))
	_gait.way = lerp_angle(_gait.way, way, 1.0 - exp(-16.0 * delta))
	var clip := _moves.get_animation("Run").length
	_tree.set("parameters/pace/scale", Gait.cadence(_gait.speed) * clip)
	_gait.phase = fposmod(float(_tree.get("parameters/go/current_position")) / clip - LEFT_AHEAD, 1.0)


func strike(pace: float) -> void:
	_attack.filter_enabled = _speed > 0.5 # standing still, the whole body puts its weight in
	_tree.set("parameters/haste/scale", pace)
	_tree.set("parameters/attack/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)


func hurt() -> void:
	if _flash <= 0.0: _flash = 0.35
	if not _tree.get("parameters/attack/active"): _tree.set("parameters/hurt/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)


func fall() -> void:
	_flash = 0.85
	_tree.active = false
	_moves.play("Death_A", 0.1, 1.5)


## Up again after a fall.
func rise() -> void:
	_moves.stop()
	_tree.active = true


func cheer() -> void:
	_tree.active = false
	_moves.play("Cheer", 0.2)


func set_frost(frost: float) -> void:
	for m in _materials: m.set_shader_parameter("frost", frost)
	if _body: _body.set_instance_shader_parameter("frost", frost)
	_tree.set("parameters/pace/scale", 0.0 if frost > 0.9 else 1.0)


func _process(delta: float) -> void:
	if _flash > 0.0:
		_flash = move_toward(_flash, 0.0, delta * 4.0)
		if _body: _body.set_instance_shader_parameter("flash", _flash)
		for m in _materials: m.set_shader_parameter("flash", _flash)


## A monster from assets/stage*, sculpted around the heroes' skeleton: it moves with their animations.
func _wear(model: Node3D, costume: String) -> void:
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false): mesh.free()
	var source: Node = load(costume).instantiate()
	var from: MeshInstance3D = source.find_children("*", "MeshInstance3D", true, false)[0]
	var skin := Skin.new()
	for i in from.skin.get_bind_count():
		var bone := from.skin.get_bind_name(i)
		skin.add_named_bind(bone, skeleton.get_bone_global_rest(skeleton.find_bone(bone)).affine_inverse())
	_body = MeshInstance3D.new()
	_body.mesh = from.mesh
	_body.skin = skin
	_body.material_override = Creature.clay()
	skeleton.add_child(_body)
	_body.skeleton = NodePath("..")
	source.free()


func _dress_up(model: Node3D, file: String, glow: Color, corrupt: float) -> void:
	var joined: Dictionary = _loaded.get_or_add("joined " + file, {})
	if joined.is_empty(): _join(model, joined)
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if mesh.skin:
			mesh.free()
			continue
		mesh.material_override = _dress(_skins_of(mesh), glow, corrupt)
		var part := String(mesh.name)
		if part.ends_with("Cape"): mesh.material_override.set_shader_parameter("collar", mesh.mesh.get_aabb().end.y)
		if part.ends_with("Wings"): mesh.material_override.set_shader_parameter("flutter", true)
		if "Staff" in part or "Wand" in part: mesh.material_override.set_shader_parameter("magic", 1.0)
	for skins: String in joined.meshes:
		var body := MeshInstance3D.new()
		body.mesh = joined.meshes[skins]
		body.skin = joined.skin
		body.material_override = _dress(skins, glow, corrupt)
		skeleton.add_child(body)
		body.skeleton = NodePath("..")


## The picture and relief a part wears are its material's name; Godot numbers copies after the six characters.
static func _skins_of(mesh: MeshInstance3D) -> String:
	return RegEx.create_from_string("(_[0-9a-f]{6})\\d+$").sub(mesh.get_active_material(0).resource_name, "$1")


func _dress(skins: String, glow: Color, corrupt: float) -> ShaderMaterial:
	var pictures := skins.split("__")
	var material := ShaderMaterial.new()
	material.shader = preload("res://assets/shaders/hero.gdshader")
	material.set_shader_parameter("skin", load("res://assets/heroes/skins/%s.jpg" % pictures[0]))
	if pictures.size() > 1: material.set_shader_parameter("relief", load("res://assets/heroes/skins/%s.jpg" % pictures[1]))
	material.set_shader_parameter("detailed", pictures.size() > 1)
	material.set_shader_parameter("glow", glow)
	material.set_shader_parameter("corrupt", corrupt)
	material.next_pass = Creature.ink()
	_materials.append(material)
	return material


## Clothes, head and hair come as a dozen parts. Parts with the same picture become one mesh: far fewer draws.
static func _join(model: Node3D, joined: Dictionary) -> void:
	const KINDS: Array[int] = [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TANGENT, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_BONES, Mesh.ARRAY_WEIGHTS, Mesh.ARRAY_INDEX]
	var number_of := {}
	var bodies := {}
	for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if not part.skin: continue
		var arrays := part.mesh.surface_get_arrays(0)
		var skins := _skins_of(part)
		if not bodies.has(skins):
			bodies[skins] = []
			bodies[skins].resize(Mesh.ARRAY_MAX)
			for kind in KINDS: bodies[skins][kind] = arrays[kind].slice(0, 0)
		var body: Array = bodies[skins]
		var corners: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		for i in corners.size(): corners[i] += body[Mesh.ARRAY_VERTEX].size()
		arrays[Mesh.ARRAY_INDEX] = corners
		var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
		var numbers := {}
		for i in bones.size():
			if not numbers.has(bones[i]) and weights[i] > 0:
				var bind := [part.skin.get_bind_name(bones[i]), part.skin.get_bind_bone(bones[i]), part.skin.get_bind_pose(bones[i])]
				numbers[bones[i]] = number_of.get_or_add(bind, number_of.size())
			bones[i] = numbers.get(bones[i], 0)
		arrays[Mesh.ARRAY_BONES] = bones
		for kind in KINDS: body[kind].append_array(arrays[kind])
	joined.skin = Skin.new()
	for bind: Array in number_of:
		if bind[0]: joined.skin.add_named_bind(bind[0], bind[2])
		else: joined.skin.add_bind(bind[1], bind[2])
	joined.meshes = {}
	for skins: String in bodies:
		joined.meshes[skins] = ArrayMesh.new()
		joined.meshes[skins].add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, bodies[skins])
