class_name Sign
extends Control
## Bold white signs for buttons: back, next, gear, up, check, cross.

var kind := "back"


static func put(on: Control, what: String) -> void:
	var s := Sign.new()
	s.kind = what
	s.mouse_filter = MOUSE_FILTER_IGNORE
	on.add_child(s)
	s.set_anchors_and_offsets_preset(PRESET_FULL_RECT)


func _draw() -> void:
	var mid := size * 0.5 - Vector2(0, 4)
	for pass_no in 2: # the dark edge first
		var color := Color(Carved.NIGHT, 0.75) if pass_no == 0 else Color.WHITE
		var wide := 19.0 if pass_no == 0 else 9.0
		match kind:
			"back": _line([mid + Vector2(8, -15), mid + Vector2(-8, 0), mid + Vector2(8, 15)], color, wide)
			"next": _line([mid + Vector2(-8, -15), mid + Vector2(8, 0), mid + Vector2(-8, 15)], color, wide)
			"up":
				_line([mid + Vector2(-14, 1), mid + Vector2(0, -13), mid + Vector2(14, 1)], color, wide)
				_line([mid + Vector2(-14, 15), mid + Vector2(0, 1), mid + Vector2(14, 15)], color, wide)
			"check": _line([mid + Vector2(-15, 1), mid + Vector2(-4, 12), mid + Vector2(16, -11)], color, wide)
			"cross":
				_line([mid + Vector2(-11, -11), mid + Vector2(11, 11)], color, wide)
				_line([mid + Vector2(11, -11), mid + Vector2(-11, 11)], color, wide)
			"gear":
				var grow := 5.0 if pass_no == 0 else 0.0
				for i in 4:
					var way := Vector2.from_angle(i * PI / 4.0) * (19.0 + grow)
					draw_line(mid - way, mid + way, color, 9.0 + grow * 2.0, true)
				draw_circle(mid, 14.0 + grow, color, true, -1, true)
				if pass_no == 1: draw_circle(mid, 6.0, Color("1c5f9e"), true, -1, true)


func _line(points: PackedVector2Array, color: Color, wide: float) -> void:
	draw_polyline(points, color, wide, true)
	for p in points: draw_circle(p, wide * 0.5, color, true, -1, true)
