class_name Antwoord
extends RefCounted
## Hoe geeft dit kind antwoord op een getalkaart?  (2026-12-28, eigenaar: "Ik wil
## het bord met krijt graag als standaard optie" en "een optie om de nummers te
## zeggen in plaats van te schrijven".)  Three ways, kept per hotel (= per child)
## in the save field `antwoord`:
##
##   "schrijf"  the child WRITES the number with a finger (`UiSchrijfvlak`) — the
##              default, also for a save from before this field
##   "zeg"      the child SAYS it (`UiZegvlak`, the browser's speech recognition)
##   "knop"     one tap on a strip of four numbers, as it always was
##
## Only cards with a number answer (`goed: n`) follow it, and only where the
## board has room (docked in the bar, the side column or the panel): a floating
## card and a number of more than `HOKJES_MAX` digits keep their four buttons.
## Pure and static; `Ui.antwoord_wijze()` is what the cards ask.

const SCHRIJF := "schrijf"
const ZEG := "zeg"
const KNOP := "knop"
const WIJZEN: Array[String] = [SCHRIJF, ZEG, KNOP]
const STANDAARD := SCHRIJF
## More digits than this and the card keeps its buttons.
const HOKJES_MAX := 4

static func normaliseer(uit: Dictionary) -> void:
	uit["antwoord"] = van(uit)

static func van(s: Dictionary) -> String:
	var w = s.get("antwoord", STANDAARD)
	return str(w) if typeof(w) == TYPE_STRING and WIJZEN.has(str(w)) else STANDAARD

## The boxes a number card needs: the card's own digit budget (`max`), or more
## when the answer is longer — never fewer than the answer has digits.
static func hokjes(goed: int, max_cijfers: int) -> int:
	return maxi(maxi(1, max_cijfers), str(absi(goed)).length())
