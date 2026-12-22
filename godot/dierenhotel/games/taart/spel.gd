extends MiniGame
## Pannenkoeken delen 🍽 — de keuken (golf3, 2026-12-11; spec:
## .fanout/specs/godot/games-g-taart.md).  The shape is `games/koekjes`.
##
## A baking tray with T pancakes stands on the stove (`fornuis`, (80, 6)).
## One turn:
##   1. The cook of the turn (a guest with a bed, or the animal the child
##      picked on the game bar) walks to the stove by himself.  The tray comes
##      forward large (`TaartBord`): T pancakes in stacks of ten, the number T,
##      and the empty plates with their wedge pictures ½ / ¼.
##   2. When he is there: a card — one sentence, the sum, four numbers
##      (`goed: n`, `ui/afleiders.gd`).
##   3. Wrong: the strip answers it centrally (`Ui.misser`: the cook sulks,
##      `🔄 Nog een keer`) and the SAME question stays.  Nothing on the tray
##      moves: no pancake goes to a plate (commit first, then watch).
##   4. Right: the cook slides exactly that many onto the plate (½ or ¼) and
##      its number shows.  A second card follows when the turn has one (groep
##      4 `kwart`: half of the rest; groep 5: what is left under the cover).
##   5. After the last right answer: the adaptive signal once, one star, the
##      cook tastes one, and a moment later the game closes itself.
##
## The turn lives in `ctx.data()["stand"]`; a reload resumes the same card with
## the same four numbers (the strip's seed is the card and the turn's day).
## `ctx.data()["beurt_nr"]` counts the FINISHED turns: it is part of the seed, so
## a second turn on one day is another tray (review 2026-12-13); it moves only
## after the last right answer, so an open missed question stays the same.

const KAMER := "keuken"
const Beurt := preload("res://games/taart/beurt.gd")

const ANKER := "fornuis"
const PLAAT_X := 80.0
const PLAAT_Z := 6.0
const PLAAT_Y := 12.0          ## the hob of the stove
const GAST_X := 80.0           ## the cook stands in front of the stove
const GAST_Z := 24.0

## An upright phone (`World.zet_dichtbij`): the camera stands so that the cook
## is at the foot of the room part, just over the panel, and all the room over
## him is for the large tray (`_bord_regio`): the box ends just before his feet
## and is as high as the whole room, so nothing gets smaller than walking.
const DICHTBIJ := {"van": Vector2(-27, -28), "tot": Vector2(60, 55), "hoog": 129}

const PLAAT_ID := "ta_plaat"
const KAART_ID := "ta_kaart"
const STROOK_ID := "ta_kaart_keuzes"
const BORD_ID := "ta_bord"
const LEKKER_ID := "ta_lekker"
const LEEG_ID := "ta_leeg"
const MODEL := "taart_plaat"
const RUST := {"plaat": 30, "rust": true}

const KAART_HOOG := 22.0
const LEKKER_HOOG := 46.0
const BORD_HOOG := 20.0
const CEL_MIN := 12.0
const CEL_MAX := 40.0

const SCHUIF_S := 0.9        ## a right answer, then the pancakes slide to the plate
const AF_S := 3.2            ## the end card is readable this long before it closes
const LEEG_S := 1.8
const BLIJF_S := 1.5

## The turn: {gast, dag, N, band, nr, kaart, stap ("som" | "af"), pog, missers,
## mis_kaart, ster}.  Numbers come back from JSON as floats: read via `int()`.
var S: Dictionary = {}
## The question of the turn's own day, N and band (`TaartBeurt.maak`).
var B: Dictionary = {}
var _kaart = null
var _kaart_stap := ""
var _t0 := 0

# ------------------------------------------------------------- aanmelding

func definitie() -> Dictionary:
	var kan := func(s: Dictionary) -> bool:
		for g in s.get("gasten", []):
			if not str(g.get("bed", "")).is_empty():
				return true
		return false
	return {
		"naam": "Pannenkoeken delen",
		"kamer": KAMER,
		"stub": false,
		# the entry hangs on the stove itself: no resting tray, because the
		# kitchen floor holds no loose decor while nobody plays (`test_voerkar`
		# `test_stop_laat_de_wereld_schoon`); the tray stands there only in a turn
		"hotspot": {"obj": ANKER, "icoon": Beurt.ICOON, "label": Beurt.KNOP, "hoog": 22},
		"modellen": {MODEL: Callable(TaartModellen, "plaat")},
		"dichtbij": DICHTBIJ,
		"unlock": func(n: int, _band: int) -> bool: return n >= 1,
		"kan": kan,
		"taak": {"id": "taart", "icoon": Beurt.ICOON, "tekst": Beurt.TAAK,
			"kamer": KAMER, "prio": 5},
	}

# ------------------------------------------------------------ start / stop

func start(_c: SpelCtx) -> void:
	if not Art.heeft_model(MODEL):
		Art.registreer_model(MODEL, Callable(TaartModellen, "plaat"))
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
			or int(S["N"]) != n or int(S["band"]) != band or _stap() != "som")
	var weg := ""
	# A card with a miss comes back UNCHANGED after any exit (R2): rebuilt from
	# the turn's own day, N and band, never from today's.
	if open_vraag(S):
		hervat = true
		if not wil.is_empty() and wil != _gast_id():
			weg = _gast_id()
			S["gast"] = wil
		elif g.is_empty():
			S["gast"] = str((kies[(dag + n) % kies.size()] as Dictionary).get("id", ""))
	elif hervat and not wil.is_empty() and wil != _gast_id():
		weg = _gast_id()
		hervat = false
	if not hervat:
		var nr := int(d.get("beurt_nr", 0))
		g = kies[(dag + n + nr) % kies.size()] if wil.is_empty() else ctx.state.gast_van(wil)
		S = _nieuwe_stand(g, n, band, dag, nr)
	d["stand"] = S
	ctx.speelt(_gast_id())
	B = Beurt.maak(int(S["N"]), int(S["band"]), int(S["dag"]), int(S["nr"]))
	_t0 = Time.get_ticks_msec()
	_kaart = null
	_kaart_stap = ""
	_zet_plaat()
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
		"x": PLAAT_X, "z": PLAAT_Z, "hoog": 30.0,
		"icoon": "🛏", "tekst": Beurt.T_LEEG, "prio": 12})
	if not await na(LEEG_S):
		return
	ctx.ui.wolk_weg(LEEG_ID)
	ctx.sluit()

func _nieuwe_stand(g: Dictionary, n: int, band: int, dag: int, nr := 0) -> Dictionary:
	return {"gast": str(g.get("id", "")), "dag": dag, "N": n, "band": band, "nr": nr,
		"kaart": 0, "stap": "som", "pog": 0, "missers": 0, "mis_kaart": 0, "ster": 0}

static func _normaliseer(st: Dictionary) -> Dictionary:
	for k in ["dag", "N", "band", "nr", "kaart", "pog", "missers", "mis_kaart", "ster"]:
		st[k] = int(st.get(k, 0))
	st["gast"] = str(st.get("gast", ""))
	var stap := str(st.get("stap", "som"))
	st["stap"] = stap if stap in ["som", "af"] else "som"
	return st

## A saved card that is still asked and was already answered wrong at least
## once: it may not be swapped for an easier or a fresh one (R2).
static func open_vraag(st: Dictionary) -> bool:
	return not st.is_empty() and str(st.get("stap", "")) == "som" \
		and int(st.get("mis_kaart", 0)) > 0

func _stap() -> String:
	return str(S.get("stap", ""))

func _gast_id() -> String:
	return str(S.get("gast", ""))

func _nr() -> int:
	return int(S.get("kaart", 0))

func _bewaar() -> void:
	if ctx != null and not S.is_empty():
		ctx.data()["stand"] = S
		State.bewaar()

# ------------------------------------------------------------ de kok halen

func _begin() -> void:
	if not await ctx.wacht_op(_gast_id(), Vector2(GAST_X, GAST_Z)):
		if actief:
			ctx.sluit.call_deferred()
		return
	if not actief or S.is_empty() or B.is_empty():
		return
	_kaart_neer()
	_teken()
	_houd_bij_het_fornuis()

## The cook stays at the stove for the whole turn (as the baker of
## `games/koekjes` stays at his table).
func _houd_bij_het_fornuis() -> void:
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

## The card for the card number / step the turn is in.  Built once per step:
## a miss changes nothing on it, so the strip keeps its pause and its numbers.
func _kaart_neer() -> void:
	if not actief or S.is_empty() or B.is_empty():
		return
	var stap := "som%d" % _nr() if _stap() == "som" else "af"
	if _kaart != null and _kaart_stap == stap:
		return
	if _kaart != null:
		_kaart.weg()
		_kaart = null
	_kaart_stap = stap
	var k := Beurt.kaart(B, _nr())
	var o := {"id": KAART_ID, "kamer": KAMER, "hoog": KAART_HOOG, "icoon": Beurt.ICOON,
		"dier": _gast_id(), "titel": "de keuken"}
	if _stap() == "som":
		o["regel"] = str(k["regel"])
		o["goed"] = int(k["goed"])
		o["liever"] = k["liever"]
		# the place of the right answer on the sorted strip comes from the seed
		# (first … last, each as likely): never readable from the strip's shape
		o["spreid"] = true
		o["min"] = 1
		# the strip's seed is the turn's own day and card, not today's: an open
		# question keeps its four numbers across a new day
		o["zaad"] = zaad(int(S["dag"]), _nr(), int(S["nr"]))
		o["on_ok"] = _antwoord
	else:
		o["icoon"] = Beurt.ICOON_AF
		o["regel"] = Beurt.T_EERLIJK
	_kaart = ctx.ui.somkaart(PLAAT_ID, str(k["som"]), o)
	if _kaart != null and _stap() == "af":
		_kaart.klaar()
		_kaart.zet(str(int(k["goed"])))

## The seed of a card's strip: the card id, the turn's own day, the card and
## the turn number (the tests build the same strip with it).
static func zaad(dag: int, kaart: int, nr: int) -> int:
	return (hash(KAART_ID) % 100003) + dag * 17 + kaart * 5 + nr * 3

## One tap on the number strip.  Wrong: the strip has already made the cook
## sulk (`Ui.misser`); this game only counts it — nothing moves on the tray.
## Right: the pancakes slide to their plate, then the next card or the end.
func _antwoord(n, k) -> void:
	if n == null or S.is_empty() or B.is_empty() or _stap() != "som":
		return
	var kaart := Beurt.kaart(B, _nr())
	if int(n) != int(kaart["goed"]):
		S["pog"] = int(S["pog"]) + 1
		S["missers"] = int(S["missers"]) + 1
		S["mis_kaart"] = int(S["mis_kaart"]) + 1
		ctx.snd.zacht()
		_bewaar()
		_meld()
		return
	if k != null:
		k.zet(str(int(kaart["goed"])))
		k.klaar()
	ctx.snd.ja()
	S["pog"] = 0
	S["mis_kaart"] = 0
	var laatste := _nr() + 1 >= Beurt.aantal(B)
	if laatste:
		ctx.state.tel(int(S["missers"]) == 0, Time.get_ticks_msec() - _t0)
		ctx.data()["beurt_nr"] = int(S["nr"]) + 1
		if int(S["ster"]) == 0:
			S["ster"] = 1
			ctx.taak_klaar("taart", {"sterren": 1})
		S["stap"] = "af"
	S["kaart"] = _nr() + (0 if laatste else 1)
	_bewaar()
	_meld()
	_schuif(laatste)

## The pancakes slide onto the plate (the tray and the plates of the new
## step), then the next card — or the end.
func _schuif(laatste: bool) -> void:
	if not await na(SCHUIF_S):
		return
	if S.is_empty():
		return
	ctx.snd.plop(1)
	_teken()
	if laatste:
		_klaar()
		return
	if not await na(SCHUIF_S):
		return
	if S.is_empty() or _stap() != "som":
		return
	_kaart_neer()
	_teken()

func _klaar() -> void:
	_kaart_neer()
	_teken()
	ctx.snd.hoera()
	for i in 3:
		ctx.wereld.spetter(KAMER, PLAAT_X - 8.0 + 8.0 * i, PLAAT_Z + 6.0, 5,
			Color("#E8B86A") if i != 1 else Color("#FFD23F"), true, PLAAT_Y + 2.0)
	var id := _gast_id()
	if World.dier(id) != null:
		ctx.wereld.set_mood(id, "bouncy")
		ctx.snd.knabbel()
		ctx.ui.wolk({"id": LEKKER_ID, "kamer": KAMER, "volg": _volg_dier(id),
			"hoog": LEKKER_HOOG, "icoon": Beurt.ICOON_LEKKER, "tekst": Beurt.T_LEKKER,
			"klas": "goed", "prio": 12})
	if not await na(AF_S):
		return
	if S.is_empty() or _stap() != "af":
		return
	ctx.sluit()

# ------------------------------------------------------------------ tekenen

## How many right answers the turn has had: the tray and the plates follow it.
func gedaan() -> int:
	if S.is_empty():
		return 0
	if _stap() == "af":
		return Beurt.aantal(B)
	return _nr()

## What the tray, the plates and the big board show now.
func bord_params() -> Dictionary:
	var p := Beurt.toestand(B, gedaan())
	p["totaal"] = int(B.get("totaal", 0))
	var delen: Array = []
	for k in B.get("kaarten", []):
		var deel := str(k.get("deel", ""))
		delen.append(deel if deel != "over" else Beurt.KWART)
	if str(B.get("soort", "")) == "kwart5":
		# groep 5 cuts ONE quarter: one plate (a ½ plate would carry the
		# quarter's number under the half's picture)
		delen = [Beurt.KWART]
	p["delen"] = delen
	if Ui.staand():
		p["staand"] = true       # one plate stands in the middle (`TaartBord`)
	return p

func _zet_plaat() -> void:
	var p := bord_params() if not B.is_empty() else RUST
	ctx.wereld.decor(KAMER, {"id": PLAAT_ID, "model": MODEL,
		"x": PLAAT_X, "z": PLAAT_Z, "y": PLAAT_Y, "params": p})

func _teken() -> void:
	if not actief or ctx == null or S.is_empty() or B.is_empty():
		return
	_zet_plaat()
	_groot_bord()
	ctx.wereld.vuil()
	_meld()

func _groot_bord() -> void:
	var p := bord_params()
	var s := Hits.spot(BORD_ID)
	if s != null and is_instance_valid(s.knoop) and s.knoop is TaartBord:
		(s.knoop as TaartBord).zet(p)
		return
	var bord := TaartBord.new()
	bord.meet = _bord_maat
	bord.zet(p)
	ctx.hotspots.maak({"id": BORD_ID, "kind": "eigen", "knoop": bord, "kamer": KAMER,
		"x": PLAAT_X, "z": PLAAT_Z, "y": BORD_HOOG, "op": "midden",
		"geen_vlak": true, "vast": true, "prio": 20, "volg": _volg_bord()})

func _volg_bord() -> Callable:
	return func() -> Dictionary:
		var vak := _bord_regio()
		var maat := _bord_maat()
		if vak.size.x <= 0.0 or maat.x <= 0.0:
			return {}
		var plaat: Vector2 = World.mik_punt(PLAAT_X, PLAAT_Z, PLAAT_Y)
		var x := clampf(plaat.x, vak.position.x + maat.x * 0.5,
			maxf(vak.position.x + maat.x * 0.5, vak.end.x - maat.x * 0.5))
		var y := clampf(plaat.y, vak.position.y + maat.y * 0.5,
			maxf(vak.position.y + maat.y * 0.5, vak.end.y - maat.y * 0.5))
		if Ui.staand():
			# an upright phone: over the whole width at the top, what is left
			# free lies between the board and the cook (his name plate)
			x = vak.get_center().x
			y = vak.position.y + maat.y * 0.5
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

## The part of the free frame the board goes in: beside, over or under the
## cook — whichever gives the largest pancakes.
func _bord_regio() -> Rect2:
	var vrij := _bord_vrij()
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
	var c := TaartBord.cellen(bord_params())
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

func _bord_maat() -> Vector2:
	var p := bord_params()
	var c := TaartBord.cellen(p)
	var vak := _bord_regio()
	var cel := minf(vak.size.x * 0.96 / c.x, vak.size.y * 0.96 / c.y)
	cel = clampf(cel, CEL_MIN, CEL_MAX)
	return TaartBord.maat_bij(floorf(cel), p)

func _volg_dier(id: String) -> Callable:
	return func() -> Dictionary:
		var d = World.dier(id)
		if d == null:
			return {}
		return {"x": d.x, "z": d.z, "kamer": d.kamer, "vlak": World.vlak_van_dier(id)}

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
	var k := Beurt.kaart(B, _nr())
	print("[probe] taart stap=", _stap(), " kaart=", _nr(), " soort=", str(B["soort"]),
		" band=", int(S["band"]), " N=", int(S["N"]), " som=", str(k["som"]).replace(" ", ""),
		" goed=", int(k["goed"]), " missers=", int(S["missers"]), " ster=", int(S["ster"]),
		" gast=", _gast_id())
	var st := Hits.spot(STROOK_ID)
	if st == null or not is_instance_valid(st.knoop) or not st.knoop.visible:
		return
	var rij := (st.knoop as Control).get_node_or_null("Rij")
	if rij != null:
		var namen: Array[String] = []
		for kn in rij.get_children():
			namen.append(str(kn.name).trim_prefix("Kn"))
		print("[probe] taart keuzes=", ",".join(namen))
