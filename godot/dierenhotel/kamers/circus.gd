class_name KamerCircus
extends RefCounted
## Circus 🎪 — a room of 2026-12-31 (`docs/ontwerp/tien-kamers.md`), whole in
## this file: data, models, staff, living background.  What each function is
## for: `kamers/pakket.gd`.
##
## SHELL: floor, door and place in the tower stand; the room itself is still to build.

const ID := "circus"
const NAMEN: Array[String] = ["circus_ding"]

static func kamer() -> Dictionary:
	return {"id": ID, "naam": "Circus", "icoon": "🎪", "w": 108, "d": 98,
		"wand": 56, "vloer": "zacht", "loop": 1.5, "etage": 4, 
		"kern": [-78, 82],
		"deuren": [{"naar": "kermis", "wand": "z", "at": 56, "breed": 12}],
		"kleuren": {"vloer": [Color("#EBCB97"), Color("#E3C08A")], "wand": [Color("#E08A7C"), Color("#F3D9A6"), Color("#E99A8B"), Color("#F8E3B8")], "top": Color("#FFF3D8"), "plint": Color("#B8584E")},
		"schilder": Callable(KamerCircus, "schilder"),
		"achter": Callable(KamerCircus, "achter"),
		"leven": [],
		"mijd": [{"x0": 26, "x1": 54, "z0": 14, "z1": 38}],
		"decor": [{"n": "circus_ding", "x": 40, "z": 26}]}

static func tabel() -> Dictionary:
	return {"circus_ding": Callable(KamerCircus, "ding")}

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
	return [{"id": "p_spreekstalmeester", "kamer": ID, "kind": "varken", "vacht": "varken_vlek", "pak": "luxe",
		"x": 84, "z": 44, "kijk": -1, "doet": ["kijk", "tril"]}]

static func pakken() -> Dictionary:
	return {}

static func vachten() -> Dictionary:
	return {}

static func sfeer() -> String:
	return "speeldoos"
