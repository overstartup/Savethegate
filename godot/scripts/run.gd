class_name Run
extends RefCounted
## What the player carries from level to level until the run ends.

const MAX_HEARTS := 5

var level := 0
var hero := 0
var hearts := MAX_HEARTS
var score := 0
var kills := 0
var best_chain := 0
var cards := {} ## power card -> how often taken
var xp := 0.0   ## gems in the bar; a full bar sends a gift
var grade := 0  ## cards taken: enemies grow with them
var veteran := false ## the cards now shown are the gift for starting late
var angels := 0
var revives := 0
var video_revives := 0
var challenge := {} ## day, twist, levels, step: only in the Daily Challenge


func has(card: String) -> int:
	return cards.get(card, 0)


## Gems for one gift.
func need() -> float:
	return INF if twist() == "nolvl" else 34.0 + 4.0 * (level % 10)


func twist() -> String:
	return challenge.get("twist", "")


## The next revive's price in coins; 0 when none are left.
func revive_cost() -> int:
	var r: Dictionary = Save.book.economy.revive
	if revives >= int(r.max): return 0
	return int(roundf((r.base + r.perStage * (level / 10)) * pow(r.growth, revives) / 5.0) * 5.0)


func take(card: String) -> void:
	grade += 1
	cards[card] = has(card) + 1
	if card == "treasure": Save.earn(15)


## A player who starts at a later level gets the cards he would have by then; the last one he chooses himself.
func catch_up(rng: RandomNumberGenerator) -> void:
	for i in mini(level, 15): take(Powers.deal(self, rng)[0])
	veteran = level > 0
