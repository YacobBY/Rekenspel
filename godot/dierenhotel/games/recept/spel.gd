extends MiniGame
## Het recept 🥣 — de bakkerij (golf3, 2026-12-11).  Spec:
## .fanout/specs/godot/games-g-recept.md.
##
## Tegen de linkerwand van de bakkerij staat het receptenbord (een krijtbord op
## een ezel, `ReceptModellen.bord`).  Een beurt:
##   1. De bakker van de beurt (een gast met een bed, of het dier van de
##      spelbalk) loopt naar het bord.
##   2. Het bord komt groot in beeld (`ReceptTabel`, `kind: "eigen"`): een
##      verhoudingstabel "voor b dieren ▸ voor G dieren" met ÉÉN leeg vakje.
##   3. Eén kaart, de som, vier getallen (`goed: n`).  Groep 5: na het goede
##      antwoord opent de voorraadkast en vraagt een tweede kaart hoe vaak we
##      kunnen bakken (het ding dat het eerst op is beslist).
##   4. Fout: de strook doet het centraal (`Ui.misser`: sip, `🔄 Nog een
##      keer`); het vakje blijft leeg, de kast blijft dicht, dezelfde vraag.
##   5. Goed: het getal komt (geel) in het vakje; na de laatste kaart de oven,
##      hoera, de bakker proeft, een ster, en het spel sluit zichzelf.
##
## De beurt leeft in `ctx.data()["stand"]`; herladen geeft dezelfde vraag met
## dezelfde vier getallen (het zaad van de strook is de dag van de beurt en de
## kaart).

const KAMER := "bakkerij"
const Beurt := preload("res://games/recept/beurt.gd")

## De ingang is verankerd aan de meelzak (het dichtstbijzijnde VASTE stuk) en
## naar het bord geschoven; zolang het rustende bord staat hangt hij eraan.
const ANKER := "zak"
const ANKER_X := 14
const ANKER_Z := 24
const BORD_X := 2
const BORD_Z := 66
## De bakker staat voor het bord, iets naar rechts: in beeld, niet ervoor.
const GAST_X := 14.0
const GAST_Z := 70.0

## Een staande telefoon (`World.zet_dichtbij`): de camera staat zo dat de bakker
## onderaan het kamerdeel staat, vlak boven het paneel, en alles boven hem is
## voor de grote tabel (`_bord_regio`): het vak eindigt vlak voor zijn poten en
## is zo hoog als de hele kamer, dus niets wordt kleiner dan bij het rondlopen.
const DICHTBIJ := {"van": Vector2(-29, -29), "tot": Vector2(50.5, 44.5), "hoog": 119}

const BORD_ID := "rc_bord"
const RUST_BORD := "rust_rc_bord"
const KAART_ID := "rc_kaart"
const STROOK_ID := "rc_kaart_keuzes"
const TABEL_ID := "rc_tabel"
const LEKKER_ID := "rc_lekker"
const LEEG_ID := "rc_leeg"
const MODEL_BORD := "recept_bord"

const KAART_HOOG := 22.0
const LEKKER_HOOG := 46.0
const TABEL_HOOG := 14.0
const CEL_MIN := 20.0
const CEL_MAX := 64.0

const KAST_S := 0.6          ## na kaart 1 (groep 5): de kast gaat open
const BAK_S := 1.2           ## na de laatste kaart: het deeg in de oven
const AF_S := 3.4            ## de slotkaart blijft zo lang staan
const LEEG_S := 1.8
const BLIJF_S := 1.5
## The payoff (2026-12-17, "levendig"): while the dough bakes (BAK_S, a wait
## in which nothing moved) the recipe is made again and again on the big board:
## the right column counts up one recipe at a time — 4 ▸ 4, 8, 12, 16 animals
## and 11 ▸ 11, 22, 33, 44 scoops — with a plop a little higher every time,
## until the table stands as it was answered.  The game closes when it always
## did.  Decoration only: with `World.levendig()` off nothing of it happens.
const FEEST_EERST := 0.15
const FEEST_TEL := 0.22

var S: Dictionary = {}
var B: Dictionary = {}
var _kaart = null
var _kaart_sleutel := ""
var _tel := 0                ## the payoff: recipes counted so far (0: none)
var _feest_n := 0            ## steps of the payoff in this turn (test hook)
## When the baker stood at the board on this visit (0: not yet); the time of
## earlier visits is in `S["ms"]`, so ⬅ Terug does not make a slow turn fast.
var _t0 := 0

# ------------------------------------------------------------- aanmelding

func definitie() -> Dictionary:
	var kan := func(s: Dictionary) -> bool:
		for g in s.get("gasten", []):
			if not str(g.get("bed", "")).is_empty():
				return true
		return false
	return {
		"naam": "Het recept",
		"kamer": KAMER,
		"stub": false,
		"hotspot": {"obj": ANKER, "dx": BORD_X - ANKER_X, "dz": BORD_Z - ANKER_Z,
			"icoon": Beurt.ICOON, "label": Beurt.KNOP, "hoog": ReceptModellen.BOVEN + 4,
			"rust": RUST_BORD},
		"modellen": {MODEL_BORD: Callable(ReceptModellen, "bord")},
		"dichtbij": DICHTBIJ,
		"rust": [{"id": RUST_BORD, "model": MODEL_BORD, "x": float(BORD_X), "z": float(BORD_Z),
			"params": {}}],
		"unlock": func(n: int, _band: int) -> bool: return n >= 1,
		"kan": kan,
		"taak": {"id": "recept", "icoon": Beurt.ICOON, "tekst": Beurt.TAAK,
			"kamer": KAMER, "prio": 5},
	}

# ------------------------------------------------------------ start / stop

func start(_c: SpelCtx) -> void:
	if not Art.heeft_model(MODEL_BORD):
		Art.registreer_model(MODEL_BORD, Callable(ReceptModellen, "bord"))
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
			or int(S["N"]) != n or int(S["band"]) != band or _stap() != "som")
	var weg := ""
	# R2: een open vraag (een misser, of al een kaart goed) komt ONVERANDERD
	# terug: de som komt uit de N, groep en dag van de beurt zelf.
	if open_vraag(S):
		hervat = true
		if not wil.is_empty() and wil != _gast_id():
			weg = _gast_id()
			S["gast"] = wil
		elif g.is_empty():
			S["gast"] = str((kies[(dag + n) % kies.size()] as Dictionary).get("id", ""))
	elif hervat and not wil.is_empty() and wil != _gast_id():
		weg = _gast_id()
		hervat = false
	if not hervat:
		g = kies[(dag + n) % kies.size()] if wil.is_empty() else ctx.state.gast_van(wil)
		S = _nieuwe_stand(g, n, band, dag, int(d.get("beurt_nr", 0)))
	d["stand"] = S
	ctx.speelt(_gast_id())
	B = beurt_uit(S)
	_t0 = 0
	_kaart = null
	_kaart_sleutel = ""
	_zet_bord()
	State.bewaar()
	_begin()
	if not weg.is_empty() and weg != _gast_id():
		ctx.laat_gaan(weg)

func stop() -> void:
	if ctx != null:
		if not S.is_empty():
			if _t0 > 0 and _stap() == "som":
				S["ms"] = int(S.get("ms", 0)) + Time.get_ticks_msec() - _t0
			ctx.data()["stand"] = S
			State.bewaar()
		World.decor_wis_eigenaar(ctx.id)
	S = {}
	B = {}
	_kaart = null
	_kaart_sleutel = ""
	_t0 = 0
	_tel = 0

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
		"x": float(BORD_X), "z": float(BORD_Z), "hoog": 30.0,
		"icoon": "🛏", "tekst": Beurt.T_LEEG, "prio": 12})
	if not await na(LEEG_S):
		return
	ctx.ui.wolk_weg(LEEG_ID)
	ctx.sluit()

func _nieuwe_stand(g: Dictionary, n: int, band: int, dag: int, nr: int) -> Dictionary:
	return {"gast": str(g.get("id", "")), "dag": dag, "N": n, "band": band, "nr": nr,
		"stap": "som", "vraag": 0, "missers": 0, "ster": 0, "ms": 0}

## The turn's numbers from its own N, band, day and turn number of the day (R2:
## an open question keeps all four, so it comes back unchanged).
static func beurt_uit(st: Dictionary) -> Dictionary:
	return Beurt.maak(int(st.get("N", 1)), int(st.get("band", 4)), int(st.get("dag", 1)),
		int(st.get("nr", 0)))

static func _normaliseer(st: Dictionary) -> Dictionary:
	for k in ["dag", "N", "band", "nr", "vraag", "missers", "ster", "ms"]:
		st[k] = int(st.get(k, 0))
	st["gast"] = str(st.get("gast", ""))
	var stap := str(st.get("stap", "som"))
	st["stap"] = stap if stap in ["som", "af"] else "som"
	return st

## Een bewaarde beurt die nog vraagt en al een misser had, of al een kaart
## goed: die mag niet voor een makkelijkere of nieuwe geruild worden (R2).
static func open_vraag(st: Dictionary) -> bool:
	return not st.is_empty() and str(st.get("stap", "")) == "som" \
		and (int(st.get("missers", 0)) > 0 or int(st.get("vraag", 0)) > 0)

func _stap() -> String:
	return str(S.get("stap", ""))

func _vraag() -> int:
	return int(S.get("vraag", 0))

func _gast_id() -> String:
	return str(S.get("gast", ""))

func _bewaar() -> void:
	if ctx != null and not S.is_empty():
		ctx.data()["stand"] = S
		State.bewaar()

## De vraag die nu op de kaart staat.
func _v() -> Dictionary:
	var vragen: Array = B.get("vragen", [])
	return vragen[clampi(_vraag(), 0, vragen.size() - 1)] if not vragen.is_empty() else {}

# ------------------------------------------------------------ de bakker halen

func _begin() -> void:
	if not await ctx.wacht_op(_gast_id(), Vector2(GAST_X, GAST_Z)):
		if actief:
			ctx.sluit.call_deferred()
		return
	if not actief or S.is_empty() or B.is_empty():
		return
	_t0 = Time.get_ticks_msec()
	_kaart_neer()
	_teken()
	_houd_bij_het_bord()

## De bakker blijft de hele beurt bij het bord (zoals in `koekjes`).
func _houd_bij_het_bord() -> void:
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
		var plek := Vector2(GAST_X, GAST_Z)
		var doel := plek
		if not (d.punten as Array).is_empty():
			doel = d.punten[(d.punten as Array).size() - 1]
		var thuis: bool = absf(d.x - plek.x) + absf(d.z - plek.y) <= 2.0
		if doel.distance_to(plek) > 2.0 or (not thuis and d.staat != "loop") \
				or (thuis and d.staat == "wacht" and tel % 8 == 0):
			ctx.wereld.ga(_gast_id(), plek.x, plek.y, "wacht")

# ------------------------------------------------------------------ de kaart

## De kaart van de stap en de vraag waar de beurt is.  Eén keer per vraag
## gebouwd: een misser verandert er niets aan.
func _kaart_neer() -> void:
	if not actief or S.is_empty() or B.is_empty():
		return
	var sleutel := "af" if _stap() == "af" else "som%d" % _vraag()
	if _kaart != null and _kaart_sleutel == sleutel:
		return
	if _kaart != null:
		_kaart.weg()
		_kaart = null
	_kaart_sleutel = sleutel
	var v := _v()
	var o := {"id": KAART_ID, "kamer": KAMER, "hoog": KAART_HOOG, "icoon": str(v["icoon"]),
		"dier": _gast_id(), "titel": "het recept"}
	if _stap() == "som":
		o["regel"] = str(v["regel"])
		o["goed"] = int(v["goed"])
		o["liever"] = v["liever"]
		o["min"] = int(v["min"])
		o["max_getal"] = int(v["max"])
		o["max"] = str(int(v["max"])).length()
		o["zaad"] = zaad(int(S["dag"]), _vraag(), int(S["nr"]))
		# de plek van het goede antwoord komt uit het zaad (eerste … laatste),
		# niet uit de vorm van de slips: anders wint wie altijd knop 3 tikt
		o["spreid"] = true
		o["on_ok"] = _antwoord
	else:
		o["icoon"] = Beurt.ICOON_AF
		o["regel"] = Beurt.slot_zin(B)
	_kaart = ctx.ui.somkaart(BORD_ID, str(v["som"]), o)
	if _kaart != null and _stap() == "af":
		_kaart.klaar()
		_kaart.zet(str(int(v["goed"])))

## Het zaad van de strook: de dag, de kaart en het beurtnummer van de beurt,
## nooit vandaag.
static func zaad(dag: int, vraag: int, nr: int = 0) -> int:
	return (hash(KAART_ID) % 100003) + dag * 17 + vraag * 7 + nr * 101

func _antwoord(n, k) -> void:
	if n == null or S.is_empty() or B.is_empty() or _stap() != "som":
		return
	var v := _v()
	if int(n) != int(v["goed"]):
		# de strook heeft de bakker al sip gemaakt (`Ui.misser`); het vakje
		# blijft leeg, de kast blijft dicht, dezelfde vraag — geen hulp
		S["missers"] = int(S["missers"]) + 1
		ctx.snd.zacht()
		_bewaar()
		_meld()
		return
	if k != null:
		k.zet(str(int(v["goed"])))
		k.klaar()
	ctx.snd.ja()
	ctx.snd.sticker()
	var laatste := _vraag() >= (B["vragen"] as Array).size() - 1
	if not laatste:
		# groep 5: het vakje is vol, de voorraadkast gaat open, kaart 2
		S["vraag"] = _vraag() + 1
		_bewaar()
		_teken()
		_meld()
		if not await na(KAST_S):
			return
		if S.is_empty() or _stap() != "som":
			return
		ctx.snd.deur()
		_kaart_neer()
		_teken()
		return
	var ms := int(S.get("ms", 0)) + (Time.get_ticks_msec() - _t0 if _t0 > 0 else 0)
	ctx.state.tel(int(S["missers"]) == 0, ms)
	ctx.data()["beurt_nr"] = int(S["nr"]) + 1
	if int(S["ster"]) == 0:
		S["ster"] = 1
		ctx.taak_klaar("recept", {"sterren": 1})
	S["stap"] = "af"
	_bewaar()
	_teken()
	_meld()
	_klaar()

## Het recept klopt: het deeg in de oven, hoera, de bakker proeft, en even
## later sluit het spel zichzelf.
func _klaar() -> void:
	_feest()
	if not await na(BAK_S):
		return
	if S.is_empty() or _stap() != "af":
		return
	_kaart_neer()
	ctx.snd.ding()
	ctx.snd.hoera()
	for i in 3:
		ctx.wereld.spetter(KAMER, GAST_X - 4.0 + 4.0 * i, GAST_Z - 6.0, 5,
			Color("#FFD23F") if i == 1 else Color("#F7EAD0"), true, 14.0)
	var id := _gast_id()
	if World.dier(id) != null:
		ctx.wereld.set_mood(id, "bouncy")
		ctx.snd.knabbel()
		ctx.ui.wolk({"id": LEKKER_ID, "kamer": KAMER, "volg": _volg_dier(id),
			"hoog": LEKKER_HOOG, "icoon": "😋", "tekst": Beurt.T_LEKKER,
			"klas": "goed", "prio": 12})
	if not await na(AF_S):
		return
	if S.is_empty() or _stap() != "af":
		return
	ctx.sluit()

## The payoff (see FEEST_EERST): only after the last right answer; the count
## is a parameter of the game's own big board, so `stop()` takes it away.
func _feest() -> void:
	if not World.levendig():
		return
	var k: Array = (B.get("tabel", {}) as Dictionary).get("kolommen", [1, 1])
	@warning_ignore("integer_division")
	var m := int(k[1]) / maxi(1, int(k[0]))
	if m < 2:
		return
	if not await na(FEEST_EERST):
		return
	for t in range(1, m + 1):
		if not actief or S.is_empty() or _stap() != "af":
			return
		_tel = t
		_feest_n += 1
		ctx.snd.plop(mini(2 + t * 3, 16))
		_groot_bord()
		if not await na(FEEST_TEL):
			return
	if not actief or S.is_empty() or _stap() != "af":
		return
	_tel = 0
	_groot_bord()

func feest_n() -> int:
	return _feest_n

# ------------------------------------------------------------------ tekenen

func _zet_bord() -> void:
	ctx.wereld.decor(KAMER, {"id": BORD_ID, "model": MODEL_BORD,
		"x": float(BORD_X), "z": float(BORD_Z), "params": {"vol": true}})

func _teken() -> void:
	if not actief or ctx == null or S.is_empty() or B.is_empty():
		return
	_zet_bord()
	_groot_bord()
	ctx.wereld.vuil()

## Wat het grote bord nu laat zien: het lege vakje zolang kaart 1 vraagt; het
## getal (geel) erin na het goede antwoord; de voorraadkast pas vanaf kaart 2,
## en zolang kaart 2 vraagt de kolom van het recept geel omlijnd: één keer
## bakken is DIE kolom (review 2026-12-11: niet de groep van kaart 1).
func bord_params() -> Dictionary:
	if B.is_empty():
		return {}
	var t: Dictionary = (B["tabel"] as Dictionary).duplicate(true)
	var p := {"kolommen": t["kolommen"], "rijen": t["rijen"], "leeg": t["leeg"], "kast": [],
		"recept": _vraag() > 0 and _stap() == "som"}
	if _vraag() > 0 or _stap() == "af":
		p["gevuld"] = true
		p["gevuld_rij"] = int((t["leeg"] as Array)[0])
		p["leeg"] = []
	if not (B["voorraad"] as Dictionary).is_empty() and (_vraag() > 0 or _stap() == "af"):
		var kast: Array = []
		for r in B["voorraad"]["rijen"]:
			kast.append({"icoon": str(r["icoon"]), "heb": int(r["heb"])})
		p["kast"] = kast
	if _tel > 0 and _stap() == "af":
		p["tel"] = _tel          # the payoff: the right column, recipe by recipe
	return p

func _groot_bord() -> void:
	var p := bord_params()
	var s := Hits.spot(TABEL_ID)
	if s != null and is_instance_valid(s.knoop) and s.knoop is ReceptTabel:
		(s.knoop as ReceptTabel).zet(p)
		return
	var bord := ReceptTabel.new()
	bord.meet = _bord_maat
	bord.zet(p)
	ctx.hotspots.maak({"id": TABEL_ID, "kind": "eigen", "knoop": bord, "kamer": KAMER,
		"x": float(BORD_X), "z": float(BORD_Z), "y": TABEL_HOOG, "op": "midden",
		"geen_vlak": true, "vast": true, "prio": 20, "volg": _volg_bord()})

func _volg_bord() -> Callable:
	return func() -> Dictionary:
		var vak := _bord_regio()
		var maat := _bord_maat()
		if vak.size.x <= 0.0 or maat.x <= 0.0:
			return {}
		var plek: Vector2 = World.mik_punt(float(BORD_X), float(BORD_Z), TABEL_HOOG)
		var x := clampf(plek.x, vak.position.x + maat.x * 0.5,
			maxf(vak.position.x + maat.x * 0.5, vak.end.x - maat.x * 0.5))
		var y := clampf(plek.y, vak.position.y + maat.y * 0.5,
			maxf(vak.position.y + maat.y * 0.5, vak.end.y - maat.y * 0.5))
		if Ui.staand():
			# een staande telefoon: over de hele breedte bovenaan; wat overblijft
			# ligt tussen het bord en de bakker (zijn naamplaatje)
			x = vak.get_center().x
			y = vak.position.y + maat.y * 0.5
		return _punt_op(Vector2(x, y))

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

## Rechts van de bakker, links, erboven of eronder — waar het bord het
## grootst kan.
func _bord_regio() -> Rect2:
	var vrij := _bord_vrij()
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
	var c := ReceptTabel.cellen(bord_params())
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

func _bord_maat() -> Vector2:
	var p := bord_params()
	var c := ReceptTabel.cellen(p)
	var vak := _bord_regio()
	var cel := minf(vak.size.x * 0.96 / c.x, vak.size.y * 0.96 / c.y)
	cel = clampf(cel, CEL_MIN, CEL_MAX)
	return ReceptTabel.maat_bij(floorf(cel), p)

func _volg_dier(id: String) -> Callable:
	return func() -> Dictionary:
		var d = World.dier(id)
		if d == null:
			return {}
		return {"x": d.x, "z": d.z, "kamer": d.kamer, "vlak": World.vlak_van_dier(id)}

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
	var v := _v()
	print("[probe] recept stap=", _stap(), " vraag=", _vraag(), " soort=", str(B["soort"]),
		" band=", int(S["band"]), " N=", int(S["N"]), " som=", str(v["som"]).replace(" ", ""),
		" goed=", int(v["goed"]), " missers=", int(S["missers"]), " ster=", int(S["ster"]),
		" gast=", _gast_id())
	var st := Hits.spot(STROOK_ID)
	if st == null or not is_instance_valid(st.knoop) or not st.knoop.visible:
		return
	var rij := (st.knoop as Control).get_node_or_null("Rij")
	if rij != null:
		var namen: Array[String] = []
		for k in rij.get_children():
			namen.append(str(k.name).trim_prefix("Kn"))
		print("[probe] recept keuzes=", ",".join(namen))
