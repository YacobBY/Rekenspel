extends MiniGame
## eendjes — "Eendjes vissen" 🦆, a game of the zwembad (golf3, 2026-12-11;
## spec `.fanout/specs/godot/games-g-eendjes.md`): ADDING THREE OR FOUR
## NUMBERS WITH HANDY PAIRS.
##
## The animal of the turn walks to the edge of the pool; three or four rubber
## ducks float in the water.  One by one he fishes them out — by himself, no
## tap — and each lands on the deck with its number above it.  Then the card:
## `🦆 Hoeveel punten zijn het samen?` with the sum line in fishing order
## (`13 + 17 + 34 =`) and a strip of four (`goed: T`).  Groep 5: one duck is
## GOLDEN and counts double — first `✨ Gouden eend telt dubbel: hoeveel?`
## (`2 × 23 =`), then the total with the double in it.  Right: the prize shelf
## gives a prize (higher total, nicer prize), one star for taking part, and a
## moment later the game closes.  Wrong: the central miss of the strip (the
## animal sulks, `🔄 Nog een keer`, the strip pauses) and NOTHING else — no
## duck moves, no prize; the same card with the same four numbers.
##
## R1: groep 3/4 one maths tap, groep 5 two; no other tap (walking, fishing,
## the prize and closing run by themselves).  R2: the turn lives in
## `ctx.data()["stand"]` with its own N/band/day and its number of the day, and
## the ducks and cards are rebuilt with `Beurt.maak(N, band, dag, nr)` (a second
## turn on one day is another sum; an open question stays the same).

const KAMER := "zwembad"
const Beurt := preload("res://games/eendjes/beurt.gd")

const M_EEND := "eendjes_eend"
const M_PLANK := "eendjes_plank"
const RUST_PLANK := "rust_ee_plank"
const PLANK_ID := "ee_plank"
const KAART_DUBBEL := "ee_dubbel"
const KAART_SAMEN := "ee_samen"
const LEEG_ID := "ee_leeg"
const PRIJS_ID := "ee_prijs"
const TAAK := "eendjes"

## The prize shelf on the lawn behind the deck (claimed in plekken.md:
## x 62..78, z 66..76); the animal of the turn at the left of the pool's edge,
## the ducks to his right — in the water first, on the deck once fished.
const PLANK_X := 112.0
const PLANK_Z := 82.0
const GAST_X := 36.0
const GAST_Z := 53.0
## An upright phone: in front of the row, on the lawn.  At the pool's edge the
## ranja seller stands before him, and there that is most of what one sees.
const GAST_STAAND := Vector2(50.0, 74.0)
const EEND_X := [50.0, 64.0, 78.0, 92.0]
const WATER_Z := [30.0, 36.0, 28.0, 34.0]
const KANT_Z := 49.0
const KNOP_HOOG := 16
const KAART_HOOG := 16.0
const TAG_HOOG := 9.0
const VIS_S := 0.7           ## one duck fished
const PRIJS_S := 2.4         ## the prize is to be looked at this long
const LEEG_S := 1.8
const BLIJF_S := 1.0
## The payoff (2026-12-17, "levendig"): while the prize comes off the shelf the
## fished ducks on the deck hop one after the other, in the order of the sum,
## each with a plop a little higher than the one before and a sparkle — the
## ducks add themselves up once more (13 + 17 + 34).  Inside PRIJS_S: the game
## closes when it always did.  Decoration only: with `World.levendig()` off
## nothing of it happens.
const FEEST_EERST := 0.35
const FEEST_HUP := [[0.07, 5.0], [0.07, 10.0], [0.07, 9.0], [0.07, 4.0], [0.06, 0.0]]

var S: Dictionary = {}
var B: Dictionary = {}
var _kaart = null
var _t0 := 0
var _feest_n := 0            ## ducks that hopped in this turn's payoff (test hook)

# ------------------------------------------------------------- aanmelding

func definitie() -> Dictionary:
	return {
		"naam": "Eendjes vissen",
		"kamer": KAMER,
		"stub": false,
		"hotspot": {"obj": RUST_PLANK, "icoon": Beurt.ICOON, "label": Beurt.T_KNOP,
			"hoog": KNOP_HOOG, "rust": RUST_PLANK},
		"modellen": {M_PLANK: Callable(EendjesModellen, "plank"),
			M_EEND: Callable(EendjesModellen, "eend")},
		"rust": [{"id": RUST_PLANK, "model": M_PLANK, "x": PLANK_X, "z": PLANK_Z}],
		"unlock": func(n: int, _band: int) -> bool: return n >= 1,
		"taak": {"id": TAAK, "icoon": Beurt.ICOON, "tekst": Beurt.T_TAAK, "kamer": KAMER,
			"prio": 6},
		# an upright phone stands closer to the ducks (`World.zet_dichtbij`)
		"dichtbij": {"van": Vector2(48, 33), "tot": Vector2(98, 83), "hoog": 14},
	}

# ------------------------------------------------------------ start / stop

func start(_c: SpelCtx) -> void:
	if not Art.heeft_model(M_PLANK):
		Art.registreer_model(M_PLANK, Callable(EendjesModellen, "plank"))
	if not Art.heeft_model(M_EEND):
		Art.registreer_model(M_EEND, Callable(EendjesModellen, "eend"))
	ctx.wereld.decor(KAMER, {"id": PLANK_ID, "model": M_PLANK, "x": PLANK_X, "z": PLANK_Z})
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
	var wil := ctx.voorkeur(spelers())
	var hervat := not (S.is_empty() or g.is_empty() or int(S["dag"]) != dag
			or int(S["N"]) != n or int(S["band"]) != band or _stap() == "af")
	var weg := ""
	# An open question that had a miss comes back UNCHANGED (R2): the ducks are
	# seeded on the turn's own N, band and day.  The picked animal may take
	# over; the question stays.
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
	_eenden_neer()
	State.bewaar()
	_begin()
	if not weg.is_empty() and weg != _gast_id():
		ctx.laat_gaan(weg)

func stop() -> void:
	if ctx != null:
		if not S.is_empty():
			ctx.data()["stand"] = S
			State.bewaar()
		World.decor_wis_eigenaar(ctx.id)
	S = {}
	B = {}
	_kaart = null

func _kandidaten() -> Array:
	var uit: Array = []
	for g in ctx.state.s["gasten"]:
		if not str(g.get("bed", "")).is_empty():
			uit.append(g)
	return uit

func spelers() -> Array:
	var uit: Array = []
	for g in _kandidaten():
		uit.append(str(g.get("id", "")))
	return uit

func _meld_leeg() -> void:
	ctx.ui.wolk({"id": LEEG_ID, "kamer": KAMER, "op": "aan",
		"x": PLANK_X, "z": PLANK_Z, "hoog": 18.0,
		"icoon": "🛏", "tekst": Beurt.T_LEEG, "prio": 12})
	if not await na(LEEG_S):
		return
	ctx.ui.wolk_weg(LEEG_ID)
	ctx.sluit()

func _nieuwe_stand(g: Dictionary, n: int, band: int, dag: int, nr: int) -> Dictionary:
	return {"gast": str(g.get("id", "")), "dag": dag, "N": n, "band": band, "nr": nr,
		"stap": "vis", "missers": 0, "ster": 0}

static func _normaliseer(st: Dictionary) -> Dictionary:
	for k in ["dag", "N", "band", "nr", "missers", "ster"]:
		st[k] = int(st.get(k, 0))
	st["gast"] = str(st.get("gast", ""))
	var stap := str(st.get("stap", "vis"))
	st["stap"] = stap if stap in ["vis", "dubbel", "samen", "af"] else "vis"
	return st

static func _beurt_uit(st: Dictionary) -> Dictionary:
	return Beurt.maak(int(st.get("N", 1)), int(st.get("band", 4)), int(st.get("dag", 0)),
		int(st.get("nr", 0)))

## A saved turn whose question is asked and was already answered wrong at
## least once: it may not be swapped for an easier or a fresh one (R2).
static func open_vraag(st: Dictionary) -> bool:
	return not st.is_empty() and str(st.get("stap", "")) in ["dubbel", "samen"] \
		and int(st.get("missers", 0)) > 0

func _stap() -> String:
	return str(S.get("stap", ""))

func _gast_id() -> String:
	return str(S.get("gast", ""))

func _bewaar() -> void:
	if ctx != null and not S.is_empty():
		ctx.data()["stand"] = S
		State.bewaar()

# ------------------------------------------------------------------ de beurt

static func gast_plek() -> Vector2:
	return GAST_STAAND if Ui.staand() else Vector2(GAST_X, GAST_Z)

func _begin() -> void:
	if not await ctx.wacht_op(_gast_id(), gast_plek()):
		if actief:
			ctx.sluit.call_deferred()
		return
	if not actief or S.is_empty() or B.is_empty():
		return
	_t0 = Time.get_ticks_msec()
	if _stap() == "vis":
		if not await _vis():
			return
		S["stap"] = "dubbel" if int(B["goud"]) >= 0 else "samen"
		_bewaar()
	_toon_kaart()
	_houd_bij_de_rand()

## While a card asks, the animal stays at his end of the row.  Fishing (`_vis`)
## ends in a pose that runs out, and then he wandered off, over the ducks: on an
## upright phone, where he is a third of the row wide, he covered a number of
## the sum.  Only there (a tablet keeps what it did).
func _houd_bij_de_rand() -> void:
	while actief and not S.is_empty() and _stap() in ["dubbel", "samen"]:
		var d = World.dier(_gast_id())
		if Ui.staand() and d != null and d.kamer == KAMER \
				and not str(d.staat) in ["sip", "blij", "eet", "slaap", "pose"]:
			var plek := gast_plek()
			if absf(d.x - plek.x) + absf(d.z - plek.y) > 2.0:
				if d.route.is_empty():
					ctx.wereld.ga(_gast_id(), plek.x, plek.y, "wacht")
			elif str(d.staat) != "loop":
				ctx.wereld.blijf(_gast_id(), "wacht")
		if not await na(BLIJF_S):
			return

## The animal fishes the ducks one by one: each hops onto the deck and shows
## its number.  By itself, no tap (R1).
func _vis() -> bool:
	var eendjes: Array = B["eendjes"]
	for i in eendjes.size():
		if not actief or S.is_empty():
			return false
		ctx.wereld.pose(_gast_id(), "kijk", 6)
		_eend(i, true)
		ctx.snd.plop(i)
		ctx.wereld.spetter(KAMER, float(EEND_X[i]), float(WATER_Z[i]), 5, Color("#BFE6F7"), true, 4.0)
		if not await na(0.05 if Ui.rust_modus() else VIS_S):
			return false
	return actief and not S.is_empty()

## Every duck where the turn has it: in the water before the fishing, on the
## deck with its number after.
func _eenden_neer() -> void:
	var op_kant := _stap() != "vis"
	for i in (B["eendjes"] as Array).size():
		_eend(i, op_kant)

func _eend(i: int, op_kant: bool, hoog := 0.0) -> void:
	var e: Dictionary = (B["eendjes"] as Array)[i]
	var goud := bool(e.get("goud", false))
	var id := "ee_eend_%d" % i
	var o := {"id": id, "model": M_EEND, "params": {"goud": goud},
		"x": float(EEND_X[i]), "z": KANT_Z if op_kant else float(WATER_Z[i])}
	if hoog > 0.0:
		o["hoog"] = hoog         # the payoff's hop (`_feest`)
	ctx.wereld.decor(KAMER, o)
	if not op_kant:
		ctx.ui.getal_tag(id, null, {"id": "ee_tal_%d" % i})
		return
	# an upright phone: hanging the same number up again at every hop of the
	# payoff flashed it in the corner of the picture for a frame
	if Ui.staand() and _stap() == "af" and Hits.spot("ee_tal_%d" % i) != null:
		return
	var waarde := int(e["getal"])
	if goud and _stap() in ["samen", "af"]:
		waarde *= 2
	ctx.ui.getal_tag(id, waarde, {"id": "ee_tal_%d" % i, "kamer": KAMER, "y": TAG_HOOG,
		"titel": "eendje"})

## The payoff (see FEEST_EERST).  Every duck is the game's own decor (`_eend`
## places it again at its height), so `stop()` takes it away with the rest.
func _feest() -> void:
	if not World.levendig():
		return
	if not await na(FEEST_EERST):
		return
	var n := (B.get("eendjes", []) as Array).size()
	for i in n:
		if not actief or S.is_empty() or _stap() != "af":
			return
		_feest_n += 1
		ctx.snd.plop(mini(4 + i * 3, 16))
		World.sfeer.fonkel(float(EEND_X[i]), KANT_Z, 14.0)
		for stap in FEEST_HUP:
			_eend(i, true, float(stap[1]))
			ctx.wereld.vuil()
			if not await na(float(stap[0])):
				return
			if not actief or S.is_empty() or _stap() != "af":
				return

func feest_n() -> int:
	return _feest_n

func _kaart_def() -> Dictionary:
	var kaarten: Array = B["kaarten"]
	return kaarten[0] if _stap() == "dubbel" else kaarten[kaarten.size() - 1]

## The card of this step, built once: a miss changes nothing on it.
func _toon_kaart() -> void:
	if not actief or S.is_empty() or B.is_empty() or _kaart != null:
		return
	if not _stap() in ["dubbel", "samen"]:
		return
	var k := _kaart_def()
	var id := KAART_DUBBEL if _stap() == "dubbel" else KAART_SAMEN
	var plafond := int(k["max"])
	_kaart = ctx.ui.somkaart(PLANK_ID, str(k["som"]), {
		"id": id, "kamer": KAMER, "hoog": KAART_HOOG, "icoon": str(k["icoon"]),
		"regel": str(k["tekst"]), "goed": int(k["goed"]), "liever": k["liever"],
		"min": int(k["min"]), "max": 3 if plafond >= 100 else 2, "max_getal": plafond,
		# the place of the right answer comes from the seed, not from the
		# shape of the slips (blind check 2026-12-11)
		"spreid": true,
		"dier": _gast_id(), "titel": Beurt.T_TITEL,
		# the strip's seed is the turn's own day and number: an open question
		# keeps its four numbers across a new day
		"zaad": (hash(id) % 100003) + int(S["dag"]) * 17 + int(S["nr"]) * 29,
		"on_ok": _antwoord,
	})
	_meld()

## One tap on the number strip.  Wrong: the card already made the animal sulk
## (`Ui.misser`); the game only counts the miss.  Right: on to the next card,
## or the prize.
func _antwoord(n, k) -> void:
	if n == null or S.is_empty() or B.is_empty() or not _stap() in ["dubbel", "samen"]:
		return
	var def := _kaart_def()
	if int(n) != int(def["goed"]):
		S["missers"] = int(S["missers"]) + 1
		ctx.snd.zacht()
		_bewaar()
		_meld()
		return
	if k != null:
		k.klaar()
		k.zet(str(int(def["goed"])))
	if _stap() == "dubbel":
		S["stap"] = "samen"
		_bewaar()
		ctx.snd.ja()
		var g := int(B["goud"])
		_eend(g, true)
		ctx.wereld.spetter(KAMER, float(EEND_X[g]), KANT_Z, 6, Color("#FFE68A"), true, 8.0)
		_kaart = null
		if not await na(0.05 if Ui.rust_modus() else 0.8):
			return
		if not actief or S.is_empty() or _stap() != "samen":
			return
		# the done card goes, so the next one docks in the maths bar
		if k != null and is_instance_valid(k):
			k.weg()
		_toon_kaart()
		return
	_klaar()

## Added up right: the adaptive signal, one star for taking part, then the
## prize from the shelf — and a moment later it closes.
func _klaar() -> void:
	S["stap"] = "af"
	ctx.state.tel(int(S["missers"]) == 0, Time.get_ticks_msec() - _t0)
	ctx.data()["beurt_nr"] = int(S["nr"]) + 1
	if int(S["ster"]) == 0:
		S["ster"] = 1
		ctx.taak_klaar(TAAK)
	ctx.snd.ja()
	_bewaar()
	_meld()
	var p: Dictionary = B["prijs"]
	ctx.snd.hoera()
	var bij := gast_plek()
	# the prize comes off the shelf: it sparkles where the prizes stand
	ctx.wereld.spetter(KAMER, PLANK_X, PLANK_Z, 8, Color("#FFD84A"), true, 12.0)
	ctx.ui.wolk({"id": PRIJS_ID, "kamer": KAMER, "op": "aan",
		"x": bij.x, "z": bij.y, "hoog": 22.0,
		"icoon": str(p["icoon"]), "tekst": str(p["tekst"]), "prio": 12})
	ctx.wereld.spetter(KAMER, bij.x, bij.y, 10, Color("#FFD84A"), true, 18.0)
	ctx.wereld.mood(_gast_id(), "blij")
	_feest()
	if not await na(PRIJS_S):
		return
	if S.is_empty() or _stap() != "af":
		return
	ctx.ui.wolk_weg(PRIJS_ID)
	ctx.sluit()

# ------------------------------------------------------------------ probe

func stand() -> Dictionary:
	return S.duplicate(true)

func beurt() -> Dictionary:
	return B.duplicate(true)

func _meld() -> void:
	if not OS.has_feature("web"):
		return
	await get_tree().process_frame
	await get_tree().process_frame
	if not actief or S.is_empty() or B.is_empty():
		return
	# the four numbers on the open strip, left to right (for tools/speel.js:
	# `ee_samen_keuzes#k/4`)
	var strook: Array = []
	if _kaart != null and is_instance_valid(_kaart) and _kaart.has_meta("getallen"):
		strook = _kaart.get_meta("getallen")
	print("[probe] eendjes stap=", _stap(), " band=", int(B["band"]), " N=", int(S["N"]),
		" som=", str(B["som"]), " totaal=", int(B["totaal"]), " goud=", int(B["goud"]),
		" strook=", str(strook), " missers=", int(S["missers"]), " ster=", int(S["ster"]))
