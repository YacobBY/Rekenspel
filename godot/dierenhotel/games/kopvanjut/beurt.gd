class_name KopvanjutBeurt
extends RefCounted
## Kop van Jut — the maths, pure and static (`.fanout/specs/godot/games-i-kopvanjut.md`).
##
## Three high strikers side by side are a PICTURE GRAPH: every tower has six
## lamps and the plate says what one lamp is worth (`💡 = 7 punten`).
##   question 1   tower 1 is lit up to lamp k: the child WRITES its points (k × L)
##   questions 2 and 3   a ticket says the points: the child TAPS the lamp the
##                puck must reach (points : L)
## Three different heights in one turn, k 2…6, so a tower is never only one lamp.

const LAMPEN := 6            ## lamps on a tower
const K_MIN := 2
## Groep 4: the tables that are still work at the END of it.  (Until the play round of
## 2026-12-31 up to three guests got 5, 10, 4 or 3: `2 × 3` and `2 × 10` are groep 3.)
const TAFELS := [6, 7, 8, 9]
## Groep 5: the legends of a real graph with large numbers.
const GROOT := [12, 15, 20, 25, 50]

const Z_LEES := "Hoeveel punten zijn dit?"
const Z_TIK := "Tik het lampje voor %d punten"
const Z_RAAK := "Raak! Dat zijn %d punten"

## What one lamp is worth.  Groep 4: from four guests on the table of about N — N,
## N + 1, N + 2 or N + 3, kept inside the tables 6…9 — with fewer guests any of those
## four, by the day and the turn.
static func waarde(n: int, band: int, dag: int, nr: int) -> int:
	var kies := TAFELS
	if band >= 5:
		return int(GROOT[posmod(n + dag + nr, GROOT.size())])
	if n >= 4:
		kies = []
		for l in [n + 2, n + 1, n, n + 3]:
			if l >= 6 and l <= 9:
				kies.append(l)
	return int(kies[posmod(n + dag + nr, kies.size())])

## Three different heights out of 2…6, in the order of the towers.
static func hoogtes(n: int, band: int, dag: int, nr: int) -> Array[int]:
	var r := Sommen.Prng.new(n * 7919 + dag * 104729 + nr * 1299709 + band * 31)
	var over: Array[int] = []
	for k in range(K_MIN, LAMPEN + 1):
		over.append(k)
	var uit: Array[int] = []
	for _i in 3:
		var j := mini(over.size() - 1, int(r.volgende() * float(over.size())))
		uit.append(over[j])
		over.remove_at(j)
	return uit

static func maak(n: int, band: int, dag: int, nr: int) -> Dictionary:
	var l := waarde(n, band, dag, nr)
	var h := hoogtes(n, band, dag, nr)
	var vragen: Array = [{"soort": "getal", "zin": Z_LEES, "icoon": "🔔",
		"goed": h[0] * l, "liever": _mis(h[0], l), "min": 0, "max": 99 if band == 4 else 999}]
	for i in [1, 2]:
		vragen.append({"soort": "beeld", "zin": Z_TIK % (h[i] * l), "icoon": "🔔", "goed": h[i]})
	return {"waarde": l, "punten": [h[0] * l, h[1] * l, h[2] * l], "lees": h[0], "vragen": vragen}

## The numbers a child gets who counted one lamp too many or too few, or who
## added the lamps and their worth.
static func _mis(k: int, l: int) -> Array:
	var uit: Array = []
	for m in [(k + 1) * l, (k - 1) * l, k + l]:
		if m != k * l and not uit.has(m):
			uit.append(m)
	return uit
