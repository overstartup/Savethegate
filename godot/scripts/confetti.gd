class_name Confetti
extends Control
## Paper and gold stars rain over the whole screen after a victory.

const COLORS: Array[Color] = [Color("ffd23d"), Color("5ad4ff"), Color("ff5a7a"), Color("9affb0"), Color("ffffff"), Color("2f7be8")]

var amount := 90
var _bits: Array[Dictionary] = []


func _init(many := 90) -> void:
	amount = many
	mouse_filter = MOUSE_FILTER_IGNORE


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	for i in amount: _bits.append({ x = randf(), y = -randf() * 1.3 - 0.05, fast = randf_range(0.16, 0.34), big = randf_range(7.0, 14.0), turn = randf() * TAU, spin = randf_range(2.0, 6.0), color = COLORS[i % COLORS.size()], star = i % 5 == 0 })


func _process(delta: float) -> void:
	for b in _bits:
		b.y += b.fast * delta
		b.turn += b.spin * delta
		if b.y > 1.05: b.y = -0.08
	queue_redraw()


func _draw() -> void:
	for b in _bits:
		var at := Vector2(b.x * size.x + 26.0 * sin(b.turn * 0.6), b.y * size.y)
		if b.star:
			draw_colored_polygon(Look.star(at, b.big * 1.1), Color("ffd23d"))
			continue
		var flat := absf(cos(b.turn)) # paper turns over in the air
		var side: Vector2 = Vector2.from_angle(b.turn * 0.4) * b.big * 0.5
		var up: Vector2 = side.orthogonal() * (0.25 + 1.3 * flat)
		if flat > 0.05: draw_colored_polygon([at - side - up, at + side - up, at + side + up, at - side + up], b.color.darkened(0.25 * (1.0 - flat)))
