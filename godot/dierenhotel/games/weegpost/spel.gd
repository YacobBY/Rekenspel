extends MiniGame
const POST := preload("res://games/post/spel.gd")
## De pakjesweger 📦 — de postkamer (2026-12-15; spec:
## .fanout/specs/godot/games-g-weegpost.md; shape copied from `groei`).
##
## In the postkamer, in front of the right half of the sorting shelf, stands a
## parcel scale with a big round dial (its own resting prop, as `nota`'s desk;
## the entry hangs on it).  For one turn the animal of the turn is the post
## clerk and weighs the parcel of the day:
##   1. The clerk walks to the scale.  The board (`WeegpostBord`, `kind:
##      "eigen"`) shows the scale large: groep 4 a dial to 20 kg (a number per
##      5, marks per kilo and half kilo), groep 5 a dial to 2000 g (a number
##      per 500, marks per 100 and 50).
##   2. Card 1 (`goed: n`): "⚖️ Hoeveel kilo is het pakje?" (13) /
##      "⚖️ Hoeveel gram is het pakje?" (1350).
##   3. Wrong: the strip answers it centrally (`Ui.misser`: the clerk sulks,
##      `🔄 Nog een keer`) and the SAME question stays — nothing moves.
##   4. Right: card 2, the fine marks gone, the parcel carries its weight:
##      groep 4 a second parcel "8 kg" — together (21) or how much heavier (7);
##      groep 5 the postage step "tot 2 kg" (650) or a second parcel
##      "1 kg 300 g" in grams (1300).
##   5. Right: only now a stamp goes on the parcel, the little post cart comes
##      and takes it away; the star, and a moment later the game closes itself.
##
## Maths first (R1): every tap of the child is an answer — reken 2, spel 0; the
## walking, the stamp, the cart and the closing come by themselves.  The turn
## lives in `ctx.data()["stand"]`; a missed question comes back unchanged after
## any exit (R2: the turn is rebuilt from its own N, band, day and number, the
## strip is seeded on the turn's day and number).  `beurt_nr` counts the
## finished turns, so a second turn on one day is another one.

const KAMER := "postkamer"
const Beurt := preload("res://games/weegpost/beurt.gd")
const Modellen := preload("res://games/weegpost/modellen.gd")

## The scale in front of the right half of the shelf (x 7..89, z 1..11):
## platform x 65..75, z 19..29, the cart rolls off to its right up to x 93;
## clear of the counter (x 0..15), the mail cart (x 30..52, z 37..51), the sack
## (86, 40) and nota's desk (x 62..80, z 56..72).  `mijd` in rooms.gd keeps the
## floor under it free.
const WEGER_X := 70
const WEGER_Z := 24
## The clerk stands left of the scale, never in front of its dial.
const GAST_X := 56.0
const GAST_Z := 28.0
## ... but on an upright phone (`Ui.staand`) out on the floor: the camera puts
## that spot in the lower left corner of the room part (`dichtbij`), and the
## board has everything right of him, over the whole height.
const GAST_STAAND := Vector2(24, 64)

const RUST := "rust_wp_weger"
const WEGER_ID := "wp_weger"
const KAART_ID := "wp_kaart"
const STROOK_ID := "wp_kaart_keuzes"
const BORD_ID := "wp_bord"
const LEEG_ID := "wp_leeg"
const MODEL := "weegpost_weger"

const KNOP_HOOG := 26
const KAART_HOOG := 12.0
const BORD_HOOG := 18.0
const CEL_MIN := 16.0        ## one unit of the board is at least this many pixels ...
const CEL_MAX := 80.0        ## ... and at most this many

const SOM_S := 0.6           ## a right answer, then the next step
const KAR_EERST := 0.5
const KAR_S := 0.45          ## one step of the stamp and the cart every KAR_S
const KAR_N := WeegpostBord.KAR_N
const AF_S := 3.2            ## the end card is readable this long before it closes
const LEEG_S := 1.8
const BLIJF_S := 1.5         ## how often the clerk is looked at

const STAPPEN := ["v1", "v2", "kar", "af"]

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
		"naam": "De pakjesweger",
		"kamer": KAMER,
		# an upright phone: worked out so that GAST_STAAND lands in the lower left
		# corner, a little bigger than in the whole room
		"dichtbij": {"van": Vector2(-22.8, -29.7), "tot": Vector2(61.2, 33.0), "hoog": 50.3},
		"stub": false,
		# the button hangs on the resting scale itself
		"hotspot": {"obj": RUST, "icoon": Beurt.ICOON, "label": Beurt.KNOP, "hoog": KNOP_HOOG,
			"rust": RUST},
		"modellen": Modellen.tabel(),
		"rust": [{"id": RUST, "model": MODEL, "x": float(WEGER_X), "z": float(WEGER_Z),
			"params": {"pakje": "weger"}}],
		"unlock": func(n: int, _band: int) -> bool: return n >= 1,
		"kan": kan,
		"taak": {"id": "weegpost", "icoon": Beurt.ICOON, "tekst": Beurt.TAAK,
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
	# whose answers were both right but whose parcel was still on its way.
	if open_vraag(S) or (not S.is_empty() and _stap() == "kar"):
		hervat = true
		if g.is_empty() and wil.is_empty():
			S["gast"] = _kies_klerk(kies, dag, n)
	if hervat and not wil.is_empty() and wil != _gast_id():
		# another animal on the game bar takes over the turn as it stands: a
		# right answer already given is not asked again
		weg = _gast_id()
		S["gast"] = wil
	if not hervat:
		var nr := int(d.get("beurt_nr", 0))
		S = _nieuwe_stand(wil if not wil.is_empty() else _kies_klerk(kies, dag, n), n, band, dag, nr)
	d["stand"] = S
	ctx.speelt(_gast_id())
	B = Beurt.maak(int(S["N"]), int(S["band"]), int(S["dag"]), int(S["nr"]))
	_t0 = Time.get_ticks_msec()
	_kaart = null
	_kaart_stap = ""
	_bezig = false
	_zet_weger()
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

## Who may be the clerk when the child chooses on the game bar: everyone with
## a bed.
func spelers() -> Array:
	var uit: Array = []
	for g in _kandidaten():
		uit.append(str(g.get("id", "")))
	return uit

static func _kies_klerk(kies: Array, dag: int, n: int) -> String:
	return str((kies[(dag + n) % kies.size()] as Dictionary).get("id", ""))

func _meld_leeg() -> void:
	ctx.ui.wolk({"id": LEEG_ID, "kamer": KAMER, "op": "aan",
		"x": float(WEGER_X), "z": float(WEGER_Z), "hoog": 26.0,
		"icoon": "🛏", "tekst": Beurt.T_LEEG, "prio": 12})
	if not await na(LEEG_S):
		return
	ctx.ui.wolk_weg(LEEG_ID)
	ctx.sluit()

func _nieuwe_stand(gast: String, n: int, band: int, dag: int, nr: int) -> Dictionary:
	return {"gast": gast, "dag": dag, "N": n, "band": band, "nr": nr, "stap": "v1",
		"kar": 0, "pog": 0, "missers": 0, "ster": 0}

static func _normaliseer(st: Dictionary) -> Dictionary:
	for k in ["dag", "N", "band", "nr", "kar", "pog", "missers", "ster"]:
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

# ---------------------------------------------------------------- de klerk

## Where the clerk stands for the whole turn.
static func gast_plek() -> Vector2:
	return GAST_STAAND if Ui.staand() else Vector2(GAST_X, GAST_Z)

## The clerk first, then the question: the scale stands there at once; the
## card comes the moment the clerk stands beside it.
func _begin() -> void:
	if not await ctx.wacht_op(_gast_id(), gast_plek()):
		if actief:
			ctx.sluit.call_deferred()
		return
	if not actief or S.is_empty() or B.is_empty():
		return
	_kaart_neer()
	_teken()
	if _stap() == "kar":
		_kar()                     # a reload while the parcel was on its way
	_houd_bij()

## The clerk stays at the scale for the whole turn (a waiting guest starts to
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

## The question of this step: {soort, goed, liever, min, max, zin, icoon}.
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
		"dier": _gast_id(), "titel": "de pakjesweger"}
	match stap:
		"v1", "v2":
			var v := vraag()
			o["icoon"] = str(v["icoon"])
			o["regel"] = str(v["zin"])
			o["goed"] = int(v["goed"])
			o["liever"] = v["liever"]
			o["min"] = int(v["min"])
			# `max` on a card is the number of DIGITS of the box; the strip's
			# ceiling is `max_getal`
			o["max_getal"] = int(v["max"])
			o["max"] = str(int(v["max"])).length()
			# the place of the right answer comes from the seed, not from the
			# shape of the named slips
			o["spreid"] = true
			# the strip's seed is the turn's own day and number: an open question
			# keeps its four numbers across a new day
			o["zaad"] = Beurt.kaart_zaad(KAART_ID + stap, int(S["dag"]), int(S["nr"]))
			o["on_ok"] = _antwoord
		"kar":
			o["icoon"] = Beurt.ICOON_KAR
			o["regel"] = Beurt.T_KAR
		_:
			o["icoon"] = Beurt.ICOON_AF
			o["regel"] = Beurt.T_AF
	_kaart = ctx.ui.somkaart(WEGER_ID, "", o)
	if _kaart == null:
		return
	if stap == "af":
		_kaart.klaar()
		_kaart.zet(str(int((B["vragen"] as Array)[1]["goed"])))

## One tap on the number strip.  Wrong: the strip has already made the clerk
## sulk (`Ui.misser`); this game only counts it — the same question with the
## same four numbers waits, nothing moves, nothing helps.  Right: a tick, `ja`,
## and the next question (or the stamp and the cart).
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
	S["stap"] = "v2" if stap == "v1" else "kar"
	_bewaar()
	_meld()
	if not await na(SOM_S):
		return
	if S.is_empty():
		return
	_kaart_neer()
	_teken()
	if _stap() == "kar":
		_kar()

# ------------------------------------------------------ de zegel en de kar

## Only after the last right answer: step 1 the stamp, 2 the cart comes,
## 3 the parcel goes onto it (the needle back to 0), 4–5 it rolls off.  A
## reload in the middle goes on from the last step written (`S` IS the save
## drawer's `stand`; the file is written at the start, on `stop()` and at the
## end).
func _kar() -> void:
	if _bezig:
		return
	_bezig = true
	var eerst := true
	while actief and not S.is_empty() and _stap() == "kar" and int(S["kar"]) < KAR_N:
		if not await na(KAR_EERST if eerst else KAR_S):
			return
		eerst = false
		if S.is_empty() or _stap() != "kar":
			break
		S["kar"] = int(S["kar"]) + 1
		match int(S["kar"]):
			1:
				ctx.snd.sticker()
			2:
				ctx.snd.kar()
			_:
				ctx.snd.plop(mini(int(S["kar"]) * 3, 16))
		if int(S["kar"]) == 1:
			World.spetter(KAMER, float(WEGER_X), float(WEGER_Z), 5, Color("#E4574B"), true, 8.0)
		_teken()
	_bezig = false
	if not actief or S.is_empty() or _stap() != "kar":
		return
	_klaar()

## The parcel is on its way: the tick, the adaptive signal once, the star, the
## clerk is delighted, and a moment later it closes itself.
func _klaar() -> void:
	S["stap"] = "af"
	ctx.state.tel(int(S["missers"]) == 0, Time.get_ticks_msec() - _t0)
	ctx.data()["beurt_nr"] = int(S["nr"]) + 1
	if int(S["ster"]) == 0:
		S["ster"] = 1
		ctx.taak_klaar("weegpost", {"sterren": 1})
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

func _zet_weger() -> void:
	ctx.wereld.decor(KAMER, {"id": WEGER_ID, "model": MODEL,
		"x": float(WEGER_X), "z": float(WEGER_Z), "params": weger_params()})
	# The post room keeps its furniture (playtest 2026-12-15: "the room empties"):
	# a running game takes the other games' resting props away
	# (`Games.start`), so the sorting shelf and the stamp counter of `post`
	# stand here as this turn's own decor — the scale stands in front of them.
	for stuk in POST.rust():
		if str(stuk["model"]) in ["post_kast", "post_balie"]:
			var o: Dictionary = (stuk as Dictionary).duplicate(true)
			o["id"] = "wp_" + str(stuk["id"])
			ctx.wereld.decor(KAMER, o)

## What the scale in the world shows now: the stamp and the cart only after the
## right answers (R2).
func weger_params() -> Dictionary:
	var k := 0
	if not S.is_empty():
		k = KAR_N if _stap() == "af" else (int(S["kar"]) if _stap() == "kar" else 0)
	var kar := -1
	if k >= 2:
		kar = maxi(0, k - WeegpostBord.ZAKT)
	return {"pakje": "kar" if k >= WeegpostBord.ZAKT else "weger", "zegel": k >= 1, "kar": kar}

## What the board shows now.
func bord_params() -> Dictionary:
	if B.is_empty() or S.is_empty():
		return {"band": 4, "eenheid": "kg", "max": 20, "W": 0, "stap": "v1", "kar": 0}
	var p := {"stap": _stap(),
		"kar": KAR_N if _stap() == "af" else (int(S["kar"]) if _stap() == "kar" else 0),
		"soort": str(B["soort"]), "eenheid": str(B["eenheid"]), "staand": Ui.staand()}
	for k in ["band", "max", "W", "Q", "doel", "uitkomst"]:
		p[k] = int(B[k])
	return p

func _teken() -> void:
	if not actief or ctx == null or S.is_empty() or B.is_empty():
		return
	_zet_weger()
	_groot_bord()
	ctx.wereld.vuil()
	_meld()

func _groot_bord() -> void:
	var p := bord_params()
	var s := Hits.spot(BORD_ID)
	if _stap() == "af" and not Ui.staand():
		# the parcel is on its way (in the world on the cart beside the scale):
		# the board goes, the end card has the frame (a landscape phone has no
		# room for both; an upright one has its panel for the card)
		if s != null:
			ctx.hotspots.weg(BORD_ID)
		return
	if s != null and is_instance_valid(s.knoop) and s.knoop is WeegpostBord:
		(s.knoop as WeegpostBord).zet(p)
		return
	var bord := WeegpostBord.new()
	bord.meet = func() -> Vector2:
		# the frame turned (a phone upright or on its side): another shape
		if bool(bord.p.get("staand", false)) != Ui.staand():
			bord.zet(bord_params())
		return _bord_maat()
	bord.zet(p)
	ctx.hotspots.maak({"id": BORD_ID, "kind": "eigen", "knoop": bord, "kamer": KAMER,
		"x": float(WEGER_X), "z": float(WEGER_Z), "y": BORD_HOOG, "op": "midden",
		"geen_vlak": true, "vast": true, "prio": 20, "volg": _volg_bord()})

func _volg_bord() -> Callable:
	return func() -> Dictionary:
		var vak := _bord_regio()
		var maat := _bord_maat()
		if vak.size.x <= 0.0 or maat.x <= 0.0:
			return {}
		if Ui.staand():
			return _punt_op(Vector2(vak.end.x - maat.x * 0.5, vak.end.y - maat.y * 0.5))
		var bij: Vector2 = World.mik_punt(float(WEGER_X), float(WEGER_Z), BORD_HOOG)
		var x := clampf(bij.x, vak.position.x + maat.x * 0.5,
			maxf(vak.position.x + maat.x * 0.5, vak.end.x - maat.x * 0.5))
		var y := clampf(bij.y, vak.position.y + maat.y * 0.5,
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

## The part of the free frame the board goes in: right of the clerk, left of
## him, over him or under him — whichever gives the largest board.
func _bord_regio() -> Rect2:
	var vrij := _bord_vrij()
	if Ui.staand():
		return _regio_staand(vrij)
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
	var c := WeegpostBord.cellen(bord_params())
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

## An upright phone: everything right of the clerk.  Measured on his box AT HIS
## PLACE standing still, so a sulk or a hop does not make the board jump; its
## foot stands level with his feet.
func _regio_staand(vrij: Rect2) -> Rect2:
	var plek := gast_plek()
	var dier := World.vlak_in_rust(_gast_id(), plek.x, plek.y)
	var links := maxf(vrij.position.x, dier.end.x + 2.0 * float(Hits.GAT))
	return Rect2(Vector2(links, vrij.position.y), Vector2(maxf(0.0, vrij.end.x - links),
		minf(vrij.size.y, dier.end.y + 2.0 * float(Hits.GAT) - vrij.position.y)))

func _bord_maat() -> Vector2:
	var p := bord_params()
	var c := WeegpostBord.cellen(p)
	var vak := _bord_regio()
	if Ui.staand():
		return WeegpostBord.maat_bij(minf(vak.size.x / c.x, vak.size.y / c.y), p)
	var cel := minf(vak.size.x * 0.96 / c.x, vak.size.y * 0.96 / c.y)
	cel = clampf(cel, CEL_MIN, CEL_MAX)
	return WeegpostBord.maat_bij(floorf(cel), p)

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
	print("[probe] weegpost stap=", _stap(), " band=", int(S["band"]), " N=", int(S["N"]),
		" W=", int(B["W"]), " soort=", str(B["soort"]), " Q=", int(B["Q"]),
		" doel=", int(B["doel"]), " goed=", goed(), " kar=", int(S["kar"]),
		" missers=", int(S["missers"]), " ster=", int(S["ster"]), " gast=", _gast_id())
	var st := Hits.spot(STROOK_ID)
	if st == null or not is_instance_valid(st.knoop) or not st.knoop.visible:
		return
	var rij := (st.knoop as Control).get_node_or_null("Rij")
	if rij != null:
		var namen: Array[String] = []
		for k in rij.get_children():
			namen.append(str(k.name).trim_prefix("Kn"))
		print("[probe] weegpost keuzes=", ",".join(namen))
