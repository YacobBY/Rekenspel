extends RefCounted
class_name GroeiBeurt
## De zonnebloem — de getallen en de zinnen van één beurt (de kas, 2026-12-15;
## spec: .fanout/specs/godot/games-g-groei.md).  Puur en statisch: geen wereld,
## geen ctx.  `core/sommen.gd` is bevroren; dit bestand LEEST alleen
## `Sommen.Prng`, zodat een dag altijd dezelfde zonnebloem geeft en herladen
## dezelfde beurt.
##
## LENGTE METEN.  In de achterhoek van de kas staat een zonnebloem naast een
## meetlat.  Het grote bord laat de lat van voren zien.
##
##   groep 4 (de vloer): de lat tot 100 cm, een streepje per cm, een getal per
##            10 cm, en een vergroting rond de kop van de bloem.
##            Kaart 1 "📏 Hoe lang is de zonnebloem?" → H (47, 63 …; nooit op
##            een tiental).  Afleiders: een tiental te veel (57), terugtellen
##            vanaf het volgende tiental (43), één streepje mis (46, 48).
##            Kaart 2: het streepje van eerder staat er ook bij, met zijn getal
##            ("eerst 47", "nu 63"): "🌱 Hoeveel cm is hij gegroeid?" → H − G,
##            altijd over het tiental (63 − 47 = 16).  Op het bord staan dan
##            geen cm-streepjes meer: tellen kan niet, uitrekenen wel.
##            Afleiders: kleinste van grootste per kolom (24), het lenen
##            vergeten (26), de buren.
##   groep 5: de lat tot 2 m (bij 100 "1 m", bij 200 "2 m"), het bordje in de
##            grond zegt "1 m 35 cm".  Kaart 1 "📏 Hoeveel cm is 1 m 35 cm?" →
##            135 (afleiders 36 = 1 + 35, 145, 125; bij "1 m 8 cm" ook 18 en
##            180).  Kaart 2: een tweede bloem met een bordje ("48 cm" of
##            "1 m 12 cm"): "📏 Hoeveel cm is de grote langer?" → 87.
##            Afleiders: het lenen vergeten, per kolom, de meter vergeten
##            (35 − 48 → 13), de buren.  Alles ≤ 200.
##   groep 3 (alleen als vloer in een test, `Proef.groep3()`): de lat tot
##            100, H tot ongeveer 50, groeien binnen het tiental.
##
## Eén schaalregel (HOTEL.md §3): H = k·N + r (groep 4: 6·N + 30 + dag,
## groep 5: 8·N + 100 + dag), dus T = k·N + r.
##
## Een dag heeft meer dan één beurt: `nr` (de beurten die al af zijn, in de
## spellade `beurt_nr`) zit in het zaad, zodat een tweede beurt op één dag een
## andere is; een open vraag houdt haar eigen nr (R2).

const ZAAD := 52817

## De pictogrammen vóór de zinnen.  Er is geen 🌻 in `fonts/tekens.txt`, dus de
## meetvraag is 📏, het groeien 🌱, het water 💦 en het eind ✨ (alle vier al
## in de lettertypen).
const ICOON := "📏"
const ICOON_GROEI := "🌱"
const ICOON_WATER := "💦"
const ICOON_AF := "✨"

## Kaartzinnen (de kaart zet het pictogram ervoor; ≤ 8 woorden en ≤ 40 tekens
## met het pictogram, ook met de langste maat ingevuld).
const T_LANG := "Hoe lang is de zonnebloem?"          ## 5 woorden, 26 tekens
const T_GROEI := "Hoeveel cm is hij gegroeid?"        ## 5 woorden, 27 tekens
const T_CM := "Hoeveel cm is %s?"                     ## ≤ 7 woorden, ≤ 25 tekens
const T_LANGER := "Hoeveel cm is de grote langer?"    ## 6 woorden, 30 tekens
const T_WATER := "De zonnebloem krijgt water"         ## 4 woorden, 26 tekens
const T_AF := "De zonnebloem groeit flink!"           ## 4 woorden, 27 tekens
## Op het grote bord.
const T_EERST := "eerst %d"
const T_NU := "nu %d"
const T_METER := "%d m"
const T_LEEG := "nog geen gasten"
const KNOP := "Zonnebloem"
const TAAK := "Meet de zonnebloem"                    ## 3 woorden

## De lat: groep 3/4 tot 100 cm, groep 5 tot 200 cm.
const LAT_KLEIN := 100
const LAT_GROOT := 200
## Hoeveel cm de vergroting van groep 4 laat zien.
const VENSTER := 30

## Alle zinnen die een kind te zien krijgt (met de langste maat ingevuld).
static func zinnen() -> Array[String]:
	return [T_LANG, T_GROEI, T_CM % maat(188), T_LANGER, T_WATER, T_AF,
		T_EERST % 88, T_NU % 99, T_METER % 2, maat(188), maat(108), maat(48),
		T_LEEG, KNOP, TAAK]

## De zinnen die als `regel` op een kaart staan (de langste ingevuld).
static func vragen() -> Array[String]:
	return [T_LANG, T_GROEI, T_CM % maat(188), T_CM % maat(108), T_LANGER, T_WATER, T_AF]

## Een lengte zoals het bordje hem schrijft: onder de meter "48 cm", erboven
## "1 m 35 cm" (en "1 m 8 cm", "2 m").
static func maat(cm: int) -> String:
	if cm < 100:
		return "%d cm" % cm
	@warning_ignore("integer_division")
	var m := cm / 100
	var rest := cm % 100
	return "%d m" % m if rest == 0 else "%d m %d cm" % [m, rest]

## De beurt `nr` van vandaag voor `n_gasten` gasten in groep `band` (3, 4, 5).
## Sleutels: band, lat (100 | 200), H (de bloem, cm), G (het streepje van
## eerder, groep 3/4), K (de tweede bloem, groep 5), groei (H − G),
## verschil (H − K), vragen (twee: {soort, goed, liever, min, max, zin}).
static func maak(n_gasten: int, band: int, dag: int, nr: int = 0) -> Dictionary:
	var n := clampi(n_gasten, 1, 8)
	var g := clampi(band, 3, 5)
	var rnd := Sommen.Prng.new(ZAAD + dag * 37 + n_gasten * 11 + band + maxi(nr, 0) * 7919)
	var b := {"band": g, "lat": LAT_GROOT if g >= 5 else LAT_KLEIN, "H": 0, "G": 0, "K": 0,
		"groei": 0, "verschil": 0}
	var vragen: Array = []
	if g <= 4:
		var h: int
		if g == 3:
			h = 20 + 3 * n + _tot(rnd, 8)
			if h % 10 < 2:
				h += 2
		else:
			h = 30 + 6 * n + _tot(rnd, 10)
			if h % 10 == 0:
				h += 3
			elif h % 10 == 9:
				h -= 2
		var d := _groei(h, g, rnd)
		while d <= 0:
			# no growth fits this height (38: only 19, and then "eerst 19" would
			# be the answer): one centimetre shorter, never on a ten or a nine
			h -= 1
			if h % 10 == 9:
				h -= 1
			if h % 10 == 0:
				h -= 1
			d = _groei(h, g, rnd)
		b["H"] = h
		b["G"] = h - d
		b["groei"] = d
		vragen.append(_vraag("lang", h, liever_lees(h), T_LANG, ICOON))
		vragen.append(_vraag("groei", d, liever_groei(h, h - d), T_GROEI, ICOON_GROEI))
	else:
		var h := 100 + 8 * n + _tot(rnd, 20)
		if h % 100 == 0:
			h += 4
		var k := _tweede(h, rnd)
		b["H"] = h
		b["K"] = k
		b["verschil"] = h - k
		vragen.append(_vraag("cm", h, liever_cm(h), T_CM % maat(h), ICOON))
		vragen.append(_vraag("langer", h - k, liever_langer(h, k), T_LANGER, ICOON))
	b["vragen"] = vragen
	return b

## How much the flower grew, for a flower of `h` cm: groep 4 across the ten
## (the ones of d larger than the ones of h), at least 11, the earlier mark
## G = h − d at least 10 and never on a ten; groep 3 within the ten.  Never
## d = G: the tag "eerst 19" would show the answer of "hoeveel gegroeid?"
## (38 − 19).  0 when nothing fits.
static func _groei(h: int, band: int, rnd: Sommen.Prng) -> int:
	var e := h % 10
	var kies: Array[int] = []
	if band <= 3:
		for d in range(1, e):
			if h - d != d:
				kies.append(d)
	else:
		for d in range(11, h - 9):
			if d % 10 > e and h - d >= 10 and h - d != d and d <= 29:
				kies.append(d)
	if kies.is_empty():
		return 0
	return kies[_tot(rnd, kies.size())]

## The second flower of groep 5, shorter than `h` by at least 11 cm: under a
## metre ("48 cm") or over it ("1 m 12 cm"), its ones larger than the ones of
## `h` (the subtraction borrows; at a nine nothing can), never on a ten.  No
## number on its sign or on the big one's may be the difference (135 − 67 = 68
## is fine, 134 − 67 = 67 is not; 138 − 119 = 19 is not either).
static func _tweede(h: int, rnd: Sommen.Prng) -> int:
	var onder: Array[int] = []
	var boven: Array[int] = []
	for k in range(30, h - 10):
		var d := h - k
		if k % 10 == 0 or d == k or d == k % 100 or d == h % 100:
			continue
		if h % 10 < 9 and k % 10 <= h % 10:
			continue
		if k >= 100:
			boven.append(k)
		else:
			onder.append(k)
	var kies := onder
	if _tot(rnd, 2) == 1 and not boven.is_empty():
		kies = boven
	if kies.is_empty():
		kies = boven
	return kies[_tot(rnd, kies.size())]

## The seed of a card's strip: the card (`gr_kaart` + step), the turn's own day
## and number — the same turn keeps its four numbers, the next one draws anew.
static func kaart_zaad(sleutel: String, dag: int, nr: int) -> int:
	return (hash(sleutel) % 100003) + dag * 17 + maxi(nr, 0) * 7

static func _vraag(soort: String, goed: int, liever: Array, zin: String, icoon: String) -> Dictionary:
	# the strip (`Afleiders.vier`) never goes above `max`: room for the slips,
	# and never past 200 (the numbers of this game stay ≤ 200)
	var hoog := 99 if goed < 90 else 200
	for l in liever:
		hoog = maxi(hoog, mini(200, int(l) + 10))
	return {"soort": soort, "goed": goed, "liever": liever, "min": 1, "max": hoog, "zin": zin,
		"icoon": icoon}

## Reading H off the stick: a ten too many, counting back from the next ten
## (47 → 43: three below 50), one tick off on either side.
static func liever_lees(h: int) -> Array:
	@warning_ignore("integer_division")
	var spiegel := (h / 10) * 10 + (10 - h % 10)
	return _liever(h, [h + 10, spiegel, h - 1, h + 1, h - 10])

## How much it grew, H − G across the ten: the smaller digit from the larger
## in each column (63 − 47 → 24), the borrow forgotten (26), the neighbours.
static func liever_groei(h: int, g: int) -> Array:
	var d := h - g
	return _liever(d, [_kolom(h, g), d + 10, d - 1, d + 1, d - 10])

## 1 m 35 cm in cm: the metre counted as one (1 + 35 = 36), the metre
## forgotten (35), a ten too many (145); at "1 m 8 cm" also the nought
## forgotten (18) or put behind (180).  Never BOTH tens (review 2026-12-15):
## 125, 135, 145 on one strip gave the answer away as the middle of three in a
## quarter of the turns; the metre forgotten is the real slip.
static func liever_cm(h: int) -> Array:
	@warning_ignore("integer_division")
	var m := h / 100
	var rest := h % 100
	var kand: Array = [m + rest]
	if rest < 10:
		kand.append_array([10 * m + rest, 100 * m + 10 * rest])
	kand.append_array([h + 10, rest, h + 1])
	return _liever(h, kand)

## How much longer the big flower is: the borrow forgotten (+ 10), the
## smaller digit from the larger, the metre forgotten (35 − 48 → 13), the
## neighbours.  Not also a ten too few (review 2026-12-15): 77, 87, 97 put the
## answer in the middle of three with one last digit in 38 % of the turns.
static func liever_langer(h: int, k: int) -> Array:
	var d := h - k
	var kand: Array = [d + 10]
	kand.append(absi(h % 100 - k) if k < 100 else _kolom(h, k))
	# one named slip BELOW the answer within the first three, so a strip with
	# the answer last still shows one of them
	kand.append_array([d - 1, _kolom(h, k), d + 2])
	return _liever(d, kand)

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

## Afleiders: anders dan het goede antwoord, groter dan nul, ≤ 199, geen
## dubbele, drie.
static func _liever(goed: int, kandidaten: Array) -> Array:
	var uit: Array = []
	for kk in kandidaten:
		var v := int(kk)
		if v > 0 and v <= 199 and v != goed and not uit.has(v) and uit.size() < 3:
			uit.append(v)
	var extra := goed + 1
	while uit.size() < 3:
		if extra != goed and not uit.has(extra):
			uit.append(extra)
		extra += 1
	return uit

static func _tot(rnd: Sommen.Prng, n: int) -> int:
	if n <= 1:
		return 0
	return mini(int(floor(rnd.volgende() * n)), n - 1)

## The window of the magnifier on the stick (groep 3/4): 30 cm round the head,
## starting on a ten, inside the stick.
static func venster(h: int, lat: int = LAT_KLEIN) -> Vector2i:
	@warning_ignore("integer_division")
	var lo := clampi((h / 10) * 10 - 10, 0, maxi(0, lat - VENSTER))
	return Vector2i(lo, lo + VENSTER)
