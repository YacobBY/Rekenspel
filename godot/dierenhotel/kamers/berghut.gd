class_name KamerBerghut
extends RefCounted
## Berghut 🏔️ — a room of 2026-12-31 (`docs/ontwerp/tien-kamers.md`), whole in
## this file: data, models, staff, living background.  What each function is
## for: `kamers/pakket.gd`.
##
## SHELL: floor, door and place in the tower stand; the room itself is still to build.

const ID := "berghut"
const NAMEN: Array[String] = ["berghut_ding"]

static func kamer() -> Dictionary:
	return {"id": ID, "naam": "Berghut", "icoon": "🏔️", "w": 108, "d": 96,
		"wand": 56, "vloer": "hout", "loop": 1.5, "etage": 7, 
		"kern": [-76, 82],
		"lift": {"wand": "x", "at": 30, "breed": 12}, "deuren": [],
		"kleuren": {"vloer": [Color("#D7AE82"), Color("#CCA176"), Color("#B88C62")], "wand": [Color("#A8C8DE"), Color("#C4DDEC"), Color("#B5D3E6"), Color("#D2E7F2")], "top": Color("#FFFFFF"), "plint": Color("#7FA6C0")},
		"schilder": Callable(KamerBerghut, "schilder"),
		"achter": Callable(KamerBerghut, "achter"),
		"leven": [],
		"mijd": [{"x0": 30, "x1": 58, "z0": 12, "z1": 36}],
		"decor": [{"n": "berghut_ding", "x": 44, "z": 24}]}

static func tabel() -> Dictionary:
	return {"berghut_ding": Callable(KamerBerghut, "ding")}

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
	return [{"id": "p_reddingshond", "kamer": ID, "kind": "hond", "vacht": "hond_wit", "pak": "kweker",
		"x": 84, "z": 46, "kijk": -1, "doet": ["kijk", "tril"]}]

static func pakken() -> Dictionary:
	return {}

static func vachten() -> Dictionary:
	return {}

static func sfeer() -> String:
	return "wind"
