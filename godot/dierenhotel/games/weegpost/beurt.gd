extends RefCounted
class_name WeegpostBeurt
## De pakjesweger — de getallen en de zinnen van één beurt (de postkamer,
## 2026-12-15; spec: .fanout/specs/godot/games-g-weegpost.md).  Puur en
## statisch: geen wereld, geen ctx.  `core/sommen.gd` is bevroren; dit bestand
## LEEST alleen `Sommen.Prng`, zodat een dag altijd hetzelfde pakje geeft en
## herladen dezelfde beurt.
##
## GEWICHT AFLEZEN.  In de postkamer staat een pakjesweger met een grote ronde
## wijzerplaat.  Het grote bord laat de wijzerplaat van voren zien.
##
##   groep 4 (de vloer): hele kilo's (IDEAS.md: eind groep 4 "whole kg"; de
##            grammen horen bij groep 5).  De wijzerplaat gaat tot 20 kg, een
##            getal per 5 kg, een lang streepje per kilo, een kort per halve.
##            Kaart 1 "⚖️ Hoeveel kilo is het pakje?" → W (13; nooit op een
##            getal van de plaat).  Afleiders: de halve streepjes als kilo's
##            geteld (16), terug geteld vanaf het volgende getal (12), één
##            streepje mis (12, 14), een getal mis (8, 18).
##            Kaart 2 (de fijne streepjes zijn weg, het pakje draagt "13 kg"):
##            een tweede pakje met een kaartje "8 kg" —
##            "samen" 13 + 8 = 21 (over het tiental) of
##            "zwaarder" 13 − 6 = 7 (over het tiental terug).
##   groep 5: grammen.  De plaat tot 2000 g, een getal per 500 g, een
##            streepje per 100 g en een kort per 50 g.  Kaart 1 "⚖️ Hoeveel
##            gram is het pakje?" → W (1350, 750; nooit een getal van de
##            plaat).  Afleiders: elk streepje van 50 als 100 geteld (1700),
##            terug geteld vanaf het volgende getal (1150), één streepje mis
##            (1300, 1400), een getal mis.
##            Kaart 2: "tot" — de posttrap: "📦 Hoeveel gram nog tot 2 kg?"
##            (2000 − 1350 = 650; onder de 850 g tot 1 kg), of "gram" — een
##            tweede pakje met "1 kg 300 g": "📦 Hoeveel gram is 1 kg 300 g?"
##            → 1300 (afleiders 1030, 301, 300, de buren per 50 en 100).
##            Alles een veelvoud van 50, alles ≤ 2000.
##   groep 3 (alleen als vloer in een test, `Proef.groep3()`): de plaat tot
##            10 kg, samen binnen de tien.
##
## Eén schaalregel (HOTEL.md §3): W = k·N + r (groep 4: N + 6 + dag, groep 5:
## 150·N + 250 + 50·dag), dus T = k·N + r.
##
## Een dag heeft meer dan één beurt: `nr` (de beurten die al af zijn, in de
## spellade `beurt_nr`) zit in het zaad, zodat een tweede beurt op één dag een
## andere is; een open vraag houdt haar eigen nr (R2).

const ZAAD := 47353

## De pictogrammen vóór de zinnen (alle vijf in `fonts/tekens.txt`).
const ICOON := "📦"            ## de knop, het briefje, kaart 2
const ICOON_LEES := "⚖️"       ## kaart 1: lees de wijzer
const ICOON_KAR := "🛒"        ## het karretje haalt het pakje
const ICOON_AF := "✨"

## Kaartzinnen (de kaart zet het pictogram ervoor; ≤ 8 woorden en ≤ 40 tekens
## met het pictogram, ook met de langste maat ingevuld).
const T_KILO := "Hoeveel kilo is het pakje?"           ## 5 woorden, 26 tekens
const T_GRAM := "Hoeveel gram is het pakje?"           ## 5 woorden, 26 tekens
const T_SAMEN := "Hoeveel kilo zijn ze samen?"         ## 5 woorden, 27 tekens
const T_ZWAARDER := "Hoeveel kilo is het grote zwaarder?"   ## 6 woorden, 35 tekens
const T_TOT := "Hoeveel gram nog tot %d kg?"           ## 6 woorden, 27 tekens
const T_IN_GRAM := "Hoeveel gram is %s?"               ## ≤ 7 woorden, ≤ 27 tekens
const T_KAR := "Het karretje haalt het pakje"          ## 5 woorden, 28 tekens
const T_AF := "Het pakje gaat op reis!"                ## 5 woorden, 23 tekens
## Op het grote bord.
const T_KG := "%d kg"
const T_G := "%d g"
const T_BORD_TOT := "tot %d kg"
const T_LEEG := "nog geen gasten"
const KNOP := "Pakjes"
const TAAK := "Weeg de pakjes"                         ## 3 woorden

## De soorten van kaart 2.
const SAMEN := "samen"          ## groep 3/4: twee pakjes samen
const ZWAARDER := "zwaarder"    ## groep 4: hoeveel zwaarder
const TOT := "tot"              ## groep 5: hoeveel gram nog tot 1 of 2 kg
const GRAM := "gram"            ## groep 5: 1 kg 300 g in gram

## De wijzerplaat per groep: tot hoever, een getal per, een streepje per,
## een kort streepje per (de eenheid: kg in groep 3/4, g in groep 5; groep 3/4
## rekent in halve kilo's als tweede eenheid, dus "per" is in de eenheid × 2).
const PLAAT := {
	3: {"eenheid": "kg", "max": 10, "getal": 5, "streep": 1, "kort": 0.5},
	4: {"eenheid": "kg", "max": 20, "getal": 5, "streep": 1, "kort": 0.5},
	5: {"eenheid": "g", "max": 2000, "getal": 500, "streep": 100, "kort": 50},
}

## Alle zinnen die een kind te zien krijgt (met de langste maat ingevuld).
static func zinnen() -> Array[String]:
	return [T_KILO, T_GRAM, T_SAMEN, T_ZWAARDER, T_TOT % 2, T_IN_GRAM % maat(1950, "g"),
		T_KAR, T_AF, T_KG % 19, T_G % 1950, T_BORD_TOT % 2, maat(1950, "g"), maat(1050, "g"),
		T_LEEG, KNOP, TAAK]

## De zinnen die als `regel` op een kaart staan (de langste ingevuld).
static func vragen() -> Array[String]:
	return [T_KILO, T_GRAM, T_SAMEN, T_ZWAARDER, T_TOT % 1, T_TOT % 2,
		T_IN_GRAM % maat(1950, "g"), T_IN_GRAM % maat(1050, "g"), T_KAR, T_AF]

## Een gewicht zoals een kaartje het schrijft: "13 kg"; in grammen onder de
## kilo "750 g", erboven "1 kg 300 g" (en "1 kg 50 g", "2 kg").
static func maat(w: int, eenheid: String) -> String:
	if eenheid == "kg":
		return T_KG % w
	if w < 1000:
		return T_G % w
	@warning_ignore("integer_division")
	var kg := w / 1000
	var rest := w % 1000
	return T_KG % kg if rest == 0 else "%d kg %d g" % [kg, rest]

## Hetzelfde gewicht alleen in grammen ("1350 g"): het kaartje op het pakje na
## het goede antwoord van kaart 1 in groep 5.
static func in_gram(w: int) -> String:
	return T_G % w

## De beurt `nr` van vandaag voor `n_gasten` gasten in groep `band` (3, 4, 5).
## Sleutels: band, eenheid (kg | g), max (de plaat), W (het pakje op de weger),
## soort (samen | zwaarder | tot | gram), Q (het tweede pakje: kg, of g bij
## "gram"; 0 bij "tot"), doel (1 | 2 kg bij "tot", anders 0), uitkomst,
## vragen (twee: {soort, goed, liever, min, max, zin, icoon}).
static func maak(n_gasten: int, band: int, dag: int, nr: int = 0) -> Dictionary:
	var n := clampi(n_gasten, 1, 8)
	var g := clampi(band, 3, 5)
	var rnd := Sommen.Prng.new(ZAAD + dag * 43 + n_gasten * 17 + band + maxi(nr, 0) * 7919)
	var plaat: Dictionary = PLAAT[g]
	var b := {"band": g, "eenheid": str(plaat["eenheid"]), "max": int(plaat["max"]), "W": 0,
		"soort": "", "Q": 0, "doel": 0, "uitkomst": 0}
	var vragen: Array = []
	if g <= 4:
		var w: int
		if g == 3:
			w = 2 + _tot(rnd, mini(n + 3, 7))
		else:
			w = 6 + n + _tot(rnd, 5)
		if w % 5 == 0:
			w += 1
		b["W"] = w
		var soort := SAMEN
		var zw := _zwaarder(w, g, rnd)
		if zw > 0 and _tot(rnd, 2) == 1:
			soort = ZWAARDER
		var q := zw if soort == ZWAARDER else _samen(w, g, n, rnd)
		var a := w - q if soort == ZWAARDER else w + q
		b["soort"] = soort
		b["Q"] = q
		b["uitkomst"] = a
		var hoog1 := int(b["max"])
		vragen.append(_vraag("lees_kg", w, liever_kilo(w, hoog1), 1, hoog1, T_KILO, ICOON_LEES))
		var hoog2 := mini(99, maxi(a + 10, 20))
		if soort == ZWAARDER:
			vragen.append(_vraag(ZWAARDER, a, liever_zwaarder(w, q, hoog2), 1, hoog2, T_ZWAARDER, ICOON))
		else:
			vragen.append(_vraag(SAMEN, a, liever_samen(w, q, hoog2), 1, hoog2, T_SAMEN, ICOON))
	else:
		var w := 150 * n + 250 + 50 * _tot(rnd, 8)
		if w % 500 == 0:
			w += 50
		w = mini(w, 1800)
		b["W"] = w
		var hoog := int(b["max"])
		vragen.append(_vraag("lees_g", w, liever_gram(w, hoog), 50, hoog, T_GRAM, ICOON_LEES))
		if _tot(rnd, 2) == 0:
			var doel := 1 if w < 850 else 2
			var a := doel * 1000 - w
			b["soort"] = TOT
			b["doel"] = doel
			b["uitkomst"] = a
			vragen.append(_vraag(TOT, a, liever_tot(w, doel, hoog), 50, hoog, T_TOT % doel, ICOON))
		else:
			# at most 1 kg 850 g: three slips above the answer still fit
			# under 2000
			var x := clampi(100 * n - 50 + 50 * _tot(rnd, 4), 50, 850)
			if x == 500:
				x = 550
			var k := 1000 + x
			if k == w:
				# the tag "1350 g" on the first parcel would be the answer
				k = k + 100 if k + 100 <= 1850 and k + 100 != 1500 else k - 100
			b["soort"] = GRAM
			b["Q"] = k
			b["uitkomst"] = k
			vragen.append(_vraag(GRAM, k, liever_in_gram(k, hoog), 50, hoog,
				T_IN_GRAM % maat(k, "g"), ICOON))
	b["vragen"] = vragen
	return b

## The second parcel of "zwaarder" (groep 4): lighter than `w`, the
## subtraction crosses the ten (13 − 6), the answer at least 2, never the
## label itself (12 − 6 = 6) and never a number of the dial (5).  0 when
## nothing fits (w under 11, or w = 19).
static func _zwaarder(w: int, band: int, rnd: Sommen.Prng) -> int:
	if band < 4 or w < 11:
		return 0
	var kies: Array[int] = []
	for q in range(2, 10):
		var a := w - q
		if q > w % 10 and a >= 2 and a != q and a % 5 != 0:
			kies.append(q)
	if kies.is_empty():
		return 0
	return kies[_tot(rnd, kies.size())]

## The second parcel of "samen": groep 4 crosses the ten (13 + 8 = 21), up to
## 9 + N kilo, the sum ≤ 39 and never a number of the dial (15, 20);
## groep 3 stays within the ten.
static func _samen(w: int, band: int, n: int, rnd: Sommen.Prng) -> int:
	var kies: Array[int] = []
	if band <= 3:
		for q in range(1, 10 - w):
			if w + q != 5 and q != w + q:
				kies.append(q)
		if kies.is_empty():
			return 1
	else:
		# a light parcel first (up to 9 + N kilo); when no such one crosses
		# the ten (11 only crosses with 9 or 19, and 11 + 9 = 20 is on the
		# dial) any up to 19
		for boven in [mini(19, 9 + n), 19]:
			for q in range(3, int(boven) + 1):
				var a := w + q
				if q % 10 == 0 or w % 10 + q % 10 < 10 or a > 39:
					continue
				if a <= 20 and a % 5 == 0:
					continue
				kies.append(q)
			if not kies.is_empty():
				break
		if kies.is_empty():
			return 9
	return kies[_tot(rnd, kies.size())]

## The seed of a card's strip: the card (`wp_kaart` + step), the turn's own day
## and number — the same turn keeps its four numbers, the next one draws anew.
static func kaart_zaad(sleutel: String, dag: int, nr: int) -> int:
	return (hash(sleutel) % 100003) + dag * 17 + maxi(nr, 0) * 7

static func _vraag(soort: String, goed: int, liever: Array, laag: int, hoog: int, zin: String,
		icoon: String) -> Dictionary:
	return {"soort": soort, "goed": goed, "liever": liever, "min": laag, "max": hoog, "zin": zin,
		"icoon": icoon}

## Reading whole kilos: the half marks counted as kilos (13 → 10 + 6 = 16),
## counted back from the next number (13 → 12: two below 15 … read as 15 − 3),
## one mark off on either side, a number off (8, 18).
static func liever_kilo(w: int, hoog: int) -> Array:
	@warning_ignore("integer_division")
	var basis := (w / 5) * 5
	var s := w - basis
	# the lower "number off" (w − 5) before the upper one: the half marks and
	# the counting back often both land above w, and a strip with the answer
	# last must still show a named slip
	return _liever(w, zonder_spiegel(w, [basis + 2 * s, basis + 5 - s, w - 1, w + 1, w - 5, w + 5,
		w + 2, w - 2, w - 3, w + 3, w - 4, w + 4, w + 6, w - 6], 1, hoog), 1, hoog)

## The candidates without the mirror image of one taken before (review
## 2026-12-15): on a strip of small whole kilos "12, 13, 14" put the answer in
## the middle of three in a row in a third of the turns.  A slip at w − d keeps
## w + d off the list (and the other way round), so the named slips of the two
## sides never stand at the same distance; out-of-range ones do not count.
static func zonder_spiegel(w: int, kandidaten: Array, laag: int, hoog: int) -> Array:
	var uit: Array = []
	for kk in kandidaten:
		var v := int(kk)
		if v < laag or v > hoog or v == w or uit.has(v) or uit.has(2 * w - v):
			continue
		uit.append(v)
	return uit

## Reading grams: every 50-mark counted as 100 (1350 → 1700), counted back
## from the next number (1150), one mark off (1300, 1400), a hundred off, a
## number off (850, 1850).  Every slip a multiple of 50, with three on each
## side where the dial leaves room, so the strip never has to fill with 1349.
static func liever_gram(w: int, hoog: int) -> Array:
	@warning_ignore("integer_division")
	var basis := (w / 500) * 500
	@warning_ignore("integer_division")
	var s := (w - basis) / 50
	return _liever(w, [basis + 100 * s, basis + 500 - 50 * s, w - 50, w + 50, w - 100, w + 100,
		w - 500, w + 500, w - 150, w + 150, w - 200, w + 200], 50, hoog)

## Two parcels together across the ten: the ten carried forgotten (13 + 8 →
## 11), the neighbours on one side of each distance (`zonder_spiegel`).
## Not also a ten too many: 20, 30, 40 on one strip put
## the answer in the middle of three with the same last digit.
static func liever_samen(w: int, q: int, hoog: int) -> Array:
	var a := w + q
	return _liever(a, zonder_spiegel(a, [a - 10, a - 1, a + 1, a + 2, a - 2, a + 3, a - 3, a + 4,
		a - 4], 1, hoog), 1, hoog)

## How much heavier, across the ten: the smaller digit from the larger
## (13 − 6 → 13), added instead (19), the neighbours.
static func liever_zwaarder(w: int, q: int, hoog: int) -> Array:
	var a := w - q
	return _liever(a, zonder_spiegel(a, [_kolom(w, q), w + q, a - 1, a + 1, a + 2, a - 2, a - 3,
		a + 3, a + 10, a - 4], 1, hoog), 1, hoog)

## How many grams until the postage step (1 or 2 kg): the borrow forgotten
## (2000 − 1350 → 750), a mark off on either side, a kilo forgotten (1650),
## the weight itself (the number you can see).
static func liever_tot(w: int, doel: int, hoog: int) -> Array:
	var a := doel * 1000 - w
	return _liever(a, [a + 100, a - 50, a + 50, a - 100, a + 1000, a - 150, a + 150, a - 200,
		a + 200, w], 50, hoog)

## 1 kg 300 g in grams: the nought in the wrong place (1030), the kilo as one
## (301), the kilo forgotten (300); with fewer than 100 grams the grams read as
## hundreds (1 kg 50 g → 1500); then a hundred and a mark on either side.
static func liever_in_gram(k: int, hoog: int) -> Array:
	var x := k - 1000
	var kand: Array = []
	if x < 100:
		kand.append(1000 + 10 * x)
	elif x % 10 == 0:
		@warning_ignore("integer_division")
		kand.append(1000 + x / 10)
	kand.append_array([k - 100, k + 100, x + 1, k + 50, k - 50, x, k + 150, k - 150, k + 200])
	return _liever(k, kand, 1, hoog)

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

## Afleiders: anders dan het goede antwoord, in laag … hoog, geen dubbele, in
## de volgorde van de kandidaten (de strook neemt ze per kant in die volgorde),
## hooguit acht.
static func _liever(goed: int, kandidaten: Array, laag: int, hoog: int) -> Array:
	var uit: Array = []
	for kk in kandidaten:
		var v := int(kk)
		if v >= laag and v <= hoog and v != goed and not uit.has(v) and uit.size() < 8:
			uit.append(v)
	var extra := goed + 1
	while uit.size() < 3:
		if extra != goed and not uit.has(extra) and extra <= hoog:
			uit.append(extra)
		elif extra > hoog:
			break
		extra += 1
	extra = goed - 1
	while uit.size() < 3 and extra >= laag:
		if not uit.has(extra):
			uit.append(extra)
		extra -= 1
	return uit

static func _tot(rnd: Sommen.Prng, n: int) -> int:
	if n <= 1:
		return 0
	return mini(int(floor(rnd.volgende() * n)), n - 1)

## The numbers printed on the dial of group `band`: 0, 5, 10, 15, 20 (kg) or
## 0, 500, … 2000 (g).
static func plaat_getallen(band: int) -> Array[int]:
	var p: Dictionary = PLAAT[clampi(band, 3, 5)]
	var uit: Array[int] = []
	var stap := int(p["getal"])
	for v in range(0, int(p["max"]) + 1, stap):
		uit.append(v)
	return uit
