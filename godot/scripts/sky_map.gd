class_name SkyMap
extends Control
## The road map: twelve floating islands in the sky, joined by stepping stones. Tap an island to see its levels.

signal chosen(stage: int)

const STEP := 312.0
const TOP := 226.0
const BIG := 292.0

var here := 0 ## the level the player has reached
var _time := 0.0
var _down := Vector2(-1, -1)
var _pushed := -1
var _pill := Look.carved(Color("123f70"), 18, 3.0)
static var _lock := Look.carved(Color("ffc83a"), 11, 0.0)


func _ready() -> void:
	custom_minimum_size.y = TOP + STEP * 11 + 420.0
	size_flags_horizontal = SIZE_EXPAND_FILL
	mouse_filter = MOUSE_FILTER_PASS


func spot(stage: int) -> Vector2:
	return Vector2(size.x * (0.5 + 0.225 * (-1.0 if stage % 2 == 0 else 1.0)), TOP + STEP * stage)


func _process(delta: float) -> void:
	_time += delta
	if is_visible_in_tree(): queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if not event is InputEventMouseButton or event.button_index != MOUSE_BUTTON_LEFT: return
	if event.pressed:
		_down = event.global_position
		_pushed = _at(event.position)
	else:
		if _pushed >= 0 and _down.distance_to(event.global_position) < 14.0 and _at(event.position) == _pushed: chosen.emit(_pushed)
		_pushed = -1


func _at(point: Vector2) -> int:
	for i in 12: if point.distance_to(spot(i)) < BIG * 0.52: return i
	return -1


func _draw() -> void:
	# only what is on the screen
	var from := -global_position.y - 260.0
	var to := from + get_viewport_rect().size.y + 520.0
	for i in 11: if spot(i + 1).y > from and spot(i).y < to: _stones(i)
	var near: Array[int] = []
	for i in 12: if spot(i).y > from and spot(i).y < to: near.append(i)
	Isle.keep(near)
	for i in near: _island(i)


## Stones float from one island to the next; the ones already walked glow.
func _stones(i: int) -> void:
	var a := spot(i) + Vector2(0, 74)
	var b := spot(i + 1) + Vector2(0, -52)
	var side := 1.0 if i % 2 == 0 else -1.0
	var bend_a := a + Vector2(side * 170, 84)
	var bend_b := b + Vector2(side * 30, -120)
	var walked := here >= (i + 1) * 10
	for k in 9:
		var t := 0.2 + k * 0.073
		var at := a.bezier_interpolate(bend_a, bend_b, b, t) + Vector2(0, 3.0 * sin(_time * 1.6 + k))
		var big := 12.0 + 3.0 * sin(k * 2.3)
		draw_set_transform(at, 0.0, Vector2(1.0, 0.62))
		draw_circle(Vector2(0, 9), big, Color(0.02, 0.14, 0.30, 0.3))
		draw_circle(Vector2(0, 5), big, Color("c79a4a") if walked else Color("6f98b8"))
		draw_circle(Vector2.ZERO, big, Color("ffe08a") if walked else Color("e3f2fc"))
		draw_circle(Vector2(-big * 0.25, -big * 0.3), big * 0.4, Color(1, 1, 1, 0.75))
	draw_set_transform(Vector2.ZERO)
	if walked: return
	if here / 10 == i: # sparks run ahead: this is the way
		var t := fposmod(_time * 0.3, 1.0)
		SkyBack.glow(self, a.bezier_interpolate(bend_a, bend_b, b, 0.15 + 0.68 * t), Vector2(26, 26), Color(1.0, 0.95, 0.6, sin(t * PI)))


func _island(i: int) -> void:
	var open := i * 10 <= here
	var now := i == here / 10
	var at := spot(i) + Vector2(0, 6.0 * sin(_time * 1.1 + i * 1.7))
	var tint := Color(Save.book.stages[i].tint.primary)
	var big := BIG * (1.12 if now else 1.0) * (0.96 if _pushed == i else 1.0)
	SkyBack.glow(self, at, Vector2(big, big) * 0.72, Color(tint.lightened(0.45), 0.5 if open else 0.2))
	if now:
		for k in 12: # rays turn slowly behind the island the player is on
			var a := _time * 0.18 + k * TAU / 12.0
			draw_colored_polygon([at, at + Vector2.from_angle(a) * big * 0.66, at + Vector2.from_angle(a + 0.2) * big * 0.66], Color(1.0, 0.96, 0.7, 0.16))
	SkyBack.glow(self, Vector2(spot(i).x, at.y + big * 0.5), Vector2(big * 0.42, 24), Color(0.02, 0.14, 0.30, 0.35))
	Isle.paint(self, i, Rect2(at - Vector2(big, big) * 0.5, Vector2(big, big)), _time, Color.WHITE if open else Color(0.72, 0.80, 0.88))
	SkyBack.cloud(self, at + Vector2(-big * 0.32, big * 0.34), 40, 0.8)
	SkyBack.cloud(self, at + Vector2(big * 0.34, big * 0.28), 32, 0.7)
	_arch(at + Vector2(0, -big * 0.33), Words.t(Save.book.stages[i].name), 31, Color("fff3c4") if open else Color.WHITE, big * 0.56)
	if open: _stars(at + Vector2(0, big * 0.45), Save.stars(i))
	else: lock(self, at + Vector2(0, 14), 1.0)
	if now: # a marker hops over the island
		var hop := at + Vector2(0, -big * 0.03 - 14.0 * absf(sin(_time * 2.6)))
		draw_colored_polygon([hop + Vector2(-17, -8), hop + Vector2(17, -8), hop + Vector2(0, 22)], Carved.NIGHT)
		draw_circle(hop + Vector2(0, -20), 27, Carved.NIGHT)
		draw_circle(hop + Vector2(0, -20), 22, Look.GOLD)
		draw_colored_polygon(Look.star(hop + Vector2(0, -20), 15), Color.WHITE)


## Counted stars on a soft pill.
func _stars(at: Vector2, count: int) -> void:
	draw_style_box(_pill, Rect2(at - Vector2(70, 26), Vector2(140, 52)))
	draw_colored_polygon(Look.star(at + Vector2(-40, 0), 16), Look.GOLD)
	var font := Look.strong()
	draw_string(font, at + Vector2(-18, 9), "%d/30" % count, HORIZONTAL_ALIGNMENT_LEFT, -1, 25, Color.WHITE)


static func lock(on: CanvasItem, at: Vector2, k: float) -> void:
	SkyBack.glow(on, at, Vector2(62, 62) * k, Color(0.02, 0.14, 0.30, 0.55))
	on.draw_arc(at + Vector2(0, -12) * k, 15 * k, PI, TAU, 20, Color("fff1c0"), 9 * k, true)
	on.draw_style_box(_lock, Rect2(at + Vector2(-25, -14) * k, Vector2(50, 42) * k))
	on.draw_circle(at + Vector2(0, 4) * k, 6 * k, Color("8a5a14"))
	on.draw_rect(Rect2(at + Vector2(-2.5, 4) * k, Vector2(5, 13) * k), Color("8a5a14"))


## The name bends over the island. Arabic letters must stay joined, so those names stay straight.
func _arch(at: Vector2, text: String, big: int, color: Color, radius: float) -> void:
	var font := Look.title()
	var edge := Carved.NIGHT
	if Words.right_to_left():
		at += Vector2(-200, -26)
		draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, 400, big + 4, 12, edge)
		draw_string(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, 400, big + 4, color)
		return
	var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, big).x + text.length() * 1.5
	for pass_no in 2: # all outlines first, or they would cover the letter before
		var x := -wide * 0.5
		for letter in text:
			var w := font.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, big).x + 1.5
			var a := (x + w * 0.5) / radius
			draw_set_transform(at + Vector2(sin(a), 1.0 - cos(a)) * radius + Vector2(0, -10), a)
			if pass_no == 0: draw_string_outline(font, Vector2(-w * 0.5, 0), letter, HORIZONTAL_ALIGNMENT_LEFT, -1, big, 12, edge)
			else: draw_string(font, Vector2(-w * 0.5, 0), letter, HORIZONTAL_ALIGNMENT_LEFT, -1, big, color)
			x += w
	draw_set_transform(Vector2.ZERO)
