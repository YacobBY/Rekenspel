extends RefCounted
class_name ArtDecorWinkels

## De Winkelstraat 🛍 (eigenaar, 2026-09-24: "Maak een level in een winkel level
## in het hotel met kraampjes en een luxe winkel ... Maak verschillende winkels
## met verschillende items zoals hoeden sjalen, schoenen etc.").  Een overdekte
## winkelgalerij naast de receptie: vier kraampjes met een gestreepte luifel
## langs de achterwand (hoeden, sjaals, schoenen en sinds 2026-09-24 de
## souvenirkraam die uit de tuin kwam), een luxe winkel met een
## gouden pui en een glazen vitrine langs de linkerwand, en een paskamer met een
## grote spiegel.  Eigen namen en een eigen tabel, aangemeld bij
## `ArtDecor._extra()`; zelfde bouwstenen, palet en bakweg als de rest van het
## hotel (art-sound-rules.md §8).
##
## Wandstukken (`luxepui`, `spiegel`, `winkelbord`) zijn gebouwd tegen de wand
## z = 0 (z van 0 naar voren) en hebben een `…z`-tweeling, over de diagonaal
## gespiegeld, voor de wand x = 0.
##
## DE KOOPWAAR.  Elk kledingstuk uit `ArtGasten.KLEDING` heeft hier ook een
## uitstalmodel, `waar_<naam>`: een hoed op een houten hoofdje, een opgevouwen
## sjaal, een paar schoentjes, een kroon op een kussen.  De winkelspellen zetten
## ze op hun toonbank, met het prijskaartje erboven (HOTEL.md §9: getallen op de
## dingen).  De hoeden zijn met dezelfde functies getekend als op het dier, dus
## wat je koopt is precies wat het dier straks draagt.

const HOUT := ArtDecor.HOUT
const HOUT_D := ArtDecor.HOUT_D
const HOUT_L := ArtDecor.HOUT_L
const METAAL := ArtDecor.METAAL
const METAAL_L := ArtDecor.METAAL_L
const GOUD := ArtDecor.GOUD
const GOUD_D := ArtDecor.GOUD_D
const PAPIER := ArtDecor.PAPIER
const BLAD_A := ArtDecor.BLAD_A
const BLAD_B := ArtDecor.BLAD_B
const POT := ArtDecor.POT

## Per kraampje een eigen streep in de luifel, zodat een kind ze uit elkaar
## houdt zonder te lezen: roze voor de hoeden, mint voor de sjaals, blauw voor
## de schoenen, geel voor de souvenirs (de kraam die uit de tuin hierheen
## verhuisde, eigenaar 2026-09-24).
const STREEP := {"hoeden": Color("#F2A7B8"), "sjaals": Color("#9FD8C4"),
	"schoenen": Color("#A9CDEE"), "souvenirs": Color("#F5D37A")}
const STREEP_D := {"hoeden": Color("#E38DA1"), "sjaals": Color("#83C6AE"),
	"schoenen": Color("#8DB8E0"), "souvenirs": Color("#E6BC55")}
const CADEAU := Color("#F2A7B8")       ## het cadeautje op het bord van de souvenirkraam
const LUIFEL_WIT := Color("#FFF7EC")
const PAARS := Color("#A77DB6")       ## het fluweel van de luxe winkel
const PAARS_D := Color("#8E66A0")
const ROOM := Color("#FBF1E2")        ## de pilaren van de pui
const GLAS := Color("#CFE9EE")
const GLAS_L := Color("#E6F5F7")
const SPIEGEL := Color("#DCEFF4")
const SPIEGEL_L := Color("#F2FAFC")
const GORDIJN := Color("#E9A6B4")
const GORDIJN_D := Color("#D98C9C")
const LANTAARN := Color("#6E6A72")
const LICHT := Color("#FFE8A3")
const TAS := [Color("#F2A7B8"), Color("#A9CDEE"), Color("#9FD8C4")]
const KUSSEN := Color("#B98BC4")
## Het fotohokje (eigenaar, 2026-10-01): koraalrood, met een groen gordijn, een
## donker hokje met een bankje en een gouden bord met een fototoestel erop.
const HOKJE := Color("#EF9483")
const HOKJE_D := Color("#D97B6C")
const HOKJE_BINNEN := Color("#6A5670")
const HOKJE_GORDIJN := Color("#6FBDB5")
const HOKJE_GORDIJN_D := Color("#57A59D")
const SCHERM := Color("#BFE3F2")
const TOESTEL := Color("#4E4A57")

const NAMEN: Array[String] = ["hoedenkraam", "sjaalkraam", "schoenenkraam",
	"souvenirkraam", "luxepui", "luxepuiz", "vitrine", "vitrinez", "spiegel", "spiegelz",
	"lantaarn", "winkelbord", "winkelbordz", "tassen", "bloembak", "cadeaudoos", "fotohokje",
	"waar_hoedje", "waar_sjaaltje", "waar_bal", "waar_pet", "waar_strohoed",
	"waar_strik", "waar_kroon", "waar_streepsjaal", "waar_das", "waar_parels",
	"waar_gympjes", "waar_laarsjes", "waar_sokjes", "waar_slofjes", "waar_zonnebril"]

## De hoogte van de toonbank van een kraampje en van de vitrine: daar zetten de
## spellen hun koopwaar op.
const KRAAM_TOP := 10
const VITRINE_TOP := 9

# ------------------------------------------------------------- de kraampjes

## Een marktkraampje, 26 breed (x) en 16 diep (z), dat met zijn rug tegen de
## achterwand staat: een houten toonbank met een gekleurde band aan de voorkant,
## vier palen, een schuine gestreepte luifel met een geschulpte rand, en achterin
## een rek met wat het kraampje verkoopt.  De streep en het rek volgen de soort.
##
## De souvenirkraam (`souvenirs`, de vierde in de rij, uit de tuin verhuisd)
## heeft daarnaast een bordje op de luifel: een wit bord in een gouden lijst met
## een roze cadeautje erop, het 🎁 van de knop — zo zie je zonder te lezen dat
## hier de souvenirs zijn.  Op de plank het hoedje, het sjaaltje en de bal.
static func kraam(soort: String) -> Array:
	var v: Array = []
	var kl: Color = STREEP.get(soort, STREEP["hoeden"])
	var kl_d: Color = STREEP_D.get(soort, STREEP_D["hoeden"])
	# de toonbank, met de band in de kraamkleur op de voorkant
	ArtVorm.bx(v, -12, 0, 1, 24, KRAAM_TOP - 1, 6, HOUT)
	ArtVorm.verf(v, -12, 11, 0, 0, 1, 6, HOUT_D)
	ArtVorm.verf(v, -12, 11, 4, 6, 6, 6, kl)
	ArtVorm.bx(v, -13, KRAAM_TOP - 1, 0, 26, 1, 8, HOUT_L)
	# de palen: twee achter tegen de wand, twee voor op de toonbank
	ArtVorm.bx(v, -13, 0, -8, 2, 27, 2, HOUT_D)
	ArtVorm.bx(v, 11, 0, -8, 2, 27, 2, HOUT_D)
	ArtVorm.bx(v, -13, KRAAM_TOP, 6, 1, 14, 1, HOUT_D)
	ArtVorm.bx(v, 12, KRAAM_TOP, 6, 1, 14, 1, HOUT_D)
	# de luifel: van achter (y 28) schuin naar voor (y 25), strepen van 4 breed
	for z in range(-8, 9):
		var y := 28 - int(floor(float(z + 8) / 5.5))
		for x in range(-14, 14):
			var streep := posmod(int(floor(float(x + 14) / 4.0)), 2) == 0
			v.append({"x": x, "y": y, "z": z, "k": kl if streep else LUIFEL_WIT})
	# de geschulpte rand aan de voorkant: om de vier een flapje naar beneden
	for x in range(-14, 14):
		var streep := posmod(int(floor(float(x + 14) / 4.0)), 2) == 0
		v.append({"x": x, "y": 24, "z": 8, "k": kl_d if streep else LUIFEL_WIT})
		if posmod(x + 14, 4) in [1, 2]:
			v.append({"x": x, "y": 23, "z": 8, "k": kl_d if streep else LUIFEL_WIT})
	# het rek achterin
	match soort:
		"sjaals":
			ArtVorm.bx(v, -11, 22, -6, 22, 1, 1, METAAL)
			var sjaals := [ArtGasten.SJAAL, ArtGasten.STREEP_KL, ArtGasten.DAS_KL, Color("#9FD8C4")]
			for i in 4:
				var sx := -9 + i * 5
				ArtVorm.bx(v, sx, 12, -6, 2, 10, 1, sjaals[i])
				ArtVorm.bx(v, sx, 12, -6, 2, 1, 1, LUIFEL_WIT)
				if i == 1:
					for y in range(12, 22, 3):
						ArtVorm.verf(v, sx, sx + 1, y, y, -6, -6, LUIFEL_WIT)
		"schoenen":
			for plank in [12, 18]:
				ArtVorm.bx(v, -11, plank, -7, 22, 1, 4, HOUT_D)
			var paren := [[-9, 13, ArtGasten.GYMP], [-2, 13, ArtGasten.LAARS],
				[5, 13, ArtGasten.SOK], [-6, 19, ArtGasten.GOUD], [2, 19, ArtGasten.GYMP]]
			for p in paren:
				ArtVorm.bx(v, p[0], p[1], -6, 3, 2, 1, p[2])
				ArtVorm.bx(v, p[0], p[1], -4, 3, 2, 1, p[2])
		"souvenirs":
			ArtVorm.bx(v, -11, 14, -7, 22, 1, 4, HOUT_D)
			# de drie souvenirs uit de tuin op de plank: hoedje, sjaaltje, bal
			_zet(v, _op_hoofdje("hoedje", false), -7, 15, -5)
			_zet(v, waar("sjaaltje"), 0, 15, -5)
			_zet(v, waar("bal"), 7, 15, -5)
			# het bordje boven op de luifel, tegen de achterste rand
			# (the awning's back row is y 28, so the sign starts on top of it)
			ArtVorm.bx(v, -7, 29, -8, 14, 10, 1, GOUD)
			ArtVorm.bx(v, -6, 30, -7, 12, 8, 1, PAPIER)
			ArtVorm.bx(v, -3, 31, -6, 6, 5, 1, CADEAU)
			ArtVorm.verf(v, -1, 0, 31, 35, -6, -6, GOUD)
			ArtVorm.verf(v, -3, 2, 33, 33, -6, -6, GOUD)
			ArtVorm.bx(v, -2, 36, -6, 2, 1, 1, GOUD)
			ArtVorm.bx(v, 0, 36, -6, 2, 1, 1, GOUD_D)
		_:
			ArtVorm.bx(v, -11, 14, -7, 22, 1, 4, HOUT_D)
			# drie hoedjes op de plank: een pet, een strohoed, een strik
			_zet(v, _op_hoofdje("pet", false), -7, 15, -5)
			_zet(v, _op_hoofdje("strohoed", false), 0, 15, -5)
			_zet(v, _op_hoofdje("strik", false), 7, 15, -5)
	return v

# ---------------------------------------------------------- de luxe winkel

## De pui van de luxe winkel tegen de wand z = 0: 44 lang, een paars sokkeltje,
## twee roomwitte pilaren met gouden kapitelen, twee etalages met een gouden
## lijst (links een kroon op een kussen, rechts een parelketting), een paars
## uithangbord met een gouden kroontje erop en een paarse luifel met gouden
## franje.  Alles blijft binnen 4 van de wand: het is een gevel, geen kast.
static func luxepui(_p := {}) -> Array:
	var v: Array = []
	ArtVorm.bx(v, -22, 0, 0, 44, 4, 3, PAARS_D)
	for px in [-22, -3, 18]:
		ArtVorm.bx(v, px, 4, 0, 4, 24, 3, ROOM)
		ArtVorm.bx(v, px - 1, 27, 0, 6, 1, 4, GOUD)
		ArtVorm.bx(v, px - 1, 4, 0, 6, 1, 4, GOUD_D)
	# twee etalages
	for ex in [-18, 1]:
		ArtVorm.bx(v, ex, 5, 1, 15, 21, 1, GLAS)
		ArtVorm.verf(v, ex, ex + 14, 24, 25, 1, 1, GLAS_L)
		ArtVorm.bx(v, ex, 4, 1, 15, 1, 2, GOUD)
		ArtVorm.bx(v, ex, 26, 1, 15, 1, 2, GOUD)
	# wat erin ligt: op een kussentje vóór het glas, zodat je het ziet
	ArtVorm.bx(v, -14, 5, 2, 7, 2, 2, KUSSEN)
	_zet(v, _kroon_los(), -10, 7, 3)
	ArtVorm.bx(v, 5, 5, 2, 7, 2, 2, KUSSEN)
	for i in 6:
		var a := float(i) / 6.0 * TAU
		v.append({"x": 8 + int(round(cos(a) * 2.4)), "y": 9 + int(round(sin(a) * 2.4)), "z": 3,
			"k": ArtGasten.PAREL if i % 2 == 0 else GOUD})
	# het uithangbord met de kroon, en de luifel erboven
	ArtVorm.bx(v, -20, 28, 0, 40, 5, 3, PAARS)
	ArtVorm.verf(v, -20, 19, 28, 28, 0, 2, GOUD)
	ArtVorm.verf(v, -20, 19, 32, 32, 0, 2, GOUD)
	for i in 5:
		ArtVorm.bx(v, -3 + i, 29, 3, 1, 2 + (i % 2), 1, GOUD)
	for z in range(0, 6):
		var y := 36 - int(floor(float(z) / 2.0))
		ArtVorm.bx(v, -22, y, z, 44, 1, 1, PAARS if z % 2 == 0 else PAARS_D)
	for x in range(-22, 22, 2):
		v.append({"x": x, "y": 32, "z": 5, "k": GOUD})
	return v

## De glazen vitrine voor de luxe winkel, 24 lang (x) en 8 diep: een paarse voet,
## een gouden rand, een glazen bovenkant, en daar zet het spel de sieraden op.
static func vitrine(_p := {}) -> Array:
	var v: Array = []
	ArtVorm.bx(v, -12, 0, -4, 24, VITRINE_TOP - 3, 8, PAARS)
	ArtVorm.verf(v, -12, 11, 0, 0, -4, 3, PAARS_D)
	ArtVorm.bx(v, -12, VITRINE_TOP - 3, -4, 24, 1, 8, GOUD)
	ArtVorm.bx(v, -12, VITRINE_TOP - 2, -4, 24, 2, 8, GLAS)
	ArtVorm.verf(v, -12, 11, VITRINE_TOP - 1, VITRINE_TOP - 1, -4, 3, GLAS_L)
	# gouden hoekjes
	for hx in [-12, 11]:
		for hz in [-4, 3]:
			ArtVorm.bx(v, hx, VITRINE_TOP - 2, hz, 1, 2, 1, GOUD_D)
	return v

# --------------------------------------------------------------- de paskamer

## De spiegel van de paskamer, tegen de wand z = 0: een ovale spiegel van 14
## breed en 26 hoog in een gouden lijst, op een voet, met een roze gordijntje
## ernaast.  Hier kiest een dier wat het aantrekt.
static func spiegel(_p := {}) -> Array:
	var v: Array = []
	ArtVorm.bx(v, -8, 0, 0, 16, 2, 4, HOUT_D)
	for x in range(-8, 8):
		for y in range(2, 32):
			var dx := (float(x) + 0.5) / 8.0
			var dy := (float(y) - 17.0) / 15.0
			var d := dx * dx + dy * dy
			if d > 1.0:
				continue
			var kl := GOUD if d > 0.72 else (SPIEGEL_L if (x + y) % 9 == 0 or x - y == -20 else SPIEGEL)
			v.append({"x": x, "y": y, "z": 0, "k": kl})
			if d > 0.72:
				v.append({"x": x, "y": y, "z": 1, "k": GOUD_D})
	# het gordijn rechts ervan, in plooien
	for x in range(10, 17):
		var plooi := GORDIJN if x % 2 == 0 else GORDIJN_D
		ArtVorm.bx(v, x, 0, 0, 1, 30, 2, plooi)
	ArtVorm.bx(v, 9, 30, 0, 9, 1, 3, GOUD)
	return v

# ------------------------------------------------------------ de aankleding

## Een straatlantaarn op de galerij: een donkere paal, een vierkante lamp met
## een warm licht erin en een krulletje.
static func lantaarn(_p := {}) -> Array:
	var v: Array = []
	ArtVorm.bx(v, -2, 0, -2, 4, 2, 4, LANTAARN)
	ArtVorm.bx(v, -1, 2, -1, 2, 30, 2, LANTAARN)
	ArtVorm.bx(v, -3, 32, -3, 6, 1, 6, LANTAARN)
	ArtVorm.bx(v, -2, 33, -2, 4, 5, 4, LICHT)
	ArtVorm.verf(v, -2, 1, 33, 37, -2, -2, LANTAARN)
	ArtVorm.verf(v, -2, -2, 33, 37, -2, 1, LANTAARN)
	ArtVorm.bx(v, -3, 38, -3, 6, 1, 6, LANTAARN)
	ArtVorm.bx(v, -1, 39, -1, 2, 2, 2, LANTAARN)
	return v

## Een bordje naast een deur, tegen de wand z = 0: een wit bord met een gouden
## rand en een roze boodschappentas erop — de deur van de receptie naar de
## winkelstraat laat zo zien waar hij heen gaat (eigenaar, 2026-09-23: "elke
## overgang laat zien waar hij heen gaat").
static func winkelbord(_p := {}) -> Array:
	var v: Array = []
	ArtVorm.bx(v, -6, 0, 0, 12, 10, 1, GOUD)
	ArtVorm.bx(v, -5, 1, 1, 10, 8, 1, PAPIER)
	# de tas: een roze blok met twee hengsels
	ArtVorm.bx(v, -3, 2, 2, 6, 5, 1, TAS[0])
	ArtVorm.bx(v, -2, 7, 2, 1, 1, 1, STREEP_D["hoeden"])
	ArtVorm.bx(v, 1, 7, 2, 1, 1, 1, STREEP_D["hoeden"])
	ArtVorm.bx(v, -2, 8, 2, 4, 1, 1, STREEP_D["hoeden"])
	return v

## Een stapeltje boodschappentassen op de vloer: drie tassen in de kraamkleuren.
static func tassen(_p := {}) -> Array:
	var v: Array = []
	var plek := [[-4, 0], [2, -3], [1, 3]]
	for i in 3:
		var tx: int = plek[i][0]
		var tz: int = plek[i][1]
		ArtVorm.bx(v, tx, 0, tz, 5, 7, 3, TAS[i])
		ArtVorm.bx(v, tx + 1, 7, tz + 1, 1, 2, 1, PAPIER)
		ArtVorm.bx(v, tx + 3, 7, tz + 1, 1, 2, 1, PAPIER)
		ArtVorm.bx(v, tx + 1, 9, tz + 1, 3, 1, 1, PAPIER)
	return v

## Een lange bloembak met bloemetjes, voor de sfeer van een winkelstraat.
static func bloembak(_p := {}) -> Array:
	var v: Array = []
	ArtVorm.bx(v, -9, 0, -3, 18, 5, 6, POT)
	ArtVorm.verf(v, -9, 8, 4, 4, -3, 2, Color("#E8A283"))
	for x in [-7, -3, 1, 5]:
		ArtVorm.ell(v, x, 6.5, 0.0, 2.2, 1.8, 2.2, BLAD_A, {"e": 2.2, "ymin": 5})
		ArtVorm.bx(v, x, 8, 0, 1, 1, 1, TAS[((x + 7) >> 2) % 3])
	return v

## Het fotohokje (eigenaar, 2026-10-01: "bij de winkel ook graag een fotohokje"),
## het vijfde in de rij langs de achterwand, rechts naast de souvenirkraam:
## 18 breed (x) en 16 diep (z), met zijn rug tegen de wand, het anker midden
## onder de voet.  Links het hokje zelf, open naar de straat (+z): een donker
## binnenste met een bankje, het gordijn opzij geschoven.  Rechts de automaat,
## op zijn voorkant een schermpje, de gleuf voor het geld en het luikje waar de
## foto uit komt (er steekt er al een uit).  Op de zijkant een fotostrook met
## drie fotootjes, en bovenop een gouden bord met een fototoestel: zo zie je
## zonder te lezen wat dit is.
static func fotohokje(_p := {}) -> Array:
	var v: Array = []
	# de voet, donker, onder het hele hokje
	ArtVorm.bx(v, -9, 0, -8, 18, 2, 16, HOKJE_D)
	# de achterwand, de linkerwand en de automaat (rechts, massief)
	ArtVorm.bx(v, -9, 2, -8, 18, 30, 2, HOKJE)
	ArtVorm.bx(v, -9, 2, -6, 2, 30, 14, HOKJE)
	ArtVorm.bx(v, 2, 2, -6, 7, 30, 14, HOKJE)
	# boven de opening dicht
	ArtVorm.bx(v, -7, 26, -6, 9, 6, 14, HOKJE)
	# binnen donker: de achterwand en de binnenkant van de linkerwand
	ArtVorm.verf(v, -7, 1, 2, 25, -7, -7, HOKJE_BINNEN)
	ArtVorm.verf(v, -8, -8, 2, 25, -6, 6, HOKJE_BINNEN)
	# het bankje achterin, met een kussen
	ArtVorm.bx(v, -7, 2, -6, 9, 6, 5, ArtDecor.HOUT)
	ArtVorm.bx(v, -7, 8, -6, 9, 1, 5, KUSSEN)
	# de gordijnroede en het gordijn, opzij geschoven naar links, met plooien
	ArtVorm.bx(v, -7, 25, 7, 9, 1, 1, GOUD)
	ArtVorm.bx(v, -7, 4, 7, 3, 21, 1, HOKJE_GORDIJN)
	ArtVorm.verf(v, -6, -6, 4, 24, 7, 7, HOKJE_GORDIJN_D)
	# een crèmekleurige band rondom, en het dak met een randje
	ArtVorm.verf(v, -9, 8, 28, 29, -8, 7, LUIFEL_WIT)
	ArtVorm.bx(v, -10, 32, -9, 20, 1, 17, HOKJE_D)
	# de automaat: het schermpje met een streepje licht
	ArtVorm.verf(v, 3, 7, 17, 22, 7, 7, SCHERM)
	ArtVorm.verf(v, 4, 4, 20, 21, 7, 7, LUIFEL_WIT)
	# de gleuf voor het geld, in een gouden plaatje
	ArtVorm.verf(v, 3, 6, 10, 14, 7, 7, GOUD)
	ArtVorm.verf(v, 4, 5, 11, 13, 7, 7, TOESTEL)
	# het luikje van de foto, met een foto die er half uit steekt
	ArtVorm.verf(v, 3, 7, 5, 6, 7, 7, TOESTEL)
	ArtVorm.bx(v, 4, 2, 8, 3, 4, 1, PAPIER)
	ArtVorm.bx(v, 5, 4, 8, 1, 1, 1, CADEAU)
	# de fotostrook op de zijkant: drie fotootjes onder elkaar
	ArtVorm.verf(v, 8, 8, 6, 26, -4, 2, PAPIER)
	ArtVorm.verf(v, 8, 8, 20, 24, -3, 1, SCHERM)
	ArtVorm.verf(v, 8, 8, 14, 18, -3, 1, CADEAU)
	ArtVorm.verf(v, 8, 8, 8, 12, -3, 1, STREEP["sjaals"])
	# het bord op het dak: een gouden lijst met een fototoestel
	ArtVorm.bx(v, -8, 33, -2, 16, 11, 1, GOUD)
	ArtVorm.bx(v, -7, 34, -1, 14, 9, 1, PAPIER)
	ArtVorm.bx(v, -4, 35, 0, 8, 5, 1, TOESTEL)
	ArtVorm.bx(v, -3, 40, 0, 3, 1, 1, TOESTEL)
	ArtVorm.bx(v, 2, 40, 0, 2, 1, 1, LICHT)
	ArtVorm.bx(v, -1, 36, 1, 3, 3, 1, SCHERM)
	return v

# --------------------------------------------------------------- de koopwaar

## Verschuif een stuk voxels.
static func _zet(v: Array, stuk: Array, dx: int, dy: int, dz: int) -> void:
	for q in stuk:
		v.append({"x": int(q["x"]) + dx, "y": int(q["y"]) + dy, "z": int(q["z"]) + dz, "k": q["k"]})

## Een hoed zoals het dier hem draagt, op een houten hoofdje (met de voet erbij
## of niet), het anker midden onder de voet.  Het hoofdje staat op z = 7.5
## zoals de kop van een dier, dus de functies van `ArtGasten` passen erop.
static func _op_hoofdje(naam: String, voet := true) -> Array:
	var v: Array = []
	var basis := 0
	if voet:
		ArtVorm.bx(v, -2, 0, 6, 4, 1, 4, HOUT_D)
		ArtVorm.bx(v, -1, 1, 7, 2, 2, 2, HOUT_D)
		basis = 3
	ArtVorm.ell(v, 0.0, float(basis) + 2.4, 7.5, 2.8, 2.4, 2.8, HOUT_L, {"e": 2.4, "ymin": basis})
	var k := [0.0, float(basis) + 4.6, 2.9, 2.9]
	var y0 := basis + 3
	match naam:
		"hoedje":
			ArtGasten.hoedje(v, k, 0, 0.0)
		"pet":
			ArtGasten.pet(v, k, y0)
		"strohoed":
			ArtGasten.strohoed(v, k, y0)
		"strik":
			ArtGasten.strik(v, k, y0 + 1)
		"kroon":
			ArtGasten.kroon(v, k, y0 + 1)
		# the goods of 2026-10-07, drawn by the same functions as on the animal
		"feestmuts":
			ArtGasten.feestmuts(v, k, y0 + 1)
		"bloem":
			ArtGasten.bloem(v, k, y0 + 1)
		# the hats of 2026-12-28
		"cowboyhoed":
			ArtGasten.cowboyhoed(v, k, y0)
		"muts":
			ArtGasten.muts(v, k, y0)
		"bloemenkrans":
			ArtGasten.bloemenkrans(v, k, y0 + 1)
		# the two of 2026-12-31 (`waar`)
		"bouwhelm":
			ArtGasten.bouwhelm(v, k, y0 + 1)
		"handdoek":
			ArtGasten.handdoek(v, k, y0 + 1)
	for q in v:
		q["z"] = int(q["z"]) - 7
	return v

## Een kroontje los, op z = 0.
static func _kroon_los() -> Array:
	var v: Array = []
	ArtGasten.kroon(v, [0.0, 0.0, 2.9, 2.9], 0)
	for q in v:
		q["z"] = int(q["z"]) - 7
	return v

## Het uitstalmodel van één kledingstuk, het anker op de vloer (of de toonbank)
## onder het midden.  Klein: hooguit 8 breed, zoals op het dier.
static func waar(naam: String) -> Array:
	var v: Array = []
	match naam:
		"hoedje", "pet", "strohoed", "strik":
			return _op_hoofdje(naam)
		"kroon":
			ArtVorm.bx(v, -3, 0, -3, 7, 2, 7, KUSSEN)
			ArtVorm.bx(v, -3, 0, -3, 1, 1, 1, GOUD)
			_zet(v, _kroon_los(), 0, 2, 0)
		"sjaaltje", "streepsjaal":
			var kl := ArtGasten.SJAAL if naam == "sjaaltje" else ArtGasten.STREEP_KL
			ArtVorm.bx(v, -3, 0, -2, 7, 3, 5, kl)
			ArtVorm.bx(v, -3, 0, 3, 7, 1, 1, LUIFEL_WIT)
			if naam == "streepsjaal":
				ArtVorm.verf(v, -2, -2, 0, 2, -2, 3, LUIFEL_WIT)
				ArtVorm.verf(v, 1, 1, 0, 2, -2, 3, LUIFEL_WIT)
		"das":
			ArtVorm.bx(v, -1, 0, -4, 2, 1, 2, ArtGasten.DAS_KNOOP)
			ArtVorm.bx(v, -1, 0, -2, 2, 1, 6, ArtGasten.DAS_KL)
			ArtVorm.bx(v, -1, 0, 4, 2, 1, 1, ArtGasten.DAS_KNOOP)
		"parels":
			ArtVorm.bx(v, -4, 0, -4, 8, 1, 8, KUSSEN)
			for i in 10:
				var a := float(i) / 10.0 * TAU
				v.append({"x": int(round(cos(a) * 3.0)), "y": 1, "z": int(round(sin(a) * 3.0)),
					"k": ArtGasten.PAREL if i % 2 == 0 else GOUD})
		"gympjes", "laarsjes", "sokjes", "slofjes":
			var hoog := 4 if naam == "laarsjes" or naam == "sokjes" else 2
			for sz in [-3, 1]:
				ArtVorm.bx(v, -3, 0, sz, 6, 2, 2, HOUT_L)
				ArtVorm.bx(v, 1, 0, sz, 2, hoog, 2, HOUT_L)
				var n0 := v.size() - 2 * 6 * 2 - 2 * hoog * 2
				for i in range(n0, v.size()):
					var y := int(v[i]["y"])
					match naam:
						"gympjes":
							v[i]["k"] = PAPIER if y == 0 else ArtGasten.GYMP
						"laarsjes":
							v[i]["k"] = ArtGasten.LAARS_RAND if y == hoog - 1 else ArtGasten.LAARS
						"sokjes":
							v[i]["k"] = ArtGasten.SOK if y % 2 == 0 else PAPIER
						_:
							v[i]["k"] = ArtGasten.GOUD_D if y == 0 else ArtGasten.GOUD
		"zonnebril":
			ArtVorm.bx(v, -1, 0, -1, 2, 3, 2, HOUT_D)
			ArtVorm.bx(v, 0, 3, -4, 1, 3, 3, ArtGasten.MONTUUR)
			ArtVorm.bx(v, 0, 3, 1, 1, 3, 3, ArtGasten.MONTUUR)
			ArtVorm.verf(v, 0, 0, 3, 4, -3, -3, ArtGasten.GLAS)
			ArtVorm.verf(v, 0, 0, 3, 4, 2, 2, ArtGasten.GLAS)
			ArtVorm.bx(v, 0, 5, -1, 1, 1, 2, ArtGasten.MONTUUR)
		"bal":
			ArtVorm.ell(v, 0.0, 2.7, 0.0, 2.7, 2.7, 2.7, ArtGasten.BAL_KL, {"e": 2.2})
			for q in v:
				if int(q["y"]) == 3:
					q["k"] = ArtGasten.BAL_BAND
		# ---- the goods of 2026-10-07 (owner: "nog extra accessoires om te kopen
		# bij de kraampjes"): each one its neighbour's model in its own colours,
		# so what is on the counter is what the animal wears afterwards
		"feestmuts", "bloem", "cowboyhoed", "muts", "bloemenkrans":
			return _op_hoofdje(naam)
		# ---- the clothes of 2026-12-28 (owner: "extra dieren en kleren"): every
		# piece in its own cloth and pattern, so what lies on the counter is what
		# the animal wears afterwards
		"trui":
			# folded, the patterned band across it, a cuff of each sleeve in front
			ArtVorm.bx(v, -3, 0, -3, 7, 3, 6, ArtGasten.TRUI)
			ArtVorm.verf(v, -3, 3, 0, 2, -3, -3, ArtGasten.TRUI_RAND)
			ArtVorm.verf(v, 0, 0, 0, 2, -3, 2, ArtGasten.TRUI_RAND)
			for q in v:
				if absi(int(q["x"])) == 1 and (int(q["y"]) + int(q["z"])) % 2 == 0:
					q["k"] = ArtGasten.TRUI_RAND
			ArtVorm.bx(v, -3, 0, 3, 2, 2, 1, ArtGasten.TRUI_RAND)
			ArtVorm.bx(v, 2, 0, 3, 2, 2, 1, ArtGasten.TRUI_RAND)
		"pyjama":
			ArtVorm.bx(v, -3, 0, -3, 7, 3, 6, ArtGasten.PYJ)
			for q in v:
				if posmod(int(q["x"]), 3) == 1:
					q["k"] = ArtGasten.WIT
			ArtVorm.bx(v, -1, 3, -3, 3, 1, 2, ArtGasten.WIT)
		"jurkje", "regenjas", "cape":
			# standing on a little stand: wide at the hem, narrow at the neck
			ArtVorm.bx(v, 0, 0, 0, 1, 8, 1, HOUT_D)
			for y in range(1, 8):
				var half := 3.4 - float(y) * (0.3 if naam == "jurkje" else 0.12)
				if naam == "cape":
					half = 3.6 - float(y) * 0.3
				var diep := 0.5 if naam == "cape" else half * 0.7
				for x in range(-4, 5):
					for z in range(-4, 5):
						if absf(float(x)) > half or absf(float(z)) > diep:
							continue
						var kl := ArtGasten.JURK
						match naam:
							"jurkje":
								kl = ArtGasten.WIT if y == 1 or y == 7 else (ArtGasten.JURK_ROK if y < 4 else ArtGasten.JURK)
								if y >= 4 and y < 7 and posmod(x * 2 + y * 3 + z, 5) == 0:
									kl = ArtGasten.WIT
							"regenjas":
								kl = ArtGasten.REGENJAS_D if y == 1 or y == 7 else ArtGasten.REGENJAS
							"cape":
								kl = ArtGasten.CAPE_D if y == 1 else ArtGasten.CAPE
								if y == 7 and x == 0:
									kl = ArtGasten.GOUD
						v.append({"x": x, "y": y, "z": z, "k": kl})
			if naam == "regenjas":
				ArtVorm.bx(v, -1, 8, -2, 3, 1, 3, ArtGasten.REGENJAS_D)      # the hood
		"zwemband":
			for x in range(-4, 5):
				for z in range(-4, 5):
					var d := Vector2(float(x), float(z)).length()
					if d > 4.3 or d < 2.0:
						continue
					var deel := int(floor((atan2(float(z), float(x)) + PI) / (TAU / 8.0) + 0.5)) % 2
					for y in [0, 1]:
						v.append({"x": x, "y": y, "z": z,
							"k": ArtGasten.WIT if deel == 0 else ArtGasten.BAND_ROOD})
		"tuinbroek":
			# two legs, a seat, a bib and its two straps
			ArtVorm.bx(v, -3, 0, -1, 3, 3, 3, ArtGasten.DENIM)
			ArtVorm.bx(v, 1, 0, -1, 3, 3, 3, ArtGasten.DENIM)
			ArtVorm.verf(v, -3, 3, 0, 0, -1, 1, ArtGasten.DENIM_D)
			ArtVorm.bx(v, -3, 3, -1, 7, 2, 3, ArtGasten.DENIM)
			ArtVorm.bx(v, -2, 5, 1, 5, 2, 1, ArtGasten.DENIM)
			ArtVorm.bx(v, -2, 7, 1, 1, 2, 1, ArtGasten.DENIM_D)
			ArtVorm.bx(v, 2, 7, 1, 1, 2, 1, ArtGasten.DENIM_D)
			v.append({"x": -2, "y": 6, "z": 2, "k": ArtGasten.GOUD})
			v.append({"x": 2, "y": 6, "z": 2, "k": ArtGasten.GOUD})
		"schort":
			# hanging on a little stand: the checked bib and skirt, the band, the loop
			ArtVorm.bx(v, 0, 0, -1, 1, 9, 1, HOUT_D)
			for y in range(1, 8):
				var half := 3 if y < 5 else 2
				for x in range(-half, half + 1):
					v.append({"x": x, "y": y, "z": 0, "k": ArtGasten.SCHORT_BAND if y == 4
						else (ArtGasten.WIT if posmod(x + y, 2) == 0 else ArtGasten.SCHORT_B)})
			v.append({"x": -2, "y": 8, "z": 0, "k": ArtGasten.SCHORT_BAND})
			v.append({"x": 2, "y": 8, "z": 0, "k": ArtGasten.SCHORT_BAND})
		"rugzak":
			ArtVorm.bx(v, -2, 0, -2, 5, 6, 4, ArtGasten.RUGZAK)
			ArtVorm.verf(v, -2, 2, 5, 5, -2, 1, ArtGasten.RUGZAK_L)
			ArtVorm.bx(v, -1, 1, 2, 3, 2, 1, ArtGasten.RUGZAK_ZAK)
			ArtVorm.bx(v, -1, 6, -1, 3, 1, 1, ArtGasten.RUGZAK_D)      # the handle
		"vleugeltjes":
			# the two wings spread on a little stand
			ArtVorm.bx(v, 0, 0, 0, 1, 3, 1, HOUT_D)
			for kant in [-1, 1]:
				for i in range(-4, 5):
					for j in range(-4, 5):
						var d := pow(float(i) / 2.6, 2.0) + pow(float(j) / 3.4, 2.0)
						if d > 1.0:
							continue
						v.append({"x": kant * 3 + i, "y": 5 + j, "z": 0,
							"k": ArtGasten.VLEUGEL_L if d > 0.6 else (ArtGasten.VLEUGEL_STIP if d < 0.14
								else ArtGasten.VLEUGEL)})
		"rolschaatsen":
			# a pair on a little board, a boot on a row of wheels
			for sz in [-3, 1]:
				ArtVorm.bx(v, -3, 0, sz, 6, 1, 2, ArtGasten.ROL_WIEL)
				for q in v:
					if int(q["y"]) == 0 and posmod(int(q["x"]), 2) == 0:
						q["k"] = ArtGasten.WIT
				ArtVorm.bx(v, -3, 1, sz, 6, 1, 2, ArtGasten.ROL)
				ArtVorm.bx(v, 1, 2, sz, 2, 3, 2, ArtGasten.ROL)
		"knuffel":
			# the little bear sits on the counter
			ArtVorm.ell(v, 0.0, 2.3, 0.0, 2.3, 2.3, 2.3, ArtGasten.KNUFFEL, {"e": 2.2})
			ArtVorm.ell(v, 0.0, 6.0, 0.0, 2.0, 1.8, 2.0, ArtGasten.KNUFFEL, {"e": 2.2})
			for q in v:
				if int(q["y"]) == 4:
					q["k"] = ArtGasten.ROBIJN
			ArtVorm.bx(v, -2, 8, -1, 1, 1, 1, ArtGasten.KNUFFEL)
			ArtVorm.bx(v, 1, 8, -1, 1, 1, 1, ArtGasten.KNUFFEL)
			ArtVorm.bx(v, -1, 5, 2, 2, 1, 1, ArtGasten.KNUFFEL_L)
			ArtVorm.bx(v, -1, 1, 2, 2, 2, 1, ArtGasten.KNUFFEL_L)
		"tiara":
			# the crown's cushion, with the silver tiara on a gold band (the
			# band is what shows it on a white animal)
			ArtVorm.bx(v, -3, 0, -3, 7, 2, 7, KUSSEN)
			ArtVorm.bx(v, -3, 0, -3, 1, 1, 1, ArtGasten.ZILVER_D)
			var t: Array = []
			ArtGasten.kroon(t, [0.0, 0.0, 2.9, 2.9], 0, ArtGasten.TIARA_KL,
				ArtGasten.TIARA_BAND, ArtGasten.SAFFIER)
			for q in t:
				q["z"] = int(q["z"]) - 7
			_zet(v, t, 0, 2, 0)
		# ---- the adventure's own pieces (2026-12-28, `hotel/avontuur.gd`): no
		# stall sells them, but every piece of the wardrobe has its model
		"sterrenkroon":
			ArtVorm.bx(v, -3, 0, -3, 7, 2, 7, KUSSEN)
			var sk: Array = []
			ArtGasten.kroon(sk, [0.0, 0.0, 2.9, 2.9], 0, ArtGasten.STERKROON,
				ArtGasten.NACHTBAND, PAPIER)
			for q in sk:
				q["z"] = int(q["z"]) - 7
			_zet(v, sk, 0, 2, 0)
		"medaille":
			# on the pearls' cushion: the ribbon in a ring, the medal in its middle
			ArtVorm.bx(v, -4, 0, -4, 8, 1, 8, KUSSEN)
			for i in 10:
				var a := float(i) / 10.0 * TAU
				v.append({"x": int(round(cos(a) * 3.0)), "y": 1, "z": int(round(sin(a) * 3.0)),
					"k": ArtGasten.LINT if i % 2 == 0 else PAPIER})
			ArtVorm.bx(v, -1, 1, -1, 2, 1, 2, ArtGasten.GOUD)
			v.append({"x": 0, "y": 2, "z": 0, "k": ArtGasten.GOUD_D})
		"bandana":
			# folded like the scarves, blue with white dots
			ArtVorm.bx(v, -3, 0, -2, 7, 3, 5, ArtGasten.BANDANA)
			for q in v:
				if int(q["y"]) == 2 and (int(q["x"]) + int(q["z"])) % 3 == 0:
					q["k"] = LUIFEL_WIT
		"belletjes":
			# the pearls' cushion, a gold ring with red beads and three bells
			ArtVorm.bx(v, -4, 0, -4, 8, 1, 8, KUSSEN)
			for i in 10:
				var a := float(i) / 10.0 * TAU
				v.append({"x": int(round(cos(a) * 3.0)), "y": 1, "z": int(round(sin(a) * 3.0)),
					"k": ArtGasten.GOUD if i % 2 == 0 else ArtGasten.ROBIJN})
			for i in [0, 3, 7]:
				var a := float(i) / 10.0 * TAU
				v.append({"x": int(round(cos(a) * 3.0)), "y": 2, "z": int(round(sin(a) * 3.0)),
					"k": ArtGasten.GOUD_D})
		"regenlaarsjes", "pantoffels":
			# a pair on a little board, like the boots and the slippers
			var hoog := 4 if naam == "regenlaarsjes" else 2
			for sz in [-3, 1]:
				ArtVorm.bx(v, -3, 0, sz, 6, 2, 2, HOUT_L)
				ArtVorm.bx(v, 1, 0, sz, 2, hoog, 2, HOUT_L)
				var n0 := v.size() - 2 * 6 * 2 - 2 * hoog * 2
				for i in range(n0, v.size()):
					var y := int(v[i]["y"])
					if naam == "regenlaarsjes":
						v[i]["k"] = ArtGasten.REGEN_RAND if y == hoog - 1 else ArtGasten.REGEN
					else:
						v[i]["k"] = ArtGasten.PANTOFFEL if y == 0 else ArtGasten.PANTOFFEL_L
		"zwemvliezen":
			# two flat orange fins with a pocket for the foot at the back
			for sz in [-4, 1]:
				ArtVorm.bx(v, -4, 0, sz, 7, 1, 3, ArtGasten.ZWEMVLIES)
				ArtVorm.bx(v, 1, 1, sz, 2, 2, 3, ArtGasten.ZWEMVLIES.darkened(0.18))
		"sterrenbril":
			# the sunglasses' stand, a gold frame and light-blue glass
			ArtVorm.bx(v, -1, 0, -1, 2, 3, 2, HOUT_D)
			ArtVorm.bx(v, 0, 3, -4, 1, 3, 3, ArtGasten.GOUD)
			ArtVorm.bx(v, 0, 3, 1, 1, 3, 3, ArtGasten.GOUD)
			ArtVorm.verf(v, 0, 0, 3, 4, -3, -3, ArtGasten.STER_GLAS)
			ArtVorm.verf(v, 0, 0, 3, 4, 2, 2, ArtGasten.STER_GLAS)
			ArtVorm.bx(v, 0, 5, -1, 1, 1, 2, ArtGasten.GOUD)
		"pompoen", "goudbal":
			var kl := ArtGasten.POMPOEN if naam == "pompoen" else ArtGasten.GOUD
			var band := ArtGasten.POMPOEN_STEEL if naam == "pompoen" else ArtGasten.WIT
			ArtVorm.ell(v, 0.0, 2.7, 0.0, 2.7, 2.7, 2.7, kl, {"e": 2.2})
			for q in v:
				if int(q["y"]) == 3:
					q["k"] = band
			if naam == "pompoen":
				ArtVorm.bx(v, 0, 6, 0, 1, 1, 1, ArtGasten.POMPOEN_STEEL)    # the stalk
		# ---- the ten presents of 2026-12-31 (the ten new rooms): earned, never
		# sold, and each with its model all the same
		"bouwhelm", "handdoek":
			return _op_hoofdje(naam)
		"duikfles":
			for y in 9:
				var rr := 5 if y < 7 else 3
				for x in range(-2, 3):
					for z in range(-2, 3):
						if x * x + z * z <= rr:
							v.append({"x": x, "y": y, "z": z, "k": ArtGasten.FLES_D if y == 4
								else (ArtGasten.FLES_L if y > 6 else ArtGasten.FLES)})
			ArtVorm.bx(v, 0, 9, 0, 1, 1, 1, ArtGasten.FLES_D)
			ArtVorm.bx(v, -1, 10, -1, 3, 1, 3, ArtGasten.FLES_D)
		"koffertje":
			ArtVorm.bx(v, -4, 0, -1, 8, 6, 3, ArtGasten.KOFFER)
			for q in v:
				var hoek: bool = (int(q["x"]) == -4 or int(q["x"]) == 3) and (int(q["y"]) == 0 or int(q["y"]) == 5)
				if int(q["x"]) == -2 or int(q["x"]) == 1 or hoek:
					q["k"] = ArtGasten.KOFFER_L
			ArtVorm.bx(v, -1, 6, 0, 1, 2, 1, ArtGasten.KOFFER_D)
			ArtVorm.bx(v, 1, 6, 0, 1, 2, 1, ArtGasten.KOFFER_D)
			ArtVorm.bx(v, 0, 7, 0, 1, 1, 1, ArtGasten.KOFFER_D)
		"suikerspin":
			# in a little wooden block, so it stands
			ArtVorm.bx(v, -1, 0, -1, 3, 1, 3, HOUT_D)
			ArtVorm.bx(v, 0, 1, 0, 1, 4, 1, ArtGasten.SPIN_STOK)
			var n0 := v.size()
			ArtVorm.ell(v, 0.0, 5.0, 0.0, 1.9, 1.4, 1.9, ArtGasten.SPIN, {"e": 2.0})
			ArtVorm.ell(v, 0.0, 7.6, 0.0, 3.4, 2.3, 3.2, ArtGasten.SPIN, {"e": 2.2})
			for i in range(n0, v.size()):
				var q: Dictionary = v[i]
				if posmod(int(floor(int(q["x"]) / 2.0)) * 3 + int(q["y"]) * 5 + int(floor(int(q["z"]) / 2.0)) * 4, 7) == 0:
					q["k"] = ArtGasten.SPIN_L
		"clownskraag":
			# flat on a cushion, the hole for the neck in the middle
			ArtVorm.bx(v, -2, 0, -2, 5, 1, 5, KUSSEN)
			for x in range(-4, 5):
				for z in range(-4, 5):
					var hoek := atan2(float(z), float(x))
					var s := Vector2(float(x), float(z)).length()
					if s > 4.0 + 0.4 * cos(hoek * 8.0) or s < 1.5:
						continue
					v.append({"x": x, "y": 1, "z": z, "k": ArtGasten.KRAAG_A
						if posmod(int(floor(hoek / TAU * 8.0 + 0.5)), 2) == 0 else ArtGasten.KRAAG_B})
		"duikbril":
			# the sunglasses' stand, one wide window and the snorkel beside it
			ArtVorm.bx(v, -1, 0, -1, 2, 3, 2, HOUT_D)
			ArtVorm.bx(v, 0, 3, -3, 1, 4, 6, ArtGasten.BRIL)
			ArtVorm.verf(v, 0, 0, 4, 5, -2, 1, ArtGasten.BRIL_GLAS)
			ArtVorm.bx(v, 0, 3, 3, 1, 7, 1, ArtGasten.BRIL)
			ArtVorm.verf(v, 0, 0, 8, 9, 3, 3, ArtGasten.WIT)
		"zakhorloge":
			# standing on a cushion, the dial to the child
			ArtVorm.bx(v, -3, 0, -2, 7, 1, 4, KUSSEN)
			for c in ArtGasten.wijzerplaat():
				v.append({"x": int(c[0]), "y": 4 + int(c[1]), "z": 0, "k": c[2]})
		"skis":
			# a pair side by side on their tails, the tips curling forward
			ArtVorm.bx(v, -3, 0, -1, 7, 1, 3, HOUT_D)
			for x in [-2, 1]:
				ArtVorm.bx(v, x, 1, 0, 2, 11, 1, ArtGasten.SKI)
				ArtVorm.verf(v, x, x + 1, 7, 8, 0, 0, ArtGasten.SKI_L)
				ArtVorm.bx(v, x, 12, 1, 2, 1, 1, ArtGasten.SKI)
				ArtVorm.bx(v, x, 11, 1, 2, 1, 1, ArtGasten.SKI)
		"ruimtepak":
			# standing by itself: legs, a belt, the box and the neck ring
			ArtVorm.bx(v, -3, 0, -1, 3, 3, 3, ArtGasten.RUIMTE)
			ArtVorm.bx(v, 1, 0, -1, 3, 3, 3, ArtGasten.RUIMTE)
			ArtVorm.verf(v, -3, 3, 0, 0, -1, 1, ArtGasten.RUIMTE_O)
			ArtVorm.bx(v, -3, 3, -1, 7, 5, 3, ArtGasten.RUIMTE)
			ArtVorm.verf(v, -3, 3, 3, 3, -1, 1, ArtGasten.RUIMTE_O)
			ArtVorm.bx(v, -1, 5, 2, 3, 2, 1, ArtGasten.RUIMTE_P)
			ArtVorm.verf(v, -1, -1, 6, 6, 2, 2, ArtGasten.KNOP_A)
			ArtVorm.verf(v, 1, 1, 6, 6, 2, 2, ArtGasten.KNOP_B)
			ArtVorm.bx(v, -2, 8, -1, 5, 1, 3, ArtGasten.RUIMTE_O)
	return v

## Het cadeaudoosje van de luxe winkel: roze met een gouden lint en een strik.
static func cadeaudoos(_p := {}) -> Array:
	var v: Array = []
	ArtVorm.bx(v, -3, 0, -3, 6, 5, 6, Color("#F2A7B8"))
	ArtVorm.verf(v, -1, 0, 0, 4, -3, 2, GOUD)
	ArtVorm.verf(v, -3, 2, 0, 4, -1, 0, GOUD)
	ArtVorm.bx(v, -2, 5, -1, 2, 1, 2, GOUD)
	ArtVorm.bx(v, 0, 5, -1, 2, 1, 2, GOUD_D)
	return v

# --------------------------------------------------------------------- register

## `naam -> Callable(params) -> Array` of voxels {x, y, z, k}.
static func tabel() -> Dictionary:
	var t := {
		"hoedenkraam": func(_p := {}): return kraam("hoeden"),
		"sjaalkraam": func(_p := {}): return kraam("sjaals"),
		"schoenenkraam": func(_p := {}): return kraam("schoenen"),
		"souvenirkraam": func(_p := {}): return kraam("souvenirs"),
		"luxepui": Callable(ArtDecorWinkels, "luxepui"),
		"luxepuiz": func(_p := {}): return ArtVorm.draai(luxepui()),
		"vitrine": Callable(ArtDecorWinkels, "vitrine"),
		"vitrinez": func(_p := {}): return ArtVorm.draai(vitrine()),
		"spiegel": Callable(ArtDecorWinkels, "spiegel"),
		"spiegelz": func(_p := {}): return ArtVorm.draai(spiegel()),
		"lantaarn": Callable(ArtDecorWinkels, "lantaarn"),
		"winkelbord": Callable(ArtDecorWinkels, "winkelbord"),
		"winkelbordz": func(_p := {}): return ArtVorm.draai(winkelbord()),
		"tassen": Callable(ArtDecorWinkels, "tassen"),
		"bloembak": Callable(ArtDecorWinkels, "bloembak"),
		"cadeaudoos": Callable(ArtDecorWinkels, "cadeaudoos"),
		"fotohokje": Callable(ArtDecorWinkels, "fotohokje"),
	}
	for naam in ArtGasten.KLEDING:
		t["waar_" + str(naam)] = _waar_fn(str(naam))
	return t

static func _waar_fn(naam: String) -> Callable:
	return func(_p := {}): return waar(naam)
