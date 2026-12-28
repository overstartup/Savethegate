class_name FishSchool
extends MultiMeshInstance3D
## Small fish. With a home they swim to and fro through the shallows, else they circle. Only there to look at.

const MANY := 9

var tint := Color.WHITE
var big := 1.0
var home := Vector3.ZERO
var wide := 0.0
var _time := randf() * 40.0
var _spots: Array[Vector3] = []


func _ready() -> void:
	var source: Node = load("res://assets/stage1/fish.glb").instantiate()
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = _pale(source.find_children("*", "MeshInstance3D", true, false)[0].mesh) if tint != Color.WHITE else source.find_children("*", "MeshInstance3D", true, false)[0].mesh
	source.free()
	multimesh.instance_count = MANY
	material_override = Creature.clay(false)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	position = home if wide > 0.0 else position
	custom_aabb = AABB(Vector3(-5 - wide, -2, -5), Vector3(10 + 2 * wide, 4, 10))
	for i in MANY:
		multimesh.set_instance_color(i, tint)
		_spots.append(Vector3(randf_range(-0.6, 0.6), randf_range(-0.5, 0.5), randf_range(-0.5, 0.0) - i * 0.12))


static var _white: ArrayMesh
## The same fish without its own colour, so that the tint shows.
static func _pale(from: Mesh) -> ArrayMesh:
	if _white: return _white
	_white = ArrayMesh.new()
	for i in from.get_surface_count():
		var parts := from.surface_get_arrays(i)
		var colors: PackedColorArray = parts[Mesh.ARRAY_COLOR]
		for k in colors.size():
			var light := minf(colors[k].v * 1.1, 1.0)
			colors[k] = Color(light, light, light, colors[k].a)
		parts[Mesh.ARRAY_COLOR] = colors
		_white.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, parts)
	return _white


func _process(delta: float) -> void:
	_time += delta
	for i in MANY:
		var at: Vector3
		var way: float
		if wide > 0.0:
			var a := _time * 0.22 + i * 0.13
			at = Vector3(sin(a) * wide, _spots[i].y * 0.12, _spots[i].x * 2.4 + 0.8 * sin(a * 2.7 + i * 0.3))
			way = atan2(cos(a) * wide * 0.22, 0.8 * 2.7 * 0.22 * cos(a * 2.7 + i * 0.3))
		else:
			var a := _time * 0.45 + _spots[i].z * 0.5
			var r := 2.8 + _spots[i].x
			at = Vector3(sin(a) * r, _spots[i].y + 0.3 * sin(a * 2.0 + i), cos(a) * r)
			way = a + PI / 2.0
		multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.UP, way + 0.3 * sin(_time * 11.0 + i * 2.0)).scaled(Vector3.ONE * big), at))
