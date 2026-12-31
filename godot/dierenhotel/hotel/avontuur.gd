class_name Avontuur
extends RefCounted
## Het avontuur (owner, 2026-12-28: "Ik wil er graag ook een soort van avontuur
## van maken, met progressie dat het kind steeds hoger op in het hotel kan
## komen … en meer unlockables and rewards for het succesvol halen van games").
##
## The hotel opens room by room.  Six rooms are open from the first minute —
## everything the day's loop needs (`START`) — and nineteen more open one after the
## other (`STAPPEN`), each when the child has EARNED that many stars.  A star is
## a turn brought to its end (`SpelCtx.taak_klaar`, the check-in, the bill, the
## basket), and a turn only ends after right answers (R2): playing opens doors,
## being quick or flawless does not (contract rule 1).
##
## STARS EARNED, not stars owned: the furniture book SELLS stickers for stars
## (`games/meubels`, "versiering"), so the ⭐ badge can go down.  The adventure
## keeps its own count that only goes up (`ster`, fed by `Econ.sterren` for
## every star that comes in), and everything it says to the child is "nog N ⭐"
## — how many are still to earn — never a total that could disagree with the
## badge.
##
## The save field `s.avontuur = {ster, open, vrij, nieuw[, onbezocht]}`:
##   ster   stars earned since the hotel began (≥ 0, only ever up);
##   open   the rooms of `STAPPEN` that are open, in the order they opened;
##   vrij   the parents' switch "🔓 Alle kamers open" — every room, no questions;
##   onbezocht  every opened room the child has not been in yet (the map marks
##          them with ✨; when one is visited `nieuw` moves on to the next);
##   nieuw  the room opened last that the child has not walked into yet: its
##          door or the lift pulses and its games come first on the board.
## Counting is static and takes the save dictionary, like `Plakboek`; what
## happens on the glass when a room opens is `Hotel`'s (`Hotel.avontuur_stap`).
##
## `aan` is the switch of the whole thing for this run of the program: the test
## runner turns it OFF before every test (every room open, as the hotel was
## before 2026-12-28), `Proef.avontuur_aan()` turns it on for a test about it.

static var aan := true

## Open from the start: the desk and the lift up to the corridor, the two
## bedrooms the check-in fills, the kitchen of the food cart and the garden of
## the tub — every wish the hotel resolves itself (bed, food, play, bath) and
## the bill happen here.
const START := ["receptie", "gang", "kamer1", "kamer2", "keuken", "tuin"]

## The nineteen steps (nine until 2026-12-31), in the order they open.  `ster`: stars earned.  `munten`:
## the present in the purse when it opens.  `stuk`: a wardrobe piece no stall
## sells, for every guest from then on (2026-12-28, later that day: EVERY room
## gives one now — a swim ring at the pool, dungarees in the glass house, an
## apron in the bakery, pyjamas from the laundry, a backpack for the shops, a
## cape in the play room, wings in the music room).  `feest`: the firework at
## the top.
## A room opens only after a room that leads to it (`bereikbaar`, tested
## against `Rooms.buren`): the pool and the glass house lie behind the garden,
## the post room behind the glass house, the bakery behind the kitchen; then
## the lift goes on — down to the cellar first, then a floor higher each time,
## the music room behind the play room, and the roof.  2026-12-31: ten rooms more,
## four of them BETWEEN the nine — whose stars stayed what they were — so that a
## child sees something new soon, and six over the roof: the fair and the circus
## behind it, then a slim tower through the clouds up to the rocket.
const STAPPEN := [
	{"kamer": "zwembad", "ster": 4, "munten": 5, "stuk": "zwemband"},
	{"kamer": "kas", "ster": 9, "munten": 5, "stuk": "tuinbroek"},
	{"kamer": "liftkamer", "ster": 12, "munten": 6, "stuk": "bouwhelm"},
	{"kamer": "postkamer", "ster": 15, "munten": 8, "stuk": "medaille"},
	{"kamer": "aquarium", "ster": 19, "munten": 6, "stuk": "duikfles"},
	{"kamer": "bakkerij", "ster": 22, "munten": 8, "stuk": "schort"},
	{"kamer": "wasserij", "ster": 30, "munten": 10, "stuk": "pyjama"},
	{"kamer": "kelder", "ster": 35, "munten": 8, "stuk": "koffertje"},
	{"kamer": "winkels", "ster": 40, "munten": 15, "stuk": "rugzak"},
	{"kamer": "badhuis", "ster": 46, "munten": 8, "stuk": "handdoek"},
	{"kamer": "speelzaal", "ster": 52, "munten": 10, "stuk": "cape"},
	{"kamer": "muziekkamer", "ster": 65, "munten": 10, "stuk": "vleugeltjes"},
	{"kamer": "dakterras", "ster": 80, "munten": 20, "stuk": "sterrenkroon", "feest": true},
	{"kamer": "kermis", "ster": 90, "munten": 12, "stuk": "suikerspin"},
	{"kamer": "circus", "ster": 100, "munten": 12, "stuk": "clownskraag"},
	{"kamer": "glijbaan", "ster": 110, "munten": 15, "stuk": "duikbril"},
	{"kamer": "klokzolder", "ster": 120, "munten": 15, "stuk": "zakhorloge"},
	{"kamer": "berghut", "ster": 130, "munten": 15, "stuk": "skis"},
	{"kamer": "raketbasis", "ster": 140, "munten": 25, "stuk": "ruimtepak", "feest": true},
]

## "het zwembad", "de kas": the room's name as a sentence says it.
const HET := {"zwembad": 1, "dakterras": 1, "aquarium": 1, "badhuis": 1, "circus": 1}

## The career (stars earned): a title on the hotel's tile of the start sheet.
const RANGEN := [
	{"ster": 0, "icoon": "🧺", "naam": "Hulpje"},
	{"ster": 10, "icoon": "🧳", "naam": "Piccolo"},
	{"ster": 25, "icoon": "🔑", "naam": "Portier"},
	{"ster": 45, "icoon": "🛎️", "naam": "Receptionist"},
	{"ster": 62, "icoon": "🏅", "naam": "Chef"},
	{"ster": 80, "icoon": "👑", "naam": "Directeur"},
	{"ster": 110, "icoon": "🔭", "naam": "Torenwachter"},
	{"ster": 140, "icoon": "🚀", "naam": "Astronaut"},
]

## The last goal: the rocket at the top of the slim tower.  The roof keeps its
## firework (`feest`); here the rocket itself goes up (`UiAvontuurBanner`).
const TOP := "raketbasis"

## The ten rooms of 2026-12-31.  A hotel from before the adventure keeps every
## room its stars reach without a word, because those rooms were never shut
## (`vul_aan`) — but these it never saw: they open like a room opens, with the
## words and the present, at its first quiet moment.
const NIEUW_1231 := ["liftkamer", "aquarium", "kelder", "badhuis", "kermis", "circus",
	"glijbaan", "klokzolder", "berghut", "raketbasis"]

## A room's cup: every game of it has its sticker (bronze), its silver rim
## (silver) or its gold rim (gold) — `Plakboek.graad`, the lowest of the room.
const BEKER := ["", "🥉", "🥈", "🥇"]
const BEKER_NAAM := ["", "brons", "zilver", "goud"]

# ------------------------------------------------------------------- lezen

static func vers() -> Dictionary:
	return {"ster": 0, "open": [], "vrij": false, "nieuw": ""}

## The adventure of `s`, or a fresh one — never written back (a reader).
static func van(s: Dictionary) -> Dictionary:
	var a = s.get("avontuur", null)
	if typeof(a) == TYPE_DICTIONARY:
		return a
	return vers()

## ... made when it is not there yet (a writer).
static func _eigen(s: Dictionary) -> Dictionary:
	var a = s.get("avontuur", null)
	if typeof(a) != TYPE_DICTIONARY:
		a = vers()
		s["avontuur"] = a
	return a

## The step of room `kamer`, `{}` for a room that is no step (a start room, or
## a room built after this table: open).
static func stap(kamer: String) -> Dictionary:
	for st in STAPPEN:
		if str(st["kamer"]) == kamer:
			return st
	return {}

## The stars a room asks for; 0 for a room that is always open.
static func prijs(kamer: String) -> int:
	return int(stap(kamer).get("ster", 0))

## Does the adventure decide anything in `s` — on, and not the parents' switch?
static func telt(s: Dictionary) -> bool:
	return aan and not bool(van(s).get("vrij", false))

static func is_vrij(s: Dictionary) -> bool:
	return bool(van(s).get("vrij", false))

## Stars earned since the hotel began.
static func sterren(s: Dictionary) -> int:
	return int(van(s).get("ster", 0))

## May the child, a guest, a wish, a game be in room `kamer`?
static func is_open(s: Dictionary, kamer: String) -> bool:
	if not telt(s):
		return true
	var st := stap(kamer)
	if st.is_empty():
		return true
	return (van(s).get("open", []) as Array).has(kamer)

## The rooms of `STAPPEN` that are still shut, in the order they will open.
static func dicht(s: Dictionary) -> Array[String]:
	var uit: Array[String] = []
	if not telt(s):
		return uit
	var open: Array = van(s).get("open", [])
	for st in STAPPEN:
		if not open.has(str(st["kamer"])):
			uit.append(str(st["kamer"]))
	return uit

## The room that opens next, "" when the whole hotel is open.
static func volgende(s: Dictionary) -> String:
	var lijst := dicht(s)
	return "" if lijst.is_empty() else lijst[0]

## Stars still to earn before `kamer` opens; 0 for an open room.
static func nog(s: Dictionary, kamer: String) -> int:
	if is_open(s, kamer):
		return 0
	return maxi(0, prijs(kamer) - sterren(s))

## How far the child is on the way to `kamer`, 0..1, measured from the step
## before it (so the bar starts empty after every opening).
static func voortgang(s: Dictionary, kamer: String) -> float:
	var doel := prijs(kamer)
	if doel <= 0 or is_open(s, kamer):
		return 1.0
	var vanaf := 0
	for st in STAPPEN:
		if int(st["ster"]) < doel:
			vanaf = maxi(vanaf, int(st["ster"]))
	var heb := sterren(s)
	return clampf(float(heb - vanaf) / float(maxi(1, doel - vanaf)), 0.0, 1.0)

## The shut rooms whose stars are in: they open at the next quiet moment
## (`Hotel.avontuur_stap`).  In table order.
static func rijp(s: Dictionary) -> Array[String]:
	var uit: Array[String] = []
	var heb := sterren(s)
	for kamer in dicht(s):
		if prijs(kamer) <= heb:
			uit.append(kamer)
	return uit

## The room opened last that the child has not walked into yet, "" for none.
static func nieuw(s: Dictionary) -> String:
	if not telt(s):
		return ""
	return str(van(s).get("nieuw", ""))

## "het zwembad" / "de kas".
static func met_lidwoord(kamer: String) -> String:
	var r = Rooms.get_kamer(kamer)
	var naam := kamer if r == null else str(r.naam)
	return "%s %s" % ["het" if HET.has(kamer) else "de", naam.to_lower()]

## The wardrobe pieces the adventure has given so far: the `stuk` of every
## open step (also with the parents' switch on, and for a hotel from before
## the adventure whose rooms were opened by `vul_aan`).
static func stukken(s: Dictionary) -> Array[String]:
	var uit: Array[String] = []
	var open: Array = van(s).get("open", [])
	for st in STAPPEN:
		var stuk := str(st.get("stuk", ""))
		if not stuk.is_empty() and open.has(str(st["kamer"])):
			uit.append(stuk)
	return uit

## Is room `naar` reachable from the rooms in `open` (ids) through one door or
## one lift ride?  What makes an order of steps a possible one.
static func bereikbaar(open: Array, naar: String) -> bool:
	for van_kamer in open:
		if Rooms.buren(str(van_kamer)).has(naar):
			return true
	return false

# ----------------------------------------------------------------- de rang

## The rank at `ster` stars earned: `{ster, icoon, naam, nr}`.
static func rang_bij(ster: int) -> Dictionary:
	var uit: Dictionary = RANGEN[0]
	var nr := 0
	for i in RANGEN.size():
		if ster >= int(RANGEN[i]["ster"]):
			uit = RANGEN[i]
			nr = i
	var r := uit.duplicate()
	r["nr"] = nr
	return r

static func rang(s: Dictionary) -> Dictionary:
	return rang_bij(sterren(s))

## "🧳 Piccolo"
static func rang_tekst(s: Dictionary) -> String:
	var r := rang(s)
	return "%s %s" % [str(r["icoon"]), str(r["naam"])]

# --------------------------------------------------------------- de bekers

## The games of room `kamer` that have a sticker (`Plakboek.telt`).
static func spellen_van(kamer: String) -> Array[String]:
	var uit: Array[String] = []
	for id in Plakboek.spellen():
		if Plakboek.kamer(id) == kamer:
			uit.append(id)
	return uit

## The cup of room `kamer`: 0 none, 1 bronze (every game of it has its
## sticker), 2 silver (every one its silver rim), 3 gold.  Pure counting on the
## album; a room without games has no cup.
static func beker(s: Dictionary, kamer: String) -> int:
	var lijst := spellen_van(kamer)
	if lijst.is_empty():
		return 0
	var laagst := 3
	for id in lijst:
		laagst = mini(laagst, Plakboek.graad(Plakboek.beurten(s, id)))
	return laagst

static func beker_icoon(graad: int) -> String:
	return str(BEKER[clampi(graad, 0, 3)])

## Cups in the hotel: `[bronze or better, silver or better, gold]`.
static func bekers(s: Dictionary) -> Array[int]:
	var uit: Array[int] = [0, 0, 0]
	for kamer in Rooms.lijst():
		var b := beker(s, kamer)
		for i in 3:
			if b > i:
				uit[i] += 1
	return uit

# ----------------------------------------------------------------- schrijven

## `n` stars came in (`Econ.sterren`, n > 0): the adventure's own count.
## Returns the count after.
static func ster_erbij(s: Dictionary, n: int) -> int:
	var a := _eigen(s)
	if n > 0:
		a["ster"] = int(a.get("ster", 0)) + n
	return int(a.get("ster", 0))

## Room `kamer` opens: on the list and the `nieuw` one.  Returns its step
## (`{}` when it was open already or is no step) — the caller gives what the
## step promises (`munten`), once, because only a room that was shut gets here.
static func open_kamer(s: Dictionary, kamer: String) -> Dictionary:
	var st := stap(kamer)
	if st.is_empty():
		return {}
	var a := _eigen(s)
	var open: Array = a.get("open", [])
	if open.has(kamer):
		return {}
	open.append(kamer)
	a["open"] = open
	a["nieuw"] = kamer
	var wacht: Array = a.get("onbezocht", [])
	if not wacht.has(kamer):
		wacht.append(kamer)
	a["onbezocht"] = wacht
	return st

## The child walked into `kamer`: it is not the new room any more.
static func bezocht(s: Dictionary, kamer: String) -> bool:
	var a = s.get("avontuur", null)
	if typeof(a) != TYPE_DICTIONARY or kamer.is_empty():
		return false
	var wacht: Array = a.get("onbezocht", [])
	var stond := wacht.has(kamer) or str(a.get("nieuw", "")) == kamer
	if not stond:
		return false
	wacht.erase(kamer)
	if wacht.is_empty():
		a.erase("onbezocht")
	else:
		a["onbezocht"] = wacht
	# six rooms at once: the doors go on pointing, at the next one nobody saw yet
	if str(a.get("nieuw", "")) == kamer:
		a["nieuw"] = "" if wacht.is_empty() else str(wacht[0])
	return true

## The open rooms the child has not been in yet: the map marks them.
static func onbezocht(s: Dictionary) -> Array:
	if not telt(s):
		return []
	return van(s).get("onbezocht", [])

## The parents' switch.  Switching it OFF again keeps what was in use while it
## was on (`gebruikt`): nobody is locked out of the room he stands in, and no
## wish points at a shut door.
static func zet_vrij(s: Dictionary, vrij: bool) -> void:
	var a := _eigen(s)
	if not vrij and bool(a.get("vrij", false)):
		var open: Array = a.get("open", [])
		for kamer in gebruikt(s):
			if not stap(kamer).is_empty() and not open.has(kamer):
				open.append(kamer)
		a["open"] = _op_volgorde(open)
	a["vrij"] = vrij

# ------------------------------------------------------------------ opslag

## Every save passes `State.ontleed()`, and so this.  `had_veld`: the document
## carried the field at all.
##   * no field — a hotel from before the adventure: `vul_aan`, so that an
##     existing child loses nothing;
##   * a field — cleaned: a whole number of stars ≥ 0, the open rooms that are
##     steps (each once, in table order), a boolean, a `nieuw` that is open.
static func normaliseer(d: Dictionary, had_veld: bool) -> void:
	var a = d.get("avontuur", null)
	if not had_veld or typeof(a) != TYPE_DICTIONARY:
		d["avontuur"] = vul_aan(d)
		return
	var ster := 0
	var ruw = a.get("ster", 0)
	if typeof(ruw) == TYPE_INT or typeof(ruw) == TYPE_FLOAT:
		ster = maxi(0, int(ruw))
	var open: Array = []
	var ruw_open = a.get("open", [])
	if typeof(ruw_open) == TYPE_ARRAY:
		for k in ruw_open:
			if not stap(str(k)).is_empty() and not open.has(str(k)):
				open.append(str(k))
	var vrij := typeof(a.get("vrij")) == TYPE_BOOL and bool(a.get("vrij"))
	var nw := str(a.get("nieuw", "")) if typeof(a.get("nieuw")) == TYPE_STRING else ""
	if not open.has(nw):
		nw = ""
	var wacht: Array = []
	if typeof(a.get("onbezocht")) == TYPE_ARRAY:
		for k in a["onbezocht"]:
			if open.has(str(k)) and not wacht.has(str(k)):
				wacht.append(str(k))
	d["avontuur"] = {"ster": ster, "open": open, "vrij": vrij, "nieuw": nw}
	# only when there are any: a save from before 2026-12-31 stays as it was
	if not wacht.is_empty():
		d["avontuur"]["onbezocht"] = wacht

## The adventure of a hotel from before it: the stars it has count as earned,
## every room those stars reach is open, and so is every room it demonstrably
## used (`gebruikt`).  No present, no banner: these rooms were never shut.  The
## rooms built later (`NIEUW_1231`) are left to `Hotel.avontuur_stap`, which
## opens them with both.
static func vul_aan(d: Dictionary) -> Dictionary:
	var a := vers()
	var ruw = d.get("sterren", 0)
	var ster := 0
	if typeof(ruw) == TYPE_INT or typeof(ruw) == TYPE_FLOAT:
		ster = maxi(0, int(ruw))
	a["ster"] = ster
	var open: Array = []
	for st in STAPPEN:
		if int(st["ster"]) <= ster and not NIEUW_1231.has(str(st["kamer"])):
			open.append(str(st["kamer"]))
	for kamer in gebruikt(d):
		if not stap(kamer).is_empty() and not open.has(kamer):
			open.append(kamer)
	a["open"] = _op_volgorde(open)
	return a

## The rooms save `d` shows in use: a game of the room played to its end (the
## day menu's `gespeeld`, the album), a piece of furniture or a decoration
## standing there, a guest there or with a wish or a bed there, the camera.
## Room ids as the save names them; a caller keeps the ones that are steps.
static func gebruikt(d: Dictionary) -> Array[String]:
	var uit: Array[String] = []
	var zet := func(kamer) -> void:
		var k := str(kamer) if typeof(kamer) == TYPE_STRING else ""
		if not k.is_empty() and not uit.has(k):
			uit.append(k)
	var gespeeld = d.get("gespeeld", {})
	if typeof(gespeeld) == TYPE_DICTIONARY:
		for id in (gespeeld as Dictionary).keys():
			zet.call(str(Games.definitie(str(id)).get("kamer", "")))
	var album = d.get("plakboek", null)
	if typeof(album) == TYPE_DICTIONARY and typeof(album.get("spel")) == TYPE_DICTIONARY:
		for id in (album["spel"] as Dictionary).keys():
			zet.call(str(Games.definitie(str(id)).get("kamer", "")))
	var meubels = d.get("meubels", [])
	if typeof(meubels) == TYPE_ARRAY:
		for m in meubels:
			if typeof(m) == TYPE_DICTIONARY:
				zet.call(m.get("kamer", ""))
	var dieren: Array = []
	if typeof(d.get("gasten")) == TYPE_ARRAY:
		dieren.append_array(d["gasten"])
	if typeof(d.get("nieuweGast")) == TYPE_DICTIONARY:
		dieren.append(d["nieuweGast"])
	for g in dieren:
		if typeof(g) != TYPE_DICTIONARY:
			continue
		zet.call(g.get("kamer", ""))
		zet.call(g.get("waar", ""))
		# a wish that is still open sends the child to its room
		var wens := str(g.get("behoefte", ""))
		if wens == "zwemmen":
			zet.call("zwembad")
		elif wens == "souvenir":
			zet.call("winkels")
	zet.call(d.get("kamerNu", ""))
	return uit

## `open` in the order of the table.
static func _op_volgorde(open: Array) -> Array:
	var uit: Array = []
	for st in STAPPEN:
		if open.has(str(st["kamer"])):
			uit.append(str(st["kamer"]))
	return uit
