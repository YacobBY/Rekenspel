class_name RanjaBeurt
extends RefCounted
## De ranjakraan — de getallen en de zinnen van één beurt (zwembad;
## MINIGAMES-RESEARCH.md §3 "Melkrondje / Ranja-tap", spec games-g-ranja.md).
## Puur en statisch: geen wereld, geen ctx, zodat de tests elke groep, elk
## aantal gasten en elke dag kunnen aflopen zonder dat er een beurt loopt.
##
## HET REKENEN IS VAN HET SPEL ZELF; `core/sommen.gd` blijft bevroren (dit
## bestand LEEST alleen `Sommen.Prng`).  Het domein is INHOUD met een maat:
## een kan vult een vast aantal bekers (groep 4, natuurlijke maat) of één
## liter = 1000 ml (groep 5).  Twee kaarten per beurt:
##   1. hoeveel ranja samen: groep 4 `N × k` bekers, groep 5 `B × 250 ml`;
##   2. hoeveel kannen moet de kraan vullen: delen met een maat, en NAAR BOVEN
##      afronden als het niet past (24 bekers, kannen van 5 → 5 kannen; de
##      laatste kan is niet vol).  Groep 5: ml naar kannen van 1 liter.
##
## Eén schaalregel (AGENTS.md §1): T = k·N (+ r in groep 5 nooit; de bekers
## staan echt op de tafel, één rij per gast).
##   groep 3  k = 2, kan = 5 bekers            (N 4: 4 + 4 = 8 → 2 kannen)
##   groep 4  k = 2 … 9, kan = 4/5/6/8 bekers  (N 6, k 4: 6 × 4 = 24 → kan 5: 5 kannen)
##   groep 5  B = k·N bekers van 250/200/500 ml, kan = 1 liter
##                                           (B 6 × 250 ml = 1500 ml → 2 kannen)
## Een fout antwoord: geen hulp, dezelfde vraag blijft (`Ui.misser` /
## de centrale misser van een `goed: n`-strook).

const ZAAD := 40917

## Pictogrammen: 🥤 is het enige drinkteken in `fonts/tekens.txt` (geen kan,
## fles of druppel in de subset); de kaart zegt "kannen" in woorden.
const ICOON := "🥤"
const ICOON_AF := "✅"
const T_KNOP := "Ranja"                              ## de ingang bij de kraan
const T_TAAK := "Schenk ranja bij het zwembad"       ## taakbriefje, 5 woorden
const T_LEEG := "nog geen gasten"                    ## wolkje zonder gasten
## De zinnen ZONDER pictogram (de kaart zet 🥤 ervoor; HOTEL.md §9).
const T_BEKERS := "Hoeveel bekers ranja samen?"       ## 🥤 + 4 woorden, 30 tekens
const T_ML := "Hoeveel milliliter ranja samen?"       ## 🥤 + 4 woorden, 34 tekens
const T_KANNEN := "Hoeveel kannen moet je vullen?"    ## 🥤 + 5 woorden, 32 tekens
## Regel 2 (de getallen van de som, in volgorde): de bekers en de maat.  Geen
## `24 : 5 =` — met afronden naar boven klopt het is-teken niet.
const T_SOM_PLUS := "%d + %d ="                       ## groep 3: 4 + 4 =
const T_SOM_KEER := "%d × %d ="                       ## groep 4: 6 × 4 =
const T_SOM_ML := "%d × %d ml ="                      ## groep 5: 6 × 250 ml =
const T_SOM_KAN := "%d bekers, %d in een kan"        ## groep 3/4: 24 bekers, 5 in een kan
const T_SOM_LITER := "%d ml, kannen van 1 liter"     ## groep 5: 1500 ml, kannen van 1 liter
const T_AF := "Iedereen heeft ranja!"                ## ✅ + 3 woorden
const T_STROOK := "kies een getal"

## Per groep: hoeveel bekers in één kan (groep 3/4; groep 5 meet in ml).
const KANNEN := {3: [5], 4: [5, 4, 6, 5, 8], 5: [1000]}
## Groep 5: hoeveel ml in één beker (250 het vaakst: vier in een liter).
const BEKER_ML := [250, 200, 250, 500]
const LITER := 1000

## k (bekers per gast) voor groep 4: zo dat het totaal niet te klein is bij
## weinig gasten (N 1 → 9, N 2 → 6 … 9, vanaf N 6: 2 … 9).
static func k_bereik(band: int, n: int) -> Vector2i:
	if band <= 3:
		return Vector2i(2, 2)
	if band == 4:
		# every tafel up to 9 for every N (blind check 2026-12-11: the cap of 6
		# left out 7 × 7 … 9 × 9); T ≤ 8 × 9 = 72 cups, sharing ≤ 100
		var lo := clampi(ceili(12.0 / float(n)), 2, 9)
		return Vector2i(lo, 9)
	# groep 5: één of twee bekers per gast, minstens vier bekers samen
	var lo5 := clampi(ceili(4.0 / float(n)), 1, 4)
	return Vector2i(lo5, maxi(lo5, 2))

## Delen met een maat en naar boven afronden: 24 bekers, kannen van 5 → 5.
static func kannen_voor(totaal: int, kan: int) -> int:
	@warning_ignore("integer_division")
	return (totaal + kan - 1) / kan

## One turn.  The same (n, band, dag) gives the same turn, so a reload asks
## the same question; the game keeps its own n/band/dag in `ctx.data()`.
## `{band, n, dag, per, bekers, kan, beker_ml, ml, kannen, past, over,
##   kaarten: [{stap, regel, som, goed, liever, min, max}, …]}`
## `over` = how many cups the last jug could still pour (0 when it fits),
## `past` = every jug full.  Groep 5: `kan` is 1000 (ml), `over` in ml.
static func maak(n: int, band: int, dag: int) -> Dictionary:
	var b := clampi(band, 3, 5)
	var nn := clampi(n, 1, 8)
	var rnd := Sommen.Prng.new(ZAAD + dag * 7919 + nn * 131 + b * 17)
	var bereik := k_bereik(b, nn)
	var kans: Array = KANNEN[b]
	var kan: int = int(kans[mini(kans.size() - 1, int(rnd.volgende() * float(kans.size())))])
	var beker_ml := 0
	if b >= 5:
		beker_ml = int(BEKER_ML[mini(BEKER_ML.size() - 1, int(rnd.volgende() * float(BEKER_ML.size())))])
	# about half of the turns fit exactly, the other half need one jug more
	var wil_rest := rnd.volgende() < 0.5
	var breed := bereik.y - bereik.x + 1
	var start := int(rnd.volgende() * float(breed))
	var k := bereik.x + start
	var gevonden := false
	for ronde in 2:          # first: the wished kind and at least two jugs; then: two jugs
		for i in breed:
			var kk := bereik.x + (start + i) % breed
			var inhoud := kk * nn * (beker_ml if b >= 5 else 1)
			var rest := inhoud % kan != 0
			if inhoud > kan and (ronde == 1 or rest == wil_rest):
				k = kk
				gevonden = true
				break
		if gevonden:
			break
	var bekers := k * nn
	var inhoud_t := bekers * (beker_ml if b >= 5 else 1)
	var j := kannen_voor(inhoud_t, kan)
	var uit := {"band": b, "n": nn, "dag": dag, "per": k, "bekers": bekers, "kan": kan,
		"beker_ml": beker_ml, "ml": inhoud_t if b >= 5 else 0, "kannen": j,
		"past": inhoud_t % kan == 0, "over": j * kan - inhoud_t}
	uit["kaarten"] = [_kaart_samen(uit), _kaart_kannen(uit)]
	return uit

## Card 1: how much together.
static func _kaart_samen(t: Dictionary) -> Dictionary:
	var b := int(t["band"])
	var nn := int(t["n"])
	var k := int(t["per"])
	var bekers := int(t["bekers"])
	if b >= 5:
		var ml := int(t["ml"])
		var c := int(t["beker_ml"])
		# one cup too few or too many, a zero forgotten, a liter too many
		@warning_ignore("integer_division")
		var nul := bekers * c / 10
		var kandidaten := [ml - c, ml + c, nul, ml + LITER, ml - LITER, ml + 2 * c]
		return {"stap": "samen", "regel": T_ML, "som": T_SOM_ML % [bekers, c], "goed": ml,
			"liever": drie(ml, kandidaten, 1, 9999), "min": 1, "max": 9999}
	var som := T_SOM_PLUS % [nn, nn] if b <= 3 else T_SOM_KEER % [nn, k]
	# one row too few or too many, added instead of multiplied
	var kand := [bekers - k, bekers + k, nn + k, bekers - 1, bekers + 1, bekers + 10]
	if b <= 3:
		kand = [bekers - 1, bekers + 1, nn, bekers + 2, bekers - 2]
	return {"stap": "samen", "regel": T_BEKERS, "som": som, "goed": bekers,
		"liever": drie(bekers, kand, 1, 99), "min": 1, "max": 99}

## Card 2: how many jugs (round up when it does not fit).
static func _kaart_kannen(t: Dictionary) -> Dictionary:
	var b := int(t["band"])
	var j := int(t["kannen"])
	var kan := int(t["kan"])
	var bekers := int(t["bekers"])
	var past := bool(t["past"])
	var kand: Array = []
	var som := ""
	if b >= 5:
		var ml := int(t["ml"])
		som = T_SOM_LITER % ml
		# the rest forgotten (rounded down), 1 l = 100 ml, the cups counted
		@warning_ignore("integer_division")
		kand = [j - 1 if not past else j + 1, ml / 100, bekers, j + 1, j + 2]
	else:
		som = T_SOM_KAN % [bekers, kan]
		# the rest forgotten (rounded down), one too many, the leftover cups
		# as the answer, the jug size, the cups per guest
		var rest := bekers % kan
		kand = [j - 1 if not past else j + 1, j + 1, rest, kan, int(t["per"]), j + 2]
	return {"stap": "kannen", "regel": T_KANNEN, "som": som, "goed": j,
		"liever": drie(j, kand, 1, 99), "min": 1, "max": 99}

## The first three candidates that are distinct, not `goed` and inside
## [laag, hoog]; then neighbours of `goed` until there are three.
static func drie(goed: int, kandidaten: Array, laag: int, hoog: int) -> Array:
	var uit: Array = []
	for v in kandidaten:
		var w := int(v)
		if uit.size() < 3 and w != goed and w >= laag and w <= hoog and not uit.has(w):
			uit.append(w)
	var d := 1
	while uit.size() < 3 and d < 50:
		for w in [goed + d, goed - d]:
			if uit.size() < 3 and w >= laag and w <= hoog and not uit.has(w) and w != goed:
				uit.append(w)
		d += 1
	return uit

## The card's sentence with the pictogram first.
static func zin(kaart: Dictionary) -> String:
	return "%s %s" % [ICOON, str(kaart.get("regel", ""))]

## True when `antwoord` answers card `i` of `beurt`.
static func keur(beurt: Dictionary, i: int, antwoord: int) -> bool:
	var kaarten: Array = beurt.get("kaarten", [])
	return i >= 0 and i < kaarten.size() and int(kaarten[i]["goed"]) == antwoord

## How the cups go into the jugs after a right answer: the cups (groep 5: ml)
## per jug, the last one maybe not full.  24 bekers, kan 5 → [5, 5, 5, 5, 4].
static func vulling(beurt: Dictionary) -> Array:
	var uit: Array = []
	var kan := int(beurt["kan"])
	var rest := int(beurt["bekers"]) * (int(beurt["beker_ml"]) if int(beurt["band"]) >= 5 else 1)
	while rest > 0:
		uit.append(mini(kan, rest))
		rest -= kan
	return uit
