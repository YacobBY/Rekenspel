extends RefCounted
class_name SchooltjeBeurt
## Schooltje spelen — de sommen en de zinnen van één beurt (kamer 2, 2026-12-27;
## spec: .fanout/specs/godot/games-h-schooltje.md).  Puur en statisch: geen
## wereld, geen ctx.  `core/sommen.gd` is bevroren; dit bestand LEEST alleen
## `Sommen.Prng`, zodat een dag altijd dezelfde les geeft en herladen dezelfde
## beurt.
##
## SCHRIJVEN.  De dieren spelen schooltje: in kamer 2 staat een krijtbord op een
## ezel.  Op het bord staan na elkaar drie sommen, en het kind SCHRIJFT elk
## antwoord met zijn vinger, een cijfer per hokje (`ui/schrijfvlak.gd`).  Er is
## geen strook met vier getallen: er valt niets te raden, en het antwoord komt
## uit het hoofd — dat is wat automatiseren vraagt.
##
##   groep 4 (de vloer, eind groep 4): de tafels uit het hoofd.
##            som 1  k × N  (N = de gasten, minstens 2; k uit 6 7 8 9 4 3):
##                   de schaalregel T = k·N.
##            som 2  a × b  uit de tafels van 6 t/m 9 (een andere dan som 1).
##            som 3  de deeltafel erbij: 56 : 7.
##            Twee hokjes (T en E): alle antwoorden ≤ 81.
##   groep 5: som 1  a × b0  (7 × 60 = 420: de tafel met een nul erachter).
##            som 2  a × 1b  (6 × 14 = 84: splitsen in 6 × 10 en 6 × 4).
##            som 3  ab0 : a (420 : 7 = 60).
##            Drie hokjes (H, T en E): alle antwoorden ≤ 810.
##   groep 3 (alleen als vloer in een test, `Proef.groep3()`): N + k, een
##            dubbel k + k en een aftrekking onder de 20; twee hokjes.
##
## Een dag heeft meer dan één beurt: `nr` (de beurten die al af zijn, in de
## spellade `beurt_nr`) zit in het zaad, zodat een tweede beurt op één dag
## andere sommen heeft; een open som houdt haar eigen nr (R2).

const ZAAD := 61403

## Er is geen potlood in `fonts/tekens.txt`; de schooltas is er wel.
const ICOON := "🎒"
const ICOON_AF := "✨"

## Kaartzinnen (de kaart zet het pictogram ervoor; ≤ 8 woorden en ≤ 40 tekens).
const T_SCHRIJF := "Schrijf het antwoord op het bord"   ## 6 woorden, 32 tekens
const T_AF := "Alles goed. De les is uit!"              ## 6 woorden, 26 tekens
const T_LEEG := "nog geen gasten"
const KNOP := "Krijtbord"
const TAAK := "Schrijf op het krijtbord"                ## 4 woorden
const NAAM := "Schooltje spelen"

const AANTAL := 3            ## sommen per beurt

## Alle zinnen die een kind te zien krijgt.
static func zinnen() -> Array[String]:
	return [T_SCHRIJF, T_AF, T_LEEG, KNOP, TAAK]

## De zinnen die als `regel` op een kaart staan.
static func vragen() -> Array[String]:
	return [T_SCHRIJF, T_AF]

## De beurt `nr` van vandaag voor `n_gasten` gasten in groep `band` (3, 4, 5).
## {band, hokjes, sommen: [{som: "6 × 7 =", goed: 42, soort: "keer" | "deel" |
## "plus" | "min"}, …]} — `som` zoals de data hem houdt (delen is " : ", het
## scherm toont ÷ via `UiTekst.schoolteken`).
static func maak(n_gasten: int, band: int, dag: int, nr: int = 0) -> Dictionary:
	var n := clampi(n_gasten, 1, 8)
	var g := clampi(band, 3, 5)
	var rnd := Sommen.Prng.new(ZAAD + dag * 41 + n_gasten * 13 + band + maxi(nr, 0) * 7919)
	var sommen: Array = []
	if g <= 3:
		var k := 3 + _tot(rnd, 6)
		sommen.append(_plus(maxi(n, 2), k))
		var d := 6 + _tot(rnd, 4)
		sommen.append(_plus(d, d))
		var t := 12 + _tot(rnd, 7)
		sommen.append(_min(t, 3 + _tot(rnd, 6)))
	elif g == 4:
		var nn := maxi(n, 2)
		var k: int = [6, 7, 8, 9, 4, 3][_tot(rnd, 6)]
		sommen.append(_keer(k, nn) if rnd.volgende() < 0.5 else _keer(nn, k))
		var a: int = [6, 7, 8, 9][_tot(rnd, 4)]
		var b: int = [3, 4, 6, 7, 8, 9][_tot(rnd, 6)]
		if a * b == k * nn:
			b = 7 if b != 7 else 8
		sommen.append(_keer(a, b))
		var deler: int = [3, 4, 6, 7, 8, 9][_tot(rnd, 6)]
		var q := 3 + _tot(rnd, 7)
		# never the sum just written the other way round (9 × 6, then 54 : 6)
		if deler * q == a * b or deler * q == k * nn:
			q = q + 1 if q < 9 else q - 2
		sommen.append(_deel(deler * q, deler))
	else:
		var a := 3 + _tot(rnd, 7)
		var b := 2 + _tot(rnd, 8)
		sommen.append(_keer(a, b * 10))
		var c := 3 + _tot(rnd, 6)
		var t := 12 + _tot(rnd, 8)
		sommen.append(_keer(c, t))
		var deler := 3 + _tot(rnd, 7)
		var q := 2 + _tot(rnd, 8)
		if deler * q * 10 == a * b * 10:
			q = q + 1 if q < 9 else q - 2
		sommen.append(_deel(deler * q * 10, deler))
	return {"band": g, "hokjes": 3 if g >= 5 else 2, "sommen": sommen}

## Het zaad van een kaart van deze beurt (geen strook, wel dezelfde vorm als de
## andere spellen: de dag en het nummer van de beurt zelf).
static func kaart_zaad(wat: String, dag: int, nr: int) -> int:
	return absi(hash(wat)) % 100000 + dag * 131 + nr * 7919

static func _tot(rnd: Sommen.Prng, n: int) -> int:
	return mini(n - 1, int(floor(rnd.volgende() * n)))

static func _keer(a: int, b: int) -> Dictionary:
	return {"som": "%d × %d =" % [a, b], "goed": a * b, "soort": "keer"}

static func _deel(t: int, d: int) -> Dictionary:
	@warning_ignore("integer_division")
	return {"som": "%d : %d =" % [t, d], "goed": t / d, "soort": "deel"}

static func _plus(a: int, b: int) -> Dictionary:
	return {"som": "%d + %d =" % [a, b], "goed": a + b, "soort": "plus"}

static func _min(a: int, b: int) -> Dictionary:
	return {"som": "%d − %d =" % [a, b], "goed": a - b, "soort": "min"}
