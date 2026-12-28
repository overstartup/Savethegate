class_name Pages
extends CanvasLayer
## All pages and cards outside the battle. main.gd decides what happens; this shows it.

const TABS := [["shop", "m.nav.shop", "coin"], ["armory", "m.nav.armory", "shield"], ["home", "m.nav.battle", "turret"], ["rewards", "m.nav.rewards", "gem"], ["ranks", "m.nav.ranks", "crown"]]

var main: Node
var page := ""
var _root: Control
var _purse: Label
var _toast: Label
var _doll: Figure
var _reset_armed := false
var _came_from := ""


func clear() -> void:
	page = ""
	if is_instance_valid(main.hud): main.hud.show()
	if is_instance_valid(_root): _root.queue_free()
	_root = null


## Words change direction with the language; everything below the root follows. No mood: the battle shines through.
func _fresh(mood := "") -> Control:
	var from := page
	clear()
	if is_instance_valid(main.hud): main.hud.hide() # its big words would shine through the cards
	_reset_armed = false
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.layout_direction = Control.LAYOUT_DIRECTION_RTL if Words.right_to_left() else Control.LAYOUT_DIRECTION_LTR
	add_child(_root)
	if mood:
		var sky := SkyBack.new()
		sky.mood = mood
		_root.add_child(sky)
	else:
		var veil := ColorRect.new()
		veil.color = Color(0.01, 0.08, 0.18, 0.78)
		veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_root.add_child(veil)
	_came_from = from
	return _root


## A new page floats in; the same page with fresh numbers just stays.
func _float_in(what: Control, edge: MarginContainer = null) -> void:
	if page == _came_from: return
	what.modulate.a = 0.0
	var t := what.create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_property(what, "modulate:a", 1.0, 0.25)
	if edge: t.tween_method(func(room: float) -> void: edge.add_theme_constant_override("margin_top", int(room)), 70.0, 14.0, 0.4)


static func _notch() -> float:
	var window := DisplayServer.window_get_size()
	if not OS.has_feature("mobile") or window.y == 0: return 0.0
	return DisplayServer.get_display_safe_area().position.y * 1280.0 / window.y


## A page with the purse on top, a list to scroll and the five tabs below.
func _page(tab: String, title: String) -> VBoxContainer:
	var root := _fresh("dusk")
	page = tab
	var all := _frame(root)
	var top := Look.row(all)
	var inside: bool = tab not in ["shop", "armory", "rewards", "ranks"] or main.game != null
	var gear := _round_button(("next" if Words.right_to_left() else "back") if inside else "gear", main.go.bind("settings"))
	if inside: # a page inside a page, or the battle waits behind it
		gear.pressed.disconnect(gear.pressed.get_connections()[0].callable)
		gear.pressed.connect(main.go.bind("armory") if tab.begins_with("unit:") else main.back)
	top.add_child(gear)
	top.add_child(Look.label(title, 42, Color("fff3c4")))
	top.add_child(_coins())
	var scroll := _scroller(all)
	var edge := MarginContainer.new() # room for the soft shadows
	edge.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	edge.mouse_filter = Control.MOUSE_FILTER_PASS
	for side: String in ["left", "right", "top", "bottom"]: edge.add_theme_constant_override("margin_" + side, 14)
	scroll.add_child(edge)
	var list := VBoxContainer.new()
	list.mouse_filter = Control.MOUSE_FILTER_PASS
	list.add_theme_constant_override("separation", 22)
	edge.add_child(list)
	edge.add_theme_constant_override("margin_bottom", 84)
	if not main.game: _tabs(root, tab)
	_float_in(scroll, edge)
	return list


func _frame(root: Control) -> VBoxContainer:
	var all := VBoxContainer.new()
	all.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	all.offset_left = 14
	all.offset_right = -14
	all.offset_top = 18 + _notch()
	all.offset_bottom = -56
	all.add_theme_constant_override("separation", 12)
	root.add_child(all)
	return all


func _scroller(all: Node) -> ScrollContainer:
	var scroll := ScrollContainer.new()
	scroll.name = "Scroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	scroll.scroll_deadzone = 12
	all.add_child(scroll)
	return scroll


func _round_button(what: String, pressed: Callable) -> Button:
	var b := Look.button("", Look.STEEL, 38, pressed)
	b.name = "Sign_" + what
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	b.custom_minimum_size = Vector2(78, 78)
	Sign.put(b, what)
	return b


func _coins() -> Control:
	var box := PanelContainer.new()
	var pill := Look.carved(Color("0f3a68"), 20, 4.0)
	pill.content_margin_top = 8
	pill.content_margin_bottom = 8
	box.add_theme_stylebox_override("panel", pill)
	box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var line := Look.row(box, 8)
	line.add_child(Look.picture(Look.icon("coin"), 42))
	_purse = Look.label(Look.number(Save.data.coins), 28)
	_purse.autowrap_mode = TextServer.AUTOWRAP_OFF
	line.add_child(_purse)
	box.gui_input.connect(func(e: InputEvent) -> void: if e is InputEventMouseButton and e.pressed and page != "shop": main.go("shop"))
	return box


## A carved bar along the lower edge; the page we are on stands up as a bright tile.
func _tabs(parent: Node, now: String) -> void:
	var bar := PanelContainer.new()
	var frame := Look.carved(Color("123f70"), 26, 5.0)
	frame.set_content_margin_all(10)
	bar.add_theme_stylebox_override("panel", frame)
	parent.add_child(bar)
	bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bar.offset_left = 6
	bar.offset_right = -6
	bar.offset_top = -134
	bar.offset_bottom = -8
	var line := Look.row(bar, 0)
	line.custom_minimum_size.y = 100
	line.layout_direction = Control.LAYOUT_DIRECTION_LTR
	var tile := Look.carved(Color("2f93e6"), 22, 5.0)
	tile.gloss = 0.22
	for tab: Array in TABS:
		var on: bool = tab[0] == now
		var cell := Control.new()
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(cell)
		var waiting := Save.rewards_waiting() if tab[0] == "rewards" else 0
		var picture := Look.icon(tab[2])
		cell.draw.connect(func() -> void:
			var mid := Vector2(cell.size.x * 0.5, 34 if not on else 16)
			var big := 58.0 if not on else 84.0
			if on: cell.draw_style_box(tile, Rect2(-4, -40, cell.size.x + 8, cell.size.y + 44))
			elif tab[0] != "shop": cell.draw_rect(Rect2(-1, 12, 2, cell.size.y - 24), Color(Carved.NIGHT, 0.5))
			cell.draw_texture_rect(picture, Rect2(mid - Vector2(big, big) * 0.5, Vector2(big, big)), false)
			cell.draw_string_outline(Look.strong(), Vector2(0, 90), Words.t(tab[1]), HORIZONTAL_ALIGNMENT_CENTER, cell.size.x, 19, 8, Carved.NIGHT)
			cell.draw_string(Look.strong(), Vector2(0, 90), Words.t(tab[1]), HORIZONTAL_ALIGNMENT_CENTER, cell.size.x, 19, Color("ffe08a") if on else Color.WHITE))
		cell.gui_input.connect(func(e: InputEvent) -> void: if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and not on:
			main.sound("click")
			main.go(tab[0]))
		if waiting > 0: _dot(cell, str(waiting))


func _dot(on: Control, text: String) -> void:
	var dot := PanelContainer.new()
	dot.add_theme_stylebox_override("panel", Look.box(Look.RED, 16, 3, Color.WHITE))
	dot.get_theme_stylebox("panel").set_content_margin_all(4)
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var number := Look.label(text, 20)
	number.autowrap_mode = TextServer.AUTOWRAP_OFF
	number.custom_minimum_size.x = 24
	dot.add_child(number)
	on.add_child(dot)
	dot.position = Vector2(82, -4)


func toast(text: String) -> void:
	if is_instance_valid(_toast): _toast.queue_free()
	_toast = Look.label(text, 38, Look.GOLD)
	_toast.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_toast.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_toast.offset_left = 20
	_toast.offset_right = -20
	_toast.offset_top = 190
	_toast.z_index = 50
	_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_toast)
	var t := _toast.create_tween()
	t.tween_interval(1.6)
	t.tween_property(_toast, "modulate:a", 0.0, 0.4)
	t.tween_callback(_toast.queue_free)
	if is_instance_valid(_purse): _purse.text = Look.number(Save.data.coins)


func _again() -> void: ## shows the page anew with fresh numbers, where the player had scrolled to
	var at := _scroll()
	var place := at.scroll_vertical if at else 0
	main.go(page)
	await get_tree().process_frame
	at = _scroll()
	if at: at.scroll_vertical = place


func _scroll() -> ScrollContainer:
	return _root.find_child("Scroll", true, false) as ScrollContainer if is_instance_valid(_root) else null


# ------------------------------------------------------------------ home: the map

func home() -> void:
	var root := _fresh("day")
	page = "home"
	var here: int = mini(Save.data.furthest, 119)
	var scroll := _scroller(root)
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.offset_top = 236 + _notch()
	scroll.offset_bottom = -116
	var map := SkyMap.new()
	map.here = here
	map.chosen.connect(func(stage: int) -> void:
		main.sound("click")
		if stage * 10 <= here: levels(stage)
		else: toast("%s\n%s" % [Words.t(Save.book.stages[stage].name), Words.t("n.locked", { n = stage })]))
	scroll.add_child(map)
	root.add_child(HeadCloud.new())

	var all := _frame(root)
	all.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var top := Look.row(all)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(_profile())
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(gap)
	top.add_child(_coins())
	var middle := Look.row(all, 0)
	middle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var today := Save.challenge()
	var chest := Save.chest()
	middle.add_child(_bubble("crown", Words.t("dc.title"), Color("e2463f"), "!" if today.plays == 0 else "", 1.0, main.go.bind("challenge")))
	var logo := VBoxContainer.new()
	logo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	logo.alignment = BoxContainer.ALIGNMENT_CENTER
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	logo.add_theme_constant_override("separation", -4)
	var sign := Look.label("GATEWALL", 70, Color("ffd95a"))
	sign.autowrap_mode = TextServer.AUTOWRAP_OFF
	sign.add_theme_constant_override("outline_size", 24)
	sign.add_theme_color_override("font_shadow_color", Color(0.01, 0.10, 0.22, 0.55))
	sign.add_theme_constant_override("shadow_offset_y", 9)
	sign.add_theme_constant_override("shadow_outline_size", 24)
	logo.add_child(sign)
	var tag := Look.label(Words.t("m.logo.tag"), 21)
	tag.autowrap_mode = TextServer.AUTOWRAP_OFF
	if not Words.right_to_left(): logo.add_child(tag) # the tall Arabic line does not fit above the map
	middle.add_child(logo)
	middle.add_child(_bubble("gem", "★ %d/%d" % [chest.have, chest.every] if chest.need > 0 else Words.t("st3.chest.open"), Color("ffb84a"), "!" if chest.need == 0 else "", float(chest.have) / chest.every, _open_chest))
	var air := Control.new()
	air.size_flags_vertical = Control.SIZE_EXPAND_FILL
	air.mouse_filter = Control.MOUSE_FILTER_IGNORE
	all.add_child(air)
	var go := Look.button("%s\n%s" % [Words.t("m.play.play" if here == 0 else "m.play.continue"), Words.t("m.play.where", { s = here / 10 + 1, l = here % 10 + 1 })], Look.GREEN, 38, main.start_run.bind(here))
	go.custom_minimum_size = Vector2(440, 122)
	if Words.right_to_left(): go.add_theme_constant_override("line_spacing", -22)
	go.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	for state: String in ["normal", "hover", "pressed"]: go.get_theme_stylebox(state).studs = true
	all.add_child(go)
	var breath := go.create_tween().set_loops()
	breath.tween_property(go, "self_modulate", Color(1.1, 1.1, 1.05), 0.8)
	breath.tween_property(go, "self_modulate", Color.WHITE, 0.8)
	var room := Control.new()
	room.custom_minimum_size.y = 92
	room.mouse_filter = Control.MOUSE_FILTER_IGNORE
	all.add_child(room)
	_tabs(root, "home")
	_float_in(scroll)
	for i in 2: await get_tree().process_frame # the map must know its height first
	if page == "home" and is_instance_valid(scroll): scroll.scroll_vertical = int(maxf(map.spot(here / 10).y - scroll.size.y * 0.42, 0.0))


## Face, name and place of the player; opens the settings.
func _profile() -> Control:
	var chip := PanelContainer.new()
	var pill := Look.carved(Color("123f70"), 22, 4.0)
	pill.set_content_margin_all(11)
	pill.content_margin_right = 24
	chip.add_theme_stylebox_override("panel", pill)
	var line := Look.row(chip, 10)
	var gear := _round_button("gear", main.go.bind("settings"))
	gear.custom_minimum_size = Vector2(70, 70)
	line.add_child(gear)
	var words := VBoxContainer.new()
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_theme_constant_override("separation", -2)
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for text: Array in [[Save.data.name, 25, Color.WHITE], ["★ %d" % Save.stars(), 20, Look.GOLD]]:
		var l := Look.label(text[0], text[1], text[2])
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		words.add_child(l)
	line.add_child(words)
	return chip


## A round button with a picture, a ring that fills up and a word below.
func _bubble(picture: String, text: String, color: Color, news: String, part: float, pressed: Callable) -> Control:
	var b := Button.new()
	b.flat = true
	b.custom_minimum_size = Vector2(134, 142)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.pressed.connect(pressed)
	b.draw.connect(func() -> void:
		var mid := Vector2(67, 56)
		var big := 49.0 if b.button_pressed else 52.0
		b.draw_circle(mid + Vector2(0, 8), big, Color(0.0, 0.08, 0.2, 0.4), true, -1, true)
		b.draw_circle(mid, big, Carved.NIGHT, true, -1, true)
		b.draw_circle(mid, big - 3, Color("a86a14"), true, -1, true)
		b.draw_arc(mid, big - 6, -PI / 2.0, -PI / 2.0 + TAU * part, 40, Color("ffd76a"), 7, true)
		b.draw_circle(mid, big - 10, Carved.NIGHT, true, -1, true)
		b.draw_circle(mid, big - 12, color.darkened(0.25), true, -1, true)
		b.draw_circle(mid + Vector2(0, -5), big - 18, color, true, -1, true)
		b.draw_texture_rect(Look.icon(picture), Rect2(mid - Vector2(34, 34), Vector2(68, 68)), false)
		if news: b.draw_circle(mid + Vector2(36, -34), 18, Color.WHITE, true, -1, true)
		if news: b.draw_circle(mid + Vector2(36, -34), 15, Look.RED, true, -1, true)
		if news: b.draw_string(Look.title(), mid + Vector2(26, -24), news, HORIZONTAL_ALIGNMENT_CENTER, 20, 28, Color.WHITE)
		var letters := mini(17, int(17.0 * 146.0 / Look.strong().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x)) # long words get smaller
		b.draw_string_outline(Look.strong(), Vector2(-8, 128), text, HORIZONTAL_ALIGNMENT_CENTER, 150, letters, 8, Carved.NIGHT)
		b.draw_string(Look.strong(), Vector2(-8, 128), text, HORIZONTAL_ALIGNMENT_CENTER, 150, letters, Color.WHITE))
	return b


func levels(stage: int) -> void:
	var list := _page("levels", Words.t(Save.book.stages[stage].name))
	list.add_theme_constant_override("separation", 0)
	list.add_child(Isle.show_one(stage, 330.0))
	var path := LevelPath.new()
	path.stage = stage
	path.chosen.connect(func(level: int) -> void:
		main.sound("click")
		main.start_run(level))
	list.add_child(path)


func _open_chest() -> void:
	var coins := Save.open_chest()
	if coins == 0:
		var c := Save.chest()
		toast(Words.t("st3.chest.need", { n = c.need }))
		return
	main.sound("reward")
	main.go("home")
	toast(Words.t("st3.chest.got", { n = coins }))


func challenge() -> void:
	var c := Save.challenge()
	var list := _page("challenge", Words.t("dc.title"))
	var info := Look.card(list, Color("a5303a"))
	info.add_child(Look.label(Words.t("dc.twist." + c.twist), 44, Look.GOLD))
	info.add_child(Look.label(Words.t("dc.twist." + c.twist + ".info"), 25, Color.WHITE, false))
	var lis: Array = c.levels.map(func(l: int) -> int: return l % 10 + 1)
	info.add_child(Look.label("%s · %s" % [Words.t("dc.stage", { n = c.stage + 1 }), Words.t("dc.bossLevels", { list = ", ".join(lis.map(func(l: int) -> String: return str(l))) }) if c.twist == "boss" else Words.t("dc.levels", { a = lis[0], b = lis[2] })], 25, Color("bfe4ff")))
	var rules: Dictionary = Save.book.economy.challenge
	info.add_child(Look.label(Words.t("dc.firstReward", { n = int(rules.first) }) if c.plays == 0 else Words.t("dc.bestToday", { n = Look.number(c.best) }), 25, Look.GOLD))
	info.add_child(Look.button(Words.t("dc.play" if c.plays == 0 else "dc.again"), Look.GREEN, 40, main.start_challenge))
	info.add_child(Look.label(Words.t("dc.sameForAll"), 20, Color(1, 1, 1, 0.7), false))
	var table := Look.card(list)
	table.add_child(Look.plate(Words.t("dc.top")))
	var note := Look.label(Words.t("dc.loading"), 22, Color.WHITE, false)
	table.add_child(note)
	var top: Variant = await main.cloud.challenge_top(c.day)
	if not is_instance_valid(note): return
	if not top is Array: note.text = Words.t("dc.offline")
	elif top.is_empty(): note.text = Words.t("dc.noScores")
	else:
		note.queue_free()
		_ranking(table, top)


# ------------------------------------------------------------------ Armory

func armory() -> void:
	var list := _page("armory", Words.t("p.armory.title"))
	_hero_stand(list)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	list.add_child(grid)
	for u: Dictionary in Save.book.units:
		var holder := PanelContainer.new()
		holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var frame := Look.carved(Look.PANEL, 24, 5.0, Color(u.color).lerp(Color.WHITE, 0.15))
		frame.studs = true
		frame.set_content_margin_all(20)
		holder.add_theme_stylebox_override("panel", frame)
		grid.add_child(holder)
		var inside := VBoxContainer.new()
		holder.add_child(inside)
		inside.add_child(Look.picture(Look.icon("crown" if u.id == "hero" else u.id), 104))
		inside.add_child(Look.label(Words.t(u.name), 26, Color(u.color)))
		inside.add_child(Look.bar(Save.rank_part(u.id), Color(u.color)))
		inside.add_child(Look.label("%s · %s" % [Words.t("p.armory.rankN", { n = Save.rank(u.id) }), _tier(Save.rank(u.id))], 20, Color.WHITE, false))
		var able: bool = u.stats.any(func(s: Dictionary) -> bool: return Save.level_of(u.id, s.id) < Save.rank(u.id) * Save.RANK_STEP and Save.data.coins >= Save.cost(s, Save.level_of(u.id, s.id)))
		var up := Look.button("", Look.GREEN if able else Look.STEEL, 24, unit.bind(u.id))
		Sign.put(up, "up")
		inside.add_child(up)
		holder.gui_input.connect(func(e: InputEvent) -> void: if e is InputEventMouseButton and not e.pressed and e.button_index == MOUSE_BUTTON_LEFT and Rect2(Vector2.ZERO, holder.size).has_point(e.position): unit(u.id))
		holder.mouse_filter = Control.MOUSE_FILTER_PASS
	list.add_child(Look.button(Words.t("p.armory.getMore"), Color("f5a623"), 28, main.go.bind("shop")))


static func _tier(rank: int) -> String:
	return Words.t("p.tier." + ["rookie", "bronze", "silver", "gold", "legend"][mini(rank, 5) - 1])


## The hero in 3D, with arrows to choose another one.
func _hero_stand(list: Node) -> void:
	var card := Look.card(list, Color("2a78bd"))
	card.add_child(Look.plate(Words.t("n.choose")))
	var line := Look.row(card)
	line.layout_direction = Control.LAYOUT_DIRECTION_LTR
	var view := SubViewportContainer.new()
	view.stretch = true
	view.custom_minimum_size = Vector2(330, 340)
	view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	view.mouse_filter = Control.MOUSE_FILTER_PASS
	var port := SubViewport.new()
	port.own_world_3d = true
	port.transparent_bg = true
	port.msaa_3d = Viewport.MSAA_2X
	view.add_child(port)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 25, 0)
	sun.light_energy = 1.4
	port.add_child(sun)
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color(0.75, 0.8, 1.0)
	world.environment.ambient_light_energy = 0.7
	port.add_child(world)
	var cam := Camera3D.new()
	cam.fov = 32
	cam.position = Vector3(0, 1.5, 4.6)
	cam.rotation_degrees.x = -6
	port.add_child(cam)
	var name_label := Look.label("", 36, Look.GOLD)
	var text_label := Look.label("", 23, Color.WHITE, false)
	var turn := func(step: int) -> void:
		Save.data.hero = posmod(Save.data.hero + step, Game.HEROES.size())
		if is_instance_valid(_doll): _doll.queue_free()
		var h := Game.HEROES[Save.data.hero]
		_doll = Figure.new().setup(h.file, h.glow, 1.1)
		_doll.rotation.y = 0.25
		port.add_child(_doll)
		name_label.text = Words.t("n.hero%d" % Save.data.hero)
		text_label.text = "%s\n★ %s" % [Words.t("n.hero%d.d" % Save.data.hero), Words.t("n.hero%d.s" % Save.data.hero)]
		if step != 0: Save.write()
	for arrow: Array in [["back", -1], ["next", 1]]:
		var b := Look.button("", Look.STEEL, 50, turn.bind(arrow[1]))
		Sign.put(b, arrow[0])
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.custom_minimum_size = Vector2(78, 100)
		line.add_child(b)
	line.add_child(view)
	line.move_child(view, 1)
	card.add_child(name_label)
	card.add_child(text_label)
	turn.call(0)


## One unit: what it can do, and what the next step costs.
func unit(id: String) -> void:
	var u := Save.unit(id)
	var rank := Save.rank(id)
	var list := _page("unit:" + id, Words.t(u.name))
	var head := Look.card(list, Look.PANEL, Color(u.color))
	head.add_child(Look.picture(Look.icon("crown" if id == "hero" else id), 170))
	head.add_child(Look.label("%s · %s" % [Words.t("p.armory.rankN", { n = rank }), _tier(rank)], 30, Color(u.color)))
	head.add_child(Look.label(Words.t(u.role), 22, Color.WHITE, false))
	head.add_child(Look.bar(Save.rank_part(id), Color(u.color)))
	if rank < 5: head.add_child(Look.label(Words.t("p.armory.next", { look = _tier(rank + 1) }), 20, Color("bfe4ff"), false))
	for stat: Dictionary in u.stats:
		var level := Save.level_of(id, stat.id)
		var card := Look.card(list)
		var line := Look.row(card)
		var words := VBoxContainer.new()
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(words)
		var amount: float = stat.per * level
		var gain := ("+%s" % snappedf(amount, 0.1)) if stat.add else "+%d%%" % roundi(amount * 100.0)
		for text: Array in [["%s  %s" % [Words.t(stat.label), Words.t("p.armory.lv", { n = level })], 26, Color.WHITE, true], [Words.t(stat.desc), 19, Color(1, 1, 1, 0.75), false], [gain, 22, Look.GREEN.lightened(0.4), true]]:
			var l := Look.label(text[0], text[1], text[2], text[3])
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			words.add_child(l)
		var cost := Save.cost(stat, level)
		var capped := level >= rank * Save.RANK_STEP
		var b := Look.button(Words.t("p.armory.rankDone") if capped else Look.number(cost), Look.GREEN if Save.data.coins >= cost else Color("b0603f"), 24, _improve.bind(id, stat))
		b.size_flags_horizontal = Control.SIZE_SHRINK_END
		b.custom_minimum_size = Vector2(170, 80)
		b.disabled = capped
		if not capped:
			b.icon = Look.icon("coin")
			b.add_theme_constant_override("icon_max_width", 34)
		line.add_child(b)
	var gifts := Look.card(list, Color("15467a"))
	gifts.add_child(Look.plate(Words.t("ab.title")))
	for a: Dictionary in u.abilities:
		var have := rank >= int(a.rank)
		gifts.add_child(Look.label("%s %s" % ["✓" if have else Words.t("p.armory.rankN", { n = int(a.rank) }) + ":", Words.t("ab." + a.id)], 24, Color(a.color) if have else Color(1, 1, 1, 0.55)))
		gifts.add_child(Look.label(Words.t("ab." + a.id + ".d"), 20, Color(1, 1, 1, 0.9 if have else 0.55), false))
	list.add_child(Look.button(Words.t("m.back"), Look.PANEL, 28, main.go.bind("armory")))


func _improve(id: String, stat: Dictionary) -> void:
	var before := Save.rank(id)
	if Save.buy_stat(id, stat) == "poor":
		main.go("shop")
		return
	main.sound("coin")
	_again()
	if Save.rank(id) == before: return
	main.sound("reward")
	var news: Array = Save.unit(id).abilities.filter(func(a: Dictionary) -> bool: return int(a.rank) == Save.rank(id))
	toast(Words.t("p.armory.rankUp") + "\n" + (Words.t("ab.newAbility", { name = Words.t("ab." + news[0].id) }) if news else Words.t("p.armory.newLook", { look = _tier(Save.rank(id)) })))


# ------------------------------------------------------------------ shop, rewards, ranks, settings

## A page of its own; in the middle of a battle a window over it.
func shop() -> void:
	var list: VBoxContainer
	if main.game:
		list = _window("shop", Words.t("m.nav.shop"), Look.STEEL, Color("8fdcff"), main.back)
		var purse := _coins()
		purse.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		list.add_child(purse)
	else: list = _page("shop", Words.t("m.nav.shop"))
	var packs: Array = Save.book.packs.filter(func(p: Dictionary) -> bool: return p.coins > 0)
	list.add_child(_pack(packs[2], packs[0], true))
	var line := Look.row(list, 14)
	for i in 2: line.add_child(_pack(packs[i], packs[0], false))
	var v := Save.videos()
	var watch := Look.button(Words.t("m.shop.freeBtn" if Market.ready() else "m.shop.novideo") if v.left > 0 else Words.t("m.shop.tomorrow"), Look.GREEN, 26, _video)
	watch.disabled = v.left == 0 or not Market.ready()
	_offer(list, Look.picture(Look.icon("coins"), 92), Words.t("m.shop.free"), Words.t("m.shop.videoInfo", { c = v.coins, n = v.left }), watch, Color("157a6b"))
	if not main.game: _ads_card(list) # nobody buys that in the middle of a fight
	list.add_child(Look.label(Words.t("m.shop.charged"), 18, Color(1, 1, 1, 0.6), false))


## One pack of coins. The big one lies across the whole width, with rays behind its treasure.
func _pack(pack: Dictionary, small: Dictionary, wide: bool) -> Control:
	var card := Look.card(null, Color("2a78bd") if wide else Look.PANEL, Color(pack.color))
	var panel: PanelContainer = card.get_parent()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	(panel.get_theme_stylebox("panel") as Carved).set_content_margin_all(18)
	var into: Container = Look.row(card, 10) if wide else card
	var art := Control.new()
	art.custom_minimum_size = Vector2(250, 210) if wide else Vector2(0, 160)
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rays := Shine.new(Color(pack.color).lightened(0.3), 150.0 if wide else 118.0)
	var treasure := Look.picture(Look.icon("pack_" + str(pack.id).trim_prefix("coins_")), 10)
	for part: Control in [rays, treasure]:
		art.add_child(part)
		part.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	into.add_child(art)
	var words := VBoxContainer.new()
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_theme_constant_override("separation", 6)
	into.add_child(words)
	words.add_child(Look.label(Words.t("m.shop.pack." + pack.id), 26, Color(pack.color).lightened(0.25)))
	var line := Look.row(words, 6)
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	line.add_child(Look.picture(Look.icon("coin"), 40))
	var amount := Look.label(Look.number(int(pack.coins)), 46 if wide else 38)
	amount.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	amount.autowrap_mode = TextServer.AUTOWRAP_OFF
	line.add_child(amount)
	var b := Look.button(str(pack.price), Look.GREEN, 34 if wide else 30, _buy.bind(pack))
	b.disabled = not Market.ready()
	words.add_child(b)
	# how many coins more for the same money than in the smallest pack
	var rate := func(p: Dictionary) -> float: return p.coins / maxf(str(p.price).to_float() if str(p.price).is_valid_float() else str(p.price).substr(1).to_float(), 0.01)
	var more := roundi((rate.call(pack) / rate.call(small) - 1.0) * 100.0)
	if more > 0 or not wide:
		var tag := Look.label("%s  +%d%%" % [Words.t("m.shop.tag." + pack.id) if more > 0 else "", more], 21, Color.WHITE)
		var cloth := Look.carved(Look.RED, 12, 3.0)
		cloth.set_content_margin_all(8)
		tag.add_theme_stylebox_override("normal", cloth)
		tag.autowrap_mode = TextServer.AUTOWRAP_OFF
		tag.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		if more <= 0: tag.modulate.a = 0.0 # only keeps the two small packs level
		var holder: Node = words if wide else card
		holder.add_child(tag)
		holder.move_child(tag, 0)
	return panel


## A picture, two lines of text and a button in one box.
func _offer(list: Node, picture: Control, title: String, info: String, b: Button, color := Look.PANEL) -> void:
	var line := Look.row(Look.card(list, color), 14)
	line.add_child(picture)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_child(words)
	words.add_child(Look.label(title, 27, Look.GOLD))
	words.add_child(Look.label(info, 20, Color.WHITE, false))
	b.custom_minimum_size.x = 170
	b.size_flags_horizontal = Control.SIZE_SHRINK_END
	line.add_child(b)


func _ads_card(list: Node) -> void:
	var price := ""
	for p: Dictionary in Save.book.packs: if p.id == "remove_ads": price = str(p.price)
	var b := Look.button(Words.t("m.shop.owned") if Save.data.no_ads else price if price else Words.t("m.shop.buy"), Look.GREEN, 26, _buy.bind({ id = "remove_ads" }))
	b.disabled = Save.data.no_ads or not Market.ready()
	_offer(list, Look.picture(Look.icon("shield"), 84), Words.t("m.shop.removeAds"), Words.t("m.shop.removeAdsDesc"), b)


func _buy(pack: Dictionary) -> void:
	if not Market.buy(pack.id): return
	if pack.id == "remove_ads": Save.data.no_ads = true
	else: Save.earn(int(pack.coins))
	Save.write()
	main.sound("reward")
	_again()
	toast(Words.t("g.testPurchase") + "\n" + (Words.t("g.adsRemoved") if pack.id == "remove_ads" else Words.t("g.coinsToast", { n = int(pack.coins) })))


func _video() -> void:
	if Market.video(): _got(Save.video_watched())


func _got(coins: int) -> void:
	if coins <= 0: return
	main.sound("reward")
	_again()
	toast(Words.t("g.coinsToast", { n = coins }))


func rewards() -> void:
	var list := _page("rewards", Words.t("p.rw.title"))
	var login := Save.login()
	var daily := Look.card(list)
	daily.add_child(Look.plate(Words.t("p.rw.dailyLogin")))
	daily.add_child(Look.label(Words.t("p.rw.streak", { n = login.streak }) if login.streak > 0 else Words.t("p.rw.comeBack"), 20, Color.WHITE, false))
	var days := Look.row(daily, 6)
	for i in 7:
		var past: bool = i < login.index or (i == login.index and not login.ready)
		var day := PanelContainer.new()
		day.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		day.add_theme_stylebox_override("panel", Look.carved(Color("2f9e5a") if past else Color("f0951f") if i == login.index and login.ready else Color("2b6fae"), 14, 0.0))
		day.get_theme_stylebox("panel").set_content_margin_all(4)
		var inside := VBoxContainer.new()
		day.add_child(inside)
		inside.add_child(Look.label(Words.t("p.rw.day", { n = i + 1 }), 14, Color.WHITE, false))
		inside.add_child(Look.picture(Look.icon("coin"), 34))
		inside.add_child(Look.label("✓" if past else str(int(Save.book.economy.dailyLogin[i])), 19))
		days.add_child(day)
	var claim := Look.button(Words.t("p.rw.claim", { n = login.coins }) if login.ready else Words.t("p.rw.backTomorrow"), Look.GREEN, 28, func() -> void: _got(Save.claim_login()))
	claim.disabled = not login.ready
	daily.add_child(claim)

	var free := Look.card(list)
	free.add_child(Look.plate(Words.t("p.rw.freeCoins")))
	var line := Look.row(free)
	var wait := Save.gift_wait()
	var soon := Words.t("p.rw.timeHM", { h = wait / 3600, m = wait % 3600 / 60 }) if wait >= 3600 else Words.t("p.rw.timeM", { m = ceili(wait / 60.0) })
	var gift := Look.button("%s\n%s" % [Words.t("p.rw.gift"), "+%d" % int(Save.book.economy.giftCoins) if wait == 0 else soon], Look.GREEN, 25, func() -> void: _got(Save.claim_gift()))
	gift.disabled = wait > 0
	line.add_child(gift)
	var v := Save.videos()
	var video := Look.button("%s\n%s" % [Words.t("p.rw.video"), ("+%d" % v.coins if Market.ready() else Words.t("p.rw.noVideo")) if v.left > 0 else Words.t("p.rw.tomorrow")], Look.BLUE, 25, _video)
	video.disabled = v.left == 0 or not Market.ready()
	line.add_child(video)

	var tasks := Look.card(list)
	tasks.add_child(Look.plate(Words.t("p.rw.missions")))
	for m: Dictionary in Save.missions():
		var words := Look.row(tasks)
		var left := VBoxContainer.new()
		left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		left.add_child(Look.label(Words.t("p.mission." + m.key, { n = m.goal }), 23, Color.WHITE, false))
		left.add_child(Look.bar(float(m.done) / m.goal, Look.GOLD))
		words.add_child(left)
		var b := Look.button(Words.t("p.rw.done") if m.claimed else "+%d" % int(Save.book.missions[m.key].coins) if m.done >= m.goal else "%d/%d" % [m.done, m.goal], Look.GREEN, 23, func() -> void: _got(Save.claim_mission(m)))
		b.disabled = m.claimed or m.done < m.goal
		b.size_flags_horizontal = Control.SIZE_SHRINK_END
		b.custom_minimum_size.x = 150
		words.add_child(b)
	_invite(list)


func _invite(list: Node) -> void:
	var card := Look.card(list)
	card.add_child(Look.plate(Words.t("p.rw.invite")))
	var prize: Dictionary = Save.book.economy.invite
	card.add_child(Look.label(Words.t("p.rw.inviteInfo", { a = int(prize.friendGets), b = int(prize.youGet) }), 21, Color.WHITE, false))
	var info: Variant = await main.cloud.invites()
	if not is_instance_valid(card): return
	if not info is Dictionary:
		card.add_child(Look.label(Words.t("p.rw.offline"), 21, Color("ffb0a0"), false))
		return
	card.add_child(Look.label("%s: %s" % [Words.t("p.rw.yourCode"), info.code], 28))
	card.add_child(Look.label(Words.t("p.rw.friendJoined" if int(info.friends) == 1 else "p.rw.friendsJoined", { n = int(info.friends) }), 21, Color.WHITE, false))
	card.add_child(Look.button(Words.t("p.rw.share"), Look.BLUE, 26, func() -> void:
		DisplayServer.clipboard_set(Words.t("g.inviteShare", { code = info.code, n = int(prize.friendGets) }))
		toast(Words.t("g.codeCopied"))))
	if int(info.unpaid) > 0:
		card.add_child(Look.button(Words.t("p.rw.collect", { n = int(info.unpaid) * int(prize.youGet) }), Look.GREEN, 26, func() -> void:
			var paid: Variant = await main.cloud.collect_invites()
			if paid is Dictionary: _pay(int(paid.get("coins", 0)))))
	if info.invited:
		card.add_child(Look.label(Words.t("p.rw.codeUsed"), 21, Color.WHITE, false))
		return
	var field := _field(Words.t("p.rw.enterCode"), "", 16)
	card.add_child(field)
	card.add_child(Look.button(Words.t("p.rw.enterCode"), Look.STEEL, 24, func() -> void:
		var answer: Dictionary = await main.cloud.claim_invite(field.text.strip_edges().to_upper())
		if answer.status == 200 and answer.data is Dictionary: _pay(int(answer.data.get("coins", 0)))
		else: toast(str(answer.data) if answer.data is String and answer.data != "" else Words.t("p.rw.offline"))))


func _pay(coins: int) -> void:
	Save.earn(coins)
	Save.write()
	_got(coins)


func _field(hint: String, text: String, most: int) -> LineEdit:
	var f := LineEdit.new()
	f.text = text
	f.placeholder_text = hint
	f.max_length = most
	f.alignment = HORIZONTAL_ALIGNMENT_CENTER
	f.custom_minimum_size.y = 66
	f.add_theme_font_override("font", Look.body())
	f.add_theme_font_size_override("font_size", 28)
	f.add_theme_stylebox_override("normal", Look.box(Color("08264a"), 20, 4, Color("d79a2c")))
	return f


func ranks() -> void:
	var list := _page("ranks", Words.t("p.lb.title"))
	var note := Look.label(Words.t("p.lb.connecting"), 24, Color("bfe4ff"))
	list.add_child(note)
	list.add_child(Look.label(Words.t("m.best.score", { n = Look.number(Save.data.best) }), 28, Look.GOLD))
	var card := Look.card(list)
	card.get_parent().hide() # nothing to show before the answer
	var top: Variant = await main.cloud.top()
	if not is_instance_valid(card): return
	card.get_parent().show()
	var live: bool = top is Array and not top.is_empty()
	note.text = Words.t("p.lb.live" if live else "p.lb.offline")
	if live:
		_ranking(card, top)
		return
	if Save.data.runs.is_empty():
		card.add_child(Look.label(Words.t("p.lb.noRuns"), 28))
		card.add_child(Look.label(Words.t("p.lb.noRunsHint"), 22, Color.WHITE, false))
	else: _ranking(card, Save.data.runs)


func _ranking(card: Node, rows: Array) -> void:
	for i in rows.size():
		var r: Dictionary = rows[i]
		var line := Look.row(card)
		var place := Look.label(str(i + 1), 30, [Look.GOLD, Color("d8e4f0"), Color("d08a4a")][i] if i < 3 else Color.WHITE)
		place.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		place.custom_minimum_size.x = 54
		line.add_child(place)
		var who := Look.label(str(r.get("name", "")) if r.get("name") else Words.t("p.defaultName"), 25, Color.WHITE, false)
		who.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		line.add_child(who)
		var stage := int(r.get("stageReached", r.get("stage", 0)))
		if stage > 0: line.add_child(Look.label(Words.t("p.lb.stageN", { n = stage }), 19, Color("bfe4ff"), false))
		line.add_child(Look.label(Look.number(int(r.score)), 26, Look.GOLD))


func settings() -> void:
	var list := _page("settings", Words.t("p.set.title"))
	_setting(list, "p.set.yourName", Save.data.name if Save.data.name else Words.t("p.defaultName"), Words.t("p.set.edit"), welcome.bind(true))
	_languages(Look.card(list), settings)
	_setting(list, "p.set.sound", Words.t("p.set.soundOff" if Save.data.muted else "p.set.soundOn"), "cross" if Save.data.muted else "check", func() -> void:
		Save.data.muted = not Save.data.muted
		AudioServer.set_bus_mute(0, Save.data.muted)
		Save.write()
		_again())
	_ads_card(list)
	_setting(list, "p.set.privacy", "gatewall.turtoo.app", Words.t("p.set.view"), OS.shell_open.bind("https://gatewall.turtoo.app/privacy"))
	_setting(list, "p.set.reset", Words.t("p.set.resetDesc"), "cross", func() -> void:
		if not _reset_armed:
			_reset_armed = true
			toast(Words.t("g.tapAgain") + "\n" + Words.t("g.tapAgainSub"))
			return
		Save.data.furthest = 0
		Save.data.stars = {}
		Save.data.chests = 0
		Save.write()
		_again()
		toast(Words.t("g.progressReset")))


func _setting(list: Node, key: String, info: String, action: String, pressed: Callable) -> void:
	var line := Look.row(Look.card(list))
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for text: Array in [[Words.t(key), 25, Look.GOLD, true], [info, 21, Color.WHITE, false]]:
		var l := Look.label(text[0], text[1], text[2], text[3])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		words.add_child(l)
	line.add_child(words)
	var sign: bool = action in ["check", "cross"]
	var b := Look.button("" if sign else action, Look.RED if action == "cross" else Look.GREEN if action == "check" else Look.STEEL, 24, pressed)
	if sign: Sign.put(b, action)
	b.size_flags_horizontal = Control.SIZE_SHRINK_END
	b.custom_minimum_size.x = 140
	line.add_child(b)


func _languages(card: Node, after: Callable) -> void:
	card.add_child(Look.plate(Words.t("c.lang.title")))
	var line := Look.row(card, 8)
	for code: String in Words.LANGS:
		var b := Look.button(Words.LANGS[code], Look.GREEN if code == Words.lang else Look.STEEL, 21, func() -> void:
			Save.data.lang = code
			Words.use(code)
			Look.forget_fonts()
			Save.write()
			after.call())
		b.add_theme_font_override("font", Look.any_language())
		line.add_child(b)


## First start: language and name. Later: only a new name.
func welcome(rename := false) -> void:
	var box := _window("welcome", Words.t("c.ob.renameTitle" if rename else "c.ob.title"), Look.RED, Color("8fdcff"), main.go.bind("settings") if rename else Callable())
	if not rename:
		box.add_child(Look.label(Words.t("c.ob.sub"), 25, Color.WHITE, false))
		_languages(box, welcome)
		box.add_child(Look.label(Words.t("c.ob.nameLabel"), 30))
	var field := _field(Words.t("c.ob.placeholder"), Save.data.name, 14)
	box.add_child(field)
	box.add_child(Look.label(Words.t("c.ob.hint"), 20, Color(1, 1, 1, 0.7), false))
	box.add_child(Look.button(Words.t("c.ob.save" if rename else "c.ob.start"), Look.GREEN, 36, func() -> void:
		Save.data.name = field.text.strip_edges() if field.text.strip_edges() else Words.t("p.defaultName")
		Save.write()
		main.cloud.sync()
		main.go("settings" if rename else "home")))
	if rename: box.add_child(Look.button(Words.t("c.ob.cancel"), Look.PANEL, 28, main.go.bind("settings")))


func _middle() -> VBoxContainer:
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.offset_left = 40
	box.offset_right = -40
	box.offset_top = 40 + _notch()
	box.offset_bottom = -40
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 16)
	_root.add_child(box)
	return box


# ------------------------------------------------------------------ cards over the battle

## A strong box with its title on a ribbon and turning light behind it. leave: what the cross does; none without it.
func _window(name_now: String, title: String, dye: Color, light := Color("ffd98a"), leave := Callable()) -> VBoxContainer:
	var root := _fresh("" if main.game else "dusk")
	page = name_now
	var rays := Shine.new(light)
	root.add_child(rays)
	rays.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var outer := _middle()
	outer.add_theme_constant_override("separation", -52)
	outer.offset_left = 26
	outer.offset_right = -26
	var ribbon := Ribbon.with(title, dye)
	outer.add_child(ribbon)
	var list := Look.card(outer, Color("174a7c"))
	list.add_theme_constant_override("separation", 16)
	var frame: Carved = list.get_parent().get_theme_stylebox("panel")
	frame.rim = 7.0
	frame.content_margin_top = 76
	if leave.is_valid():
		var cross := Look.button("", Look.RED, 30, leave)
		cross.name = "Sign_cross"
		cross.custom_minimum_size = Vector2(74, 74)
		cross.z_index = 2
		Sign.put(cross, "cross")
		ribbon.add_child(cross)
		cross.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		cross.offset_left = -72
		cross.offset_right = 6
		cross.offset_top = -30
		cross.offset_bottom = 48
	var fresh := page != _came_from
	if fresh: outer.modulate.a = 0.0
	(func() -> void: # a window too tall for the screen shrinks, a new one pops up
		for i in 2: await get_tree().process_frame # wrapped text knows its height only then
		if not is_instance_valid(outer): return
		var room := root.size.y - outer.position.y - 30.0
		var fit := minf(1.0, room / outer.get_combined_minimum_size().y)
		outer.pivot_offset = Vector2(outer.size.x * 0.5, 0.0 if fit < 1.0 else outer.size.y * 0.5)
		outer.scale = Vector2.ONE * fit
		if not fresh: return
		var t := outer.create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.tween_property(outer, "scale", Vector2.ONE * fit, 0.32).from(Vector2.ONE * fit * 0.8)
		t.tween_property(outer, "modulate:a", 1.0, 0.12)).call_deferred()
	return list


## "Score ........ 4,210" in a dark groove.
func _fact(list: Node, picture: String, text: String, color := Color.WHITE) -> Label:
	var box := PanelContainer.new()
	var groove := Look.carved(Color("0f3a68"), 16, 3.0)
	groove.shadow = false
	groove.set_content_margin_all(10)
	box.add_theme_stylebox_override("panel", groove)
	list.add_child(box)
	var line := Look.row(box, 10)
	if picture: line.add_child(Look.picture(Look.icon(picture), 44))
	var words := Look.label(text, 26, color)
	line.add_child(words)
	return words


## The number in a text runs up from one value to the other.
func _count(label: Label, key: String, from: int, to: int, values: Dictionary) -> void:
	var show := func(n: float) -> void: label.text = Words.t(key, values.merged({ n = Look.number(roundi(n)) }))
	show.call(from)
	label.create_tween().tween_method(show, float(from), float(to), 1.1).set_delay(0.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


## Three powers, dealt before a level starts.
func cards(hand: Array[String], picked: Callable) -> void:
	var run: Run = main.run
	var box := _window("cards", Words.t("g.cardVeteran" if run.veteran else "g.cardReward"), Color("d98a1a"), Color("ffd98a"), main.leave)
	box.add_child(Look.plate("%s · %s" % [Words.t("g.levelN", { n = run.level % 10 + 1 }), Words.t(Save.book.levels[run.level].name)]))
	box.add_child(Look.label(Words.t("g.veteranBoostSub", { n = run.grade + 1, lvl = run.level % 10 + 1 }) if run.veteran else Words.t("g.pickOne"), 26, Color.WHITE, false))
	for i in hand.size():
		var card := _power_card(hand[i], picked)
		card.name = "Card_%d" % i
		box.add_child(card)
		card.modulate.a = 0.0 # dealt one after the other
		var t := card.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.tween_interval(0.12 * i)
		t.tween_callback(func() -> void: card.pivot_offset = card.size * 0.5)
		t.tween_property(card, "modulate:a", 1.0, 0.12)
		t.parallel().tween_property(card, "scale", Vector2.ONE, 0.35).from(Vector2(0.7, 0.7))
	if Save.data.tips.is_empty(): box.add_child(Look.label("▲ " + Words.t("tu.pick"), 28, Look.GOLD))


func _power_card(key: String, picked: Callable) -> Button:
	var run: Run = main.run
	var name_key := "g.up." + key
	var amount: int = { rapid = 20, power = 28, treasure = 15 }.get(key, 0)
	var most: int = Powers.CARDS[key][0]
	var color: Color = Powers.CARDS[key][2]
	var b := Look.button("", Look.PANEL, 28, picked.bind(key))
	b.custom_minimum_size.y = 200 if Words.right_to_left() else 164 # Arabic lines are taller
	for state: String in ["normal", "hover", "pressed"]:
		var s := b.get_theme_stylebox(state) as Carved
		s.rim = 6.0
		s.border_color = color
		s.gloss = 0.12
		s.studs = true
	var line := HBoxContainer.new()
	line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	line.offset_left = 22
	line.offset_right = -22
	line.offset_bottom = -8
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_theme_constant_override("separation", 20)
	b.add_child(line)
	var glyph := PowerGlyph.new()
	glyph.key = key
	glyph.color = color
	line.add_child(glyph)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.add_theme_constant_override("separation", 2)
	line.add_child(words)
	var pips := "" if most > 9 else "●".repeat(run.has(key) + 1) + "○".repeat(most - run.has(key) - 1)
	for text: Array in [[Words.t(name_key), 34, Color.WHITE, true], [Words.t(name_key + ".d", { n = amount }), 23, Color("d6eaff"), false], [pips, 20, color, false]]:
		if text[0] == "": continue
		var l := Look.label(text[0], text[1], text[2], text[3])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		words.add_child(l)
	if run.has(key) == 0 and most < 9:
		var fresh := Look.label(Words.t("g.cardNew"), 21, Look.GOLD)
		fresh.autowrap_mode = TextServer.AUTOWRAP_OFF
		b.add_child(fresh)
		fresh.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 18)
		fresh.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	return b


func pause() -> void:
	var box := _window("pause", Words.t("m.pause.title"), Look.STEEL, Color("8fdcff"), main.resume)
	box.add_child(Look.label(Words.t("m.pause.sub"), 24, Color.WHITE, false))
	box.add_child(Look.button(Words.t("n.resume"), Look.GREEN, 42, main.resume))
	box.add_child(Look.button("♪ " + Words.t("p.set.soundOff" if Save.data.muted else "p.set.soundOn"), Look.STEEL, 26, func() -> void:
		Save.data.muted = not Save.data.muted
		AudioServer.set_bus_mute(0, Save.data.muted)
		pause()))
	box.add_child(Look.button(Words.t("m.exit"), Look.RED, 32, main.leave))


func level_clear(stars: int, coins: int, seconds: int, next: Callable) -> void:
	var run: Run = main.run
	var box := _window("clear", Words.t("m.lc.stage", { n = run.level / 10 + 1 }) if run.level % 10 == 9 else Words.t("m.lc.level", { n = run.level % 10 + 1 }), Color("2f9e44"))
	var sky := StarRow.new()
	sky.won = stars
	sky.landed.connect(func(i: int) -> void: main.sound("ding_%d" % (i + 1)))
	box.add_child(sky)
	var cheer := Look.label(Words.t("m.lc.cheer%d" % [3, 1, 2][stars - 1]), 46, Look.GOLD)
	box.add_child(cheer)
	var t := cheer.create_tween()
	t.tween_property(cheer, "modulate:a", 1.0, 0.2).from(0.0).set_delay(StarRow.FIRST + StarRow.EACH * stars)
	var rain := Confetti.new(24 + 28 * stars)
	add_child(rain) # over the window; it goes with the page
	box.tree_exiting.connect(rain.queue_free)
	if stars == 3: box.add_child(Look.label(Words.t("st3.perfect"), 30, Color("9affb0")))
	else:
		if stars < 2: box.add_child(Look.label(Words.t("n.need2march" if Save.marches(run.level) else "st3.need2"), 23, Color("bfe4ff"), false))
		var par := Save.par(run.level)
		box.add_child(Look.label("%s  (%d:%02d)" % [Words.t("st3.need3", { t = "%d:%02d" % [par / 60, par % 60] }), seconds / 60, seconds % 60], 23, Color("bfe4ff"), false))
	_count(_fact(box, "crown", ""), "m.lc.score", 0, run.score, {})
	_count(_fact(box, "coins", "", Look.GOLD), "m.lc.coins", Save.data.coins - coins, Save.data.coins, { b = coins })
	if run.level < 119 and run.challenge.is_empty(): box.add_child(Look.label(Words.t("m.lc.next", { name = Words.t(Save.book.levels[run.level + 1].name) }), 23, Color.WHITE, false))
	box.add_child(Look.button(Words.t("n.continue"), Look.GREEN, 44, next))
	if run.challenge.is_empty(): box.add_child(Look.button(Words.t("m.go.home"), Look.PANEL, 28, main.leave))


func gate_down() -> void:
	var run: Run = main.run
	var box := _window("down", Words.t("m.go.title"), Color("b3262c"), Color("ff8a6a"))
	_fact(box, "crown", Words.t("m.lc.score", { n = Look.number(run.score) }))
	var cost := run.revive_cost()
	var video := run.video_revives < int(Save.book.economy.adRevives)
	if cost > 0 or video:
		var second := Look.card(box, Color("2a78bd"))
		second.add_child(Look.plate(Words.t("m.go.second")))
		if video:
			var v := Look.button("▶ " + Words.t("m.go.free" if Market.ready() else "m.go.noVideoNow"), Look.GREEN, 32, func() -> void: if Market.video(): main.revive(0))
			v.disabled = not Market.ready()
			second.add_child(v)
		if cost > 0:
			var rich: bool = Save.data.coins >= cost
			var b := Look.button("%s  %s" % [Words.t("m.go.useCoins" if rich else "m.go.getCoins"), Look.number(cost)], Color("f5a623"), 30, func() -> void:
				if rich: main.revive(cost)
				else: main.go("shop"))
			b.icon = Look.icon("coin")
			b.add_theme_constant_override("icon_max_width", 40)
			second.add_child(b)
			second.add_child(Look.label(Words.t("m.go.coins", { n = Look.number(Save.data.coins) }), 20, Color.WHITE, false))
	if run.challenge.is_empty(): box.add_child(Look.button(Words.t("m.go.retry"), Look.STEEL, 34, main.retry))
	else: box.add_child(Look.button(Words.t("dc.done"), Look.STEEL, 34, main.end_challenge.bind(false)))
	if run.challenge.is_empty():
		var line := Look.row(box)
		line.add_child(Look.button(Words.t("p.armory.title"), Look.PANEL, 27, main.leave.bind("armory")))
		line.add_child(Look.button(Words.t("m.go.home"), Look.PANEL, 27, main.leave))
		var tip := "power" if Save.level_of("hero", "power") < 3 else "haste" if Save.level_of("hero", "fireRate") < 3 else "wall" if main.game.helpers.walls.is_empty() and main.game.helpers.guns.is_empty() else "ward" if run.angels == 0 else "bomb"
		box.add_child(Look.label(Words.t("g.tip." + tip), 23, Color("bfe4ff"), false))


func challenge_result(won: bool, result: Dictionary) -> void:
	var run: Run = main.run
	var box := _window("challenge_result", Words.t("dc.res.clear" if won else "dc.res.fallen"), Color("2f9e44") if won else Color("b3262c"))
	box.add_child(Look.label("%s\n%s" % [Words.t("dc.res.score"), Look.number(run.score)], 44))
	box.add_child(Look.label(Words.t("dc.res.levels", { i = run.challenge.step + int(won), n = run.challenge.levels.size() }), 26, Color.WHITE, false))
	if result.better: box.add_child(Look.label(Words.t("dc.res.newBest"), 30, Color("9affb0")))
	if result.coins > 0: box.add_child(Look.label("%s  +%d" % [Words.t("dc.res.first" if result.first else "dc.res.beat"), result.coins], 28, Look.GOLD))
	else: box.add_child(Look.label(Words.t("dc.res.noReward", { n = Look.number(result.best), c = int(Save.book.economy.challenge.beatBest) }), 22, Color.WHITE, false))
	box.add_child(Look.button(Words.t("dc.again"), Look.GREEN, 36, main.start_challenge))
	box.add_child(Look.button(Words.t("dc.done"), Look.STEEL, 32, main.leave.bind("challenge")))


func victory() -> void:
	var run: Run = main.run
	var box := _window("victory", Words.t("m.vic.title"), Color("d98a1a"))
	box.add_child(Look.picture(Look.icon("crown"), 190))
	for line: String in [Words.t("m.vic.all", { n = 12 }), Words.t("m.vic.final", { n = Look.number(run.score) }), Words.t("m.vic.kills", { n = run.kills }), Words.t("m.vic.combo", { n = run.best_chain })]: box.add_child(Look.label(line, 30))
	box.add_child(Look.button(Words.t("m.go.home"), Look.GREEN, 38, main.leave))
