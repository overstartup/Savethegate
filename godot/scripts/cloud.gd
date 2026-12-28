class_name Cloud
extends Node
## Talks to the GateWall server. Every call answers null when there is no connection: the game never waits for it.

## shortcut: a game started from the editor talks to a server on this computer, so tests never reach the real players.
var base := "http://localhost:5041" if OS.is_debug_build() else "https://gatewall.turtoo.app"


## status 0: no connection. data: what the server said, read from JSON when it is JSON.
func ask(path: String, body: Variant = null, method := HTTPClient.METHOD_POST) -> Dictionary:
	var http := HTTPRequest.new()
	http.timeout = 6.0
	add_child(http)
	var error := http.request(base + path, ["Content-Type: application/json"], HTTPClient.METHOD_GET if body == null else method, "" if body == null else JSON.stringify(body))
	if error != OK:
		http.queue_free()
		return { status = 0, data = null }
	var answer: Array = await http.request_completed
	http.queue_free()
	if answer[0] != HTTPRequest.RESULT_SUCCESS: return { status = 0, data = null }
	var text: String = answer[3].get_string_from_utf8()
	var json := JSON.new()
	return { status = answer[1], data = json.data if json.parse(text) == OK else text }


func _data(path: String, body: Variant = null, method := HTTPClient.METHOD_POST) -> Variant:
	var answer := await ask(path, body, method)
	return answer.data if answer.status == 200 or answer.status == 201 else null


## The same phone is always the same player, also after a new install.
static func device() -> String:
	if OS.has_feature("mobile") and OS.get_unique_id() != "": return OS.get_unique_id()
	if Save.data.device == "":
		Save.data.device = "dev-" + Crypto.new().generate_random_bytes(12).hex_encode()
		Save.write()
	return Save.data.device


func sync() -> void:
	if Save.data.name == "": return
	if Save.data.player_id == 0:
		var me: Variant = await _data("/api/players/register", { deviceId = device(), name = Save.data.name, email = null })
		if not me is Dictionary or not me.has("id"): return
		Save.data.player_id = int(me.id)
		if me.get("recoveryCode"): Save.data.recovery = me.recoveryCode
		Save.write()
	_data("/api/players/%d/sync" % Save.data.player_id, { deviceId = device(), name = Save.data.name, coins = Save.data.coins, powerLevel = Save.level_of("hero", "power"),
		speedLevel = Save.level_of("hero", "speed"), fireRateLevel = Save.level_of("hero", "fireRate"), currentStage = Save.data.furthest / 10 + 1 }, HTTPClient.METHOD_PUT)


func score(points: int, stage: int) -> void:
	if Save.data.player_id > 0: _data("/api/scores", { playerId = Save.data.player_id, deviceId = device(), score = points, stageReached = stage })


func challenge_score(day: String, points: int) -> void:
	if Save.data.player_id > 0: await _data("/api/challenge/score", { playerId = Save.data.player_id, deviceId = device(), day = day, score = points })


func top() -> Variant:
	return await _data("/api/leaderboard/top?count=20")


func challenge_top(day: String) -> Variant:
	return await _data("/api/challenge/top?day=%s&count=20" % day)


func invites() -> Variant:
	return null if Save.data.player_id == 0 else await _data("/api/invite/%d" % Save.data.player_id)


func claim_invite(code: String) -> Dictionary:
	return await ask("/api/invite/claim", { playerId = Save.data.player_id, deviceId = device(), code = code })


func collect_invites() -> Variant:
	return await _data("/api/invite/collect", { playerId = Save.data.player_id, deviceId = device() })
