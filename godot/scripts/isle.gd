class_name Isle
extends Control
## The living islands: each is a loop of 32 pictures (tools/islands.sh). Alone it shows one island; the road map draws many with paint().

const CELL := 400.0
const PICTURES := 32
const PACE := 12.0 ## pictures a second

static var _sheets := {} ## stage -> texture

var stage := 0
var _time := 0.0


static func _path(which: int) -> String:
	return "res://assets/ui/map/%d.webp" % which


## Loads without a stop, in the background. A sheet takes 20 MB, so keep() drops those out of sight.
static func paint(on: CanvasItem, which: int, rect: Rect2, time: float, tint := Color.WHITE) -> void:
	if not _sheets.has(which):
		match ResourceLoader.load_threaded_get_status(_path(which)):
			ResourceLoader.THREAD_LOAD_INVALID_RESOURCE: ResourceLoader.load_threaded_request(_path(which))
			ResourceLoader.THREAD_LOAD_LOADED: _sheets[which] = ResourceLoader.load_threaded_get(_path(which))
		if not _sheets.has(which): return
	var i := int((time + which * 0.4) * PACE) % PICTURES
	on.draw_texture_rect_region(_sheets[which], rect, Rect2(Vector2(i % 8, i / 8) * CELL, Vector2(CELL, CELL)), tint)


static func keep(near: Array[int]) -> void:
	for which: int in _sheets.keys(): if not which in near: _sheets.erase(which)


static func show_one(which: int, big: float) -> Isle:
	var one := Isle.new()
	one.stage = which
	one.custom_minimum_size = Vector2(big, big)
	one.mouse_filter = MOUSE_FILTER_IGNORE
	return one


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	var big := minf(size.x, size.y)
	paint(self, stage, Rect2(size * 0.5 - Vector2(big, big) * 0.5 + Vector2(0, 5.0 * sin(_time * 1.1)), Vector2(big, big)), _time)
