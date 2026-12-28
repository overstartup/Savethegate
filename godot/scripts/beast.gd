class_name Beast
extends Node3D
## A monster with a real skeleton and recorded movements (tools/beasts.py). Code adds weight: it leans, crouches before a blow and throws itself into it.

const FOLDER := "res://assets/beasts/"
const TALL := 1.85 ## meters at size 1
## tall: height of the model. ground: how many of its own heights pass under the feet per second of the walk. blows: animation, where it holds its breath, where it lands.
const KINDS := {
	crab = { tall = 1.91, go = "Walk", ground = 1.9, hop = 0.16, blows = [["Bite_Front", 0.10, 0.29]], lunge = 0.7, scales = 4.0 },
	lanternfin = { tall = 3.11, go = "Walk", ground = 1.9, hop = 0.14, blows = [["Bite_Front", 0.08, 0.25]], lunge = 0.35, scales = 9.0 },
	jelly = { tall = 3.72, go = "Fast_Flying", idle = "Flying_Idle", hit = "HitReact", blows = [["Punch", 0.12, 0.33], ["Headbutt", 0.10, 0.29]], lunge = 0.6, scales = 3.0 },
	pirate = { tall = 1.76, go = "Run", ground = 3.04, hit = "HitReact", blows = [["Sword", 0.22, 0.42], ["Punch", 0.18, 0.38]], lunge = 0.45, scales = 6.0 },
	turtle = { tall = 3.23, go = "Walk", ground = 0.9, hit = "HitReact", blows = [["Punch", 0.30, 0.50], ["Weapon", 0.24, 0.46]], lunge = 0.5, scales = 8.0 },
	shark = { tall = 1.59, go = "Run", ground = 3.07, hit = "HitReact", blows = [["Sword", 0.24, 0.50], ["Punch", 0.20, 0.42]], lunge = 0.6, scales = 9.0 },
	kraken = { tall = 3.27, go = "Walk", ground = 0.89, hit = "HitReact", blows = [["Weapon", 0.24, 0.46]], lunge = 0.8, scales = 8.0 },
	tentacle = { tall = 19.7, go = "Tentacle_Idle", idle = "Tentacle_Idle", blows = [["Tentacle_Attack", 0.30, 0.50]], lunge = 0.0, scales = 8.0 },
}

static var _skin: ShaderMaterial

var size := 1.0
var kind := ""
var _k: Dictionary
var _model: Node3D
var _mesh: MeshInstance3D
var _moves: AnimationPlayer
var _tree: AnimationTree
var _clip: AnimationNodeAnimation
var _speed := 0.0
var _blend := 0.0
var _flash := 0.0
var _time := randf() * 10.0
var _windup := 0.4
var _attack := 9.0 ## seconds since the attack began
var _ready_at := 0.2
var _lands_at := 0.4
var _dead := -1.0
var _yaw := 0.0
var _lean := 0.0
var _scale := 1.0


static func skin() -> ShaderMaterial:
	if not _skin:
		_skin = ShaderMaterial.new()
		_skin.shader = preload("res://assets/shaders/beast.gdshader")
		var cells := NoiseTexture2D.new()
		cells.seamless = true
		cells.generate_mipmaps = true
		cells.width = 256
		cells.height = 256
		cells.noise = FastNoiseLite.new()
		cells.noise.noise_type = FastNoiseLite.TYPE_CELLULAR
		cells.noise.frequency = 0.06
		_skin.set_shader_parameter("skin", cells)
		_skin.next_pass = Creature.ink()
	return _skin


func setup(new_kind: String, new_size := 1.0) -> Beast:
	kind = new_kind
	size = new_size
	_k = KINDS[kind]
	_scale = TALL * size / _k.tall
	_model = load(FOLDER + kind + ".glb").instantiate()
	_model.scale = Vector3.ONE * _scale
	add_child(_model)
	_mesh = _model.find_children("*", "MeshInstance3D", true, false)[0]
	_mesh.material_override = skin()
	_mesh.set_instance_shader_parameter("scales", _k.scales)
	_moves = _model.find_children("*", "AnimationPlayer", true, false)[0]
	for loop: String in [_idle(), _k.go]: _moves.get_animation(loop).loop_mode = Animation.LOOP_LINEAR
	_build_tree()
	return self


func _idle() -> String:
	return _k.get("idle", "Idle")


func _build_tree() -> void:
	var graph := AnimationNodeBlendTree.new()
	for part: Array in [["idle", _idle()], ["go", _k.go], ["strike", _k.blows[0][0]], ["pain", _k.get("hit", "HitRecieve") if kind != "tentacle" else _idle()]]:
		var clip := AnimationNodeAnimation.new()
		clip.animation = part[1]
		graph.add_node(part[0], clip)
		if part[0] == "strike": _clip = clip
	for scale_node: String in ["pace", "haste"]: graph.add_node(scale_node, AnimationNodeTimeScale.new())
	graph.add_node("legs", AnimationNodeBlend2.new())
	for shot: Array in [["attack", 0.08, 0.22], ["hurt", 0.03, 0.14]]:
		var node := AnimationNodeOneShot.new()
		node.fadein_time = shot[1]
		node.fadeout_time = shot[2]
		graph.add_node(shot[0], node)
	for wire: Array in [["pace", 0, "go"], ["haste", 0, "strike"], ["legs", 0, "idle"], ["legs", 1, "pace"], ["hurt", 0, "legs"], ["hurt", 1, "pain"], ["attack", 0, "hurt"], ["attack", 1, "haste"], ["output", 0, "attack"]]:
		graph.connect_node(wire[0], wire[1], wire[2])
	_tree = AnimationTree.new()
	_tree.tree_root = graph
	add_child(_tree)
	_tree.anim_player = _tree.get_path_to(_moves)
	_tree.root_node = _tree.get_path_to(_moves.get_node(_moves.root_node))
	_tree.active = true
	_tree.advance(randf()) # nobody breathes in step


## Swimmers move in beats: a push, then a glide.
func push() -> float:
	var beat := fmod(_time * 1.15, 1.0)
	return 0.35 + 2.1 * exp(-beat * 4.0) * minf(beat * 12.0, 1.0)


## Speed over ground in m/s; the feet keep up with it.
func go(speed: float, delta: float) -> void:
	_speed = speed
	_blend = move_toward(_blend, clampf(speed / 0.8, 0.0, 1.0), delta * 6.0)
	_tree.set("parameters/legs/blend_amount", _blend)
	_tree.set("parameters/pace/scale", clampf(speed / (_k.ground * TALL * size), 0.5, 2.2) if _k.has("ground") else 1.0)


## pace: 1 / seconds until the blow lands.
func strike(pace: float) -> void:
	var blow: Array = _k.blows.pick_random()
	_windup = 1.0 / pace
	_attack = 0.0
	_ready_at = blow[1]
	_lands_at = blow[2]
	_clip.animation = blow[0]
	_tree.set("parameters/attack/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)


func hurt() -> void:
	if _flash <= 0.0: _flash = 0.35 # many small hits must not paint it white for good
	if _attack > _windup + 0.4 and not _tree.get("parameters/hurt/active"): _tree.set("parameters/hurt/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)


func fall() -> void:
	_flash = 0.8
	_dead = 0.0
	_tree.active = false
	if _moves.has_animation("Death"): _moves.play("Death", 0.08, 0.9)


func cheer() -> void: pass


func set_frost(frost: float) -> void:
	if _dead < 0.0: _tree.active = frost < 0.5
	_mesh.set_instance_shader_parameter("frost", frost)
	set_process(frost < 0.5)


func _process(delta: float) -> void:
	_time += delta
	_attack += delta
	_flash = move_toward(_flash, 0.0, delta * 4.0)
	_mesh.set_instance_shader_parameter("flash", _flash)
	if _dead >= 0.0:
		_dead += delta
		var up := minf(_dead / 0.45, 1.0) # thrown back, then it lies and flattens
		_model.position = Vector3(0, sin(up * PI) * 0.55, -0.7 * up) * size
		_model.rotation.x = -0.35 * sin(up * PI)
		if kind == "jelly": _model.scale = Vector3(1.0 + 0.4 * up, 1.0 - 0.6 * up, 1.0 + 0.4 * up) * _scale
		_mesh.set_instance_shader_parameter("charge", 0.0)
		return
	# slowly back to the moment before the blow, then everything at once
	var hold := _windup * 0.8
	var haste := 1.0
	if _attack < hold: haste = _ready_at / hold
	elif _attack < _windup: haste = (_lands_at - _ready_at) / (_windup - hold)
	_tree.set("parameters/haste/scale", haste)
	var ready := smoothstep(0.0, hold, _attack) if _attack < hold else maxf(1.0 - (_attack - hold) / (_windup - hold), 0.0)
	var blow := smoothstep(hold, _windup, _attack) * smoothstep(_windup + 0.4, _windup + 0.05, _attack)
	_mesh.set_instance_shader_parameter("charge", ready + blow)
	var turned := wrapf(global_rotation.y - _yaw, -PI, PI) / maxf(delta, 0.001)
	_yaw = global_rotation.y
	_lean = lerpf(_lean, clampf(turned * 0.07, -0.3, 0.3), 1.0 - exp(-8.0 * delta))
	var run := clampf(_speed / 3.0, 0.0, 1.0)
	var hop := absf(sin(_time * 11.0)) * run * float(_k.get("hop", 0.0))
	var swim := (0.25 + 0.14 * sin(_time * 2.2)) if kind == "jelly" else 0.0
	_model.position = Vector3(0, hop + swim, (-0.28 * ready + _k.lunge * blow) * size)
	_model.rotation = Vector3(0.10 * run - 0.16 * ready + 0.22 * blow, 0, -_lean)
	var flat := 0.13 * ready - 0.12 * blow + (0.05 * cos(_time * 22.0) * run if hop > 0.0 else 0.0)
	if kind == "jelly": flat += 0.09 * (push() - 1.0) * run
	_model.scale = Vector3(1.0 + flat * 0.6, 1.0 - flat, 1.0 + flat * 0.6) * _scale


## A tentacle of the deep: grows out of the floor, slams at the given second, sinks again.
static func burst_out(root: Node3D, at: Vector3, wait: float) -> void:
	var arm := Beast.new().setup("tentacle", 2.1)
	root.add_child(arm)
	arm.position = at + Vector3.DOWN * 4.5
	arm.rotation.y = randf_range(-0.6, 0.6)
	var t := arm.create_tween()
	t.tween_property(arm, "position:y", at.y, wait * 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_callback(arm.strike.bind(1.0 / (wait * 0.55)))
	t.tween_interval(wait * 0.55 + 0.6)
	t.tween_property(arm, "position:y", at.y - 5.0, 0.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	t.tween_callback(arm.queue_free)
