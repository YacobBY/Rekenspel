class_name IjswandBeurt
extends RefCounted
## De ijswand — the maths, pure and static (`docs/ontwerp/tien-kamers.md`, spec
## `.fanout/specs/godot/games-i-ijswand.md`).
##
## Only a number of the table holds your weight.  One climb = five rows.  In the first
## four hang three holds and exactly ONE number is in the table on the card: one
## question of kind `beeld` ("wat zit in de tafel van 7?") that is answered four times,
## see `spel.gd`.  The fifth row is ONE hold without a number, only `9 × 7` is on it:
## the second question, and its number is WRITTEN (play round of 2026-12-31: four rows
## of choosing, then one of knowing).
##
##   t      6, 7, 8 or 9: 6 + (N + turn) mod 4 — the turn alone moves it on, so every
##          next climb is the next table (with the day in it a child who climbs once a
##          day would only ever meet two of the four: day and turn go up together)
##   band 4 five rising multipliers, the written one 7, 8 or 9 (never the gift 10) and
##          under it four of 3 … 8:        t = 7: 21 · 28 · 42 · 56, then 9 × 7
##   band 5 past the ten times and the tens of the table — two out of 11 … 19,
##          20/30, 40/50, and the written one 60 … 90:   t = 7: 84 · 126 · 210 · 350, then 7 × 60
##
## The two others of a row are never a multiple of t.  One is the neighbour's
## product (54 = 6 × 9 beside 7 × 9 = 63: the row above or below it on the table
## card), the other lies close by (± 1 … ± 4; at the tens ± 10, ± 20), and in an
## even table at least one of the two is even, or odd-and-even alone would tell.
##
## No place gives it away: over the four rows the right number is the smallest, the
## middle and the largest of its three, and stands left, in the middle and right,
## each at least once and at most twice.

const RIJEN := 5
const KIES := 4                       ## so many rows are chosen; the last one is written
const TAFELS := [6, 7, 8, 9]
## Band 4: the written multiplier, and what may lie under it (5 is the only gift).
const TOP4 := [7, 8, 9, 8, 9]
const ONDER4 := [3, 4, 5, 6, 7, 8]
const GROEP5 := [[11, 12, 13, 14], [15, 16, 17, 18, 19], [20, 30], [40, 50], [60, 70, 80, 90]]
const ZIN_TOP := "Welk getal hoort op het lege blok?"

static func maak(n: int, band: int, dag: int, nr: int) -> Dictionary:
	var t: int = TAFELS[posmod(n + nr, TAFELS.size())]
	var r := Sommen.Prng.new(n * 7919 + dag * 104729 + nr * 1299709 + band * 31)
	var keren := _keren(band, r)
	var rang := _verdeel(r)
	var kol := _verdeel(r)
	var rijen: Array = []
	for i in KIES:
		rijen.append({"keer": keren[i], "goed": int(keren[i]) * t, "kol": kol[i], "rang": rang[i],
			"zaad": n * 6151 + dag * 15485863 + nr * 32452843 + band * 97 + i * 49979687})
	# the last hold hangs alone, in the middle under the summit
	var k: int = keren[KIES]
	var som := "%d × %d" % ([t, k] if band >= 5 else [k, t])
	rijen.append({"keer": k, "goed": k * t, "kol": 1, "som": som})
	var tafel := t
	return {"t": t, "rijen": rijen, "vragen": [
		{"soort": "beeld", "icoon": "🧗", "zin": "Wat zit in de tafel van %d?" % t,
			"goed": rijen[KIES - 1]["goed"], "juist": func(w) -> bool: return in_tafel(tafel, w)},
		{"soort": "getal", "icoon": "🧗", "zin": ZIN_TOP, "som": som + " = __", "goed": k * t,
			"liever": fouten(t, k), "min": 0, "max": 999 if band >= 5 else 99}]}

## The slips of the written one: a jump of the table too few or too many, the neighbour's
## product, the nought forgotten.
static func fouten(t: int, keer: int) -> Array[int]:
	var p := t * keer
	var tien := 10 if keer >= 20 else 1
	var uit: Array[int] = []
	for w in [p - t * tien, p + t * tien, p - keer, p + 10, p / 10 if tien == 10 else p - 10]:
		if w != p and w > 0 and w <= (999 if tien == 10 else 99) and not uit.has(w):
			uit.append(w)
	return uit

## Is `w` a number of the table of `t`: what holds your weight.
static func in_tafel(t: int, w) -> bool:
	return (w is int or w is float) and int(w) > 0 and int(w) % t == 0

## The five multipliers, rising.
static func _keren(band: int, r: Sommen.Prng) -> Array:
	var uit: Array = []
	if band >= 5:
		for groep: Array in GROEP5:
			uit.append(groep[_trek(r, groep.size())])
		return uit
	var top: int = TOP4[_trek(r, TOP4.size())]
	var pot := ONDER4.filter(func(k: int) -> bool: return k < top)
	_schud(pot, r)
	uit = pot.slice(0, KIES)
	uit.sort()
	uit.append(top)
	return uit

## Four times 0, 1 or 2, each at least once and at most twice, in any order.
static func _verdeel(r: Sommen.Prng) -> Array:
	var uit: Array = [0, 1, 2, _trek(r, 3)]
	_schud(uit, r)
	return uit

## The three numbers of row `i` as they hang, left to right.  `wissel` counts the
## naps this row caused (`UiDutje`, owner 2026-11-19): after one the right number
## stays where it is and the two others are new.
static func greep_getallen(b: Dictionary, i: int, wissel := 0) -> Array:
	var rij: Dictionary = b["rijen"][i]
	var gezien: Array = []
	var mis: Array = []
	for w in wissel + 1:
		mis = _afleiders(int(b["t"]), int(rij["keer"]), int(rij["rang"]), int(rij["zaad"]) + w * 7368787, gezien)
		gezien.append_array(mis)
	var uit: Array = []
	var j := 0
	for k in 3:
		if k == int(rij["kol"]):
			uit.append(int(rij["goed"]))
		else:
			uit.append(mis[j])
			j += 1
	return uit

## Two wrong numbers for `keer × t`: `rang` of them smaller, the rest larger.  `niet`
## = what this row already showed (before a nap).
static func _afleiders(t: int, keer: int, rang: int, zaad: int, niet: Array) -> Array:
	var r := Sommen.Prng.new(zaad)
	var p := t * keer
	var tien := 10 if keer >= 20 else 1    # at the tens a slip is a ten too
	var kanten: Array = [-1, -1] if rang == 2 else ([1, 1] if rang == 0 else [-1, 1])
	_schud(kanten, r)
	var uit: Array = []
	for i in 2:
		# the neighbour's product first, on the one side; one close by on the other
		var eerst: Array = [1, 2] if t % 2 == 1 or tien == 10 else [2, 4]
		_schud(eerst, r)
		var rij: Array = [] if i > 0 else [keer]
		for a in eerst:
			rij.append(int(a) * tien)
		for a in range(1, 40):
			rij.append(a * tien)
		# an even table: the parity alone may never tell
		var even_nodig: bool = i == 1 and t % 2 == 0 and int(uit[0]) % 2 == 1
		uit.append(_zoek(p, int(kanten[i]), rij, t, uit, niet, even_nodig))
	_schud(uit, r)
	return uit

## The first step of `rij` that gives a wrong number, away from `p` on the side of
## `kant` — or, when that side has run out, on the other one.
static func _zoek(p: int, kant: int, rij: Array, t: int, al: Array, niet: Array, even: bool) -> int:
	for k in [kant, -kant]:
		for a in rij:
			var q: int = p + int(k) * int(a)
			if q >= 2 and q % t != 0 and not al.has(q) and not niet.has(q) and not (even and q % 2 == 1):
				return q
	return p + 1

static func _trek(r: Sommen.Prng, n: int) -> int:
	return mini(n - 1, int(r.volgende() * float(n)))

static func _schud(a: Array, r: Sommen.Prng) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j := _trek(r, i + 1)
		var h = a[i]
		a[i] = a[j]
		a[j] = h
