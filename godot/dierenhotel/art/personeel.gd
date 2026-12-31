class_name ArtPersoneel
extends RefCounted
## The hotel's STAFF, as models (owner 2026-12-20: "kan je misschien wat dieren
## bij elke kamer toevoegen het voelt allemaal erg leeg. Dus dieren achter
## balies die dingen verkopen of badmeester dier etcetera" — "Dat zijn niet de
## dieren van de speler maar extra dieren allemaal met een passend kostuum voor
## de kamer").
##
## A staff animal is one of the six guest kinds (`ArtGasten.SOORTEN`) in another
## COAT (`VACHT`) and a COSTUME (`PAK`), so a child never takes the cook for a
## guest: no guest has his colour, and no guest can buy his clothes — the
## wardrobe of the shops (`ArtGasten.KLEDING`) stays what it was, and none of
## this is in `ACC_NAMEN`, so no cache key and no golden plate of a guest moves.
##
## A costume piece may be bigger than a wardrobe piece (a chef's hat is five
## layers), but the face stays free: every hat starts at the layer over the
## eyes, like the wardrobe's.  Who stands where is `WereldPersoneel`.

## The kinds a staff animal can be: the six of before 2026-12-28.  The four
## guest kinds of that day (beer, kikker, pinguin, olifant) have no coat here and
## the costumes were never fitted to them — the penguin stands upright.
const SOORTEN := ["hond", "poes", "konijn", "gans", "vos", "varken"]

const WIT := Color("#FFFBF4")
const WIT_D := Color("#E9E2D6")
const ROOD := Color("#E0625A")
const ROOD_D := Color("#C24C47")
const GOUD := Color("#F2C94C")
const MARINE := Color("#4A68A8")
const MARINE_D := Color("#3A5288")
const GROEN := Color("#6BAF78")
const GROEN_D := Color("#4E8F5E")
const ZWART := Color("#4A4452")
const ZWART_D := Color("#39343F")
const BLAUW := Color("#8FC3E8")
const ROZE := Color("#F2A7C0")
const GEEL := Color("#F6D35B")
const PAARS := Color("#9B7BC8")
const ORANJE := Color("#F29A4A")
const TURKOOIS := Color("#52BFB3")
const NACHT := Color("#3E4A86")
const LEER := Color("#A9744C")
const LEER_D := Color("#8A5C3A")
const STAAL := Color("#8E94A3")
const LENS := Color("#BFE3F2")

## Coats: the palette keys of `ArtGasten.PAL` (b body, d dark, e the kind's own
## accent — ear, beak, snout — and l light), per kind, because `e` means
## something else on every kind (a grey goose keeps its orange beak).
static var VACHT: Dictionary:
	get:
		if _vachten.is_empty():
			_vachten = _met(VACHT_VAST, "vachten")
		return _vachten
static var _vachten: Dictionary = {}
const VACHT_VAST := {
	"hond_bruin": {"b": Color("#B98A62"), "d": Color("#96694A"), "e": Color("#6E4A36"), "l": Color("#EAD3B8")},
	"hond_grijs": {"b": Color("#BFC3CC"), "d": Color("#9BA0AD"), "e": Color("#70768A"), "l": Color("#F1F2F5")},
	"hond_zwart": {"b": Color("#6B5F66"), "d": Color("#51474E"), "e": Color("#3F373C"), "l": Color("#F6E9D8")},
	"poes_rood": {"b": Color("#F0B070"), "d": Color("#D98F4E"), "e": Color("#F7C9B6"), "l": Color("#FFEBD0")},
	"poes_zwart": {"b": Color("#6F6A7C"), "d": Color("#565262"), "e": Color("#F4C8D5"), "l": Color("#F3F1F6")},
	"poes_creme": {"b": Color("#F3E3C8"), "d": Color("#C9A77E"), "e": Color("#F4C8D5"), "l": Color("#FFF8EC")},
	"konijn_bruin": {"b": Color("#CDA57E"), "d": Color("#AE8660"), "e": Color("#F5B0C2"), "l": Color("#F4E3CF")},
	"konijn_grijs": {"b": Color("#B9B7BF"), "d": Color("#9896A2"), "e": Color("#F5B0C2"), "l": Color("#F2F1F5")},
	"gans_eend": {"b": Color("#F8DC78"), "d": Color("#E3C258"), "e": Color("#F08A3C"), "l": Color("#FFF2B8")},
	"gans_grijs": {"b": Color("#C9CCD2"), "d": Color("#A4A8B2"), "e": Color("#F6A957"), "l": Color("#EEF0F3")},
	"vos_pool": {"b": Color("#E6ECF4"), "d": Color("#C4CEDC"), "e": Color("#7C8698"), "l": Color("#FFFFFF")},
	"vos_zilver": {"b": Color("#8D93A6"), "d": Color("#6F7589"), "e": Color("#4A4E60"), "l": Color("#F2F3F7")},
	"hond_wit": {"b": Color("#F2EEE6"), "d": Color("#D8D2C6"), "e": Color("#B9A58E"), "l": Color("#FFFFFF")},
	"poes_wit": {"b": Color("#F4F2EE"), "d": Color("#D9D5CE"), "e": Color("#F4C8D5"), "l": Color("#FFFFFF")},
	"konijn_zwart": {"b": Color("#6E6A74"), "d": Color("#57535D"), "e": Color("#F5B0C2"), "l": Color("#EDEBF0")},
	"varken_vlek": {"b": Color("#F1D9C4"), "d": Color("#D4B79C"), "e": Color("#D98F86"), "l": Color("#FBEDE0")},
	"varken_bruin": {"b": Color("#B88E78"), "d": Color("#96705C"), "e": Color("#8A5E50"), "l": Color("#D9B7A4")},
}

## Costumes: the pieces in the order they go on (body, neck, head; the things
## that hang on the flank last — they go on after the pose is squashed).
static var PAK: Dictionary:
	get:
		if _pakken.is_empty():
			_pakken = _met(PAK_VAST, "pakken")
		return _pakken
static var _pakken: Dictionary = {}
const PAK_VAST := {
	"receptie": [["jas", {"kl": ROOD, "bies": GOUD}], ["piccolo", {"kl": ROOD}]],
	"piccolo": [["jas", {"kl": MARINE, "bies": GOUD}], ["piccolo", {"kl": MARINE}]],
	"kamermeisje": [["jas", {"kl": ZWART}], ["schort", {"kl": WIT}], ["kapje", {}]],
	"kok": [["jas", {"kl": WIT, "bies": WIT_D}], ["halsdoek", {"kl": ROOD}], ["koksmuts", {}]],
	"afwas": [["schort", {"kl": BLAUW}], ["hoofddoek", {"kl": BLAUW, "stip": WIT}]],
	"bakker": [["schort", {"kl": WIT}], ["halsdoek", {"kl": BLAUW}], ["baret", {"kl": WIT, "knop": WIT_D}]],
	"tuinman": [["jas", {"kl": GROEN, "bies": GROEN_D}], ["strohoed", {}]],
	"badmeester": [["jas", {"kl": ROOD, "bies": WIT}], ["fluitje", {}],
		["pet", {"kl": ROOD, "klep": ROOD_D, "knop": WIT}]],
	"ranja": [["schort", {"kl": ORANJE}], ["pet", {"kl": ORANJE, "klep": WIT, "knop": WIT}]],
	"was": [["schort", {"kl": WIT}], ["hoofddoek", {"kl": ROZE, "stip": WIT}]],
	"spelleider": [["jas", {"kl": GEEL, "stip": ROOD}],
		["puntmuts", {"kl": PAARS, "stip": GEEL, "pompon": ROOD}]],
	"kweker": [["schort", {"kl": GROEN}], ["strohoed", {}]],
	"hoeden": [["strikje", {"kl": ROOD}], ["hogehoed", {"kl": ZWART, "band": ROOD}]],
	"sjaals": [["baret", {"kl": PAARS, "knop": PAARS}]],
	"schoenen": [["schort", {"kl": LEER}], ["pet", {"kl": ORANJE, "klep": LEER_D, "knop": WIT}]],
	"souvenirs": [["jas", {"kl": TURKOOIS, "stip": WIT}]],
	"luxe": [["jas", {"kl": ZWART, "bies": GOUD}], ["strikje", {"kl": GOUD}],
		["hogehoed", {"kl": ZWART, "band": GOUD}]],
	"fotograaf": [["baret", {"kl": ROOD, "knop": ROOD_D}], ["camera", {}]],
	"dirigent": [["jas", {"kl": ZWART, "bies": WIT}], ["strikje", {"kl": WIT}]],
	"muzikant": [["jas", {"kl": PAARS, "bies": GEEL}], ["koptelefoon", {}]],
	"sterrenkijker": [["jas", {"kl": NACHT, "stip": GEEL}],
		["puntmuts", {"kl": NACHT, "stip": GEEL, "pompon": GEEL, "rand": true}]],
	"ober": [["jas", {"kl": ZWART}], ["schort", {"kl": WIT}], ["strikje", {"kl": ROOD}]],
	"postbode": [["jas", {"kl": MARINE, "bies": GOUD}],
		["pet", {"kl": MARINE, "klep": MARINE_D, "knop": GOUD}], ["tas", {}]],
}

## The hotel's own table and what the rooms of `kamers/` bring along.
static func _met(vast: Dictionary, wat: String) -> Dictionary:
	var basis := vast.duplicate()
	for k in KamerPakket.alle():
		var erbij: Dictionary = k.vachten() if wat == "vachten" else k.pakken()
		for n in erbij:
			if basis.has(n):
				push_error("ArtPersoneel: %s '%s' bestaat al" % [wat, n])
				continue
			basis[n] = erbij[n]
	return basis

## The pieces that hang against the already-posed skin, like the wardrobe's ball.
const NA := ["camera", "tas"]

static func vacht(naam: String) -> Dictionary:
	return VACHT.get(naam, {})

static func heeft_pak(naam: String) -> bool:
	return PAK.has(naam)

## Dress `v` (the model of `kind` in pose `p`) in costume `pak`.  `na` = the
## second pass, after sitting or lying squashed the model.
static func kleed(v: Array, kind: String, p: Dictionary, a: Dictionary, pak: String,
		hoed_y: int, na := false) -> void:
	for stuk in PAK.get(pak, []):
		var naam: String = stuk[0]
		var o: Dictionary = stuk[1]
		if (naam in NA) != na:
			continue
		var k: Array = a["kop"]
		var h: Array = a["hals"]
		match naam:
			"jas": jas(v, h, o)
			"schort": schort(v, h, o)
			"halsdoek":
				var m := ArtGasten.sjaal_maat(kind).duplicate()
				m["kl"] = o["kl"]
				m["fr"] = o["kl"]
				m["slip"] = 3
				m["breed"] = 2
				ArtGasten.sjaaltje(v, h, m)
			"strikje": strikje(v, h, o["kl"])
			"fluitje": fluitje(v, h)
			"koksmuts": koksmuts(v, k, hoed_y)
			"piccolo": piccolo(v, k, hoed_y, o["kl"])
			"pet": pet(v, k, hoed_y, o["kl"], o["klep"], o["knop"])
			"strohoed": ArtGasten.strohoed(v, k, hoed_y)
			"hoofddoek": hoofddoek(v, k, hoed_y, o["kl"], o["stip"])
			"hogehoed": hogehoed(v, k, hoed_y, o["kl"], o["band"])
			"baret": baret(v, k, hoed_y, o["kl"], o["knop"])
			"puntmuts": puntmuts(v, k, hoed_y, o)
			"kapje": kapje(v, k, hoed_y)
			"koptelefoon": koptelefoon(v, k)
			"camera": camera(v, h)
			"tas": tas(v, h)

# --------------------------------------------------------------------- lijf

## A jacket: the trunk repainted from the foot of the neck back to the haunch,
## over the legs — nothing is added, the animal keeps its shape.  `bies` is a
## collar and a hem in another colour, `stip` dots.
static func jas(v: Array, h: Array, o: Dictionary) -> void:
	var kl: Color = o["kl"]
	var x1 := JsGetal.rond(float(h[0])) + 1
	var x0 := x1 - int(o.get("lang", 10))
	var y0 := 7
	var y1 := JsGetal.rond(float(h[1])) + 2
	for p in v:
		var x := int(p["x"])
		var y := int(p["y"])
		if x < x0 or x > x1 or y < y0 or y > y1:
			continue
		p["k"] = kl
		if o.has("stip") and (x * 2 + y * 3 + int(p["z"])) % 7 == 0:
			p["k"] = o["stip"]
		if o.has("bies") and (x == x1 - 1 or x == x0):
			p["k"] = o["bies"]

## An apron: a bib over the chest and the front of the trunk, down to the
## paws, and its band round the waist.
static func schort(v: Array, h: Array, o: Dictionary) -> void:
	var kl: Color = o["kl"]
	var hx := JsGetal.rond(float(h[0]))
	var y1 := JsGetal.rond(float(h[1])) - 1
	for p in v:
		var x := int(p["x"])
		var y := int(p["y"])
		if y < 5 or y > y1 + 2:
			continue
		if (x >= hx - 3 and x <= hx + 4 and y <= y1) or x == hx - 5:
			p["k"] = kl

## A bow tie at the throat, one voxel in front of the chest (`ArtGasten.das`).
static func strikje(v: Array, h: Array, kl: Color) -> void:
	var grens := float(h[0]) + float(h[4]) + 1.5
	var voor := {}
	for p in v:
		if float(p["x"]) > grens:
			continue
		var key := int(p["y"]) * 64 + int(p["z"])
		if not voor.has(key) or int(p["x"]) > int(voor[key]):
			voor[key] = int(p["x"])
	var y := JsGetal.rond(float(h[1])) - 2
	var knoop: int = y * 64 + 7
	if not voor.has(knoop):
		return
	var x := int(voor[knoop]) + 1
	for z in [5, 6, 7, 8, 9, 10]:
		var midden: bool = z == 7 or z == 8
		for dy in ([0] if midden else [-1, 0, 1]):
			if not midden and (z == 6 or z == 9) and dy != 0:
				continue
			v.append({"x": x, "y": y + dy, "z": z, "k": kl.darkened(0.15) if midden else kl})

## A whistle on a red cord round the neck.
static func fluitje(v: Array, h: Array) -> void:
	var n0 := v.size()
	ArtGasten.parels(v, h, WIT, WIT)
	var voor := {}
	for i in range(n0, v.size()):
		var p: Dictionary = v[i]
		if voor.is_empty() or int(p["x"]) > int(voor["x"]) \
				or (int(p["x"]) == int(voor["x"]) and int(p["z"]) > int(voor["z"])):
			voor = p
	if voor.is_empty():
		return
	var x := int(voor["x"])
	var y := int(voor["y"])
	var z := int(voor["z"])
	v.append({"x": x, "y": y - 1, "z": z, "k": GEEL})
	v.append({"x": x, "y": y - 2, "z": z, "k": GEEL})
	v.append({"x": x, "y": y - 2, "z": z - 1, "k": GEEL})

# -------------------------------------------------------------------- hoofd

static func _straal(k: Array, af: float, minimum: float) -> float:
	return maxf(minimum, minf(float(k[2]), float(k[3])) - af)

## A chef's hat: a straight band and a puffed crown over it, five layers.
static func koksmuts(v: Array, k: Array, y0: int) -> void:
	var cx := float(k[0]) - 0.3
	var r := _straal(k, 1.2, 1.8)
	ArtVorm.ell(v, cx, y0 + 1, 7.5, r, 1.6, r, WIT_D, {"e": 6.0, "ymin": y0})
	ArtVorm.ell(v, cx, y0 + 4.4, 7.5, r + 1.3, 2.2, r + 1.3, WIT, {"e": 2.4, "ymin": y0 + 3})

## A bellhop's pillbox: three layers, a gold band at the foot, a button on top.
static func piccolo(v: Array, k: Array, y0: int, kl: Color) -> void:
	var cx := float(k[0]) - 0.3
	var r := _straal(k, 1.1, 1.6)
	var n0 := v.size()
	ArtVorm.ell(v, cx, y0 + 1, 7.5, r, 1.4, r, kl, {"e": 6.0, "ymin": y0})
	for i in range(n0, v.size()):
		if int(v[i]["y"]) == y0:
			v[i]["k"] = GOUD
	ArtVorm.bx(v, JsGetal.rond(cx), y0 + 3, 7, 1, 1, 2, GOUD)

## `ArtGasten.pet` in the colours of a uniform.
static func pet(v: Array, k: Array, y0: int, kl: Color, klep: Color, knop: Color) -> void:
	var cx := float(k[0]) - 0.4
	var rx := maxf(1.6, float(k[2]) - 0.7)
	var rz := maxf(1.8, float(k[3]) - 0.8)
	ArtVorm.ell(v, cx, y0, 7.5, rx, 2.4, rz, kl, {"e": 2.6, "ymin": y0})
	ArtVorm.ell(v, cx + rx + 0.6, y0, 7.5, 1.9, 0.5, maxf(1.2, rz - 1.0), klep, {"e": 2.4})
	ArtVorm.bx(v, JsGetal.rond(cx), y0 + 3, 7, 1, 1, 2, knop)

## A headscarf: a dotted dome with its knot at the back.
static func hoofddoek(v: Array, k: Array, y0: int, kl: Color, stip: Color) -> void:
	var cx := float(k[0]) - 0.4
	var rx := maxf(1.6, float(k[2]) - 0.4)
	var rz := maxf(1.8, float(k[3]) - 0.3)
	var n0 := v.size()
	ArtVorm.ell(v, cx, y0, 7.5, rx, 2.3, rz, kl, {"e": 2.6, "ymin": y0})
	for i in range(n0, v.size()):
		var p: Dictionary = v[i]
		if (int(p["x"]) + 2 * int(p["z"]) + 3 * int(p["y"])) % 5 == 0:
			p["k"] = stip
	ArtVorm.bx(v, JsGetal.rond(cx - rx - 0.6), y0, 7, 2, 2, 2, kl.darkened(0.1))

## A top hat: a brim, a straight crown of five layers, a band at its foot.
static func hogehoed(v: Array, k: Array, y0: int, kl: Color, band: Color) -> void:
	var cx := float(k[0]) - 0.3
	var r := _straal(k, 1.4, 1.6)
	ArtVorm.ell(v, cx, y0, 7.5, r + 1.6, 0.5, r + 1.6, kl, {"e": 2.6})
	var n0 := v.size()
	ArtVorm.ell(v, cx, y0 + 3, 7.5, r, 2.6, r, kl, {"e": 6.0, "ymin": y0 + 1})
	for i in range(n0, v.size()):
		if int(v[i]["y"]) == y0 + 1:
			v[i]["k"] = band

## A beret (white: a baker's cap): a flat dome a little wider than the head,
## pushed back, with its stalk.
static func baret(v: Array, k: Array, y0: int, kl: Color, knop: Color) -> void:
	var cx := float(k[0]) - 0.8
	var rx := float(k[2]) * 0.9 + 0.3
	var rz := float(k[3]) * 0.9 + 0.3
	ArtVorm.ell(v, cx, y0, 7.5, rx, 1.8, rz, kl, {"e": 2.4, "ymin": y0})
	ArtVorm.bx(v, JsGetal.rond(cx), y0 + 2, 7, 1, 1, 2, knop)

## A pointed hat: narrowing discs with dots and a pompon — the play leader's
## clown hat, and with `rand` (a brim) the star gazer's.
static func puntmuts(v: Array, k: Array, y0: int, o: Dictionary) -> void:
	var kl: Color = o["kl"]
	var cx := float(k[0]) - 0.3
	var r0 := _straal(k, 1.2, 1.6)
	if o.get("rand", false):
		ArtVorm.ell(v, cx, y0, 7.5, r0 + 1.5, 0.5, r0 + 1.5, kl, {"e": 2.6})
	var n0 := v.size()
	for i in 6:
		var r := maxf(0.6, r0 * (1.0 - float(i) / 6.0))
		ArtVorm.ell(v, cx, y0 + i, 7.5, r, 0.6, r, kl, {"e": 2.6})
	for i in range(n0, v.size()):
		var p: Dictionary = v[i]
		if (int(p["x"]) * 3 + int(p["z"]) + int(p["y"]) * 2) % 6 == 0:
			p["k"] = o["stip"]
	ArtVorm.bx(v, JsGetal.rond(cx), y0 + 6, 7, 1, 1, 2, o["pompon"])

## A maid's cap: a white frill across the head.
static func kapje(v: Array, k: Array, y0: int) -> void:
	var cx := float(k[0]) - 0.5
	ArtVorm.ell(v, cx, y0, 7.5, 1.1, 1.8, maxf(1.8, float(k[3]) - 0.6), WIT, {"e": 2.6, "ymin": y0})

## Headphones: a bow over the head and a cup on each side.
static func koptelefoon(v: Array, k: Array) -> void:
	var x := JsGetal.rond(float(k[0])) - 1
	var top := JsGetal.rond(float(k[1]))
	var rz := float(k[3]) + 1.0
	var za := JsGetal.vloer(7.5 - rz)
	var zb := JsGetal.plafond(7.5 + rz)
	for z in range(za, zb + 1):
		var t := (float(z) - 7.5) / rz
		var y := top + 1 - JsGetal.rond(3.0 * t * t)
		for yy in range(y, top + 2 if absf(t) < 0.6 else y + 2):
			v.append({"x": x, "y": yy, "z": z, "k": ZWART})
	ArtVorm.bx(v, x - 1, top - 5, za, 3, 4, 1, PAARS)
	ArtVorm.bx(v, x - 1, top - 5, zb, 3, 4, 1, PAARS)

# ------------------------------------------------------- wat aan de flank hangt

## A camera on its strap, against the flank toward the viewer.
static func camera(v: Array, h: Array) -> void:
	var sx := JsGetal.rond(float(h[0]))
	var k := ArtGasten.huid(v, sx - 2, sx, -(1 << 30), 1 << 30)
	if k.is_empty():
		return
	var cy := JsGetal.rond(k[1] + (k[2] - k[1]) * 0.45)
	var z: int = int(k[0]) + 1
	ArtVorm.bx(v, sx - 1, cy + 2, z - 1, 1, 3, 1, ZWART)          # the strap
	ArtVorm.bx(v, sx - 2, cy - 1, z, 5, 3, 2, ZWART)
	ArtVorm.bx(v, sx - 2, cy + 1, z, 5, 1, 2, STAAL)
	ArtVorm.bx(v, sx - 1, cy - 1, z + 2, 2, 2, 1, LENS)
	ArtVorm.bx(v, sx + 2, cy + 2, z, 1, 1, 1, ROOD)

## A postbag on the flank, a letter sticking out, its strap over the back.
static func tas(v: Array, h: Array) -> void:
	var sx := JsGetal.rond(float(h[0])) - 6
	var k := ArtGasten.huid(v, sx, sx + 4, 7, 1 << 30)
	if k.is_empty():
		return
	var z: int = int(k[0]) + 1
	for p in v:
		if int(p["x"]) == sx + 2 and int(p["y"]) >= 9:
			p["k"] = LEER_D                                        # the strap
	ArtVorm.bx(v, sx, 7, z, 6, 4, 2, LEER)
	ArtVorm.bx(v, sx, 10, z, 6, 1, 2, LEER_D)
	ArtVorm.bx(v, sx + 1, 11, z, 3, 2, 1, WIT)
