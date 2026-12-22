extends MiniGame
## pakje — "Pakje doorgeven" 🎁 in de muziekkamer (owner's choice of
## 2026-11-19, `docs/SPELLEN-ONDERZOEK-2026-11.md` §A1; spec:
## `.fanout/specs/godot/games-f-pakje.md`).
##
## A turn:
##   1. Every guest with a bed (4 … 8) walks to the music room and sits down on
##      a cushion in a circle on the stage (`Beurt.plek`).  One of them holds
##      the parcel (it sits on his back).  On the music stand in the corner:
##      `🎵 15 tikken`.  Golden arrows on the floor inside the circle point
##      the way round.  When everybody sits, the parcel jumps once to the next
##      animal and back — that is the way it goes.
##   2. The card `🎁 Wie krijgt het pakje?` with four animals on its strip
##      (pictogram and name).  Groep 5 then gets a second card,
##      `🎁 Hoeveel rondjes gaat het pakje?`, with four numbers.
##   3. Right: the band plays.  The stave (`BandNotenbalk`, the band's own)
##      shows one bar per whole round and one for the rest; every tick lights
##      one note, plays a `plop` and moves the parcel one animal on; after
##      every whole round the bell (`Snd.ding`).  Where it lands, the animal
##      unpacks it: confetti, `hoera`, the whole circle cheers.  Nothing is
##      bought or kept: the present is the party (the shops sell clothes for
##      coins earned with maths — a free piece would undercut them).
##   4. Wrong: `Ui.misser` and nothing else — the holder sulks, the strip
##      pauses, the SAME question.  The parcel does NOT move: where it lands
##      would give the answer away.
##
## R1: one maths tap per turn (groep 5: two), no other tap — everything else
## plays by itself.  R2: the turn lives in `ctx.data()["stand"]` with its own
## circle, day, band and number; a question with a miss comes back unchanged
## after ⬅ Terug, a reload, a new day and another N or band.

const Beurt := preload("res://games/pakje/beurt.gd")
const Modellen := preload("res://games/pakje/modellen.gd")

const KAMER := "muziekkamer"
const KAART := "pakje_som"
const STROOK := "pakje_som_keuzes"
const BALK_ID := "pakje_balk"
const TIKKEN_ID := "pakje_tikken"
const BLIJ_ID := "pakje_blij"
const LEEG_ID := "pakje_leeg"
## The game's own loose decor (gone with the game, `World.decor_wis_eigenaar`).
const PAKJE_ID := "pk_pakje"
const STANDAARD_ID := "pk_standaard"
const XYLOFOON_ID := "pk_xylofoon"
const KUSSEN := "pk_kussen_"
const PIJL := "pk_pijl_"
## The parcel resting on the cushion corner while nobody plays: the entry
## button hangs on it (`definitie().rust`).
const RUST_PAKJE := "rust_pakje_pakje"
const HOEK := "kussenhoek"
const HOEK_X := 86.0
const HOEK_Z := 78.0
const HOEK_HOOG := 12.0
## The music stand in the free right-hand corner of the room, out of the
## circle (in its middle it hid the animal at the top — found in play), and
## the xylophone against the back wall beside it.
const STANDAARD := Vector2(92.0, 14.0)
const XYLOFOON := Vector2(60.0, 1.0)

## The parcel on the back of the animal that has it: a little towards the
## front of the screen, so it is drawn over him.
const PAKJE_HOOG := 19.0
const PAKJE_VOOR := Vector2(2.0, 2.0)
const SPRONG_HOOG := 12.0    ## the top of a jump, over the backs
const KAART_HOOG := 34.0
const BALK_MAX := 900.0
const BALK_HOOG := 40.0

const RICHTING_VOOR_S := 0.5    ## everybody sits, then this long until the jump that shows the way
const RICHTING_S := 0.5         ## the jump there and the jump back
const SOM_S := 0.6              ## the right answer, then the band plays this much later
const RONDJES_S := 0.6          ## groep 5: the first right answer, then the second card
const UIT_S := 0.5              ## the parcel lands, then it is opened
const AF_S := 3.6               ## the end is readable this long before it closes
const LEEG_S := 1.8
const BLIJF_S := 1.0            ## how often the circle is kept in place
const TIKKEN_LUCHT := 110.0      ## ... and the number of ticks (its middle) this far over the stand, frame units
const REK_STAAND := 1.25        ## an upright phone: the circle this much taller on the screen
const ZIT_TIKKEN := 600         ## a sit lasts 40 s (15 world ticks a second) …
const ZIT_BIJ := 90             ## … and is renewed this close to its end
const SIP_VOOR_S := 0.15

## Test hook: every wait of the parcel (the jump that shows the way, the band
## playing) is multiplied by this.  The suite sets it before a start to play
## quicker and puts it back after; the game itself never changes it.
static var tempo := 1.0

## The turn.  Every number is read back through `int()`: JSON hands floats.
var S: Dictionary = {}
## The numbers of this turn (`Beurt.opzet`) — recomputed at every start.
var O: Dictionary = {}
var _kaart = null               ## Ui.Kaart
var _kaart_stap := ""
var _t0 := 0
var _gaat: Dictionary = {}      ## guest id -> true while his walk to the seat runs
var _houdt := false
var _speelt := false
var _pakje_bij := -1            ## the seat the parcel is at now
var _rek := 1.0                 ## how tall the circle is pulled, for the whole turn (`Beurt.plek`)

# ------------------------------------------------------------- aanmelding

func definitie() -> Dictionary:
	# None of these may touch `self`: the registry reads `definitie()` from a
	# throwaway instance and frees it again (architecture.md §6.1).
	var minst: int = Beurt.KRING_MIN
	var kan := func(s: Dictionary) -> bool:
		var n := 0
		for g in s.get("gasten", []):
			if not str(g.get("bed", "")).is_empty():
				n += 1
		return n >= minst
	return {
		"naam": "Pakje doorgeven",
		"kamer": KAMER,
		"namen": true,          # every guest keeps his name plate on an upright phone
		# ... and the camera stands closer there: the circle from side to side and
		# the music stand with its number, eight animals a child can tell apart
		"dichtbij": {"van": Vector2(18, 8), "tot": Vector2(95, 70), "hoog": 34},
		"stub": false,
		"hotspot": {"obj": HOEK, "dx": 0, "dz": 0, "icoon": Beurt.ICOON,
			"label": Beurt.T_KNOP, "hoog": 22, "rust": RUST_PAKJE},
		"modellen": Modellen.tabel(),
		"rust": [{"id": RUST_PAKJE, "model": "pakje_pakje", "x": HOEK_X, "z": HOEK_Z,
			"hoog": HOEK_HOOG, "params": {}}],
		"unlock": func(n: int, _band: int) -> bool: return n >= minst,
		"kan": kan,
		"taak": {"id": "pakje", "icoon": Beurt.ICOON, "tekst": Beurt.T_TITEL,
			"kamer": KAMER, "prio": 5},
	}

# ------------------------------------------------------------ start / stop

func start(_c: SpelCtx) -> void:
	_rek = REK_STAAND if Ui.staand() else 1.0
	for naam in Modellen.tabel():
		if not Art.heeft_model(naam):
			Art.registreer_model(naam, Modellen.tabel()[naam])
	var kies := _kandidaten()
	var d := ctx.data()
	var oud = d.get("stand", null)
	S = _normaliseer((oud as Dictionary).duplicate(true)) if typeof(oud) == TYPE_DICTIONARY else {}
	var band: int = ctx.state.band()
	var dag := int(ctx.state.s["dag"])
	var hervat := false
	if not S.is_empty() and _kring_er(S):
		if open_vraag(S) or _stap() == "speel":
			# a question with a miss comes back unchanged (R2) — with its own
			# circle, day, band and number; a right answer plays out
			hervat = true
		elif _stap() != "af" and int(S["dag"]) == dag and int(S["band"]) == band \
				and str(S["kring"]) == str(kies.slice(0, Beurt.KRING_MAX)):
			hervat = true
	if not hervat:
		if kies.size() < Beurt.KRING_MIN:
			S = {}
			_meld_leeg()
			return
		var nr := 0
		if not S.is_empty() and int(S["dag"]) == dag and _stap() == "af":
			nr = int(S["nr"]) + 1
		S = _nieuwe_stand(kies.slice(0, Beurt.KRING_MAX), band, dag, nr)
	d["stand"] = S
	O = Beurt.opzet(_kring().size(), int(S["band"]), int(S["dag"]), int(S["nr"]), int(S["regel"]))
	_t0 = Time.get_ticks_msec()
	_kaart = null
	_kaart_stap = ""
	_gaat.clear()
	_houdt = false
	_speelt = false
	_zet_spullen()
	State.bewaar()
	print("[probe] spel=start id=", ctx.id, " kamer=", ctx.kamer, " N=", _kring().size(),
		" tikken=", O["tikken"], " houder=", _id_op(int(O["houder"])), " doel=",
		_id_op(int(O["doel"])), " stap=", _stap())
	_begin()

func stop() -> void:
	_speelt = false
	if ctx != null:
		if not S.is_empty():
			ctx.data()["stand"] = S
			State.bewaar()
		World.decor_wis_eigenaar(ctx.id)
	S = {}
	O = {}
	_kaart = null
	_kaart_stap = ""
	_gaat.clear()

## Who sits in the circle: every guest with a bed, in check-in order.
func _kandidaten() -> Array:
	var uit: Array = []
	for g in ctx.state.s["gasten"]:
		if not str(g.get("bed", "")).is_empty():
			uit.append(str(g.get("id", "")))
	return uit

## Does every animal of this saved circle still stay in the hotel, with a bed?
func _kring_er(st: Dictionary) -> bool:
	var kring: Array = st.get("kring", [])
	if kring.size() < Beurt.KRING_MIN:
		return false
	for id in kring:
		var g := State.gast_van(str(id))
		if g.is_empty() or str(g.get("bed", "")).is_empty():
			return false
	return true

func _meld_leeg() -> void:
	ctx.ui.wolk({"id": LEEG_ID, "kamer": KAMER, "op": "aan",
		"x": STANDAARD.x, "z": STANDAARD.y, "hoog": 24.0,
		"icoon": Beurt.ICOON_LEEG, "tekst": Beurt.T_LEEG, "prio": 12})
	if not await na(LEEG_S):
		return
	ctx.ui.wolk_weg(LEEG_ID)
	ctx.sluit()

## `stap`: "wie" (the first card), "rondjes" (groep 5's second card), "speel"
## (answered right: the band plays) and "af".
static func _nieuwe_stand(kring: Array, band: int, dag: int, nr: int) -> Dictionary:
	return {"kring": kring.duplicate(), "dag": dag, "band": band, "nr": nr,
		"regel": Beurt.REGEL, "stap": "wie", "pog": 0, "missers": 0, "ster": 0}

## A turn that came through the save is JSON: every number a float.
static func _normaliseer(st: Dictionary) -> Dictionary:
	for k in ["dag", "band", "nr", "pog", "missers", "ster"]:
		st[k] = int(st.get(k, 0))
	# a turn of an older save has no `regel`: rule 1 made it, and its numbers
	# stay (R2)
	st["regel"] = int(st.get("regel", 1))
	var kring: Array = []
	for id in st.get("kring", []):
		kring.append(str(id))
	st["kring"] = kring
	var stap := str(st.get("stap", "wie"))
	st["stap"] = stap if stap in ["wie", "rondjes", "speel", "af"] else "wie"
	return st

## A saved turn whose question is still asked and was answered wrong at least
## once: it may not be swapped for another (R2).
static func open_vraag(st: Dictionary) -> bool:
	return not st.is_empty() and str(st.get("stap", "")) in ["wie", "rondjes"] \
		and int(st.get("missers", 0)) > 0

func _stap() -> String:
	return str(S.get("stap", ""))

func _kring() -> Array:
	return S.get("kring", [])

func _id_op(plek: int) -> String:
	var kring := _kring()
	return str(kring[plek]) if plek >= 0 and plek < kring.size() else ""

func _houder_id() -> String:
	return _id_op(int(O.get("houder", -1)))

func _doel_id() -> String:
	return _id_op(int(O.get("doel", -1)))

func _plek(i: int) -> Vector2:
	return Beurt.plek(i, _kring().size(), _rek)

func _bewaar() -> void:
	if ctx != null and not S.is_empty():
		ctx.data()["stand"] = S
		State.bewaar()

# ------------------------------------------------------------ de beurt

## Everybody to his cushion first (owner, 2026-09-23: "Zorg dat de minigame
## pas begint wanneer het dier er is"); the parcel shows its way, then the
## card asks.  A turn that already asked asks again; a turn that was answered
## right plays its band again.
func _begin() -> void:
	for i in _kring().size():
		_stuur(i)
	while not _allemaal_er():
		if not await na(SpelCtx.WACHT_TIK):
			return
		if S.is_empty() or O.is_empty():
			return
		for id in _kring():
			if World.dier(str(id)) == null:
				ctx.sluit.call_deferred()      # an animal is gone
				return
		for i in _kring().size():
			_stuur(i)                          # one whose walk ended elsewhere is sent again
	for i in _kring().size():
		_zit(i)
	if not _houdt:
		_houd_in_de_kring()
	_meld()
	if _stap() == "speel":
		_speel()
		return
	if _stap() == "af":
		return
	if not await na(RICHTING_VOOR_S * tempo):
		return
	if S.is_empty() or not _stap() in ["wie", "rondjes"]:
		return
	await _toon_richting()
	if not actief or S.is_empty() or not _stap() in ["wie", "rondjes"]:
		return
	_kaart_neer()

## Animal `i` walks to his cushion — unless he is there or on his way.
func _stuur(i: int) -> void:
	var id := _id_op(i)
	if id.is_empty() or World.dier(id) == null or _gaat.has(id):
		return
	_gaat[id] = true
	var er: bool = await ctx.wacht_op(id, _plek(i))
	_gaat.erase(id)
	if not actief or S.is_empty() or not er:
		return
	_zit(i)

func _allemaal_er() -> bool:
	for i in _kring().size():
		if not ctx.is_er(_id_op(i), _plek(i)):
			return false
	return true

## He sits on his cushion, his face to the middle of the circle.
func _zit(i: int) -> void:
	var id := _id_op(i)
	var d = World.dier(id)
	if d == null or d.kamer != KAMER:
		return
	World.pose(id, "zit", ZIT_TIKKEN)
	_kijk_naar_het_midden(id)

func _kijk_naar_het_midden(id: String) -> void:
	var d = World.dier(id)
	if d == null or d.kamer != KAMER:
		return
	d.face = 1 if (Beurt.MIDDEN.x - Beurt.MIDDEN.y) - (d.x - d.z) >= 0.0 else -1
	World.vuil()

## The circle stays a circle for the whole turn: a guest starts to wander
## after a while (world.md §2.6).  Every BLIJF_S whoever is not on his cushion
## and not busy (a sulk, a cheer) is sent back, and a sit running out is
## renewed.
func _houd_in_de_kring() -> void:
	_houdt = true
	while actief and not S.is_empty():
		if not await na(BLIJF_S):
			_houdt = false
			return
		if S.is_empty() or _stap() == "af":
			_houdt = false
			return
		for i in _kring().size():
			var id := _id_op(i)
			var d = World.dier(id)
			if d == null or d.kamer != KAMER or not (d.route as Array).is_empty() \
					or not str(d.reis_doel).is_empty():
				continue
			if d.staat in ["sip", "blij", "eet", "slaap"] or World.slaapt(id):
				continue
			if d.staat == "pose" and str(d.pose) != "zit":
				continue
			var plek := _plek(i)
			var doel := Vector2(d.x, d.z)
			if not (d.punten as Array).is_empty():
				doel = d.punten[(d.punten as Array).size() - 1]
			if doel.distance_to(plek) > 2.0:
				ctx.wereld.ga(id, plek.x, plek.y, "wacht")
			elif (d.punten as Array).is_empty() and (d.staat != "pose" or int(d.tikken) < ZIT_BIJ):
				_zit(i)

## Before the question: the parcel jumps to the next animal and back, so the
## child sees which way it goes.  It never shows more than that one step.
func _toon_richting() -> void:
	var h := int(O["houder"])
	var n := _kring().size()
	ctx.snd.plop(1)
	if not await _spring(h, Beurt.plek_na(h, 1, n), RICHTING_S * tempo):
		return
	if not await na(RICHTING_S * 0.4 * tempo):
		return
	if S.is_empty() or not _stap() in ["wie", "rondjes"]:
		return
	ctx.snd.plop(1)
	await _spring(Beurt.plek_na(h, 1, n), h, RICHTING_S * tempo)

## One jump of the parcel from seat `van` to seat `naar`, `s` seconds: up over
## the backs halfway, down onto the next one.  False when the game stopped.
func _spring(van: int, naar: int, s: float) -> bool:
	var a := _plek(van) + PAKJE_VOOR
	var b := _plek(naar) + PAKJE_VOOR
	if not ctx.wereld.rust():
		var m := (a + b) * 0.5
		_zet_pakje_op(m, PAKJE_HOOG + SPRONG_HOOG)
		if not await na(s * 0.5):
			return false
		if S.is_empty():
			return false
	_zet_pakje_op(b, PAKJE_HOOG)
	_pakje_bij = naar
	if not await na(s * (1.0 if ctx.wereld.rust() else 0.5)):
		return false
	return not S.is_empty()

# ------------------------------------------------------------------ de kaart

## The card of the step the turn is in.  Built once per step: a miss changes
## nothing on it, so the strip keeps its pause and its four answers.
func _kaart_neer() -> void:
	if not actief or S.is_empty() or O.is_empty():
		return
	var stap := _stap()
	if not stap in ["wie", "rondjes", "af"] or (_kaart != null and _kaart_stap == stap):
		return
	if _kaart != null:
		_kaart.weg()
		_kaart = null
	_kaart_stap = stap
	var o := {"id": KAART, "kamer": KAMER, "hoog": KAART_HOOG, "icoon": Beurt.ICOON,
		"max": 1, "dier": _houder_id(), "titel": "het pakje", "volg": _volg_kaart()}
	var som := str(O["som"])
	match stap:
		"wie":
			# no number line: the number stands on the music stand, in the
			# world — and on a low phone (740 × 360) the line made the card so
			# tall that it hid the animal at the front of the circle (play)
			som = ""
			o["regel"] = Beurt.T_WIE
			o["regel2"] = Beurt.T_REGEL
			o["reken"] = true
			o["keuzes"] = _keuzes(Ui.dutje_wissel(KAART))
			# after a nap against guessing: other animals beside the right one
			o["dutje_keuzes"] = func(wissel: int) -> Array: return _keuzes(wissel)
			o["keuze_titel"] = "wie krijgt het pakje"
		"rondjes":
			var r: Dictionary = O["rondjes"]
			o["regel"] = Beurt.T_RONDJES
			o["goed"] = int(r["goed"])
			o["min"] = int(r["min"])
			o["max_getal"] = int(r["max"])
			o["liever"] = r["liever"]
			o["keuze_titel"] = "hoeveel rondjes"
			# the strip's seed is the turn's own day, not today's: an open
			# question keeps its four numbers across a new day (R2)
			o["zaad"] = (hash(KAART) % 100003) + int(S["dag"]) * 17 + int(S["nr"]) * 7
			o["on_ok"] = _rondjes
		_:
			o["icoon"] = Beurt.ICOON_AF
			o["regel"] = Beurt.af(_naam(_doel_id()))
			o["regel2"] = Beurt.af2(O)
			o["dier"] = _doel_id()
			som = ""
	_kaart = ctx.ui.somkaart(STANDAARD_ID, som, o)
	if _kaart != null and stap == "af":
		_kaart.klaar()
	_meld()

## The four animals on the strip: pictogram and name, in the turn's own order.
func _keuzes(wissel := 0) -> Array:
	var uit: Array = []
	var stoelen: Array = O["strook"] if wissel <= 0 else Beurt.strook_na_dutje(O, wissel)
	for p in stoelen:
		var plek := int(p)
		var id := _id_op(plek)
		var g := State.gast_van(id)
		var naam := _naam(id)
		uit.append({"id": id, "icoon": Beurt.icoon_van(str(g.get("kind", ""))),
			"tekst": naam, "kort": naam, "titel": naam,
			"kies": func(_id, k) -> void: _kies(plek, k)})
	return uit

func _naam(id: String) -> String:
	var g := State.gast_van(id)
	return str(g.get("naam", id))

## The test's way in: tap the animal on seat `plek`.
func kies(plek: int) -> void:
	_kies(plek, _kaart)

## A tap on an animal of the strip.  Wrong: the miss (`Ui.misser`: the holder
## sulks, the strip pauses), counted, and nothing more — the parcel stays
## where it is.  Right: the rekenwacht hears it (a `keuzes` card, R4), `ja`,
## and groep 5 gets its second card; the others hear the band.
func _kies(plek: int, k) -> void:
	if S.is_empty() or O.is_empty() or _stap() != "wie":
		return
	if k != null and k.pauze:
		return
	if plek != int(O["doel"]):
		S["pog"] = int(S["pog"]) + 1
		S["missers"] = int(S["missers"]) + 1
		_bewaar()
		ctx.ui.misser(k if k != null else _kaart, _houder_id())
		ctx.snd.zacht()
		print("[probe] pakje=mis plek=", plek, " missers=", int(S["missers"]))
		_meld()
		_na_het_mokken()
		return
	ctx.reken_goed()
	ctx.snd.ja()
	if k != null:
		k.klaar()
	S["pog"] = 0
	if int(S["band"]) == 5:
		S["stap"] = "rondjes"
		_bewaar()
		if not await na(RONDJES_S):
			return
		if S.is_empty() or _stap() != "rondjes":
			return
		_kaart_neer()
		return
	_goed()

func rondjes(n: int) -> void:
	_rondjes(n, _kaart)

## Groep 5's second card: how many whole rounds.  A `goed: n` strip: `Ui`
## already showed the miss or paid the right answer back (`Reken.goed`).
func _rondjes(n, k) -> void:
	if n == null or S.is_empty() or O.is_empty() or _stap() != "rondjes":
		return
	if int(n) != int((O["rondjes"] as Dictionary)["goed"]):
		S["pog"] = int(S["pog"]) + 1
		S["missers"] = int(S["missers"]) + 1
		ctx.snd.zacht()
		_bewaar()
		print("[probe] pakje=mis rondjes=", int(n), " missers=", int(S["missers"]))
		_meld()
		_na_het_mokken()
		return
	if k != null:
		k.zet(str(int(n)))
		k.klaar()
	ctx.snd.ja()
	S["pog"] = 0
	_goed()

## The last question is right: one star for taking part, the adaptive signal
## fed once, the save written — and a moment later the band plays.
func _goed() -> void:
	S["stap"] = "speel"
	ctx.state.tel(int(S["missers"]) == 0, Time.get_ticks_msec() - _t0)
	if int(S["ster"]) == 0:
		S["ster"] = 1
		ctx.taak_klaar("pakje", {"sterren": 1})
	_bewaar()
	_meld()
	if not await na(SOM_S):
		return
	if S.is_empty() or _stap() != "speel":
		return
	_speel()

## The sulk of a miss is a pose; just before it ends the holder sits down
## on his cushion again.
func _na_het_mokken() -> void:
	if not await na(maxf(0.1, float(Ui.SIP_TIKKEN) / 15.0 - SIP_VOOR_S)):
		return
	if S.is_empty() or not _stap() in ["wie", "rondjes"]:
		return
	var h := int(O["houder"])
	var d = World.dier(_id_op(h))
	if d == null or d.kamer != KAMER or d.staat != "pose" or str(d.pose) != "sip":
		return
	_zit(h)

# ------------------------------------------------------------ de band speelt

## The band plays P ticks.  Every tick: one more note on the stave, a `plop`
## (higher with every seat of the round) and the parcel one animal further;
## after every whole round the bell.  Then the animal it landed on unpacks.
func _speel() -> void:
	if not actief or S.is_empty() or O.is_empty() or _stap() != "speel" or _speelt:
		return
	_speelt = true
	if _kaart != null:
		_kaart.weg()
		_kaart = null
	_kaart_stap = ""
	var n := _kring().size()
	var h := int(O["houder"])
	_zet_pakje(h)
	_balk_neer()
	ctx.snd.hup()
	_meld()
	if not await na(Beurt.VOOR_S * tempo):
		return
	if S.is_empty():
		return
	var b := notenbalk()
	var plek := h
	var p := int(O["tikken"])
	for i in range(1, p + 1):
		ctx.snd.plop(posmod(i - 1, n) + 1)
		b = notenbalk()
		if b != null:
			b.slag(i)
		var naar := Beurt.plek_na(plek, 1, n)
		if not await _spring(plek, naar, Beurt.tik_s(O, i) * tempo):
			return
		plek = naar
		_meld_tik(i, p)
		if i % n == 0 and i < p:
			ctx.snd.ding()
			if not await na(Beurt.DING_S * tempo):
				return
			if S.is_empty():
				return
	_speelt = false
	if not await na(UIT_S * tempo):
		return
	if S.is_empty() or _stap() != "speel":
		return
	_pak_uit()

## The animal the parcel landed on unpacks it: the open box, confetti, the
## fanfare, the whole circle cheers, the stave glows, and the end card says
## who and how.  A moment later the game closes itself.
func _pak_uit() -> void:
	S["stap"] = "af"
	_bewaar()
	var doel := int(O["doel"])
	var id := _doel_id()
	var p := _plek(doel) + PAKJE_VOOR
	ctx.wereld.decor(KAMER, {"id": PAKJE_ID, "model": "pakje_open", "door": ctx.id,
		"x": p.x + 6.0, "z": p.y + 4.0, "params": {}})
	_pakje_bij = -1
	ctx.snd.hoera()
	for kl in Modellen.CONFETTI:
		ctx.wereld.spetter(KAMER, p.x + 6.0, p.y + 4.0, 5, kl, true, 6.0)
	for i in _kring().size():
		var wie := _id_op(i)
		if World.dier(wie) != null and not World.slaapt(wie):
			ctx.wereld.set_mood(wie, "bouncy")
	var b := notenbalk()
	if b != null:
		b.feest()
	if World.dier(id) != null:
		ctx.ui.wolk({"id": BLIJ_ID, "kamer": KAMER, "volg": _volg_dier(id),
			"hoog": 46.0, "icoon": Beurt.ICOON_BLIJ, "tekst": Beurt.T_BLIJ,
			"klas": "goed", "prio": 12})
	if Ui.staand():
		ctx.hotspots.weg(BALK_ID)      # it lay in the panel, where the end card goes
	_kaart_neer()
	print("[probe] spel=klaar sterren=", State.s["sterren"], " missers=", int(S["missers"]),
		" doel=", id)
	_meld()
	if not await na(AF_S):
		return
	if S.is_empty() or _stap() != "af":
		return
	ctx.sluit()

# ------------------------------------------------------------------ de wereld

## The stand, the xylophone, a cushion per seat and the parcel at the holder.
## The resting parcel on the cushion corner went when the game started.
func _zet_spullen() -> void:
	ctx.wereld.decor(KAMER, {"id": STANDAARD_ID, "model": "band_standaard", "door": ctx.id,
		"x": STANDAARD.x, "z": STANDAARD.y, "params": {}})
	ctx.wereld.decor(KAMER, {"id": XYLOFOON_ID, "model": "band_xylofoon", "door": ctx.id,
		"x": XYLOFOON.x, "z": XYLOFOON.y, "params": {}})
	for i in _kring().size():
		var p := _plek(i)
		ctx.wereld.decor(KAMER, {"id": KUSSEN + str(i), "model": "pakje_kussen", "door": ctx.id,
			"x": p.x, "z": p.y, "params": {"kl": i}})
	# the way round, on the floor inside the circle (found in play: the one
	# jump before the question is over in a second, and on a phone it is
	# small — the arrows stay, for every child, from the start)
	var pijlen := Beurt.pijlen(_kring().size(), _rek)
	for i in pijlen.size():
		var pl: Dictionary = pijlen[i]
		ctx.wereld.decor(KAMER, {"id": PIJL + str(i), "model": "pakje_pijl", "door": ctx.id,
			"x": float(pl["x"]), "z": float(pl["z"]), "params": {"hoek": int(pl["hoek"])}})
	if _stap() == "af":
		return
	_zet_pakje(int(O["houder"]))
	var o := {"id": TIKKEN_ID, "kamer": KAMER, "obj": STANDAARD_ID, "op": "aan",
		"x": STANDAARD.x, "z": STANDAARD.y, "hoog": 30.0, "icoon": Beurt.ICOON_TIKKEN,
		"getal": int(O["tikken"]), "tekst": Beurt.T_TIKKEN, "titel": "het aantal tikken",
		"prio": 11}
	if Ui.staand():
		o["op"] = "midden"
		o["volg"] = _volg_tikken()
	ctx.ui.wolk(o)
	var spot := Hits.spot(TIKKEN_ID)
	if spot != null and Ui.staand():
		spot.vast = true          # placed before the names and the bubble of a miss

## On an upright phone the number hangs high over its stand, against the wall,
## and never moves: the closer camera puts the animals right up to the stand, and
## at its foot or its top the bubble pushed the name of one animal onto the next.
func _volg_tikken() -> Callable:
	return func() -> Dictionary:
		var r := World.vlak_van("band_standaard", STANDAARD.x, STANDAARD.y, 0.0)
		if not Ui.staand() or r.size.y <= 0.0:
			return {}
		var plek := _punt_op(Vector2(r.get_center().x, r.position.y - TIKKEN_LUCHT))
		plek["vlak"] = r
		return plek

func _zet_pakje(plek: int) -> void:
	_zet_pakje_op(_plek(plek) + PAKJE_VOOR, PAKJE_HOOG)
	_pakje_bij = plek

func _zet_pakje_op(p: Vector2, hoog: float) -> void:
	ctx.wereld.decor(KAMER, {"id": PAKJE_ID, "model": "pakje_pakje", "door": ctx.id,
		"x": p.x, "z": p.y, "hoog": hoog, "params": {}})

## The seat the parcel is at now (-1: opened, or not out yet).
func pakje_bij() -> int:
	return _pakje_bij

## The card hangs on the stand but steps beside the whole circle: the child
## must see every animal to count.
func _volg_kaart() -> Callable:
	return func() -> Dictionary:
		if Ui.staand():
			# the card stands in the panel: the circle is no box to stay off, or the
			# number of ticks leaves the music stand for the top of the room
			return {"x": STANDAARD.x, "z": STANDAARD.y, "y": KAART_HOOG, "kamer": KAMER}
		return {"x": STANDAARD.x, "z": STANDAARD.y, "y": KAART_HOOG, "kamer": KAMER,
			"vlak": _kring_rect()}

## The stave of the band, large and straight on, from the right answer until
## the game closes: in the free space over the circle or under it.
func _balk_neer() -> void:
	if notenbalk() != null:
		return
	var b := BandNotenbalk.new()
	b.meet = _balk_maat
	b.zet(Beurt.maten(O), {"kleuren": Beurt.kleuren(O)})
	if Ui.staand():
		# an upright phone: the panel under the room is empty while the band plays
		# (the card went), so the stave lies there and the whole room is the circle's
		b.ondergrond = UiThema.PAPIER
		ctx.hotspots.maak({"id": BALK_ID, "kind": "eigen", "knoop": b, "kamer": KAMER,
			"x": Beurt.MIDDEN.x, "z": Beurt.MIDDEN.y, "y": BALK_HOOG, "op": "voet",
			"geen_vlak": true, "vast": true, "prio": 20})
		return
	ctx.hotspots.maak({"id": BALK_ID, "kind": "eigen", "knoop": b, "kamer": KAMER,
		"x": Beurt.MIDDEN.x, "z": Beurt.MIDDEN.y, "y": BALK_HOOG, "op": "midden",
		"geen_vlak": true, "vast": true, "prio": 20, "volg": _volg_balk()})

func notenbalk() -> BandNotenbalk:
	var s = Hits.spot(BALK_ID)
	if s != null and is_instance_valid(s.knoop) and s.knoop is BandNotenbalk:
		return s.knoop as BandNotenbalk
	return null

func _volg_balk() -> Callable:
	return func() -> Dictionary:
		var vak: Dictionary = _balk_band()
		var r: Rect2 = vak["rect"]
		var maat := _balk_maat()
		if r.size.x <= 0.0 or maat.y <= 0.0:
			return {}
		var y: float = (r.end.y - maat.y * 0.5) if bool(vak["boven"]) \
			else (r.position.y + maat.y * 0.5)
		var kring := _kring_rect()
		var x := kring.get_center().x if kring.size.x > 0.0 else r.get_center().x
		x = clampf(x, r.position.x + maat.x * 0.5, maxf(r.position.x + maat.x * 0.5, r.end.x - maat.x * 0.5))
		return _punt_op(Vector2(x, y))

## The world point (in this room, at some height) that `World.mik_punt` puts
## on the screen point `doel` — the projection is affine (as the band does it).
func _punt_op(doel: Vector2) -> Dictionary:
	var z := Beurt.MIDDEN.y
	var o: Vector2 = World.mik_punt(0.0, z, 0.0)
	var ax: Vector2 = World.mik_punt(1.0, z, 0.0) - o
	var ay: Vector2 = World.mik_punt(0.0, z, 1.0) - o
	if absf(ax.x) < 0.0001 or absf(ay.y) < 0.0001:
		return {}
	var x := (doel.x - o.x) / ax.x
	var y := (doel.y - o.y - x * ax.y) / ay.y
	return {"x": x, "z": z, "y": y, "kamer": KAMER}

## Where the stave may stand at all: the frame over the maths bar, or over the
## floating end card and its line.
func _balk_vrij() -> Rect2:
	var kader := World.speel_rect().size
	var boven := float(Hits.RAND)
	var onder := kader.y - float(Hits.RAND)
	if Ui.balk_aan():
		onder = kader.y - Ui.balk_kost() - float(Hits.GAT)
	else:
		onder -= _kaart_ruimte()
	return Rect2(Vector2(float(Hits.RAND), boven),
		Vector2(maxf(0.0, kader.x - 2.0 * float(Hits.RAND)), maxf(0.0, onder - boven)))

func _kaart_ruimte() -> float:
	var h := 0.0
	var k = Hits.spot(KAART)
	if k != null and is_instance_valid(k.knoop) and k.knoop is UiSomkaart:
		h += Ui.kaart_mat(k.knoop as UiSomkaart).y + float(Hits.GAT)
	return h

## The larger of the free space over the circle and under it.  `{rect, boven}`.
func _balk_band() -> Dictionary:
	var vrij := _balk_vrij()
	var kring := _kring_rect()
	if kring.size.x <= 0.0:
		return {"rect": vrij, "boven": true}
	var gat := float(Hits.GAT)
	var boven := Rect2(vrij.position,
		Vector2(vrij.size.x, maxf(0.0, kring.position.y - gat - vrij.position.y)))
	var onder_y := maxf(vrij.position.y, kring.end.y + gat)
	var onder := Rect2(Vector2(vrij.position.x, onder_y),
		Vector2(vrij.size.x, maxf(0.0, vrij.end.y - onder_y)))
	if onder.size.y > boven.size.y:
		return {"rect": onder, "boven": false}
	return {"rect": boven, "boven": true}

## The circle on the screen: every seat with an animal on it (about 28 long,
## 16 deep, 26 high) and the parcel over his back.
func _kring_rect() -> Rect2:
	var r := Rect2()
	var eerste := true
	for i in _kring().size():
		var p := _plek(i)
		for hoek in [Vector3(-14, 0, -8), Vector3(14, 0, -8), Vector3(-14, 0, 8),
				Vector3(14, 0, 8), Vector3(-14, 26, 0), Vector3(14, 26, 0),
				Vector3(PAKJE_VOOR.x, PAKJE_HOOG + 8.0, PAKJE_VOOR.y)]:
			var q: Vector2 = World.mik_punt(p.x + hoek.x, p.y + hoek.z, hoek.y)
			if eerste:
				r = Rect2(q, Vector2.ZERO)
				eerste = false
			else:
				r = r.expand(q)
	return r

func _balk_maat() -> Vector2:
	if O.is_empty():
		return Vector2(48.0, 48.0)
	if Ui.staand():
		return (Ui.paneel_rect().size - Vector2(24.0, 2.0 * float(Hits.RAND) + 4.0)).floor()
	var vak: Rect2 = _balk_band()["rect"]
	var maat := BandNotenbalk.past(minf(vak.size.x * 0.96, BALK_MAX), vak.size.y * 0.96, Beurt.maten(O))
	return maat.floor()

func _volg_dier(id: String) -> Callable:
	return func() -> Dictionary:
		var d = World.dier(id)
		if d == null:
			return {}
		return {"x": d.x, "z": d.z, "kamer": d.kamer, "vlak": World.vlak_van_dier(id)}

# ------------------------------------------------------------------ probe

func stand() -> Dictionary:
	return S.duplicate(true)

func opzet() -> Dictionary:
	return O.duplicate(true)

func speelt() -> bool:
	return _speelt

## One line per tick, web export only: the evidence that the parcel and the
## stave go in step (`tools/speel.js` writes it next to its pictures).
func _meld_tik(i: int, totaal: int) -> void:
	if not OS.has_feature("web"):
		return
	var b := notenbalk()
	var d := World.decor_plek(PAKJE_ID, KAMER)
	print("[probe] pakje tik=", i, "/", totaal, " plek=", _pakje_bij, " aan=",
		b.aantal_aan() if b != null else -1, " xz=", Vector2(float(d.get("x", -1)), float(d.get("z", -1))))

## Machine-readable lines for `tools/kiek.js` / `speel.js`, web export only.
func _meld() -> void:
	if not OS.has_feature("web"):
		return
	await get_tree().process_frame
	await get_tree().process_frame
	if not actief or S.is_empty() or O.is_empty():
		return
	print("[probe] pakje stap=", _stap(), " band=", int(S["band"]), " N=", _kring().size(),
		" tikken=", int(O["tikken"]), " k=", int(O["k"]), " r=", int(O["r"]),
		" houder=", _houder_id(), " doel=", _doel_id(), " pakje=", _pakje_bij,
		" missers=", int(S["missers"]), " ster=", int(S["ster"]))
	for id in Hits.debug().keys():
		if not str(id).begins_with("pakje_"):
			continue
		var spot = Hits.spot(id)
		if spot == null or not is_instance_valid(spot.knoop) or not spot.knoop.visible:
			continue
		print("[probe] ", id, "=", (spot.knoop as Control).get_global_rect())
		var rij := (spot.knoop as Control).get_node_or_null("Rij")
		if rij != null:
			var namen: Array[String] = []
			for k in rij.get_children():
				namen.append(str(k.name).trim_prefix("K"))
			print("[probe] pakje keuzes=", ",".join(namen))
