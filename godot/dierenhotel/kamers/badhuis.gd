class_name KamerBadhuis
extends RefCounted
## Badhuis 🛁 — a room of 2026-12-31 (`docs/ontwerp/tien-kamers.md`), whole in
## this file: data, models, staff, living background.  What each function is
## for: `kamers/pakket.gd`.
##
## SHELL: floor, door and place in the tower stand; the room itself is still to build.

const ID := "badhuis"
const NAMEN: Array[String] = ["badhuis_ding"]

static func kamer() -> Dictionary:
	return {"id": ID, "naam": "Badhuis", "icoon": "🛁", "w": 104, "d": 94,
		"wand": 52, "vloer": "tegel", "loop": 1.5, "etage": -1, 
		"kern": [-76, 80],
		"deuren": [{"naar": "kelder", "wand": "z", "at": 56, "breed": 12}],
		"kleuren": {"vloer": [Color("#D9EDE8"), Color("#C8E2DC")], "wand": [Color("#A9D3CB"), Color("#BBE0D8"), Color("#B7DDD4"), Color("#CBEAE2")], "top": Color("#EEF9F5"), "plint": Color("#6FA89E")},
		"schilder": Callable(KamerBadhuis, "schilder"),
		"achter": Callable(KamerBadhuis, "achter"),
		"leven": [],
		"mijd": [{"x0": 22, "x1": 50, "z0": 10, "z1": 34}],
		"decor": [{"n": "badhuis_ding", "x": 36, "z": 22}]}

static func tabel() -> Dictionary:
	return {"badhuis_ding": Callable(KamerBadhuis, "ding")}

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
	return [{"id": "p_badjuf", "kamer": ID, "kind": "poes", "vacht": "poes_wit", "pak": "was",
		"x": 84, "z": 44, "kijk": -1, "doet": ["kijk", "tril"]}]

static func pakken() -> Dictionary:
	return {}

static func vachten() -> Dictionary:
	return {}

static func sfeer() -> String:
	return "water"
