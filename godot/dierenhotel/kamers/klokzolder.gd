class_name KamerKlokzolder
extends RefCounted
## Klokzolder 🕰️ — a room of 2026-12-31 (`docs/ontwerp/tien-kamers.md`), whole in
## this file: data, models, staff, living background.  What each function is
## for: `kamers/pakket.gd`.
##
## SHELL: floor, door and place in the tower stand; the room itself is still to build.

const ID := "klokzolder"
const NAMEN: Array[String] = ["klokzolder_ding"]

static func kamer() -> Dictionary:
	return {"id": ID, "naam": "Klokzolder", "icoon": "🕰️", "w": 102, "d": 94,
		"wand": 58, "vloer": "hout", "loop": 1.5, "etage": 6, 
		"kern": [-74, 78],
		"lift": {"wand": "x", "at": 30, "breed": 12}, "deuren": [],
		"kleuren": {"vloer": [Color("#C99F74"), Color("#BE9368"), Color("#A97F57")], "wand": [Color("#8E7BA6"), Color("#A08DB8"), Color("#9A87B2"), Color("#AE9CC6")], "top": Color("#D9CBEA"), "plint": Color("#5F4F78")},
		"schilder": Callable(KamerKlokzolder, "schilder"),
		"achter": Callable(KamerKlokzolder, "achter"),
		"leven": [],
		"mijd": [{"x0": 30, "x1": 58, "z0": 12, "z1": 36}],
		"decor": [{"n": "klokzolder_ding", "x": 44, "z": 24}]}

static func tabel() -> Dictionary:
	return {"klokzolder_ding": Callable(KamerKlokzolder, "ding")}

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
	return [{"id": "p_klokkenmaker", "kamer": ID, "kind": "konijn", "vacht": "konijn_bruin", "pak": "sterrenkijker",
		"x": 80, "z": 42, "kijk": -1, "doet": ["kijk", "tril"]}]

static func pakken() -> Dictionary:
	return {}

static func vachten() -> Dictionary:
	return {}

static func sfeer() -> String:
	return "tiktak"
