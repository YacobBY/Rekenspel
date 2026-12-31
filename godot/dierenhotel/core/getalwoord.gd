class_name Getalwoord
extends RefCounted
## Het getal dat een kind ZEGT (2026-12-28, "Zeggen": `ui/zegvlak.gd`): what
## number does a Dutch utterance mean, as a speech recogniser writes it down?
##
##   Getalwoord.lees("zevenentwintig")            -> 27
##   Getalwoord.lees("Het is 27.")                -> 27
##   Getalwoord.lees("zeven en twintig")          -> 27
##   Getalwoord.lees("dertienhonderd vijftig")    -> 1350
##   Getalwoord.lees("6 keer 7 is 42")            -> 42    (the answer of a sum said aloud)
##   Getalwoord.lees("6 keer 7")                  -> -1    (only the sum: no answer yet)
##   Getalwoord.lees("ik weet het niet")          -> -1
##   Getalwoord.alle("6 keer 7 is 42")            -> [6, 7, 42]
##
## Pure and static, no autoloads.  A recogniser returns digits ("27", "1.350",
## "1 350"), words ("tweeënveertig", "Twee en veertig"), a mix ("7 en 20",
## "100 5") and whatever was said around it ("eh 27 koekjes", "€5"); all of
## those read here.  The range that is tested is 0..9999.
##
## Three rules that are choices, not grammar:
##   1. With several numbers the LAST one counts ("27 eh nee 37" -> 37).
##   2. A sum said aloud counts only through its answer: after the last
##      operator word (keer, plus, min, gedeeld door …) there must be an "is"
##      and a number behind it.  "zes keer zeven" is a child reading the card,
##      not the answer 7 — and for `49 : 7` it must not be the answer either.
##   3. The word "een" is the number 1, except where it is plainly the article
##      ("een beetje", "een momentje"): alone, at the end, in a number, before
##      an operator or a unit ("een euro") it counts, before any other word it
##      does not.  "één" and "1" always count.  `ruim` (forgiving) counts every
##      "een": `betekent()` uses it, so "een koekje" is right for the answer 1
##      and never read as a 1 where another answer was expected.

const _WAARDE := {
	"nul": 0, "een": 1, "twee": 2, "drie": 3, "vier": 4, "vijf": 5, "zes": 6, "zeven": 7,
	"acht": 8, "negen": 9, "tien": 10, "elf": 11, "twaalf": 12, "dertien": 13,
	"veertien": 14, "vijftien": 15, "zestien": 16, "zeventien": 17, "achttien": 18,
	"negentien": 19, "twintig": 20, "dertig": 30, "veertig": 40, "vijftig": 50,
	"zestig": 60, "zeventig": 70, "tachtig": 80, "negentig": 90,
}
## Every piece a number word is built from, the longest first (the lexer tries
## them in this order and steps back when the rest of the word does not fit).
const _DELEN: Array[String] = [
	"zeventien", "negentien", "veertien", "vijftien", "achttien", "negentig",
	"zeventig", "dertien", "zestien", "twintig", "veertig", "vijftig", "tachtig",
	"honderd", "duizend", "twaalf", "dertig", "zestig", "zeven", "negen", "twee",
	"drie", "vier", "vijf", "acht", "tien", "nul", "een", "zes", "elf", "en",
]
## Operator words of a sum said aloud, and the words that announce its answer.
const _BEWERKING: Array[String] = ["keer", "maal", "x", "plus", "min", "erbij", "eraf",
	"gedeeld", "delen", "verdeeld"]
const _IS: Array[String] = ["is", "zijn", "wordt", "maakt", "geeft", "gelijk"]
## Words after which a lone "een" is still the number 1 ("een euro").
const _EENHEID: Array[String] = ["euro", "cent", "kilo", "gram", "meter", "centimeter",
	"liter", "milliliter", "uur", "minuut", "stuk", "stuks"]
## What a recogniser may write for ONE number word said alone.  Forgiving only
## (`betekent`): never read as a number where another answer was expected.
## Guessed from how the words sound, NOT measured on a recogniser.
const KLINKT_ALS := {
	"voor": 4, "fier": 4, "null": 0, "en": 1, "eens": 1, "thee": 2, "echt": 8,
	"nacht": 8, "teen": 10,
}

## The number `tekst` means, -1 when it means none.
static func lees(tekst: String, ruim := false) -> int:
	var rij := _rij(tekst, ruim)
	var begin := 0
	var gezien := false
	var laatste_bewerking := -1
	for i in rij.size():
		var k := str(rij[i]["k"])
		if k == "n":
			gezien = true
		elif k == "op" and gezien:
			laatste_bewerking = i
		elif k == "en" and gezien and _getal_na(rij, i):
			laatste_bewerking = i          # "zes en zeven": a sum too
	if laatste_bewerking >= 0:
		var is_op := -1
		for i in range(laatste_bewerking + 1, rij.size()):
			if str(rij[i]["k"]) == "is":
				is_op = i
		if is_op < 0:
			return -1
		begin = is_op + 1
	var uit := -1
	for i in range(begin, rij.size()):
		if str(rij[i]["k"]) == "n":
			uit = int(rij[i]["v"])
	return uit

## Every number in `tekst`, in the order they were said.
static func alle(tekst: String, ruim := false) -> Array[int]:
	var uit: Array[int] = []
	for d in _rij(tekst, ruim):
		if str(d["k"]) == "n":
			uit.append(int(d["v"]))
	return uit

## Does `tekst` mean `getal`, read forgivingly?  (Every "een" counts, and one
## word that only sounds like the number: `KLINKT_ALS`.)  A sum without its
## answer still means nothing.
static func betekent(tekst: String, getal: int) -> bool:
	if lees(tekst) == getal or lees(tekst, true) == getal:
		return true
	var kaal := _kaal(tekst).strip_edges()
	return KLINKT_ALS.has(kaal) and int(KLINKT_ALS[kaal]) == getal

## Lower case, accents off, everything that is not a letter gone: one word as
## `KLINKT_ALS` spells it ("Voor." -> "voor"); with a space or a digit in it
## the result is no key of that table.
static func _kaal(tekst: String) -> String:
	var uit := ""
	for i in tekst.length():
		var c := _letter(tekst[i].to_lower())
		if _is_letter(c) or c == " " or _is_cijfer(c):
			uit += c
	return uit

static func _getal_na(rij: Array, i: int) -> bool:
	for j in range(i + 1, rij.size()):
		if str(rij[j]["k"]) == "n":
			return true
	return false

# ------------------------------------------------------------------ de rij

## `tekst` as a row of {"k": "n", "v": getal} | {"k": "op"} | {"k": "is"} |
## {"k": "en"} | {"k": "x", "s": woord}.
static func _rij(tekst: String, ruim: bool) -> Array:
	var a := _atomen(tekst)
	var uit: Array = []
	var i := 0
	while i < a.size():
		var g := _getal(a, i)
		if g.is_empty():
			var d: Dictionary = a[i]
			# a bare "honderd"/"duizend" always starts a number, so only these are left
			uit.append({"k": str(d["k"]), "s": str(d.get("s", ""))})
			i += 1
			continue
		var einde := int(g[1])
		var los_een := einde == i + 1 and bool((a[i] as Dictionary).get("lidwoord", false))
		if los_een and not ruim and einde < a.size():
			var na: Dictionary = a[einde]
			if str(na["k"]) == "x" and not _EENHEID.has(str(na.get("s", ""))):
				uit.append({"k": "x", "s": "een"})       # "een beetje": the article
				i = einde
				continue
		uit.append({"k": "n", "v": int(g[0])})
		i = einde
	return uit

## One number starting at atom `i`: [value, the index after it], or [] when no
## number starts there.  Pieces add up while each fits under the one before:
## 1000 + 300 + 50, honderd + vijfendertig, "100 5".
static func _getal(a: Array, i: int) -> Array:
	var eerste := _stuk(a, i)
	if eerste.is_empty():
		return []
	var som := int(eerste[0])
	var j := int(eerste[1])
	# thousands written with a space: "1 350"
	if j == i + 1 and j < a.size():
		var d0: Dictionary = a[i]
		var d1: Dictionary = a[j]
		if bool(d0.get("c", false)) and bool(d1.get("c", false)) and int(d0["n"]) == 1 \
				and som >= 1 and int(d1["n"]) == 3:
			return [som * 1000 + int(d1["v"]), j + 1]
	var ruimte := _ruimte(som)
	while j < a.size():
		var k := j
		# "honderd en vijf", "duizend en een"
		if str((a[k] as Dictionary)["k"]) == "en" and ruimte >= 100:
			k += 1
		var stuk := _stuk(a, k)
		if stuk.is_empty():
			break
		var w := int(stuk[0])
		if w <= 0 or w >= ruimte or (k > j and w >= 100):
			break
		som += w
		ruimte = _ruimte(w)
		j = int(stuk[1])
	return [som, j]

## What may still follow a piece: under a round thousand anything below 1000,
## under a round hundred anything below 100, after anything else nothing.
static func _ruimte(w: int) -> int:
	if w <= 0:
		return 1
	if w % 1000 == 0:
		return 1000
	if w % 100 == 0:
		return 100
	return 1

## One piece: a value, with "<unit> en <tens>" taken together and a following
## "honderd"/"duizend" multiplied in ("dertienhonderd", "2 duizend").
static func _stuk(a: Array, j: int) -> Array:
	if j >= a.size():
		return []
	var d: Dictionary = a[j]
	var k := j + 1
	var w := 0
	match str(d["k"]):
		"g":
			w = int(d["v"])
			if w >= 1 and w <= 9 and k + 1 < a.size() and str((a[k] as Dictionary)["k"]) == "en" \
					and _is_tiental(a[k + 1]):
				w += int((a[k + 1] as Dictionary)["v"])
				k += 2
			if k < a.size() and w >= 1:
				var m := str((a[k] as Dictionary)["k"])
				if m == "h" and w <= 99:
					w *= 100
					k += 1
				elif m == "d" and w <= 999:
					w *= 1000
					k += 1
		"h":
			w = 100
		"d":
			w = 1000
		_:
			return []
	return [w, k]

static func _is_tiental(d: Dictionary) -> bool:
	if str(d["k"]) != "g":
		return false
	var v := int(d["v"])
	return v >= 20 and v <= 90 and v % 10 == 0

# ------------------------------------------------------------------ de atomen

## `tekst` in atoms: {"k": "g", "v": n} a value (with "c": true and "n": its
## digit count when it was written in digits, "lidwoord": true for the bare
## word "een"), {"k": "h"} honderd, {"k": "d"} duizend, {"k": "en"}, {"k": "op"},
## {"k": "is"}, {"k": "x", "s": woord} any other word.
static func _atomen(tekst: String) -> Array:
	var uit: Array = []
	var t := tekst.to_lower()
	var n := t.length()
	var i := 0
	while i < n:
		var c := t[i]
		if _is_cijfer(c):
			var cijfers := ""
			while i < n and _is_cijfer(t[i]):
				cijfers += t[i]
				i += 1
			# "1.350": a dot between one to three digits and exactly three more
			if cijfers.length() <= 3 and i < n and t[i] == "." and _drie_cijfers(t, i + 1):
				cijfers += t.substr(i + 1, 3)
				i += 4
			# "5,00" is 5; "2,50" is no whole number
			if i + 2 < n and t[i] == "," and _is_cijfer(t[i + 1]) and _is_cijfer(t[i + 2]) \
					and (i + 3 >= n or not _is_cijfer(t[i + 3])):
				var centen := t.substr(i + 1, 2)
				i += 3
				if centen != "00":
					uit.append({"k": "x", "s": cijfers + "," + centen})
					continue
			uit.append({"k": "g", "v": int(cijfers), "c": true, "n": cijfers.length()})
			continue
		if _is_letter(_letter(c)):
			var woord := ""
			var accent := false
			while i < n and _is_letter(_letter(t[i])):
				accent = accent or t[i] == "é"
				woord += _letter(t[i])
				i += 1
			_woord(woord, accent, uit)
			continue
		# a hyphen before a letter joins words ("zeven-en-twintig"); before a
		# number it is a minus ("10 - 3"); anywhere else it is nothing ("5,-")
		if c == "-" or c == "−":
			var k := i + 1
			while k < n and t[k] == " ":
				k += 1
			if k < n and _is_cijfer(t[k]) and not (k == i + 1 and i > 0 and _is_letter(_letter(t[i - 1]))):
				uit.append({"k": "op"})
			i += 1
			continue
		match c:
			"+", "×", "*", "÷", "/", ":":
				uit.append({"k": "op"})
			"=":
				uit.append({"k": "is"})
		i += 1
	return uit

static func _drie_cijfers(t: String, i: int) -> bool:
	if i + 2 >= t.length():
		return false
	for k in 3:
		if not _is_cijfer(t[i + k]):
			return false
	return i + 3 >= t.length() or not _is_cijfer(t[i + 3])

static func _woord(woord: String, accent: bool, uit: Array) -> void:
	if woord == "en":
		uit.append({"k": "en"})
		return
	if _BEWERKING.has(woord):
		uit.append({"k": "op"})
		return
	if _IS.has(woord):
		uit.append({"k": "is"})
		return
	var delen: Array[String] = []
	if not _ontleed(woord, 0, delen) or not _heeft_getal(delen):
		uit.append({"k": "x", "s": woord})
		return
	for k in delen.size():
		var deel := delen[k]
		if deel == "honderd":
			uit.append({"k": "h"})
		elif deel == "duizend":
			uit.append({"k": "d"})
		elif deel == "en":
			uit.append({"k": "en"})
		else:
			var g := {"k": "g", "v": int(_WAARDE[deel])}
			if woord == "een" and not accent:
				g["lidwoord"] = true
			uit.append(g)

static func _heeft_getal(delen: Array[String]) -> bool:
	for d in delen:
		if d != "en":
			return true
	return false

## `woord` from position `i` as a row of `_DELEN`, stepping back where a longer
## piece leaves a rest that is none ("negenennegentig": negen, not negentig).
static func _ontleed(woord: String, i: int, uit: Array[String]) -> bool:
	if i >= woord.length():
		return true
	for deel in _DELEN:
		if woord.substr(i, deel.length()) == deel:
			uit.append(deel)
			if _ontleed(woord, i + deel.length(), uit):
				return true
			uit.pop_back()
	return false

static func _is_cijfer(c: String) -> bool:
	return c >= "0" and c <= "9" and c.length() == 1

static func _is_letter(c: String) -> bool:
	return c.length() == 1 and c >= "a" and c <= "z"

## A lower-case letter without its accent ("é" -> "e", "ë" -> "e").
static func _letter(c: String) -> String:
	match c:
		"é", "è", "ê", "ë":
			return "e"
		"ï", "í", "î", "ì":
			return "i"
		"ö", "ó", "ô", "ò":
			return "o"
		"ü", "ú", "û", "ù":
			return "u"
		"ä", "á", "â", "à":
			return "a"
	return c
