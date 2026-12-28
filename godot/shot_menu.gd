extends SceneTree
# Takes pictures of the menu, the upgrade cards and the result page.
func _initialize() -> void:
	var m: Node = load("res://main.tscn").instantiate()
	root.add_child(m)
	for i in 3:
		await create_timer(1.2).timeout
		if i == 1:
			m._start(1)
			await create_timer(0.8).timeout
			m._offer()
		if i == 2: m._show_result(true, 57, 1)
		await create_timer(0.3).timeout
		root.get_texture().get_image().save_jpg("res://shots/ui/%d.jpg" % i)
	quit()
