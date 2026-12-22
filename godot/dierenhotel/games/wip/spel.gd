extends MiniGame
## wip — "De wip" ⚖️, a game of the speelzaal (golf 3, 2026-12-11; spec
## `.fanout/specs/godot/games-g-wip.md`, research §1 #3): EQUALITY.  "=" means
## "weighs the same", not "write the answer".
##
## A wooden seesaw stands in the middle of the play hall on two toy blocks, so
## it never leans while the child thinks (a lean would say which way to
## correct).  Left: m sandbags of k kilo (a tag "4 × 7 kg"), right: a crate
## of W kilo (tag "19 kg") — or, groep 5 "keer", a blue bags of unknown weight
## (tag "4 × ? kg").  The animal of the turn walks up and stands in front of
## it; the card asks `⚖️ Hoeveel kilo moet erbij?` (keer: `⚖️ Hoeveel kilo
## weegt één blauwe zak?`) with the sum line `4 × 7 = 19 + __` and a strip of
## four numbers (`goed: n`, the turn's OWN seed, `beurt.gd`).
##   * Wrong: the seesaw wobbles symmetrically in place (left, right, left,
##     back level — never a lean toward the answer), the animal sulks
##     (`Ui.misser`, central for a number strip), the same question with the
##     same four numbers stays.  Nothing lands on the seat, no number shows.
##   * Right: a green bag with the chosen kilo lands beside the crate (groep 5
##     "keer": the "?" bags turn green, their tag says "4 × 10 kg"), the blocks go,
##     the plank swings and comes to rest LEVEL, hearts; one star for taking
##     part, and a moment later the game closes.
## R1: one maths tap, nothing else (the walk, the wobble and the close run by
## themselves).  R2: the turn keeps its own N, band, day and number in
## `ctx.data()`, so `Beurt.maak` gives back the same sum and the same strip
## after every exit; the next turn of the day (`beurt_nr`) is another sum.

const KAMER := "speelzaal"
const Beurt := preload("res://games/wip/beurt.gd")

const MODEL := "wip_wip"
const RUST_WIP := "rust_wip"
const WIP_ID := "wip_plank"
const KAART_ID := "wip_som"
const STROOK_ID := "wip_som_keuzes"
const TAG_L := "wip_tag_l"
const TAG_R := "wip_tag_r"
const LEEG_ID := "wip_leeg"
const TAAK := "wip"

## The pivot of the seesaw (claimed in tmp/golf3/plekken.md: x 26..70,
## z 10..54), and the animal of the turn in front of it, low enough on the
## screen that it never hides the plank, the bags or the crate.
const WIP_X := 48.0
const WIP_Z := 32.0
const GAST_X := 62.0
const GAST_Z := 60.0
## On an upright phone (`Ui.staand`; the camera stands closer, `dichtbij`) he
## stands further to the front: his head and his name plate stay under the plank.
const GAST_STAAND := Vector2(84.0, 64.0)
const WACHT_BIJ := 45        ## world ticks: a wait this close to its end is renewed
const PLEK_VRIJ := 14.0

const KNOP_HOOG := 26
const KAART_HOOG := 30.0
const TAG_HOOG := 14.0
const WIEBEL_S := 0.14       ## one beat of the wobble
const ZWAAI_S := 0.22        ## one beat of the swing to level
const AF_S := 2.2            ## the level seesaw is to be looked at this long
const LEEG_S := 1.8
const BLIJF_S := 1.5

## The turn (`ctx.data()["stand"]`): gast, dag, N, band, nr, stap, missers, ster.
var S: Dictionary = {}
## The turn's sum, rebuilt from `S` with `Beurt.maak`, never saved.
var B: Dictionary = {}
var _kaart = null
var _t0 := 0
var _wiebelt := false

# ------------------------------------------------------------- aanmelding

func definitie() -> Dictionary:
	return {
		"naam": "De wip",
		"kamer": KAMER,
		# an upright phone (`World.zet_dichtbij`): the plank from end to end, the
		# tags over it and the animal of the turn under it
		"dichtbij": {"van": Vector2(34, 18), "tot": Vector2(86, 70), "hoog": 34},
		"stub": false,
		"hotspot": {"obj": RUST_WIP, "icoon": Beurt.ICOON, "label": Beurt.T_KNOP,
			"hoog": KNOP_HOOG, "rust": RUST_WIP},
		"modellen": {MODEL: Callable(WipModellen, "wip")},
		"rust": [{"id": RUST_WIP, "model": MODEL, "x": WIP_X, "z": WIP_Z,
			"params": {"blok": true}}],
		"unlock": func(n: int, _band: int) -> bool: return n >= 1,
		"taak": {"id": TAAK, "icoon": Beurt.ICOON, "tekst": Beurt.T_TAAK, "kamer": KAMER,
			"prio": 6},
	}

# ------------------------------------------------------------ start / stop

func start(_c: SpelCtx) -> void:
	if not Art.heeft_model(MODEL):
		Art.registreer_model(MODEL, Callable(WipModellen, "wip"))
	_zet_wip({"blok": true})
	_wiebelt = false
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
	# it is rebuilt from its own N, band and day.  The picked animal may take
	# over; the question stays.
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
	B = beurt_uit(S)
	_kaart = null
	_t0 = Time.get_ticks_msec()
	_teken()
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
		if not d.route.is_empty():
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
	_wiebelt = false

func _kandidaten() -> Array:
	var uit: Array = []
	for g in ctx.state.s["gasten"]:
		if not str(g.get("bed", "")).is_empty():
			uit.append(g)
	return uit

## Who may play when the child picks the animal on the game bar.
func spelers() -> Array:
	var uit: Array = []
	for g in _kandidaten():
		uit.append(str(g.get("id", "")))
	return uit

func _meld_leeg() -> void:
	ctx.ui.wolk({"id": LEEG_ID, "kamer": KAMER, "op": "aan",
		"x": WIP_X, "z": WIP_Z, "hoog": 24.0,
		"icoon": "🛏", "tekst": Beurt.T_LEEG, "prio": 12})
	if not await na(LEEG_S):
		return
	ctx.ui.wolk_weg(LEEG_ID)
	ctx.sluit()

static func _nieuwe_stand(g: Dictionary, n: int, band: int, dag: int, nr: int) -> Dictionary:
	return {"gast": str(g.get("id", "")), "dag": dag, "N": n, "band": band, "nr": nr,
		"stap": "som", "missers": 0, "ster": 0}

## A turn that came through the save is JSON: every number a float.
static func _normaliseer(st: Dictionary) -> Dictionary:
	for k in ["dag", "N", "band", "nr", "missers", "ster"]:
		st[k] = int(st.get(k, 0))
	st["gast"] = str(st.get("gast", ""))
	var stap := str(st.get("stap", "som"))
	st["stap"] = stap if stap in ["som", "af"] else "som"
	return st

## The sum of a turn, from its own N, band, day and number.
static func beurt_uit(st: Dictionary) -> Dictionary:
	return Beurt.maak(int(st.get("N", 1)), int(st.get("band", 4)), int(st.get("dag", 1)),
		int(st.get("nr", 0)))

## A question that was already answered wrong: it may not be swapped (R2).
static func open_vraag(st: Dictionary) -> bool:
	return not st.is_empty() and str(st.get("stap", "")) == "som" \
		and int(st.get("missers", 0)) > 0

func _stap() -> String:
	return str(S.get("stap", ""))

## The turn the running game asks, as it rebuilt it (for the tests).
func beurt() -> Dictionary:
	return B

func _gast_id() -> String:
	return str(S.get("gast", ""))

func _bewaar() -> void:
	if ctx != null and not S.is_empty():
		ctx.data()["stand"] = S
		State.bewaar()

# ------------------------------------------------------------ de gast halen

## The animal of the turn first, then the question.
func _begin() -> void:
	if not await ctx.wacht_op(_gast_id(), _gast_plek()):
		if actief:
			ctx.sluit.call_deferred()
		return
	if not actief or S.is_empty() or B.is_empty():
		return
	_t0 = Time.get_ticks_msec()
	_toon()
	_houd_bij_de_wip()

func _houd_bij_de_wip() -> void:
	while actief and not S.is_empty():
		if not await na(BLIJF_S):
			return
		if S.is_empty() or _stap() != "som":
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

## An upright phone: the camera stands close, so an animal who strolls off after a
## sulk walks in front of the plank or out of the picture.  Whoever walks anywhere
## but to his place is turned back at once, and a wait is renewed before it runs
## out (world.md §2.6).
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

## The card, built once per turn: a miss changes nothing on it, so the strip
## keeps its pause and its four numbers in the same order.
func _toon() -> void:
	if not actief or S.is_empty() or B.is_empty():
		return
	_teken()
	if _kaart != null or _stap() != "som":
		return
	_kaart = ctx.ui.somkaart(WIP_ID, str(B["som"]), {
		"id": KAART_ID, "kamer": KAMER, "hoog": KAART_HOOG, "icoon": Beurt.ICOON,
		"regel": str(B["regel"]), "goed": int(B["goed"]), "liever": B["liever"],
		"min": Beurt.MIN, "max_getal": Beurt.MAX, "zaad": int(B["zaad"]), "spreid": true,
		"dier": _gast_id(), "titel": "de wip", "keuze_titel": Beurt.T_STROOK,
		"on_ok": _antwoord,
	})
	_meld()

## One tap on the strip.  `Ui` already answered a miss centrally (the animal
## sulks, `🔄 Nog een keer`, the strip pauses); here the seesaw only wobbles
## symmetrically in place.  Right: the bag goes on and the seesaw hangs level.
func _antwoord(n, k) -> void:
	if n == null or S.is_empty() or B.is_empty() or _stap() != "som":
		return
	if int(n) != int(B["goed"]):
		S["missers"] = int(S["missers"]) + 1
		ctx.snd.zacht()
		_bewaar()
		_meld()
		_wiebel()
		return
	if k != null:
		k.klaar()
	_klaar()

## The symmetric wobble: as far left as right, back to level.  Never a lean.
func _wiebel() -> void:
	if _wiebelt:
		return
	_wiebelt = true
	for kant in [1, -1, 1, -1, 0]:
		_zet_wip(_params(int(kant)))
		if not await na(WIEBEL_S):
			_wiebelt = false
			return
		if S.is_empty() or _stap() != "som":
			break
	_wiebelt = false
	if actief and not S.is_empty() and _stap() == "som":
		_zet_wip(_params(0))

## Right: the adaptive signal (first try = no misses), one star for taking
## part, the bag on the seat, the blocks away, the plank swings to rest LEVEL,
## then the tags show what each side weighs, hearts — and it closes.
func _klaar() -> void:
	S["stap"] = "af"
	ctx.state.tel(int(S["missers"]) == 0, Time.get_ticks_msec() - _t0)
	ctx.data()["beurt_nr"] = maxi(int(ctx.data().get("beurt_nr", 0)), int(S["nr"])) + 1
	if int(S["ster"]) == 0:
		S["ster"] = 1
		ctx.taak_klaar(TAAK)
	ctx.snd.ja()
	_bewaar()
	ctx.snd.plof()
	_teken()
	_meld()
	for kant in [1, -1, 1, 0]:
		_zet_wip(_params(int(kant)))
		if not await na(ZWAAI_S):
			return
		if not _nog_af():
			return
	_zet_wip(_params(0))
	ctx.snd.hup()
	var hart := Color("#F19FB5")
	ctx.wereld.spetter(KAMER, WIP_X, WIP_Z, 8, hart, true, 14.0)
	ctx.wereld.mood(_gast_id(), "blij")
	if not await na(AF_S):
		return
	if not _nog_af():
		return
	ctx.sluit()

func _nog_af() -> bool:
	return actief and not S.is_empty() and _stap() == "af"

# ------------------------------------------------------------------ tekenen

## The model's params for the turn as it stands; `kant` only for a wobble.
func _params(kant := 0) -> Dictionary:
	if B.is_empty():
		return {"blok": true}
	var af := _stap() == "af"
	var keer := str(B["soort"]) == "keer"
	return {"l": int(B["links_aantal"]), "r": int(B["rechts_aantal"]) if keer else 0,
		"kist": not keer, "x": af, "kant": kant, "blok": not af}

func _zet_wip(params: Dictionary) -> void:
	if ctx == null:
		return
	ctx.wereld.decor(KAMER, {"id": WIP_ID, "model": MODEL, "x": WIP_X, "z": WIP_Z,
		"params": params})

## The seesaw and its two tags: the left bags ("4 × 7 kg"), the right crate
## ("19 kg") or the right bags ("4 × ? kg" until the right answer, then
## "4 × 10 kg"); after the right answer the new bag shows its kilo on the
## right tag ("19 kg + 9 kg").
func _teken() -> void:
	if B.is_empty():
		return
	_zet_wip(_params(0))
	var l := WipModellen.plek_links()
	var r := WipModellen.plek_rechts()
	var keer := str(B["soort"]) == "keer"
	ctx.ui.getal_tag({"x": WIP_X + l.x, "z": WIP_Z + l.y}, Beurt.tag_links(B),
		{"id": TAG_L, "kamer": KAMER, "y": _tag_hoog(int(B["links_aantal"])), "titel": "links"})
	ctx.ui.getal_tag({"x": WIP_X + r.x, "z": WIP_Z + r.y}, Beurt.tag_rechts(B, _stap() == "af"),
		{"id": TAG_R, "kamer": KAMER, "y": _tag_hoog(int(B["rechts_aantal"]) if keer else 5),
			"titel": "rechts"})

## How high a tag hangs over `zakken` bags (the crate is as high as two layers).
## On an upright phone the camera stands closer, so a fixed height leaves a hand
## of air between the tag and its bags: there it hangs just over the top layer
## (a tag hangs at twice its `y`, `Hits`: over the aim point by its height).
static func _tag_hoog(zakken: int) -> float:
	if not Ui.staand():
		return TAG_HOOG
	@warning_ignore("integer_division")
	var lagen := (maxi(1, zakken) + WipModellen.PLEKKEN.size() - 1) / WipModellen.PLEKKEN.size()
	return float(WipModellen.PY + 2 + lagen * WipModellen.ZAK) * 0.5

## A probe line for `tools/speel.js` (web only).
func _meld() -> void:
	if not OS.has_feature("web"):
		return
	await get_tree().process_frame
	if not actief or S.is_empty() or B.is_empty():
		return
	print("[probe] wip stap=", _stap(), " band=", int(B["band"]), " N=", int(S["N"]),
		" som=", str(B["som"]), " goed=", int(B["goed"]), " keuzes=", str(B["keuzes"]),
		" missers=", int(S["missers"]), " ster=", int(S["ster"]))
