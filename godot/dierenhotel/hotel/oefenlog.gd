class_name Oefenlog
extends RefCounted
## Het oefenlogboek (2026-12-17, "Voor ouders"): per hotel — one child — what
## was practised and how it went, for the grown-up's sheet behind the start
## sheet (`ui/oudersblad.gd`).  The game never grades the child and still does
## not: NOTHING reads this field to decide anything (no band, no unlock, no
## reward, no board card).  It is a logbook, written in one place.
##
## The save field `s.oefen = {<id>: {"n4": 7, "g4": 5, "n5": 0, "g5": 0,
## "dag": 12, "sinds": 3}}`: per game id (or one of the hotel's own maths
## moments, `EIGEN`) the turns finished at band b (`n<b>`), of which right
## first time (`g<b>`, zero misses), the hotel day it was last played (`dag`)
## and the day it was first logged (`sinds`).  A band key that never happened
## is absent.  `{}` for a hotel that logged nothing yet — also for a save from
## before the logbook: its `gespeeld` is NOT turned into history, a share of
## right-first-time that was never measured would be a lie ("nog niet
## gemeten" on the sheet).
##
## One turn = one call of `State.tel(goed, ms)`: the adaptive signal every game
## already sends once at the end of a turn, with `goed` = zero misses.  So the
## logbook counts exactly what the band counts; a turn left unfinished never
## reaches `tel` and adds nothing.  The band is `State.band()` at that moment.

const VELD := "oefen"
## The hotel's own maths moments, which are no game (no ctx): the logbook id
## `State.tel` is given by `autoload/hotel.gd` and `hotel/rekening.gd`, and
## the strand each belongs to.  The beds sum at the desk without the beds game
## (`Hotel.antwoord_bed`) is logged as the game `bedden` itself: the same sum.
const EIGEN := {
	"inchecken": "tafels",      # check-in question 1: guests × scoops each
	"voorraad": "plus-min",     # check-in question 2: two bags across the ten, enough?
	"rekening": "geld",         # the bill: nights × price, then the change
	"mand": "tafels",           # the toy basket: animals × balls each
}
## Their pictogram and name on the sheet (a game has its own, `Plakboek`).
const EIGEN_NAAM := {
	"inchecken": ["🛎", "Inchecken: voer"],
	"voorraad": ["🛎", "Inchecken: genoeg?"],
	"rekening": ["💶", "De rekening"],
	"mand": ["🧶", "De speelmand"],
}
const BANDEN := [3, 4, 5]
## Fewer finished turns than this: too few to say anything.
const WEINIG := 5
const GOED_PCT := 80        ## from here "gaat goed"
const OEFENT_PCT := 50      ## from here "oefent nog", below it "lastig"

## The verdicts (`oordeel`), as keys; the sheet has the words.
const WEINIG_GESPEELD := "weinig"
const GAAT_GOED := "goed"
const OEFENT := "oefent"
const LASTIG := "lastig"

# ---------------------------------------------------------------- schrijven

## One finished turn of `id` in `s`: right first time or not, at `band`, on
## hotel day `dag`.  An empty `id` (no game, no source: a test calling
## `State.tel` by itself) is not logged.
static func tel(s: Dictionary, id: String, goed: bool, band: int, dag: int) -> void:
	if id.is_empty():
		return
	var boek = s.get(VELD, null)
	if typeof(boek) != TYPE_DICTIONARY:
		boek = {}
		s[VELD] = boek
	var e = boek.get(id, null)
	if typeof(e) != TYPE_DICTIONARY:
		e = {"sinds": dag}
		boek[id] = e
	var b := clampi(band, BANDEN[0], BANDEN[-1])
	e["n%d" % b] = int(e.get("n%d" % b, 0)) + 1
	if goed:
		e["g%d" % b] = int(e.get("g%d" % b, 0)) + 1
	e["dag"] = dag

## A save that came through `State.ontleed`: the field as this file writes it,
## whatever the file held — numbers as ints (JSON reads them as floats), every
## count ≥ 0, right never more than played, anything else dropped.  A save from
## before the logbook gets `{}` and nothing invented.
static func normaliseer(d: Dictionary) -> void:
	var oud = d.get(VELD, null)
	var uit := {}
	if typeof(oud) == TYPE_DICTIONARY:
		for id in oud.keys():
			var e = oud[id]
			if typeof(e) != TYPE_DICTIONARY or str(id).is_empty():
				continue
			var schoon := {}
			for b in BANDEN:
				var n := _getal(e.get("n%d" % b, 0))
				if n > 0:
					schoon["n%d" % b] = n
					var g := mini(n, _getal(e.get("g%d" % b, 0)))
					if g > 0:
						schoon["g%d" % b] = g
			if schoon.is_empty():
				continue
			schoon["dag"] = _getal(e.get("dag", 0))
			schoon["sinds"] = _getal(e.get("sinds", schoon["dag"]))
			uit[str(id)] = schoon
	d[VELD] = uit

static func _getal(v) -> int:
	if typeof(v) == TYPE_INT or typeof(v) == TYPE_FLOAT:
		return maxi(0, int(v))
	return 0

# -------------------------------------------------------------------- lezen

## The logbook of `s` (a reader: never written back).
static func van(s: Dictionary) -> Dictionary:
	var boek = s.get(VELD, null)
	return boek if typeof(boek) == TYPE_DICTIONARY else {}

## The strand of logbook id `id`: the hotel's own moments from `EIGEN`, a game
## from `HotelLeerlijnen` (the one table of game → strand).
static func lijn(id: String) -> String:
	if EIGEN.has(id):
		return str(EIGEN[id])
	return HotelLeerlijnen.van(id)

## `{n, g}` of one entry, over every band (`band` 0) or one band.
static func telling(e: Dictionary, band := 0) -> Vector2i:
	var n := 0
	var g := 0
	for b in BANDEN:
		if band != 0 and b != band:
			continue
		n += int(e.get("n%d" % b, 0))
		g += int(e.get("g%d" % b, 0))
	return Vector2i(n, g)

## Every turn and every right-first-time in `s`, and the day the logbook began
## (0 when it is empty).
static func totaal(s: Dictionary) -> Dictionary:
	var n := 0
	var g := 0
	var sinds := 0
	for id in van(s).keys():
		var e: Dictionary = van(s)[id]
		var t := telling(e)
		n += t.x
		g += t.y
		var dag := int(e.get("sinds", 0))
		if dag > 0 and (sinds == 0 or dag < sinds):
			sinds = dag
	return {"n": n, "g": g, "sinds": sinds}

## The share right first time, in whole percents, rounded DOWN so the number
## on the sheet never claims a verdict the thresholds did not give (79.6 % is
## "79 %" and "oefent nog").  0 for no turns.
static func procent(n: int, g: int) -> int:
	if n <= 0:
		return 0
	return int(floor(100.0 * float(g) / float(n)))

## The verdict for `n` turns of which `g` right first time: simple, honest
## thresholds (fewer than `WEINIG` turns say nothing yet).
static func oordeel(n: int, g: int) -> String:
	if n < WEINIG:
		return WEINIG_GESPEELD
	if g * 100 >= GOED_PCT * n:
		return GAAT_GOED
	if g * 100 >= OEFENT_PCT * n:
		return OEFENT
	return LASTIG

## The games and moments of strand `lijn_id`, in a stable order: the games of
## `Plakboek.spellen()` (registered, not a stub, not without maths), then the
## hotel's own moments, then any id the logbook of `s` holds that neither knows
## (a game that is gone, a test's stand-in) — so nothing logged falls through.
static func ids_van(s: Dictionary, lijn_id: String) -> Array[String]:
	var uit: Array[String] = []
	for id in Plakboek.spellen():
		if lijn(id) == lijn_id:
			uit.append(id)
	for id in EIGEN.keys():
		if str(EIGEN[id]) == lijn_id and not uit.has(str(id)):
			uit.append(str(id))
	var los: Array[String] = []
	for id in van(s).keys():
		if lijn(str(id)) == lijn_id and not uit.has(str(id)):
			los.append(str(id))
	los.sort()
	return uit + los

## Per strand: `{n, g, ids}` — the turns, the right-first-time and the ids of
## the strand (`ids_van`).
static func per_lijn(s: Dictionary, lijn_id: String) -> Dictionary:
	var n := 0
	var g := 0
	var boek := van(s)
	var ids := ids_van(s, lijn_id)
	for id in ids:
		if boek.has(id):
			var t := telling(boek[id])
			n += t.x
			g += t.y
	return {"n": n, "g": g, "ids": ids}

## Was game `id` played to the end before it was logged?  (The day menu's
## `gespeeld` knows when, never whether it went well.)
static func ongemeten(s: Dictionary, id: String) -> bool:
	if van(s).has(id):
		return false
	var gs = s.get("gespeeld", {})
	return typeof(gs) == TYPE_DICTIONARY and gs.has(id)
