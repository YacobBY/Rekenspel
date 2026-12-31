class_name KamerLiftkamer
extends RefCounted
## Liftkamer ⚙️ — a room of 2026-12-31 (`docs/ontwerp/tien-kamers.md`), whole in
## this file: data, models, staff, living background.  What each function is
## for: `kamers/pakket.gd`.
##
## SHELL: floor, door and place in the tower stand; the room itself is still to build.

const ID := "liftkamer"
const NAMEN: Array[String] = ["liftkamer_ding"]

static func kamer() -> Dictionary:
	return {"id": ID, "naam": "Liftkamer", "icoon": "⚙️", "w": 104, "d": 96,
		"wand": 56, "vloer": "tegel", "loop": 1.5, "etage": -2, 
		"kern": [-76, 80],
		"lift": {"wand": "x", "at": 24, "breed": 12}, "deuren": [{"naar": "aquarium", "wand": "z", "at": 60, "breed": 12}],
		"kleuren": {"vloer": [Color("#C9BFB2"), Color("#BDB2A4")], "wand": [Color("#B9A79A"), Color("#CDBBAB"), Color("#C9B6A6"), Color("#DCCBBB")], "top": Color("#E8D9C8"), "plint": Color("#7D6A5E")},
		"schilder": Callable(KamerLiftkamer, "schilder"),
		"achter": Callable(KamerLiftkamer, "achter"),
		"leven": [],
		"mijd": [{"x0": 26, "x1": 54, "z0": 12, "z1": 36}],
		"decor": [{"n": "liftkamer_ding", "x": 40, "z": 24}]}

static func tabel() -> Dictionary:
	return {"liftkamer_ding": Callable(KamerLiftkamer, "ding")}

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
	return [{"id": "p_monteur", "kamer": ID, "kind": "vos", "vacht": "vos_zilver", "pak": "was",
		"x": 82, "z": 40, "kijk": -1, "doet": ["kijk", "tril"]}]

static func pakken() -> Dictionary:
	return {}

static func vachten() -> Dictionary:
	return {}

static func sfeer() -> String:
	return "tiktak"
