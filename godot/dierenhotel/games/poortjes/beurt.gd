class_name PoortjesBeurt
extends RefCounted
## poortjes — the numbers, the gates and the sentences of one turn of "De
## poortjes" (the garden; golf3, 2026-12-11, MINIGAMES-RESEARCH.md §1 #10
## "Pups door de poortjes", the gates part).  Pure and static: no world, no
## ctx, so the tests can walk every band and every day without a turn running.
##
## THE MATHS IS THE GAME'S OWN.  `core/sommen.gd` is frozen; this file only
## READS `Sommen.Prng`, the seeded mulberry32 every game shares, so a day
## always gives the same turn and a reload the same question.
##
## AN OPERATION AS A THING.  A group of S pups waits at the hedge; behind the
## hedge the party table carries a flag with the number T.  The hedge has
## gates, every gate carries an operation (`× 7`, `+ 7`, `− 2`).  The pups
## that go through a gate come out changed by it.  Two kinds of question
## (`soort`), one per turn, alternating with the day and the turn of the day:
##   "kies"   four gates on the strip: which one makes T?      (6 __ = 42)
##   "getal"  the gate shows its sign and a gap: which number? (6 × __ = 42)
## Per band (S = the pups, from N: S = N + 0..2, between 3 and 9):
##   band 3 (groep 3, fallback only)  + a:          7 + 5 = 12
##   band 4 (eind groep 4)            × k, all tafels 3..9:  6 × 7 = 42
##   band 5 (groep 5)  a chain: the first gate `× k` stands open, the second
##                     is asked:      6 × 4 + 3 = 27   (T = k·S + r, the scale
##                     rule literally), or the number in the first gate.
## The wrong gates are the slips a child makes: the plus for the times (+ 7),
## a neighbouring table (× 6, × 8 — both on one side as often as around it, so
## the middle one is not always right), for the chain one table too low
## (+ 9: 6 × 3 = 18, 27 − 18) or too high (− 3: 6 × 5 = 30, 30 − 27) and one
## off (+ 2, + 4).  Exactly one gate makes T (`test_precies_een_poort_klopt`).

const ZAAD := 70717

# ------------------------------------------------------------------ zinnen

## Child text, verbatim (HOTEL.md §9: pictogram first, ≤ 8 words AND ≤ 40
## characters WITH the pictogram).  🚪 🐶 🎉 🛏 are in `fonts/tekens.txt`.
const ICOON := "🚪"
const ICOON_PUP := "🐶"
const ICOON_AF := "🎉"
const ICOON_LEEG := "🛏"
const T_KNOP := "Poortjes"                          ## the entry on the hedge
const T_TAAK := "Stuur de pups door de poort"       ## board card: 6 words
## "maakt er 42" alone read oddly (verifier golf3): "maakt er 42 van" = the
## pups that go through become 42.
const T_KIES := "Welke poort maakt er %d van?"      ## 🚪 + 6 woorden, ≤ 32 tekens
const T_GETAL := "Welk getal hoort in de poort?"    ## 🚪 + 6 woorden, 31 tekens
const T_KEUZE_TITEL := "kies een poort"
const T_AF := "%d pups vieren feest!"               ## 🎉 + 4 woorden, ≤ 25 tekens
const T_LEEG := "nog geen gasten"                   ## 🛏 wolkje: no guest yet
const T_TITEL := "de poortjes"

const MAAL := "×"         ## U+00D7
const PLUS := "+"
const MIN := "−"          ## U+2212, the hotel's minus sign
const GAT := "__"         ## the box in the gap (HOTEL.md §9)

const S_MIN := 3
const S_MAX := 9
const K_MIN := 3
const K_MAX := 9
## Where the neighbouring tables / numbers sit around the right one: both
## below, around, both above — drawn per turn.
const ZIJDEN := [[-2, -1], [-1, 1], [1, 2]]

# ------------------------------------------------------------------ de beurt

## The pups at the hedge for `n` guests, with the turn's own 0..2 on top.
static func start_voor(n: int, extra: int) -> int:
	return clampi(maxi(n, 1) + extra, S_MIN, S_MAX)

## Which question the turn asks: "kies" on even (dag + nr), "getal" on odd.
static func soort_van(dag: int, nr: int) -> String:
	return "kies" if posmod(dag + nr, 2) == 0 else "getal"

## The whole turn for `n` guests in `band` on `dag` (`nr` = turns finished
## today, so a second turn of a day is another one; a reload asks the same):
##   {band, n, dag, nr, soort, start, k, r, doel, eerste ({} or the open first
##    gate of band 5), poort (the right gate), som, vraag,
##    kies: poorten [4 gates in strip order], goed (index), fout [3 gates]
##    getal: getal {goed, min, max, liever}}
## A gate is {op, n}: op "×", "+" or "−".
static func maak(n: int, band: int, dag: int, nr: int = 0) -> Dictionary:
	var b := clampi(band, 3, 5)
	var rnd := Sommen.Prng.new(ZAAD + dag * 7919 + maxi(n, 0) * 131 + b * 17 + maxi(nr, 0) * 104729)
	var s := start_voor(n, _tussen(rnd, 0, 2))
	var zijde: Array = ZIJDEN[_tussen(rnd, 0, ZIJDEN.size() - 1)]
	var soort := soort_van(dag, nr)
	var k := 0
	var r := 0
	var eerste := {}
	var poort := {}
	match b:
		3:
			r = _tussen(rnd, 2, 9)
			poort = {"op": PLUS, "n": r}
		4:
			k = _tussen(rnd, K_MIN, K_MAX)
			poort = {"op": MAAL, "n": k}
		_:
			k = _tussen(rnd, K_MIN, K_MAX)
			r = _tussen(rnd, 1, 9)
			eerste = {"op": MAAL, "n": k}
			poort = {"op": PLUS, "n": r}
	var doel := k * s + r if b >= 4 else s + r
	var o := {"band": b, "n": n, "dag": dag, "nr": maxi(nr, 0), "soort": soort, "start": s,
		"k": k, "r": r, "doel": doel, "eerste": eerste, "poort": poort, "zijde": zijde}
	if soort == "kies":
		var fout := afleiders(o, rnd)
		var strook: Array = [poort]
		strook.append_array(fout)
		_schud(strook, rnd)
		o["fout"] = fout
		o["poorten"] = strook
		o["goed"] = strook.find(poort)
		o["vraag"] = T_KIES % doel
		o["som"] = som_kies(o)
	else:
		o["getal"] = getal(o)
		o["vraag"] = T_GETAL
		o["som"] = som_getal(o)
	return o

## What comes out of the gates: the start through the open first gate (band
## 5), then through `p`.
static func uitkomst(o: Dictionary, p: Dictionary) -> int:
	var w := int(o["start"])
	var e: Dictionary = o.get("eerste", {})
	if not e.is_empty():
		w = toepas(w, e)
	return toepas(w, p)

static func toepas(w: int, p: Dictionary) -> int:
	var m := int(p.get("n", 0))
	match str(p.get("op", "")):
		MAAL:
			return w * m
		PLUS:
			return w + m
		MIN:
			return w - m
	return w

## A gate's own words: "× 7", "+ 3", "− 2".
static func tekst(p: Dictionary) -> String:
	return "%s %d" % [str(p["op"]), int(p["n"])]

## A gate's button on the strip: pictogram AND word (HOTEL.md §9), "🚪 × 7".
static func knop(p: Dictionary) -> String:
	return "%s %s" % [ICOON, tekst(p)]

## The second line of the card: the sum with the gate as the gap.
##   kies band 3/4  "7 __ = 12", "6 __ = 42";  band 5  "6 × 4 __ = 27"
static func som_kies(o: Dictionary) -> String:
	var e: Dictionary = o.get("eerste", {})
	if e.is_empty():
		return "%d %s = %d" % [int(o["start"]), GAT, int(o["doel"])]
	return "%d %s %s = %d" % [int(o["start"]), tekst(e), GAT, int(o["doel"])]

##   getal band 3 "7 + __ = 12", band 4 "6 × __ = 42", band 5 "6 × __ + 3 = 27"
static func som_getal(o: Dictionary) -> String:
	var b := int(o["band"])
	if b <= 3:
		return "%d %s %s = %d" % [int(o["start"]), PLUS, GAT, int(o["doel"])]
	if b == 4:
		return "%d %s %s = %d" % [int(o["start"]), MAAL, GAT, int(o["doel"])]
	return "%d %s %s %s %d = %d" % [int(o["start"]), MAAL, GAT, PLUS, int(o["r"]), int(o["doel"])]

## The number in the gate (the "getal" card): {goed, min, max, liever} for a
## `goed: n` strip (`ui/afleiders.gd`).  The first slip is the sum read as a
## plus (42 − 6 = 36; band 5: 27 − 3 − 6 = 18; band 3: the target itself),
## then the two neighbours on the turn's own side.
static func getal(o: Dictionary) -> Dictionary:
	var b := int(o["band"])
	var s := int(o["start"])
	var t := int(o["doel"])
	var z: Array = o["zijde"]
	var goed := int(o["r"]) if b <= 3 else int(o["k"])
	var plus := t
	if b == 4:
		plus = t - s
	elif b >= 5:
		plus = t - int(o["r"]) - s
	return {"goed": goed, "min": 1, "max": 99,
		"liever": [plus, goed + int(z[0]), goed + int(z[1])]}

## Every plausible wrong gate of the turn, the likeliest slips first; never a
## gate that makes T, never a gate that sends more pups back than there are.
static func kandidaten(o: Dictionary, rnd = null) -> Array:
	var b := int(o["band"])
	var s := int(o["start"])
	var z: Array = o["zijde"]
	var lijst: Array = []
	match b:
		3:
			var a := int(o["r"])
			lijst = [{"op": PLUS, "n": a + int(z[0])}, {"op": PLUS, "n": a + int(z[1])},
				{"op": MIN, "n": a}, {"op": PLUS, "n": a + 3}, {"op": PLUS, "n": a - 3},
				{"op": MIN, "n": a - 1}, {"op": PLUS, "n": a + 4}, {"op": MIN, "n": a + 1},
				{"op": PLUS, "n": a + 5}, {"op": PLUS, "n": a - 4}, {"op": MIN, "n": a - 2},
				{"op": PLUS, "n": a + 6}]
		4:
			var k := int(o["k"])
			var x: Array = [k, k + int(z[0]), k + int(z[1])]
			var plus_n := int(x[_tussen(rnd, 0, 2)]) if rnd != null else k
			# the neighbouring tables come before the far ones: after a nap the
			# strip (three NEW wrong gates) stays a real question, not `× 8`
			# beside `− 2` and `× 5` for 48 (review golf3)
			lijst = [{"op": MAAL, "n": k + int(z[0])}, {"op": MAAL, "n": k + int(z[1])},
				{"op": PLUS, "n": plus_n}, {"op": MAAL, "n": k - 1}, {"op": MAAL, "n": k + 1},
				{"op": MAAL, "n": k - 2}, {"op": MAAL, "n": k + 2}, {"op": PLUS, "n": k},
				{"op": MAAL, "n": k - 3}, {"op": MAAL, "n": k + 3}, {"op": MAAL, "n": s},
				{"op": PLUS, "n": k + 1}, {"op": MIN, "n": 2}]
		_:
			var r := int(o["r"])
			lijst = [{"op": PLUS, "n": r + s},
				{"op": MIN, "n": s - r} if s > r else {"op": PLUS, "n": r + 2 * s},
				{"op": PLUS, "n": r + int(z[0])} if r + int(z[0]) >= 1 else {"op": PLUS, "n": r + 2},
				{"op": PLUS, "n": r + int(z[1])}, {"op": MAAL, "n": r}, {"op": MIN, "n": r},
				{"op": PLUS, "n": r - 1}, {"op": PLUS, "n": r + 1}, {"op": PLUS, "n": r + 2},
				{"op": PLUS, "n": r + 10}]
	var uit: Array = []
	var t := int(o["doel"])
	for p in lijst:
		if not _past(p):
			continue
		if uitkomst(o, p) == t or uitkomst(o, p) < 0 or p == o["poort"] or uit.has(p):
			continue
		uit.append(p)
	return uit

## The three wrong gates on the strip, the likeliest first.
static func afleiders(o: Dictionary, rnd = null, mijd: Array = []) -> Array:
	var uit: Array = []
	for p in kandidaten(o, rnd):
		if mijd.has(p):
			continue
		uit.append(p)
		if uit.size() == 3:
			break
	return uit

## The strip after `wissel` naps on this question (`ui/dutje.gd`, owner
## 2026-11-19: "1 na dutje"): the right gate with three wrong gates not shown
## before where the turn has them, topped up with the old ones; in an order of
## its own, the same after a reload.
static func strook_na_dutje(o: Dictionary, wissel: int) -> Array:
	var oud: Array = o.get("fout", [])
	var fout: Array = afleiders(o, null, oud) if wissel % 2 == 1 else []
	for p in oud:
		if fout.size() >= 3:
			break
		if not fout.has(p):
			fout.append(p)
	var strook: Array = [o["poort"]]
	strook.append_array(fout.slice(0, 3))
	_schud(strook, Sommen.Prng.new(ZAAD + int(o["doel"]) * 31 + wissel * 7919 + 3))
	return strook

## The end card: "🎉 42 pups vieren feest!"
static func af(o: Dictionary) -> String:
	return T_AF % int(o["doel"])

## Every child-facing sentence a turn can show (the longest numbers), for the
## text-rule test.
static func zinnen() -> Array[String]:
	return ["%s %s" % [ICOON, T_KNOP], "%s %s" % [ICOON, T_TAAK], "%s %s" % [ICOON, T_KIES % 100],
		"%s %s" % [ICOON, T_GETAL], "%s %s" % [ICOON_AF, T_AF % 100],
		"%s %s" % [ICOON_LEEG, T_LEEG]]

# ------------------------------------------------------------------ hulp

static func _past(p: Dictionary) -> bool:
	var m := int(p.get("n", 0))
	match str(p.get("op", "")):
		MAAL:
			return m >= 2 and m <= 10
		PLUS, MIN:
			return m >= 1 and m <= 99
	return false

static func _schud(a: Array, rnd) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j := _tussen(rnd, 0, i)
		var t = a[i]
		a[i] = a[j]
		a[j] = t

## A whole number in [a, b], from the shared PRNG.
static func _tussen(rnd, a: int, b: int) -> int:
	return a + int(floor(rnd.volgende() * float(b - a + 1)))
