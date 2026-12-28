class_name PowerGlyph
extends Control
## The round picture on a power card, drawn with a few lines.

var key := ""
var color := Color.WHITE
var _time := 0.0


func _ready() -> void:
	custom_minimum_size = Vector2(108, 108)
	size_flags_vertical = SIZE_SHRINK_CENTER
	mouse_filter = MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	var mid := size * 0.5
	SkyBack.glow(self, mid, Vector2(74, 74), Color(color, 0.55 + 0.15 * sin(_time * 3.0)))
	draw_circle(mid, 53, Carved.NIGHT, true, -1, true)
	draw_circle(mid, 50, color.lightened(0.35), true, -1, true)
	draw_circle(mid, 44, color.lerp(Color("0c4a86"), 0.62), true, -1, true)
	draw_circle(mid + Vector2(0, -20), 24, Color(1, 1, 1, 0.13), true, -1, true)
	match key:
		"rapid": for i in 3: _arrow(mid + Vector2(-20 + i * 19, 0), 0.0, 17)
		"multishot": for y: float in [-15.0, 15.0]: _arrow(mid + Vector2(4, y), 0.0, 19)
		"pierce":
			draw_line(mid + Vector2(-34, 0), mid + Vector2(20, 0), Color.WHITE, 8, true)
			_arrow(mid + Vector2(24, 0), 0.0, 22)
			for x: float in [-16.0, 4.0]: draw_arc(mid + Vector2(x, 0), 20, -1.1, 1.1, 14, color, 6, true)
		"power":
			var gem: PackedVector2Array = [Vector2(0, -34), Vector2(25, -8), Vector2(0, 34), Vector2(-25, -8)]
			draw_colored_polygon(gem * Transform2D(0, -mid), Color.WHITE)
			draw_colored_polygon(PackedVector2Array([Vector2(0, -24), Vector2(17, -7), Vector2(0, 24)]) * Transform2D(0, -mid), color)
		"orbit":
			draw_arc(mid, 27, 0, TAU, 40, Color(1, 1, 1, 0.35), 4, true)
			for i in 3: draw_circle(mid + Vector2.from_angle(_time * 2.4 + i * TAU / 3.0) * 27, 9, Color.WHITE, true, -1, true)
			draw_circle(mid, 11, color, true, -1, true)
		"chain": draw_colored_polygon(PackedVector2Array([Vector2(8, -36), Vector2(-20, 6), Vector2(-3, 6), Vector2(-10, 36), Vector2(20, -9), Vector2(3, -9)]) * Transform2D(0, -mid), Color.WHITE)
		"seeker":
			draw_arc(mid, 26, 0, TAU, 40, Color.WHITE, 6, true)
			for i in 4: draw_line(mid + Vector2.from_angle(i * PI / 2.0) * 16, mid + Vector2.from_angle(i * PI / 2.0) * 37, Color.WHITE, 6, true)
			draw_circle(mid, 7, color, true, -1, true)
		"nova": for i in 6:
			var way := Vector2.from_angle(i * PI / 3.0 + PI / 6.0)
			draw_line(mid, mid + way * 34, Color.WHITE, 6, true)
			for side: float in [-0.6, 0.6]: draw_line(mid + way * 20, mid + way * 20 + way.rotated(side) * 12, Color.WHITE, 5, true)
		"magnet":
			draw_arc(mid + Vector2(0, 4), 22, 0, PI, 24, Color.WHITE, 15, true)
			for x: float in [-22.0, 22.0]:
				draw_line(mid + Vector2(x, 6), mid + Vector2(x, -14), Color.WHITE, 15)
				draw_line(mid + Vector2(x, -14), mid + Vector2(x, -27), Color("ff6a7a"), 15)
		_: draw_texture_rect(Look.icon("coin"), Rect2(mid - Vector2(36, 36), Vector2(72, 72)), false)


func _arrow(at: Vector2, turn: float, big: float) -> void:
	draw_colored_polygon([at + Vector2(big, 0).rotated(turn), at + Vector2(-big * 0.5, -big * 0.8).rotated(turn), at + Vector2(-big * 0.1, 0).rotated(turn), at + Vector2(-big * 0.5, big * 0.8).rotated(turn)], Color.WHITE)
