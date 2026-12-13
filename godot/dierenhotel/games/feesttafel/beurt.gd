extends RefCounted
class_name FeesttafelBeurt
## Tafels aan elkaar — de getallen en de zinnen van één beurt (het dakterras,
## golf3 2026-12-11; spec: .fanout/specs/godot/games-g-feesttafel.md; onderzoek:
## MINIGAMES-RESEARCH.md §2 "Tafels bij elkaar", NRICH "Arranging the Tables").
## Puur en statisch: geen wereld, geen ctx.  `core/sommen.gd` is bevroren; dit
## bestand LEEST alleen `Sommen.Prng`, zodat een dag altijd dezelfde tafel geeft
## en herladen dezelfde beurt.
##
## Een GROEIEND PATROON.  Tafels worden in één rij tegen elkaar geschoven.  Aan
## elke kopse kant zit één stoel; aan elke lange kant van een tafel zitten
## k/2 stoelen.  t tafels hebben dan k·t + 2 stoelen:
##   vierkante tafels (k = 2): 1 → 4, 2 → 6, 3 → 8 …  (2·t + 2)
##   lange tafels     (k = 4): 1 → 6, 2 → 10, 3 → 14 … (4·t + 2)
## Het bord laat altijd 1, 2 en 3 tafels zien; de vraag gaat verder dan het bord.
##
## Eén schaalregel (HOTEL.md §3): t = N + 3 + (0 … 2) (de dag kiest), dus het
## aantal stoelen is k·N + r: T = k·N + r.
##
##   groep 3 (vloer, `Proef.groep3()`): vierkant, t = 4 … 6:
##            "erbij per tafel?" 2, dan "stoelen bij 5 tafels?" 12
##   groep 4: vierkant of lang, t = 5 … 12:
##            "stoelen bij 4 tafels?" 10 (de volgende rij van het bord: 8 + 2;
##            afleiders 8 = de koppen vergeten, 16 = elke tafel al zijn
##            stoelen, 12 = de koppen dubbel), dan "stoelen bij 7 tafels?" 16
##            (afleiders 14, 28, 18).  Fix-ronde 2026-12-13: de eerste vraag
##            was "erbij per tafel?" (2 of 4, af te lezen als het verschil op
##            het bord, en antwoord 2 kon op de strook nooit derde of laatste).
##   groep 5: het bord zegt ook "10 tafels: 22 stoelen" (de regel voor 10):
##            "stoelen bij 20 tafels?" 42 (afleiders 44 = het dubbele van 22,
##            40 = de koppen vergeten, 80 = elke tafel al zijn stoelen), dan
##            omgekeerd "tafels voor 20 dieren?" 9 (afleiders 10 = 20 : 2,
##            5 = 20 : 4, 8).  Nooit t = 10: dan stond het antwoord op het
##            bordje ("10 tafels: 22 stoelen" bij "tafels voor 22 dieren?").
##
## Een dag heeft meer dan één beurt: `nr` (de beurten die al af zijn, in de
## spellade `beurt_nr`) zit in het zaad, zodat een tweede beurt op één dag een
## andere is; een open vraag houdt haar eigen nr (R2).

const ZAAD := 71809

## De pictogrammen vóór de zinnen.  Er is geen 🪑 in `fonts/tekens.txt`, dus het
## feest is 🥳 en de traktatie 🧁 (beide al in de lettertypen); ✨ voor het eind.
const ICOON := "🥳"
const ICOON_TEL := "🧁"
const ICOON_AF := "✨"

## Kaartzinnen (de kaart zet het pictogram ervoor; ≤ 8 woorden en ≤ 40 tekens
## met het pictogram, ook met het grootste getal).
const T_ERBIJ := "Hoeveel stoelen komen erbij per tafel?"   ## 6 woorden, 38 tekens
const T_STOEL := "Hoeveel stoelen bij %d tafels?"     ## 5 woorden, ≤ 30 tekens
const T_TAFELS := "Hoeveel tafels voor %d dieren?"    ## 5 woorden, ≤ 30 tekens
const T_TEL := "Tel de stoelen mee"                   ## 4 woorden, 18 tekens
const T_AF := "Het feest kan beginnen!"               ## 4 woorden, 23 tekens
## Het bordje van groep 5 (de regel voor tien tafels), op het grote bord.
const T_BASIS := "%d tafels: %d stoelen"
const T_LEEG := "nog geen gasten"
const KNOP := "Feesttafel"
const TAAK := "Zet de feesttafel klaar"               ## 4 woorden

## Het patroon op het bord: 1, 2 en 3 tafels.
const RIJ: Array[int] = [1, 2, 3]
## Groep 5: de regel voor tien tafels staat op het bord.
const BASIS := 10
## Groep 4, de eerste vraag: de rij die na het bord komt (1, 2, 3 → 4).
const VOLGENDE := 4

## Alle zinnen die een kind te zien krijgt (met de grootste getallen ingevuld).
static func zinnen() -> Array[String]:
	return [T_ERBIJ, T_STOEL % 30, T_TAFELS % 62, T_TEL, T_AF, T_BASIS % [10, 42],
		T_LEEG, KNOP, TAAK]

## De zinnen die als `regel` op een kaart staan (de grootste getallen ingevuld).
static func vragen() -> Array[String]:
	return [T_ERBIJ, T_STOEL % 30, T_TAFELS % 62, T_TEL, T_AF]

## Het aantal stoelen aan t tafels op een rij, k erbij per tafel.
static func stoelen(t: int, k: int) -> int:
	return k * t + 2 if t > 0 else 0

## De beurt `nr` van vandaag voor `n_gasten` gasten in groep `band` (3, 4, 5).
## Sleutels: band, k, vorm ("vierkant" | "lang"), rij (stoelen bij 1, 2, 3
## tafels), t (de tafels waar het feest aan zit), stoelen (k·t + 2), basis,
## basis_stoelen, ver, ver_stoelen (groep 5), dieren (groep 5: = stoelen),
## vragen (twee: {soort, goed, liever, min, max, zin}).
static func maak(n_gasten: int, band: int, dag: int, nr: int = 0) -> Dictionary:
	var n := clampi(n_gasten, 1, 8)
	var g := clampi(band, 3, 5)
	var rnd := Sommen.Prng.new(ZAAD + dag * 37 + n_gasten * 11 + band + maxi(nr, 0) * 7919)
	var k := 2 if g == 3 else (4 if _tot(rnd, 2) == 1 else 2)
	var t: int
	if g == 3:
		t = clampi(n + 3 + _tot(rnd, 2), 4, 6)
	else:
		t = clampi(n + 3 + _tot(rnd, 3), 5, 12)
	if g >= 5 and t == BASIS:
		# the sign "10 tafels: 22 stoelen" would answer "tafels voor 22 dieren?"
		t = BASIS - 1 if posmod(dag + nr, 2) == 0 else BASIS + 1
	var b := {"band": g, "k": k, "vorm": "lang" if k == 4 else "vierkant",
		"rij": [stoelen(1, k), stoelen(2, k), stoelen(3, k)],
		"t": t, "stoelen": stoelen(t, k), "basis": 0, "basis_stoelen": 0,
		"ver": 0, "ver_stoelen": 0, "dieren": 0}
	var vragen: Array = []
	if g <= 3:
		vragen.append(_vraag("erbij", k, liever_erbij(k), T_ERBIJ))
		vragen.append(_vraag("stoelen", stoelen(t, k), liever_stoelen(t, k), T_STOEL % t))
	elif g == 4:
		vragen.append(_vraag("volgende", stoelen(VOLGENDE, k), liever_stoelen(VOLGENDE, k),
			T_STOEL % VOLGENDE))
		vragen.append(_vraag("stoelen", stoelen(t, k), liever_stoelen(t, k), T_STOEL % t))
	else:
		var ver := 30 if (k == 2 and _tot(rnd, 2) == 1) else 20
		b["basis"] = BASIS
		b["basis_stoelen"] = stoelen(BASIS, k)
		b["ver"] = ver
		b["ver_stoelen"] = stoelen(ver, k)
		b["dieren"] = stoelen(t, k)
		vragen.append(_vraag("ver", stoelen(ver, k), liever_ver(ver, k), T_STOEL % ver))
		vragen.append(_vraag("tafels", t, liever_tafels(t, k), T_TAFELS % stoelen(t, k)))
	b["vragen"] = vragen
	return b

## The seed of a card's strip: the card (`ft_kaart` + step), the turn's own day
## and number — the same turn keeps its four numbers, the next one draws anew.
static func kaart_zaad(sleutel: String, dag: int, nr: int) -> int:
	return (hash(sleutel) % 100003) + dag * 17 + maxi(nr, 0) * 7

static func _vraag(soort: String, goed: int, liever: Array, zin: String) -> Dictionary:
	# the strip (`Afleiders.vier`) never goes above `max`: room for the slips
	var hoog := 99
	for l in liever:
		hoog = maxi(hoog, int(l) + 10)
	return {"soort": soort, "goed": goed, "liever": liever, "min": 1, "max": hoog, "zin": zin}

## Hoeveel erbij per tafel (k): de stoelen van ÉÉN tafel (k + 2), alleen de
## kop (2), en de buren.
static func liever_erbij(k: int) -> Array:
	return _liever(k, [k + 2, 2, k - 1, k + 1, k + 3])

## Stoelen bij t tafels (k·t + 2): de koppen vergeten (k·t), elke tafel al
## zijn eigen stoelen ((k + 2)·t), de koppen dubbel (k·t + 4), een tafel te
## veel, de buren.
static func liever_stoelen(t: int, k: int) -> Array:
	var s := stoelen(t, k)
	return _liever(s, [k * t, (k + 2) * t, s + 2, s + k, s - 1, s + 1])

## Stoelen bij `ver` tafels als het bord die bij tien laat zien: het dubbele
## (of drievoudige) van de tien (de klassieke fout: 22 → 44), de koppen
## vergeten, elke tafel al zijn eigen stoelen, de buren.
static func liever_ver(ver: int, k: int) -> Array:
	var s := stoelen(ver, k)
	var keer := _deel(stoelen(BASIS, k) * ver, BASIS)
	return _liever(s, [keer, k * ver, (k + 2) * ver, s + 2, s - 2])

## Tafels voor d = k·t + 2 dieren: d : k (de koppen vergeten), d : (k + 2)
## (elke tafel al zijn stoelen) — alleen als dat opgaat —, een tafel meer of
## minder.
static func liever_tafels(t: int, k: int) -> Array:
	var d := stoelen(t, k)
	var kandidaten: Array = []
	if d % k == 0:
		kandidaten.append(_deel(d, k))
	if d % (k + 2) == 0:
		kandidaten.append(_deel(d, k + 2))
	kandidaten.append_array([t + 1, t - 1, t + 2, t - 2])
	return _liever(t, kandidaten)

## Afleiders: anders dan het goede antwoord, groter dan nul, geen dubbele, drie.
static func _liever(goed: int, kandidaten: Array) -> Array:
	var uit: Array = []
	for kk in kandidaten:
		var v := int(kk)
		if v > 0 and v != goed and not uit.has(v) and uit.size() < 3:
			uit.append(v)
	var extra := goed + 1
	while uit.size() < 3:
		if extra != goed and not uit.has(extra):
			uit.append(extra)
		extra += 1
	return uit

static func _deel(a: int, b: int) -> int:
	@warning_ignore("integer_division")
	return a / maxi(1, b)

static func _tot(rnd: Sommen.Prng, n: int) -> int:
	return mini(int(floor(rnd.volgende() * n)), n - 1)

# ------------------------------------------------------------ de stoelen

## Stoel `i` (0 … k·t + 1) aan t tafels op een rij, als plek in tafel-eenheden
## op het bord: x langs de rij (0 … t), y 0 = achterkant, 1 = voorkant, en de
## twee koppen op y 0.5.  Volgorde zoals het kind telt: eerst de linkerkop, dan
## de achterkant van links naar rechts, de rechterkop, de voorkant terug.  Bord
## en wereld lezen allebei deze ene volgorde.
static func stoel(i: int, t: int, k: int) -> Vector2:
	var per := maxi(1, _deel(k, 2))
	var lang := per * t
	var j := posmod(i, maxi(1, stoelen(t, k)))
	if j == 0:
		return Vector2(0.0, 0.5)
	j -= 1
	if j < lang:
		return Vector2((float(j) + 0.5) / float(per), 0.0)
	j -= lang
	if j == 0:
		return Vector2(float(t), 0.5)
	j -= 1
	return Vector2(float(t) - (float(j) + 0.5) / float(per), 1.0)
