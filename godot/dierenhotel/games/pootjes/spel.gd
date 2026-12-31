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
## slips as `liever`).  Groep 5 then asks a second card BEFORE the boots are
## handed out: how many boxes for all the boots (6 or 8 per box, round UP; an
## open sample box with its 6 or 8 boots stands by the rack) or the price
## `28 × €3 =` (one boot with its price tag by the rack).
##
## Commit first, then watch: only AFTER the last right answer the boots leave
## the rack and land round every animal's feet, the number goes on the rack and
## the animals jump in the puddles.  A miss hands out NOTHING (that would show how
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
const VOORBEELD_ID := "pj_voorbeeld"     ## groep 5: the sample box, or the boot with its price
const PRIJS_ID := "pj_prijs"            ## the price tag on that boot
const TAAK := "pootjes"

## The rack on the free lawn right of the hopscotch path (`plekken.md`).  The
## animals stand on the lawn in front of it in rows that run straight across
## the screen (along the floor diagonal: the same x + z, x − z apart), so every
## animal stands BESIDE the next one (speeltest 2026-12-17: the old row along x
## at 10 voxels was one clump; nobody could count legs per animal).  A guest is
## about 30 wide across the screen (x − z) and 60 deep (x + z) at the garden's
## fixed scale, so: the big animals (the four-legged, then the geese) in one row
## of four, a guest's width apart, and from five on the rest in a second row 45
## further forward (x + z), in the gaps of the first, so its heads stay mostly
## clear of the legs behind (eight big guests do not fit the lawn without some
## overlap: then four in front, a little closer); the visiting ducks
## (small) in a row in front.  Everything clear of the hopscotch path, the tub,
## the rack, groep 5's boxes and the ball (`test_de_dieren_staan_los_van_elkaar`).
const REK_X := 108.0
const REK_Z := 58.0
const RIJ_STAP := 30.0      ## x − z between two big animals side by side: a guest's width
const RIJ_MAX := 4          ## big animals in one row
const RIJ_EEN := Vector2(170.0, -20.0)  ## one row: its x + z and the x − z of its middle
const RIJ_A := Vector2(145.0, -25.0)    ## two rows: the back one (four, a full step apart) …
const RIJ_B := 190.0                    ## … and the front one, in the gaps
const RIJ_B_GAT := [-55.0, -25.0, 5.0]  ## the gaps of a back row of four
const RIJ_B_VIER := Vector2(-11.0, 27.0)   ## four in front: their middle and step
const EEND_STAP := 9.0      ## x − z between two ducks
const EEND_DIEP := 28.0     ## the ducks: this much more x + z than the last big row
const DOOS_X := 94.0
const DOOS_Z := 60.0
## An upright phone (`Ui.staand`): a row of four beside the rack is a room wide
## there and a leg four units.  So the camera stands closer (`dichtbij`) and the
## group stands in rows of three over the whole depth of the lawn: the rack is
## the right-hand place of the back row, the ducks stand in front of the last
## one (`plekken_staand`).  All in x + z (depth) and x − z (across).
const ST_KOL := 3
const ST_MIDDEN := -8.0         ## x − z of the middle of the picture
const ST_STAP := 30.0
const ST_VOOR := [180.0, 192.0, 196.0]    ## the front row with one, two, three rows
const ST_DIEP := [0.0, 50.0, 42.0]        ## from row to row
const ST_EEND := 21.0
const ST_REK := Vector2(-6.0, 3.0)        ## the rack in its place: a little back
const ST_DOOS := Vector2(26.0, 37.0)      ## the sample box: front right, beside the ducks

const KNOP_HOOG := 26
const KAART_HOOG := 26.0
const TAG_HOOG := 22.0
const LEEG_S := 1.8
const LAARS_S := 0.18        ## one animal gets its boots
const SPRING_S := 1.4
const AF_S := 2.2
const BLIJF_S := 1.5
## The card comes when the whole row stands at the rack, or this long after the
## start at the latest: the guests upstairs come down through the lift, and a
## maths game may not keep a child waiting half a minute for its sum (review
## golf3).  Whoever is still on his way keeps walking to his place.
const KAART_NA_S := 4.0
const PRIJS_HOOG := 7.0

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
## The row at the rack, frozen once per start: an animal's index is its place
## AND its boots, so a guest leaving mid-turn may not shift the others.
var _rij: Array = []
var _uit_kader: Callable = Callable()
var _staand := false             ## the layout everything stands in now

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
		"dichtbij": {"van": Vector2(48, 58), "tot": Vector2(98, 108), "hoog": 20},
	}

# ------------------------------------------------------------ start / stop

func start(_c: SpelCtx) -> void:
	var tabel := Modellen.tabel()
	for naam in tabel:
		if not Art.heeft_model(naam):
			Art.registreer_model(naam, tabel[naam])
	_zet_rek(false)
	_uit_kader = ctx.ui.op_kader(_op_kader)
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
	else:
		# the animal on the game bar takes the SAME question over (R2): the whole
		# group plays, he becomes the animal of the turn (review golf3: the
		# switch did nothing)
		var wil := ctx.voorkeur(kies)
		if not wil.is_empty() and (S["groep"] as Array).has(wil):
			S["gast"] = wil
	d["stand"] = S
	B = _beurt_uit(S)
	_kaart = null
	_kaart_stap = ""
	_gaat.clear()
	_rij = []
	_rij = rij()
	_zet_rek(false)              # its place on an upright phone depends on the group
	_t0 = Time.get_ticks_msec()
	if not _gast_id().is_empty() and World.dier(_gast_id()) != null:
		ctx.speelt(_gast_id())
	State.bewaar()
	_zet_eenden(false)
	if _stap() == "kaart2":
		_zet_kaart2_wereld()
	# no answer in the probe line while a question is open (review golf3)
	print("[probe] spel=start id=", ctx.id, " kamer=", ctx.kamer, " N=", int(S["N"]),
		" stap=", _stap())
	_begin()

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
	_gaat.clear()
	_rij = []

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
		# everyone on two legs: the goose, and since 2026-12-28 the penguin
		if Beurt.poten(str(ctx.state.gast_van(str(id)).get("kind", ""))) == 2:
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

## The turn's own N, band, day, geese AND number: a second turn on one day is
## another sum, a resumed one the same (R2).
static func _beurt_uit(st: Dictionary) -> Dictionary:
	return Beurt.maak(int(st.get("N", 1)), int(st.get("band", 4)), int(st.get("dag", 1)),
		int(st.get("ganzen", 0)), Beurt.ZAAD, int(st.get("nr", 0)))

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
## most `Beurt.VIER_MAX_G3`), then the geese.  Frozen per start (`_rij`).
func rij() -> Array:
	if not _rij.is_empty() or S.is_empty():
		return _rij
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
	var p: Array = _plekken()["dieren"]
	return p[i] if i >= 0 and i < p.size() else Vector2(REK_X - 20.0, REK_Z + 20.0)

func _plekken() -> Dictionary:
	var wie := rij()
	var twee := 0
	for id in wie:
		if Beurt.poten(str(ctx.state.gast_van(str(id)).get("kind", ""))) == 2:
			twee += 1
	if Ui.staand():
		return plekken_staand(wie.size() - twee, twee, int(B.get("eenden", 0)))
	return plekken(wie.size() - twee, twee, int(B.get("eenden", 0)))

## The same for an upright phone, with the places of the rack and the sample
## box: {dieren, eenden, rek, doos}.  Pure, like `plekken`.
static func plekken_staand(vier: int, twee: int, eenden: int) -> Dictionary:
	var n := vier + twee
	var rijen := ceili(float(n + 1) / float(ST_KOL))          # the rack takes a place too
	var voor: float = ST_VOOR[mini(rijen, 3) - 1]
	var diep: float = ST_DIEP[mini(rijen, 3) - 1]
	var dieren: Array = []
	var over := n
	for r in rijen:
		var d := voor - diep * float(rijen - 1 - r)
		if r == 0:
			# the back row: up to two animals, the rack on their right
			for k in mini(ST_KOL - 1, over):
				dieren.append(_vloer(d, ST_MIDDEN + ST_STAP * float(k - 1)))
			over -= mini(ST_KOL - 1, over)
			continue
		var in_rij := mini(ST_KOL, over)
		dieren += _rij_van(in_rij, Vector2(d, ST_MIDDEN), ST_STAP)
		over -= in_rij
	var achter := voor - diep * float(rijen - 1)
	var rechts := ST_MIDDEN + ST_STAP
	return {"dieren": dieren,
		"eenden": _rij_van(eenden, Vector2(voor + ST_EEND, ST_MIDDEN), EEND_STAP),
		"rek": _vloer(achter + ST_REK.x, rechts + ST_REK.y),
		"doos": _vloer(voor + ST_DOOS.x, ST_MIDDEN + ST_DOOS.y)}

## The floor point at x + z = `d`, x − z = `u`.
static func _vloer(d: float, u: float) -> Vector2:
	return Vector2((d + u) * 0.5, (d - u) * 0.5)

func _rek_plek() -> Vector2:
	return _plekken()["rek"] if Ui.staand() else Vector2(REK_X, REK_Z)

func _doos_plek() -> Vector2:
	return _plekken()["doos"] if Ui.staand() else Vector2(DOOS_X, DOOS_Z)

## The phone was turned while the row stands there: everybody and everything to
## the places of that layout (the row itself walks, `_houd_bij_het_rek`).
func _op_kader(_rect: Rect2, _schaal: Dictionary) -> void:
	if not actief or S.is_empty() or B.is_empty() or _stap() == "af" or _staand == Ui.staand():
		return
	_zet_rek(false)
	_zet_eenden(false)
	if _stap() == "kaart2":
		_zet_kaart2_wereld()

## Where everybody stands: {dieren: [Vector2] in row order (the four-legged,
## then the geese), eenden: [Vector2]}.  Pure, so the test can lay it out.
static func plekken(vier: int, twee: int, eenden: int) -> Dictionary:
	var n := vier + twee
	var dieren: Array = []
	var laatste := RIJ_EEN.x
	if n <= RIJ_MAX:
		dieren = _rij_van(n, RIJ_EEN, RIJ_STAP)
	else:
		dieren = _rij_van(RIJ_MAX, RIJ_A, RIJ_STAP)
		var voor := n - RIJ_MAX
		if voor >= RIJ_MAX:
			dieren += _rij_van(voor, Vector2(RIJ_B, RIJ_B_VIER.x), RIJ_B_VIER.y)
		else:
			# in the gaps of the back row: the heads in front stay off the legs behind
			for k in voor:
				var d: float = RIJ_B_GAT[k]
				dieren.append(Vector2((RIJ_B + d) * 0.5, (RIJ_B - d) * 0.5))
		laatste = RIJ_B
	var ducks := _rij_van(eenden, Vector2(laatste + EEND_DIEP, 0.0), EEND_STAP)
	return {"dieren": dieren, "eenden": ducks}

## `n` floor points in a row across the screen: all at x + z = `waar.x`, their
## middle at x − z = `waar.y`, `stap` apart.
static func _rij_van(n: int, waar: Vector2, stap: float) -> Array:
	var uit: Array = []
	for k in n:
		var d := waar.y + (float(k) - float(n - 1) * 0.5) * stap
		uit.append(Vector2((waar.x + d) * 0.5, (waar.x - d) * 0.5))
	return uit

# ------------------------------------------------------------ de rij

## Everybody to the rack first, then the card — at the latest `KAART_NA_S`
## after the start; who is still on his way walks on to his place.
func _begin() -> void:
	var wie := rij()
	for i in wie.size():
		_stuur(str(wie[i]), i)
	var tot := Time.get_ticks_msec() + int(KAART_NA_S * 1000.0)
	while not _allemaal_er() and Time.get_ticks_msec() < tot:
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
			if d.staat in ["sip", "blij", "eet", "slaap", "pose"]:
				continue
			# walking to his place is fine; a guest who wanders off while the
			# card asks is called back, or the rows fall apart (speeltest
			# 2026-12-17)
			if d.staat == "loop" and not (d.punten as Array).is_empty() \
					and (d.punten.back() as Vector2).distance_to(_plek(i)) <= 2.0:
				continue
			if Vector2(d.x, d.z).distance_to(_plek(i)) > 2.0:
				ctx.wereld.ga(str(wie[i]), _plek(i).x, _plek(i).y, "wacht")
			elif Ui.staand() and str(d.staat) == "wacht":
				# an upright phone: a guest who strolls off for a moment is out of
				# the picture, or over somebody's legs: his wait is renewed
				ctx.wereld.blijf(str(wie[i]), "wacht")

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
		_trek_aan()
		return
	S["stap"] = "kaart2"
	_bewaar()
	_naar_kaart2()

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
		# the boxes arrive (the open sample goes), then the boots come out
		ctx.wereld.decor_weg(KAMER, VOORBEELD_ID)
		var p := _doos_plek()
		ctx.wereld.decor(KAMER, {"id": DOOS_ID, "model": DOOS_MODEL, "x": p.x,
			"z": p.y, "params": {"n": int(B["kaart2"]["goed"])}})
		ctx.snd.plop(1)
	else:
		ctx.snd.munt()
	_trek_aan()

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

## Groep 5 after a right first card: its number goes on the rack and the second
## card's own number comes into the world — the open sample box with its 6 or
## 8 boots, or one boot with its price — but the boots stay on the rack: they
## leave only after the second answer (review golf3: card 2 came after the
## boots were on, its numbers only as text).
func _naar_kaart2() -> void:
	_zet_kaart2_wereld()
	if not await na(0.6):
		return
	if S.is_empty() or _stap() != "kaart2":
		return
	_kaart_neer()

## What card 2 needs in the world (also when a turn resumes on card 2).
func _zet_kaart2_wereld() -> void:
	ctx.ui.getal_tag(REK_ID, int(B["goed"]), {"id": TAG_ID, "kamer": KAMER, "y": TAG_HOOG,
		"titel": "laarsjes"})
	var k: Dictionary = B["kaart2"]
	if k.is_empty():
		return
	var p := _doos_plek()
	if str(k["soort"]) == "doos":
		ctx.wereld.decor(KAMER, {"id": VOORBEELD_ID, "model": DOOS_MODEL, "x": p.x,
			"z": p.y, "params": {"per": int(k["per"])}})
	else:
		ctx.wereld.decor(KAMER, {"id": VOORBEELD_ID, "model": LAARS_MODEL, "x": p.x,
			"z": p.y, "params": {"n": 1}})
		ctx.ui.getal_tag(VOORBEELD_ID, "€%d" % int(k["per"]), {"id": PRIJS_ID, "kamer": KAMER,
			"y": PRIJS_HOOG, "titel": "per laarsje"})

## Only after the last right answer: the boots leave the rack and land round
## every animal's feet, one animal at a time, then the number on the rack and a
## jump in the puddles, and the game closes.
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

# ------------------------------------------------------------------ tekenen

func _zet_rek(leeg: bool) -> void:
	_staand = Ui.staand()
	var p := _rek_plek()
	ctx.wereld.decor(KAMER, {"id": REK_ID, "model": REK_MODEL, "x": p.x, "z": p.y,
		"params": {"leeg": leeg}})

## The visiting ducks of the turn, in their own row.
func _zet_eenden(laarsjes: bool) -> void:
	var plek: Array = _plekken()["eenden"]
	for j in mini(int(B.get("eenden", 0)), plek.size()):
		ctx.wereld.decor(KAMER, {"id": EEND_ID % j, "model": EEND_MODEL,
			"x": (plek[j] as Vector2).x, "z": (plek[j] as Vector2).y,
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
	# the answer only once the turn is done (review golf3)
	print("[probe] pootjes stap=", _stap(), " band=", int(B["band"]), " N=", int(S["N"]),
		" vier=", int(B["vier"]), " twee=", int(B["twee"]),
		(" goed=%d" % int(B["goed"])) if _stap() == "af" else "",
		" missers=", int(S["missers"]), " ster=", int(S["ster"]))
