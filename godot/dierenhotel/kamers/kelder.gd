class_name KamerKelder
extends RefCounted
## Kelder 🧳 — a room of 2026-12-31 (`docs/ontwerp/tien-kamers.md`), whole in
## this file: data, models, staff, living background.  What each function is
## for: `kamers/pakket.gd`.
##
## SHELL: floor, door and place in the tower stand; the room itself is still to build.

const ID := "kelder"
const NAMEN: Array[String] = ["kelder_ding"]

static func kamer() -> Dictionary:
	return {"id": ID, "naam": "Kelder", "icoon": "🧳", "w": 104, "d": 94,
		"wand": 52, "vloer": "tegel", "loop": 1.5, "etage": -1, 
		"kern": [-76, 80],
		"deuren": [{"naar": "wasserij", "wand": "z", "at": 56, "breed": 12}, {"naar": "badhuis", "wand": "x", "at": 42, "breed": 12}],
		"kleuren": {"vloer": [Color("#CDB9A2"), Color("#C2AD95")], "wand": [Color("#C08A6C"), Color("#CC987A"), Color("#CB9576"), Color("#D8A588")], "top": Color("#E9C9AE"), "plint": Color("#8A5C44")},
		"schilder": Callable(KamerKelder, "schilder"),
		"achter": Callable(KamerKelder, "achter"),
		"leven": [],
		"mijd": [{"x0": 22, "x1": 50, "z0": 10, "z1": 34}],
		"decor": [{"n": "kelder_ding", "x": 36, "z": 22}]}

static func tabel() -> Dictionary:
	return {"kelder_ding": Callable(KamerKelder, "ding")}

## The thing the game hangs on (a stand-in).
static func ding(_p := {}) -> Array:
	var v: Array = []
	ArtVorm.bx(v, -8, 0, -6, 16, 26, 12, ArtDecor.HOUT)
	return v

static func schilder(_p: VloerPenseel, _r) -> void:
	pass

static func achter(_laag: AchterLaag, _r, _t: float) -> void:
	pass

static func personeel() -> Array:
	return [{"id": "p_sjouwer", "kamer": ID, "kind": "varken", "vacht": "varken_bruin", "pak": "schoenen",
		"x": 84, "z": 44, "kijk": -1, "doet": ["kijk", "tril"]}]

static func pakken() -> Dictionary:
	return {}

static func vachten() -> Dictionary:
	return {}

static func sfeer() -> String:
	return "warm"
