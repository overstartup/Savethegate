class_name LevelPath
extends Control
## The ten levels of a stage as round stones on a winding path.

signal chosen(level: int)

const BIG := 54.0

var stage := 0
var _time := 0.0
var _pushed := -1
var _down := Vector2.ZERO


func _ready() -> void:
	custom_minimum_size.y = 760
	size_flags_horizontal = SIZE_EXPAND_FILL
	mouse_filter = MOUSE_FILTER_PASS


func spot(i: int) -> Vector2:
	var line := i / 3
	var place := i % 3 if line % 2 == 0 else 2 - i % 3
	if i == 9: place = 1
	return Vector2(size.x * (0.2 + 0.3 * place), 74 + line * 194 + (18 if place == 1 else 0))


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if not event is InputEventMouseButton or event.button_index != MOUSE_BUTTON_LEFT: return
	var over := -1
	for i in 10: if event.position.distance_to(spot(i)) < BIG + 12: over = i
	if event.pressed:
		_pushed = over
		_down = event.global_position
	else:
		if _pushed >= 0 and over == _pushed and _down.distance_to(event.global_position) < 14.0 and stage * 10 + over <= Save.data.furthest: chosen.emit(stage * 10 + over)
		_pushed = -1


func _draw() -> void:
	var tint := Color.from_hsv(Color(Save.book.stages[stage].tint.primary).h, 0.62, 0.94)
	for i in 9:
		var walked: bool = stage * 10 + i + 1 <= Save.data.furthest
		for k in 6:
			if spot(i).x == spot(i + 1).x and k < 4: continue # the name stands here
			if i == 8 and k < 2: continue
			draw_circle(spot(i).lerp(spot(i + 1), 0.14 + k * 0.144), 7, Color("ffe08a") if walked else Color(1, 1, 1, 0.45))
	for i in 10:
		var level := stage * 10 + i
		var open: bool = level <= Save.data.furthest
		var now: bool = level == Save.data.furthest
		var boss: bool = Save.book.levels[level].boss
		var at := spot(i)
		var big := BIG * (1.16 if i == 9 else 1.0) * (1.0 + (0.05 * sin(_time * 4.0) if now else 0.0)) * (0.93 if _pushed == i and open else 1.0)
		var color := Color("5f7f9c") if not open else Color("e2463f") if boss else tint
		if now: SkyBack.glow(self, at, Vector2(big, big) * 1.9, Color(1.0, 0.95, 0.6, 0.8))
		draw_circle(at + Vector2(0, 14), big, Color(0.0, 0.06, 0.16, 0.4), true, -1, true)
		draw_circle(at + Vector2(0, 8), big, Carved.NIGHT, true, -1, true) # a thick coin: dark edge, metal, face
		draw_circle(at, big, Carved.NIGHT, true, -1, true)
		draw_circle(at + Vector2(0, 5), big - 3, Color("9a5f10") if open else Color("4a6076"), true, -1, true)
		draw_circle(at, big - 3, Color("ffc94a") if open else Color("a9b8c6"), true, -1, true)
		draw_circle(at, big - 10, Carved.NIGHT, true, -1, true)
		draw_circle(at, big - 12, color.darkened(0.25), true, -1, true)
		draw_circle(at + Vector2(0, -3), big - 15, color, true, -1, true)
		draw_set_transform(at + Vector2(0, -big * 0.42), 0.0, Vector2(1.0, 0.5))
		draw_circle(Vector2.ZERO, big * 0.52, Color(1, 1, 1, 0.26), true, -1, true)
		draw_set_transform(Vector2.ZERO)
		if not open: SkyMap.lock(self, at + Vector2(0, 2), 0.62)
		else:
			if boss: draw_texture_rect(Look.icon("crown"), Rect2(at + Vector2(-23, -big - 28), Vector2(46, 46)), false)
			draw_string_outline(Look.title(), at + Vector2(-50, 16), str(i + 1), HORIZONTAL_ALIGNMENT_CENTER, 100, 44, 12, color.darkened(0.5))
			draw_string(Look.title(), at + Vector2(-50, 16), str(i + 1), HORIZONTAL_ALIGNMENT_CENTER, 100, 44, Color.WHITE)
		var won: int = Save.data.stars.get(level, 0)
		if open: for k in 3:
			var place := at + Vector2((k - 1) * 31, big + 14 - 6 * absi(k - 1))
			draw_colored_polygon(Look.star(place, 18), Carved.NIGHT)
			draw_colored_polygon(Look.star(place, 13), Look.GOLD if k < won else Color("5f87ab"))
		draw_string(Look.strong(), at + Vector2(-105, big + 52), Words.t(Save.book.levels[level].name), HORIZONTAL_ALIGNMENT_CENTER, 210, 19, Color(1, 1, 1, 1.0 if open else 0.75))
