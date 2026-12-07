class_name GameState
extends Node
## Authoritative rules for one night shift: clock, quota, strikes, win/lose.
##
## Nothing in here reads input or touches nodes in the world. Gameplay code
## reports events (a bag was sorted, a mistake happened) and this node decides
## what they mean. For online co-op, only the host will run these rules and
## the result gets replicated to clients.

signal changed
signal phase_changed(phase: Phase)
signal event_message(text: String, good: bool)

enum Phase { BRIEFING, SHIFT, WON, LOST }

const START_HOUR := 22.0 # 10 PM
const SHIFT_HOURS := 8.0 # until 6 AM

## Real seconds one night lasts.
@export var night_length_sec := 240.0
## Bags that must be sorted correctly by 6 AM.
@export var quota := 15
## Mistakes allowed before you're fired.
@export var max_strikes := 6

var phase: Phase = Phase.BRIEFING
var elapsed := 0.0
var sorted_count := 0
var strikes := 0
var end_reason := ""


func start_shift() -> void:
	elapsed = 0.0
	sorted_count = 0
	strikes = 0
	end_reason = ""
	_set_phase(Phase.SHIFT)
	event_message.emit("Shift started. Sort %d bags by 6:00 AM." % quota, true)


func is_running() -> bool:
	return phase == Phase.SHIFT


func _process(delta: float) -> void:
	if phase != Phase.SHIFT:
		return
	elapsed += delta
	if elapsed >= night_length_sec:
		elapsed = night_length_sec
		if sorted_count >= quota:
			end_reason = "You survived the night. %d bags sorted." % sorted_count
			_set_phase(Phase.WON)
		else:
			end_reason = "Morning came and only %d of %d bags were sorted." % [sorted_count, quota]
			_set_phase(Phase.LOST)
	changed.emit()


## 0 at 10 PM, 1 at 6 AM.
func progress() -> float:
	return clampf(elapsed / night_length_sec, 0.0, 1.0)


func clock_text() -> String:
	var hours := START_HOUR + progress() * SHIFT_HOURS
	var h := int(hours) % 24
	var m := int((hours - floorf(hours)) * 60.0)
	var suffix := "AM" if h < 12 else "PM"
	var h12 := h % 12
	if h12 == 0:
		h12 = 12
	return "%d:%02d %s" % [h12, m, suffix]


func register_sorted(dest_code: String) -> void:
	if phase != Phase.SHIFT:
		return
	sorted_count += 1
	if sorted_count == quota:
		event_message.emit("Quota met! Hang on until 6:00 AM.", true)
	else:
		event_message.emit("%s bag sorted!" % dest_code, true)
	changed.emit()


func register_strike(reason: String) -> void:
	if phase != Phase.SHIFT:
		return
	strikes += 1
	event_message.emit("%s  (strike %d/%d)" % [reason, strikes, max_strikes], false)
	if strikes >= max_strikes:
		end_reason = "Too many mistakes. You're fired!"
		_set_phase(Phase.LOST)
	changed.emit()


func _set_phase(p: Phase) -> void:
	phase = p
	phase_changed.emit(p)
	changed.emit()
