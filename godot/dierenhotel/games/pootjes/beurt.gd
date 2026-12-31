class_name PootjesBeurt
extends RefCounted
## Laarsjes voor alle poten — de getallen en de zinnen van één beurt (tuin,
## het laarzenrek onder het afdakje; MINIGAMES-RESEARCH.md §1 #8, spec
## `.fanout/specs/godot/games-g-pootjes.md`).  Puur en statisch: geen wereld,
## geen ctx, zodat de tests elke groep, elk aantal gasten en elke dag kunnen
## aflopen zonder dat er een beurt loopt.
##
## HET REKENEN IS VAN HET SPEL ZELF; `core/sommen.gd` blijft bevroren.  Het
## regent in de tuin: elke poot krijgt een laarsje.  De gans en de bezoekende
## eendjes hebben 2 poten, hond, poes, konijn, vos en varken 4.  Een SOM VAN
## TWEE PRODUCTEN: `6 × 4 + 3 × 2 = 30`.
##
## Eén schaalregel (AGENTS.md §1): T = k·N + r met k = 4 (elke gast vier
## laarsjes) en r = 2·(e − g): g ganzen onder de gasten hebben er twee minder,
## e bezoekende eendjes brengen er elk twee bij.
##   groep 3 (vloer)  hoogstens 3 viervoeters, 1–2 eendjes, som als optelling
##                    `4 + 4 + 2 + 2 =` (T ≤ 18)
##   groep 4          alle gasten + 1–5 eendjes: `6 × 4 + 3 × 2 =` (T ≤ 44)
##   groep 5          alle gasten + 2–6 eendjes, dan een tweede kaart: hoeveel
##                    doosjes voor alle laarsjes, 6 of 8 per doosje (naar boven
##                    afronden: 30 in doosjes van 8 → 4) of de prijs `28 × €3 =`
##                    (≤ €100, hele euro's) — vóór de laarsjes uitgedeeld worden
## Een fout antwoord: geen hulp, dezelfde vraag blijft (`Ui.misser`).

const ZAAD := 40417

## The pictogram of the game (👢 1F462 is in `fonts/tekens.txt`; 🥾 is not).
const ICOON := "👢"
const ICOON_DOOS := "📦"
const ICOON_GELD := "💶"
const T_KNOP := "Laarsjes"                      ## the entry button on the rack
const T_TAAK := "Laarsjes voor alle poten"      ## the task card (≤ 6 words)
const T_LEEG := "nog geen gasten"               ## the bubble when nobody has a bed yet
## The card sentences WITHOUT the pictogram (the card puts it in front).
const T_VRAAG := "Hoeveel laarsjes voor alle poten?"          ## 👢 + 5 woorden, 35 tekens
## "Hoeveel doosjes van 8 zijn nodig?" had two readings (three FULL boxes, or
## boxes for every boot — review golf3); "for all the boots" asks the rounding
## up, like card 1 asks "for all the legs".
const T_DOOS := "Hoeveel doosjes voor alle laarsjes?"         ## 📦 + 5 woorden, 37 tekens
const T_PRIJS := "Wat kosten alle laarsjes samen?"            ## 💶 + 5 woorden, 33 tekens
## Line 2 of the box card: the numbers of the question (HOTEL.md §9).
const T_DOOS_SOM := "%d laarsjes, %d per doosje"

## Legs per guest kind (`ArtGasten.SOORTEN`) and of the visiting duck.
const POTEN := {"hond": 4, "poes": 4, "konijn": 4, "vos": 4, "varken": 4,
	"beer": 4, "kikker": 4, "olifant": 4,
	"gans": 2, "pinguin": 2, "eend": 2}

## The visiting ducks per band: [least, most].
const EENDEN := {3: [1, 2], 4: [1, 5], 5: [2, 6]}
## Groep 3 counts on: at most three four-legged animals come to the rack.
const VIER_MAX_G3 := 3
## Box sizes and prices of groep 5.
const DOZEN := [6, 8]
const PRIJZEN := [3, 2]
const PRIJS_MAX := 100

static func poten(soort: String) -> int:
	return int(POTEN.get(soort, 4))

## How many geese are among the first `n` guests of `State.gasten_pool()`
## (Gerrit the goose is the fifth): the default when the game does not pass
## the real hotel's count.
static func ganzen_in_pool(n: int) -> int:
	return 1 if n >= 5 else 0

static func _rng(band: int, n: int, dag: int, ganzen: int, zaad: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = int(zaad) * 1000003 + dag * 7919 + n * 131 + band * 17 + ganzen * 3
	return r

## One turn: `{band, n, dag, ganzen, vier, twee, eenden, goed, som, regel,
## liever, min, max, kaart2}`.  `vier` four-legged animals and `twee`
## two-legged ones (`ganzen` geese among the guests + `eenden` visiting
## ducks) stand at the rack; `goed` = 4·vier + 2·twee.  `kaart2` is empty
## below groep 5, else `{soort: "doos"|"prijs", per, goed, som, regel, liever,
## min, max}`.  The same arguments give the same turn (a reload asks the same
## question).  `ganzen` < 0: the geese of the default guest pool.  `nr` = the
## turns finished before this one (`beurt_nr`): the ducks step on by one per
## turn from the day's own count, so a second turn on one day never asks the
## sum just answered (review golf3: every turn of a day asked the same sum).
static func maak(n: int, band: int, dag: int, ganzen := -1, zaad := ZAAD, nr := 0) -> Dictionary:
	var b := clampi(band, 3, 5)
	var nn := clampi(n, 1, 8)
	var g := ganzen_in_pool(nn) if ganzen < 0 else clampi(ganzen, 0, nn)
	var rng := _rng(b, nn, dag, g, zaad)
	var bereik: Array = EENDEN[b]
	var lo := int(bereik[0])
	var span := int(bereik[1]) - lo + 1
	# `randi_range(0, span - 1) + lo` draws what `randi_range(lo, hi)` drew, so
	# turn 0 of every day is the turn it always was
	var e := lo + posmod(rng.randi_range(0, span - 1) + maxi(nr, 0), span)
	var vier := nn - g
	if b <= 3:
		vier = mini(vier, VIER_MAX_G3)
	var twee := g + e
	var t := 4 * vier + 2 * twee
	var o := {"band": b, "n": nn, "dag": dag, "ganzen": g, "eenden": e,
		"vier": vier, "twee": twee, "goed": t, "regel": T_VRAAG,
		"som": som(vier, twee, b), "liever": liever(vier, twee),
		"min": 2, "max": 4 * (vier + twee) + 10, "kaart2": {}}
	if b >= 5:
		# box and price take turns over the day's turns as over the days
		o["kaart2"] = kaart2(t, dag + maxi(nr, 0), rng)
	return o

## Line 2 of the first card: the numbers of the sum in their order.  Groep 4
## and 5 two products, four-legged first (`6 × 4 + 3 × 2 =`); groep 3 counts
## on (`4 + 4 + 2 =`).
static func som(vier: int, twee: int, band: int) -> String:
	if band <= 3:
		var delen: Array[String] = []
		for i in vier:
			delen.append("4")
		for i in twee:
			delen.append("2")
		return " + ".join(delen) + " ="
	if vier <= 0:
		return "%d × 2 =" % twee
	if twee <= 0:
		return "%d × 4 =" % vier
	return "%d × 4 + %d × 2 =" % [vier, twee]

## The classic slips, most likely first: the tables swapped (2·vier + 4·twee),
## the two-legged forgotten (4·vier), one animal too many or too few (± 4,
## ± 2), every animal counted as four or as two legs, a ten off.  Never the
## answer, never 0 or less, no duplicates.
static func liever(vier: int, twee: int) -> Array:
	var t := 4 * vier + 2 * twee
	var ruw := [2 * vier + 4 * twee, 4 * vier, t + 4, t - 2, t + 2, t - 4,
		4 * (vier + twee), 2 * (vier + twee), t + 10, t - 10]
	var uit: Array = []
	for v in ruw:
		if int(v) > 0 and int(v) != t and not uit.has(int(v)):
			uit.append(int(v))
	return uit

## Groep 5's second card for `t` boots: on an even day the boxes (6 or 8 per
## box, round UP: a box with a few in it is still a box), on an odd day the
## price per boot (€3 or €2, the total ≤ €100, whole euros).  A total that
## €2 cannot keep under €100 always gets boxes.
static func kaart2(t: int, dag: int, rng: RandomNumberGenerator) -> Dictionary:
	var prijs := 0
	if dag % 2 == 1:
		for p in PRIJZEN:
			if t * int(p) <= PRIJS_MAX:
				prijs = int(p)
				break
	if prijs > 0:
		return prijs_kaart(t, prijs)
	var per: int = DOZEN[rng.randi_range(0, DOZEN.size() - 1)]
	if t % per == 0:
		# an exact fit hides the rounding up: take the other box when it does not fit
		var ander: int = DOZEN[1] if per == DOZEN[0] else DOZEN[0]
		if t % ander != 0:
			per = ander
	return doos_kaart(t, per)

static func doos_kaart(t: int, per: int) -> Dictionary:
	@warning_ignore("integer_division")
	var vol := t / per
	var goed := vol + (1 if t % per != 0 else 0)
	var ander: int = 6 if per == 8 else 8
	@warning_ignore("integer_division")
	var bij_ander := (t + ander - 1) / ander
	var ruw := [vol, goed + 1, bij_ander, goed - 2, goed + 2, goed - 1]
	var lv: Array = []
	for v in ruw:
		if int(v) > 0 and int(v) != goed and not lv.has(int(v)):
			lv.append(int(v))
	return {"soort": "doos", "per": per, "t": t, "goed": goed,
		"regel": T_DOOS, "icoon": ICOON_DOOS,
		"som": T_DOOS_SOM % [t, per], "liever": lv, "min": 1, "max": goed + 10}

static func prijs_kaart(t: int, prijs: int) -> Dictionary:
	var goed := t * prijs
	# real slips first, on both sides: the carry forgotten (28 × 3 → 64), one
	# boot fewer or more, added instead of multiplied, the price one too high;
	# the ± 10 only as a last resort
	@warning_ignore("integer_division")
	var zonder_onthouden := (t / 10) * prijs * 10 + (t % 10) * prijs % 10
	var ruw := [zonder_onthouden, goed - prijs, goed + prijs, t + prijs,
		t * (prijs + 1), goed - 10, goed + 10]
	var lv: Array = []
	for v in ruw:
		if int(v) > 0 and int(v) != goed and not lv.has(int(v)):
			lv.append(int(v))
	return {"soort": "prijs", "per": prijs, "t": t, "goed": goed,
		"regel": T_PRIJS, "icoon": ICOON_GELD,
		"som": "%d × €%d =" % [t, prijs], "liever": lv, "min": 1,
		"max": goed + 40}

## The sentence of the first card as the card shows it: the pictogram first.
static func zin(beurt: Dictionary) -> String:
	return "%s %s" % [ICOON, str(beurt.get("regel", T_VRAAG))]

## The sentence of the second card (groep 5), "" when there is none.
static func zin2(beurt: Dictionary) -> String:
	var k: Dictionary = beurt.get("kaart2", {})
	if k.is_empty():
		return ""
	return "%s %s" % [str(k["icoon"]), str(k["regel"])]

## Every child-facing sentence of the game (for the text tests).
static func zinnen() -> Array[String]:
	var uit: Array[String] = ["%s %s" % [ICOON, T_KNOP], "%s %s" % [ICOON, T_TAAK],
		"%s %s" % [ICOON, T_VRAAG], "%s %s" % [ICOON_GELD, T_PRIJS]]
	uit.append("%s %s" % [ICOON_DOOS, T_DOOS])
	return uit

## True when `antwoord` answers card 1 (`kaart` 1) or card 2 (`kaart` 2).
static func keur(beurt: Dictionary, antwoord: int, kaart := 1) -> bool:
	if kaart == 2:
		var k: Dictionary = beurt.get("kaart2", {})
		return not k.is_empty() and int(k["goed"]) == antwoord
	return int(beurt.get("goed", -1)) == antwoord
