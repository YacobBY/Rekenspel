extends RefCounted
class_name KnikkersBeurt
## De knikkerverzameling — de getallen en de zinnen van één beurt (kamer 1,
## 2026-12-15; spec: .fanout/specs/godot/games-g-knikkers.md).  Puur en
## statisch: geen wereld, geen ctx.  `core/sommen.gd` is bevroren; dit bestand
## LEEST alleen `Sommen.Prng`, zodat een dag altijd dezelfde verzameling geeft
## en herladen dezelfde beurt.
##
## PLAATSWAARDE EN SPRONGEN VAN 10 EN 100.  Een gast heeft een
## knikkerverzameling: losse knikkers, kokers van 10 (op de koker staat "10",
## de knikkers erin zijn niet te tellen) en in groep 5 dozen van 100.
##
##   groep 4 (de vloer): kaart 1 "💎 Hoeveel knikkers zijn het?" — 6 kokers en
##            7 los = 67; één op de twee keer een handvol los van meer dan tien
##            (4 kokers en 12 los = 52).  Kaart 2, over het tiental:
##            "erbij" — een vriend geeft 1 of 2 kokers en wat los (67 + 25), of
##            "weg" — hij geeft er een paar weg (67 − 9, soms 63 − 18).
##   groep 5: kaart 1 dozen + kokers + los (348), met af en toe een nul
##            (3 dozen, 0 kokers, 6 los = 306 — de klassieke val).  Kaart 2 een
##            sprong van 10 of 100: een koker erbij over de honderd (395 + 10),
##            een koker weg onder de honderd door (306 − 10), een doos erbij of
##            weg (348 + 100, 348 − 100).  Alles ≤ 1000.
##   groep 3 (alleen als vloer in een test, `Proef.groep3()`): tot 50, kaart 2
##            één koker erbij.
##
## Eén schaalregel (HOTEL.md §3): groep 4 A = 7·N + 20 + r, groep 5
## C = 80·N + 120 + r, dus T = k·N + r.  Een dag heeft meer dan één beurt: `nr`
## (de beurten die al af zijn) zit in het zaad; een open vraag houdt haar nr.

const ZAAD := 61729

## Pictogrammen (alle vijf in de lettertypen; er is geen knikker-emoji, en
## 🔮 🟢 🔵 🎱 ⚪ zitten niet in de subset): de knikkers 💎, iets erbij 🎁, iets
## weggeven 👋, de nieuwe doos 📦, het eind ✨.
const ICOON := "💎"
const ICOON_BIJ := "🎁"
const ICOON_WEG := "👋"
const ICOON_ROL := "📦"
const ICOON_AF := "✨"

## Kaartzinnen (≤ 8 woorden, ≤ 40 tekens met het pictogram).
const T_HOEVEEL := "Hoeveel knikkers zijn het?"         ## 4 woorden, 26 tekens
const T_NU := "Hoeveel knikkers zijn het nu?"           ## 5 woorden, 29 tekens
const T_OVER := "Hoeveel knikkers blijven er over?"     ## 5 woorden, 33 tekens
const T_ROL := "De knikkers rollen in de doos"          ## 6 woorden, 29 tekens
const T_AF := "Alles zit in de nieuwe doos!"            ## 6 woorden, 28 tekens
const T_LEEG := "nog geen gasten"
const KNOP := "Knikkers"
const TAAK := "Tel de knikkers"                         ## 3 woorden

## De soorten van kaart 2.
const BIJ := "bij"                 ## groep 3/4: kokers en los erbij
const WEG := "weg"                 ## groep 4: los (en soms een koker) weg
const KOKER_BIJ := "koker_bij"     ## groep 5: + 10 over de honderd
const KOKER_WEG := "koker_weg"     ## groep 5: − 10 onder de honderd door
const DOOS_BIJ := "doos_bij"       ## groep 5: + 100
const DOOS_WEG := "doos_weg"       ## groep 5: − 100
const SOORTEN5 := [KOKER_BIJ, KOKER_WEG, DOOS_BIJ, DOOS_WEG]

## Het plafond van de strook per groep.
const MAX4 := 100
const MAX5 := 1000

## Alle zinnen die een kind te zien krijgt.
static func zinnen() -> Array[String]:
	return [T_HOEVEEL, T_NU, T_OVER, T_ROL, T_AF, T_LEEG, KNOP, TAAK, "10", "100", "888"]

## De zinnen die als `regel` op een kaart staan.
static func vragen() -> Array[String]:
	return [T_HOEVEEL, T_NU, T_OVER, T_ROL, T_AF]

## De beurt `nr` van vandaag voor `n_gasten` gasten in groep `band` (3, 4, 5).
## Sleutels: band, dozen, kokers, los, totaal (kaart 1), soort (kaart 2),
## bij_dozen, bij_kokers, bij_los (wat erbij komt), weg (het getal op de zak),
## uitkomst (kaart 2), vragen (twee: {soort, goed, liever, min, max, zin, icoon}).
static func maak(n_gasten: int, band: int, dag: int, nr: int = 0) -> Dictionary:
	var n := clampi(n_gasten, 1, 8)
	var g := clampi(band, 3, 5)
	var rnd := Sommen.Prng.new(ZAAD + dag * 41 + n_gasten * 13 + band + maxi(nr, 0) * 7919)
	var b := {"band": g, "dozen": 0, "kokers": 0, "los": 0, "totaal": 0, "soort": "",
		"bij_dozen": 0, "bij_kokers": 0, "bij_los": 0, "weg": 0, "uitkomst": 0}
	if g <= 4:
		_klein(b, n, g, rnd)
	else:
		_groot(b, n, rnd)
	var a := int(b["totaal"])
	var r := int(b["uitkomst"])
	var hoog := MAX5 if g >= 5 else MAX4
	var vragen: Array = []
	vragen.append(_vraag("hoeveel", a, liever_tel(b), T_HOEVEEL, ICOON, hoog))
	var weg := str(b["soort"]) in [WEG, KOKER_WEG, DOOS_WEG]
	vragen.append(_vraag(str(b["soort"]), r, liever_sprong(b), T_OVER if weg else T_NU,
		ICOON_WEG if weg else ICOON_BIJ, hoog))
	b["vragen"] = vragen
	return b

## Groep 3/4: tubes and loose ones, then across the ten.
static func _klein(b: Dictionary, n: int, g: int, rnd: Sommen.Prng) -> void:
	var a: int
	if g == 3:
		a = 12 + 3 * n + _tot(rnd, 8)
	else:
		a = 20 + 7 * n + _tot(rnd, 12)
	if a % 10 == 0:
		a += 3
	@warning_ignore("integer_division")
	var t := a / 10
	var l := a % 10
	# one in two (review 2026-12-15: plain tens and ones is groep 3 work): a
	# handful of more than ten loose ones (4 tubes and 12 loose)
	if g == 4 and _tot(rnd, 2) == 0 and l <= 5 and t >= 3:
		t -= 1
		l += 10
	b["kokers"] = t
	b["los"] = l
	b["totaal"] = a
	var e := a % 10
	if g == 3:
		b["soort"] = BIJ
		b["bij_kokers"] = 1
		b["uitkomst"] = a + 10
		return
	var soort := BIJ if _tot(rnd, 2) == 0 else WEG
	if soort == WEG and e >= 9:
		soort = BIJ
	if soort == BIJ:
		var kokers := 1 + _tot(rnd, 2)
		var kies: Array[int] = []
		while kies.is_empty() and kokers >= 1:
			for m in range(2, 10):
				if e + m >= 10 and a + 10 * kokers + m <= 99:
					kies.append(m)
			if kies.is_empty():
				kokers -= 1
		if kies.is_empty():
			soort = WEG
		else:
			var m := kies[_tot(rnd, kies.size())]
			b["soort"] = BIJ
			b["bij_kokers"] = kokers
			b["bij_los"] = m
			b["uitkomst"] = a + 10 * kokers + m
			return
	# give some away, across the ten: more than the ones of the total
	var kies_w: Array[int] = []
	for w in range(maxi(3, e + 1), 10):
		if a - w >= 11 and a - w != w:
			kies_w.append(w)
	if kies_w.is_empty():
		kies_w.append(9)           # never reached (a ≤ 87, a nine goes to "bij")
	var w := kies_w[_tot(rnd, kies_w.size())]
	if _tot(rnd, 3) == 0 and a - (w + 10) >= 11 and a - (w + 10) != w + 10:
		w += 10
	b["soort"] = WEG
	b["weg"] = w
	b["uitkomst"] = a - w

## Groep 5: boxes, tubes and loose ones, then a jump of 10 or 100.
static func _groot(b: Dictionary, n: int, rnd: Sommen.Prng) -> void:
	var c := 120 + 80 * n + _tot(rnd, 100)
	@warning_ignore("integer_division")
	var h := c / 100
	@warning_ignore("integer_division")
	var t := (c / 10) % 10
	var l := c % 10
	var soort: String = SOORTEN5[_tot(rnd, SOORTEN5.size())]
	match soort:
		KOKER_BIJ:
			t = 9
			h = mini(h, 8)
		KOKER_WEG:
			t = 0
			if l == 0:
				l = 1 + _tot(rnd, 9)
		_:
			# now and then a nought: no tubes, or no loose ones
			var nul := _tot(rnd, 3)
			if nul == 0:
				t = 0
			elif nul == 1:
				l = 0
	if t == 0 and l == 0:
		l = 1 + _tot(rnd, 9)
	h = clampi(h, 2, 8)
	c = 100 * h + 10 * t + l
	b["dozen"] = h
	b["kokers"] = t
	b["los"] = l
	b["totaal"] = c
	b["soort"] = soort
	match soort:
		KOKER_BIJ:
			b["bij_kokers"] = 1
			b["uitkomst"] = c + 10
		KOKER_WEG:
			b["weg"] = 10
			b["uitkomst"] = c - 10
		DOOS_BIJ:
			b["bij_dozen"] = 1
			b["uitkomst"] = c + 100
		DOOS_WEG:
			b["weg"] = 100
			b["uitkomst"] = c - 100

## The seed of a card's strip: the card, the turn's own day and number.
static func kaart_zaad(sleutel: String, dag: int, nr: int) -> int:
	return (hash(sleutel) % 100003) + dag * 17 + maxi(nr, 0) * 7

static func _vraag(soort: String, goed: int, liever: Array, zin: String, icoon: String,
		hoog: int) -> Dictionary:
	var schoon: Array = []
	for l in liever:
		if int(l) <= hoog:
			schoon.append(int(l))
	return {"soort": soort, "goed": goed, "liever": schoon, "min": 1, "max": hoog, "zin": zin,
		"icoon": icoon}

## Card 1, the place-value slips.
##   groep 3/4: tubes and loose swapped (67 → 76), every tube counted as one
##   (6 + 7 = 13), a tube miscounted (77), a loose one miscounted; with more than
##   ten loose the regrouping forgotten (4 tubes 12 loose → 42), and then no
##   tube too many (42 and 62 around 52 would give the answer away).
##   groep 5: the nought dropped (306 → 36, 340 → 34), tubes and loose swapped
##   (348 → 384, 306 → 360), a box miscounted (448), a tube miscounted (338).
static func liever_tel(b: Dictionary) -> Array:
	var h := int(b["dozen"])
	var t := int(b["kokers"])
	var l := int(b["los"])
	var a := int(b["totaal"])
	var kand: Array = []
	if int(b["band"]) <= 4:
		if l >= 10:
			# the regrouping forgotten is a − 10 already: not also a + 10 (review
			# 2026-12-15: 42, 52, 62 gave the answer away as the middle of three)
			kand.append_array([10 * t + l % 10, t + l, a + 1, a - 1])
		else:
			if t != l:
				kand.append(10 * l + t)
			kand.append_array([t + l, a + 10, a - 1, a + 1])
		return _liever(a, kand, MAX4)
	if t == 0:
		kand.append(10 * h + l)
	if l == 0:
		kand.append(10 * h + t)
	if t != l:
		kand.append(100 * h + 10 * l + t)
	kand.append_array([a + 100, a - 10, a - 100, a + 1])
	return _liever(a, kand, MAX5)

## Card 2, the slips of the jump.
##   bij (67 + 25): the carry forgotten (82), the tubes added as ones (74).
##   weg (67 − 9): the smaller digit from the larger (62), the borrow forgotten (68).
##   koker_bij (395 + 10): the carry into the hundreds forgotten (305), a box
##   instead of a tube (495).  koker_weg (306 − 10): the hundreds kept (396), a
##   box taken (206).  doos_bij (348 + 100): a tube instead of a box (358), two
##   boxes (548), a tube too many (458).  doos_weg (348 − 100): a tube (338), two boxes (148).
static func liever_sprong(b: Dictionary) -> Array:
	var a := int(b["totaal"])
	var r := int(b["uitkomst"])
	var kand: Array = []
	match str(b["soort"]):
		BIJ:
			kand = [r - 10, a + int(b["bij_kokers"]) + int(b["bij_los"]), r + 1, r - 1, r + 10]
		WEG:
			kand = [_kolom(a, int(b["weg"])), r + 10, r - 1, r + 1, r - 10]
		KOKER_BIJ:
			kand = [r - 100, a + 100, r + 10, a + 1]
		KOKER_WEG:
			kand = [r + 100, a - 100, a + 10, a - 1]
		DOOS_BIJ:
			kand = [a + 10, r + 100, r + 10, a + 1, r - 10]
		DOOS_WEG:
			kand = [a - 10, r - 100, a - 1, r + 10]
	return _liever(r, kand, MAX5 if int(b["band"]) >= 5 else MAX4)

## Column by column the smaller digit from the larger: the classic slip.
static func _kolom(a: int, b: int) -> int:
	var uit := 0
	var plaats := 1
	var x := a
	var y := b
	while x > 0 or y > 0:
		uit += absi(x % 10 - y % 10) * plaats
		@warning_ignore("integer_division")
		x = x / 10
		@warning_ignore("integer_division")
		y = y / 10
		plaats *= 10
	return uit

## Afleiders: anders dan het goede antwoord, > 0, ≤ het plafond, geen dubbele, drie.
static func _liever(goed: int, kandidaten: Array, hoog: int) -> Array:
	var uit: Array = []
	for kk in kandidaten:
		var v := int(kk)
		if v > 0 and v <= hoog and v != goed and not uit.has(v) and uit.size() < 3:
			uit.append(v)
	var extra := goed + 1
	while uit.size() < 3 and extra <= hoog:
		if not uit.has(extra):
			uit.append(extra)
		extra += 1
	extra = goed - 1
	while uit.size() < 3 and extra > 0:
		if not uit.has(extra):
			uit.append(extra)
		extra -= 1
	return uit

static func _tot(rnd: Sommen.Prng, n: int) -> int:
	if n <= 1:
		return 0
	return mini(int(floor(rnd.volgende() * n)), n - 1)
