class_name UiDutje
extends RefCounted
## Het dutje: tegen gokken (eigenaar, 2026-11-19: "Ook wil ik dat je ... een
## mechanisme verzint tegen gokken. Iets als 'als een gebruiker te vaak fout
## drukt gaat het dier slapen' misschien").  Background and the numbers:
## `docs/DUTJE.md`.
##
## A wrong answer already costs a moment (`Ui.misser`: the animal sulks, the
## strip locks for `Ui.MIS_PAUZE`) and never helps.  That does not stop a child
## who taps the four answers one after the other until one is right: with four
## choices that costs at most three short sulks.  The dutje makes guessing cost
## real time, and only guessing:
##
##   * every miss makes the animal a little tired: `PUNT` on the meter, and
##     `PUNT_SNEL` for a QUICK miss — a wrong answer within `SNEL_S` seconds of
##     the strip opening (the card appearing, or the end of the last miss pause
##     or nap).  A quick RIGHT answer costs nothing: knowing it is fine;
##   * every right answer takes `GOED_AF` off again;
##   * from `WAARSCHUW` on, the miss bubble yawns instead of `🔄 Nog een keer`:
##     `🥱 Rustig denken, niet gokken` — a warning before anything happens;
##   * at `DREMPEL` — or at the third miss on ONE question (on a strip of three
##     at the second: then only the answer is left untried, so tapping them all
##     always wins; `docs/SPELLEN-ONDERZOEK-2026-11.md` §3.4) — the animal of the
##     turn lies down and sleeps (`💤 Boef doet even een dutje`, a lullaby; no
##     blame, research §3.3): every maths strip on screen locks and
##     every maths tap or drop is refused for `SLAAP_S[0]` seconds, longer for a
##     second and third nap within `REEKS_S`.  Then it wakes, the strip opens,
##     and the SAME question waits (R2): nothing is taken away, the meter
##     starts again at zero — but the question that put it to sleep comes back
##     with the same right answer and THREE NEW wrong ones (owner, 2026-11-19,
##     "1 na dutje": otherwise the child just remembers which three were wrong).
##     `wissel(sleutel)` counts the naps on a question and `gezien` keeps the
##     numbers it showed; both live in the file, so a reload draws the same new
##     strip, and a right answer forgets them (`vergeet`).
##
## So an honest slip (one slow miss, then right) leaves the meter at zero, and
## a child who taps quickly at random sleeps within one or two questions.
##
## The state lives in its own small file, OUTSIDE the three hotels, like the
## rekenwacht's: a reload, another hotel or a new one does not wake the animal.
## The tests start with it OFF (`voor_test`, from the runner) — a test that is
## about something else taps wrong answers quickly on purpose; the tests of the
## dutje itself (`tests/test_dutje.gd`) switch it on.

const PAD := "user://dierenhotel-dutje.json"
const VERSIE := 1
const SNEL_S := 1.5            ## a wrong answer this soon after the strip opened is a guess
const PUNT := 1.0              ## what a miss adds to the meter
const PUNT_SNEL := 2.0         ## ... a quick one
const GOED_AF := 2.0           ## what a right answer takes off
const WAARSCHUW := 3.0         ## from here the miss bubble yawns
const DREMPEL := 4.0           ## here the animal falls asleep
const VRAAG_MAX := 3           ## ... and at this many misses on one question (fewer choices: one less, at least 2)
const SLAAP_S := [8.0, 12.0, 16.0]   ## the first nap, a second and a third in a row
const REEKS_S := 600.0         ## a nap this soon after the last one woke is "in a row"

var aan := true
## Test hook: the time in seconds (a float); the system clock when not valid.
var klok: Callable = Callable()
var punten := 0.0
var slaap_tot := 0.0           ## the clock's reading when the nap ends; 0 = awake
var reeks := 0                 ## naps in a row
var laatst := 0.0              ## when the last nap ended
## Per question (`Ui`'s key: card id + right answer) the naps it caused and the
## wrong numbers it already showed: {sleutel: {"n": int, "gezien": [int]}}.
var wissels: Dictionary = {}
const WISSELS_MAX := 40        ## the oldest go first: a question never answered stays at most this long

func nu() -> float:
	if klok.is_valid():
		return float(klok.call())
	return Time.get_unix_time_from_system()

## Is the animal asleep right now?
func slaapt() -> bool:
	return aan and slaap_tot > 0.0 and nu() < slaap_tot

## Seconds of nap left (0 awake).
func rest() -> float:
	return maxf(0.0, slaap_tot - nu()) if slaapt() else 0.0

## Was a miss at this moment quick?  `open_s` is when the strip opened, < 0 for
## a miss without a strip (a coin that slid back): never quick.
func is_snel(open_s: float) -> bool:
	return open_s >= 0.0 and nu() - open_s < SNEL_S

## A miss: adds to the meter and returns the length of the nap in seconds when
## this one puts the animal to sleep, 0 otherwise.  `op_vraag` is how many
## misses this question has had now, this one included, and `keuzes` how many
## answers its strip shows (0: no strip): all wrong ones tried also sleeps.
func mis(snel: bool, op_vraag := 0, keuzes := 0) -> float:
	if not aan or slaapt():
		return 0.0
	punten += PUNT_SNEL if snel else PUNT
	# never at the first miss: a strip of two keeps its second try
	var max_vraag := VRAAG_MAX if keuzes <= 1 else clampi(keuzes - 1, 2, VRAAG_MAX)
	var s := 0.0
	if punten >= DREMPEL or (op_vraag > 0 and op_vraag >= max_vraag):
		var t := nu()
		reeks = reeks + 1 if laatst > 0.0 and t - laatst <= REEKS_S else 1
		s = float(SLAAP_S[mini(reeks, SLAAP_S.size()) - 1])
		slaap_tot = t + s
		laatst = slaap_tot
		punten = 0.0
	bewaar()
	return s

## How many naps question `sleutel` caused (0: it never put anyone to sleep).
func wissel(sleutel: String) -> int:
	return int((wissels.get(sleutel, {}) as Dictionary).get("n", 0))

## The wrong numbers question `sleutel` already showed before its last nap.
func gezien(sleutel: String) -> Array:
	return ((wissels.get(sleutel, {}) as Dictionary).get("gezien", []) as Array).duplicate()

## Question `sleutel` put the animal to sleep with `getallen` on its strip: the
## next strip gets new wrong ones.
func wissel_op(sleutel: String, getallen: Array) -> void:
	var w: Dictionary = wissels.get(sleutel, {"n": 0, "gezien": []})
	w["n"] = int(w.get("n", 0)) + 1
	var oud: Array = w.get("gezien", [])
	for g in getallen:
		if not oud.has(int(g)):
			oud.append(int(g))
	w["gezien"] = oud
	wissels.erase(sleutel)
	wissels[sleutel] = w          # last in, last out
	while wissels.size() > WISSELS_MAX:
		wissels.erase(wissels.keys()[0])
	bewaar()

## Question `sleutel` was answered right: its own strip again next time.
func vergeet(sleutel: String) -> void:
	if wissels.has(sleutel):
		wissels.erase(sleutel)
		bewaar()

## Does the next miss bubble yawn?
func waarschuwt() -> bool:
	return aan and punten >= WAARSCHUW

## A right answer: the animal perks up again.
func goed() -> void:
	if not aan or punten <= 0.0:
		return
	punten = maxf(0.0, punten - GOED_AF)
	bewaar()

## The `[probe]` line of the play tools.
func probe_regel() -> String:
	return "[probe] dutje aan=%d punten=%.1f slaapt=%d rest=%.1f reeks=%d" % [
		1 if aan else 0, punten, 1 if slaapt() else 0, rest(), reeks]

# ------------------------------------------------------------------ het bestand

func lees() -> void:
	if not FileAccess.file_exists(PAD):
		return
	var f := FileAccess.open(PAD, FileAccess.READ)
	if f == null:
		return
	var d = JSON.parse_string(f.get_as_text())
	f.close()
	if not (d is Dictionary) or int(d.get("versie", 0)) != VERSIE:
		return
	punten = clampf(float(d.get("punten", 0.0)), 0.0, DREMPEL)
	reeks = clampi(int(d.get("reeks", 0)), 0, SLAAP_S.size())
	laatst = maxf(0.0, float(d.get("laatst", 0.0)))
	wissels = {}
	var w = d.get("wissels", {})
	if w is Dictionary:
		for k in w:
			var v = w[k]
			if v is Dictionary:
				var gez: Array = []
				for g in (v.get("gezien", []) as Array):
					gez.append(int(g))
				wissels[str(k)] = {"n": clampi(int(v.get("n", 0)), 0, 99), "gezien": gez}
	# never longer than the longest nap from now: a clock that jumped back must
	# not leave the animal asleep for an hour
	var tot := float(d.get("slaap_tot", 0.0))
	slaap_tot = minf(tot, nu() + float(SLAAP_S[SLAAP_S.size() - 1])) if tot > nu() else 0.0

func bewaar() -> void:
	var f := FileAccess.open(PAD, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify({"versie": VERSIE, "punten": punten,
		"slaap_tot": slaap_tot, "reeks": reeks, "laatst": laatst, "wissels": wissels}))
	f.close()

## The runner, before every test: awake, an empty meter, no file, and OFF.
func voor_test() -> void:
	aan = false
	klok = Callable()
	punten = 0.0
	slaap_tot = 0.0
	reeks = 0
	laatst = 0.0
	wissels = {}
	if FileAccess.file_exists(PAD):
		var dir := DirAccess.open("user://")
		if dir != null:
			dir.remove(PAD.get_file())
