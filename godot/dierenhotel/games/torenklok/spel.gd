extends BordSpel
## De torenklok 🕒 — Klokzolder (2026-12-31; design `docs/ontwerp/tien-kamers.md`, spec
## `.fanout/specs/godot/games-i-torenklok.md`).
##
## The child spins the two wheels of the tower's display and pulls the bell rope:
## first to the time the dial shows, then to the time some minutes later (or earlier).  Only
## the rope is judged; turning a wheel is a maths step.  Right: the bells ring
## the hour, the pigeons burst out, a cuckoo comes for one silly second and the
## animal stays hanging on the rope.  Wrong: a dull "klonk", and the wheels stay
## where the child put them.

const Beurt := preload("res://games/torenklok/beurt.gd")

const SLAG_S := 0.4           ## from one stroke of the bells to the next ...
const SLAGEN_S := 3.2         ## ... but all of them, twelve too, in this time
const DRAAI_S := 1.5          ## the hands run on to the new time

## The hands ran on (question 2): the dial says the new time from here.
var _om := false
## What the card of the question takes on a lying screen.
var _ruimte := 0.0

func spel_def() -> Dictionary:
	return {"id": "torenklok", "naam": "De torenklok", "kamer": "klokzolder", "obj": "klokzolder_klok",
		"icoon": "🕒", "label": "Torenklok", "taak": "Zet de torenklok gelijk", "hoog": 44}

func maak_beurt(n: int, band: int, dag: int, nr: int) -> Dictionary:
	return Beurt.maak(n, band, dag, nr)

func maak_bord() -> BordVlak:
	return TorenklokBord.new()

## Beside the clock machine, under the bells: the hotel's own bubble after a miss
## hangs over the animal's place, and so it covers the belfry, not the dial.
func gast_plek() -> Vector2:
	return Vector2(49, 15)

func slotzin() -> String:
	return "De klok loopt weer!"

func start(c: SpelCtx) -> void:
	_om = false
	_ruimte = 0.0
	super(c)

## Lying, the card floats: in the strip the picture leaves free for it, never over
## the bells (`Hits` would hang it at the clock machine, in the middle of the board).
func _kaart_neer() -> void:
	super()
	var k := Hits.spot(_id("kaart"))
	if k != null and not Ui.staand():
		k.rechthoek = _kaart_plek

func _kaart_plek() -> Rect2:
	var k := Hits.spot(_id("kaart"))
	if k == null or not is_instance_valid(k.knoop) or not k.knoop is UiSomkaart or Ui.balk_kaart() == k.id:
		return Rect2()
	# as high as it is drawn: `Ui.kaart_mat` leaves out the air under one line, and the
	# card hung over the edge of the frame (play round 2026-12-31)
	var m := _kaart_maat()
	var b := bord_rect()
	var hart: float = b.position.x + (TorenklokBord.plan(b.size)["scherm"] as Rect2).get_center().x
	return Rect2(Vector2(roundf(hart - m.x * 0.5), World.speel_rect().size.y - Hits.RAND - m.y), m)

## After a right answer the card grows a tick.  Lying, the picture does not make
## room for it (the tower would shrink while the bells ring): the card then lies
## over the lowest row of the wheels.
func _kaart_ruimte() -> float:
	if fase() != "feest" or _ruimte <= 0.0:
		_ruimte = super()
	return _ruimte

# ------------------------------------------------------------------ de wielen

## [hour row, minute row] as the child has them; after the right answer the time
## itself (the save forgets the wheels when the bells have rung).
func wiel() -> Array:
	var v := vraag()
	if fase() != "vraag":
		return Beurt.op_wielen(int(v["wijzer"]) + int(v["later"]), int(B["band"]))
	var e := eigen()
	return [int(e["u"]), int(e["m"])] if e.has("u") and e.has("m") else (v["begin"] as Array).duplicate()

## What the picture may know: the turn without its answers.
func bord_params() -> Dictionary:
	var v := vraag()
	var later := int(v.get("later", 0))
	var tijd := int(v.get("wijzer", 0))
	return {"stap": stap(), "fase": fase(), "gast": gast_id(), "band": int(B["band"]), "hemel": str(B["hemel"]),
		"uren": B["uren"], "minuten": B["minuten"], "wiel": wiel(), "later": later,
		"wijzer": tijd + later if fase() == "af" or (_om and fase() == "feest") else tijd}

func _draai(k: int, rijen: int) -> void:
	var w := wiel()
	w[k] = posmod(int(w[k]) + rijen, (B["uren"] if k == 0 else B["minuten"]).size())
	bewaar_eigen({"u": int(w[0]), "m": int(w[1])})

func op_keus(id: String, waarde):
	match id:
		"uur_op", "uur_af", "uur":
			_draai(0, int(waarde))
		"min_op", "min_af", "min":
			_draai(1, int(waarde))
		"touw":
			var w := wiel()
			return Beurt.op_scherm(int(w[0]), int(w[1]), int(B["band"]))
	if id.ends_with("_op") or id.ends_with("_af"):
		ctx.snd.tik()
	return null

func op_schuif(id: String, _waarde) -> void:
	if id != "touw":
		ctx.snd.tik()

## The cuckoo's door is the one free thing: it comes out, and nothing else happens.
func _op_tik(id: String, waarde) -> void:
	if id != "koekoek":
		super(id, waarde)
		return
	if not mag_tikken() or not Reken.laat_door("spel", ctx.id + ":koekoek", bord(), true):
		return
	_koekoek()

func _koekoek() -> void:
	var b := bord() as TorenklokBord
	if b != null:
		b.koek()
	ctx.snd.vogel()

# --------------------------------------------------------------- mis en goed

func mis(_waarde) -> void:
	var b := bord() as TorenklokBord
	if b != null:
		b.klonk()
	ctx.snd.gewicht()

func feest(i: int) -> void:
	var v := vraag()
	var tijd := int(v["wijzer"]) + int(v["later"])
	var b := bord() as TorenklokBord
	if i == 1:
		# the hands run on — or back — as many minutes as the sign says
		if b != null:
			b.draai(float(v["wijzer"]), float(tijd), DRAAI_S)
		for _k in 5:
			ctx.snd.tik()
			if not await na(DRAAI_S / 5.0):
				return
		if not await na(0.15):
			return
		_om = true
	var slagen := slagen_van(tijd)
	var pauze := minf(SLAG_S, SLAGEN_S / float(slagen))
	for k in slagen:
		b = bord() as TorenklokBord
		if b != null:
			b.slag()
			if k == 0:
				b.vlieg()
				ctx.snd.zwiep()
			if k == slagen - 1:
				_koekoek()
		ctx.snd.klok(true)
		if not await na(pauze):
			return
	b = bord() as TorenklokBord
	if b != null:
		b.hang()
	ctx.snd.dier_blij(gast_id())
	await na(1.1)

## The bells ring the hour of the dial: a child counts along, so eleven o'clock is eleven
## strokes (at most six until the play round of 2026-12-31).
static func slagen_van(tijd: int) -> int:
	var u := int(posmod(tijd, 720) / 60.0)
	return 12 if u == 0 else u
