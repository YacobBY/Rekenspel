extends MiniGame
## De knikkerverzameling 💎 — kamer 1 (2026-12-15; spec:
## .fanout/specs/godot/games-g-knikkers.md; shape copied from `groei`).
##
## In the front-left corner of kamer 1, beside the toy blocks, a guest keeps a
## marble collection on a small rug.  For one turn the collector (the animal of
## the turn) counts it:
##   1. The collector walks to the rug.  The board (`KnikkersBord`, `kind:
##      "eigen"`) shows the collection large: loose marbles in a dish, tubes of
##      10 ("10" on the label) and in groep 5 boxes of 100 ("100").
##   2. Card 1 (`goed: n`): "💎 Hoeveel knikkers zijn het?" — 67, 52 (4 tubes and
##      12 loose), 348, 306 (no tubes: the classic nought).
##   3. Wrong: the strip answers it centrally (`Ui.misser`: the collector sulks,
##      `🔄 Nog een keer`) and the SAME question stays — nothing moves.
##   4. Right: card 2, across the ten / the hundred: groep 4 a friend brings
##      tubes and loose ones (67 + 25) or the collector gives some away (67 − 9);
##      groep 5 a tube or a box comes in or goes out (395 + 10, 306 − 10,
##      348 + 100, 348 − 100).
##   5. Right: only now a new golden box comes (in the world beside the rug, on
##      the board on the right) and the collection rolls into it; the star, and
##      a moment later the game closes itself.
##
## Maths first (R1): every tap of the child is an answer — reken 2, spel 0; the
## walking, the rolling and the closing come by themselves.  The turn lives in
## `ctx.data()["stand"]`; a missed question comes back unchanged after any exit
## (R2: the turn is rebuilt from its own N, band, day and number, the strip is
## seeded on the turn's day and number).  `beurt_nr` counts the finished turns.

const KAMER := "kamer1"
const Beurt := preload("res://games/knikkers/beurt.gd")
const Modellen := preload("res://games/knikkers/modellen.gd")

## The toy blocks in the front-left corner of kamer 1 (decor `blokken`, rooms.gd).
const ANKER := "blokken"
## 12 voxels further right than until 2026-12-29 (x 14, 28, 46): in the room's
## core, so a narrow screen shows them while the child walks.
const BLOK_X := 26
const BLOK_Z := 100
## The rug with the collection, right of the blocks (x 33..49, z 97..107):
## clear of bed2 (x 13..47, z 67..84) and of the fourth bed place (x 67..101).
const KLEED_X := 40
const KLEED_Z := 102
## The collector stands right of the rug, never in front of it.
const GAST_X := 58.0
const GAST_Z := 101.0
## On an upright phone (`Ui.staand`, 2026-12-22) the blocks, the rug and the
## collector stand bottom left on the glass (`definitie().dichtbij`): the board
## has the whole height beside them, or the whole width over them.

const KLEED_ID := "kn_kleed"
const KAART_ID := "kn_kaart"
const STROOK_ID := "kn_kaart_keuzes"
const BORD_ID := "kn_bord"
const LEEG_ID := "kn_leeg"
const MODEL := "knikkers_verzameling"

const KAART_HOOG := 10.0
const BORD_HOOG := 16.0
const CEL_MIN := 16.0        ## one unit of the board is at least this many pixels ...
const CEL_MAX := 80.0        ## ... and at most this many
const CEL_STAAND := 25.0     ## upright: under this the marbles get too small to count

const SOM_S := 0.6           ## a right answer, then the next step
const ROL_EERST := 0.5
const ROL_S := 0.35          ## one step of the rolling every ROL_S
const ROL_N := KnikkersBord.ROL_N
const AF_S := 3.2            ## the end card is readable this long before it closes
const LEEG_S := 1.8
const BLIJF_S := 1.5         ## how often the collector is looked at

const STAPPEN := ["v1", "v2", "rol", "af"]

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
		"naam": "De knikkerverzameling",
		"kamer": KAMER,
		"stub": false,
		# the button hangs on the toy blocks in the corner
		"hotspot": {"obj": ANKER, "icoon": Beurt.ICOON, "label": Beurt.KNOP, "hoog": 18},
		"modellen": Modellen.tabel(),
		# an upright phone: the blocks, the rug and the collector bottom left
		"dichtbij": {"van": Vector2(-2, -13), "tot": Vector2(84, 86), "hoog": 66},
		"unlock": func(n: int, _band: int) -> bool: return n >= 1,
		"kan": kan,
		"taak": {"id": "knikkers", "icoon": Beurt.ICOON, "tekst": Beurt.TAAK,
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
	# whose answers were both right but whose marbles were still rolling.
	if open_vraag(S) or (not S.is_empty() and _stap() == "rol"):
		hervat = true
		if g.is_empty() and wil.is_empty():
			S["gast"] = _kies_verzamelaar(kies, dag, n)
	if hervat and not wil.is_empty() and wil != _gast_id():
		# another animal on the game bar takes over the turn as it stands: a
		# right answer already given is not asked again
		weg = _gast_id()
		S["gast"] = wil
	if not hervat:
		var nr := int(d.get("beurt_nr", 0))
		S = _nieuwe_stand(wil if not wil.is_empty() else _kies_verzamelaar(kies, dag, n), n, band, dag, nr)
	d["stand"] = S
	ctx.speelt(_gast_id())
	B = Beurt.maak(int(S["N"]), int(S["band"]), int(S["dag"]), int(S["nr"]))
	_t0 = Time.get_ticks_msec()
	_kaart = null
	_kaart_stap = ""
	_bezig = false
	_zet_kleed()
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

## Who may be the collector when the child chooses on the game bar: everyone
## with a bed.
func spelers() -> Array:
	var uit: Array = []
	for g in _kandidaten():
		uit.append(str(g.get("id", "")))
	return uit

static func _kies_verzamelaar(kies: Array, dag: int, n: int) -> String:
	return str((kies[(dag + n) % kies.size()] as Dictionary).get("id", ""))

func _meld_leeg() -> void:
	ctx.ui.wolk({"id": LEEG_ID, "kamer": KAMER, "op": "aan",
		"x": float(KLEED_X), "z": float(KLEED_Z), "hoog": 20.0,
		"icoon": "🛏", "tekst": Beurt.T_LEEG, "prio": 12})
	if not await na(LEEG_S):
		return
	ctx.ui.wolk_weg(LEEG_ID)
	ctx.sluit()

func _nieuwe_stand(gast: String, n: int, band: int, dag: int, nr: int) -> Dictionary:
	return {"gast": gast, "dag": dag, "N": n, "band": band, "nr": nr, "stap": "v1",
		"rol": 0, "pog": 0, "missers": 0, "ster": 0}

static func _normaliseer(st: Dictionary) -> Dictionary:
	for k in ["dag", "N", "band", "nr", "rol", "pog", "missers", "ster"]:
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

# ------------------------------------------------------------ de verzamelaar

## The collector first, then the question: the rug stands there at once; the
## card comes the moment the collector stands beside it.
func _begin() -> void:
	if not await ctx.wacht_op(_gast_id(), Vector2(GAST_X, GAST_Z)):
		if actief:
			ctx.sluit.call_deferred()
		return
	if not actief or S.is_empty() or B.is_empty():
		return
	_kaart_neer()
	_teken()
	if _stap() == "rol":
		_rol()                     # a reload in the middle of the rolling
	_houd_bij()

## The collector stays at the rug for the whole turn (a waiting guest starts to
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
		var plek := Vector2(GAST_X, GAST_Z)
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
		"dier": _gast_id(), "titel": "de knikkers"}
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
		"rol":
			o["icoon"] = Beurt.ICOON_ROL
			o["regel"] = Beurt.T_ROL
		_:
			o["icoon"] = Beurt.ICOON_AF
			o["regel"] = Beurt.T_AF
	_kaart = ctx.ui.somkaart(KLEED_ID, "", o)
	if _kaart == null:
		return
	if stap == "af":
		_kaart.klaar()
		_kaart.zet(str(int((B["vragen"] as Array)[1]["goed"])))

## One tap on the number strip.  Wrong: the strip has already made the
## collector sulk (`Ui.misser`); this game only counts it — the same question
## with the same four numbers waits, nothing moves, nothing helps.  Right: a
## tick, `ja`, and the next question (or the rolling).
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
	S["stap"] = "v2" if stap == "v1" else "rol"
	_bewaar()
	_meld()
	if not await na(SOM_S):
		return
	if S.is_empty():
		return
	_kaart_neer()
	_teken()
	if _stap() == "rol":
		_rol()

# ------------------------------------------------------------ de nieuwe doos

## Only after the last right answer: the new box stands beside the rug and the
## collection rolls into it in ROL_N steps (a soft `plop` and a few sparkles
## each).  A reload in the middle goes on from the last step written (`S` IS
## the save drawer's `stand`; the file is written at the start, on `stop()`
## and at the end).
func _rol() -> void:
	if _bezig:
		return
	_bezig = true
	var eerst := true
	while actief and not S.is_empty() and _stap() == "rol" and int(S["rol"]) < ROL_N:
		if not await na(ROL_EERST if eerst else ROL_S):
			return
		eerst = false
		if S.is_empty() or _stap() != "rol":
			break
		S["rol"] = int(S["rol"]) + 1
		ctx.snd.plop(mini(int(S["rol"]) * 3, 16))
		World.spetter(KAMER, float(KLEED_X + 6), float(KLEED_Z + 3), 4, Color("#F2C14E"), true, 6.0)
		_teken()
	_bezig = false
	if not actief or S.is_empty() or _stap() != "rol":
		return
	_klaar()

## Everything is in the new box: the tick, the adaptive signal once, the star,
## the collector is delighted, and a moment later it closes itself.
func _klaar() -> void:
	S["stap"] = "af"
	ctx.state.tel(int(S["missers"]) == 0, Time.get_ticks_msec() - _t0)
	ctx.data()["beurt_nr"] = int(S["nr"]) + 1
	if int(S["ster"]) == 0:
		S["ster"] = 1
		ctx.taak_klaar("knikkers", {"sterren": 1})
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

func _zet_kleed() -> void:
	ctx.wereld.decor(KAMER, {"id": KLEED_ID, "model": MODEL,
		"x": float(KLEED_X), "z": float(KLEED_Z), "params": kleed_params()})

## What the rug in the world shows now: the new box only after the right
## answers (R2).
func kleed_params() -> Dictionary:
	return {"nieuw": not S.is_empty() and _stap() in ["rol", "af"]}

## What the board shows now.
func bord_params() -> Dictionary:
	if B.is_empty() or S.is_empty():
		return {"band": 4, "kokers": 1, "los": 1, "totaal": 11, "stap": "v1"}
	var p := {"stap": _stap(), "rol": int(S["rol"]), "soort": str(B["soort"])}
	for k in ["band", "dozen", "kokers", "los", "totaal", "bij_dozen", "bij_kokers", "bij_los",
			"weg", "uitkomst"]:
		p[k] = int(B[k])
	return p

func _teken() -> void:
	if not actief or ctx == null or S.is_empty() or B.is_empty():
		return
	_zet_kleed()
	_groot_bord()
	ctx.wereld.vuil()
	_meld()

func _groot_bord() -> void:
	var p := bord_params()
	var s := Hits.spot(BORD_ID)
	if _stap() == "af":
		# everything has rolled into the new box (in the world beside the rug):
		# the board goes, the end card has the frame (a landscape phone has no
		# room for both)
		if s != null:
			ctx.hotspots.weg(BORD_ID)
		return
	if s != null and is_instance_valid(s.knoop) and s.knoop is KnikkersBord:
		(s.knoop as KnikkersBord).zet(p)
		return
	var bord := KnikkersBord.new()
	bord.meet = _bord_maat
	bord.zet(p)
	ctx.hotspots.maak({"id": BORD_ID, "kind": "eigen", "knoop": bord, "kamer": KAMER,
		"x": float(KLEED_X), "z": float(KLEED_Z), "y": BORD_HOOG, "op": "midden",
		"geen_vlak": true, "vast": true, "prio": 20, "volg": _volg_bord()})

func _volg_bord() -> Callable:
	return func() -> Dictionary:
		var vak := _bord_regio()
		var maat := _bord_maat()
		if vak.size.x <= 0.0 or maat.x <= 0.0:
			return {}
		var bij: Vector2 = World.mik_punt(float(KLEED_X), float(KLEED_Z), BORD_HOOG)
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

## The part of the free frame the board goes in: right of the collector, left
## of him, over him or under him — whichever gives the largest board.
func _bord_regio() -> Rect2:
	var vak := _regio(28.0)
	if Ui.staand() and _cel_in(vak) < CEL_STAAND:
		# a collection of boxes, tubes AND loose marbles: the board comes down to
		# his head and his name stands beside him
		vak = _regio(0.0)
	return vak

## `kop`: what stays free over his head for his name.
func _regio(kop: float) -> Rect2:
	var vrij := _bord_vrij()
	# upright the board keeps clear of the collector's PLACE, not of the frame he
	# is drawn in: it stands still while he sulks, cheers or comes walking up
	var dier := World.vlak_in_rust(_gast_id(), GAST_X, GAST_Z) if Ui.staand() \
		else World.vlak_van_dier(_gast_id())
	if dier.size.x <= 0.0 or not vrij.intersects(dier):
		return vrij
	dier = dier.grow_individual(0.0, kop, 0.0, 0.0)
	var gat := float(Hits.GAT)
	var kandidaten: Array[Rect2] = [
		Rect2(Vector2(dier.end.x + gat, vrij.position.y),
			Vector2(vrij.end.x - dier.end.x - gat, vrij.size.y)),
		Rect2(vrij.position, Vector2(dier.position.x - gat - vrij.position.x, vrij.size.y)),
		Rect2(vrij.position, Vector2(vrij.size.x, dier.position.y - gat - vrij.position.y)),
		Rect2(Vector2(vrij.position.x, dier.end.y + gat),
			Vector2(vrij.size.x, vrij.end.y - dier.end.y - gat)),
	]
	var c := KnikkersBord.cellen(_getekend())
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

## What the board that hangs there DRAWS now.  After a right answer the step is
## already the next one while the old picture stays another SOM_S: upright, where
## the two steps have boards of another shape, the paper keeps its own size.
func _getekend() -> Dictionary:
	if Ui.staand():
		var s := Hits.spot(BORD_ID)
		if s != null and is_instance_valid(s.knoop) and s.knoop is KnikkersBord \
				and not (s.knoop as KnikkersBord).p.is_empty():
			return (s.knoop as KnikkersBord).p
	return bord_params()

func _bord_maat() -> Vector2:
	var cel := _cel_in(_bord_regio())
	return KnikkersBord.maat_bij(cel if Ui.staand() else floorf(cel), _getekend())

## One unit of the board in this place, in pixels.
func _cel_in(vak: Rect2) -> float:
	var c := KnikkersBord.cellen(_getekend())
	var deel := 1.0 if Ui.staand() else 0.96
	var cel := minf(vak.size.x * deel / c.x, vak.size.y * deel / c.y)
	return clampf(cel, CEL_MIN, CEL_MAX)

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
	print("[probe] knikkers stap=", _stap(), " band=", int(S["band"]), " N=", int(S["N"]),
		" dozen=", int(B["dozen"]), " kokers=", int(B["kokers"]), " los=", int(B["los"]),
		" soort=", str(B["soort"]), " goed=", goed(), " rol=", int(S["rol"]),
		" missers=", int(S["missers"]), " ster=", int(S["ster"]), " gast=", _gast_id())
	var st := Hits.spot(STROOK_ID)
	if st == null or not is_instance_valid(st.knoop) or not st.knoop.visible:
		return
	var rij := (st.knoop as Control).get_node_or_null("Rij")
	if rij != null:
		var namen: Array[String] = []
		for k in rij.get_children():
			namen.append(str(k.name).trim_prefix("Kn"))
		print("[probe] knikkers keuzes=", ",".join(namen))
