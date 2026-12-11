extends RefCounted
## Zomerbioscoop — de tijden en de zinnen van één beurt (dakterras,
## 2026-11-19; docs/SPELLEN-ONDERZOEK-2026-11.md §A3).
## Puur en statisch: geen wereld, geen ctx, zodat de tests elke groep, elk
## aantal gasten en elke beurt kunnen aflopen zonder dat er een beurt loopt.
##
## HET REKENEN IS VAN HET SPEL ZELF; `core/sommen.gd` blijft bevroren.  Een tijd
## is een geheel getal: minuten sinds middernacht.  De begintijd staat op de
## grote klok (analoog), de duur op de affiche, de vier antwoorden zijn tijden
## met een klokje en cijfers.  Sinds 2026-12-11 (`REGEL` 2) komt de duur van een
## NIEUWE beurt uit de dag en is N alleen de bovengrens (`duren`); hieronder
## regel 1, die een beurt uit een oudere save houdt.  N = het aantal gasten
## schaalt de duur (T = k·N + r):
##
##   groep 3  (alleen als terugval)  begin op het hele uur, duur 60·⌈N/3⌉
##            (hele uren) → 7:00 + 2 uur = 9:00
##   groep 4  (EIND groep 4, de vloer)  duur 30·⌈N/2⌉ (hele en halve uren), om
##            de beurt:
##              `heel`   begin op het hele uur          8:00 + 1½ uur = 9:30
##              `half`   begin op het halve uur         7:30 + 1½ uur = 9:00
##              `kwart`  een kwartier erbij: begin op kwart over/voor, of de
##                       duur een kwartier langer    7:00 + 1¾ uur = 8:45
##            De affiche toont de duur als klokjes: een heel klokje is een uur,
##            een half klokje een half uur, een kwart klokje een kwartier.
##   groep 5  duur 15·N + 5 minuten ("1 uur 50 min" op de affiche), begin op
##            vijf minuten, meestal over het hele uur heen
##            19:45 + 1 uur 50 min = 21:35.  Daarna een tweede kaart, omgekeerd:
##            de tweede film begint als de eerste uit is en de affiche toont
##            hoe laat hij uit is (🏁 22:20) → hoe lang duurt hij?  (10·N + 35)
##
## De afleiders zijn de bekende vergissingen (`liever`): een uur te veel of te
## weinig (de overgang over het uur vergeten), elk klokje als een heel uur
## geteld, alleen de hele uren opgeteld, de begintijd zelf, en voor groep 5
## "1 uur 50 min = 1,5 uur" en het uitrekenen als gewone getallen
## (22:20 − 21:35 als 2220 − 2135).  Een fout antwoord: geen hulp, dezelfde
## vraag blijft (`Ui.misser`).

const ZAAD := 61871

## The pictogram of the card (`🎞 Hoe laat is de film uit?`) and of the
## duration buttons; the entry button on the screen and the task card carry
## the clapperboard.  Both are in `fonts/tekens.txt`.
const ICOON := "🎞"
const KNOP_ICOON := "🎬"
const T_NAAM := "Zomerbioscoop"
const T_KNOP := "Bioscoop"                  ## the entry button on the screen
const T_TAAK := "Kijk een film op het dak"  ## the task card on the board (≤ 6 words)
const T_LEEG := "nog geen gasten"           ## the bubble when nobody has a bed yet
## The card sentences, without the pictogram (the card puts 🎞 in front: with it
## each is ≤ 8 words and ≤ 40 characters, HOTEL.md §9).
const T_UIT := "Hoe laat is de film uit?"
## Where the two numbers of the question are (owner, 2026-12-06: "het is niet
## duidelijk wat je precies moet doen in een som"): 8 woorden, 35 tekens.
const T_UIT2 := "Begin op de klok, duur op de poster"
const T_DUUR := "Hoe lang duurt de film?"
## A time that is not on the hour or the half hour has no clock face of its own.
const KLOK_ANDERS := "⌚"

const SOORTEN_4 := ["heel", "half", "kwart"]

## At most this late, so that a 12-hour clock and its digits never wrap round
## (groep 3 and 4 read 9:30, not 21:30).
const LAATST_12 := 12 * 60

## The number rule of a NEW turn (stored as `regel` in the turn, `spel.gd`):
##   1  (2026-11-19) the duration hangs on N alone: groep 4 30·⌈N/2⌉ (+ 15),
##      groep 5 15·N + 5 and card 2 10·N + 35 — a hotel that stays the same
##      size saw the same film every day (audit 2026-12-11, §0 finding 4).
##   2  (2026-12-11) the duration comes from the turn's seed (the day), N only
##      caps it: groep 4 30 … 150 minutes in quarters, groep 5 25 … 145 in
##      fives (never a whole hour: that would be easier than groep 4), both
##      cards.  A turn saved under rule 1 keeps rule 1 (R2).
const REGEL := 2
## Groep 4 ends a film by eleven, so the 12-hour clock never wraps.
const LAATST_4 := 11 * 60
## Groep 5's second film is over before midnight.
const LAATST_5 := 24 * 60 - 5

# ------------------------------------------------------------------ de beurt

## The whole turn from its seed: {band, N, nr, soort, begin, duur, eind,
## blokjes, keuzes, liever, regel} and for groep 5 also {begin2, duur2, eind2,
## keuzes2, liever2, regel2}.  The same arguments always give the same turn.
## `nummer` is the number rule (`REGEL`); a turn from an older save passes 1.
static func maak(band: int, n: int, nr: int, zaad: int, nummer: int = REGEL) -> Dictionary:
	if nummer >= 2 and band >= 4:
		return _maak_dag(band, n, nr, zaad)
	band = clampi(band, 3, 5)
	n = clampi(n, 1, 8)
	var rng := Sommen.Prng.new(zaad * 31 + nr * 977 + band * 53 + n * 7)
	var soort := soort_van(band, nr, zaad)
	var begin := 0
	var duur := 0
	match band:
		3:
			duur = 60 * ceili(float(n) / 3.0)
			begin = (6 + _kies(rng, 3)) * 60
		4:
			duur = 30 * ceili(float(n) / 2.0)
			var uur := 6 + _kies(rng, 3)
			match soort:
				"heel":
					begin = uur * 60
				"half":
					begin = uur * 60 + 30
				_:
					# a quarter: the film starts at a quarter past or to, or it
					# lasts a quarter of an hour longer
					if _kies(rng, 2) == 0:
						begin = uur * 60 + (15 if _kies(rng, 2) == 0 else 45)
					else:
						begin = uur * 60 + (0 if _kies(rng, 2) == 0 else 30)
						duur += 15
		_:
			duur = 15 * n + 5
			var minuten: Array = []
			for m in range(5, 60, 5):
				# mostly over the hour: that is where the slips are
				if soort == "los" or m + duur % 60 >= 60:
					minuten.append(m)
			if minuten.is_empty():
				minuten = [45]
			begin = (18 + _kies(rng, 2)) * 60 + int(minuten[_kies(rng, minuten.size())])
	var eind := begin + duur
	var b := {"band": band, "N": n, "nr": nr, "soort": soort, "begin": begin,
		"duur": duur, "eind": eind, "blokjes": blokjes(duur), "regel": T_UIT}
	b["liever"] = afleiders_eind(band, begin, duur)
	b["keuzes"] = schud([eind] + (b["liever"] as Array), rng)
	if band >= 5:
		var begin2 := eind
		var duur2 := 10 * n + 35
		b["begin2"] = begin2
		b["duur2"] = duur2
		b["eind2"] = begin2 + duur2
		b["regel2"] = T_DUUR
		b["liever2"] = afleiders_duur(begin2, duur2)
		b["keuzes2"] = schud([duur2] + (b["liever2"] as Array), rng)
	return b

## Rule 2 (groep 4 and 5): the same turn shape as rule 1, but the duration is
## drawn from the turn's own seed — the day — between the band's bounds, N
## only lowering the top (`duren`).  Groep 4: a start on the whole, half or
## quarter hour by `soort`, moved an hour earlier while the film would end after
## eleven.  Groep 5: the start as in rule 1 (mostly over the hour), and the
## second film too gets a duration of its own.
static func _maak_dag(band: int, n: int, nr: int, zaad: int) -> Dictionary:
	band = clampi(band, 4, 5)
	n = clampi(n, 1, 8)
	var rng := Sommen.Prng.new(zaad * 31 + nr * 977 + band * 53 + n * 7 + 5)
	var soort := soort_van(band, nr, zaad)
	var lijst := duren(band, n)
	var duur := int(lijst[_kies(rng, lijst.size())])
	var begin := 0
	if band == 4:
		var uur := 6 + _kies(rng, 3)
		match soort:
			"heel":
				begin = uur * 60
			"half":
				begin = uur * 60 + 30
			_:
				begin = uur * 60 + (15 if _kies(rng, 2) == 0 else 45)
		while begin + duur > LAATST_4:
			begin -= 60
	else:
		var minuten: Array = []
		for m in range(5, 60, 5):
			if soort == "los" or m + duur % 60 >= 60:
				minuten.append(m)
		if minuten.is_empty():
			minuten = [45]
		begin = (18 + _kies(rng, 2)) * 60 + int(minuten[_kies(rng, minuten.size())])
	var eind := begin + duur
	var b := {"band": band, "N": n, "nr": nr, "soort": soort, "begin": begin,
		"duur": duur, "eind": eind, "blokjes": blokjes(duur), "regel": T_UIT}
	b["liever"] = eenheden(eind, afleiders_eind(band, begin, duur), band, begin, duur)
	b["keuzes"] = schud([eind] + (b["liever"] as Array), rng)
	if band >= 5:
		var begin2 := eind
		var lijst2: Array = []
		for d in lijst:
			if begin2 + int(d) <= LAATST_5:
				lijst2.append(d)
		var duur2 := int(lijst2[_kies(rng, lijst2.size())])
		b["begin2"] = begin2
		b["duur2"] = duur2
		b["eind2"] = begin2 + duur2
		b["regel2"] = T_DUUR
		b["liever2"] = afleiders_duur(begin2, duur2)
		b["keuzes2"] = schud([duur2] + (b["liever2"] as Array), rng)
	return b

## The durations rule 2 draws from: groep 4 30 … 150 minutes in quarters,
## groep 5 25 … 145 in fives without a whole hour; N caps the top (a small
## hotel watches a short film): groep 4 at 60 + 15·N, groep 5 at 55 + 15·N.
static func duren(band: int, n: int) -> Array:
	var uit: Array = []
	if band >= 5:
		for d in range(25, mini(145, 55 + 15 * n) + 1, 5):
			if d % 60 != 0:
				uit.append(d)
	else:
		for d in range(30, mini(150, 60 + 15 * n) + 1, 15):
			uit.append(d)
	return uit

## Against reading only the last digit (audit 2026-12-11, §0 finding 1): at
## least two of the three wrong times end in the same digit as the right one,
## taking the next slips in line when the first three do not (an hour or half
## an hour too many or too few always do).  Rule 2 only.
static func eenheden(eind: int, liever: Array, band: int, begin: int, duur: int) -> Array:
	var uit := liever.duplicate()
	var reserve: Array = afleiders_eind(band, begin, duur, uit)
	reserve.append_array(afleiders_eind(band, begin, duur, uit + reserve))
	var zelfde := 0
	for v in uit:
		if posmod(int(v), 10) == posmod(eind, 10):
			zelfde += 1
	for v in reserve:
		if zelfde >= 2:
			break
		if posmod(int(v), 10) != posmod(eind, 10):
			continue
		for i in range(uit.size() - 1, -1, -1):
			if posmod(int(uit[i]), 10) != posmod(eind, 10):
				uit[i] = int(v)
				zelfde += 1
				break
	return uit

## Which kind of turn: groep 4 goes round heel → half → kwart (from the day's
## seed, so the first turn of a day differs); groep 5 crosses the hour two
## turns out of three.
static func soort_van(band: int, nr: int, zaad: int) -> String:
	match band:
		3:
			return "uren"
		4:
			return SOORTEN_4[posmod(nr + zaad, SOORTEN_4.size())]
		_:
			return "los" if posmod(nr + zaad, 3) == 2 else "over"

## The duration as the poster shows it to groep 3 and 4: a whole clock per
## hour, then one part clock for what is left (45, 30 or 15 minutes).
static func blokjes(duur: int) -> Array:
	var uit: Array = []
	@warning_ignore("integer_division")
	for _i in duur / 60:
		uit.append(60)
	if duur % 60 > 0:
		uit.append(duur % 60)
	return uit

## The three distractors of "Hoe laat is de film uit?", most telling first.
static func afleiders_eind(band: int, begin: int, duur: int, overslaan: Array = []) -> Array:
	var eind := begin + duur
	@warning_ignore("integer_division")
	var uren := duur / 60
	var rest := duur % 60
	var kand: Array = []
	if band >= 5:
		kand.append(eind - 60)                       # the hour of the carry forgotten
		kand.append(eind + 60)                       # an hour too many
		var komma := komma_fout(duur)
		if komma > 0:
			kand.append(begin + komma)               # "1 uur 50 min = 1,5 uur"
		if uren > 0 and rest > 0:
			kand.append(begin + uren * 60)           # only the hours
		kand.append(eind - 10)
		kand.append(eind + 10)
		kand.append(eind - 5)
		kand.append(eind + 5)
	else:
		kand.append(begin + blokjes(duur).size() * 60)   # every clock counted as an hour
		if uren > 0 and rest > 0:
			kand.append(begin + uren * 60)                # only the whole hours
		kand.append(eind + 60)                            # an hour too many
		kand.append(eind - 60)                            # an hour too few
		if band == 3:
			kand.append(eind + 120)
			kand.append(begin)                            # the time on the clock
		else:
			kand.append(eind + 30)
			kand.append(eind - 30)
			kand.append(begin)
			kand.append(eind + 15)
			kand.append(eind - 15)
			kand.append(eind + 90)
	var uit: Array = []
	for t in kand:
		var v := int(t)
		if v == eind or v < begin or uit.has(v) or overslaan.has(v):
			continue
		if band < 5 and v > LAATST_12:
			continue
		if band >= 5 and v >= 24 * 60:
			continue
		uit.append(v)
		if uit.size() == 3:
			break
	return uit

## "1 uur 50 min" read as one and a half hours (and back): the minutes of the
## duration taken as tenths of an hour.  0 when the slip does not exist.
static func komma_fout(duur: int) -> int:
	@warning_ignore("integer_division")
	var uren := duur / 60
	match duur % 60:
		50:
			return uren * 60 + 30     # 1:50 → 1,5 uur → 1 uur 30 min
		5:
			return uren * 60 + 30     # 1 uur 5 min → 1,5 uur
		30:
			return uren * 60 + 50     # 1,5 uur → 1:50
	return 0

## The three distractors of "Hoe lang duurt de film?" (groep 5, card 2), in
## minutes, most telling first.
static func afleiders_duur(begin: int, duur: int, overslaan: Array = []) -> Array:
	var eind := begin + duur
	@warning_ignore("integer_division")
	var uren := eind / 60 - begin / 60
	var naief := uren * 60 + absi(eind % 60 - begin % 60)
	@warning_ignore("integer_division")
	var getal := (eind / 60 * 100 + eind % 60) - (begin / 60 * 100 + begin % 60)
	var kand: Array = [naief, duur + 60, duur - 60, getal, duur + 10, duur - 10,
		duur + 5, duur - 5]
	var uit: Array = []
	for d in kand:
		var v := int(d)
		if v <= 0 or v == duur or uit.has(v) or v >= 4 * 60 or overslaan.has(v):
			continue
		uit.append(v)
		if uit.size() == 3:
			break
	return uit

## The four choices after `wissel` naps against guessing on this question
## (`ui/dutje.gd`, owner 2026-11-19: "1 na dutje"): the right answer with the
## next slips in line (`nieuw`, made without the three shown before) — topped
## up from `oud` when there are not three new ones — after an odd number of
## naps, the old three again after an even number; always in an order of its
## own, the same after a reload.
static func na_dutje(goed: int, oud: Array, nieuw: Array, wissel: int) -> Array:
	var fout: Array = oud.duplicate() if wissel % 2 == 0 else nieuw.duplicate()
	for v in oud:
		if fout.size() >= 3:
			break
		if not fout.has(v):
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
	return mini(n - 1, int(floor(float(rng.volgende()) * float(n))))

# ------------------------------------------------------------------ teksten

## A time as the child reads it on a digital clock: groep 3 and 4 the 12-hour
## way (9:30), groep 5 the 24-hour way of the evening (21:35).
static func tijd(t: int, band: int) -> String:
	@warning_ignore("integer_division")
	var uur := t / 60
	if band < 5:
		uur = uur % 12
		if uur == 0:
			uur = 12
	return "%d:%02d" % [uur, t % 60]

## The clock face of a time: 🕐 … 🕛 on the hour, 🕜 … 🕧 on the half hour,
## ⌚ for every other time (`fonts/tekens.txt` has 1F550–1F567 and 231A).
static func klokje(t: int) -> String:
	@warning_ignore("integer_division")
	var uur := (t / 60) % 12
	if uur == 0:
		uur = 12
	match t % 60:
		0:
			return char(0x1F54F + uur)
		30:
			return char(0x1F55B + uur)
	return KLOK_ANDERS

## A duration in words and digits, as the poster and the buttons of groep 5
## say it: "50 min", "2 uur", "1 uur 50 min".
static func duur_tekst(m: int) -> String:
	@warning_ignore("integer_division")
	var uren := m / 60
	var rest := m % 60
	if uren == 0:
		return "%d min" % rest
	if rest == 0:
		return "%d uur" % uren
	return "%d uur %d min" % [uren, rest]

## The same, short, for a strip that has to fit a narrow phone: "1u50" (the
## way a timetable writes it), "45 min", "2 uur".
static func duur_kort(m: int) -> String:
	@warning_ignore("integer_division")
	var uren := m / 60
	var rest := m % 60
	if uren == 0:
		return "%d min" % rest
	if rest == 0:
		return "%d uur" % uren
	return "%du%02d" % [uren, rest]

## The sentence on the card, with its pictogram (what the child reads).
static func zin(regel: String) -> String:
	return "%s %s" % [ICOON, regel]

## Is `t` the right end time of this turn / `m` the right duration?
static func keur_eind(b: Dictionary, t: int) -> bool:
	return t == int(b.get("eind", -1))

static func keur_duur(b: Dictionary, m: int) -> bool:
	return m == int(b.get("duur2", -1))
