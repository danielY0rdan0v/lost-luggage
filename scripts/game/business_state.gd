class_name BusinessState
extends Node
## The baggage business: money, days, reputation, upgrades and staff.
## Rules only: no input, no nodes in the world. The world reports events
## (a bag was sorted, a bag went unclaimed) and this decides what they pay.

signal changed
signal phase_changed(phase: Phase)
signal money_popup(amount: int, text: String)
signal toast(text: String, good: bool)

enum Phase { TITLE, PREP, WORKDAY, REPORT, BANKRUPT }

const DAY_START_HOUR := 6.0
const DAY_HOURS := 14.0 # 06:00 to 20:00

## Real seconds one workday lasts.
@export var day_length_sec := 300.0

var phase: Phase = Phase.TITLE
var day := 1
var money := Catalog.START_MONEY
var reputation := 50.0
var owned: Array[String] = []
var porters := 0
var elapsed := 0.0
var today := {}
var last_report := {}


func reset_new_game() -> void:
	day = 1
	money = Catalog.START_MONEY
	reputation = 50.0
	owned.clear()
	porters = 0
	elapsed = 0.0
	_reset_today()
	_set_phase(Phase.PREP)


func _reset_today() -> void:
	today = {"sorted": 0, "income": 0, "fees": 0, "wrong": 0, "unclaimed": 0, "damaged": 0, "by_staff": 0, "delivered": 0}


# ------------------------------------------------------------------ queries

func has(id: String) -> bool:
	return owned.has(id)


func destination_count() -> int:
	return Destinations.BASE_COUNT + (1 if has("expansion") else 0)


func porter_cap() -> int:
	return Catalog.PORTER_CAP_EXPANDED if has("expansion") else Catalog.PORTER_CAP


func belt_count() -> int:
	return 2 if has("expansion") else 1


func progress() -> float:
	return clampf(elapsed / day_length_sec, 0.0, 1.0)


func clock_text() -> String:
	var hours := DAY_START_HOUR + progress() * DAY_HOURS
	return "%02d:%02d" % [int(hours), int((hours - floorf(hours)) * 60.0)]


## Bags per real second the airlines send right now.
func bag_rate() -> float:
	var base := 1.0 / 7.0
	var rep_mult := lerpf(0.7, 1.5, reputation / 100.0)
	var motor := 1.3 if has("motor") else 1.0
	var belts := 1.6 if has("expansion") else 1.0
	var ramp := lerpf(0.8, 1.2, progress())
	return base * rep_mult * motor * belts * ramp


func pay_for(kind: String) -> int:
	var pay: float = Catalog.BAG_PAY.get(kind, 6)
	if has("marketing"):
		pay *= 1.25
	return int(round(pay))


func daily_wages() -> int:
	return porters * Catalog.PORTER_WAGE


# ------------------------------------------------------------------ day flow

func start_day() -> void:
	if phase != Phase.PREP:
		return
	elapsed = 0.0
	_reset_today()
	_set_phase(Phase.WORKDAY)
	toast.emit("Day %d. The belts are running." % day, true)


func _process(delta: float) -> void:
	if phase != Phase.WORKDAY:
		return
	elapsed += delta
	if elapsed >= day_length_sec:
		end_day()
	changed.emit()


func end_day() -> void:
	if phase != Phase.WORKDAY:
		return
	elapsed = day_length_sec
	var rent := Catalog.RENT_PER_DAY
	var wages := daily_wages()
	money -= rent + wages
	last_report = today.duplicate()
	last_report["day"] = day
	last_report["rent"] = rent
	last_report["wages"] = wages
	last_report["net"] = int(today["income"]) - int(today["fees"]) - rent - wages
	last_report["money"] = money
	if money < 0:
		_set_phase(Phase.BANKRUPT)
	else:
		_set_phase(Phase.REPORT)


func next_day() -> void:
	if phase != Phase.REPORT:
		return
	day += 1
	_set_phase(Phase.PREP)


# ------------------------------------------------------------------ events from the world

func bag_sorted(kind: String, by_staff: bool) -> void:
	if phase != Phase.WORKDAY:
		return
	var pay := pay_for(kind)
	money += pay
	today["sorted"] += 1
	today["income"] += pay
	if by_staff:
		today["by_staff"] += 1
	reputation = minf(100.0, reputation + 0.4)
	money_popup.emit(pay, "")
	changed.emit()


func bag_wrong(code: String) -> void:
	if phase != Phase.WORKDAY:
		return
	money -= Catalog.WRONG_CONTAINER_FEE
	today["fees"] += Catalog.WRONG_CONTAINER_FEE
	today["wrong"] += 1
	reputation = maxf(0.0, reputation - 3.0)
	money_popup.emit(-Catalog.WRONG_CONTAINER_FEE, "Wrong belt!")
	toast.emit("Wrong belt! That bag is for %s. It got kicked back off." % code, false)
	changed.emit()


## A sorted bag reached its carousel in the arrivals hall.
func bag_delivered() -> void:
	if phase != Phase.WORKDAY:
		return
	today["delivered"] = int(today.get("delivered", 0)) + 1
	changed.emit()


func bag_unclaimed() -> void:
	if phase != Phase.WORKDAY:
		return
	today["unclaimed"] += 1
	reputation = maxf(0.0, reputation - 1.5)
	toast.emit("A bag missed its flight.", false)
	changed.emit()


func bag_damaged() -> void:
	if phase != Phase.WORKDAY:
		return
	money -= Catalog.DAMAGED_FEE
	today["fees"] += Catalog.DAMAGED_FEE
	today["damaged"] += 1
	reputation = maxf(0.0, reputation - 2.0)
	money_popup.emit(-Catalog.DAMAGED_FEE, "Fragile!")
	toast.emit("Something broke inside that box. Don't throw fragile bags!", false)
	changed.emit()


# ------------------------------------------------------------------ shop

func can_buy(id: String) -> bool:
	var u := Catalog.upgrade(id)
	return not u.is_empty() and not has(id) and money >= int(u["price"])


func buy(id: String) -> bool:
	if not can_buy(id):
		return false
	money -= int(Catalog.upgrade(id)["price"])
	owned.append(id)
	toast.emit("Bought: %s" % Catalog.upgrade(id)["name"], true)
	changed.emit()
	return true


func can_hire() -> bool:
	return porters < porter_cap() and money >= Catalog.PORTER_HIRE_FEE


func hire_porter() -> bool:
	if not can_hire():
		return false
	money -= Catalog.PORTER_HIRE_FEE
	porters += 1
	toast.emit("Hired a porter. Wage: $%d per day." % Catalog.PORTER_WAGE, true)
	changed.emit()
	return true


func fire_porter() -> bool:
	if porters <= 0:
		return false
	porters -= 1
	changed.emit()
	return true


# ------------------------------------------------------------------ save data

func to_dict() -> Dictionary:
	return {"version": 1, "day": day, "money": money, "reputation": reputation, "owned": owned.duplicate(), "porters": porters}


func from_dict(d: Dictionary) -> void:
	day = int(d.get("day", 1))
	money = int(d.get("money", Catalog.START_MONEY))
	reputation = float(d.get("reputation", 50.0))
	owned.clear()
	for id in d.get("owned", []):
		owned.append(String(id))
	porters = int(d.get("porters", 0))
	elapsed = 0.0
	_reset_today()
	_set_phase(Phase.PREP)


func _set_phase(p: Phase) -> void:
	phase = p
	phase_changed.emit(p)
	changed.emit()
