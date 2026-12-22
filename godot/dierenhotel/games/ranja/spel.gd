extends MiniGame
## ranja — "De ranjakraan" 🥤, a game of the zwembad (golf3, 2026-12-11; spec
## .fanout/specs/godot/games-g-ranja.md): CAPACITY WITH A MEASURE.
##
## On the lawn, front-left of the pool, stands a table with a barrel of ranja
## and its tap.  A turn: the animal of the turn walks up to the table; on it
## stand all the cups of the turn, one row per guest.  Two cards (`beurt.gd`):
##   1. how much together: groep 4 `6 × 4 =` cups, groep 5 `16 × 200 ml =`;
##   2. how many jugs must the tap fill: `24 bekers, 5 in een kan` → 5 (the
##      last jug not full: round UP), groep 5 `3200 ml, kannen van 1 liter` → 4.
## Both are `goed: n` strips: a miss is the central one of `Ui` (the animal
## sulks, `🔄 Nog een keer`, the same four numbers), no help, and NOTHING is
## poured.  Only after the right second answer the tap opens: jug after jug
## stands in front of the table, the cups turn orange and every guest at the
## pool drinks.  R1: two maths taps, no other.
##
## The save holds the turn's own N, band and day (`stand`): the cups and the
## four numbers are rebuilt with `Beurt.maak`, so a reload, a new day or
## another N asks the same question with the same strip.

const KAMER := "zwembad"
const Beurt := preload("res://games/ranja/beurt.gd")

const M_TAFEL := "ranja_tafel"
const M_KAN := "ranja_kan"
const RUST := "rust_ranja_tafel"
const TAFEL := "ranja_tafel"
const KAART := "ranja_som"
const STROOK := "ranja_som_keuzes"
const LEEG := "ranja_leeg"
const KAN := "ranja_kan_%d"
## The one empty jug beside the table from the start of the turn: its marks
## are the measure of card 2 (groep 4: one mark = one cup of the jug; groep 5:
## the cups in one liter) — the measure, never the number of jugs.
const MAAT := "ranja_kan_maat"
const TAAK := "ranja"

## The table on the lawn (plekken.md: x 22..56, z 58..84); the animal of the
## turn on its right, the jugs in a row in front of it.
const TAFEL_X := 34.0
const TAFEL_Z := 70.0
const GAST_X := 50.0
const GAST_Z := 76.0
const KAN_Z := 84.0
## The jugs in one row in front of the table, centred on it; `Beurt.KANNEN_MAX`
## keeps them on the lawn (x 14 … 54 at most).
const KAN_STAP := 5.0
## An upright phone (`Ui.staand`): the table and its cups are drawn twice as
## large (`RanjaModellen`, `groot`) — a cup is six units there instead of three —
## and stand on the open lawn in front of the pool, the animal of the turn right
## of it, the empty jug at its front corner and the jugs in a row beside that.
const TAFEL_STAAND := Vector2(34.0, 88.0)
const GROOT := 2
const GAST_NAAST := 15.0
const KAN_VOOR := 8.0
const KAN_STAP_GROOT := Vector2(7.0, -1.0)   ## nine of them stay in the picture
const RIJ_VOOR := 14.0       ## the row of jugs stands this much further forward: off the cups
const KNOP_HOOG := 20
const KAART_HOOG := 22.0
const KAN_S := 0.35          ## one jug filled
const DRINK_S := 0.22        ## one sip
const SLOKKEN := 4
const AF_S := 2.0
const LEEG_S := 1.8
const BLIJF_S := 1.5

## The turn: lives in `ctx.data()["stand"]`.
var S: Dictionary = {}
## Its numbers, from `S` (`Beurt.maak`), never saved.
var B: Dictionary = {}
var _kaart = null
var _kaart_stap := ""
var _t0 := 0
var _uit_kader: Callable = Callable()
var _staand := false             ## the layout the table stands in now

# ------------------------------------------------------------- aanmelding

func definitie() -> Dictionary:
	return {
		"naam": "De ranjakraan",
		"kamer": KAMER,
		"stub": false,
		"hotspot": {"obj": RUST, "icoon": Beurt.ICOON, "label": Beurt.T_KNOP,
			"hoog": KNOP_HOOG, "rust": RUST},
		"modellen": {M_TAFEL: Callable(RanjaModellen, "tafel"),
			M_KAN: Callable(RanjaModellen, "kan")},
		"rust": [{"id": RUST, "model": M_TAFEL, "x": TAFEL_X, "z": TAFEL_Z,
			"params": {"rijen": 2, "per": 3, "vol": true}}],
		"unlock": func(n: int, _band: int) -> bool: return n >= 1,
		"taak": {"id": TAAK, "icoon": Beurt.ICOON, "tekst": Beurt.T_TAAK, "kamer": KAMER,
			"prio": 6},
		"dichtbij": {"van": Vector2(24, 74), "tot": Vector2(74, 124), "hoog": 20},
	}

# ------------------------------------------------------------ start / stop

func start(_c: SpelCtx) -> void:
	for m in [[M_TAFEL, "tafel"], [M_KAN, "kan"]]:
		if not Art.heeft_model(str(m[0])):
			Art.registreer_model(str(m[0]), Callable(RanjaModellen, str(m[1])))
	_zet_tafel({"rijen": 0, "per": 0})
	_uit_kader = ctx.ui.op_kader(_op_kader)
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
	# An open question with a miss comes back UNCHANGED after any exit (R2):
	# the turn keeps its own N, band and day.  The picked animal may take over.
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
	_zet_tafel({"rijen": int(B["n"]), "per": int(B["per"])})
	_zet_maat()
	_kaart = null
	_kaart_stap = ""
	_t0 = Time.get_ticks_msec()
	State.bewaar()
	_begin()
	if not weg.is_empty() and weg != _gast_id():
		ctx.laat_gaan(weg)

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
	_kaart_stap = ""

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
	ctx.ui.wolk({"id": LEEG, "kamer": KAMER, "op": "aan", "x": TAFEL_X, "z": TAFEL_Z,
		"hoog": 20.0, "icoon": "🛏", "tekst": Beurt.T_LEEG, "prio": 12})
	if not await na(LEEG_S):
		return
	ctx.ui.wolk_weg(LEEG)
	ctx.sluit()

func _nieuwe_stand(g: Dictionary, n: int, band: int, dag: int, nr: int) -> Dictionary:
	return {"gast": str(g.get("id", "")), "dag": dag, "N": n, "band": band, "nr": nr,
		"stap": "samen", "missers": 0, "ster": 0}

static func _normaliseer(st: Dictionary) -> Dictionary:
	for k in ["dag", "N", "band", "nr", "missers", "ster"]:
		st[k] = int(st.get(k, 0))
	st["gast"] = str(st.get("gast", ""))
	var stap := str(st.get("stap", "samen"))
	st["stap"] = stap if stap in ["samen", "kannen", "af"] else "samen"
	return st

## The turn's numbers from its own N, band, day and turn number (R2: an open
## question keeps them all, so it comes back unchanged).
static func _beurt_uit(st: Dictionary) -> Dictionary:
	return Beurt.maak(int(st.get("N", 1)), int(st.get("band", 4)), int(st.get("dag", 1)),
		int(st.get("nr", 0)))

## A saved question still asked, already answered wrong at least once: it may
## not be swapped for a fresh one (R2).
static func open_vraag(st: Dictionary) -> bool:
	return not st.is_empty() and str(st.get("stap", "")) in ["samen", "kannen"] \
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
	if not await ctx.wacht_op(_gast_id(), _gast_plek()):
		if actief:
			ctx.sluit.call_deferred()
		return
	if not actief or S.is_empty() or B.is_empty():
		return
	_t0 = Time.get_ticks_msec()
	_toon()
	_houd_bij_de_tafel()

func _houd_bij_de_tafel() -> void:
	while actief and not S.is_empty():
		if not await na(BLIJF_S):
			return
		if S.is_empty() or not _stap() in ["samen", "kannen"]:
			return
		var d = World.dier(_gast_id())
		if d == null or d.kamer != KAMER or not d.route.is_empty():
			continue
		if d.staat in ["sip", "blij", "eet", "slaap", "pose", "loop"]:
			continue
		if Ui.staand() and str(d.staat) == "wacht" \
				and Vector2(d.x, d.z).distance_to(_gast_plek()) <= 2.0:
			# an upright phone: strolling off for a moment is out of the picture
			# there, so his wait is renewed
			ctx.wereld.blijf(_gast_id(), "wacht")
			continue
		var plek := _gast_plek()
		if absf(d.x - plek.x) + absf(d.z - plek.y) > 2.0:
			ctx.wereld.ga(_gast_id(), plek.x, plek.y, "wacht")

# ------------------------------------------------------------------ de beurt

## The card of the current step.  Built once per step: a miss changes nothing
## on it, so the strip keeps its four numbers in the same order.
func _toon() -> void:
	if not actief or S.is_empty() or B.is_empty():
		return
	var stap := _stap()
	if not stap in ["samen", "kannen"] or (_kaart != null and _kaart_stap == stap):
		return
	if _kaart != null:
		_kaart.weg()
		_kaart = null
	_kaart_stap = stap
	var i := 0 if stap == "samen" else 1
	var k: Dictionary = (B["kaarten"] as Array)[i]
	var hoogste := maxi(int(k["max"]), int(k["goed"]))
	_kaart = ctx.ui.somkaart(TAFEL, str(k["som"]), {
		"id": KAART, "kamer": KAMER, "hoog": KAART_HOOG, "icoon": Beurt.ICOON,
		"regel": str(k["regel"]), "dier": _gast_id(), "titel": "de ranjakraan",
		"goed": int(k["goed"]), "liever": k["liever"], "min": int(k["min"]),
		# the place of the right answer comes from the seed, not from the slips
		"spreid": true,
		"max": str(hoogste).length(), "max_getal": int(k["max"]),
		"keuze_titel": Beurt.T_STROOK,
		# the strip's seed is the turn's own day and step, not today's (R2)
		"zaad": (hash(KAART) % 100003) + int(S["dag"]) * 17 + int(S["nr"]) * 7 + i,
		"on_ok": _antwoord,
	})
	_meld()

func antwoord(n: int) -> void:
	_antwoord(n, _kaart)

## A tap on the strip.  `Ui` already showed the miss (the animal sulks, the
## strip pauses) or paid the right answer back to the rekenwacht.
func _antwoord(n, k) -> void:
	if n == null or S.is_empty() or B.is_empty() or not _stap() in ["samen", "kannen"]:
		return
	var i := 0 if _stap() == "samen" else 1
	if not Beurt.keur(B, i, int(n)):
		S["missers"] = int(S["missers"]) + 1
		ctx.snd.zacht()
		_bewaar()
		if OS.has_feature("web"):
			print("[probe] ranja=mis stap=", _stap(), " n=", int(n), " missers=", int(S["missers"]))
		_meld()
		return
	if k != null:
		k.zet(str(int(n)))
		k.klaar()
	ctx.snd.ja()
	if i == 0:
		S["stap"] = "kannen"
		_bewaar()
		if not await na(0.6):
			return
		if S.is_empty() or _stap() != "kannen":
			return
		_toon()
		return
	_klaar()

## Both right: the adaptive signal (first try = no misses), one star for taking
## part, and only now the tap opens: the jugs fill one by one, the cups turn
## orange and every guest at the pool drinks.  Then it closes.
func _klaar() -> void:
	S["stap"] = "af"
	ctx.state.tel(int(S["missers"]) == 0, Time.get_ticks_msec() - _t0)
	ctx.data()["beurt_nr"] = int(S["nr"]) + 1
	if int(S["ster"]) == 0:
		S["ster"] = 1
		ctx.taak_klaar(TAAK)
	_bewaar()
	_meld()
	await _schenk()
	if not _nog_af():
		return
	_zet_tafel({"rijen": int(B["n"]), "per": int(B["per"]), "vol": true})
	await _drink()
	if not _nog_af():
		return
	if not await na(AF_S):
		return
	if S.is_empty() or _stap() != "af":
		return
	ctx.sluit()

func _nog_af() -> bool:
	return actief and not S.is_empty() and _stap() == "af"

## The jugs in a row in front of the table, filled one after another; the last
## one maybe not full (`Beurt.vulling`).
func _schenk() -> void:
	var vulling := Beurt.vulling(B)
	var streep := strepen(B)
	var per_streep := maxi(1, int(B["beker_ml"])) if int(B["band"]) >= 5 else 1
	var j := vulling.size()
	var staand := Ui.staand()
	for i in j:
		var p := kan_staand(int(B["n"]), int(B["per"]), i) if staand \
			else Vector2(kan_x(j, i), KAN_Z)
		@warning_ignore("integer_division")
		var marks := int(vulling[i]) / per_streep
		var params := {"streep": streep, "vul": marks}
		if staand:
			params["groot"] = GROOT
		ctx.wereld.decor(KAMER, {"id": KAN % i, "model": M_KAN, "x": p.x,
			"z": p.y, "params": params})
		ctx.snd.plop(i % 4)
		ctx.wereld.spetter(KAMER, p.x, p.y, 3, RanjaModellen.RANJA, true, 8.0)
		if not Ui.rust_modus():
			if not await na(KAN_S):
				return
		if not _nog_af():
			return

## Every guest at the pool who is not busy takes a few sips, then is happy.
func _drink() -> void:
	var wie: Array[String] = []
	for d in World.dieren(KAMER):
		if d == null or World.slaapt(str(d.id)) or not str(d.reis_doel).is_empty():
			continue
		if d.opdracht != null or not d.route.is_empty():
			continue
		wie.append(str(d.id))
	if wie.is_empty():
		return
	ctx.snd.knabbel()
	for i in SLOKKEN:
		for id in wie:
			ctx.wereld.pose(id, "hap1" if i % 2 == 0 else "hap2", 6)
		if not await na(DRINK_S):
			return
	for id in wie:
		var d = World.dier(id)
		if d != null and str(d.staat) == "pose":
			ctx.wereld.mood(id, "blij")

# ------------------------------------------------------------------ tekenen

## The marks on a jug: groep 3/4 the cups it holds, groep 5 the cups in one
## liter (1000 : 250 = 4) — so the jugs and the empty one beside the table
## speak the same measure, one mark is one cup.
static func strepen(b: Dictionary) -> int:
	if int(b.get("band", 4)) >= 5:
		@warning_ignore("integer_division")
		return clampi(Beurt.LITER / maxi(1, int(b.get("beker_ml", 250))), 1, 10)
	return int(b.get("kan", 5))

## Where jug `i` of `j` stands: one row in front of the table, centred on it.
static func kan_x(j: int, i: int) -> float:
	return TAFEL_X - KAN_STAP * float(j - 1) * 0.5 + KAN_STAP * float(i)

## The upright phone's places: the jug that shows the measure, at the front left
## corner of the large table, …
static func maat_staand(n: int, per: int) -> Vector2:
	var m := RanjaModellen.maat(n, per)
	return TAFEL_STAAND + Vector2(6.0 - float(m.x), float(m.y) + KAN_VOOR)

## … jug `i` of the row right of it …
static func kan_staand(n: int, per: int, i: int) -> Vector2:
	return maat_staand(n, per) + Vector2(14.0, RIJ_VOOR) + KAN_STAP_GROOT * float(i)

## … and the animal of the turn, right of the table.
static func gast_staand(n: int, per: int) -> Vector2:
	return Vector2(TAFEL_STAAND.x + float(RanjaModellen.maat(n, per).x) + GAST_NAAST,
		TAFEL_STAAND.y - 5.0)

func _gast_plek() -> Vector2:
	return gast_staand(int(B.get("n", 1)), int(B.get("per", 1))) if Ui.staand() \
		else Vector2(GAST_X, GAST_Z)

## The phone was turned: the table of that layout (the animal walks along by
## himself, `_houd_bij_de_tafel`).
func _op_kader(_rect: Rect2, _schaal: Dictionary) -> void:
	if not actief or S.is_empty() or B.is_empty() or _stap() == "af" or _staand == Ui.staand():
		return
	_zet_tafel({"rijen": int(B["n"]), "per": int(B["per"])})
	_zet_maat()

## The empty jug beside the table (left of it, by the barrel): the measure.
func _zet_maat() -> void:
	var m := RanjaModellen.maat(int(B["n"]), int(B["per"]))
	if Ui.staand():
		var p := maat_staand(int(B["n"]), int(B["per"]))
		var streep := strepen(B)
		ctx.wereld.decor(KAMER, {"id": MAAT, "model": M_KAN, "x": p.x, "z": p.y,
			"params": {"streep": streep, "vul": 0, "groot": 3 if streep <= 6 else 2}})
		return
	ctx.wereld.decor(KAMER, {"id": MAAT, "model": M_KAN,
		"x": TAFEL_X - float(m.x >> 1) - 4.0, "z": TAFEL_Z - 2.0,
		"params": {"streep": strepen(B), "vul": 0}})

func _zet_tafel(params: Dictionary) -> void:
	_staand = Ui.staand()
	if _staand:
		params["groot"] = GROOT
		ctx.wereld.decor(KAMER, {"id": TAFEL, "model": M_TAFEL, "x": TAFEL_STAAND.x,
			"z": TAFEL_STAAND.y, "params": params})
		return
	ctx.wereld.decor(KAMER, {"id": TAFEL, "model": M_TAFEL, "x": TAFEL_X, "z": TAFEL_Z,
		"params": params})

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
	var i := 0 if _stap() == "samen" else 1
	print("[probe] ranja stap=", _stap(), " band=", int(B["band"]), " N=", int(S["N"]),
		" goed=", int((B["kaarten"] as Array)[i]["goed"]), " bekers=", int(B["bekers"]),
		" kan=", int(B["kan"]), " kannen=", int(B["kannen"]), " missers=", int(S["missers"]),
		" ster=", int(S["ster"]))
