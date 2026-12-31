extends MiniGame
## Schooltje spelen 🎒 — de muziekkamer (2026-12-27; spec:
## .fanout/specs/godot/games-h-schooltje.md; shape copied from `groei`).
##
## On the left wall of the muziekkamer hangs a chalkboard.  The animals play
## school: the pupil of the turn stands at the board, and the CHILD WRITES the
## answers with a finger (`UiSchrijfvlak`, the idea of Leesspel and Baab):
##   1. The pupil walks to the board.  The big board (`SchooltjeBord`,
##      `kind: "eigen"`) shows the first sum in chalk with empty boxes behind it.
##   2. The card says "🎒 Schrijf het antwoord op het bord".  The child writes a
##      digit per box; the board reads it by itself, there is no "ready" button.
##   3. Another number: the pupil sulks (`Ui.misser`, `🔄 Nog een keer`), the
##      board shows for a moment what it read and wipes itself; the SAME sum
##      stays.  A box the board cannot read wipes itself and is NOT a miss.
##   4. The answer: it stands there in gold, a star of the lesson lights up, and
##      the next sum comes — three in a lesson.
##   5. After the third the three sums stand on the board with their answers and
##      the teacher's curl; the star, and a moment later the game closes itself.
##
## Maths first (R1): every interaction of the child is a written answer — reken
## 3, spel 0; the walking and the closing come by themselves.  The turn lives in
## `ctx.data()["stand"]`; an open sum comes back unchanged after any exit (R2:
## the turn is rebuilt from its own N, band, day and number).  `beurt_nr` in the
## save drawer counts the finished turns, so a second turn on one day is another.

const KAMER := "muziekkamer"
const Beurt := preload("res://games/schooltje/beurt.gd")
const Modellen := preload("res://games/schooltje/modellen.gd")

## The board on the left wall (x = 0), between the conductor's corner and the
## music box's table; its foot this high.
const BORD_X := 1.0
const BORD_Z := 62.0
const BORD_Y := 18.0
## The pupil stands in front of the board, in the lane between the wall and the
## stage's mat (x 22 …).
const GAST_X := 13.0
const GAST_Z := 64.0

const RUST := "sc_rust"
const DECOR_ID := "sc_bord"
const KAART_ID := "sc_kaart"
const BORD_ID := "sc_groot"
const VLAK_ID := "sc_vlak"   ## the slate in the panel of an upright phone
const LEEG_ID := "sc_leeg"
const MODEL := "schooltje_bordz"
const BRON := "schooltje:schrijf"

const KAART_HOOG := 10.0
const GROOT_HOOG := 20.0

const SOM_S := 1.1           ## a right answer stands in gold this long, then the next sum
const AF_S := 3.6            ## the full board is readable this long before it closes
const LEEG_S := 1.8
const BLIJF_S := 1.5         ## how often the pupil is looked at

const STAPPEN := ["s0", "s1", "s2", "af"]

var S: Dictionary = {}
var B: Dictionary = {}
var _kaart = null            ## Ui.Kaart
var _kaart_stap := ""
var _t0 := 0
var _toont := ""             ## the step the big board shows (it lags a right answer by SOM_S)
var _vlak_stap := ""         ## the step the slate in the panel was asked for

# ------------------------------------------------------------- aanmelding

func definitie() -> Dictionary:
	# None of these may touch `self` (architecture.md §6.1).
	var kan := func(s: Dictionary) -> bool:
		for g in s.get("gasten", []):
			if not str(g.get("bed", "")).is_empty():
				return true
		return false
	return {
		"naam": Beurt.NAAM,
		"kamer": KAMER,
		# an upright phone: worked out so that the pupil lands in the lower left
		# corner of the room part, twice as big as in the whole room; the board
		# has everything right of him
		"dichtbij": {"van": Vector2(-26.0, 12.0), "tot": Vector2(44.0, 45.0), "hoog": 39.5},
		"stub": false,
		# the button hangs on the board on the wall itself
		"hotspot": {"obj": RUST, "icoon": Beurt.ICOON, "label": Beurt.KNOP, "hoog": 30,
			"rust": RUST},
		"modellen": Modellen.tabel(),
		"rust": [{"id": RUST, "model": MODEL, "x": BORD_X, "z": BORD_Z, "y": BORD_Y,
			"ver": true, "params": {}}],
		"unlock": func(n: int, _band: int) -> bool: return n >= 1,
		"kan": kan,
		"taak": {"id": "schooltje", "icoon": Beurt.ICOON, "tekst": Beurt.TAAK,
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
	# An open sum that had a miss comes back UNCHANGED after any exit (R2): the
	# turn is rebuilt from its own day, N, band and number.
	if open_vraag(S):
		hervat = true
		if g.is_empty() and wil.is_empty():
			S["gast"] = _kies_leerling(kies, dag, n)
	if hervat and not wil.is_empty() and wil != _gast_id():
		# another animal on the game bar takes over the turn as it stands: a sum
		# already written is not asked again
		weg = _gast_id()
		S["gast"] = wil
	if not hervat:
		var nr := int(d.get("beurt_nr", 0))
		S = _nieuwe_stand(wil if not wil.is_empty() else _kies_leerling(kies, dag, n), n, band, dag, nr)
	d["stand"] = S
	ctx.speelt(_gast_id())
	B = Beurt.maak(int(S["N"]), int(S["band"]), int(S["dag"]), int(S["nr"]))
	_t0 = Time.get_ticks_msec()
	_kaart = null
	_kaart_stap = ""
	_toont = _stap()
	_vlak_stap = ""
	_zet_decor()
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
	_toont = ""
	_vlak_stap = ""

func _kandidaten() -> Array:
	var uit: Array = []
	for g in ctx.state.s["gasten"]:
		if not str(g.get("bed", "")).is_empty():
			uit.append(g)
	return uit

## Who may be the pupil when the child chooses on the game bar: everyone with a
## bed.
func spelers() -> Array:
	var uit: Array = []
	for g in _kandidaten():
		uit.append(str(g.get("id", "")))
	return uit

static func _kies_leerling(kies: Array, dag: int, n: int) -> String:
	return str((kies[(dag * 3 + n) % kies.size()] as Dictionary).get("id", ""))

func _meld_leeg() -> void:
	ctx.ui.wolk({"id": LEEG_ID, "kamer": KAMER, "op": "aan",
		"x": BORD_X, "z": BORD_Z, "hoog": 34.0,
		"icoon": "🛏", "tekst": Beurt.T_LEEG, "prio": 12})
	if not await na(LEEG_S):
		return
	ctx.ui.wolk_weg(LEEG_ID)
	ctx.sluit()

func _nieuwe_stand(gast: String, n: int, band: int, dag: int, nr: int) -> Dictionary:
	return {"gast": gast, "dag": dag, "N": n, "band": band, "nr": nr, "stap": "s0",
		"pog": 0, "missers": 0, "vaag": 0, "ster": 0}

static func _normaliseer(st: Dictionary) -> Dictionary:
	for k in ["dag", "N", "band", "nr", "pog", "missers", "vaag", "ster"]:
		st[k] = int(st.get(k, 0))
	st["gast"] = str(st.get("gast", ""))
	var stap := str(st.get("stap", "s0"))
	st["stap"] = stap if stap in STAPPEN else "s0"
	return st

## A saved turn whose sum is still asked and was already answered wrong: it may
## not be swapped for an easier or a fresh one (R2).
static func open_vraag(st: Dictionary) -> bool:
	return not st.is_empty() and str(st.get("stap", "")) != "af" \
		and str(st.get("stap", "")) in STAPPEN and int(st.get("pog", 0)) > 0

func _stap() -> String:
	return str(S.get("stap", ""))

func _gast_id() -> String:
	return str(S.get("gast", ""))

## 0, 1, 2 for a sum; 3 when the lesson is over.
static func stap_nr(stap: String) -> int:
	return maxi(0, STAPPEN.find(stap))

func _bewaar() -> void:
	if ctx != null and not S.is_empty():
		ctx.data()["stand"] = S
		State.bewaar()

# ---------------------------------------------------------------- de leerling

## Where the pupil stands for the whole turn.
static func gast_plek() -> Vector2:
	return Vector2(GAST_X, GAST_Z)

## The pupil first, then the sum: the board hangs there anyway; the card and the
## big board come the moment the pupil stands in front of it.
func _begin() -> void:
	if not await ctx.wacht_op(_gast_id(), gast_plek()):
		if actief:
			ctx.sluit.call_deferred()
		return
	if not actief or S.is_empty() or B.is_empty():
		return
	_kaart_neer()
	_teken()
	_houd_bij()

## The pupil stays at the board for the whole turn (a waiting guest starts to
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

## The sum of step `stap`: {som, goed, soort}; {} when the lesson is over.
func som(stap: String = "") -> Dictionary:
	var s := _stap() if stap.is_empty() else stap
	if B.is_empty() or s == "af" or not (s in STAPPEN):
		return {}
	return (B["sommen"] as Array)[stap_nr(s)]

## The answer the sum of this step wants.
func goed() -> int:
	return int(som().get("goed", 0))

## The card: one for the three sums ("schrijf het antwoord"), one for the end.
## It has no strip and no box — the answer is written on the board — and it is a
## maths card all the same (`reken: true`): the room bar and the doors make way.
func _kaart_neer() -> void:
	if not actief or S.is_empty() or B.is_empty():
		return
	var soort := "af" if _stap() == "af" else "som"
	if _kaart != null and _kaart_stap == soort:
		return
	if _kaart != null:
		_kaart.weg()
		_kaart = null
	_kaart_stap = soort
	var o := {"id": KAART_ID, "kamer": KAMER, "hoog": KAART_HOOG, "icoon": Beurt.ICOON,
		"dier": _gast_id(), "titel": "het krijtbord", "reken": true,
		"regel": Beurt.T_SCHRIJF}
	# The card has no answers under it.  On an upright phone it docks in the
	# panel over the slate; anywhere else a bar or a column for one sentence
	# would take a fifth of the frame from the board, so there it stays loose.
	if not Ui.staand():
		o["balk"] = false
	if soort == "af":
		o["icoon"] = Beurt.ICOON_AF
		o["regel"] = Beurt.T_AF
		o.erase("reken")
	# the end card is the sentence alone: the ticks are the curls on the board
	_kaart = ctx.ui.somkaart(DECOR_ID, "", o)

## May the child write now?  Not while the lesson is over or between two sums,
## not during the pause after a miss, not while the pupil naps.
func mag_schrijven() -> bool:
	if not actief or S.is_empty() or _stap() == "af" or _toont != _stap():
		return false
	if Ui.dutje.slaapt():
		return false
	return _kaart == null or not bool(_kaart.pauze)

## The board read what stands there (`UiSchrijfvlak.oordeel`).
func _op_oordeel(uit: Dictionary) -> void:
	if not actief or S.is_empty() or B.is_empty() or _stap() == "af":
		return
	match str(uit.get("soort", "")):
		"onleesbaar":
			# not a miss: the reader may be the one who is wrong
			S["vaag"] = int(S["vaag"]) + 1
			ctx.snd.plop(2)
			_meld()
		"mis":
			if not Reken.laat_door("reken", BRON, _vlak()):
				return
			S["pog"] = int(S["pog"]) + 1
			S["missers"] = int(S["missers"]) + 1
			ctx.ui.misser(_kaart, _gast_id())
			_bewaar()
			_meld()
		"goed":
			if not Reken.laat_door("reken", BRON, _vlak()):
				return
			ctx.reken_goed()
			ctx.snd.ja()
			S["pog"] = 0
			S["stap"] = STAPPEN[stap_nr(_stap()) + 1]
			_bewaar()
			_zet_decor()
			var bord := _bord()
			if bord != null:
				bord.zet(bord_params())      # an upright phone: the answer in gold on the board too
			_meld()
			_verder()

## A right answer stands in gold for a moment; then the next sum, or the end.
func _verder() -> void:
	if not await na(SOM_S):
		return
	if S.is_empty():
		return
	if _stap() == "af":
		_klaar()
		return
	_toont = _stap()
	_teken()

## The lesson is over: the adaptive signal once, the star, the pupil is
## delighted, and a moment later it closes itself.
func _klaar() -> void:
	_toont = "af"
	ctx.state.tel(int(S["missers"]) == 0, Time.get_ticks_msec() - _t0)
	ctx.data()["beurt_nr"] = int(S["nr"]) + 1
	if int(S["ster"]) == 0:
		S["ster"] = 1
		ctx.taak_klaar("schooltje", {"sterren": 1})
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

## The board on the wall while the game runs: a chalk line per written sum.
func _zet_decor() -> void:
	ctx.wereld.decor(KAMER, {"id": DECOR_ID, "model": MODEL, "x": BORD_X, "z": BORD_Z,
		"y": BORD_Y, "ver": true, "params": decor_params()})

func decor_params() -> Dictionary:
	return {"vol": stap_nr(_stap()) if not S.is_empty() else 0}

## What the big board shows now.
func bord_params() -> Dictionary:
	if B.is_empty() or S.is_empty():
		return {}
	var stap := _toont if not _toont.is_empty() else _stap()
	if stap == "af":
		return {"stap": "af", "af": true, "sommen": B["sommen"], "klaar": Beurt.AANTAL}
	var s := som(stap)
	# `geschreven`: the answer of the sum on the board was just written (the
	# board still shows that sum for SOM_S while the turn is a step further)
	return {"stap": stap, "som": str(s["som"]), "goed": int(s["goed"]),
		"hokjes": int(B["hokjes"]), "klaar": stap_nr(stap), "af": false,
		"geschreven": stap != _stap()}

func _teken() -> void:
	if not actief or ctx == null or S.is_empty() or B.is_empty():
		return
	_zet_decor()
	_groot_bord()
	ctx.wereld.vuil()
	_meld()

func _bord() -> SchooltjeBord:
	var s := Hits.spot(BORD_ID)
	if s != null and is_instance_valid(s.knoop) and s.knoop is SchooltjeBord:
		return s.knoop as SchooltjeBord
	return null

## The boxes the child writes in: on the big board, or (an upright phone) the
## slate in the panel.
func _vlak() -> UiSchrijfvlak:
	var b := _bord()
	if b == null:
		return null
	if not b.los:
		return b.vlak
	var s := Hits.spot(VLAK_ID)
	if s != null and is_instance_valid(s.knoop) and s.knoop is UiSchrijfvlak:
		return s.knoop as UiSchrijfvlak
	return null

func _groot_bord() -> void:
	var p := bord_params()
	var bord := _bord()
	if bord == null:
		# An upright phone: what the child writes on lies in the PANEL, under the
		# thumb where the answers of every other game are (`Hits._eigen_veld`),
		# and the board in the room shows the sum.  Elsewhere the boxes are on
		# the board itself.
		var los := Ui.staand()
		bord = SchooltjeBord.new(los)
		bord.meet = func() -> Vector2: return _bord_maat()
		bord.zet(p)
		ctx.hotspots.maak({"id": BORD_ID, "kind": "eigen", "knoop": bord, "kamer": KAMER,
			"x": BORD_X, "z": BORD_Z, "y": GROOT_HOOG, "op": "midden",
			"geen_vlak": true, "vast": true, "prio": 20, "volg": _volg_bord()})
		var v: UiSchrijfvlak = bord.vlak
		if los:
			v = UiSchrijfvlak.new()
			v.name = "Schrijfvlak"
			v.lei = true
		v.mag = mag_schrijven
		v.op_krijt = func(_begin: bool) -> void: Snd.krijt()
		v.oordeel.connect(_op_oordeel)
		v.weer_open.connect(_meld)
		if los:
			ctx.hotspots.maak({"id": VLAK_ID, "kind": "eigen", "knoop": v, "kamer": KAMER,
				"x": BORD_X, "z": BORD_Z, "y": GROOT_HOOG, "op": "midden", "paneel": true,
				"geen_vlak": true, "vast": true, "prio": 21})
	else:
		bord.zet(p)
	if bord.los:
		if bool(p.get("af", false)):
			# nothing left to write: the panel is the end card's alone
			ctx.hotspots.weg(VLAK_ID)
		else:
			var vlak := _vlak()
			if vlak != null:
				SchooltjeBord.zet_vlak(vlak, p, str(p.get("stap", "")) != _vlak_stap)
				_vlak_stap = str(p.get("stap", ""))

func _volg_bord() -> Callable:
	return func() -> Dictionary:
		var vak := _bord_regio()
		var maat := _bord_maat()
		if vak.size.x <= 0.0 or maat.x <= 0.0:
			return {}
		# in the middle of its piece of the frame, as high as it can stand
		return _punt_op(Vector2(vak.get_center().x, vak.position.y + maat.y * 0.5 \
			+ maxf(0.0, (vak.size.y - maat.y) * 0.35)))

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
	return h

## The part of the free frame the board goes in: right of the pupil, left of
## him, over him or under him — whichever gives the largest board.  Measured on
## his box AT HIS PLACE standing still, so a sulk or a hop does not make the
## board jump.
func _bord_regio() -> Rect2:
	var vrij := _bord_vrij()
	var plek := gast_plek()
	var dier: Rect2 = World.vlak_in_rust(_gast_id(), plek.x, plek.y)
	if dier.size.x <= 0.0 or not vrij.intersects(dier):
		return vrij
	var gat := float(Hits.GAT)
	var kandidaten: Array[Rect2] = [
		Rect2(Vector2(dier.end.x + gat, vrij.position.y),
			Vector2(vrij.end.x - dier.end.x - gat, vrij.size.y)),
		Rect2(vrij.position, Vector2(dier.position.x - gat - vrij.position.x, vrij.size.y)),
		Rect2(vrij.position, Vector2(vrij.size.x, dier.position.y - gat - vrij.position.y)),
		Rect2(Vector2(vrij.position.x, dier.end.y + gat),
			Vector2(vrij.size.x, vrij.end.y - dier.end.y - gat)),
	]
	var beste := Rect2()
	var beste_maat := -1.0
	var n := int(B.get("hokjes", 2)) if not B.is_empty() else 2
	var los := Ui.staand()
	for r in kandidaten:
		if r.size.x <= 0.0 or r.size.y <= 0.0:
			continue
		# what counts is how large a box to write in gets — or, with the boxes
		# in the panel, how large the sum can be written
		var m := SchooltjeBord.maat_in(r.size * 0.98, los)
		var waarde := minf(m.x * 0.42, m.y) if los else SchooltjeBord.waarde(m, n)
		if waarde > beste_maat + 0.5:
			beste = r
			beste_maat = waarde
	return beste if beste_maat > 0.0 else vrij

func _bord_maat() -> Vector2:
	return SchooltjeBord.maat_in(_bord_regio().size * 0.98, Ui.staand())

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
	print("[probe] schooltje stap=", _stap(), " band=", int(S["band"]), " N=", int(S["N"]),
		" som=", str(som().get("som", "")).replace(" ", ""), " goed=", goed(),
		" missers=", int(S["missers"]), " vaag=", int(S["vaag"]), " ster=", int(S["ster"]),
		" gast=", _gast_id())
	var v := _vlak()
	if v != null and v.is_visible_in_tree():
		print(v.probe_regel())
