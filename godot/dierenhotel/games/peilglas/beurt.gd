class_name PeilglasBeurt
extends RefCounted
## Het peilglas — the maths, pure and static (design `docs/ontwerp/tien-kamers.md`, spec
## `.fanout/specs/godot/games-i-peilglas.md`).  Leerlijn: breuken.
##
## One turn is two glasses that hold the same when full:
##   1. the sign shows a fraction t/d — which of the `m1` equal marks is that?
##   2. a full glass holds `vol` litres — how much is in it now? (t/d of vol)
##   3. a new glass with OTHER marks (`m2`): the sign shows litres — which mark?
## Every step of the sum is whole and within the group's reach: vol : d, and vol : m2 (`te_doen`).

## [numerator, denominator, marks on the glass, weight].  The glass may have more
## marks than the denominator: 3/4 on eight marks is the sixth.
const BREUKEN := {
	4: [[1, 2, 8, 3], [1, 4, 8, 3], [3, 4, 8, 5], [3, 4, 4, 3], [1, 4, 4, 1], [1, 2, 4, 1]],
	5: [[1, 3, 6, 4], [2, 3, 6, 5], [1, 5, 5, 1], [2, 5, 5, 2], [3, 5, 5, 2], [4, 5, 5, 2],
		[1, 8, 8, 1], [3, 8, 8, 3], [5, 8, 8, 3], [7, 8, 8, 3], [3, 4, 8, 3]],
}
## What a full glass holds, rising: the more guests, the bigger the glass.
const VOL := {
	4: [24, 28, 32, 36, 40, 48, 56, 60, 64, 72, 80, 88, 96, 100],
	5: [120, 150, 160, 180, 200, 240, 280, 300, 320, 360, 400, 450, 480, 500, 540, 560, 600,
		640, 720, 750, 800, 840, 900, 960, 1000],
}
const ROND := {4: [40, 60, 80, 100], 5: [200, 300, 400, 500, 600, 800, 900, 1000]}
const ROND_ZWAAR := 5                     ## a round full glass comes this much more often
const MERKEN := {4: [4, 5, 8], 5: [4, 5, 6, 8]}
const VENSTER := {4: 6, 5: 10}            ## how many of VOL are open to this number of guests
const LAAGST := 0.25                      ## the second glass is never emptier than this

static func maak(n: int, band: int, dag: int, nr: int) -> Dictionary:
	var g := 5 if band >= 5 else 4
	var r := Sommen.Prng.new(n * 7919 + dag * 104729 + nr * 1299709 + g * 31)
	for _i in 3:
		r.volgende()
	var gevallen: Array = []
	var gewicht: Array = []
	var lijst: Array = VOL[g]
	var breed: int = VENSTER[g]
	var van := int(round(float(clampi(n, 1, 8) - 1) * float(lijst.size() - breed) / 7.0))
	var b: Array = _trek(BREUKEN[g], r, BREUKEN[g].map(func(q): return q[3]))
	for j in range(van, van + breed):
		var v: int = lijst[j]
		if v % int(b[1]) == 0 and te_doen(v / int(b[1]), int(b[1]), g) and not _tweede(b, v, g).is_empty():
			gevallen.append(v)
			gewicht.append(ROND_ZWAAR if v in ROND[g] else 1)
	var vol: int = _trek(gevallen, r, gewicht)
	var tweede := _tweede(b, vol, g)
	# first the marks, then the level: eight marks have more levels than four
	var soorten: Array = []
	for q in tweede:
		if not soorten.has(q[0]):
			soorten.append(q[0])
	var m2: int = soorten[int(r.volgende() * soorten.size()) % soorten.size()]
	var hoogtes := tweede.filter(func(q): return q[0] == m2)
	var k2: int = hoogtes[int(r.volgende() * hoogtes.size()) % hoogtes.size()][1]
	var t: int = b[0]
	var d: int = b[1]
	var m1: int = b[2]
	var deel := vol / d * t
	var doel := vol / m2 * k2
	return {"t": t, "d": d, "m1": m1, "m2": m2, "vol": vol, "doel": doel,
		"vissen": _school(r), "vragen": [
			{"soort": "beeld", "zin": "Vul %d/%d deel van het glas." % [t, d], "icoon": "💧", "goed": m1 / d * t},
			{"soort": "getal", "zin": "Hoeveel liter zit er nu in?", "icoon": "💧", "goed": deel,
				"liever": afleiders(t, d, vol), "min": 0, "max": 99 if g == 4 else 999},
			{"soort": "beeld", "zin": "Vul %d liter in het glas." % doel, "icoon": "💧", "goed": k2}]}

## Can a child of this group work out what ONE part holds?  Groep 4: a table, or
## halving twice (60 : 4), never 80 : 5 = 16.  Groep 5: tens, small fives and the
## quarters of a hundred, never 540 : 5 = 108 or 720 : 5 = 144.
static func te_doen(deel: int, delen: int, g: int) -> bool:
	if g == 4:
		return deel <= 12 or deel % 10 == 0 or delen <= 4
	return deel % 10 == 0 or (deel % 5 == 0 and deel < 50) or (deel % 25 == 0 and deel <= 125)

## Which marks and which level the second glass may have: another number of marks,
## another level and another amount than the first; never empty, never full.
static func _tweede(b: Array, vol: int, g: int) -> Array:
	var uit: Array = []
	var deel: int = vol / int(b[1]) * int(b[0])
	for m in MERKEN[g]:
		if m == int(b[2]) or vol % int(m) != 0 or not te_doen(vol / int(m), int(m), g):
			continue
		for k in range(1, m):
			if float(k) / float(m) < LAAGST or k == int(b[2]) / int(b[1]) * int(b[0]):
				continue
			if vol / int(m) * k != deel:
				uit.append([m, k])
	return uit

## What children answer instead of t/d of vol: one part only, what is left over,
## one part too many, the denominator taken off, ten (or fifty) beside it.
static func afleiders(t: int, d: int, vol: int) -> Array:
	var goed := vol / d * t
	var uit: Array = []
	var naast := 10 if vol <= 100 else 50
	for w in [vol / d, vol - goed, goed + vol / d, vol - d if vol <= 100 else 0, goed - naast, goed + naast,
			goed - 10, goed + 10]:
		if w != goed and w > 0 and w < vol and not uit.has(w):
			uit.append(w)
	return uit

static func _trek(lijst: Array, r: Sommen.Prng, gewicht: Array):
	var som := 0
	for w in gewicht:
		som += int(w)
	var p := r.volgende() * float(som)
	for i in lijst.size():
		p -= float(gewicht[i])
		if p < 0.0:
			return lijst[i]
	return lijst[-1]

## Six fish for the two glasses (kinds of `KamerAquarium.VISSEN`), three each, all
## different in one glass.
static func _school(r: Sommen.Prng) -> Array:
	var a := int(r.volgende() * 5.0) % 5
	var stap := 1 + int(r.volgende() * 4.0) % 4
	return [[a, (a + stap) % 5, (a + 2 * stap) % 5], [(a + 3 * stap) % 5, (a + 4 * stap) % 5, a]]
