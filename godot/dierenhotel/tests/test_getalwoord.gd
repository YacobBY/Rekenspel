extends Proef
## `core/getalwoord.gd`: welk getal bedoelt een kind dat een getal ZEGT, zoals
## een spraakherkenner het opschrijft?  De woorden hier komen van een eigen
## schrijver (`_woord`), los van de lezer: elk getal van 0 tot 1000 in de
## gangbare schrijfwijzen moet teruggelezen worden, plus een tabel van wat een
## herkenner er in het echt van maakt.

const EEN := ["nul", "een", "twee", "drie", "vier", "vijf", "zes", "zeven", "acht", "negen",
	"tien", "elf", "twaalf", "dertien", "veertien", "vijftien", "zestien", "zeventien",
	"achttien", "negentien"]
const TIEN := ["", "", "twintig", "dertig", "veertig", "vijftig", "zestig", "zeventig",
	"tachtig", "negentig"]

## Under a hundred.  `los`: "zeven en twintig"; else aan elkaar, met `trema`
## zoals het hoort ("tweeëntwintig", "drieëndertig").
func _onder100(n: int, los: bool, trema: bool) -> String:
	if n < 20:
		return EEN[n]
	var e := n % 10
	var t: String = TIEN[n / 10]
	if e == 0:
		return t
	if los:
		return "%s en %s" % [EEN[e], t]
	return EEN[e] + ("ën" if trema and (e == 2 or e == 3) else "en") + t

## 0..9999 in woorden.  `los`: elk deel een eigen woord ("honderd vijf en
## dertig"); else zoals het geschreven wordt ("honderdvijfendertig", na
## "duizend" een spatie).
func _woord(n: int, los := false, trema := true) -> String:
	if n == 0:
		return "nul"
	var d := n / 1000
	var h := (n / 100) % 10
	var r := n % 100
	var delen: Array[String] = []
	if d > 0:
		delen.append(("" if d == 1 else EEN[d] + (" " if los else "")) + "duizend")
	var staart := ""
	if h > 0:
		staart = ("" if h == 1 else EEN[h] + (" " if los else "")) + "honderd"
	if r > 0:
		staart += (" " if los and not staart.is_empty() else "") + _onder100(r, los, trema)
	if not staart.is_empty():
		delen.append(staart)
	return " ".join(delen)

## 1100..9900 as children and grown-ups say it: "dertienhonderd vijftig".
func _honderdtallen(n: int, los := false) -> String:
	var h := n / 100
	var r := n % 100
	var uit := _onder100(h, los, true) + (" " if los else "") + "honderd"
	if r > 0:
		uit += " " + _onder100(r, los, true)
	return uit

func _lees(tekst: String, verwacht: int) -> void:
	gelijk(Getalwoord.lees(tekst), verwacht, '"%s"' % tekst)

func test_de_schrijver_zelf() -> void:
	gelijk(_woord(27), "zevenentwintig", "27")
	gelijk(_woord(42), "tweeënveertig", "42")
	gelijk(_woord(42, true), "twee en veertig", "42 los")
	gelijk(_woord(135), "honderdvijfendertig", "135")
	gelijk(_woord(135, true), "honderd vijf en dertig", "135 los")
	gelijk(_woord(306, true), "drie honderd zes", "306 los")
	gelijk(_woord(1350), "duizend driehonderdvijftig", "1350")
	gelijk(_woord(2008), "tweeduizend acht", "2008")
	gelijk(_honderdtallen(1350), "dertienhonderd vijftig", "1350 in honderdtallen")

func test_elk_getal_tot_duizend_in_woorden() -> void:
	var mis: Array[String] = []
	for n in 1001:
		for tekst in [_woord(n), _woord(n, true), _woord(n, false, false),
				_woord(n).capitalize() + ".", _woord(n, true).to_upper()]:
			var kreeg := Getalwoord.lees(tekst)
			var alle := Getalwoord.alle(tekst)
			if kreeg != n or alle.size() != 1 or alle[0] != n:
				mis.append('"%s" -> %d %s (moet %d)' % [tekst, kreeg, str(alle), n])
	waar(mis.is_empty(), "0..1000 in vijf schrijfwijzen, fout: %s" % ", ".join(mis.slice(0, 8)))

func test_elk_getal_tot_duizend_in_cijfers() -> void:
	var mis := 0
	for n in 1001:
		for tekst in [str(n), " %d " % n, "%d." % n, "%d koekjes" % n, "het is %d" % n]:
			if Getalwoord.lees(tekst) != n:
				mis += 1
	gelijk(mis, 0, "0..1000 in cijfers")

func test_tot_9999() -> void:
	var mis: Array[String] = []
	var n := 1001
	while n <= 9999:
		var vormen: Array[String] = [_woord(n), _woord(n, true), _woord(n, false, false), str(n),
			"%d.%03d" % [n / 1000, n % 1000], "%d %03d" % [n / 1000, n % 1000]]
		if (n / 100) % 10 != 0:
			vormen.append(_honderdtallen(n))
			vormen.append(_honderdtallen(n, true))
		for tekst in vormen:
			if Getalwoord.lees(tekst) != n:
				mis.append('"%s" -> %d (moet %d)' % [tekst, Getalwoord.lees(tekst), n])
		n += 7
	waar(mis.is_empty(), "1001..9999, fout: %s" % ", ".join(mis.slice(0, 8)))
	_lees("duizend", 1000)
	_lees("eenduizend", 1000)
	_lees("duizend driehonderd vijftig", 1350)
	_lees("dertienhonderd vijftig", 1350)
	_lees("dertienhonderdvijftig", 1350)
	_lees("1.350", 1350)
	_lees("1 350", 1350)
	_lees("negenduizend negenhonderd negenennegentig", 9999)

## "Honderd en vijf", "duizend en een": the "en" some people put after a round
## hundred or thousand.
func test_honderd_en() -> void:
	for n in 1001:
		if n > 100 and n % 100 != 0:
			var tekst := _woord(n - n % 100) + " en " + _onder100(n % 100, false, true)
			if Getalwoord.lees(tekst) != n:
				fout('"%s" -> %d (moet %d)' % [tekst, Getalwoord.lees(tekst), n])
				return
	_lees("duizend en een", 1001)
	_lees("honderd en", 100)

## Words and digits through each other, as a recogniser writes half of it.
func test_gemengd() -> void:
	_lees("7 en 20", 27)
	_lees("zeven en 20", 27)
	_lees("100 5", 105)
	_lees("100 35", 135)
	_lees("100 vijfendertig", 135)
	_lees("honderd 35", 135)
	_lees("1000 300 50", 1350)
	_lees("13 honderd 50", 1350)
	_lees("3 honderd 6", 306)
	_lees("2 duizend 5 honderd", 2500)
	_lees("vijf-en-twintig", 25)
	_lees("Zeven-en-twintig", 27)
	_lees("007", 7)

## What stands around the number does not matter.
func test_wat_eromheen_staat() -> void:
	for regel in [
		["Zevenentwintig.", 27], ["zevenentwintig!", 27], ["27?", 27], ["eh 27", 27],
		["uhm, zevenentwintig", 27], ["het is 27", 27], ["Het is zevenentwintig.", 27],
		["27 koekjes", 27], ["zevenentwintig koekjes", 27], ["ik denk 27", 27],
		["27 denk ik", 27], ["ja 27", 27], ["nee 27", 27], ["dat is 27 toch", 27],
		["5 euro", 5], ["€5", 5], ["€ 5,00", 5], ["€ 27,-", 27], ["vijf euro", 5],
		["27e", 27], ["antwoord: 27", 27], ["  27  ", 27], ["TWEE EN VEERTIG", 42],
		["Twee en veertig", 42], ["tweeënveertig", 42], ["tweeenveertig", 42],
		["één", 1], ["Één", 1], ["een", 1], ["Een.", 1], ["nul", 0], ["Nul.", 0], ["0", 0],
		["elf", 11], ["twaalf", 12], ["veertien", 14], ["tachtig", 80], ["achttien", 18],
		["achtentachtig", 88], ["negenennegentig", 99], ["honderd", 100], ["Vijfhonderd", 500],
		["driehonderd zes", 306], ["honderdvijfendertig", 135], ["honderd vijf en dertig", 135],
		["13 kg", 13], ["47 cm", 47], ["1350 gram", 1350], ["3 uur", 3],
	]:
		_lees(str(regel[0]), int(regel[1]))

## With several numbers the last one counts; a sum said aloud counts through
## its answer, and without an answer it is no number at all.
func test_het_laatste_getal_en_de_som() -> void:
	_lees("6 keer 7 is 42", 42)
	_lees("zes keer zeven is tweeënveertig", 42)
	_lees("6 x 7 = 42", 42)
	_lees("6x7=42", 42)
	_lees("6 × 7 is 42", 42)
	_lees("56 gedeeld door 7 is 8", 8)
	_lees("56 : 7 = 8", 8)
	_lees("37 plus 25 is 62", 62)
	_lees("62 min 25 is 37", 37)
	_lees("10-3=7", 7)
	_lees("10 - 3 = 7", 7)
	_lees("zes en zeven is dertien", 13)
	_lees("2 keer 2 is 4 en 4 keer 4 is 16", 16)
	_lees("een keer een is een", 1)
	_lees("27 nee 37", 37)
	_lees("zeven eh zevenentwintig", 27)
	_lees("24 nee 42", 42)
	gelijk(Getalwoord.alle("6 keer 7 is 42"), [6, 7, 42], "alle getallen op volgorde")
	gelijk(Getalwoord.alle("zes keer zeven is tweeënveertig"), [6, 7, 42], "ook in woorden")
	gelijk(Getalwoord.alle("27 nee 37"), [27, 37], "twee getallen")
	gelijk(Getalwoord.alle("ik weet het niet"), [], "geen getal")
	# only the sum: the child reads the card aloud, that is not an answer
	for tekst in ["6 keer 7", "zes keer zeven", "6 keer 7 is", "6 keer", "49 gedeeld door 7",
			"49 : 7", "3 + 4", "10 - 3", "zes en zeven", "37 plus 25 is eh", "6 x 7"]:
		_lees(tekst, -1)

func test_geen_getal() -> void:
	for tekst in ["", "   ", "ik weet het niet", "eh", "mama", "wat zeg je", "hallo hotel",
			"...", "?", "🎤", "nou", "en", "is", "keer"]:
		_lees(tekst, -1)
	# words with a number in them that are no number
	for tekst in ["eenden", "driehoek", "vierkant", "achter", "achtbaan", "tiental", "elfje",
			"zeshoek", "tweeling", "eentje", "eens", "tiener", "negeren", "zeventiende",
			"twintigste", "driemaal"]:
		_lees(tekst, -1)
	# ... but a number word with "en" behind it is still that number: a
	# recogniser writes "vieren" for a drawn-out "vier"
	_lees("vieren", 4)

## "een" is 1 — except where it is the article.
func test_een_is_niet_altijd_een() -> void:
	_lees("een", 1)
	_lees("het is een", 1)
	_lees("eh een", 1)
	_lees("een euro", 1)
	_lees("één koekje", 1)
	_lees("1 koekje", 1)
	_lees("honderd een", 101)
	_lees("honderd en een", 101)
	_lees("eenentwintig", 21)
	_lees("een en twintig", 21)
	_lees("een plus een is twee", 2)
	_lees("een beetje", -1)
	_lees("een momentje", -1)
	_lees("dat is een moeilijke", -1)
	_lees("een koekje", -1)
	gelijk(Getalwoord.lees("een koekje", true), 1, "ruim gelezen telt elke een")
	_lees("een beetje 27", 27)
	_lees("27 een beetje", 27)

## `betekent`: forgiving for the answer that was asked, and only for that one.
func test_betekent() -> void:
	waar(Getalwoord.betekent("zevenentwintig", 27), "het woord")
	waar(Getalwoord.betekent("6 keer 7 is 42", 42), "de som met zijn antwoord")
	waar(Getalwoord.betekent("een koekje", 1), "een koekje is 1")
	waar(Getalwoord.betekent("Voor", 4), "voor klinkt als vier")
	waar(Getalwoord.betekent("en", 1), "en klinkt als een")
	waar(not Getalwoord.betekent("voor mij", 4), "maar alleen als het het hele woord is")
	waar(not Getalwoord.betekent("voor", 5), "en alleen voor dat ene getal")
	waar(not Getalwoord.betekent("24", 42), "24 is geen 42")
	waar(not Getalwoord.betekent("zes keer zeven", 7), "de som alleen is geen antwoord")
	waar(not Getalwoord.betekent("49 gedeeld door 7", 7), "ook niet als het antwoord erin zit")
	waar(not Getalwoord.betekent("", 0), "niets is geen nul")
	# every sound-alike is a word the reader itself takes for no number
	for woord in Getalwoord.KLINKT_ALS.keys():
		_lees(str(woord), -1)

## Whatever comes in, the reader answers: no error, no endless loop.
func test_rommel_breekt_niets() -> void:
	var prng := RandomNumberGenerator.new()
	prng.seed = 2026
	var stukjes := ["een", "en", "twee", "honderd", "duizend", "tig", "7", "20", "1.", ",5", "-", " ",
		"keer", "is", "=", "ë", "€", "x", "acht", "tien", "nul", "é", ".", "000", "zeven", "🎤"]
	for i in 400:
		var tekst := ""
		for k in prng.randi_range(1, 9):
			tekst += stukjes[prng.randi_range(0, stukjes.size() - 1)]
		var n := Getalwoord.lees(tekst)
		waar(n >= -1, 'rommel "%s"' % tekst)
		Getalwoord.alle(tekst)
		Getalwoord.betekent(tekst, 7)
