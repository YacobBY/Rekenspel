class_name Zegregel
extends RefCounted
## De regel van het zeggen (2026-12-28): what does one utterance, as the ear
## (`Ui.spraak`, `web/oor/`) understood it, mean for a question whose answer is
## known?  Pure and static, no autoloads — `ui/zegvlak.gd` applies it, and
## `tools/oor_keur.gd` runs the ear's measured output through this very code.
##
##   Zegregel.beoordeel(uit, antwoord, vorige) ->
##     {"soort": "goed", "getal": antwoord}       the answer
##     {"soort": "mis", "getal": n}               ANOTHER number, for certain
##     {"soort": "hoorde", "getal": n, "telt": b} another number was heard, but that is
##                                                not certain (yet): show it and ask again,
##                                                never a miss.  `telt` = a second hearing
##                                                of this same number would be a miss
##     {"soort": "onleesbaar"}                    no number, two numbers, silence
##     {"soort": "fout", "code": "…"}             an error that does not go away
##
## The principle: the animal sulks at a miss and the nap meter counts it, so a
## child who SAID the right answer may almost never get one.  The ear is a small
## recogniser on the device; measured with synthetic Dutch voices
## (tools/oor_meet.mjs + tools/oor_keur.gd: 0..100 and thirty numbers to 1000 by
## 20 voice variants, 2 620 clean utterances and 524 with room noise) it gets the
## number right in 84–91 %, reads ANOTHER number in 5–10 % and nothing usable in
## the rest.  So one hearing of another number is never a miss.  A miss needs all of:
##   1. the SAME other number heard twice in a row on this question (`vorige`);
##   2. the ear sure of it both times (`zeker` ≥ `ZEKER`: 70 % of its wrong
##      readings are below that, 13 % of its right ones);
##   3. nothing else in the utterance (`onbekend`), one number only;
##   4. a number that does not LOOK LIKE the answer (`lijkt_op`): three quarters
##      of the wrong readings share a digit with what was said (zes/zeven,
##      zestig/vijftig) or are a part of it (the tens alone, the hundreds alone).
##      Digits turned round (24 for 42) do NOT look alike: this ear never did
##      that in 1 440 tries, and children do.
## Measured: a right answer said twice (the same voice at another pitch or with
## noise, 7 336 pairs) is heard as the same other number twice in 2 % of the
## questions — rule 1 alone — and ends in a miss with all four in 0.1 % (6 of
## 6 288 for the clear voices, 0 of 1 048 for the accented ones).  The bound
## asked for was 2 %.  After three hearings without the answer the slate comes
## (4 % of the questions for the clear voices).
## The other way round nothing is asked: ONE hearing of the answer is right,
## whatever the ear's confidence.  (A child who is one off is heard as the answer
## in about 1 % of the tries, and for the ear's worst pairs — 36 said, 37 heard —
## in a quarter: the price of never punishing the ear's own mistakes.)
##
## Two numbers in one utterance are never an answer: "negenenveertig gedeeld door
## zeven" comes out of this ear as "negenenveertig zeven" (it writes number words
## only, and "iets" for anything else), and for `49 : 7` that must not be right.
## "Het is zeven" ("iets zeven") and "zeven koekjes" are one number.
##
## An ear that vouches for what it heard (`"stellig": true` on the outcome: a
## test's pretended ear, or a recogniser with real alternatives one day) needs no
## second hearing and no rule 2 or 4 — rule 3 still holds.  The ear of `web/oor/`
## never vouches.

## From this confidence the ear is sure of a number (0..1, the lowest of its words).
const ZEKER := 0.95
## Errors after which asking again may well work: not understood, no more.
const TIJDELIJK: Array[String] = ["aborted", "no-speech", "start", "bezet", "weg", "microfoon"]

static func beoordeel(uit: Dictionary, antwoord: int, vorige := -1) -> Dictionary:
	match str(uit.get("soort", "")):
		"tekst":
			var alt: Array = uit.get("alternatieven", [])
			if alt.is_empty():
				return {"soort": "onleesbaar"}
			var tekst := _tekst(alt[0])
			var getallen := Getalwoord.alle(tekst, true)
			if getallen.size() >= 2:
				# several numbers: a sum said aloud, or a number and a stray word.
				# A recogniser that writes digits and words may write the answer
				# as a whole sentence ("6 keer 7 is 42"): then `lees` knows.
				var n2 := Getalwoord.lees(tekst)
				if n2 == antwoord and _heeft_is(tekst):
					return {"soort": "goed", "getal": antwoord}
				return {"soort": "onleesbaar"}
			if getallen.size() == 1 and Getalwoord.betekent(tekst, antwoord):
				return {"soort": "goed", "getal": antwoord}
			if getallen.is_empty():
				# one word that only sounds like the answer ("voor" for 4)
				if Getalwoord.betekent(tekst, antwoord):
					return {"soort": "goed", "getal": antwoord}
				return {"soort": "onleesbaar"}
			var n := int(getallen[0])
			if n == antwoord:
				return {"soort": "goed", "getal": antwoord}
			var puur := not bool(uit.get("onbekend", false)) and _eens(alt, n)
			# an ear that vouches for what it heard: no second hearing
			if bool(uit.get("stellig", false)) and puur:
				return {"soort": "mis", "getal": n}
			var telt := puur and _zeker(alt[0]) >= ZEKER and not lijkt_op(antwoord, n)
			if telt and vorige == n:
				return {"soort": "mis", "getal": n}
			return {"soort": "hoorde", "getal": n, "telt": telt}
		"fout":
			var code := str(uit.get("code", ""))
			if TIJDELIJK.has(code):
				return {"soort": "onleesbaar"}
			return {"soort": "fout", "code": code}
	return {"soort": "onleesbaar"}

## Could `b` be what a small ear makes of somebody saying `a` (or the other way
## round)?  Then hearing the one where the other is the answer is never a miss.
## From the measured confusions: the same tens or the same units (36/37, 65/55),
## a part of the number (7 or 20 of 27, 300 or 42 of 342), a unit and its -tig
## or -tien (7/70, 4/14), -tien and -tig (17/70), and with hundreds: the same
## hundreds or the same last two digits.  NOT the digits turned round (24/42).
static func lijkt_op(a: int, b: int) -> bool:
	if a < 0 or b < 0 or a == b:
		return false
	var groot := maxi(a, b)
	var klein := mini(a, b)
	if groot < 100:
		if klein >= 10 and (groot / 10 == klein / 10 or groot % 10 == klein % 10):
			return true
		if groot >= 20 and groot % 10 == 0 and klein == groot / 10:
			return true                # zeven / zeventig
		if groot >= 20 and groot % 10 != 0 and (klein == groot % 10 or klein == groot / 10 * 10):
			return true                # a part: 7 or 20 of 27
		if groot >= 13 and groot <= 19 and (klein == groot - 10 or _tig(groot, klein)):
			return true                # 14 / 4
		if klein >= 13 and klein <= 19 and _tig(klein, groot):
			return true                # 17 / 70
		return false
	if klein == groot % 100 or klein == groot / 100 * 100 or klein == groot / 100 \
			or klein == groot % 10 or klein == groot % 100 / 10 * 10:
		return true                    # a part: 42, 300, 3, 2 or 40 of 342
	if klein >= 100 and groot / 100 == klein / 100:
		return true                    # the same hundreds: 380 / 308
	if groot % 100 == klein % 100:
		return true                    # 199 / 99, 250 / 150
	return false

static func _tig(tien: int, ander: int) -> bool:
	return ander == (tien - 10) * 10

## An outcome as `Ui.spraak` hands it on, from one line of tools/oor_meet.mjs
## ({tekst, voor, zeker, onbekend}) — for tools/oor_keur.gd.
static func van_oor(d: Dictionary) -> Dictionary:
	var tekst := str(d.get("tekst", ""))
	if tekst.strip_edges().is_empty():
		return {"soort": "stil"}
	var alt: Array = [{"tekst": tekst, "zeker": float(d.get("zeker", 0.0))}]
	var voor := str(d.get("voor", ""))
	if not voor.is_empty() and voor != tekst:
		alt.append({"tekst": voor, "zeker": 0.0})
	return {"soort": "tekst", "alternatieven": alt, "onbekend": bool(d.get("onbekend", false))}

## The ear's first impression (the second alternative, when it gives one) reads
## the same number as its last word — or it gave none.
static func _eens(alt: Array, n: int) -> bool:
	for i in range(1, alt.size()):
		var m := Getalwoord.lees(_tekst(alt[i]), true)
		if m >= 0 and m != n:
			return false
	return true

static func _heeft_is(tekst: String) -> bool:
	for w in tekst.to_lower().split(" ", false):
		if w == "is" or w == "zijn" or w == "wordt" or w == "maakt" or w == "geeft":
			return true
	return false

static func _tekst(a: Variant) -> String:
	return str((a as Dictionary).get("tekst", "")) if a is Dictionary else str(a)

static func _zeker(a: Variant) -> float:
	return float((a as Dictionary).get("zeker", 0.0)) if a is Dictionary else 0.0
