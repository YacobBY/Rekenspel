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
##   groep 4 (eind groep 4, de normale stand)
##            `per_rij`  T = d × q in d rijen → q per rij   (`56 : 7 = 8`)
##            `rijen`    T = d × q, rijen van q → d rijen  (`56 : 8 = 7`)
##            alle deeltafels: d en q 2 … 10, T ≤ 100
##   groep 5  `rest`     T = d × q + r in d rijen: eerst q per rij
##                       (`50 : 6 = __ rest`), dan de rest naast de foto
##                       (`50 : 6 = 8 rest __` → 2); T ≤ 100
##            `niet`     vier delingen `36 : 4` … op de strook: welke rijen
##                       worden NIET even lang?  Precies één gaat niet op.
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
const T_RIJEN := "Hoeveel rijen van %d dieren?"
const T_REST := "Hoeveel staan er naast de foto?"
const T_NIET := "Welke rijen worden niet even lang?"

## The rows and their lengths of eind groep 4: every table 2 … 10.
const TAFELS := [2, 3, 4, 5, 6, 7, 8, 9, 10]
## The largest photo: everything fits the deeltafels up to 10 × 10.
const MAX_T := 100
## The smallest photo of eind groep 4 and of groep 5 (before the rest).
const T_MIN_4 := 12
const T_MIN_5 := 18

static func _rng(n: int, band: int, dag: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = ZAAD * 1000003 + dag * 7919 + n * 131 + band
	return r

## Which kind of question this turn asks: a round robin over the days, so a
## child meets both kinds of its band.
static func soort(band: int, dag: int) -> String:
	if band <= 3:
		return "half"
	if band == 4:
		return ["per_rij", "rijen"][posmod(dag, 2)]
	return ["rest", "niet"][posmod(dag, 2)]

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

## One turn.  Same `n`, `band`, `dag` → the same turn (a reload asks the same
## question).  Keys: band, soort, n, dag, T, rijen (d), per (q), rest (r),
## goed, liever (slips for the `goed: n` strip), regel, som — and for a second
## card (`rest`) goed2, liever2, regel2, som2 — and for `niet` the own choices
## `keuzes` (row counts, small to large) with `goed` the one that does not fit.
## `regel` is the card's sentence WITHOUT the pictogram (`zin()` has it).
static func maak(n: int, band: int, dag: int) -> Dictionary:
	n = clampi(n, 1, 8)
	var rng := _rng(n, band, dag)
	var s := soort(band, dag)
	var b := {"band": band, "soort": s, "n": n, "dag": dag, "rest": 0,
		"som": "", "keuzes": []}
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
		"per_rij", "rijen":
			var d: int = TAFELS[rng.randi_range(0, TAFELS.size() - 1)]
			var q := rng.randi_range(q_min(n, band), 10)
			while d * q < T_MIN_4:
				d += 1                          # no 6 : 2 at the end of groep 4
			b["rijen"] = d
			b["per"] = q
			b["T"] = d * q
			if s == "per_rij":
				b["goed"] = q
				b["regel"] = T_PER_RIJ % d
				b["som"] = "%d : %d =" % [d * q, d]
				# the row count instead of the length, a neighbour table
				b["liever"] = _schoon([d, q + 1, q - 1], q)
			else:
				b["goed"] = d
				b["regel"] = T_RIJEN % q
				b["som"] = "%d : %d =" % [d * q, q]
				b["liever"] = _schoon([q, d + 1, d - 1], d)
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
			b["som"] = "%d : %d = __ rest" % [t, d]
			b["liever"] = _schoon([q + 1, q - 1, d], q)
			b["goed2"] = r
			b["regel2"] = T_REST
			b["som2"] = "%d : %d = %d rest __" % [t, d, q]
			# the complement to a full row, one more or less
			b["liever2"] = _schoon([d - r, r + 1, r - 1], r)
		"niet":
			var lijst := rijk()
			# a fuller hotel takes the larger photos
			@warning_ignore("integer_division")
			var van := (lijst.size() * (clampi(n, 1, 8) - 1)) / 14
			var t: int = lijst[rng.randi_range(van, lijst.size() - 1)]
			var nd := niet_delers(t)
			# the slip: a neighbour of a divisor feels as if it fits
			var buur: Array = []
			for x in nd:
				if t % (x - 1) == 0 or (x < 10 and t % (x + 1) == 0):
					buur.append(x)
			var bron: Array = buur if not buur.is_empty() else nd
			var fout: int = bron[rng.randi_range(0, bron.size() - 1)]
			var dl := delers(t, 3)
			var mee: Array = schud(dl, rng).slice(0, 3)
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
