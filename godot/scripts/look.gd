class_name Look
## Fonts, colours and the building blocks of all pages.

const GOLD := Color("ffd23d")
const DARK := Color("1a1130")
const PANEL := Color("1b5288")
const GREEN := Color("3fc24a")
const STEEL := Color("2b83d4")
const RED := Color("e2463f")
const BLUE := Color("1fb0e0")

static var _title: FontVariation
static var _body: FontVariation
static var _strong: FontVariation
static var _icons := {}


## Letters the font does not have come from the next one. The Arabic font has very tall lines, so only right-to-left languages carry it.
static func _font(file: String, arabic: bool) -> FontVariation:
	var font := FontVariation.new()
	font.base_font = load("res://assets/fonts/%s.woff2" % file)
	font.fallbacks = ([load("res://assets/fonts/noto-sans-arabic.woff2"), ThemeDB.fallback_font] if arabic else [ThemeDB.fallback_font]) as Array[Font]
	return font


## After a change of language.
static func forget_fonts() -> void:
	_title = null
	_body = null
	_strong = null


static func any_language() -> Font:
	return _font("fredoka", true)


static func title() -> Font:
	if not _title: _title = _font("luckiest-guy", Words.right_to_left())
	return _title


static func body() -> Font:
	if not _body: _body = _font("fredoka", Words.right_to_left())
	return _body


## Round and friendly: buttons and headings.
static func strong() -> Font:
	if not _strong:
		_strong = _font("fredoka", Words.right_to_left())
		_strong.variation_embolden = 0.75
	return _strong


static func icon(what: String) -> Texture2D:
	return _icons.get_or_add(what, load("res://assets/ui/%s.png" % what))


static func box(color: Color, round_by := 22, edge := 0, edge_color := Color.WHITE) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(round_by)
	s.set_border_width_all(edge)
	s.border_color = edge_color
	s.set_content_margin_all(14)
	return s


## The strong frame of all boxes: gold rim, dark outline, light from above.
static func carved(color: Color, round_by := 24, rim := 5.0, metal := Carved.RIM) -> Carved:
	var s := Carved.new()
	s.color = color
	s.round_by = round_by
	s.rim = rim
	s.border_color = metal
	s.set_content_margin_all(16)
	return s


static func button(text: String, color: Color, big: int, pressed: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_override("font", title() if big >= 34 else strong())
	b.add_theme_font_size_override("font_size", big)
	b.add_theme_constant_override("outline_size", 11 if big >= 34 else 9)
	b.add_theme_color_override("font_outline_color", color.darkened(0.72))
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]: b.add_theme_color_override(state, Color.WHITE)
	b.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.75))
	for state: Array in [["normal", color], ["hover", color.lightened(0.06)], ["pressed", color.darkened(0.08)], ["disabled", Color("60788f")]]:
		var s := carved(state[1], 22, 4.0, Color("a9b8c6") if state[0] == "disabled" else Carved.RIM)
		s.lip = 8.0
		s.gloss = 0.3
		s.sunk = state[0] == "pressed"
		s.content_margin_top = 14 + (6 if s.sunk else 0)
		s.content_margin_bottom = 22 - (6 if s.sunk else 0)
		b.add_theme_stylebox_override(state[0], s)
	b.button_down.connect(func() -> void:
		b.pivot_offset = b.size * 0.5
		b.create_tween().tween_property(b, "scale", Vector2(0.96, 0.96), 0.06))
	b.button_up.connect(func() -> void: b.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(b, "scale", Vector2.ONE, 0.25))
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.mouse_filter = Control.MOUSE_FILTER_PASS # a finger that starts on a button can still scroll the page
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.custom_minimum_size.y = 78
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.pressed.connect(pressed)
	return b


## The name plate on top of a box.
static func plate(text: String, big := 28) -> Label:
	var l := label(text, big, Color("ffe08a"))
	var s := carved(Color("0f3a68"), 16, 3.0)
	s.shadow = false
	s.set_content_margin_all(9)
	l.add_theme_stylebox_override("normal", s)
	return l


static func label(text: String, big: int, color := Color.WHITE, loud := true) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.add_theme_font_override("font", body() if not loud else title() if big >= 38 else strong())
	l.add_theme_font_size_override("font_size", big)
	l.add_theme_color_override("font_color", color)
	if loud:
		l.add_theme_color_override("font_outline_color", Carved.NIGHT if big >= 38 else Color(Carved.NIGHT, 0.7))
		l.add_theme_constant_override("outline_size", maxi(big / 4, 6))
	return l


static func picture(texture: Texture2D, big: float) -> TextureRect:
	var p := TextureRect.new()
	p.texture = texture
	p.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	p.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	p.custom_minimum_size = Vector2(big, big)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


## A rounded panel; returns the list inside it.
static func card(parent: Node, color := PANEL, edge := Carved.RIM) -> VBoxContainer:
	var panel := PanelContainer.new()
	var frame := carved(color, 24, 5.0, edge)
	frame.studs = true
	frame.set_content_margin_all(24)
	panel.add_theme_stylebox_override("panel", frame)
	panel.mouse_filter = Control.MOUSE_FILTER_PASS
	if parent: parent.add_child(panel)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 10)
	list.mouse_filter = Control.MOUSE_FILTER_PASS
	panel.add_child(list)
	return list


static func row(parent: Node, gap := 12) -> HBoxContainer:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", gap)
	r.mouse_filter = Control.MOUSE_FILTER_PASS
	parent.add_child(r)
	return r


static func bar(part: float, color: Color) -> ProgressBar:
	var b := ProgressBar.new()
	b.max_value = 1.0
	b.step = 0.0
	b.value = part
	b.show_percentage = false
	b.custom_minimum_size.y = 24
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	b.add_theme_stylebox_override("background", _groove())
	b.add_theme_stylebox_override("fill", _thin(color))
	return b


static func _groove() -> StyleBoxFlat:
	var s := _thin(Color("08264a"))
	s.set_border_width_all(3)
	s.border_color = Carved.NIGHT
	s.border_blend = false
	return s


static func _thin(color: Color) -> StyleBoxFlat:
	var s := box(color, 12)
	s.border_width_top = 14
	s.border_color = color.lightened(0.45)
	s.border_blend = true
	s.set_content_margin_all(0)
	return s


## 12345 -> 12,345
static func number(n: int) -> String:
	var text := str(absi(n))
	var out := ""
	while text.length() > 3:
		out = "," + text.right(3) + out
		text = text.left(-3)
	return ("-" if n < 0 else "") + text + out


static func star(at: Vector2, big: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 10: points.append(at + Vector2.UP.rotated(i * PI / 5.0) * big * (1.0 if i % 2 == 0 else 0.45))
	return points
