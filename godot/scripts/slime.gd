class_name Slime
extends Node3D
## A jelly monster. It only travels while it is in the air: crouch, jump, land, wobble.

const HOP := 0.85 # seconds per hop

var size := 1.0
var _phase := randf()
var _body: MeshInstance3D
var _material := ShaderMaterial.new()
var _flash := 0.0
var _dead := false


func setup(color: Color, new_size := 1.0) -> Slime:
	size = new_size
	var ball := SphereMesh.new()
	ball.radius = 0.55
	ball.height = 1.0
	_material.shader = preload("res://assets/shaders/slime.gdshader")
	_material.set_shader_parameter("color", color)
	_body = MeshInstance3D.new()
	_body.mesh = ball
	_body.material_override = _material
	_body.scale = Vector3.ONE * size
	add_child(_body)
	for side: float in [-1.0, 1.0]:
		_eye(Vector3(0.2 * side, 0.12, 0.44), 0.15, Color.WHITE)
		_eye(Vector3(0.19 * side, 0.12, 0.555), 0.075, Color(0.08, 0.02, 0.1))
	_spike(Vector3(0, 0.62, -0.08), 0.0, 0.6)
	_spike(Vector3(0.3, 0.5, -0.1), -0.55, 0.45)
	_spike(Vector3(-0.3, 0.5, -0.1), 0.55, 0.45)
	var mouth := _eye(Vector3(0, -0.14, 0.5), 0.13, Color(0.12, 0.02, 0.12))
	mouth.scale = Vector3(1.5, 0.55, 0.5)
	return self


## A crystal growing out of its back: it is a Shatterling.
func _spike(at: Vector3, lean: float, tall: float) -> void:
	var spike := MeshInstance3D.new()
	spike.mesh = CylinderMesh.new()
	spike.mesh.top_radius = 0.0
	spike.mesh.bottom_radius = 0.13
	spike.mesh.height = tall
	spike.mesh.radial_segments = 5
	spike.mesh.rings = 1
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.62, 0.2, 0.95)
	material.emission_enabled = true
	material.emission = Color(0.4, 0.08, 0.7)
	material.roughness = 0.15
	spike.material_override = material
	spike.position = at
	spike.rotation.z = lean
	_body.add_child(spike)


func _eye(at: Vector3, radius: float, color: Color) -> MeshInstance3D:
	var eye := MeshInstance3D.new()
	eye.mesh = SphereMesh.new()
	eye.mesh.radius = radius
	eye.mesh.height = radius * 2.0
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.2
	eye.material_override = material
	eye.position = at
	_body.add_child(eye)
	return eye


## How much of its speed it has right now: nothing on the ground, all in the air.
func push() -> float:
	return 1.7 if _phase > 0.35 and _phase < 0.92 else 0.0


func go(speed: float, delta: float) -> void:
	if _dead: return
	_phase = fmod(_phase + delta / HOP, 1.0)
	var air := clampf((_phase - 0.35) / 0.57, 0.0, 1.0)
	var jump := sin(air * PI) if speed > 0.1 else 0.0
	var squash := 0.0
	if _phase < 0.35: squash = 0.75 * sin(_phase / 0.35 * PI) # lands and crouches
	else: squash = -0.45 * sin(air * PI)
	if speed <= 0.1: squash = 0.12 * sin(_phase * TAU)
	_shape(squash, jump * 0.75)


func _shape(squash: float, up: float) -> void:
	_material.set_shader_parameter("squash", squash)
	for part: Node3D in _body.get_children(): # what sits on the ball moves with its skin
		if not part.has_meta("y"): part.set_meta("y", part.position.y)
		part.position.y = part.get_meta("y") * (1.0 - squash * 0.45)
	_body.position.y = (0.5 * (1.0 - squash * 0.45) + up) * size


func strike(_pace: float) -> void:
	var lunge := create_tween()
	lunge.tween_property(_body, "position:z", 0.6 * size, 0.12)
	lunge.tween_property(_body, "position:z", 0.0, 0.2)


func hurt() -> void:
	_flash = maxf(_flash, 0.4)


func fall() -> void:
	_dead = true
	_flash = 0.9
	create_tween().tween_property(_body, "scale", Vector3(1.6, 0.05, 1.6) * size, 0.25)


func cheer() -> void: pass


func set_frost(frost: float) -> void:
	_flash = frost * 0.4


func _process(delta: float) -> void:
	_flash = move_toward(_flash, 0.0, delta * 5.0)
	_material.set_shader_parameter("flash", _flash)
