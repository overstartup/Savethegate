class_name Ribbon
extends Control
## The folded banner that carries a window's title.

var color := Look.RED
var text := ""


static func with(title: String, dye: Color) -> Ribbon:
	var r := Ribbon.new()
	r.text = title
	r.color = dye
	r.custom_minimum_size.y = 112
	r.z_index = 1
	r.mouse_filter = MOUSE_FILTER_IGNORE
	var l := Look.label(title, 50, Color("fff3c4"))
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.mouse_filter = MOUSE_FILTER_IGNORE
	r.add_child(l)
	r.resized.connect(func() -> void: # long words in other languages get smaller letters
		var room := r.size.x * 0.76
		l.position = Vector2(r.size.x * 0.12, 4)
		l.size = Vector2(room, 84)
		var wide := l.get_theme_font("font").get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 50).x
		l.add_theme_font_size_override("font_size", mini(50, int(50.0 * room / maxf(wide + 24.0, 1.0))))
		l.position = Vector2(r.size.x * 0.12, 4)
		l.size = Vector2(room, 84))
	return r


func _draw() -> void:
	var w := size.x
	for side: float in [-1.0, 1.0]:
		var x := func(part: float) -> float: return w * 0.5 + side * w * part
		var tail: PackedVector2Array = [Vector2(x.call(0.36), 26), Vector2(x.call(0.515), 26), Vector2(x.call(0.475), 67), Vector2(x.call(0.515), 108), Vector2(x.call(0.36), 108)]
		draw_colored_polygon(tail, color.darkened(0.38))
		draw_polyline(tail, Carved.NIGHT, 5.0, true)
		draw_colored_polygon([Vector2(x.call(0.36), 88), Vector2(x.call(0.42), 88), Vector2(x.call(0.36), 108)], color.darkened(0.68)) # the fold
	var band := Rect2(w * 0.08, 4, w * 0.84, 84)
	draw_rect(band.grow(4), Carved.NIGHT)
	var top := Color.from_hsv(color.h, color.s * 0.9, minf(color.v * 1.18, 1.0))
	draw_polygon([band.position, Vector2(band.end.x, band.position.y), band.end, Vector2(band.position.x, band.end.y)], [top, top, color.darkened(0.25), color.darkened(0.25)])
	for y: float in [band.position.y + 8, band.end.y - 8]: draw_line(Vector2(band.position.x, y), Vector2(band.end.x, y), Carved.RIM, 4.0)
