extends MiniGame
## kegels — "De kegelbaan" ⚽ in de gang (golf3, 2026-12-11;
## spec: `.fanout/specs/godot/games-g-kegels.md`).
##
## A turn:
##   1. The animal of the turn walks to the start of a lane laid along the
##      corridor; ten pins stand at its far end (4-3-2-1), every pin worth v
##      (`🎈 elk 8` beside them).  The ball rolls by itself; the pins that
##      fall are swept away at once — only the standing ones stay.
##   2. Cards, one after the other, each a strip of four numbers:
##      `⚽ Hoeveel kegels vielen om?` (10 − 3 =), band 4/5 then
##      `📋 Hoeveel punten is deze worp waard?` (7 × 8 =), band 5 "samen" then
##      `📋 Hoeveel punten zijn het samen?` (35 + 49 =; the board says
##      `📋 Eerst 35 punten` from the start).  Band 5 "terug": the
##      board already says `📋 48 punten`, nothing has rolled yet:
##      `⚽ Hoeveel kegels moeten er om?` (__ × 8 = 48) — the ball rolls only
##      after the right answer (commit first, then watch).
##   3. Wrong: the strip's central miss (`Ui.misser` on the bowler) and
##      nothing else — no pin comes back, no ball rolls, the SAME card.
##   4. Right (the last card): one star, the points go on the board, the
##      pins stand up again, the bowler cheers; a moment later it closes.
##
## R1: one maths tap per card, no other tap.  R2: the turn lives in
## `ctx.data()["stand"]` with its own N, band, day and number; a question
## with a miss comes back unchanged after ⬅ Terug, a reload, a new day and
## another N or band.

const Beurt := preload("res://games/kegels/beurt.gd")
const Modellen := preload("res://games/kegels/modellen.gd")

const KAMER := "gang"
const TAAK := "kegels"
const KAART_ID := "kg_som"
const STROOK_ID := "kg_som_keuzes"
const WAARDE_ID := "kg_waarde"
const BORD_WOLK := "kg_bord_wolk"
const VEGEN_ID := "kg_vegen"
const BLIJ_ID := "kg_blij"
const AF_ID := "kg_af"
const LEEG_ID := "kg_leeg"
## The game's own loose decor (gone with the game, `World.decor_wis_eigenaar`).
const BAAN_ID := "kg_baan"
const BAL_ID := "kg_bal"
const BORD_ID := "kg_bord"
const KEGEL := "kg_kegel_"
## The rack resting against the back wall while nobody plays: the entry
## button hangs on it (`definitie().rust`).
const RUST_REK := "rust_kegels_rek"
const REK_X := 72.0
const REK_Z := 3.0

## The lane along the corridor (120 × 36): from x 38 to 78, z 8 … 22.  The
## pins stand between the two plants of the front edge (36, 30) and (108, 30):
## further right the plant at x 108 hid them on the tablet (found in play).
const BAAN := Vector2(58.0, 15.0)
const KOP_X := 62.0          ## the head pin
const RIJ_DX := 4.0          ## the rows behind it
const PLEK_DZ := 4.0
const BAL_VAN := Vector2(40.0, 15.0)
const WERPER := Vector2(33.0, 14.0)
## On an upright phone (`Ui.staand`, 2026-12-22) the camera stands close to the
## lane (`definitie().dichtbij`), and there the plant at (36, 30) hid half the
## bowler: he stands on the far side of the lane's start, clear of its leaves.
const WERPER_STAAND := Vector2(37.0, 7.0)
const BORD := Vector2(72.0, 1.0)
const KAART_HOOG := 22.0
const BORD_WOLK_HOOG := 28.0 ## upright: the middle of the board's bubble, over the board (20 high)

const ROL_S := 0.9           ## the ball rolls this long
const ROL_STAPPEN := 9
const VEEG_S := 0.7          ## the fallen pins lie this long, then they are swept
const VOLGENDE_S := 0.6      ## a right card, then the next one this much later
const AF_S := 3.6
const LEEG_S := 1.8
const BLIJF_STAAND := 0.5    ## upright: before he has gone two steps
const BLIJF_S := 1.5
## The payoff (2026-12-17, "levendig"): after the last right answer the pins
## that fell stand up again ONE BY ONE — each drops back onto its spot with a
## plop a little higher than the one before and a sparkle: the fallen pins
## count themselves once more (7 pins, 7 × 8 points).  Inside AF_S: the game
## closes when it always did.  Not after "terug" (there the ball rolls after
## the answer, and the child must see the throw).  Decoration only: with
## `World.levendig()` off the fallen pins stay away, as before.
const FEEST_EERST := 0.6
const FEEST_KEGEL := 0.18
const FEEST_VAL := 4.0       ## voxels a pin drops back onto its spot

## Test hook: every wait of the throw is multiplied by this.
static var tempo := 1.0

## The turn.  Every number is read back through `int()`: JSON hands floats.
var S: Dictionary = {}
## The numbers of this turn (`Beurt.maak`) — recomputed at every start.
var B: Dictionary = {}
var _kaart = null
var _t0 := 0
var _feest_n := 0            ## pins that stood up in this turn's payoff (test hook)

# ------------------------------------------------------------- aanmelding

func definitie() -> Dictionary:
	# None of these may touch `self`: the registry reads `definitie()` from a
	# throwaway instance and frees it again (architecture.md §6.1).
	return {
		"naam": "De kegelbaan",
		"kamer": KAMER,
		"stub": false,
		"hotspot": {"obj": RUST_REK, "icoon": Beurt.ICOON, "label": Beurt.T_KNOP,
			"hoog": 14, "rust": RUST_REK},
		"modellen": Modellen.tabel(),
		"rust": [{"id": RUST_REK, "model": "kegels_rek", "x": REK_X, "z": REK_Z}],
		# an upright phone: the bowler, the whole lane with its pins and the board
		"dichtbij": {"van": Vector2(34, -6), "tot": Vector2(78, 26), "hoog": 30},
		"unlock": func(n: int, _band: int) -> bool: return n >= 1,
		"taak": {"id": TAAK, "icoon": Beurt.ICOON, "tekst": Beurt.T_TITEL, "kamer": KAMER,
			"prio": 6},
	}

# ------------------------------------------------------------ start / stop

func start(_c: SpelCtx) -> void:
	var tabel := Modellen.tabel()
	for naam in tabel:
		if not Art.heeft_model(naam):
			Art.registreer_model(naam, tabel[naam])
	_zet_baan()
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
	# (R2): the turn is seeded on its own N, band, day and number.
	if open_vraag(S):
		hervat = true
		if g.is_empty() and wil.is_empty():
			S["gast"] = str((kies[posmod(dag + n, kies.size())] as Dictionary).get("id", ""))
	if hervat and not wil.is_empty() and wil != _gast_id():
		# another animal on the game bar takes over the turn as it stands
		# (review 2026-12-11: it went back to card 1 and asked a right answer
		# again); the pins it finds are the pins of this throw
		weg = _gast_id()
		S["gast"] = wil
	if not hervat:
		var nr := int(d.get("beurt_nr", 0))
		B = Beurt.maak(n, band, dag, nr)
		if wil.is_empty():
			g = kies[posmod(int(B["werper"]), kies.size())]
		else:
			g = ctx.state.gast_van(wil)
		S = {"gast": str(g.get("id", "")), "dag": dag, "N": n, "band": band, "nr": nr,
			"stap": str(Beurt.stappen(B)[0]), "missers": 0, "ster": 0}
	d["stand"] = S
	ctx.speelt(_gast_id())
	B = _beurt_uit(S)
	_kaart = null
	_t0 = Time.get_ticks_msec()
	State.bewaar()
	# all ten stand before the throw (and in the inverse, where it comes
	# after the answer); a resumed turn shows only the ones left standing
	var vers := _stap() == str(Beurt.stappen(B)[0]) and int(S["missers"]) == 0 \
		and not bool(S.get("gerold", false))
	_zet_kegels(vers or _stap() == "terug")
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

## Who bowls: everyone with a bed, in check-in order.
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
		"x": BAAN.x, "z": BAAN.y, "hoog": 20.0,
		"icoon": "🛏", "tekst": "nog geen gasten", "prio": 12})
	if not await na(LEEG_S):
		return
	ctx.ui.wolk_weg(LEEG_ID)
	ctx.sluit()

## A turn that came through the save is JSON: every number a float.
static func _normaliseer(st: Dictionary) -> Dictionary:
	for k in ["dag", "N", "band", "nr", "missers", "ster"]:
		st[k] = int(st.get(k, 0))
	st["gast"] = str(st.get("gast", ""))
	var stap := str(st.get("stap", "vallen"))
	st["stap"] = stap if stap in ["vallen", "punten", "samen", "terug", "af"] else "vallen"
	return st

static func _beurt_uit(st: Dictionary) -> Dictionary:
	return Beurt.maak(int(st.get("N", 1)), int(st.get("band", 4)), int(st.get("dag", 1)),
		int(st.get("nr", 0)))

## A saved turn whose question is still asked and was already answered wrong
## at least once: it may not be swapped for an easier or a fresh one (R2).
static func open_vraag(st: Dictionary) -> bool:
	return not st.is_empty() and str(st.get("stap", "")) != "af" \
		and int(st.get("missers", 0)) > 0

func _stap() -> String:
	return str(S.get("stap", ""))

func _gast_id() -> String:
	return str(S.get("gast", ""))

func _bewaar() -> void:
	if ctx != null and not S.is_empty():
		ctx.data()["stand"] = S
		State.bewaar()

# ------------------------------------------------------------ de beurt

## The bowler first (owner, 2026-09-23: the game begins when the animal is
## there), then the throw — unless it was thrown already (a resumed turn) or
## it is the inverse, where the ball rolls only after the right answer.
func _begin() -> void:
	if not await ctx.wacht_op(_gast_id(), werper()):
		if actief:
			ctx.sluit.call_deferred()
		return
	if not actief or S.is_empty() or B.is_empty():
		return
	_t0 = Time.get_ticks_msec()
	_toon_bord()
	if _stap() == str(Beurt.stappen(B)[0]) and _stap() != "terug" and int(S["missers"]) == 0 \
			and not bool(S.get("gerold", false)):
		await _rol()
		if not actief or S.is_empty():
			return
		S["gerold"] = true
		_bewaar()
	_toon()
	_houd_bij_de_baan()

func _houd_bij_de_baan() -> void:
	var tel := 0
	while actief and not S.is_empty():
		if not await na(BLIJF_STAAND if Ui.staand() else BLIJF_S):
			return
		if S.is_empty():
			return
		var d = World.dier(_gast_id())
		if d == null or d.kamer != KAMER or not d.route.is_empty():
			continue
		if d.staat in ["sip", "blij", "eet", "slaap", "pose"]:
			continue
		if Ui.staand():
			# that close to the lane he would stroll in front of the pins
			tel += 1
			if _dwaalt(d, werper(), tel):
				ctx.wereld.ga(_gast_id(), werper().x, werper().y, "wacht")
			continue
		if d.staat == "loop":
			continue
		var plek := werper()
		if absf(d.x - plek.x) + absf(d.z - plek.y) > 2.0:
			ctx.wereld.ga(_gast_id(), plek.x, plek.y, "wacht")

## Should he be sent (back) to his place?  Upright (`Ui.staand`) he may not
## stroll off at all — a waiting guest does after sixteen seconds (world.md §2.6),
## a sulking one right after his sulk: he is called back while he still walks,
## and every eight seconds told again to wait.
func _dwaalt(d, plek: Vector2, tel: int) -> bool:
	var doel := plek
	if not (d.punten as Array).is_empty():
		doel = d.punten[(d.punten as Array).size() - 1]
	var thuis: bool = absf(d.x - plek.x) + absf(d.z - plek.y) <= 2.0
	return doel.distance_to(plek) > 2.0 or (not thuis and str(d.staat) != "loop") \
		or (thuis and str(d.staat) == "wacht" and tel % 16 == 0)

## Where the bowler stands on this screen.
static func werper() -> Vector2:
	return WERPER_STAAND if Ui.staand() else WERPER

## The ball rolls down the lane; the pins of the turn fall and are swept away.
func _rol() -> void:
	ctx.snd.zwiep()
	for i in range(1, ROL_STAPPEN + 1):
		var t := float(i) / float(ROL_STAPPEN)
		ctx.wereld.decor(KAMER, {"id": BAL_ID, "model": "kegels_bal",
			"x": lerpf(BAL_VAN.x, KOP_X - 2.0, t), "z": BAL_VAN.y})
		if not await na(ROL_S * tempo / float(ROL_STAPPEN)):
			return
	ctx.snd.plof()
	ctx.wereld.spetter(KAMER, KOP_X + 6.0, BAAN.y, 8, Modellen.WIT, true, 6.0)
	ctx.wereld.decor_weg(KAMER, BAL_ID)
	if not await na(VEEG_S * tempo):
		return
	_zet_kegels(false)
	ctx.ui.wolk({"id": VEGEN_ID, "kamer": KAMER, "op": "aan", "x": KOP_X + 8.0,
		"z": BAAN.y + 6.0, "hoog": 14.0, "icoon": Beurt.ICOON_VEGEN, "tekst": Beurt.T_VEGEN,
		"prio": 8})
	if not await na(VEEG_S * tempo):
		return
	ctx.ui.wolk_weg(VEGEN_ID)

## The card of the step the turn is on.  A miss changes nothing on it, so the
## strip keeps its pause and its four numbers (S5).
func _toon() -> void:
	if not actief or S.is_empty() or B.is_empty():
		return
	var k := Beurt.kaart(B, _stap())
	if k.is_empty():
		return
	_kaart = ctx.ui.somkaart(BORD_ID, str(k["som"]), {
		"id": KAART_ID, "kamer": KAMER, "hoog": KAART_HOOG, "icoon": str(k["icoon"]),
		"regel": str(k["regel"]), "goed": int(k["goed"]), "liever": k["liever"],
		"min": int(k["min"]), "max_getal": int(k["max"]), "dier": _gast_id(),
		"titel": "de kegels", "zaad": int(k["zaad"]), "spreid": true, "on_ok": _antwoord,
	})
	_meld()

## One tap on the number strip.  Wrong: the card already made the bowler sulk
## and paused the strip (`Ui.misser`); the game counts the miss and says
## nothing more.  Right: the next card, or the end.
func _antwoord(n, k) -> void:
	if n == null or S.is_empty() or B.is_empty():
		return
	var kaart := Beurt.kaart(B, _stap())
	if kaart.is_empty():
		return
	var goed := int(kaart["goed"])
	if int(n) != goed:
		S["missers"] = int(S["missers"]) + 1
		ctx.snd.zacht()
		_bewaar()
		_meld()
		return
	if k != null:
		k.klaar()
		k.zet(str(goed))
	ctx.snd.ja()
	var stappen := Beurt.stappen(B)
	var i := stappen.find(_stap())
	if i >= 0 and i + 1 < stappen.size():
		S["stap"] = str(stappen[i + 1])
		_bewaar()
		if not await na(VOLGENDE_S):
			return
		if S.is_empty():
			return
		_kaart = null
		_toon()
		return
	_klaar()

## All right: the adaptive signal (first try = no misses), one star for
## taking part — and only now the inverse throw rolls, the points go on the
## board, the bowler cheers.
func _klaar() -> void:
	var was := _stap()
	S["stap"] = "af"
	ctx.state.tel(int(S["missers"]) == 0, Time.get_ticks_msec() - _t0)
	ctx.data()["beurt_nr"] = int(S["nr"]) + 1
	if int(S["ster"]) == 0:
		S["ster"] = 1
		ctx.taak_klaar(TAAK)
	_bewaar()
	ctx.ui.wolk_weg(KAART_ID)
	if was == "terug":
		_zet_kegels(true)
		await _rol()
		if not actief or S.is_empty():
			return
	var uitslag := Beurt.T_BORD % int(B["totaal"])
	if str(B["soort"]) == "tellen":
		uitslag = "%d kegels" % int(B["vallen"])
	if Ui.staand():
		# upright what one pin is worth has been used, and the pins that stand up
		# again need its place
		ctx.ui.wolk_weg(WAARDE_ID)
	_bord_wolk(uitslag)
	ctx.snd.hoera()
	ctx.wereld.mood(_gast_id(), "blij")
	ctx.ui.wolk({"id": BLIJ_ID, "kamer": KAMER, "op": "aan", "obj": _gast_id(),
		"icoon": Beurt.ICOON_BLIJ, "tekst": Beurt.T_BLIJ, "prio": 9})
	ctx.wereld.spetter(KAMER, werper().x, werper().y, 10, ArtEffect.STER_KL[0], true, 18.0)
	_meld()
	# the pins that fell stay away until it closes: the child sees the throw —
	# levendig, once the bubbles are read, they stand up again one by one
	if was != "terug":
		_feest()
	if not await na(AF_S):
		return
	if S.is_empty() or _stap() != "af":
		return
	ctx.sluit()

## The payoff (see FEEST_EERST).  Every pin is the game's own decor, so
## `stop()` takes it away with the rest.
func _feest() -> void:
	if not World.levendig():
		return
	if not await na(FEEST_EERST):
		return
	var staat: Array = B.get("staat", [])
	var op := Beurt.opstelling()
	var n := 0
	for i in op.size():
		if i < staat.size() and bool(staat[i]):
			continue
		if not actief or S.is_empty() or _stap() != "af":
			return
		n += 1
		_feest_n += 1
		var p := _kegel_plek(op[i])
		var id := KEGEL + str(i)
		ctx.wereld.decor(KAMER, {"id": id, "model": "kegels_kegel", "x": p.x, "z": p.y,
			"hoog": FEEST_VAL})
		ctx.snd.plop(mini(n + 2, 16))
		World.sfeer.fonkel(p.x, p.y, 10.0)
		ctx.wereld.vuil()
		if not await na(FEEST_KEGEL * 0.4):
			return
		if not actief or S.is_empty() or _stap() != "af":
			return
		ctx.wereld.decor(KAMER, {"id": id, "model": "kegels_kegel", "x": p.x, "z": p.y})
		ctx.wereld.vuil()
		if not await na(FEEST_KEGEL * 0.6):
			return

func feest_n() -> int:
	return _feest_n

# ------------------------------------------------------------------ tekenen

func _zet_baan() -> void:
	ctx.wereld.decor(KAMER, {"id": BAAN_ID, "model": "kegels_baan", "x": BAAN.x, "z": BAAN.y})
	ctx.wereld.decor(KAMER, {"id": BORD_ID, "model": "kegels_bord", "x": BORD.x, "z": BORD.y})

## The pins: all ten (`alle`), or only the ones still standing after the throw.
func _zet_kegels(alle: bool) -> void:
	var staat: Array = B.get("staat", [])
	var op := Beurt.opstelling()
	for i in op.size():
		var id := KEGEL + str(i)
		if alle or (i < staat.size() and bool(staat[i])):
			var p := _kegel_plek(op[i])
			ctx.wereld.decor(KAMER, {"id": id, "model": "kegels_kegel", "x": p.x, "z": p.y})
		else:
			ctx.wereld.decor_weg(KAMER, id)

static func _kegel_plek(rp: Vector2i) -> Vector2:
	var in_rij := int(Beurt.RIJEN[rp.x])
	return Vector2(KOP_X + RIJ_DX * float(rp.x),
		BAAN.y + PLEK_DZ * (float(rp.y) - float(in_rij - 1) / 2.0))

## The value of a pin beside the triangle, and the board's number (band 5):
## the first throw, or the points of the inverse.  Both stay the whole turn.
func _toon_bord() -> void:
	if B.is_empty():
		return
	if str(B["soort"]) != "tellen":
		# right of the triangle, behind its back row: in front of it the bubble
		# hid a standing pin on the tablet (found in play)
		ctx.ui.wolk({"id": WAARDE_ID, "kamer": KAMER, "op": "aan", "x": KOP_X + 17.0,
			"z": BAAN.y - 2.0, "hoog": 10.0, "icoon": "🎈",
			"tekst": Beurt.T_WAARDE % int(B["waarde"]), "prio": 7})
	var bord := 0
	if str(B["soort"]) == "samen":
		bord = int(B["eerder"])
	elif str(B["soort"]) == "terug":
		bord = int(B["totaal"])
	if bord > 0:
		var tekst: String = Beurt.T_BORD_EERST % bord if str(B["soort"]) == "samen" else Beurt.T_BORD % bord
		_bord_wolk(tekst)

## What the score board says.  Upright always over the board: under it are the
## pins, the toast and what a pin is worth.
func _bord_wolk(tekst: String) -> void:
	var o := {"id": BORD_WOLK, "kamer": KAMER, "op": "aan", "x": BORD.x, "z": BORD.y,
		"hoog": 22.0, "icoon": Beurt.ICOON_BORD, "tekst": tekst, "prio": 10}
	if Ui.staand():
		o["op"] = "midden"
		o["hoog"] = BORD_WOLK_HOOG
	ctx.ui.wolk(o)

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
	var k := Beurt.kaart(B, _stap())
	print("[probe] kegels stap=", _stap(), " band=", int(B["band"]), " N=", int(S["N"]),
		" soort=", str(B["soort"]), " goed=", int(k.get("goed", -1)),
		" missers=", int(S["missers"]), " ster=", int(S["ster"]))
