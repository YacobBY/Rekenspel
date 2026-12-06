extends RefCounted
## De snoeppot — de getallen en de zinnen van één beurt (receptie, op de balie;
## docs/SPELLEN-ONDERZOEK-2026-11.md §A5).  Puur en statisch: geen wereld, geen
## ctx, zodat de tests elke groep, elk aantal gasten en elke beurt kunnen
## aflopen zonder dat er een beurt loopt.
##
## HET REKENEN IS VAN HET SPEL ZELF; `core/sommen.gd` blijft bevroren.  Het is
## SCHATTEN MET EEN MAAT, nooit raden: naast de glazen pot staat een maat met
## een vast aantal snoepjes erin (groep 3 een bakje van 5, groep 4 een bekertje
## van 10, groep 5 een zakje van 100), even dicht gestapeld als in de pot.  Het
## kind vergelijkt de pot met de maat ("ongeveer vier bekertjes") en kiest uit
## vier getallen die elk ×2 van elkaar liggen.
##
## Eén schaalregel (AGENTS.md §1): T = k·N + r.
##   groep 3  k = 5,  r = 1 … min(2, 5N/4)     (vb. N 2: echt 11 → 5 / 10 / 20 / 40)
##   groep 4  k = 10, r = 1 … min(9, 10N/4)    (vb. N 4: echt 43 → 20 / 40 / 80 / 160)
##   groep 5  k = 50, r = 1 … min(30, 50N/4)   (vb. N 6: echt 317 → 75 / 150 / 300 / 600)
## Het goede antwoord is R = k·N.  Omdat r ≤ R/4 ligt het echte aantal tussen R
## en 1,25·R: R is dan het ENIGE getal van de ladder dat het dichtst bij ligt
## (de buren R/2 en 2R liggen minstens R/2 verder), dus één antwoord is eerlijk
## het beste.  Waar R op de strook staat (1e … 4e) wisselt per beurt, en de pot
## is elke dag een andere vorm (hoog of breed): er valt geen plek te onthouden.
## Een fout antwoord: geen hulp, dezelfde vraag blijft (`Ui.misser`).

const ZAAD := 61733

## The pictogram of the game: on the card, the entry button, the strip and the
## task card (🍬 was in the emoji subset of `fonts/tekens.txt` already).
const ICOON := "🍬"
const T_KNOP := "Snoeppot"                  ## the entry button on the jar
const T_TAAK := "Schat de snoeppot"         ## the task card on the board (≤ 6 words)
const T_LEEG := "nog geen gasten"           ## the bubble when nobody has a bed yet
## The card's sentence WITHOUT the pictogram (the card puts 🍬 in front: with it
## 6 words and 37 characters, HOTEL.md §9).  Never "raden": it is estimating.
const T_VRAAG := "Hoeveel snoepjes zijn het ongeveer?"
const T_STROOK := "kies een getal"          ## the strip's title (a screen reader / tooltip)

## The jar's two shapes: tall and narrow, or low and wide.
const VORMEN := ["hoog", "breed"]

## The highest number a strip may show per band: big enough that every N has a
## ladder (groep 5, N 7: 175 / 350 / 700 / 1400), small enough that the top
## rung stays a number the child has seen.
const PLAFOND := {3: 320, 4: 400, 5: 1600}

## The measure beside the jar: what it is and how many candies it holds.
static func maat(band: int) -> Dictionary:
	if band <= 3:
		return {"soort": "bakje", "inhoud": 5}
	if band == 4:
		return {"soort": "beker", "inhoud": 10}
	return {"soort": "zak", "inhoud": 100}

## k of the scale rule T = k·N + r.
static func per(band: int) -> int:
	if band <= 3:
		return 5
	if band == 4:
		return 10
	return 50

## The largest r for N guests: never more than a quarter of k·N, so k·N is
## clearly the nearest rung, and never more than the band's own cap.
static func rest_max(band: int, n: int) -> int:
	var kap := 2 if band <= 3 else (9 if band == 4 else 30)
	@warning_ignore("integer_division")
	return maxi(1, mini(kap, per(band) * n / 4))

## The rungs of the ladder with R on place `plek` (0 = the smallest):
## R / 2^plek, …, R · 2^(3 − plek).  Empty when a rung would not be a whole
## number.
static func ladder(r: int, plek: int) -> Array:
	var uit: Array = []
	var deler := 1 << plek
	if r % deler != 0:
		return uit
	@warning_ignore("integer_division")
	var laag := r / deler
	for i in 4:
		uit.append(laag << i)
	return uit

## Every place R may take on the strip: all four rungs whole numbers, the top
## rung under the band's ceiling.
static func plekken(band: int, r: int) -> Array:
	var uit: Array = []
	var plafond: int = int(PLAFOND.get(clampi(band, 3, 5), 1600))
	for p in 4:
		var l := ladder(r, p)
		if l.size() == 4 and int(l[0]) >= 1 and int(l[3]) <= plafond:
			uit.append(p)
	if uit.is_empty():
		uit.append(0)          # never empty: R itself is always a whole rung
	return uit

static func _rng(band: int, n: int, beurt_nr: int, zaad: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = int(zaad) * 1000003 + beurt_nr * 7919 + n * 131 + band
	return r

## One turn: `{band, n, beurt_nr, per, maat, inhoud, goed, echt, rest, plek,
## keuzes, vorm, kleur_zaad, regel}`.  The same arguments give the same turn
## (a reload asks the same question with the same four numbers in the same
## order).  `regel` is the card's sentence WITHOUT the pictogram.
static func maak(band: int, n: int, beurt_nr: int, zaad := ZAAD) -> Dictionary:
	var b := clampi(band, 3, 5)
	var nn := clampi(n, 1, 8)
	var rng := _rng(b, nn, beurt_nr, zaad)
	var k := per(b)
	var goed := k * nn
	var rest := rng.randi_range(1, rest_max(b, nn))
	var mogelijk := plekken(b, goed)
	var plek: int = mogelijk[rng.randi_range(0, mogelijk.size() - 1)]
	var vorm: String = VORMEN[rng.randi_range(0, VORMEN.size() - 1)]
	var m := maat(b)
	return {"band": b, "n": nn, "beurt_nr": beurt_nr, "per": k,
		"maat": str(m["soort"]), "inhoud": int(m["inhoud"]),
		"goed": goed, "echt": goed + rest, "rest": rest, "plek": plek,
		"keuzes": ladder(goed, plek), "vorm": vorm,
		"kleur_zaad": rng.randi_range(1, 99999), "regel": T_VRAAG}

## The number of the ladder that lies nearest to `echt` (a tie gives the
## smaller one; `maak` never makes a tie).
static func dichtst(keuzes: Array, echt: int) -> int:
	var beste := -1
	var afstand := 1 << 30
	for g in keuzes:
		var a := absi(int(g) - echt)
		if a < afstand:
			afstand = a
			beste = int(g)
	return beste

## How the poured candies lie: blocks of a hundred (groep 5 only), rows of ten,
## and the loose rest.  43 → {0, 4, 3}; 317 in groep 5 → {3, 1, 7}.
static func rijen(echt: int, band: int) -> Dictionary:
	var blokken := 0
	var over := maxi(0, echt)
	if band >= 5:
		@warning_ignore("integer_division")
		blokken = over / 100
		over -= blokken * 100
	@warning_ignore("integer_division")
	var tien := over / 10
	return {"blokken": blokken, "rijen": tien, "los": over - tien * 10}

## The sentence as the card shows it: the pictogram first.
static func zin(beurt: Dictionary) -> String:
	return "%s %s" % [ICOON, str(beurt.get("regel", T_VRAAG))]

## True when `antwoord` is the answer of `beurt`.
static func keur(beurt: Dictionary, antwoord: int) -> bool:
	return int(beurt.get("goed", -1)) == antwoord
