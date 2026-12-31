class_name KamerKermis
extends RefCounted
## Kermis 🎡 — a room of 2026-12-31 (`docs/ontwerp/tien-kamers.md`), whole in
## this file: data, models, staff, living background.  What each function is
## for: `kamers/pakket.gd`.
##
## SHELL: floor, door and place in the tower stand; the room itself is still to build.

const ID := "kermis"
const NAMEN: Array[String] = ["kermis_ding"]

static func kamer() -> Dictionary:
	return {"id": ID, "naam": "Kermis", "icoon": "🎡", "w": 112, "d": 98,
		"wand": 54, "vloer": "hout", "loop": 1.5, "etage": 4, "erf": true, "nacht": true, "hek_x": 0, "hek_z": 0,
		"kern": [-78, 82],
		"deuren": [{"naar": "dakterras", "wand": "z", "at": 60, "breed": 12, "poort": true}, {"naar": "circus", "wand": "x", "at": 44, "breed": 12, "poort": true}],
		"kleuren": {},
		"schilder": Callable(KamerKermis, "schilder"),
		"achter": Callable(KamerKermis, "achter"),
		"leven": [],
		"mijd": [{"x0": 26, "x1": 54, "z0": 14, "z1": 38}],
		"decor": [{"n": "kermis_ding", "x": 40, "z": 26}]}

static func tabel() -> Dictionary:
	return {"kermis_ding": Callable(KamerKermis, "ding")}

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
	return [{"id": "p_kermisbaas", "kamer": ID, "kind": "vos", "vacht": "vos_pool", "pak": "ranja",
		"x": 90, "z": 46, "kijk": -1, "doet": ["kijk", "tril"]}]

static func pakken() -> Dictionary:
	return {}

static func vachten() -> Dictionary:
	return {}

static func sfeer() -> String:
	return "speeldoos"
