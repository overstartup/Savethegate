class_name Creature
extends Node3D
## A sculpted animal that is moved by code. Feet stand still on the ground until it is their turn to step.

static var _clay: ShaderMaterial
static var _ink: ShaderMaterial

var size := 1.0
var kind := ""
var _model: Node3D
var _sk: Skeleton3D
var _mesh: MeshInstance3D
var _legs: Array[Dictionary] = []
var _time := randf() * 10.0
var _speed := 0.0
var _flash := 0.0
var _windup := 0.4
var _attack := 9.0 ## seconds since the attack began
var _dead := -1.0
var _frost := 0.0
var _last := Vector3.ZERO
var _velocity := Vector3.ZERO
var _yaw := 0.0
var _way := 1.0 if randf() < 0.5 else -1.0


## The material of all sculpted things.
static func clay(outlined := true) -> ShaderMaterial:
	if not _clay:
		_clay = ShaderMaterial.new()
		_clay.shader = preload("res://assets/shaders/clay.gdshader")
		_clay.next_pass = ink()
	if outlined: return _clay
	var plain := ShaderMaterial.new()
	plain.shader = _clay.shader
	return plain


static func ink() -> ShaderMaterial:
	if not _ink:
		_ink = ShaderMaterial.new()
		_ink.shader = preload("res://assets/shaders/ink.gdshader")
	return _ink


func setup(new_kind: String, folder: String, new_size := 1.0) -> Creature:
	kind = new_kind
	size = new_size
	_model = load("%s/%s.glb" % [folder, kind]).instantiate()
	_model.scale = Vector3.ONE * size
	add_child(_model)
	_sk = _model.find_children("*", "Skeleton3D", true, false)[0]
	_mesh = _model.find_children("*", "MeshInstance3D", true, false)[0]
	_mesh.material_override = clay()
	_mesh.custom_aabb = AABB(Vector3(-2, -0.5, -2), Vector3(4, 4, 4))
	if kind == "crab":
		for i in 3:
			for side: String in ["l", "r"]:
				_leg("leg%d_%s" % [i, side], "shin%d_%s" % [i, side], Vector3(1.12 * (1.0 if side == "l" else -1.0), 0, [0.46, -0.1, -0.67][i]), (i + int(side == "l")) % 2)
	elif kind == "turtle":
		for i in 2:
			for side: String in ["l", "r"]:
				_leg("leg%d_%s" % [i, side], "shin%d_%s" % [i, side], Vector3(0.86 * (1.0 if side == "l" else -1.0), 0.1, [0.66, -0.46][i]), (i + int(side == "l")) % 2)
	return self


func _rest(bone: String) -> Vector3:
	return _sk.get_bone_global_rest(_sk.find_bone(bone)).origin


func _leg(thigh: String, shin: String, foot: Vector3, group: int) -> void:
	_legs.append({ thigh = _sk.find_bone(thigh), shin = _sk.find_bone(shin), hip = _rest(thigh), knee = _rest(shin), foot = foot, group = group, on = null, from = Vector3.ZERO, to = Vector3.ZERO, t = 1.0 })


## Swimmers move in beats: a push, then a glide.
func push() -> float:
	if kind != "jelly": return 1.0
	var beat := fmod(_time * 1.15, 1.0)
	return 0.35 + 2.1 * exp(-beat * 4.0) * minf(beat * 12.0, 1.0)


func go(speed: float, _delta: float) -> void:
	_speed = speed


## Here the attack animation is 1 second long up to the blow.
func strike(pace: float) -> void:
	_windup = 1.0 / pace
	_attack = 0.0


func hurt() -> void:
	if _flash <= 0.0: _flash = 0.35 # many small hits must not paint it white for good


func fall() -> void:
	_flash = 0.8
	_dead = 0.0


func cheer() -> void: pass


func set_frost(frost: float) -> void:
	_frost = frost
	_mesh.set_instance_shader_parameter("frost", frost)


func _process(delta: float) -> void:
	_flash = move_toward(_flash, 0.0, delta * 4.0)
	_mesh.set_instance_shader_parameter("flash", _flash)
	if _frost > 0.5: return
	_time += delta
	_attack += delta
	# before the blow it rises to 1, then the blow snaps to 1 and fades
	var ready := smoothstep(0.0, 0.8, _attack / _windup) if _attack < _windup else maxf(1.0 - (_attack - _windup) / 0.07, 0.0)
	var blow := 0.0 if _attack < _windup else smoothstep(0.0, 0.07, _attack - _windup) * smoothstep(0.55, 0.12, _attack - _windup)
	_mesh.set_instance_shader_parameter("charge", ready + blow)
	var now := global_position
	if delta > 0.0: _velocity = _velocity.lerp((now - _last) / delta, minf(delta * 15.0, 1.0))
	_last = now
	if _dead >= 0.0:
		_dead += delta
		_die()
		return
	match kind:
		"crab": _crab(delta, ready, blow)
		"turtle": _turtle(delta, ready, blow)
		"jelly": _jelly(ready, blow)
		"lanternfin": _fish(ready, blow)


func _turn(bone: String, euler: Vector3) -> void:
	_sk.set_bone_pose_rotation(_sk.find_bone(bone), Quaternion.from_euler(euler))


func _body(shift: Vector3, euler: Vector3) -> void:
	var root := _sk.find_bone("root")
	_sk.set_bone_pose_position(root, _sk.get_bone_rest(root).origin + shift)
	_sk.set_bone_pose_rotation(root, Quaternion.from_euler(euler))


func _crab(delta: float, ready: float, blow: float) -> void:
	# crabs run sideways and turn to face you only to strike
	var want := _way * 1.15 if _speed > 0.6 and ready + blow < 0.05 else 0.0
	_yaw = lerp_angle(_yaw, want, 1.0 - exp(-8.0 * delta))
	_model.rotation.y = _yaw
	var run := clampf(_speed / 2.5, 0.0, 1.0)
	_body(Vector3(0, 0.03 * sin(_time * 17.0) * run + 0.12 * ready - 0.1 * blow, -0.12 * ready + 0.3 * blow), Vector3(-0.22 * ready + 0.2 * blow, 0, 0.05 * sin(_time * 8.5) * run))
	for s: float in [1.0, -1.0]:
		var side := "l" if s > 0.0 else "r"
		var idle := sin(_time * 2.6 + s)
		_turn("arm_" + side, Vector3(-0.12 * idle - 0.7 * ready + 0.75 * blow, s * (0.05 * idle + 0.25 * ready - 0.55 * blow), 0))
		_turn("claw_" + side, Vector3(-0.35 * ready + 0.9 * blow, 0, s * 0.08 * idle))
		_turn("thumb_" + side, Vector3(0, 0, s * (0.12 + 0.12 * sin(_time * 5.0 + s) + 0.4 * ready - 0.45 * blow)))
		_turn("eye_" + side, Vector3(0.12 * sin(_time * 3.1 + s * 2.0), 0, 0.15 * sin(_time * 2.3 + s)))
	_walk(delta, 0.34, 0.24)


func _turtle(delta: float, ready: float, blow: float) -> void:
	# rears up on its hind legs and slams down
	var run := clampf(_speed / 1.5, 0.0, 1.0)
	_body(Vector3(0, 0.03 * sin(_time * 6.0) * run + 0.32 * ready - 0.1 * blow, 0.1 * blow), Vector3(-0.42 * ready + 0.12 * blow, 0, 0.05 * sin(_time * 3.0) * run))
	_turn("neck", Vector3(0.05 * sin(_time * 1.7) + 0.25 * ready - 0.1 * blow, 0.12 * sin(_time * 1.1), 0))
	_turn("head", Vector3(0.06 * sin(_time * 1.7 + 1.0), 0.1 * sin(_time * 1.1 + 0.5), 0))
	_turn("jaw", Vector3(0.08 + 0.06 * sin(_time * 1.9) + 0.45 * maxf(ready, blow), 0, 0))
	_turn("tail", Vector3(0, 0.35 * sin(_time * 2.4), 0))
	_walk(delta, 0.42, 0.22, ready)


## Moves one group of legs while the other stands. rear: how high the front legs are held.
func _walk(delta: float, stride: float, lift: float, rear := 0.0) -> void:
	var place := _sk.global_transform
	var moving := [false, false]
	for leg in _legs: if leg.t < 1.0: moving[leg.group] = true
	var pace := _velocity.length()
	var quick := clampf(stride * size / maxf(pace, 0.1) * 0.8, 0.09, 0.26)
	var root := _sk.get_bone_pose(_sk.find_bone("root"))
	for leg in _legs:
		var home: Vector3 = place * leg.foot
		if leg.on == null: leg.on = home
		if leg.t >= 1.0 and not moving[1 - leg.group] and leg.on.distance_to(home) > (stride * size * 0.55 if pace > 0.3 else 0.12):
			leg.from = leg.on
			leg.t = 0.0
		if leg.on.distance_to(home) > stride * size * 3.0: # thrown far: no spider arms
			leg.on = home
			leg.t = 1.0
		if leg.t < 1.0:
			leg.t = minf(leg.t + delta / quick, 1.0)
			leg.to = home + _velocity * quick * 0.75 # lands ahead, to be passed by the body
			leg.to.y = home.y
			leg.on = leg.from.lerp(leg.to, smoothstep(0.0, 1.0, leg.t)) + Vector3.UP * sin(leg.t * PI) * lift * size
		var foot: Vector3 = place.affine_inverse() * leg.on
		if rear > 0.0 and leg.foot.z > 0.0: foot = foot.lerp(root * (leg.foot - _rest("root")) + Vector3(0, 0.15, 0.25), rear)
		_reach(leg, root, foot)


## Bends hip and knee so that the foot is where it should be.
func _reach(leg: Dictionary, root: Transform3D, foot: Vector3) -> void:
	var hip: Vector3 = root * (leg.hip - _rest("root"))
	var upper: float = leg.hip.distance_to(leg.knee)
	var lower: float = leg.knee.distance_to(leg.foot)
	var way := foot - hip
	var far := clampf(way.length(), absf(upper - lower) + 0.02, upper + lower - 0.005)
	way = way.normalized()
	var rest_way: Vector3 = (leg.foot - leg.hip).normalized()
	var out: Vector3 = leg.knee - leg.hip
	out = root.basis * (out - rest_way * out.dot(rest_way))
	out = (out - way * out.dot(way)).normalized()
	var along := (upper * upper - lower * lower + far * far) / (2.0 * far)
	var knee := hip + way * along + out * sqrt(maxf(upper * upper - along * along, 0.0))
	var end := hip + way * far
	var thigh := _aim(knee - hip, out) * _aim(leg.knee - leg.hip, leg.knee - leg.hip - rest_way * (leg.knee - leg.hip).dot(rest_way)).inverse()
	var shin := _aim(end - knee, out) * _aim(leg.foot - leg.knee, leg.knee - leg.hip - rest_way * (leg.knee - leg.hip).dot(rest_way)).inverse()
	_sk.set_bone_pose_rotation(leg.thigh, (root.basis.orthonormalized().inverse() * thigh).get_rotation_quaternion())
	_sk.set_bone_pose_rotation(leg.shin, (thigh.inverse() * shin).get_rotation_quaternion())


static func _aim(to: Vector3, up: Vector3) -> Basis:
	var y := to.normalized()
	var x := up.cross(y).normalized()
	return Basis(x, y, x.cross(y))


func _jelly(ready: float, blow: float) -> void:
	var beat := fmod(_time * 1.15, 1.0)
	var squeeze := exp(-beat * 3.5) * minf(beat * 10.0, 1.0)
	var bell := _sk.find_bone("bell")
	var wide := 1.0 - 0.2 * squeeze + 0.14 * ready + 0.25 * blow
	_sk.set_bone_pose_scale(bell, Vector3(wide, 1.0 + 0.22 * squeeze - 0.1 * blow, wide))
	_body(Vector3(0, 0.12 * sin(_time * 1.15 * TAU - 1.2) + 0.15 * ready, 0), Vector3(0.28 * clampf(_speed / 2.0, 0.0, 1.0) * (0.5 + squeeze), 0, 0.06 * sin(_time * 1.3)))
	for set_of: Array in [["t", 9, 0.4], ["a", 4, 0.13]]:
		for i: int in set_of[1]:
			var a := TAU * (i + 0.5) / 9.0 if set_of[0] == "t" else TAU * i / 4.0 + 0.4
			var axis := Vector3(cos(a), 0, -sin(a))
			for j in 4: # the wave runs down the arm, and all trail behind
				var curl := 0.2 * sin(_time * 3.4 - j * 1.1 + i * 1.7) - 0.28 * squeeze * float(j == 0) - 0.4 * blow
				_sk.set_bone_pose_rotation(_sk.find_bone("%s%d_%d" % [set_of[0], i, j]), Quaternion(axis, curl) * Quaternion(Vector3.RIGHT, 0.13 * clampf(_speed, 0.0, 2.0)))


func _fish(ready: float, blow: float) -> void:
	var fast := 7.0 + 3.0 * clampf(_speed / 3.0, 0.0, 1.0)
	_body(Vector3(0, 0.12 * sin(_time * 1.9), -0.2 * ready + 0.35 * blow), Vector3(0.05 * sin(_time * 1.9 + 1.0) - 0.2 * ready + 0.15 * blow, 0.1 * sin(_time * fast), 0.08 * sin(_time * 1.3)))
	_turn("tail1", Vector3(0, 0.28 * sin(_time * fast - 0.8), 0))
	_turn("tail2", Vector3(0, 0.36 * sin(_time * fast - 1.6), 0))
	_turn("tailfin", Vector3(0, 0.5 * sin(_time * fast - 2.5), 0))
	_turn("jaw", Vector3(0.05 + 0.08 * sin(_time * 2.2) + 0.55 * ready - 0.1 * blow, 0, 0))
	for s: float in [1.0, -1.0]: _turn("fin_l" if s > 0.0 else "fin_r", Vector3(0.2 * sin(_time * 4.0 - 0.6), 0, s * 0.45 * sin(_time * 4.0)))
	_turn("lure1", Vector3(0.14 * sin(_time * 2.1) - 0.3 * ready + 0.5 * blow, 0.1 * sin(_time * 1.6), 0))
	_turn("lure2", Vector3(0.22 * sin(_time * 2.1 - 0.9) + 0.4 * blow, 0, 0.12 * sin(_time * 1.6)))


## Rolls onto its back; legs curl up, swimmers sink.
func _die() -> void:
	var t := smoothstep(0.0, 0.55, _dead)
	if kind == "jelly":
		_model.scale = Vector3(1.0 + 0.35 * t, 1.0 - 0.65 * t, 1.0 + 0.35 * t) * size
		return
	var high := 0.62 if kind == "crab" else 0.85 if kind == "turtle" else 1.15
	var tilt := t * (PI if kind != "lanternfin" else 1.7)
	_model.rotation.z = tilt
	_model.position = Vector3(sin(tilt) * high, 0, 0).rotated(Vector3.UP, _model.rotation.y) * size
	_model.position.y = (high * (1.0 - cos(tilt)) * 0.72 + sin(minf(_dead / 0.55, 1.0) * PI) * 0.5 - (0.8 * t if kind == "lanternfin" else 0.0)) * size
	for leg in _legs:
		var twitch := 0.12 * sin(_dead * 30.0) * maxf(1.0 - _dead, 0.0)
		var s := signf(leg.hip.x)
		_sk.set_bone_pose_rotation(leg.thigh, _sk.get_bone_pose_rotation(leg.thigh).slerp(Quaternion.from_euler(Vector3(0, 0, s * (0.7 + twitch))), 0.2))
		_sk.set_bone_pose_rotation(leg.shin, _sk.get_bone_pose_rotation(leg.shin).slerp(Quaternion.from_euler(Vector3(0, 0, -s * (1.3 + twitch))), 0.2))
