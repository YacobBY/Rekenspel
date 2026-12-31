extends MiniGame
## groepsfoto — "De groepsfoto" 📸, on the dakterras (golf3, 2026-12-11;
## spec `.fanout/specs/godot/games-g-groepsfoto.md`).
##
## A camera on a tripod stands at the front of the deck.  The animal of the
## turn is the photographer: he walks to it, and the camera shows LARGE what it
## sees (`GroepsfotoBeeld`): all T animals of the photo — the guests and their
## cuddly toys — waiting in blocks of ten, and the photo frame with its empty
## benches.  The photographer wants EVEN rows.  One card (`beurt.gd`):
##   * groep 4, rows of 6 (one bench with 6 seats): `47 : 6 = __ rest …` how
##     many FULL rows, or `47 : 6 = … rest __` how many stand beside the photo;
##   * groep 5: `50 : 6 = __ rest …`, then `50 : 6 = 8 rest __`; or which of four
##     divisions (`36 : 5`) does NOT make even rows (own choices);
##   * groep 3 (floor only): halve up to 20 in two rows.
## The kind takes turns by the save drawer's `beurt_nr` (finished turns).
## Wrong: the animal sulks and the SAME question stays (`Ui.misser`) — no help,
## nothing moves.  Right (the last card): everyone stands in the rows, the rest
## beside the frame, the flash, one star for taking part; then it closes.
##
## The save holds only the seed of the turn (`stand`): the photo is rebuilt
## with `Beurt.maak(N, band, dag, nr)`, so a reload asks the same question.

const KAMER := "dakterras"
const Beurt := preload("res://games/groepsfoto/beurt.gd")
const Modellen := preload("res://games/groepsfoto/modellen.gd")

const MODEL := "groepsfoto_camera"
const RUST_CAMERA := "rust_gf_camera"
const CAMERA_ID := "gf_camera"
const KAART_ID := "gf_som"
const STROOK_ID := "gf_som_keuzes"
const KAART2_ID := "gf_rest"
const BEELD_ID := "gf_beeld"
const LEEG_ID := "gf_leeg"
const TAAK := "groepsfoto"

## The camera at the front of the deck (claimed x 52 … 72, z 78 … 96), the
## photographer beside it.
const CAMERA_X := 60.0
const CAMERA_Z := 84.0
const GAST_X := 72.0
const GAST_Z := 80.0
## On an upright phone (`Ui.staand`) he stands a step further to the front, low
## on the glass: the view has the whole room over his head.
const GAST_STAAND := Vector2(78.0, 88.0)
## The camera on an upright phone (2026-12-29, the roof got a core and is drawn
## a third larger, so he reached a third higher into the view's room): as wide
## as the core while walking, but so far down that he stands at the foot of the
## room part with his name plate, and the view over his head keeps the height
## it had (`World.zet_dichtbij`; a part is measured against the whole room).
const DICHTBIJ := {"van": Vector2(36, 0), "tot": Vector2(90, 96), "hoog": 62}
const WACHT_BIJ := 45        ## world ticks: a wait this close to its end is renewed
const PLEK_VRIJ := 16.0

const KAART_HOOG := 30.0
const BEELD_DEEL := 0.6
const BEELD_HOOG_DEEL := 0.92
const BEELD_MIN := 160.0
const BEELD_MAX := 620.0
const AF_S := 2.6
const LEEG_S := 1.8
const BLIJF_S := 1.5

var S: Dictionary = {}
var B: Dictionary = {}
var _kaart = null
var _t0 := 0

# ------------------------------------------------------------- aanmelding

func definitie() -> Dictionary:
	return {
		"naam": Beurt.T_NAAM,
		"kamer": KAMER,
		"dichtbij": DICHTBIJ,
		"stub": false,
		"hotspot": {"obj": RUST_CAMERA, "icoon": Beurt.ICOON, "label": Beurt.T_KNOP,
			"hoog": 30, "rust": RUST_CAMERA},
		"modellen": {MODEL: Callable(Modellen, "camera")},
		"rust": [{"id": RUST_CAMERA, "model": MODEL, "x": CAMERA_X, "z": CAMERA_Z}],
		"unlock": func(n: int, _band: int) -> bool: return n >= 1,
		"taak": {"id": TAAK, "icoon": Beurt.ICOON, "tekst": Beurt.T_TAAK, "kamer": KAMER,
			"prio": 7},
	}

# ------------------------------------------------------------ start / stop

func start(_c: SpelCtx) -> void:
	if not Art.heeft_model(MODEL):
		Art.registreer_model(MODEL, Callable(Modellen, "camera"))
	_zet_camera()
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
	# the photo is seeded on the turn's own N, band, day and number.
	if open_vraag(S):
		hervat = true
		if g.is_empty() and wil.is_empty():
			S["gast"] = str((kies[posmod(dag + n, kies.size())] as Dictionary).get("id", ""))
	if hervat and not wil.is_empty() and wil != _gast_id():
		# another animal on the game bar takes the photo as it stands: a right
		# first card of `rest` is not asked again
		weg = _gast_id()
		S["gast"] = wil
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
	_maak_plek()

func _maak_plek() -> void:
	for dd in World.dieren(KAMER):
		var id := str(dd.id)
		if id == _gast_id() or World.slaapt(id) or not str(dd.reis_doel).is_empty():
			continue
		var plek := _gast_plek()
		if absf(dd.x - plek.x) + absf(dd.z - plek.y) < PLEK_VRIJ \
				or absf(dd.x - CAMERA_X) + absf(dd.z - CAMERA_Z) < PLEK_VRIJ:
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
		"x": CAMERA_X, "z": CAMERA_Z, "hoog": 30.0,
		"icoon": "🛏", "tekst": Beurt.T_LEEG, "prio": 12})
	if not await na(LEEG_S):
		return
	ctx.ui.wolk_weg(LEEG_ID)
	ctx.sluit()

## `nr` is the turn number (`beurt_nr`): two turns on one day are two photos,
## and the kind takes turns per finished turn (`Beurt.soort`).
func _nieuwe_stand(g: Dictionary, n: int, band: int, dag: int, nr: int) -> Dictionary:
	return {"gast": str(g.get("id", "")), "dag": dag, "N": n, "band": band, "nr": nr,
		"stap": "vraag", "missers": 0, "mis_open": 0, "ster": 0}

static func _normaliseer(st: Dictionary) -> Dictionary:
	for k in ["dag", "N", "band", "nr", "missers", "mis_open", "ster"]:
		st[k] = int(st.get(k, 0))
	st["gast"] = str(st.get("gast", ""))
	var stap := str(st.get("stap", "vraag"))
	st["stap"] = stap if stap in ["vraag", "rest", "af"] else "vraag"
	return st

static func _beurt_uit(st: Dictionary) -> Dictionary:
	return Beurt.maak(int(st.get("N", 1)), int(st.get("band", 4)), int(st.get("dag", 0)),
		int(st.get("nr", 0)))

## A saved turn whose open question was already answered wrong: it may not be
## swapped for an easier or a fresh one (R2).
static func open_vraag(st: Dictionary) -> bool:
	return not st.is_empty() and str(st.get("stap", "")) in ["vraag", "rest"] \
		and int(st.get("mis_open", 0)) > 0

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
	_houd_bij_de_camera()

func _houd_bij_de_camera() -> void:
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

## Where the photographer stands: it follows the way the phone is held.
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

## The view and the card of the open question, built once per question: a
## miss changes nothing on it (same strip, same pause, S5).
func _toon() -> void:
	if not actief or S.is_empty() or B.is_empty():
		return
	_beeld_neer()
	if _kaart != null:
		return
	var zaad := Beurt.kaart_zaad(int(S["dag"]), int(S["nr"]), int(S["N"]))
	match _stap():
		"vraag":
			if str(B["soort"]) == "niet":
				_kaart = ctx.ui.somkaart(CAMERA_ID, "", {
					"id": KAART_ID, "kamer": KAMER, "hoog": KAART_HOOG, "icoon": Beurt.ICOON,
					"regel": str(B["regel"]), "reken": true,
					"keuzes": _keuzes_niet(Ui.dutje_wissel(KAART_ID)),
					"dier": _gast_id(), "titel": "de groepsfoto", "keuze_titel": "welke rijen?",
					"dutje_keuzes": func(wissel: int) -> Array: return _keuzes_niet(wissel),
				})
			else:
				# `spreid`: the place of the right answer comes from the seed, not
				# from the shape of the slips (blind check 2026-12-11: 73 % of the
				# groep-4 cards were "the middle of three in a row"); `max_getal` is
				# the strip's ceiling (`max` on a card counts the box's digits)
				var goed := int(B["goed"])
				_kaart = ctx.ui.somkaart(CAMERA_ID, str(B.get("som", "")), {
					"id": KAART_ID, "kamer": KAMER, "hoog": KAART_HOOG, "icoon": Beurt.ICOON,
					"regel": str(B["regel"]), "goed": goed, "liever": B["liever"],
					"min": int(B.get("min", 1)), "max_getal": 99, "spreid": true,
					"dier": _gast_id(), "titel": "de groepsfoto",
					"zaad": zaad, "on_ok": _antwoord,
				})
		"rest":
			var goed2 := int(B["goed2"])
			_kaart = ctx.ui.somkaart(CAMERA_ID, str(B.get("som2", "")), {
				"id": KAART2_ID, "kamer": KAMER, "hoog": KAART_HOOG, "icoon": Beurt.ICOON,
				"regel": str(B["regel2"]), "goed": goed2, "liever": B["liever2"], "min": 0,
				"max_getal": 99, "spreid": true, "dier": _gast_id(), "titel": "de groepsfoto",
				"zaad": zaad + 1, "on_ok": _antwoord2,
			})
	_meld()

## Four divisions (`📸 36 : 5`), small to large; after a nap new wrong ones.
func _keuzes_niet(wissel := 0) -> Array:
	var uit: Array = []
	for x in Beurt.keuzes_na_dutje(B, wissel):
		var v: int = int(x)
		var woord := Beurt.knop_tekst(B, v)
		uit.append({"id": "d%d" % v, "icoon": Beurt.ICOON, "tekst": woord, "kort": woord,
			"titel": woord, "kies": func(_id, k) -> void: _antwoord_niet(v, k)})
	return uit

## One tap on the number strip of the first card.
func _antwoord(n, k) -> void:
	if n == null or S.is_empty() or B.is_empty() or _stap() != "vraag":
		return
	if not Beurt.keur(B, int(n)):
		_mis(false)
		return
	_goed_open(k, int(B["goed"]))
	if B.has("goed2"):
		# the rest is the next question: saved before the card changes, so a
		# reload goes on with it; nothing moves yet (commit first, then watch)
		S["stap"] = "rest"
		_bewaar()
		if _kaart != null:
			_kaart.weg()
			_kaart = null
		_toon()
		return
	_klaar()

## The second card of `rest`: how many stand beside the photo.
func _antwoord2(n, k) -> void:
	if n == null or S.is_empty() or B.is_empty() or _stap() != "rest":
		return
	if not Beurt.keur2(B, int(n)):
		_mis(false)
		return
	_goed_open(k, int(B["goed2"]))
	_klaar()

## One tap on a division of `niet` (own choices: `reken_goed` is ours).  Not
## while a miss holds the strip shut (`k.pauze`, as snoeppot and pakje): the
## buttons are locked then, a scripted tap is not.
func _antwoord_niet(x: int, k) -> void:
	if S.is_empty() or B.is_empty() or _stap() != "vraag":
		return
	if k != null and k.pauze:
		return
	if not Beurt.keur(B, x):
		_mis(true)
		return
	ctx.reken_goed()
	S["mis_open"] = 0
	if k != null:
		k.klaar()
	ctx.snd.ja()
	_klaar()

func _goed_open(k, getal: int) -> void:
	S["mis_open"] = 0
	if k != null:
		k.klaar()
		k.zet(str(getal))
	ctx.snd.ja()

## A wrong answer: counted, saved, seen — nothing more.  A `goed: n` strip
## already made the animal sulk (`Ui.misser` in the card); an own-choice
## card asks for it here.
func _mis(eigen: bool) -> void:
	S["missers"] = int(S["missers"]) + 1
	S["mis_open"] = int(S["mis_open"]) + 1
	_bewaar()
	if eigen:
		ctx.ui.misser(_kaart, _gast_id())
	else:
		ctx.snd.zacht()
	_meld()

## The last right answer: the adaptive signal, one star for taking part, the
## animals stand in their rows (the rest beside), the flash — then it closes.
func _klaar() -> void:
	S["stap"] = "af"
	ctx.state.tel(int(S["missers"]) == 0, Time.get_ticks_msec() - _t0)
	ctx.data()["beurt_nr"] = int(S["nr"]) + 1
	if int(S["ster"]) == 0:
		S["ster"] = 1
		ctx.taak_klaar(TAAK)
	_bewaar()
	var beeld := _beeld()
	if beeld != null:
		beeld.stel_op()
	ctx.snd.klik()
	ctx.wereld.spetter(KAMER, CAMERA_X, CAMERA_Z - 4.0, 8, ArtEffect.STER_KL[0], true, 26.0)
	_meld()
	if not await na(AF_S):
		return
	if S.is_empty() or _stap() != "af":
		return
	ctx.sluit()

# ------------------------------------------------------------------ tekenen

func _zet_camera() -> void:
	ctx.wereld.decor(KAMER, {"id": CAMERA_ID, "model": MODEL,
		"x": CAMERA_X, "z": CAMERA_Z, "params": {}})

## The kinds of the guests on the photo (the first N animals of the view).
func _soorten() -> Array:
	var uit: Array = []
	for g in _kandidaten():
		uit.append(str(g.get("soort", "")))
	return uit

func _beeld_neer() -> void:
	var s := Hits.spot(BEELD_ID)
	if s != null and is_instance_valid(s.knoop) and s.knoop is GroepsfotoBeeld:
		(s.knoop as GroepsfotoBeeld).zet(B, _soorten(), _stap() == "af")
		return
	var beeld := GroepsfotoBeeld.new()
	beeld.smal = Ui.staand()
	beeld.meet = _beeld_maat
	beeld.zet(B, _soorten(), _stap() == "af")
	ctx.hotspots.maak({"id": BEELD_ID, "kind": "eigen", "knoop": beeld, "kamer": KAMER,
		"x": CAMERA_X, "z": CAMERA_Z, "y": 40.0, "op": "midden",
		"geen_vlak": true, "vast": true, "prio": 20, "volg": _volg_beeld()})

func _beeld() -> GroepsfotoBeeld:
	var s := Hits.spot(BEELD_ID)
	if s == null or not is_instance_valid(s.knoop):
		return null
	return s.knoop as GroepsfotoBeeld

func _volg_beeld() -> Callable:
	return func() -> Dictionary:
		if World.px_per_hoogte() <= 0.001:
			return {}
		var b := _beeld()
		if b != null and b.smal != Ui.staand():
			b.smal = Ui.staand()
		var mid: Vector2 = _beeld_plek()["mid"]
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

## Where the view stands and how large: beside the camera and its animal or
## above them, whichever gives the larger picture; never under the maths bar
## or the floating card.
func _beeld_plek() -> Dictionary:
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
		# the whole width over his head, measured on where he STANDS in the turn:
		# the view never moves while he walks, hops or sulks
		var plek := _gast_plek()
		var dier := World.vlak_in_rust(_gast_id(), plek.x, plek.y)
		if dier.size.y > 0.0:
			onder = clampf(dier.position.y - float(Hits.GAT), boven + 48.0, onder)
		var cel := minf((rechts - links) / GroepsfotoBeeld.KOLOMMEN_SMAL,
			(onder - boven) / GroepsfotoBeeld.RIJEN)
		var vak := (Vector2(GroepsfotoBeeld.KOLOMMEN_SMAL, GroepsfotoBeeld.RIJEN) * cel).floor()
		return {"mid": Vector2((links + rechts) * 0.5, (boven + onder) * 0.5), "maat": vak,
			"waar": "boven"}
	var opzij := rechts
	var erboven := onder
	for vlak in [World.vlak_van_dier(_gast_id()),
			World.vlak_van(MODEL, CAMERA_X, CAMERA_Z, 0.0)]:
		var r: Rect2 = vlak
		if r.size.x <= 0.0:
			continue
		opzij = minf(opzij, r.position.x - float(Hits.GAT) * 2.0)
		erboven = minf(erboven, r.position.y - float(Hits.GAT) * 2.0)
	var verhouding := GroepsfotoBeeld.verhouding()
	var naast := _beeld_breed(minf(opzij - links, kader.x * BEELD_DEEL), onder - boven, verhouding)
	var erop := _beeld_breed(rechts - links, erboven - boven, verhouding)
	var breed := maxf(naast, erop)
	var maat := Vector2(floorf(breed), floorf(breed / verhouding))
	return {"mid": Vector2(links + maat.x * 0.5, boven + maat.y * 0.5), "maat": maat,
		"waar": "boven" if erop > naast else "naast"}

static func _beeld_breed(w: float, h: float, verhouding: float) -> float:
	var breed := minf(minf(w, h * BEELD_HOOG_DEEL * verhouding), BEELD_MAX)
	return clampf(breed, BEELD_MIN, BEELD_MAX)

func _kaart_ruimte() -> float:
	var h := 0.0
	for paar in [[KAART_ID, STROOK_ID], [KAART2_ID, KAART2_ID + "_keuzes"]]:
		var k := Hits.spot(str(paar[0]))
		if k != null and is_instance_valid(k.knoop) and k.knoop is UiSomkaart:
			h += Ui.kaart_mat(k.knoop as UiSomkaart).y + float(Hits.GAT)
		var st := Hits.spot(str(paar[1]))
		if st != null and is_instance_valid(st.knoop):
			h += (st.knoop as Control).get_combined_minimum_size().y + float(Hits.KLEEF)
	return h

func _beeld_maat() -> Vector2:
	return _beeld_plek()["maat"]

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
	print("[probe] groepsfoto stap=", _stap(), " band=", int(B["band"]), " N=", int(S["N"]),
		" soort=", str(B["soort"]), " T=", int(B["T"]), " goed=", int(B["goed"]),
		" missers=", int(S["missers"]), " ster=", int(S["ster"]))
