class_name MozaiekBeurt
extends RefCounted
## Het mozaïek — the maths, pure and static (`docs/ontwerp/tien-kamers.md`, spec
## `.fanout/specs/godot/games-i-mozaiek.md`).
##
## A wall of BREED × HOOG empty places, a shell in its bottom-left corner, a crate
## with T tiles.  The child pulls out the rectangle that takes exactly T: the array
## IS the product, looked for backwards (T is given, a × b is the find).
##   groep 4   T itself on the crate:  28            (3 × 4 … 5 × 7)
##   groep 5   turn and turn about:
##             one tile is TEN stones and the crate counts stones:  280  →  28 tens
##             →  4 × 7;
##             T as a product that does NOT fit on the wall:  2 × 14  →  4 × 7
##             (halve one side, double the other)
## Two walls a turn, the second with more tiles than the first; more guests, more
## tiles.  A rectangle is written "4x7": four wide, seven high.

const BREED := 5
const HOOG := 7

## The numbers of tiles of groep 4, small to large: every product of the wall from
## 12 on.  (1 × 7, 2 × 5 and below are not end-of-groep-4 sums.)
const TEGELS := [12, 14, 15, 16, 18, 20, 21, 24, 25, 28, 30, 35]
## A window of eight of them per number of guests.
const VENSTER := [0, 0, 1, 1, 2, 3, 3, 4]
const VENSTER_BREED := 8
const GEWICHT := 3.0             ## what a wall that comes back weighs in that order
const REEKS := 30                ## so many turns before the order starts again

## Groep 5: products of the tables that no side of the wall can hold, small to
## large in T.
const TELAAT := [[2, 8], [2, 9], [2, 10], [3, 8], [2, 12], [2, 14], [3, 10], [2, 15]]

## Groep 5, the other turn: so many stones in one tile.
const STENEN := 10
## The first of its eight sizes (`TEGELS`) per number of guests.
const VENSTER_TIEN := [2, 2, 2, 3, 3, 3, 4, 4]

## What the tiles turn out to be (`beest.gd`), by the shape of the rectangle the
## child made (4 × 5 and 5 × 4 are both right).
const SMAL := ["zeepaard", "kwal"]
const HOOG_BEEST := ["inktvis", "zeepaard", "kwal"]
const RUIM := ["vis", "walvis", "eend", "krab"]

static func maak(n: int, band: int, dag: int, nr: int) -> Dictionary:
	var g := clampi(n, 1, 8)
	var paren := _reeks(_soorten(g, band), g * 7919 + band * 31 + 17)
	# `nr` counts the turns of the whole hotel: the next turn is one pair on, the turn
	# of tomorrow three (a day two and a turn one), and neither brings a wall of the
	# last one back while there are others (`_reeks`).  Both are odd steps, so in groep
	# 5 the two kinds of crate take turns.
	var i := posmod(2 * dag + nr, paren.size())
	var vragen: Array = []
	for j in 2:
		var w: Dictionary = paren[i][j]
		vragen.append(_vraag(w, dag * 3 + nr + j + g))
	return {"vragen": vragen}

static func _vraag(w: Dictionary, k: int) -> Dictionary:
	var t := int(w["t"])
	var per := int(w["per"])
	var goed: String = vormen(t)[k % vormen(t).size()]
	return {"soort": "beeld", "icoon": "🟦",
		"zin": "Welke rechthoek heeft %s %s?" % [w["op"], "tegels" if per == 1 else "stenen"],
		"t": t, "per": per, "op": str(w["op"]), "goed": goed, "k": k,
		"juist": func(waarde) -> bool: return past(str(waarde), t)}

## The kinds of turn that take turns, each as all the pairs of walls this hotel can get.
static func _soorten(g: int, band: int) -> Array:
	var tegels: Array = []
	var van: int = VENSTER_TIEN[g - 1] if band == 5 else VENSTER[g - 1]
	for t in TEGELS.slice(van, van + VENSTER_BREED):
		tegels.append({"t": t, "per": 1, "op": str(t)} if band != 5
			else {"t": t, "per": STENEN, "op": str(t * STENEN)})
	if band != 5:
		return [_paren(tegels)]
	var producten: Array = []
	for p in TELAAT.slice(0 if g <= 4 else 2, 6 if g <= 4 else 8):
		producten.append({"t": p[0] * p[1], "per": 1, "op": "%d × %d" % [p[0], p[1]]})
	return [_paren(tegels), _paren(producten)]

## Every pair (fewer tiles, more tiles) of a list of walls: the two of a turn.
static func _paren(rij: Array) -> Array:
	var uit: Array = []
	for a in rij.size():
		for b in range(a + 1, rij.size()):
			if int(rij[a]["t"]) < int(rij[b]["t"]):
				uit.append([rij[a], rij[b]])
	return uit

## The turns of this hotel in order: each time the pair with the fewest walls in
## common with the one and the three before it (28 today was 28 again tomorrow in
## three turns out of four), weighed against how often its two sizes came already
## (or a product of groep 5, with four sizes, would swing between two turns); then the
## draw.  With more kinds of turn each takes its turn.
static func _reeks(soorten: Array, zaad: int) -> Array:
	var r := Sommen.Prng.new(zaad)
	var vaak := {}
	var maten_van := func(q: Array) -> String: return "%d-%d" % [q[0]["t"], q[1]["t"]]
	var uit: Array = []
	for k in REEKS:
		var paren: Array = soorten[k % soorten.size()]
		var sl := func(i: int) -> String: return "%d.%d" % [k % soorten.size(), i]
		var beste := 0
		var laagst := INF
		for i in paren.size():
			var last := float(vaak.get(maten_van.call(paren[i]), 0)) + float(vaak.get(sl.call(i), 0)) * 0.5 + r.volgende() * 0.5
			for terug in [1, 3]:
				if uit.size() >= terug:
					last += GEWICHT * float(_gelijk(paren[i], uit[-terug]))
			if last < laagst:
				laagst = last
				beste = i
		vaak[sl.call(beste)] = int(vaak.get(sl.call(beste), 0)) + 1
		vaak[maten_van.call(paren[beste])] = int(vaak.get(maten_van.call(paren[beste]), 0)) + 1
		uit.append(paren[beste])
	return uit

## How many walls of pair `a` are in `b` as well.
static func _gelijk(a: Array, b: Array) -> int:
	var k := 0
	for q in a:
		k += int(int(q["t"]) == int(b[0]["t"]) or int(q["t"]) == int(b[1]["t"]))
	return k

## Every rectangle on the wall with exactly `t` tiles, as "4x7".
static func vormen(t: int) -> Array:
	var uit: Array = []
	for a in range(1, BREED + 1):
		if t % a == 0 and t / a <= HOOG:
			uit.append("%dx%d" % [a, t / a])
	return uit

## "4x7" -> (4, 7); (0, 0) for anything else.
static func maten(vorm: String) -> Vector2i:
	var d := vorm.split("x")
	if d.size() != 2 or not d[0].is_valid_int() or not d[1].is_valid_int():
		return Vector2i.ZERO
	return Vector2i(int(d[0]), int(d[1]))

## A frame no larger than the knob it is pulled by: the child touched it and let go.
## Never an answer (the smallest number of tiles is 12), so never a miss either.
static func te_klein(vorm: String) -> bool:
	var m := maten(vorm)
	return m.x <= 2 and m.y <= 2

static func past(vorm: String, t: int) -> bool:
	var m := maten(vorm)
	return m.x >= 1 and m.x <= BREED and m.y >= 1 and m.y <= HOOG and m.x * m.y == t

static func beesten(vorm: String) -> Array:
	var m := maten(vorm)
	if m.x <= 2:
		return SMAL
	return HOOG_BEEST if float(m.x) / float(maxi(1, m.y)) < 0.7 else RUIM

## The animal in the rectangle the child made, never `niet` (the first wall's).
static func beest(vorm: String, k: int, niet := "") -> String:
	var rij: Array = beesten(vorm).filter(func(b): return b != niet)
	return str(rij[k % rij.size()])
