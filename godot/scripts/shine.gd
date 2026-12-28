class_name Shine
extends Control
## Slow turning rays and a glow behind a window or a prize.

var color := Color("ffd98a")
var reach := 620.0
var _time := 0.0


func _init(tint := Color("ffd98a"), wide := 620.0) -> void:
	color = tint
	reach = wide
	mouse_filter = MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	var mid := size * 0.5
	SkyBack.glow(self, mid, Vector2.ONE * reach, Color(color, 0.30))
	for i in 12:
		var a := _time * 0.12 + i * TAU / 12.0
		draw_polygon([mid, mid + Vector2.from_angle(a - 0.11) * reach, mid + Vector2.from_angle(a + 0.11) * reach], [Color(color, 0.30), Color(color, 0.0), Color(color, 0.0)])
