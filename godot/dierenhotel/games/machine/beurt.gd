extends RefCounted
class_name MachineBeurt
## De gekke wasmachine — de getallen en de zinnen van één beurt (wasserij;
## MINIGAMES-RESEARCH.md §1 #10, "De Raadmachine").  Puur en statisch: geen
## wereld, geen ctx, zodat de tests elke groep, elk aantal gasten en elke dag
## kunnen aflopen zonder dat er een beurt loopt.
##
## HET REKENEN IS VAN HET SPEL ZELF; `core/sommen.gd` blijft bevroren (alleen
## `Sommen.Prng` wordt gelezen).  Een FUNCTIEMACHINE: de wasmachine doet met
## elk stapeltje sokken hetzelfde (de regel).  Twee voorbeelden blijven op de
## machine staan (3 → 21, 5 → 35); een derde stapel gaat erin: wat komt eruit?
## Het kind leidt de regel af uit de voorbeelden en past hem toe.
##
##   groep 3 (vloer)  + k (k 2 … 5), uitkomst ≤ 20           (2 → 5, 4 → 7, 9 → 12)
##   groep 4  "keer"  × k (alle tafels 2 … 10), in = N + 2     (3 → 21, 5 → 35, 8 → 56)
##            "plus"  + k (k 6 … 19), over het tiental, ≤ 100  (4 → 21, 15 → 32, 47 → 64)
##            "min"   − k (k 6 … 19), met lenen                (25 → 12, 38 → 25, 52 → 39)
##   groep 5  "twee"  × k + r (k 2 … 9, r 1 … 9)               (2 → 17, 4 → 31, 6 → 45)
##            "terug" × k, maar nu omgekeerd: "56 kwam eruit, wat ging erin?" → 8
##
## Eén schaalregel (AGENTS.md §1): bij keer/twee/terug gaat er N + 2 in, dus de
## uitkomst is k·N + 2k (+ r); bij plus/min is de ingang 7·N + r.  Twee
## voorbeelden leggen de regel ÉÉN keer vast: × k past nooit ook als + d (dat
## kan alleen bij × 1), en twee punten bepalen × k + r helemaal.
## De drie foute keuzes zijn klassieke vergissingen (opgeteld in plaats van
## keer, een rij van de tafel te veel of te weinig, het tiental vergeten, de
## kleinste van de grootste, verkeerd om).  Een fout antwoord: geen hulp,
## dezelfde vraag blijft (`Ui.misser`); de machine draait pas na het goede.

const ZAAD := 62011

## The pictogram of the game: on the card, the entry button, the strip and the
## task card (🧦 1F9E6 was in the emoji subset of `fonts/tekens.txt` already).
const ICOON := "🧦"
const T_NAAM := "De gekke wasmachine"
const T_KNOP := "Wasmachine"                    ## the entry button on the machine
const T_TAAK := "Ontdek de regel van de wasmachine"  ## the task card (≤ 6 words)
const T_LEEG := "nog geen gasten"               ## the bubble when nobody has a bed yet
## The card's sentences WITHOUT the pictogram (the card puts 🧦 in front: with
## it 8 words and ≤ 34 characters, HOTEL.md §9).  The number is in the sentence
## (line 2 of "Wat moet ik doen?") AND on the stack at the machine's mouth.
const T_UIT := "Wat komt eruit als er %d ingaan?"
const T_IN := "Wat gaat erin als er %d uitkomen?"
const T_STROOK := "kies een getal"

const SOORTEN_4 := ["keer", "plus", "keer", "min"]   ## × twice as often: all tafels
const SOORTEN_5 := ["twee", "terug"]

## The highest number a distractor may show per band.
const PLAFOND := {3: 30, 4: 100, 5: 100}

# ------------------------------------------------------------------ de beurt

## One turn: {band, n, dag, nr, soort, k, r, voorbeelden [[x, y], [x, y]],
## in, uit, vraag ("uit" = what comes out, "in" = what went in), goed,
## liever (the three slips), keuzes (four, in a fixed order), regel}.
## The same arguments always give the same turn (a reload asks the same
## question with the same four numbers in the same order).
static func maak(n: int, band: int, dag: int, nr := 0) -> Dictionary:
	var b_ := clampi(band, 3, 5)
	var nn := clampi(n, 1, 8)
	var rng := Sommen.Prng.new(ZAAD * 31 + dag * 977 + nr * 7919 + b_ * 53 + nn * 7)
	var soort := "plus"
	if b_ == 4:
		soort = str(SOORTEN_4[_kies(rng, SOORTEN_4.size())])
	elif b_ >= 5:
		soort = str(SOORTEN_5[_kies(rng, SOORTEN_5.size())])
	var k := 0
	var r := 0
	var c := 0
	var x1 := 0
	var x2 := 0
	match soort:
		"keer", "terug":
			k = (2 + _kies(rng, 9)) if soort == "keer" else (3 + _kies(rng, 7))
			c = _invoer(rng, nn)
			var paar := _twee_uit(rng, range(2, 11), c)
			x1 = paar[0]
			x2 = paar[1]
		"twee":
			k = 2 + _kies(rng, 8)
			r = 1 + _kies(rng, 9)
			c = _invoer(rng, nn)
			# two examples one or two apart: the step k reads off directly
			var paren: Array = []
			for a in range(1, 9):
				for g in [1, 2]:
					if a + g <= 9 and a != c and a + g != c:
						paren.append([a, a + g])
			var paar: Array = paren[_kies(rng, paren.size())]
			x1 = paar[0]
			x2 = paar[1]
		"min":
			k = _k_zonder_tien(rng)
			c = 7 * nn + 20 + _kies(rng, 10)
			@warning_ignore("integer_division")
			c = (c / 10) * 10 + _kies(rng, k % 10)       # ones < k's ones: borrow
			x1 = 20 + _kies(rng, 10)
			if x1 == c:
				x1 = 21 if c == 20 else 20
			x2 = 30 + _kies(rng, 20)
			if x2 == c:
				x2 += 1
		_:
			if b_ <= 3:
				k = 2 + _kies(rng, 4)
				c = nn + 5 + _kies(rng, 3)
				x1 = 1 + _kies(rng, 4)
				x2 = x1 + 2 + _kies(rng, 3)
				if x2 == c:
					x2 += 1
			else:
				k = _k_zonder_tien(rng)
				c = 7 * nn + 10 + _kies(rng, 10)
				var laag := 10 - k % 10
				@warning_ignore("integer_division")
				c = (c / 10) * 10 + laag + _kies(rng, 10 - laag)   # ones + ones ≥ 10
				while c + k > 100:
					c -= 10
				x1 = 2 + _kies(rng, 8)
				x2 = 11 + _kies(rng, 20)
				if x2 == c:
					x2 += 1
	var b := {"band": b_, "n": nn, "dag": dag, "nr": nr, "soort": soort, "k": k, "r": r}
	var y1 := toepas(b, x1)
	var y2 := toepas(b, x2)
	var uit := toepas(b, c)
	b["voorbeelden"] = [[x1, y1], [x2, y2]]
	b["in"] = c
	b["uit"] = uit
	b["vraag"] = "in" if soort == "terug" else "uit"
	b["goed"] = c if soort == "terug" else uit
	b["regel"] = (T_IN % uit) if soort == "terug" else (T_UIT % c)
	b["liever"] = afleiders(b)
	b["keuzes"] = schud([int(b["goed"])] + (b["liever"] as Array), rng)
	return b

## What the machine makes of `x` (the rule of the turn, always forward: in a
## "terug" turn the machine still does × k, the child turns it round).
static func toepas(b: Dictionary, x: int) -> int:
	var k := int(b.get("k", 0))
	match str(b.get("soort", "")):
		"keer", "terug":
			return k * x
		"twee":
			return k * x + int(b.get("r", 0))
		"min":
			return x - k
		_:
			return x + k

## The rule as the machine's sign shows it AFTER a right answer ("× 7",
## "+ 17", "− 13", "× 7 + 3").  Never before: it would be the answer's recipe.
static func regel_bord(b: Dictionary) -> String:
	var k := int(b.get("k", 0))
	match str(b.get("soort", "")):
		"keer", "terug":
			return "× %d" % k
		"twee":
			return "× %d + %d" % [k, int(b.get("r", 0))]
		"min":
			return "− %d" % k
		_:
			return "+ %d" % k

# ------------------------------------------------------------------ de afleiders

## The classic slips of this turn, most telling first (not yet filtered).
static func vergissingen(b: Dictionary) -> Array:
	var goed := int(b.get("goed", 0))
	var k := int(b.get("k", 0))
	var r := int(b.get("r", 0))
	var c := int(b.get("in", 0))
	var uit := int(b.get("uit", 0))
	var vb: Array = b.get("voorbeelden", [[0, 0], [0, 0]])
	var d1 := int(vb[0][1]) - int(vb[0][0])     # the first example read as "+ d"
	match str(b.get("soort", "")):
		"keer":
			return [c + k, k * (c + 1), k * (c - 1), c + d1, goed + 10, goed - 10,
				goed + 1, goed - 1, goed + 2, goed - 2]
		"twee":
			return [k * c, k * (c + 1) + r, k * (c - 1) + r, c + d1, goed + 10,
				goed - 10, goed + 1, goed - 1, goed + 2, goed - 2]
		"terug":
			return [c + 1, c - 1, k, uit - d1, c + 2, c - 2, c + 3, c - 3]
		"min":
			return [goed + 10, cijfer_fout(c, k), c + k, goed - 10, goed + 1,
				goed - 1, goed + 2, goed - 2]
		_:
			if int(b.get("band", 4)) <= 3:
				return [c - k, goed + 1, goed - 1, c + 1, goed + 2, goed - 2, goed + 10]
			return [goed - 10, c - k, goed + 1, goed - 1, goed + 10, goed + 2,
				goed - 2]

## "The smaller from the larger" per digit: 43 − 17 → 34 (4 − 1, 7 − 3).
static func cijfer_fout(a: int, b: int) -> int:
	@warning_ignore("integer_division")
	var tien := absi(a / 10 - b / 10)
	return tien * 10 + absi(a % 10 - b % 10)

## Three wrong numbers for the strip: the slips in order, each ≥ 1, under the
## band's ceiling, all different and never the answer; `overslaan` holds back
## numbers already shown (the new choices after a nap).  Topped up with
## neighbours when the slips run out.  Never a number that stands on the
## machine already (`op_het_bord`): a wrong 35 next to the slip `5 ▸ 35` could
## be struck out without working out the rule (review 2026-12-11).
static func afleiders(b: Dictionary, overslaan: Array = []) -> Array:
	var goed := int(b.get("goed", 0))
	var plafond := int(PLAFOND.get(int(b.get("band", 4)), 100))
	var bord := op_het_bord(b)
	var uit: Array = []
	var kandidaten: Array = vergissingen(b)
	for i in [10, 20, 30]:                      # the same last digit first
		kandidaten.append(goed + i)
		kandidaten.append(goed - i)
	for i in range(1, 25):
		kandidaten.append(goed + i)
		kandidaten.append(goed - i)
	# the slips split per side of the answer, most telling first
	var onder: Array = []
	var boven: Array = []
	for v in kandidaten:
		var g := int(v)
		if g < 1 or g > plafond or g == goed or overslaan.has(g) or bord.has(g):
			continue
		if g < goed and not onder.has(g):
			onder.append(g)
		elif g > goed and not boven.has(g):
			boven.append(g)
	# how many wrong numbers lie BELOW the answer comes from the turn's seed
	# (0 … 3, each as likely): the answer is not given away by its rank among
	# the four, and never by sitting exactly halfway between two of them.
	var nb := mini(plek_onder(b), onder.size())
	var na := mini(3 - nb, boven.size())
	nb = mini(3 - na, onder.size())
	for v in onder:
		if uit.size() >= nb:
			break
		if not uit.has(2 * goed - int(v)):
			uit.append(int(v))
	for v in boven:
		if uit.size() >= nb + na:
			break
		if not uit.has(2 * goed - int(v)):
			uit.append(int(v))
	for v in onder + boven:                     # a side ran short: any slip
		if uit.size() >= 3:
			break
		if not uit.has(int(v)):
			uit.append(int(v))
	for v in overslaan:
		if uit.size() >= 3:
			break
		if int(v) != goed and not uit.has(int(v)):
			uit.append(int(v))
	return uit

## Every number the machine shows before the answer: both examples (in and
## out) and the question's given number (what goes in, or in "terug" what
## came out).
static func op_het_bord(b: Dictionary) -> Array:
	var uit: Array = []
	for p in b.get("voorbeelden", []):
		for v in p:
			if not uit.has(int(v)):
				uit.append(int(v))
	var gegeven := int(b.get("uit", 0)) if str(b.get("vraag", "uit")) == "in" else int(b.get("in", 0))
	if not uit.has(gegeven):
		uit.append(gegeven)
	return uit

## The four choices after `wissel` naps against guessing on this question
## (`ui/dutje.gd`, owner 2026-11-19: "1 na dutje"): the right answer with the
## next slips in line after an odd number of naps, the old three again after
## an even number; always in an order of its own, the same after a reload.
static func keuzes_na_dutje(b: Dictionary, wissel: int) -> Array:
	if wissel <= 0:
		return (b.get("keuzes", []) as Array).duplicate()
	var oud: Array = b.get("liever", [])
	var fout: Array = oud.duplicate() if wissel % 2 == 0 else afleiders(b, oud)
	var goed := int(b.get("goed", 0))
	return schud([goed] + fout.slice(0, 3), Sommen.Prng.new(goed * 31 + wissel * 7919 + 1))

# ------------------------------------------------------------------ hulpjes

## A fixed shuffle of the four choices (Fisher–Yates on the turn's own
## generator): the same turn always shows the same order.
static func schud(lijst: Array, rng) -> Array:
	var uit := lijst.duplicate()
	for i in range(uit.size() - 1, 0, -1):
		var j := _kies(rng, i + 1)
		var t = uit[i]
		uit[i] = uit[j]
		uit[j] = t
	return uit

## How many of the three wrong numbers lie below the answer (0 … 3), fixed by
## the turn's own day, N, band and number: the same turn, the same strip.
static func plek_onder(b: Dictionary) -> int:
	var rng := Sommen.Prng.new(ZAAD + int(b.get("dag", 0)) * 131 + int(b.get("n", 0)) * 17
		+ int(b.get("band", 4)) * 7 + int(b.get("nr", 0)) * 3 + int(b.get("goed", 0)) * 11)
	return _kies(rng, 4)

## The number that goes in for × k (and comes out of "terug"): it grows with
## the guests but the day picks it, 2 … 6 for one guest up to 6 … 10 for eight.
static func _invoer(rng, nn: int) -> int:
	@warning_ignore("integer_division")
	return mini(10, 2 + nn / 2 + _kies(rng, 5))

static func _kies(rng, n: int) -> int:
	if n <= 1:
		return 0
	return mini(n - 1, int(floor(float(rng.volgende()) * float(n))))

## k for + and − in groep 4: 6 … 19 without 10 (so there is always a ten to
## cross or to borrow from).
static func _k_zonder_tien(rng) -> int:
	var lijst := [6, 7, 8, 9, 11, 12, 13, 14, 15, 16, 17, 18, 19]
	return int(lijst[_kies(rng, lijst.size())])

## Two different examples from `pool`, never `mijd` (the question's own
## input), smallest first.
static func _twee_uit(rng, pool: Array, mijd: int) -> Array:
	var vrij: Array = []
	for v in pool:
		if int(v) != mijd:
			vrij.append(int(v))
	var a: int = vrij[_kies(rng, vrij.size())]
	vrij.erase(a)
	var b: int = vrij[_kies(rng, vrij.size())]
	return [mini(a, b), maxi(a, b)]

## The sentence as the card shows it: the pictogram first.
static func zin(b: Dictionary) -> String:
	return "%s %s" % [ICOON, str(b.get("regel", ""))]

## True when `antwoord` is the answer of `b`.
static func keur(b: Dictionary, antwoord: int) -> bool:
	return int(b.get("goed", -1)) == antwoord
