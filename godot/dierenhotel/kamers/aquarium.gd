class_name KamerAquarium
extends RefCounted
## Aquarium 🐠 — a room of 2026-12-31 (`docs/ontwerp/tien-kamers.md`), whole in
## this file: data, models, staff, living background.  What each function is
## for: `kamers/pakket.gd`.
##
## SHELL: floor, door and place in the tower stand; the room itself is still to build.

const ID := "aquarium"
const NAMEN: Array[String] = ["aquarium_ding"]

static func kamer() -> Dictionary:
	return {"id": ID, "naam": "Aquarium", "icoon": "🐠", "w": 108, "d": 96,
		"wand": 58, "vloer": "tegel", "loop": 1.5, "etage": -2, 
		"kern": [-76, 82],
		"deuren": [{"naar": "liftkamer", "wand": "x", "at": 40, "breed": 12}],
		"kleuren": {"vloer": [Color("#8FB6CE"), Color("#82AAC4")], "wand": [Color("#3E6E96"), Color("#4F81A9"), Color("#477AA3"), Color("#5A8DB5")], "top": Color("#A9CFE3"), "plint": Color("#2F587C")},
		"schilder": Callable(KamerAquarium, "schilder"),
		"achter": Callable(KamerAquarium, "achter"),
		"leven": [],
		"mijd": [{"x0": 30, "x1": 58, "z0": 12, "z1": 36}],
		"decor": [{"n": "aquarium_ding", "x": 44, "z": 24}]}

static func tabel() -> Dictionary:
	return {"aquarium_ding": Callable(KamerAquarium, "ding")}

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
	return [{"id": "p_duiker", "kamer": ID, "kind": "konijn", "vacht": "konijn_grijs", "pak": "badmeester",
		"x": 84, "z": 46, "kijk": -1, "doet": ["kijk", "tril"]}]

static func pakken() -> Dictionary:
	return {}

static func vachten() -> Dictionary:
	return {}

static func sfeer() -> String:
	return "water"
