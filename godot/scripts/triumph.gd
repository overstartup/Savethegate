class_name Triumph
extends Control
## The big words over the battle when a level is won: turning rays, a laurel wreath, golden letters that jump in one after the other.

const WIDE := 640.0

var text := ""
var sub := ""
var _time := 0.0


func _init(words: String, below: String) -> void:
	text = words
	sub = below
	mouse_filter = MOUSE_FILTER_IGNORE


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(Confetti.new(110))


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	var mid := Vector2(size.x * 0.5, size.y * 0.62)
	var come := ease(clampf(_time * 2.2, 0.0, 1.0), 0.3)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.01, 0.06, 0.16, 0.12 * come))
	SkyBack.glow(self, mid, Vector2(430, 300) * come, Color(1.0, 0.82, 0.35, 0.42))
	for i in 16:
		var a := _time * 0.25 + i * TAU / 16.0
		var far := (420.0 if i % 2 else 310.0) * come
		draw_polygon([mid, mid + Vector2.from_angle(a - 0.09) * far, mid + Vector2.from_angle(a + 0.09) * far], [Color(1.0, 0.9, 0.55, 0.3), Color(1.0, 0.9, 0.55, 0.0), Color(1.0, 0.9, 0.55, 0.0)])
	for side: float in [-1.0, 1.0]: _wreath(mid + Vector2(0, -92), side, come)
	var crest := clampf((_time - 0.15) * 3.0, 0.0, 1.0)
	if crest > 0.0:
		var big := 58.0 * (crest + 0.35 * sin(crest * PI))
		draw_colored_polygon(Look.star(mid + Vector2(0, -98), big * 1.16), Carved.NIGHT)
		draw_colored_polygon(Look.star(mid + Vector2(0, -98), big), Look.GOLD)
		draw_colored_polygon(Look.star(mid + Vector2(0, -102), big * 0.62), Color("fff0b0"))
	_words(mid + Vector2(0, 26))
	var show := clampf((_time - 1.2) * 3.0, 0.0, 1.0)
	if sub: _line(Look.strong(), mid + Vector2(-WIDE * 0.5, 78), sub, 34, Color(1, 1, 1, show), Color(Carved.NIGHT, show), 10)


func _line(font: Font, at: Vector2, words: String, big: int, color: Color, edge: Color, wide: int) -> void:
	draw_string_outline(font, at, words, HORIZONTAL_ALIGNMENT_CENTER, WIDE, big, wide, edge)
	draw_string(font, at, words, HORIZONTAL_ALIGNMENT_CENTER, WIDE, big, color)


func _words(at: Vector2) -> void:
	var font := Look.title()
	var big := mini(88, int(88.0 * (WIDE - 20.0) / font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 88).x))
	var gold := Color("ffd84a").lerp(Color.WHITE, 0.25 + 0.25 * sin(_time * 5.0))
	if Words.right_to_left(): # joined letters come as one word
		var t := clampf((_time - 0.3) * 2.6, 0.0, 1.0)
		if t == 0.0: return
		draw_set_transform(at, 0.0, Vector2.ONE * (t + 0.3 * sin(t * PI)))
		_line(font, Vector2(-WIDE * 0.5, 0), text, big, gold, Carved.NIGHT, 22)
		draw_set_transform(Vector2.ZERO)
		return
	var from := -font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, big).x * 0.5
	for pass_no in 2: # all outlines first, or they would cover the letter before
		var x := from
		for i in text.length():
			var wide := font.get_string_size(text[i], HORIZONTAL_ALIGNMENT_LEFT, -1, big).x
			var t := clampf((_time - 0.3 - i * 0.055) * 4.0, 0.0, 1.0)
			if t > 0.0:
				draw_set_transform(at + Vector2(x + wide * 0.5, 5.0 * sin(_time * 3.0 + i * 0.5) - 60.0 * sin(t * PI)), 0.0, Vector2.ONE * (t + 0.4 * sin(t * PI)))
				if pass_no == 0: draw_string_outline(font, Vector2(-wide * 0.5, 0), text[i], HORIZONTAL_ALIGNMENT_LEFT, -1, big, 22, Carved.NIGHT)
				else: draw_string(font, Vector2(-wide * 0.5, 0), text[i], HORIZONTAL_ALIGNMENT_LEFT, -1, big, gold)
			x += wide
	draw_set_transform(Vector2.ZERO)


## One golden branch, leaf after leaf from the bottom up.
func _wreath(mid: Vector2, side: float, come: float) -> void:
	for i in 9:
		if come * 9.0 < i: return
		var a := PI * 0.5 - side * (0.35 + i * 0.27)
		var at := mid + Vector2(cos(a), sin(a)) * 104.0
		for lean: float in [-0.55, 0.55]:
			var way := Vector2.from_angle(a - side * (PI * 0.5) + lean * side)
			var tip := at + way * 34.0
			var hip := way.orthogonal() * 8.5
			draw_colored_polygon([at, at + way * 14.0 + hip, tip, at + way * 14.0 - hip], Color("f0ae2c") if lean < 0.0 else Color("ffdc7a"))
