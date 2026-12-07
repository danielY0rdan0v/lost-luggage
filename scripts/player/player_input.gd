class_name PlayerInput
extends RefCounted
## One player's intent for a physics tick. The Player only reads this, never
## the keyboard, so it can also be driven by tests, a replay or the network.

var move := Vector2.ZERO
## Mouse/stick look since the last tick, in radians (x = yaw, y = pitch).
var look := Vector2.ZERO
var sprint := false
## One-shot buttons. They stay true until the Player consumes them.
var jump := false
var interact := false
var throw := false


func consume_edges() -> void:
	jump = false
	interact = false
	throw = false
	look = Vector2.ZERO
