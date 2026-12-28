class_name Angel
extends Node3D
## A crowned warrior with a staff of light and great feather wings (tools/gate.py) who fights in the air beside the hero.

var body: Figure
var _wings: Array[Node3D] = []
var _time := randf() * 9.0
var _lean := 0.0


func setup(size: float) -> Angel:
	body = Figure.new().setup("SunQueen", Color(1.0, 0.82, 0.4), size)
	add_child(body)
	for cape: Node in body.find_children("*Cape", "MeshInstance3D", true, false): cape.queue_free() # the wings need the place
	var model := Helpers.model("wings")
	add_child(model)
	model.position = Vector3(0, 1.32, -0.16) * size
	model.rotation.y = PI # the feathers' fine side is seen from behind
	model.scale = Vector3.ONE * size * 0.78
	for wing: String in ["wing_l", "wing_r"]: _wings.append(model.find_child(wing))
	var halo := MeshInstance3D.new()
	halo.mesh = TorusMesh.new()
	halo.mesh.inner_radius = 0.2 * size
	halo.mesh.outer_radius = 0.25 * size
	halo.material_override = Game.shine(Color("ffe27a"))
	halo.position = Vector3(0, 2.15, 0) * size
	halo.rotation.x = 0.2
	add_child(halo)
	return self


func fly(speed: float, stunned: bool, delta: float) -> void:
	_time += delta
	_lean = lerpf(_lean, 0.7 if stunned else clampf(speed * 0.05, 0.0, 0.32), 1.0 - exp(-6.0 * delta))
	rotation.x = _lean
	body.go(0.0, delta)
	var wave := sin(_time * 5.5)
	var beat := -0.75 if stunned else 0.34 * wave + 0.12 * sin(_time * 11.0 + 0.6) # a strong stroke down, a soft one up
	for i in 2:
		var side := 1.0 if i == 0 else -1.0
		_wings[i].rotation = Vector3(0, side * (0.35 + 0.25 * cos(_time * 5.5)), side * beat)
