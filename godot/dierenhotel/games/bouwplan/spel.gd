extends MiniGame
## Het bouwplan 🧱 — de speelzaal (2026-12-11, golf 3; onderzoek:
## MINIGAMES-RESEARCH.md §1 #5, spec: .fanout/specs/godot/games-g-bouwplan.md).
##
## Right at the back of the speelzaal, between the lift and the ball pit, a
## building drawing stands on its stand, a closed box of blocks in front of it.
## One turn:
##   1. The builder of the turn (a guest with a bed, or the animal the child
##      picked on the game bar) walks to the box.
##   2. When he is there: one card — groep 3/4 `🧱 Hoeveel blokjes zijn er
##      nodig?` over a row of towers with their height numbers (`5 × 7 + 4 =`),
##      groep 5 `🧱 Hoeveel blokjes zitten in het blok?` over a closed block in
##      layers (`3 × 4 × 5 =`), four numbers (`goed: n`, the known slips as
##      `liever`).  The plan stands large beside him (`BouwplanBord`).
##   3. Wrong: the strip answers it centrally (`Ui.misser`: the builder sulks,
##      `🔄 Nog een keer`) and the SAME question stays — the box stays shut,
##      no tile lights, no cube, no help (owner, 2026-09-24).
##   4. Right: the box opens and the castle grows cube by cube (tower by tower,
##      or layer by layer), the card counts along; the tile of the growing tower
##      lights on the plan.  The star, and a moment later the game closes.  The
##      castle stays in the speelzaal while nobody plays (`rust_nu`).
##
## Maths first (R1): the only tap of the child is the answer — reken 1, spel 0.
## The turn lives in `ctx.data()["stand"]`; a missed question comes back
## unchanged after any exit (R2: the plan is rebuilt from the turn's own N,
## band, day and number of the day, the strip is seeded on the turn's day).

const KAMER := "speelzaal"
const SPEL_ID := "bouwplan"
const Beurt := preload("res://games/bouwplan/beurt.gd")
const Modellen := preload("res://games/bouwplan/modellen.gd")

## The site (tmp/golf3/plekken.md: x 66..86, z 18..44), where `mijd` keeps the
## floor free.  The entry is anchored to the ball pit, the nearest FIXED piece,
## and slid onto the site; while the resting site stands it hangs ON it.
const ANKER := "ballenbak"
const ANKER_X := 96
const ANKER_Z := 14
const PLEK_X := 76
const PLEK_Z := 30
## The builder stands left of the site on the screen (x − z well under the
## castle's): played in the export, at (90, 38) he stood in front of the castle
## and hid it while it grew.  Clear of the lift (z 0) and the dance zone.
const GAST_X := 62.0
const GAST_Z := 40.0
## On an upright phone (`Ui.staand`) he stands in the front of the room, low on
## the glass: the plan has the whole room over his head, and the castle grows on
## the plan (`BouwplanBord`), for the one in the room is a few millimetres.
const GAST_STAAND := Vector2(94.0, 70.0)

const PLEK_ID := "bp_plek"
const RUST_PLEK := "rust_bp_plek"
const KAART_ID := "bp_kaart"
const STROOK_ID := "bp_kaart_keuzes"
const BORD_ID := "bp_bord"
const MOOI_ID := "bp_mooi"
const LEEG_ID := "bp_leeg"
const MODEL_PLEK := "bouwplan_plek"
const MODEL_KASTEEL := "bouwplan_kasteel"

const KAART_HOOG := 14.0
const MOOI_HOOG := 26.0
const BORD_HOOG := 6.0
const CEL_MIN := 16.0         ## a tile with its height number is at least this wide ...
const CEL_MIN_BLOK := 10.0    ## ... a cube of the closed block may be smaller: its
                              ## three sizes are numbers, nobody counts its cubes
const CEL_MAX := 52.0

const SOM_S := 0.6           ## a right answer, then the box opens
const BOUW_EERST := 0.5
const BOUW_S := 0.14         ## one cube every BOUW_S (a castle of ≤ 30) ...
const BOUW_STUK_S := 0.6     ## ... a bigger one a tower or a layer every BOUW_STUK_S ...
const BOUW_MAX_S := 8.0      ## ... and the castle never takes longer than this
const AF_S := 3.4
const LEEG_S := 1.8
const BLIJF_S := 1.5

const STAPPEN := ["vraag", "bouw", "af"]

var S: Dictionary = {}
var B: Dictionary = {}
var _kaart = null
var _kaart_stap := ""
var _t0 := 0
var _bezig := false

# ------------------------------------------------------------- aanmelding

func definitie() -> Dictionary:
	var kan := func(s: Dictionary) -> bool:
		for g in s.get("gasten", []):
			if not str(g.get("bed", "")).is_empty():
				return true
		return false
	var rust_nu := func() -> Array:
		var r = rust_stand(State.s)
		return [{"id": RUST_PLEK, "model": str(r["model"]), "x": float(PLEK_X),
			"z": float(PLEK_Z), "params": r["params"]}]
	return {
		"naam": "Het bouwplan",
		"kamer": KAMER,
		"stub": false,
		"hotspot": {"obj": ANKER, "dx": PLEK_X - ANKER_X, "dz": PLEK_Z - ANKER_Z,
			"icoon": Beurt.ICOON, "label": Beurt.KNOP, "hoog": 10, "rust": RUST_PLEK},
		"modellen": Modellen.tabel(),
		"rust": [{"id": RUST_PLEK, "model": MODEL_PLEK, "x": float(PLEK_X), "z": float(PLEK_Z),
			"params": RUST_LEEG.duplicate()}],
		"rust_nu": rust_nu,
		"unlock": func(_n: int, _band: int) -> bool: return true,
		"kan": kan,
		"taak": {"id": SPEL_ID, "icoon": Beurt.ICOON, "tekst": Beurt.TAAK,
			"kamer": KAMER, "prio": 6},
	}

## The empty site at rest: the drawing, the closed full box, no castle.
const RUST_LEEG := {"soort": "rij", "hoogtes": [], "gebouwd": 0, "kist": 4, "open": false}

## The resting site: the castle of the last FINISHED turn (it stays as decor),
## else the empty site.  `s` is `State.s`; only read.  A castle reaches the save
## only after the right answer (R2).
static func rust_stand(s: Dictionary) -> Dictionary:
	var spel = s.get("spel", {})
	var lade = spel.get(SPEL_ID, {}) if spel is Dictionary else {}
	var k = lade.get("kasteel", null) if lade is Dictionary else null
	if k is Dictionary and not (k.get("hoogtes", []) as Array).is_empty():
		var q := {"soort": str(k.get("soort", "rij")), "a": int(k.get("a", 0)),
			"b": int(k.get("b", 0)), "h": int(k.get("h", 0)), "hoogtes": []}
		for h in k["hoogtes"]:
			q["hoogtes"].append(clampi(int(h), 0, 10))
		q["gebouwd"] = BouwplanBeurt.blokjes(q).size()
		q["kist"] = 0
		q["open"] = true
		return {"model": MODEL_KASTEEL, "params": q}
	return {"model": MODEL_PLEK, "params": RUST_LEEG.duplicate(true)}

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
	# R2: an open question that had a miss comes back UNCHANGED after any exit;
	# a castle that is being built (the answer was right, the star is given)
	# always goes on, only the builder may change
	if open_vraag(S) or (not S.is_empty() and _stap() == "bouw"):
		hervat = true
		if not wil.is_empty() and wil != _gast_id():
			weg = _gast_id()
			S["gast"] = wil
		elif g.is_empty():
			S["gast"] = _kies_bouwer(kies, dag, n)
	elif hervat and not wil.is_empty() and wil != _gast_id():
		weg = _gast_id()
		hervat = false
	if not hervat:
		# the turn's number of the day goes into the plan (review golf3: a second
		# turn on one day was the same sum); an open question keeps its own
		S = _nieuwe_stand(wil if not wil.is_empty() else _kies_bouwer(kies, dag, n), n, band, dag,
			int(d.get("beurt_nr", 0)))
	d["stand"] = S
	ctx.speelt(_gast_id())
	B = Beurt.maak(int(S["N"]), int(S["band"]), int(S["dag"]), int(S["nr"]))
	_t0 = Time.get_ticks_msec()
	_kaart = null
	_kaart_stap = ""
	_bezig = false
	_zet_plek()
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

func spelers() -> Array:
	var uit: Array = []
	for g in _kandidaten():
		uit.append(str(g.get("id", "")))
	return uit

static func _kies_bouwer(kies: Array, dag: int, n: int) -> String:
	return str((kies[(dag + n) % kies.size()] as Dictionary).get("id", ""))

func _meld_leeg() -> void:
	ctx.ui.wolk({"id": LEEG_ID, "kamer": KAMER, "op": "aan",
		"x": float(PLEK_X), "z": float(PLEK_Z), "hoog": 12.0,
		"icoon": "🛏", "tekst": Beurt.T_LEEG, "prio": 12})
	if not await na(LEEG_S):
		return
	ctx.ui.wolk_weg(LEEG_ID)
	ctx.sluit()

func _nieuwe_stand(bouwer: String, n: int, band: int, dag: int, nr := 0) -> Dictionary:
	return {"gast": bouwer, "dag": dag, "N": n, "band": band, "nr": nr,
		"stap": "vraag", "gebouwd": 0, "pog": 0, "missers": 0, "ster": 0}

static func _normaliseer(st: Dictionary) -> Dictionary:
	for k in ["dag", "N", "band", "nr", "gebouwd", "pog", "missers", "ster"]:
		st[k] = int(st.get(k, 0))
	st["gast"] = str(st.get("gast", ""))
	var stap := str(st.get("stap", "vraag"))
	st["stap"] = stap if stap in STAPPEN else "vraag"
	return st

## A saved turn whose question was already answered wrong: it may not be
## swapped for an easier or a fresh one (R2).
static func open_vraag(st: Dictionary) -> bool:
	return not st.is_empty() and str(st.get("stap", "")) == "vraag" and int(st.get("pog", 0)) > 0

func _stap() -> String:
	return str(S.get("stap", ""))

func _gast_id() -> String:
	return str(S.get("gast", ""))

func _bewaar() -> void:
	if ctx != null and not S.is_empty():
		ctx.data()["stand"] = S
		State.bewaar()

# ------------------------------------------------------------- de bouwer

## The builder first, then the question.
func _begin() -> void:
	if not await ctx.wacht_op(_gast_id(), _gast_plek()):
		if actief:
			ctx.sluit.call_deferred()
		return
	if not actief or S.is_empty() or B.is_empty():
		return
	_kaart_neer()
	_teken()
	if _stap() == "bouw":
		_bouw()                    # a reload in the middle of the castle
	_houd_bij()

## The builder stays at the box for the whole turn (a waiting guest starts to
## wander after sixteen seconds): every BLIJF_S he is looked at.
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
		var plek := _gast_plek()
		var doel := plek
		if not (d.punten as Array).is_empty():
			doel = d.punten[(d.punten as Array).size() - 1]
		var thuis: bool = absf(d.x - plek.x) + absf(d.z - plek.y) <= 2.0
		if doel.distance_to(plek) > 2.0 or (not thuis and d.staat != "loop") \
				or (thuis and d.staat == "wacht" and tel % 8 == 0):
			ctx.wereld.ga(_gast_id(), plek.x, plek.y, "wacht")

## Where the builder stands: it follows the way the phone is held.
static func _gast_plek() -> Vector2:
	return GAST_STAAND if Ui.staand() else Vector2(GAST_X, GAST_Z)

# ------------------------------------------------------------------ de kaart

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
		"dier": _gast_id(), "titel": "het bouwplan"}
	var som := ""
	match stap:
		"vraag":
			o["regel"] = str(B["vraag"])
			o["regel2"] = str(B["maat"])
			o["goed"] = goed()
			o["liever"] = B["liever"]
			o["min"] = 1
			o["max_getal"] = Beurt.GRENS
			o["max"] = str(Beurt.GRENS).length()
			# the strip's seed is the turn's own day and number: an open
			# question keeps its four numbers across a new day
			o["zaad"] = (hash(KAART_ID) % 100003) + int(S["dag"]) * 17 + int(S["nr"]) * 29
			o["on_ok"] = _antwoord
			# the right answer's PLACE on the sorted strip varies (else band 4
			# is always the 2nd number): slips on both sides, `Afleiders._gespreid`
			o["spreid"] = true
			som = str(B["som"])
		"bouw":
			o["icoon"] = Beurt.ICOON_TEL
			o["regel"] = Beurt.T_TEL
		_:
			o["icoon"] = Beurt.ICOON_AF
			o["regel"] = Beurt.T_AF
	_kaart = ctx.ui.somkaart(PLEK_ID, som, o)
	if _kaart == null:
		return
	match stap:
		"bouw":
			if int(S["gebouwd"]) > 0:
				_kaart.zet(str(int(S["gebouwd"])))
		"af":
			_kaart.klaar()
			_kaart.zet(str(goed()))

func goed() -> int:
	return 0 if B.is_empty() else int(B["totaal"])

## One tap on the number strip.  Wrong: the strip has already made the builder
## sulk (`Ui.misser`); this game only counts it — the box stays shut, nothing
## lights, the same four numbers wait.  Right: a tick, `ja`, the box opens.
func _antwoord(n, k) -> void:
	if n == null or S.is_empty() or B.is_empty() or _stap() != "vraag":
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
	S["stap"] = "bouw"
	_beloon()
	_bewaar()
	_meld()
	if not await na(SOM_S):
		return
	if S.is_empty() or _stap() != "bouw":
		return
	_kaart_neer()
	_teken()
	_bouw()

# ------------------------------------------------------------------ bouwen

## How long one tick of the build takes: BOUW_S a cube; a big castle goes on a
## whole tower or a whole layer per tick (`Beurt.stappen`), slow enough to say
## the count along (7, 14, 21 …), and never longer than BOUW_MAX_S in all.
func _tik_s() -> float:
	var n := Beurt.stappen(B).size()
	if goed() <= Beurt.PER_STUK_MAX:
		return BOUW_S
	return minf(BOUW_STUK_S, BOUW_MAX_S / float(maxi(1, n)))

## The count after the next tick, from what stands now (a reload in the middle
## of a tower finishes that tower first).
func _volgende(gebouwd: int) -> int:
	for g in Beurt.stappen(B):
		if g > gebouwd:
			return g
	return goed()

## The castle grows cube by cube (a big one tower by tower or layer by layer);
## the card counts along, the tile of the growing tower lights.  A reload in
## the middle goes on from what stands.
func _bouw() -> void:
	if _bezig:
		return
	_bezig = true
	var eerst := true
	var t := goed()
	var tik := _tik_s()
	while actief and not S.is_empty() and _stap() == "bouw" and int(S["gebouwd"]) < t:
		if not await na(BOUW_EERST if eerst else tik):
			return
		eerst = false
		if S.is_empty() or _stap() != "bouw":
			break
		S["gebouwd"] = mini(_volgende(int(S["gebouwd"])), t)
		ctx.snd.plop(clampi(int(float(S["gebouwd"]) * 16.0 / float(maxi(1, t))), 1, 16))
		if _kaart != null:
			_kaart.zet(str(int(S["gebouwd"])))
		_bewaar()
		_teken()
	_bezig = false
	if not actief or S.is_empty() or _stap() != "bouw":
		return
	_klaar()

## At the right tap (not after the show): the adaptive signal once with the
## child's own thinking time, the star, and the castle remembered for the
## speelzaal at rest (R2: only after the right answer).  Leaving during the
## build show loses nothing.
func _beloon() -> void:
	if int(S["ster"]) != 0:
		return
	S["ster"] = 1
	ctx.state.tel(int(S["missers"]) == 0, Time.get_ticks_msec() - _t0)
	# the next turn of this day gets another plan (the build of this one
	# always goes on, `start`)
	ctx.data()["beurt_nr"] = int(S["nr"]) + 1
	ctx.taak_klaar(SPEL_ID, {"sterren": 1})
	ctx.data()["kasteel"] = {"soort": str(B["soort"]), "hoogtes": (B["hoogtes"] as Array).duplicate(),
		"a": int(B["a"]), "b": int(B["b"]), "h": int(B["h"])}

## The castle stands: the tick, the adaptive signal once, the star, the castle
## remembered for the speelzaal at rest, and a moment later the game closes.
func _klaar() -> void:
	S["stap"] = "af"
	_beloon()
	ctx.snd.hoera()
	_bewaar()
	_kaart_neer()
	_teken()
	var id := _gast_id()
	if World.dier(id) != null:
		ctx.wereld.set_mood(id, "bouncy")
		ctx.ui.wolk({"id": MOOI_ID, "kamer": KAMER, "volg": _volg_dier(id),
			"hoog": MOOI_HOOG, "icoon": Beurt.ICOON_MOOI, "tekst": Beurt.T_MOOI,
			"klas": "goed", "prio": 12})
	if not await na(AF_S):
		return
	if S.is_empty() or _stap() != "af":
		return
	ctx.sluit()

# ------------------------------------------------------------------ tekenen

func _zet_plek() -> void:
	ctx.wereld.decor(KAMER, {"id": PLEK_ID, "model": MODEL_PLEK,
		"x": float(PLEK_X), "z": float(PLEK_Z), "params": plek_params()})

## What the site in the world shows now: no cube and a shut box before the
## right answer (R2), then the cubes that stand and the box running empty.
func plek_params() -> Dictionary:
	if B.is_empty() or S.is_empty():
		return RUST_LEEG.duplicate(true)
	var gebouwd := int(S["gebouwd"]) if _stap() != "vraag" else 0
	return {"soort": str(B["soort"]), "hoogtes": (B["hoogtes"] as Array).duplicate(),
		"a": int(B["a"]), "b": int(B["b"]), "h": int(B["h"]), "gebouwd": gebouwd,
		"kist": Beurt.kist(goed(), gebouwd), "open": _stap() != "vraag"}

## What the big plan shows now: the plan, and while the castle grows the tile
## of the tower that grows (row plans only).
func bord_params() -> Dictionary:
	var p := {"soort": str(B.get("soort", "rij")), "hoogtes": (B.get("hoogtes", []) as Array).duplicate(),
		"a": int(B.get("a", 0)), "b": int(B.get("b", 0)), "h": int(B.get("h", 0)), "licht": -1}
	if _stap() == "bouw" and str(p["soort"]) == "rij":
		var lijst := Beurt.blokjes(B)
		var g := int(S.get("gebouwd", 0))
		if g > 0 and g <= lijst.size():
			p["licht"] = lijst[g - 1].x
	if Ui.staand() and _stap() != "vraag":
		# only after the right answer (R2): what stands, on the plan itself
		var g := int(S.get("gebouwd", 0))
		if str(p["soort"]) == "rij":
			p["toren"] = true
			p["gebouwd"] = g
		else:
			@warning_ignore("integer_division")
			p["lagen"] = g / maxi(1, int(p["a"]) * int(p["b"]))
	return p

func _teken() -> void:
	if not actief or ctx == null or S.is_empty() or B.is_empty():
		return
	_zet_plek()
	_groot_bord()
	ctx.wereld.vuil()
	_meld()

## The plan large beside the builder (`BouwplanBord`), in the FIXED layer.
func _groot_bord() -> void:
	var p := bord_params()
	var s := Hits.spot(BORD_ID)
	if s != null and is_instance_valid(s.knoop) and s.knoop is BouwplanBord:
		(s.knoop as BouwplanBord).zet(p)
		return
	var bord := BouwplanBord.new()
	bord.meet = _bord_maat
	bord.zet(p)
	ctx.hotspots.maak({"id": BORD_ID, "kind": "eigen", "knoop": bord, "kamer": KAMER,
		"x": float(PLEK_X), "z": float(PLEK_Z), "y": BORD_HOOG, "op": "midden",
		"geen_vlak": true, "vast": true, "prio": 20, "volg": _volg_bord()})

func _volg_bord() -> Callable:
	return func() -> Dictionary:
		if Ui.staand():
			return _punt_op(_bord_staand().get_center())
		var vak := _bord_regio()
		var maat := _bord_maat()
		if vak.size.x <= 0.0 or maat.x <= 0.0:
			return {}
		var plek: Vector2 = World.mik_punt(float(PLEK_X), float(PLEK_Z), BORD_HOOG)
		var x := clampf(plek.x, vak.position.x + maat.x * 0.5,
			maxf(vak.position.x + maat.x * 0.5, vak.end.x - maat.x * 0.5))
		var y := clampf(plek.y, vak.position.y + maat.y * 0.5,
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

## Right of the builder, left of him, over him or under him — whichever gives
## the largest cells.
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
	var c := BouwplanBord.cellen(bord_params())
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

## An upright phone: the plan as large as the room over the builder's head
## allows.  The tiles keep one size and one place from the question to the
## castle: there is room for the highest tower from the start, and the paper
## grows upwards with it.  Measured on where he STANDS in the turn, so the plan
## never moves while he walks, hops or sulks.
func _bord_staand() -> Rect2:
	var vrij := _bord_vrij()
	var plek := _gast_plek()
	var dier := World.vlak_in_rust(_gast_id(), plek.x, plek.y)
	if dier.size.y > 0.0:
		vrij.size.y = clampf(dier.position.y - float(Hits.GAT) - vrij.position.y, 48.0, vrij.size.y)
	var p := bord_params()
	var vol := p.duplicate()
	vol["toren"] = true
	var c := BouwplanBord.cellen(vol)
	var cel := floorf(minf(minf(vrij.size.x / c.x, vrij.size.y / c.y), CEL_MAX))
	var maat := BouwplanBord.maat_bij(cel, p)
	var hoogste := BouwplanBord.maat_bij(cel, vol)
	var voet := vrij.end.y - (vrij.size.y - hoogste.y) * 0.5
	return Rect2(Vector2(vrij.get_center().x - maat.x * 0.5, voet - maat.y), maat)

func _bord_maat() -> Vector2:
	if Ui.staand():
		return _bord_staand().size
	var p := bord_params()
	var c := BouwplanBord.cellen(p)
	var vak := _bord_regio()
	var cel := minf(vak.size.x * 0.96 / c.x, vak.size.y * 0.96 / c.y)
	cel = clampf(cel, cel_min(p), CEL_MAX)
	return BouwplanBord.maat_bij(floorf(cel), p)

static func cel_min(p: Dictionary) -> float:
	return CEL_MIN_BLOK if str(p.get("soort", "rij")) == "blok" else CEL_MIN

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
	print("[probe] bouwplan stap=", _stap(), " band=", int(S["band"]), " N=", int(S["N"]),
		" som=", str(B["som"]).replace(" ", ""), " totaal=", int(B["totaal"]),
		" gebouwd=", int(S["gebouwd"]), " missers=", int(S["missers"]),
		" ster=", int(S["ster"]), " gast=", _gast_id())
	var st := Hits.spot(STROOK_ID)
	if st == null or not is_instance_valid(st.knoop) or not st.knoop.visible:
		return
	var rij := (st.knoop as Control).get_node_or_null("Rij")
	if rij != null:
		var namen: Array[String] = []
		for k in rij.get_children():
			namen.append(str(k.name).trim_prefix("Kn"))
		print("[probe] bouwplan keuzes=", ",".join(namen))
