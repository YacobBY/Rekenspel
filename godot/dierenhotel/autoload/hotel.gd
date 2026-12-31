extends Node
## Hotel — the day, the wishes, check-in, the prikbord and the HUD.  Autoload #10.
## Port of `demos/dierenhotel/hotel.js` (world.md §3).
##
## This is the only module that knows what a DAY is.  Everything else answers
## questions: `Rooms` where things stand, `World` where the animals are, `State`
## what is saved, `Econ` what a bill costs.  The hotel decides when a guest
## wants something, who may want it, and what the child sees on the board.
##
## Three rules from HOTEL.md §9 are load-bearing here and are marked in the
## code where they are enforced:
##   * a pictogram NEVER appears without its word (`wens_woord`);
##   * nothing decays and nobody is punished — a waiting animal waits happily;
##   * a star is for taking part, so the hotel gives one for a bed, for feeding,
##     for playing and for a finished bill — never for a right answer.
##
## The board, the bill and the guest bookkeeping live next door:
## `res://hotel/prikbord.gd`, `res://hotel/rekening.gd`, `autoload/state.gd`.

signal hud_veranderd()
signal bord_veranderd()
signal dag_veranderd(dag: int)
signal checkin_veranderd()
signal avond_veranderd()
signal brief_gereed(brief: Dictionary)
## The child tapped the lift in `kamer`: the shell opens its panel of floors
## (`scenes/main.gd::_lift`, the tower of the map under the lift's title).
signal lift_gevraagd(kamer: String)
## The adventure (`hotel/avontuur.gd`, 2026-12-28): room `kamer` opened just now.
signal kamer_geopend(kamer: String)

## The short word that goes next to the pictogram (world.md §3.2).  An icon
## without a word is unreadable for a six-year-old, so an unknown need falls
## back to its own name and complains exactly once.
const WENSWOORD := {"eten": "eten", "kamer": "bed", "bad": "bad",
	"spelen": "spelen", "zwemmen": "zwemmen", "souvenir": "souvenir"}
## What makes a wish fulfilled: a bed for 🛏, `gegeten` for 🍪, `blij` for the rest.
const WENS_BLIJ := {"bad": 1, "spelen": 1, "zwemmen": 1, "souvenir": 1}
## The wishes the hotel resolves itself — they need no game at all.
const HOTEL_WENS := {"kamer": 1, "eten": 1, "spelen": 1}
## A wave-2 wish that is bound to one fixed game.
const WENS_SPEL := {"bad": "tobbe"}
const NIEUWE_WENS := ["zwemmen", "souvenir"]

const RONDE_NAAM := {"ochtend": "☀️ Ochtendronde", "avond": "🌙 Avondronde",
	"vrij": "🐾 Vrij spelen"}

## world.md §7.8, verbatim.  The letter sheet is drawn by `Ui` (W3), but the
## words are the hotel's: `briefOpMuur` and `brievenMuur` live in `hotel.js`.
## They sit here as constants so the shell has one place to read them from and
## the string test has one place to check.
const POST := {
	"titel": "💌 Er is post!",
	"knop": "Hang de brief op de muur 📌",
	"toast": "💌 Aan de muur!",
}
const BRIEVENMUUR := {
	"titel": "💌 De brievenmuur",
	"uitleg": "Hier komen de bedankjes van de families die hun dier bij jou lieten slapen.",
	"hint": "Laat een gast zijn nachten uitslapen en reken netjes af — dan komt er post.",
	"sluiten": "Sluiten",
}

const EIGENAAR := "hotel"
const BORD := "bord"
const BORD_LEEG := "Speel lekker rond"
const AVOND := "avond"
const CHECKIN := "checkin"

## The check-in's third step (owner, 2026-09-24: "Je moet bij bellen van het
## dier een kamer voor het dier kiezen"): a room, not a bed.  The beds that room
## needs are the game `bedden` ("Verdeel bedden over de kamers"), which starts
## the moment a room is chosen.  "Welke kamer voor Stampertje?" is 4 words and
## 28 characters on the longest guest name (HOTEL.md §9).
const KAMER_VRAAG := "Welke kamer voor %s?"
const KAMER_TITEL := "kies een kamer"
const BEDDEN_SPEL := "bedden"
## The bell when no bedroom can take one more guest (world.md §7.4).
const BEL_VOL := "alle kamers vol"
## The beds sum at the desk when the beds game cannot start — the beds game's
## own words (games/bedden/spel.gd), ≤ 8 words and ≤ 40 characters.
const BED_NIEMAND := "%s slaapt nog niemand"
const BED_EEN := "%s slaapt al 1 dier"
const BED_VEEL := "%s slapen al %d dieren"
const BED_ERBIJ := "%s komt erbij. Hoeveel bedden?"
## The beds sum from groep 4 on (end of groep 4, owner 2026-11-15), when the
## other bedroom has sleepers: the whole hotel with him, minus that room —
## "Met Stampertje slapen er 9 dieren" (6 / 33) / "Kamer 2 heeft 4. Hoeveel in
## kamer 1?" (7 / 36), `9 − 4 =`.  The answer is still the beds of his room.
const BED_HOTEL := "Met %s slapen er %d dieren"
const BED_ANDERS := "%s heeft %d. Hoeveel in %s?"

## The check-in's food from groep 4 on (end of groep 4, owner 2026-11-15).
## Question 1 is a table: every guest eats the same portion today —
## "Elke gast eet 7 scheppen per dag" (7 / 32) / "Met Stampertje: 9 gasten.
## Hoeveel samen?" (6 / 40), `9 × 7 =`.  Question 2 adds two bags across the
## ten and compares: "Elke dag eten de gasten 63 scheppen" / "📦 Twee zakken
## voer: 35 en 28. Genoeg?" (8 / 37), `35 + 28`.  Groep 3 keeps the real
## scoops of the guests and the cupboard (`init_checkin`).
const CI_PER := "Elke gast eet %s per dag"
## Since 2026-12-06 (owner: "het is niet duidelijk wat je precies moet doen in
## een som") the card asks its question FIRST and the second line names both
## numbers of the sum in the order of the sum: "🥄 Hoeveel scheppen eten ze per
## dag?" (6 / 33) / "Met Stampertje: 9 gasten, elk 10" (6 / 32), `9 × 10 =`.
const CI_VRAAG := "Hoeveel scheppen eten ze per dag?"
const CI_GASTEN := "Met %s: %s, elk %d"
const CI_ZAKKEN := "📦 Twee zakken voer: %d en %d. Genoeg?"
## The portion per guest: every table to 10 in groep 4 (2, 3, 4, 5 and 10
## first), the hard tables in groep 5 — never easier than groep 4.
const CI_TAFELS_4 := [2, 3, 4, 5, 10, 6, 7, 8, 9]
const CI_TAFELS_5 := [6, 7, 8, 9, 4, 3]
## How far the two bags are off what is needed (0 = exactly enough).
const CI_VERSCHIL := [-4, -2, -1, 0, 0, 1, 2, 4]
## Question 2 needs at least this many scoops (more days when one is less), so
## the two bags are two-digit numbers.
const CI_MIN := 34
## "🥄 In 3 dagen eten ze 45 scheppen" (7 words) when the bags last more days.
const CI_DAGEN := "In %d dagen eten ze %s"

var _bord_open := false
var _bord_blad = null          ## the open board sheet (UiBlad), or null
var _dag_bericht: Array = []
var _prikbord: HotelPrikbord = null
var _ci_kaart = null
var _wens_klacht := {}
var _spel_taak: Dictionary = {}
var _herstelt := false         ## busy replaying the furniture: do not save back

func _ready() -> void:
	_prikbord = HotelPrikbord.new()
	_bouw_spel_taak()
	Econ.rekening_klaar.connect(_rekening_klaar)
	# "Boef komt eraan": refreshed with every drawn frame and every room change,
	# and so is "👀 Volg" — a room change that was not the walk's own ends it
	World.getekend.connect(_volg_stap)
	World.getekend.connect(komt_eraan)
	World.getekend.connect(_balie_camera)
	World.kamer_veranderd.connect(func(_k: String) -> void:
		if not _volgt_zelf:
			stop_volgen()
		komt_eraan())
	# every furniture change, whoever made it, lands in the save at once
	Rooms.kamers_veranderd.connect(bewaar_inrichting)

# ------------------------------------------------------------------ opstart

## Called by the shell once the save has been read and the layers registered.
func start() -> void:
	_meld_rij.clear()
	# the adventure: the camera never wakes up behind a door that is shut
	if not kamer_open(str(State.s["kamerNu"])):
		State.s["kamerNu"] = "receptie"
	herstel_wereld()
	# what the adventure gave so far lies in every guest's wardrobe (a hotel
	# from before the adventure gets it here, without putting anything on)
	for g in State.s["gasten"]:
		avontuur_kast(g, false)
	bouw_taken(true)
	render()
	# No board at the start (owner, 2026-09-23: "laat niet het prikbord zien
	# als start. De gebruiker moet gewoon op de bel drukken"): the morning is
	# the pulsing bell; the board stays behind its button, with its badge.
	if Econ.rekening_bezig():
		Econ.herstel_rekening()          # a bill that was half counted
		_rekening_gast_naar_balie()
	elif State.s["checkin"] != null:
		paint_checkin()                  # a half-finished check-in goes first
	_avond_terug()

## A reload during the evening (play test 2026-12-17) comes back IN the
## evening: the lamp on, at the desk, the families that still go home — or
## `Morgen ▸` — as `toon_avond` draws them.  An open bill was put back above
## and keeps the desk to itself (`reken_af` wipes the families too); a
## half-finished check-in keeps the receptie as it is.
func _avond_terug() -> void:
	if str(State.s["ronde"]) != "avond":
		return
	World.zet_ding("balielamp", {"model": "lampaan"})
	if Econ.rekening_bezig() or State.s["checkin"] != null:
		return
	# no door or lift sound: the app just opened
	World.naar("receptie")
	State.s["kamerNu"] = "receptie"
	render()
	toon_avond()

## Put every guest back where the save says it was.
func herstel_wereld() -> void:
	World.vertrek_wis()                  # the save is the world: nobody walking out any more
	herstel_inrichting()                 # bought beds and furniture come first
	State.herstel_bedden()               # then every guest in a bed of his own
	World.zet_dag(int(State.s["dag"]))
	World.sync(alle_dieren())
	for g in State.s["gasten"]:
		var id := str(g["id"])
		if not str(g.get("bed", "")).is_empty() and not str(g.get("kamer", "")).is_empty():
			g["waar"] = g["kamer"]
			World.slaap(id, str(g["kamer"]), str(g["bed"]))
		else:
			if str(g.get("waar", "")).is_empty():
				g["waar"] = "receptie"
			var p := plek_van_behoefte(g)
			World.zet(id, str(g["waar"]), p.get("x", 0.0), p.get("z", 0.0))
	var nieuw = State.s["nieuweGast"]
	if nieuw != null:
		nieuw["waar"] = "receptie"
		var np := _balieplek()
		World.zet(str(nieuw["id"]), "receptie", np.get("x", 0.0), np.get("z", 0.0))
	World.naar(str(State.s["kamerNu"]))

## Replay every bought piece of furniture into the rooms (`herstelInrichting`
## of the HTML, world.md §1.8).  `Rooms.herstel()` on its own puts the rooms
## back to their BASE layout, so calling only that would throw away every bed
## and mat the child bought — the beds are the guest cap, so that would also
## silently shrink the hotel on every boot.
##
## The piece keeps its saved id, so `meubelNr` never hands out an id twice; a
## piece whose spot is taken (a room changed shape) is dropped from the save
## instead of being placed somewhere the child did not put it.
func herstel_inrichting() -> void:
	_herstelt = true
	Rooms.herstel()
	Rooms.zet_nr(int(State.s["meubelNr"]))
	var terug: Array = []
	for m in State.s["meubels"]:
		if typeof(m) != TYPE_DICTIONARY:
			continue
		var uit := Rooms.meubel_zet(str(m.get("kamer", "")), str(m.get("type", "")),
			float(m.get("x", NAN)), float(m.get("z", NAN)),
			int(m.get("rot", 0)), str(m.get("id", "")))
		if not uit.is_empty():
			terug.append(m)
	_herstelt = false
	State.s["meubels"] = terug
	State.s["meubelNr"] = Rooms.nr_stand()

## Mirror the rooms back into the save.  Hangs on `Rooms.kamers_veranderd`, so
## a game that buys a bed does not have to remember to save it (world.md §4.2).
func bewaar_inrichting() -> void:
	if _herstelt:
		return                            # we are the ones putting them back
	State.s["meubels"] = Rooms.meubels()
	State.s["meubelNr"] = Rooms.nr_stand()
	State.bewaar()

## Is there a button layer to draw on?  Headless (and before the shell has
## registered its layers) the hotel keeps all of its state and draws nothing.
func scherm_klaar() -> bool:
	return Ui.knoplaag != null and is_instance_valid(Ui.knoplaag)

# --------------------------------------------------------------------- HUD

## `Hotel.hud()` writes exactly five texts and nothing else (world.md §3.8).
func hud() -> void:
	hud_veranderd.emit()

## The five texts, so the shell has one place to read them from.
func hud_gegevens() -> Dictionary:
	return {
		"dag": int(State.s["dag"]),
		"munten": int(State.s["munten"]),
		"sterren": int(State.s["sterren"]),
		"brieven": (State.s["brieven"] as Array).size(),
		"ronde": ronde_naam(),
	}

func ronde_naam() -> String:
	return RONDE_NAAM.get(str(State.s["ronde"]), RONDE_NAAM["vrij"])

## The full repaint: the world says where an animal IS, we write that back,
## rebuild the board and lay out the hotel's own buttons.
func render() -> void:
	for g in State.s["gasten"]:
		var d = World.dier(str(g["id"]))
		if d != null:
			g["waar"] = d.kamer
	hud()
	var voor := _prikbord.kaart_afdruk()
	bouw_taken()
	hotspots()
	# is the board open and did something on it change?  Repaint at once, or a
	# card that is already done keeps hanging there.
	if _bord_open and _prikbord.kaart_afdruk() != voor:
		toon_bord()
	bord_veranderd.emit()
	# the adventure: a room whose stars are in opens now, if this is a quiet
	# moment (no game, no sum) — `avontuur_stap` says what a quiet moment is
	avontuur_stap()

## Go to a room by lift or through the doors: the ride on the camera is
## `World.naar`'s; the sound tells which — the lift hums up or down and
## chimes, a door creaks.
##
## A room the adventure has not opened yet is no place to go: the hotel says
## how many stars are still to earn (`zeg_slot`) and the camera stays.
func naar_kamer(id: String) -> void:
	if not Rooms.bestaat(id):
		return
	if not kamer_open(id):
		zeg_slot(id)
		return
	Avontuur.bezocht(State.s, id)      # the new room is new until you walk in
	var van := Rooms.etage(World.kamer_nu())
	var andere_etage := Rooms.etage(id) != van
	World.naar(id)
	State.s["kamerNu"] = id
	if andere_etage:
		Snd.lift(Rooms.etage(id) > van)
	else:
		Snd.deur()
	render()

# ------------------------------------------------------------- behoeften

func wens_woord(behoefte: String) -> String:
	if WENSWOORD.has(behoefte):
		return WENSWOORD[behoefte]
	if not _wens_klacht.has(behoefte):
		_wens_klacht[behoefte] = 1
		push_warning('behoefte "%s" heeft geen kort woord in WENSWOORD; het pictogram krijgt nu de naam van de behoefte als label (HOTEL.md §9).' % behoefte)
	return behoefte if not behoefte.is_empty() else "wens"

## Is this guest's wish already fulfilled?  One table, so `wens_af` and the
## wish bubbles can never drift apart.
func behoefte_klaar(g: Dictionary) -> bool:
	var b := str(g.get("behoefte", ""))
	if b == "kamer":
		return not str(g.get("bed", "")).is_empty()
	if b == "eten":
		return bool(g.get("gegeten", false))
	return bool(g.get("blij", false))

## Where does this animal belong with its wish? (world.md §3.2)
func plek_van_behoefte(g: Dictionary) -> Dictionary:
	var b := str(g.get("behoefte", ""))
	var kamer := str(g.get("kamer", ""))
	if b == "kamer" or kamer.is_empty():
		return _plek(0.375, 0.775)
	if b == "eten":
		var bakken := _slots(kamer, "bak")
		if bakken.is_empty():
			return {}
		return {"kamer": kamer, "x": bakken[0].get("sx", 0), "z": bakken[0].get("sz", 0)}
	if b == "bad":
		var t := _slot("tuin", "tobbe")
		if t.is_empty():
			return {}
		return {"kamer": "tuin", "x": int(t.get("x", 0)) - 14, "z": t.get("z", 0)}
	if b == "spelen":
		var m := decor_plek(kamer, "mand")
		if m.is_empty():
			return {}
		return {"kamer": str(m["kamer"]), "x": int(m["x"]) - 12, "z": m["z"]}
	if b == "zwemmen":
		return _zwem_plek(kamer)
	if b == "souvenir":
		# the souvenir stall is in the arcade since 2026-09-24 (it stood in the
		# garden): the guest waits at its counter, in the zone `kraam`
		var wk = Rooms.get_kamer("winkels")
		if wk != null and (wk.zones as Dictionary).has("kraam"):
			var z: Dictionary = wk.zones["kraam"]
			return {"kamer": "winkels",
				"x": JsGetal.rond((float(z["x0"]) + float(z["x1"])) / 2.0),
				"z": JsGetal.rond((float(z["z0"]) + float(z["z1"])) / 2.0)}
		return _tuin_plek(106, 58)
	return {}

## The start of the deck, just before the waterline.  The pool comes from
## another ticket; until it exists the animal simply waits in the garden.
func _zwem_plek(van_kamer: String) -> Dictionary:
	var zb = Rooms.get_kamer("zwembad")
	if zb == null or Rooms.pad(van_kamer, "zwembad").is_empty():
		return _tuin_plek(58, 106)
	# the deck BEFORE the waterline (`dek.start`), else just short of the pool
	if (zb.dek as Dictionary).has("start"):
		var st: Vector2 = zb.dek["start"]
		return {"kamer": "zwembad", "x": clampi(int(st.x), 4, zb.w - 4),
				"z": clampi(int(st.y), 4, zb.d - 4)}
	if (zb.bad as Dictionary).has("x0"):
		var bd: Dictionary = zb.bad
		return {"kamer": "zwembad", "x": clampi(int(bd["x0"]) - 6, 4, zb.w - 4),
				"z": clampi(JsGetal.rond((float(bd["z0"]) + float(bd["z1"])) / 2.0),
					4, zb.d - 4)}
	return {"kamer": "zwembad", "x": 12, "z": JsGetal.rond(zb.d / 2.0)}

## A quiet spot in the garden.  `Rooms.vrij_vak` only says whether a cell is
## free, so an occupied one is nudged to the nearest free wander place — the
## fallback for 🏊 and 🎁 as long as the pool and the arcade are not there.
func _tuin_plek(x: int, z: int) -> Dictionary:
	if Rooms.vrij_vak("tuin", x, z):
		return {"kamer": "tuin", "x": x, "z": z}
	var r = Rooms.get_kamer("tuin")
	if r == null:
		return {"kamer": "tuin", "x": x, "z": z}
	var beste := Vector2(x, z)
	var beste_af := INF
	for cel in r.vrij:
		if not Rooms.vrij_vak("tuin", cel["x"], cel["z"]):
			continue
		var af := absf(float(cel["x"]) - x) + absf(float(cel["z"]) - z)
		if af < beste_af:
			beste_af = af
			beste = Vector2(cel["x"], cel["z"])
	return {"kamer": "tuin", "x": JsGetal.rond(beste.x), "z": JsGetal.rond(beste.y)}

## The animal walks there itself and waits patiently — nothing decays.
func stuur_naar_behoefte(g: Dictionary) -> void:
	var p := plek_van_behoefte(g)
	if p.is_empty():
		return
	g["waar"] = p["kamer"]
	World.reis(str(g["id"]), str(p["kamer"]),
		{"x": p.get("x", 0), "z": p.get("z", 0), "na": "wacht"})

## "Somebody is waiting here": how many guests need something from you in this
## room?  A fulfilled wish does not count, and neither does a wish with nowhere
## to go — otherwise a bubble hangs where nothing can be done.
func wacht_in(kamer_id: String) -> int:
	var n := 0
	for g in State.s["gasten"]:
		if behoefte_klaar(g):
			continue
		var p := plek_van_behoefte(g)
		if not p.is_empty() and str(p["kamer"]) == kamer_id:
			n += 1
	if kamer_id == "receptie" and State.s["nieuweGast"] != null:
		n += 1
	return n

## Every guest in the hotel plus the one standing at the desk.
func alle_dieren() -> Array:
	var l: Array = (State.s["gasten"] as Array).duplicate()
	if State.s["nieuweGast"] != null:
		l.append(State.s["nieuweGast"])
	return l

func gast_bij_id(id: String) -> Dictionary:
	var nieuw = State.s["nieuweGast"]
	if nieuw != null and str(nieuw.get("id", "")) == id:
		return nieuw
	return State.gast_van(id)

## `Hotel.wensAf(gastId, welke)` = `ctx.wereld.behoefteKlaar`.  No star: the
## game hands that out itself with `ctx.taak_klaar`.
func wens_af(gast_id: String, welke: String = "") -> bool:
	var g := gast_bij_id(gast_id)
	if g.is_empty():
		return false
	var b := welke if not welke.is_empty() else str(g.get("behoefte", ""))
	if b == "eten":
		g["gegeten"] = true
	elif WENS_BLIJ.has(b):
		g["blij"] = true
	elif b == "kamer":
		# architecture.md §13 Q-X1-8: only a bed resolves 'kamer', so asking
		# for it from a game is a programming error instead of a silent false.
		push_warning("Hotel.wens_af(%s, 'kamer'): alleen wijs_bed() lost een bed in" % gast_id)
		return false
	Hits.weg("wens_" + str(g["id"]))
	World.hartjes(str(g["id"]))        # a wish come true: hearts rise round him
	State.bewaar()
	render()
	return true

# --------------------------------------------------------- welke wens mag

func _spel_wil(def: Dictionary, type: String) -> bool:
	var w = def.get("wens", null)
	if w == null:
		return false
	if w is String:
		return w == type
	if w is Array:
		return (w as Array).has(type)
	return false

func _speelbaar(id: String) -> bool:
	var def := Games.definitie(id)
	return not def.is_empty() and not bool(def.get("stub", false)) and Games.ontgrendeld(id)

## A 🏊 or 🎁 bubble can never appear without a game that fulfils it.
func wens_mogelijk(type: String) -> bool:
	if HOTEL_WENS.has(type):
		return true
	if WENS_SPEL.has(type) and _speelbaar(str(WENS_SPEL[type])):
		return true
	for id in Games.lijst():
		if _spel_wil(Games.definitie(id), type) and _speelbaar(id):
			return true
	return false

func bad_mogelijk() -> bool:
	return wens_mogelijk("bad")

## The guest whose turn it is for the tub.  architecture.md §13 Q-X1-7 changes
## the HTML's `gasten[0]` into the wish rotation, so every guest gets a turn.
func bad_gast(ook_als := false) -> Dictionary:
	for g in State.s["gasten"]:
		if str(g.get("behoefte", "")) == "bad" and (ook_als or not g.get("blij", false)):
			return g
	return {}

## `nieuweWensen(badBeurt)` — only ever run from `morgen()` (world.md §3.2).
## Every guest gets every wish in turn, at most one outing a day (two above
## four guests), so 🍪 stays the ordinary morning bubble.
func nieuwe_wensen(bad_beurt: bool) -> Dictionary:
	var uit := {}
	var dag := int(State.s["dag"])
	if posmod(dag, 2) == 0:
		return uit                              # even days belong to the tub
	var kan: Array = []
	for t in NIEUWE_WENS:
		if wens_mogelijk(t):
			kan.append(t)
	if kan.is_empty():
		return uit
	var kies: Array = []
	var gasten: Array = State.s["gasten"]
	for i in gasten.size():
		var g: Dictionary = gasten[i]
		if str(g.get("bed", "")).is_empty():
			continue
		if bad_beurt and i == 0:
			continue
		kies.append(g)
	if kies.is_empty():
		return uit
	var hoeveel := 2 if gasten.size() > 4 else 1
	@warning_ignore("integer_division")
	var beurt := (dag - 1) / 2                  # 0, 1, 2, ...
	var ring := maxi(kies.size(), 2)
	for k in hoeveel:
		var c := beurt * hoeveel + k
		var i := posmod(c, ring)
		if i >= kies.size():
			continue
		var g: Dictionary = kies[i]
		@warning_ignore("integer_division")
		var w: int = posmod(c / ring, kan.size())
		if not uit.has(str(g["id"])):
			uit[str(g["id"])] = kan[w]
	return uit

# ------------------------------------------------------------------- morgen

## world.md §3.1, the eight steps in order.  This is the only place `dag` moves.
func morgen() -> void:
	var b: Array = []
	# yesterday's moon and family bubbles go, or you could tap them again and
	# skip a day without an evening round
	Hits.wis_eigenaar(AVOND)
	# a guest still walking out through the front door went home overnight, and
	# the desk waits for nobody (levendig, `World.vertrek`)
	World.vertrek_wis()
	bord_dicht()
	# Nobody wants to play when the day begins, so the basket's card goes; a
	# missed basket question stays in its drawer and comes back unchanged.  An
	# open check-in and an open bill are not touched at all: their numbers and
	# their strip seeds are stored, so a missed question survives the night (R2).
	Hits.wis_eigenaar(MAND)
	State.s["dag"] = int(State.s["dag"]) + 1
	for g in State.s["gasten"]:
		if not str(g.get("bed", "")).is_empty():
			g["geslapen"] = int(g.get("geslapen", 0)) + 1

	# food bookkeeping: the same rhythm as the tested demo, so the check-in
	# question always looks at least two days ahead
	var gebruik := State.dag_verbruik()
	State.s["scoops"] = maxi(0, int(State.s["scoops"]) - gebruik)
	State.s["levering"] = int(State.s["levering"]) - 1
	if int(State.s["levering"]) <= 1:
		State.s["scoops"] = 20 + mini(int(State.s["scoops"]), 4)
		State.s["levering"] = 4
		b.append({"icoon": "📦", "tekst": "voer: %d 🥄" % int(State.s["scoops"])})
	if int(State.s["scoops"]) < gebruik:
		State.s["scoops"] = int(State.s["scoops"]) + 10
		b.append({"icoon": "🩺", "tekst": "Els bracht 10 🥄"})

	# bowls empty, everybody awake, new needs
	for bak in alle_bakken():
		World.zet_bak(str(bak["kamer"]), str(bak["slot"]), 0)
	State.s["kar"] = null
	World.zet_dag(int(State.s["dag"]))
	var bad_beurt := bad_mogelijk() and posmod(int(State.s["dag"]), 2) == 0
	var nieuw := nieuwe_wensen(bad_beurt)
	var gasten: Array = State.s["gasten"]
	# levendig: the morning opens in the bedroom where most guests slept (see
	# `OPSTA_EERST`); everybody in a bed gets up beside it one by one
	var wek_kamer := _wek_kamer()
	var wek_n := {}
	for i in gasten.size():
		var g: Dictionary = gasten[i]
		g["gegeten"] = false
		g["blij"] = false
		var heeft_bed := not str(g.get("bed", "")).is_empty()
		g["behoefte"] = "eten" if heeft_bed else "kamer"
		if heeft_bed and bad_beurt and i == 0:
			g["behoefte"] = "bad"
		elif heeft_bed and nieuw.has(str(g["id"])):
			g["behoefte"] = nieuw[str(g["id"])]
		if heeft_bed:
			# getting up happens NEXT to your bed, on the standing place —
			# without it the animal woke up somewhere random in the room
			g["waar"] = g["kamer"]
			var sb := _slot(str(g["kamer"]), str(g["bed"]))
			# levendig: he lies in his bed a beat longer and gets up with a
			# stretch and a hop, staggered per room, THEN he goes to his wish
			var wk := str(g["kamer"])
			var k := int(wek_n.get(wk, 0))
			if World.levendig() and World.sta_op(str(g["id"]), wk, str(g["bed"]),
					float(sb.get("sx", g.get("x", 0))), float(sb.get("sz", g.get("z", 0))),
					OPSTA_EERST + k * OPSTA_NA, _na_opstaan.bind(str(g["id"]))):
				wek_n[wk] = k + 1
				continue
			World.zet(str(g["id"]), str(g["kamer"]),
				sb.get("sx", g.get("x", 0)), sb.get("sz", g.get("z", 0)))
			stuur_naar_behoefte(g)

	var uit: Array = []
	for g in gasten:
		if int(g.get("geslapen", 0)) >= int(g.get("nachten", 2)):
			uit.append(str(g["id"]))
	State.s["uitcheck"] = uit
	if not uit.is_empty():
		var eerste := State.gast_van(str(uit[0]))
		b.append({"icoon": "👪", "tekst": "%s gaat naar huis" % eerste.get("naam", "gast")})

	_dag_bericht = b
	State.s["ronde"] = "ochtend"
	State.s["taken"] = []
	_prikbord.vergeet()
	bouw_taken(true)
	World.zet_ding("balielamp", {"model": "lamp"})
	State.herbereken()
	Snd.dag()
	Ui.dagwissel("dag", "☀️ Dag %d" % int(State.s["dag"]))
	# a new morning is the receptie with its pulsing bell, not the board
	# (owner, 2026-09-23); the day's news waits on the board behind its button.
	# Levendig: first the bedroom where they wake up, then the lift down.
	if wek_kamer.is_empty():
		naar_kamer("receptie")
	else:
		_ochtend_in(wek_kamer)
	State.bewaar()
	dag_veranderd.emit(int(State.s["dag"]))

func dag_bericht() -> Array:
	return _dag_bericht

## Levendig, the morning (2026-12-17): "☀️ Dag N" (`Ui.dagwissel`, 2.4 s) plays
## over the bedroom where most guests slept, they get up one after the other as
## it fades — the first `OPSTA_EERST` ticks after the tap, the next `OPSTA_NA`
## ticks later each, four of them in ±1.5 s — and once the last one stands the
## lift takes the camera down to the desk with its pulsing bell.  A child who
## goes elsewhere first keeps the room it chose.
const OPSTA_EERST := 18        ## ticks (15 = 1 s) before the first guest gets up
const OPSTA_NA := 7            ## ticks between two guests of one room
const OCHTEND_S := 4.2         ## seconds in the bedroom before the lift goes down

## The bedroom the morning opens on: where most guests sleep (the first in room
## order on a tie), or "" — then the morning is the receptie at once, as it
## always was: without levendig, with nobody in a bed, or while a game runs.
func _wek_kamer() -> String:
	if not World.levendig() or not Games.actief().is_empty():
		return ""
	var tel := {}
	for g in State.s["gasten"]:
		var k := str(g.get("kamer", ""))
		if not str(g.get("bed", "")).is_empty() and Rooms.bestaat(k):
			tel[k] = int(tel.get(k, 0)) + 1
	var beste := ""
	var n := 0
	for k in Rooms.lijst():
		if int(tel.get(k, 0)) > n:
			n = int(tel[k])
			beste = k
	return beste

## The morning's first look: the bedroom, without the lift's hum (the day's own
## sound plays), and the ride down to the desk once they are up.
func _ochtend_in(kamer_id: String) -> void:
	World.naar(kamer_id)
	# the SAVE keeps the desk: the wake-up is a look, and its ride down (a
	# timer) does not survive a reload — a reload now must open at the desk
	# with its bell, as every morning did, not in a bedroom of sleepers
	State.s["kamerNu"] = "receptie"
	render()
	Econ.na(OCHTEND_S, _ochtend_naar_balie.bind(int(State.s["dag"]), kamer_id))

## Down to the desk — unless the child went somewhere else, opened something or
## started a game in the meantime, or the day is not that morning any more.
func _ochtend_naar_balie(dag: int, kamer_id: String) -> void:
	if int(State.s["dag"]) != dag or World.kamer_nu() != kamer_id \
			or str(State.s["ronde"]) != "ochtend" or not Games.actief().is_empty() \
			or _bord_open or Ui.blad_open_nu():
		return
	naar_kamer("receptie")

## Up and out of bed (`World.sta_op`): now he goes to his wish, as every guest
## did at once before.  A guest who is no guest any more stays where he is.
func _na_opstaan(id: String) -> void:
	var g := State.gast_van(id)
	if g.is_empty() or str(g.get("bed", "")).is_empty():
		return
	stuur_naar_behoefte(g)

# --------------------------------------------------------------- de bel

func bel() -> void:
	if State.s["checkin"] != null:
		paint_checkin()
		Ui.toast("🛎️ Er staat al iemand", "kind")
		return
	# A guest may come while some bedroom can take one more animal: a free bed,
	# or floor for the bed the check-in puts down for him (owner, 2026-09-24).
	if not State.plek_voor_gast():
		_bel_vol()
		return
	bord_dicht()                              # the board closes: now the guest
	var g := State.pak_gast()
	if g.is_empty():
		return
	var geld := Sommen.geld(State.band(), int(State.s["dag"]))
	g["nachten"] = geld["nachten"]
	g["prijs"] = geld["prijs"]
	g["betaald"] = geld["betaald"]
	g["biljet"] = bool(geld.get("biljet", false))   # pays with one note (2026-11-15)
	g["dagIn"] = int(State.s["dag"])
	g["kamer"] = ""
	g["bed"] = ""
	g["waar"] = "receptie"
	g["behoefte"] = "kamer"
	g["geslapen"] = 0
	g["gegeten"] = false
	g["blij"] = false
	State.s["nieuweGast"] = g
	init_checkin(g)
	Snd.ding()
	World.sync(alle_dieren())
	var w := _balieplek()
	World.kom_binnen(str(g["id"]), w.get("x", 66), w.get("z", 44))
	naar_kamer("receptie")
	paint_checkin()
	State.bewaar()
	Ui.toast("%s staat aan de balie! 🔔" % g["naam"], "happy")

## Every bedroom is full: friendly and without reading, one bubble at the bell
## (HOTEL.md §9) — `🛏 <n> alle kamers vol`.
func _bel_vol() -> void:
	Snd.zacht()
	if not scherm_klaar():
		return
	var bp := decor_plek("receptie", "bel")
	Ui.wolk({"id": "bel_vol", "door": "wolk", "kamer": "receptie",
		"x": bp.get("x", 0), "z": bp.get("z", 0), "hoog": 26,
		"icoon": "🛏", "getal": State.max_gasten(),
		"tekst": BEL_VOL, "klas": "hulp", "prio": 12})
	Econ.na(3.2, _wolk_weg.bind("bel_vol"))

## The check-in (world.md §3.3): two gate questions — both frozen sums — then
## the room (step 3) and the beds that room needs (step 4, the game `bedden`).
func init_checkin(g: Dictionary) -> void:
	var samen := State.dag_verbruik()
	var extra := int(g.get("scoops", 0))
	State.s["checkin"] = {
		"gastId": str(g["id"]),
		"samen": samen, "extra": extra, "nieuw": samen + extra,
		"dagen": int(State.s["levering"]), "voorraad": int(State.s["scoops"]),
		"stap": 1, "fouten1": 0, "fouten2": 0, "invoer": "", "keuze": null,
		"weg": false, "t0": Time.get_ticks_msec(), "kamer": "",
		# the seed of the number strips, fixed today: a missed question comes
		# back with the same four numbers after a night or a reload (R2) —
		# `Ui`'s own seed moves with the day
		"zaad": _ci_zaad(int(State.s["dag"])),
	}
	var band := State.band()
	if band >= 4:
		# end of groep 4: the numbers of `ci_groep4`, stored with the band,
		# so a night, a reload or another band asks the same (R2).  The keys
		# keep their meaning for the questions: nieuw = samen + extra is
		# question 1's answer, and question 2 compares dagen × nieuw with
		# voorraad (the frozen `vergelijk`)
		var o := ci_groep4(State.n_gasten() + 1, band, int(State.s["dag"]), str(g["id"]))
		for k in o:
			State.s["checkin"][k] = o[k]
	checkin_veranderd.emit()

## The food questions of the check-in from groep 4 on, for `gasten` guests (him
## included) on day `dag`: a pure function of its arguments.
##   {band, gasten, per, samen, extra, nieuw, dagen, zak1, zak2, voorraad}
## per = the table (`CI_TAFELS_4/5`), nieuw = gasten × per (question 1);
## the two bags zak1 + zak2 = voorraad lie a little off nieuw (`CI_VERSCHIL`),
## and their ones add up across the ten wherever the numbers allow it.
static func ci_groep4(gasten: int, band: int, dag: int, gast_id: String) -> Dictionary:
	var g := maxi(1, gasten)
	var rnd := Sommen.Prng.new(48611 + dag * 7919 + g * 131 + band * 17 + posmod(hash(gast_id), 997))
	var tafels: Array = CI_TAFELS_4 if band <= 4 else CI_TAFELS_5
	var per := int(tafels[int(rnd.volgende() * float(tafels.size())) % tafels.size()])
	var nieuw := g * per
	# Played on 2026-11-15: with few guests one day's food was "6 + 9" against
	# 15 — no end of groep 4.  The bags are for as many days as it takes to
	# need at least CI_MIN scoops (the card names that total, it is never a
	# second product to work out), so both bags are two-digit numbers.
	var dagen_n := maxi(1, ceili(float(CI_MIN) / float(nieuw)))
	var nodig := dagen_n * nieuw
	var d := int(CI_VERSCHIL[int(rnd.volgende() * float(CI_VERSCHIL.size())) % CI_VERSCHIL.size()])
	var voorraad := nodig + d
	if voorraad < 2:
		voorraad = nieuw + absi(d)
	voorraad = maxi(2, voorraad)
	# two bags across the ten: the ones of the second bag are more than the
	# ones of the total, so the ones of the two together pass 10
	var een := voorraad % 10
	var zak2 := 0
	if voorraad >= 11 and een <= 8:
		var e2 := een + 1 + int(rnd.volgende() * float(9 - een)) % (9 - een)
		var tientallen := int(voorraad / 10) - 1
		var t2 := 0
		if tientallen >= 2:
			t2 = 1 + int(rnd.volgende() * float(tientallen - 1)) % (tientallen - 1)
		zak2 = t2 * 10 + e2
	else:
		zak2 = int(voorraad / 2)
	zak2 = clampi(zak2, 1, voorraad - 1)
	var zak1 := voorraad - zak2
	return {"band": band, "gasten": g, "per": per,
		"samen": (g - 1) * per, "extra": per, "nieuw": nieuw,
		"dagen": dagen_n, "zak1": zak1, "zak2": zak2, "voorraad": voorraad}

## Does this check-in ask the questions of groep 4 (`ci_groep4`)?
static func ci_is_groep4(v) -> bool:
	return v != null and int(v.get("band", 3)) >= 4 and v.has("per") and v.has("zak1")

## The seed `Ui` would take for the desk card on day `dag` — so on the day the
## guest rings nothing changes, and after that it no longer moves.
func _ci_zaad(dag: int) -> int:
	return (hash("ci_som") % 100003) + dag * 17

## The seed of the check-in's strips: the one stored at the bell, or (a save
## from before it was stored) today's.
func _ci_zaad_van(v: Dictionary) -> int:
	if v.has("zaad") and v["zaad"] != null:
		return int(v["zaad"])
	v["zaad"] = _ci_zaad(int(State.s["dag"]))
	return int(v["zaad"])

## "1 schep" versus "2 scheppen": a wrong plural makes a six-year-old read the
## sentence twice (HOTEL.md §9).
func scheppen(n: int) -> String:
	return Ui.meervoud(n, "schep", "scheppen")

func dagen(n: int) -> String:
	return Ui.meervoud(n, "dag", "dagen")

## "Nee geef geen hulp na fouten. Kinderen moeten zelf leren rekenen. Fout
## antwoord kiezen moet niet beloond worden met hulp maar juist een
## teleurgesteld dier" (owner, 2026-09-24).  A slip on either question writes no
## worked example, no product and no hint on the card: the guest at the desk is
## sad for a moment (`Ui.misser`: he goes `sip`, `🔄 Nog een keer` hangs by him
## and the strip is shut for ~1,2 s), a soft sound, and then the SAME question
## with the same four choices.  Nothing is taken away.
func paint_checkin() -> void:
	if _ci_kaart != null:
		_ci_kaart.weg()
		_ci_kaart = null
	Hits.wis_eigenaar(CHECKIN)
	var v = State.s["checkin"]
	if v == null:
		return
	var g := gast_bij_id(str(v["gastId"]))
	if g.is_empty():
		State.s["checkin"] = null
		return
	# Step 4 is the beds game: it hangs its own question at the desk while it
	# runs.  Without it — `⬅ Terug`, a reload — the check-in is back at the room.
	if int(v["stap"]) >= 4:
		if Games.actief() == BEDDEN_SPEL:
			checkin_veranderd.emit()
			return
		if not _ci_los(v):
			v["stap"] = 3
			_bedden_vast(v)
	var kamers: Array[String] = []
	if int(v["stap"]) == 3:
		kamers = State.kamers_met_plek()
		# a beds question that was missed stays the question: only its room
		# is offered, never an emptier one instead (R2)
		var vast := str(v.get("vast", ""))
		if not vast.is_empty() and kamers.has(vast):
			kamers = [vast]
		if kamers.is_empty():
			# the floor filled up while he waited (furniture): another day
			_checkin_vol.call_deferred()
			return
	checkin_veranderd.emit()
	if not scherm_klaar():
		return
	# The question hangs at the guest who is asking it, where it stands at the
	# desk (HOTEL.md §9: a card hangs on its object or animal).  It used to
	# hang at the far end of the desk while the guest waited by the bench in
	# the other corner (owner, 2026-09-23: "helemaal niet relevant aan waar de
	# tekst geplaatst is").  It keeps the guest's box free at that spot — not
	# the guest itself, or the card would walk in with it from the door.
	var plek := _balieplek()
	var gid := str(g["id"])
	var volg := _volg_balieplek(gid)
	if int(v["stap"]) == 1:
		# two short lines: what goes out every day, and what this guest eats
		# on top of it — plus the question itself.  Worded as a child counts
		# (owner, 2026-09-23: "De manier om voer scheppen te tellen is ook niet
		# heel duidelijk"): the same "Elke dag" as the second question, and the
		# question asked in words instead of a bare "Samen?".
		var op_ok := func(n, _k) -> void:
			v["invoer"] = "" if n == null else str(n)
			antwoord1()
		if ci_is_groep4(v):
			# end of groep 4: a table — the guests with him, times the portion
			var gn := int(v["gasten"])
			var per := int(v["per"])
			var liever: Array = []
			for x in [(gn - 1) * per, (gn + 1) * per, gn + per, gn * (per + 1)]:
				if int(x) > 0 and int(x) != gn * per and not liever.has(int(x)):
					liever.append(int(x))
			_ci_kaart = Ui.somkaart(plek, "%d × %d =" % [gn, per], {
				"id": "ci_som", "door": CHECKIN, "kamer": "receptie",
				"goed": int(v["nieuw"]), "liever": liever,
				# the answer's place on the sorted strip is drawn from the seed
				# (play test 2026-12-17: it was third of four on 7 cards of 8)
				"spreid": true,
				"max": 2, "hoog": _ci_hoog(), "icoon": "🥄", "volg": volg, "dier": gid,
				"zaad": _ci_zaad_van(v),
				"regel": CI_VRAAG,
				"regel2": CI_GASTEN % [g["naam"], Ui.meervoud(gn, "gast", "gasten"), per],
				"on_ok": op_ok})
			World.vuil()
			return
		_ci_kaart = Ui.somkaart(plek, "%d + %d =" % [int(v["samen"]), int(v["extra"])], {
			"id": "ci_som", "door": CHECKIN, "kamer": "receptie",
			"goed": int(v["nieuw"]), "liever": [int(v["samen"]), int(v["extra"]),
				int(v["samen"]) + int(v["extra"]) + 1],
			"spreid": true,
			"max": 2, "hoog": _ci_hoog(), "icoon": "🥄", "volg": volg, "dier": gid,
			"zaad": _ci_zaad_van(v),
			"regel": "Elke dag eten de gasten %s" % scheppen(int(v["samen"])),
			"regel2": "%s wil er %d bij. Hoeveel samen?" % [g["naam"], int(v["extra"])],
			"on_ok": op_ok})
	elif int(v["stap"]) == 2:
		# The first line says what the food is FOR (the days until the next
		# delivery), the second where it is: "in de kast" is a place a child can
		# picture, "in huis" was not (owner, 2026-09-23).  The product is never
		# written out after a slip (owner, 2026-09-24).
		if ci_is_groep4(v):
			# end of groep 4: two bags across the ten, then compared with
			# what the guests eat today (dagen = 1)
			_ci_kaart = Ui.somkaart(plek, "%d + %d" % [int(v["zak1"]), int(v["zak2"])], {
				"id": "ci_som", "door": CHECKIN, "kamer": "receptie", "pad": false,
				"hoog": _ci_hoog(), "icoon": "🥄", "volg": volg, "dier": gid,
				"reken": true,
				"regel": ("Elke dag eten de gasten %s" % scheppen(int(v["nieuw"]))
					if int(v["dagen"]) <= 1 else
					CI_DAGEN % [int(v["dagen"]), scheppen(int(v["dagen"]) * int(v["nieuw"]))]),
				"regel2": CI_ZAKKEN % [int(v["zak1"]), int(v["zak2"])],
				"keuze_titel": "is er genoeg voer?",
				"keuzes": _checkin_keuzes()})
			World.vuil()
			return
		_ci_kaart = Ui.somkaart(plek, "%d × %d" % [int(v["dagen"]), int(v["nieuw"])], {
			"id": "ci_som", "door": CHECKIN, "kamer": "receptie", "pad": false,
			"hoog": _ci_hoog(), "icoon": "🥄", "volg": volg, "dier": gid,
			# three choices, and still a maths answer (R1/R4)
			"reken": true,
			"regel": "Voer voor %s: elke dag %s" % [dagen(int(v["dagen"])), scheppen(int(v["nieuw"]))],
			"regel2": "📦 In de kast: %s. Genoeg?" % scheppen(int(v["voorraad"])),
			"keuze_titel": "is er genoeg voer?",
			"keuzes": _checkin_keuzes()})
	elif int(v["stap"]) >= 4:
		# Step 4 without the beds game (it could not start): the beds game's
		# own sum, asked at the desk — the room's sleepers plus him.  No bed
		# and no star before the right answer (R2).
		var kamer := str(v["kamer"])
		var slapers := int(v.get("slapers", 0))
		var bv := bed_vraag(kamer, slapers, str(v.get("anders_kamer", "")),
			int(v.get("anders", 0)), str(g["naam"]), int(v.get("bed_band", 3)))
		_ci_kaart = Ui.somkaart(plek, str(bv["som"]), {
			"id": "ci_som", "door": CHECKIN, "kamer": "receptie",
			"goed": slapers + 1, "liever": bv["liever"], "min": 0, "spreid": true,
			"max_getal": int(bv["max_getal"]), "zaad": _ci_zaad_van(v),
			"hoog": _ci_hoog(), "icoon": "🛏", "volg": volg, "dier": gid,
			"regel": str(bv["regel"]),
			"regel2": str(bv["regel2"]), "keuze_titel": "hoeveel bedden?",
			"on_ok": func(n, _k) -> void: antwoord_bed(-1 if n == null else int(n))})
	else:
		# Step 3 — a room, not a bed (owner, 2026-09-24): only the rooms where one
		# more animal still fits, a free bed or floor for a new one.
		_ci_kaart = Ui.somkaart(plek, "", {
			"id": "ci_som", "door": CHECKIN, "kamer": "receptie", "pad": false,
			"hoog": _ci_hoog(), "icoon": "🛏", "volg": volg, "dier": gid,
			"regel": KAMER_VRAAG % g["naam"],
			"keuze_titel": KAMER_TITEL, "keuzes": _kamer_keuzes(kamers)})
	World.vuil()

## The three choices of question 2.  Note the link with the frozen `vergelijk`:
## it compares days × per day WITH the stock, so 'meer' (more is needed) is the
## button that says there is TOO LITTLE food.  The arrows are decoration; the
## word does the work (HOTEL.md §9: pictogram AND word).
func _checkin_keuzes() -> Array:
	return [
		{"id": "meer", "icoon": "⬇", "tekst": "te weinig", "kort": "weinig",
			"kies": func(k): antwoord2(str(k))},
		{"id": "precies", "icoon": "⚖", "tekst": "precies", "kort": "precies",
			"kies": func(k): antwoord2(str(k))},
		{"id": "minder", "icoon": "⬆", "tekst": "blijft over", "kort": "over",
			"kies": func(k): antwoord2(str(k))},
	]

## The rooms of step 3, one button each: "🛏 Kamer 1" (short: "🛏 1").
func _kamer_keuzes(kamers: Array) -> Array:
	var uit: Array = []
	for k in kamers:
		var kid := str(k)
		var r = Rooms.get_kamer(kid)
		var naam: String = str(r.naam) if r != null else kid
		var kort: String = naam.get_slice(" ", naam.get_slice_count(" ") - 1)
		uit.append({"id": kid, "icoon": "🛏", "tekst": naam, "kort": kort, "titel": naam,
			"kies": func(_id) -> void: kies_kamer(kid)})
	return uit

## In a LOW frame the card and its choice strip must fit under each other;
## one height step is 2k screen pixels (world.md §5.5).
func _ci_hoog() -> int:
	var basis := Rooms.hoogte("receptie", 0.2)
	var h := World.kader_rect().size.y
	if h >= 300.0 or h <= 0.0:
		return basis
	var k := float(World.schaal().get("k", 1.0))
	return basis + int(ceil(20.0 / (2.0 * maxf(0.01, k))))

func antwoord1() -> void:
	var v = State.s["checkin"]
	if v == null:
		return
	if str(v["invoer"]).is_empty():
		Ui.toast("👆 Tik eerst een getal", "kind")
		return
	if int(str(v["invoer"])) == int(v["nieuw"]):
		v["stap"] = 2
		v["invoer"] = ""
		paint_checkin()
		Snd.ja()
		# not "Precies!": the next card asks "Genoeg?" with "⚖ precies" as one
		# of its answers, and the toast would float over it as a hint
		Ui.toast("Goed gerekend! 🎉", "happy")
		State.tel(int(v["fouten1"]) == 0, Time.get_ticks_msec() - int(v["t0"]), "inchecken")
	else:
		v["fouten1"] = int(v["fouten1"]) + 1
		v["invoer"] = ""
		_teleurgesteld(str(v["gastId"]))
	State.bewaar()

func antwoord2(keus: String) -> void:
	var v = State.s["checkin"]
	if v == null:
		return
	var goed := Sommen.vergelijk(int(v["dagen"]), int(v["nieuw"]), int(v["voorraad"]))
	if keus == goed:
		# a right answer on a strip of words: the rekenwacht pays the maths back
		# (a number strip does that itself, in `Ui`)
		Reken.goed(CHECKIN)
		v["stap"] = 3
		paint_checkin()
		Snd.ja()
		Ui.toast("Goed gerekend! 🎉", "happy")
		State.tel(int(v["fouten2"]) == 0, Time.get_ticks_msec() - int(v["t0"]), "voorraad")
	else:
		v["fouten2"] = int(v["fouten2"]) + 1
		_teleurgesteld(str(v["gastId"]))
	State.bewaar()

## A slip at the desk: the card stays as it is — no help line, no product, no
## toast with the answer — and the guest shows it (`Ui.misser`, S5; a number
## strip has already called it itself, a second call does nothing).  A sad pose
## cuts a walk short, so afterwards he steps back to his place at the desk.
func _teleurgesteld(gast_id: String) -> void:
	Snd.zacht()
	# only on the card that is really up (headless there is none, and a handle
	# from an earlier check-in may still be lying about)
	if not scherm_klaar() or _ci_kaart == null or Hits.spot(str(_ci_kaart.id)) == null:
		return
	Ui.misser(_ci_kaart, gast_id)
	Econ.na(Ui.MIS_PAUZE + 0.4, _naar_balie.bind(gast_id))

## Back to his place at the desk, when he stands somewhere else in the receptie
## and no game has him.
func _naar_balie(gast_id: String) -> void:
	var v = State.s["checkin"]
	var d = World.dier(gast_id)
	if v == null or str(v["gastId"]) != gast_id or d == null or d.kamer != "receptie" \
			or not Games.actief().is_empty() or not (d.punten as Array).is_empty():
		return
	var p := _balieplek()
	if Vector2(d.x, d.z).distance_to(Vector2(float(p["x"]), float(p["z"]))) > 3.0:
		World.ga(gast_id, float(p["x"]), float(p["z"]), "wacht")

# ------------------------------------------------- dicht bij de balie (staand)

## On an upright phone the lobby is 360 units wide and the guest who asks the
## question stands in it eight millimetres high.  While a question of the desk is
## open — the check-in once he stands there, the bill — the camera stands closer:
## the desk with its till, its book and the guest in front of it, nearly twice as
## big (`World.zet_dichtbij`).  The beds game asks step 4 from the same place.
const BALIE_VAK := {"van": Vector2(28, 8), "tot": Vector2(104, 60), "hoog": 34}
## ... and with a queue of three behind the bill a little wider, so the last one
## stands in view too, under his own name plate and not beside it.
const BALIE_RIJ_VAK := {"van": Vector2(20, 8), "tot": Vector2(104, 80), "hoog": 34}
var _balie_gast := ""          ## the guest checking in who has reached the desk (upright)

## Once per drawn frame.  A running game has the camera (`Games.start`), and any
## other frame keeps the whole room: then only the guest is let go.
func _balie_camera() -> void:
	if not Games.actief().is_empty():
		_zet_balie_gast("")
		return
	var staand := Ui.staand()
	_zet_balie_gast(_checkin_aan_balie() if staand else "")
	if not staand:
		return
	var rekening := Econ.rekening_bezig() or Hits.spot("rek_af") != null
	if not rekening and _balie_gast.is_empty():
		World.zet_dichtbij({})
		return
	var rij := rekening and (State.s["uitcheck"] as Array).size() > 2
	World.zet_dichtbij(BALIE_RIJ_VAK if rij else BALIE_VAK, "receptie")

## The guest checking in, once he has walked in and stands at the desk — and
## from then on, for as long as his check-in is open; "" before that.
func _checkin_aan_balie() -> String:
	var v = State.s.get("checkin", null)
	if v == null:
		return ""
	var gid := str(v["gastId"])
	if gid == _balie_gast:
		return gid
	var d = World.dier(gid)
	if d == null or d.kamer != "receptie" or World.komt_binnen(gid) or not d.reis_doel.is_empty():
		return ""
	var p := _balieplek()
	return gid if Vector2(d.x, d.z).distance_to(Vector2(float(p["x"]), float(p["z"]))) <= 6.0 else ""

## He stays where the camera looks (`World.balie_wacht`) instead of strolling
## through the lobby behind it, and the ways out of the room leave the glass:
## they are not in view, and Kaart and Prikbord stand at the thumb.
func _zet_balie_gast(gid: String) -> void:
	if gid == _balie_gast:
		return
	# (the beds game keeps him there itself, and lets him go with the answer)
	if not _balie_gast.is_empty() and Games.actief().is_empty():
		World.balie_wacht(_balie_gast, false)
	_balie_gast = gid
	if not gid.is_empty():
		World.balie_wacht(gid)
	hotspots()

# ------------------------------------------------------------ de kamer kiezen

## A room was chosen for the guest at the desk: step 4, and the beds game
## "Verdeel bedden over de kamers" (`games/bedden`, games-a.md §3) starts at the
## desk for this guest and this room.  When that game cannot start (a narrowed
## registry, a scene that will not build) the check-in does not get stuck and
## does not give anything away either: the beds game's own sum comes at the
## desk (`_bed_zonder_spel`), and only its right answer gives the bed and the
## star (owner, 2026-10-08: "het moet niet mogelijk zijn om rekenen over te
## slaan").
func kies_kamer(kamer_id: String) -> bool:
	var v = State.s["checkin"]
	if v == null or int(v["stap"]) != 3:
		return false
	if State.plek_in(kamer_id) <= 0:
		paint_checkin()               # out of date: offer what fits now
		return false
	# after a miss in the beds game the open question is that room's question:
	# an emptier room may not take its place (R2)
	var vast := str(v.get("vast", ""))
	if not vast.is_empty() and vast != kamer_id and State.plek_in(vast) > 0:
		paint_checkin()
		return false
	v["kamer"] = kamer_id
	v["stap"] = 4
	v["los"] = 0
	if _ci_kaart != null:
		_ci_kaart.weg()
		_ci_kaart = null
	Hits.wis_eigenaar(CHECKIN)
	State.bewaar()
	checkin_veranderd.emit()
	if not Games.definitie(BEDDEN_SPEL).is_empty() and Games.start(BEDDEN_SPEL):
		return true
	return _bed_zonder_spel(kamer_id)

## The beds sum without the beds game: "In kamer 1 slapen al 2 dieren" /
## "Boef komt erbij. Hoeveel bedden?", `2 + 1 =`, at the desk.  The question is
## stored in the check-in (`los`, `slapers`, `fouten4`), so a reload, a new day
## or a change of N brings the same one back; a miss is only the sad guest.
func _bed_zonder_spel(kamer_id: String) -> bool:
	var v = State.s["checkin"]
	if v == null:
		return false
	v["los"] = 1
	if str(v.get("los_kamer", "")) != kamer_id:
		v["los_kamer"] = kamer_id
		v["slapers"] = State.slapers_in(kamer_id).size()
		var ander := bed_ander(kamer_id)
		v["anders_kamer"] = str(ander.get("kamer", ""))
		v["anders"] = int(ander.get("n", 0))
		v["bed_band"] = State.band()
		v["fouten4"] = 0
		v["t4"] = Time.get_ticks_msec()
	State.bewaar()
	paint_checkin()
	return true

## The answer to the beds sum of `_bed_zonder_spel`.  Right: the room's free bed
## or a new one, and `wijs_bed` ends the check-in (bed, star, board).  Wrong:
## nothing but the disappointed guest — the same question stays.
func antwoord_bed(n: int) -> void:
	var v = State.s["checkin"]
	if v == null or not _ci_los(v) or n < 0:
		return
	var kamer := str(v["kamer"])
	if n != int(v.get("slapers", 0)) + 1:
		v["fouten4"] = int(v.get("fouten4", 0)) + 1
		_teleurgesteld(str(v["gastId"]))
		State.bewaar()
		return
	var t4 := int(v.get("t4", v.get("t0", Time.get_ticks_msec())))
	State.tel(int(v.get("fouten4", 0)) == 0, Time.get_ticks_msec() - t4, "bedden")
	Snd.ja()
	_geef_bed(kamer)

## The bed of the right answer: the room's free one, or a new one on its floor.
func _geef_bed(kamer_id: String) -> bool:
	var slot := str(State.bed_vrij(kamer_id).get("slot", ""))
	if slot.is_empty():
		var p := State.bed_plek(kamer_id)
		if not p.is_empty():
			slot = str(World.voeg_bed(kamer_id, {"x": p["x"], "z": p["z"]}).get("id", ""))
	if slot.is_empty() or not wijs_bed(kamer_id, slot):
		checkin_terug()
		return false
	return true

## Is step 4 the check-in's own beds sum (the beds game could not start)?
func _ci_los(v) -> bool:
	if v == null or int(v.get("stap", 0)) < 4 or int(v.get("los", 0)) != 1:
		return false
	return not str(v.get("kamer", "")).is_empty()

## The beds game left a missed question for this guest in its drawer: that
## room stays the check-in's room until the question is answered (R2).
func _bedden_vast(v) -> void:
	if v == null:
		return
	var d := State.spel_data(BEDDEN_SPEL)
	if str(d.get("gast", "")) != str(v["gastId"]) or int(d.get("missers", 0)) <= 0:
		return
	if not str(d.get("kamer", "")).is_empty():
		v["vast"] = str(d["kamer"])

## The one other bedroom where animals sleep, when there is exactly one:
## {kamer, n} — else {} (the beds sum then stays `slapers + 1`).
func bed_ander(kamer_id: String) -> Dictionary:
	var uit := {}
	for k in State.slaapkamers():
		if k == kamer_id:
			continue
		var n := State.slapers_in(k).size()
		if n <= 0:
			continue
		if not uit.is_empty():
			return {}
		uit = {"kamer": k, "n": n}
	return uit

## The beds sum of check-in step 4, the same at the desk and in the beds game
## (`games/bedden`): {som, regel, regel2, liever, max_getal}; the answer is
## always the beds of his room, `slapers + 1`.
##   groep 3: "In kamer 1 slapen al 2 dieren" / "Boef komt erbij. Hoeveel
##            bedden?", `2 + 1 =`
##   groep 4 and 5 (end of groep 4, owner 2026-11-15), when one other bedroom
##            has sleepers: "Met Boef slapen er 7 dieren" / "Kamer 2 heeft 4.
##            Hoeveel in kamer 1?", `7 − 4 =` — the whole hotel with him minus
##            the other room; without sleepers elsewhere the groep-3 sum.
func bed_vraag(kamer_id: String, slapers: int, ander: String, anders: int, naam: String,
		band: int) -> Dictionary:
	var goed := slapers + 1
	if band >= 4 and anders > 0 and not ander.is_empty() and ander != kamer_id:
		var totaal := goed + anders
		var r = Rooms.get_kamer(ander)
		var ander_naam: String = str(r.naam) if r != null else ander
		ander_naam = ander_naam.substr(0, 1).to_upper() + ander_naam.substr(1)
		var hier = Rooms.get_kamer(kamer_id)
		var hier_naam: String = (str(hier.naam) if hier != null else kamer_id).to_lower()
		var liever: Array = []
		# the slips: him forgotten, the other room's count, one too many
		for x in [goed - 1, anders, goed + 1, totaal]:
			if int(x) >= 0 and int(x) != goed and not liever.has(int(x)):
				liever.append(int(x))
		return {"som": "%d − %d =" % [totaal, anders],
			"regel": BED_HOTEL % [naam, totaal],
			"regel2": BED_ANDERS % [ander_naam, anders, hier_naam],
			"liever": liever, "max_getal": totaal + 2}
	return {"som": "%d + 1 =" % slapers, "regel": _bed_regel(kamer_id, slapers),
		"regel2": BED_ERBIJ % naam, "liever": [slapers, slapers + 2], "max_getal": slapers + 5}

## The first line of the beds sum, as the beds game words it.
func _bed_regel(kamer_id: String, slapers: int) -> String:
	var r = Rooms.get_kamer(kamer_id)
	var naam: String = str(r.naam) if r != null else kamer_id
	var waar := UiTekst.in_kamer(kamer_id, naam)
	waar = waar.substr(0, 1).to_upper() + waar.substr(1)
	if slapers <= 0:
		return BED_NIEMAND % waar
	if slapers == 1:
		return BED_EEN % waar
	return BED_VEEL % [waar, slapers]

## The beds game stopped before the room had its beds (`⬅ Terug`, another game
## started): the check-in is not over.  The guest comes back to his place at the
## desk and waits there, and the room question is up again — never a guest lost,
## never a check-in that cannot go on (owner, 2026-09-24).  A question the beds
## game saw missed keeps its room (`vast`, R2).
func checkin_terug() -> void:
	var v = State.s["checkin"]
	if v == null:
		return
	if int(v["stap"]) >= 4:
		v["stap"] = 3
		_bedden_vast(v)
	v["los"] = 0
	var gid := str(v["gastId"])
	var d = World.dier(gid)
	if d != null:
		var p := _balieplek()
		if d.kamer != "receptie":
			World.reis(gid, "receptie", {"x": p["x"], "z": p["z"], "na": "wacht"})
		elif Vector2(d.x, d.z).distance_to(Vector2(float(p["x"]), float(p["z"]))) > 3.0:
			World.ga(gid, float(p["x"]), float(p["z"]), "wacht")
	State.bewaar()
	paint_checkin()

## No bedroom can take him any more (the floor filled up with furniture while he
## waited): he goes back to the front of the waiting list — not lost — and the
## bell says why.
func _checkin_vol() -> void:
	var v = State.s["checkin"]
	var nieuw = State.s["nieuweGast"]
	if v == null or not State.kamers_met_plek().is_empty():
		return
	if _ci_kaart != null:
		_ci_kaart.weg()
		_ci_kaart = null
	Hits.wis_eigenaar(CHECKIN)
	State.s["checkin"] = null
	if nieuw != null:
		(State.s["wachtlijst"] as Array).push_front(nieuw)
		State.s["nieuweGast"] = null
	World.sync(alle_dieren())
	State.bewaar()
	checkin_veranderd.emit()
	_bel_vol()
	render()

# ------------------------------------------------------------ het bed geven

## The end of the check-in: a bed, a star for taking part, and the round flips
## from `ochtend` to `vrij`.  The beds game calls it the moment the child gave
## the room the right number of beds, with `o.loop`: the guest WALKS to his bed
## while the camera walks along, and the game says "<naam> doet een dutje" once
## he lies in it.  Without `o.loop` the camera goes to the room at once.
func wijs_bed(kamer_id: String, slot_id: String, o: Dictionary = {}) -> bool:
	var v = State.s["checkin"]
	if v == null or int(v["stap"]) < 3:
		return false
	var g := gast_bij_id(str(v["gastId"]))
	if g.is_empty():
		return false
	if not State.gast_in_bed(kamer_id, slot_id).is_empty():
		Ui.toast("💤 Hier slaapt iemand", "kind")
		return false
	var loop := bool(o.get("loop", false))
	g["kamer"] = kamer_id
	g["bed"] = slot_id
	var nieuw = State.s["nieuweGast"]
	if nieuw != null and str(nieuw["id"]) == str(g["id"]):
		(State.s["gasten"] as Array).append(g)
		State.s["nieuweGast"] = null
	State.herbereken()
	World.sync(alle_dieren())
	World.slaap(str(g["id"]), kamer_id, slot_id)
	g["waar"] = kamer_id
	g["behoefte"] = "eten"
	g["gegeten"] = false
	State.s["checkin"] = null
	Hits.wis_eigenaar(CHECKIN)
	_ci_kaart = null
	Snd.tover()
	# the album (`hotel/plakboek.gd`): this guest's sticker, a turn of the beds
	Plakboek.ingecheckt(g)
	# ... and the pieces the adventure has given this hotel are his too: all in
	# his wardrobe, one of them on
	avontuur_kast(g, true, true)
	Econ.sterren(1, "checkin")
	taak_af("bed")
	if str(State.s["ronde"]) == "ochtend":
		State.s["ronde"] = "vrij"
	State.bewaar()
	if loop:
		render()
	else:
		naar_kamer(kamer_id)
	checkin_veranderd.emit()
	if scherm_klaar() and not loop:
		Ui.wolk({"id": "ci_af", "door": "wolk", "kamer": kamer_id,
			"volg": _volg_dier(str(g["id"])), "hoog": 54, "icoon": "💤",
			"tekst": "%s doet een dutje" % g["naam"], "klas": "goed", "prio": 12})
		Econ.na(3.6, _wolk_weg.bind("ci_af"))
	return true

## One bubble away plus a redraw — as a method, so it can be `bind`-ed into a
## delay without a multi-line closure.
func _wolk_weg(id: String) -> void:
	Ui.wolk_weg(id)
	World.vuil()

# ------------------------------------------------------------ eten en spelen

## A full bowl feeds ALL guests of that room.  A guest waiting for 🛁/🏊/🎁
## keeps its own wish: it got that wish because a game exists for it, and the
## child should not lose it by filling the bowl first.
##
## The food in the bowl is what the voerkar's sums put there, so eating it is
## the world's business — but the tap itself is no maths, so it pays no star
## and ticks no card (owner, 2026-10-08: "het moet niet mogelijk zijn om
## rekenen over te slaan"): the voerkar game gave its own star for the sums.
func tik_bak(kamer_id: String, slot_id: String) -> void:
	var niveau := _bak_stand(kamer_id, slot_id)
	var gasten: Array = []
	for g in State.s["gasten"]:
		if str(g.get("kamer", "")) == kamer_id:
			gasten.append(g)
	if niveau > 0:
		if gasten.is_empty():
			return
		var ids: Array = []
		for g in gasten:
			g["gegeten"] = true
			var b := str(g.get("behoefte", ""))
			if b.is_empty() or b == "eten":
				g["behoefte"] = "spelen"
			ids.append(str(g["id"]))
		World.feed(ids)
		Ui.toast("Smakelijk eten! 😋", "happy")
		State.bewaar()
		render()
		return
	if gasten.is_empty():
		Ui.toast("🍽 Hier slaapt niemand", "kind")
		return
	Ui.toast("🍪 Vul eerst de voerkar", "kind")

## The play basket.  Since 2026-10-08 (owner: "het moet niet mogelijk zijn om
## rekenen over te slaan") it asks a small count first, on the basket: how many
## balls the animals that want to play take out (`mand_som`).  Only the right
## answer lets them run to it and play — the 🧶 wish, the star for taking part
## and the board's card.  A wrong one is the sad animal and the same question,
## which stays until it is answered, through a night and a reload (R2).
const MAND := "mand"            ## owner of the basket's card, and its drawer in the save
const MAND_ELK := "%d dieren pakken elk %d balletjes"   ## "4 dieren pakken elk 10 balletjes" 6 / 32
const MAND_KEER := "%s pakt 2 keer %d balletjes"       ## "Stampertje pakt 2 keer 10 balletjes" 6 / 35
const MAND_VRAAG := "Hoeveel balletjes samen?"         ## 3 / 24
const MAND_TITEL := "hoeveel balletjes?"

func tik_mand(kamer_id: String) -> void:
	var hier := _mand_spelers(kamer_id)
	if hier.is_empty():
		Ui.toast("🧶 Straks samen spelen", "kind")
		return
	var vraag := mand_vraag(kamer_id)
	# a question that was missed stays the question, whoever wants to play now;
	# one that was not missed yet follows the room as it is
	if vraag.is_empty() or int(vraag.get("fouten", 0)) == 0:
		var g0: Dictionary = hier[0]
		vraag = mand_som(hier.size(), State.band(), int(State.s["dag"]), str(g0.get("naam", "")))
		vraag["fouten"] = 0
		vraag["t0"] = Time.get_ticks_msec()
		vraag["dier"] = str(g0["id"])
		vraag["zaad"] = (hash("mand_som") % 100003) + int(State.s["dag"]) * 17
		State.spel_data(MAND)[kamer_id] = vraag
		State.bewaar()
	_mand_kaart(kamer_id)

## The animals of this room that want to play and have not played yet.
func _mand_spelers(kamer_id: String) -> Array:
	var hier: Array = []
	for g in State.s["gasten"]:
		if str(g.get("kamer", "")) == kamer_id and str(g.get("behoefte", "")) == "spelen" \
				and not g.get("blij", false):
			hier.append(g)
	return hier

## The open basket question of this room, or {}.
func mand_vraag(kamer_id: String) -> Dictionary:
	var d := State.spel_data(MAND)
	var v = d.get(kamer_id, null)
	return v if v is Dictionary else {}

## The basket's count for `w` animals (1..4) in group `band` on day `dag` — one
## scale rule, T = k·m with m the players (two grabs for a lone animal, so a
## lone animal is still a sum):
##   groep 3  2 + 2 + 2 (each takes 2; to 8), alone: 3 + 3 (doubling to 10)
##   groep 4  m × k, every table to 10 (end of groep 4, owner 2026-11-15:
##            2, 3, 4, 5 and 10 twice as often as 6, 7, 8 and 9)
##   groep 5  m × k, k in the tables of 3, 4, 6, 7, 8 and 9
## Keys: som, goed, m, k, regel, regel2, liever.
const MAND_TAFELS_4 := [2, 5, 10, 6, 3, 4, 7, 2, 5, 10, 8, 3, 4, 9]

func mand_som(w: int, band: int, dag: int, naam: String) -> Dictionary:
	var n := clampi(w, 1, 8)
	var m := maxi(2, n)
	var k: int
	var som: String
	if band <= 3:
		k = 2 if n >= 2 else [2, 3, 4, 5][posmod(dag, 4)]
		var delen: PackedStringArray = []
		for i in m:
			delen.append(str(k))
		som = " + ".join(delen) + " ="
	else:
		var tafels: Array = MAND_TAFELS_4 if band == 4 else [3, 4, 6, 7, 8, 9]
		k = int(tafels[posmod(dag + n, tafels.size())])
		som = "%d × %d =" % [m, k]
	var goed := m * k
	var liever: Array = []
	for x in [goed + k, goed - k, m + k]:
		if int(x) > 0 and int(x) != goed and not liever.has(int(x)):
			liever.append(int(x))
	return {"som": som, "goed": goed, "m": m, "k": k, "w": n,
		"regel": MAND_ELK % [n, k] if n >= 2 else MAND_KEER % [naam, k],
		"regel2": MAND_VRAAG, "liever": liever}

## The question on the basket, from the drawer — the same card every time.
func _mand_kaart(kamer_id: String) -> void:
	var vraag := mand_vraag(kamer_id)
	if vraag.is_empty() or not scherm_klaar():
		return
	var mp := decor_plek(kamer_id, "mand")
	if mp.is_empty():
		return
	# a save hands numbers back as floats: the strip wants whole numbers
	var liever: Array = []
	for x in vraag.get("liever", []):
		liever.append(int(x))
	Ui.somkaart(mp, str(vraag["som"]), {
		"id": "mand_som", "door": MAND, "kamer": kamer_id,
		"goed": int(vraag["goed"]), "liever": liever, "min": 1,
		"max": 2, "zaad": int(vraag.get("zaad", 0)), "hoog": 26, "icoon": "🧶",
		"dier": str(vraag.get("dier", "")),
		"regel": str(vraag["regel"]), "regel2": str(vraag["regel2"]),
		"keuze_titel": MAND_TITEL,
		"on_ok": func(n, _k) -> void: mand_antwoord(kamer_id, -1 if n == null else int(n))})
	World.vuil()

## The answer on the basket's strip.  Right: they play (`_mand_speel`).  Wrong:
## the strip already made the animal sad (`Ui.misser`); the question stays.
func mand_antwoord(kamer_id: String, n: int) -> void:
	var vraag := mand_vraag(kamer_id)
	if vraag.is_empty() or n < 0:
		return
	if n != int(vraag["goed"]):
		vraag["fouten"] = int(vraag.get("fouten", 0)) + 1
		Snd.zacht()
		State.bewaar()
		return
	var t0 := int(vraag.get("t0", Time.get_ticks_msec()))
	State.tel(int(vraag.get("fouten", 0)) == 0, maxi(0, Time.get_ticks_msec() - t0), MAND)
	State.spel_data(MAND).erase(kamer_id)
	# the card AND its strip (a card's own `weg`), and its miss bubble
	var kaart = Ui.kaart_van("mand_som")
	if kaart != null:
		kaart.weg()
	Hits.wis_eigenaar(MAND)
	Snd.ja()
	_mand_speel(kamer_id)

## The play itself, after the right count: the animals run to the basket and
## dance; the wish, one star for taking part and the board's card.
func _mand_speel(kamer_id: String) -> void:
	var mp := decor_plek(kamer_id, "mand")
	var hier := _mand_spelers(kamer_id)
	if hier.is_empty():
		State.bewaar()
		render()
		return
	for i in hier.size():
		var g: Dictionary = hier[i]
		g["blij"] = true
		g["waar"] = kamer_id
		if not mp.is_empty():
			_speel_mee(str(g["id"]), int(mp["x"]) - 12 - i * 4,
				int(mp["z"]) + (6 if i % 2 == 1 else -6))
		else:
			World.solo(str(g["id"]), "Spelen")
	Econ.sterren(1, "spelen")
	taak_af("spelen")
	State.bewaar()
	if hier.size() == 1:
		Ui.toast("%s speelt met het balletje! 🧶" % hier[0]["naam"], "happy")
	else:
		Ui.toast("Ze spelen allemaal met het balletje! 🧶", "happy")
	render()

## Run to the play basket and bounce there.  The end state `blij` is what the
## arrival gives, and `mood("bouncy")` on TOP of it is what raises the animal's
## `wandel_kans` by 0.06 (world.md §2.6) — set before the walk it would break
## off the very order it was just given, so it waits for the walk to resolve.
## A `false` means another order took over; then the animal is not ours.
func _speel_mee(id: String, x: float, z: float) -> void:
	if await World.loop_naar(id, x, z, {"na": "blij"}):
		World.mood(id, "bouncy")

# ------------------------------------------------------------- het prikbord

## Game chips for the board (world.md §3.7).  A game says for itself when it
## belongs there; when it says nothing the default table below applies.
func spel_taken() -> Array:
	var uit: Array = []
	for id in Games.lijst():
		var def := Games.definitie(id)
		var t = def["taak"] if def.has("taak") else _spel_taak.get(id, null)
		if t == null or typeof(t) != TYPE_DICTIONARY:
			continue
		if not Games.ontgrendeld(id) or bool(def.get("stub", false)):
			continue
		# a card that leads to a game with nothing to do is an action that
		# cannot be carried out either (owner, 2026-09-23)
		if not Games.speelbaar_nu(id):
			continue
		var aan := true
		var wanneer = t.get("wanneer", null)
		if wanneer is Callable:
			aan = bool(wanneer.call(State.s))
		if not aan:
			continue
		var tekst = t.get("tekst", def.get("naam", id))
		if tekst is Callable:
			tekst = tekst.call(State.s)
		var prio = t.get("prio", HotelPrikbord.LAAG)
		if prio is Callable:          # hinkel: 2 while a guest wants to play, else 5
			prio = prio.call(State.s)
		uit.append({
			"id": str(t.get("id", id)), "spel": id,
			"icoon": str(t.get("icoon", "✨")), "tekst": str(tekst),
			"kamer": str(t.get("kamer", def.get("kamer", ""))),
			"actie": "game:" + id,
			"prio": int(prio), "klaar": false,
		})
	return uit

## The default board card per wave-2 game (world.md §3.7).  Built in `_ready`
## because a Dictionary constant cannot hold a Callable.
func _bouw_spel_taak() -> void:
	_spel_taak = {
		"voerkar": null,                     # already has its own 'voer' card
		"tobbe": {"id": "bad", "prio": 1, "icoon": "🛁",
			"wanneer": _wanneer_bad, "tekst": _tekst_bad},
		# `bedden` has no card of its own any more: it is step 4 of the check-in
		# and starts from the room question at the desk (owner, 2026-09-24)
		"bedden": null,
		"sleutels": {"icoon": "🔑", "tekst": "Hang de sleutels op",
			"wanneer": _wanneer_twee_gasten},
		"meubels": {"icoon": "📖", "tekst": "Koop iets moois",
			"wanneer": _wanneer_vijf_munten},
	}

func _wanneer_bad(_s: Dictionary) -> bool:
	return not bad_gast().is_empty()

func _tekst_bad(_s: Dictionary) -> String:
	var g := bad_gast(true)
	return "%s wil in bad" % g["naam"] if not g.is_empty() else "Tobbe-tijd"

func _wanneer_twee_gasten(s: Dictionary) -> bool:
	return (s["gasten"] as Array).size() >= 2

func _wanneer_vijf_munten(s: Dictionary) -> bool:
	return int(s["munten"]) >= 5

func bouw_taken(forceer := false) -> Array:
	return _prikbord.bouw(forceer)

func open_taken() -> int:
	return _prikbord.open_taken()

## `Hotel.taakAf(id)` — tick a card by task id OR by game id.
func taak_af(id: String) -> bool:
	var raak := _prikbord.taak_af(id)
	if raak and _bord_open:
		toon_bord()
	if raak:
		bord_veranderd.emit()
	return raak

## Tapping a card: the board closes, the round becomes free play, we travel to
## its room and then run its action.
func doe_taak(q: Dictionary) -> void:
	bord_dicht()
	State.s["ronde"] = "vrij"
	var kamer := str(q.get("kamer", ""))
	if not kamer.is_empty():
		naar_kamer(kamer)
	var actie := str(q.get("actie", ""))
	if actie == "bel":
		if (State.s["gasten"] as Array).is_empty() or State.plek_voor_gast():
			bel()
	elif actie == "avond":
		avondronde()
	elif actie.begins_with("game:"):
		Games.start(actie.substr(5))
	render()

func prikbord() -> void:
	bouw_taken()
	_bord_open = true
	toon_bord()
	bord_veranderd.emit()

## The board opens with the prikbord hotspot or the `📋 Prikbord` button.
func bord_open() -> void:
	prikbord()

## The bell, a card, the evening round and every game that starts close the
## board — and so does the child, with `Sluiten` or a tap beside the sheet.
func bord_dicht() -> bool:
	if not _bord_open:
		return false
	_bord_open = false
	Hits.wis_eigenaar(BORD)
	if _bord_blad != null:
		var blad = _bord_blad
		_bord_blad = null             # it is us closing it, not the child
		if is_instance_valid(blad):
			Ui.blad_dicht_als(blad)
	World.vuil()
	bord_veranderd.emit()
	return true

func bord_is_open() -> bool:
	return _bord_open

## The sheet the board was waiting for has closed; `Ui` forgets it only after
## this signal, so the board opens one step later.
func _na_ander_blad() -> void:
	toon_bord.call_deferred()

func prikbord_tik() -> void:
	if _bord_open:
		bord_dicht()
		return
	prikbord()

## The board is a sheet: today's cards pinned on cork, each naming its room,
## and under them at most two day messages (world.md §3.7).
##
## OWNER, 2026-09-23: "Plaatjes als [de receptie met het open bord] zijn veel te
## druk in iconen. en wekker zetten is bijvoorbeeld helemaal niet relevant aan
## waar de tekst geplaatst is".  The cards used to be bubbles in the receptie,
## hung round the little board wherever the band grid had room, and a card is
## about a room somewhere else in the hotel — "⏰ Wekker zetten" on the floor by
## the corridor door read as if that door were the clock.  So nothing of the
## board hangs in the world any more; the 📋 button on the board and its badge
## stay.  Built again (`stil`, no pop-in) when a card changes while it is open.
func toon_bord() -> void:
	Hits.wis_eigenaar(BORD)
	if not _bord_open or not scherm_klaar():
		return
	# Another sheet is up — the start screen that must be answered first, a
	# letter — and the board never pushes it away: it opens when that one
	# closes.
	var ander := Ui.huidig_blad()
	if ander != null and ander != _bord_blad:
		if not ander.gesloten.is_connected(_na_ander_blad):
			ander.gesloten.connect(_na_ander_blad, CONNECT_ONE_SHOT)
		return
	var kaarten: Array = (State.s["taken"] as Array).duplicate()
	if kaarten.is_empty():
		kaarten = [{"id": "leeg", "leeg": true, "icoon": "🐾", "tekst": BORD_LEEG}]
	var stil := _bord_blad != null
	_bord_blad = null                 # replaced, not closed by the child
	var blad = Ui.prikbord_blad(kaarten, _dag_bericht.slice(0, 2), doe_taak, stil)
	_bord_blad = blad
	if blad == null:
		return
	blad.gesloten.connect(func() -> void:
		if _bord_blad == blad:        # the child closed it
			_bord_blad = null
			bord_dicht())

# ------------------------------------------------------------- de avondronde

func avond_klaar() -> bool:
	return not (State.s["uitcheck"] as Array).is_empty()

func avondronde() -> void:
	# the moon rises once: the lamp's own "🌙 Avond" button calls this again
	# while it already is evening
	var was_avond := str(State.s.get("ronde", "")) == "avond"
	State.s["ronde"] = "avond"
	World.zet_ding("balielamp", {"model": "lampaan"})
	Snd.avond()
	if not was_avond:
		Ui.dagwissel("avond", "🌙 Avond")
	bord_dicht()
	naar_kamer("receptie")
	toon_avond()
	# the evening is in the save at once: a reload comes back in it (`start`)
	State.bewaar()
	avond_veranderd.emit()

## At the desk stands the family (one bubble per departing guest) or the lamp
## with "Morgen ▸".  No written day summary: the numbers are already in the bar.
func toon_avond() -> void:
	Hits.wis_eigenaar(AVOND)
	if str(State.s["ronde"]) != "avond":
		return
	var uit: Array = []
	for id in State.s["uitcheck"]:
		var g := State.gast_van(str(id))
		if not g.is_empty():
			uit.append(g)
	if World.levendig():
		# levendig (2026-12-17): who goes home comes to his place at the desk
		# himself, so the bubble hangs over a real animal and the queue moves
		# up after every bill — with or without a screen to draw it on
		for i in mini(3, uit.size()):
			_avond_naar_balie(uit[i], i)
	if not scherm_klaar():
		return
	if not uit.is_empty():
		for i in mini(3, uit.size()):
			var g: Dictionary = uit[i]
			if Ui.staand():
				_familie_tegel(g, i)
				continue
			Ui.wolk({"id": "av_" + str(g["id"]), "door": AVOND, "kamer": "receptie",
				# the family waits AT the desk, where its animal comes to be
				# checked out — not in the middle of the floor
				"x": _balieplek(i).get("x", 66), "z": _balieplek(i).get("z", 44),
				"hoog": 0, "prio": 11,
				# hung on the guest as he stands at the desk (his own quiet box),
				# so it stays over the desk on every screen and never ends up
				# below the room on a phone (2026-12-17)
				"volg": _volg_avond(str(g["id"]), i),
				# beside its own guest and on no other one of the queue, the
				# first in line choosing first (play test 2026-12-17: Boef's
				# family hung under Muis)
				"op": "gast", "d": 200.0 - i,
				"icoon": "👪", "tekst": str(g["naam"]),
				"tik": func(): reken_af(str(g["id"]))})
	else:
		# architecture.md §13 Q-X1-9: the desk lamp and the bar button must
		# agree, so with nobody to check out the lamp offers the next day.
		var lp := decor_plek("receptie", "balielamp")
		if Ui.staand():
			# an upright phone: the one thing left to do today stands first in the
			# panel, over the whole width
			Hits.maak({"id": "av_morgen", "door": AVOND, "kamer": "receptie",
				"x": lp.get("x", 0), "z": lp.get("z", 0), "y": 24, "prio": 11,
				"icoon": "🌙", "label": "Morgen ▸", "op": "aan", "paneel": true, "puls": -1.0,
				"titel": "Naar de volgende dag", "klas": "hotmorgen",
				"aan": func(_s) -> void: morgen()})
			World.vuil()
			return
		Ui.wolk({"id": "av_morgen", "door": AVOND, "kamer": "receptie",
			"x": lp.get("x", 0), "z": lp.get("z", 0), "hoog": 24, "prio": 11,
			"icoon": "🌙", "tekst": "Morgen ▸",
			"tik": func(): morgen()})
	World.vuil()

## An upright phone: the families of tonight stand first in the panel, one tile
## each in the order of the queue, over the thumb — the bill is the one thing
## left to do.  In the small room three labels lay over the three animals they
## were about; there each guest keeps his own name plate now.
func _familie_tegel(g: Dictionary, i: int) -> void:
	var id := str(g["id"])
	var p := _balieplek(i)
	# the tile shows the animal himself, and he takes the tap at the desk too
	var foto := Art.dier(str(g.get("kind", "hond")), "rust", 3, g.get("accessoires", []))
	Hits.maak({"id": "av_" + id, "door": AVOND, "kamer": "receptie",
		"tik_vlak": true, "data": {"beeld": foto.tex if foto != null else null},
		"x": p.get("x", 66), "z": p.get("z", 44), "y": 0, "prio": 11, "d": 200.0 - i,
		"volg": _volg_avond(id, i),
		"icoon": "👪", "label": str(g["naam"]), "op": "aan", "paneel": true, "puls": 4.0,
		"titel": "%s gaat naar huis" % str(g["naam"]), "klas": "hotmorgen",
		"aan": func(_s) -> void: reken_af(id)})

## Start the bill for one guest.  The guest walks to the desk itself: its
## family is waiting there.
##
## A bill that is already open is put back on the desk as it stands — never
## started over: a second tap on the family, the lamp again or a new evening
## would otherwise wipe its misses and its counted coins and hand out the same
## question as if it were new (R2).
func reken_af(id: String) -> void:
	var g := State.gast_van(id)
	if g.is_empty():
		return
	Hits.wis_eigenaar(AVOND)
	if Econ.rekening_bezig():
		Econ.herstel_rekening()
		_rekening_gast_naar_balie()
		return
	if World.levendig():
		# levendig: to his own place in the queue at the desk, hurrying while
		# nobody sees him (usually he stands there already, `toon_avond`)
		_avond_naar_balie(g, _avond_rij(id))
	elif str(g.get("waar", "")) != "receptie":
		g["waar"] = "receptie"
		var w := _balieplek()
		World.reis(str(g["id"]), "receptie",
			{"x": w.get("x", 24), "z": w.get("z", 114), "na": "wacht"})
	var fam: String = State.FAMILIES[posmod(int(State.s["famIdx"]), State.FAMILIES.size())]
	var nachten := int(g.get("nachten", 2))
	var prijs := int(g.get("prijs", 1))
	var betaald := int(g.get("betaald", 0))
	var biljet := bool(g.get("biljet", false))
	if betaald <= 0:
		var geld := Sommen.geld(State.band(), int(State.s["dag"]), nachten, prijs)
		betaald = int(geld["betaald"])
		biljet = bool(geld.get("biljet", false))
	Econ.rekening({"gast": g, "fam": fam, "nachten": nachten, "prijs": prijs,
		"totaal": nachten * prijs, "betaald": betaald, "biljet": biljet})

## The bill is finished: coins, a star, a letter, the guest goes home.
func _rekening_klaar(uit: Dictionary) -> void:
	var id := str(uit.get("gastId", ""))
	var g := State.gast_van(id)
	if World.levendig():
		_munt_van_kassa()        # the coin that flies to 💰 leaves from the till
	Econ.geef_munt(int(uit.get("totaal", 0)))
	Econ.sterren(1, "rekening")
	var brief := State.nieuwe_brief(g if not g.is_empty() else {"naam": "de gast"})
	(State.s["brieven"] as Array).append(brief)
	# levendig (2026-12-17): the coins fly on from the till to 💰, and the guest
	# says goodbye and walks out through the front door — marked BEFORE `sync`
	# below, which would otherwise take him away at once.  The save is final
	# right here all the same: he is out of `gasten` and his bed is free.
	if World.levendig():
		_tot_ziens(id)
	var over: Array = []
	for q in State.s["gasten"]:
		if str(q["id"]) != id:
			over.append(q)
	State.s["gasten"] = over
	var uitcheck: Array = []
	for q in State.s["uitcheck"]:
		if str(q) != id:
			uitcheck.append(q)
	State.s["uitcheck"] = uitcheck
	State.herbereken()
	World.sync(alle_dieren())
	taak_af("uit")
	State.bewaar()
	brief_op_muur(brief)
	toon_avond()
	render()

## Levendig, the evening (2026-12-17): a guest who goes home tonight walks to
## his place `i` at the desk — the queue: place 0 by the till, 1 and 2 beside
## it — through the doors from wherever he is, `World.GROF_HAAST` times faster
## while nobody sees him (`World.balie_wacht`), and waits there for his bill
## without wandering off.  A guest a running game has, one walking out, and one
## already on his way to that very place are left alone.
func _avond_naar_balie(g: Dictionary, i: int) -> void:
	var id := str(g.get("id", ""))
	var d = World.dier(id)
	if d == null or World.vertrekt(id):
		return
	if not Games.actief().is_empty() and (Games.speler() == id or Games.verwacht_dier(id)):
		return
	var p := _balieplek(i)
	var doel := Vector2(float(p["x"]), float(p["z"]))
	World.balie_wacht(id, true)
	g["waar"] = "receptie"
	if d.kamer == "receptie":
		var eind: Vector2 = d.punten.back() if not (d.punten as Array).is_empty() \
			else Vector2(d.x, d.z)
		if eind.distance_to(doel) > 2.0:
			World.ga(id, doel.x, doel.y, "wacht")
		return
	if d.reis_doel == "receptie" and is_finite(d.route_doel.x) \
			and d.route_doel.distance_to(doel) <= 2.0:
		return
	World.reis(id, "receptie", {"x": doel.x, "z": doel.y, "na": "wacht"})

## Levendig: the guest of a bill that is open (put back after a reload or a
## second tap) comes to his place at the desk too.
func _rekening_gast_naar_balie() -> void:
	if not World.levendig():
		return
	var gid := str(Econ.rekening_stand().get("gastId", ""))
	var g := State.gast_van(gid)
	if not g.is_empty():
		_avond_naar_balie(g, _avond_rij(gid))

## Guest `id`'s place in tonight's queue at the desk: how many guests who go
## home stand before him (`toon_avond` counts the same way).
func _avond_rij(id: String) -> int:
	var rij := 0
	for q in State.s["uitcheck"]:
		if str(q) == id:
			break
		if not State.gast_van(str(q)).is_empty():
			rij += 1
	return mini(rij, 2)

## The family's bubble hangs on its guest as he stands at place `i` of the desk
## (his quiet box there, `World.vlak_in_rust`): over the animal once he is
## there, and always inside the room — never on the open floor or below it.
func _volg_avond(id: String, i: int) -> Callable:
	return func() -> Dictionary:
		var p := _balieplek(i)
		return {"x": p["x"], "z": p["z"], "kamer": "receptie",
			"vlak": World.vlak_in_rust(id, float(p["x"]), float(p["z"]))}

## Levendig, the bill is paid: the guest hops and says his happy sound, stands
## a moment, then walks out through the front door (`World.vertrek`) and is
## gone on its threshold.  Where that cannot be (another room in view, reduced
## motion) `sync` takes him away at once, as it always did.
const TOT_ZIENS_TIKKEN := 10    ## ticks between the goodbye hop and the first step out
func _tot_ziens(id: String) -> void:
	var d = World.dier(id)
	if d == null or not World.vertrek(id, TOT_ZIENS_TIKKEN):
		return
	World.juich(id)
	Snd.dier_blij(str(d.kind))

## The coin that flies to the 💰 badge (`UiHud._erbij`) starts at the till on
## the desk instead of the middle of the screen.
func _munt_van_kassa() -> void:
	if not scherm_klaar() or World.kamer_nu() != "receptie":
		return
	var t := _kassa_plek()
	var p: Vector2 = World.mik_punt(float(t["x"]), float(t["z"]), float(t["y"]))
	UiHud.munt_van(Ui.knoplaag.get_global_rect().position + p)

## Where the bill's coins land: the till on the desk (the bill's own counter,
## `HotelRekening._toonbank`), at the height of the desk top.
func _kassa_plek() -> Dictionary:
	var k := decor_plek("receptie", "kassa")
	if k.is_empty():
		k = _balieplek()
	return {"x": float(k.get("x", 0)), "z": float(k.get("z", 0)),
		"y": float(Rooms.hoogte("receptie", 1.0 / 6.0))}

## Levendig: the coins hop from the paying guest onto the till (the bill's
## `_gelukt`, right after the right answer — never before, never on a miss).
func betaald_aan_balie(id: String) -> void:
	if not World.levendig():
		return
	var t := _kassa_plek()
	World.betaal(id, float(t["x"]), float(t["z"]), float(t["y"]))

# ------------------------------------------------------------------ brieven

## `briefOpMuur(brief)` — the sheet with the fresh thank-you letter and the one
## button under it.  The shell draws `POST.titel`, the letter and `POST.knop`;
## confirming calls `brief_opgehangen()` (world.md §3.6, §7.8).
func brief_op_muur(brief: Dictionary) -> void:
	Snd.brief()
	brief_gereed.emit(brief)

## The child hung the letter on the wall.
func brief_opgehangen() -> void:
	Ui.toast(POST["toast"], "happy")
	render()

## `brievenMuur()` — everything the letter wall sheet needs, in one dictionary.
## With no letters yet it explains how to earn one instead of showing a blank.
func brievenmuur() -> Dictionary:
	var brieven: Array = State.s["brieven"]
	return {
		"titel": BRIEVENMUUR["titel"],
		"brieven": brieven.duplicate(true),
		"uitleg": BRIEVENMUUR["uitleg"],
		"hint": BRIEVENMUUR["hint"] if brieven.is_empty() else "",
		"sluiten": BRIEVENMUUR["sluiten"],
	}

# --------------------------------------------------------------- hotspots

# ------------------------------------------------------------- komt eraan

const KOMT := "komt"           ## owner of the "X komt eraan" bubbles
const DIER_ICOON := {"hond": "🐶", "poes": "🐱", "konijn": "🐰", "gans": "🦆", "vos": "🦊", "varken": "🐷",
	"beer": "🐻", "kikker": "🐸", "pinguin": "🐧", "olifant": "🐘"}
var _komt: Dictionary = {}     ## guest id -> spot id of its bubble

## A guest walking in from a room you cannot see — back to the desk, or on his
## way to a wish — gets a bubble at the door he will come through, with his
## pictogram, his name and a bar that fills until he steps into view (owner,
## 2026-09-14).  Gone the moment he is in the room.  Owned by the hotel, so a
## game's `wis_alles` and the hotel's own `render()` leave it alone.
##
## While a game runs every hotel button steps aside (`Hits` voorrang), but the
## bubble of the animal that game waits for (`ctx.wacht_op`) stays: it is
## marked `data.spel` with the running game, and its `👀 Volg` walks along with
## him into the game's room (owner, 2026-09-23: "Bij het zwembad is er geen
## volg optie om boef aan te komen tenzij ik eerst op 'terug' druk").
func komt_eraan() -> void:
	if not scherm_klaar():
		return
	var nu := World.kamer_nu()
	var spel := Games.actief()
	var gezien := {}
	for id in World.onderweg_naar(nu):
		var d = World.dier(id)
		if d == null:
			continue
		gezien[id] = true
		var voor: String = spel if not spel.is_empty() and Games.verwacht_dier(id) else ""
		var f := World.reis_voortgang(id)
		var sid: String = "%s_%s" % [KOMT, id]
		var s := Hits.spot(sid)
		if s != null and is_instance_valid(s.knoop):
			(s.knoop as UiWolk).zet_voortgang(f)
			s.data["spel"] = voor
			continue
		var dp := Rooms.deur(nu, World.reis_van(id))
		var gast: String = id
		Ui.wolk({"id": sid, "door": KOMT, "kamer": nu,
			"x": float(dp.get("ix", 20.0)), "z": float(dp.get("iz", 20.0)), "hoog": 30,
			"icoon": str(DIER_ICOON.get(str(d.kind), "🐾")),
			"tekst": "%s komt eraan" % str(d.naam), "voortgang": f, "prio": 8,
			"klas": "komt", "titel": "Volg %s" % str(d.naam), "knop": VOLG_KNOP,
			"tik": func(_s): volg(gast)})
		var nieuw := Hits.spot(sid)
		if nieuw != null:
			nieuw.data["spel"] = voor
		_komt[id] = sid
	for id in _komt.keys():
		if not gezien.has(id):
			Hits.weg(_komt[id])
			_komt.erase(id)

# ------------------------------------------------------------------ volgen

const VOLG_KNOP := "👀 Volg"
const VOLG_TEKEN := "👀"       ## on the name plate of the guest you walk along with
var _volg_id := ""             ## that guest, or ""
var _volgt_zelf := false       ## the walk switches rooms itself: that is no "stop"
var _volg_beurt := -1          ## the game start the walk belongs to (`Games.beurt`), -1 outside a game

## "👀 Volg" on a "komt eraan" bubble (owner, 2026-09-23): the camera goes to
## the guest and walks along with him, room by room through the doors, until
## he is in the room he was heading for — which is where you were looking.
## Choosing a room yourself, or a game that starts, ends the walk.
##
## While a game runs, only the animal that game waits for may be followed
## (`Games.verwacht_dier`, owner 2026-09-23: "Bij het zwembad is er geen volg
## optie om boef aan te komen tenzij ik eerst op 'terug' druk"): the walk ends
## in the game's room, where the game then begins, and it ends with the game.
func volg(id: String) -> void:
	var d = World.dier(id)
	if d == null or d.reis_doel == "":
		return
	var spel := not Games.actief().is_empty()
	if spel and not Games.verwacht_dier(id):
		return
	if _volg_id != id:
		stop_volgen()
	_volg_id = id
	_volg_beurt = Games.beurt() if spel else -1
	Ui.zet_plaat_teken(id, VOLG_TEKEN)
	_volg_stap()

## The guest the camera walks along with, or "".
func volgt() -> String:
	return _volg_id

## `terug`: a walk along during a game that ends before he is in the game's
## room — the guest gone, or no longer awaited — brings the camera back there,
## so the child is never left in a room whose doors the game hides.
func stop_volgen(terug := false) -> void:
	if _volg_id.is_empty():
		return
	Ui.zet_plaat_teken(_volg_id, "")
	_volg_id = ""
	var beurt := _volg_beurt
	_volg_beurt = -1
	if not terug or beurt < 0 or Games.actief().is_empty() or Games.beurt() != beurt:
		return
	var kamer := Games.actieve_kamer()
	if Rooms.bestaat(kamer) and kamer != World.kamer_nu():
		naar_kamer(kamer)

## May the walk go on?  Outside a game: as long as no game runs.  During one:
## as long as that start runs and still waits for him.
func _volg_mag() -> bool:
	if _volg_beurt < 0:
		return Games.actief().is_empty()
	return not Games.actief().is_empty() and Games.beurt() == _volg_beurt \
		and Games.verwacht_dier(_volg_id)

## Every drawn frame: has the guest gone through a door?  Then the camera goes
## through it too — the same room change as tapping that door, sound and all.
## In the room he was heading for, the walk is done.
func _volg_stap() -> void:
	if _volg_id.is_empty():
		return
	var d = World.dier(_volg_id)
	if d == null or not _volg_mag():
		stop_volgen(true)
		return
	if d.kamer != World.kamer_nu():
		_volgt_zelf = true
		naar_kamer(d.kamer)
		_volgt_zelf = false
	if d.reis_doel == "":
		stop_volgen(true)

## Every button the hotel itself owns, laid out again after each render.
func hotspots() -> void:
	Hits.wis_eigenaar(EIGENAAR)
	if not scherm_klaar():
		return
	var nu := World.kamer_nu()
	var r = Rooms.get_kamer(nu)
	if r == null:
		return
	if nu == "receptie" and not _balie_gast.is_empty() and Ui.staand():
		return          # the camera stands at the desk (`_balie_camera`): no door in view
	for dp in _deur_punten(r):
		var doel = Rooms.get_kamer(str(dp.get("naar", "")))
		if doel == null or bool(dp.get("lift", false)):
			continue
		var w := wacht_in(str(dp["naar"]))
		var naar := str(dp["naar"])
		# the adventure: a door to a room that is still shut wears a lock and
		# the stars still to earn; a tap says so and goes nowhere
		if not kamer_open(naar):
			Hits.maak({"id": "deur_%s_%s" % [nu, naar], "door": EIGENAAR, "kamer": nu,
				"x": dp.get("x", 0), "z": dp.get("z", 0), "y": 9,
				"icoon": UiTekst.AVONTUUR_SLOT_ICOON, "label": doel.naam,
				"titel": UiTekst.avontuur_slot(Avontuur.nog(State.s, naar),
					Avontuur.met_lidwoord(naar)),
				"badge": UiTekst.avontuur_nog(Avontuur.nog(State.s, naar)),
				"klas": "hotdeur hotslot", "prio": 11, "op": "aan",
				"kind": "drop", "drop": "deur",
				"data": {"naar": naar, "kamer": nu, "op_slot": true},
				"tik_vlak": true, "volg": _volg_deur(nu, naar),
				"aan": func(_s): zeg_slot(naar)})
			continue
		# The door opening is its object (I1 finding 5): the button hangs beside
		# the hole instead of over it, and `Hits.dekking` measures something.
		# `prio` 11, above the bell, the board and its task cards (10): a door
		# sign has one right place, in front of its door, and the cards the
		# board spreads over the room float anyway — the third one used to take
		# the floor in front of the receptie's gang door and push the sign up
		# onto the wall (owner, 2026-09-23).
		Hits.maak({"id": "deur_%s_%s" % [nu, naar], "door": EIGENAAR, "kamer": nu,
			"x": dp.get("x", 0), "z": dp.get("z", 0), "y": 9,
			"icoon": doel.icoon, "label": doel.naam,
			"titel": "Ga naar %s" % doel.naam,
			"badge": str(w) if w > 0 else "", "klas": "hotdeur", "prio": 11, "op": "aan",
			"kind": "drop", "drop": "deur", "data": {"naar": naar, "kamer": nu},
			# a tap on the opening itself goes through too, not only one on
			# the sign (owner, 2026-09-25, about the bowl: `Hits.tik_onder`)
			"tik_vlak": true,
			"puls": -1.0 if _wijst_naar_nieuw(nu, naar) else 0.0,
			"volg": _volg_deur(nu, naar),
			"aan": func(_s): naar_kamer(naar)})
	_lift_knop(nu)
	# While a game runs the hotel's own buttons are off the glass anyway
	# (`Hits` hides them) — and a game may BORROW one (`ctx.hotspots.pak`, the
	# voerkar takes the bowls), so then they are all made as they always were.
	# Outside a game a button stands only where a tap does something.
	var spel := not Games.actief().is_empty()
	if nu == "receptie":
		var bp := decor_plek("receptie", "bel")
		# Only where ringing brings a guest: room for one more animal in some
		# bedroom (a free bed, or floor for a new one) and nobody at the desk
		# yet.  With every room full or a guest still checking in, a tap only
		# said "alle kamers vol" or "Er staat al iemand" (owner, 2026-09-23:
		# "actions ... are available ... but when you click on them you can't
		# execute them ... this provides visual clutter").
		var vrij := State.s["nieuweGast"] == null and State.s["checkin"] == null \
			and State.plek_voor_gast()
		if bp.is_empty() or not (vrij or spel):
			Hits.weg("bel")
		else:
			# In the morning the bell is THE thing to do, and it says so: it
			# pulses until a guest is checked in (owner, 2026-09-23: "laat niet
			# het prikbord zien als start. De gebruiker moet gewoon op de bel
			# drukken").  -1: for as long as this button stands.
			Hits.maak({"id": "bel", "door": EIGENAAR, "kamer": "receptie",
				"x": bp["x"], "z": bp["z"], "y": 20, "icoon": "🔔", "label": "Bel",
				"op": "aan", "badge": "!",
				"puls": -1.0 if (str(State.s["ronde"]) == "ochtend" and not spel) else 0.0,
				"titel": "Bel voor de volgende gast", "klas": "hotbel vrij", "prio": 10,
				"paneel": true,
				"aan": func(_s): bel()})
		var pp := decor_plek("receptie", "prikbord")
		if not pp.is_empty():
			var open := open_taken()
			# Same priority as the bell and the board's own cards: they are the
			# three controls of the morning round, and the button that opens the
			# board must not be pushed off the board by the cards on it (V1-5).
			Hits.maak({"id": "prikbord", "door": EIGENAAR, "kamer": "receptie",
				"x": pp["x"], "z": pp["z"], "y": 22, "icoon": "📋", "op": "aan",
				"label": "Prikbord", "badge": str(open) if open > 0 else "",
				"titel": "Het prikbord met de taakjes", "prio": 10, "klas": "hotbord",
				"aan": func(_s): prikbord_tik()})
		var lp := decor_plek("receptie", "balielamp")
		# (an upright phone in the evening: "🌙 Avond" stands lit at the thumb and
		# the desk belongs to the queue)
		var al_avond := Ui.staand() and str(State.s.get("ronde", "")) == "avond"
		if avond_klaar() and not lp.is_empty() and not al_avond:
			Hits.maak({"id": "lamp", "door": EIGENAAR, "kamer": "receptie",
				"x": lp["x"], "z": lp["z"], "y": 20, "icoon": "🌙", "label": "Avond",
				"op": "aan", "titel": "De avondronde", "klas": "hotlamp aan", "prio": 9,
				"aan": func(_s): avondronde()})
		else:
			Hits.weg("lamp")
	# A bed has no button at all.  An OCCUPIED bed never had one: the sleeping
	# animal with its name plate already says it.  A FREE bed had one while a
	# guest waited for a bed; since 2026-09-24 the check-in chooses a ROOM and the
	# beds game gives that room its beds (owner: "Je moet bij bellen van het dier
	# een kamer voor het dier kiezen"), so a tap on a bed has nothing to do.
	var mp := decor_plek(nu, "mand")
	if not mp.is_empty():
		var wil := 0
		for g in State.s["gasten"]:
			if str(g.get("kamer", "")) == nu and str(g.get("behoefte", "")) == "spelen" \
					and not g.get("blij", false):
				wil += 1
		# only when somebody in this room wants to play: otherwise a tap only
		# said "🧶 Straks samen spelen" (owner, 2026-09-23)
		if wil <= 0 and not spel:
			Hits.weg("mand_%s" % nu)
		else:
			Hits.maak({"id": "mand_%s" % nu, "door": EIGENAAR, "kamer": nu,
				"x": mp["x"], "z": mp["z"], "y": 8, "icoon": "🧶", "label": "Speelmand",
				"op": "aan", "titel": "De speelmand", "badge": str(wil) if wil > 0 else "", "prio": 7,
				"puls": _puls_van("mand_%s" % nu),
				"aan": func(_s): tik_mand(nu)})
	for slot in _slots(nu, "bak"):
		var sid := str(slot.get("id", ""))
		if bool(slot.get("tijdelijk", false)):
			Hits.weg("bak_%s_%s" % [nu, sid])
			continue
		var niveau := _bak_stand(nu, sid)
		var hier := 0
		var honger := 0
		for g in State.s["gasten"]:
			if str(g.get("kamer", "")) == nu:
				hier += 1
				if not g.get("gegeten", false):
					honger += 1
		# a bowl is something to tap when there is food in it and somebody here
		# still has to eat (the tap feeds them); an empty one only said "🍪 Vul
		# eerst de voerkar" or "🍽 Hier slaapt niemand" — the hungry guest's
		# own 🍪 bubble already says it (owner, 2026-09-23)
		if not spel and (niveau <= 0 or honger <= 0):
			Hits.weg("bak_%s_%s" % [nu, sid])
			continue
		Hits.maak({"id": "bak_%s_%s" % [nu, sid], "door": EIGENAAR, "kamer": nu,
			"x": slot.get("x", 0), "z": slot.get("z", 0), "y": 7,
			"icoon": "🍪" if niveau > 0 else "🍽",
			"label": "Vol" if niveau > 0 else "Leeg",
			"badge": "!" if niveau == 0 and hier > 0 else "",
			"titel": "Er ligt eten in het bakje" if niveau > 0 else "Het bakje is nog leeg",
			"kind": "drop", "drop": "bak", "data": {"kamer": nu, "slot": sid},
			# the bowl itself is the button, not only "🍽 Leeg" under it (owner,
			# 2026-09-25: "er staat 'Tik op het bakje' maar wanneer ik op het
			# bakje tik gebeurt er niks")
			"tik_vlak": true,
			"klas": "hotbak vol" if niveau > 0 else "hotbak", "prio": 7, "op": "aan",
			"puls": _puls_van("bak_%s_%s" % [nu, sid]),
			"aan": func(_s): tik_bak(nu, sid)})
	_wens_wolken(nu)

## The wish pictograms above the animals that are here.  A game that plays in
## this room owns the screen: its buttons come first, so the wish bubbles step
## aside until it stops (world.md §5.2).
func _wens_wolken(nu: String) -> void:
	var spel_hier := false
	var spel := Games.actief()
	if not spel.is_empty():
		var sd := Games.definitie(spel)
		spel_hier = Games.actieve_kamer() == nu or str(sd.get("kamer", "")) == nu
		if not spel_hier:
			for id in Hits.lijst():
				var s = Hits.spot(id)
				if s != null and s.door == spel and s.kamer == nu:
					spel_hier = true
					break
	var wens_nr := 0
	var nieuw = State.s["nieuweGast"]
	# An upright phone (2026-12-28): the room is 360 units wide, and five bubbles
	# "🍪 eten" over five animals bury the door signs and each other.  There one
	# bubble per KIND of wish, over the first animal that has it, with the number
	# of animals who want the same on its badge — a tap on any of them did the
	# same thing already (the cart feeds every hungry guest, the basket is the
	# room's).
	var bundel := {}                  # behoefte (upright; else the guest) -> [guest, how many, the bubble]
	var staand := Ui.staand()
	for g in alle_dieren():
		var id := str(g["id"])
		if str(g.get("waar", "")) != nu or spel_hier:
			Hits.weg("wens_" + id)
			continue
		if nieuw != null and str(nieuw["id"]) == id:
			Hits.weg("wens_" + id)      # the guest at the desk has its own bubble
			continue
		# in the evening a guest who goes home tonight wants nothing any more:
		# he waits at the desk under his family's 👪 (play test 2026-12-17)
		if str(State.s.get("ronde", "")) == "avond" and (State.s["uitcheck"] as Array).has(id):
			Hits.weg("wens_" + id)
			continue
		var b := str(g.get("behoefte", ""))
		if not State.BEHOEFTE.has(b) or behoefte_klaar(g):
			continue
		var d = World.dier(id)
		if d != null and d.staat == "eet":
			Hits.weg("wens_" + id)
			continue
		var bh: Dictionary = State.BEHOEFTE[b]
		if staand and bundel.has(b):
			(bundel[b] as Array)[1] = int((bundel[b] as Array)[1]) + 1
			Hits.weg("wens_" + id)
			continue
		var hoog := 58 + (wens_nr % 2) * 13
		wens_nr += 1
		var zin: String = "%s %s" % [g["naam"], bh["tekst"]]
		bundel[b if staand else id] = [id, 1, {"id": "wens_" + id, "door": EIGENAAR, "kamer": nu, "hoog": hoog,
			"icoon": bh["icoon"], "tekst": wens_woord(b), "titel": zin,
			"klas": "hotwens", "prio": 6, "volg": _volg_dier(id, hoog),
			"tik": func(_s): wens_tik(id)}]
	for b in bundel:
		var o: Dictionary = (bundel[b] as Array)[2]
		var n := int((bundel[b] as Array)[1])
		if n > 1:
			o["badge"] = n
			o["titel"] = "%s (%d dieren)" % [str(o["titel"]), n]
		Ui.wolk(o)

# ------------------------------------------------------------ een wens volgen

## A tap on a wish takes you where it can come true (owner, 2026-09-23:
## "Wanneer boef nu eten wil weet ik niet waar ik naar toe moet. Als ik eten druk
## gebeurt er niks dat zou me naar de keuken moeten brengen").  It does what the
## card of that wish on the board does: a wish a game fulfils opens that game in
## its room — the voerkar in the keuken for 🍪 while his bowl is empty, the tub,
## the pool, the stall — and a wish the hotel fulfils itself takes you to the
## thing to tap there, his bowl with food in it or the play basket, which then
## pulses for a moment (`WIJS_S`).  A tap used to toast the wish once more.
const WIJS_S := 4.0
var _wijs := {"id": "", "tot": 0}   ## the hotel button a tapped wish points at

func wens_tik(gast_id: String) -> void:
	var g := gast_bij_id(gast_id)
	if g.is_empty():
		return
	var b := str(g.get("behoefte", ""))
	var kamer := str(g.get("kamer", ""))
	if b == "eten" and not kamer.is_empty():
		for slot in _slots(kamer, "bak"):
			var sid := str(slot.get("id", ""))
			if not bool(slot.get("tijdelijk", false)) and _bak_stand(kamer, sid) > 0:
				_ga_en_wijs(kamer, "bak_%s_%s" % [kamer, sid])
				return
		if _speelbaar("voerkar") and Games.speelbaar_nu("voerkar"):
			doe_taak({"kamer": "keuken", "actie": "game:voerkar"})
		else:
			naar_kamer("keuken")
		return
	if b == "spelen" and not kamer.is_empty():
		_ga_en_wijs(kamer, "mand_%s" % kamer)
		return
	var spel := _spel_voor_wens(b)
	if not spel.is_empty():
		doe_taak({"kamer": str(Games.definitie(spel).get("kamer", "")), "actie": "game:" + spel})
		return
	var p := plek_van_behoefte(g)
	if not str(p.get("kamer", "")).is_empty():
		naar_kamer(str(p["kamer"]))

## The game that fulfils this wish and can be played right now, or "".
func _spel_voor_wens(b: String) -> String:
	var vast := str(WENS_SPEL.get(b, ""))
	if not vast.is_empty() and _speelbaar(vast) and Games.speelbaar_nu(vast):
		return vast
	for id in Games.lijst():
		if _spel_wil(Games.definitie(id), b) and _speelbaar(id) and Games.speelbaar_nu(id):
			return str(id)
	return ""

## To that room, and the button of the thing pulses there for a moment.
func _ga_en_wijs(kamer: String, knop_id: String) -> void:
	_wijs = {"id": knop_id, "tot": Time.get_ticks_msec() + int(WIJS_S * 1000.0)}
	if World.kamer_nu() != kamer:
		naar_kamer(kamer)
	else:
		hotspots()

## How long a hotel button pulses: `WIJS_S` for the one a tapped wish points
## at, while that lasts; 0 for every other one.
func _puls_van(knop_id: String) -> float:
	if str(_wijs["id"]) != knop_id:
		return 0.0
	var rest := (int(_wijs["tot"]) - Time.get_ticks_msec()) / 1000.0
	return rest if rest > 0.1 else 0.0

# ---------------------------------------------------------------- bakjes

## Every bowl of the hotel with its level.  Empty until W1 lands `Rooms.slots`.
func alle_bakken() -> Array:
	var uit: Array = []
	for kamer_id in Rooms.lijst():
		for slot in _slots(kamer_id, "bak"):
			var sid := str(slot.get("id", ""))
			uit.append({"kamer": kamer_id, "slot": sid,
				"niveau": _bak_stand(kamer_id, sid)})
	return uit

## The bowls of rooms where guests sleep and that are empty.
func lege_bakken() -> Array:
	var uit: Array = []
	for b in alle_bakken():
		if int(b["niveau"]) > 0:
			continue
		for g in State.s["gasten"]:
			if str(g.get("kamer", "")) == str(b["kamer"]):
				uit.append(b)
				break
	return uit

# --------------------------------------------------------- kleine hulpjes

## Where a named thing stands: the room's fixed decor first, then the loose
## things a game put down (world.md §5.1 `plek`).
func decor_plek(kamer_id: String, naam: String) -> Dictionary:
	var r = Rooms.get_kamer(kamer_id)
	if r != null:
		for d in r.decor:
			if str(d.get("n", "")) == naam or str(d.get("sleutel", "")) == naam:
				return {"kamer": kamer_id, "x": d.get("x", 0), "z": d.get("z", 0)}
	# the desk lamp and the trolley are movable "dingen" and were lifted out
	# of the room's own decor list at boot (world.md §1.3)
	var ding := World.ding(naam)
	if not ding.is_empty():
		return {"kamer": str(ding["kamer"]), "x": ding["x"], "z": ding["z"]}
	var stuk := World.decor_plek(naam, kamer_id)
	if not stuk.is_empty():
		return {"kamer": str(stuk["kamer"]), "x": stuk["x"], "z": stuk["z"]}
	return {}

## A bubble that walks with its animal, and knows how big that animal draws:
## with the guest's own rectangle the band grid keeps the guest whole
## (HOTEL.md §9) instead of guessing from the aim point (I1 finding 5).
func _volg_dier(id: String, hoog: float = 54.0) -> Callable:
	return func() -> Dictionary:
		var d = World.dier(id)
		if d == null:
			return {}
		return {"x": d.x, "z": d.z, "y": hoog, "kamer": d.kamer,
				"vlak": World.vlak_van_dier(id), "d": d.x + d.z + 0.6, "dier": id}

## The check-in card's anchor: the guest's spot at the desk, with the box the
## guest will have THERE, so the card leaves room for it and does not follow
## it in from the corridor door.
func _volg_balieplek(id: String) -> Callable:
	return func() -> Dictionary:
		var p := _balieplek()
		# the guest as he will stand at the desk, in his quiet pose: a box that
		# changed with every frame he is drawn in made the lobby flicker
		var vak := World.vlak_in_rust(id, float(p["x"]), float(p["z"]))
		return {"x": p["x"], "z": p["z"], "y": float(_ci_hoog()), "kamer": "receptie",
			"vlak": vak}

## The lift (owner, 2026-09-24: "Het is de bedoeling dat het hotel heel groot
## en hoog aanvoelt net als Habbo Hotel"; stairs from 2026-09-25 to 2026-11-19,
## and the lift with its panel again since, owner: "Ik wil de trap weghalen en
## weer vervangen voor een selectie menu"): ONE button on its opening, whatever
## floor it is on.  A tap opens the lift's panel (`lift_gevraagd`; the shell
## shows the tower of the map, `scenes/main.gd::_lift`), and a room tapped there
## is where you go — any floor in one ride.  The button is a door sign like
## every door's (`klas: hotdeur`), so it hangs where they hang and steps aside
## during a sum as they do, and a tap on the opening itself opens the panel too
## (`tik_vlak`).  Its badge counts the wishes waiting on the other floors.
func _lift_knop(nu: String) -> void:
	var lp := Rooms.lift_punt(nu)
	if lp.is_empty() or Rooms.lift_kamers().size() < 2:
		return
	var w := 0
	for id in Rooms.lijst():
		if Rooms.etage(id) != Rooms.etage(nu):
			w += wacht_in(id)
	Hits.maak({"id": lift_knop_id(nu), "door": EIGENAAR, "kamer": nu,
		"x": lp.get("x", 0), "z": lp.get("z", 0), "y": 9,
		"icoon": UiTekst.LIFT_ICOON, "label": UiTekst.LIFT, "titel": UiTekst.LIFT_TITEL,
		"badge": str(w) if w > 0 else "", "klas": "hotdeur hotlift", "prio": 11,
		"puls": -1.0 if _wijst_naar_nieuw(nu, "", true) else 0.0,
		"op": "aan", "tik_vlak": true, "volg": _volg_lift(nu),
		"aan": func(_s): vraag_lift(nu)})

## The id of the lift's button in a room: `lift_receptie`.
static func lift_knop_id(kamer: String) -> String:
	return "lift_%s" % kamer

## Open the lift's panel in `kamer` (what a tap on its button does); the ride
## itself is `naar_kamer`, once a room on the panel is tapped.  False where no
## lift stops.
func vraag_lift(kamer: String) -> bool:
	if Rooms.lift_punt(kamer).is_empty():
		return false
	lift_gevraagd.emit(kamer)
	return true

func _volg_lift(kamer_id: String) -> Callable:
	return func() -> Dictionary:
		return {"vlak": World.vlak_van_lift(kamer_id)}

## The same for a door: its rectangle moves with the camera, so it is measured
## every pass instead of once at creation.
func _volg_deur(kamer_id: String, naar: String) -> Callable:
	return func() -> Dictionary:
		return {"vlak": World.vlak_van_deur(kamer_id, naar)}

func _plek(fx: float, fz: float) -> Dictionary:
	return Rooms.plek("receptie", fx, fz)

## Where a guest stands AT the desk: on the floor in front of the counter — the
## first in front of its middle, by the till, the next ones beside it.  The
## check-in and the bill both happen here and the family that comes to fetch
## its animal waits here (owner, 2026-09-23: the guest "at the desk" waited by
## the bench in the far corner while its card hung at the desk).  From the
## `Kamer.balie` footprint, so a desk that moves takes its spot along.
const BALIE_VOOR := 17          ## voxels in front of the desk's front edge
## One step along the queue, in x AND in z (until 2026-12-17: 20, then 26 along
## the desk only — the guests overlapped on every screen).  The queue runs from
## place 0 by the till to the left and into the room with x + z fixed, so on
## the glass it is ONE level row; 17 + 17 is 68 drawn units from guest to guest,
## the widest pair of kinds side by side (fox and pig: 38 right + 30 left).
const BALIE_NAAST := 17

## The same three for the beds game, which asks its question at the desk as
## step 4 of the check-in: where the guest stands, the anchor its card shares
## with the check-in's own card, and that card's height.
func balieplek(i: int = 0) -> Dictionary:
	return _balieplek(i)

func balie_anker(id: String) -> Callable:
	return _volg_balieplek(id)

func balie_hoog() -> int:
	return _ci_hoog()

func _balieplek(i: int = 0) -> Dictionary:
	var r = Rooms.get_kamer("receptie")
	if r == null or (r.balie as Dictionary).is_empty():
		return _plek(0.55, 0.37)
	var mid := (float(r.balie["x0"]) + float(r.balie["x1"])) * 0.5
	var stap := posmod(i, 3) * BALIE_NAAST
	return {"kamer": "receptie", "x": JsGetal.rond(mid - stap),
		"z": int(r.balie["z1"]) + BALIE_VOOR + stap}

# ---- the few places where the hotel reaches into `Rooms` and `World`.  They
#      live together here, so a rename on that side is one edit on this one.

func _slots(kamer_id: String, soort: String) -> Array:
	return Rooms.slots(kamer_id, soort)

func _slot(kamer_id: String, slot_id: String) -> Dictionary:
	return Rooms.slot(kamer_id, slot_id)

## `Rooms.deur_punten` is keyed by the room it leads to; the hotel wants a list.
func _deur_punten(r) -> Array:
	var uit: Array = []
	for naar in r.deur_punten:
		var dp: Dictionary = (r.deur_punten[naar] as Dictionary).duplicate()
		dp["naar"] = naar
		uit.append(dp)
	return uit

func _bak_stand(kamer_id: String, slot_id: String) -> int:
	return World.bak_stand(kamer_id, slot_id)

# ------------------------------------------------------------- het avontuur
##
## Het avontuur (owner, 2026-12-28; the counting is `hotel/avontuur.gd`): the
## hotel opens room by room, for stars EARNED.  Here is everything that
## happens in the running hotel: what a shut door says, the quiet moment a room
## opens in, its present, and the small messages (a new rank, a cup).

var _avontuur_bezig := false       ## busy opening: its own `render` does not come back in
var _avontuur_wacht := false       ## a later `avontuur_stap` is on its way
var _meld_rij: Array = []          ## [{tekst, soort}]: toasts for the next quiet moments
var _slot_zin := ""                ## what the last tapped lock said
const AVONTUUR_NA := 1.0           ## seconds before the step looks again
const AVONTUUR_TUSSEN := 3.2       ## ... and between two messages
var _meld_vanaf := 0               ## ticks (ms): no message before this (the banner plays)

## May the child (a guest, a wish, a game) be in room `id` now?
func kamer_open(id: String) -> bool:
	return Avontuur.is_open(State.s, id)

## A lock was tapped — a door, a chip of the room bar, a card that leads there:
## never a dead end, never a counted tap.  It says how many stars are still to
## earn, "🔒 Nog 3 ⭐ voor het zwembad" (≤ 8 words, ≤ 40 characters).
##
## `toast` false: the caller shows the sentence itself (the map: a toast hangs
## under a sheet).
func zeg_slot(kamer: String, toast := true) -> String:
	var nog := Avontuur.nog(State.s, kamer)
	_slot_zin = UiTekst.avontuur_slot(nog, Avontuur.met_lidwoord(kamer))
	print("[probe] slot kamer=", kamer, " nog=", nog, " \"", _slot_zin, "\"")
	Snd.zacht()
	if toast:
		Ui.toast(_slot_zin, "kind")
	return _slot_zin

## What the last tapped lock said ("" = none yet).
func slot_zin() -> String:
	return _slot_zin

## Does this door of room `nu` (or, `lift`, its lift) lead to the room that
## opened last and was not visited yet?  Then its sign pulses: the way there.
func _wijst_naar_nieuw(nu: String, naar: String, lift := false) -> bool:
	var doel := Avontuur.nieuw(State.s)
	if doel.is_empty() or doel == nu or not Games.actief().is_empty():
		return false
	var pad := Rooms.pad(nu, doel)
	if pad.size() < 2:
		return false
	var eerst := str(pad[1])
	if lift:
		return Rooms.via_lift(nu, eerst)
	return eerst == naar and not Rooms.via_lift(nu, eerst)

## A quiet moment: no game, no sum of the hotel, no sheet over the room.  A
## room never opens in the middle of a turn.
func avontuur_rustig() -> bool:
	return Games.actief().is_empty() and State.s.get("checkin") == null \
		and not Econ.rekening_bezig() and not Ui.som_in_beeld() \
		and Ui.huidig_blad() == null

## The adventure's step, tried after every `render` and again a moment later
## while something waits: every room whose stars are in opens — on the list,
## its present in the purse, its wardrobe piece for every guest, the save
## written — and then the banner; or else the next waiting message is said.
## Returns the rooms that opened now.
func avontuur_stap() -> Array[String]:
	var uit: Array[String] = []
	if _avontuur_bezig or not Avontuur.aan:
		return uit
	var rijp := Avontuur.rijp(State.s)
	if rijp.is_empty() and _meld_rij.is_empty():
		return uit
	if not avontuur_rustig():
		_avontuur_straks(AVONTUUR_NA)
		return uit
	if rijp.is_empty():
		_zeg_volgende()
		return uit
	_avontuur_bezig = true
	var munten := 0
	var feest := false
	var stukken: Array[String] = []
	for kamer in rijp:
		var st := Avontuur.open_kamer(State.s, kamer)
		if st.is_empty():
			continue
		uit.append(kamer)
		munten += int(st.get("munten", 0))
		feest = feest or bool(st.get("feest", false))
		var stuk := str(st.get("stuk", ""))
		if ArtGasten.KLEDING.has(stuk):
			stukken.append(stuk)
		print("[probe] avontuur open kamer=", kamer, " ster=", Avontuur.sterren(State.s),
			" munten=", int(st.get("munten", 0)), " stuk=", stuk)
	if uit.is_empty():
		_avontuur_bezig = false
		return uit
	if munten > 0:
		Econ.geef_munt(munten)
	for g in State.s["gasten"]:
		avontuur_kast(g, true)
	State.bewaar()
	_prikbord.vergeet()
	render()                           # the doors, the board, the game entries
	_avontuur_bezig = false
	_vier_opening(uit, munten, feest, stukken)
	for kamer in uit:
		kamer_geopend.emit(kamer)
	return uit

func _avontuur_straks(seconden: float) -> void:
	if _avontuur_wacht:
		return
	_avontuur_wacht = true
	Econ.na(seconden, _avontuur_weer)

func _avontuur_weer() -> void:
	_avontuur_wacht = false
	avontuur_stap()

## The moment itself: "🔓 Het zwembad is open!" and the present.  Several rooms
## that open together — a hotel that already had the stars when they were built —
## are ONE moment: "🔓 6 nieuwe kamers zijn open!", their pictograms in a row, all
## their coins, and one message for all their wardrobe pieces.  Levendig, a banner
## over the room with confetti (on the roof a firework, at the very top the rocket
## itself); otherwise the same words as a toast.  The state changed before this
## was called.
func _vier_opening(kamers: Array[String], munten: int, feest: bool, stukken: Array[String]) -> void:
	var veel := kamers.size() > 1
	var zin := UiTekst.avontuur_open_veel(kamers.size()) if veel \
		else UiTekst.avontuur_open(Avontuur.met_lidwoord(kamers[0]))
	var kado := UiTekst.avontuur_kado(munten) if munten > 0 else ""
	Snd.hoera()
	if World.levendig() and scherm_klaar() and Ui.toastlaag != null \
			and is_instance_valid(Ui.toastlaag):
		var iconen := ""
		if veel:
			for kamer in kamers:
				iconen += str(Rooms.get_kamer(kamer).icoon)
		var raket := kamers.has(Avontuur.TOP)
		UiAvontuurBanner.toon(Ui.toastlaag, zin, kado, feest,
			int(Ui.maten.get("wereld", 16)) + 10, iconen, raket)
		World.feestje()
		_meld_vanaf = Time.get_ticks_msec() + int(1000.0 * UiAvontuurBanner.duur_van(feest, raket))
	else:
		# "🔓 Het zwembad is open! 🎁 5 munten" is one toast; the longer sentence
		# of several rooms and their coins are two (≤ 8 words)
		if veel and not kado.is_empty():
			_meld_rij.push_front({"tekst": kado, "soort": "happy"})
			_meld_rij.push_front({"tekst": zin, "soort": "happy"})
		else:
			_meld_rij.push_front({"tekst": ("%s %s" % [zin, kado]).strip_edges(), "soort": "happy"})
	if stukken.size() > 1:
		var plaatjes: Array = []
		for stuk in stukken:
			plaatjes.append(str((ArtGasten.KLEDING.get(stuk, {}) as Dictionary).get("icoon", "🎁")))
		meld(UiTekst.avontuur_stukken(plaatjes), "happy")
	elif not stukken.is_empty():
		var kl: Dictionary = ArtGasten.KLEDING.get(stukken[0], {})
		meld(UiTekst.avontuur_stuk(str(kl.get("icoon", "🎁")), str(kl.get("naam", stukken[0])),
			bool(kl.get("meer", false))), "happy")
	if not _meld_rij.is_empty():
		_zeg_volgende()

## A message of the adventure for the next quiet moment (a rank, a cup, a
## wardrobe piece): a toast, never over a game, a sum or another toast.
func meld(tekst: String, soort := "happy") -> void:
	_meld_rij.append({"tekst": tekst, "soort": soort})
	_avontuur_straks(AVONTUUR_NA)

func _zeg_volgende() -> void:
	if _meld_rij.is_empty():
		return
	var rest := float(Ui.get("_toast_tijd")) if "_toast_tijd" in Ui else 0.0
	rest = maxf(rest, float(_meld_vanaf - Time.get_ticks_msec()) / 1000.0)
	if rest > 0.0:
		_avontuur_straks(rest + 0.2)
		return
	var m: Dictionary = _meld_rij.pop_front()
	print("[probe] avontuur meld \"", str(m["tekst"]), "\"")
	Ui.toast(str(m["tekst"]), str(m.get("soort", "happy")))
	if not _meld_rij.is_empty():
		_avontuur_straks(AVONTUUR_TUSSEN)

## The messages still waiting (tests).
func meld_rij() -> Array:
	return _meld_rij.duplicate()

## A star came in (`Econ.sterren`): a new rank is said at the next quiet
## moment — "🧳 Je bent nu Piccolo!".
func avontuur_ster(was: int, nu: int) -> void:
	if not Avontuur.aan:
		return
	var r0 := Avontuur.rang_bij(was)
	var r1 := Avontuur.rang_bij(nu)
	if int(r1["nr"]) > int(r0["nr"]):
		meld(UiTekst.avontuur_rang(str(r1["icoon"]), str(r1["naam"])), "happy")

## A turn of a game of room `kamer` was completed (`Plakboek.beurt_klaar`): a
## cup that was not there before (`was`) is said at the next quiet moment.
func avontuur_beker(kamer: String, was: int) -> void:
	if not Avontuur.aan or kamer.is_empty():
		return
	var nu := Avontuur.beker(State.s, kamer)
	if nu > was:
		meld(UiTekst.avontuur_beker(nu, Avontuur.met_lidwoord(kamer)), "happy")

## The wardrobe pieces the adventure gave this hotel belong to guest `g` too.
## `aan`: he puts a piece he did not have on at once when he wears nothing in
## its place — the medal the day the post room opens — or when what he wears
## there is an older PRESENT of the adventure (2026-12-28: every room gives a
## piece now, four of them for the body; the newest present is the one you
## see).  What the child bought or chose in a stall is never taken off.
## `intrek`: a guest who checks in later gets them all in his wardrobe and
## puts on ONE, his own pick (by his name, always the same one): with nine
## presents every later guest would otherwise walk in wearing the same four.
func avontuur_kast(g: Dictionary, aan: bool, intrek := false) -> void:
	var id := str(g.get("id", ""))
	if id.is_empty():
		return
	var kado: Array[String] = Avontuur.stukken(State.s)
	var nieuw: Array[String] = []
	for stuk in kado:
		if not ArtGasten.KLEDING.has(stuk):
			continue
		if not State.kast_van(id).has(stuk):
			nieuw.append(stuk)
		State.in_kast(id, stuk)
	if not aan or nieuw.is_empty():
		return
	if intrek:
		nieuw = [nieuw[posmod(Sommen.hash_tekst(id), nieuw.size())]]
	for stuk in nieuw:
		var plek := ArtGasten.slot_van(stuk)
		var vrij := true
		for draagt in World.accessoires(id):
			if ArtGasten.slot_van(str(draagt)) == plek and not (kado.has(str(draagt)) and not intrek):
				vrij = false
		if vrij:
			World.accessoire(id, stuk, true)

## The parents' switch "🔓 Alle kamers open" for the running hotel.
func zet_avontuur_vrij(vrij: bool) -> void:
	Avontuur.zet_vrij(State.s, vrij)
	_prikbord.vergeet()
	State.bewaar()
	render()

## The test runner switches the adventure OFF before every test — every room
## open, as the hotel was before it; `Proef.avontuur_aan()` switches it on.
func avontuur_voor_test() -> void:
	Avontuur.aan = false
	_meld_rij.clear()
	_slot_zin = ""
	_avontuur_bezig = false
	_meld_vanaf = 0
