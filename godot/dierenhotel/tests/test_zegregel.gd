extends Proef
## `core/zegregel.gd` (`Zegregel`): wat EEN uiting, zoals het oor haar verstond,
## betekent voor een vraag waarvan het antwoord bekend is.  De regel is gebouwd
## op een meting van het oor (tools/oor_meet.mjs en tools/oor_keur.gd, 3 144
## uitingen van kunstmatige stemmen; AGENTS.md "Zeggen"):
##   - het heeft het getal in 84–91 % goed en leest in 5–10 % een ANDER getal:
##     één keer een ander getal horen mag dus nooit een misser zijn;
##   - 70 % van zijn verkeerde lezingen heeft een zekerheid onder de 0,95, tegen
##     13 % van de goede;
##   - driekwart van de verkeerde lezingen deelt een cijfer met wat er gezegd is
##     of is er een stuk van; omgekeerde cijfers (24 voor 42) kwamen niet voor;
##   - twee keer hetzelfde andere getal horen gebeurt bij 2 % van de vragen; met
##     alle vier de voorwaarden wordt een goed antwoord dat twee keer gezegd is in
##     0,1 % een misser (6 van 6 288 paren bij heldere stemmen, 0 van 1 048 bij
##     stemmen met een accent) — de grens was 2 %.
## Hier staat de regel zelf vast; de meting herhalen kan met tools/oor_keur.gd.

## One utterance as the real ear reports it: number words, a confidence, and
## optionally its first impression and "there was something else too".
func _oor(tekst: String, zeker := 1.0, voor := "", onbekend := false) -> Dictionary:
	var alt: Array = [{"tekst": tekst, "zeker": zeker}]
	if not voor.is_empty():
		alt.append({"tekst": voor, "zeker": 0.0})
	return {"soort": "tekst", "alternatieven": alt, "onbekend": onbekend}

func _soort(uit: Dictionary, antwoord: int, vorige := -1) -> String:
	return str(Zegregel.beoordeel(uit, antwoord, vorige)["soort"])

func test_het_antwoord_een_keer_horen_is_goed() -> void:
	for geval in [["tweeënveertig", 42], ["zevenentwintig", 27], ["zeven en twintig", 27],
			["driehonderd tweeënveertig", 342], ["honderd", 100], ["nul", 0], ["één", 1],
			["iets zeven", 7], ["zeven iets", 7], ["dertienhonderd vijftig", 1350], ["duizend", 1000]]:
		gelijk(_soort(_oor(str(geval[0])), int(geval[1])), "goed", '"%s" is %d' % geval)
	# whatever its confidence: the answer heard is the answer
	gelijk(_soort(_oor("tweeënveertig", 0.2), 42), "goed", "ook als het oor er niet zeker van is")
	gelijk(_soort(_oor("tweeënveertig", 0.2, "", true), 42), "goed", "ook met iets erbij")
	gelijk(int(Zegregel.beoordeel(_oor("tweeënveertig"), 42)["getal"]), 42, "met het getal erbij")

## The heart of it: another number, heard once, is NEVER a miss — the ear reads
## another number in 8–14 % of the utterances.
func test_een_ander_getal_een_keer_is_nooit_een_misser() -> void:
	for ander in ["dertien", "eenenzestig", "negentig", "vijf", "honderd", "achtentachtig"]:
		var u := Zegregel.beoordeel(_oor(ander, 1.0), 42)
		gelijk(str(u["soort"]), "hoorde", '"%s" voor 42, één keer: gehoord, geen misser' % ander)
		waar(int(u["getal"]) != 42 and int(u["getal"]) >= 0, "met het getal dat het hoorde")

func test_twee_keer_hetzelfde_andere_getal_zeker_is_een_misser() -> void:
	var een := Zegregel.beoordeel(_oor("dertien", 0.97), 42)
	gelijk(str(een["soort"]), "hoorde", "de eerste keer: gehoord")
	waar(bool(een["telt"]), "en het telt: nog een keer en het is een misser")
	var twee := Zegregel.beoordeel(_oor("dertien", 0.99), 42, int(een["getal"]))
	gelijk(str(twee["soort"]), "mis", "de tweede keer hetzelfde, weer zeker: een misser")
	gelijk(int(twee["getal"]), 13, "van 13")
	# another number the second time: not the same thing twice
	gelijk(_soort(_oor("eenenzestig", 0.99), 42, 13), "hoorde", "13 en dan 61: geen misser")
	# the answer the second time is simply right
	gelijk(_soort(_oor("tweeënveertig", 0.5), 42, 13), "goed", "13 en dan 42: goed")

## Under `ZEKER` the ear is not sure: such a hearing never counts, first or second.
func test_een_onzeker_oor_telt_niet() -> void:
	waar(Zegregel.ZEKER > 0.9 and Zegregel.ZEKER < 1.0, "de grens ligt hoog (%s)" % Zegregel.ZEKER)
	var u := Zegregel.beoordeel(_oor("dertien", Zegregel.ZEKER - 0.01), 42)
	gelijk(str(u["soort"]), "hoorde", "net onder de grens: gehoord")
	waar(not bool(u["telt"]), "maar het telt niet")
	gelijk(_soort(_oor("dertien", Zegregel.ZEKER - 0.01), 42, 13), "hoorde", "ook de tweede keer onzeker: geen misser")
	gelijk(_soort(_oor("dertien", Zegregel.ZEKER), 42, 13), "mis", "op de grens is het zeker")
	# something else was said too, or the first impression was another number
	waar(not bool(Zegregel.beoordeel(_oor("dertien iets", 1.0, "", true), 42)["telt"]), "met iets erbij telt het niet")
	gelijk(_soort(_oor("dertien iets", 1.0, "", true), 42, 13), "hoorde", "en is het ook de tweede keer geen misser")
	waar(not bool(Zegregel.beoordeel(_oor("dertien", 1.0, "negentien"), 42)["telt"]), "een andere eerste indruk: niet zeker")
	waar(bool(Zegregel.beoordeel(_oor("dertien", 1.0, "dertien iets"), 42)["telt"]), "dezelfde eerste indruk spreekt niet tegen")

## A number that looks like the answer is never a miss, however often and
## however sure: that is how this ear errs.
func test_wat_op_het_antwoord_lijkt_is_nooit_een_misser() -> void:
	for paar in [[37, "zesendertig"], [36, "zevenendertig"], [65, "vijfenvijftig"], [27, "zeven"], [27, "twintig"],
			[342, "tweeënveertig"], [342, "driehonderd"], [380, "driehonderd acht"], [17, "zeventig"], [70, "zeventien"],
			[14, "vier"], [4, "veertien"], [70, "zeven"], [101, "honderd"], [250, "honderd vijftig"]]:
		var u := Zegregel.beoordeel(_oor(str(paar[1]), 1.0), int(paar[0]))
		gelijk(str(u["soort"]), "hoorde", '"%s" voor %d: gehoord' % [paar[1], paar[0]])
		waar(not bool(u["telt"]), '"%s" lijkt op %d: het telt niet' % [paar[1], paar[0]])
		gelijk(_soort(_oor(str(paar[1]), 1.0), int(paar[0]), int(u["getal"])), "hoorde",
			'"%s" voor %d, twee keer: nog steeds geen misser' % [paar[1], paar[0]])

func test_lijkt_op() -> void:
	for p in [[36, 37], [65, 55], [27, 7], [27, 20], [342, 42], [342, 300], [342, 3], [380, 308], [199, 99],
			[17, 70], [13, 30], [14, 4], [70, 7], [40, 4], [250, 150], [10, 20]]:
		waar(Zegregel.lijkt_op(int(p[0]), int(p[1])), "%d lijkt op %d" % p)
		waar(Zegregel.lijkt_op(int(p[1]), int(p[0])), "en andersom: %d op %d" % [p[1], p[0]])
	# digits turned round is what children do, not what this ear does
	for p in [[42, 24], [72, 27], [42, 13], [42, 61], [42, 88], [7, 3], [5, 9], [56, 24], [100, 7], [342, 517], [8, 2]]:
		waar(not Zegregel.lijkt_op(int(p[0]), int(p[1])), "%d lijkt niet op %d" % p)
		waar(not Zegregel.lijkt_op(int(p[1]), int(p[0])), "en andersom niet")
	waar(not Zegregel.lijkt_op(42, 42), "een getal lijkt niet op zichzelf (dat is goed)")
	waar(not Zegregel.lijkt_op(-1, 42), "geen getal lijkt nergens op")

## 24 where 42 is asked: digits turned round, a real mistake — a miss, after two hearings.
func test_omgekeerd_is_een_echte_fout() -> void:
	var een := Zegregel.beoordeel(_oor("vierentwintig", 1.0), 42)
	gelijk(str(een["soort"]), "hoorde", "één keer: gehoord")
	waar(bool(een["telt"]), "het telt")
	gelijk(_soort(_oor("vierentwintig", 1.0), 42, 24), "mis", "twee keer: 24 is geen 42")

## Two numbers in one utterance are never an answer — and never a miss.
func test_twee_getallen_zijn_geen_antwoord() -> void:
	# "negenenveertig gedeeld door zeven" comes out of this ear as number words only
	gelijk(_soort(_oor("negenenveertig zeven"), 7), "onleesbaar", "de som hardop is niet het antwoord 7")
	gelijk(_soort(_oor("negenenveertig iets zeven", 1.0, "", true), 7), "onleesbaar", "ook met iets ertussen")
	gelijk(_soort(_oor("zes zeven"), 42), "onleesbaar", "zes keer zeven: geen 42, geen misser")
	gelijk(_soort(_oor("zes zeven"), 42, 7), "onleesbaar", "ook niet de tweede keer")
	gelijk(_soort(_oor("zevenenzeventig zes"), 77), "onleesbaar", "een getal en een los woord erachter: nog eens")
	# a recogniser that writes whole sentences may say the sum WITH its answer
	gelijk(_soort({"soort": "tekst", "alternatieven": [{"tekst": "6 keer 7 is 42", "zeker": 0.9}]}, 42), "goed",
		"de hele som met het antwoord is goed")
	gelijk(_soort({"soort": "tekst", "alternatieven": [{"tekst": "49 gedeeld door 7 is 8", "zeker": 0.99}]}, 7),
		"onleesbaar", "met een ander antwoord erachter: geen misser uit een zin met drie getallen")

func test_stilte_onzin_en_fouten() -> void:
	gelijk(_soort({"soort": "stil"}, 42), "onleesbaar", "stilte")
	gelijk(_soort({}, 42), "onleesbaar", "niets")
	gelijk(_soort({"soort": "tekst", "alternatieven": []}, 42), "onleesbaar", "een lege zin")
	gelijk(_soort(_oor("iets"), 42), "onleesbaar", "alleen iets anders")
	gelijk(_soort(_oor("een iets", 1.0, "", true), 42), "hoorde", "een en iets: het oor hoorde een 1")
	for code in Zegregel.TIJDELIJK:
		gelijk(_soort({"soort": "fout", "code": code}, 42), "onleesbaar", "%s gaat voorbij: niet verstaan" % code)
	for code in ["not-allowed", "audio-capture", "geen-api", "laden", "herkenner"]:
		var u := Zegregel.beoordeel({"soort": "fout", "code": code}, 42)
		gelijk(str(u["soort"]), "fout", "%s blijft" % code)
		gelijk(str(u["code"]), code, "met zijn code")

## A pretended ear that vouches for what it heard (`stellig`): one hearing is
## enough.  The real ear never says so.
func test_een_oor_dat_ervoor_instaat() -> void:
	var u := {"soort": "tekst", "alternatieven": [{"tekst": "vierentwintig", "zeker": 1.0}, {"tekst": "24", "zeker": 0.0}],
		"stellig": true}
	gelijk(_soort(u, 42), "mis", "stellig: 24 is meteen een misser")
	u["onbekend"] = true
	gelijk(_soort(u, 42), "hoorde", "maar niet met iets erbij")
	gelijk(_soort({"soort": "tekst", "alternatieven": [{"tekst": "42", "zeker": 1.0}], "stellig": true}, 42), "goed",
		"en het antwoord is goed")
	gelijk(_soort({"soort": "tekst", "alternatieven": [{"tekst": "ik weet het niet", "zeker": 1.0}], "stellig": true}, 42),
		"onleesbaar", "geen getal is geen misser")

## One line of tools/oor_meet.mjs as an outcome (tools/oor_keur.gd).
func test_van_oor() -> void:
	gelijk(str(Zegregel.van_oor({"tekst": "", "voor": ""})), str({"soort": "stil"}), "niets is stilte")
	var u := Zegregel.van_oor({"tekst": "dertien", "voor": "dertig", "zeker": 0.97, "onbekend": false})
	gelijk(str(u["soort"]), "tekst", "een zin")
	gelijk((u["alternatieven"] as Array).size(), 2, "met de eerste indruk")
	gelijk(float(u["alternatieven"][0]["zeker"]), 0.97, "en de zekerheid")
	gelijk(_soort(u, 42), "hoorde", "13 na 30: niet zeker")
	gelijk((Zegregel.van_oor({"tekst": "dertien", "voor": "dertien", "zeker": 1.0})["alternatieven"] as Array).size(), 1,
		"dezelfde eerste indruk komt niet twee keer mee")
