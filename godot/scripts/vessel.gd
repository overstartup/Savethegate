class_name Vessel
extends Node3D
## A raider's ship that drifts past the road and fires at the hero. Answers to the same calls as Figure and Creature.

var size := 1.0
var _time := randf() * 9.0
var _kick := 0.0
var _side := 1.0


func setup(flying: bool, big := 0.62) -> Vessel:
	var model: Node3D = load("res://assets/beasts/raider.glb").instantiate()
	model.scale = Vector3.ONE * big
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false): mesh.material_override = Creature.clay()
	add_child(model)
	size = 1.9 if flying else 1.7
	return self


func go(_speed: float, delta: float) -> void:
	_time += delta
	_kick = move_toward(_kick, 0.0, delta * 1.6)
	get_child(0).position.y = 0.5 + 0.16 * sin(_time * 1.8)
	get_child(0).rotation = Vector3(0.05 * sin(_time * 1.3), 0, 0.08 * sin(_time * 1.7) + 0.35 * _kick * _kick * _side)


## Its guns go off on one side: the hull rolls the other way.
func recoil(side: float) -> void:
	_kick = 1.0
	_side = side


func hurt() -> void:
	get_child(0).rotation.z = 0.25


func fall() -> void:
	create_tween().tween_property(get_child(0), "rotation:z", 1.3, 0.9)


func strike(_fast: float) -> void: pass
func set_frost(_amount: float) -> void: pass
