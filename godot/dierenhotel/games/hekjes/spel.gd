extends MiniGame
## Hekjes om de aardbeien 🍓 — de kas (2026-11-19; ontwerp:
## docs/SPELLEN-ONDERZOEK-2026-11.md §A4, spec: .fanout/specs/godot/games-f-hekjes.md).
##
## Linksvoor in de kas, tussen de pluktafel van `oogst`, de gieter, de
## kruiwagen en het terracotta pad, ligt een nieuwe aardbeienbak van a × b
## grondtegels met een stapel hekjes ernaast.  Een brutaal konijn (Wolkje of
## Stampertje; zonder konijn wroet Knor, of een andere gast) snuffelt eraan.
## One turn:
##   1. The gardener of the turn (a guest with a bed, or the animal the child
##      picked on the game bar) walks to the stack, on the path beside the bed;
##      the rabbit comes to the front of the bed and sniffs.
##   2. When the gardener is there: one card — `🍓 Hoeveel hekjes moeten
##      eromheen?`, four numbers (`goed: n`, the known mistakes as `liever`).
##      The bed lies large and flat on the plan beside him (`HekjesPlan`):
##      groep 4 sees the tiles, groep 5 sees straw and the two sides as numbers
##      (also as number tags on the bed in the world).
##   3. Wrong: the strip answers it centrally (`Ui.misser`: the gardener
##      sulks, `🔄 Nog een keer`, the strip locks for a moment) and the SAME
##      question stays — no fence, no help (owner, 2026-09-24).
##   4. Right: the gardener puts the fence up piece by piece, and the card
##      counts along out loud (`plop`, the box 1, 2, 3 …).  The rabbit hops at
##      it, bumps softly (`au`), sits down and gets one strawberry.
##   5. Groep 5 only: `🍓 Hoeveel plantjes passen in de bak?` (the area; the
##      perimeter is a distractor).
##   6. A plant grows on every tile, one column at a time (the card counts in
##      steps of b), the star, and a moment later the game closes itself.  The
##      finished garden stays in the kas while nobody plays (`rust_nu`).
##
## Maths first (R1): every tap of the child is an answer — reken 1 (groep 4)
## or 2 (groep 5), spel 0; the fence, the rabbit and the plants play by
## themselves.  The turn lives in `ctx.data()["stand"]`; a missed question comes
## back unchanged after any exit (R2: the bed is rebuilt from the turn's own N,
## band and day, the strip is seeded on the turn's day).

const KAMER := "kas"
const Beurt := preload("res://games/hekjes/beurt.gd")
const Modellen := preload("res://games/hekjes/modellen.gd")

## The bed lies left in front, where `mijd` (rooms.gd) keeps the floor free:
## between the picking table (z ≤ 57), the watering can (x ≤ 22), the
## wheelbarrow (z ≥ 100) and the path (x ≥ 50).  The entry is anchored to the
## wheelbarrow, the nearest FIXED piece, and slid onto the bed; while the
## resting bed stands it hangs ON it.
const ANKER := "kruiwagen"
const ANKER_X := 22
const ANKER_Z := 104
const BAK_X := 37
const BAK_Z := 78
## The gardener stands at the stack, on the path behind the bed's right
## corner: in sight, and never in front of the bed (a guest is drawn over what
## lies behind his feet on the screen).
const GAST_X := 56.0
const GAST_Z := 60.0
## The rabbit stands this far from the bed's long side by the wall (left on
## the screen, so he hides no tile either), and bumps here.
const KONIJN_AF := 6.0
const KONIJN_BOTS := 3.5
const KONIJN_POSE := 75      ## ticks (15 a second) of one sniff or sit: 5 s, well over BLIJF_S, so a slow frame never lets him stand up between two looks

const BAK_ID := "hk_bak"
const RUST_BAK := "rust_hk_bak"
const KAART_ID := "hk_kaart"
const STROOK_ID := "hk_kaart_keuzes"
const PLAN_ID := "hk_plan"
const TAG_A := "hk_maat_a"
const TAG_B := "hk_maat_b"
const LEKKER_ID := "hk_lekker"
const LEEG_ID := "hk_leeg"
const MODEL_BAK := "hekjes_bak"
const MODEL_TUIN := "hekjes_tuin"

const KAART_HOOG := 10.0     ## the card's aim over the bed (when it floats)
const LEKKER_HOOG := 26.0
const PLAN_HOOG := 4.0       ## the plan comes forward from the bed
const CEL_MIN := 16.0        ## a tile on the plan is at least this wide ...
const CEL_MAX := 46.0        ## ... and at most this wide

const SOM_S := 0.6           ## a right answer, then the next step
const HEK_EERST := 0.5       ## the first fence piece comes this long after
const HEK_S := 0.16          ## ... and then one piece every HEK_S
const BOTS_S := 0.55         ## the rabbit hops at the fence ...
const TERUG_S := 0.35        ## ... bumps and steps back ...
const ZIT_S := 0.9           ## ... sits and gets his strawberry
const GROEI_EERST := 0.4
const GROEI_S := 0.22        ## one column of plants every GROEI_S
const AF_S := 3.4            ## the end card is readable this long before it closes
const LEEG_S := 1.8
const BLIJF_S := 1.5         ## how often the gardener and the rabbit are looked at

const STAPPEN := ["hek", "zet", "plant", "groei", "af"]

## The turn.  Lives in `ctx.data()["stand"]`; every number is read back through
## `int()`, because JSON hands them back as floats.
var S: Dictionary = {}
## The bed of the turn — its sides `a`/`b` are kept in the stand (a turn of an
## older save without them is rebuilt from its N, band and day with the old
## rule, `bak_van_stand`); the rest is recomputed at every start.
var B: Dictionary = {}
var _kaart = null            ## Ui.Kaart
var _kaart_stap := ""        ## the step the card on screen was built for
var _t0 := 0
var _bezig := false          ## the fence goes up or the plants grow
var _zit := false            ## the rabbit has bumped and sits

# ------------------------------------------------------------- aanmelding

func definitie() -> Dictionary:
	# None of these may touch `self`: the registry reads `definitie()` from a
	# throwaway instance and frees it again (architecture.md §6.1).
	# The entry and the task card only come with a gardener: a guest with a bed
	# (world.md §5.1 `kan`) — the bed stands in the kas anyway.
	var kan := func(s: Dictionary) -> bool:
		for g in s.get("gasten", []):
			if not str(g.get("bed", "")).is_empty():
				return true
		return false
	# At rest: the garden of the last finished turn, or an empty bed with the
	# stack of fence pieces (`HekjesBeurt.rust_stand`, read at every hersteek).
	var rust_nu := func() -> Array:
		var r := HekjesBeurt.rust_stand(State.s)
		return [{"id": RUST_BAK, "model": str(r["model"]), "x": float(BAK_X),
			"z": float(BAK_Z), "params": r["params"]}]
	return {
		"naam": "Hekjes om de aardbeien",
		"kamer": KAMER,
		"stub": false,
		# an upright phone: the plan over the whole width, and the gardener, the
		# bed and the rabbit just under it, bigger than in the whole room
		"dichtbij": {"van": Vector2(-29.7, 2.6), "tot": Vector2(59.9, 66.0), "hoog": 52.5},
		"hotspot": {"obj": ANKER, "dx": BAK_X - ANKER_X, "dz": BAK_Z - ANKER_Z,
			"icoon": Beurt.ICOON_ZET, "label": Beurt.KNOP, "hoog": 8, "rust": RUST_BAK},
		"modellen": Modellen.tabel(),
		"rust": [{"id": RUST_BAK, "model": MODEL_BAK, "x": float(BAK_X), "z": float(BAK_Z),
			"params": Beurt.RUST_LEEG.duplicate()}],
		"rust_nu": rust_nu,
		"unlock": func(_n: int, _band: int) -> bool: return true,
		"kan": kan,
		"taak": {"id": "hekjes", "icoon": Beurt.ICOON_ZET, "tekst": Beurt.TAAK,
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
	# The animal the child picked on the game bar is the gardener, if he may
	# (world.md §5.8); a turn of another animal is simply not finished.
	var wil := ctx.voorkeur(spelers())
	# Resume when the saved turn is still THIS turn: the same day, hotel and
	# band, not finished — the fence half up, the plants half grown come back.
	var hervat := not (S.is_empty() or g.is_empty() or int(S["dag"]) != dag
			or int(S["N"]) != n or int(S["band"]) != band or _stap() == "af")
	var weg := ""
	# An open question that had a miss comes back UNCHANGED after any exit —
	# another day, another hotel size or band, the game bar's animal switch
	# (wave 2, R2): the bed is built from the turn's own day, N and band, so it
	# is rebuilt from the save, never from today.  The picked animal may take
	# over the stack; the question stays.
	var open := open_vraag(S)
	if open:
		hervat = true
		if not wil.is_empty() and wil != _gast_id():
			weg = _gast_id()
			S["gast"] = wil
		elif g.is_empty():
			S["gast"] = _kies_tuinier(kies, dag, n)
	elif hervat and not wil.is_empty() and wil != _gast_id():
		weg = _gast_id()
		hervat = false
	if not hervat:
		S = _nieuwe_stand(wil if not wil.is_empty() else _kies_tuinier(kies, dag, n), n, band, dag)
	# the rabbit: kept while he is still a guest and not the gardener
	var konijn := str(S.get("konijn", ""))
	if konijn.is_empty() or konijn == _gast_id() or ctx.state.gast_van(konijn).is_empty():
		S["konijn"] = kies_konijn(kies, _gast_id())
	d["stand"] = S
	ctx.speelt(_gast_id())
	B = bak_van_stand(S)
	_t0 = Time.get_ticks_msec()
	_kaart = null
	_kaart_stap = ""
	_bezig = false
	_zit = _stap() in ["plant", "groei"]
	# the bed first: the card hangs on it, so it must stand before the card
	# asks — and the card waits for the gardener (`_begin`)
	_zet_bak()
	State.bewaar()
	_stuur_konijn()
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
	_zit = false

## Who may be the gardener: everyone with a bed.  Nobody yet: the game says so
## and closes.
func _kandidaten() -> Array:
	var uit: Array = []
	for g in ctx.state.s["gasten"]:
		if not str(g.get("bed", "")).is_empty():
			uit.append(g)
	return uit

## Who may be the gardener when the child chooses the animal himself (the game
## bar, world.md §5.8): everyone with a bed, in check-in order.
func spelers() -> Array:
	var uit: Array = []
	for g in _kandidaten():
		uit.append(str(g.get("id", "")))
	return uit

## The gardener the game picks itself: not a rabbit while there is someone
## else — the rabbit is the one who sniffs at the strawberries.
static func _kies_tuinier(kies: Array, dag: int, n: int) -> String:
	var lijst: Array = kies.filter(func(g) -> bool: return str(g.get("kind", "")) != "konijn")
	if lijst.is_empty():
		lijst = kies
	return str((lijst[(dag + n) % lijst.size()] as Dictionary).get("id", ""))

## The cheeky rabbit: a rabbit guest if there is one (Wolkje, Stampertje),
## else Knor the pig, else the first other guest; "" when the gardener is
## alone in the hotel.
static func kies_konijn(kies: Array, tuinier: String) -> String:
	for soort in ["konijn", "varken", ""]:
		for g in kies:
			var id := str(g.get("id", ""))
			if id != tuinier and (soort.is_empty() or str(g.get("kind", "")) == soort):
				return id
	return ""

func _meld_leeg() -> void:
	ctx.ui.wolk({"id": LEEG_ID, "kamer": KAMER, "op": "aan",
		"x": float(BAK_X), "z": float(BAK_Z), "hoog": 12.0,
		"icoon": "🛏", "tekst": Beurt.T_LEEG, "prio": 12})
	if not await na(LEEG_S):
		return
	ctx.ui.wolk_weg(LEEG_ID)
	ctx.sluit()

func _nieuwe_stand(tuinier: String, n: int, band: int, dag: int) -> Dictionary:
	# the bed's two sides go into the turn itself (2026-12-11): the rule may
	# change again, the question of this turn may not (R2)
	var bak := Beurt.maak(n, band, dag)
	return {"gast": tuinier, "konijn": "", "dag": dag, "N": n, "band": band,
		"a": int(bak["a"]), "b": int(bak["b"]),
		"stap": "hek", "hek": 0, "plant": 0, "pog": 0, "missers": 0, "ster": 0}

## The bed of a saved turn: its own sides when it has them; a turn from a save
## of before 2026-12-11 (no `a`/`b`) is rebuilt with the rule it was asked
## under, the same bed and the same four choices (R2).
static func bak_van_stand(st: Dictionary) -> Dictionary:
	if int(st.get("a", 0)) > 0 and int(st.get("b", 0)) > 0:
		return Beurt.bak_van(int(st["a"]), int(st["b"]), int(st["band"]), int(st.get("dag", 0)))
	return Beurt.maak_oud(int(st["N"]), int(st["band"]), int(st["dag"]))

## A turn that came through the save is JSON: every number a float.
static func _normaliseer(st: Dictionary) -> Dictionary:
	for k in ["dag", "N", "band", "hek", "plant", "pog", "missers", "ster"]:
		st[k] = int(st.get(k, 0))
	for k in ["a", "b"]:
		if st.has(k):
			st[k] = int(st[k])
	st["gast"] = str(st.get("gast", ""))
	st["konijn"] = str(st.get("konijn", ""))
	var stap := str(st.get("stap", "hek"))
	st["stap"] = stap if stap in STAPPEN else "hek"
	return st

## A saved turn whose question is still asked and was already answered wrong:
## it may not be swapped for an easier or a fresh one (R2).
static func open_vraag(st: Dictionary) -> bool:
	return not st.is_empty() and str(st.get("stap", "")) in ["hek", "plant"] \
		and int(st.get("pog", 0)) > 0

func _stap() -> String:
	return str(S.get("stap", ""))

func _gast_id() -> String:
	return str(S.get("gast", ""))

func _konijn_id() -> String:
	return str(S.get("konijn", ""))

func _bewaar() -> void:
	if ctx != null and not S.is_empty():
		ctx.data()["stand"] = S
		State.bewaar()

# ---------------------------------------------------- de tuinier en het konijn

## The gardener first, then the question (owner, 2026-09-23: "Zorg dat de
## minigame pas begint wanneer het dier er is").  The bed stands there at once;
## the card comes the moment the gardener stands at the stack — after a walk
## with the hotel's "komt eraan" bubble when he comes from another room.
func _begin() -> void:
	if not await ctx.wacht_op(_gast_id(), Vector2(GAST_X, GAST_Z)):
		if actief:
			ctx.sluit.call_deferred()      # the gardener is gone
		return
	if not actief or S.is_empty() or B.is_empty():
		return
	_kaart_neer()
	_teken()
	match _stap():
		"zet":
			_zet_hek()                 # a reload in the middle of the fence
		"groei":
			_groei()                   # ... or of the plants
	_houd_bij()

## Where the rabbit sniffs: beside the middle of the bed's long side by the
## wall.
func konijn_plek() -> Vector2:
	var b := int(B.get("b", 3))
	return Vector2(float(BAK_X + Modellen.x0(b)) - KONIJN_AF, float(BAK_Z))

## Send the rabbit to the bed: through the doors when he is elsewhere — the
## game calls him, as it calls its gardener (`ctx.wacht_op`), also out of a nap
## in his bed.  Nobody waits for him: the question is the gardener's.
func _stuur_konijn() -> void:
	var id := _konijn_id()
	var d = World.dier(id)
	if id.is_empty() or d == null:
		return
	var p := konijn_plek()
	var na_staat := "wacht"
	if d.kamer != KAMER:
		if str(d.reis_doel) != KAMER:
			World.reis(id, KAMER, {"x": p.x, "z": p.y, "na": na_staat})
			var g := State.gast_van(id)
			if not g.is_empty():
				g["waar"] = KAMER
		# reduced motion walks the doors at once but leaves the last leg to the
		# ticks: put him at his place in the same call, as `ctx.wacht_op` does
		d = World.dier(id)
		if d == null or d.kamer != KAMER or not World.rust():
			return
		World.ga(id, p.x, p.y, na_staat)
		return
	# a stroll of his own (or one left over) does not keep him from the bed
	if Vector2(d.x, d.z).distance_to(p) > 2.0 or not (d.punten as Array).is_empty():
		World.ga(id, p.x, p.y, na_staat)

## The gardener stays at the stack and the rabbit at the bed for the whole
## turn: a waiting guest starts to wander after sixteen seconds (world.md
## §2.6).  Every BLIJF_S both are looked at (the way `koekjes` keeps its baker):
## a gardener elsewhere is sent back, the rabbit sniffs until the fence stands
## and sits after it.  A sulk, a happy hop and a pose are left alone.
func _houd_bij() -> void:
	var tel := 0
	while actief and not S.is_empty():
		if not await na(BLIJF_S):
			return
		if S.is_empty():
			return
		tel += 1
		_houd_tuinier(tel)
		_houd_konijn(tel)

func _houd_tuinier(tel: int) -> void:
	var d = World.dier(_gast_id())
	if d == null or d.kamer != KAMER or not (d.route as Array).is_empty():
		return
	if d.staat in ["sip", "blij", "eet", "slaap", "pose"]:
		return
	var plek := Vector2(GAST_X, GAST_Z)
	var doel := plek
	if not (d.punten as Array).is_empty():
		doel = d.punten[(d.punten as Array).size() - 1]
	var thuis: bool = absf(d.x - plek.x) + absf(d.z - plek.y) <= 2.0
	if doel.distance_to(plek) > 2.0 or (not thuis and d.staat != "loop") \
			or (thuis and d.staat == "wacht" and tel % 8 == 0):
		ctx.wereld.ga(_gast_id(), plek.x, plek.y, "wacht")

func _houd_konijn(tel: int) -> void:
	var id := _konijn_id()
	var d = World.dier(id)
	if id.is_empty() or d == null or World.slaapt(id) or _bezig_konijn:
		return
	if d.kamer != KAMER:
		# called again only while he is awake: the evening round put him to bed
		if str(d.reis_doel) != KAMER and tel % 4 == 0:
			_stuur_konijn()
		return
	if not (d.route as Array).is_empty() or d.staat in ["sip", "eet", "slaap"]:
		return
	# a stroll that does not end at his place is turned back to it
	var p := konijn_plek()
	var doel := Vector2(d.x, d.z)
	if not (d.punten as Array).is_empty():
		doel = d.punten[(d.punten as Array).size() - 1]
	if doel.distance_to(p) > 2.0:
		ctx.wereld.ga(id, p.x, p.y, "wacht")
		return
	if not (d.punten as Array).is_empty():
		return
	# at his place: sniffing until the fence stands, sitting after it — each
	# pose outlasts the next look, so he never stands idle long enough to wander
	ctx.wereld.pose(id, "zit" if _zit else "snuif", KONIJN_POSE)

var _bezig_konijn := false

## The fence stands: the rabbit hops at it, bumps softly, steps back, sits down
## and gets one strawberry.  Without a rabbit in the kas, a short pause.
func _konijn_botst() -> void:
	var id := _konijn_id()
	var d = World.dier(id)
	if id.is_empty() or d == null or d.kamer != KAMER or not (d.route as Array).is_empty() \
			or World.slaapt(id):
		_zit = true
		await na(ZIT_S)
		return
	_bezig_konijn = true
	var p := konijn_plek()
	ctx.wereld.ga(id, p.x + (KONIJN_AF - KONIJN_BOTS), p.y, "")
	if not await na(BOTS_S):
		_bezig_konijn = false
		return
	ctx.snd.au()
	ctx.wereld.ga(id, p.x, p.y, "")
	if not await na(TERUG_S):
		_bezig_konijn = false
		return
	_zit = true
	ctx.wereld.pose(id, "zit", KONIJN_POSE)
	ctx.snd.knabbel()
	ctx.wereld.spetter(KAMER, p.x + 2.0, p.y, 5, ArtDecorKas.AARDBEI, true, 6.0)
	ctx.ui.wolk({"id": LEKKER_ID, "kamer": KAMER, "volg": _volg_dier(id),
		"hoog": LEKKER_HOOG, "icoon": Beurt.ICOON_LEKKER, "tekst": Beurt.T_LEKKER,
		"klas": "goed", "prio": 12})
	if not await na(ZIT_S):
		_bezig_konijn = false
		return
	_bezig_konijn = false

# ------------------------------------------------------------------ de kaart

## The card for the step the turn is in.  Built once per step: a miss changes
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
		"dier": _gast_id(), "titel": "de aardbeienbak"}
	match stap:
		"hek", "plant":
			o["regel"] = Beurt.T_HEK if stap == "hek" else Beurt.T_PLANT
			o["regel2"] = Beurt.T_MAAT % [int(B["a"]), int(B["b"])]
			o["goed"] = goed()
			o["liever"] = B["liever_hek"] if stap == "hek" else B["liever_plant"]
			o["min"] = 1
			# the strip's seed is the turn's own day, not today's: an open
			# question keeps its four numbers across a new day
			o["zaad"] = (hash(KAART_ID + stap) % 100003) + int(S["dag"]) * 17
			o["on_ok"] = _antwoord
		"zet":
			o["icoon"] = Beurt.ICOON_ZET
			o["regel"] = Beurt.T_ZET
		"groei":
			o["icoon"] = Beurt.ICOON_GROEI
			o["regel"] = Beurt.T_GROEI
		_:
			o["icoon"] = Beurt.ICOON_AF
			o["regel"] = Beurt.T_AF5 if bool(B["tweede"]) else Beurt.T_AF
	# the plants fill the bed row by row: its area is a table, so the card
	# writes it as one (`8 × 4 =`); the fence is counted round the edge
	var som := "%d × %d =" % [int(B["a"]), int(B["b"])] if stap == "plant" else ""
	_kaart = ctx.ui.somkaart(BAK_ID, som, o)
	if _kaart == null:
		return
	match stap:
		"zet":
			if int(S["hek"]) > 0:
				_kaart.zet(str(int(S["hek"])))
		"groei":
			if int(S["plant"]) > 0:
				_kaart.zet(str(int(S["plant"])))
		"af":
			_kaart.klaar()
			_kaart.zet(str(int(B["opp"]) if bool(B["tweede"]) else int(B["omtrek"])))

## The answer the question of this step wants.
func goed() -> int:
	if B.is_empty():
		return 0
	return int(B["opp"]) if _stap() == "plant" else int(B["omtrek"])

## One tap on the number strip.  Wrong: the strip has already made the
## gardener sulk (`Ui.misser`); this game only counts it and stays quiet — the
## same question with the same four numbers waits, no fence, nothing helps.
## Right: a tick, `ja`, and the fence goes up (or the plants grow).
func _antwoord(n, k) -> void:
	if n == null or S.is_empty() or B.is_empty():
		return
	var stap := _stap()
	if stap != "hek" and stap != "plant":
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
	S["stap"] = "zet" if stap == "hek" else "groei"
	_bewaar()
	_meld()
	if not await na(SOM_S):
		return
	if S.is_empty():
		return
	_kaart_neer()
	_teken()
	if _stap() == "zet":
		_zet_hek()
	elif _stap() == "groei":
		_groei()

# --------------------------------------------------------- het hek, de plantjes

## The gardener puts the fence up, one piece every HEK_S, and the card counts
## along: 1, 2, 3 …  A reload in the middle goes on from the pieces that stand.
## Then the rabbit bumps, and groep 5 gets its second question.
func _zet_hek() -> void:
	if _bezig:
		return
	_bezig = true
	var eerst := true
	while actief and not S.is_empty() and _stap() == "zet" and int(S["hek"]) < int(B["omtrek"]):
		if not await na(HEK_EERST if eerst else HEK_S):
			return
		eerst = false
		if S.is_empty() or _stap() != "zet":
			break
		S["hek"] = int(S["hek"]) + 1
		ctx.snd.plop(mini(int(S["hek"]), 16))
		if _kaart != null:
			_kaart.zet(str(int(S["hek"])))
		_bewaar()
		_teken()
	_bezig = false
	if not actief or S.is_empty() or _stap() != "zet":
		return
	if World.dier(_gast_id()) != null:
		ctx.wereld.set_mood(_gast_id(), "bouncy")
	await _konijn_botst()
	if not actief or S.is_empty() or _stap() != "zet":
		return
	S["stap"] = "plant" if bool(B["tweede"]) else "groei"
	_bewaar()
	_kaart_neer()
	_teken()
	if _stap() == "groei":
		_groei()

## A plant grows on every tile, a column of b at a time; the card counts in
## steps of b.  Then the end.
func _groei() -> void:
	if _bezig:
		return
	_bezig = true
	var eerst := true
	var b := int(B["b"])
	# the rabbit has had his strawberry: his bubble goes, the plants come
	ctx.ui.wolk_weg(LEKKER_ID)
	while actief and not S.is_empty() and _stap() == "groei" and int(S["plant"]) < int(B["opp"]):
		if not await na(GROEI_EERST if eerst else GROEI_S):
			return
		eerst = false
		if S.is_empty() or _stap() != "groei":
			break
		var voor := int(S["plant"])
		S["plant"] = mini(voor + b, int(B["opp"]))
		ctx.snd.pluk()
		var tp := HekjesBeurt.tegel(voor, b)
		var m := Modellen.midden(Vector2i(tp.x, 0), int(B["a"]), b)
		ctx.wereld.spetter(KAMER, float(BAK_X) + m.x + float(Modellen.TEGEL * b) * 0.5 - 1.5,
			float(BAK_Z) + m.y, 3, ArtDecorKas.BLAD_D, true, 3.0)
		if _kaart != null:
			_kaart.zet(str(int(S["plant"])))
		_bewaar()
		_teken()
	_bezig = false
	if not actief or S.is_empty() or _stap() != "groei":
		return
	_klaar()

## The garden is ready: the tick, the adaptive signal once, the star, the
## gardener is delighted, the finished garden is remembered for the kas at
## rest, and a moment later the game closes itself.
func _klaar() -> void:
	S["stap"] = "af"
	ctx.state.tel(int(S["missers"]) == 0, Time.get_ticks_msec() - _t0)
	if int(S["ster"]) == 0:
		S["ster"] = 1
		ctx.taak_klaar("hekjes", {"sterren": 1})
	# only now, after the last right answer, does the garden stay (R2)
	ctx.data()["tuin"] = {"a": int(B["a"]), "b": int(B["b"]), "stro": bool(B["stro"])}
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

## The bed as it stands, as ONE piece of loose decor.  Re-issuing the same id
## replaces the piece: that is how a fence piece goes up.
func _zet_bak() -> void:
	ctx.wereld.decor(KAMER, {"id": BAK_ID, "model": MODEL_BAK,
		"x": float(BAK_X), "z": float(BAK_Z), "params": bak_params()})

## What the bed in the world shows now.
func bak_params() -> Dictionary:
	if B.is_empty() or S.is_empty():
		return Beurt.RUST_LEEG.duplicate()
	return {"a": int(B["a"]), "b": int(B["b"]), "stro": bool(B["stro"]),
		"hek": int(S["hek"]), "plant": int(S["plant"]),
		"stapel": Beurt.stapel(int(B["omtrek"]), int(S["hek"]))}

## What the plan shows now: the same bed, and in groep 5 the two sides.
func plan_params() -> Dictionary:
	var p := bak_params()
	p.erase("stapel")
	p["maten"] = bool(p.get("stro", false))
	return p

## Everything in and around the bed, but never the card (see `_kaart_neer`).
func _teken() -> void:
	if not actief or ctx == null or S.is_empty() or B.is_empty():
		return
	_zet_bak()
	_groot_plan()
	_maten()
	ctx.wereld.vuil()
	_meld()

## Groep 5: the bed is under straw, so its two sides carry their numbers — on
## the long side (a) and on the front (b), the sides you see from the door.
func _maten() -> void:
	if not bool(B.get("stro", false)):
		return
	# they never change during a turn; made anew with every fence piece they flash
	# at (0, 0) for a frame, on an upright phone right beside the plan
	if Ui.staand() and Hits.spot(TAG_A) != null and Hits.spot(TAG_B) != null:
		return
	var a := int(B["a"])
	var b := int(B["b"])
	var x1 := float(Modellen.x0(b) + Modellen.TEGEL * b)
	var z1 := float(Modellen.z0(a) + Modellen.TEGEL * a)
	ctx.ui.getal_tag({"x": float(BAK_X) + x1 + 1.0, "z": float(BAK_Z)}, a,
		{"id": TAG_A, "kamer": KAMER, "y": 4.0})
	ctx.ui.getal_tag({"x": float(BAK_X), "z": float(BAK_Z) + z1 + 1.0}, b,
		{"id": TAG_B, "kamer": KAMER, "y": 4.0})

## The bed large and flat beside the gardener (`HekjesPlan`), from the moment
## the card asks until the game closes.  It hangs in the FIXED layer, so a
## name plate steps aside for it and it never jumps; it stands beside the
## gardener, never over him — a miss is only his disappointed face.
func _groot_plan() -> void:
	var p := plan_params()
	var s := Hits.spot(PLAN_ID)
	if s != null and is_instance_valid(s.knoop) and s.knoop is HekjesPlan:
		(s.knoop as HekjesPlan).zet(p)
		return
	var plan := HekjesPlan.new()
	plan.meet = _plan_maat
	plan.zet(p)
	ctx.hotspots.maak({"id": PLAN_ID, "kind": "eigen", "knoop": plan, "kamer": KAMER,
		"x": float(BAK_X), "z": float(BAK_Z), "y": PLAN_HOOG, "op": "midden",
		"geen_vlak": true, "vast": true, "prio": 20, "volg": _volg_plan()})

## Every placement: the plan stands as near to the bed as it can, in the
## largest free part of the frame beside the gardener.  `Hits` clamps it into
## the frame after that.
func _volg_plan() -> Callable:
	return func() -> Dictionary:
		var vak := _plan_regio()
		var maat := _plan_maat()
		if vak.size.x <= 0.0 or maat.x <= 0.0:
			return {}
		if Ui.staand():
			return _punt_op(vak.get_center())
		var bak: Vector2 = World.mik_punt(float(BAK_X), float(BAK_Z), PLAN_HOOG)
		var x := clampf(bak.x, vak.position.x + maat.x * 0.5,
			maxf(vak.position.x + maat.x * 0.5, vak.end.x - maat.x * 0.5))
		var y := clampf(bak.y, vak.position.y + maat.y * 0.5,
			maxf(vak.position.y + maat.y * 0.5, vak.end.y - maat.y * 0.5))
		return _punt_op(Vector2(x, y))

## The world point (in this room, at some height) that `World.mik_punt` puts on
## the screen point `doel` — the projection is affine, so three probes give it
## exactly (as `games/koekjes` places its board).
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

## Where the plan may stand at all: the frame over the maths bar, or — without
## a bar — over the floating card and its strip.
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

## How tall the floating card with its strip under it is, plus the air between.
func _kaart_ruimte() -> float:
	var h := 0.0
	var k := Hits.spot(KAART_ID)
	if k != null and is_instance_valid(k.knoop) and k.knoop is UiSomkaart:
		h += Ui.kaart_mat(k.knoop as UiSomkaart).y + float(Hits.GAT)
	var st := Hits.spot(STROOK_ID)
	if st != null and is_instance_valid(st.knoop):
		h += (st.knoop as Control).get_combined_minimum_size().y + float(Hits.KLEEF)
	return h

## The part of the free frame the plan goes in: right of the gardener, left of
## him, over him or under him — whichever gives the largest tiles.
func _plan_regio() -> Rect2:
	var vrij := _plan_vrij()
	if Ui.staand():
		# over the gardener and his name plate, on the whole width; measured on
		# his box AT HIS PLACE standing still, so a sulk or a hop does not make
		# the plan jump
		var rust := World.vlak_in_rust(_gast_id(), GAST_X, GAST_Z)
		if rust.size.x > 0.0:
			vrij.size.y = clampf(rust.position.y - 28.0 - float(Hits.GAT) - vrij.position.y,
				0.0, vrij.size.y)
		return vrij
	var dier := World.vlak_van_dier(_gast_id())
	if dier.size.x <= 0.0 or not vrij.intersects(dier):
		return vrij
	# his name plate stands over his head: keep that free as well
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
	var c := HekjesPlan.cellen(plan_params())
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

## As large as its part of the frame allows, between CEL_MIN and CEL_MAX a tile.
func _plan_maat() -> Vector2:
	var p := plan_params()
	var c := HekjesPlan.cellen(p)
	var vak := _plan_regio()
	var cel := minf(vak.size.x * 0.96 / c.x, vak.size.y * 0.96 / c.y)
	if Ui.staand():
		cel = minf(vak.size.x / c.x, vak.size.y / c.y)
	cel = clampf(cel, CEL_MIN, CEL_MAX)
	return HekjesPlan.maat_bij(floorf(cel), p)

func _volg_dier(id: String) -> Callable:
	return func() -> Dictionary:
		var d = World.dier(id)
		if d == null:
			return {}
		return {"x": d.x, "z": d.z, "kamer": d.kamer, "vlak": World.vlak_van_dier(id)}

# ------------------------------------------------------------------ probe

## The turn as the tests and the browser tools read it.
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
	print("[probe] hekjes stap=", _stap(), " band=", int(S["band"]), " N=", int(S["N"]),
		" bak=", int(B["a"]), "x", int(B["b"]), " omtrek=", int(B["omtrek"]),
		" opp=", int(B["opp"]), " hek=", int(S["hek"]), " plant=", int(S["plant"]),
		" missers=", int(S["missers"]), " ster=", int(S["ster"]), " gast=", _gast_id(),
		" konijn=", _konijn_id())
	var st := Hits.spot(STROOK_ID)
	if st == null or not is_instance_valid(st.knoop) or not st.knoop.visible:
		return
	var rij := (st.knoop as Control).get_node_or_null("Rij")
	if rij != null:
		var namen: Array[String] = []
		for k in rij.get_children():
			namen.append(str(k.name).trim_prefix("Kn"))
		print("[probe] hekjes keuzes=", ",".join(namen))
