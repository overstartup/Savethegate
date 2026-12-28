class_name SkyBack
extends Control
## Behind all pages. day: a bright sky with clouds. dusk: a royal blue hall with a woven pattern, light from above and golden dust.

const MOODS := {
	day = [Color("0b4a94"), Color("2b8ee0"), Color("7fd0fa"), Color("dcf6ff")],
	dusk = [Color("1569ad"), Color("0f5492"), Color("0b3c6e"), Color("072849")],
}

static var _puff: GradientTexture2D

var mood := "dusk"
var _time := 0.0
var _ground: GradientTexture2D
var _clouds: Array[Dictionary] = []


## A round, soft white spot: clouds, glows and mist are made of it.
static func puff() -> Texture2D:
	if not _puff:
		_puff = GradientTexture2D.new()
		_puff.fill = GradientTexture2D.FILL_RADIAL
		_puff.fill_from = Vector2(0.5, 0.5)
		_puff.fill_to = Vector2(1.0, 0.5)
		_puff.gradient = Gradient.new()
		_puff.gradient.offsets = [0.0, 0.45, 1.0]
		_puff.gradient.colors = [Color.WHITE, Color(1, 1, 1, 0.7), Color(1, 1, 1, 0)]
		_puff.width = 128
		_puff.height = 128
	return _puff


static func glow(on: CanvasItem, at: Vector2, big: Vector2, color: Color) -> void:
	on.draw_texture_rect(puff(), Rect2(at - big, big * 2.0), false, color)


static func cloud(on: CanvasItem, at: Vector2, big: float, alpha: float) -> void:
	for part: Array in [[-0.75, 0.12, 0.5], [-0.3, -0.12, 0.72], [0.25, -0.2, 0.8], [0.8, 0.08, 0.55], [0.05, 0.2, 0.75]]:
		glow(on, at + Vector2(part[0], part[1] + 0.12) * big, Vector2(1.0, 0.72) * big * part[2], Color(0.55, 0.76, 0.95, alpha * 0.5))
	for part: Array in [[-0.75, 0.12, 0.5], [-0.3, -0.12, 0.72], [0.25, -0.2, 0.8], [0.8, 0.08, 0.55], [0.05, 0.2, 0.75]]:
		glow(on, at + Vector2(part[0], part[1]) * big, Vector2(1.0, 0.72) * big * part[2], Color(1, 1, 1, alpha))


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	_ground = GradientTexture2D.new()
	_ground.gradient = Gradient.new()
	_ground.gradient.offsets = [0.0, 0.28, 0.68, 1.0]
	_ground.gradient.colors = MOODS[mood]
	_ground.fill_to = Vector2(0, 1)
	_ground.width = 4
	_ground.height = 256
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 7: _clouds.append({ x = rng.randf() * 1000.0, y = 0.16 + 0.13 * i, big = rng.randf_range(70, 130), speed = rng.randf_range(5, 14) })


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	draw_texture_rect(_ground, Rect2(Vector2.ZERO, size), false)
	if mood == "day":
		for c in _clouds: cloud(self, Vector2(fposmod(c.x + _time * c.speed, size.x + 400.0) - 200.0, c.y * size.y), c.big, 0.42)
		return
	var weave := PackedVector2Array()
	for i in int((size.x + size.y) / 72.0) + 1:
		weave.append_array([Vector2(i * 72.0, 0), Vector2(i * 72.0 - size.y, size.y), Vector2(size.x - i * 72.0, 0), Vector2(size.x - i * 72.0 + size.y, size.y)])
	draw_multiline(weave, Color(0.55, 0.85, 1.0, 0.07), 3.0)
	for i in 5: # light falls in from above and sways
		var a := PI * 0.5 + (i - 2) * 0.26 + 0.04 * sin(_time * 0.4 + i)
		var from := Vector2(size.x * 0.5, -120)
		draw_polygon([from, from + Vector2.from_angle(a - 0.06) * 1000.0, from + Vector2.from_angle(a + 0.06) * 1000.0], [Color(0.7, 0.93, 1.0, 0.16), Color(0.7, 0.93, 1.0, 0.0), Color(0.7, 0.93, 1.0, 0.0)])
	glow(self, Vector2(size.x * 0.5, 0), Vector2(size.x * 0.8, 300), Color(0.45, 0.82, 1.0, 0.28))
	for i in 22:
		var at := Vector2(fposmod(i * 197.3 + 20.0 * sin(_time * 0.5 + i), size.x), fposmod(i * 311.7 - _time * (8.0 + i % 5 * 4.0), size.y))
		draw_circle(at, 1.6 + i % 3, Color(1.0, 0.85, 0.45, 0.2 + 0.3 * absf(sin(_time * 0.9 + i))))
