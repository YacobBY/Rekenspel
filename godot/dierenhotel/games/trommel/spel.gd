extends MiniGame
## trommel — "De koekjestrommel" 🍪, a game of the bakkerij (golf 3,
## 2026-12-11; MINIGAMES-RESEARCH.md §2, spec games-g-trommel.md): DIVISION AS
## MEASURING OUT, in a story about time.
##
## On the little table in the bakkerij stands a biscuit tin.  A turn: the
## animal of the turn walks up to the table; the tin comes forward LARGE
## (`TrommelBeeld`) with every biscuit in it (T, its label says T) and the
## plates of the N guests, each with p biscuits — the portion of one day, so
## d = N·p a day.  The card asks how many days the tin lasts:
##   * groep 4: `📅 Na hoeveel dagen is de trommel leeg?`  `72 : 8 = __` → 9;
##   * groep 5: `📅 Hoeveel hele dagen kunnen ze eten?`  `100 : 18 = __ rest …`
##     → 5, then `🍪 Hoeveel koekjes blijven er over?`  `100 : 18 = 5 rest __`
##     → 10 (the rest stays under the lid until this card is right);
##   * groep 3 (floor only): `12 koekjes, elke dag 3` → 4.
## A strip of four own numbers: the right one and three classic slips
## (`Beurt.slips`), small to large; nothing in its shape points at the answer
## (`Beurt.keuzes`).  Wrong: nothing plays — no day goes by, no
## biscuit leaves — the animal is disappointed and the SAME question stays
## (`Ui.misser`), no help.  Right: the days go by (d biscuits a day, a day box
## per day, the animal bites), one star for taking part, and it closes.
## R1: one maths tap (groep 5: two), no other tap.
##
## The save holds the turn's own N/band/day/number (`stand`), so a reload, a
## new day or another N asks the same question with the same four numbers.

const KAMER := "bakkerij"
const Beurt := preload("res://games/trommel/beurt.gd")

const MODEL := "trommel_trommel"
const RUST := "rust_tr_trommel"
const TROMMEL_ID := "tr_trommel"
const KAART_ID := "tr_som"
const STROOK_ID := "tr_som_keuzes"
const BEELD_ID := "tr_beeld"
const TAG_ID := "tr_tal"
const LEEG_ID := "tr_leeg"
const TAAK := "trommel"

## The tin on the little table (`keukentafel` (92, 82), 17 × 17, top at y 10),
## right of the plate in its middle; the animal of the turn left in front of it.
const TROMMEL_X := 95.0
const TROMMEL_Z := 86.0
const TROMMEL_Y := 10.0
const GAST_X := 78.0
const GAST_Z := 88.0
const PLEK_VRIJ := 16.0
## An upright phone (`World.zet_dichtbij`): the camera stands so that the animal
## and his little table are at the foot of the room part, just over the panel,
## and all the room over him is for the large tin (`_plek_staand`).
const DICHTBIJ := {"van": Vector2(12, -2), "tot": Vector2(91, 91), "hoog": 110}

const KNOP_HOOG := 22
const KAART_HOOG := 24.0
const TAG_HOOG := 20.0
const BEELD_DEEL := 0.62
const BEELD_HOOG_DEEL := 0.92
const BEELD_MIN := 150.0
const BEELD_MAX := 560.0
const BEELD_CEL := 30.0
const PLAATJE := 32.0        ## upright phone: his name plate over his head, and air
const DAG_S := 0.45          ## one day of the time-lapse
const HAP_S := 0.2
const KAART2_S := 0.5        ## after the days, the second card (groep 5)
const AF_S := 2.2
const LEEG_S := 1.8
const BLIJF_S := 1.5

var S: Dictionary = {}
var B: Dictionary = {}
var _kaart = null
var _kaart_stap := ""
var _t0 := 0
var _plek_vast: Dictionary = {}

# ------------------------------------------------------------- aanmelding

func definitie() -> Dictionary:
	return {
		"naam": "De koekjestrommel",
		"kamer": KAMER,
		"stub": false,
		"hotspot": {"obj": RUST, "icoon": Beurt.ICOON, "label": Beurt.T_KNOP,
			"hoog": KNOP_HOOG, "rust": RUST},
		"modellen": {MODEL: Callable(TrommelModellen, "trommel")},
		"dichtbij": DICHTBIJ,
		"rust": [{"id": RUST, "model": MODEL, "x": TROMMEL_X, "z": TROMMEL_Z, "y": TROMMEL_Y,
			"params": {}}],
		"unlock": func(n: int, _band: int) -> bool: return n >= 1,
		"taak": {"id": TAAK, "icoon": Beurt.ICOON, "tekst": Beurt.T_TAAK, "kamer": KAMER,
			"prio": 6},
	}

# ------------------------------------------------------------ start / stop

func start(_c: SpelCtx) -> void:
	if not Art.heeft_model(MODEL):
		Art.registreer_model(MODEL, Callable(TrommelModellen, "trommel"))
	_zet_trommel({"open": true})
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
	var wil := ctx.voorkeur(spelers())
	var hervat := not (S.is_empty() or g.is_empty() or int(S["dag"]) != dag
			or int(S["N"]) != n or int(S["band"]) != band or _stap() == "af")
	var weg := ""
	# An open question (a miss, or the first card of groep 5 already right)
	# comes back UNCHANGED after any exit — another day, N or band, the game
	# bar's animal switch (R2): the turn is rebuilt from its own N/band/day/nr.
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
	B = beurt_uit(S)
	_zet_trommel(_trommel_params())
	_kaart = null
	_kaart_stap = ""
	_t0 = Time.get_ticks_msec()
	State.bewaar()
	_begin()
	if not weg.is_empty() and weg != _gast_id():
		ctx.laat_gaan(weg)
	_maak_plek()

func _maak_plek() -> void:
	for d in World.dieren(KAMER):
		var id := str(d.id)
		if id == _gast_id() or World.slaapt(id) or not str(d.reis_doel).is_empty():
			continue
		if not d.route.is_empty():
			continue
		if absf(d.x - GAST_X) + absf(d.z - GAST_Z) < PLEK_VRIJ:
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
	_kaart_stap = ""
	_plek_vast = {}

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
		"x": TROMMEL_X, "z": TROMMEL_Z, "hoog": 24.0,
		"icoon": "🛏", "tekst": Beurt.T_LEEG, "prio": 12})
	if not await na(LEEG_S):
		return
	ctx.ui.wolk_weg(LEEG_ID)
	ctx.sluit()

func _nieuwe_stand(g: Dictionary, n: int, band: int, dag: int, nr: int) -> Dictionary:
	return {"gast": str(g.get("id", "")), "dag": dag, "N": n, "band": band, "nr": nr,
		"stap": "dagen", "missers": 0, "ster": 0}

static func _normaliseer(st: Dictionary) -> Dictionary:
	for k in ["dag", "N", "band", "nr", "missers", "ster"]:
		st[k] = int(st.get(k, 0))
	st["gast"] = str(st.get("gast", ""))
	var stap := str(st.get("stap", "dagen"))
	st["stap"] = stap if stap in ["dagen", "rest", "af"] else "dagen"
	return st

## The tin and the questions of a turn, from its own numbers.
static func beurt_uit(st: Dictionary) -> Dictionary:
	return Beurt.maak(int(st.get("N", 1)), int(st.get("band", 4)), int(st.get("dag", 1)),
		int(st.get("nr", 0)))

## A saved turn that may not be swapped for a fresh one (R2): a question that
## was answered wrong at least once, or the second card of groep 5 (the first
## was right: that progress stays).
static func open_vraag(st: Dictionary) -> bool:
	if st.is_empty():
		return false
	var stap := str(st.get("stap", ""))
	return stap == "rest" or (stap == "dagen" and int(st.get("missers", 0)) > 0)

func _stap() -> String:
	return str(S.get("stap", ""))

func _gast_id() -> String:
	return str(S.get("gast", ""))

func _bewaar() -> void:
	if ctx != null and not S.is_empty():
		ctx.data()["stand"] = S
		State.bewaar()

# ------------------------------------------------------------ de gast halen

func _begin() -> void:
	if not await ctx.wacht_op(_gast_id(), Vector2(GAST_X, GAST_Z)):
		if actief:
			ctx.sluit.call_deferred()
		return
	if not actief or S.is_empty() or B.is_empty():
		return
	_t0 = Time.get_ticks_msec()
	_toon()
	_houd_bij_de_trommel()

func _houd_bij_de_trommel() -> void:
	while actief and not S.is_empty():
		if not await na(BLIJF_S):
			return
		if S.is_empty() or _stap() == "af":
			return
		var d = World.dier(_gast_id())
		if d == null or d.kamer != KAMER or not d.route.is_empty():
			continue
		if d.staat in ["sip", "blij", "eet", "slaap", "pose", "loop"] and not _dwaalt(d):
			continue
		if absf(d.x - GAST_X) + absf(d.z - GAST_Z) > 2.0:
			ctx.wereld.ga(_gast_id(), GAST_X, GAST_Z, "wacht")

## On an upright phone the large view hangs right over him: an animal who
## strolls off disappears behind it.  Is he on his way to somewhere else?
func _dwaalt(d) -> bool:
	if not Ui.staand() or str(d.staat) != "loop" or (d.punten as Array).is_empty():
		return false
	var doel: Vector2 = d.punten[(d.punten as Array).size() - 1]
	return doel.distance_to(Vector2(GAST_X, GAST_Z)) > 2.0

# ------------------------------------------------------------------ de beurt

func _toon() -> void:
	if not actief or S.is_empty() or B.is_empty():
		return
	_beeld_neer()
	_kaart_neer()

## The card of the step the turn is in, built once per step: a miss changes
## nothing on it, so the strip keeps its pause and its four numbers.
func _kaart_neer() -> void:
	var stap := _stap()
	if not stap in ["dagen", "rest"] or (_kaart != null and _kaart_stap == stap):
		return
	if _kaart != null:
		_kaart.weg()
		_kaart = null
	_kaart_stap = stap
	var welke := stap
	var o := {"id": KAART_ID, "kamer": KAMER, "hoog": KAART_HOOG,
		"icoon": Beurt.ICOON if welke == "rest" else Beurt.ICOON_DAG,
		"regel": str(B["regel_" + welke]), "reken": true, "dier": _gast_id(),
		"vak": int(B["band"]) >= 4, "titel": "de koekjestrommel", "keuze_titel": Beurt.T_STROOK,
		"keuzes": _keuzes(welke, Ui.dutje_wissel(KAART_ID)),
		# after a nap against guessing (`ui/dutje.gd`): three new slips beside
		# the right number, the same after a reload
		"dutje_keuzes": func(wissel: int) -> Array: return _keuzes(welke, wissel),
		# the answer is a number: written or said where the board has room
		# (`Ui.somkaart`, `schrijf`); the same judge as the four buttons
		"schrijf": {"goed": Beurt.goed(B, welke),
			"kies": func(n: int, k) -> void: _kies(welke, n, k)},
	}
	_kaart = ctx.ui.somkaart(TROMMEL_ID, str(B["som_" + welke]), o)
	_meld()

func _keuzes(welke: String, wissel := 0) -> Array:
	var uit: Array = []
	for g in Beurt.keuzes(B, welke, wissel):
		var getal := int(g)
		uit.append({"id": "n%d" % getal,
			"icoon": Beurt.ICOON if welke == "rest" else Beurt.ICOON_DAG,
			"tekst": str(getal), "kort": str(getal), "titel": str(getal),
			"kies": func(_k, k) -> void: _kies(welke, getal, k)})
	return uit

## One tap on the strip.  Wrong: the animal is disappointed (`Ui.misser`),
## nothing plays, the same question stays.  Right: the days go by.
func _kies(welke: String, getal: int, k) -> void:
	if k == null or k.pauze or S.is_empty() or B.is_empty() or _stap() != welke:
		return
	if not Beurt.keur(B, welke, getal):
		S["missers"] = int(S["missers"]) + 1
		ctx.snd.zacht()
		ctx.ui.misser(k, _gast_id())
		_bewaar()
		_meld()
		return
	ctx.reken_goed()
	_plek_vast = _beeld_plek()
	k.klaar()
	k.zet(str(getal))
	# the answer stands IN the gap of the sum line, where the child put it
	k.som(str(B["som_" + welke]).replace(Beurt.GAT, str(getal)))
	if welke == "dagen" and int(B["band"]) >= 5:
		_dagen_dan_rest()
	elif welke == "dagen":
		_klaar()
		_dagen(true)
	else:
		_rest_open()

## Groep 5, the first card right: the lid goes on (the rest is the next
## question), the whole days go by, then the second card.
func _dagen_dan_rest() -> void:
	S["stap"] = "rest"
	_bewaar()
	var beeld := _beeld()
	if beeld != null:
		beeld.deksel = true
	# the tin in the room closes with the large one: the rest is the next question
	_zet_trommel(_trommel_params())
	ctx.snd.ja()
	_meld()
	if not await _dagen(false):
		return
	if not await na(KAART2_S):
		return
	if S.is_empty() or _stap() != "rest":
		return
	_kaart_neer()

## The time-lapse: day after day d biscuits leave the tin, a day box comes,
## the animal of the turn takes a bite.  Rest mode (tests): at once.
func _dagen(sluit_daarna: bool) -> bool:
	var beeld := _beeld()
	var doel := int(B["dagen"])
	if beeld == null or Ui.rust_modus():
		if beeld != null:
			beeld.dag = float(doel)
	else:
		ctx.snd.knabbel()
		for i in range(beeld.dagen_getoond(), doel):
			beeld.dag = float(i + 1)
			ctx.snd.plop(i % 4)
			ctx.wereld.pose(_gast_id(), "hap1" if i % 2 == 0 else "hap2", 6)
			if not await na(DAG_S):
				return false
			if S.is_empty():
				return false
		var d = World.dier(_gast_id())
		if d != null and str(d.staat) == "pose":
			ctx.wereld.mood(_gast_id(), "blij")
	_zet_trommel(_trommel_params())
	if not sluit_daarna:
		return actief
	if not await na(AF_S):
		return false
	if S.is_empty() or _stap() != "af":
		return false
	ctx.sluit()
	return true

## Groep 5, the second card right: the lid opens on the rest, its number.
func _rest_open() -> void:
	var beeld := _beeld()
	if beeld != null:
		beeld.dag = float(int(B["dagen"]))
		beeld.deksel = false
	_klaar()
	_zet_trommel(_trommel_params())
	ctx.ui.getal_tag(TROMMEL_ID, int(B["rest"]), {"id": TAG_ID, "kamer": KAMER, "y": TAG_HOOG,
		"titel": "koekjes"})
	if not await na(AF_S):
		return
	if S.is_empty() or _stap() != "af":
		return
	ctx.sluit()

## The end of the turn: the adaptive signal once (first try = no misses), one
## star for taking part, the next turn's number.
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

# ------------------------------------------------------------------ tekenen

## The tin in the room as the turn stands: shut while the rest is the
## question (groep 5, card 2 — the large view has its lid on then too), open
## otherwise; empty once a groep-4 turn has eaten it up.
func _trommel_params() -> Dictionary:
	if _stap() == "rest":
		return {"open": false}
	return {"open": true, "leeg": _stap() == "af" and int(B.get("rest", 0)) == 0}

func _zet_trommel(params: Dictionary) -> void:
	ctx.wereld.decor(KAMER, {"id": TROMMEL_ID, "model": MODEL,
		"x": TROMMEL_X, "z": TROMMEL_Z, "y": TROMMEL_Y, "params": params})

func _beeld_neer() -> void:
	var gezien := int(B["dagen"]) if _stap() != "dagen" else 0
	var dicht := _stap() == "rest"
	var s := Hits.spot(BEELD_ID)
	if s != null and is_instance_valid(s.knoop) and s.knoop is TrommelBeeld:
		(s.knoop as TrommelBeeld).zet(B, gezien, dicht)
		return
	var beeld := TrommelBeeld.new()
	beeld.meet = _beeld_maat
	beeld.vormen = _beeld_vorm
	beeld.zet(B, gezien, dicht)
	ctx.hotspots.maak({"id": BEELD_ID, "kind": "eigen", "knoop": beeld, "kamer": KAMER,
		"x": TROMMEL_X, "z": TROMMEL_Z, "y": 30.0, "op": "midden",
		"geen_vlak": true, "vast": true, "prio": 20, "volg": _volg_beeld()})

func _beeld() -> TrommelBeeld:
	var s := Hits.spot(BEELD_ID)
	if s == null or not is_instance_valid(s.knoop):
		return null
	return s.knoop as TrommelBeeld

func _volg_beeld() -> Callable:
	return func() -> Dictionary:
		if World.px_per_hoogte() <= 0.001 or B.is_empty():
			return {}
		var mid: Vector2 = _beeld_plek()["mid"]
		return _wereldpunt(mid)

func _wereldpunt(p: Vector2) -> Dictionary:
	var p0: Vector2 = World.mik_punt(0.0, 0.0, 0.0)
	var ex: Vector2 = World.mik_punt(1.0, 0.0, 0.0) - p0
	var ey: Vector2 = World.mik_punt(0.0, 0.0, 1.0) - p0
	if absf(ex.x) < 0.0001 or absf(ey.y) < 0.0001:
		return {}
	var x := (p.x - p0.x) / ex.x
	var y := (p.y - p0.y - x * ex.y) / ey.y
	return {"x": x, "z": 0.0, "y": y, "kamer": KAMER}

## Where the view stands and how large (frame units): {mid, maat, waar}.  It
## never covers the animal of the turn or the tin, nor the maths bar or the
## floating card; beside them on the left, above them, or under them — the
## place with the biggest biscuits wins (the snoeppot's rule).
func _beeld_plek() -> Dictionary:
	if not _plek_vast.is_empty():
		return _plek_vast
	if Ui.staand():
		return _plek_staand()
	var kader := World.speel_rect().size
	var boven := float(Hits.RAND)
	var onder := kader.y - float(Hits.RAND)
	if Ui.balk_aan():
		onder = kader.y - Ui.balk_kost() - float(Hits.GAT)
	else:
		onder -= _kaart_ruimte()
	var links := float(Hits.RAND)
	var rechts := kader.x - float(Hits.RAND)
	var opzij := rechts
	var erboven := onder
	var eronder := boven
	for vlak in [World.vlak_van_dier(_gast_id()), _trommel_vlak()]:
		var r: Rect2 = vlak
		if r.size.x <= 0.0:
			continue
		opzij = minf(opzij, r.position.x - float(Hits.GAT) * 2.0)
		erboven = minf(erboven, r.position.y - float(Hits.GAT) * 2.0)
		eronder = maxf(eronder, r.end.y + float(Hits.GAT) * 2.0)
	var verhouding := TrommelBeeld.verhouding(B)
	var cel := TrommelBeeld.cellen(B)
	var grens := minf(BEELD_MAX, cel.x * BEELD_CEL)
	var plekken := [
		{"waar": "naast", "w": minf(opzij - links, kader.x * BEELD_DEEL), "h": onder - boven,
			"top": boven},
		{"waar": "boven", "w": rechts - links, "h": erboven - boven, "top": boven},
		{"waar": "onder", "w": rechts - links, "h": onder - eronder, "top": eronder},
	]
	var beste: Dictionary = plekken[0]
	var ruw := -INF
	for plek in plekken:
		var b := minf(minf(float(plek["w"]), float(plek["h"]) * BEELD_HOOG_DEEL * verhouding), grens)
		if b > ruw + 0.5:
			ruw = b
			beste = plek
	var breed := clampf(ruw, BEELD_MIN * minf(1.0, verhouding), BEELD_MAX)
	var maat := Vector2(floorf(breed), floorf(breed / verhouding))
	var x := links + maat.x * 0.5
	if str(beste["waar"]) == "onder":
		x = (links + rechts) * 0.5
	return {"mid": Vector2(x, float(beste["top"]) + maat.y * 0.5), "maat": maat,
		"waar": str(beste["waar"])}

## An upright phone: over the whole width, from the top down to the animal of
## the turn.  Only HE stays in sight; the little tin on its table is the thing
## this view shows large, so it may cover that.  The layout with the biggest
## biscuits wins (`TrommelBeeld.vorm_voor`).
func _plek_staand() -> Dictionary:
	var vak := Ui.kamer_deel().grow(-float(Hits.RAND))
	vak.position = Vector2(Hits.RAND, Hits.RAND)
	var dier := World.vlak_van_dier(_gast_id())
	if dier.size.x > 0.0:
		vak.size.y = maxf(BEELD_MIN, dier.position.y - PLAATJE - vak.position.y)
	var vorm := TrommelBeeld.vorm_voor(B, vak.size)
	var c := TrommelBeeld.cellen(B, vorm)
	var cel := minf(BEELD_CEL, minf(vak.size.x / c.x, vak.size.y / c.y))
	var maat := (c * cel).floor()
	return {"mid": Vector2(vak.get_center().x, vak.position.y + maat.y * 0.5), "maat": maat,
		"waar": "staand", "vorm": vorm}

func _beeld_vorm() -> Dictionary:
	return {} if B.is_empty() else _beeld_plek().get("vorm", {})

func _trommel_vlak() -> Rect2:
	var plek := World.decor_plek(TROMMEL_ID, KAMER)
	var params: Dictionary = plek.get("params", {}) if not plek.is_empty() else {}
	return World.vlak_van(MODEL, TROMMEL_X, TROMMEL_Z, TROMMEL_Y, params)

func _kaart_ruimte() -> float:
	var h := 0.0
	var k := Hits.spot(KAART_ID)
	if k != null and is_instance_valid(k.knoop) and k.knoop is UiSomkaart:
		h += Ui.kaart_mat(k.knoop as UiSomkaart).y + float(Hits.GAT)
	var st := Hits.spot(STROOK_ID)
	if st != null and is_instance_valid(st.knoop):
		h += (st.knoop as Control).get_combined_minimum_size().y + float(Hits.KLEEF)
	return h

func _beeld_maat() -> Vector2:
	if B.is_empty():
		return Vector2(BEELD_MIN, BEELD_MIN)
	return _beeld_plek()["maat"]

# ------------------------------------------------------------------ probe

func stand() -> Dictionary:
	return S.duplicate(true)

func beurt() -> Dictionary:
	return B.duplicate(true)

## The strip of the card on screen, as numbers (tests).
func strook() -> Array:
	if not _stap() in ["dagen", "rest"] or B.is_empty():
		return []
	return Beurt.keuzes(B, _stap(), Ui.dutje_wissel(KAART_ID))

func _meld() -> void:
	if not OS.has_feature("web"):
		return
	await get_tree().process_frame
	await get_tree().process_frame
	if not actief or S.is_empty() or B.is_empty():
		return
	print(probe_regel())

## The probe line for `tools/speel.js`.  The answer of a card only once that
## card is right (review 2026-12-11): a blind play-test reads these lines.
func probe_regel() -> String:
	if S.is_empty() or B.is_empty():
		return ""
	var stap := _stap()
	var welke := stap if stap in ["dagen", "rest"] else "dagen"
	var dagen := "?" if stap == "dagen" else str(int(B["dagen"]))
	var rest := str(int(B["rest"])) if stap == "af" else "?"
	return "[probe] trommel stap=%s band=%d N=%d totaal=%d per_dag=%d dagen=%s rest=%s keuzes=%s missers=%d ster=%d" % [
		stap, int(B["band"]), int(S["N"]), int(B["totaal"]), int(B["per_dag"]), dagen, rest,
		str(strook() if stap in ["dagen", "rest"] else B["keuzes_" + welke]),
		int(S["missers"]), int(S["ster"])]
