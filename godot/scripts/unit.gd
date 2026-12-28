class_name Unit
extends RefCounted
## One fighter's numbers. Its body is a Figure or a Slime.

var body: Node3D
var kind := ""
var pos := Vector3.ZERO
var speed_now := Vector3.ZERO
var facing := 0.0
var hp := 1.0
var hp_max := 1.0
var speed := 4.0
var radius := 0.45
var reach := 1.6
var damage := 8.0
var rest := 1.4       ## seconds between attacks
var windup := 0.45    ## seconds until the blow lands: time to step away
var strike_at := 0.42 ## the second of the attack animation at which it lands
var shoots := false   ## only from afar, never with its body
var cooldown := 0.0
var winding := 0.0    ## > 0 while an attack is on its way
var awake := false
var frozen := 0.0
var slowed := 0.0
var dead := 0.0       ## seconds since it fell
var knock := Vector3.ZERO
var charge := 0.0
var heavy := false    ## its blows are marked on the ground first
var small := false    ## half of a big jelly
var elite := false
var boss := ""        ## captain, warlord or final
var bladed := 0.0     ## orbit blades may cut it again after this time
var volley := 0.0     ## seconds until it fires again
var fires := 0.0      ## seconds between two shots, 0: it does not shoot
var loading := false  ## a shot is on its way
var lane := 0.0       ## where in the lane it walks down
var sway := 0.0       ## how far it is in its swing from side to side; a flock shares it
var turns := 0
var bold := true      ## its turn to attack; the others wait around the hero or go for the gate
var side := 0.0       ## the angle from which it comes at the hero
var nimble := 0.0     ## seconds until it can step aside again
var rush := 0.0       ## > 0 while it storms ahead
var rush_wait := 3.0  ## seconds until it may storm again
var storming := false ## the attack on its way is a storm, not a blow
var anchor := 0.0     ## where a ship or boss stays
var help := 0.0       ## seconds until the angry boss calls for more
var rise := 0.0       ## how deep under water it still is
var surfaced := false
var crew: Array = []  ## who is still aboard a raider's ship
var leap := 0.0       ## 1..0 while it jumps from the ship into the shallows
var leap_from := Vector3.ZERO
var leap_to := Vector3.ZERO
var wake: MeshInstance3D ## the foam around it
var camp: Array[Unit] = [] ## everyone who must fall before the camp is cleared
