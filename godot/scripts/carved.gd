class_name Carved
extends StyleBox
## A strong frame in layers: dark outline, gold rim, thick lower edge, a face lit from above. Sharp on every screen, any colour.

const NIGHT := Color("061a33")
const RIM := Color("f2b63c")

var color := Color("1d5a94")
var border_color := RIM ## the metal
var round_by := 22
var rim := 5.0 ## width of the metal, 0 for none
var lip := 0.0 ## how thick a button is
var sunk := false ## a pressed button
var gloss := 0.0 ## a glassy light on the upper half
var studs := false ## a jewel on every corner
var shadow := true

static var _flats := {}


## A plain rounded shape whose upper part is lit; the same shapes are used again and again.
static func _flat(on: RID, box: Rect2, fill: Color, corner: float, light := Color.TRANSPARENT, lit := 0.0) -> void:
	if box.size.x <= 0.0 or box.size.y <= 0.0: return
	var key := [fill, int(corner), light, int(lit)]
	if not _flats.has(key):
		if _flats.size() > 400: _flats.clear()
		var s := StyleBoxFlat.new()
		s.bg_color = fill
		s.set_corner_radius_all(int(corner))
		s.corner_detail = 10
		if lit >= 1.0:
			s.border_width_top = int(lit)
			s.border_color = light
			s.border_blend = true
		_flats[key] = s
	_flats[key].draw(on, box)


## Brighter but not greyer.
static func _bright(c: Color) -> Color:
	return Color.from_hsv(c.h, c.s * 0.94, minf(c.v * 1.3 + 0.03, 1.0), c.a)


static func _jewel(on: RID, at: Vector2, big: float, metal: Color) -> void:
	for part: Array in [[big + 3.0, NIGHT], [big, metal], [big * 0.55, metal.lightened(0.65)]]:
		var points: PackedVector2Array = [at + Vector2(0, -part[0]), at + Vector2(part[0], 0), at + Vector2(0, part[0]), at + Vector2(-part[0], 0)]
		RenderingServer.canvas_item_add_polygon(on, points, [part[1]])


func _draw(on: RID, box: Rect2) -> void:
	var r := minf(round_by, box.size.y * 0.5)
	if shadow:
		for i in 3: _flat(on, Rect2(box.position + Vector2(-i, 4 + i * 3), box.size + Vector2(i * 2, 0)), Color(0.0, 0.05, 0.13, 0.16), r)
	if sunk: box = Rect2(box.position + Vector2(0, lip * 0.6), box.size - Vector2(0, lip * 0.6))
	var thick := lip * (0.4 if sunk else 1.0)
	_flat(on, box, NIGHT, r)
	var inner := box.grow(-3.0)
	r = maxf(r - 3.0, 2.0)
	if rim > 0.0:
		_flat(on, inner, border_color.darkened(0.42), r, border_color.lightened(0.45), inner.size.y * 0.8)
		inner = inner.grow(-rim)
		r = maxf(r - rim, 2.0)
		_flat(on, inner, NIGHT, r)
		inner = inner.grow(-2.0)
		r = maxf(r - 2.0, 2.0)
	if thick > 0.0:
		_flat(on, inner, color.darkened(0.48), r)
		inner.size.y -= thick
	_flat(on, inner, color.lightened(0.42), r) # a bright line along the upper edge
	_flat(on, Rect2(inner.position + Vector2(0, 3), inner.size - Vector2(0, 3)), color.darkened(0.12), r, _bright(color), inner.size.y * 0.75)
	if gloss > 0.0:
		var glass := Rect2(inner.position + Vector2(5, 5), Vector2(inner.size.x - 10, inner.size.y * 0.4))
		_flat(on, glass, Color(1, 1, 1, gloss * 0.35), minf(r - 3.0, glass.size.y * 0.5), Color(1, 1, 1, gloss), glass.size.y)
	if studs:
		for x: float in [box.position.x + 11, box.end.x - 11]:
			for y: float in [box.position.y + 11, box.end.y - 11]: _jewel(on, Vector2(x, y), 9, border_color)
