extends MiniGame
## Tafels aan elkaar 🥳 — het dakterras (golf3, 2026-12-11; spec:
## .fanout/specs/godot/games-g-feesttafel.md; shape copied from `hekjes`).
##
## Right at the back of the roof terrace stands a stack of folding tables.  The
## hotel throws a party, and the tables are pushed together in one long row:
## every table brings k more stools (2 at square tables, 4 at long ones), and
## the two heads keep one each — k·t + 2.  One turn:
##   1. The host (the animal of the turn) walks to the stack.  The board
##      (`FeesttafelBord`, `kind: "eigen"`) shows the pattern large: 1, 2 and 3
##      tables with their stools and the count beside each row; groep 5 also a
##      row of ten under the sign "10 tafels: 22 stoelen".
##   2. Card 1 (`goed: n`): groep 4 "how many stools at 4 tables?" (the row
##      after the board's 1, 2, 3), groep 3 "how many more per table?", groep 5
##      "how many stools at 20 (or 30) tables?".
##   3. Wrong: the strip answers it centrally (`Ui.misser`: the host sulks,
##      `🔄 Nog een keer`) and the SAME question stays — nothing moves.
##   4. Right: card 2: groep 3/4 "how many stools at t tables?", groep 5 "how
##      many tables for d animals?".
##   5. Right: only now the tables go out one by one, in the world and on the
##      board, then the stools round them while the card counts along; a cupcake
##      on every table, the star, and a moment later the game closes itself.
##
## Maths first (R1): every tap of the child is an answer — reken 2, spel 0; the
## tables and the stools come by themselves.  The turn lives in
## `ctx.data()["stand"]`; a missed question comes back unchanged after any exit
## (R2: the turn is rebuilt from its own N, band, day and number, the strip is
## seeded on the turn's day and number).  `beurt_nr` in the save drawer counts
## the finished turns, so a second turn on one day is another one.

const KAMER := "dakterras"
const Beurt := preload("res://games/feesttafel/beurt.gd")
const Modellen := preload("res://games/feesttafel/modellen.gd")

## The party floor at the back right of the deck (tmp/golf3/plekken.md: x 56..112,
## z 16..56), between the lift house, the lantern and the telescope corner of
## `sterren` (z ≥ 60).  The row's middle; the stack stands behind its right end.
const RIJ_X := 82
const RIJ_Z := 36
## The host stands right of the stack, beside the row's end: in sight, and never
## in front of the tables.
const GAST_X := 110.0
const GAST_Z := 28.0
## On an upright phone (`Ui.staand`) the board has the whole width of the room,
## over the party floor: the host stands in the front, low on the glass.
const GAST_STAAND := Vector2(102.0, 78.0)

const RIJ_ID := "ft_rij"
const RUST_ID := "rust_ft_stapel"
const KAART_ID := "ft_kaart"
const STROOK_ID := "ft_kaart_keuzes"
const BORD_ID := "ft_bord"
const LEEG_ID := "ft_leeg"
const MODEL_RIJ := "feesttafel_rij"
const MODEL_STAPEL := "feesttafel_stapel"

const KAART_HOOG := 8.0
const BORD_HOOG := 4.0
const CEL_MIN := 12.0        ## a table on the board is at least this wide ...
const CEL_MAX := 44.0        ## ... and at most this wide

const SOM_S := 0.6           ## a right answer, then the next step
const TAFEL_EERST := 0.5
const TAFEL_S := 0.2         ## one table every TAFEL_S
const KRUK_S := 0.12         ## one stool every KRUK_S
const AF_S := 3.2            ## the end card is readable this long before it closes
const LEEG_S := 1.8
const BLIJF_S := 1.5         ## how often the host is looked at

const STAPPEN := ["v1", "v2", "tel", "af"]
const RUST_PARAMS := {"t": 0, "k": 2, "gezet": 0, "kruk": 0, "taart": false, "stapel": 4}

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
		"naam": "Tafels aan elkaar",
		"kamer": KAMER,
		"stub": false,
		# the deck has no fixed thing in that corner: the button hangs on the
		# resting stack itself (as `sterren` hangs it on its telescope)
		"hotspot": {"obj": RUST_ID, "icoon": Beurt.ICOON, "label": Beurt.KNOP,
			"hoog": 8, "rust": RUST_ID},
		"modellen": Modellen.tabel(),
		"rust": [{"id": RUST_ID, "model": MODEL_STAPEL, "x": float(RIJ_X), "z": float(RIJ_Z),
			"params": RUST_PARAMS.duplicate()}],
		"unlock": func(n: int, _band: int) -> bool: return n >= 1,
		"kan": kan,
		"taak": {"id": "feesttafel", "icoon": Beurt.ICOON, "tekst": Beurt.TAAK,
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
	# whose answers were both right but whose tables were still going out
	# (review 2026-12-11: a new day threw it away, and with it its star).  The
	# picked animal may take over as host; the question stays.
	if open_vraag(S) or (not S.is_empty() and _stap() == "tel"):
		hervat = true
		if g.is_empty() and wil.is_empty():
			S["gast"] = _kies_gastheer(kies, dag, n)
	if hervat and not wil.is_empty() and wil != _gast_id():
		# another animal on the game bar takes over the turn as it stands: a
		# right answer already given is not asked again
		weg = _gast_id()
		S["gast"] = wil
	if not hervat:
		var nr := int(d.get("beurt_nr", 0))
		S = _nieuwe_stand(wil if not wil.is_empty() else _kies_gastheer(kies, dag, n), n, band, dag, nr)
	d["stand"] = S
	ctx.speelt(_gast_id())
	B = Beurt.maak(int(S["N"]), int(S["band"]), int(S["dag"]), int(S["nr"]))
	_t0 = Time.get_ticks_msec()
	_kaart = null
	_kaart_stap = ""
	_bezig = false
	_zet_rij()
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

## Who may be the host when the child chooses on the game bar: everyone with a bed.
func spelers() -> Array:
	var uit: Array = []
	for g in _kandidaten():
		uit.append(str(g.get("id", "")))
	return uit

static func _kies_gastheer(kies: Array, dag: int, n: int) -> String:
	return str((kies[(dag + n) % kies.size()] as Dictionary).get("id", ""))

func _meld_leeg() -> void:
	ctx.ui.wolk({"id": LEEG_ID, "kamer": KAMER, "op": "aan",
		"x": float(RIJ_X), "z": float(RIJ_Z), "hoog": 12.0,
		"icoon": "🛏", "tekst": Beurt.T_LEEG, "prio": 12})
	if not await na(LEEG_S):
		return
	ctx.ui.wolk_weg(LEEG_ID)
	ctx.sluit()

func _nieuwe_stand(gast: String, n: int, band: int, dag: int, nr: int) -> Dictionary:
	return {"gast": gast, "dag": dag, "N": n, "band": band, "nr": nr, "stap": "v1",
		"gezet": 0, "kruk": 0, "pog": 0, "missers": 0, "ster": 0}

static func _normaliseer(st: Dictionary) -> Dictionary:
	for k in ["dag", "N", "band", "nr", "gezet", "kruk", "pog", "missers", "ster"]:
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

# ---------------------------------------------------------------- de gastheer

## The host first, then the question: the stack stands there at once; the card
## comes the moment the host stands beside it.
func _begin() -> void:
	if not await ctx.wacht_op(_gast_id(), _gast_plek()):
		if actief:
			ctx.sluit.call_deferred()
		return
	if not actief or S.is_empty() or B.is_empty():
		return
	_kaart_neer()
	_teken()
	if _stap() == "tel":
		_tel()                     # a reload in the middle of the setting out
	_houd_bij()

## The host stays at the stack for the whole turn (a waiting guest starts to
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
		var plek := _gast_plek()
		var doel := plek
		if not (d.punten as Array).is_empty():
			doel = d.punten[(d.punten as Array).size() - 1]
		var thuis: bool = absf(d.x - plek.x) + absf(d.z - plek.y) <= 2.0
		if doel.distance_to(plek) > 2.0 or (not thuis and d.staat != "loop") \
				or (thuis and d.staat == "wacht" and tel % 8 == 0):
			ctx.wereld.ga(_gast_id(), plek.x, plek.y, "wacht")

## Where the host stands: it follows the way the phone is held.
static func _gast_plek() -> Vector2:
	return GAST_STAAND if Ui.staand() else Vector2(GAST_X, GAST_Z)

# ------------------------------------------------------------------ de kaart

## The question of this step: {soort, goed, liever, min, max, zin}.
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
		"dier": _gast_id(), "titel": "de feesttafel"}
	match stap:
		"v1", "v2":
			var v := vraag()
			o["regel"] = str(v["zin"])
			if str(v["soort"]) == "ver":
				# the rule for ten, from the board, names the numbers of the sum
				o["regel2"] = Beurt.T_BASIS % [int(B["basis"]), int(B["basis_stoelen"])]
			o["goed"] = int(v["goed"])
			o["liever"] = v["liever"]
			o["min"] = int(v["min"])
			# `max` on a card is the number of DIGITS of the box; the strip's
			# ceiling is `max_getal` (it was `max = 109`: a ceiling of 10^109)
			o["max_getal"] = int(v["max"])
			o["max"] = str(int(v["max"])).length()
			# the place of the right answer comes from the seed, not from the
			# shape of the named slips (blind check 2026-12-11: it was always the
			# second button on band-4 card 2 and band-5 card 1)
			o["spreid"] = true
			# the strip's seed is the turn's own day and number: an open question
			# keeps its four numbers across a new day
			o["zaad"] = Beurt.kaart_zaad(KAART_ID + stap, int(S["dag"]), int(S["nr"]))
			o["on_ok"] = _antwoord
		"tel":
			o["icoon"] = Beurt.ICOON_TEL
			o["regel"] = Beurt.T_TEL
		_:
			o["icoon"] = Beurt.ICOON_AF
			o["regel"] = Beurt.T_AF
	_kaart = ctx.ui.somkaart(RIJ_ID, "", o)
	if _kaart == null:
		return
	match stap:
		"tel":
			if int(S["kruk"]) > 0:
				_kaart.zet(str(int(S["kruk"])))
		"af":
			_kaart.klaar()
			_kaart.zet(str(int(B["stoelen"])))

## One tap on the number strip.  Wrong: the strip has already made the host
## sulk (`Ui.misser`); this game only counts it — the same question with the
## same four numbers waits, nothing moves, nothing helps.  Right: a tick, `ja`,
## and the next question (or the tables go out).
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
	S["stap"] = "v2" if stap == "v1" else "tel"
	_bewaar()
	_meld()
	if not await na(SOM_S):
		return
	if S.is_empty():
		return
	_kaart_neer()
	_teken()
	if _stap() == "tel":
		_tel()

# ------------------------------------------------------- de tafels, de krukjes

## Only after the last right answer: the tables go out one by one, then the
## stools round them in the order a child counts, and the card counts along.
## A reload in the middle goes on from what was last written: `S` IS the save
## drawer's `stand`, but the file is written only at the start of the count
## (`_antwoord`), on `stop()` and at the end — not once per table and stool
## (review 2026-12-11: up to 62 atomic saves in eight seconds on a phone).
func _tel() -> void:
	if _bezig:
		return
	_bezig = true
	var eerst := true
	var t := int(B["t"])
	var s := int(B["stoelen"])
	while actief and not S.is_empty() and _stap() == "tel" and int(S["gezet"]) < t:
		if not await na(TAFEL_EERST if eerst else TAFEL_S):
			return
		eerst = false
		if S.is_empty() or _stap() != "tel":
			break
		S["gezet"] = int(S["gezet"]) + 1
		ctx.snd.plop(mini(int(S["gezet"]), 16))
		_teken()
	while actief and not S.is_empty() and _stap() == "tel" and int(S["kruk"]) < s:
		if not await na(KRUK_S):
			return
		if S.is_empty() or _stap() != "tel":
			break
		S["kruk"] = int(S["kruk"]) + 1
		ctx.snd.plop(mini(int(S["kruk"]), 16))
		if _kaart != null:
			_kaart.zet(str(int(S["kruk"])))
		_teken()
	_bezig = false
	if not actief or S.is_empty() or _stap() != "tel":
		return
	_klaar()

## The party can begin: the tick, the adaptive signal once, the star, the host
## is delighted, a cupcake on every table, and a moment later it closes itself.
func _klaar() -> void:
	S["stap"] = "af"
	ctx.state.tel(int(S["missers"]) == 0, Time.get_ticks_msec() - _t0)
	ctx.data()["beurt_nr"] = int(S["nr"]) + 1
	if int(S["ster"]) == 0:
		S["ster"] = 1
		ctx.taak_klaar("feesttafel", {"sterren": 1})
	ctx.snd.knabbel()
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

func _zet_rij() -> void:
	ctx.wereld.decor(KAMER, {"id": RIJ_ID, "model": MODEL_RIJ,
		"x": float(RIJ_X), "z": float(RIJ_Z), "params": rij_params()})

## What the row in the world shows now: nothing but the stack before the right
## answers (R2), then the tables and stools that stand.
func rij_params() -> Dictionary:
	if B.is_empty() or S.is_empty():
		return RUST_PARAMS.duplicate()
	var t := int(B["t"])
	var gezet := int(S["gezet"])
	return {"t": t, "k": int(B["k"]), "gezet": gezet, "kruk": int(S["kruk"]),
		"taart": _stap() == "af", "stapel": clampi(int(ceil(4.0 * float(t - gezet) / float(maxi(1, t)))), 0, 4)}

## What the board shows now.
func bord_params() -> Dictionary:
	if B.is_empty() or S.is_empty():
		return {"k": 2}
	return {"k": int(B["k"]), "basis": int(B["basis"]), "t": int(B["t"]),
		"gezet": int(S["gezet"]), "kruk": int(S["kruk"]), "af": _stap() == "af"}

func _teken() -> void:
	if not actief or ctx == null or S.is_empty() or B.is_empty():
		return
	_zet_rij()
	_groot_bord()
	ctx.wereld.vuil()
	_meld()

func _groot_bord() -> void:
	var p := bord_params()
	var s := Hits.spot(BORD_ID)
	if s != null and is_instance_valid(s.knoop) and s.knoop is FeesttafelBord:
		(s.knoop as FeesttafelBord).zet(p)
		return
	var bord := FeesttafelBord.new()
	bord.meet = _bord_maat
	bord.staand = Ui.staand()
	bord.zet(p)
	ctx.hotspots.maak({"id": BORD_ID, "kind": "eigen", "knoop": bord, "kamer": KAMER,
		"x": float(RIJ_X), "z": float(RIJ_Z), "y": BORD_HOOG, "op": "midden",
		"geen_vlak": true, "vast": true, "prio": 20, "volg": _volg_bord()})

func _volg_bord() -> Callable:
	return func() -> Dictionary:
		var s := Hits.spot(BORD_ID)
		if s != null and is_instance_valid(s.knoop) and s.knoop is FeesttafelBord \
				and (s.knoop as FeesttafelBord).staand != Ui.staand():
			(s.knoop as FeesttafelBord).staand = Ui.staand()
		if Ui.staand():
			return _punt_op(_bord_staand().get_center())
		var vak := _bord_regio()
		var maat := _bord_maat()
		if vak.size.x <= 0.0 or maat.x <= 0.0:
			return {}
		var rij: Vector2 = World.mik_punt(float(RIJ_X), float(RIJ_Z), BORD_HOOG)
		var x := clampf(rij.x, vak.position.x + maat.x * 0.5,
			maxf(vak.position.x + maat.x * 0.5, vak.end.x - maat.x * 0.5))
		var y := clampf(rij.y, vak.position.y + maat.y * 0.5,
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

## The part of the free frame the board goes in: right of the host, left of
## him, over him or under him — whichever gives the largest tables.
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
	var c := FeesttafelBord.cellen(bord_params())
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

## An upright phone: the board over the whole width, from the top of the room
## down to the host's head at most.  Measured on where he STANDS in the turn, so
## it never moves while he walks, hops or sulks.
func _bord_staand() -> Rect2:
	var vrij := _bord_vrij()
	var plek := _gast_plek()
	var dier := World.vlak_in_rust(_gast_id(), plek.x, plek.y)
	if dier.size.y > 0.0:
		vrij.size.y = clampf(dier.position.y - float(Hits.GAT) - vrij.position.y, 48.0, vrij.size.y)
	var maat: Vector2 = FeesttafelBord.staand_maat(bord_params(), vrij.size)["maat"]
	return Rect2(vrij.get_center() - maat * 0.5, maat)

func _bord_maat() -> Vector2:
	if Ui.staand():
		return _bord_staand().size
	var p := bord_params()
	var c := FeesttafelBord.cellen(p)
	var vak := _bord_regio()
	var cel := minf(vak.size.x * 0.96 / c.x, vak.size.y * 0.96 / c.y)
	cel = clampf(cel, CEL_MIN, CEL_MAX)
	return FeesttafelBord.maat_bij(floorf(cel), p)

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
	print("[probe] feesttafel stap=", _stap(), " band=", int(S["band"]), " N=", int(S["N"]),
		" k=", int(B["k"]), " t=", int(B["t"]), " stoelen=", int(B["stoelen"]),
		" goed=", goed(), " gezet=", int(S["gezet"]), " kruk=", int(S["kruk"]),
		" missers=", int(S["missers"]), " ster=", int(S["ster"]), " gast=", _gast_id())
	var st := Hits.spot(STROOK_ID)
	if st == null or not is_instance_valid(st.knoop) or not st.knoop.visible:
		return
	var rij := (st.knoop as Control).get_node_or_null("Rij")
	if rij != null:
		var namen: Array[String] = []
		for k in rij.get_children():
			namen.append(str(k.name).trim_prefix("Kn"))
		print("[probe] feesttafel keuzes=", ",".join(namen))
