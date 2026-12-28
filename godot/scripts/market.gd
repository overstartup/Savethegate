class_name Market
## Videos and purchases. Test builds pretend. shortcut: the phone's ad and billing plugins are not built in yet,
## so a store build shows "no video" and sells nothing; add them here before the release.

static func ready() -> bool:
	return OS.is_debug_build()


## True once the player has watched the whole video.
static func video() -> bool:
	return ready()


## Between levels. Never for players who bought "remove ads".
static func break_ad() -> void:
	pass


## True once paid.
static func buy(_product: String) -> bool:
	return ready()
