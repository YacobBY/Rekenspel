extends MiniGame
## nota — "Stip en de nota" 🧾, a game of the postkamer (golf3, 2026-12-11;
## MINIGAMES-RESEARCH.md §1 #11, spec `.fanout/specs/godot/games-g-nota.md`):
## CHECKING AND REPAIRING someone else's sum.
##
## Stip, the little rabbit who is still learning, wrote a bill of three lines
## (pictogram + sum + amount) for the animal of the turn: 🛏 beds (N × €p),
## 🍪 biscuits (€x + €y), 🎁 a gift with a discount (€s − €x).  The bill comes
## forward LARGE (`NotaBlad`).  Card 1 `👀 Welke regel klopt niet?`: the three
## lines and `👍 Alles klopt` (about one turn in four everything is right).
## Card 2 `💶 Wat moet er staan?` with the sum and a box, four amounts — never
## the wrong amount of the bill.  Groep 5, card 3 `🧾 Hoeveel is het samen?`:
## the total line over the three right amounts.  Right: the bill changes (a
## frame round the wrong line, the amount struck through and rewritten, the
## total written in, Stip's stamp ✔), one star for taking part, it closes by
## itself.  Wrong: NOTHING on the bill changes and nothing is marked — the
## animal is disappointed and the same question stays (`Ui.misser`), no help.
## R1: every tap is a maths tap (groep 4: 2, or 1 when everything is right;
## groep 5: 3 or 2); walking, stamping and closing go by themselves.
##
## The save holds only the turn's seed (`stand`: gast, dag, N, band, nr, stap,
## missers, ster): the bill and every strip are rebuilt with `NotaBeurt.maak`.

const KAMER := "postkamer"
const Beurt := preload("res://games/nota/beurt.gd")

const MODEL := "nota_lessenaar"
const RUST := "rust_no_lessenaar"
const DESK_ID := "no_lessenaar"
const KAART_KIES := "no_kies"
const KAART_HERSTEL := "no_herstel"
const KAART_TOTAAL := "no_totaal"
const BLAD_ID := "no_blad"
const LEEG_ID := "no_leeg"
const TAAK := "nota"
const STAPPEN := ["kies", "herstel", "totaal", "af"]

## Stip's desk, front right (claimed x 62 … 80, z 56 … 72); the animal of the
## turn in front of it, a little to the left so he never hides the bill.
const DESK_X := 71.0
const DESK_Z := 64.0
const GAST_X := 64.0
const GAST_Z := 78.0
## An upright phone (`Ui.staand`): the bill takes the whole width and stands over
## the two of them, so they move a little to the left, out from behind the plant,
## and the camera brings them just over the panel (`dichtbij`).
const DESK_STAAND := Vector2(60, 66)
const GAST_STAAND := Vector2(47, 79)
const PLEK_VRIJ := 14.0

const KNOP_HOOG := 18
const KAART_HOOG := 22.0
const BLAD_DEEL := 0.62
const BLAD_HOOG_DEEL := 0.92
const BLAD_MIN := 160.0
const BLAD_MAX := 560.0
const STAP_S := 0.6         ## after a right answer, the bill shows the change
const AF_S := 2.2           ## the stamped bill is to be looked at this long
const LEEG_S := 1.8
## The payoff (2026-12-17, "levendig"): the bill is right now, so it is PAID —
## when Stip's stamp lands, the coins of the animal of the turn hop onto the
## desk and the till rings (`World.betaal`, the checkout's own coins), and the
## stamp shines.  Particles in the room's own sfeer list only: nothing stays,
## the game closes when it always did, and with `World.levendig()` off nothing
## of it happens.
const DESK_TOP := 10.0
const BLIJF_S := 1.5

var S: Dictionary = {}
var B: Dictionary = {}
var _kaart = null
var _t0 := 0
var _bezig := false
var _staand := false        ## the desk stands where an upright phone wants it
var _feest_n := 0           ## payoffs shown in this game (test hook)

# ------------------------------------------------------------- aanmelding

func definitie() -> Dictionary:
	return {
		"naam": "Stip en de nota",
		"kamer": KAMER,
		# worked out so that desk and animal stand just over the panel
		"dichtbij": {"van": Vector2(-8.2, 0.3), "tot": Vector2(69.3, 69.5), "hoog": 50.3},
		"stub": false,
		"hotspot": {"obj": RUST, "icoon": Beurt.ICOON, "label": Beurt.T_KNOP,
			"hoog": KNOP_HOOG, "rust": RUST},
		"modellen": {MODEL: Callable(NotaModellen, "lessenaar")},
		"rust": [{"id": RUST, "model": MODEL, "x": DESK_X, "z": DESK_Z}],
		"unlock": func(n: int, _band: int) -> bool: return n >= 1,
		"taak": {"id": TAAK, "icoon": Beurt.ICOON, "tekst": Beurt.T_TAAK, "kamer": KAMER,
			"prio": 6},
	}

# ------------------------------------------------------------ start / stop

func start(_c: SpelCtx) -> void:
	if not Art.heeft_model(MODEL):
		Art.registreer_model(MODEL, Callable(NotaModellen, "lessenaar"))
	_zet_desk(false)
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
	# R2: an open question with a miss comes back UNCHANGED after any exit —
	# the bill is seeded on the turn's own N, band, day and number.
	if open_vraag(S):
		hervat = true
		if not wil.is_empty() and wil != _gast_id():
			weg = _gast_id()
			S["gast"] = wil
		elif g.is_empty():
			S["gast"] = str((kies[posmod(dag + n, kies.size())] as Dictionary).get("id", ""))
	elif hervat and not wil.is_empty() and wil != _gast_id():
		# another animal on the game bar takes over the SAME bill at the same
		# step: a card answered right is not asked (and paid back) a second time
		# (review golf3: the switch after card 1 replayed card 1)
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
	_bezig = false
	_t0 = Time.get_ticks_msec()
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
		var plek := gast_plek()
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
		"x": desk_plek().x, "z": desk_plek().y, "hoog": 24.0,
		"icoon": "🛏", "tekst": Beurt.T_LEEG, "prio": 12})
	if not await na(LEEG_S):
		return
	ctx.ui.wolk_weg(LEEG_ID)
	ctx.sluit()

func _nieuwe_stand(g: Dictionary, n: int, band: int, dag: int, nr: int) -> Dictionary:
	return {"gast": str(g.get("id", "")), "dag": dag, "N": n, "band": band, "nr": nr,
		"stap": "kies", "missers": 0, "ster": 0}

static func _normaliseer(st: Dictionary) -> Dictionary:
	for k in ["dag", "N", "band", "nr", "missers", "ster"]:
		st[k] = int(st.get(k, 0))
	st["gast"] = str(st.get("gast", ""))
	var stap := str(st.get("stap", "kies"))
	st["stap"] = stap if stap in STAPPEN else "kies"
	return st

static func _beurt_uit(st: Dictionary) -> Dictionary:
	return Beurt.maak(int(st.get("N", 1)), int(st.get("band", 4)), int(st.get("dag", 0)),
		int(st.get("nr", 0)))

## A saved turn still asking and answered wrong at least once: it may not be
## swapped for an easier or a fresh one (R2).
static func open_vraag(st: Dictionary) -> bool:
	return not st.is_empty() and str(st.get("stap", "")) != "af" \
		and str(st.get("stap", "")) != "" and int(st.get("missers", 0)) > 0

func _stap() -> String:
	return str(S.get("stap", ""))

func _gast_id() -> String:
	return str(S.get("gast", ""))

func _bewaar() -> void:
	if ctx != null and not S.is_empty():
		ctx.data()["stand"] = S
		State.bewaar()

# ------------------------------------------------------------ de gast halen

## Where the animal of the turn and the desk stand.
static func gast_plek() -> Vector2:
	return GAST_STAAND if Ui.staand() else Vector2(GAST_X, GAST_Z)

static func desk_plek() -> Vector2:
	return DESK_STAAND if Ui.staand() else Vector2(DESK_X, DESK_Z)

func _begin() -> void:
	if not await ctx.wacht_op(_gast_id(), gast_plek()):
		if actief:
			ctx.sluit.call_deferred()
		return
	if not actief or S.is_empty() or B.is_empty():
		return
	_t0 = Time.get_ticks_msec()
	_toon()
	_houd_bij_de_lessenaar()

func _houd_bij_de_lessenaar() -> void:
	var tel := 0
	while actief and not S.is_empty():
		if not await na(BLIJF_S):
			return
		if S.is_empty() or _stap() == "af":
			return
		if _staand != Ui.staand():
			_zet_desk(false)        # the phone was turned
		var d = World.dier(_gast_id())
		if d == null or d.kamer != KAMER or not d.route.is_empty():
			continue
		var plek := gast_plek()
		tel += 1
		if Ui.staand():
			# there he and the desk are all that is left of the room under the
			# bill: he is told to wait again before he starts to wander (sixteen
			# seconds, world.md §2.6), and called back while he strolls away
			if d.staat in ["sip", "blij", "eet", "slaap", "pose"]:
				continue
			var doel: Vector2 = plek if (d.punten as Array).is_empty() else d.punten[(d.punten as Array).size() - 1]
			var thuis: bool = absf(d.x - plek.x) + absf(d.z - plek.y) <= 2.0
			if doel.distance_to(plek) > 2.0 or (not thuis and d.staat != "loop") \
					or (thuis and d.staat == "wacht" and tel % 8 == 0):
				ctx.wereld.ga(_gast_id(), plek.x, plek.y, "wacht")
			continue
		if d.staat in ["sip", "blij", "eet", "slaap", "pose", "loop"]:
			continue
		if absf(d.x - plek.x) + absf(d.z - plek.y) > 2.0:
			ctx.wereld.ga(_gast_id(), plek.x, plek.y, "wacht")

# ------------------------------------------------------------------ de beurt

## What the bill shows for the step the turn is on: only right answers move it.
func _blad_staat() -> Dictionary:
	var i := STAPPEN.find(_stap())
	var tot := not (B.get("totaal", {}) as Dictionary).is_empty()
	return {"gevonden": i >= 1, "hersteld": i >= 2, "totaal": _stap() == "af" and tot,
		"af": _stap() == "af"}

## The bill and the card of the step.  A card is built once per step: a miss
## changes nothing on it.
func _toon() -> void:
	if not actief or S.is_empty() or B.is_empty():
		return
	_blad_neer()
	if _kaart != null or _stap() == "af":
		return
	match _stap():
		"kies":
			_kaart = ctx.ui.somkaart(DESK_ID, "", {
				"id": KAART_KIES, "kamer": KAMER, "hoog": KAART_HOOG, "icoon": Beurt.ICOON_KIJK,
				"regel": Beurt.T_KIES, "reken": true, "dier": _gast_id(),
				"titel": "de nota", "keuze_titel": "welke regel?",
				"keuzes": _keuzes_kies(),
				# the three lines and 👍 are the only choices there are: after a
				# nap the same four come back
				"dutje_keuzes": func(_wissel: int) -> Array: return _keuzes_kies(),
			})
		"herstel", "totaal":
			var id := KAART_HERSTEL if _stap() == "herstel" else KAART_TOTAAL
			var h: Dictionary = B[_stap()]
			_kaart = ctx.ui.somkaart(DESK_ID, str(h["vraag"]), {
				"id": id, "kamer": KAMER, "hoog": KAART_HOOG,
				"icoon": Beurt.ICOON_GELD if _stap() == "herstel" else Beurt.ICOON,
				"regel": Beurt.T_HERSTEL if _stap() == "herstel" else Beurt.T_TOTAAL,
				"reken": true, "dier": _gast_id(), "titel": "de nota",
				"keuze_titel": Beurt.T_STROOK,
				"keuzes": _keuzes_bedrag(Ui.dutje_wissel(id)),
				"dutje_keuzes": func(wissel: int) -> Array: return _keuzes_bedrag(wissel),
				# the amount is a number: written or said where the board has
				# room (`Ui.somkaart`, `schrijf`); the same judge as the buttons
				"schrijf": {"goed": int(h["goed"]),
					"kies": func(n: int, kaart) -> void: _bedrag(n, kaart)},
			})
	_meld()

## Card 1: the three lines (pictogram + the amount Stip wrote) and 👍.
func _keuzes_kies() -> Array:
	var uit: Array = []
	for k in Beurt.kies_keuzes(B):
		var id := str(k["id"])
		uit.append({"id": id, "icoon": str(k["icoon"]), "tekst": str(k["tekst"]),
			"kort": str(k["kort"]), "titel": str(k["tekst"]),
			"kies": func(_x, kaart) -> void: _kies(id, kaart)})
	return uit

## The four amounts of the repair or the total, small to large; after `wissel`
## naps the right one and three NEW wrong ones (`Beurt.herstel_keuzes`).
func bedragen(wissel := 0) -> Array:
	var h: Dictionary = B.get(_stap(), {})
	if h.is_empty():
		return []
	var getallen: Array = h["keuzes"]
	var mijd: Array = []
	for w in wissel:
		for v in getallen:
			if int(v) != int(h["goed"]) and not mijd.has(int(v)):
				mijd.append(int(v))
		getallen = Beurt.herstel_keuzes(h, mijd)
	return getallen

func _keuzes_bedrag(wissel := 0) -> Array:
	var uit: Array = []
	for g in bedragen(wissel):
		var v := int(g)
		var t := Beurt.euro(v)
		uit.append({"id": "e%d" % v, "icoon": Beurt.ICOON_GELD, "tekst": t, "kort": t,
			"titel": t, "kies": func(_x, kaart) -> void: _bedrag(v, kaart)})
	return uit

## Card 1: one tap on a line or on 👍.
func _kies(id: String, k) -> void:
	if _bezig or (k != null and k.pauze) or S.is_empty() or B.is_empty() or _stap() != "kies":
		return
	if not Beurt.keur_kies(B, id):
		_mis(k)
		return
	_goed(k, "herstel" if not (B["herstel"] as Dictionary).is_empty() else _na_herstel())

## Cards 2 and 3: one tap on an amount.
func _bedrag(v: int, k) -> void:
	if _bezig or (k != null and k.pauze) or S.is_empty() or B.is_empty():
		return
	if not (_stap() in ["herstel", "totaal"]):
		return
	var h: Dictionary = B[_stap()]
	if int(h["goed"]) != v:
		_mis(k)
		return
	if k != null:
		k.som(Beurt.euro(v))
	_goed(k, _na_herstel() if _stap() == "herstel" else "af")

func _na_herstel() -> String:
	return "totaal" if not (B["totaal"] as Dictionary).is_empty() else "af"

## A wrong answer: counted and saved, the animal sulks — nothing else.
func _mis(k) -> void:
	S["missers"] = int(S["missers"]) + 1
	_bewaar()
	ctx.snd.zacht()
	ctx.ui.misser(k if k != null else _kaart, _gast_id())
	_meld()

## A right answer: paid back once, the bill shows it, then the next card.
func _goed(k, volgende: String) -> void:
	ctx.reken_goed()
	if k != null:
		k.klaar()
	ctx.snd.ja()
	S["stap"] = volgende
	if volgende == "af":
		_klaar()
	else:
		_bewaar()
	_blad_neer()
	_meld()
	_bezig = true
	if not await na(STAP_S):
		return
	_bezig = false
	if S.is_empty():
		return
	if _kaart != null:
		_kaart.weg()
		_kaart = null
	if volgende == "af":
		_zet_desk(true)
		ctx.snd.plop(2)
		ctx.ui.toast("%s %s" % [Beurt.ICOON_AF, Beurt.T_AF])
		_feest()
		if not await na(AF_S):
			return
		if S.is_empty() or _stap() != "af":
			return
		ctx.sluit()
		return
	_toon()

## The payoff (see DESK_TOP): only here, after the last right answer and the
## stamp; never after a miss.
func _feest() -> void:
	if not World.levendig():
		return
	_feest_n += 1
	var p := desk_plek()
	World.sfeer.fonkel(p.x, p.y, DESK_TOP + 2.0)
	World.betaal(_gast_id(), p.x, p.y, DESK_TOP)
	ctx.wereld.vuil()

func feest_n() -> int:
	return _feest_n

## The last question right: the adaptive signal once per turn, one star.
func _klaar() -> void:
	ctx.state.tel(int(S["missers"]) == 0, Time.get_ticks_msec() - _t0)
	ctx.data()["beurt_nr"] = int(S["nr"]) + 1
	if int(S["ster"]) == 0:
		S["ster"] = 1
		ctx.taak_klaar(TAAK)
	_bewaar()

# ------------------------------------------------------------------ tekenen

func _zet_desk(af: bool) -> void:
	_staand = Ui.staand()
	ctx.wereld.decor(KAMER, {"id": DESK_ID, "model": MODEL, "x": desk_plek().x, "z": desk_plek().y,
		"params": {"af": af}})

func _blad_neer() -> void:
	var b := blad()
	if b != null:
		b.zet(B, _blad_staat())
		return
	b = NotaBlad.new()
	b.meet = _blad_maat
	b.zet(B, _blad_staat())
	ctx.hotspots.maak({"id": BLAD_ID, "kind": "eigen", "knoop": b, "kamer": KAMER,
		"x": DESK_X, "z": DESK_Z, "y": 30.0, "op": "midden",
		"geen_vlak": true, "vast": true, "prio": 20, "volg": _volg_blad()})

func blad() -> NotaBlad:
	var s := Hits.spot(BLAD_ID)
	if s == null or not is_instance_valid(s.knoop):
		return null
	return s.knoop as NotaBlad

func _volg_blad() -> Callable:
	return func() -> Dictionary:
		if World.px_per_hoogte() <= 0.001 or B.is_empty():
			return {}
		return _wereldpunt(_blad_plek()["mid"])

func _wereldpunt(p: Vector2) -> Dictionary:
	var p0: Vector2 = World.mik_punt(0.0, 0.0, 0.0)
	var ex: Vector2 = World.mik_punt(1.0, 0.0, 0.0) - p0
	var ey: Vector2 = World.mik_punt(0.0, 0.0, 1.0) - p0
	if absf(ex.x) < 0.0001 or absf(ey.y) < 0.0001:
		return {}
	var x := (p.x - p0.x) / ex.x
	var y := (p.y - p0.y - x * ex.y) / ey.y
	return {"x": x, "z": 0.0, "y": y, "kamer": KAMER}

## Where the bill stands and how large: beside, above or under the animal and
## the desk, never over them nor over the card and its strip; the place with
## the largest bill wins (the shape of `snoeppot`'s jar view).
func _blad_plek() -> Dictionary:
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
		return _blad_staand(Rect2(links, boven, rechts - links, onder - boven))
	var opzij := rechts
	var erboven := onder
	var eronder := boven
	for vlak in [World.vlak_van_dier(_gast_id()), _desk_vlak()]:
		var r: Rect2 = vlak
		if r.size.x <= 0.0:
			continue
		opzij = minf(opzij, r.position.x - float(Hits.GAT) * 2.0)
		erboven = minf(erboven, r.position.y - float(Hits.GAT) * 2.0)
		eronder = maxf(eronder, r.end.y + float(Hits.GAT) * 2.0)
	var verhouding := NotaBlad.verhouding(B)
	var plekken := [
		{"waar": "naast", "w": minf(opzij - links, kader.x * BLAD_DEEL), "h": onder - boven, "top": boven},
		{"waar": "boven", "w": rechts - links, "h": erboven - boven, "top": boven},
		{"waar": "onder", "w": rechts - links, "h": onder - eronder, "top": eronder},
	]
	var beste: Dictionary = plekken[0]
	var ruw := -INF
	for plek in plekken:
		var b := minf(minf(float(plek["w"]), float(plek["h"]) * BLAD_HOOG_DEEL * verhouding), BLAD_MAX)
		if b > ruw + 0.5:
			ruw = b
			beste = plek
	var breed := clampf(ruw, BLAD_MIN, BLAD_MAX)
	var maat := Vector2(floorf(breed), floorf(breed / verhouding))
	var x := links + maat.x * 0.5
	if str(beste["waar"]) == "onder":
		x = (links + rechts) * 0.5
	return {"mid": Vector2(x, float(beste["top"]) + maat.y * 0.5), "maat": maat,
		"waar": str(beste["waar"])}

## An upright phone: over the whole width, from the top down to the name plate
## of the animal.  Measured on his box AT HIS PLACE standing still, so a sulk or
## a hop does not make the bill jump; a row is never higher than RIJ_STAAND.
const RIJ_STAAND := 58.0

func _blad_staand(vrij: Rect2) -> Dictionary:
	var plek := gast_plek()
	var top := vrij.end.y
	for vlak in [World.vlak_in_rust(_gast_id(), plek.x, plek.y), _desk_vlak()]:
		if (vlak as Rect2).size.x > 0.0:
			top = minf(top, (vlak as Rect2).position.y)
	var hoog := clampf(top - 28.0 - float(Hits.GAT) - vrij.position.y, 96.0,
		RIJ_STAAND * (float(NotaBlad.rijen(B)) + 1.0))
	var maat := Vector2(vrij.size.x, hoog).floor()
	return {"mid": vrij.position + maat * 0.5, "maat": maat, "waar": "boven"}

func _desk_vlak() -> Rect2:
	return World.vlak_van(MODEL, desk_plek().x, desk_plek().y, 0.0, {})

func _kaart_ruimte() -> float:
	var h := 0.0
	for id in [KAART_KIES, KAART_HERSTEL, KAART_TOTAAL]:
		var k := Hits.spot(id)
		if k != null and is_instance_valid(k.knoop) and k.knoop is UiSomkaart:
			h += Ui.kaart_mat(k.knoop as UiSomkaart).y + float(Hits.GAT)
			var st := Hits.spot(id + "_keuzes")
			if st != null and is_instance_valid(st.knoop):
				h += (st.knoop as Control).get_combined_minimum_size().y + float(Hits.KLEEF)
	return h

func _blad_maat() -> Vector2:
	if B.is_empty():
		return Vector2(BLAD_MIN, BLAD_MIN)
	return _blad_plek()["maat"]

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
	# the answers only once the bill is stamped: a player reading the console
	# may not find them while a question is open (review golf3)
	var af := _stap() == "af"
	print("[probe] nota stap=", _stap(), " band=", int(B["band"]), " N=", int(S["N"]),
		(" fout=%d goed=%s herstel=%s totaal=%s" % [int(B["fout"]), str(B["goed_id"]),
			str((B["herstel"] as Dictionary).get("goed", "")),
			str((B["totaal"] as Dictionary).get("goed", ""))]) if af else "",
		" missers=", int(S["missers"]), " ster=", int(S["ster"]))
