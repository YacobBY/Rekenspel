extends MiniGame
## boeking — "Het boekingsbord" 📅, a game of the gang (2026-12-11, golf 3;
## MINIGAMES-RESEARCH.md §1 #7, spec games-g-boeking.md).
##
## On the back wall of the corridor, above the chest between the kitchen door
## and the right wall, hangs the month board of the hotel.  A turn: the animal
## of the turn comes to the board ("komt eraan"); a little flag goes on his
## arrival box and the card asks `📅 Op welke datum gaat de gast weg?` with the
## numbers on the second line (`🛎 Komt 16 mei, slaapt 5 nachten`) and four
## dates as buttons.  Groep 4 also asks the weekday after more than a week;
## groep 5 goes over the end of the month and has a second card the other way
## round: `🌙 Hoeveel nachten slaapt de gast hier?`.
##   Right: the guest's bar slides onto the board (only now), the animal cheers.
##   Wrong: nothing changes on the board; the animal is disappointed and the
##   SAME question stays (`Ui.misser`) — no help (HOTEL.md §9).
## R1: one maths tap per card, no other tap (the animal walks by himself, the
## game closes by itself).
##
## The save holds only the SEED of the turn (`stand`: gast, dag, N, band, nr,
## stap, misses): the dates are rebuilt with `Beurt.maak`, so a reload asks the
## same question with the same four choices in the same order.

const KAMER := "gang"
const Beurt := preload("res://games/boeking/beurt.gd")
const Modellen := preload("res://games/boeking/modellen.gd")

const MODEL := "boeking_bord"
const RUST := "rust_bo_bord"
const BORD_ID := "bo_bord"
const KAART_1 := "bo_vertrek"
const KAART_2 := "bo_nachten"
const LEEG_ID := "bo_leeg"
const GROOT_ID := "bo_groot"
const BORD_MIN := 150.0      ## the big board's width in frame units
const BORD_MAX := 420.0
const TAAK := "boeking"

## The board on the back wall (z = 1) above the chest (x 114), clear of the
## kitchen door (x 90 … 102) and of the bowling lane of `kegels` (z 10 … 20).
const BX := 112.0
const BZ := 1.0
## Where the animal of the turn stands: left of the board, in front of the
## kitchen door — at (106, 24) the plant on the front edge (108, 30) hid him
## (found playing the export, 2026-12-11).
const STA := Vector2(92, 24)
## On an upright phone (`Ui.staand`, 2026-12-22) the month board stands as tall
## as the room part and the animal in the corner beside it, in front of the
## chest: the camera (`definitie().dichtbij`) puts him bottom right.
const STA_STAAND := Vector2(118, 24)
const BLIJF_STAAND := 0.5    ## upright: before he has gone two steps
const BLIJF_S := 1.5
const KAART_HOOG := 44.0
const AF_S := 1.4
const LEEG_S := 1.8
const TOON_S := 1.2
## The payoff (2026-12-17, "levendig"): the guest's bar does not appear at once
## but grows over the big board night by night — a moon and a plop, a little
## higher every night — from the arrival flag to the door (16 + 5 = 21).
## Inside TOON_S: the game goes on when it always did.  Decoration only: with
## `World.levendig()` off the bar is there at once, as before.
const FEEST_NACHT := 0.16

var S: Dictionary = {}
var B: Dictionary = {}
var _kaart = null
var _t0 := 0
var _bezig := false
var _feest_n := 0            ## nights the bar grew in this game (test hook)

# ------------------------------------------------------------- aanmelding

func definitie() -> Dictionary:
	return {
		"naam": Beurt.T_NAAM,
		"kamer": KAMER,
		"stub": false,
		"hotspot": {"obj": RUST, "icoon": Beurt.KNOP_ICOON, "label": Beurt.T_KNOP,
			"hoog": 40, "rust": RUST},
		"modellen": Modellen.tabel(),
		"rust": [{"id": RUST, "model": MODEL, "x": BX, "z": BZ, "ver": true}],
		# an upright phone: the animal at the chest bottom right, the month board
		# over the rest of the corridor
		"dichtbij": {"van": Vector2(11, 4), "tot": Vector2(114, 36), "hoog": 48.5},
		"unlock": func(n: int, _band: int) -> bool: return n >= 1,
		"taak": {"id": TAAK, "icoon": Beurt.KNOP_ICOON, "tekst": Beurt.T_TAAK, "kamer": KAMER,
			"prio": 7},
	}

# ------------------------------------------------------------ start / stop

func start(_c: SpelCtx) -> void:
	var tabel := Modellen.tabel()
	for naam in tabel:
		if not Art.heeft_model(str(naam)):
			Art.registreer_model(str(naam), tabel[naam])
	_bezig = false
	_zet_bord(0, 0)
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
	# An open question that had a miss comes back UNCHANGED after any exit (R2):
	# the dates are made from the turn's own N, band and day.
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

func stop() -> void:
	if ctx != null:
		if not S.is_empty():
			ctx.data()["stand"] = S
			State.bewaar()
		World.decor_wis_eigenaar(ctx.id)
	S = {}
	B = {}
	_kaart = null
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

func _meld_leeg() -> void:
	ctx.ui.wolk({"id": LEEG_ID, "kamer": KAMER, "op": "aan",
		"x": BX, "z": BZ, "hoog": 40.0,
		"icoon": "🛏", "tekst": Beurt.T_LEEG, "prio": 12})
	if not await na(LEEG_S):
		return
	ctx.ui.wolk_weg(LEEG_ID)
	ctx.sluit()

func _nieuwe_stand(g: Dictionary, n: int, band: int, dag: int, nr: int) -> Dictionary:
	return {"gast": str(g.get("id", "")), "dag": dag, "N": n, "band": band, "nr": nr,
		"stap": "vertrek", "missers": 0, "mis_open": 0, "ster": 0}

static func _normaliseer(st: Dictionary) -> Dictionary:
	for k in ["dag", "N", "band", "nr", "missers", "mis_open", "ster"]:
		st[k] = int(st.get(k, 0))
	st["gast"] = str(st.get("gast", ""))
	var stap := str(st.get("stap", "vertrek"))
	st["stap"] = stap if stap in ["vertrek", "nachten", "af"] else "vertrek"
	return st

static func _beurt_uit(st: Dictionary) -> Dictionary:
	return Beurt.maak(int(st.get("N", 1)), int(st.get("band", 4)), int(st.get("dag", 0)),
		int(st.get("nr", 0)))

static func open_vraag(st: Dictionary) -> bool:
	return not st.is_empty() and str(st.get("stap", "")) in ["vertrek", "nachten"] \
		and int(st.get("mis_open", 0)) > 0

func _stap() -> String:
	return str(S.get("stap", ""))

func _gast_id() -> String:
	return str(S.get("gast", ""))

func _bewaar() -> void:
	if ctx != null and not S.is_empty():
		ctx.data()["stand"] = S
		State.bewaar()

# ------------------------------------------------------------ de beurt

func _begin() -> void:
	if not await ctx.wacht_op(_gast_id(), sta()):
		if actief:
			ctx.sluit.call_deferred()
		return
	if not actief or S.is_empty() or B.is_empty():
		return
	_t0 = Time.get_ticks_msec()
	_toon()
	_houd_bij_het_bord()

## Where the animal of the turn stands on this screen.
static func sta() -> Vector2:
	return STA_STAAND if Ui.staand() else STA

## On an upright phone the animal stays at his place for the whole turn: a
## waiting guest starts to wander after sixteen seconds (world.md §2.6), and
## there he walked behind the month board that fills the room part.
func _houd_bij_het_bord() -> void:
	var tel := 0
	while actief and not S.is_empty():
		if not await na(BLIJF_STAAND if Ui.staand() else BLIJF_S):
			return
		if S.is_empty():
			return
		if not Ui.staand():
			continue
		tel += 1
		var d = World.dier(_gast_id())
		if d == null or d.kamer != KAMER or not (d.route as Array).is_empty():
			continue
		if d.staat in ["sip", "blij", "eet", "slaap", "pose"]:
			continue
		var plek := sta()
		if _dwaalt(d, plek, tel):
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

## The flag on the arrival box, and the card of the open question.  Built once
## per question: a miss changes nothing on it (the strip keeps its pause).
func _toon() -> void:
	if not actief or S.is_empty() or B.is_empty():
		return
	_zet_bord(1, 0)
	_groot_neer()
	if _kaart != null:
		return
	match _stap():
		"vertrek":
			_kaart = ctx.ui.somkaart(BORD_ID, "", {
				"id": KAART_1, "kamer": KAMER, "hoog": KAART_HOOG, "icoon": Beurt.ICOON,
				"regel": str(B["regel"]), "regel2": str(B["uitleg"]),
				"keuzes": _keuzes(1, Ui.dutje_wissel(KAART_1)), "reken": true,
				"dier": _gast_id(), "titel": "het bord", "keuze_titel": "welke?",
				"dutje_keuzes": func(wissel: int) -> Array: return _keuzes(1, wissel),
			})
		"nachten":
			_kaart = ctx.ui.somkaart(BORD_ID, "", {
				"id": KAART_2, "kamer": KAMER, "hoog": KAART_HOOG, "icoon": Beurt.NACHT,
				"regel": str(B["regel2"]), "regel2": str(B["uitleg2"]),
				"keuzes": _keuzes(2, Ui.dutje_wissel(KAART_2)), "reken": true,
				"dier": _gast_id(), "titel": "het bord", "keuze_titel": "hoeveel?",
				"dutje_keuzes": func(wissel: int) -> Array: return _keuzes(2, wissel),
			})
	_meld()

## The four choices of card `kaart`, in the turn's own fixed order; after a nap
## against guessing new wrong ones (`ui/dutje.gd`).
func _keuzes(kaart: int, wissel := 0) -> Array:
	var sleutel := "" if kaart == 1 else "2"
	var vraag := str(B.get("vraag" + sleutel, "datum"))
	var waarden: Array = B.get("keuzes" + sleutel, [])
	if wissel > 0:
		var oud: Array = B.get("liever" + sleutel, [])
		var goed := int(B["goed" + sleutel])
		waarden = Beurt.na_dutje(goed, oud, Beurt.afleiders(B, kaart, oud), wissel,
			Beurt._buren(B, kaart, goed))
	var uit: Array = []
	for w in waarden:
		var v: int = int(w)
		var woord := Beurt.tekst(vraag, v)
		uit.append({"id": "v%d" % v, "icoon": Beurt.icoon(vraag), "tekst": woord,
			"kort": Beurt.kort(vraag, v), "titel": woord,
			"kies": func(_id, k) -> void: _antwoord(kaart, v, k)})
	return uit

## One tap.  Wrong: `Ui.misser` and nothing else.  Right: the bar on the board,
## the animal cheers; groep 5 then the second card.
func _antwoord(kaart: int, v: int, k) -> void:
	var stap := "vertrek" if kaart == 1 else "nachten"
	if _bezig or S.is_empty() or B.is_empty() or _stap() != stap:
		return
	if not Beurt.keur(B, v, kaart):
		_mis()
		return
	ctx.reken_goed()
	S["mis_open"] = 0
	if k != null:
		k.klaar()
	ctx.snd.ja()
	var tweede := kaart == 1 and int(B["band"]) >= 5 and B.has("goed2")
	if tweede:
		S["stap"] = "nachten"
		_bewaar()
	else:
		_klaar()
	_meld()
	if not await _laat_zien():
		return
	if S.is_empty():
		return
	if tweede:
		if _kaart != null:
			_kaart.weg()
			_kaart = null
		_toon()
		return
	if not await na(_duur(AF_S)):
		return
	if S.is_empty() or _stap() != "af":
		return
	ctx.sluit()

## After a right answer only: the guest's bar slides onto the board, the
## animal cheers.  False when the game stopped in the meantime.
func _laat_zien() -> bool:
	_bezig = true
	_zet_bord(1, 1)
	var groot := _groot()
	var groeit := groot != null and not groot.balk and World.levendig()
	if groot != null:
		groot.zet_balk(true)
	if groeit:
		_groei()
	ctx.snd.klik()
	ctx.wereld.mood(_gast_id(), "blij")
	ctx.wereld.spetter(KAMER, BX, BZ + 4.0, 6, ArtEffect.STER_KL[0], true, 34.0)
	if not await na(_duur(TOON_S)):
		return false
	_bezig = false
	return not S.is_empty()

## The payoff (see FEEST_NACHT): the bar of the big board, night by night.
## Only from `_laat_zien`, after a right answer; the board is the game's own
## hotspot, so `stop()` takes it away.
func _groei() -> void:
	var bord := _groot()
	if bord == null:
		return
	var n := bord.vertrek - bord.aankomst
	if n < 1:
		return
	var stap := minf(FEEST_NACHT, (TOON_S - 0.2) / float(n))
	for k in range(0, n + 1):
		bord = _groot()
		if not actief or S.is_empty() or bord == null:
			return
		bord.balk_nachten = k
		bord.queue_redraw()
		if k > 0:
			_feest_n += 1
			ctx.snd.plop(mini(2 + k, 16))
		if not await na(stap):
			return
	bord = _groot()
	if actief and bord != null:
		bord.balk_nachten = -1
		bord.queue_redraw()

func feest_n() -> int:
	return _feest_n

func _mis() -> void:
	S["missers"] = int(S["missers"]) + 1
	S["mis_open"] = int(S["mis_open"]) + 1
	_bewaar()
	ctx.ui.misser(_kaart, _gast_id())
	_meld()

func _klaar() -> void:
	S["stap"] = "af"
	ctx.state.tel(int(S["missers"]) == 0, Time.get_ticks_msec() - _t0)
	ctx.data()["beurt_nr"] = int(S["nr"]) + 1
	if int(S["ster"]) == 0:
		S["ster"] = 1
		ctx.taak_klaar(TAAK)
	_bewaar()

func _duur(seconden: float) -> float:
	return seconden * 0.5 if ctx.wereld.rust() else seconden

## The game's own board where the resting one hung: the flag and the bar.
func _zet_bord(vlag: int, balk: int) -> void:
	ctx.wereld.decor(KAMER, {"id": BORD_ID, "model": MODEL, "ver": true,
		"x": BX, "z": BZ, "params": {"vlag": vlag, "balk": balk}})

# ------------------------------------------------------------ het grote bord

## The month board large in view, from the moment the card asks until the game
## closes (`BoekingBord`, the FIXED layer, like `FilmBord`).
func _groot_neer() -> void:
	var kaart := 2 if _stap() == "nachten" else 1
	var bord := _groot()
	if bord == null:
		bord = BoekingBord.new()
		bord.meet = _bord_maat
		bord.zet(B, kaart)
		ctx.hotspots.maak({"id": GROOT_ID, "kind": "eigen", "knoop": bord, "kamer": KAMER,
			"x": BX, "z": BZ, "y": 40.0, "op": "midden",
			"geen_vlak": true, "vast": true, "prio": 20, "volg": _volg_bord()})
		return
	bord.zet(B, kaart)

func _groot() -> BoekingBord:
	var s := Hits.spot(GROOT_ID)
	if s == null or not is_instance_valid(s.knoop):
		return null
	return s.knoop as BoekingBord

func _volg_bord() -> Callable:
	return func() -> Dictionary:
		if World.px_per_hoogte() <= 0.001:
			return {}
		var mid: Vector2 = _bord_plek()["mid"]
		return _wereldpunt(mid)

## The world point (z = 0) whose projection is the frame point `p`.
func _wereldpunt(p: Vector2) -> Dictionary:
	var p0: Vector2 = World.mik_punt(0.0, 0.0, 0.0)
	var ex: Vector2 = World.mik_punt(1.0, 0.0, 0.0) - p0
	var ey: Vector2 = World.mik_punt(0.0, 0.0, 1.0) - p0
	if absf(ex.x) < 0.0001 or absf(ey.y) < 0.0001:
		return {}
	var x := (p.x - p0.x) / ex.x
	var y := (p.y - p0.y - x * ex.y) / ey.y
	return {"x": x, "z": 0.0, "y": y, "kamer": KAMER}

## Where the big board stands and how large: the top left or top right corner
## of the free frame, whichever lets it be larger; never over the animal of
## the turn, the maths bar or the floating card and its strip (as `film`).
func _bord_plek() -> Dictionary:
	var kader := World.speel_rect().size
	var boven := float(Hits.RAND)
	var onder := kader.y - float(Hits.RAND)
	if Ui.balk_aan():
		onder = kader.y - Ui.balk_kost() - float(Hits.GAT)
	else:
		onder -= _kaart_ruimte()
	var vrij := Rect2(Vector2(float(Hits.RAND), boven),
		Vector2(maxf(0.0, kader.x - 2.0 * float(Hits.RAND)), maxf(0.0, onder - boven)))
	var mijd: Array = []
	# upright the board keeps clear of the animal's PLACE: it stands still while
	# he sulks, cheers or comes walking up
	var dier := World.vlak_in_rust(_gast_id(), STA_STAAND.x, STA_STAAND.y) if Ui.staand() \
		else World.vlak_van_dier(_gast_id())
	if dier.size.x > 0.0:
		mijd.append(dier.grow(float(Hits.GAT)))
	var beste := Rect2()
	for kant in [0, 1]:
		var vorm := BoekingBord.verhouding_van(B) if Ui.staand() else BoekingBord.verhouding()
		var r := grootste_plek(vrij, kant, vorm, mijd, BORD_MIN, BORD_MAX)
		if r.size.x > beste.size.x + 0.5:
			beste = r
	return {"mid": beste.get_center(), "maat": beste.size}

static func grootste_plek(vrij: Rect2, kant: int, v: float, mijd: Array, laagst: float,
		hoogst: float) -> Rect2:
	var hoog := minf(hoogst, minf(vrij.size.x, vrij.size.y * v))
	var laag := minf(laagst, hoog)
	var maak := func(w: float) -> Rect2:
		var maat := Vector2(floorf(w), floorf(w / v))
		var x := vrij.position.x if kant == 0 else vrij.end.x - maat.x
		return Rect2(Vector2(x, vrij.position.y), maat)
	var los := func(r: Rect2) -> bool:
		for m in mijd:
			if r.intersects(m as Rect2):
				return false
		return true
	if los.call(maak.call(hoog)):
		return maak.call(hoog)
	if not los.call(maak.call(laag)):
		return maak.call(laag)
	var lo := laag
	var hi := hoog
	for _i in 16:
		var mid := (lo + hi) * 0.5
		if los.call(maak.call(mid)):
			lo = mid
		else:
			hi = mid
	return maak.call(lo)

func _kaart_ruimte() -> float:
	var h := 0.0
	for id in [KAART_1, KAART_2]:
		var k := Hits.spot(id)
		if k != null and is_instance_valid(k.knoop) and k.knoop is UiSomkaart:
			h += Ui.kaart_mat(k.knoop as UiSomkaart).y + float(Hits.GAT)
		var st := Hits.spot(id + "_keuzes")
		if st != null and is_instance_valid(st.knoop):
			h += (st.knoop as Control).get_combined_minimum_size().y + float(Hits.KLEEF)
	return h

func _bord_maat() -> Vector2:
	return _bord_plek()["maat"]

# ------------------------------------------------------------------ probe

func stand() -> Dictionary:
	return S.duplicate(true)

func beurt() -> Dictionary:
	return B.duplicate(true)

func bezig() -> bool:
	return _bezig

## Machine-readable lines for `tools/kiek.js` / `speel.js`, web export only.
func _meld() -> void:
	if not OS.has_feature("web"):
		return
	await get_tree().process_frame
	await get_tree().process_frame
	if not actief or S.is_empty() or B.is_empty():
		return
	var twee := _stap() == "nachten"
	# the strip as it stands, also after a nap (review golf3: B["keuzes"] gave
	# the old order, so `speel.js` tapped the wrong box)
	var keuzes: Array = []
	for k in _keuzes(2 if twee else 1, Ui.dutje_wissel(KAART_2 if twee else KAART_1)):
		keuzes.append(int(str(k["id"]).trim_prefix("v")))
	var goed: int = int(B["goed2"]) if twee else int(B["goed"])
	print("[probe] boeking stap=", _stap(), " band=", int(B["band"]), " N=", int(S["N"]),
		" soort=", str(B["soort"]), " aankomst=", int(B["aankomst"]),
		" nachten=", int(B["nachten"]), " goed=", keuzes.find(goed) + 1, "/", keuzes.size(),
		" missers=", int(S["missers"]), " ster=", int(S["ster"]))
