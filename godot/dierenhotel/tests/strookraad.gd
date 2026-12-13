extends RefCounted
## Raadregels voor een getallenstrook (fix-ronde golf3, 2026-12-13): hoe vaak
## vindt een kind het goede antwoord ZONDER te rekenen — alleen uit de plek op
## de strook, het eenhedencijfer, even/oneven of "het middelste van drie"?
## Een spel meet zijn eigen beurten (N 1..8 × dag 1..60) en houdt elke regel
## onder zijn grens.  Geen `class_name`: een test laadt dit bestand met
## `preload("res://tests/strookraad.gd")`.
##
## `rijen`: een Array van `[strook, goed]` — de strook zoals het scherm hem
## toont (oplopend gesorteerd), `goed` het goede getal erop.

## Hoe vaak het goede antwoord op elke plek staat (plek 0 = links).
static func plekken(rijen: Array) -> Array:
	var tel: Array = []
	for rij in rijen:
		var strook: Array = rij[0]
		while tel.size() < strook.size():
			tel.append(0)
		tel[strook.find(int(rij[1]))] += 1
	return tel

## Het deel van de beurten dat een kind raak tikt met `regel` (strook -> het
## getal dat hij kiest, of -1: de regel zegt niets) en, waar de regel niets zegt,
## de beste vaste plek (blind).  `{deel, raak, toepas, n}`.
static func raak(rijen: Array, regel: Callable) -> Dictionary:
	var goed_regel := 0
	var toepas := 0
	var rest: Array = []
	for rij in rijen:
		var keus: int = regel.call(rij[0])
		if keus < 0:
			rest.append(rij)
			continue
		toepas += 1
		if keus == int(rij[1]):
			goed_regel += 1
	var blind := 0
	for t in plekken(rest):
		blind = maxi(blind, int(t))
	var n := maxi(1, rijen.size())
	return {"deel": float(goed_regel + blind) / float(n), "raak": goed_regel, "toepas": toepas,
		"n": rijen.size()}

## Het beste wat een kind kan doen dat alleen `patroon(strook)` ziet (welke
## knoppen op hetzelfde cijfer eindigen, welke even zijn, …) en de plekken: per
## patroon de plek die het vaakst goed is.  Dit dekt elke regel die alleen op dat
## patroon let tegelijk — ook regels die niemand nog bedacht heeft.
static func beste_bij_patroon(rijen: Array, patroon: Callable) -> float:
	var per := {}
	for rij in rijen:
		var strook: Array = rij[0]
		var sleutel := str(patroon.call(strook))
		if not per.has(sleutel):
			per[sleutel] = [0, 0, 0, 0]
		(per[sleutel] as Array)[strook.find(int(rij[1]))] += 1
	var som := 0
	for sleutel in per:
		var beste := 0
		for t in per[sleutel]:
			beste = maxi(beste, int(t))
		som += beste
	return float(som) / float(maxi(1, rijen.size()))

## De keuring van één spel in één keer: elke plek houdt het goede antwoord
## 10 … 45 % van de beurten, elke genoemde regel (`regels`: naam → Callable,
## zie hieronder) is met de beste blinde plek erbij hooguit `max_regel` raak, en
## wie bij een antwoord van 20 of meer alleen de eenheden uitrekent, raadt
## hooguit de helft goed.  `{fouten: [melding], log: "één regel"}`.
static func keur(rijen: Array, wat: String, regels: Dictionary, max_regel := 0.35) -> Dictionary:
	var fouten: Array[String] = []
	var n := maxi(1, rijen.size())
	var tel := plekken(rijen)
	var log := "%s: plek %s" % [wat, str(tel)]
	for i in tel.size():
		var deel := float(tel[i]) / float(n)
		if deel < 0.10 or deel > 0.45:
			fouten.append("%s: plek %d heeft het antwoord %.0f %% van de beurten (%s)" % [wat, i,
				deel * 100.0, str(tel)])
	for naam in regels:
		var r := raak(rijen, regels[naam])
		log += ", %s %.0f %%" % [naam, float(r["deel"]) * 100.0]
		if float(r["deel"]) > max_regel:
			fouten.append("%s: '%s' is %.0f %% raak (%d van de %d keer dat hij iets zegt)" % [wat,
				naam, float(r["deel"]) * 100.0, int(r["raak"]), int(r["toepas"])])
	var groot: Array = []
	for rij in rijen:
		if int(rij[1]) >= 20:
			groot.append(rij)
	if not groot.is_empty():
		var e := alleen_eenheden(groot)
		log += ", eenheden %.0f %%" % (e * 100.0)
		if e > 0.5:
			fouten.append("%s: alleen de eenheden uitrekenen is %.0f %% raak" % [wat, e * 100.0])
	return {"fouten": fouten, "log": log}

# ------------------------------------------------------------ de regels

## "Drie getallen eindigen op hetzelfde cijfer: tik het middelste van die
## drie" (precies drie; anders -1).
static func midden_van_drie_cijfers(strook: Array) -> int:
	var groep := {}
	for v in strook:
		var c := int(v) % 10
		if not groep.has(c):
			groep[c] = []
		(groep[c] as Array).append(int(v))
	for c in groep:
		var drie: Array = groep[c]
		if drie.size() == 3:
			drie.sort()
			return int(drie[1])
	return -1

## "Drie getallen op een rij (x, x + 1, x + 2): tik het middelste" (anders -1).
static func midden_van_drie_op_rij(strook: Array) -> int:
	for v in strook:
		if strook.has(int(v) + 1) and strook.has(int(v) + 2):
			return int(v) + 1
	return -1

## "Eén getal is even (of oneven) en de rest niet: tik dat ene" (anders -1).
static func alleen_in_pariteit(strook: Array) -> int:
	var even: Array = []
	var oneven: Array = []
	for v in strook:
		if int(v) % 2 == 0:
			even.append(int(v))
		else:
			oneven.append(int(v))
	if even.size() == 1 and oneven.size() >= 2:
		return int(even[0])
	if oneven.size() == 1 and even.size() >= 2:
		return int(oneven[0])
	return -1

## "Tien onder het grootste getal" (de oude groep-5-strook van de spiegel).
static func tien_onder_het_grootste(strook: Array) -> int:
	var hoog := int(strook[strook.size() - 1])
	return hoog - 10 if strook.has(hoog - 10) else -1

## Wie alleen de eenheden uitrekent: de kans dat hij raak tikt, gemiddeld over
## de beurten (1 / het aantal knoppen met het eenhedencijfer van het antwoord).
static func alleen_eenheden(rijen: Array) -> float:
	var som := 0.0
	for rij in rijen:
		var zelfde := 0
		for v in rij[0]:
			if int(v) % 10 == int(rij[1]) % 10:
				zelfde += 1
		som += 1.0 / float(maxi(1, zelfde))
	return som / float(maxi(1, rijen.size()))

# ------------------------------------------------------------ de patronen

## Welke knoppen op hetzelfde cijfer eindigen: "abac" (de 1e en de 3e).
static func cijfer_patroon(strook: Array) -> String:
	var namen := {}
	var uit := ""
	for v in strook:
		var c := int(v) % 10
		if not namen.has(c):
			namen[c] = char(97 + namen.size())
		uit += str(namen[c])
	return uit

## Even (e) en oneven (o) per knop: "eeoe".
static func pariteit_patroon(strook: Array) -> String:
	var uit := ""
	for v in strook:
		uit += "e" if int(v) % 2 == 0 else "o"
	return uit

## Welke buren precies één verschillen: "101" (knop 1-2 en 3-4).
static func rij_patroon(strook: Array) -> String:
	var uit := ""
	for i in range(1, strook.size()):
		uit += "1" if int(strook[i]) - int(strook[i - 1]) == 1 else "0"
	return uit
