class_name KamerRaketbasis
extends RefCounted
## Raketbasis 🚀 — a room of 2026-12-31 (`docs/ontwerp/tien-kamers.md`), whole in
## this file: data, models, staff, living background.  What each function is
## for: `kamers/pakket.gd`.
##
## SHELL: floor, door and place in the tower stand; the room itself is still to build.

const ID := "raketbasis"
const NAMEN: Array[String] = ["raketbasis_ding"]

static func kamer() -> Dictionary:
	return {"id": ID, "naam": "Raketbasis", "icoon": "🚀", "w": 112, "d": 100,
		"wand": 56, "vloer": "tegel", "loop": 1.5, "etage": 8, "erf": true, "nacht": true, 
		"kern": [-78, 84],
		"lift": {"wand": "z", "at": 62, "breed": 12}, "deuren": [],
		"kleuren": {"vloer": [Color("#AEB9CC"), Color("#A1ADC2")]},
		"schilder": Callable(KamerRaketbasis, "schilder"),
		"achter": Callable(KamerRaketbasis, "achter"),
		"leven": [],
		"mijd": [{"x0": 28, "x1": 56, "z0": 18, "z1": 42}],
		"decor": [{"n": "raketbasis_ding", "x": 42, "z": 30}]}

static func tabel() -> Dictionary:
	return {"raketbasis_ding": Callable(KamerRaketbasis, "ding")}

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
	return [{"id": "p_vluchtleider", "kamer": ID, "kind": "gans", "vacht": "gans_grijs", "pak": "postbode",
		"x": 90, "z": 48, "kijk": -1, "doet": ["kijk", "tril"]}]

static func pakken() -> Dictionary:
	return {}

static func vachten() -> Dictionary:
	return {}

static func sfeer() -> String:
	return "wind"
