class_name WereldPersoneel
extends RefCounted
## WHO of the staff stands WHERE (owner 2026-12-20: "wat dieren bij elke kamer
## ... dieren achter balies die dingen verkopen of badmeester dier etcetera" —
## "extra dieren allemaal met een passend kostuum voor de kamer. misschien
## meerdere in een kamer").  How they look is `ArtPersoneel`; `World` keeps and
## moves them (`World.personeel`), `scenes/kamer.gd` draws them.
##
## A staff animal is DECORATION, like the sfeer: it is no guest (not in
## `World.dieren()`, never counted in N, no name plate, no wish, no bed), it has
## no hotspot, it is in no save and it changes no room data — it stands where
## no guest walks: behind a counter, against a wall, beside its own thing.  A
## guest's wander place within `AFSTAND` of one is skipped while the staff is
## on.  The test runner switches the staff OFF before every test
## (`World.personeel_voor_test()`); `tests/test_personeel.gd` switches it on.
##
## One line: id, kamer, kind + vacht + pak (+ acc = wardrobe pieces), x, z,
## kijk (1 = along x, −1 = along z; both toward the viewer), and optionally
##   hoog   voxels above the floor (a step behind a counter, the watch tower)
##   d      depth bias of the sprite
##   doet   what he does now and then (kijk, tril, snuif, hap, kwispel, blij)
##   prop   [{n, dx, dz, y, d}]: his own things, drawn with him
##   spel   the games that need his place: while one of them runs he steps
##          aside, out of sight.  A stall's vendor stands in FRONT of his stall
##          (a market stall hides whoever stands in it) and is behind the
##          counter while a customer is served there; the others stand where a
##          game puts its animal of the turn

const AFSTAND := 15.0

## Everybody: the table below and who the rooms of `kamers/` bring along.  Made on
## the first ask, not when the script loads: the room files are not compiled then.
static var LIJST: Array:
	get:
		if _heel.is_empty():
			_heel = VAST + KamerPakket.personeel()
		return _heel
static var _heel: Array = []

const VAST := [
	# ---- de begane grond
	{"id": "p_balie", "kamer": "receptie", "kind": "konijn", "vacht": "konijn_grijs",
		"pak": "receptie", "x": 80, "z": 6, "kijk": 1, "hoog": 3, "doet": ["kijk", "kwispel", "tril"]},
	{"id": "p_piccolo", "kamer": "receptie", "kind": "vos", "vacht": "vos_pool",
		# 2026-12-29: right of the front door (it moved to x 72..98), in the room's
		# core, by the corner of the rug.  The furniture book's counter stands on
		# the rug in front of him and the guest of `sleutels` waits there on a
		# lying screen (90, 102): he steps aside for both
		"pak": "piccolo", "spel": ["meubels", "sleutels"], "x": 113, "z": 90, "kijk": -1, "doet": ["kijk", "kwispel"]},
	{"id": "p_tuinman", "kamer": "tuin", "kind": "konijn", "vacht": "konijn_bruin",
		"pak": "tuinman", "spel": ["pootjes"], "spel_staand": ["poortjes"], "x": 110, "z": 90, "kijk": -1, "doet": ["snuif", "kijk"],
		"prop": [{"n": "gieter", "dx": -13, "dz": 8}]},
	{"id": "p_badmeester", "kamer": "zwembad", "kind": "gans", "vacht": "gans_eend",
		"pak": "badmeester", "acc": ["zonnebril"], "x": 76, "z": 7, "kijk": 1, "hoog": 13,
		"d": 0.4, "doet": ["kijk", "tril", "kijk"],
		"prop": [{"n": "personeel_uitkijk", "dx": 0, "dz": 0}]},
	{"id": "p_ranja", "kamer": "zwembad", "kind": "konijn", "vacht": "konijn_zwart",
		"pak": "ranja", "x": 32, "z": 59, "kijk": 1, "doet": ["kijk", "kwispel"]},
	{"id": "p_kweker", "kamer": "kas", "kind": "hond", "vacht": "hond_bruin",
		"pak": "kweker", "spel_staand": ["hekjes"], "acc": ["laarsjes"], "x": 50, "z": 104, "kijk": 1, "doet": ["snuif", "kijk"]},
	{"id": "p_postbode", "kamer": "postkamer", "kind": "hond", "vacht": "hond_wit",
		"spel": ["nota", "route"], "pak": "postbode", "x": 62, "z": 84, "kijk": -1, "doet": ["kijk", "kwispel"]},
	# ---- de eerste verdieping
	{"id": "p_kamermeisje", "kamer": "gang", "kind": "poes", "vacht": "poes_creme",
		"spel": ["kegels"], "pak": "kamermeisje", "x": 12, "z": 9, "kijk": 1, "doet": ["kijk", "tril"]},
	{"id": "p_kok", "kamer": "keuken", "kind": "varken", "vacht": "varken_bruin",
		"pak": "kok", "x": 54, "z": 21, "kijk": 1, "doet": ["snuif", "hap", "kijk"]},
	{"id": "p_afwas", "kamer": "keuken", "kind": "gans", "vacht": "gans_grijs",
		"pak": "afwas", "x": 10, "z": 42, "kijk": 1, "doet": ["kijk", "tril"]},
	{"id": "p_bakker", "kamer": "bakkerij", "kind": "hond", "vacht": "hond_zwart",
		"pak": "bakker", "x": 68, "z": 20, "kijk": -1, "doet": ["snuif", "kijk"]},
	# ---- de winkels
	{"id": "p_hoeden", "kamer": "winkels", "kind": "poes", "vacht": "poes_zwart",
		"pak": "hoeden", "spel_staand": ["sjaals"], "spel": ["hoeden", "foto"], "x": 39, "z": 31, "kijk": -1, "doet": ["kijk", "kwispel"]},
	{"id": "p_sjaals", "kamer": "winkels", "kind": "konijn", "vacht": "konijn_bruin",
		"pak": "sjaals", "spel_staand": ["schoenen"], "spel": ["sjaals", "foto"], "acc": ["streepsjaal"], "x": 69, "z": 31, "kijk": -1,
		"doet": ["tril", "kijk"]},
	{"id": "p_schoenen", "kamer": "winkels", "kind": "hond", "vacht": "hond_grijs",
		"pak": "schoenen", "spel_staand": ["kraam"], "spel": ["schoenen"], "acc": ["gympjes"], "x": 117, "z": 93, "kijk": -1,
		"doet": ["kwispel", "kijk"]},
	{"id": "p_souvenirs", "kamer": "winkels", "kind": "varken", "vacht": "varken_vlek",
		"pak": "souvenirs", "spel": ["kraam"], "acc": ["bloem"], "x": 147, "z": 93, "kijk": -1,
		"doet": ["kijk", "tril"]},
	{"id": "p_luxe", "kamer": "winkels", "kind": "vos", "vacht": "vos_zilver",
		"pak": "luxe", "x": 15, "z": 60, "kijk": -1, "doet": ["kijk"]},
	{"id": "p_fotograaf", "kamer": "winkels", "kind": "poes", "vacht": "poes_rood",
		"pak": "fotograaf", "x": 94, "z": 20, "kijk": -1, "doet": ["kijk", "tril"]},
	# ---- spelen, muziek, het dak, de kelder
	{"id": "p_spelleider", "kamer": "speelzaal", "kind": "hond", "vacht": "hond_grijs",
		"spel": ["sjoel"], "pak": "spelleider", "spel_staand": ["spiegel", "bouwplan", "wip"], "x": 78, "z": 92, "kijk": 1, "doet": ["blij", "kijk", "kwispel"]},
	{"id": "p_dirigent", "kamer": "muziekkamer", "kind": "poes", "vacht": "poes_wit",
		"pak": "dirigent", "spel_staand": ["schooltje"], "x": 12, "z": 36, "kijk": 1, "doet": ["tril", "kijk"]},
	{"id": "p_sterrenkijker", "kamer": "dakterras", "kind": "konijn", "vacht": "konijn_grijs",
		"spel": ["sterren", "groepsfoto"], "pak": "sterrenkijker", "spel_staand": ["feesttafel", "film"], "acc": ["sterrenbril"], "x": 78, "z": 90, "kijk": 1,
		"doet": ["kijk", "tril"]},
	{"id": "p_ober", "kamer": "dakterras", "kind": "gans", "vacht": "gans_grijs",
		# (2026-12-29: from (96, 24), where he stood in front of the stack of party
		# tables — the thing the game's entry hangs on — to the middle of the party
		# floor, left of the stack and clear of the lift's sign; upright the film's
		# chairs stand right in front of that place and the star view and the
		# photo's view hang half over him, so he steps aside for those three)
		"spel": ["feesttafel"], "pak": "ober", "spel_staand": ["film", "sterren", "groepsfoto"], "x": 90, "z": 38, "kijk": -1, "doet": ["kijk", "tril"]},
	{"id": "p_was", "kamer": "wasserij", "kind": "varken", "vacht": "varken_vlek",
		"pak": "was", "x": 86, "z": 19, "kijk": -1, "doet": ["kijk", "snuif"]},
]

## The lines of one room (every room for "").
static func van(kamer := "") -> Array:
	var uit: Array = []
	for def in LIJST:
		if kamer.is_empty() or def["kamer"] == kamer:
			uit.append(def)
	return uit

# ------------------------------------------------------------ hun eigen dingen

## The pool attendant's watch stand: a deck on four white posts along the pool,
## a ladder at its left end and a red flag on a pole at the right one.
static func uitkijk(_p := {}) -> Array:
	var v: Array = []
	var wit := ArtPersoneel.WIT
	var hout := ArtDecor.HOUT
	for px in [-12, 11]:
		for pz in [-5, 4]:
			ArtVorm.bx(v, px, 0, pz, 2, 12, 2, wit)
	ArtVorm.bx(v, -13, 12, -6, 27, 1, 12, hout)
	ArtVorm.bx(v, -13, 11, -6, 27, 1, 12, ArtDecor.HOUT_D)
	# a rail along the back and the two ends
	for px in [-13, -1, 13]:
		ArtVorm.bx(v, px, 13, -6, 1, 5, 1, wit)
	ArtVorm.bx(v, -13, 17, -6, 27, 1, 1, wit)
	# the ladder down the left end, toward the viewer
	for i in 6:
		ArtVorm.bx(v, -16, i * 2, 1, 3, 1, 4, wit)
	ArtVorm.bx(v, -16, 0, 0, 1, 13, 1, wit)
	ArtVorm.bx(v, -16, 0, 5, 1, 13, 1, wit)
	# the flag
	ArtVorm.bx(v, 13, 13, 5, 1, 12, 1, wit)
	ArtVorm.bx(v, 13, 21, 2, 1, 4, 3, ArtPersoneel.ROOD)
	# a lifebuoy on the front
	ArtVorm.bx(v, 2, 6, 6, 5, 5, 1, ArtPersoneel.ROOD)
	ArtVorm.bx(v, 3, 7, 6, 3, 3, 1, wit)
	ArtVorm.verf(v, 4, 4, 6, 10, 6, 6, wit)
	return v

## The models of the staff's own things, `{name: Callable}` (`World` registers
## them: they are no room decor, so `ArtDecor`'s table stays what it was).
static func modellen() -> Dictionary:
	return {"personeel_uitkijk": Callable(WereldPersoneel, "uitkijk")}
