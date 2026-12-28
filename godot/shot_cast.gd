extends SceneTree
## Films the stage's enemies close up: walk, strike, fall.  godot --path . -s shot_cast.gd -- FOLDER
const KINDS := ["crab", "jelly", "lanternfin", "pirate", "turtle", "kraken"]


func _initialize() -> void:
	_film.call_deferred()


func _film() -> void:
	var folder := OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(folder)
	root.size = Vector2i(1200, 800)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	var world := Node3D.new()
	root.add_child(world)
	Rift.light(world)
	Rift.ground(world, false)
	var cam := Camera3D.new()
	cam.fov = 32
	world.add_child(cam)
	cam.position = Vector3(0, 9.0, 15.0)
	cam.look_at(Vector3(0, 0.9, 0))
	var bodies: Array[Node3D] = []
	for i in KINDS.size():
		var f: Dictionary = Game.FOES[KINDS[i]]
		var file := "%s/%s.glb" % [Game.FOLDER, KINDS[i]]
		var body: Node3D
		if f.has("body"): body = Figure.new().setup(f.body, Color.WHITE, 1.35, KINDS[i] == "kraken", 0.0, file)
		else: body = Creature.new().setup(KINDS[i], Game.FOLDER, 1.0)
		world.add_child(body)
		body.position = Vector3((i % 3 - 1) * 3.6, 0, (i / 3) * 4.4 - 3.4)
		bodies.append(body)
	var delta := 1.0 / 20.0
	Engine.max_fps = 20
	for frame in 130:
		for i in 6:
			var f: Dictionary = Game.FOES[KINDS[i]]
			var walk := frame < 60
			var speed: float = minf(f.speed, 2.6) if walk else 0.0
			var a := frame * delta * 1.6
			var way := Vector3(sin(a), 0, cos(a))
			bodies[i].position += way * speed * 0.55 * delta
			bodies[i].rotation.y = lerp_angle(bodies[i].rotation.y, a if walk else 0.35, 0.2)
			bodies[i].go(speed * 0.55, delta)
			if frame == 66 or frame == 88: bodies[i].strike(f.get("strike", 1.0) / f.windup)
			if frame == 110: bodies[i].fall()
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg("%s/%03d.jpg" % [folder, frame], 0.9)
	quit()
