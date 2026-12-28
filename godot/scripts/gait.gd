class_name Gait
extends SkeletonModifier3D
## Runs the legs in any direction while the chest aims elsewhere. Each foot is planted on the ground for a part of the step, so it cannot slide;
## between two steps it swings forward. The knees follow from hip and foot.

const STANCE_X := 0.10 ## how far each foot stays from the middle

var speed := 0.0 ## m/s, in the size of the model
var way := 0.0   ## where it runs, seen from the hips: 0 ahead, PI/2 to its left
var phase := 0.0 ## 0..1: one step of each foot
var feet: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO] ## where the balls of the feet are in the world


## Steps of one foot per second: quick feet, also when it goes slowly.
static func cadence(fast: float) -> float:
	return 1.15 + 0.13 * fast


## Part of the time a foot is on the ground.
static func duty_of(fast: float) -> float:
	return lerpf(0.6, 0.34, clampf(fast / 4.0, 0.0, 1.0))


## Along the way (x), height (y) and tilt (z) of a foot at a moment of its step.
static func foot_at(p: float, fast: float) -> Vector3:
	var duty := duty_of(fast)
	var length := fast * duty / cadence(fast)
	var front := length * 0.42
	var back := front - length
	if p < duty:
		var k := p / duty
		return Vector3(lerpf(front, back, k), 0.0, lerpf(-0.2, 0.0, minf(k * 4.0, 1.0)) + 0.75 * smoothstep(0.45, 1.0, k))
	var q := (p - duty) / (1.0 - duty)
	var push := -length / duty * (1.0 - duty) * 0.55 # leaves the ground at nearly the speed it had there
	var q2 := q * q
	var q3 := q2 * q
	var x := (2.0 * q3 - 3.0 * q2 + 1.0) * back + (q3 - 2.0 * q2 + q) * push + (3.0 * q2 - 2.0 * q3) * front + (q3 - q2) * push
	var high := lerpf(0.1, 0.36, clampf(fast / 4.5, 0.0, 1.0)) * sin(PI * pow(q, 0.8))
	return Vector3(x, high, lerpf(0.75, 1.15, smoothstep(0.0, 0.3, q)) * (1.0 - smoothstep(0.3, 0.9, q)) - 0.2 * smoothstep(0.6, 1.0, q))


func _process_modification_with_delta(_delta: float) -> void:
	var sk := get_skeleton()
	var ahead := Vector3(sin(way), 0, cos(way))
	var part := clampf(speed / 4.5, 0.0, 1.0)
	# hips: down when a foot carries, up in flight; they lean where it runs and turn with the leading leg
	var pelvis := sk.find_bone("pelvis")
	var rest := sk.get_bone_global_rest(pelvis)
	var beat := cos(TAU * 2.0 * (phase - duty_of(speed) * 0.5))
	var turn := Basis(Vector3.UP, -0.16 * part * cos(TAU * phase) * cos(way))
	var lean := Basis(Vector3.UP.cross(ahead), lerpf(0.04, 0.16, part) * lerpf(0.45, 1.0, maxf(cos(way), 0.0)))
	var roll := Basis(Vector3.BACK, 0.06 * part * sin(TAU * phase))
	var hips := Transform3D(lean * roll * turn * rest.basis, rest.origin + Vector3(0, -0.055 - 0.04 * part * beat, 0) + ahead * 0.03 * part)
	sk.set_bone_global_pose(pelvis, hips)
	# a strike must not fold him in half while he runs
	var up := sk.get_bone_global_pose(sk.find_bone("spine_03")).basis.y
	var spine := sk.find_bone("spine_01")
	var pose := sk.get_bone_global_pose(spine)
	pose.basis = Basis(Vector3.RIGHT, -maxf(atan2(up.z, up.y) - 0.42, 0.0)) * pose.basis
	sk.set_bone_global_pose(spine, pose)
	for i in 2:
		var side := "l" if i == 0 else "r"
		var step := foot_at(fposmod(phase + 0.5 * i, 1.0), speed)
		_leg(sk, i, side, ahead * step.x + Vector3(STANCE_X if i == 0 else -STANCE_X, step.y, 0), step.z)


func _leg(sk: Skeleton3D, i: int, side: String, ground: Vector3, tilt: float) -> void:
	var thigh := sk.find_bone("thigh_" + side)
	var calf := sk.find_bone("calf_" + side)
	var foot := sk.find_bone("foot_" + side)
	var ball := sk.find_bone("ball_" + side)
	var rest_thigh := sk.get_bone_global_rest(thigh)
	var rest_calf := sk.get_bone_global_rest(calf)
	var rest_foot := sk.get_bone_global_rest(foot)
	var rest_ball := sk.get_bone_global_rest(ball)
	var hip := sk.get_bone_global_pose(thigh).origin
	var tip := Basis(Vector3.RIGHT, tilt) # around the ball of the foot, heel up
	var toes := ground + Vector3(0, rest_ball.origin.y, rest_ball.origin.z)
	var ankle := toes + tip * (rest_foot.origin - rest_ball.origin)
	var a := rest_thigh.origin.distance_to(rest_calf.origin)
	var b := rest_calf.origin.distance_to(rest_foot.origin)
	var to := ankle - hip
	var far := clampf(to.length(), absf(a - b) + 0.01, (a + b) * 0.998)
	var down := to.normalized()
	ankle = hip + down * far
	var bend := acos(clampf((a * a + far * far - b * b) / (2.0 * a * far), -1.0, 1.0))
	var hinge := down.cross(Vector3(0.12 if i == 0 else -0.12, 0, 1)).normalized() # knees point ahead, a little outward
	var knee := hip + down.rotated(hinge, bend) * a
	sk.set_bone_global_pose(thigh, Transform3D(_along(knee - hip, hinge) * _along(rest_calf.origin - rest_thigh.origin, Vector3.LEFT).inverse() * rest_thigh.basis, hip))
	sk.set_bone_global_pose(calf, Transform3D(_along(ankle - knee, hinge) * _along(rest_foot.origin - rest_calf.origin, Vector3.LEFT).inverse() * rest_calf.basis, knee))
	sk.set_bone_global_pose(foot, Transform3D(tip * rest_foot.basis, ankle))
	var toe := sk.get_bone_global_pose(ball)
	toe.basis = Basis(Vector3.RIGHT, tilt * (0.0 if ground.y < 0.02 else 0.6)) * rest_ball.basis # the toes stay flat while the heel lifts
	sk.set_bone_global_pose(ball, toe)
	feet[i] = sk.global_transform * toe.origin


static func _along(bone: Vector3, hinge: Vector3) -> Basis:
	var y := bone.normalized()
	var x := (hinge - y * hinge.dot(y)).normalized()
	return Basis(x, y, x.cross(y))
