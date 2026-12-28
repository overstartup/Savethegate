class_name Bot
extends Node
## Plays a level by itself, takes pictures, measures sliding feet and speed. Only started with --bot.

var game: Game
var folder := ""
var _time := 0.0
var _next := 1.0
var _count := 0
var _buy := 6.0
var _bought := 0
var rich := false ## buys one helper after the other
var _feet := {}
var _slides: Array[float] = []
var _frames := 0
var _start := Time.get_ticks_msec()


func _ready() -> void:
	game.finished.connect(func(won: bool) -> void:
		_slides.sort()
		print("RESULT won=%s score=%d time=%.0fs hp=%.0f hearts=%d fps=%.0f foot_slide_median=%.2fm/s of %.1f" % [won, game.run.score, _time, game.hero.hp, game.run.hearts, _frames * 1000.0 / (Time.get_ticks_msec() - _start), _slides[_slides.size() / 2] if _slides.size() else -1.0, game.hero.speed])
		get_tree().quit())
	if folder: DirAccess.make_dir_recursive_absolute(folder)


func _process(delta: float) -> void:
	_time += delta
	_frames += 1
	var hero := game.hero
	var foe := game.nearest(hero.pos, hero.reach * 0.8)
	var way := Vector3(game.center(hero.pos.z - 3.0) - hero.pos.x, 0, -3.0) if game.mode == Game.Mode.MARCH else Vector3(0, 0, -5.0) - hero.pos
	if foe:
		var to := foe.pos - hero.pos
		way = Vector3(sin(_time * 0.9) * 3.0 + game.center(hero.pos.z) - hero.pos.x, 0, 0.0 if game.mode == Game.Mode.MARCH else -5.0 - hero.pos.z)
		if game.shots_near(hero.pos, 2.6) > 0: way = Vector3(signf(sin(_time * 0.6) + 0.01) * 3.0, 0, 0)
		if to.length() < 3.5: way = -to + to.cross(Vector3.UP) * 0.7
		if game.special_left <= 0.0: game.special()
	if game.helpers.hold: # a wall or gun in the hand: put it before the hero and go on
		if game.helpers.placing.is_empty(): game.helpers.hold = false
		else: game.helpers.drop()
	elif game.message_time < 1.0 and _time > _buy:
		_buy = _time + 4.0
		var hint := game.helpers.hint()
		if hint == "" and rich: hint = Helpers.KINDS[_bought % 5]
		if hint and Save.data.coins >= Helpers.price(hint):
			_bought += 1
			game.helpers.buy(hint)
	game.stick = Vector2(way.x, way.z).normalized() if way.length() > 0.3 else Vector2.ZERO
	_measure(delta)
	if folder and _time > _next:
		_next += 2.0
		_count += 1
		get_viewport().get_texture().get_image().save_jpg("%s/%02d.jpg" % [folder, _count])
	if _time > 400.0:
		print("RESULT timeout")
		get_tree().quit()


## Ground speed of the foot that carries him while he runs steadily: 0 would be perfectly planted.
func _measure(delta: float) -> void:
	var gait: Gait = game.hero.body._gait
	if not gait: return
	var now := { l = gait.feet[0], r = gait.feet[1] }
	var duty := Gait.duty_of(gait.speed)
	var low := "l" if gait.phase > 0.08 and gait.phase < duty else "r" if gait.phase > 0.58 and gait.phase < 0.5 + duty else ""
	if _feet and low and gait.influence == 1.0 and game.hero.speed_now.length() > 5.5:
		var moved: Vector3 = now[low] - _feet[low]
		moved.y = 0.0
		_slides.append(moved.length() / delta)
	_feet = now
