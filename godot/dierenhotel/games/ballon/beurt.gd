extends RefCounted
class_name BallonBeurt
## De luchtballon — de getallen en de zinnen van één beurt (kamer 2,
## 2026-12-15; spec: .fanout/specs/godot/games-g-ballon.md).  Puur en
## statisch: geen wereld, geen ctx.  `core/sommen.gd` is bevroren; dit bestand
## LEEST alleen `Sommen.Prng`, zodat een dag altijd dezelfde ballon geeft en
## herladen dezelfde beurt.
##
## DE GETALLENLIJN: PLEKKEN TUSSEN DE STREEPJES.  Een gast kijkt uit het raam
## van kamer 2.  Het grote bord laat de lucht zien met een luchtballon naast
## een hoge hoogtemeter (een staande getallenlijn).
##
##   groep 4 (de vloer): de meter 0 … 100 m, een getal per 10, een streepje
##            per 5.  Kaart 1 "🎈 Hoe hoog is de ballon?" → H.  Hangt de ballon
##            op een half streepje (65), dan lees je hem op de grote meter;
##            anders (37) staat er een vergroting naast: van het tiental eronder
##            tot het tiental erboven, een streepje per meter, alleen de twee
##            tientallen hebben een getal.  Nooit op een tiental.
##            Afleiders: teruggeteld vanaf het verkeerde getal (33), het tiental
##            van het getal erboven (47), één streepje mis (36); op een half
##            streepje: het halve streepje als één meter (61), het getal eronder
##            (60).
##            Kaart 2: de ballon stijgt of daalt; een pijl met het getal van de
##            sprong ("25 m"), over het tiental: 37 + 25 = 62, 62 − 25 = 37.
##            "⬆️ / ⬇️ Hoe hoog is de ballon nu?"  Afleiders: het onthouden
##            vergeten (52), de verkeerde kant op (12), per kolom (43), het
##            lenen vergeten (47).
##   groep 5: de meter 0 … 1000 m, een getal per 100, een streepje per 50; de
##            vergroting gaat van honderd tot honderd met een streepje per 10.
##            Kaart 1 → H (380, 450; nooit op een honderdtal).  Afleiders: de
##            streepjes van 10 als enen geteld (308), teruggeteld vanaf het
##            verkeerde getal (320), het honderdtal erboven (480), één streepje
##            mis.  Kaart 2 een sprong over het honderdtal (380 + 150 = 530,
##            720 − 250 = 470) of "🎈 Hoeveel meter nog tot 1000?" (620;
##            afleider 720 = elk cijfer aangevuld tot tien, 380 = het getal dat
##            je ziet).
##   groep 3 (alleen als vloer in een test, `Proef.groep3()`): de meter tot
##            100, H tot ongeveer 50, de sprong binnen het tiental.
##
## Eén schaalregel (HOTEL.md §3): groep 4 H = 6·N + 25 + r, groep 5
## H = 80·N + 100 + 10·r, dus T = k·N + r.
##
## Geen antwoord als midden van drie (review 2026-12-15, `zonder_spiegel` van
## `weegpost`): een afleider op afstand d onder het antwoord houdt d erboven
## van de lijst, en de opvulling neemt eronder de oneven en erboven de even
## stappen, met aan beide kanten minstens drie — de strook vult nooit met de
## buren van `Afleiders` aan.
##
## Een dag heeft meer dan één beurt: `nr` (de beurten die al af zijn, in de
## spellade `beurt_nr`) zit in het zaad, zodat een tweede beurt op één dag een
## andere is; een open vraag houdt haar eigen nr (R2).

const ZAAD := 38861

## De pictogrammen vóór de zinnen (alle vijf in `fonts/tekens.txt`).
const ICOON := "🎈"            ## de knop, kaart 1, "tot 1000"
const ICOON_OP := "⬆️"         ## kaart 2: de ballon stijgt
const ICOON_NEER := "⬇️"       ## kaart 2: de ballon daalt
const ICOON_ZWAAI := "👋"      ## de ballon zweeft langs het raam
const ICOON_AF := "✨"

## Kaartzinnen (de kaart zet het pictogram ervoor; ≤ 8 woorden en ≤ 40 tekens
## met het pictogram).
const T_HOOG := "Hoe hoog is de ballon?"               ## 5 woorden, 22 tekens
const T_NU := "Hoe hoog is de ballon nu?"              ## 6 woorden, 25 tekens
const T_TOT := "Hoeveel meter nog tot 1000?"           ## 5 woorden, 27 tekens
const T_ZWAAI := "De ballon zweeft langs het raam"     ## 6 woorden, 31 tekens
const T_AF := "Wat een mooie ballonvaart!"             ## 4 woorden, 26 tekens
## Op het grote bord.
const T_M := "%d m"
const T_LEEG := "nog geen gasten"
const KNOP := "Ballon"
const TAAK := "Meet de luchtballon"                    ## 3 woorden

## De soorten van kaart 2.
const STIJG := "stijg"          ## de ballon gaat omhoog
const DAAL := "daal"            ## de ballon zakt
const TOT := "tot"              ## groep 5: hoeveel meter nog tot 1000

## De hoogtemeter per groep: tot hoever, een getal per, een streepje per, en
## een fijn streepje per (in de vergroting).
const SCHAAL := {
	3: {"max": 100, "getal": 10, "streep": 5, "fijn": 1},
	4: {"max": 100, "getal": 10, "streep": 5, "fijn": 1},
	5: {"max": 1000, "getal": 100, "streep": 50, "fijn": 10},
}

## Alle zinnen die een kind te zien krijgt (met de langste maat ingevuld).
static func zinnen() -> Array[String]:
	return [T_HOOG, T_NU, T_TOT, T_ZWAAI, T_AF, T_M % 990, T_LEEG, KNOP, TAAK, "1000"]

## De zinnen die als `regel` op een kaart staan.
static func vragen() -> Array[String]:
	return [T_HOOG, T_NU, T_TOT, T_ZWAAI, T_AF]

static func schaal(band: int) -> Dictionary:
	return SCHAAL[clampi(band, 3, 5)]

## De beurt `nr` van vandaag voor `n_gasten` gasten in groep `band` (3, 4, 5).
## Sleutels: band, max (de meter), getal, streep, fijn, H (de ballon), loep
## (staat er een vergroting: H niet op een streepje), soort (stijg | daal |
## tot), J (de sprong; 0 bij "tot"), uitkomst, vragen (twee: {soort, goed,
## liever, min, max, zin, icoon}).
static func maak(n_gasten: int, band: int, dag: int, nr: int = 0) -> Dictionary:
	var n := clampi(n_gasten, 1, 8)
	var g := clampi(band, 3, 5)
	var rnd := Sommen.Prng.new(ZAAD + dag * 29 + n_gasten * 23 + band + maxi(nr, 0) * 7919)
	var s := schaal(g)
	var getal := int(s["getal"])
	var streep := int(s["streep"])
	var b := {"band": g, "max": int(s["max"]), "getal": getal, "streep": streep,
		"fijn": int(s["fijn"]), "H": 0, "loep": false, "soort": "", "J": 0, "uitkomst": 0}
	var h: int
	if g == 3:
		h = 20 + 3 * n + _tot(rnd, 8)
		if h % 10 == 0:
			h += 2
	elif g == 4:
		h = 25 + 6 * n + _tot(rnd, 12)
		if h % 10 == 0:
			h += 3
	else:
		h = 100 + 80 * n + 10 * _tot(rnd, 15)
		if h % 100 == 0:
			h += 30
	# one turn in three the balloon hangs on a half mark (65, 450): read on the
	# big meter, between two numbers, without the magnifier
	if _tot(rnd, 3) == 0:
		@warning_ignore("integer_division")
		h = (h / getal) * getal + streep
	b["H"] = h
	b["loep"] = h % streep != 0
	var soort := STIJG
	var k := _tot(rnd, 3 if g >= 5 else 2)
	if k == 1:
		soort = DAAL
	elif k == 2:
		soort = TOT
	var j := 0
	if soort != TOT:
		var opties := sprongen(h, g, soort == STIJG)
		if opties.is_empty():
			if g >= 5:
				soort = TOT
			else:
				soort = DAAL if soort == STIJG else STIJG
				opties = sprongen(h, g, soort == STIJG)
		if soort != TOT:
			j = int(opties[_tot(rnd, opties.size())])
	var a := 1000 - h
	if soort == STIJG:
		a = h + j
	elif soort == DAAL:
		a = h - j
	b["soort"] = soort
	b["J"] = j
	b["uitkomst"] = a
	var laag := 10 if g >= 5 else 1
	var hoog := int(s["max"])
	var vragen: Array = []
	vragen.append(_vraag("hoog", h, liever_lees(h, g), laag, hoog, T_HOOG, ICOON))
	match soort:
		STIJG:
			vragen.append(_vraag(STIJG, a, liever_sprong(b), laag, hoog, T_NU, ICOON_OP))
		DAAL:
			vragen.append(_vraag(DAAL, a, liever_sprong(b), laag, hoog, T_NU, ICOON_NEER))
		_:
			vragen.append(_vraag(TOT, a, liever_sprong(b), laag, hoog, T_TOT, ICOON))
	b["vragen"] = vragen
	return b

## The jumps that fit a balloon at `h`: across the ten (groep 4: 11 … 39,
## 37 + 25, 62 − 25) or the hundred (groep 5: 110 … 290 in tens, 380 + 150,
## 720 − 250), never landing ON a number of the meter (the label would be the
## answer), never a result that is the jump itself (500 − 250: the arrow's
## "250 m" would be the answer), and with room for three slips on either side
## of the result.  Groep 3 within the ten.
static func sprongen(h: int, band: int, op: bool) -> Array:
	var uit: Array = []
	if band <= 3:
		var e := h % 10
		if op:
			for j in range(1, 10 - e):
				uit.append(j)
		else:
			for j in range(1, e):
				if h - j != j:
					uit.append(j)
		return uit
	if band == 4:
		for j in range(11, 40):
			if j % 10 == 0:
				continue
			if op:
				var a := h + j
				if h % 10 + j % 10 > 10 and a <= 95:
					uit.append(j)
			else:
				var a := h - j
				if j % 10 > h % 10 and a >= 11 and a != j:
					uit.append(j)
		return uit
	for j in range(110, 300, 10):
		if j % 100 == 0:
			continue
		if op:
			var a := h + j
			if h % 100 + j % 100 > 100 and a <= 950:
				uit.append(j)
		else:
			var a := h - j
			if j % 100 > h % 100 and a >= 100 and a != j:
				uit.append(j)
	return uit

## The seed of a card's strip: the card (`bl_kaart` + step), the turn's own day
## and number — the same turn keeps its four numbers, the next one draws anew.
static func kaart_zaad(sleutel: String, dag: int, nr: int) -> int:
	return (hash(sleutel) % 100003) + dag * 17 + maxi(nr, 0) * 7

static func _vraag(soort: String, goed: int, liever: Array, laag: int, hoog: int, zin: String,
		icoon: String) -> Dictionary:
	return {"soort": soort, "goed": goed, "liever": liever, "min": laag, "max": hoog, "zin": zin,
		"icoon": icoon}

## Reading the height.
##   With the magnifier (37 between 30 and 40): counted down from the wrong
##   number (33), the tens of the number above (47), one mark off (36); in
##   groep 5 first the marks of 10 counted as ones (380 → 308).
##   On a half mark of the big meter (65): the half mark counted as one fine
##   step (61), the tens of the number above (75), the number below (60).
## Then the fill: below the odd steps, above the even ones.
static func liever_lees(h: int, band: int) -> Array:
	var s := schaal(band)
	var e := int(s["fijn"])
	var getal := int(s["getal"])
	var streep := int(s["streep"])
	@warning_ignore("integer_division")
	var lo := (h / getal) * getal
	var hi := lo + getal
	var kand: Array = []
	if h % streep == 0:
		kand.append_array([lo + e, h + getal, lo])
	else:
		if band >= 5:
			@warning_ignore("integer_division")
			kand.append(lo + (h - lo) / e)
		kand.append_array([lo + hi - h, h + getal, h - e])
	kand.append_array(_vul(h, e))
	var laag := 10 if band >= 5 else 1
	var hoog := int(s["max"])
	return _liever(h, zonder_spiegel(h, kand, laag, hoog), laag, hoog, e)

## The slips of card 2.
##   stijg (37 + 25): the carry forgotten (52), the wrong way (12), one off.
##   daal (62 − 25): the smaller digit from the larger (43), the borrow
##   forgotten (47), the wrong way (87), one off.
##   tot (1000 − 380): every digit made up to ten (720), the height itself
##   (380, the number you can see), one off.
static func liever_sprong(b: Dictionary) -> Array:
	var band := int(b["band"])
	var s := schaal(band)
	var e := int(s["fijn"])
	var getal := int(s["getal"])
	var h := int(b["H"])
	var j := int(b["J"])
	var a := int(b["uitkomst"])
	var kand: Array = []
	match str(b["soort"]):
		STIJG:
			kand = [a - getal, h - j, a + e]
		DAAL:
			kand = [_kolom(h, j), a + getal, h + j, a - e]
		_:
			kand = [a + getal, h, a - e]
	kand.append_array(_vul(a, e))
	var laag := 10 if band >= 5 else 1
	var hoog := int(s["max"])
	return _liever(a, zonder_spiegel(a, kand, laag, hoog), laag, hoog, e)

## The fill after the named slips: below the answer the odd steps, above it
## the even ones (a − 3, a + 2, a + 4, a − 5 …), so they never mirror each other.
static func _vul(a: int, e: int) -> Array:
	return [a + 2 * e, a - 3 * e, a + 4 * e, a - 5 * e, a + 6 * e, a - 7 * e, a + 8 * e,
		a - 9 * e, a + 10 * e, a - 11 * e]

## The candidates without the mirror image of one taken before (weegpost,
## review 2026-12-15): a slip at a − d keeps a + d off the list (and the other
## way round), so the answer is never the middle of three evenly spaced
## numbers; out-of-range ones do not count.
static func zonder_spiegel(a: int, kandidaten: Array, laag: int, hoog: int) -> Array:
	var uit: Array = []
	for kk in kandidaten:
		var v := int(kk)
		if v < laag or v > hoog or v == a or uit.has(v) or uit.has(2 * a - v):
			continue
		uit.append(v)
	return uit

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
## hooguit acht; te weinig: aangevuld per stap `e`.
static func _liever(goed: int, kandidaten: Array, laag: int, hoog: int, e: int) -> Array:
	var uit: Array = []
	for kk in kandidaten:
		var v := int(kk)
		if v >= laag and v <= hoog and v != goed and not uit.has(v) and uit.size() < 8:
			uit.append(v)
	var extra := goed + e
	while uit.size() < 3 and extra <= hoog:
		if not uit.has(extra):
			uit.append(extra)
		extra += e
	extra = goed - e
	while uit.size() < 3 and extra >= laag:
		if not uit.has(extra):
			uit.append(extra)
		extra -= e
	return uit

static func _tot(rnd: Sommen.Prng, n: int) -> int:
	if n <= 1:
		return 0
	return mini(int(floor(rnd.volgende() * n)), n - 1)

## The window of the magnifier: from the number below the balloon to the number
## above it (30 … 40, 300 … 400).
static func venster(h: int, band: int) -> Vector2i:
	var getal := int(schaal(band)["getal"])
	@warning_ignore("integer_division")
	var lo := (h / getal) * getal
	return Vector2i(lo, lo + getal)

## The numbers printed on the meter of group `band`: 0, 10, … 100 or 0, 100,
## … 1000.
static func meter_getallen(band: int) -> Array[int]:
	var s := schaal(band)
	var uit: Array[int] = []
	for v in range(0, int(s["max"]) + 1, int(s["getal"])):
		uit.append(v)
	return uit
