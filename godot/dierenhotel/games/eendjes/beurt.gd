class_name EendjesBeurt
extends RefCounted
## Eendjes vissen — de getallen en de zinnen van één beurt (zwembad, golf3,
## 2026-12-11; MINIGAMES-RESEARCH.md §3 "Eendjes vissen").  Puur en statisch:
## geen wereld, geen ctx, zodat de tests elke groep, elk aantal gasten en elke
## dag kunnen aflopen zonder dat er een beurt loopt.  `core/sommen.gd` blijft
## bevroren; dit bestand leest alleen `Sommen.Prng`.
##
## De gasten vissen elk een badeendje uit het bad; onder elk eendje staat een
## getal.  De vraag: hoeveel punten zijn het samen?  De getallen zijn zo
## gekozen dat er HANDIGE PAREN in zitten (27 + 13 = 40): wie de paren ziet,
## rekent in tientallen verder.
##
##   groep 3 (vloer, alleen via `groep3()`): drie eendjes 1..9, één paar maakt
##            10 (7 + 3), samen ≤ 19.
##   groep 4  drie of vier eendjes met getallen van twee cijfers, één paar
##            dat een tiental maakt over de tien heen (27 + 13 = 40) en één of
##            twee losse eendjes, samen ≤ 100 en nooit een heel tiental:
##            `27 + 14 + 13 + 21 = __` → 75.
##   groep 5  één eendje is van GOUD en telt dubbel: eerst `2 × 35 = __`, dan
##            het totaal met het dubbele erin (`27 + 13 + 70 = __`), samen tot
##            ≈ 200.  Twee kaarten.
##
## Eén schaalregel (HOTEL.md §3): N = het aantal gasten geeft het aantal
## eendjes (3 bij N ≤ 3, anders 4) en de grootte van het totaal: groep 4
## T ≈ 7·N + 36 + r (r 0..8) bij drie eendjes, T ≈ 3·N + 50 + 3·r (r 0..9,
## over drie tientallen) bij vier, hooguit 100; groep 5 T ≈ 14·N + 86 + r
## (r 0..9, hooguit 200).
##
## Na het goede totaal geeft de prijzenplank ALTIJD een prijs; een hoger totaal
## geeft een mooiere (`prijs`): 🎈 ballon, 🧸 beer, 👑 kroon.

# ------------------------------------------------------------------ zinnen

## Child-facing strings (HOTEL.md §9: ≤ 8 words AND ≤ 40 characters with the
## pictogram in front).  🦆 (1F986), ✨ (2728), 🎁 🎈 🧸 👑 and 🛏 are all in
## `fonts/tekens.txt`; 🎣 and 🏆 are NOT, so the game does without them.
const ICOON := "🦆"
const ICOON_GOUD := "✨"
const ICOON_PRIJS := "🎁"
const T_KNOP := "Eendjes vissen"                     ## the entry on the pool
const T_TAAK := "Vis de eendjes"                     ## the board card, ≤ 6 words
const T_SAMEN := "Hoeveel punten zijn het samen?"     ## 🦆 + 30 = 32 tekens, 6 woorden
const T_DUBBEL := "Gouden eend telt dubbel: hoeveel?" ## ✨ + 33 = 35 tekens, 6 woorden
const T_LEEG := "nog geen gasten"
const T_PRIJS := "Een prijs van de plank!"           ## 🎁 + 23 = 25 tekens, 6 woorden
const T_TITEL := "de eendjes"
const PRIJZEN := [
	{"icoon": "🎈", "tekst": "Een ballon!", "naam": "ballon"},
	{"icoon": "🧸", "tekst": "Een knuffelbeer!", "naam": "beer"},
	{"icoon": "👑", "tekst": "De gouden kroon!", "naam": "kroon"},
]

# ------------------------------------------------------------------ getallen

const ZAAD := 4243
const MIN_EENDJES := 3
const MAX_EENDJES := 4
const MAX_4 := 100
const MAX_5 := 200

## Three ducks for a small hotel, four from four guests on.
static func aantal(n_gasten: int) -> int:
	return MIN_EENDJES if n_gasten <= 3 else MAX_EENDJES

## The total the turn aims at (before it is split into ducks).  Groep 4 with
## four ducks (N ≥ 4) spreads over three tens (review golf3: 7·N + 36 + 0..8 in
## whole tens gave one or two answers per N — at N 5 always 70).
static func doel(band: int, n: int, r: int) -> int:
	var nn := clampi(n, 1, 8)
	if band <= 3:
		return 10 + clampi(r, 2, 9)
	if band == 4:
		if aantal(nn) == MAX_EENDJES:
			return mini(MAX_4, 3 * nn + 50 + 3 * posmod(r, 10))
		return mini(MAX_4, 7 * nn + 36 + posmod(r, 9))
	return mini(MAX_5, 14 * nn + 86 + posmod(r, 10))

## A whole number in [a, b] from the generator.
static func _tal(rng: Sommen.Prng, a: int, b: int) -> int:
	if b <= a:
		return a
	return a + mini(b - a, int(floor(rng.volgende() * float(b - a + 1))))

## A handy pair of two two-digit numbers that make `som` (a multiple of ten,
## ≥ 30) and cross the ten: the ones are 1..9 and add up to 10 (27 + 13).
static func _paar(rng: Sommen.Prng, som: int) -> Array:
	@warning_ignore("integer_division")
	var tien := som / 10
	var t := _tal(rng, 1, maxi(1, tien - 2))
	var e := _tal(rng, 1, 9)
	var b := 10 * t + e
	return [som - b, b]

## One turn: `{band, n, dag, nr, aantal, eendjes, paren, goud, dubbel, totaal,
## kaarten, prijs, som}`.  The same arguments give the same turn (a reload asks
## the same question); `nr` is the turn's number of the day (review golf3: a
## second turn on one day was the same sum with the same strip — remembered,
## not added up), 0 keeps every turn of before.  `eendjes` is in the order the guests fish them:
## `[{getal, goud}]`; `paren` the index pairs that make a ten; `kaarten` the
## cards in order (groep 5: `dubbel` first, then `samen`), each
## `{id, regel, som, goed, liever, min, max}` with the pictogram in `regel`.
static func maak(n: int, band: int, dag: int, nr := 0) -> Dictionary:
	var b := clampi(band, 3, 5)
	var nn := clampi(n, 1, 8)
	var d := aantal(nn)
	var poging := 0
	var uit := {}
	while poging < 60:
		var rng := Sommen.Prng.new(ZAAD + 7919 * b + 101 * nn + 13 * dag + 100003 * poging
			+ 1000033 * nr)
		uit = _probeer(rng, b, nn, d)
		poging += 1
		if not uit.is_empty():
			break
	if uit.is_empty():
		uit = _reserve(b, d)
	uit["band"] = b
	uit["n"] = nn
	uit["dag"] = dag
	uit["nr"] = nr
	# the ducks that were really made (groep 3 always makes three)
	uit["aantal"] = (uit["eendjes"] as Array).size()
	uit["kaarten"] = kaarten(uit)
	uit["prijs"] = prijs(b, int(uit["totaal"]))
	return uit

## One draw; `{}` when two ducks came out the same or a number fell outside.
static func _probeer(rng: Sommen.Prng, b: int, n: int, d: int) -> Dictionary:
	var getallen: Array = []     # [getal, paar-nr (-1 = los), goud]
	var t := doel(b, n, _tal(rng, 0, 9))
	if b <= 3:
		var a := _tal(rng, 1, 9)
		if a == 5:
			a = 6
		getallen = [[a, 0, false], [10 - a, 0, false], [t - 10, -1, false]]
	elif b == 4:
		if d == 3:
			@warning_ignore("integer_division")
			var p := _tal(rng, 3, mini(5, (t - 10) / 10))
			var paar := _paar(rng, 10 * p)
			# the loose duck is never a whole ten (`11 + 19 + 20` is too easy)
			if posmod(t - 10 * p, 10) == 0:
				return {}
			getallen = [[paar[0], 0, false], [paar[1], 0, false], [t - 10 * p, -1, false]]
		else:
			# four ducks: ONE handy pair and two loose ducks whose sum keeps its
			# ones, so the total is never a whole ten (review golf3: two pairs
			# made every total a ten — at N 5 always 70)
			if posmod(t, 10) == 0:
				return {}
			@warning_ignore("integer_division")
			var p := _tal(rng, 3, mini(5, (t - 23) / 10))
			var rest := t - 10 * p
			var c1 := _tal(rng, 11, rest - 12)
			var c2 := rest - c1
			if posmod(c1, 10) == 0 or posmod(c2, 10) == 0:
				return {}
			var paar := _paar(rng, 10 * p)
			getallen = [[paar[0], 0, false], [paar[1], 0, false], [c1, -1, false], [c2, -1, false]]
	else:
		var g := _tal(rng, 13, 45)
		if posmod(g, 10) == 0:
			g += 3
		var rest := t - 2 * g
		var c := 0
		if d == 4:
			c = _tal(rng, 11, 39)
			if posmod(c, 10) == 0:
				c += 1
			rest -= c
		var p := clampi(int(round(float(rest) / 10.0)), 3, 9)
		while 10 * p + c + 2 * g > MAX_5 and p > 3:
			p -= 1
		var paar := _paar(rng, 10 * p)
		getallen = [[paar[0], 0, false], [paar[1], 0, false]]
		if d == 4:
			getallen.append([c, -1, false])
		getallen.append([g, -1, true])
	# every duck its own number, the right size
	var gezien := {}
	for x in getallen:
		var v := int(x[0])
		if gezien.has(v):
			return {}
		gezien[v] = true
		if b <= 3 and (v < 1 or v > 9):
			return {}
		if b >= 4 and (v < 11 or v > 89):
			return {}
	# the guests fish them in a mixed order: a pair is not always side by side
	for i in range(getallen.size() - 1, 0, -1):
		var j := _tal(rng, 0, i)
		var tmp = getallen[i]
		getallen[i] = getallen[j]
		getallen[j] = tmp
	var eendjes: Array = []
	var paren := {}
	var goud := -1
	for i in getallen.size():
		var x: Array = getallen[i]
		eendjes.append({"getal": int(x[0]), "goud": bool(x[2])})
		if bool(x[2]):
			goud = i
		if int(x[1]) >= 0:
			var k := int(x[1])
			if not paren.has(k):
				paren[k] = []
			(paren[k] as Array).append(i)
	var lijst: Array = []
	for k in paren.keys():
		lijst.append(paren[k])
	var uit := {"eendjes": eendjes, "paren": lijst, "goud": goud}
	uit["dubbel"] = 2 * int((eendjes[goud] as Dictionary)["getal"]) if goud >= 0 else 0
	uit["totaal"] = totaal(eendjes)
	uit["som"] = som_samen(eendjes)
	var max_t := 19 if b <= 3 else (MAX_4 if b == 4 else MAX_5 + 19)
	if int(uit["totaal"]) > max_t:
		return {}
	return uit

## Never reached in the tests (60 draws always find one); a fixed turn so the
## game can never be without a question.
static func _reserve(b: int, d: int) -> Dictionary:
	var getallen: Array = [[7, false], [3, false], [5, false]]
	var paren: Array = [[0, 1]]
	if b == 4:
		getallen = [[27, false], [40, false], [13, false]]
		paren = [[0, 2]]
		if d == 4:
			getallen = [[27, false], [16, false], [13, false], [21, false]]
	elif b >= 5:
		getallen = [[27, false], [35, true], [13, false]]
		paren = [[0, 2]]
		if d == 4:
			getallen.append([21, false])
	var eendjes: Array = []
	var goud := -1
	for i in getallen.size():
		eendjes.append({"getal": int(getallen[i][0]), "goud": bool(getallen[i][1])})
		if bool(getallen[i][1]):
			goud = i
	return {"eendjes": eendjes, "paren": paren, "goud": goud,
		"dubbel": 2 * int(eendjes[goud]["getal"]) if goud >= 0 else 0,
		"totaal": totaal(eendjes), "som": som_samen(eendjes)}

## What the ducks are worth together: the golden one counts twice.
static func totaal(eendjes: Array) -> int:
	var s := 0
	for e in eendjes:
		var v := int((e as Dictionary)["getal"])
		s += 2 * v if bool((e as Dictionary).get("goud", false)) else v
	return s

## The sum line of the total card, in the order the ducks were fished; the
## golden duck enters as its double ("27 + 70 + 13 ="), because the child
## worked that out on the card before.
static func som_samen(eendjes: Array) -> String:
	var delen: Array = []
	for e in eendjes:
		var v := int((e as Dictionary)["getal"])
		delen.append(str(2 * v if bool((e as Dictionary).get("goud", false)) else v))
	return "%s =" % " + ".join(PackedStringArray(delen))

## The cards of the turn, in order.  The wrong numbers the game names
## (`liever`) are the classic slips; `ui/afleiders.gd` fills the strip up to
## four with neighbours.
##   dubbel: the number itself (not doubled), only the tens doubled (2 × 23 =
##           43), only the ones (26), the lost or the doubled ten (2 × 37 = 64,
##           2 × 23 = 56);
##   samen:  the lost or doubled ten of a pair (T − 10 or T + 10, the day
##           decides), a duck forgotten (the last one fished, the first), a duck
##           counted twice, groep 5 the golden duck counted once.
## Never the ten below AND the ten above on one strip (`_een_tien`).
static func kaarten(beurt: Dictionary) -> Array:
	var uit: Array = []
	var b := int(beurt.get("band", 4))
	var eendjes: Array = beurt["eendjes"]
	var t := int(beurt["totaal"])
	var goud := int(beurt.get("goud", -1))
	var dag := int(beurt.get("dag", 0))
	var nr := int(beurt.get("nr", 0))
	var plafond := 99 if b <= 3 else (MAX_4 if b == 4 else 299)
	# the values as they stand on the sum line (the golden duck as its double)
	var waarden: Array = []
	for e in eendjes:
		var v := int((e as Dictionary)["getal"])
		waarden.append(2 * v if bool((e as Dictionary).get("goud", false)) else v)
	if goud >= 0:
		var g := int((eendjes[goud] as Dictionary)["getal"])
		var dub := 2 * g
		var een := posmod(g, 10)
		var tien := dub - 10 if een >= 5 else dub + 10
		var rng1 := Sommen.Prng.new(ZAAD * 7 + 31 * dag + 1009 * nr + dub)
		uit.append({"id": "dubbel", "regel": "%s %s" % [ICOON_GOUD, T_DUBBEL],
			"icoon": ICOON_GOUD, "tekst": T_DUBBEL,
			"som": "2 × %d =" % g, "goed": dub,
			"liever": _een_tien(dub, tien, [g, dub - een, g + een], [], plafond, rng1),
			"min": 1, "max": plafond})
	var slip := t - 10 if posmod(dag + t + nr, 2) == 0 or t + 10 > plafond else t + 10
	var vergeten := t - int(waarden[waarden.size() - 1])
	var onder: Array = [vergeten, t - int(waarden[0])]
	if goud >= 0:
		onder.push_front(t - int((eendjes[goud] as Dictionary)["getal"]))
	var klein: Array = waarden.duplicate()
	klein.sort()
	var boven: Array = [t + int(klein[0]), t + int(klein[1])]
	var liever: Array = []
	if b <= 3:
		liever = _schoon([vergeten, t + 1], t, plafond)
	else:
		var rng2 := Sommen.Prng.new(ZAAD * 11 + 31 * dag + 1009 * nr + t)
		liever = _een_tien(t, slip, onder, boven, plafond, rng2)
	uit.append({"id": "samen", "regel": "%s %s" % [ICOON, T_SAMEN],
		"icoon": ICOON, "tekst": T_SAMEN,
		"som": str(beurt["som"]), "goed": t, "liever": liever,
		"min": 1, "max": plafond})
	return uit

## The named slips of a `spreid` strip with ONE ten slip (review golf3: with
## both `goed − 10` and `goed + 10` on it, the answer was "the middle of three
## with the same last digit", found without adding up).  `tien` comes first on
## its side; the other side gets at least two slips of its own (named, else a
## step of 1 … 9 from the turn's generator) before the strip would reach for the
## other ten — `Afleiders._gespreid` takes ± 10 first — so it only ever shows
## when the whole strip stands on that side.
static func _een_tien(goed: int, tien: int, onder: Array, boven: Array, plafond: int,
		rng: Sommen.Prng) -> Array:
	var ander := 2 * goed - tien
	var laag := tien < goed
	var zijde: Array = [tien]
	var tegen: Array = []
	for v in onder + boven:
		var w := int(v)
		if w == goed or w == ander or w < 1 or w > plafond:
			continue
		if (w < goed) == laag:
			if not zijde.has(w):
				zijde.append(w)
		elif not tegen.has(w):
			tegen.append(w)
	var stappen: Array = [1, 2, 3, 4, 5, 6, 7, 8, 9]
	for i in range(stappen.size() - 1, 0, -1):
		var j := _tal(rng, 0, i)
		var tmp = stappen[i]
		stappen[i] = stappen[j]
		stappen[j] = tmp
	for st in stappen:
		if tegen.size() >= 2:
			break
		var w := goed + (int(st) if laag else -int(st))
		if w >= 1 and w <= plafond and not tegen.has(w):
			tegen.append(w)
	return _schoon(zijde + tegen, goed, plafond)

static func _schoon(lijst: Array, goed: int, plafond: int) -> Array:
	var uit: Array = []
	for v in lijst:
		var w := int(v)
		if w > 0 and w <= plafond and w != goed and not uit.has(w):
			uit.append(w)
	return uit

## The prize from the shelf: always one, a nicer one for a higher total.
## Groep 4: < 60 🎈, < 80 🧸, else 👑; groep 5: < 120, < 160; groep 3: < 14, < 17.
static func prijs(band: int, t: int) -> Dictionary:
	var grens: Array = [60, 80]
	if band <= 3:
		grens = [14, 17]
	elif band >= 5:
		grens = [120, 160]
	var i := 0 if t < int(grens[0]) else (1 if t < int(grens[1]) else 2)
	var p: Dictionary = (PRIJZEN[i] as Dictionary).duplicate()
	p["niveau"] = i
	return p

## The prize's bubble: "🎈 Een ballon!".
static func prijs_zin(p: Dictionary) -> String:
	return "%s %s" % [str(p.get("icoon", "")), str(p.get("tekst", ""))]

## What a duck shows on its belly in the world: "27", golden "✨ 35".
static func label(eend: Dictionary) -> String:
	var v := str(int(eend.get("getal", 0)))
	return "%s %s" % [ICOON_GOUD, v] if bool(eend.get("goud", false)) else v

## Every sentence a child can meet in this game (for the tests).
static func zinnen() -> Array:
	var uit: Array = ["%s %s" % [ICOON, T_SAMEN], "%s %s" % [ICOON_GOUD, T_DUBBEL],
		"%s %s" % [ICOON_PRIJS, T_PRIJS], "%s %s" % [ICOON, T_KNOP],
		"%s %s" % [ICOON, T_TAAK], "🛏 %s" % T_LEEG]
	for p in PRIJZEN:
		uit.append(prijs_zin(p))
	return uit

## True when `antwoord` is the answer of card `kaart`.
static func keur(kaart: Dictionary, antwoord: int) -> bool:
	return int(kaart.get("goed", -1)) == antwoord
