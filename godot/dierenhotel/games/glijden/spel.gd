extends BordSpel
## Glijden maar! 🛟 — Glijbaan (2026-12-31; design `docs/ontwerp/tien-kamers.md`, spec
## `.fanout/specs/godot/games-i-glijden.md`).
##
## Three swim rings with a number or a sum on them; the child TAPS a ring and the
## animal of the turn rides it down.  At each fork a gate looks at the number (`< 45 |
## > 45`) and lets him go left or right — so < and > and the number decide, and the
## judgement falls when he lands: in the pool of the friend who waits, or in an empty
## one.  Three rounds, the friend in another pool each time.
##
## A wrong ring is played out the same way, without ever naming its value, and he
## climbs back up; the ring lies in its place again and the question is the same.
## The verdict comes at the END of the ride for right and wrong alike, so the ride
## itself never gives it away.

const Beurt := preload("res://games/glijden/beurt.gd")
const Baan := preload("res://games/glijden/baan.gd")
const SIP := 0.75                ## alone in the wrong pool, before he climbs back
const EMMER_KEER := 2            ## taps on the bucket per turn (play; R1)
## Where there are fewer than three other guests the slide's own guard waits too.
const WACHTER := {"id": "", "naam": "Flo", "kind": "gans", "pak": "glijwacht", "vacht": "gans_flamingo"}

var _rijdt := false              ## a ride is on its way (or he climbs back)
var _rit = null                  ## the number he rides on, until it is judged
var _speels := false             ## the last tap was the bucket: play
var _liggend: Array = []         ## lying: [frame, the free part] of the question

func spel_def() -> Dictionary:
	return {"id": "glijden", "naam": "Glijden maar!", "kamer": "glijbaan", "obj": "glijbaan_toren",
		"icoon": "🛟", "label": "Glijden", "taak": "Glij van de hoge glijbaan", "hoog": 30}

func maak_beurt(n: int, band: int, dag: int, nr: int) -> Dictionary:
	var b := Beurt.maak(n, band, dag, nr)
	var vr := _vrienden()
	for i in (b["vragen"] as Array).size():
		b["vragen"][i]["zin"] = zin(str(vr[i]["naam"]))
	return b

static func zin(naam: String) -> String:
	return "Welke band glijdt naar %s?" % naam

func maak_bord() -> BordVlak:
	return GlijdenBord.new()

func gast_plek() -> Vector2:
	return Vector2(62, 56)

func slotzin() -> String:
	return "Iedereen is kletsnat!"

## The picture stays where it was asked in, to the end of the turn.  Upright the end card
## stands under it as the questions did (the base gives it the smaller room part); lying
## the card floats, and a taller one (its ✓) is no reason for a smaller picture.
func bord_vrij() -> Rect2:
	if Ui.staand():
		if fase() != "af":
			return super()
		S["fase"] = "feest"
		var r := super()
		S["fase"] = "af"
		return r
	var kader := World.speel_rect().size
	if fase() == "vraag" or _liggend.is_empty() or _liggend[0] != kader:
		_liggend = [kader, super()]
	return _liggend[1]

## ... and the end card stands at the foot of the panel as the question did, or it would
## lie over the giant duck.
func _kaart_neer() -> void:
	super()
	if fase() == "af" and _kaart != null and Ui.staand():
		_kaart.set_meta(Ui.VOET_META, true)
		ctx.wereld.vuil()
	# three rings are a strip of three to the dutje: he lies down at the second miss, when
	# only the right one is left (play round 2026-12-31: it came at the third, too late)
	if fase() == "vraag" and _kaart != null:
		_kaart.set_meta(Ui.KEUZES_META, 3)

func bord_params() -> Dictionary:
	var q := super()
	q["vrienden"] = S.get("vrienden", [])
	q["emmer_mag"] = int(S.get("emmer", 0)) < EMMER_KEER
	return q

## Who waits in the pool, a friend per round; kept with the turn, so that the
## sentence stays the same after a reload or when a guest goes home.
func _vrienden() -> Array:
	var oud = S.get("vrienden", [])
	var uit: Array = (oud as Array).duplicate(true) if typeof(oud) == TYPE_ARRAY and (oud as Array).size() == 3 else []
	var ander: Array = []
	for g in State.s["gasten"]:
		if str(g.get("id", "")) != gast_id() and not str(g.get("bed", "")).is_empty():
			ander.append({"id": str(g["id"]), "naam": str(g["naam"]), "kind": str(g["kind"]),
				"acc": (g.get("accessoires", []) as Array).duplicate()})
	# fewer than three others: the slide's guard plays along
	if ander.size() < 3:
		ander.append(WACHTER.duplicate())
	var begin := int(S.get("dag", 1)) + int(S.get("nr", 0)) * 3
	if uit.is_empty():
		for i in 3:
			uit.append((ander[(begin + i) % ander.size()] as Dictionary).duplicate(true))
	else:
		# the child gave the turn to one of the friends: somebody else waits then
		for i in 3:
			if str(uit[i].get("id", "")) == gast_id():
				uit[i] = (ander[(begin + i) % ander.size()] as Dictionary).duplicate(true)
	S["vrienden"] = uit
	return uit

func _film() -> GlijdenFilm:
	var b := bord() as GlijdenBord
	return b.film if b != null else null

# -------------------------------------------------------------------- de tik

func mag_tikken() -> bool:
	return not _rijdt and super()

func stap_is_reken() -> bool:
	return not _speels

func op_keus(id: String, waarde):
	_speels = id == "emmer"
	if _speels:
		S["emmer"] = int(S.get("emmer", 0)) + 1
		var f := _film()
		if f != null:
			f.klop()
		ctx.snd.dier_blij("gans")
		_bewaar()
		return null
	# one act of maths; it is judged when he lands
	_rijdt = true
	_rit = int(waarde)
	_rijd.call_deferred(int(waarde))
	return null

func _rijd(w: int) -> void:
	if not actief or S.is_empty() or _film() == null:
		return
	var v := vraag()
	var ring := -1
	var bad := 0
	for i in (v["ringen"] as Array).size():
		if int(v["ringen"][i]["w"]) == w:
			ring = i
			bad = int(v["ringen"][i]["bad"])
	_film().speel("rit", Baan.rit_duur(bad) + 0.3, {"ring": ring, "bad": bad})
	ctx.snd.plop(ring)
	var t := 0.0
	for g in Baan.rit_geluid(bad):
		if not await na(GlijdenFilm.duur(float(g[0]) - t)):
			return
		t = float(g[0])
		match str(g[1]):
			"zwiep": ctx.snd.zwiep()
			"klik": ctx.snd.klik()
			"plons": ctx.snd.plons()
	if not await na(GlijdenFilm.duur(0.3)):
		return
	_rit = null
	# the ride is not thinking time (the dutje, `Ui.denk_goed`)
	if _kaart != null and _kaart.has_meta(Ui.OPEN_META):
		_kaart.set_meta(Ui.OPEN_META, float(_kaart.get_meta(Ui.OPEN_META)) + GlijdenFilm.duur(t + 0.3))
	if is_juist(v, w):
		_oordeel(w, false)
		_rijdt = false
		return
	if _film() != null:
		_film().speel("mis", SIP, {"ring": ring, "bad": bad})
	_oordeel(w, false)
	if not await na(GlijdenFilm.duur(SIP)):
		return
	if _film() != null:
		_film().speel("klim", GlijdenFilm.KLIM, {"ring": ring, "bad": bad})
	if not await na(GlijdenFilm.duur(GlijdenFilm.KLIM)):
		return
	if _film() != null:
		_film().stil()
	_rijdt = false

## Left in the middle of a wrong ride (⬅, another task, the phone turned): the tap
## was given, so it counts — a ride that is broken off is no way round a miss.
func stop() -> void:
	if _rit != null and not S.is_empty() and fase() == "vraag" and not is_juist(vraag(), _rit):
		S["pog"] = int(S["pog"]) + 1
		S["missers"] = int(S["missers"]) + 1
	_rit = null
	_rijdt = false
	super()

# ------------------------------------------------------------------ het feest

func feest(i: int) -> void:
	var f := _film()
	if f == null:
		return
	var bad := int(vraag()["bad"])
	if i < 2:
		f.speel("juich", GlijdenFilm.JUICH, {"bad": bad})
		ctx.snd.plons()
		ctx.snd.hup()
		if not await na(GlijdenFilm.duur(0.95)):
			return
		ctx.snd.plons()
		if not await na(GlijdenFilm.duur(GlijdenFilm.JUICH - 0.95)):
			return
		if _film() == null:
			return
		_film().speel("klim", GlijdenFilm.KLIM, {"bad": bad, "vriend": true})
		if not await na(GlijdenFilm.duur(GlijdenFilm.KLIM * 0.6)):
			return
		ctx.snd.bubbel()
		await na(GlijdenFilm.duur(GlijdenFilm.KLIM * 0.4))
		return
	f.speel("emmer", GlijdenFilm.EMMER, {"bad": bad})
	ctx.snd.hup()
	var t := 0.0
	for g in [[0.8, "zwiep"], [1.45, "plons"], [1.7, "eend"], [2.05, "plons"], [GlijdenFilm.REUS, "plof"], [GlijdenFilm.REUS + 0.25, "eend"]]:
		if not await na(GlijdenFilm.duur(float(g[0]) - t)):
			return
		t = float(g[0])
		match str(g[1]):
			"zwiep": ctx.snd.zwiep()
			"plons": ctx.snd.plons()
			"plof": ctx.snd.plof()
			"eend": ctx.snd.dier_blij("gans")
	await na(GlijdenFilm.duur(GlijdenFilm.EMMER - t))
