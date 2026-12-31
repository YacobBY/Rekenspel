class_name IjswandBeurt
extends RefCounted
## De ijswand — the maths, pure and static (`docs/ontwerp/tien-kamers.md`, spec
## `.fanout/specs/godot/games-i-ijswand.md`).
##
## Only a number of the table holds your weight.  One climb = five rows of three
## holds; in every row exactly ONE number is in the table on the card, and the five
## right ones rise with the wall.  So the turn is ONE question of kind `beeld`
## ("wat zit in de tafel van 7?") that is answered five times, each time with
## another three numbers — five judged taps, see `spel.gd`.
##
##   t      6, 7, 8 or 9: 6 + (N + turn) mod 4 — the turn alone moves it on, so every
##          next climb is the next table (with the day in it a child who climbs once a
##          day would only ever meet two of the four: day and turn go up together)
##   band 4 five rising multipliers out of 3 … 10, at most one of the two
##          giveaways 5 and 10:            t = 7: 21 · 42 · 49 · 56 · 63
##   band 5 past the ten times and the tens of the table — two out of 11 … 19,
##          then 20/30/40, 50/60, 70/80/90:  t = 7: 84 · 126 · 210 · 420 · 560
##
## The two others of a row are never a multiple of t.  One is the neighbour's
## product (54 = 6 × 9 beside 7 × 9 = 63: the row above or below it on the table
## card), the other lies close by (± 1 … ± 4; at the tens ± 10, ± 20), and in an
## even table at least one of the two is even, or odd-and-even alone would tell.
##
## No place gives it away: over the five rows the right number is the smallest, the
## middle and the largest of its three, and stands left, in the middle and right,
## each at least once and at most twice.

const RIJEN := 5
const TAFELS := [6, 7, 8, 9]
## The multipliers of band 4 that ask something, and the two that are a gift.
const KERN4 := [3, 4, 6, 7, 8, 9]
const GIFT4 := [5, 10]
const GROEP5 := [[11, 12, 13, 14], [15, 16, 17, 18, 19], [20, 30, 40], [50, 60], [70, 80, 90]]

static func maak(n: int, band: int, dag: int, nr: int) -> Dictionary:
	var t: int = TAFELS[posmod(n + nr, TAFELS.size())]
	var r := Sommen.Prng.new(n * 7919 + dag * 104729 + nr * 1299709 + band * 31)
	var keren := _keren(band, r)
	var rang := _verdeel(r)
	var kol := _verdeel(r)
	var rijen: Array = []
	for i in RIJEN:
		rijen.append({"keer": keren[i], "goed": int(keren[i]) * t, "kol": kol[i], "rang": rang[i],
			"zaad": n * 6151 + dag * 15485863 + nr * 32452843 + band * 97 + i * 49979687})
	var tafel := t
	return {"t": t, "rijen": rijen, "vragen": [{"soort": "beeld", "icoon": "🧗",
		"zin": "Wat zit in de tafel van %d?" % t, "goed": rijen[RIJEN - 1]["goed"],
		"juist": func(w) -> bool: return in_tafel(tafel, w)}]}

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
	var pot := KERN4.duplicate()
	_schud(pot, r)
	if r.volgende() < 0.7:
		uit = pot.slice(0, RIJEN - 1)
		uit.append(GIFT4[_trek(r, GIFT4.size())])
	else:
		uit = pot.slice(0, RIJEN)
	uit.sort()
	return uit

## Five times 0, 1 or 2, each at least once and at most twice, in any order.
static func _verdeel(r: Sommen.Prng) -> Array:
	var uit: Array = [0, 1, 2]
	var erbij: Array = [0, 1, 2]
	_schud(erbij, r)
	uit.append(erbij[0])
	uit.append(erbij[1])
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
