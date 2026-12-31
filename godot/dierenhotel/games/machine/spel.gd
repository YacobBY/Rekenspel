extends MiniGame
## machine — "De gekke wasmachine" 🧦, a game of the wasserij (golf 3,
## 2026-12-11; games-g-machine.md): A FUNCTION MACHINE.
##
## The first washing machine of the wasserij does the same thing with every
## pile of socks: its rule.  A turn: the animal of the turn walks up to the
## machine; the machine comes forward LARGE (`MachineBord`) with two example
## slips that stay on it (`3 → 21`, `5 → 35`) and a third pile in the funnel
## (`8 → ?`).  The card asks `🧦 Wat komt eruit als er 8 ingaan?` with four
## numbers of its own (`beurt.gd`): the answer and three classic slips.
## Groep 5 also turns the machine round: `🧦 Wat gaat erin als er 56 uitkomen?`.
## Right: the drum turns, the sign shows the rule, the basket gets its number,
## the animal is happy; one star for taking part, then it closes.  Wrong: the
## machine wobbles (the same to both sides), nothing comes out, the animal is
## disappointed and the SAME question stays (`Ui.misser`), no help.
## R1: one maths tap, no other.  The save holds only the turn's seed (`stand`:
## gast, N, band, dag, nr, missers, ster): the machine and the strip are
## rebuilt with `MachineBeurt.maak`.

const KAMER := "wasserij"
const Beurt := preload("res://games/machine/beurt.gd")

const MACHINE := "wasmachine"     ## the room's first washing machine (x 14, z 7)
const MACHINE_X := 14.0
const MACHINE_Z := 7.0
const KAART_ID := "ma_som"
const STROOK_ID := "ma_som_keuzes"
const BORD_ID := "ma_bord"
const LEEG_ID := "ma_leeg"
const TAAK := "machine"

## The animal of the turn: in front of the machine, a little to the right, so
## he never hides its door.
const GAST_X := 24.0
const GAST_Z := 22.0
const PLEK_VRIJ := 14.0
## ... on an upright phone in the front of the room: the view gets the whole
## width over his head (beside the machine it was 180 wide, its numbers 10 px).
const GAST_STAAND := Vector2(56, 80)
const DIER_HOOG := 30.0
## The camera on an upright phone (2026-12-29, the laundry got a core and is
## drawn a third larger): the core's width as while walking, but so far down
## that he stands at the foot of the room part — the view over his head keeps
## the height it had when the room was small (`World.zet_dichtbij`).
const DICHTBIJ := {"van": Vector2(-2, -2), "tot": Vector2(90, 58), "hoog": 61.5}

const KNOP_HOOG := 20
const KAART_HOOG := 22.0
const BORD_DEEL := 0.62
const BORD_HOOG_DEEL := 0.92
const BORD_MIN := 170.0
const BORD_MAX := 560.0
const AF_S := 2.4
const LEEG_S := 1.8
const BLIJF_S := 1.5

var S: Dictionary = {}
var B: Dictionary = {}
var _kaart = null
var _t0 := 0
var _plek_vast: Dictionary = {}

# ------------------------------------------------------------- aanmelding

func definitie() -> Dictionary:
	return {
		"naam": Beurt.T_NAAM,
		"kamer": KAMER,
		"stub": false,
		"hotspot": {"obj": MACHINE, "icoon": Beurt.ICOON, "label": Beurt.T_KNOP,
			"hoog": KNOP_HOOG},
		"dichtbij": DICHTBIJ,
		"unlock": func(n: int, _band: int) -> bool: return n >= 1,
		"taak": {"id": TAAK, "icoon": Beurt.ICOON, "tekst": Beurt.T_TAAK, "kamer": KAMER,
			"prio": 6},
	}

# ------------------------------------------------------------ start / stop

func start(_c: SpelCtx) -> void:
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
	# R2: an open question that had a miss comes back UNCHANGED after any exit
	# (another day, N or band, the animal switch): the machine is seeded on the
	# turn's own N, band, day and number.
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
		var plek := _gast_plek()
		if absf(d.x - plek.x) + absf(d.z - plek.y) < PLEK_VRIJ:
			World.solo(id)

func stop() -> void:
	if ctx != null:
		if not S.is_empty():
			ctx.data()["stand"] = S
			State.bewaar()
	S = {}
	B = {}
	_kaart = null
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
		"x": MACHINE_X, "z": MACHINE_Z, "hoog": 24.0,
		"icoon": "🛏", "tekst": Beurt.T_LEEG, "prio": 12})
	if not await na(LEEG_S):
		return
	ctx.ui.wolk_weg(LEEG_ID)
	ctx.sluit()

func _nieuwe_stand(g: Dictionary, n: int, band: int, dag: int, nr: int) -> Dictionary:
	return {"gast": str(g.get("id", "")), "dag": dag, "N": n, "band": band, "nr": nr,
		"stap": "som", "missers": 0, "ster": 0}

## A turn that came through the save is JSON: every number a float.
static func _normaliseer(st: Dictionary) -> Dictionary:
	for k in ["dag", "N", "band", "nr", "missers", "ster"]:
		st[k] = int(st.get(k, 0))
	st["gast"] = str(st.get("gast", ""))
	var stap := str(st.get("stap", "som"))
	st["stap"] = stap if stap in ["som", "af"] else "som"
	return st

## The machine and the question of a turn, from its own N, band, day, number.
static func _beurt_uit(st: Dictionary) -> Dictionary:
	return Beurt.maak(int(st.get("N", 1)), int(st.get("band", 4)), int(st.get("dag", 1)),
		int(st.get("nr", 0)))

## A saved question that was already answered wrong at least once (R2).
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

## Where the animal of the turn stands.
func _gast_plek() -> Vector2:
	return GAST_STAAND if Ui.staand() else Vector2(GAST_X, GAST_Z)

func _begin() -> void:
	if not await ctx.wacht_op(_gast_id(), _gast_plek()):
		if actief:
			ctx.sluit.call_deferred()
		return
	if not actief or S.is_empty() or B.is_empty():
		return
	_t0 = Time.get_ticks_msec()
	_toon()
	_houd_bij_de_machine()

func _houd_bij_de_machine() -> void:
	while actief and not S.is_empty():
		if not await na(BLIJF_S):
			return
		if S.is_empty() or (_stap() != "som" and not Ui.staand()):
			return
		var d = World.dier(_gast_id())
		if d == null or d.kamer != KAMER or not d.route.is_empty():
			continue
		if Ui.staand():
			_houd_staand(d)
			continue
		if d.staat in ["sip", "blij", "eet", "slaap", "pose", "loop"]:
			continue
		var plek := _gast_plek()
		if absf(d.x - plek.x) + absf(d.z - plek.y) > 2.0:
			ctx.wereld.ga(_gast_id(), plek.x, plek.y, "wacht")

## On an upright phone the large view hangs over the room behind him, so he may
## not stroll off, not even a few steps (he ended up behind it): on his way to
## somewhere else he turns back, and he is told to wait again before he gets
## the idea — also while the answer is shown.
var _thuis_n := 0

func _houd_staand(d) -> void:
	if d.staat in ["sip", "blij", "eet", "slaap", "pose"]:
		return
	_thuis_n += 1
	var plek := _gast_plek()
	var doel := plek
	if not (d.punten as Array).is_empty():
		doel = d.punten[(d.punten as Array).size() - 1]
	var thuis: bool = absf(d.x - plek.x) + absf(d.z - plek.y) <= 2.0
	if doel.distance_to(plek) > 2.0 or (not thuis and d.staat != "loop") \
			or (thuis and d.staat == "wacht" and _thuis_n % 4 == 0):
		ctx.wereld.ga(_gast_id(), plek.x, plek.y, "wacht")

# ------------------------------------------------------------------ de beurt

## The machine's view and the card, built once per turn: a miss changes
## nothing on it (same four numbers in the same order).
func _toon() -> void:
	if not actief or S.is_empty() or B.is_empty():
		return
	_bord_neer()
	if _kaart != null or _stap() != "som":
		return
	_kaart = ctx.ui.somkaart(MACHINE, "", {
		"id": KAART_ID, "kamer": KAMER, "hoog": KAART_HOOG, "icoon": Beurt.ICOON,
		"regel": str(B["regel"]), "reken": true, "dier": _gast_id(),
		"titel": "de wasmachine", "keuze_titel": Beurt.T_STROOK,
		"keuzes": _keuzes(Ui.dutje_wissel(KAART_ID)),
		"dutje_keuzes": func(wissel: int) -> Array: return _keuzes(wissel),
		# the answer is a number: written or said where the board has room
		# (`Ui.somkaart`, `schrijf`); the same judge as the four buttons
		"schrijf": {"goed": int(B["goed"]), "kies": func(n: int, k) -> void: _kies(n, k)},
	})
	_meld()

## The four numbers of the turn as the strip's buttons, in the turn's own
## order; after `wissel` naps three new slips (`Beurt.keuzes_na_dutje`).
func _keuzes(wissel := 0) -> Array:
	var uit: Array = []
	for g in Beurt.keuzes_na_dutje(B, wissel):
		var getal := int(g)
		uit.append({"id": "n%d" % getal, "icoon": Beurt.ICOON, "tekst": str(getal),
			"kort": str(getal), "titel": str(getal),
			"kies": func(_k, k) -> void: _kies(getal, k)})
	return uit

## One tap on the strip.  Wrong: the machine wobbles, nothing comes out, the
## animal is disappointed (`Ui.misser`), the same question stays.  Right: the
## drum turns and the answer appears.
func _kies(getal: int, k) -> void:
	if k == null or k.pauze or S.is_empty() or B.is_empty() or _stap() != "som":
		return
	if not Beurt.keur(B, getal):
		S["missers"] = int(S["missers"]) + 1
		ctx.snd.zacht()
		ctx.ui.misser(k, _gast_id())
		var bord := _bord()
		if bord != null:
			bord.wiebel()
		_bewaar()
		_meld()
		return
	ctx.reken_goed()
	_plek_vast = _bord_plek()
	k.klaar()
	k.som(str(getal))
	_klaar()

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
		bord.draai_af()
	ctx.snd.bubbel()
	ctx.wereld.spetter(KAMER, MACHINE_X, MACHINE_Z + 6.0, 6, Color("#E6F6FB"), true, 14.0)
	_meld()
	var wacht := 0.2 if Ui.rust_modus() else MachineBord.DRAAI_S
	if not await na(wacht):
		return
	if not _nog_af():
		return
	ctx.wereld.mood(_gast_id(), "blij")
	if not await na(AF_S):
		return
	if not _nog_af():
		return
	ctx.sluit()

func _nog_af() -> bool:
	return actief and not S.is_empty() and _stap() == "af"

# ------------------------------------------------------------------ het bord

func _bord_neer() -> void:
	var klaar := _stap() == "af"
	var s := Hits.spot(BORD_ID)
	if s != null and is_instance_valid(s.knoop) and s.knoop is MachineBord:
		(s.knoop as MachineBord).zet(B, klaar)
		return
	var bord := MachineBord.new()
	bord.meet = _bord_maat
	bord.zet(B, klaar)
	ctx.hotspots.maak({"id": BORD_ID, "kind": "eigen", "knoop": bord, "kamer": KAMER,
		"x": MACHINE_X, "z": MACHINE_Z, "y": 30.0, "op": "midden",
		"geen_vlak": true, "vast": true, "prio": 20, "volg": _volg_bord()})

func _bord() -> MachineBord:
	var s := Hits.spot(BORD_ID)
	if s == null or not is_instance_valid(s.knoop):
		return null
	return s.knoop as MachineBord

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

## Where the view stands and how large, in frame units: {mid, maat, waar}.
## It never covers the animal of the turn or the machine, nor the maths bar
## (or the floating card and its strip): beside them on the right, above them
## or under them — the largest wins (the shape of `snoeppot`'s glass).
func _bord_plek() -> Dictionary:
	if not _plek_vast.is_empty():
		return _plek_vast
	if Ui.staand():
		return _bord_plek_staand()
	var kader := World.speel_rect().size
	var boven := float(Hits.RAND)
	var onder := kader.y - float(Hits.RAND)
	if Ui.balk_aan():
		onder = kader.y - Ui.balk_kost() - float(Hits.GAT)
	else:
		onder -= _kaart_ruimte()
	var links := float(Hits.RAND)
	var rechts := kader.x - float(Hits.RAND)
	var opzij := links         # the left edge of a view beside them (on the right)
	var erboven := onder
	var eronder := boven
	for vlak in [World.vlak_van_dier(_gast_id()), _machine_vlak()]:
		var r: Rect2 = vlak
		if r.size.x <= 0.0:
			continue
		opzij = maxf(opzij, r.end.x + float(Hits.GAT) * 2.0)
		erboven = minf(erboven, r.position.y - float(Hits.GAT) * 2.0)
		eronder = maxf(eronder, r.end.y + float(Hits.GAT) * 2.0)
	var v := MachineBord.VERHOUDING
	var plekken := [
		{"waar": "naast", "l": opzij, "w": minf(rechts - opzij, kader.x * BORD_DEEL),
			"h": onder - boven, "top": boven},
		{"waar": "boven", "l": links, "w": rechts - links, "h": erboven - boven, "top": boven},
		{"waar": "onder", "l": links, "w": rechts - links, "h": onder - eronder, "top": eronder},
	]
	var beste: Dictionary = plekken[0]
	var ruw := -INF
	for plek in plekken:
		var b := minf(minf(float(plek["w"]), float(plek["h"]) * BORD_HOOG_DEEL * v), BORD_MAX)
		if b > ruw + 0.5:
			ruw = b
			beste = plek
	var breed := clampf(ruw, BORD_MIN, BORD_MAX)
	var maat := Vector2(floorf(breed), floorf(breed / v))
	var x := float(beste["l"]) + maat.x * 0.5
	if str(beste["waar"]) != "naast":
		x = (links + rechts) * 0.5
	return {"mid": Vector2(x, float(beste["top"]) + maat.y * 0.5), "maat": maat,
		"waar": str(beste["waar"])}

## On an upright phone: over the head of the animal of the turn, as large as the
## width and that height allow, in the middle of it.  Over the room's own
## machine: the view IS that machine.  Worked out from his place, not from his
## pose, so a wag of his tail never moves it.
func _bord_plek_staand() -> Dictionary:
	var kamer := Ui.kamer_deel().size
	var rand := float(Hits.RAND)
	var kop: float = World.mik_punt(GAST_STAAND.x, GAST_STAAND.y, DIER_HOOG).y
	var hoog := clampf(kop, rand, kamer.y) - 2.0 * rand
	var breed := clampf(minf(kamer.x - 2.0 * rand, hoog * MachineBord.VERHOUDING), BORD_MIN, BORD_MAX)
	var maat := Vector2(floorf(breed), floorf(breed / MachineBord.VERHOUDING))
	return {"mid": Vector2(kamer.x * 0.5, rand + hoog * 0.5), "maat": maat, "waar": "boven"}

func _machine_vlak() -> Rect2:
	return World.vlak_van(MACHINE, MACHINE_X, MACHINE_Z, 0.0, {})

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
		return Vector2(BORD_MIN, BORD_MIN / MachineBord.VERHOUDING)
	return _bord_plek()["maat"]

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
	print("[probe] machine stap=", _stap(), " band=", int(B["band"]), " N=", int(S["N"]),
		" soort=", str(B["soort"]), " goed=", int(B["goed"]), " keuzes=", str(B["keuzes"]),
		" missers=", int(S["missers"]), " ster=", int(S["ster"]))
