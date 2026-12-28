extends RefCounted
## The businesses a player can own: one in every district, bought once, paid out every midnight. Whoever wants another
## price or another income changes it here; everything else reads it from this list.
## The key is the kind of room behind the door (see interior.gd). `door` is an address in city.gd, `price` is in
## credits, `pay` is what it brings in a day, and `c` is its colour on the map and on its front (fronts.gd).

const LIST := {
	"radio": {"d": "C", "door": "1_0_0", "n": "NOVA FM", "what": "Radio station", "price": 10000, "pay": 390, "c": "8d7bff"},
	"casino": {"d": "R", "door": "-4_0_3", "n": "LUCKY SEVENS", "what": "Casino", "price": 12500, "pay": 480, "c": "ffc04d"},
	"water": {"d": "K", "door": "-3_4_0", "n": "PURE DROP", "what": "Water works", "price": 2000, "pay": 80, "c": "4ab8ff"},
	"tea": {"d": "L", "door": "-3_-4_3", "n": "PAPER MOON", "what": "Tea house", "price": 8000, "pay": 310, "c": "ffe2a0"},
	"dream": {"d": "H", "door": "0_-4_2", "n": "LUCID", "what": "Dream parlour", "price": 16000, "pay": 600, "c": "b48cff"},
	"hive": {"d": "G", "door": "3_-4_2", "n": "GOLDEN HIVE", "what": "Honey farm", "price": 6500, "pay": 260, "c": "ffb020"},
	"forge": {"d": "S", "door": "4_1_2", "n": "PHOENIX FORGE", "what": "Scrap forge", "price": 3500, "pay": 140, "c": "ff6a20"},
	"lobster": {"d": "Q", "door": "2_4_2", "n": "BLUE LOBSTER", "what": "Lobster farm", "price": 5000, "pay": 200, "c": "3aa0ff"},
}

## The kind of room that a door must lead to because of this list, or "".
static func behind(door: String) -> String:
	for k in LIST:
		if LIST[k].door == door:
			return k
	return ""

## Its name in running text.
static func title(kind: String) -> String:
	return LIST[kind].n.capitalize().replace("Fm", "FM")

## A number the way prices are written: 12,500.
static func money(n: int) -> String:
	return str(n) if n < 1000 else "%d,%03d" % [n / 1000, n % 1000]
