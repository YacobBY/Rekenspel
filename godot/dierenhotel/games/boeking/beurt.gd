class_name BoekingBeurt
extends RefCounted
## Het boekingsbord — de data, de nachten en de zinnen van één beurt (gang,
## 2026-12-11; MINIGAMES-RESEARCH.md §1 #7, spec games-g-boeking.md).
## Puur en statisch: geen wereld, geen ctx, zodat de tests elke groep, elk
## aantal gasten en elke dag kunnen aflopen zonder dat er een beurt loopt.
##
## HET REKENEN IS VAN HET SPEL ZELF; `core/sommen.gd` blijft bevroren.  Een
## datum is een code `maand * 100 + dag` (4 juni = 604).  Een gast komt op een
## dag aan en slaapt een aantal NACHTEN: hij gaat weg op aankomst + nachten
## (16 mei + 5 nachten = 21 mei).  Het punt is het hekpaaltje: nachten zijn de
## stukjes TUSSEN twee dagen, wie de dagen telt (16, 17, 18, 19, 20) komt één
## te vroeg uit.  N = het aantal gasten schaalt het aantal nachten (T = N + r):
##
##   groep 3  (alleen als terugval)  één week: komt op ma–do, 2 + N mod 3
##            nachten → welke dag gaat hij weg (ma + 3 → do)
##   groep 4  (EIND groep 4, de vloer)  één maand op het bord, om de beurt:
##              `datum`  komt op A, slaapt N + 1..4 nachten, over het tiental
##                       heen waar het kan: 16 + 5 → 21
##              `dag`    komt op een weekdag, slaapt 8..13 nachten (meer dan
##                       een week): ma + 9 → wo
##   groep 5  over het eind van de maand heen (de lengte van de maand telt):
##              `maand`  29 mei + 6 nachten → 4 juni
##              `weken`  komt 25 mei, blijft twee weken (14 nachten) → 8 juni
##            en een tweede kaart, omgekeerd: komt 27 april, tot 3 mei →
##            hoeveel nachten?  (6)
##
## De afleiders zijn de bekende vergissingen (`liever`): de dagen geteld in
## plaats van de nachten (één te vroeg), één te ver, het tiental verkeerd, de
## maand van 30 en 31 dagen verwisseld, de maand niet omgeslagen ("35 mei"),
## één week in plaats van twee, en bij de nachten het gewone aftreksommetje
## (27 − 3 = 24).  Een fout antwoord: geen hulp, dezelfde vraag blijft.

const ZAAD := 52817

## The pictograms: 📅 the card about a date or a day, 🌙 the card about
## nights, 🛎 the second line (who arrives when).  All in `fonts/tekens.txt`.
const ICOON := "📅"
const NACHT := "🌙"
const KOMT := "🛎"
const KNOP_ICOON := "📅"
const T_NAAM := "Het boekingsbord"
const T_KNOP := "Boekingen"                    ## the entry button on the board
const T_TAAK := "Zet de gasten op het bord"    ## the task card (≤ 6 words)
const T_LEEG := "nog geen gasten"              ## the bubble when nobody has a bed yet
## The card sentences, without the pictogram (the card puts it in front: with
## it each is ≤ 8 words and ≤ 40 characters, HOTEL.md §9).
const T_DATUM := "Op welke datum gaat de gast weg?"
const T_DAG := "Op welke dag gaat de gast weg?"
const T_NACHTEN := "Hoeveel nachten slaapt de gast hier?"

const MAANDEN := ["januari", "februari", "maart", "april", "mei", "juni", "juli",
	"augustus", "september", "oktober", "november", "december"]
const MAANDEN_KORT := ["jan", "feb", "mrt", "apr", "mei", "jun", "jul", "aug", "sep",
	"okt", "nov", "dec"]
## No leap year: februari always has 28 days on the board.
const LENGTE := [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31]
const DAGEN := ["maandag", "dinsdag", "woensdag", "donderdag", "vrijdag", "zaterdag",
	"zondag"]
const DAGEN_KORT := ["ma", "di", "wo", "do", "vr", "za", "zo"]

const SOORTEN_4 := ["datum", "dag", "datum"]
const SOORTEN_5 := ["maand", "maand", "weken"]

# ------------------------------------------------------------------ de beurt

## The whole turn from N, the band and the day (and the number of the turn on
## that day): {band, N, dag, nr, soort, maand, eerste, aankomst, nachten,
## vertrek, vraag, goed, liever, keuzes, regel, uitleg} and for groep 5 also
## {aankomst2, vertrek2, nachten2, vraag2, goed2, liever2, keuzes2, regel2,
## uitleg2}.  `vraag` is "datum" (the answer a date code), "dag" (a weekday
## 0 = maandag) or "nachten".  The same arguments always give the same turn.
static func maak(n: int, band: int, dag: int, nr := 0) -> Dictionary:
	band = clampi(band, 3, 5)
	n = clampi(n, 1, 8)
	var rng := Sommen.Prng.new(ZAAD * 31 + dag * 977 + nr * 131 + band * 53 + n * 7)
	var soort := soort_van(band, nr, dag)
	var maand := 1 + _kies(rng, 12)
	var lengte := lengte_van(maand)
	var eerste := _kies(rng, 7)                 # the weekday of the 1st, 0 = maandag
	var nachten := 0
	var a := 1
	var vraag := "datum"
	match band:
		3:
			vraag = "dag"
			nachten = 2 + n % 3
			# arrives on a weekday so that he leaves before the week is out
			var w := _kies(rng, 7 - nachten)
			a = 1 + posmod(w - eerste, 7)
		4:
			if soort == "dag":
				vraag = "dag"
				nachten = 8 + (n + _kies(rng, 6)) % 6
				a = 1 + _kies(rng, lengte - nachten)
			else:
				nachten = n + 1 + _kies(rng, 4)
				var over: Array = []
				var alle: Array = []
				# leave at least two days of the month after him, so that a day
				# too late is still on the board
				for d in range(1, lengte - nachten - 1):
					alle.append(d)
					if d % 10 + nachten % 10 >= 10:
						over.append(d)        # across the ten: 16 + 5 → 21
				var uit: Array = over if not over.is_empty() else alle
				a = int(uit[_kies(rng, uit.size())])
		_:
			if soort == "weken":
				nachten = 14
				a = lengte - 12 + (n + _kies(rng, 4)) % 12
			else:
				nachten = n + 3 + _kies(rng, 3)
				a = lengte - _kies(rng, mini(nachten - 1, 6))
	var aankomst := code(maand, a)
	var vertrek := na_nachten(aankomst, nachten)
	var b := {"band": band, "N": n, "dag": dag, "nr": nr, "soort": soort,
		"maand": maand, "eerste": eerste, "aankomst": aankomst, "nachten": nachten,
		"vertrek": vertrek, "vraag": vraag}
	if vraag == "dag":
		b["goed"] = weekdag_na(weekdag(aankomst, eerste), nachten)
		b["regel"] = T_DAG
		b["uitleg"] = uitleg_dag(weekdag(aankomst, eerste), nachten)
	else:
		b["goed"] = vertrek
		b["regel"] = T_DATUM
		b["uitleg"] = uitleg_weken(aankomst) if soort == "weken" else uitleg_datum(aankomst, nachten)
	b["liever"] = afleiders(b, 1)
	b["keuzes"] = schud([b["goed"]] + (b["liever"] as Array), rng)
	if band >= 5:
		var n2 := n + 2 + _kies(rng, 4)
		if n2 == nachten:
			n2 += 1
		var a2 := lengte - _kies(rng, mini(n2 - 1, 6))
		var aankomst2 := code(maand, a2)
		var vertrek2 := na_nachten(aankomst2, n2)
		b["aankomst2"] = aankomst2
		b["nachten2"] = n2
		b["vertrek2"] = vertrek2
		b["vraag2"] = "nachten"
		b["goed2"] = n2
		b["regel2"] = T_NACHTEN
		b["uitleg2"] = uitleg_nachten(aankomst2, vertrek2)
		b["liever2"] = afleiders(b, 2)
		b["keuzes2"] = schud([n2] + (b["liever2"] as Array), rng)
	return b

## Which kind of turn: groep 4 goes datum → dag → datum, groep 5 maand →
## maand → weken (from the day, so the first turn of a day differs).
static func soort_van(band: int, nr: int, dag: int) -> String:
	match band:
		3:
			return "week"
		4:
			return SOORTEN_4[posmod(nr + dag, SOORTEN_4.size())]
		_:
			return SOORTEN_5[posmod(nr + dag, SOORTEN_5.size())]

# ------------------------------------------------------------------ datums

static func code(maand: int, d: int) -> int:
	return maand * 100 + d

static func maand_van(c: int) -> int:
	@warning_ignore("integer_division")
	return c / 100

static func dag_van(c: int) -> int:
	return c % 100

static func lengte_van(maand: int) -> int:
	return int(LENGTE[posmod(maand - 1, 12)])

static func volgende_maand(maand: int) -> int:
	return 1 if maand >= 12 else maand + 1

## A date plus a number of nights: the date he leaves (over the end of the
## month, december → januari).
static func na_nachten(c: int, nachten: int) -> int:
	var m := maand_van(c)
	var d := dag_van(c) + nachten
	while d > lengte_van(m):
		d -= lengte_van(m)
		m = volgende_maand(m)
	return code(m, d)

## The nights between arriving and leaving (the leaving date after the
## arriving one, at most a month further).
static func nachten_tussen(van: int, tot: int) -> int:
	if maand_van(van) == maand_van(tot):
		return dag_van(tot) - dag_van(van)
	return lengte_van(maand_van(van)) - dag_van(van) + dag_van(tot)

## The weekday (0 = maandag) of a date in the board's first month, whose 1st
## falls on `eerste`; a date in the month after it runs on.
static func weekdag(c: int, eerste: int, maand := 0) -> int:
	var d := dag_van(c)
	if maand > 0 and maand_van(c) != maand:
		d += lengte_van(maand)
	return posmod(eerste + d - 1, 7)

static func weekdag_na(w: int, nachten: int) -> int:
	return posmod(w + nachten, 7)

# ------------------------------------------------------------------ afleiders

## The three distractors of card 1 (`kaart` 1) or card 2 (groep 5), without
## the values in `overslaan` (the ones shown before a nap).
##
## Never the value before AND the value after the answer together (verification
## 2026-12-11: the answer was "the middle of three in a row").  Review golf3: with
## "a day early" ALWAYS on the strip and "a day late" never, the answer was just
## as findable — always the later of the only two days in a row, on card 2
## always the smallest number.  So the turn's own generator decides: the
## telling neighbour (40 %: on card 1 the day before — the days counted instead
## of the nights, the slip this game is about —, on card 2 one night more — both
## ends counted), the other neighbour (30 %) or neither (30 %); and how many of the three
## stand below the answer, so the answer is the smallest, the second, the third
## or the largest about as often.  Each side takes the known slips in their
## order (`kandidaten`).  The same turn always gives the same three (R2).
static func afleiders(b: Dictionary, kaart := 1, overslaan: Array = []) -> Array:
	var goed := int(b.get("goed" if kaart == 1 else "goed2", -1))
	var buren := _buren(b, kaart, goed)
	var voor := int(buren[0])
	var na := int(buren[1])
	var rng := Sommen.Prng.new(_zaad(b) + kaart * 7919 + 101)
	var keuze := _kies(rng, 10)
	var hoofd := na if kaart == 2 else voor
	var ander := voor if kaart == 2 else na
	var buur := hoofd if keuze < 4 else (ander if keuze < 7 else -1)
	var plek := _kies(rng, 4)
	if buur == voor:
		plek = 1 + _kies(rng, 3)
	elif buur == na:
		plek = _kies(rng, 3)
	var kand := kandidaten(b, kaart)
	var sleutel := _sleutel(b, kaart, goed)
	var onder: Array = []
	var boven: Array = []
	for v in kand:
		var x := int(v)
		if x == goed or x == voor or x == na or overslaan.has(x) or onder.has(x) or boven.has(x):
			continue
		if _sleutel(b, kaart, x) < sleutel:
			onder.append(x)
		else:
			boven.append(x)
	var uit: Array = []
	var laag := 0
	if buur != -1 and kand.has(buur) and not overslaan.has(buur):
		uit.append(buur)
		if buur == voor:
			laag = 1
	for x in onder:
		if laag >= plek or uit.size() >= 3:
			break
		uit.append(x)
		laag += 1
	for x in boven:
		if uit.size() >= 3:
			break
		uit.append(x)
	for x in onder:
		if uit.size() >= 3:
			break
		if not uit.has(x):
			uit.append(x)
	# short of slips (after a nap): a neighbour after all, never both
	for x in [voor, na]:
		if uit.size() >= 3:
			break
		if kand.has(x) and not overslaan.has(x) and not uit.has(voor) and not uit.has(na):
			uit.append(x)
	return uit

## The turn's own seed, as `maak` makes it (N, band, day, number of the day).
static func _zaad(b: Dictionary) -> int:
	return ZAAD * 31 + int(b.get("dag", 0)) * 977 + int(b.get("nr", 0)) * 131 \
		+ int(b.get("band", 4)) * 53 + int(b.get("N", 1)) * 7

## Where a value stands among the others: a number, a weekday (maandag first) or
## a date code (month · 100 + day, "35 mei" before "1 juni").
static func _sleutel(_b: Dictionary, _kaart: int, v: int) -> int:
	return v

## [the value one before, the value one after] the answer `goed`: a number,
## a weekday (0..6, round the week) or a date code (round the month end).
static func _buren(b: Dictionary, kaart: int, goed: int) -> Array:
	if kaart == 2:
		return [goed - 1, goed + 1]
	if str(b.get("vraag", "datum")) == "dag":
		return [posmod(goed - 1, 7), posmod(goed + 1, 7)]
	var m := maand_van(goed)
	var d := dag_van(goed)
	var voor := code(m, d - 1)
	if d <= 1:
		var mv := m - 1 if m > 1 else 12
		voor = code(mv, lengte_van(mv))
	return [voor, na_nachten(goed, 1)]

## Every slip in order, most telling first; `afleiders` takes them per side of
## the answer, the rest stand by for the fresh wrong choices after a nap
## (`na_dutje`).
static func kandidaten(b: Dictionary, kaart := 1) -> Array:
	var uit: Array = []
	if kaart == 2:
		var n2 := int(b.get("nachten2", 0))
		var a2 := dag_van(int(b.get("aankomst2", 0)))
		var d2 := dag_van(int(b.get("vertrek2", 0)))
		var l2 := lengte_van(maand_van(int(b.get("aankomst2", 0))))
		for v in [n2 + 1,                     # the days counted, both ends
				a2 - d2,                      # the plain sum: 27 − 3 = 24
				n2 + (30 if l2 == 31 else 31) - l2,   # a month of 30/31 swapped
				d2,                           # only the days of the new month
				l2 - a2,                      # only the nights of the old month
				n2 - 1, n2 + 2, n2 - 2, n2 + 10, n2 + 3, n2 - 3, n2 + 4, n2 - 4]:
			var x := int(v)
			if x >= 1 and x <= 40 and not uit.has(x):
				uit.append(x)
		return uit
	var vraag := str(b.get("vraag", "datum"))
	var nachten := int(b.get("nachten", 0))
	var aankomst := int(b.get("aankomst", 0))
	var m := maand_van(aankomst)
	var a := dag_van(aankomst)
	var l := lengte_van(m)
	if vraag == "dag":
		var w := weekdag(aankomst, int(b.get("eerste", 0)))
		var g := weekdag_na(w, nachten)
		for v in [g + 6, g + 1, w, g + 2, g + 5, g + 3, g + 4]:   # a day early, late, the arrival day
			var x := posmod(int(v), 7)
			if not uit.has(x):
				uit.append(x)
		return uit
	var v := a + nachten
	if int(b.get("band", 4)) <= 4:
		for x in [v - 1, v + 1, v - 10, v + 10, v + 2, v - 2, v + 3, v - 3, v + 11, v - 9,
				v + 4, v - 4, v + 5, v - 5]:
			if x > a and x <= l and not uit.has(code(m, x)):
				uit.append(code(m, x))
		return uit
	# groep 5: over the month end
	var mv := volgende_maand(m)
	var d := v - l
	var kand: Array = []
	kand.append(_dag_terug(mv, d - 1, m))              # the days counted, a day early
	if l == 31:
		kand.append(code(mv, d + 1))                   # as if the month had 30 days
	else:
		kand.append(_dag_terug(mv, d - 1, m))          # as if it had 31 days
		if l == 28:
			kand.append(_dag_terug(mv, d - 2, m))      # as if februari had 30
	kand.append(code(m, v))                            # the month not turned: "35 mei"
	if l == 28:
		kand.append(_dag_terug(mv, d - 3, m))          # ... or 31 (review golf3: after
		                                               # "35 februari", not before it)
	if nachten == 14:
		kand.append(na_nachten(aankomst, 7))           # one week instead of two
		kand.append(na_nachten(aankomst, 13))
	kand.append(code(mv, nachten))                     # counted from the 1st: "6 juni"
	kand.append(code(mv, d + 1))
	kand.append(code(mv, d + 2))
	kand.append(_dag_terug(mv, d - 2, m))
	kand.append(code(mv, d + 3))
	kand.append(code(mv, d + 7))
	kand.append(_dag_terug(mv, d - 3, m))
	for x in kand:
		if int(x) > 0 and not uit.has(int(x)):
			uit.append(int(x))
	return uit

## Day `d` of month `mv`, or when it is 0 or less the end of the month before.
static func _dag_terug(mv: int, d: int, m: int) -> int:
	if d >= 1:
		return code(mv, d)
	var l := lengte_van(m)
	if l + d < 1:
		return -1
	return code(m, l + d)

## The four choices after `wissel` naps against guessing on this question
## (`ui/dutje.gd`, owner 2026-11-19: "1 na dutje"): the right answer with the
## next slips in line (`nieuw`, made without the three shown before) — topped
## up from `oud` when there are not three new ones — after an odd number of
## naps, the old three again after an even number; always in an order of its
## own, the same after a reload.
static func na_dutje(goed: int, oud: Array, nieuw: Array, wissel: int, buren: Array = []) -> Array:
	var fout: Array = oud.duplicate() if wissel % 2 == 0 else nieuw.duplicate()
	# topped up from the old three: never the second neighbour of the answer
	# beside the first (verification 2026-12-11, open after the fix pass)
	for ronde in 2:
		for v in oud:
			if fout.size() >= 3:
				break
			if fout.has(v):
				continue
			if ronde == 0 and buren.size() == 2 and buren.has(v) \
					and (fout.has(buren[0]) or fout.has(buren[1])):
				continue
			fout.append(v)
	return schud([goed] + fout.slice(0, 3), Sommen.Lcg31.new(goed * 31 + wissel * 7919 + 1))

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

static func _kies(rng, n: int) -> int:
	if n <= 1:
		return 0
	return mini(n - 1, int(floor(float(rng.volgende()) * float(n))))

# ------------------------------------------------------------------ teksten

## A date as the child reads it: "4 juni" (and "35 mei" for the slip that
## does not turn the month).
static func datum_tekst(c: int) -> String:
	return "%d %s" % [dag_van(c), MAANDEN[posmod(maand_van(c) - 1, 12)]]

static func datum_kort(c: int) -> String:
	return "%d %s" % [dag_van(c), MAANDEN_KORT[posmod(maand_van(c) - 1, 12)]]

static func nachten_tekst(n: int) -> String:
	return "%d nacht" % n if n == 1 else "%d nachten" % n

## What a button says for a value of question `vraag` (long and short).
static func tekst(vraag: String, v: int) -> String:
	match vraag:
		"dag":
			return str(DAGEN[posmod(v, 7)])
		"nachten":
			return nachten_tekst(v)
	return datum_tekst(v)

static func kort(vraag: String, v: int) -> String:
	match vraag:
		"dag":
			return str(DAGEN_KORT[posmod(v, 7)])
		"nachten":
			return str(v)
	return datum_kort(v)

static func icoon(vraag: String) -> String:
	return NACHT if vraag == "nachten" else ICOON

## The second line of the card: who arrives when (it names the numbers of the
## sum, HOTEL.md §9 "Wat moet ik doen?").
static func uitleg_datum(aankomst: int, nachten: int) -> String:
	return "%s Komt %s, slaapt %s" % [KOMT, datum_tekst(aankomst), nachten_tekst(nachten)]

static func uitleg_dag(w: int, nachten: int) -> String:
	return "%s Komt %s, slaapt %s" % [KOMT, DAGEN[posmod(w, 7)], nachten_tekst(nachten)]

static func uitleg_weken(aankomst: int) -> String:
	return "%s Komt %s, blijft twee weken" % [KOMT, datum_tekst(aankomst)]

static func uitleg_nachten(aankomst: int, vertrek: int) -> String:
	return "%s Komt %s, tot %s" % [KOMT, datum_tekst(aankomst), datum_tekst(vertrek)]

## The sentence on the card, with its pictogram (what the child reads).
static func zin(regel: String) -> String:
	return "%s %s" % [NACHT if regel == T_NACHTEN else ICOON, regel]

## Is `v` the right answer of card 1 / card 2?
static func keur(b: Dictionary, v: int, kaart := 1) -> bool:
	return v == int(b.get("goed" if kaart == 1 else "goed2", -999))
