class_name HotelPrikbord
extends RefCounted
## The task board (world.md §3.7).  Three cards at most, rebuilt whenever the
## fingerprint of everything a card depends on changes.
##
## Three rules that look small and are not:
##
## * **The day menu** (2026-12-13, replaces the HTML's fair rotation
##   `hotel.js roteerSpel`; design `tmp/golf3/review/geheel.md` §2).  With some
##   forty-five games the rotation came round to a game once in fifteen days and
##   often hung three tafel games side by side.  The hotel's own cards and the
##   animals' wishes (prio 0..4) keep their order and their priority exactly as
##   before.  The places left go to the ORDINARY game chips (a `spel` and
##   `prio >= LAAG`; `_bord_prio` clamps them to LAAG) in the order of today's
##   menu (`dagmenu`, `rangschik`): never played > longest unplayed > a
##   learning line not played yesterday > a room not played in yesterday, the
##   last tie drawn by lot per day.  The menu is ranked ONCE per day and kept
##   in the save (`State.s.dagmenu`), so a game played this afternoon does not
##   reshuffle the board and a reload shows the same cards.
## * **One card per learning line.**  An ordinary chip whose line
##   (`HotelLeerlijnen`) is already on the board — by a wish chip or an earlier
##   chip — is passed over, so the board never shows two tafel games at once.
##   The hotel's own cards (bel, bed, voer, uit, spelen) carry no line; a wish
##   chip is never passed over.
## * **The sort must be STABLE.**  The menu order only survives the sort because
##   equal priorities keep their order; `Array.sort_custom` is introsort and is
##   NOT stable, so the comparison carries the original index.

const LAAG := 5           ## from this priority up, a game chip is "ordinary"
const PLEKKEN := 3        ## the board holds three cards
## The bell's card (world.md §7.7): the first guest, and then while some
## bedroom can take one more animal.
const BEL_EERST := "Bel een gast"
const BEL_PLEK := "Nog plek voor een gast"

var _sig := ""

## Everything a card depends on, as one string.  Changes -> rebuild.
func signatuur() -> String:
	var s: Dictionary = State.s
	var d := PackedStringArray([
		str(s["dag"]), str(s["ronde"]), str((s["gasten"] as Array).size()),
		str(s["munten"]), str((s["uitcheck"] as Array).size()),
		"1" if State.plek_voor_gast() else "0",
		"1" if s["nieuweGast"] != null else "0"])
	for q in Hotel.spel_taken():
		d.append("sp:%s:%s" % [q["id"], q["tekst"]])
	# the adventure: the room that opened last brings its games to the front
	d.append("nw:" + Avontuur.nieuw(s))
	for g in s["gasten"]:
		d.append("%s:%s:%s:%d:%d" % [g.get("id", ""), _of(str(g.get("bed", ""))),
			g.get("behoefte", ""),
			1 if g.get("gegeten", false) else 0, 1 if g.get("blij", false) else 0])
	for b in Hotel.alle_bakken():
		d.append("%s.%s=%d" % [b["kamer"], b["slot"], int(b["niveau"])])
	return "|".join(d)

static func _of(v: String) -> String:
	return v if not v.is_empty() else "-"

## Rebuild today's board.  Returns `State.s["taken"]`.
func bouw(forceer := false) -> Array:
	var sig := signatuur()
	if not forceer and sig == _sig and not (State.s["taken"] as Array).is_empty():
		return State.s["taken"]
	_sig = sig
	var s: Dictionary = State.s
	var t: Array = []

	# ---- the hotel's own cards, all prio 0, in this order (world.md §3.7)
	var zonder_bed: Array = []
	for g in s["gasten"]:
		if str(g.get("bed", "")).is_empty():
			zonder_bed.append(g)
	var lege_bak := Hotel.lege_bakken()
	# Room for one more guest: a free bed, or floor where the check-in puts a
	# new bed down (owner, 2026-09-24).  "Nog een bed vrij" was the old rule.
	var plek := State.plek_voor_gast()
	if plek and (s["gasten"] as Array).is_empty():
		t.append(_kaart("bel", "🔔", BEL_EERST, "receptie", "bel"))
	elif plek:
		t.append(_kaart("bel", "🔔", BEL_PLEK, "receptie", "bel"))
	if not zonder_bed.is_empty():
		t.append(_kaart("bed", "🛏", "%s wil een bed" % zonder_bed[0]["naam"],
			"receptie", "bel"))
	if not lege_bak.is_empty():
		t.append(_kaart("voer", "🍪", "Vul de voerkar", "keuken", "game:voerkar"))
	if not (s["uitcheck"] as Array).is_empty():
		var g0 := State.gast_van(str(s["uitcheck"][0]))
		t.append(_kaart("uit", "💰", "Reken af: %s" % g0.get("naam", "gast"),
			"receptie", "avond"))
	var spelen: Array = []
	for g in s["gasten"]:
		if str(g.get("behoefte", "")) == "spelen" and not g.get("blij", false):
			spelen.append(g)
	if not spelen.is_empty():
		var kamer := str(spelen[0].get("kamer", ""))
		t.append(_kaart("spelen", "🧶", "%s wil spelen" % spelen[0]["naam"],
			kamer if not kamer.is_empty() else "kamer1", "kamer"))

	# ---- the game chips: the wishes where they are, the ordinary ones in the
	#      order of today's menu
	var alles: Array = t + _volgens_menu(Hotel.spel_taken())

	# ---- what was ticked today keeps its tick for the rest of the day, and a
	#      card that leaves the list while it was on the board is marked done
	#      instead of quietly vanishing (world.md §3.7).
	var vorige: Array = (s["taken"] as Array).duplicate()
	var af := {}
	for q in vorige:
		if q.get("klaar", false):
			af[str(q["id"])] = 1
	for q in vorige:
		var nog := false
		for a in alles:
			if str(a["id"]) == str(q["id"]):
				nog = true
				break
		if nog:
			continue
		q["klaar"] = true
		af[str(q["id"])] = 1
		alles.append(q)

	alles = _plaats_voor_nieuw(_stabiel_op_prio(alles))
	var uit: Array = []
	var lijnen := {}
	for q in alles:
		if uit.size() >= PLEKKEN:
			break
		var lijn := leerlijn(q)
		if _laag_taak(q) and not lijn.is_empty() and lijnen.has(lijn):
			continue                  # one card per learning line
		q["klaar"] = af.has(str(q["id"]))
		uit.append(q)
		if not lijn.is_empty():
			lijnen[lijn] = 1
	s["taken"] = uit
	return uit

func taak_af(id: String) -> bool:
	var raak := false
	for q in State.s["taken"]:
		if str(q.get("id", "")) == id or str(q.get("spel", "")) == id:
			q["klaar"] = true
			raak = true
	return raak

## What the three cards look like right now.  `Hotel.render()` compares this
## before and after a rebuild: a card whose TEXT changed (`Boef wil een bed` ->
## `Muis wil een bed`) must repaint too, not only one that appeared or was
## ticked, so counting the open cards is not enough.
func kaart_afdruk() -> String:
	var d := PackedStringArray()
	for q in State.s["taken"]:
		d.append("%s:%s:%d" % [q.get("id", ""), q.get("tekst", ""),
			1 if q.get("klaar", false) else 0])
	return "|".join(d)

## The badge on the prikbord hotspot: how many cards are still open.
func open_taken() -> int:
	var n := 0
	for q in State.s["taken"]:
		if not q.get("klaar", false):
			n += 1
	return n

func vergeet() -> void:
	_sig = ""

# ------------------------------------------------------------------ intern

static func _kaart(id: String, icoon: String, tekst: String, kamer: String,
		actie: String) -> Dictionary:
	return {"id": id, "spel": "", "icoon": icoon, "tekst": tekst,
			"kamer": kamer, "actie": actie, "prio": 0, "klaar": false}

static func _laag_taak(q: Dictionary) -> bool:
	return not str(q.get("spel", "")).is_empty() and int(q.get("prio", 0)) >= LAAG

static func _bord_prio(q: Dictionary) -> int:
	var p := int(q.get("prio", 0))
	return LAAG if p >= LAAG else p

## A room that just opened gets ONE of the three places, the last: the bell, the
## food cart and a wish took all of them, so a child who had earned the rocket
## never saw it on the board (play round, 2026-12-31).  Until the child walks in.
func _plaats_voor_nieuw(alles: Array) -> Array:
	var nieuw := Avontuur.nieuw(State.s)
	if nieuw.is_empty() or alles.size() <= PLEKKEN:
		return alles
	for i in alles.size():
		if _laag_taak(alles[i]) and str(alles[i].get("kamer", "")) == nieuw:
			if i >= PLEKKEN:
				var q = alles.pop_at(i)
				alles.insert(PLEKKEN - 1, q)
			break
	return alles

## The learning line of a card: its game's (`HotelLeerlijnen`), or "" for the
## hotel's own cards, which have no game.
static func leerlijn(q: Dictionary) -> String:
	var spel := str(q.get("spel", ""))
	return "" if spel.is_empty() else HotelLeerlijnen.van(spel)

## The ordinary chips in the order of today's menu; the wish chips stay exactly
## where they are.
func _volgens_menu(sp: Array) -> Array:
	var laag: Array = []
	for q in sp:
		if _laag_taak(q):
			laag.append(q)
	if laag.size() < 2:
		return sp
	var plek := {}
	var rij := dagmenu()
	for i in rij.size():
		plek[str(rij[i])] = i
	# The adventure (`hotel/avontuur.gd`): the games of the room that opened
	# last and was not visited yet come before the whole menu, in menu order —
	# the board shows the way to the new room.  No such room: the menu as it is.
	var nieuw := Avontuur.nieuw(State.s)
	var paren: Array = []
	for i in laag.size():
		var rang := int(plek.get(str(laag[i]["spel"]), rij.size()))
		if not nieuw.is_empty() and str(laag[i].get("kamer", "")) == nieuw:
			rang -= rij.size() + 1
		paren.append([rang, i, laag[i]])
	paren.sort_custom(func(a, b) -> bool:
		if a[0] != b[0]:
			return a[0] < b[0]
		return a[1] < b[1])
	var k := 0
	var uit: Array = []
	for q in sp:
		if _laag_taak(q):
			uit.append(paren[k][2])
			k += 1
		else:
			uit.append(q)
	return uit

## Today's menu: every registered game, best first.  Read from the save when it
## was ranked today and knows every game; otherwise ranked now and kept, so the
## whole day — every rebuild, every reload — uses the same row.  Ranked once a
## day because `gespeeld` changes during the day: ranked again after lunch, the
## game just played would drop and its ticked card would leave the board.
func dagmenu() -> Array:
	var s: Dictionary = State.s
	var dag := int(s["dag"])
	var ids: Array = Games.lijst()
	var m = s.get("dagmenu", null)
	if typeof(m) == TYPE_DICTIONARY and int(m.get("dag", 0)) == dag \
			and typeof(m.get("rij")) == TYPE_ARRAY:
		var oud: Array = m["rij"]
		var compleet := true
		for id in ids:
			if not oud.has(id):
				compleet = false
				break
		if compleet:
			return oud
	var kamers := {}
	for id in ids:
		kamers[str(id)] = str(Games.definitie(str(id)).get("kamer", ""))
	var gespeeld = s.get("gespeeld", {})
	var rij := rangschik(ids, dag, gespeeld if typeof(gespeeld) == TYPE_DICTIONARY else {},
		kamers)
	s["dagmenu"] = {"dag": dag, "rij": rij}
	return rij

## The menu's order, pure (the tests call it with numbers of their own): every
## id of `ids`, best first, weighed in this order (geheel.md §2):
##   1. never played (`gespeeld` has no day for it) before played;
##   2. the longest unplayed first (the smallest day);
##   3. a learning line nobody played yesterday (`dag - 1`) first;
##   4. a room (`kamers[id]`) nobody played in yesterday first;
##   5. a lot drawn per day and per game (`Sommen.Prng`), so two days rarely
##      share an order, and the same day always does.
static func rangschik(ids: Array, dag: int, gespeeld: Dictionary,
		kamers: Dictionary) -> Array:
	var gisteren_lijn := {}
	var gisteren_kamer := {}
	for k in gespeeld.keys():
		if int(gespeeld[k]) == dag - 1:
			gisteren_lijn[HotelLeerlijnen.van(str(k))] = 1
			var kamer := str(kamers.get(str(k), ""))
			if not kamer.is_empty():
				gisteren_kamer[kamer] = 1
	var sleutels: Array = []
	for id in ids:
		var sid := str(id)
		var laatst := int(gespeeld.get(sid, 0))
		sleutels.append([
			1 if laatst > 0 else 0,
			laatst,
			1 if gisteren_lijn.has(HotelLeerlijnen.van(sid)) else 0,
			1 if gisteren_kamer.has(str(kamers.get(sid, ""))) else 0,
			_lot(dag, sid),
			sid])
	sleutels.sort_custom(func(a, b) -> bool:
		for i in 5:
			if a[i] != b[i]:
				return a[i] < b[i]
		return str(a[5]) < str(b[5]))
	var rij: Array = []
	for r in sleutels:
		rij.append(r[5])
	return rij

## The day's lot of one game, in [0, 1): one step of the frozen core's
## mulberry32 seeded with the id's hash and the day.
static func _lot(dag: int, id: String) -> float:
	return Sommen.Prng.new(id.hash() ^ (dag * 0x9E3779B1)).volgende()

## Stable sort on `_bord_prio`: the index breaks every tie, so the menu order
## of the ordinary chips survives.
static func _stabiel_op_prio(lijst: Array) -> Array:
	var paren: Array = []
	for i in lijst.size():
		paren.append([_bord_prio(lijst[i]), i, lijst[i]])
	paren.sort_custom(func(a, b) -> bool:
		if a[0] != b[0]:
			return a[0] < b[0]
		return a[1] < b[1])
	var uit: Array = []
	for p in paren:
		uit.append(p[2])
	return uit
