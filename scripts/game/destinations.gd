class_name Destinations
extends RefCounted
## The airports bags can be tagged for. Index into LIST is the "destination id".

const LIST: Array[Dictionary] = [
	{"code": "LHR", "city": "London", "color": Color(0.9, 0.22, 0.2)},
	{"code": "JFK", "city": "New York", "color": Color(0.2, 0.45, 0.95)},
	{"code": "NRT", "city": "Tokyo", "color": Color(0.98, 0.8, 0.15)},
]

## Destination id used by the "unclaimed" bin at the end of the belt.
const UNCLAIMED := -1


static func count() -> int:
	return LIST.size()


static func code(id: int) -> String:
	if id < 0 or id >= LIST.size():
		return "???"
	return LIST[id]["code"]


static func city(id: int) -> String:
	if id < 0 or id >= LIST.size():
		return "Unclaimed"
	return LIST[id]["city"]


static func color(id: int) -> Color:
	if id < 0 or id >= LIST.size():
		return Color(0.55, 0.55, 0.6)
	return LIST[id]["color"]
