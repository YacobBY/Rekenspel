class_name GroepsfotoBeurt
extends RefCounted
## De groepsfoto — de getallen en de zinnen van één beurt (golf3, dakterras).
## Puur en statisch: geen wereld, geen ctx, zodat de tests elke groep, elk
## aantal gasten en elke dag kunnen aflopen zonder dat er een beurt loopt.
## `core/sommen.gd` blijft bevroren; deze som is van het spel zelf.
##
## Op het dak staat een fotograaf met zijn camera.  Alle gasten komen op de
## foto, elk met zijn knuffels erbij: samen T dieren.  De fotograaf wil EVEN
## LANGE RIJEN (de deeltafels, roosterpatronen).  T = N gasten + K knuffels; N
## schaalt de grootte (meer gasten, langere rijen), de deling gaat altijd op
## zoals de vraag dat zegt.
##
##   groep 3 (vloer, alleen via `groep3()`)
##            `half`     T even, 4 … 20, in 2 rijen → T : 2 (halveren tot 20)
##   groep 4 (eind groep 4, de normale stand) — de foto gaat NIET op: rijen
##            van q (het bankje met q plekken staat in het fotovlak), T = d × q
##            + r met 1 ≤ r < q, 20 ≤ d × q, T ≤ 100 (opdelen met rest)
##            `volle`    hoeveel VOLLE rijen?            (`47 : 6 = __ rest …` → 7)
##            `over`     hoeveel staan er naast de foto? (`47 : 6 = … rest __` → 5)
##            Fix-ronde 2026-12-13 (review geheel): groep 4 vroeg `56 : 7`,
##            precies op; dat is sterren achterstevoren en trommel in een andere
##            kamer.  Een foto met een rest is van dit spel.
##   groep 5  `rest`     T = d × q + r in d rijen: eerst q per rij
##                       (`50 : 6 = __ rest …`), dan de rest naast de foto
##                       (`50 : 6 = 8 rest __` → 2); T ≤ 100 (verdelen met rest)
##            `niet`     vier delingen `36 : 4` … op de strook: welke rijen
##                       worden NIET even lang?  Precies één gaat niet op.
## De soort komt uit het beurtnummer (`beurt_nr`, de beurten die af zijn): wie
## één foto per dag maakt, krijgt om de beurt beide soorten van zijn groep.
## Een fout antwoord: geen hulp, dezelfde vraag blijft (`Ui.misser`).

const ZAAD := 61523

## The pictogram of the game: on the card, the entry button and the task card
## (📸 is in `fonts/tekens.txt`).
const ICOON := "📸"
const T_NAAM := "De groepsfoto"
const T_KNOP := "Groepsfoto"                ## the entry button on the camera
const T_TAAK := "Maak de groepsfoto"        ## the task card on the board (≤ 6 words)
const T_LEEG := "nog geen gasten"           ## the bubble when nobody has a bed yet
## The card sentences, without the pictogram (the card puts 📸 in front: with
## it every one is ≤ 8 words and ≤ 40 characters, HOTEL.md §9).
const T_PER_RIJ := "Hoeveel dieren per rij bij %d rijen?"
const T_VOLLE := "Hoeveel volle rijen van %d?"
const T_REST := "Hoeveel staan er naast de foto?"
const T_NIET := "Welke rijen worden niet even lang?"
## The gap in a sum line: the answer box stands in it (`UiSomkaart.GAT`); "…" is
## the other number of `q rest r`, not asked on this card (as `trommel` writes
## it): `47 : 6 = __ rest …` cannot be read as "fill in the rest".
const GAT := "__"

## The largest photo: everything fits the deeltafels up to 10 × 10.
const MAX_T := 100
## The smallest photo of eind groep 4 and of groep 5 (before the rest).
const T_MIN_4 := 20
const T_MIN_5 := 18

static func _rng(n: int, band: int, dag: int, nr := 0) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = ZAAD * 1000003 + dag * 7919 + n * 131 + band + maxi(nr, 0) * 104729
	return r

## Which kind of question turn `nr` asks (`nr` = the turns already finished,
## the save drawer's `beurt_nr`): they take turns, so a child meets both kinds
## of its band.  Review 2026-12-11: with the kind from `dag + nr` a child who
## plays once a day moved both by one and always got the same kind.
static func soort(band: int, nr: int) -> String:
	if band <= 3:
		return "half"
	if band == 4:
		return ["volle", "over"][posmod(nr, 2)]
	return ["rest", "niet"][posmod(nr, 2)]

## The seed of a card's strip (`Ui._getal_keuzes`): the turn's own day and
## number, so an open question keeps its four numbers across a new day (R2).
## `n` (the turn's own guest count) joins the seed so the eight hotel sizes
## of one day do not all share one place for the answer (kern review: the
## rest card's fourth place fell to 9 %).
static func kaart_zaad(dag: int, nr: int, n := 0) -> int:
	return (hash("gf_som") % 100003) + dag * 17 + maxi(nr, 0) * 7 + maxi(n, 0) * 131

## The smallest row length for `n` guests: a fuller hotel, longer rows.
static func q_min(n: int, band: int) -> int:
	@warning_ignore("integer_division")
	var lo := 3 + clampi(n, 1, 8) / 4          # N 1–3: 3, 4–7: 4, 8: 5
	return lo + (1 if band >= 5 else 0)

## Every count up to `MAX_T` that has at least three divisors 3 … 10 and at
## least one number 3 … 10 that does NOT divide it: the photos for `niet`.
static func rijk() -> Array:
	var uit: Array = []
	for t in range(12, MAX_T + 1):
		if delers(t, 3).size() >= 3 and niet_delers(t).size() >= 1:
			uit.append(t)
	return uit

## The non-divisors of `t` (`niet_delers`) that can stand on place `wil` (0 …
## 3) of a sorted strip of four: `wil` divisors 3 … 10 below them, 3 − `wil`
## above.
static func passend(t: int, wil: int) -> Array:
	var dl := delers(t, 3)
	var uit: Array = []
	for x in niet_delers(t):
		var lager := 0
		for y in dl:
			if int(y) < int(x):
				lager += 1
		if lager >= wil and dl.size() - lager >= 3 - wil:
			uit.append(x)
	return uit

## The row counts `van` … 10 that divide `t` (equal rows).
static func delers(t: int, van := 2) -> Array:
	var uit: Array = []
	for d in range(van, 11):
		if t % d == 0:
			uit.append(d)
	return uit

## The row counts 3 … 10 that do NOT divide `t` and still make rows of 2 … 10
## (so the photo after the right answer stays a table up to 10 × 10).
static func niet_delers(t: int) -> Array:
	var uit: Array = []
	for d in range(3, 11):
		@warning_ignore("integer_division")
		if t % d != 0 and t / d >= 2 and t / d <= 10:
			uit.append(d)
	return uit

## One turn.  Same `n`, `band`, `dag`, `nr` → the same turn (a reload asks the
## same question).  Keys: band, soort, n, dag, nr, T, rijen (d), per (q), rest
## (r), goed, liever (slips for the `goed: n` strip), min, regel, som — and for
## a second card (`rest`) goed2, liever2, regel2, som2 — and for `niet` the own
## choices `keuzes` (row counts, small to large) with `goed` the one that does
## not fit.  `regel` is the card's sentence WITHOUT the pictogram (`zin()`).
static func maak(n: int, band: int, dag: int, nr: int = 0) -> Dictionary:
	n = clampi(n, 1, 8)
	var rng := _rng(n, band, dag, nr)
	var s := soort(band, nr)
	var b := {"band": band, "soort": s, "n": n, "dag": dag, "nr": maxi(nr, 0), "rest": 0,
		"som": "", "keuzes": [], "min": 1}
	match s:
		"half":
			# groep 3: halving up to 20, two rows; never fewer animals than guests
			@warning_ignore("integer_division")
			var q := rng.randi_range(maxi(2, (n + 1) / 2), 10)
			b["rijen"] = 2
			b["per"] = q
			b["T"] = 2 * q
			b["goed"] = q
			b["regel"] = T_PER_RIJ % 2
			b["liever"] = _schoon([q + 1, q - 1, 2 * q], q)
		"volle", "over":
			# rows of q (the bench with q seats is in the frame); d full rows
			# and r beside the photo — never a photo that just fits
			var q := rng.randi_range(q_min(n, band), 10)
			var d := rng.randi_range(3, 10)
			while d * q < T_MIN_4:
				d += 1
			while d * q + q - 1 > MAX_T:
				d -= 1
			var r := rng.randi_range(1, q - 1)
			var t := d * q + r
			b["rijen"] = d
			b["per"] = q
			b["rest"] = r
			b["T"] = t
			if s == "volle":
				b["goed"] = d
				b["regel"] = T_VOLLE % q
				b["som"] = "%d : %d = %s rest …" % [t, q, GAT]
				# the half row counted as a row, one row short, the row length
				b["liever"] = _schoon([d + 1, d - 1, q], d)
			else:
				b["goed"] = r
				b["min"] = 0
				b["regel"] = T_REST
				b["som"] = "%d : %d = … rest %s" % [t, q, GAT]
				# the complement to a full row, the full rows instead of the
				# rest, one off
				b["liever"] = _schoon([q - r, d, r + 1, r - 1], r).slice(0, 3)
		"rest":
			var d := rng.randi_range(3, 10)
			var q := rng.randi_range(q_min(n, band), 10)
			while d * q < T_MIN_5:
				d += 1
			while d * q + d - 1 > MAX_T:
				q -= 1
			var r := rng.randi_range(1, d - 1)
			var t := d * q + r
			b["rijen"] = d
			b["per"] = q
			b["rest"] = r
			b["T"] = t
			b["goed"] = q
			b["regel"] = T_PER_RIJ % d
			b["som"] = "%d : %d = %s rest …" % [t, d, GAT]
			# the neighbour tables, the row count — never the rest itself
			# (review 2026-12-11: a defensible second answer to a card that
			# ends on "rest")
			var kand: Array = []
			for x in [q + 1, q - 1, d, q + 2]:
				if int(x) != r:
					kand.append(x)
			b["liever"] = _schoon(kand, q).slice(0, 3)
			b["goed2"] = r
			b["regel2"] = T_REST
			b["som2"] = "%d : %d = %d rest %s" % [t, d, q, GAT]
			# the complement to a full row, one more or less
			b["liever2"] = _schoon([d - r, r + 1, r - 1], r)
		"niet":
			var lijst := rijk()
			# a fuller hotel takes the larger photos
			@warning_ignore("integer_division")
			var van := (lijst.size() * (clampi(n, 1, 8) - 1)) / 14
			# the place of the one that does not fit on the sorted strip is
			# drawn first (review 2026-12-11: it was the largest of the four in
			# 42 % of the turns and almost never the smallest), then a photo
			# and a non-divisor that can stand there: `wil` divisors below it
			# and 3 − `wil` above
			var wil := rng.randi_range(0, 3)
			var past: Array = []
			for i in range(van, lijst.size()):
				if not passend(int(lijst[i]), wil).is_empty():
					past.append(lijst[i])
			if past.is_empty():
				past = lijst.slice(van)
			var t: int = past[rng.randi_range(0, past.size() - 1)]
			var nd := niet_delers(t)
			var dl := delers(t, 3)
			var kan := passend(t, wil)
			if kan.is_empty():
				kan = nd
			# the slip: a neighbour of a divisor feels as if it fits
			var buur: Array = []
			for x in kan:
				if t % (x - 1) == 0 or (x < 10 and t % (x + 1) == 0):
					buur.append(x)
			var bron: Array = buur if not buur.is_empty() else kan
			var fout: int = bron[rng.randi_range(0, bron.size() - 1)]
			# the three that fit, around it as drawn (as far as the divisors allow)
			var onder: Array = []
			var boven: Array = []
			for x in schud(dl, rng):
				if int(x) < fout:
					onder.append(x)
				else:
					boven.append(x)
			var plek := clampi(wil, maxi(0, 3 - boven.size()), mini(3, onder.size()))
			var mee: Array = onder.slice(0, plek) + boven.slice(0, 3 - plek)
			var keuzes: Array = mee + [fout]
			keuzes.sort()
			b["T"] = t
			b["rijen"] = fout
			@warning_ignore("integer_division")
			b["per"] = t / fout
			b["rest"] = t % fout
			b["goed"] = fout
			b["regel"] = T_NIET
			b["keuzes"] = keuzes
			b["liever"] = []
	return b

## The own choices after the `wissel`-th nap (`dutje_keuzes`): the same row
## count that does not fit, three OTHER divisors where `t` has them (the ones
## shown before fill up), small to large.  `wissel` 0 = the turn's own strip.
static func keuzes_na_dutje(b: Dictionary, wissel: int) -> Array:
	var oud: Array = b.get("keuzes", [])
	if wissel <= 0 or str(b.get("soort", "")) != "niet":
		return oud.duplicate()
	var t := int(b["T"])
	var goed := int(b["goed"])
	var nieuw: Array = []
	var rng := RandomNumberGenerator.new()
	rng.seed = ZAAD * 31 + t * 7 + wissel * 7919
	for d in schud(delers(t, 2), rng):
		if not oud.has(d):
			nieuw.append(d)
	for d in schud(oud, rng):
		if d != goed and not nieuw.has(d):
			nieuw.append(d)
	var uit: Array = nieuw.slice(0, 3) + [goed]
	uit.sort()
	return uit

## The text on a `niet` button: the division itself (`36 : 5`).
static func knop_tekst(b: Dictionary, d: int) -> String:
	return "%d : %d" % [int(b["T"]), d]

## How the photo stands after an arrangement in `d` rows: `{rijen, per, rest}`
## (the rest stands beside the photo).
static func opstelling(t: int, d: int) -> Dictionary:
	@warning_ignore("integer_division")
	return {"rijen": d, "per": t / maxi(1, d), "rest": t % maxi(1, d)}

## The waiting crowd before the photo, as the child counts it: blocks of ten
## (two rows of five) and the loose ones — `{tientallen, los}`.  Never in the
## answer's rows: that would show it.
static func wachtrij(t: int) -> Dictionary:
	@warning_ignore("integer_division")
	return {"tientallen": t / 10, "los": t % 10}

## A fixed shuffle (Fisher–Yates on the given generator).
static func schud(lijst: Array, rng: RandomNumberGenerator) -> Array:
	var uit := lijst.duplicate()
	for i in range(uit.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t = uit[i]
		uit[i] = uit[j]
		uit[j] = t
	return uit

static func _schoon(lijst: Array, goed: int) -> Array:
	var uit: Array = []
	for v in lijst:
		if int(v) > 0 and int(v) != goed and not uit.has(int(v)):
			uit.append(int(v))
	return uit

## The sentence as the card shows it: the pictogram first.
static func zin(regel: String) -> String:
	return "%s %s" % [ICOON, regel]

## True when `antwoord` is the answer of the first card.
static func keur(b: Dictionary, antwoord: int) -> bool:
	return int(b.get("goed", -1)) == antwoord

## True when `antwoord` is the rest (the second card of `rest`).
static func keur2(b: Dictionary, antwoord: int) -> bool:
	return b.has("goed2") and int(b["goed2"]) == antwoord
