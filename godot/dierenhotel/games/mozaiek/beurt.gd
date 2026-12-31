class_name MozaiekBeurt
extends RefCounted
## Het mozaïek — the maths, pure and static (`docs/ontwerp/tien-kamers.md`, spec
## `.fanout/specs/godot/games-i-mozaiek.md`).
##
## A wall of BREED × HOOG empty places, a shell in its bottom-left corner, a crate
## with T tiles.  The child pulls out the rectangle that takes exactly T: the array
## IS the product, looked for backwards (T is given, a × b is the find).
##   groep 4   T itself on the crate:  28            (3 × 4 … 5 × 7)
##   groep 5   T as a product that does NOT fit on the wall:  2 × 14  →  4 × 7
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

## Groep 5: products of the tables that no side of the wall can hold, small to
## large in T.
const TELAAT := [[2, 8], [2, 9], [2, 10], [3, 8], [2, 12], [2, 14], [3, 10], [2, 15]]

## What the tiles turn out to be (`beest.gd`), by the shape of the rectangle the
## child made (4 × 5 and 5 × 4 are both right).
const SMAL := ["zeepaard", "kwal"]
const HOOG_BEEST := ["inktvis", "zeepaard", "kwal"]
const RUIM := ["vis", "walvis", "eend", "krab"]

static func maak(n: int, band: int, dag: int, nr: int) -> Dictionary:
	var g := clampi(n, 1, 8)
	var r := Sommen.Prng.new(g * 7919 + dag * 104729 + band * 31 + 17)
	var paren := _paren(g, band)
	# `nr` steps through all pairs before one comes back: a second turn on one day
	# is always another one
	var i := (int(r.volgende() * paren.size()) + nr * _stap(paren.size())) % paren.size()
	var vragen: Array = []
	for j in 2:
		var w: Dictionary = paren[i][j]
		vragen.append(_vraag(w, dag * 3 + nr + j + g))
	return {"vragen": vragen}

static func _vraag(w: Dictionary, k: int) -> Dictionary:
	var t := int(w["t"])
	var goed: String = vormen(t)[k % vormen(t).size()]
	return {"soort": "beeld", "icoon": "🟦", "zin": "Welke rechthoek heeft %s tegels?" % w["op"],
		"t": t, "op": str(w["op"]), "goed": goed, "k": k,
		"juist": func(waarde) -> bool: return past(str(waarde), t)}

## The two walls of a turn: every pair (fewer tiles, more tiles) this hotel can get.
static func _paren(g: int, band: int) -> Array:
	var rij: Array = []
	if band == 5:
		var van := 0 if g <= 4 else 2
		for k in 6:
			var p: Array = TELAAT[van + k]
			rij.append({"t": p[0] * p[1], "op": "%d × %d" % [p[0], p[1]]})
	else:
		for k in VENSTER_BREED:
			var t: int = TEGELS[VENSTER[g - 1] + k]
			rij.append({"t": t, "op": str(t)})
	var uit: Array = []
	for a in rij.size():
		for b in range(a + 1, rij.size()):
			if int(rij[a]["t"]) < int(rij[b]["t"]):
				uit.append([rij[a], rij[b]])
	return uit

## A step without a common divisor with `m`.
static func _stap(m: int) -> int:
	for s in [11, 7, 5, 3]:
		if m % s != 0:
			return s
	return 1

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
