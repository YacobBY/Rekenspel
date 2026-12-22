extends MiniGame
## De zonnebloem 📏 — de kas (2026-12-15; spec: .fanout/specs/godot/games-g-groei.md;
## shape copied from `feesttafel`).
##
## In the back corner of the kas stands the big pot of sunflowers.  For one
## turn a striped measuring stick stands beside it and the gardener of the turn
## (the animal of the turn) measures the tallest flower:
##   1. The gardener walks to the pot.  The board (`GroeiBord`, `kind: "eigen"`)
##      shows the stick large: groep 4 up to 100 cm with a magnifier round the
##      head, groep 5 up to 2 m with a sign in the soil ("1 m 35 cm").
##   2. Card 1 (`goed: n`): groep 4 "📏 Hoe lang is de zonnebloem?" (47),
##      groep 5 "📏 Hoeveel cm is 1 m 35 cm?" (135).
##   3. Wrong: the strip answers it centrally (`Ui.misser`: the gardener sulks,
##      `🔄 Nog een keer`) and the SAME question stays — nothing moves.
##   4. Right: card 2: groep 4 the earlier mark joins ("eerst 47", "nu 63"),
##      "🌱 Hoeveel cm is hij gegroeid?" (16); groep 5 a second flower with its
##      sign ("48 cm"), "📏 Hoeveel cm is de grote langer?" (87).
##   5. Right: only now the watering can comes (in the world at the foot of the
##      stick, on the board over the head), it pours and the flower grows a
##      little; the star, and a moment later the game closes itself.
##
## Maths first (R1): every tap of the child is an answer — reken 2, spel 0; the
## walking, the watering and the closing come by themselves.  The turn lives in
## `ctx.data()["stand"]`; a missed question comes back unchanged after any exit
## (R2: the turn is rebuilt from its own N, band, day and number, the strip is
## seeded on the turn's day and number).  `beurt_nr` in the save drawer counts
## the finished turns, so a second turn on one day is another one.

const KAMER := "kas"
const Beurt := preload("res://games/groei/beurt.gd")
const Modellen := preload("res://games/groei/modellen.gd")

## The pot of sunflowers in the back corner (decor `zonnebloem`, rooms.gd).
const ANKER := "zonnebloem"
const ZON_X := 6
const ZON_Z := 6
## The stick against the back wall, right of the pot (x 2..9), left of the
## first vegetable bed (x 13..43).
const LAT_X := 11
const LAT_Z := 2
## The gardener stands in front of the bed's left end, right of the pot: in
## sight beside the flower, never in front of it.
const GAST_X := 18.0
const GAST_Z := 18.0
## ... but on an upright phone (`Ui.staand`) out on the floor: the camera puts
## that spot in the lower left corner of the room part (`dichtbij`), and the
## board has everything right of him, over the whole height.
const GAST_STAAND := Vector2(35, 65)

const LAT_ID := "gr_lat"
const KAART_ID := "gr_kaart"
const STROOK_ID := "gr_kaart_keuzes"
const BORD_ID := "gr_bord"
const LEEG_ID := "gr_leeg"
const MODEL_LAT := "groei_lat"

const KAART_HOOG := 10.0
const BORD_HOOG := 20.0
const CEL_MIN := 16.0        ## one unit of the board is at least this many pixels ...
const CEL_MAX := 80.0        ## ... and at most this many

const SOM_S := 0.6           ## a right answer, then the next step
const GIET_EERST := 0.5
const GIET_S := 0.45         ## one splash every GIET_S
const GIET_N := 4
const AF_S := 3.2            ## the end card is readable this long before it closes
const LEEG_S := 1.8
const BLIJF_S := 1.5         ## how often the gardener is looked at

const STAPPEN := ["v1", "v2", "giet", "af"]

var S: Dictionary = {}
var B: Dictionary = {}
var _kaart = null            ## Ui.Kaart
var _kaart_stap := ""
var _t0 := 0
var _bezig := false

# ------------------------------------------------------------- aanmelding

func definitie() -> Dictionary:
	# None of these may touch `self` (architecture.md §6.1).
	var kan := func(s: Dictionary) -> bool:
		for g in s.get("gasten", []):
			if not str(g.get("bed", "")).is_empty():
				return true
		return false
	return {
		"naam": "De zonnebloem",
		"kamer": KAMER,
		# an upright phone: worked out so that GAST_STAAND lands in the lower left
		# corner, the animals 1.6 times as big as in the whole room
		"dichtbij": {"van": Vector2(-10.8, -29.7), "tot": Vector2(71.2, 35.0), "hoog": 50.3},
		"stub": false,
		# the button hangs on the pot of sunflowers itself
		"hotspot": {"obj": ANKER, "icoon": Beurt.ICOON, "label": Beurt.KNOP, "hoog": 30},
		"modellen": Modellen.tabel(),
		"unlock": func(n: int, _band: int) -> bool: return n >= 1,
		"kan": kan,
		"taak": {"id": "groei", "icoon": Beurt.ICOON, "tekst": Beurt.TAAK,
			"kamer": KAMER, "prio": 6},
	}

# ------------------------------------------------------------ start / stop

func start(_c: SpelCtx) -> void:
	for naam in Modellen.tabel():
		if not Art.heeft_model(naam):
			Art.registreer_model(naam, Modellen.tabel()[naam])
	var kies := _kandidaten()
	if kies.is_empty():
		_meld_leeg()
		return
	var d := ctx.data()
	var n: int = ctx.state.n_gasten()
	var band: int = ctx.state.band()
	var dag := int(ctx.state.s["dag"])
	var oud = d.get("stand", null)
	S = _normaliseer((oud as Dictionary).duplicate(true)) if typeof(oud) == TYPE_DICTIONARY else {}
	var g: Dictionary = {}
	if not S.is_empty():
		g = ctx.state.gast_van(str(S.get("gast", "")))
	var wil := ctx.voorkeur(spelers())
	var hervat := not (S.is_empty() or g.is_empty() or int(S["dag"]) != dag
			or int(S["N"]) != n or int(S["band"]) != band or _stap() == "af")
	var weg := ""
	# An open question that had a miss comes back UNCHANGED after any exit (R2):
	# the turn is rebuilt from its own day, N, band and number.  So does a turn
	# whose answers were both right but whose watering was still going on.
	if open_vraag(S) or (not S.is_empty() and _stap() == "giet"):
		hervat = true
		if g.is_empty() and wil.is_empty():
			S["gast"] = _kies_tuinier(kies, dag, n)
	if hervat and not wil.is_empty() and wil != _gast_id():
		# another animal on the game bar takes over the turn as it stands: a
		# right answer already given is not asked again
		weg = _gast_id()
		S["gast"] = wil
	if not hervat:
		var nr := int(d.get("beurt_nr", 0))
		S = _nieuwe_stand(wil if not wil.is_empty() else _kies_tuinier(kies, dag, n), n, band, dag, nr)
	d["stand"] = S
	ctx.speelt(_gast_id())
	B = Beurt.maak(int(S["N"]), int(S["band"]), int(S["dag"]), int(S["nr"]))
	_t0 = Time.get_ticks_msec()
	_kaart = null
	_kaart_stap = ""
	_bezig = false
	_zet_lat()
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
	_kaart_stap = ""
	_bezig = false

func _kandidaten() -> Array:
	var uit: Array = []
	for g in ctx.state.s["gasten"]:
		if not str(g.get("bed", "")).is_empty():
			uit.append(g)
	return uit

## Who may be the gardener when the child chooses on the game bar: everyone
## with a bed.
func spelers() -> Array:
	var uit: Array = []
	for g in _kandidaten():
		uit.append(str(g.get("id", "")))
	return uit

static func _kies_tuinier(kies: Array, dag: int, n: int) -> String:
	return str((kies[(dag + n) % kies.size()] as Dictionary).get("id", ""))

func _meld_leeg() -> void:
	ctx.ui.wolk({"id": LEEG_ID, "kamer": KAMER, "op": "aan",
		"x": float(ZON_X), "z": float(ZON_Z), "hoog": 30.0,
		"icoon": "🛏", "tekst": Beurt.T_LEEG, "prio": 12})
	if not await na(LEEG_S):
		return
	ctx.ui.wolk_weg(LEEG_ID)
	ctx.sluit()

func _nieuwe_stand(gast: String, n: int, band: int, dag: int, nr: int) -> Dictionary:
	return {"gast": gast, "dag": dag, "N": n, "band": band, "nr": nr, "stap": "v1",
		"giet": 0, "pog": 0, "missers": 0, "ster": 0}

static func _normaliseer(st: Dictionary) -> Dictionary:
	for k in ["dag", "N", "band", "nr", "giet", "pog", "missers", "ster"]:
		st[k] = int(st.get(k, 0))
	st["gast"] = str(st.get("gast", ""))
	var stap := str(st.get("stap", "v1"))
	st["stap"] = stap if stap in STAPPEN else "v1"
	return st

## A saved turn whose question is still asked and was already answered wrong:
## it may not be swapped for an easier or a fresh one (R2).
static func open_vraag(st: Dictionary) -> bool:
	return not st.is_empty() and str(st.get("stap", "")) in ["v1", "v2"] \
		and int(st.get("pog", 0)) > 0

func _stap() -> String:
	return str(S.get("stap", ""))

func _gast_id() -> String:
	return str(S.get("gast", ""))

func _bewaar() -> void:
	if ctx != null and not S.is_empty():
		ctx.data()["stand"] = S
		State.bewaar()

# ---------------------------------------------------------------- de tuinier

## Where the gardener stands for the whole turn.
static func gast_plek() -> Vector2:
	return GAST_STAAND if Ui.staand() else Vector2(GAST_X, GAST_Z)

## The gardener first, then the question: the stick stands there at once; the
## card comes the moment the gardener stands beside the pot.
func _begin() -> void:
	if not await ctx.wacht_op(_gast_id(), gast_plek()):
		if actief:
			ctx.sluit.call_deferred()
		return
	if not actief or S.is_empty() or B.is_empty():
		return
	_kaart_neer()
	_teken()
	if _stap() == "giet":
		_giet()                    # a reload in the middle of the watering
	_houd_bij()

## The gardener stays at the pot for the whole turn (a waiting guest starts to
## wander after sixteen seconds, world.md §2.6).
func _houd_bij() -> void:
	var tel := 0
	while actief and not S.is_empty():
		if not await na(BLIJF_S):
			return
		if S.is_empty():
			return
		tel += 1
		var d = World.dier(_gast_id())
		if d == null or d.kamer != KAMER or not (d.route as Array).is_empty():
			continue
		if d.staat in ["sip", "blij", "eet", "slaap", "pose"]:
			continue
		var plek := gast_plek()
		var doel := plek
		if not (d.punten as Array).is_empty():
			doel = d.punten[(d.punten as Array).size() - 1]
		var thuis: bool = absf(d.x - plek.x) + absf(d.z - plek.y) <= 2.0
		if doel.distance_to(plek) > 2.0 or (not thuis and d.staat != "loop") \
				or (thuis and d.staat == "wacht" and tel % 8 == 0):
			ctx.wereld.ga(_gast_id(), plek.x, plek.y, "wacht")

# ------------------------------------------------------------------ de kaart

## The question of this step: {soort, goed, liever, min, max, zin, icoon}.
func vraag() -> Dictionary:
	if B.is_empty():
		return {}
	var i := 0 if _stap() == "v1" else 1
	return (B["vragen"] as Array)[i]

## The answer the question of this step wants.
func goed() -> int:
	var v := vraag()
	return int(v.get("goed", 0)) if _stap() in ["v1", "v2"] else 0

## The card for the step the turn is in, built once per step: a miss changes
## nothing on it, so the strip keeps its pause and its four numbers.
func _kaart_neer() -> void:
	if not actief or S.is_empty() or B.is_empty():
		return
	var stap := _stap()
	if _kaart != null and _kaart_stap == stap:
		return
	if _kaart != null:
		_kaart.weg()
		_kaart = null
	_kaart_stap = stap
	var o := {"id": KAART_ID, "kamer": KAMER, "hoog": KAART_HOOG, "icoon": Beurt.ICOON,
		"dier": _gast_id(), "titel": "de zonnebloem"}
	match stap:
		"v1", "v2":
			var v := vraag()
			o["icoon"] = str(v["icoon"])
			o["regel"] = str(v["zin"])
			o["goed"] = int(v["goed"])
			o["liever"] = v["liever"]
			o["min"] = int(v["min"])
			# `max` on a card is the number of DIGITS of the box; the strip's
			# ceiling is `max_getal`
			o["max_getal"] = int(v["max"])
			o["max"] = str(int(v["max"])).length()
			# the place of the right answer comes from the seed, not from the
			# shape of the named slips
			o["spreid"] = true
			# the strip's seed is the turn's own day and number: an open question
			# keeps its four numbers across a new day
			o["zaad"] = Beurt.kaart_zaad(KAART_ID + stap, int(S["dag"]), int(S["nr"]))
			o["on_ok"] = _antwoord
		"giet":
			o["icoon"] = Beurt.ICOON_WATER
			o["regel"] = Beurt.T_WATER
		_:
			o["icoon"] = Beurt.ICOON_AF
			o["regel"] = Beurt.T_AF
	_kaart = ctx.ui.somkaart(LAT_ID, "", o)
	if _kaart == null:
		return
	if stap == "af":
		_kaart.klaar()
		_kaart.zet(str(int((B["vragen"] as Array)[1]["goed"])))

## One tap on the number strip.  Wrong: the strip has already made the
## gardener sulk (`Ui.misser`); this game only counts it — the same question
## with the same four numbers waits, nothing moves, nothing helps.  Right: a
## tick, `ja`, and the next question (or the watering).
func _antwoord(n, k) -> void:
	if n == null or S.is_empty() or B.is_empty():
		return
	var stap := _stap()
	if stap != "v1" and stap != "v2":
		return
	var juist := goed()
	if int(n) != juist:
		S["pog"] = int(S["pog"]) + 1
		S["missers"] = int(S["missers"]) + 1
		ctx.snd.zacht()
		_bewaar()
		_meld()
		return
	if k != null:
		k.zet(str(juist))
		k.klaar()
	ctx.snd.ja()
	S["pog"] = 0
	S["stap"] = "v2" if stap == "v1" else "giet"
	_bewaar()
	_meld()
	if not await na(SOM_S):
		return
	if S.is_empty():
		return
	_kaart_neer()
	_teken()
	if _stap() == "giet":
		_giet()

# ------------------------------------------------------------ het water geven

## Only after the last right answer: the watering can pours GIET_N times, the
## flower on the board grows a little with every splash.  A reload in the
## middle goes on from the last splash written (`S` IS the save drawer's
## `stand`; the file is written at the start, on `stop()` and at the end).
func _giet() -> void:
	if _bezig:
		return
	_bezig = true
	var eerst := true
	while actief and not S.is_empty() and _stap() == "giet" and int(S["giet"]) < GIET_N:
		if not await na(GIET_EERST if eerst else GIET_S):
			return
		eerst = false
		if S.is_empty() or _stap() != "giet":
			break
		S["giet"] = int(S["giet"]) + 1
		ctx.snd.plop(mini(int(S["giet"]) * 3, 16))
		World.spetter(KAMER, float(ZON_X), float(ZON_Z), 6, Color("#7FC4EA"), true, 24.0)
		_teken()
	_bezig = false
	if not actief or S.is_empty() or _stap() != "giet":
		return
	_klaar()

## The flower has its water: the tick, the adaptive signal once, the star, the
## gardener is delighted, and a moment later it closes itself.
func _klaar() -> void:
	S["stap"] = "af"
	ctx.state.tel(int(S["missers"]) == 0, Time.get_ticks_msec() - _t0)
	ctx.data()["beurt_nr"] = int(S["nr"]) + 1
	if int(S["ster"]) == 0:
		S["ster"] = 1
		ctx.taak_klaar("groei", {"sterren": 1})
	ctx.snd.hoera()
	_bewaar()
	_kaart_neer()
	_teken()
	if World.dier(_gast_id()) != null:
		ctx.wereld.set_mood(_gast_id(), "bouncy")
	if not await na(AF_S):
		return
	if S.is_empty() or _stap() != "af":
		return
	ctx.sluit()

# ------------------------------------------------------------------ tekenen

func _zet_lat() -> void:
	ctx.wereld.decor(KAMER, {"id": LAT_ID, "model": MODEL_LAT,
		"x": float(LAT_X), "z": float(LAT_Z), "params": lat_params()})

## What the stick in the world shows now: the watering can only after the
## right answers (R2).
func lat_params() -> Dictionary:
	return {"gieter": not S.is_empty() and _stap() in ["giet", "af"]}

## What the board shows now.
func bord_params() -> Dictionary:
	if B.is_empty() or S.is_empty():
		return {"band": 4, "lat": Beurt.LAT_KLEIN, "H": 0, "stap": "v1"}
	return {"band": int(B["band"]), "lat": int(B["lat"]), "H": int(B["H"]), "G": int(B["G"]),
		"K": int(B["K"]), "stap": _stap(), "giet": int(S["giet"]), "hoog": _paneel_hoog()}

func _teken() -> void:
	if not actief or ctx == null or S.is_empty() or B.is_empty():
		return
	_zet_lat()
	_groot_bord()
	ctx.wereld.vuil()
	_meld()

func _groot_bord() -> void:
	var p := bord_params()
	var s := Hits.spot(BORD_ID)
	if s != null and is_instance_valid(s.knoop) and s.knoop is GroeiBord:
		(s.knoop as GroeiBord).zet(p)
		return
	var bord := GroeiBord.new()
	bord.meet = func() -> Vector2:
		# the frame turned (a phone upright or on its side): another shape
		if float(bord.p.get("hoog", 0.0)) != _paneel_hoog():
			bord.zet(bord_params())
		return _bord_maat()
	bord.zet(p)
	ctx.hotspots.maak({"id": BORD_ID, "kind": "eigen", "knoop": bord, "kamer": KAMER,
		"x": float(ZON_X), "z": float(ZON_Z), "y": BORD_HOOG, "op": "midden",
		"geen_vlak": true, "vast": true, "prio": 20, "volg": _volg_bord()})

func _volg_bord() -> Callable:
	return func() -> Dictionary:
		var vak := _bord_regio()
		var maat := _bord_maat()
		if vak.size.x <= 0.0 or maat.x <= 0.0:
			return {}
		if Ui.staand():
			return _punt_op(Vector2(vak.end.x - maat.x * 0.5, vak.end.y - maat.y * 0.5))
		var bij: Vector2 = World.mik_punt(float(ZON_X), float(ZON_Z), BORD_HOOG)
		var x := clampf(bij.x, vak.position.x + maat.x * 0.5,
			maxf(vak.position.x + maat.x * 0.5, vak.end.x - maat.x * 0.5))
		var y := clampf(bij.y, vak.position.y + maat.y * 0.5,
			maxf(vak.position.y + maat.y * 0.5, vak.end.y - maat.y * 0.5))
		return _punt_op(Vector2(x, y))

## The world point that `World.mik_punt` puts on the screen point `doel` (the
## projection is affine; as `hekjes` places its plan).
func _punt_op(doel: Vector2) -> Dictionary:
	var z := 40.0
	var o: Vector2 = World.mik_punt(0.0, z, 0.0)
	var ax: Vector2 = World.mik_punt(1.0, z, 0.0) - o
	var ay: Vector2 = World.mik_punt(0.0, z, 1.0) - o
	if absf(ax.x) < 0.0001 or absf(ay.y) < 0.0001:
		return {}
	var x := (doel.x - o.x) / ax.x
	var y := (doel.y - o.y - x * ax.y) / ay.y
	return {"x": x, "z": z, "y": y, "kamer": KAMER}

func _bord_vrij() -> Rect2:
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
	var k := Hits.spot(KAART_ID)
	if k != null and is_instance_valid(k.knoop) and k.knoop is UiSomkaart:
		h += Ui.kaart_mat(k.knoop as UiSomkaart).y + float(Hits.GAT)
	var st := Hits.spot(STROOK_ID)
	if st != null and is_instance_valid(st.knoop):
		h += (st.knoop as Control).get_combined_minimum_size().y + float(Hits.KLEEF)
	return h

## The part of the free frame the board goes in: right of the gardener, left
## of him, over him or under him — whichever gives the largest board.
func _bord_regio() -> Rect2:
	var vrij := _bord_vrij()
	if Ui.staand():
		return _regio_staand(vrij)
	var dier := World.vlak_van_dier(_gast_id())
	if dier.size.x <= 0.0 or not vrij.intersects(dier):
		return vrij
	dier = dier.grow_individual(0.0, 28.0, 0.0, 0.0)
	var gat := float(Hits.GAT)
	var kandidaten: Array[Rect2] = [
		Rect2(Vector2(dier.end.x + gat, vrij.position.y),
			Vector2(vrij.end.x - dier.end.x - gat, vrij.size.y)),
		Rect2(vrij.position, Vector2(dier.position.x - gat - vrij.position.x, vrij.size.y)),
		Rect2(vrij.position, Vector2(vrij.size.x, dier.position.y - gat - vrij.position.y)),
		Rect2(Vector2(vrij.position.x, dier.end.y + gat),
			Vector2(vrij.size.x, vrij.end.y - dier.end.y - gat)),
	]
	var c := GroeiBord.cellen(bord_params())
	var beste := Rect2()
	var beste_cel := -1.0
	for r in kandidaten:
		if r.size.x <= 0.0 or r.size.y <= 0.0:
			continue
		var cel := minf(r.size.x / c.x, r.size.y / c.y)
		if cel > beste_cel + 0.5:
			beste = r
			beste_cel = cel
	return beste if beste_cel > 0.0 else vrij

## An upright phone: everything right of the gardener.  Measured on his box AT
## HIS PLACE standing still, so a sulk or a hop does not make the board jump;
## its foot stands level with his feet.
func _regio_staand(vrij: Rect2) -> Rect2:
	var plek := gast_plek()
	var dier := World.vlak_in_rust(_gast_id(), plek.x, plek.y)
	var links := maxf(vrij.position.x, dier.end.x + 2.0 * float(Hits.GAT))
	return Rect2(Vector2(links, vrij.position.y), Vector2(maxf(0.0, vrij.end.x - links),
		minf(vrij.size.y, dier.end.y + 2.0 * float(Hits.GAT) - vrij.position.y)))

## The height (in u) of the panel on an upright phone: the board is as wide as
## its place, and the stick takes the height there is.  0 = not upright.
func _paneel_hoog() -> float:
	if not Ui.staand():
		return 0.0
	var vak := _bord_regio()
	var u := floorf(vak.size.x / (GroeiBord.STAAND_W + 2.0 * GroeiBord.STAAND_PAD))
	return clampf(vak.size.y / maxf(1.0, u) - 2.0 * GroeiBord.STAAND_PAD,
		GroeiBord.STAAND_HOOG_MIN, GroeiBord.STAAND_HOOG_MAX)

func _bord_maat() -> Vector2:
	var p := bord_params()
	var c := GroeiBord.cellen(p)
	var vak := _bord_regio()
	if Ui.staand():
		return GroeiBord.maat_bij(floorf(minf(vak.size.x / c.x, vak.size.y / c.y) + 0.001), p)
	var cel := minf(vak.size.x * 0.96 / c.x, vak.size.y * 0.96 / c.y)
	cel = clampf(cel, CEL_MIN, CEL_MAX)
	return GroeiBord.maat_bij(floorf(cel), p)

# ------------------------------------------------------------------ probe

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
	print("[probe] groei stap=", _stap(), " band=", int(S["band"]), " N=", int(S["N"]),
		" H=", int(B["H"]), " G=", int(B["G"]), " K=", int(B["K"]),
		" goed=", goed(), " giet=", int(S["giet"]),
		" missers=", int(S["missers"]), " ster=", int(S["ster"]), " gast=", _gast_id())
	var st := Hits.spot(STROOK_ID)
	if st == null or not is_instance_valid(st.knoop) or not st.knoop.visible:
		return
	var rij := (st.knoop as Control).get_node_or_null("Rij")
	if rij != null:
		var namen: Array[String] = []
		for k in rij.get_children():
			namen.append(str(k.name).trim_prefix("Kn"))
		print("[probe] groei keuzes=", ",".join(namen))
