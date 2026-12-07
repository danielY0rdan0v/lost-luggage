class_name Catalog
extends RefCounted
## Everything you can buy on the office computer, and the economy's numbers.

const START_MONEY := 150
const RENT_PER_DAY := 60
const PORTER_HIRE_FEE := 100
const PORTER_WAGE := 45
const PORTER_CAP := 2
const PORTER_CAP_EXPANDED := 4
const WRONG_CONTAINER_FEE := 10 # dropping a bag on the wrong flight belt
const DAMAGED_FEE := 15

## Pay per bag kind.
const BAG_PAY := {"suitcase": 8, "duffel": 6, "carton": 12}

const UPGRADES: Array[Dictionary] = [
	{"id": "shoes", "name": "Running shoes", "price": 120,
		"desc": "Walk 25% faster."},
	{"id": "gloves", "name": "Grip gloves", "price": 150,
		"desc": "Hold bags steadier and throw them farther."},
	{"id": "scanner", "name": "Tag scanner", "price": 200,
		"desc": "Read bag tags from across the hall."},
	{"id": "motor", "name": "Belt motor", "price": 300,
		"desc": "Belts run faster and airlines send 30% more bags. More money, more work."},
	{"id": "marketing", "name": "Airline contracts", "price": 450,
		"desc": "Each sorted bag pays 25% more."},
	{"id": "expansion", "name": "Terminal expansion", "price": 1200,
		"desc": "Adds a second incoming belt, the Paris (CDG) belt and carousel, and room for 4 porters."},
]


static func upgrade(id: String) -> Dictionary:
	for u in UPGRADES:
		if u["id"] == id:
			return u
	return {}
