class_name Destinations
extends RefCounted
## Airports bags can be tagged for. Index into LIST is the "destination id".
## The first BASE_COUNT are open from day one; the rest are unlocked by expanding.

const LIST: Array[Dictionary] = [
	{"code": "LHR", "city": "London", "flight": "LH 903", "color": Color(0.85, 0.15, 0.12)},
	{"code": "JFK", "city": "New York", "flight": "UA 61", "color": Color(0.15, 0.4, 0.9)},
	{"code": "NRT", "city": "Tokyo", "flight": "NH 204", "color": Color(0.95, 0.75, 0.1)},
	{"code": "CDG", "city": "Paris", "flight": "AF 1381", "color": Color(0.55, 0.25, 0.75)},
]
const BASE_COUNT := 3
const UNCLAIMED := -1


static func count() -> int:
	return LIST.size()


static func code(id: int) -> String:
	return "???" if id < 0 or id >= LIST.size() else String(LIST[id]["code"])


static func city(id: int) -> String:
	return "Unclaimed" if id < 0 or id >= LIST.size() else String(LIST[id]["city"])


static func flight(id: int) -> String:
	return "" if id < 0 or id >= LIST.size() else String(LIST[id]["flight"])


static func color(id: int) -> Color:
	return Color(0.55, 0.56, 0.58) if id < 0 or id >= LIST.size() else LIST[id]["color"]
