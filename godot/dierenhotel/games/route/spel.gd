extends MiniGame
## De bezorgroute 🗺 — de postkamer (golf 3, 2026-12-11; onderzoek:
## MINIGAMES-RESEARCH.md §3 "Bello's schatkaart", spec:
## .fanout/specs/godot/games-g-route.md).
##
## Front left in the postkamer lies a route mat of 13 × 9 tiles with a toy post
## cart on it.  One turn:
##   1. The courier of the turn (a guest with a bed, or the animal picked on
##      the game bar) walks to the mat; the mat lies large beside him
##      (`RouteKaart`): the tiles, the cart on the start, four marks and the
##      arrow cards (groep 4 written out, groep 5 one loop card "k ×").
##   2. `📬 Waar komt de postkar uit?` — four buttons ⭐ 🌸 🎈 🍉 (own choices,
##      `reken: true`, new wrong ones after a nap).
##   3. Wrong: `Ui.misser` (the courier sulks, `🔄 Nog een keer`); the cart does
##      not move; the same four buttons wait.  No help.
##   4. Right: the cart drives the route card by card (the card lights up).
##   5. `📮 Hoeveel stappen reed de kar samen?` with the sum `3 × 3 =` on a
##      number strip (`goed: n`, `spreid`).
##   6. Right: the trail lights up tile by tile with 1, 2, 3 … (only now), the
##      end card, the star, and a moment later the game closes itself.
##
## Maths first (R1): both taps are answers — reken 2, spel 0 in every group.
## The turn lives in `ctx.data()["stand"]` and the route is rebuilt from the
## turn's own N, band and day (R2).

const KAMER := "postkamer"
const Beurt := preload("res://games/route/beurt.gd")
const Modellen := preload("res://games/route/modellen.gd")

## The mat lies front left, where `mijd` (rooms.gd) keeps the floor free:
## between the stamp counter (z ≤ 49), the door in the left wall (z 54..66) and
## Stip's desk of `nota` (x ≥ 62); claimed in tmp/golf3/plekken.md.
const MAT_X := 37
const MAT_Z := 76
## The courier stands right of the mat, never in front of it.
const GAST_X := 55.0
const GAST_Z := 78.0
## ... but on an upright phone (`Ui.staand`) in the lower left corner of what
## the camera shows (`dichtbij`): the mat has everything over him on the whole
## width, the arrow cards stand beside him.
const GAST_STAAND := Vector2(24, 64)

const MAT_ID := "ro_mat"
const RUST_MAT := "rust_ro_mat"
const KAART_ID := "ro_kaart"
const STROOK_ID := "ro_kaart_keuzes"
const PLAN_ID := "ro_plan"
const PIJL_ID := "ro_pijlen"     ## the arrow cards on their own (an upright phone)
const LEEG_ID := "ro_leeg"
const MODEL_MAT := "route_mat"

const KAART_HOOG := 6.0
const PLAN_HOOG := 2.0
const CEL_MIN := 14.0
const CEL_MAX := 40.0

const SOM_S := 0.6
const RIJ_EERST := 0.5
const RIJ_TEGEL := 0.11      ## the cart glides one tile in this time
const RIJ_KAART := 0.25      ## a pause on every card
const TEL_EERST := 0.4
const TEL_S := 0.12          ## one tile of the trail every TEL_S
const AF_S := 3.0
const LEEG_S := 1.8
const BLIJF_S := 1.5

const STAPPEN := ["waar", "rijden", "stappen", "tel", "af"]

var S: Dictionary = {}
var B: Dictionary = {}
var _kaart = null
var _kaart_stap := ""
## When the current question appeared on this visit (0: no question on screen);
## the thinking time of earlier visits and of question 1 is in `S["ms"]`.
var _t0 := 0
var _bezig := false
## The cart on the plan while it drives (tiles, may be between two).
var _kar := Vector2.ZERO
var _licht := -1

# ------------------------------------------------------------- aanmelding

func definitie() -> Dictionary:
	var kan := func(s: Dictionary) -> bool:
		for g in s.get("gasten", []):
			if not str(g.get("bed", "")).is_empty():
				return true
		return false
	return {
		"naam": "De bezorgroute",
		"kamer": KAMER,
		"dichtbij": {"van": Vector2(-22.8, -29.7), "tot": Vector2(61.2, 33.0), "hoog": 50.3},
		"stub": false,
		"hotspot": {"obj": RUST_MAT, "icoon": Beurt.ICOON_KNOP, "label": Beurt.KNOP,
			"hoog": 6, "rust": RUST_MAT},
		"modellen": Modellen.tabel(),
		"rust": [{"id": RUST_MAT, "model": MODEL_MAT, "x": float(MAT_X), "z": float(MAT_Z),
			"params": RUST_PARAMS.duplicate(true)}],
		"unlock": func(_n: int, _band: int) -> bool: return true,
		"kan": kan,
		"taak": {"id": "route", "icoon": Beurt.ICOON_KNOP, "tekst": Beurt.TAAK,
			"kamer": KAMER, "prio": 6},
	}

## The mat at rest: the cart in the front-left corner, no marks.
const RUST_PARAMS := {"start": [0, 8], "kar": [0, 8], "merken": [], "spoor": []}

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
	# An open question that had a miss comes back UNCHANGED after any exit
	# (R2): the route is built from the turn's own day, N and band.
	var open := open_vraag(S)
	if open:
		hervat = true
		if not wil.is_empty() and wil != _gast_id():
			weg = _gast_id()
			S["gast"] = wil
		elif g.is_empty():
			S["gast"] = _kies_bezorger(kies, dag, n)
	elif hervat and not wil.is_empty() and wil != _gast_id():
		weg = _gast_id()
		hervat = false
	if not hervat:
		S = _nieuwe_stand(wil if not wil.is_empty() else _kies_bezorger(kies, dag, n), n, band, dag,
			int(d.get("beurt_nr", 0)))
	d["stand"] = S
	ctx.speelt(_gast_id())
	B = beurt_uit(S)
	_t0 = 0
	_kaart = null
	_kaart_stap = ""
	_bezig = false
	_licht = -1
	_kar = Vector2(_kar_eind() if _stap() in ["stappen", "tel", "af"] else B["start"])
	_zet_mat()
	State.bewaar()
	_begin()
	if not weg.is_empty() and weg != _gast_id():
		ctx.laat_gaan(weg)

func stop() -> void:
	if ctx != null:
		if not S.is_empty():
			_klok_stop()
			ctx.data()["stand"] = S
			State.bewaar()
		World.decor_wis_eigenaar(ctx.id)
	S = {}
	B = {}
	_kaart = null
	_kaart_stap = ""
	_bezig = false
	_t0 = 0

## The thinking time: runs while a question is on the card, stops at its right
## answer and when the game stops (⬅ Terug), so `state.tel` gets the real time.
func _klok_start() -> void:
	if _t0 == 0 and _stap() in ["waar", "stappen"]:
		_t0 = Time.get_ticks_msec()

func _klok_stop() -> void:
	if _t0 > 0 and not S.is_empty():
		S["ms"] = int(S.get("ms", 0)) + Time.get_ticks_msec() - _t0
	_t0 = 0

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

static func _kies_bezorger(kies: Array, dag: int, n: int) -> String:
	return str((kies[(dag + n) % kies.size()] as Dictionary).get("id", ""))

func _meld_leeg() -> void:
	ctx.ui.wolk({"id": LEEG_ID, "kamer": KAMER, "op": "aan",
		"x": float(MAT_X), "z": float(MAT_Z), "hoog": 10.0,
		"icoon": "🛏", "tekst": Beurt.T_LEEG, "prio": 12})
	if not await na(LEEG_S):
		return
	ctx.ui.wolk_weg(LEEG_ID)
	ctx.sluit()

func _nieuwe_stand(wie: String, n: int, band: int, dag: int, nr: int) -> Dictionary:
	return {"gast": wie, "dag": dag, "N": n, "band": band, "nr": nr, "stap": "waar",
		"tel": 0, "pog": 0, "missers": 0, "ster": 0, "ms": 0, "wissel": 0}

## The turn's route from its own N, band, day and turn number of the day (R2:
## an open question keeps all four, so it comes back unchanged).
static func beurt_uit(st: Dictionary) -> Dictionary:
	return Beurt.maak(int(st.get("N", 1)), int(st.get("band", 4)), int(st.get("dag", 1)),
		int(st.get("nr", 0)))

static func _normaliseer(st: Dictionary) -> Dictionary:
	for k in ["dag", "N", "band", "nr", "tel", "pog", "missers", "ster", "ms", "wissel"]:
		st[k] = int(st.get(k, 0))
	st["gast"] = str(st.get("gast", ""))
	var stap := str(st.get("stap", "waar"))
	st["stap"] = stap if stap in STAPPEN else "waar"
	return st

## A saved question that was already answered wrong (R2).
static func open_vraag(st: Dictionary) -> bool:
	return not st.is_empty() and str(st.get("stap", "")) in ["waar", "stappen"] \
		and int(st.get("pog", 0)) > 0

func _stap() -> String:
	return str(S.get("stap", ""))

func _gast_id() -> String:
	return str(S.get("gast", ""))

func _bewaar() -> void:
	if ctx != null and not S.is_empty():
		ctx.data()["stand"] = S
		State.bewaar()

func _kar_eind() -> Vector2i:
	return B["eind"] if not B.is_empty() else Vector2i.ZERO

# ------------------------------------------------------------- de bezorger

## Where the courier stands for the whole turn.
static func gast_plek() -> Vector2:
	return GAST_STAAND if Ui.staand() else Vector2(GAST_X, GAST_Z)

func _begin() -> void:
	if not await ctx.wacht_op(_gast_id(), gast_plek()):
		if actief:
			ctx.sluit.call_deferred()
		return
	if not actief or S.is_empty() or B.is_empty():
		return
	_klok_start()
	_kaart_neer()
	_teken()
	match _stap():
		"rijden":
			_rijd()
		"tel":
			_tel()
		"af":
			_klaar()
	_houd_bij()

## The courier stays at the mat for the whole turn (a waiting guest starts to
## wander after sixteen seconds).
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
		"dier": _gast_id(), "titel": "de bezorgroute"}
	var som := ""
	match stap:
		"waar":
			o["regel"] = Beurt.T_WAAR
			o["reken"] = true
			o["keuzes"] = _keuzes(Ui.dutje_wissel(KAART_ID))
			# after a nap the marks lie on NEW tiles: the picture follows the
			# buttons (review golf3: it kept the old marks, a right trace was
			# graded wrong)
			o["dutje_keuzes"] = func(wissel: int) -> Array:
				var nieuw := _keuzes(wissel)
				_teken.call_deferred()
				return nieuw
			o["keuze_titel"] = "waar komt de kar uit"
		"stappen":
			o["icoon"] = Beurt.ICOON_STAP
			o["regel"] = Beurt.T_STAP
			som = str(B["som"])
			o["goed"] = int(B["stappen"])
			o["liever"] = B["liever"]
			o["min"] = 1
			o["keuze_titel"] = "hoeveel stappen"
			# the place of the right answer comes from the seed, not from the
			# slips (blind check 2026-12-11: always the 2nd button in groep 4)
			o["spreid"] = true
			o["zaad"] = stappen_zaad(int(S["dag"]), int(S["nr"]))
			o["on_ok"] = _stappen
		"rijden":
			o["icoon"] = Beurt.ICOON_RIJ
			o["regel"] = Beurt.T_RIJ
		"tel":
			o["icoon"] = Beurt.ICOON_STAP
			o["regel"] = Beurt.T_TEL
		_:
			o["icoon"] = Beurt.ICOON_AF
			o["regel"] = Beurt.T_AF
	_kaart = ctx.ui.somkaart(MAT_ID, som, o)
	if _kaart == null:
		return
	match stap:
		"tel":
			if int(S["tel"]) > 0:
				_kaart.zet(str(int(S["tel"])))
		"af":
			_kaart.klaar()
			_kaart.zet(str(int(B["stappen"])))
	_meld()

## The seed of the steps strip: the turn's own day and turn number, never today.
static func stappen_zaad(dag: int, nr: int = 0) -> int:
	return (hash(KAART_ID + "stappen") % 100003) + dag * 17 + nr * 101

## The four buttons: mark i on tile i of the turn's own order (or, after a
## nap against guessing, the order with three new wrong tiles).
func _keuzes(wissel := 0) -> Array:
	var uit: Array = []
	var doelen: Array = Beurt.doelen_na_dutje(B, wissel)
	for k in Beurt.keuzes(doelen):
		var t: Vector2i = k["tegel"]
		k["titel"] = str(k["tekst"])
		k["kies"] = func(_id, kaart) -> void: _kies(t, kaart)
		k.erase("tegel")
		uit.append(k)
	return uit

## The test's way in: tap the button whose mark lies on tile `t`.
func kies(t: Vector2i) -> void:
	_kies(t, _kaart)

## The tiles of the four marks as they are shown now: while the question is
## open the nap count of its card; after the right answer the count it HAD
## (`S["wissel"]`) — `Kaart.klaar()` forgets the nap, and the marks must not
## jump back to the old tiles while the cart drives (review golf3).
func doelen() -> Array:
	if B.is_empty():
		return []
	var w: int = Ui.dutje_wissel(KAART_ID) if _stap() == "waar" else int(S.get("wissel", 0))
	return Beurt.doelen_na_dutje(B, w)

func _kies(t: Vector2i, k) -> void:
	if S.is_empty() or B.is_empty() or _stap() != "waar":
		return
	if k != null and k.pauze:
		return
	if t != _kar_eind():
		S["pog"] = int(S["pog"]) + 1
		S["missers"] = int(S["missers"]) + 1
		_bewaar()
		ctx.ui.misser(k if k != null else _kaart, _gast_id())
		ctx.snd.zacht()
		print("[probe] route=mis tegel=", t, " missers=", int(S["missers"]))
		_meld()
		return
	ctx.reken_goed()
	ctx.snd.ja()
	# the marks as the child saw them stay for the rest of the turn
	S["wissel"] = Ui.dutje_wissel(KAART_ID)
	_klok_stop()
	if k != null:
		k.klaar()
	S["pog"] = 0
	S["stap"] = "rijden"
	_bewaar()
	if not await na(SOM_S):
		return
	if S.is_empty() or _stap() != "rijden":
		return
	_kaart_neer()
	_rijd()

## The test's way in for the second question.
func stappen(n: int) -> void:
	_stappen(n, _kaart)

func _stappen(n, k) -> void:
	if n == null or S.is_empty() or B.is_empty() or _stap() != "stappen":
		return
	if int(n) != int(B["stappen"]):
		S["pog"] = int(S["pog"]) + 1
		S["missers"] = int(S["missers"]) + 1
		ctx.snd.zacht()
		_bewaar()
		_meld()
		return
	if k != null:
		k.zet(str(int(B["stappen"])))
		k.klaar()
	ctx.snd.ja()
	_klok_stop()
	S["pog"] = 0
	S["stap"] = "tel"
	S["tel"] = 0
	_bewaar()
	if not await na(SOM_S):
		return
	if S.is_empty() or _stap() != "tel":
		return
	_kaart_neer()
	_tel()

# ------------------------------------------------------- rijden en tellen

## The cart drives the route card by card: the card lights up, the cart glides
## tile by tile to the end of that card, a `plop` per card.  No trail, no count.
func _rijd() -> void:
	if _bezig:
		return
	_bezig = true
	_kar = Vector2(B["start"])
	_teken()
	if not await na(RIJ_EERST):
		_bezig = false
		return
	var kaarten := Beurt.kaarten(B)
	var rondes := int(B["k"]) if bool(B["lus"]) else 1
	var nr := 0
	for _r in rondes:
		for i in kaarten.size():
			if not actief or S.is_empty() or _stap() != "rijden":
				_bezig = false
				return
			_licht = i
			nr += 1
			ctx.snd.plop(mini(nr, 16))
			var s: Dictionary = kaarten[i]
			var d := Vector2(Beurt.RICHTING[str(s["r"])])
			for _j in int(s["n"]):
				_kar += d
				_teken()
				if not await na(RIJ_TEGEL):
					_bezig = false
					return
			if not await na(RIJ_KAART):
				_bezig = false
				return
	_bezig = false
	if not actief or S.is_empty() or _stap() != "rijden":
		return
	_licht = -1
	_kar = Vector2(_kar_eind())
	S["stap"] = "stappen"
	_bewaar()
	_klok_start()
	_kaart_neer()
	_teken()

## After the right number of steps: the trail lights up tile by tile, the card
## counts along.  Then the end.
func _tel() -> void:
	if _bezig:
		return
	_bezig = true
	var eerst := true
	while actief and not S.is_empty() and _stap() == "tel" and int(S["tel"]) < int(B["stappen"]):
		if not await na(TEL_EERST if eerst else TEL_S):
			_bezig = false
			return
		eerst = false
		if S.is_empty() or _stap() != "tel":
			break
		S["tel"] = int(S["tel"]) + 1
		ctx.snd.plop(mini(int(S["tel"]), 16))
		if _kaart != null:
			_kaart.zet(str(int(S["tel"])))
		_bewaar()
		_teken()
	_bezig = false
	if not actief or S.is_empty() or _stap() != "tel":
		return
	_klaar()

func _klaar() -> void:
	S["stap"] = "af"
	if int(S["ster"]) == 0:
		_klok_stop()
		ctx.state.tel(int(S["missers"]) == 0, int(S["ms"]))
		ctx.data()["beurt_nr"] = int(S["nr"]) + 1
		S["ster"] = 1
		ctx.taak_klaar("route", {"sterren": 1})
	ctx.snd.hoera()
	_bewaar()
	_kaart_neer()
	_teken()
	var id := _gast_id()
	if World.dier(id) != null:
		ctx.wereld.set_mood(id, "bouncy")
	if not await na(AF_S):
		return
	if S.is_empty() or _stap() != "af":
		return
	ctx.sluit()

# ------------------------------------------------------------------ tekenen

func _zet_mat() -> void:
	ctx.wereld.decor(KAMER, {"id": MAT_ID, "model": MODEL_MAT,
		"x": float(MAT_X), "z": float(MAT_Z), "params": mat_params()})

static func _paar(t: Vector2i) -> Array:
	return [t.x, t.y]

## What the mat in the world shows now.
func mat_params() -> Dictionary:
	if B.is_empty() or S.is_empty():
		return RUST_PARAMS.duplicate(true)
	var merken: Array = []
	if _stap() in ["waar", "rijden", "stappen", "tel", "af"]:
		for t in doelen():
			merken.append(_paar(t))
	var spoor: Array = []
	var pad := Beurt.pad(B)
	for i in clampi(int(S["tel"]) if _stap() in ["tel", "af"] else 0, 0, pad.size()):
		spoor.append(_paar(pad[i]))
	if _stap() == "af":
		spoor.clear()
		for t in pad:
			spoor.append(_paar(t))
	return {"start": _paar(B["start"]), "kar": _paar(Vector2i(roundi(_kar.x), roundi(_kar.y))),
		"merken": merken, "spoor": spoor}

## What the large view shows now.
func plan_params() -> Dictionary:
	if B.is_empty() or S.is_empty():
		return {}
	var pad: Array = []
	for t in Beurt.pad(B):
		pad.append(_paar(t))
	var spoor := 0
	if _stap() == "tel":
		spoor = int(S["tel"])
	elif _stap() == "af":
		spoor = pad.size()
	var merken: Array = []
	for t in doelen():
		merken.append(_paar(t))
	return {"deel": RouteKaart.MAT if Ui.staand() else "",
		"start": _paar(B["start"]), "kar": [_kar.x, _kar.y], "merken": merken,
		"pad": pad, "spoor": spoor, "kaarten": Beurt.kaarten(B), "lus": bool(B["lus"]),
		"k": int(B["k"]), "licht": _licht}

func _teken() -> void:
	if not actief or ctx == null or S.is_empty() or B.is_empty():
		return
	_zet_mat()
	if _stap() == "af" and not Ui.staand():
		# the trail stays lit on the mat in the world; the large view makes room
		# for the end card (a landscape phone has no room for both; on an upright
		# one the card has its panel and the trail stays lit here)
		Hits.weg(PLAN_ID)
	else:
		_groot_plan()
	_losse_pijlen()
	ctx.wereld.vuil()

func _groot_plan() -> void:
	var p := plan_params()
	var s := Hits.spot(PLAN_ID)
	if s != null and is_instance_valid(s.knoop) and s.knoop is RouteKaart:
		(s.knoop as RouteKaart).zet(p)
		return
	var plan := RouteKaart.new()
	plan.meet = func() -> Vector2:
		if (str(plan.p.get("deel", "")) != "") != Ui.staand():
			_teken.call_deferred()      # the phone was turned: one piece or two
		return _plan_maat()
	plan.zet(p)
	ctx.hotspots.maak({"id": PLAN_ID, "kind": "eigen", "knoop": plan, "kamer": KAMER,
		"x": float(MAT_X), "z": float(MAT_Z), "y": PLAN_HOOG, "op": "midden",
		"geen_vlak": true, "vast": true, "prio": 20, "volg": _volg_plan()})

## The arrow cards as a piece of their own, only on an upright phone.
func _losse_pijlen() -> void:
	var s := Hits.spot(PIJL_ID)
	if not Ui.staand():
		if s != null:
			Hits.weg(PIJL_ID)
		return
	var p := plan_params()
	p["deel"] = RouteKaart.KAARTEN
	if s != null and is_instance_valid(s.knoop) and s.knoop is RouteKaart:
		(s.knoop as RouteKaart).zet(p)
		return
	var pijlen := RouteKaart.new()
	pijlen.name = "RoutePijlen"
	pijlen.meet = func() -> Vector2:
		var c := RouteKaart.cellen(pijlen.p)
		var vak := _pijl_regio()
		return RouteKaart.maat_bij(minf(minf(vak.size.x / c.x, vak.size.y / c.y), 30.0), pijlen.p)
	pijlen.zet(p)
	ctx.hotspots.maak({"id": PIJL_ID, "kind": "eigen", "knoop": pijlen, "kamer": KAMER,
		"x": float(MAT_X), "z": float(MAT_Z), "y": PLAN_HOOG, "op": "midden",
		"geen_vlak": true, "vast": true, "prio": 20,
		"volg": func() -> Dictionary:
			return _punt_op(_pijl_regio().get_center()) if Ui.staand() \
				else {"x": 0.0, "z": 0.0, "kamer": ""}})

## The two places of an upright phone, measured on the courier's box AT HIS
## PLACE standing still (a sulk or a hop does not make them jump): the mat over
## his name plate, the cards from there down to the panel, right of him.
func _gast_rust() -> Rect2:
	var plek := gast_plek()
	return World.vlak_in_rust(_gast_id(), plek.x, plek.y)

func _mat_regio(vrij: Rect2) -> Rect2:
	var dier := _gast_rust()
	if dier.size.x > 0.0:
		vrij.size.y = clampf(dier.position.y - 26.0 - float(Hits.GAT) - vrij.position.y, 0.0, vrij.size.y)
	return vrij

func _pijl_regio() -> Rect2:
	var vrij := _plan_vrij()
	var links := maxf(vrij.position.x, _gast_rust().end.x + 2.0 * float(Hits.GAT))
	var boven := _mat_regio(vrij).end.y + float(Hits.GAT)
	return Rect2(Vector2(links, boven), Vector2(maxf(0.0, vrij.end.x - links), maxf(0.0, vrij.end.y - boven)))

func _volg_plan() -> Callable:
	return func() -> Dictionary:
		var vak := _plan_regio()
		var maat := _plan_maat()
		if vak.size.x <= 0.0 or maat.x <= 0.0:
			return {}
		if Ui.staand():
			return _punt_op(vak.get_center())
		var mat: Vector2 = World.mik_punt(float(MAT_X), float(MAT_Z), PLAN_HOOG)
		var x := clampf(mat.x, vak.position.x + maat.x * 0.5,
			maxf(vak.position.x + maat.x * 0.5, vak.end.x - maat.x * 0.5))
		var y := clampf(mat.y, vak.position.y + maat.y * 0.5,
			maxf(vak.position.y + maat.y * 0.5, vak.end.y - maat.y * 0.5))
		return _punt_op(Vector2(x, y))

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

func _plan_vrij() -> Rect2:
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

func _plan_regio() -> Rect2:
	var vrij := _plan_vrij()
	if Ui.staand():
		return _mat_regio(vrij)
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
	var c := RouteKaart.cellen(plan_params())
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

func _plan_maat() -> Vector2:
	var p := plan_params()
	var c := RouteKaart.cellen(p)
	var vak := _plan_regio()
	if Ui.staand():
		return RouteKaart.maat_bij(minf(vak.size.x / c.x, vak.size.y / c.y), p)
	var cel := minf(vak.size.x * 0.96 / c.x, vak.size.y * 0.96 / c.y)
	cel = clampf(cel, CEL_MIN, CEL_MAX)
	return RouteKaart.maat_bij(floorf(cel), p)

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
	print("[probe] route stap=", _stap(), " band=", int(S["band"]), " N=", int(S["N"]),
		" k=", int(B["k"]), " som=", str(B["som"]), " stappen=", int(B["stappen"]),
		" goed_i=", int(B["goed_i"]), " missers=", int(S["missers"]), " ster=", int(S["ster"]),
		" gast=", _gast_id())
