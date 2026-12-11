extends MiniGame
## pootjes — "Laarsjes voor alle poten" 👢, a game of the tuin (golf 3,
## 2026-12-11; MINIGAMES-RESEARCH.md §1 #8, spec games-g-pootjes.md).
##
## It rains in the garden.  The guests with a bed line up by the boot rack —
## the four-legged first, then the geese — and small yellow ducks waddle in to
## visit.  Every leg is true on screen: hond, poes, konijn, vos and varken
## have four, a goose and a duck two.  One card at the rack:
## `👢 Hoeveel laarsjes voor alle poten?` over `6 × 4 + 3 × 2 =` (groep 3
## counts on: `4 + 4 + 2 =`), a strip of four numbers (`goed: n`, the classic
## slips as `liever`).  Groep 5 then asks a second card: how many boxes of 6
## or 8 (round UP) or the price `28 × €3 =`.
##
## Commit first, then watch: only AFTER a right answer the boots leave the rack
## and land round every animal's feet, the number goes on the rack and the
## animals jump in the puddles.  A miss hands out NOTHING (that would show how
## many are short): the animal of the turn is disappointed (`Ui.misser`, done
## centrally by the strip) and the same question stays, no help.
## R1: one maths tap per card, no other tap — walking, boots, boxes and
## closing go by themselves.  The turn lives in `ctx.data()["stand"]` with its
## own N, band, day and geese, so a question with a miss comes back unchanged.

const KAMER := "tuin"
const Beurt := preload("res://games/pootjes/beurt.gd")
const Modellen := preload("res://games/pootjes/modellen.gd")

const REK_MODEL := "pootjes_rek"
const EEND_MODEL := "pootjes_eend"
const LAARS_MODEL := "pootjes_laars"
const DOOS_MODEL := "pootjes_doos"
const RUST_REK := "rust_pj_rek"
const REK_ID := "pj_rek"
const KAART_ID := "pj_som"
const STROOK_ID := "pj_som_keuzes"
const TAG_ID := "pj_tal"
const LEEG_ID := "pj_leeg"
const EEND_ID := "pj_eend_%d"
const LAARS_ID := "pj_laars_%d"
const DOOS_ID := "pj_doos"
const TAAK := "pootjes"

## The rack on the free lawn right of the hopscotch path (`plekken.md`); the
## animals in a row in front of it, the visiting ducks in a second row.
const REK_X := 108.0
const REK_Z := 58.0
const RIJ_X0 := 40.0
const RIJ_Z := 80.0
const RIJ_STAP := 10.0
const EEND_X0 := 50.0
const EEND_Z := 92.0
const EEND_STAP := 10.0
const DOOS_X := 94.0
const DOOS_Z := 60.0

const KNOP_HOOG := 26
const KAART_HOOG := 26.0
const TAG_HOOG := 22.0
const LEEG_S := 1.8
const LAARS_S := 0.18        ## one animal gets its boots
const SPRING_S := 1.4
const AF_S := 2.2
const BLIJF_S := 1.5

## The turn (`ctx.data()["stand"]`): {gast, groep, dag, N, band, ganzen, nr,
## stap "som" | "kaart2" | "af", missers, ster}.  Numbers come back as floats
## from JSON: read them through `int()`.
var S: Dictionary = {}
## The turn's numbers, rebuilt from `S` (`Beurt.maak`), never saved.
var B: Dictionary = {}
var _kaart = null
var _kaart_stap := ""
var _t0 := 0
var _gaat: Dictionary = {}

# ------------------------------------------------------------- aanmelding

func definitie() -> Dictionary:
	return {
		"naam": "Laarsjes voor alle poten",
		"kamer": KAMER,
		"stub": false,
		"hotspot": {"obj": RUST_REK, "icoon": Beurt.ICOON, "label": Beurt.T_KNOP,
			"hoog": KNOP_HOOG, "rust": RUST_REK},
		"modellen": Modellen.tabel(),
		"rust": [{"id": RUST_REK, "model": REK_MODEL, "x": REK_X, "z": REK_Z,
			"params": {}}],
		"unlock": func(n: int, _band: int) -> bool: return n >= 1,
		"taak": {"id": TAAK, "icoon": Beurt.ICOON, "tekst": Beurt.T_TAAK, "kamer": KAMER,
			"prio": 6},
	}

# ------------------------------------------------------------ start / stop

func start(_c: SpelCtx) -> void:
	var tabel := Modellen.tabel()
	for naam in tabel:
		if not Art.heeft_model(naam):
			Art.registreer_model(naam, tabel[naam])
	_zet_rek(false)
	var kies := _kandidaten()
	var d := ctx.data()
	var oud = d.get("stand", null)
	S = _normaliseer((oud as Dictionary).duplicate(true)) if typeof(oud) == TYPE_DICTIONARY else {}
	var band: int = ctx.state.band()
	var dag := int(ctx.state.s["dag"])
	var n := clampi(kies.size(), 1, 8)
	var hervat := false
	if not S.is_empty():
		if open_vraag(S) or _stap() == "kaart2":
			# a question with a miss — or groep 5's second card after a right
			# first one — comes back unchanged (R2), with its own N, band, day
			hervat = true
		elif _stap() == "som" and int(S["dag"]) == dag and int(S["band"]) == band \
				and int(S["N"]) == n:
			hervat = true
	if not hervat:
		if kies.is_empty():
			S = {}
			_meld_leeg()
			return
		var wil := ctx.voorkeur(kies)
		S = _nieuwe_stand(kies, wil, band, dag, int(d.get("beurt_nr", 0)))
	d["stand"] = S
	B = _beurt_uit(S)
	_kaart = null
	_kaart_stap = ""
	_gaat.clear()
	_t0 = Time.get_ticks_msec()
	if not _gast_id().is_empty() and World.dier(_gast_id()) != null:
		ctx.speelt(_gast_id())
	State.bewaar()
	_zet_eenden(false)
	if _stap() != "som":
		_zet_laarzen()
	print("[probe] spel=start id=", ctx.id, " kamer=", ctx.kamer, " N=", int(S["N"]),
		" goed=", int(B["goed"]), " stap=", _stap())
	_begin()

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
	_gaat.clear()

## Who comes to the rack: every guest with a bed, in check-in order.
func _kandidaten() -> Array:
	var uit: Array = []
	for g in ctx.state.s["gasten"]:
		if not str(g.get("bed", "")).is_empty():
			uit.append(str(g.get("id", "")))
	return uit

## Who may play when the child picks the animal on the game bar.
func spelers() -> Array:
	return _kandidaten()

func _meld_leeg() -> void:
	ctx.ui.wolk({"id": LEEG_ID, "kamer": KAMER, "op": "aan",
		"x": REK_X, "z": REK_Z, "hoog": 30.0,
		"icoon": "🛏", "tekst": Beurt.T_LEEG, "prio": 12})
	if not await na(LEEG_S):
		return
	ctx.ui.wolk_weg(LEEG_ID)
	ctx.sluit()

## The group of the turn: at most eight guests, the geese counted from the
## real hotel, so every leg on screen is true.
func _nieuwe_stand(kies: Array, wil: String, band: int, dag: int, nr: int) -> Dictionary:
	var groep: Array = kies.slice(0, 8)
	var ganzen := 0
	for id in groep:
		if str(ctx.state.gast_van(str(id)).get("kind", "")) == "gans":
			ganzen += 1
	var gast := wil if not wil.is_empty() and groep.has(wil) else str(groep[0])
	return {"gast": gast, "groep": groep, "dag": dag, "N": groep.size(), "band": band,
		"ganzen": ganzen, "nr": nr, "stap": "som", "missers": 0, "ster": 0}

static func _normaliseer(st: Dictionary) -> Dictionary:
	for k in ["dag", "N", "band", "ganzen", "nr", "missers", "ster"]:
		st[k] = int(st.get(k, 0))
	st["gast"] = str(st.get("gast", ""))
	var groep: Array = []
	for id in st.get("groep", []):
		groep.append(str(id))
	st["groep"] = groep
	var stap := str(st.get("stap", "som"))
	st["stap"] = stap if stap in ["som", "kaart2", "af"] else "som"
	return st

static func _beurt_uit(st: Dictionary) -> Dictionary:
	return Beurt.maak(int(st.get("N", 1)), int(st.get("band", 4)), int(st.get("dag", 1)),
		int(st.get("ganzen", 0)))

## A saved question that was answered wrong at least once: it may not be
## swapped for a fresh or an easier one (R2).
static func open_vraag(st: Dictionary) -> bool:
	return not st.is_empty() and str(st.get("stap", "")) in ["som", "kaart2"] \
		and int(st.get("missers", 0)) > 0

func _stap() -> String:
	return str(S.get("stap", ""))

func _gast_id() -> String:
	return str(S.get("gast", ""))

func _bewaar() -> void:
	if ctx != null and not S.is_empty():
		ctx.data()["stand"] = S
		State.bewaar()

## The animals at the rack, in row order: the four-legged first (groep 3: at
## most `Beurt.VIER_MAX_G3`), then the geese.
func rij() -> Array:
	var vier: Array = []
	var twee: Array = []
	for id in S.get("groep", []):
		var g: Dictionary = ctx.state.gast_van(str(id))
		if g.is_empty() or World.dier(str(id)) == null:
			continue
		if Beurt.poten(str(g.get("kind", ""))) == 2:
			twee.append(str(id))
		else:
			vier.append(str(id))
	return vier.slice(0, int(B.get("vier", vier.size()))) + twee

func _plek(i: int) -> Vector2:
	return Vector2(RIJ_X0 + float(i) * RIJ_STAP, RIJ_Z)

# ------------------------------------------------------------ de rij

## Everybody to the rack first, then the card.
func _begin() -> void:
	var wie := rij()
	for i in wie.size():
		_stuur(str(wie[i]), i)
	while not _allemaal_er():
		if not await na(SpelCtx.WACHT_TIK):
			return
		if S.is_empty():
			return
		wie = rij()
		for i in wie.size():
			_stuur(str(wie[i]), i)
	if not actief or S.is_empty():
		return
	_t0 = Time.get_ticks_msec()
	_kaart_neer()
	_houd_bij_het_rek()

func _stuur(id: String, i: int) -> void:
	if _gaat.has(id) or World.dier(id) == null:
		return
	_gaat[id] = true
	await ctx.wacht_op(id, _plek(i))
	_gaat.erase(id)

func _allemaal_er() -> bool:
	var wie := rij()
	for i in wie.size():
		if not ctx.is_er(str(wie[i]), _plek(i)):
			return false
	return true

## The row stays at the rack while a card asks (a waiting guest wanders off
## after a while, world.md §2.6).
func _houd_bij_het_rek() -> void:
	while actief and not S.is_empty():
		if not await na(BLIJF_S):
			return
		if S.is_empty() or not _stap() in ["som", "kaart2"]:
			return
		var wie := rij()
		for i in wie.size():
			var d = World.dier(str(wie[i]))
			if d == null or d.kamer != KAMER or not d.route.is_empty():
				continue
			if d.staat in ["sip", "blij", "eet", "slaap", "pose", "loop"]:
				continue
			if Vector2(d.x, d.z).distance_to(_plek(i)) > 2.0:
				ctx.wereld.ga(str(wie[i]), _plek(i).x, _plek(i).y, "wacht")

# ------------------------------------------------------------ de kaarten

## The strip's seed: the turn's own day and number, not today's — an open
## question keeps its four numbers across a new day (R2).
func _zaad(kaart: int) -> int:
	return (hash(KAART_ID) % 100003) + int(S["dag"]) * 17 + int(S["nr"]) * 7 + kaart * 3

func _kaart_neer() -> void:
	if not actief or S.is_empty() or B.is_empty():
		return
	var stap := _stap()
	if not stap in ["som", "kaart2"] or (_kaart != null and _kaart_stap == stap):
		return
	if _kaart != null:
		_kaart.weg()
		_kaart = null
	_kaart_stap = stap
	var o := {"id": KAART_ID, "kamer": KAMER, "hoog": KAART_HOOG, "dier": _gast_id(),
		"titel": "de laarsjes"}
	var som := ""
	var k: Dictionary = B
	if stap == "som":
		o["icoon"] = Beurt.ICOON
		o["regel"] = str(B["regel"])
		o["keuze_titel"] = "hoeveel laarsjes"
		o["on_ok"] = _op_som
		som = str(B["som"])
	else:
		k = B["kaart2"]
		o["icoon"] = str(k["icoon"])
		o["regel"] = str(k["regel"])
		o["on_ok"] = _op_kaart2
		if str(k["soort"]) == "doos":
			o["regel2"] = str(k["som"])
			o["keuze_titel"] = "hoeveel doosjes"
		else:
			som = str(k["som"])
			o["keuze_titel"] = "hoeveel euro"
	o["goed"] = int(k["goed"])
	o["min"] = int(k["min"])
	o["max_getal"] = int(k["max"])
	o["max"] = 3 if int(k["max"]) > 99 else 2
	o["liever"] = k["liever"]
	# the place of the right answer comes from the seed (blind check 2026-12-11:
	# with three named slips it always stood on the same button)
	o["spreid"] = true
	o["zaad"] = _zaad(1 if stap == "som" else 2)
	_kaart = ctx.ui.somkaart(REK_ID, som, o)
	_meld()

func _op_som(n, k) -> void:
	if n == null or S.is_empty() or B.is_empty() or _stap() != "som":
		return
	if int(n) != int(B["goed"]):
		_mis()
		return
	if k != null:
		k.zet(str(int(n)))
		k.klaar()
	ctx.snd.ja()
	if B["kaart2"].is_empty():
		S["stap"] = "af"
		_klaar()
	else:
		S["stap"] = "kaart2"
		_bewaar()
	_trek_aan()

func _op_kaart2(n, k) -> void:
	if n == null or S.is_empty() or B.is_empty() or _stap() != "kaart2":
		return
	if int(n) != int(B["kaart2"]["goed"]):
		_mis()
		return
	if k != null:
		k.zet(str(int(n)))
		k.klaar()
	ctx.snd.ja()
	S["stap"] = "af"
	_klaar()
	if str(B["kaart2"]["soort"]) == "doos":
		ctx.wereld.decor(KAMER, {"id": DOOS_ID, "model": DOOS_MODEL, "x": DOOS_X,
			"z": DOOS_Z, "params": {"n": int(B["kaart2"]["goed"])}})
		ctx.snd.plop(1)
	else:
		ctx.snd.munt()
	_sluit_straks()

## A miss: the strip already showed the disappointed animal (`Ui.misser`); the
## game keeps its count for the adaptive signal and hands out nothing.
func _mis() -> void:
	S["missers"] = int(S["missers"]) + 1
	ctx.snd.zacht()
	_bewaar()
	print("[probe] pootjes=mis stap=", _stap(), " missers=", int(S["missers"]))
	_meld()

## The turn is right: the adaptive signal once (first try = no misses), one
## star for taking part, the save written.
func _klaar() -> void:
	ctx.state.tel(int(S["missers"]) == 0, Time.get_ticks_msec() - _t0)
	ctx.data()["beurt_nr"] = int(S["nr"]) + 1
	if int(S["ster"]) == 0:
		S["ster"] = 1
		ctx.taak_klaar(TAAK)
	_bewaar()

# ------------------------------------------------------------ na het goede antwoord

## Only after the right answer: the boots leave the rack and land round every
## animal's feet, one animal at a time, then the number on the rack and a jump
## in the puddles.  Groep 4 closes after that; groep 5 asks its second card.
func _trek_aan() -> void:
	_zet_rek(true)
	var wie := rij()
	for i in wie.size():
		_laarzen_voor(str(wie[i]), i)
		ctx.snd.plop(i % 4)
		if not Ui.rust_modus():
			if not await na(LAARS_S):
				return
			if S.is_empty():
				return
	_zet_eenden(true)
	ctx.ui.getal_tag(REK_ID, int(B["goed"]), {"id": TAG_ID, "kamer": KAMER, "y": TAG_HOOG,
		"titel": "laarsjes"})
	for i in wie.size():
		ctx.wereld.spetter(KAMER, _plek(i).x, _plek(i).y, 4, Color("#8CC8F2"), true, 8.0)
		ctx.wereld.mood(str(wie[i]), "blij")
	ctx.snd.plons()
	if _stap() == "kaart2":
		if not await na(0.6):
			return
		if S.is_empty() or _stap() != "kaart2":
			return
		_kaart_neer()
		return
	_sluit_straks()

func _sluit_straks() -> void:
	if not await na(AF_S):
		return
	if S.is_empty() or _stap() != "af":
		return
	ctx.sluit()

## The boots round one animal's feet: a piece of loose decor at its place.
func _laarzen_voor(id: String, i: int) -> void:
	var g: Dictionary = ctx.state.gast_van(id)
	var p := _plek(i)
	ctx.wereld.decor(KAMER, {"id": LAARS_ID % i, "model": LAARS_MODEL, "x": p.x, "z": p.y,
		"params": {"n": Beurt.poten(str(g.get("kind", "")))}})

## A resumed turn past its first card: the boots are on already.
func _zet_laarzen() -> void:
	_zet_rek(true)
	var wie := rij()
	for i in wie.size():
		_laarzen_voor(str(wie[i]), i)
	_zet_eenden(true)

# ------------------------------------------------------------------ tekenen

func _zet_rek(leeg: bool) -> void:
	ctx.wereld.decor(KAMER, {"id": REK_ID, "model": REK_MODEL, "x": REK_X, "z": REK_Z,
		"params": {"leeg": leeg}})

## The visiting ducks of the turn, in their own row.
func _zet_eenden(laarsjes: bool) -> void:
	for j in int(B.get("eenden", 0)):
		ctx.wereld.decor(KAMER, {"id": EEND_ID % j, "model": EEND_MODEL,
			"x": EEND_X0 + float(j) * EEND_STAP, "z": EEND_Z,
			"params": {"laarsjes": laarsjes}})

# ------------------------------------------------------------------ probe

func stand() -> Dictionary:
	return S.duplicate(true)

func beurt() -> Dictionary:
	return B.duplicate(true)

func _meld() -> void:
	if not OS.has_feature("web"):
		return
	await get_tree().process_frame
	if not actief or S.is_empty() or B.is_empty():
		return
	print("[probe] pootjes stap=", _stap(), " band=", int(B["band"]), " N=", int(S["N"]),
		" vier=", int(B["vier"]), " twee=", int(B["twee"]), " goed=", int(B["goed"]),
		" missers=", int(S["missers"]), " ster=", int(S["ster"]))
