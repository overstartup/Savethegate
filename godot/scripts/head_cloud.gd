class_name HeadCloud
extends Control
## A bank of mist under the logo and one over the tabs: islands sink into it when the map is scrolled.


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE


func _draw() -> void:
	for i in 9:
		var x := size.x * i / 8.0
		SkyBack.glow(self, Vector2(x, 238 + 10 * sin(i * 2.1)), Vector2(130, 40), Color(0.10, 0.44, 0.76, 0.95))
		SkyBack.glow(self, Vector2(x + 40, 262 + 10 * sin(i * 1.3)), Vector2(110, 30), Color(0.80, 0.93, 1.0, 0.7))
		SkyBack.glow(self, Vector2(x, size.y - 104 + 10 * sin(i * 1.7)), Vector2(130, 60), Color(0.93, 0.97, 1.0, 0.95))
