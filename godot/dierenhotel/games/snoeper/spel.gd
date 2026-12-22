extends MiniGame
## snoeper — "Wie heeft er gesnoept?" 😋, a game of the keuken (golf3,
## 2026-12-11; MINIGAMES-RESEARCH.md §1 #9, spec games-g-snoeper.md):
## SUBTRACTION AS "HOW MANY ARE GONE?", across the ten.
##
## On the kitchen table (the front-right corner) lies a baking tray.  A turn:
## the animal of the turn walks up to the table; the tray comes forward LARGE
## (`SnoeperPlaat`) with every cookie and a sign with T.  The lights go out for
## a moment (nibbling), and when they are back some cookies are gone; what is
## left lies in ONE compact block (rows of ten), so the gaps cannot be counted.
## The card asks `🍪 Hoeveel koekjes zijn er weg?` with `85 − __ = 38` and a
## strip of four numbers (`goed: n`, the slips of `beurt.gd`).
##   * groep 4: T = 7·N + r (42 … 100), weg 12 … 49 across the ten;
##   * groep 5: first the tray as rows (`6 × 9 = __`), then `54 − __ = 29`;
##   * groep 3 (floor): T ≤ 20, the gaps stay.
## Right: one star for taking part; ONLY THEN the eaten cookies come back with
## a bite out of them, the number tag shows how many, the nibbler is named, and
## a moment later the game closes.  Wrong: the central miss of the strip — the
## animal sulks, the same question stays, nothing moves (HOTEL.md §9).
## R1: one maths tap (groep 5: two), no other.
##
## The save holds the turn's own n/band/dag/nr (`stand`): the tray and the
## strips are rebuilt with `Beurt.maak`, so a reload, a new day or another N
## asks the same question with the same four numbers.

const KAMER := "keuken"
const Beurt := preload("res://games/snoeper/beurt.gd")

const MODEL := "snoeper_plaat"
const TAFEL := "keukentafel"            ## the room decor the entry hangs on
const PLAAT_ID := "sn_plaat"
const KAART_ID := "sn_som"
const STROOK_ID := "sn_som_keuzes"
const VIEW_ID := "sn_view"
const TAG_ID := "sn_tal"
const LEEG_ID := "sn_leeg"
const WOLK_ID := "sn_wolk"
const TAAK := "snoeper"

## The tray on the kitchen table (`ArtDecorKeuken.keukentafel` at 104, 98, its
## top at y 10, the plate at 11); the animal of the turn behind and left of it,
## so he never hides it.
const PLAAT_X := 104.0
const PLAAT_Z := 98.0
const PLAAT_Y := 11.0
const GAST_X := 98.0
const GAST_Z := 84.0
const PLEK_VRIJ := 14.0
## An upright phone (`World.zet_dichtbij`): the camera stands so that the animal
## and the kitchen table are at the foot of the room part, just over the panel,
## and all the room over him is for the large tray (`_plek_staand`).
const DICHTBIJ := {"van": Vector2(13, 10), "tot": Vector2(105, 102), "hoog": 122}

const KNOP_HOOG := 16
const KAART_HOOG := 18.0
const TAG_HOOG := 14.0
const VIEW_DEEL := 0.6
const VIEW_HOOG_DEEL := 0.92
const VIEW_MIN := 150.0
const VIEW_MAX := 520.0
const VIEW_CEL := 34.0
const PLAATJE := 32.0        ## upright phone: his name plate over his head, and air
const UIT_S := 2.0           ## the lights are out this long
const HAP_S := 0.5           ## one nibble in the dark
const TERUG_S := 0.6
const AF_S := 2.4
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
		"naam": "Wie heeft er gesnoept?",
		"kamer": KAMER,
		"stub": false,
		# the button hangs on the kitchen's own table (room decor, `rooms.gd`):
		# no resting tray as loose decor, so the kitchen floor stays as empty as
		# the voerkar wants it (`test_voerkar: test_stop_laat_de_wereld_schoon`);
		# the tray lies on the table only while the game runs
		"hotspot": {"obj": TAFEL, "icoon": Beurt.ICOON, "label": Beurt.T_KNOP,
			"hoog": KNOP_HOOG},
		"modellen": {MODEL: Callable(SnoeperModellen, "plaat")},
		"dichtbij": DICHTBIJ,
		"unlock": func(n: int, _band: int) -> bool: return n >= 1,
		"taak": {"id": TAAK, "icoon": Beurt.ICOON, "tekst": Beurt.T_TAAK, "kamer": KAMER,
			"prio": 6},
	}

# ------------------------------------------------------------ start / stop

## The tray on the table during a turn: a heap, never a countable grid (review
## 2026-12-13: a dozen, then five, said "7 gone" beside a sign of 85).
const HOOP_VOL := {"hoop": 2}
const HOOP_OVER := {"hoop": 1, "kruimels": true}
const HOOP_TERUG := {"hoop": 2, "kruimels": true}

func start(_c: SpelCtx) -> void:
	if not Art.heeft_model(MODEL):
		Art.registreer_model(MODEL, Callable(SnoeperModellen, "plaat"))
	_zet_plaat(HOOP_VOL)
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
	# An open question that had a miss, or a turn halfway (groep 5 after the
	# tray), comes back UNCHANGED after any exit (R2): the tray is seeded on the
	# turn's own n, band, day and number.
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
	# the nibbler is part of the turn (a reload names the same one)
	if str(S.get("dader", "")).is_empty():
		S["dader"] = _kies_dader()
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
		"x": PLAAT_X, "z": PLAAT_Z, "hoog": 24.0,
		"icoon": "🛏", "tekst": Beurt.T_LEEG, "prio": 12})
	if not await na(LEEG_S):
		return
	ctx.ui.wolk_weg(LEEG_ID)
	ctx.sluit()

func _eerste_stap(band: int) -> String:
	return "plaat" if band >= 5 else "donker"

func _nieuwe_stand(g: Dictionary, n: int, band: int, dag: int, nr: int) -> Dictionary:
	return {"gast": str(g.get("id", "")), "dag": dag, "N": n, "band": band, "nr": nr,
		"stap": _eerste_stap(band), "missers": 0, "ster": 0}

static func _normaliseer(st: Dictionary) -> Dictionary:
	for k in ["dag", "N", "band", "nr", "missers", "ster"]:
		st[k] = int(st.get(k, 0))
	st["gast"] = str(st.get("gast", ""))
	st["dader"] = str(st.get("dader", ""))
	var stap := str(st.get("stap", "donker"))
	st["stap"] = stap if stap in ["plaat", "donker", "weg", "af"] else "donker"
	return st

static func _beurt_uit(st: Dictionary) -> Dictionary:
	return Beurt.maak(int(st.get("N", 1)), int(st.get("band", 4)), int(st.get("dag", 1)),
		int(st.get("nr", 0)))

## A saved turn that is not finished and had a miss, or is past its first
## card (groep 5): it may not be swapped for a fresh one (R2).
static func open_vraag(st: Dictionary) -> bool:
	if st.is_empty() or str(st.get("stap", "")) == "af":
		return false
	return int(st.get("missers", 0)) > 0 or (int(st.get("band", 4)) >= 5
		and str(st.get("stap", "")) != "plaat")

func _stap() -> String:
	return str(S.get("stap", ""))

func _gast_id() -> String:
	return str(S.get("gast", ""))

func _bewaar() -> void:
	if ctx != null and not S.is_empty():
		ctx.data()["stand"] = S
		State.bewaar()

## The step's card data from the turn (`plaat` or `weg`).
func _stap_data(id: String) -> Dictionary:
	for st in B.get("stappen", []):
		if str(st["id"]) == id:
			return st
	return {}

# ------------------------------------------------------------ de gast halen

func _begin() -> void:
	if not await ctx.wacht_op(_gast_id(), Vector2(GAST_X, GAST_Z)):
		if actief:
			ctx.sluit.call_deferred()
		return
	if not actief or S.is_empty() or B.is_empty():
		return
	_t0 = Time.get_ticks_msec()
	_volgende()
	_houd_bij_de_tafel()

func _houd_bij_de_tafel() -> void:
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

## What the current step shows: the tray (full, dark, left over) and its card.
func _volgende() -> void:
	if not actief or S.is_empty() or B.is_empty():
		return
	match _stap():
		"plaat":
			_view_neer("vol", false)
			_zet_plaat(HOOP_VOL)
			_kaart_voor("plaat")
		"donker":
			_licht_uit()
		"weg":
			_view_neer("over", true)
			_zet_plaat(HOOP_OVER)
			_kaart_voor("weg")
	_meld()

## The card of a step, built once: a miss changes nothing on it, so the strip
## keeps its pause and its four numbers in the same order.
func _kaart_voor(id: String) -> void:
	if _kaart != null and _kaart_stap == id:
		return
	if _kaart != null:
		_kaart.weg()
		_kaart = null
	var st := _stap_data(id)
	if st.is_empty():
		return
	_kaart_stap = id
	_kaart = ctx.ui.somkaart(PLAAT_ID, str(st["som"]), {
		"id": KAART_ID, "kamer": KAMER, "hoog": KAART_HOOG, "icoon": Beurt.KOEKJE,
		"regel": str(st["regel"]), "dier": _gast_id(), "titel": "de bakplaat",
		"keuze_titel": "hoeveel koekjes",
		"goed": int(st["goed"]), "min": int(st["min"]), "max_getal": int(st["max_getal"]),
		"liever": st["liever"], "zaad": int(st["zaad"]),
		# the place of the right answer comes from the seed (review 2026-12-13:
		# the weg card never had it last, the plaat card never first)
		"spreid": true,
		"on_ok": func(n, k) -> void: _antwoord(id, n, k),
	})

## One tap on the strip (the miss itself is answered centrally by `Ui`).
func _antwoord(id: String, n, k) -> void:
	if n == null or S.is_empty() or B.is_empty() or _stap() != id:
		return
	var st := _stap_data(id)
	if not Beurt.keur(st, int(n)):
		S["missers"] = int(S["missers"]) + 1
		ctx.snd.zacht()
		_bewaar()
		_meld()
		return
	if k != null:
		k.zet(str(int(n)))
		k.klaar()
		# the whole sum stays readable on the card (play: a bare ✓ in the box hid
		# the number the child had found)
		k.som(str(st["som"]).replace("__", str(int(n))))
	ctx.snd.ja()
	if id == "plaat":
		S["stap"] = "donker"
		_bewaar()
		_view_neer("vol", true)
		if not await na(0.8):
			return
		if S.is_empty() or _stap() != "donker":
			return
		if _kaart != null:
			_kaart.weg()
			_kaart = null
			_kaart_stap = ""
		_licht_uit()
		return
	_klaar()

## The lights go out: the tray under a dark veil, nibbling, then the lights
## come back with what is left in one compact block.  No question is open
## meanwhile, so there is nothing to wait for and nothing to miss.
func _licht_uit() -> void:
	if not actief or S.is_empty():
		return
	_view_neer("donker", true)
	ctx.ui.wolk({"id": WOLK_ID, "kamer": KAMER, "op": "aan", "x": PLAAT_X, "z": PLAAT_Z,
		"hoog": 22.0, "tekst": Beurt.T_UIT, "prio": 10})
	var happen := 3
	for i in happen:
		ctx.snd.knabbel()
		if not await na(UIT_S / float(happen) if not Ui.rust_modus() else 0.01):
			return
		if S.is_empty() or _stap() != "donker":
			return
	S["stap"] = "weg"
	_bewaar()
	ctx.ui.wolk({"id": WOLK_ID, "kamer": KAMER, "op": "aan", "x": PLAAT_X, "z": PLAAT_Z,
		"hoog": 22.0, "tekst": Beurt.T_AAN, "prio": 10})
	_volgende()
	if not await na(1.2):
		return
	ctx.ui.wolk_weg(WOLK_ID)

## Right: the adaptive signal once, one star; THEN the eaten cookies come back
## with a bite, the number tag, the nibbler — and a moment later it closes.
func _klaar() -> void:
	S["stap"] = "af"
	ctx.state.tel(int(S["missers"]) == 0, Time.get_ticks_msec() - _t0)
	ctx.data()["beurt_nr"] = int(S["nr"]) + 1
	if int(S["ster"]) == 0:
		S["ster"] = 1
		ctx.taak_klaar(TAAK)
	_bewaar()
	if _plek_vast.is_empty():
		_plek_vast = _view_plek()
	if not await na(TERUG_S):
		return
	if S.is_empty() or _stap() != "af":
		return
	_view_neer("terug", true)
	_zet_plaat(HOOP_TERUG)
	ctx.snd.plop(2)
	ctx.ui.getal_tag(PLAAT_ID, int(B["weg"]), {"id": TAG_ID, "kamer": KAMER, "y": TAG_HOOG,
		"titel": "koekjes weg"})
	var dader := _dader()
	var naam := str(ctx.state.gast_van(dader).get("naam", "Boef"))
	var wd = World.dier(dader)
	# only a nibbler in the kitchen and free nibbles in view; else the bubble
	# hangs at the tray
	var hier: bool = wd != null and wd.kamer == KAMER and (dader == _gast_id() or _vrij(wd, dader))
	var wx: float = wd.x if hier else PLAAT_X
	var wz: float = wd.z if hier else PLAAT_Z
	ctx.ui.wolk({"id": WOLK_ID, "kamer": KAMER, "x": wx, "z": wz, "hoog": 26.0,
		"tekst": Beurt.T_DADER % naam, "prio": 10})
	ctx.snd.knabbel()
	if hier:
		for i in 4:
			ctx.wereld.pose(dader, "hap1" if i % 2 == 0 else "hap2", 6)
			if not await na(0.22):
				return
		var d = World.dier(dader)
		if d != null and str(d.staat) == "pose":
			ctx.wereld.mood(dader, "blij")
	_meld()
	if not await na(AF_S):
		return
	if S.is_empty() or _stap() != "af":
		return
	ctx.sluit()

## Who nibbled: chosen when the turn begins and kept in the turn (review
## 2026-12-13: it was picked at the answer, so a reload named another animal) —
## a free guest in the kitchen, else another guest with a bed, else nobody
## (then the animal of the turn himself).
func _kies_dader() -> String:
	var wie: Array[String] = []
	for d in World.dieren(KAMER):
		var id := str(d.id)
		if id != _gast_id() and _vrij(d, id):
			wie.append(id)
	if wie.is_empty():
		for g in _kandidaten():
			var id := str(g.get("id", ""))
			if id != _gast_id() and not id.is_empty():
				wie.append(id)
	if wie.is_empty():
		return ""
	wie.sort()
	return wie[posmod(int(B.get("zaad", 0)), wie.size())]

func _vrij(d, id: String) -> bool:
	return not World.slaapt(id) and str(d.reis_doel).is_empty() and d.opdracht == null \
		and d.route.is_empty()

func _dader() -> String:
	var vast := str(S.get("dader", ""))
	if not vast.is_empty() and vast != _gast_id() and not ctx.state.gast_van(vast).is_empty():
		return vast
	return _gast_id()

# ------------------------------------------------------------------ tekenen

func _zet_plaat(params: Dictionary) -> void:
	ctx.wereld.decor(KAMER, {"id": PLAAT_ID, "model": MODEL,
		"x": PLAAT_X, "z": PLAAT_Z, "y": PLAAT_Y, "params": params})

func _view_neer(fase: String, met_bord: bool) -> void:
	var s := Hits.spot(VIEW_ID)
	if s != null and is_instance_valid(s.knoop) and s.knoop is SnoeperPlaat:
		(s.knoop as SnoeperPlaat).zet(B, fase, met_bord)
		return
	var v := SnoeperPlaat.new()
	v.meet = _view_maat
	v.naast = _bord_naast
	v.zet(B, fase, met_bord)
	ctx.hotspots.maak({"id": VIEW_ID, "kind": "eigen", "knoop": v, "kamer": KAMER,
		"x": PLAAT_X, "z": PLAAT_Z, "y": 30.0, "op": "midden",
		"geen_vlak": true, "vast": true, "prio": 20, "volg": _volg_view()})

func view() -> SnoeperPlaat:
	var s := Hits.spot(VIEW_ID)
	if s == null or not is_instance_valid(s.knoop):
		return null
	return s.knoop as SnoeperPlaat

func _volg_view() -> Callable:
	return func() -> Dictionary:
		if World.px_per_hoogte() <= 0.001 or B.is_empty():
			return {}
		var mid: Vector2 = _view_plek()["mid"]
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

## Where the view stands and how large (the snoeppot's rule): beside, above or
## under the animal and the tray, never over them, the card or the maths bar.
func _view_plek() -> Dictionary:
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
	for vlak in [World.vlak_van_dier(_gast_id()), _plaat_vlak()]:
		var r: Rect2 = vlak
		if r.size.x <= 0.0:
			continue
		opzij = minf(opzij, r.position.x - float(Hits.GAT) * 2.0)
		erboven = minf(erboven, r.position.y - float(Hits.GAT) * 2.0)
		eronder = maxf(eronder, r.end.y + float(Hits.GAT) * 2.0)
	var verhouding := SnoeperPlaat.verhouding(B)
	var cel := SnoeperPlaat.cellen(B)
	var grens := minf(VIEW_MAX, cel.x * VIEW_CEL)
	var plekken := [
		{"waar": "naast", "w": minf(opzij - links, kader.x * VIEW_DEEL), "h": onder - boven,
			"top": boven},
		{"waar": "boven", "w": rechts - links, "h": erboven - boven, "top": boven},
		{"waar": "onder", "w": rechts - links, "h": onder - eronder, "top": eronder},
	]
	var beste: Dictionary = plekken[0]
	var ruw := -INF
	for plek in plekken:
		var b := minf(minf(float(plek["w"]), float(plek["h"]) * VIEW_HOOG_DEEL * verhouding), grens)
		if b > ruw + 0.5:
			ruw = b
			beste = plek
	var breed := clampf(ruw, VIEW_MIN * minf(1.0, verhouding), VIEW_MAX)
	var maat := Vector2(floorf(breed), floorf(breed / verhouding))
	var x := links + maat.x * 0.5
	if str(beste["waar"]) == "onder":
		x = (links + rechts) * 0.5
	return {"mid": Vector2(x, float(beste["top"]) + maat.y * 0.5), "maat": maat,
		"waar": str(beste["waar"])}

## An upright phone: over the whole width, from the top down to the animal of
## the turn.  Only HE stays in sight; the little tray on the table is the thing
## this view shows large, so it may cover that.  The sign with T stands over the
## tray or beside it, whichever gives the biggest cookies.
func _plek_staand() -> Dictionary:
	var vak := Ui.kamer_deel().size - Vector2.ONE * 2.0 * float(Hits.RAND)
	var dier := World.vlak_van_dier(_gast_id())
	if dier.size.x > 0.0:
		vak.y = maxf(VIEW_MIN, dier.position.y - PLAATJE - float(Hits.RAND))
	var cel := 0.0
	var naast := false
	for kant in [false, true]:
		var c := SnoeperPlaat.cellen(B, kant)
		var ruw := minf(VIEW_CEL, minf(vak.x / c.x, vak.y / c.y))
		if ruw > cel + 0.05:
			cel = ruw
			naast = kant
	var maat := (SnoeperPlaat.cellen(B, naast) * cel).floor()
	return {"mid": Vector2(float(Hits.RAND) + vak.x * 0.5, float(Hits.RAND) + maat.y * 0.5),
		"maat": maat, "waar": "staand", "naast": naast}

func _bord_naast() -> bool:
	return not B.is_empty() and bool(_view_plek().get("naast", false))

func _plaat_vlak() -> Rect2:
	var plek := World.decor_plek(PLAAT_ID, KAMER)
	var params: Dictionary = plek.get("params", {}) if not plek.is_empty() else {}
	return World.vlak_van(MODEL, PLAAT_X, PLAAT_Z, PLAAT_Y, params)

func _kaart_ruimte() -> float:
	var h := 0.0
	var k := Hits.spot(KAART_ID)
	if k != null and is_instance_valid(k.knoop) and k.knoop is UiSomkaart:
		h += Ui.kaart_mat(k.knoop as UiSomkaart).y + float(Hits.GAT)
	var st := Hits.spot(STROOK_ID)
	if st != null and is_instance_valid(st.knoop):
		h += (st.knoop as Control).get_combined_minimum_size().y + float(Hits.KLEEF)
	return h

func _view_maat() -> Vector2:
	if B.is_empty():
		return Vector2(VIEW_MIN, VIEW_MIN)
	return _view_plek()["maat"]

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
	print("[probe] snoeper stap=", _stap(), " band=", int(B["band"]), " N=", int(S["N"]),
		" T=", int(B["totaal"]), " weg=", int(B["weg"]), " over=", int(B["over"]),
		" missers=", int(S["missers"]), " ster=", int(S["ster"]))
