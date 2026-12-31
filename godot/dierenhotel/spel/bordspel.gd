class_name BordSpel
extends MiniGame
## A TALL game (2026-12-31, the ten rooms of `kamers/`): one animal, one large
## picture (`BordVlak`) and one to three questions — and the plumbing that every
## board game of before wrote for itself: the animal is there before the question,
## the turn lives in the save and comes back unchanged (R2), a miss is the
## hotel's miss, what plays after a right answer plays only then, and it closes
## itself.  Reference: `games/ballon`; contract: AGENTS.md §5.
##
## A game overrides:
##   spel_def()        naam, icoon, label, taak (text), kamer, obj, hoog, dichtbij? …
##   maak_beurt(n, band, dag, nr)   the turn, pure: {"vragen": [VRAAG, …], …}
##   maak_bord()       its `BordVlak`
##   gast_plek()       where the animal stands (voxels)
##   feest(i)          `await`-ed after the right answer of question i: what the
##                     answer DOES.  Return at once when `na()` is false.  It may
##                     run again from its start after a reload.
## and may override: bord_params(), heel_bord(), bord_deel(), op_keus(), slotzin().
##
## VRAAG = {
##   "zin": String, "icoon": String     the card's sentence (HOTEL.md §9)
##   "som": String                      a sum line under it, or ""
##   "soort": "getal"                   a number, written / said / tapped:
##       "goed": int, "liever": [int], "min": int, "max": int
##   "soort": "keuze"                   at most four choices of its own:
##       "goed": String, "keuzes": Callable(wissel: int) -> [{id, icoon, tekst, kort?}]
##   "soort": "beeld"                   the child does it IN the picture:
##       "goed": the value a tap or a let-go slide must have
##   "juist": Callable(waarde) -> bool  optional, when more than one act is right
##       (4 × 7 and 7 × 4): `goed` is then one example of them
## }
##
## The save (`ctx.data()["stand"]`): {gast, dag, N, band, nr, stap, fase, pog,
## missers, ster, eigen}.  `stap` = the question, `fase` = vraag | feest | af,
## `eigen` = whatever the game keeps between taps of one question (`bewaar_eigen`).

const SOM_S := 0.5           ## a right answer, then what it does
const AF_S := 2.6            ## the end card is readable this long
const LEEG_S := 1.8
const BLIJF_S := 1.5
const KAART_HOOG := 44.0
## Upright: what the card of a question in the picture takes at the foot of the
## panel (one sentence of one or two lines), so the picture never has to move for it.
const KAART_STAAND := 76.0

var S: Dictionary = {}
var B: Dictionary = {}
var _kaart = null
var _kaart_van := ""
var _t0 := 0
var _feestend := false

# ------------------------------------------------------- wat een spel invult

func spel_def() -> Dictionary:
	return {}

func maak_beurt(_n: int, _band: int, _dag: int, _nr: int) -> Dictionary:
	return {"vragen": []}

func maak_bord() -> BordVlak:
	return BordVlak.new()

func gast_plek() -> Vector2:
	return Vector2(40, 60)

func feest(_i: int) -> void:
	await na(0.6)

## What the board shows: everything it may need, never more than the child may
## know before the answer.  `goed` is NOT in it on purpose.
func bord_params() -> Dictionary:
	return {"beurt": B, "stap": stap(), "fase": fase(), "eigen": S.get("eigen", {}),
		"gast": gast_id(), "band": int(S.get("band", 4))}

## The board takes the WHOLE room part, the animal of the turn is in the picture
## itself (`BordVlak.dier`); false = it stands beside its animal.
func heel_bord() -> bool:
	return true

## Width over height the picture likes best, 0 = everything there is.
func bord_verhouding() -> float:
	return 0.0

## A tap or a let-go slide in the picture, before it is judged: return the value
## to judge, or null when this tap was only a step (it is then counted as maths,
## `stap_is_reken`, and nothing is judged).
func op_keus(_id: String, waarde):
	return waarde

## Is a step in the picture that is not judged yet still maths (a layer laid, a
## coin put down)?  A purely moving tap is play.
func stap_is_reken() -> bool:
	return true

## While a slide goes on (`BordVlak.geschoven`, not let go yet).  Letting go is a
## tap on the grip: `op_keus(id, waarde)` with the grip's id.
func op_schuif(_id_: String, _waarde) -> void:
	pass

func slotzin() -> String:
	return "Klaar!"

# ------------------------------------------------------------- aanmelding

func definitie() -> Dictionary:
	var d := spel_def()
	var uit := {
		"naam": str(d["naam"]), "kamer": str(d["kamer"]), "stub": false,
		"hotspot": {"obj": str(d["obj"]), "icoon": str(d["icoon"]), "label": str(d["label"]),
			"hoog": int(d.get("hoog", 30))},
		"unlock": d.get("unlock", func(n: int, _band: int) -> bool: return n >= 1),
		"kan": func(s: Dictionary) -> bool:
			for g in s.get("gasten", []):
				if not str(g.get("bed", "")).is_empty():
					return true
			return false,
		"taak": {"id": str(d["id"]), "icoon": str(d["icoon"]), "tekst": str(d["taak"]),
			"kamer": str(d["kamer"]), "prio": int(d.get("prio", 6))},
	}
	for k in ["dichtbij", "rust", "modellen", "wens"]:
		if d.has(k):
			uit[k] = d[k]
	return uit

func _id(wat: String) -> String:
	return "%s_%s" % [ctx.id, wat]

# ------------------------------------------------------------ start / stop

func start(_c: SpelCtx) -> void:
	var kies := spelers()
	if kies.is_empty():
		_meld_leeg()
		return
	var d := ctx.data()
	var n: int = ctx.state.n_gasten()
	var band: int = maxi(4, ctx.state.band())
	var dag := int(ctx.state.s["dag"])
	var oud = d.get("stand", null)
	S = _normaliseer((oud as Dictionary).duplicate(true)) if typeof(oud) == TYPE_DICTIONARY else {}
	var wil := ctx.voorkeur(kies)
	var weg := ""
	if not _hervat(dag, n, band):
		var nr := int(d.get("beurt_nr", 0))
		S = {"gast": wil if not wil.is_empty() else str(kies[(dag + n + nr) % kies.size()]),
			"dag": dag, "N": n, "band": band, "nr": nr, "stap": 0, "fase": "vraag",
			"pog": 0, "missers": 0, "ster": 0, "eigen": {}}
	else:
		# another animal on the game bar takes the turn over as it stands; so does
		# somebody when the animal of the turn went home (R2: the question stays)
		if not wil.is_empty() and wil != gast_id():
			weg = gast_id()
			S["gast"] = wil
		elif not kies.has(gast_id()):
			S["gast"] = str(kies[(dag + n) % kies.size()])
	d["stand"] = S
	ctx.speelt(gast_id())
	B = maak_beurt(int(S["N"]), int(S["band"]), int(S["dag"]), int(S["nr"]))
	_t0 = Time.get_ticks_msec()
	_kaart = null
	_kaart_van = ""
	_feestend = false
	State.bewaar()
	_begin()
	if not weg.is_empty():
		ctx.laat_gaan(weg)

## Goes the saved turn on?  Always when its question had a miss, when a right
## answer was already given in it, or when the child built something; else only
## on its own day with its own numbers.
func _hervat(dag: int, n: int, band: int) -> bool:
	if S.is_empty() or fase() == "af":
		return false
	if int(S["pog"]) > 0 or int(S["stap"]) > 0 or fase() == "feest":
		return true
	return int(S["dag"]) == dag and int(S["N"]) == n and int(S["band"]) == band \
		and not State.gast_van(gast_id()).is_empty()

func stop() -> void:
	if ctx != null and not S.is_empty():
		ctx.data()["stand"] = S
		State.bewaar()
	if ctx != null:
		World.decor_wis_eigenaar(ctx.id)
	S = {}
	B = {}
	_kaart = null
	_kaart_van = ""
	_feestend = false

func spelers() -> Array:
	var uit: Array = []
	for g in State.s["gasten"]:
		if not str(g.get("bed", "")).is_empty():
			uit.append(str(g.get("id", "")))
	return uit

func _meld_leeg() -> void:
	var w := gast_plek()
	ctx.ui.wolk({"id": _id("leeg"), "kamer": ctx.kamer, "op": "aan", "x": w.x, "z": w.y,
		"hoog": 20.0, "icoon": "🛏", "tekst": "Nog geen gasten", "prio": 12})
	if not await na(LEEG_S):
		return
	ctx.sluit()

static func _normaliseer(st: Dictionary) -> Dictionary:
	for k in ["dag", "N", "band", "nr", "stap", "pog", "missers", "ster"]:
		st[k] = int(st.get(k, 0))
	st["gast"] = str(st.get("gast", ""))
	st["fase"] = str(st.get("fase", "vraag")) if str(st.get("fase", "")) in ["vraag", "feest", "af"] else "vraag"
	if typeof(st.get("eigen", {})) != TYPE_DICTIONARY:
		st["eigen"] = {}
	return st

func stap() -> int:
	return int(S.get("stap", 0))

func fase() -> String:
	return str(S.get("fase", ""))

func gast_id() -> String:
	return str(S.get("gast", ""))

func vraag() -> Dictionary:
	var v: Array = B.get("vragen", [])
	return v[stap()] if stap() < v.size() else {}

## A number read back from JSON is a float: compare what a child would call the
## same answer.
static func gelijk_antwoord(a, b) -> bool:
	if (a is int or a is float) and (b is int or b is float):
		return is_equal_approx(float(a), float(b))
	return str(a) == str(b)

static func is_juist(v: Dictionary, waarde) -> bool:
	if v.has("juist"):
		return bool((v["juist"] as Callable).call(waarde))
	return gelijk_antwoord(waarde, v["goed"])

## What the game keeps between two taps of one question (a half-built tower):
## written to the save at once.
func bewaar_eigen(eigen: Dictionary) -> void:
	S["eigen"] = eigen
	_bewaar()
	teken()

func eigen() -> Dictionary:
	return S.get("eigen", {})

func _bewaar() -> void:
	if ctx != null and not S.is_empty():
		ctx.data()["stand"] = S
		State.bewaar()

# ------------------------------------------------------------------ de beurt

func _begin() -> void:
	if not await ctx.wacht_op(gast_id(), gast_plek()):
		if actief:
			ctx.sluit.call_deferred()
		return
	if not actief or S.is_empty():
		return
	# the card first: lying, the picture is as high as what it leaves (drawn the
	# other way round it shrank under the finger a moment later)
	_kaart_neer()
	teken()
	_houd_bij()
	if fase() == "feest":
		_vier()

## The guest stays at his place for the whole turn (world.md §2.6).
func _houd_bij() -> void:
	var tel := 0
	while actief and not S.is_empty():
		if not await na(BLIJF_S):
			return
		tel += 1
		var d = World.dier(gast_id())
		if d == null or d.kamer != ctx.kamer or not (d.route as Array).is_empty() \
				or d.staat in ["sip", "blij", "eet", "slaap", "pose"]:
			continue
		var plek := gast_plek()
		var thuis: bool = absf(d.x - plek.x) + absf(d.z - plek.y) <= 2.0
		if (not thuis and d.staat != "loop") or (thuis and d.staat == "wacht" and tel % 8 == 0):
			ctx.wereld.ga(gast_id(), plek.x, plek.y, "wacht")

func _kaart_neer() -> void:
	if not actief or S.is_empty():
		return
	var v := vraag()
	var van := "af" if fase() == "af" else str(stap())
	if _kaart != null and _kaart_van == van:
		return
	if _kaart != null:
		_kaart.weg()
	_kaart = null
	_kaart_van = van
	var o := {"id": _id("kaart"), "kamer": ctx.kamer, "hoog": KAART_HOOG, "dier": gast_id(),
		"icoon": str(v.get("icoon", spel_def()["icoon"])), "titel": str(spel_def()["naam"]),
		"regel": str(v.get("zin", ""))}
	if fase() == "af":
		o["icoon"] = "⭐"
		o["regel"] = slotzin()
		if _in_beeld():
			o["voet"] = true
			if not Ui.staand():
				o["balk"] = false
	else:
		var zaad := (hash(_id("kaart") + van) % 100003) + int(S["dag"]) * 17 + int(S["nr"]) * 101
		match str(v.get("soort", "")) if fase() == "vraag" or _in_beeld() else "klaar":
			"klaar":
				# back (or turned) while the answer plays out: it was answered, so
				# there is nothing to write or tap any more
				o["reken"] = true
			"getal":
				o["goed"] = int(v["goed"])
				o["liever"] = v.get("liever", [])
				o["min"] = int(v.get("min", 0))
				o["max_getal"] = int(v.get("max", 100))
				o["max"] = str(int(v.get("max", 100))).length()
				o["spreid"] = true
				o["zaad"] = zaad
				o["on_ok"] = func(n, _k) -> void:
					if n != null:
						_oordeel(n, true)
			"keuze":
				o["reken"] = true
				var maak := func(wissel: int) -> Array: return _keuzes(v, wissel)
				o["keuzes"] = maak.call(Ui.dutje_wissel(_id("kaart")))
				o["dutje_keuzes"] = maak
			_:
				o["reken"] = true
				o["voet"] = true
				# no answers under it: on a lying screen a bar for one sentence would
				# take a fifth of the frame from the picture, so there it floats
				if not Ui.staand():
					o["balk"] = false
	_kaart = ctx.ui.somkaart(str(spel_def()["obj"]), str(v.get("som", "")) if fase() != "af" else "", o)
	if _kaart != null and fase() == "vraag" and str(v.get("soort", "")) == "beeld":
		_kaart.set_meta(Ui.OPEN_META, Ui.dutje.nu())
	# lying, that card floats, and `Hits` would hang it at the game's thing: over the
	# picture it asks about.  It gets the strip `bord_vrij` keeps free under it.
	var ks := Hits.spot(_id("kaart"))
	if ks != null and _in_beeld():
		ks.rechthoek = _kaart_plek
	_wolk_op_kaart()
	if _kaart != null and fase() != "vraag" and not _in_beeld():
		if fase() == "feest" and str(v.get("soort", "")) == "getal":
			_kaart.zet(str(int(v["goed"])))
		_kaart.klaar()

func _keuzes(v: Dictionary, wissel: int) -> Array:
	var uit: Array = []
	for q in (v["keuzes"] as Callable).call(wissel):
		var k: Dictionary = (q as Dictionary).duplicate()
		var wat := str(k["id"])
		k["kies"] = func(_a = null, _b = null) -> void: _oordeel(wat, false)
		uit.append(k)
	return uit

## Is the question of this moment (or the last one of the turn) one that is answered
## IN the picture?
func _in_beeld() -> bool:
	return str(vraag().get("soort", "")) == "beeld"

## May the child act in the picture now: a question that is asked there, no
## pause after a miss, no nap.
func mag_tikken() -> bool:
	return actief and not S.is_empty() and fase() == "vraag" and _kaart != null \
		and _in_beeld() and not bool(_kaart.pauze) and not Ui.dutje.slaapt()

func _op_tik(id: String, waarde) -> void:
	if not mag_tikken():
		return
	var w = op_keus(id, waarde)
	var reken := w != null or stap_is_reken()
	if not Reken.laat_door("reken" if reken else "spel", ctx.id + ":beeld", bord()):
		return
	if w == null:
		teken()
		return
	_oordeel(w, false)

func _op_geschoven(id: String, waarde, klaar: bool) -> void:
	if not mag_tikken():
		return
	if klaar:
		_op_tik(id, waarde)
	else:
		op_schuif(id, waarde)

## `strook`: a number card, whose miss and pay-back `Ui` has already done.
func _oordeel(waarde, strook: bool) -> void:
	if not actief or S.is_empty() or fase() != "vraag":
		return
	var v := vraag()
	if not is_juist(v, waarde):
		S["pog"] = int(S["pog"]) + 1
		S["missers"] = int(S["missers"]) + 1
		mis(waarde)
		if not strook:
			ctx.ui.misser(_kaart, gast_id())
		_wolk_op_kaart()
		_bewaar()
		teken()
		return
	if strook and _kaart != null:
		_kaart.zet(str(waarde))
	# A ticked card is three times as high: under a picture that runs on down to it
	# the picture would shrink at the very moment something happens in it.  There
	# the picture says that it was right.
	if _kaart != null and not _in_beeld():
		_kaart.klaar()
	if not strook:
		ctx.reken_goed()
	ctx.snd.ja()
	S["pog"] = 0
	S["fase"] = "feest"
	_bewaar()
	teken()
	_vier()

## "🔄 Nog een keer" and "💤 … doet even een dutje" lie over the card's sentence:
## the animal they belong to stands under the picture in the room, and over the
## picture they hid what the child has to read (play round, 2026-12-31).  Nothing
## can be answered while they are there, and the question is back when they go.
func _wolk_op_kaart() -> void:
	for soort in [Ui.MIS_WOLK, Ui.DUTJE_WOLK]:
		var s := Hits.spot(soort + _id("kaart"))
		if s == null or not is_instance_valid(s.knoop) or s.rechthoek.is_valid():
			continue
		s.rechthoek = _wolk_plek.bind(s.id)
		if s.knoop is UiWolk:
			(s.knoop as UiWolk).ondoorzichtig()

func _wolk_plek(id: String) -> Rect2:
	var s := Hits.spot(id)
	var k := Hits.spot(_id("kaart")) if ctx != null else null
	if s == null or k == null or not is_instance_valid(s.knoop) or not is_instance_valid(k.knoop) \
			or not k.knoop.visible:
		return Rect2()
	var m := s.knoop.get_combined_minimum_size()
	var r := Rect2(k.knoop.position, k.knoop.size)
	# as wide as the card: no loose ends of the sentence beside it
	m.x = maxf(m.x, minf(r.size.x, World.speel_rect().size.x - 8.0))
	var kader := World.speel_rect().size
	return Rect2(Vector2(clampf(r.get_center().x - m.x * 0.5, 2.0, maxf(2.0, kader.x - m.x - 2.0)),
		clampf(r.position.y + minf(0.0, (r.size.y - m.y) * 0.5), 2.0, maxf(2.0, kader.y - m.y - 2.0))).round(), m)

## The child's wrong value, for a picture that takes it back (a lift that rides
## home, a tower that is empty again).  Never show what WOULD have been right.
func mis(_waarde) -> void:
	pass

## What the right answer does, then the next question or the end.
func _vier() -> void:
	if _feestend:
		return
	_feestend = true
	if not await na(SOM_S):
		return
	await feest(stap())
	_feestend = false
	if not actief or S.is_empty() or fase() != "feest":
		return
	S["eigen"] = {}
	if stap() + 1 < (B["vragen"] as Array).size():
		S["stap"] = stap() + 1
		S["fase"] = "vraag"
		_bewaar()
		_kaart_neer()
		teken()
		return
	_klaar()

func _klaar() -> void:
	S["fase"] = "af"
	ctx.state.tel(int(S["missers"]) == 0, Time.get_ticks_msec() - _t0)
	ctx.data()["beurt_nr"] = int(S["nr"]) + 1
	if int(S["ster"]) == 0:
		S["ster"] = 1
		ctx.taak_klaar(ctx.id, {"sterren": 1})
	ctx.snd.hoera()
	_bewaar()
	teken()
	_kaart_neer()
	if World.dier(gast_id()) != null:
		ctx.wereld.set_mood(gast_id(), "bouncy")
	if not await na(AF_S):
		return
	if S.is_empty() or fase() != "af":
		return
	ctx.sluit()

# ------------------------------------------------------------------ het bord

func bord() -> BordVlak:
	var s := Hits.spot(_id("bord")) if ctx != null else null
	return s.knoop as BordVlak if s != null and is_instance_valid(s.knoop) else null

## Draw the picture as the turn stands now.  A game calls it from `feest` for
## every step of its little film.
func teken() -> void:
	if not actief or ctx == null or S.is_empty():
		return
	var b := bord()
	if b == null:
		b = maak_bord()
		b.meet = _bord_maat
		b.mag = mag_tikken
		b.getikt.connect(_op_tik)
		b.geschoven.connect(_op_geschoven)
		b.zet(bord_params())
		var w := gast_plek()
		ctx.hotspots.maak({"id": _id("bord"), "kind": "eigen", "knoop": b, "kamer": ctx.kamer,
			"x": w.x, "z": w.y, "y": 30.0, "op": "midden", "geen_vlak": true, "vast": true,
			"prio": 20, "rechthoek": bord_rect})
	else:
		b.zet(bord_params())
	ctx.wereld.vuil()
	_meld()

## Where the picture lies on the glass (`Hits.Spot.rechthoek`).
func bord_rect() -> Rect2:
	var r := bord_regio()
	var m := _past(r).floor()
	return Rect2((r.position + (r.size - m) * 0.5).floor(), m)

## The free part of the frame: over the panel or the bar, beside the column.
## UPRIGHT, while the child acts in the picture, the panel holds one sentence and
## nothing else — so the picture runs on over it, down to that card: about 360 ×
## 450 instead of 360 × 318 on the S23 in a Chrome tab.  With a number to write
## or an answer to tap the panel is the answer's.
func bord_vrij() -> Rect2:
	var kader := World.speel_rect().size
	var rand := 4.0 if Ui.staand() else float(Hits.RAND)
	var onder := kader.y - rand
	if Ui.staand():
		onder = Ui.kamer_deel().size.y - rand
		if _in_beeld():
			onder = kader.y - UiThema.PANEEL_VOET - KAART_STAAND
			var kn := Hits.spot(_id("kaart"))
			if kn != null and is_instance_valid(kn.knoop) and Ui.balk_kaart() == _id("kaart"):
				onder = minf(onder, kader.y - UiThema.PANEEL_VOET - kn.knoop.size.y - 6.0)
	elif Ui.balk_aan():
		onder = kader.y - Ui.balk_kost() - float(Hits.GAT)
	else:
		onder -= _kaart_ruimte()
	return Rect2(Vector2(rand, rand), Vector2(maxf(0.0, kader.x - 2.0 * rand), maxf(0.0, onder - rand)))

## Where the one-sentence card of a question in the picture lies on a lying screen:
## in the strip under it.  Empty = upright, where it docks in the panel.
func _kaart_plek() -> Rect2:
	var m := _kaart_maat()
	if Ui.staand() or m.y <= 0.0:
		return Rect2()
	var kader := World.speel_rect().size
	return Rect2(Vector2((kader.x - m.x) * 0.5, kader.y - m.y - float(Hits.RAND)).floor(), m)

## The card as it is drawn: `Ui.kaart_mat` leaves out the air under a single line.
func _kaart_maat() -> Vector2:
	var k := Hits.spot(_id("kaart")) if ctx != null else null
	if k == null or not is_instance_valid(k.knoop) or not k.knoop is UiSomkaart:
		return Vector2.ZERO
	return Ui.kaart_mat(k.knoop as UiSomkaart).max(k.knoop.get_minimum_size())

func _kaart_ruimte() -> float:
	var m := _kaart_maat()
	if _in_beeld():
		return m.y + float(Hits.GAT) if m.y > 0.0 else 0.0
	var h := m.y + float(Hits.GAT) if m.y > 0.0 else 0.0
	var st := Hits.spot(_id("kaart") + "_keuzes")
	if st != null and is_instance_valid(st.knoop):
		h += (st.knoop as Control).get_combined_minimum_size().y + float(Hits.KLEEF)
	return h

## Where the picture goes: the whole free part, or the largest part beside, over
## or under the animal's PLACE (not the walking animal, or it jumps).
func bord_regio() -> Rect2:
	var vrij := bord_vrij()
	if heel_bord():
		return vrij
	var w := gast_plek()
	var d := World.vlak_in_rust(gast_id(), w.x, w.y)
	if d.size.x <= 0.0 or not vrij.intersects(d):
		return vrij
	d = d.grow_individual(4.0, 28.0, 4.0, 4.0)
	var beste := vrij
	var beste_m := -1.0
	for r in [Rect2(Vector2(d.end.x, vrij.position.y), Vector2(vrij.end.x - d.end.x, vrij.size.y)),
			Rect2(vrij.position, Vector2(d.position.x - vrij.position.x, vrij.size.y)),
			Rect2(vrij.position, Vector2(vrij.size.x, d.position.y - vrij.position.y)),
			Rect2(Vector2(vrij.position.x, d.end.y), Vector2(vrij.size.x, vrij.end.y - d.end.y))]:
		var past := _past(r)
		if past.x * past.y > beste_m:
			beste_m = past.x * past.y
			beste = r
	return beste

func _past(r: Rect2) -> Vector2:
	var v := bord_verhouding()
	if v <= 0.0 or r.size.y <= 0.0:
		return r.size
	return Vector2(minf(r.size.x, r.size.y * v), minf(r.size.y, r.size.x / v))

func _bord_maat() -> Vector2:
	return bord_rect().size

# ------------------------------------------------------------------ probe

## One line per thing in the picture, as the shell reports a button, so
## `tools/speel.js` taps `<spel>_<doel>` in it; and where the turn stands.
func _meld() -> void:
	if not OS.has_feature("web"):
		return
	await get_tree().process_frame
	await get_tree().process_frame
	if not actief or S.is_empty():
		return
	var b := bord()
	print("[probe] ", ctx.id, " stap=", stap(), " fase=", fase(), " band=", int(S["band"]),
		" N=", int(S["N"]), " goed=", vraag().get("goed", ""), " missers=", int(S["missers"]),
		" ster=", int(S["ster"]), " gast=", gast_id())
	if b == null or fase() != "vraag" or str(vraag().get("soort", "")) != "beeld":
		return
	var o := b.get_global_rect().position
	for d in b.doelen():
		var r: Rect2 = d["vak"]
		print("[probe] knop ", ctx.id, "_", d["id"], "=", Rect2(r.position + o, r.size))
	for g in b._grepen(b.vak()):
		var r: Rect2 = g["vak"]
		print("[probe] knop ", ctx.id, "_", g["id"], "=", Rect2(r.position + o, r.size))
