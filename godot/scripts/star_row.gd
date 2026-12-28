class_name StarRow
extends Control
## The three stars of a finished level fly in one after the other, each with a flash, sparks and its own note.

signal landed(star: int)

const FIRST := 0.45
const EACH := 0.42

var won := 0
var _time := 0.0
var _down := 0


func _ready() -> void:
	custom_minimum_size.y = 196


func _process(delta: float) -> void:
	_time += delta
	if _down < won and _time > FIRST + EACH * _down + 0.25:
		landed.emit(_down)
		_down += 1
	queue_redraw()


func _draw() -> void:
	for i in 3:
		var big := 78.0 if i == 1 else 64.0
		var at := Vector2(size.x * 0.5 + (i - 1) * 166, 112 - 20 * int(i == 1))
		var lean := (i - 1) * 0.16
		draw_set_transform(at, lean)
		draw_colored_polygon(Look.star(Vector2(0, 5), big * 1.24), Carved.NIGHT)
		draw_colored_polygon(Look.star(Vector2.ZERO, big), Color("2c5a86"))
		draw_colored_polygon(Look.star(Vector2(0, 4), big * 0.8), Color("244c73"))
		draw_set_transform(Vector2.ZERO)
		var t := clampf((_time - FIRST - EACH * i) * 4.0, 0.0, 1.0)
		if i >= won or t == 0.0: continue
		var after := _time - FIRST - EACH * i - 0.25
		if after > 0.0:
			SkyBack.glow(self, at, Vector2(150, 150), Color(1.0, 0.85, 0.35, 0.5 + 0.14 * sin(_time * 3.0 + i)))
			if after < 0.6:
				draw_arc(at, big + after * 150.0, 0, TAU, 48, Color(1, 1, 1, 0.8 * (1.0 - after / 0.6)), 7.0, true)
				for k in 10: draw_circle(at + Vector2.from_angle(k * TAU / 10.0) * (big * 0.8 + after * 170.0), 7.0 * (1.0 - after / 0.6), Color("fff0b0"))
		draw_set_transform(at + Vector2(0, -190.0 * (1.0 - ease(t, 0.4))), lean + (1.0 - t) * 2.5, Vector2.ONE * (2.0 - ease(t, 0.4)))
		draw_colored_polygon(Look.star(Vector2.ZERO, big), Color("f09a1a"))
		draw_colored_polygon(Look.star(Vector2(0, -2), big * 0.88), Look.GOLD)
		draw_colored_polygon(Look.star(Vector2(0, -7), big * 0.58), Color("fff2b8"))
		draw_set_transform(Vector2.ZERO)
		if after > 0.0: # a small twinkle wanders over it
			var w := fposmod(_time * 0.5 + i * 0.33, 1.0)
			SkyBack.glow(self, at + Vector2(-big * 0.5 + big * w, -big * 0.35), Vector2(24, 24) * sin(w * PI), Color.WHITE)
