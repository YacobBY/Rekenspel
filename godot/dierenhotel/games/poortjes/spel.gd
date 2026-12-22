extends MiniGame
## poortjes — "De poortjes" 🚪, a game of the tuin (golf3, 2026-12-11;
## MINIGAMES-RESEARCH.md §1 #10, the gates part; spec games-g-poortjes.md).
## AN OPERATION AS A THING: a group of S pups waits at a hedge, every gate in
## the hedge carries an operation (`× 8`, `+ 10`, `− 2`), the party table
## behind it a flag with T.  Which gate makes T?  Or: which number belongs in
## the gate?  Groep 5 chains two gates: `6 × 4 __ = 27`.
##
## A turn: the animal of the turn walks to the hedge in the garden; the gates
## come forward LARGE (`PoortjesBord`); one card asks (`beurt.gd`):
##   kies   `🚪 Welke poort maakt er 48?` · `6 __ = 48`, four gates on the strip
##   getal  `🚪 Welk getal hoort in de poort?` · `6 × __ = 42`, a `goed: n` strip
## Wrong: nothing moves, no gate lights up — the animal is disappointed and the
## SAME question stays (`Ui.misser`), no help.  Right: the pups walk through the
## right gate and come out at the party table changed by it, the flag gets its
## number tag, one star for taking part, and a moment later the game closes.
## R1: one maths tap, nothing else to tap.
##
## The save holds only the SEED of the turn (`stand`: gast, dag, N, band, nr,
## stap, missers, ster); the gates are rebuilt with `Beurt.maak`.

const KAMER := "tuin"
const Beurt := preload("res://games/poortjes/beurt.gd")

const MODEL := "poortjes_heg"
const RUST_HEG := "rust_pt_heg"
const HEG_ID := "pt_heg"
const KAART_ID := "pt_som"
const STROOK_ID := "pt_som_keuzes"
const BORD_ID := "pt_bord"
const TAG_ID := "pt_tal"
const LEEG_ID := "pt_leeg"
const TAAK := "poortjes"

## The hedge in the garden (claimed in tmp/golf3/plekken.md: x 72..104,
## z 100..118), the animal of the turn in front of it, to its left.
const HEG_X := 88.0
const HEG_Z := 108.0
const GAST_X := 66.0
const GAST_Z := 112.0
const PLEK_VRIJ := 16.0
## An upright phone (`Ui.staand`): the animal and the hedge stand further to the
## front, on one line at the foot of the room, so the large view gets the height
## over them.
const HEG_STAAND := Vector2(106.0, 97.0)
const GAST_STAAND := Vector2(81.0, 126.0)

const KNOP_HOOG := 16
const KAART_HOOG := 18.0
const TAG_HOOG := 16.0
const BORD_DEEL := 0.62
const BORD_HOOG_DEEL := 0.92
const BORD_MIN := 160.0
const BORD_MAX := 560.0
const TAG_S := 0.3
const AF_S := 2.4
const LEEG_S := 1.8
const BLIJF_S := 1.5

## Test hook: seconds of the walk through the gates are multiplied by this.
var tempo := 1.0

var S: Dictionary = {}
var B: Dictionary = {}
var _kaart = null
var _t0 := 0
var _plek_vast: Dictionary = {}
## The gates of the kies strip as the child sees them now (after a nap: the
## new ones, `Beurt.strook_na_dutje`) — the large view draws THESE, in this
## order (review golf3: after a nap the hedge kept the old four, and the right
## gate was the only one on both).
var _lijst: Array = []
var _uit_kader: Callable = Callable()

# ------------------------------------------------------------- aanmelding

func definitie() -> Dictionary:
	return {
		"naam": "De poortjes",
		"kamer": KAMER,
		"stub": false,
		"hotspot": {"obj": RUST_HEG, "icoon": Beurt.ICOON, "label": Beurt.T_KNOP,
			"hoog": KNOP_HOOG, "rust": RUST_HEG},
		"modellen": {MODEL: Callable(PoortjesModellen, "heg")},
		"rust": [{"id": RUST_HEG, "model": MODEL, "x": HEG_X, "z": HEG_Z}],
		"unlock": func(n: int, _band: int) -> bool: return n >= 1,
		"taak": {"id": TAAK, "icoon": Beurt.ICOON, "tekst": Beurt.T_TAAK, "kamer": KAMER,
			"prio": 6},
	}

static func heg_plek() -> Vector2:
	return HEG_STAAND if Ui.staand() else Vector2(HEG_X, HEG_Z)

static func gast_plek() -> Vector2:
	return GAST_STAAND if Ui.staand() else Vector2(GAST_X, GAST_Z)

# ------------------------------------------------------------ start / stop

func start(_c: SpelCtx) -> void:
	if not Art.heeft_model(MODEL):
		Art.registreer_model(MODEL, Callable(PoortjesModellen, "heg"))
	_zet_heg()
	# the phone was turned: the hedge goes to that layout's place
	_uit_kader = ctx.ui.op_kader(func(_r, _s) -> void: _zet_heg())
	_plek_vast = {}
	_lijst = []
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
	# An open question that had a miss comes back UNCHANGED after any exit
	# (R2): the gates are seeded on the turn's own N, band, day and number.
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
	_kaart = null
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
		var plek := gast_plek()
		if absf(d.x - plek.x) + absf(d.z - plek.y) < PLEK_VRIJ:
			World.solo(id)

func stop() -> void:
	if _uit_kader.is_valid():
		_uit_kader.call()
		_uit_kader = Callable()
	if ctx != null:
		if not S.is_empty():
			ctx.data()["stand"] = S
			State.bewaar()
		World.decor_wis_eigenaar(ctx.id)
	S = {}
	B = {}
	_kaart = null
	_plek_vast = {}
	_lijst = []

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
		"x": heg_plek().x, "z": heg_plek().y, "hoog": 20.0,
		"icoon": Beurt.ICOON_LEEG, "tekst": Beurt.T_LEEG, "prio": 12})
	if not await na(LEEG_S):
		return
	ctx.ui.wolk_weg(LEEG_ID)
	ctx.sluit()

func _nieuwe_stand(g: Dictionary, n: int, band: int, dag: int, nr: int) -> Dictionary:
	return {"gast": str(g.get("id", "")), "dag": dag, "N": n, "band": band, "nr": nr,
		"stap": "som", "missers": 0, "ster": 0}

static func _normaliseer(st: Dictionary) -> Dictionary:
	for k in ["dag", "N", "band", "nr", "missers", "ster"]:
		st[k] = int(st.get(k, 0))
	st["gast"] = str(st.get("gast", ""))
	var stap := str(st.get("stap", "som"))
	st["stap"] = stap if stap in ["som", "af"] else "som"
	return st

## The gates and the question of a turn, from its seed.
static func beurt_uit(st: Dictionary) -> Dictionary:
	return Beurt.maak(int(st.get("N", 1)), int(st.get("band", 4)), int(st.get("dag", 1)),
		int(st.get("nr", 0)))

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

func _begin() -> void:
	if not await ctx.wacht_op(_gast_id(), gast_plek()):
		if actief:
			ctx.sluit.call_deferred()
		return
	if not actief or S.is_empty() or B.is_empty():
		return
	_t0 = Time.get_ticks_msec()
	_toon()
	_houd_bij_de_heg()

func _houd_bij_de_heg() -> void:
	while actief and not S.is_empty():
		if not await na(BLIJF_S):
			return
		if S.is_empty() or _stap() != "som":
			return
		var d = World.dier(_gast_id())
		if d == null or d.kamer != KAMER or not d.route.is_empty():
			continue
		if d.staat in ["sip", "blij", "eet", "slaap", "pose", "loop"]:
			continue
		if Ui.staand() and str(d.staat) == "wacht" \
				and Vector2(d.x, d.z).distance_to(gast_plek()) <= 2.0:
			# an upright phone: strolling off for a moment is out of the picture
			# there, so his wait is renewed
			ctx.wereld.blijf(_gast_id(), "wacht")
			continue
		var plek := gast_plek()
		if absf(d.x - plek.x) + absf(d.z - plek.y) > 2.0:
			ctx.wereld.ga(_gast_id(), plek.x, plek.y, "wacht")

# ------------------------------------------------------------------ de beurt

## The view and the card, built once per turn: a miss changes nothing on it.
func _toon() -> void:
	if not actief or S.is_empty() or B.is_empty():
		return
	var keuzes: Array = []
	if str(B["soort"]) == "kies" and _stap() == "som":
		keuzes = _keuzes(Ui.dutje_wissel(KAART_ID))
	_bord_neer()
	if _kaart != null or _stap() != "som":
		return
	var o := {"id": KAART_ID, "kamer": KAMER, "hoog": KAART_HOOG, "icoon": Beurt.ICOON,
		"regel": str(B["vraag"]), "dier": _gast_id(), "titel": Beurt.T_TITEL}
	if str(B["soort"]) == "kies":
		o["reken"] = true
		o["keuze_titel"] = Beurt.T_KEUZE_TITEL
		o["keuzes"] = keuzes
		# after a nap against guessing: three new wrong gates beside the right
		# one — and the hedge in the large view shows those same gates
		o["dutje_keuzes"] = func(wissel: int) -> Array:
			var nieuw := _keuzes(wissel)
			var bord := _bord()
			if bord != null:
				bord.zet(_bord_b(), false)
			return nieuw
	else:
		var g: Dictionary = B["getal"]
		o["goed"] = int(g["goed"])
		o["min"] = int(g["min"])
		o["max"] = 2
		o["max_getal"] = int(g["max"])
		o["liever"] = g["liever"]
		# the place of the right number on the strip comes from the seed: the
		# plus-slip is always far above, so without it the right one was never
		# the largest (verifier golf3)
		o["spreid"] = true
		o["keuze_titel"] = "kies een getal"
		# the strip's seed is the turn's own day, not today's (R2)
		o["zaad"] = strook_zaad(int(S["dag"]), int(S["nr"]))
		o["on_ok"] = _getal
	_kaart = ctx.ui.somkaart(HEG_ID, str(B["som"]), o)
	_meld()

## The seed of the getal strip: the turn's own day and number (R2).
static func strook_zaad(dag: int, nr: int) -> int:
	return (hash(KAART_ID) % 100003) + dag * 17 + nr * 7

## The four gates of the strip, in the turn's own order; after `wissel` naps
## three new wrong ones (`Beurt.strook_na_dutje`), the same after a reload.
## Remembered in `_lijst`: the large view draws the same gates.
func _keuzes(wissel := 0) -> Array:
	var lijst: Array = B["poorten"] if wissel <= 0 else Beurt.strook_na_dutje(B, wissel)
	_lijst = lijst.duplicate(true)
	var uit: Array = []
	for p in lijst:
		var poort: Dictionary = p
		var t := Beurt.tekst(poort)
		uit.append({"id": "p%d" % uit.size(), "icoon": Beurt.ICOON, "tekst": t,
			"kort": t, "titel": t,
			"kies": func(_k, k) -> void: _kies_poort(poort, k)})
	return uit

## A gate tapped.  Wrong: the animal is disappointed (`Ui.misser`), nothing
## moves, the same question stays.  Right: the pups go through.
func _kies_poort(poort: Dictionary, k) -> void:
	if k == null or k.pauze or S.is_empty() or B.is_empty() or _stap() != "som":
		return
	if Beurt.uitkomst(B, poort) != int(B["doel"]):
		S["missers"] = int(S["missers"]) + 1
		ctx.snd.zacht()
		ctx.ui.misser(k, _gast_id())
		_bewaar()
		print("[probe] poortjes=mis poort=", Beurt.tekst(poort), " missers=", int(S["missers"]))
		_meld()
		return
	ctx.reken_goed()
	_plek_vast = _bord_plek()
	k.klaar()
	k.som(str(B["som"]).replace(Beurt.GAT, Beurt.tekst(poort)))
	_klaar()

## The number in the gate (`goed: n` strip): `Ui` already showed the miss or
## paid the right answer back.
func _getal(n, k) -> void:
	if n == null or S.is_empty() or B.is_empty() or _stap() != "som":
		return
	if int(n) != int((B["getal"] as Dictionary)["goed"]):
		S["missers"] = int(S["missers"]) + 1
		ctx.snd.zacht()
		_bewaar()
		print("[probe] poortjes=mis getal=", int(n), " missers=", int(S["missers"]))
		_meld()
		return
	_plek_vast = _bord_plek()
	if k != null:
		k.zet(str(int(n)))
		k.klaar()
	_klaar()

## Right: the adaptive signal, one star for taking part, the pups walk through,
## THEN the number tag on the hedge — and a moment later it closes.
func _klaar() -> void:
	S["stap"] = "af"
	ctx.state.tel(int(S["missers"]) == 0, Time.get_ticks_msec() - _t0)
	ctx.data()["beurt_nr"] = int(S["nr"]) + 1
	if int(S["ster"]) == 0:
		S["ster"] = 1
		ctx.taak_klaar(TAAK)
	ctx.snd.ja()
	_bewaar()
	var bord := _bord()
	if bord != null:
		bord.zet(_bord_b(), false)
		bord.loop()
	ctx.snd.hup()
	_meld()
	var wacht := TAG_S if Ui.rust_modus() else PoortjesBord.LOOP_S * tempo + TAG_S
	if not await na(wacht):
		return
	if not _nog_af():
		return
	if bord != null and is_instance_valid(bord):
		bord.voort = 1.0
	# an upright phone has no room for it beside the bubble (it hung behind it):
	# the bubble and the flag on the large view say the same number
	if not Ui.staand():
		ctx.ui.getal_tag(HEG_ID, int(B["doel"]), {"id": TAG_ID, "kamer": KAMER, "y": TAG_HOOG,
			"titel": "pups"})
	var heg := heg_plek()
	var feest := {"id": "pt_feest", "kamer": KAMER, "op": "aan", "x": heg.x, "z": heg.y,
		"hoog": 22.0, "icoon": Beurt.ICOON_AF, "tekst": Beurt.af(B), "prio": 12}
	if Ui.staand():
		# over the hedge, right of the animal: "at" the hedge has no room there
		# and the bubble landed on the animal
		feest["op"] = "midden"
		feest["volg"] = _volg_feest
	ctx.ui.wolk(feest)
	var d = World.dier(_gast_id())
	if d != null:
		ctx.wereld.mood(_gast_id(), "blij")
	if not await na(AF_S):
		return
	if not _nog_af():
		return
	ctx.sluit()

## The middle of the strip under the large view, at the right edge of the room.
func _volg_feest() -> Dictionary:
	var deel := Ui.kamer_deel().size
	var maat := Vector2(170.0, 52.0)
	var s := Hits.spot("pt_feest")
	if s != null and is_instance_valid(s.knoop):
		maat = s.knoop.call("inhoud_maat")
	var plek := _bord_plek()
	var onder: float = (plek["mid"] as Vector2).y + (plek["maat"] as Vector2).y * 0.5
	var uit := _wereldpunt(Vector2(deel.x - float(Hits.RAND) - maat.x * 0.5, (onder + deel.y) * 0.5))
	# its tail points at the party table in the large view
	uit["vlak"] = Rect2((plek["mid"] as Vector2) - Vector2(1.0, (plek["maat"] as Vector2).y * 0.3),
		Vector2(2.0, 2.0))
	return uit

func _nog_af() -> bool:
	return actief and not S.is_empty() and _stap() == "af"

# ------------------------------------------------------------------ tekenen

func _zet_heg() -> void:
	var p := heg_plek()
	ctx.wereld.decor(KAMER, {"id": HEG_ID, "model": MODEL, "x": p.x, "z": p.y})

func _bord_neer() -> void:
	var af := _stap() == "af"
	var s := Hits.spot(BORD_ID)
	if s != null and is_instance_valid(s.knoop) and s.knoop is PoortjesBord:
		(s.knoop as PoortjesBord).zet(_bord_b(), af)
		return
	var bord := PoortjesBord.new()
	bord.meet = _bord_maat
	bord.zet(_bord_b(), af)
	ctx.hotspots.maak({"id": BORD_ID, "kind": "eigen", "knoop": bord, "kamer": KAMER,
		"x": HEG_X, "z": HEG_Z, "y": 30.0, "op": "midden",
		"geen_vlak": true, "vast": true, "prio": 20, "volg": _volg_bord()})

## The turn as the large view draws it: the kies gates in the order (and, after
## a nap, the choice) of the strip on screen.
func _bord_b() -> Dictionary:
	if _lijst.is_empty() or str(B.get("soort", "")) != "kies":
		return B
	var b := B.duplicate(true)
	b["poorten"] = _lijst.duplicate(true)
	b["goed"] = _lijst.find(B["poort"])
	return b

## The gates the large view shows now (texts, left to right) — for the tests.
func bord_teksten() -> Array:
	var uit: Array = []
	var bord := _bord()
	if bord == null:
		return uit
	for g in PoortjesBord.poorten(bord._b, false):
		uit.append(str((g as Dictionary)["tekst"]))
	return uit

func _bord() -> PoortjesBord:
	var s := Hits.spot(BORD_ID)
	if s == null or not is_instance_valid(s.knoop):
		return null
	return s.knoop as PoortjesBord

func _volg_bord() -> Callable:
	return func() -> Dictionary:
		if World.px_per_hoogte() <= 0.001 or B.is_empty():
			return {}
		var mid: Vector2 = _bord_plek()["mid"]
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

## Where the view stands and how large, in frame units: {mid, maat, waar}.  It
## never covers the animal of the turn or the hedge, nor the maths bar (or the
## floating card and its strip): beside them, above them or under them — the
## place with the biggest view wins.
func _bord_plek() -> Dictionary:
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
	var opzij := rechts
	var erboven := onder
	var eronder := boven
	for vlak in [World.vlak_van_dier(_gast_id()), _heg_vlak()]:
		var r: Rect2 = vlak
		if r.size.x <= 0.0:
			continue
		opzij = minf(opzij, r.position.x - float(Hits.GAT) * 2.0)
		erboven = minf(erboven, r.position.y - float(Hits.GAT) * 2.0)
		eronder = maxf(eronder, r.end.y + float(Hits.GAT) * 2.0)
	var verhouding := PoortjesBord.verhouding(B)
	var plekken := [
		{"waar": "naast", "w": minf(opzij - links, kader.x * BORD_DEEL), "h": onder - boven,
			"top": boven},
		{"waar": "boven", "w": rechts - links, "h": erboven - boven, "top": boven},
		{"waar": "onder", "w": rechts - links, "h": onder - eronder, "top": eronder},
	]
	var beste: Dictionary = plekken[0]
	var ruw := -INF
	for plek in plekken:
		var b := minf(minf(float(plek["w"]), float(plek["h"]) * BORD_HOOG_DEEL * verhouding), BORD_MAX)
		if b > ruw + 0.5:
			ruw = b
			beste = plek
	var breed := clampf(ruw, BORD_MIN, BORD_MAX)
	var maat := Vector2(floorf(breed), floorf(breed / verhouding))
	var x := links + maat.x * 0.5
	if str(beste["waar"]) != "naast":
		x = (links + rechts) * 0.5
	return {"mid": Vector2(x, float(beste["top"]) + maat.y * 0.5), "maat": maat,
		"waar": str(beste["waar"])}

func _heg_vlak() -> Rect2:
	var p := heg_plek()
	return World.vlak_van(MODEL, p.x, p.y, 0.0, {})

func _kaart_ruimte() -> float:
	var h := 0.0
	var k := Hits.spot(KAART_ID)
	if k != null and is_instance_valid(k.knoop) and k.knoop is UiSomkaart:
		h += Ui.kaart_mat(k.knoop as UiSomkaart).y + float(Hits.GAT)
	var st := Hits.spot(STROOK_ID)
	if st != null and is_instance_valid(st.knoop):
		h += (st.knoop as Control).get_combined_minimum_size().y + float(Hits.KLEEF)
	return h

func _bord_maat() -> Vector2:
	if B.is_empty():
		return Vector2(BORD_MIN, BORD_MIN)
	return _bord_plek()["maat"]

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
	# the answer only once it was given: a player reading the console may not
	# find it while the question is open (review golf3)
	var goed := ""
	if _stap() == "af":
		if str(B["soort"]) == "kies":
			goed = " goed=" + Beurt.tekst(B["poort"])
		else:
			goed = " goed=" + str(int((B["getal"] as Dictionary)["goed"]))
	print("[probe] poortjes stap=", _stap(), " band=", int(B["band"]), " N=", int(S["N"]),
		" soort=", str(B["soort"]), " som=", str(B["som"]), goed,
		" missers=", int(S["missers"]), " ster=", int(S["ster"]))
