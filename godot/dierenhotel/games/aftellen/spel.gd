extends BordSpel
## Aftellen maar! 🚀 — Raketbasis (2026-12-31; design `docs/ontwerp/tien-kamers.md`, spec
## `.fanout/specs/godot/games-i-aftellen.md`).  The countdown runs DOWN the launch tower, a
## number per rung; the fuel runs UP the rocket, a tank per right number.  The next two are
## written; then the tower rolls on further down the count, where one number is missing in the
## middle.  Three written numbers fill three tanks, and then it really goes: three, two, one,
## through the clouds and into space.  No row, no launch.
##
## The picture is `AftellenBord`; it plays its own little films (`speel`), this script says
## which and when, and what they sound like.

const Beurt := preload("res://games/aftellen/beurt.gd")
const KNOP := "knop"
const START_S := 2.6         ## so long the big button waits; then the rocket goes by itself
const TEL_S := 0.62          ## a beat of three, two, one

var _groot := false          ## the launch has the whole frame: the card is gone
var _wacht_start := false    ## the big button waits for a finger
var _gedrukt := false
var _getoet := false         ## the free toot of this turn is used up

func spel_def() -> Dictionary:
	return {"id": "aftellen", "naam": "Aftellen maar!", "kamer": "raketbasis", "obj": "raketbasis_raket",
		"icoon": "🚀", "label": "Aftellen", "taak": "Tel af voor de raket", "hoog": 30}

func maak_beurt(n: int, band: int, dag: int, nr: int) -> Dictionary:
	return Beurt.maak(n, band, dag, nr)

func maak_bord() -> BordVlak:
	return AftellenBord.new()

func gast_plek() -> Vector2:
	return Vector2(70, 72)

func slotzin() -> String:
	return "Op weg naar de sterren!"

func start(c: SpelCtx) -> void:
	_groot = false
	_wacht_start = false
	_getoet = false
	super(c)

## Only what the child may know: the numbers that stand on the tower.  One that is still
## asked is not in it until it was right, and neither are the three further down before the
## tower has rolled there.  `treden` from top to bottom: a number, or DONKER or SPRONG.
func bord_params() -> Dictionary:
	var anderen: Array = []
	for id in spelers():
		if id != gast_id() and anderen.size() < 4:
			anderen.append(id)
	var treden := _treden()
	return {"treden": treden, "tanks": _tanks(), "van": treden.size() - AftellenBord.RUITEN if stap() == 2 else 0,
		"stap": stap(), "fase": fase(), "gast": gast_id(),
		"band": int(S.get("band", 4)), "anderen": anderen, "knop": _knop_aan(), "start": _wacht_start}

func _treden() -> Array:
	var uit: Array = []
	if B.is_empty():
		return uit
	var r: Array = B["rij"]
	var asked := Beurt.gevraagd(B)
	for i in r.size():
		if i == int(B["gat"]):
			uit.append(AftellenBord.SPRONG)
		var tank := asked.find(i)
		var weet: bool = i <= asked[1] or stap() == 2
		if tank >= 0:
			weet = tank < stap() or (tank == stap() and fase() != "vraag")
		uit.append(int(r[i]) if weet else AftellenBord.DONKER)
	return uit

## The rungs that fill a tank, as places in `treden`.
func _tanks() -> Array:
	return [] if B.is_empty() else Beurt.gevraagd(B).map(func(i: int) -> int:
		return i + (1 if int(B["gat"]) >= 0 and i >= int(B["gat"]) else 0))

func _b() -> AftellenBord:
	return bord() as AftellenBord

# ----------------------------------------------------------- de grote rode knop

## The desk's big button: before the launch a free toot (lamps run up the tower, a puff
## under the rocket), at most once a turn, so maths keeps the upper hand (R1); after the
## third tank it is the REAL one.
func _knop_aan() -> bool:
	return _wacht_start or (fase() == "vraag" and not _getoet)

func mag_tikken() -> bool:
	if not actief or S.is_empty() or Ui.dutje.slaapt():
		return false
	if _wacht_start:
		return true
	return fase() == "vraag" and _knop_aan() and _kaart != null and not bool(_kaart.pauze)

func _op_tik(id: String, _waarde) -> void:
	if id != KNOP or not mag_tikken():
		return
	if not Reken.laat_door("spel", ctx.id + ":" + KNOP, bord(), true):
		return
	if _wacht_start:
		_gedrukt = true
		return
	_getoet = true
	ctx.snd.gewicht()
	ctx.snd.plof()
	_b().speel("toet")
	teken()

# ------------------------------------------------------------------ de film

func mis(_waarde) -> void:
	var b := _b()
	if b != null:
		b.speel("mis")

func feest(i: int) -> void:
	var b := _b()
	if b == null:
		await na(0.6)
		return
	# the panel lights, the pump runs, the tank fills
	b.speel("vul")
	ctx.snd.sleutel()
	if not await na(0.45):
		return
	ctx.snd.bubbel()
	if not await na(0.85):
		return
	ctx.snd.plop(2 + 3 * i)
	if not await na(0.45):
		return
	b.speel("")
	if i + 1 < (B["vragen"] as Array).size():
		return
	await _lanceer()

func _lanceer() -> void:
	# the card goes: from here the picture has the whole frame
	if _kaart != null:
		_kaart.weg()
	_kaart = null
	_kaart_van = ""
	_groot = true
	_gedrukt = false
	_wacht_start = true
	teken()
	_b().speel("klaar")
	var wacht := START_S
	var klaar_gezet := 0
	while wacht > 0.0 and not _gedrukt:
		if not await na(0.1):
			return
		wacht -= 0.1
		if _b().bak_vooruit(klaar_gezet):
			klaar_gezet += 1
	_wacht_start = false
	ctx.snd.gewicht()
	teken()
	_b().speel("tel")
	for k in 3:
		ctx.snd.plop(k * 4)
		if not await na(TEL_S):
			return
	_b().speel("vlucht")
	ctx.snd.plof()
	ctx.snd.lift(true)
	for k in 6:
		ctx.snd.kar()
		if not await na(0.24):
			return
	ctx.snd.zwiep()
	if not await na(1.1):
		return
	ctx.snd.sterval()
	if not await na(AftellenBord.VLUCHT_S - 6 * 0.24 - 1.1):
		return
	_b().speel("ruimte")
	ctx.snd.tover()
	if not await na(AftellenBord.RUIMTE_S):
		return
	_groot = false

## The launch runs over the panel, down to the game bar: the longest way up there is.
func bord_vrij() -> Rect2:
	if not _groot:
		return super()
	return Rect2(Vector2.ZERO, World.speel_rect().size)

func _meld() -> void:
	super()
	if not OS.has_feature("web"):
		return
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	if not actief or S.is_empty() or bord() == null:
		return
	for d in bord().doelen():
		var r: Rect2 = d["vak"]
		print("[probe] knop ", ctx.id, "_", d["id"], "=", Rect2(r.position + bord().get_global_rect().position, r.size))
