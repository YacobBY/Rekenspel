extends RefCounted
## foto — de getallen en de zinnen van één beurt in het fotohokje van de
## Winkelstraat (eigenaar, 2026-10-01: "een fotohokje ... waar je minimaal 2
## dieren moet kiezen die op de foto gaan en de prijs per dier daaronder en dan
## een hoe veel geld je moet inwerpen").  Puur en statisch: geen wereld, geen
## ctx, zodat de tests elke groep, elke dag en elk aantal dieren kunnen aflopen.
##
## HET REKENEN IS VAN HET HOKJE ZELF.  `core/sommen.gd` is bevroren; dit bestand
## LEEST alleen `Sommen.Prng`, de gezaaide mulberry32 die elk spel deelt, zodat
## een dag altijd dezelfde prijs geeft en herladen dezelfde vraag.
##
## Eén prijs per dier, zoals een echt fotohokje: wie er ook op gaat, elk dier
## kost hetzelfde.  Er gaan twee, drie of vier dieren op de foto (`aantal`, het
## hokje van vandaag); het eerste stapt vanzelf in, de anderen kiest het kind,
## en na elk dier dat erbij komt: wat kost de foto nu?
##   groep 3: €2 + €2 + €2 =      herhaald optellen, prijs €2 … €5, tot €20
##   groep 4: 3 × €7 =            alle tafels (eind groep 4, eigenaar 2026-11-15):
##                                drie of vier dieren zodra er drie mogen, €5 …
##                                €10 met 6 … 9 dubbel zo vaak (de tafels van 3
##                                en 4 vraagt het aantal dieren); een hokje van
##                                twee kost €6 … €9 per dier (2026-12-11: niet
##                                meer "2 × €5"); geen kaart onder 2 × €5 =
##                                €10 (2026-12-13: geen `3 × €3` meer), de hele
##                                foto €12 … €40
##   groep 5: 3 × €17 =           tweecijferige prijzen €12 … €19, drie of vier
##                                dieren (keer met splitsen), tot 4 × €19 = €76
## Dan het geld erin: welke munten en briefjes zijn precies dat bedrag
## (`games/_winkel/beurt.gd`, dezelfde handjes geld als in de winkels).  Zo
## rekent het kind na elke keuze, en is rekenen meer dan de helft van de tikken
## (eigenaar, 2026-10-08: "rekenen moet minstens 50% van de interactie zijn").
## Eén schaalregel (HOTEL.md §3): de prijs is k·N + r — N het aantal gasten, r
## uit het zaad van de dag — teruggevouwen in het bereik van de groep.  Hele
## euro's, geen kommageld (IDEAS.md).

const ZAAD := 60317
const MIN_DIEREN := 2
const MAX_DIEREN := 4

## De prijzen van groep 4 bij drie of vier dieren: alle tafels tot 10 (eind
## groep 4, 2026-11-15), de lastige 6, 7, 8 en 9 dubbel zo vaak (2026-12-11);
## geen €2 meer (`3 × €2` is begin groep 4) — de tafel van 2 vraagt elke foto
## toch, bij het tweede dier (`2 × €7 =`).  Geen €3 en €4 meer (fixronde
## 2026-12-13): elke kaart van een foto vraagt `k × prijs` voor k = 2 … aantal,
## dus €3 vroeg `2 × €3 = 6` en `3 × €3 = 9`, onder de vloer `2 × €5`; de
## tafels van 3 en 4 vraagt het aantal dieren (`3 × €7`, `4 × €8`).
const TAFELS_4 := [5, 10, 6, 7, 8, 9, 6, 7, 8, 9]
## Groep 4 met maar twee dieren (twee gasten met een bed): alleen de lastige
## tafels, `2 × €8`, nooit meer `2 × €2`.
const TAFELS_4_TWEE := [6, 7, 8, 9]
## De prijzen van groep 5: nooit makkelijker dan groep 4 — tweecijferige
## prijzen, keer met splitsen (`3 × €17 = 3 × €10 + 3 × €7`).  Prijs en aantal
## samen zo dat het bedrag in hooguit vier munten en briefjes past (`prijs`
## slaat `3 × €13 = €39`, `4 × €12 = €48`, `4 × €17 = €68`, `2 × €19 = €38`
## over: die zijn er vijf).
const PRIJZEN_5 := [12, 13, 14, 15, 16, 17, 18, 19]
## Vanaf hier vraagt de antwoordstrook bij een bedrag van 20 of meer
## tientalslips (`goed ± 10`, de vergeten overdracht) — zie `liever`.
const REGEL := 2
const Geld := preload("res://games/_winkel/beurt.gd")

# ------------------------------------------------------------ de kindtekst

const ICOON := "📸"
const ICOON_GELD := "💶"
const ICOON_AF := "✨"
const ICOON_WEG := "😞"
const T_KNOP := "Foto"
const T_KIES := "Wie gaan er op de foto?"            ## 6 woorden, 23 tekens
const T_SOM := "Hoeveel kost de foto nu?"            ## 5 woorden, 24 tekens
const T_BETAAL := "Welk geld gooi je erin?"          ## 5 woorden, 23 tekens
const T_AF := "Klik! Wat een mooie foto!"            ## 5 woorden, 25 tekens
const T_WEG := "Dat klopt niet"                      ## 3 woorden
const T_LEEG := "nog te weinig gasten"
const T_BLIJ := "mooi!"

static func euro(n: int) -> String:
	return "€%d" % n

# ------------------------------------------------------------ de opzet

static func groep(band: int) -> int:
	return clampi(band, 3, 5)

## De prijs per dier van vandaag: k·N + r in het bereik van de groep.  Hangt
## ook aan het aantal dieren op de foto (`aantal`, uit `aantal()`): groep 4 met
## twee dieren kiest uit 6 … 9, groep 5 slaat een prijs over die met dit aantal
## niet in vier stuks geld te betalen is.  Groep 3 is ongewijzigd.  `nr`: de
## hoeveelste foto van deze dag (fixronde 2026-12-13: een tweede foto op één dag
## had dezelfde prijs en hetzelfde aantal, dus dezelfde sommen); de eerste foto
## van een dag (`nr` 0) is wat hij altijd was.
static func prijs(n: int, band: int, dag: int, aantal_: int, nr := 0) -> int:
	var b := groep(band)
	var gasten := maxi(1, n)
	var rnd := Sommen.Prng.new(ZAAD + dag * 7919 + gasten * 131 + b * 17 + maxi(nr, 0) * 104729)
	var r := int(rnd.volgende() * 5.0)
	match b:
		3:
			return 2 + (gasten + r) % 4                      # €2 … €5
		4:
			var lijst: Array = TAFELS_4_TWEE if aantal_ <= MIN_DIEREN else TAFELS_4
			var r4 := int(rnd.volgende() * float(lijst.size()))
			return int(lijst[(gasten + r + r4) % lijst.size()])
	var r5 := int(rnd.volgende() * float(PRIJZEN_5.size()))
	var k := 2 * gasten + r + r5
	for i in PRIJZEN_5.size():
		var p := int(PRIJZEN_5[(k + i) % PRIJZEN_5.size()])
		if betaalbaar(maxi(MIN_DIEREN, aantal_) * p, band):
			return p
	return int(PRIJZEN_5[k % PRIJZEN_5.size()])

## Het bedrag past in hooguit vier munten en briefjes (de handjes geld van de
## winkels, `Geld.STUKS_MAX`).
static func betaalbaar(bedrag: int, band: int) -> bool:
	return Geld.stapel(bedrag, band).size() <= Geld.STUKS_MAX

## Hoeveel dieren er vandaag op de foto gaan: twee, drie of vier, en nooit meer
## dan er mogen (`pool`, de dieren met een bed, hooguit vier).  Vanaf groep 4
## drie of vier zodra er drie mogen (2026-12-11: eind groep 4 is meer dan
## `2 × €5`).  Een functie van het hotel, de groep en de dag, zoals de prijs;
## de beurt bewaart het.
static func aantal(n: int, band: int, dag: int, pool: int, nr := 0) -> int:
	var hoog := mini(MAX_DIEREN, pool)
	if hoog <= MIN_DIEREN:
		return MIN_DIEREN
	var laag := MIN_DIEREN if groep(band) == 3 else MIN_DIEREN + 1
	var rnd := Sommen.Prng.new(ZAAD + 4241 + dag * 613 + maxi(1, n) * 29 + groep(band) * 5
		+ maxi(nr, 0) * 104729)
	var keuzes := hoog - laag + 1
	return laag + int(rnd.volgende() * float(keuzes)) % keuzes

## Wat er in moet: zoveel dieren keer de prijs per dier.
static func goed(aantal: int, prijs_: int) -> int:
	return aantal * prijs_

## De somregel onder de vraag: in groep 3 de prijzen onder elkaar opgeteld
## (wat het kind op het scherm onder elk dier ziet staan), vanaf groep 4 de
## keersom.
static func som(aantal: int, prijs_: int, band: int) -> String:
	if groep(band) == 3:
		var delen: Array[String] = []
		for i in aantal:
			delen.append(euro(prijs_))
		return " + ".join(delen) + " ="
	return "%d × %s =" % [aantal, euro(prijs_)]

## De vergissingen die een kind echt maakt, voor de antwoordstrook
## (`Afleiders.vier`, dat de eerste drie die passen neemt): één dier te weinig
## of te veel, het aantal en de prijs opgeteld in plaats van keer, en de prijs
## van één dier.  Een beurt uit een oudere save (`regel` 1) houdt die strook.
## Vanaf `regel` 2 in groep 4 en 5 (fixronde 2026-12-13, verify golf 3: het
## goede bedrag stond in 4 van 5 kaarten op de derde knop) is de strook
## `spreid` (`Afleiders._gespreid`): de plek van het goede bedrag komt uit het
## zaad, en de foute bedragen komen per kant uit deze lijst — eerst de vergeten
## overdracht (`3 × 17` → 31), dan tientalslips met hetzelfde eenhedencijfer aan
## beide kanten (`17 + 17 + 17` → 41 of 61), zodat alleen de enen uitrekenen
## niet genoeg is; de telslips alleen waar de tientallen op zijn.
static func liever(aantal_: int, prijs_: int, regel := REGEL) -> Array:
	var oud: Array = [(aantal_ - 1) * prijs_, (aantal_ + 1) * prijs_, aantal_ + prijs_, prijs_]
	if regel < 2:
		return oud
	var g := aantal_ * prijs_
	var uit: Array = []
	var draag := int(float(aantal_ * (prijs_ % 10)) / 10.0)
	if prijs_ >= 10 and draag >= 1:
		uit.append(g - 10 * draag)
	for d in [10, 20, 30]:
		uit.append(g - d)
		uit.append(g + d)
	if g <= 20:
		# below the answer only one ten fits (`2 × €7` → 4): then €24 would make
		# 4, 14, 24 an even row with the answer in the middle — €34 first
		uit = [g - 10, g + 20, g + 10, g + 30]
	return uit + oud

## Vanaf `regel` 2 is de antwoordstrook in groep 4 en 5 `spreid` (zie `liever`).
static func spreid(band: int, regel := REGEL) -> bool:
	return regel >= 2 and groep(band) >= 4

## Het zaad van de antwoordstrook: dezelfde vier bedragen in dezelfde volgorde
## zolang het dezelfde vraag is (`nr`: de hoeveelste foto van de dag).
static func zaad(n: int, band: int, dag: int, aantal: int, nr := 0) -> int:
	return ZAAD + dag * 31 + maxi(1, n) * 7 + groep(band) * 3 + aantal * 101 + maxi(nr, 0) * 7919
