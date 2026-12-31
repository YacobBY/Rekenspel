extends MiniGame
## snoeppot — "De snoeppot" 🍬, a game of the receptie (2026-11-19; owner's
## pick from docs/SPELLEN-ONDERZOEK-2026-11.md §A5): ESTIMATING WITH A MEASURE.
##
## On the desk, between the bell and the till, stands a glass jar of candies.
## A turn: the animal of the turn walks up to the desk and stands in front of
## the jar; the jar comes forward LARGE (`SnoeppotGlas`) with every candy of
## the turn in it and, beside it, the measure — a cup of exactly 10 (groep 4),
## a bag of 100 (groep 5), a dish of 5 (the groep-3 floor) — with its number on
## a label.  The card asks `🍬 Hoeveel snoepjes zijn het ongeveer?` with four
## numbers, each twice the one before (`beurt.gd`): exactly one lies nearest to
## the real number.  The jar has another shape every day (tall or wide) and the
## right number stands on another place of the strip, so nothing can be
## learned by heart.  It is never called guessing: it is estimating.
##   * groep 4: T = 10·N + r → 43 → 20 / 40 / 80 / 160;
##   * groep 5: T = 50·N + r → 317 → 75 / 150 / 300 / 600;
##   * groep 3: T = 5·N + r → 11 → 5 / 10 / 20 / 40.
## Right: the jar tips over, the candies roll into rows of ten (groep 5: blocks
## of a hundred first), ONLY THEN the exact number appears as a number tag on
## the jar, and every guest in the receptie gets a candy (`hap1`/`hap2`); one
## star for taking part, and a moment later the game closes.  Wrong: nothing
## tips, nothing is shown — the animal is disappointed and the SAME question
## stays (`Ui.misser`), no help (HOTEL.md §9).  R1: one maths tap, no other.
##
## The save holds only the SEED of the turn (`stand`: band, N, nr, zaad, …):
## the jar and the four numbers are rebuilt with `Beurt.maak`, so a reload
## shows the same jar and asks the same question with the same strip.  The
## jar stands on the desk while the game does not run (`rust`), and its entry
## button hangs on it.

const KAMER := "receptie"
const Beurt := preload("res://games/snoeppot/beurt.gd")

const MODEL := "snoeppot_pot"
const RUST_POT := "rust_sp_pot"
const POT_ID := "sp_pot"
const KAART_ID := "sp_som"
const STROOK_ID := "sp_som_keuzes"
const GLAS_ID := "sp_glas"
const TAG_ID := "sp_tal"
const LEEG_ID := "sp_leeg"
const TAAK := "snoeppot"

## The jar on the desk top (`Kamer.balie` x 28..102, z 13..27, top at y 14),
## between the bell (x 36) and the till (x 60); the animal of the turn in front
## of the desk, a little to the left of the jar so he never hides it.
## (2026-12-29: 48.5, it was 46 — the garden door came to the back corner left
## of the desk, and at 46 the jar's mark lay on that door's sign on a phone; at
## 49 the jar on its side would touch the till.)
const POT_X := 48.5
const POT_Z := 20.0
const POT_Y := 14.0
const GAST_X := 45.0
const GAST_Z := 44.0
## On an upright phone (`Ui.staand`, 2026-12-22) the view stands over the jar on
## the desk, as large as the room part lets it: the animal waits at the other
## end of the desk, and the camera (`definitie().dichtbij`) puts him bottom right.
const GAST_STAAND := Vector2(106, 46)
const PLEK_VRIJ := 16.0      ## another animal this close (voxels, |dx| + |dz|) steps aside

const KNOP_HOOG := 28        ## the entry button's aim over the jar
const KAART_HOOG := 30.0     ## the card's aim over the jar (when it floats)
const TAG_HOOG := 24.0       ## the number tag over the poured jar
const GLAS_DEEL := 0.6       ## the view takes at most this share of the free width ...
const GLAS_HOOG_DEEL := 0.92 ## ... and of the free height
const GLAS_MIN := 150.0
const BAND_VRIJ := 0.9       ## upright: a free band under the view may cost this much of its size
const GLAS_MAX := 560.0
const GLAS_CEL := 30.0       ## a candy is never wider than this (frame units)
const TAG_S := 0.3           ## after the pouring, the number comes
const HAP_S := 0.22          ## one bite
const HAPPEN := 4            ## bites per candy
const AF_S := 2.4            ## the rows and the number are to be looked at this long
const LEEG_S := 1.8
const BLIJF_STAAND := 0.5    ## upright: before he has gone two steps
const BLIJF_S := 1.5         ## how often the animal of the turn is kept at his place

## The turn.  Lives in `ctx.data()["stand"]`; every number is read back through
## `int()`, because JSON hands them back as floats.
var S: Dictionary = {}
## The turn's jar and question, rebuilt from `S` (`Beurt.maak`), never saved.
var B: Dictionary = {}
var _kaart = null            ## Ui.Kaart
var _t0 := 0
## Where the view stands once the jar is poured: it stays there while the
## animals bite and wander off, instead of following them round the room.
var _plek_vast: Dictionary = {}

# ------------------------------------------------------------- aanmelding

func definitie() -> Dictionary:
	# None of these may touch `self`: the registry reads `definitie()` from a
	# throwaway instance and frees it again (architecture.md §6.1).
	return {
		"naam": "De snoeppot",
		"kamer": KAMER,
		"stub": false,
		# the desk has no fixed thing between the bell and the till: the button
		# hangs on the resting jar itself (`World.mik` finds loose decor by id)
		"hotspot": {"obj": RUST_POT, "icoon": Beurt.ICOON, "label": Beurt.T_KNOP,
			"hoog": KNOP_HOOG, "rust": RUST_POT},
		"modellen": {MODEL: Callable(SnoeppotModellen, "pot")},
		"rust": [{"id": RUST_POT, "model": MODEL, "x": POT_X, "z": POT_Z, "y": POT_Y,
			"params": {"vorm": "hoog"}}],
		# an upright phone: the animal at the end of the desk bottom right, the
		# large view over the rest
		"dichtbij": {"van": Vector2(-21, -22), "tot": Vector2(55, 97), "hoog": 60},
		"unlock": func(n: int, _band: int) -> bool: return n >= 1,
		"taak": {"id": TAAK, "icoon": Beurt.ICOON, "tekst": Beurt.T_TAAK, "kamer": KAMER,
			"prio": 6},
	}

# ------------------------------------------------------------ start / stop

func start(_c: SpelCtx) -> void:
	if not Art.heeft_model(MODEL):
		Art.registreer_model(MODEL, Callable(SnoeppotModellen, "pot"))
	# the resting jar went with the start (`Games.start`): the game's own
	# stands in its place at once, so the card has something to hang on
	_zet_pot({"vorm": "hoog"})
	_plek_vast = {}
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
	# The animal the child picked on the game bar stands at the desk, if he may
	# (world.md §5.8); a turn of another animal is simply not finished.
	var wil := ctx.voorkeur(spelers())
	# Resume only when the saved turn is still THIS turn — the same day, hotel
	# and band, not finished — and the turn of the picked animal.
	var hervat := not (S.is_empty() or g.is_empty() or int(S["dag"]) != dag
			or int(S["N"]) != n or int(S["band"]) != band or _stap() == "af")
	var weg := ""
	# An open question that had a miss comes back UNCHANGED after any exit —
	# another day, another hotel size or band, the game bar's animal switch
	# (R2): the jar is seeded on the turn's own band, N, number and seed
	# (`_beurt_uit`), so it is the same jar with the same four numbers.  The
	# picked animal may take over; the question stays.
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
	_zet_pot({"vorm": str(B["vorm"])})
	_kaart = null
	_t0 = Time.get_ticks_msec()
	State.bewaar()
	_begin()
	if not weg.is_empty() and weg != _gast_id():
		ctx.laat_gaan(weg)
	_maak_plek()

## Another animal standing where the animal of the turn will stand — the one of
## the last turn, who stayed to look — steps aside to a free place.
func _maak_plek() -> void:
	for d in World.dieren(KAMER):
		var id := str(d.id)
		if id == _gast_id() or World.slaapt(id) or not str(d.reis_doel).is_empty():
			continue
		if not d.route.is_empty():
			continue
		var plek := gast_plek()
		if absf(d.x - plek.x) + absf(d.z - plek.y) < PLEK_VRIJ:
			World.solo(id)

func stop() -> void:
	if ctx != null:
		if not S.is_empty():
			ctx.data()["stand"] = S
			State.bewaar()
		World.decor_wis_eigenaar(ctx.id)
	S = {}
	B = {}
	_kaart = null
	_plek_vast = {}

## Who comes to the desk: everyone with a bed.  Nobody yet: the game says so
## and closes.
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
		"x": POT_X, "z": POT_Z, "hoog": 30.0,
		"icoon": "🛏", "tekst": Beurt.T_LEEG, "prio": 12})
	if not await na(LEEG_S):
		return
	ctx.ui.wolk_weg(LEEG_ID)
	ctx.sluit()

func _nieuwe_stand(g: Dictionary, n: int, band: int, dag: int, nr: int) -> Dictionary:
	# `per`: the turn's own k from the day seed (the day rule of 2026-12-11)
	return {"gast": str(g.get("id", "")), "dag": dag, "N": n, "band": band, "nr": nr,
		"zaad": Beurt.ZAAD + dag, "per": Beurt.per_van_dag(band, n, Beurt.ZAAD + dag, nr),
		"stap": "som", "missers": 0, "ster": 0}

## A turn that came through the save is JSON: every number a float.  A turn
## saved before the day rule has no `per` (0): it keeps the old fixed k.
static func _normaliseer(st: Dictionary) -> Dictionary:
	for k in ["dag", "N", "band", "nr", "zaad", "per", "missers", "ster"]:
		st[k] = int(st.get(k, 0))
	st["gast"] = str(st.get("gast", ""))
	var stap := str(st.get("stap", "som"))
	st["stap"] = stap if stap in ["som", "af"] else "som"
	return st

## The jar and the question of a turn, from its seed.
static func _beurt_uit(st: Dictionary) -> Dictionary:
	return Beurt.maak(int(st.get("band", 4)), int(st.get("N", 1)), int(st.get("nr", 0)),
		int(st.get("zaad", Beurt.ZAAD)), int(st.get("per", 0)))

## A saved turn whose question is still asked and was already answered wrong
## at least once: it may not be swapped for an easier or a fresh one (R2).
static func open_vraag(st: Dictionary) -> bool:
	return not st.is_empty() and str(st.get("stap", "")) == "som" \
		and int(st.get("missers", 0)) > 0

func _stap() -> String:
	return str(S.get("stap", ""))

func _gast_id() -> String:
	return str(S.get("gast", ""))

func _bewaar() -> void:
	if ctx != null and not S.is_empty():
		ctx.data()["stand"] = S
		State.bewaar()

# ------------------------------------------------------------ de gast halen

## The animal of the turn first, then the question (owner, 2026-09-23: "Zorg
## dat de minigame pas begint wanneer het dier er is"): he walks to the desk
## with the hotel's "komt eraan" bubble (`ctx.wacht_op`) and stands in front of
## the jar; then the jar comes forward and the card asks.
func _begin() -> void:
	if not await ctx.wacht_op(_gast_id(), gast_plek()):
		if actief:
			ctx.sluit.call_deferred()      # the guest is gone
		return
	if not actief or S.is_empty() or B.is_empty():
		return
	_t0 = Time.get_ticks_msec()
	_toon()
	_houd_bij_de_pot()

## The animal of the turn stays at the desk for the whole turn: a waiting
## guest starts to wander after sixteen seconds (world.md §2.6).  Every BLIJF_S
## he is sent back when he is not there and not busy (a sulk, a bite).
func _houd_bij_de_pot() -> void:
	var tel := 0
	while actief and not S.is_empty():
		if not await na(BLIJF_STAAND if Ui.staand() else BLIJF_S):
			return
		if S.is_empty() or _stap() != "som":
			return
		var d = World.dier(_gast_id())
		if d == null or d.kamer != KAMER or not d.route.is_empty():
			continue
		if d.staat in ["sip", "blij", "eet", "slaap", "pose"]:
			continue
		var plek := gast_plek()
		if Ui.staand():
			# behind the view nobody would see him
			tel += 1
			if _dwaalt(d, plek, tel):
				ctx.wereld.ga(_gast_id(), plek.x, plek.y, "wacht")
			continue
		if d.staat == "loop":
			continue
		if absf(d.x - plek.x) + absf(d.z - plek.y) > 2.0:
			ctx.wereld.ga(_gast_id(), plek.x, plek.y, "wacht")

## Should he be sent (back) to his place?  Upright (`Ui.staand`) he may not
## stroll off at all — a waiting guest does after sixteen seconds (world.md §2.6),
## a sulking one right after his sulk: he is called back while he still walks,
## and every eight seconds told again to wait.
func _dwaalt(d, plek: Vector2, tel: int) -> bool:
	var doel := plek
	if not (d.punten as Array).is_empty():
		doel = d.punten[(d.punten as Array).size() - 1]
	var thuis: bool = absf(d.x - plek.x) + absf(d.z - plek.y) <= 2.0
	return doel.distance_to(plek) > 2.0 or (not thuis and str(d.staat) != "loop") \
		or (thuis and str(d.staat) == "wacht" and tel % 16 == 0)

## Where the animal of the turn waits on this screen.
static func gast_plek() -> Vector2:
	return GAST_STAAND if Ui.staand() else Vector2(GAST_X, GAST_Z)

# ------------------------------------------------------------------ de beurt

## The jar's view and the card.  The card is built once per turn: a miss
## changes nothing on it, so the strip keeps its pause and its four numbers
## in the same order — rebuilding it would hand the child a fresh strip.
func _toon() -> void:
	if not actief or S.is_empty() or B.is_empty():
		return
	_glas_neer()
	if _kaart != null or _stap() != "som":
		return
	_kaart = ctx.ui.somkaart(POT_ID, "", {
		"id": KAART_ID, "kamer": KAMER, "hoog": KAART_HOOG, "icoon": Beurt.ICOON,
		"regel": str(B["regel"]), "reken": true, "dier": _gast_id(),
		"titel": "de snoeppot", "keuze_titel": Beurt.T_STROOK,
		"keuzes": _keuzes(Ui.dutje_wissel(KAART_ID)),
		# after a nap against guessing (`ui/dutje.gd`) the right number stands on
		# another rung of the ladder, so the numbers already tried do not help
		"dutje_keuzes": func(wissel: int) -> Array: return _keuzes(wissel),
	})
	_meld()

## The four numbers of the turn, smallest first, as the strip's buttons: the
## pictogram and the number on each (HOTEL.md §9), the same four in the same
## order every time this question is asked — after `wissel` naps against
## guessing (owner, 2026-11-19: "1 na dutje") the right number moves to
## another rung of the ladder (`Beurt.plekken`), the same one after a reload.
func _keuzes(wissel := 0) -> Array:
	var getallen: Array = B["keuzes"]
	if wissel > 0:
		var mogelijk: Array = B.get("plekken", [int(B["plek"])])
		var i := maxi(0, mogelijk.find(int(B["plek"])))
		var ander := Beurt.ladder(int(B["goed"]), int(mogelijk[(i + wissel) % mogelijk.size()]))
		if ander.size() == 4:
			getallen = ander
	var uit: Array = []
	for g in getallen:
		var getal := int(g)
		uit.append({"id": "n%d" % getal, "icoon": Beurt.ICOON, "tekst": str(getal),
			"kort": str(getal), "titel": str(getal),
			"kies": func(_k, k) -> void: _kies(getal, k)})
	return uit

## One tap on the strip.  Wrong: the animal is disappointed, `🔄 Nog een keer`,
## the strip pauses (`Ui.misser`) — nothing tips, no number, no help; the same
## question stays.  Right: the jar is poured out.
func _kies(getal: int, k) -> void:
	if k == null or k.pauze or S.is_empty() or B.is_empty() or _stap() != "som":
		return
	if not Beurt.keur(B, getal):
		S["missers"] = int(S["missers"]) + 1
		ctx.snd.zacht()
		ctx.ui.misser(k, _gast_id())
		_bewaar()
		_meld()
		return
	ctx.reken_goed()
	# the view stays where it stands now, before the strip goes and the
	# animals start to move
	_plek_vast = _glas_plek()
	k.klaar()
	# the chosen estimate stays readable on the card; the exact number comes
	# later, as a tag on the jar
	k.som(str(getal))
	_klaar()

## Estimated right: the adaptive signal (first try = no misses), one star for
## taking part, the jar tips over and the candies roll into rows, then the
## exact number, then every guest in the receptie gets a candy — and a moment
## later it closes.
func _klaar() -> void:
	S["stap"] = "af"
	ctx.state.tel(int(S["missers"]) == 0, Time.get_ticks_msec() - _t0)
	ctx.data()["beurt_nr"] = int(S["nr"]) + 1
	if int(S["ster"]) == 0:
		S["ster"] = 1
		ctx.taak_klaar(TAAK)
	ctx.snd.ja()
	_bewaar()
	var glas := _glas()
	if glas != null:
		if _plek_vast.is_empty():
			_plek_vast = _glas_plek()
		glas.stort()
	_zet_pot({"vorm": str(B["vorm"]), "om": true})
	ctx.snd.plop(2)
	_meld()
	var wacht := TAG_S if Ui.rust_modus() else SnoeppotGlas.STORT_S + TAG_S
	if not await na(wacht):
		return
	if S.is_empty() or _stap() != "af":
		return
	# only now the exact number: the rows of ten have shown it already
	if Ui.staand() and _glas() != null:
		# the view stands over the jar on the desk: the number goes in the view
		_glas().getal = int(B["echt"])
	else:
		ctx.ui.getal_tag(POT_ID, int(B["echt"]), {"id": TAG_ID, "kamer": KAMER, "y": TAG_HOOG,
			"titel": "snoepjes"})
	await _deel_uit()
	if not _nog_af():
		return
	if not await na(AF_S):
		return
	if S.is_empty() or _stap() != "af":
		return
	ctx.sluit()

func _nog_af() -> bool:
	return actief and not S.is_empty() and _stap() == "af"

## Every guest in the receptie gets a candy: a few bites (`hap1`/`hap2`) and
## a crunch.  A guest strolling about the lobby stops for it; who is on an
## errand (passing through to another room, walking up for a check-in, sent
## somewhere by a game) or asleep is left alone: his errand is not broken.
func _deel_uit() -> void:
	var wie: Array[String] = []
	var nieuw = ctx.state.s.get("nieuweGast", null)
	var nieuw_id := str((nieuw as Dictionary).get("id", "")) if nieuw is Dictionary else ""
	for d in World.dieren(KAMER):
		if d == null or World.slaapt(str(d.id)) or not str(d.reis_doel).is_empty():
			continue
		if d.opdracht != null or not d.route.is_empty() or str(d.id) == nieuw_id:
			continue
		wie.append(str(d.id))
	if wie.is_empty():
		return
	ctx.snd.knabbel()
	for d in World.dieren(KAMER):
		if wie.has(str(d.id)):
			ctx.wereld.spetter(KAMER, d.x, d.z, 4,
				SnoeppotGlas.KLEUREN[absi(hash(str(d.id))) % SnoeppotGlas.KLEUREN.size()], true, 12.0)
	for i in HAPPEN:
		for id in wie:
			ctx.wereld.pose(id, "hap1" if i % 2 == 0 else "hap2", 6)
		if not await na(HAP_S):
			return
	for id in wie:
		var d = World.dier(id)
		if d != null and str(d.staat) == "pose":
			ctx.wereld.mood(id, "blij")

# ------------------------------------------------------------------ tekenen

## The game's own jar where the resting one stood (one piece of loose decor
## on the desk; the card and the number tag aim at it).
func _zet_pot(params: Dictionary) -> void:
	ctx.wereld.decor(KAMER, {"id": POT_ID, "model": MODEL,
		"x": POT_X, "z": POT_Z, "y": POT_Y, "params": params})

## The jar's view, from the moment the card asks until the game closes.  It
## hangs in the FIXED layer, so a name plate steps aside for it.
func _glas_neer() -> void:
	var gestort := _stap() == "af"
	var s := Hits.spot(GLAS_ID)
	if s != null and is_instance_valid(s.knoop) and s.knoop is SnoeppotGlas:
		(s.knoop as SnoeppotGlas).zet(B, gestort)
		return
	var glas := SnoeppotGlas.new()
	glas.meet = _glas_maat
	glas.zet(B, gestort)
	ctx.hotspots.maak({"id": GLAS_ID, "kind": "eigen", "knoop": glas, "kamer": KAMER,
		"x": POT_X, "z": POT_Z, "y": 40.0, "op": "midden",
		"geen_vlak": true, "vast": true, "prio": 20, "volg": _volg_glas()})

func _glas() -> SnoeppotGlas:
	var s := Hits.spot(GLAS_ID)
	if s == null or not is_instance_valid(s.knoop):
		return null
	return s.knoop as SnoeppotGlas

## Every placement: the view stands where `_glas_plek()` says.  `Hits` clamps
## it into the frame after that.
func _volg_glas() -> Callable:
	return func() -> Dictionary:
		if World.px_per_hoogte() <= 0.001 or B.is_empty():
			return {}
		var mid: Vector2 = _glas_plek()["mid"]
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

## Where the view stands and how large, in frame units: {mid, maat, waar}.  It
## never covers the animal of the turn or the jar on the desk, nor the maths
## bar (or the floating card and its strip).  Three places are weighed —
## BESIDE them on the left, the whole free height; ABOVE them, the whole free
## width; or UNDER them, between the animal's paws and the card — and the one
## with the biggest candies wins.  Beside and above it hugs the top-left corner
## of its place; under them it stands in the middle, right below the animal.
func _glas_plek() -> Dictionary:
	if not _plek_vast.is_empty():
		return _plek_vast
	var kader := World.speel_rect().size
	var boven := float(Hits.RAND)
	var onder := kader.y - float(Hits.RAND)
	if Ui.balk_aan():
		onder = kader.y - Ui.balk_kost() - float(Hits.GAT)
	else:
		onder -= _kaart_ruimte()
	var links := float(Hits.RAND)
	var rechts := kader.x - float(Hits.RAND)
	var opzij := rechts        # the right edge of a view beside them
	var erboven := onder       # the bottom edge of a view above them
	var eronder := boven       # the top edge of a view under them
	var staand := Ui.staand()
	# upright only the animal's place counts (it stands still while he sulks or
	# comes walking up): the view shows the jar itself, far larger than the desk
	var mijd: Array = [World.vlak_in_rust(_gast_id(), GAST_STAAND.x, GAST_STAAND.y)] if staand \
		else [World.vlak_van_dier(_gast_id()), _pot_vlak()]
	for vlak in mijd:
		var r: Rect2 = vlak
		if r.size.x <= 0.0:
			continue
		opzij = minf(opzij, r.position.x - float(Hits.GAT) * 2.0)
		erboven = minf(erboven, r.position.y - float(Hits.GAT) * 2.0)
		eronder = maxf(eronder, r.end.y + float(Hits.GAT) * 2.0)
	var verhouding := SnoeppotGlas.verhouding(B)
	var cel := SnoeppotGlas.cellen(B)
	var grens := minf(GLAS_MAX, cel.x * GLAS_CEL)
	var plekken := [
		{"waar": "naast", "w": minf(opzij - links, kader.x * (1.0 if staand else GLAS_DEEL)), "h": onder - boven,
			"top": boven},
		{"waar": "boven", "w": rechts - links, "h": erboven - boven, "top": boven},
		{"waar": "onder", "w": rechts - links, "h": onder - eronder, "top": eronder},
	]
	var beste: Dictionary = plekken[0]
	var ruw := -INF
	for plek in plekken:
		var b := _glas_ruw(float(plek["w"]), float(plek["h"]) / (GLAS_HOOG_DEEL if staand else 1.0),
			verhouding, grens)
		if staand and str(plek["waar"]) == "naast":
			# one band of buttons free under the view, when that hardly makes the
			# candies smaller: there `🔄 Nog een keer` finds its place beside the
			# animal instead of on the cup
			var lager := _glas_ruw(float(plek["w"]), (float(plek["h"]) - float(Hits.RIJ))
				/ GLAS_HOOG_DEEL, verhouding, grens)
			if lager >= b * BAND_VRIJ:
				b = lager
		if b > ruw + 0.5:
			ruw = b
			beste = plek
	var breed := clampf(ruw, GLAS_MIN * minf(1.0, verhouding), GLAS_MAX)
	var maat := Vector2(floorf(breed), floorf(breed / verhouding))
	var x := links + maat.x * 0.5
	if str(beste["waar"]) == "onder" or (staand and str(beste["waar"]) == "boven"):
		x = (links + rechts) * 0.5
	return {"mid": Vector2(x, float(beste["top"]) + maat.y * 0.5), "maat": maat,
		"waar": str(beste["waar"])}

func _pot_vlak() -> Rect2:
	var plek := World.decor_plek(POT_ID, KAMER)
	var params: Dictionary = plek.get("params", {}) if not plek.is_empty() else {}
	return World.vlak_van(MODEL, POT_X, POT_Z, POT_Y, params)

## The width a view of shape `verhouding` gets in a place `w` by `h`, before
## the minimum: the places are weighed on this.  The view's LONGER side is then
## at least GLAS_MIN (`_glas_plek`): a tall jar may be narrower than that, or
## on a low screen it would push the card and its strip off their place.
static func _glas_ruw(w: float, h: float, verhouding: float, grens: float) -> float:
	return minf(minf(w, h * GLAS_HOOG_DEEL * verhouding), grens)

## How tall the floating card with its strip under it is, plus the air between.
func _kaart_ruimte() -> float:
	var h := 0.0
	var k := Hits.spot(KAART_ID)
	if k != null and is_instance_valid(k.knoop) and k.knoop is UiSomkaart:
		h += Ui.kaart_mat(k.knoop as UiSomkaart).y + float(Hits.GAT)
	var st := Hits.spot(STROOK_ID)
	if st != null and is_instance_valid(st.knoop):
		h += (st.knoop as Control).get_combined_minimum_size().y + float(Hits.KLEEF)
	return h

## As large as its place allows, in the shape the jar wants.
func _glas_maat() -> Vector2:
	if B.is_empty():
		return Vector2(GLAS_MIN, GLAS_MIN)
	return _glas_plek()["maat"]

# ------------------------------------------------------------------ probe

## The turn as the tests and the browser tools read it.
func stand() -> Dictionary:
	return S.duplicate(true)

func beurt() -> Dictionary:
	return B.duplicate(true)

## Machine-readable lines for `tools/kiek.js` / `speel.js`, web export only.
func _meld() -> void:
	if not OS.has_feature("web"):
		return
	await get_tree().process_frame
	await get_tree().process_frame
	if not actief or S.is_empty() or B.is_empty():
		return
	print("[probe] snoeppot stap=", _stap(), " band=", int(B["band"]), " N=", int(S["N"]),
		" echt=", int(B["echt"]), " goed=", int(B["goed"]), " keuzes=", str(B["keuzes"]),
		" vorm=", str(B["vorm"]), " missers=", int(S["missers"]), " ster=", int(S["ster"]))
