extends MiniGame
## film — "Zomerbioscoop" 🎬, a game of the dakterras (2026-11-19; owner's
## choice from docs/SPELLEN-ONDERZOEK-2026-11.md §A3).
##
## On the roof, at night, a sheet hangs between the lights against the back
## railing, left of the lift house; the guests lie in deck chairs in front of
## it.  A turn: the animal of the turn takes the lift up and sits down in the
## front row, the others who are awake come along to the empty chairs.  Then the
## big clock (`FilmBord`, the wekker's `WekkerKlok` from the front) shows when
## the film begins, the poster beside it how long it lasts — clocks for groep 3
## and 4 (a whole clock is an hour, a half clock half an hour, a quarter clock a
## quarter), "1 uur 50 min" for groep 5 — and the card asks
## `🎞 Hoe laat is de film uit?` with four times as buttons, a clock face and
## digits on each (`🕤 9:30`).
##   Right: the film plays on the sheet — three voxel frames, a little tune —
##   then the hands of the big clock run forward to the end time and the
##   audience claps.  So the child sees the duration pass only AFTER the right
##   answer.  Groep 5 then gets a second card the other way round: the second
##   film begins when the first is out (the hands stand there), the poster shows
##   when it ends (🏁 22:20): `🎞 Hoe lang duurt de film?`.
##   Wrong: nothing of the film; the animal of the turn is disappointed and the
##   SAME question stays (`Ui.misser`) — no help (HOTEL.md §9).
## No countdown, no time in words.  R1: one maths tap per card, no other tap
## (the film plays by itself and the game closes by itself).
##
## The save holds only the SEED of the turn (`stand`: band, N, nr, zaad, stap,
## misses): the times are rebuilt with `Beurt.maak`, so a reload asks the same
## question with the same four times in the same order.  The screen stands
## rolled up on the roof while the game does not run (`rust`), and its entry
## button hangs on it.

const KAMER := "dakterras"
const Beurt := preload("res://games/film/beurt.gd")
const Modellen := preload("res://games/film/modellen.gd")

const MODEL_SCHERM := "film_scherm"
const MODEL_STOEL := "film_stoel"
const RUST_SCHERM := "rust_fi_scherm"
const SCHERM_ID := "fi_scherm"
const STOEL_ID := "fi_stoel_"
const BORD_ID := "fi_bord"
const KAART_UIT := "fi_uit"
const KAART_DUUR := "fi_duur"
const LEEG_ID := "fi_leeg"
const TAAK := "film"

## The screen against the back railing (z = 0), under the string of lights that
## runs from the lift house (x 43) down to the corner: the flower box stays
## under it and the lift house beside it free.
const SCHERM_X := 28.0
const SCHERM_Z := 2.0
## The chairs, by the middle of their back edge, the front row first, the
## middle seat first; the first is the seat of the animal of the turn.  Three
## to a row, right in front of the screen: clear of the bench on the left
## railing (x ≤ 10), of the lift's way out (x 51 … 63) and of the telescope's
## corner (x ≥ 78, z ≥ 60) — and as far right on screen as that allows, so the
## big clock and the poster have the top left corner of the view.
const STOELEN := [Vector2(33, 34), Vector2(44, 34), Vector2(22, 34),
	Vector2(33, 52), Vector2(44, 52), Vector2(22, 52), Vector2(33, 70), Vector2(44, 70)]
## The same chairs on an upright phone (`Ui.staand`): at the front of the deck,
## low on the glass.  The big clock and the poster have the room over them and
## lie over the screen — the film plays on the poster as well (`_film`) — for in
## the corner beside the screen the clock's numbers were nine units high.
## The animal of the turn has the front to himself: no chair hides his face.
const STOELEN_STAAND := [Vector2(104, 80), Vector2(104, 62), Vector2(93, 62), Vector2(82, 62),
	Vector2(71, 62), Vector2(60, 62), Vector2(49, 62), Vector2(38, 62)]
const ZIT_VOOR := 8.0        ## an animal sits this far in front of his chair's back edge

const KAART_HOOG := 30.0     ## the card's aim over the screen (when it floats)
const BORD_MIN := 150.0      ## the board's width in frame units
const BORD_MAX := 520.0
const BEELD_S := 1.7         ## a frame of the film is on the sheet this long
const NOOT_S := 0.4          ## the tune: a note this often
const MELODIE := [[0, 4, 7], [5, 9, 7], [4, 7, 12]]   ## `Snd.plop(hand)`: a rising pitch
const KLAP_S := 2.2          ## the audience claps this long
const AF_S := 1.0            ## then a moment to look before it closes
const LEEG_S := 1.8
const BLIJF_S := 1.5         ## how often the audience is put back in its chairs
const ZIT_TIKKEN := 900      ## a sitting pose lasts this long (15 ticks = 1 s) ...
const ZIT_VERS := 450        ## ... and is renewed when less than this is left

## The turn.  Lives in `ctx.data()["stand"]`; every number is read back through
## `int()`, because JSON hands them back as floats.
var S: Dictionary = {}
## The turn's times and choices, rebuilt from `S` (`Beurt.maak`), never saved.
var B: Dictionary = {}
var _kaart = null            ## Ui.Kaart of the open card
var _t0 := 0
var _bezig := false          ## the film plays: no answer, no second film
## Who sits where: guest id -> chair index (0 = the animal of the turn).
var _stoel_van: Dictionary = {}
var _stoelen_staand := false ## the chairs stand as on an upright phone

# ------------------------------------------------------------- aanmelding

func definitie() -> Dictionary:
	# None of these may touch `self`: the registry reads `definitie()` from a
	# throwaway instance and frees it again (architecture.md §6.1).
	return {
		"naam": Beurt.T_NAAM,
		"kamer": KAMER,
		"stub": false,
		# the button hangs on the rolled-up screen itself (`World.mik` finds
		# loose decor by its id), like the telescope's in the other corner
		"hotspot": {"obj": RUST_SCHERM, "icoon": Beurt.KNOP_ICOON, "label": Beurt.T_KNOP,
			"hoog": 30, "rust": RUST_SCHERM},
		"modellen": Modellen.tabel(),
		"rust": [{"id": RUST_SCHERM, "model": MODEL_SCHERM, "x": SCHERM_X, "z": SCHERM_Z,
			"ver": true}],
		"unlock": func(n: int, _band: int) -> bool: return n >= 1,
		"taak": {"id": TAAK, "icoon": Beurt.KNOP_ICOON, "tekst": Beurt.T_TAAK, "kamer": KAMER,
			"prio": 7},
	}

# ------------------------------------------------------------ start / stop

func start(_c: SpelCtx) -> void:
	var tabel := Modellen.tabel()
	for naam in tabel:
		if not Art.heeft_model(str(naam)):
			Art.registreer_model(str(naam), tabel[naam])
	_bezig = false
	_stoel_van = {}
	# the resting screen went with the start (`Games.start`): the game's own
	# stands in its place at once, let down, so the card has something to hang on
	_zet_scherm(0)
	var kies := _kandidaten()
	if kies.is_empty():
		_meld_leeg()
		return
	var d := ctx.data()
	var n: int = maxi(1, int(ctx.state.n_gasten()))
	var band: int = ctx.state.band()
	var dag := int(ctx.state.s["dag"])
	var oud = d.get("stand", null)
	S = _normaliseer((oud as Dictionary).duplicate(true)) if typeof(oud) == TYPE_DICTIONARY else {}
	var g: Dictionary = {}
	if not S.is_empty():
		g = ctx.state.gast_van(_gast_id())
	# The animal the child picked on the game bar sits in the front row, if he
	# may (world.md §5.8); a turn of another animal is simply not finished.
	var wil := ctx.voorkeur(spelers())
	# Resume only when the saved turn is still THIS turn — the same day, hotel
	# and band, not finished — and the turn of the picked animal.
	var hervat := not (S.is_empty() or g.is_empty() or int(S["dag"]) != dag
			or int(S["N"]) != n or int(S["band"]) != band or _stap() == "af")
	var weg := ""
	# An open question that had a miss comes back UNCHANGED after any exit —
	# another day, another hotel size or band, the game bar's animal switch
	# (wave 2, R2): the times are seeded on the turn's own band, N, number and
	# seed, so it is the same question.  The picked animal may take over the
	# front-row seat; the question stays.
	if open_vraag(S):
		hervat = true
		if not wil.is_empty() and wil != _gast_id():
			weg = _gast_id()
			S["gast"] = wil
		elif g.is_empty():
			S["gast"] = str((kies[posmod(dag + n, kies.size())] as Dictionary).get("id", ""))
	elif hervat and not wil.is_empty() and wil != _gast_id():
		weg = _gast_id()
		hervat = false
	if not hervat:
		var nr := int(d.get("beurt_nr", 0))
		g = kies[posmod(dag + n + nr, kies.size())] if wil.is_empty() else ctx.state.gast_van(wil)
		S = _nieuwe_stand(g, n, band, dag, nr)
	d["stand"] = S
	ctx.speelt(_gast_id())
	B = _beurt_uit(S)
	_kaart = null
	_t0 = Time.get_ticks_msec()
	State.bewaar()
	_zet_stoelen()
	_verdeel_stoelen(kies)
	_begin()
	if not weg.is_empty() and weg != _gast_id():
		ctx.laat_gaan(weg)

func stop() -> void:
	if ctx != null:
		if not S.is_empty():
			ctx.data()["stand"] = S
			State.bewaar()
		World.decor_wis_eigenaar(ctx.id)
		_sta_op()
	S = {}
	B = {}
	_kaart = null
	_bezig = false
	_stoel_van = {}

## Who can sit in the front row: everyone with a bed.  Nobody yet: the game
## says so and closes.
func _kandidaten() -> Array:
	var uit: Array = []
	for g in ctx.state.s["gasten"]:
		if not str(g.get("bed", "")).is_empty():
			uit.append(g)
	return uit

## Who may play when the child chooses the animal himself (the game bar,
## world.md §5.8): everyone with a bed, in check-in order.
func spelers() -> Array:
	var uit: Array = []
	for g in _kandidaten():
		uit.append(str(g.get("id", "")))
	return uit

func _meld_leeg() -> void:
	ctx.ui.wolk({"id": LEEG_ID, "kamer": KAMER, "op": "aan",
		"x": SCHERM_X, "z": SCHERM_Z, "hoog": 30.0,
		"icoon": "🛏", "tekst": Beurt.T_LEEG, "prio": 12})
	if not await na(LEEG_S):
		return
	ctx.ui.wolk_weg(LEEG_ID)
	ctx.sluit()

func _nieuwe_stand(g: Dictionary, n: int, band: int, dag: int, nr: int) -> Dictionary:
	return {"gast": str(g.get("id", "")), "dag": dag, "N": n, "band": band, "nr": nr,
		"zaad": Beurt.ZAAD + dag, "stap": "uit", "missers": 0, "mis_open": 0, "ster": 0,
		"regel": Beurt.REGEL}

## A turn that came through the save is JSON: every number a float.
static func _normaliseer(st: Dictionary) -> Dictionary:
	for k in ["dag", "N", "band", "nr", "zaad", "missers", "mis_open", "ster"]:
		st[k] = int(st.get(k, 0))
	# a turn saved before the number rule was stored is a rule-1 turn (R2)
	st["regel"] = int(st.get("regel", 1))
	st["gast"] = str(st.get("gast", ""))
	var stap := str(st.get("stap", "uit"))
	st["stap"] = stap if stap in ["uit", "duur", "af"] else "uit"
	return st

## The times and the choices of a turn, from its seed.
static func _beurt_uit(st: Dictionary) -> Dictionary:
	return Beurt.maak(int(st.get("band", 4)), int(st.get("N", 1)), int(st.get("nr", 0)),
		int(st.get("zaad", Beurt.ZAAD)), int(st.get("regel", 1)))

## A saved turn whose question is still asked and was already answered wrong
## at least once: it may not be swapped for an easier or a fresh one (R2).
static func open_vraag(st: Dictionary) -> bool:
	return not st.is_empty() and str(st.get("stap", "")) in ["uit", "duur"] \
		and int(st.get("mis_open", 0)) > 0

func _stap() -> String:
	return str(S.get("stap", ""))

func _gast_id() -> String:
	return str(S.get("gast", ""))

func _bewaar() -> void:
	if ctx != null and not S.is_empty():
		ctx.data()["stand"] = S
		State.bewaar()

# ------------------------------------------------------------ het publiek

## One chair per guest of the hotel (at most eight): that is N on the deck.
func _zet_stoelen() -> void:
	_stoelen_staand = Ui.staand()
	var n := clampi(int(S.get("N", 1)), 1, STOELEN.size())
	for i in n:
		var p := stoelplek(i)
		ctx.wereld.decor(KAMER, {"id": STOEL_ID + str(i), "model": MODEL_STOEL,
			"x": p.x, "z": p.y, "params": {}})

## Where chair `i` stands: it follows the way the phone is held.
static func stoelplek(i: int) -> Vector2:
	var rij: Array = STOELEN_STAAND if Ui.staand() else STOELEN
	return rij[clampi(i, 0, rij.size() - 1)]

## Where the animal in chair `i` sits.
static func zitplek(i: int) -> Vector2:
	var p := stoelplek(i)
	return Vector2(p.x, p.y - ZIT_VOOR)

## The animal of the turn gets the first chair; every other guest with a bed
## who is awake gets one of the others and comes up to the roof.  Who sleeps
## stays in bed.
func _verdeel_stoelen(kies: Array) -> void:
	var n := clampi(int(S.get("N", 1)), 1, STOELEN.size())
	_stoel_van = {_gast_id(): 0}
	var i := 1
	for g in kies:
		if i >= n:
			break
		var id := str((g as Dictionary).get("id", ""))
		if id == _gast_id() or id.is_empty() or World.dier(id) == null or World.slaapt(id):
			continue
		_stoel_van[id] = i
		var p := zitplek(i)
		var d = World.dier(id)
		if d.kamer == KAMER:
			ctx.wereld.ga(id, p.x, p.y, "wacht")
		else:
			ctx.wereld.reis(id, KAMER, {"x": p.x, "z": p.y, "na": "wacht"})
		i += 1

## Sit down in the chair, facing the screen.
func _zit(id: String) -> void:
	if not ctx.wereld.pose(id, "zit", ZIT_TIKKEN):
		return
	var d = World.dier(id)
	if d != null:
		d.face = 1 if (SCHERM_X - SCHERM_Z) - (d.x - d.z) >= 0.0 else -1
		World.vuil()

## The audience stays in its chairs for the whole turn: a sitting pose runs
## out, a waiting guest wanders off after a while (world.md §2.6).  Every
## BLIJF_S whoever has a chair and stands idle on the roof is sent back to it
## or sits down again — never in the middle of a sulk, a cheer or a walk.
func _houd_zitten() -> void:
	while actief and not S.is_empty():
		if not await na(BLIJF_S):
			return
		if S.is_empty():
			return
		if _stoelen_staand != Ui.staand():
			_zet_stoelen()           # the phone was turned
		for id in _stoel_van.keys():
			_naar_de_stoel(str(id))

## One of the audience back in his chair, if he strayed: on the roof, not on
## his way to another floor, not in the middle of a sulk or a cheer.  A walk
## to anywhere but his seat (a guest starts to wander when a cheer ends) is
## turned back to the seat; a walk to the seat is left alone.
func _naar_de_stoel(id: String) -> void:
	var d = World.dier(id)
	if d == null or d.kamer != KAMER or not str(d.reis_doel).is_empty() \
			or not (d.route as Array).is_empty():
		return
	var p := zitplek(int(_stoel_van.get(id, 0)))
	var punten: Array = d.punten
	if not punten.is_empty():
		var laatste: Vector2 = punten[punten.size() - 1]
		if laatste.distance_to(p) > 2.0:
			_stuur_naar(id, p)
		return
	if d.staat in ["sip", "blij", "slaap", "eet", "zwem", "spring", "komt"]:
		return
	var zit: bool = d.staat == "pose" and str(d.pose) == "zit"
	if d.staat == "pose" and not zit:
		return          # a sulk (`Ui.misser`) or a look: it runs out by itself
	if absf(d.x - p.x) + absf(d.z - p.y) > 2.0:
		_stuur_naar(id, p)
	elif not zit or int(d.tikken) < ZIT_VERS:
		_zit(id)

## Walk to the seat — and in reduced motion, where he is there at once, sit.
func _stuur_naar(id: String, p: Vector2) -> void:
	ctx.wereld.ga(id, p.x, p.y, "wacht")
	var d = World.dier(id)
	if d != null and (d.punten as Array).is_empty() and absf(d.x - p.x) + absf(d.z - p.y) <= 2.0:
		_zit(id)

## The game closes: whoever still sits on the floor where the chairs stood gets
## up (the chairs went with the game's decor).
func _sta_op() -> void:
	for id in _stoel_van.keys():
		var d = World.dier(str(id))
		if d != null and d.kamer == KAMER and d.staat == "pose" and str(d.pose) == "zit":
			World.mood(str(id), "idle")

# ------------------------------------------------------------ de gast halen

## The animal of the turn first, then the question (owner, 2026-09-23: "Zorg
## dat de minigame pas begint wanneer het dier er is"): he comes up with the
## hotel's "komt eraan" bubble (`ctx.wacht_op`) and sits down in the front
## row; then the clock, the poster and the card.
func _begin() -> void:
	if not await ctx.wacht_op(_gast_id(), zitplek(0)):
		if actief:
			ctx.sluit.call_deferred()      # the guest is gone
		return
	if not actief or S.is_empty() or B.is_empty():
		return
	_zit(_gast_id())
	for id in _stoel_van.keys():
		var d = World.dier(str(id))
		var p := zitplek(int(_stoel_van[id]))
		if d != null and d.kamer == KAMER and d.route.is_empty() and d.punten.is_empty() \
				and absf(d.x - p.x) + absf(d.z - p.y) <= 2.0:
			_zit(str(id))
	_t0 = Time.get_ticks_msec()
	_toon()
	_houd_zitten()

# ------------------------------------------------------------------ de beurt

## The board and the card of the open question.  The card is built once per
## question: a miss changes nothing on it, so the strip keeps its pause and its
## four times (S5) — rebuilding it would hand the child a fresh, unlocked strip.
func _toon() -> void:
	if not actief or S.is_empty() or B.is_empty():
		return
	_bord_neer()
	if _kaart != null:
		return
	match _stap():
		"uit":
			_kaart = ctx.ui.somkaart(SCHERM_ID, "", {
				"id": KAART_UIT, "kamer": KAMER, "hoog": KAART_HOOG, "icoon": Beurt.ICOON,
				"regel": Beurt.T_UIT, "regel2": Beurt.T_UIT2, "keuzes": _keuzes_uit(Ui.dutje_wissel(KAART_UIT)), "reken": true,
				"dier": _gast_id(), "titel": "de film", "keuze_titel": "hoe laat?",
				# after a nap against guessing: new wrong times (`ui/dutje.gd`)
				"dutje_keuzes": func(wissel: int) -> Array: return _keuzes_uit(wissel),
			})
		"duur":
			_kaart = ctx.ui.somkaart(SCHERM_ID, "", {
				"id": KAART_DUUR, "kamer": KAMER, "hoog": KAART_HOOG, "icoon": Beurt.ICOON,
				"regel": Beurt.T_DUUR, "keuzes": _keuzes_duur(Ui.dutje_wissel(KAART_DUUR)), "reken": true,
				"dier": _gast_id(), "titel": "de film", "keuze_titel": "hoe lang?",
				"dutje_keuzes": func(wissel: int) -> Array: return _keuzes_duur(wissel),
			})
	_meld()

## Four times, each a clock face and digits (`🕤 9:30`), in the turn's own
## fixed order.
func _keuzes_uit(wissel := 0) -> Array:
	var band := int(B["band"])
	var tijden: Array = B["keuzes"]
	if wissel > 0:
		tijden = Beurt.na_dutje(int(B["eind"]), B["liever"], Beurt.afleiders_eind(band,
			int(B["begin"]), int(B["duur"]), B["liever"]), wissel)
	var uit: Array = []
	for t in tijden:
		var v: int = int(t)
		var woord := Beurt.tijd(v, band)
		uit.append({"id": "t%d" % v, "icoon": Beurt.klokje(v), "tekst": woord, "kort": woord,
			"titel": woord, "kies": func(_id, k) -> void: _antwoord_uit(v, k)})
	return uit

## Four durations (groep 5, the second card): `🎞 1 uur 35 min`.
func _keuzes_duur(wissel := 0) -> Array:
	var duren: Array = B.get("keuzes2", [])
	if wissel > 0 and B.has("duur2"):
		duren = Beurt.na_dutje(int(B["duur2"]), B["liever2"], Beurt.afleiders_duur(
			int(B["begin2"]), int(B["duur2"]), B["liever2"]), wissel)
	var uit: Array = []
	for m in duren:
		var v: int = int(m)
		uit.append({"id": "m%d" % v, "icoon": Beurt.ICOON, "tekst": Beurt.duur_tekst(v),
			"kort": Beurt.duur_kort(v), "titel": Beurt.duur_tekst(v),
			"kies": func(_id, k) -> void: _antwoord_duur(v, k)})
	return uit

## One tap on a time.  Wrong: the animal sulks, `🔄 Nog een keer`, the strip
## locks a moment (`Ui.misser`) — and nothing else: no film, the hands stay.
## Right: the tick, then the film and the hands that run to the end time.
func _antwoord_uit(t: int, k) -> void:
	if _bezig or S.is_empty() or B.is_empty() or _stap() != "uit":
		return
	if not Beurt.keur_eind(B, t):
		_mis()
		return
	ctx.reken_goed()
	S["mis_open"] = 0
	if k != null:
		k.klaar()
	ctx.snd.ja()
	var tweede := int(B["band"]) >= 5 and B.has("duur2")
	if tweede:
		# the question that comes next is saved before the film: a reload
		# during it goes on with the second card
		S["stap"] = "duur"
		_bewaar()
	else:
		_klaar()
	_meld()
	if not await _film(1, int(B["begin"]), int(B["duur"])):
		return
	if S.is_empty():
		return
	if tweede:
		if _kaart != null:
			_kaart.weg()
			_kaart = null
		_toon()
		return
	_sluit_straks()

## One tap on a duration (groep 5, the second card).
func _antwoord_duur(m: int, k) -> void:
	if _bezig or S.is_empty() or B.is_empty() or _stap() != "duur":
		return
	if not Beurt.keur_duur(B, m):
		_mis()
		return
	ctx.reken_goed()
	S["mis_open"] = 0
	if k != null:
		k.klaar()
	ctx.snd.ja()
	_klaar()
	_meld()
	if not await _film(2, int(B["begin2"]), int(B["duur2"])):
		return
	if S.is_empty():
		return
	_sluit_straks()

## A wrong answer: counted (for the adaptive signal and for R2), saved, and
## seen — nothing more.
func _mis() -> void:
	S["missers"] = int(S["missers"]) + 1
	S["mis_open"] = int(S["mis_open"]) + 1
	_bewaar()
	ctx.ui.misser(_kaart, _gast_id())
	_meld()

## The last question answered right: the adaptive signal once per turn (first
## try = no miss on any card), one star for taking part, the next turn is
## another one.
func _klaar() -> void:
	S["stap"] = "af"
	ctx.state.tel(int(S["missers"]) == 0, Time.get_ticks_msec() - _t0)
	ctx.data()["beurt_nr"] = int(S["nr"]) + 1
	if int(S["ster"]) == 0:
		S["ster"] = 1
		ctx.taak_klaar(TAAK)
	_bewaar()

func _sluit_straks() -> void:
	if not await na(_duur(AF_S)):
		return
	if S.is_empty() or _stap() != "af":
		return
	ctx.sluit()

# ------------------------------------------------------------------ de film

## The film on the sheet: three frames with a little tune; then the hands of
## the big clock run forward from `van` by `minuten`; then the audience claps.
## False when the game stopped in the meantime.
func _film(welke: int, van: int, minuten: int) -> bool:
	_bezig = true
	ctx.snd.tover()
	for i in 3:
		_zet_scherm((welke - 1) * 3 + i + 1)
		# ... and large on the poster, so a phone sees the film too
		var groot := _bord()
		if groot != null:
			groot.zet_film((welke - 1) * 3 + i + 1)
		var tonen: Array = MELODIE[i]
		for j in tonen.size():
			ctx.snd.plop(int(tonen[j]))
			var wacht := NOOT_S if j < tonen.size() - 1 else BEELD_S - NOOT_S * float(tonen.size() - 1)
			if not await na(_duur(wacht)):
				return false
			if S.is_empty():
				return false
	_zet_scherm(0)
	var bord := _bord()
	if bord != null:
		bord.zet_film(0)
		bord.draai(van, minuten)
	ctx.snd.klok()
	if not await na(0.2 if ctx.wereld.rust() else FilmBord.DRAAI_S + 0.3):
		return false
	if S.is_empty():
		return false
	# the audience claps — but not who is passing through on his way to
	# another floor: his errand is not broken
	for id in _stoel_van.keys():
		var d = World.dier(str(id))
		if d != null and d.kamer == KAMER and not World.slaapt(str(id)) \
				and str(d.reis_doel).is_empty():
			ctx.wereld.mood(str(id), "blij")
	ctx.snd.hoera()
	for dx in [-8.0, 0.0, 8.0]:
		ctx.wereld.spetter(KAMER, SCHERM_X + float(dx), SCHERM_Z + 4.0, 6, ArtEffect.STER_KL[0],
			true, 30.0)
	if not await na(_duur(KLAP_S)):
		return false
	_bezig = false
	return not S.is_empty()

## Reduced motion: the same film, the waits halved (nothing moves anyway).
func _duur(seconden: float) -> float:
	return seconden * 0.5 if ctx.wereld.rust() else seconden

# ------------------------------------------------------------------ tekenen

## The game's own screen where the resting one stood: let down (`open`), with
## frame `beeld` on it (0 = a blank sheet).
func _zet_scherm(beeld: int) -> void:
	ctx.wereld.decor(KAMER, {"id": SCHERM_ID, "model": MODEL_SCHERM, "ver": true,
		"x": SCHERM_X, "z": SCHERM_Z, "params": _scherm_params(beeld)})

static func _scherm_params(beeld: int) -> Dictionary:
	return {"open": 1, "beeld": beeld}

## The big clock and the poster, from the moment the card asks until the game
## closes.  It hangs in the FIXED layer, so a name plate steps aside for it.
func _bord_neer() -> void:
	var bord := _bord()
	if bord == null:
		bord = FilmBord.new()
		bord.meet = _bord_maat
		_vul_bord(bord)
		ctx.hotspots.maak({"id": BORD_ID, "kind": "eigen", "knoop": bord, "kamer": KAMER,
			"x": SCHERM_X, "z": SCHERM_Z, "y": 40.0, "op": "midden",
			"geen_vlak": true, "vast": true, "prio": 20, "volg": _volg_bord()})
		return
	_vul_bord(bord)

## The clock at the start of the open question's film, the poster with what
## the child needs: the duration (card 1) or the end time (card 2).
func _vul_bord(bord: FilmBord) -> void:
	if _stap() == "duur":
		bord.zet_tijd(int(B["begin2"]))
		bord.zet_tekst("eind", Beurt.tijd(int(B["eind2"]), 5), 2)
		return
	bord.zet_tijd(int(B["begin"]))
	if int(B["band"]) >= 5:
		bord.zet_tekst("duur", Beurt.duur_tekst(int(B["duur"])), 1)
	else:
		bord.zet_blokjes(B["blokjes"], 1)

func _bord() -> FilmBord:
	var s := Hits.spot(BORD_ID)
	if s == null or not is_instance_valid(s.knoop):
		return null
	return s.knoop as FilmBord

## Every placement: the board stands where `_bord_plek()` says.  `Hits` clamps
## it into the frame after that.
func _volg_bord() -> Callable:
	return func() -> Dictionary:
		if World.px_per_hoogte() <= 0.001:
			return {}
		var mid: Vector2 = _bord_plek()["mid"]
		return _wereldpunt(mid)

## The world point (z = 0) whose projection is the frame point `p`.
func _wereldpunt(p: Vector2) -> Dictionary:
	var p0: Vector2 = World.mik_punt(0.0, 0.0, 0.0)
	var ex: Vector2 = World.mik_punt(1.0, 0.0, 0.0) - p0
	var ey: Vector2 = World.mik_punt(0.0, 0.0, 1.0) - p0
	if absf(ex.x) < 0.0001 or absf(ey.y) < 0.0001:
		return {}
	var x := (p.x - p0.x) / ex.x
	var y := (p.y - p0.y - x * ex.y) / ey.y
	return {"x": x, "z": 0.0, "y": y, "kamer": KAMER}

## Where the board stands and how large, in frame units: {mid, maat}.  It
## never covers the screen (the film plays there), the animal of the turn or a
## chair somebody sits in, nor the maths bar (or the floating card and its
## strip).  Measured anew at every placement, and it may shrink as well as
## grow (`FilmBord.inhoud_maat` drops the size `Hits` pinned on it).  It hugs the top
## left or the top right corner of the free frame, whichever lets it be
## larger: beside the screen on a tablet lying down, above the deck on a phone
## standing up.
func _bord_plek() -> Dictionary:
	var kader := World.speel_rect().size
	var boven := float(Hits.RAND)
	var onder := kader.y - float(Hits.RAND)
	if Ui.balk_aan():
		onder = kader.y - Ui.balk_kost() - float(Hits.GAT)
	else:
		onder -= _kaart_ruimte()
	var vrij := Rect2(Vector2(float(Hits.RAND), boven),
		Vector2(maxf(0.0, kader.x - 2.0 * float(Hits.RAND)), maxf(0.0, onder - boven)))
	if Ui.staand():
		# the whole width, down to the head of the animal of the turn at most —
		# measured on his seat, so the board never moves while he walks or sulks
		var plek := zitplek(0)
		var dier := World.vlak_in_rust(_gast_id(), plek.x, plek.y)
		if dier.size.y > 0.0:
			vrij.size.y = clampf(dier.position.y - float(Hits.GAT) - vrij.position.y, 48.0, vrij.size.y)
		var b := floorf(minf(vrij.size.x, vrij.size.y * FilmBord.verhouding()))
		return {"mid": vrij.get_center(), "maat": Vector2(b, floorf(b / FilmBord.verhouding()))}
	var mijd: Array = []
	var vlakken: Array = [World.vlak_van_dier(_gast_id())]
	# while the film plays it is on the poster too: then the board may keep its
	# size over the sheet (on a phone the room moves up under it when the card
	# docks in the bar after the answer)
	if not _bezig:
		vlakken.append(World.vlak_van(MODEL_SCHERM, SCHERM_X, SCHERM_Z, 0.0, _scherm_params(0)))
	# ... nor a chair somebody sits in: the audience stays in view
	for id in _stoel_van.keys():
		var p := stoelplek(int(_stoel_van[id]))
		vlakken.append(World.vlak_van(MODEL_STOEL, p.x, p.y, 0.0))
	for vlak in vlakken:
		var r: Rect2 = vlak
		if r.size.x > 0.0:
			mijd.append(r.grow(float(Hits.GAT)))
	var beste := Rect2()
	for kant in [0, 1]:
		var r := grootste_plek(vrij, kant, FilmBord.verhouding(), mijd, BORD_MIN, BORD_MAX)
		if r.size.x > beste.size.x + 0.5:
			beste = r
	return {"mid": beste.get_center(), "maat": beste.size}

## The largest rectangle of shape `v` (width / height) in the corner `kant`
## (0 top left, 1 top right) of `vrij` that touches none of `mijd`; when even
## the smallest does, the smallest.
static func grootste_plek(vrij: Rect2, kant: int, v: float, mijd: Array, laagst: float,
		hoogst: float) -> Rect2:
	var hoog := minf(hoogst, minf(vrij.size.x, vrij.size.y * v))
	var laag := minf(laagst, hoog)
	var maak := func(w: float) -> Rect2:
		var maat := Vector2(floorf(w), floorf(w / v))
		var x := vrij.position.x if kant == 0 else vrij.end.x - maat.x
		return Rect2(Vector2(x, vrij.position.y), maat)
	var los := func(r: Rect2) -> bool:
		for m in mijd:
			if r.intersects(m as Rect2):
				return false
		return true
	if los.call(maak.call(hoog)):
		return maak.call(hoog)
	if not los.call(maak.call(laag)):
		return maak.call(laag)
	var lo := laag
	var hi := hoog
	for _i in 16:
		var mid := (lo + hi) * 0.5
		if los.call(maak.call(mid)):
			lo = mid
		else:
			hi = mid
	return maak.call(lo)

## How tall the floating card with its strip under it is, plus the air between.
func _kaart_ruimte() -> float:
	var h := 0.0
	for id in [KAART_UIT, KAART_DUUR]:
		var k := Hits.spot(id)
		if k != null and is_instance_valid(k.knoop) and k.knoop is UiSomkaart:
			h += Ui.kaart_mat(k.knoop as UiSomkaart).y + float(Hits.GAT)
		var st := Hits.spot(id + "_keuzes")
		if st != null and is_instance_valid(st.knoop):
			h += (st.knoop as Control).get_combined_minimum_size().y + float(Hits.KLEEF)
	return h

## As large as its place allows.
func _bord_maat() -> Vector2:
	return _bord_plek()["maat"]

# ------------------------------------------------------------------ probe

## The turn as the tests and the browser tools read it.
func stand() -> Dictionary:
	return S.duplicate(true)

func beurt() -> Dictionary:
	return B.duplicate(true)

func stoelen() -> Dictionary:
	return _stoel_van.duplicate()

func speelt_film() -> bool:
	return _bezig

## Machine-readable lines for `tools/kiek.js` / `speel.js`, web export only:
## the open question and which of the four buttons is right (`goed=k/4`).
func _meld() -> void:
	if not OS.has_feature("web"):
		return
	await get_tree().process_frame
	await get_tree().process_frame
	if not actief or S.is_empty() or B.is_empty():
		return
	var band := int(B["band"])
	var keuzes: Array = B["keuzes2"] if _stap() == "duur" else B["keuzes"]
	var goed: int = int(B["duur2"]) if _stap() == "duur" else int(B["eind"])
	print("[probe] film stap=", _stap(), " band=", band, " N=", int(S["N"]),
		" soort=", str(B["soort"]), " begin=", Beurt.tijd(int(B["begin"]), band),
		" duur=", int(B["duur"]), " eind=", Beurt.tijd(int(B["eind"]), band),
		" goed=", keuzes.find(goed) + 1, "/", keuzes.size(),
		" missers=", int(S["missers"]), " ster=", int(S["ster"]), " publiek=", _stoel_van.size())
