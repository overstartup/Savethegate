class_name Gate
extends Node3D
## The great gate (tools/gate.py). Marching, it stands at the end of the road and opens for the hero; defending, it is what he guards.

var low := false ## the sea wall of Stage 1 (tools/beach.py) in place of the great gate
var _doors: Array[Node3D] = []
var _light: MeshInstance3D
var _glow := StandardMaterial3D.new()
var _sun: Node3D ## the golden crest over the doors
var _flags: Array[Node3D] = []
var _time := 0.0
var _spin := 0.35


func _ready() -> void:
	var model := Helpers.model("../beach/seawall" if low else "gate")
	add_child(model)
	for door: String in ["door_l", "door_r"]: _doors.append(model.find_child(door))
	_sun = model.find_child("sun")
	for flag: String in ["flag_l", "flag_r"]: _flags.append(model.find_child(flag))
	_glow = Game.shine(Color(0.6, 0.97, 1.0, 0.0)) # the light behind the doors
	_light = MeshInstance3D.new()
	_light.mesh = QuadMesh.new()
	_light.mesh.size = Vector2(4.8, 4.1)
	_light.material_override = _glow
	_light.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_light.position = Vector3(0, 2.05, -0.9)
	if low:
		_light.mesh.size = Vector2(3.0, 1.5)
		_light.position = Vector3(0, 0.75, -0.3)
	_light.visible = false
	add_child(_light)


func _process(delta: float) -> void:
	_time += delta
	_sun.rotation.z += delta * _spin
	for i in 2: _flags[i].rotation.y = 0.35 * sin(_time * 1.7 + i) + 0.12 * sin(_time * 4.3 + i * 2.0)


func open() -> void:
	_light.visible = true
	celebrate()
	var t := create_tween().set_parallel()
	t.tween_property(_glow, "albedo_color:a", 0.6, 0.9)
	for i in 2: t.tween_property(_doors[i], "rotation:y", 1.75 if i == 0 else -1.75, 1.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## The level is won: the crest spins, light streams out of it, fireworks go up over the towers.
func celebrate() -> void:
	create_tween().tween_property(self, "_spin", 5.0, 0.8)
	var rays := Node3D.new()
	rays.position = _sun.position + Vector3(0, 0, -0.3)
	add_child(rays)
	var light := Game.shine(Color(1.0, 0.86, 0.45, 0.0))
	light.vertex_color_use_as_albedo = true
	light.cull_mode = BaseMaterial3D.CULL_DISABLED
	light.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 14:
		for side: float in [0.0, -0.11, 0.11]:
			var a := i * TAU / 14.0 + side
			st.set_color(Color(1, 1, 1, 1.0 if side == 0.0 else 0.0))
			st.add_vertex(Vector3.ZERO if side == 0.0 else Vector3(sin(a), cos(a), 0) * (7.0 if i % 2 else 5.0))
	var fan := MeshInstance3D.new()
	fan.mesh = st.commit()
	fan.material_override = light
	fan.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rays.add_child(fan)
	var t := create_tween().set_parallel()
	t.tween_property(light, "albedo_color:a", 0.22, 0.9)
	t.tween_property(rays, "rotation:z", 3.0, 12.0)
	for i in 9:
		var at := Vector3([-4.6, 3.4, 0.4, -2.2, 5.0, -5.4, 1.8, -0.8, 4.0][i], 8.2 + 1.6 * sin(i * 2.4), -1.5)
		get_tree().create_timer(0.25 + i * 0.42).timeout.connect(func() -> void: if is_inside_tree(): _firework(at, [Color("ffd23d"), Color("5ad4ff"), Color("ff5a7a"), Color("9affb0"), Color.WHITE][i % 5]))


func _firework(at: Vector3, color: Color) -> void:
	var p := CPUParticles3D.new()
	p.mesh = SphereMesh.new()
	p.mesh.radius = 0.11
	p.mesh.height = 0.22
	p.mesh.radial_segments = 6
	p.mesh.rings = 3
	p.material_override = Game.shine(color)
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = 60
	p.lifetime = 1.3
	p.spread = 180.0
	p.initial_velocity_min = 4.5
	p.initial_velocity_max = 5.5
	p.damping_min = 2.0
	p.damping_max = 3.0
	p.gravity = Vector3(0, -2.2, 0)
	var shrink := Curve.new()
	shrink.add_point(Vector2(0, 1))
	shrink.add_point(Vector2(1, 0))
	p.scale_amount_curve = shrink
	p.position = at
	add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)
	get_parent().sound("firework", -10.0)


## A blow lands: the doors give way a little and swing back.
func shudder() -> void:
	for i in 2:
		_doors[i].rotation.y = -0.12 if i == 0 else 0.12
		create_tween().tween_property(_doors[i], "rotation:y", 0.0, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	for mesh: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		if not mesh.material_override is ShaderMaterial: continue
		mesh.set_instance_shader_parameter("flash", 0.3)
		create_tween().tween_method(func(f: float) -> void: mesh.set_instance_shader_parameter("flash", f), 0.3, 0.0, 0.25)
