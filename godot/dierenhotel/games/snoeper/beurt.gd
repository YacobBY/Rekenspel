extends RefCounted
class_name SnoeperBeurt
## Wie heeft er gesnoept? — de getallen en de zinnen van één beurt (keuken,
## MINIGAMES-RESEARCH.md §1 #9, spec `.fanout/specs/godot/games-g-snoeper.md`).
## Puur en statisch: geen wereld, geen ctx, zodat de tests elke groep, elk
## aantal gasten en elke dag kunnen aflopen zonder dat er een beurt loopt.
##
## HET REKENEN IS VAN HET SPEL ZELF; `core/sommen.gd` blijft bevroren.  De kok
## zet een bakplaat met T koekjes neer, het licht gaat even uit, en als het weer
## aan is zijn er koekjes weg.  Wat over is ligt in één dicht blok (rijen van
## tien, een spleet na vijf): de gaten vallen niet te tellen.  Het kind rekent
## T − over = weg.
##
## Eén schaalregel (AGENTS.md §1): T = k·N + r.
##   groep 3  k = 2,  r = 4 … 6,  T ≤ 20; weg 2 … 9, gaten blijven  (10 − 7 = 3)
##   groep 4  k = 7,  r = 35 … 44 (T 42 … 100); weg over het tiental (80 − 53 = 27)
##   groep 5  twee stappen: de plaat in rijen, a = N + 2 (5 … 9) rijen van
##            b = 6 … 9 (T = b·N + 2b): eerst 6 × 8 = 48, dan 48 − 29 = 19
## Over het tiental: de eenheden van `weg` zijn groter dan die van T, dus de
## eenheden van `over` ook (80 − 53: 0 < 3).  Een fout antwoord: geen hulp,
## dezelfde vraag blijft (de centrale misser van een `goed: n`-strook).

const ZAAD := 40927

## The pictogram of the game (entry button, task card): 😋 — 🍪 is the keuken's
## own icon and the voerkar's, so the game keeps its own; the cards start with
## 🍪 because they ask about cookies.  Both were in `fonts/tekens.txt` already.
const ICOON := "😋"
const KOEKJE := "🍪"
const T_KNOP := "Snoeper"                     ## the entry button
const T_TAAK := "Wie heeft er gesnoept?"      ## the task card (4 words)
const T_LEEG := "nog geen gasten"             ## the bubble when nobody has a bed
## The card sentences WITHOUT the pictogram (the card puts 🍪 in front).
const T_WEG := "Hoeveel koekjes zijn er weg?"            ## 🍪 + 5 words, 30 chars
const T_PLAAT := "Hoeveel koekjes liggen op de plaat?"   ## 🍪 + 7 words, 37 chars
## Bubbles of the play element (no question, no number).
const T_UIT := "🌙 Licht uit!"
const T_AAN := "💡 Licht aan!"
const T_DADER := "😋 %s heeft gesnoept!"     ## %s = the guest's name, after a right answer

const MIN := "−"                              ## the hotel writes its minus as U+2212
const KEER := "×"

## k of the scale rule per band (groep 5: b, the width of a row, from the seed).
static func per(band: int) -> int:
	if band <= 3:
		return 2
	return 7

static func _rng(n: int, band: int, dag: int, nr: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = ZAAD * 1000003 + dag * 7919 + nr * 104729 + n * 131 + band
	return r

## Every `weg` that crosses the ten from T: lo … hi with units(weg) > units(T).
static func over_het_tiental(t: int, lo: int, hi: int) -> Array:
	var uit: Array = []
	for w in range(lo, hi + 1):
		if w % 10 > t % 10:
			uit.append(w)
	return uit

## The slips a child really makes on T − over = weg (first the strongest):
## smaller-from-larger per digit (80 − 53 → 33), a ten off (`tien_op`: the ten
## not taken off, 80 − 53 → 37; else one ten too many taken off → 17), what is
## LEFT instead of what is gone (53).  The seed switches `tien_op` per turn, so
## "the lower of the two with the same ones" is no rule to learn.
static func slips_min(t: int, over: int, tien_op := true) -> Array:
	@warning_ignore("integer_division")
	var tientallen := absi(t / 10 - over / 10)
	var eenheden := absi(t % 10 - over % 10)
	var weg := t - over
	var tien := weg + 10 if tien_op or weg <= 10 else weg - 10
	var uit: Array = []
	for v in [tientallen * 10 + eenheden, tien, over]:
		if int(v) != weg and not uit.has(int(v)) and int(v) > 0:
			uit.append(int(v))
	return uit

## The strip of the weg card (`spreid`, review 2026-12-13): the slips of
## `slips_min` first, then one off (±1, ±2, ±3), so there are at least three on
## each side of the answer and `spreid` never has to fetch the ±10 neighbours;
## and never weg − 10 AND weg + 10 (`_een_tiental`).
static func liever_min(t: int, over: int, tien_op := true) -> Array:
	var weg := t - over
	var lijst := slips_min(t, over, tien_op)
	lijst.append_array([weg - 1, weg + 1, weg - 2, weg + 2, weg - 3, weg + 3])
	return _een_tiental(weg, lijst)

## Positive, not the answer, no doubles — and at most ONE of goed − 10 and
## goed + 10 (the first one named wins): with both, the answer is the middle of
## three numbers with the same last digit, a rule to learn instead of a sum.
static func _een_tiental(goed: int, lijst: Array) -> Array:
	var uit: Array = []
	var tien := 0
	for x in lijst:
		var v := int(x)
		if v <= 0 or v == goed or uit.has(v):
			continue
		if absi(v - goed) == 10:
			if tien != 0 and tien != v - goed:
				continue
			tien = v - goed
		uit.append(v)
	return uit

## Which two of the four row/column slips a turn names (`draai` 0 … 5).
const PAREN := [[0, 3], [1, 2], [0, 1], [2, 3], [0, 2], [1, 3]]

## The slips on a × b (the tray in rows): two of one row too few / too many and
## one column too few / too many (the pair from `draai`, so the right number is
## not always third on the strip), and added instead of multiplied
## (6 × 8, draai 0 → 40 / 54 / 14).
static func slips_keer(a: int, b: int, draai := 0) -> Array:
	var buren := [(a - 1) * b, (a + 1) * b, a * (b - 1), a * (b + 1)]
	var paar: Array = PAREN[posmod(draai, PAREN.size())]
	var uit: Array = []
	for v in [buren[int(paar[0])], buren[int(paar[1])], a + b]:
		if int(v) != a * b and not uit.has(int(v)) and int(v) > 0:
			uit.append(int(v))
	return uit

## The strip of the plaat card (`spreid`): the pair of `slips_keer` first, then
## the other two row/column slips and a + b — two above and two or three below,
## so the answer can stand on every place with real slips around it.
static func liever_keer(a: int, b: int, draai := 0) -> Array:
	var buren := [(a - 1) * b, (a + 1) * b, a * (b - 1), a * (b + 1)]
	var paar: Array = PAREN[posmod(draai, PAREN.size())]
	var lijst: Array = [buren[int(paar[0])], buren[int(paar[1])]]
	for i in buren.size():
		if not paar.has(i):
			lijst.append(buren[i])
	lijst.append(a + b)
	# one or two miscounted (a square tray has only two row/column slips)
	lijst.append_array([a * b - 1, a * b + 1, a * b - 2, a * b + 2])
	return _een_tiental(a * b, lijst)

## One step (one card): `{id, regel, som, goed, liever, min, max_getal, zaad}`.
## `regel` is the sentence WITHOUT the pictogram, `som` the sum line with the
## box in the gap (`80 − __ = 53`).
static func _stap(id: String, regel: String, som: String, goed: int, liever: Array,
		zaad: int, hoog: int) -> Dictionary:
	return {"id": id, "regel": regel, "som": som, "goed": goed, "liever": liever,
		"min": 1, "max_getal": hoog, "zaad": zaad}

## One turn.  The same n/band/dag/nr give the same turn (a reload, ⬅ Terug, a
## new day and a different N ask the same question: the game keeps n, band and
## dag of the turn in `ctx.data()`).
## `{band, n, dag, nr, totaal, rijen, breed, weg, over, gaten, stappen}`:
##   totaal  T, the cookies on the tray before the lights go out;
##   rijen/breed  how the tray is laid (groep 5: a × b, the question; else rows
##           of ten, the last one partial — groep 3 rows of five);
##   weg     the right answer of the last card;  over = T − weg (the block);
##   gaten   true in groep 3 (the leftover keeps its gaps on the tray);
##   stappen one card (groep 3/4) or two (groep 5: the tray, then what is gone).
static func maak(n: int, band: int, dag: int, nr := 0) -> Dictionary:
	var b := clampi(band, 3, 5)
	var nn := clampi(n, 1, 8)
	var rng := _rng(nn, b, dag, nr)
	var zaad := rng.randi_range(1, 99999)
	var t := 0
	var rijen := 0
	var breed := 10
	var weg := 0
	var stappen: Array = []
	if b <= 3:
		t = mini(20, per(b) * nn + rng.randi_range(4, 6))
		weg = rng.randi_range(2, mini(9, t - 2))
		breed = 5
		@warning_ignore("integer_division")
		rijen = (t + 4) / 5
	elif b == 4:
		var kan: Array = []
		for r in range(35, 45):
			var tt := per(b) * nn + r
			if tt <= 100 and tt % 10 <= 6:
				kan.append(tt)
		t = int(kan[rng.randi_range(0, kan.size() - 1)])
		var mogelijk := over_het_tiental(t, 12, mini(49, t - 12))
		weg = int(mogelijk[rng.randi_range(0, mogelijk.size() - 1)])
		@warning_ignore("integer_division")
		rijen = (t + 9) / 10
	else:
		rijen = clampi(nn + 2, 5, 9)
		var breedtes: Array = [6, 7, 8, 9]
		var start := rng.randi_range(0, 3)
		var mogelijk: Array = []
		for i in 4:
			breed = int(breedtes[(start + i) % 4])
			t = rijen * breed
			mogelijk = over_het_tiental(t, 11, mini(49, t - 11))
			if not mogelijk.is_empty():
				break
		weg = int(mogelijk[rng.randi_range(0, mogelijk.size() - 1)])
		stappen.append(_stap("plaat", T_PLAAT, "%d %s %d = __" % [rijen, KEER, breed], t,
			liever_keer(rijen, breed, rng.randi_range(0, PAREN.size() - 1)), zaad + 1, 99))
	var over := t - weg
	stappen.append(_stap("weg", T_WEG, "%d %s __ = %d" % [t, MIN, over], weg,
		liever_min(t, over, rng.randi_range(0, 1) == 0), zaad, 99))
	return {"band": b, "n": nn, "dag": dag, "nr": nr, "totaal": t, "rijen": rijen,
		"breed": breed, "weg": weg, "over": over, "gaten": b <= 3, "zaad": zaad,
		"stappen": stappen}

## The four numbers the strip of a step shows (the same call `Ui` makes for a
## `goed: n` card with `spreid`: the place of the answer comes from the seed,
## review 2026-12-13; `mijd`/a new seed only after a nap, see `UiDutje`).
static func keuzes(stap: Dictionary) -> Array[int]:
	return Afleiders.vier(int(stap["goed"]), int(stap["zaad"]),
		{"min": stap.get("min", 0), "max": stap.get("max_getal", 99),
			"liever": stap.get("liever", []), "spreid": true})

## How the leftover block lies: full rows of ten (a gap after five) and the
## loose ones.  53 → {5, 3}.
static func blok(over: int) -> Dictionary:
	@warning_ignore("integer_division")
	var tien := maxi(0, over) / 10
	return {"rijen": tien, "los": maxi(0, over) - tien * 10}

## The sentence as the card shows it: the cookie first.
static func zin(stap: Dictionary) -> String:
	return "%s %s" % [KOEKJE, str(stap.get("regel", T_WEG))]

## True when `antwoord` is the answer of `stap`.
static func keur(stap: Dictionary, antwoord: int) -> bool:
	return int(stap.get("goed", -1)) == antwoord

## Every child-facing sentence of the game (for the text tests).
static func zinnen() -> Array:
	return ["%s %s" % [ICOON, T_KNOP], "%s %s" % [ICOON, T_TAAK], "🛏 %s" % T_LEEG,
		"%s %s" % [KOEKJE, T_WEG], "%s %s" % [KOEKJE, T_PLAAT], T_UIT, T_AAN,
		T_DADER % "Boef"]
