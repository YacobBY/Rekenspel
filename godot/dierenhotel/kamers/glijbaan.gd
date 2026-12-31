class_name KamerGlijbaan
extends RefCounted
## Glijbaan 🎢 — a room of 2026-12-31 (`docs/ontwerp/tien-kamers.md`), whole in
## this file: data, models, staff, living background.  What each function is
## for: `kamers/pakket.gd`.
##
## SHELL: floor, door and place in the tower stand; the room itself is still to build.

const ID := "glijbaan"
const NAMEN: Array[String] = ["glijbaan_ding"]

static func kamer() -> Dictionary:
	return {"id": ID, "naam": "Glijbaan", "icoon": "🎢", "w": 112, "d": 98,
		"wand": 0, "vloer": "hout", "loop": 1.5, "etage": 5, "erf": true, 
		"kern": [-78, 82],
		"lift": {"wand": "z", "at": 60, "breed": 12}, "deuren": [],
		"kleuren": {"vloer": [Color("#F3E2BE"), Color("#EAD5AB")], "lucht": [Color("#8CCBEE"), Color("#DDF2FA")], "rand": Color("#D9B98C")},
		"schilder": Callable(KamerGlijbaan, "schilder"),
		"achter": Callable(KamerGlijbaan, "achter"),
		"leven": [],
		"mijd": [{"x0": 24, "x1": 52, "z0": 14, "z1": 38}],
		"decor": [{"n": "glijbaan_ding", "x": 38, "z": 26}]}

static func tabel() -> Dictionary:
	return {"glijbaan_ding": Callable(KamerGlijbaan, "ding")}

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
	return [{"id": "p_glijwacht", "kamer": ID, "kind": "gans", "vacht": "gans_eend", "pak": "badmeester",
		"x": 88, "z": 48, "kijk": -1, "doet": ["kijk", "tril"]}]

static func pakken() -> Dictionary:
	return {}

static func vachten() -> Dictionary:
	return {}

static func sfeer() -> String:
	return "water"
