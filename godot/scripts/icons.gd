extends Node3D
## Paints the helper models to assets/ui/*.png. Run: godot --path . res://scripts/icons.tscn

func _ready() -> void:
	var port := SubViewport.new()
	port.size = Vector2i(192, 192)
	port.transparent_bg = true
	port.own_world_3d = true
	port.msaa_3d = Viewport.MSAA_4X
	port.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(port)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, -30, 0)
	sun.light_energy = 1.3
	port.add_child(sun)
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color(0.8, 0.85, 1.0)
	world.environment.ambient_light_energy = 0.7
	port.add_child(world)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	port.add_child(cam)
	for one: Array in [["bomb", 1.45, 0.15, 0.4], ["shield", 1.4, 0.0, 0.35], ["wall", 2.3, 0.7, 0.45], ["turret", 1.9, 0.5, 0.75], ["angel", 2.5, 1.15, 0.35], ["coin", 0.85, 0.0, 0.3], ["gem", 0.85, 0.0, 0.4], ["crown", 0.9, 0.12, 0.3]]:
		var node := Node3D.new()
		if one[0] == "turret":
			node.add_child(Helpers.model("gun_base"))
			var head := Helpers.model("gun")
			head.position.y = 0.66
			node.add_child(head)
		elif one[0] == "angel": node.add_child(Angel.new().setup(1.0))
		else: node.add_child(Helpers.model(one[0]))
		node.rotation.y = one[3]
		port.add_child(node)
		cam.size = one[1]
		cam.position = Vector3(0, one[2] + 1.4, 5)
		cam.look_at(Vector3(0, one[2], 0))
		for i in 30: await RenderingServer.frame_post_draw
		port.get_texture().get_image().save_png("res://assets/ui/%s.png" % one[0])
		node.free()
	get_tree().quit()
