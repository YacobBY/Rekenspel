extends MiniGame
## sjoel — "De sjoelbak" 🪵, a game of the speelzaal (golf3, 2026-12-11;
## spec `.fanout/specs/godot/games-g-sjoel.md`).
##
## A long wooden sjoelbak lies along the right side of the playroom.  The
## animal of the turn has slid his discs already (scripted): most lie in the
## four gates — worth 2 · 3 · 4 · 1 — a few slid back.  The board comes forward
## LARGE (`SjoelBord`) and two cards ask (`beurt.gd`):
##   * groep 4: the points of one gate (7 discs in the gate of 4 → 28), then — the
##     points of every gate now shown — all of them together (≤ 100);
##   * groep 5: the plate "20" shows the rule (a disc in every gate is a row of
##     20: its four discs carry 2 3 4 1, and on the board ONE row is outlined
##     across the bottom of the four gates); how many points the complete rows
##     make, then — the rows moved onto the plate, the points of what is left
##     under every gate — the whole score (≤ 150);
##   * groep 3 (floor only): the score of a few discs, the sum under the card.
## Wrong: the animal is disappointed, the SAME question stays (`Ui.misser`,
## done by the strip) — no help, nothing moves.  Right on the last card: the
## score on a rosette, one star for taking part, and a moment later it closes.
##
## The save holds only the SEED of the turn (`stand`), the board is rebuilt
## with `Beurt.maak`, so a reload asks the same question.

const KAMER := "speelzaal"
const Beurt := preload("res://games/sjoel/beurt.gd")

const MODEL := "sjoel_bak"
const RUST_BAK := "rust_sj_bak"
const BAK_ID := "sj_bak"
const KAART_ID := "sj_som"
const STROOK_ID := "sj_som_keuzes"
const BORD_ID := "sj_bord"
const LEEG_ID := "sj_leeg"
const REGEL_ID := "sj_regel"
const TAAK := "sjoel"

## The board along the right side (x 92 … 110, z 32 … 72, tmp/golf3/plekken.md);
## the animal of the turn stands at its front end, on its left.
const BAK_X := 101.0
const BAK_Z := 52.0
const GAST_X := 86.0
const GAST_Z := 70.0
## On an upright phone (`Ui.staand`) he stands further to the front, low on the
## glass: the board has the whole width over his head (it shows the bak large,
## so it may lie over the bak itself).
const GAST_STAAND := Vector2(80.0, 84.0)
## The camera on an upright phone (2026-12-29, the playroom got a core and is
## drawn a third larger, so he reached a third higher into the board's
## room): as wide as the core while walking, but so far down that he stands at
## the foot of the room part with his name plate, and the board over his head
## keeps the height it had (`World.zet_dichtbij`; measured against the whole room).
const DICHTBIJ := {"van": Vector2(32, 0), "tot": Vector2(78, 108), "hoog": 60}
const WACHT_BIJ := 45        ## world ticks: a wait this close to its end is renewed
const PLEK_VRIJ := 16.0

const KAART_HOOG := 12.0
const BORD_DEEL := 0.55
const BORD_HOOG_DEEL := 0.92
const BORD_MIN := 150.0
const BORD_MAX := 520.0
const TUSSEN_S := 0.9        ## between the first right answer and the second card
const AF_S := 2.4
const LEEG_S := 1.8
const BLIJF_S := 1.5

var S: Dictionary = {}
var B: Dictionary = {}
var _kaart = null
var _kaart_nr := -1
var _t0 := 0

# ------------------------------------------------------------- aanmelding

func definitie() -> Dictionary:
	return {
		"naam": "De sjoelbak",
		"kamer": KAMER,
		"dichtbij": DICHTBIJ,
		"stub": false,
		"hotspot": {"obj": RUST_BAK, "icoon": Beurt.ICOON, "label": Beurt.T_KNOP,
			"hoog": 10, "rust": RUST_BAK},
		"modellen": {MODEL: Callable(SjoelModellen, "bak")},
		"rust": [{"id": RUST_BAK, "model": MODEL, "x": BAK_X, "z": BAK_Z}],
		"unlock": func(n: int, _band: int) -> bool: return n >= 1,
		"taak": {"id": TAAK, "icoon": Beurt.ICOON, "tekst": Beurt.T_TAAK, "kamer": KAMER,
			"prio": 6},
	}

# ------------------------------------------------------------ start / stop

func start(_c: SpelCtx) -> void:
	if not Art.heeft_model(MODEL):
		Art.registreer_model(MODEL, Callable(SjoelModellen, "bak"))
	var kies := _kandidaten()
	if kies.is_empty():
		_zet_bak({})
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
	# an open question (a miss, or the first card already right) comes back
	# UNCHANGED after any exit (R2): the board is seeded on the turn's own N,
	# band, day and number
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
	_kaart_nr = -1
	_t0 = Time.get_ticks_msec()
	_zet_bak(B)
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
		var plek := _gast_plek()
		if absf(d.x - plek.x) + absf(d.z - plek.y) < PLEK_VRIJ:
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
	_kaart_nr = -1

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
		"x": BAK_X, "z": BAK_Z, "hoog": 14.0,
		"icoon": "🛏", "tekst": Beurt.T_LEEG, "prio": 12})
	if not await na(LEEG_S):
		return
	ctx.ui.wolk_weg(LEEG_ID)
	ctx.sluit()

func _nieuwe_stand(g: Dictionary, n: int, band: int, dag: int, nr: int) -> Dictionary:
	return {"gast": str(g.get("id", "")), "dag": dag, "N": n, "band": band, "nr": nr,
		"stap": "som", "kaart": 0, "missers": 0, "ster": 0}

static func _normaliseer(st: Dictionary) -> Dictionary:
	for k in ["dag", "N", "band", "nr", "kaart", "missers", "ster"]:
		st[k] = int(st.get(k, 0))
	st["gast"] = str(st.get("gast", ""))
	var stap := str(st.get("stap", "som"))
	st["stap"] = stap if stap in ["som", "af"] else "som"
	return st

static func _beurt_uit(st: Dictionary) -> Dictionary:
	return Beurt.maak(int(st.get("N", 1)), int(st.get("band", 4)), int(st.get("dag", 1)),
		int(st.get("nr", 0)))

## A saved turn still asking, with a miss or with its first card already
## right: it may not be swapped for an easier or a fresh one (R2).
static func open_vraag(st: Dictionary) -> bool:
	return not st.is_empty() and str(st.get("stap", "")) == "som" \
		and (int(st.get("missers", 0)) > 0 or int(st.get("kaart", 0)) > 0)

func _stap() -> String:
	return str(S.get("stap", ""))

func _gast_id() -> String:
	return str(S.get("gast", ""))

func _nr() -> int:
	return int(S.get("kaart", 0))

func _bewaar() -> void:
	if ctx != null and not S.is_empty():
		ctx.data()["stand"] = S
		State.bewaar()

# ------------------------------------------------------------ de gast halen

func _begin() -> void:
	if not await ctx.wacht_op(_gast_id(), _gast_plek()):
		if actief:
			ctx.sluit.call_deferred()
		return
	if not actief or S.is_empty() or B.is_empty():
		return
	_t0 = Time.get_ticks_msec()
	_bord_neer()
	_onthul()
	# groep 5: the rule, said while the rows card is open (the plate and the
	# outlined row show it too) — also after a miss; it goes with the right answer
	# (an upright phone says it on the card, `_kaart_neer`: a bubble would lie
	# over the animal under the board)
	if int(B["band"]) >= 5 and _nr() == 0 and not Ui.staand():
		ctx.ui.wolk({"id": REGEL_ID, "kamer": KAMER, "op": "aan",
			"x": BAK_X, "z": BAK_Z, "hoog": 14.0, "icoon": Beurt.ICOON,
			"tekst": Beurt.T_REGEL, "prio": 11})
	_kaart_neer()
	_houd_bij_de_bak()

func _houd_bij_de_bak() -> void:
	while actief and not S.is_empty():
		if not await na(BLIJF_S):
			return
		if S.is_empty():
			return
		var d = World.dier(_gast_id())
		if d == null or d.kamer != KAMER or not d.route.is_empty():
			continue
		if Ui.staand():
			_houd_vast(d)
			continue
		if d.staat in ["sip", "blij", "eet", "slaap", "pose", "loop"]:
			continue
		var plek := _gast_plek()
		if absf(d.x - plek.x) + absf(d.z - plek.y) > 2.0:
			ctx.wereld.ga(_gast_id(), plek.x, plek.y, "wacht")

## Where the animal of the turn stands: it follows the way the phone is held.
static func _gast_plek() -> Vector2:
	return GAST_STAAND if Ui.staand() else Vector2(GAST_X, GAST_Z)

## An upright phone: the board covers the room behind him, so an animal who
## strolls off after a sulk is GONE.  Whoever walks anywhere but to his place is
## turned back at once, and a wait is renewed before it runs out (world.md §2.6).
func _houd_vast(d) -> void:
	if d.staat in ["sip", "blij", "eet", "slaap", "pose"]:
		return
	var plek := _gast_plek()
	var doel := Vector2(d.x, d.z)
	if not (d.punten as Array).is_empty():
		doel = d.punten[(d.punten as Array).size() - 1]
	if doel.distance_to(plek) > 2.0:
		ctx.wereld.ga(_gast_id(), plek.x, plek.y, "wacht")
	elif (d.punten as Array).is_empty() and (d.staat != "wacht" or int(d.tikken) < WACHT_BIJ):
		World.blijf(_gast_id(), "wacht")

# ------------------------------------------------------------------ de beurt

## What a right first card has shown stays shown after a reload.
func _onthul() -> void:
	var bord := _bord()
	if bord == null:
		return
	var verder := _nr() > 0 or _stap() == "af"
	# the points per gate (groep 5: of what is left after the rows)
	bord.zet_punten(verder and int(B["band"]) >= 4)
	bord.zet_rijtjes(verder and int(B["band"]) >= 5)
	if _stap() == "af":
		bord.juich(int(B["totaal"]))

## The card of the step the turn is in; built once per card, so a miss keeps
## its strip, its pause and its four numbers.
func _kaart_neer() -> void:
	if not actief or S.is_empty() or B.is_empty() or _stap() != "som":
		return
	if _kaart != null and _kaart_nr == _nr():
		return
	if _kaart != null:
		_kaart.weg()
		_kaart = null
	_kaart_nr = _nr()
	var k := Beurt.kaart(B, _nr())
	if k.is_empty():
		return
	var goed := int(k["goed"])
	_kaart = ctx.ui.somkaart(BAK_ID, str(k.get("som", "")), {
		"id": KAART_ID, "kamer": KAMER, "hoog": KAART_HOOG, "icoon": Beurt.ICOON,
		"regel": str(k["regel"]), "goed": goed, "liever": k["liever"], "min": 1,
		"regel2": Beurt.T_REGEL if Ui.staand() and int(B["band"]) >= 5 and _nr() == 0 else "",
		# the place of the right answer comes from the seed, not from the slips
		"spreid": true,
		"max": 3 if goed >= 100 else 2, "dier": _gast_id(), "titel": "de sjoelbak",
		# the strip's seed is the turn's own day and card, not today's: an open
		# question keeps its four numbers across a new day (R2)
		"zaad": (hash(KAART_ID) % 100003) + int(S["dag"]) * 17 + _nr() * 7 + int(S["nr"]) * 3,
		"on_ok": _antwoord,
	})
	_meld()

## The test's way in: answer the card that is open.
func antwoord(n: int) -> void:
	_antwoord(n, _kaart)

## One tap on the number strip.  Wrong: `Ui` already made the animal sulk and
## paused the strip; the miss is counted and nothing else happens.  Right:
## the next card (after the reveal), or the end.
func _antwoord(n, k) -> void:
	if n == null or S.is_empty() or B.is_empty() or _stap() != "som":
		return
	var kaart := Beurt.kaart(B, _nr())
	if kaart.is_empty():
		return
	if int(n) != int(kaart["goed"]):
		S["missers"] = int(S["missers"]) + 1
		ctx.snd.zacht()
		_bewaar()
		print("[probe] sjoel=mis kaart=", _nr(), " missers=", int(S["missers"]))
		_meld()
		return
	if k != null:
		k.klaar()
		k.zet(str(int(kaart["goed"])))
	ctx.ui.wolk_weg(REGEL_ID)
	if _nr() + 1 < (B["kaarten"] as Array).size():
		S["kaart"] = _nr() + 1
		_bewaar()
		ctx.snd.ja()
		_onthul()
		if not await na(TUSSEN_S):
			return
		if S.is_empty() or _stap() != "som":
			return
		_kaart_neer()
		return
	_klaar()

func _klaar() -> void:
	S["stap"] = "af"
	ctx.state.tel(int(S["missers"]) == 0, Time.get_ticks_msec() - _t0)
	ctx.data()["beurt_nr"] = int(S["nr"]) + 1
	if int(S["ster"]) == 0:
		S["ster"] = 1
		ctx.taak_klaar(TAAK)
	ctx.snd.hoera()
	_bewaar()
	_onthul()
	ctx.wereld.spetter(KAMER, BAK_X, BAK_Z - 16.0, 10, ArtEffect.STER_KL[0], true, 8.0)
	ctx.wereld.pose(_gast_id(), "blij", 30)
	_meld()
	if not await na(AF_S):
		return
	if S.is_empty() or _stap() != "af":
		return
	ctx.sluit()

# ------------------------------------------------------------------ tekenen

func _zet_bak(b: Dictionary) -> void:
	ctx.wereld.decor(KAMER, {"id": BAK_ID, "model": MODEL, "x": BAK_X, "z": BAK_Z,
		"params": {"vakken": b.get("vakken", []), "terug": int(b.get("terug", 0))}})

func _bord_neer() -> void:
	var s := Hits.spot(BORD_ID)
	if s != null and is_instance_valid(s.knoop) and s.knoop is SjoelBord:
		(s.knoop as SjoelBord).zet(B)
		return
	var bord := SjoelBord.new()
	bord.meet = _bord_maat
	bord.zet(B)
	ctx.hotspots.maak({"id": BORD_ID, "kind": "eigen", "knoop": bord, "kamer": KAMER,
		"x": BAK_X, "z": BAK_Z, "y": 30.0, "op": "midden",
		"geen_vlak": true, "vast": true, "prio": 20, "volg": _volg_bord()})

func _bord() -> SjoelBord:
	var s := Hits.spot(BORD_ID)
	if s == null or not is_instance_valid(s.knoop):
		return null
	return s.knoop as SjoelBord

func _volg_bord() -> Callable:
	return func() -> Dictionary:
		if World.px_per_hoogte() <= 0.001:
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

## Where the board stands and how large: {mid, maat, waar}.  It never covers
## the animal of the turn or the sjoelbak, nor the maths bar (or the floating
## card and its strip): LEFT of them the whole free height, or ABOVE them the
## whole free width — the larger wins.  It hugs the top-left corner.
func _bord_plek() -> Dictionary:
	var kader := World.speel_rect().size
	var boven := float(Hits.RAND)
	var onder := kader.y - float(Hits.RAND)
	if Ui.balk_aan():
		onder = kader.y - Ui.balk_kost() - float(Hits.GAT)
	else:
		onder -= _kaart_ruimte()
	var links := float(Hits.RAND)
	var rechts := kader.x - float(Hits.RAND)
	if Ui.staand():
		# the whole room over his head, measured on where he STANDS in the turn:
		# the board never moves while he walks, hops or sulks
		var plek := _gast_plek()
		var dier := World.vlak_in_rust(_gast_id(), plek.x, plek.y)
		if dier.size.y > 0.0:
			onder = clampf(dier.position.y - float(Hits.GAT), boven + 48.0, onder)
		var vak := Vector2(rechts - links, onder - boven)
		vak.y = minf(vak.y, floorf(vak.x / SjoelBord.VERHOUDING_BREED))
		return {"mid": Vector2(links + vak.x * 0.5, (boven + onder) * 0.5), "maat": vak.floor(),
			"waar": "boven"}
	var opzij := rechts
	var erboven := onder
	for vlak in [World.vlak_van_dier(_gast_id()),
			World.vlak_van(MODEL, BAK_X, BAK_Z, 0.0)]:
		var r: Rect2 = vlak
		if r.size.x <= 0.0:
			continue
		opzij = minf(opzij, r.position.x - float(Hits.GAT) * 2.0)
		erboven = minf(erboven, r.position.y - float(Hits.GAT) * 2.0)
	var v := SjoelBord.VERHOUDING
	var naast := _bord_breed(minf(opzij - links, kader.x * BORD_DEEL), onder - boven, v)
	var erop := _bord_breed(rechts - links, erboven - boven, v)
	var breed := maxf(naast, erop)
	var maat := Vector2(floorf(breed), floorf(breed / v))
	return {"mid": Vector2(links + maat.x * 0.5, boven + maat.y * 0.5), "maat": maat,
		"waar": "boven" if erop > naast else "naast"}

static func _bord_breed(w: float, h: float, verhouding: float) -> float:
	var breed := minf(w, h * BORD_HOOG_DEEL * verhouding)
	return clampf(breed, BORD_MIN, BORD_MAX)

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
	return _bord_plek()["maat"]

# ------------------------------------------------------------------ probe

func stand() -> Dictionary:
	return S.duplicate(true)

func beurt() -> Dictionary:
	return B.duplicate(true)

## The card now asked ({} when none).
func vraag() -> Dictionary:
	return Beurt.kaart(B, _nr()) if _stap() == "som" else {}

func _meld() -> void:
	if not OS.has_feature("web"):
		return
	await get_tree().process_frame
	await get_tree().process_frame
	if not actief or S.is_empty() or B.is_empty():
		return
	var k := Beurt.kaart(B, _nr())
	print("[probe] sjoel stap=", _stap(), " band=", int(B["band"]), " N=", int(S["N"]),
		" kaart=", _nr(), " soort=", str(k.get("soort", "")), " goed=", int(k.get("goed", 0)),
		" totaal=", int(B["totaal"]), " missers=", int(S["missers"]), " ster=", int(S["ster"]))
