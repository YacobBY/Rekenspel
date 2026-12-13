class_name KegelsBeurt
extends RefCounted
## kegels — the numbers and the sentences of one turn of "De kegelbaan" (the
## gang; wave golf3, 2026-12-11, MINIGAMES-RESEARCH.md §1 #12).  Pure and
## static: no world, no ctx, so the tests can walk every band and every day
## without a turn running.
##
## THE MATHS IS THE GAME'S OWN.  `core/sommen.gd` is frozen; this file only
## READS `Sommen.Prng`, the seeded mulberry32 every game shares, so a day
## always gives the same turn and a reload the same question.
##
## TEN PINS, 4-3-2-1 (Freudenthal, "Kegelen": one standing = nine fell).  A
## guest rolls the ball by itself (no tap: R1), the fallen pins are swept away
## at once — only the standing ones stay, so the fallen ones cannot be
## counted on the floor.  Every pin carries the same value tag v.
##   groep 3 (fallback only)  "tellen": how many fell?        10 − 4 = 6
##   band 4 (end of groep 4)  "punten": how many fell, then    10 − 3 = 7
##                             the points: fallen × value       7 × 8 = 56
##   band 5 (groep 5)         "samen":  fell, points, and the  56 + 40 = 96
##                             total with the first throw on the board
##                            "terug":  the inverse — the board says 63, the
##                             pins are worth 9: how many fell? __ × 9 = 63;
##                             the throw plays only AFTER the right answer.
## The ten pins are always ten (the triangle is the point), so the scale rule
## T = k·N + r does not fit literally: N (the guests) sits in the seed and
## picks the bowler.
##
## A day has more than one turn: `nr` counts the turns finished today (the
## game keeps it in its save drawer), so the second turn of a day is another
## one, while a reload in the middle of a turn asks the very same question.

const ZAAD := 61331
const KEGELS := 10

## Child text, verbatim.  The pictogram is the card's `icoon`; every sentence
## is ≤ 8 words and ≤ 40 characters WITH its pictogram (HOTEL.md §9).  There
## is no bowling glyph (🎳) in the font subset: the ball ⚽ stands for the
## game, the clipboard 📋 for the score board.
const ICOON := "⚽"
const ICOON_BORD := "📋"
const ICOON_AF := "🎉"
const ICOON_BLIJ := "🥳"
const ICOON_VEGEN := "🧹"
const T_TITEL := "Gooi de kegels om"                    ## taakkaart: 4 woorden
const T_KNOP := "Kegels"                                ## de knop op de baan
const T_VALLEN := "Hoeveel kegels vielen om?"           ## ⚽ + 4 woorden, 27 tekens
const T_PUNTEN := "Hoeveel punten is deze worp waard?"  ## 📋 + 6 woorden, 36 tekens
const T_SAMEN := "Hoeveel punten zijn het samen?"       ## 📋 + 5 woorden, 32 tekens
const T_TERUG := "Hoeveel kegels moeten er om?"         ## ⚽ + 5 woorden, 30 tekens
## Line 2 names the numbers of the sum, in its order (HOTEL.md §9 "Wat moet
## ik doen?"): the pins, the value, the first throw.
const T_REGEL_VALLEN := "Er stonden %d kegels"          ## ≤ 20 tekens
const T_REGEL_PUNTEN := "%d kegels, elk %d punten"      ## ≤ 24 tekens
const T_REGEL_SAMEN := "Eerst %d, nu %d punten"         ## ≤ 23 tekens
const T_REGEL_TERUG := "%d punten, elke kegel %d"       ## ≤ 25 tekens
const T_WAARDE := "elk %d"                              ## wolk bij de kegels: 🎈 elk 8
## The board: the earlier throw of "samen" says it IS the earlier one (review
## 2026-12-11: a bare "📋 35 punten" read as the answer to "Hoeveel punten is
## deze worp waard?"); the target of "terug" and the result say only the points.
const T_BORD_EERST := "Eerst %d punten"                 ## bord, eerste worp (band 5)
const T_BORD := "%d punten"                             ## bord: doel (terug), uitslag
const T_AF := "%s gooit %d punten!"                     ## eindkaart, ≤ 31 tekens met 🎉
const T_AF_KEGELS := "%s gooit %d kegels om!"           ## eindkaart groep 3
const T_BLIJ := "Hoera!"                                ## wolk boven de werper
const T_VEGEN := "Weg ermee!"                           ## wolk bij de veger (geen getal)

## The pin triangle, front to back: the head pin, then 2, 3, 4 (seen from
## the bowler).  `opstelling()` gives every pin its (rij, plek).
const RIJEN := [1, 2, 3, 4]

## The turn for `n` guests in `band` on `dag` (`nr` = turns already done
## today).  Same arguments → the same turn.
##   {band, n, dag, nr, soort, waarde, vallen, staan, eerder, werper,
##    staat: [bool × 10] (after the throw), kaarten: [kaart …], totaal}
## A kaart: {id, icoon, regel, regel2, som, goed, liever, min, max, zaad}.
static func maak(n: int, band: int, dag: int, nr: int = 0) -> Dictionary:
	var b := clampi(band, 3, 5)
	var gasten := clampi(n, 1, 8)
	var rnd := Sommen.Prng.new(ZAAD + dag * 7919 + gasten * 131 + b * 17 + maxi(nr, 0) * 104729)
	var o := {"band": b, "n": gasten, "dag": dag, "nr": maxi(nr, 0), "eerder": 0,
		"werper": _tussen(rnd, 0, gasten - 1)}
	var kaarten: Array = []
	match b:
		3:
			var f := _tussen(rnd, 4, 8)
			o["soort"] = "tellen"
			o["waarde"] = 1
			o["vallen"] = f
			kaarten.append(_vallen(f))
			o["totaal"] = f
		4:
			var v := _tussen(rnd, 6, 9)
			var f := _tussen(rnd, 3, 9)
			o["soort"] = "punten"
			o["waarde"] = v
			o["vallen"] = f
			kaarten.append(_vallen(f))
			kaarten.append(_punten(f, v))
			o["totaal"] = f * v
		_:
			var v := _tussen(rnd, 6, 9)
			var f := _tussen(rnd, 3, 9)
			o["waarde"] = v
			o["vallen"] = f
			if rnd.volgende() < 0.5:
				# two throws: the first is already on the board, this one adds.
				# Never f or f ± 1 pins (review 2026-12-11): with f1 = f the board
				# showed the answer of the points card, with f ± 1 a wrong button
				# of its strip (p ± v) — two readings, one of them a miss.
				var f1 := _tussen(rnd, 4, 9)
				if absi(f1 - f) <= 1:
					f1 = f - 2 if f - 2 >= 4 else f + 2
				o["soort"] = "samen"
				o["eerder"] = f1 * v
				kaarten.append(_vallen(f))
				kaarten.append(_punten(f, v))
				kaarten.append(_samen(f1 * v, f * v))
				o["totaal"] = f1 * v + f * v
			else:
				o["soort"] = "terug"
				kaarten.append(_terug(f, v))
				o["totaal"] = f * v
	o["staan"] = KEGELS - int(o["vallen"])
	o["staat"] = _patroon(rnd, int(o["vallen"]))
	# every card its own strip seed: the turn's own day and number, so an open
	# question keeps its four numbers across a new day (R2)
	for i in kaarten.size():
		kaarten[i]["zaad"] = ZAAD % 9973 + dag * 17 + maxi(nr, 0) * 7 + i * 101
	o["kaarten"] = kaarten
	return o

## The card ids of a turn, in order.
static func stappen(o: Dictionary) -> Array:
	var uit: Array = []
	for k in o.get("kaarten", []):
		uit.append(str(k["id"]))
	return uit

static func kaart(o: Dictionary, id: String) -> Dictionary:
	for k in o.get("kaarten", []):
		if str(k["id"]) == id:
			return k
	return {}

## The pin triangle as (rij, plek) per pin 0 … 9: row 0 is the head pin
## (nearest the bowler), row 3 the back row of four.
static func opstelling() -> Array[Vector2i]:
	var uit: Array[Vector2i] = []
	for r in RIJEN.size():
		for p in int(RIJEN[r]):
			uit.append(Vector2i(r, p))
	return uit

## The end card's sentence.
static func af(o: Dictionary, naam: String) -> String:
	if str(o.get("soort", "")) == "tellen":
		return T_AF_KEGELS % [naam, int(o["vallen"])]
	return T_AF % [naam, int(o["totaal"])]

## Every child-facing sentence a turn can show, for the text-rule test; the
## names are the longest of the pool.
static func zinnen() -> Array[String]:
	return ["%s %s" % [ICOON, T_TITEL], "%s %s" % [ICOON, T_KNOP],
		"%s %s" % [ICOON, T_VALLEN], "%s %s" % [ICOON_BORD, T_PUNTEN],
		"%s %s" % [ICOON_BORD, T_SAMEN], "%s %s" % [ICOON, T_TERUG],
		T_REGEL_VALLEN % 10, T_REGEL_PUNTEN % [10, 9], T_REGEL_SAMEN % [81, 81],
		T_REGEL_TERUG % [81, 9], "%s %s" % [ICOON_BORD, T_BORD_EERST % 81],
		"%s %s" % [ICOON_BORD, T_BORD % 162],
		"🎈 %s" % (T_WAARDE % 9),
		"%s %s" % [ICOON_AF, T_AF % ["Stampertje", 162]],
		"%s %s" % [ICOON_AF, T_AF_KEGELS % ["Stampertje", 10]],
		"%s %s" % [ICOON_BLIJ, T_BLIJ], "%s %s" % [ICOON_VEGEN, T_VEGEN]]

# ------------------------------------------------------------------ kaarten

## How many fell: ten minus the standing ones.  Slips: the standing ones
## counted instead (s), one off either way.
static func _vallen(f: int) -> Dictionary:
	var s := KEGELS - f
	return {"id": "vallen", "icoon": ICOON, "regel": T_VALLEN,
		"regel2": T_REGEL_VALLEN % KEGELS, "som": "%d − %d =" % [KEGELS, s], "goed": f,
		"liever": _liever(f, [s, f + 1, f - 1]), "min": 1, "max": KEGELS}

## The points of this throw: fallen × value.  Slips: the neighbour tafel
## (one pin more or less), + for ×.
static func _punten(f: int, v: int) -> Dictionary:
	var p := f * v
	return {"id": "punten", "icoon": ICOON_BORD, "regel": T_PUNTEN,
		"regel2": T_REGEL_PUNTEN % [f, v], "som": "%d × %d =" % [f, v], "goed": p,
		"liever": _liever(p, [p + v, p - v, f + v]), "min": 1, "max": 99}

## Both throws together.  Slips: the carry forgotten or doubled (∓ 10), one
## off in the ones.
static func _samen(p1: int, p2: int) -> Dictionary:
	var t := p1 + p2
	return {"id": "samen", "icoon": ICOON_BORD, "regel": T_SAMEN,
		"regel2": T_REGEL_SAMEN % [p1, p2], "som": "%d + %d =" % [p1, p2], "goed": t,
		"liever": _liever(t, [t - 10, t + 10, t + 1]), "min": 1, "max": 199}

## The inverse: P points, pins of v — how many fell?  Slips: the neighbour
## tafel (one off), the value itself, the standing ones (10 − f).
static func _terug(f: int, v: int) -> Dictionary:
	var p := f * v
	return {"id": "terug", "icoon": ICOON, "regel": T_TERUG,
		"regel2": T_REGEL_TERUG % [p, v], "som": "__ × %d = %d" % [v, p], "goed": f,
		"liever": _liever(f, [f + 1, f - 1, v, KEGELS - f]), "min": 1, "max": KEGELS}

# ------------------------------------------------------------------ hulp

## Which pins still stand after the throw: `f` of the ten fall, the head pin
## always among them (the ball hits the front first), the rest from the seed.
static func _patroon(rnd, f: int) -> Array:
	var staat: Array = []
	for _i in KEGELS:
		staat.append(true)
	staat[0] = false
	var rest: Array = []
	for i in range(1, KEGELS):
		rest.append(i)
	for i in range(rest.size() - 1, 0, -1):
		var j := _tussen(rnd, 0, i)
		var t = rest[i]
		rest[i] = rest[j]
		rest[j] = t
	for i in maxi(0, f - 1):
		staat[int(rest[i])] = false
	return staat

## Slips: other than the right answer, above zero, no doubles, in order.
static func _liever(goed: int, kandidaten: Array) -> Array:
	var uit: Array = []
	for k in kandidaten:
		var v := int(k)
		if v > 0 and v != goed and not uit.has(v):
			uit.append(v)
	return uit

## A whole number in [a, b], from the shared PRNG.
static func _tussen(rnd, a: int, b: int) -> int:
	return a + int(floor(rnd.volgende() * float(b - a + 1)))
