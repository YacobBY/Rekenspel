class_name TorenklokBeurt
extends RefCounted
## De torenklok — the maths, pure and static (`docs/ontwerp/tien-kamers.md`, spec
## `.fanout/specs/godot/games-i-torenklok.md`).
##
## Two questions, both answered by setting a display of two wheels (hours,
## minutes) and pulling the bell rope:
##   1. the dial shows a time: set the display to it;
##   2. a sign says how much later — or, now and then, EARLIER: the dial keeps its
##      OLD time, set the new one.
##
## Times are minutes since midnight (band 4: since twelve, `uur` 1..12).  An
## answer is what stands on the display, as a child reads it: "3:45", "15:20".
##
## Per question, for the picture (never `goed`):
##   wijzer   what the dial shows, minutes
##   later    what the sign adds, minutes (0 = no sign, negative = so much earlier)
##   begin    [hour index, minute index] the wheels start on
## and per turn `uren` / `minuten` (the numbers on the wheels) and `hemel`
## ("" band 4, else "zon" | "maan": which half of the day the dial means).

const KWART := [0, 15, 30, 45]
## The quarter of question 1: seven in a ring with one whole hour in it, and a
## step (a day 1, a turn 3) that never lands on it twice in a row.
const KWART_RING := [45, 15, 30, 0, 15, 45, 30]
## Band 5: the hours that are surely day or surely night — at six and seven the
## sun and the moon could both be right.
const UREN_5 := [15, 9, 21, 13, 2, 17, 11, 22, 14, 4, 20, 8, 16, 0, 10, 23, 12, 3, 5, 1]
const ZON_VAN := 7
const ZON_TOT := 19

const HALF_UUR := -30
const HEEL_UUR := -60

static func maak(n: int, band: int, dag: int, nr: int) -> Dictionary:
	return _groep5(n, dag, nr) if band >= 5 else _groep4(n, dag, nr)

# ------------------------------------------------------------- groep 4 (eind)

## Twelve-hour digits and quarters; the later time across the hour at least
## every other turn, and never one step of a wheel away.
static func _groep4(n: int, dag: int, nr: int) -> Dictionary:
	var r := Sommen.Prng.new(n * 7919 + dag * 104729 + nr * 1299709 + 4)
	var uur := 1 + posmod(3 * n + dag + 5 * nr, 12)
	var m: int = KWART_RING[posmod(2 * n + dag + 3 * nr, KWART_RING.size())]
	var nu := (uur % 12) * 60 + m
	var kan: Array = []
	for d in [15, 30, 45, 75]:
		var over: bool = m + d >= 60
		if stappen(nu, nu + d, 4) >= 2 and (over or posmod(dag + nr, 2) == 0):
			kan.append(d)
	# more than an hour (75) is the hard one: only now and then, or when nothing else goes
	# over the hour (a third of all turns until the play round of 2026-12-31)
	if kan.size() > 1 and r.volgende() < 0.7:
		kan.erase(75)
	var later: int = kan[int(r.volgende() * kan.size())]
	var terug := _eerder_4(n, dag, nr, m)
	if terug != 0:
		later = terug
	return _beurt(4, nu, later, _begin(nu, 4, r), "")

## Groep 4 now and then goes back: half an hour or a whole one, no other step (0 = no).
## Drawn apart from the rest, so a turn without it is the turn it always was.  Half an
## hour that stays inside the hour only where the turn before or after goes over it.
static func _eerder_4(n: int, dag: int, nr: int, m: int) -> int:
	var r := Sommen.Prng.new(n * 6007 + dag * 15485863 + nr * 32452843 + 44)
	r.volgende()
	if r.volgende() >= 0.2:
		return 0
	if r.volgende() < 0.35:
		return HEEL_UUR
	return HALF_UUR if m < 30 or posmod(dag + nr, 2) == 0 else HEEL_UUR

# ------------------------------------------------------------------- groep 5

## The 24-hour time, minutes per five; the other time always across the hour.  One turn
## in three goes back: `45 minuten eerder`.
static func _groep5(n: int, dag: int, nr: int) -> Dictionary:
	var r := Sommen.Prng.new(n * 7919 + dag * 104729 + nr * 1299709 + 5)
	var uur: int = UREN_5[posmod(3 * n + 7 * dag + 5 * nr, UREN_5.size())]
	var m := 5 * (1 + posmod(4 * n + 7 * dag + 5 * nr, 11))
	var nu := uur * 60 + m
	var terug := posmod(n + dag + nr, 3) == 1
	var kan: Array = []
	for d in range(20, 100, 5):
		if d != 60 and (d > m if terug else m + d >= 60):
			kan.append(-d if terug else d)
	var later: int = kan[int(r.volgende() * kan.size())]
	return _beurt(5, nu, later, _begin(nu, 5, r), "zon" if is_dag(uur) else "maan")

# --------------------------------------------------------------- hulpstukken

static func uren(band: int) -> Array:
	return range(0, 24) if band >= 5 else range(1, 13)

static func minuten(band: int) -> Array:
	return range(0, 60, 5) if band >= 5 else KWART

static func is_dag(uur: int) -> bool:
	return uur >= ZON_VAN and uur < ZON_TOT

## The day a wheel goes round in: twelve hours or twenty-four.
static func rond(band: int) -> int:
	return 1440 if band >= 5 else 720

## [hour index, minute index] of a time on the two wheels.
static func op_wielen(tijd: int, band: int) -> Array:
	var t := posmod(tijd, rond(band))
	var stap := 5 if band >= 5 else 15
	var u := int(t / 60.0)
	return [u if band >= 5 else posmod(u - 1, 12), int((t % 60) / float(stap))]

## What the display says: "3:45".
static func tekst(tijd: int, band: int) -> String:
	var w := op_wielen(tijd, band)
	return op_scherm(int(w[0]), int(w[1]), band)

static func op_scherm(ui: int, mi: int, band: int) -> String:
	var u := uren(band)
	var m := minuten(band)
	return "%d:%02d" % [u[posmod(ui, u.size())], m[posmod(mi, m.size())]]

## How many rows the wheels have to turn from one time to the other.
static func stappen(van: int, naar: int, band: int) -> int:
	var a := op_wielen(van, band)
	var b := op_wielen(naar, band)
	return _af(int(a[0]), int(b[0]), uren(band).size()) + _af(int(a[1]), int(b[1]), minuten(band).size())

static func _af(a: int, b: int, rond_: int) -> int:
	var d := posmod(a - b, rond_)
	return mini(d, rond_ - d)

## Where the wheels stand at first: BOTH off.  Band 5: five to seven hours off,
## so as far from 15 as from 3 — where they start says nothing about the half
## of the day.
static func _begin(nu: int, band: int, r: Sommen.Prng) -> Array:
	var goed := op_wielen(nu, band)
	var u := uren(band).size()
	var m := minuten(band).size()
	var du := 5 + int(r.volgende() * 3.0) if band >= 5 else 2 + int(r.volgende() * 4.0)
	if band < 5 and r.volgende() < 0.5:
		du = -du
	var dm := 2 + int(r.volgende() * 4.0) if band >= 5 else 1 + int(r.volgende() * 3.0)
	return [posmod(int(goed[0]) + du, u), posmod(int(goed[1]) + dm, m)]

static func zin(later: int, band: int) -> String:
	if later >= 0:
		return "Hoe laat is het %d minuten later?" % later
	if band < 5:
		# (one line on a phone; "Hoe laat was het een half uur eerder?" is also a word too
		# long, HOTEL.md §9)
		return "Welke tijd is een uur eerder?" if later == HEEL_UUR else "Welke tijd is een half uur eerder?"
	return "Welke tijd is %d minuten eerder?" % -later

static func _beurt(band: int, nu: int, later: int, begin: Array, hemel: String) -> Dictionary:
	# the display still says the time of question 1: from there the child counts on (or
	# back).  Only for a whole hour the wheels are turned away again: else the answer would
	# be a single tap, never less than two rows
	var staat := op_wielen(nu, band)
	if stappen(nu, nu + later, band) < 2:
		staat = [posmod(int(staat[0]) + 2, uren(band).size()), posmod(int(staat[1]) + 1, minuten(band).size())]
	return {"band": band, "uren": uren(band), "minuten": minuten(band), "hemel": hemel, "vragen": [
		{"soort": "beeld", "icoon": "🕒", "zin": "Hoe laat is het op de klok?",
			"goed": tekst(nu, band), "wijzer": nu, "later": 0, "begin": begin},
		{"soort": "beeld", "icoon": "🕒" if later > 0 else "⏪", "zin": zin(later, band),
			"goed": tekst(nu + later, band), "wijzer": nu, "later": later, "begin": staat}]}
