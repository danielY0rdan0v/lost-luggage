class_name PlayerInput
extends RefCounted
## One player's intent for a physics tick. A Player only ever reads this, never
## the keyboard directly, so the same Player code can be driven by local input,
## a remote peer's packets, or a bot.

var move := Vector2.ZERO
## One-shot buttons. They stay true until the Player consumes them.
var jump := false
var grab := false
var throw := false


func consume_edges() -> void:
	jump = false
	grab = false
	throw = false


func to_dict() -> Dictionary:
	return {"m": move, "j": jump, "g": grab, "t": throw}


func apply_dict(d: Dictionary) -> void:
	move = d.get("m", Vector2.ZERO)
	jump = jump or bool(d.get("j", false))
	grab = grab or bool(d.get("g", false))
	throw = throw or bool(d.get("t", false))
