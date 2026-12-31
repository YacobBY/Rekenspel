extends BordSpel
## De koffertoren 🧳 — Kelder (2026-12-31; design `docs/ontwerp/tien-kamers.md`, spec
## `.fanout/specs/godot/games-i-koffertoren.md`).
##
## The goods lift only goes up when it is exactly full.  The child taps suitcases on
## the belt; each is as tall as its number and hops on the stack.  Full = the lift goes
## up; over the line or nothing fits any more = everything slides back and the same
## question stays.  Two lifts a turn: the first one leaves without the animal, a higher
## one comes down with another belt, and that one takes him along to the lobby.  The sums: `beurt.gd`, the picture and its films: `bord.gd`.

const Beurt := preload("res://games/koffertoren/beurt.gd")

var _mis_soort := ""         ## what the lift made of the last wrong stack
var _mis_stapel: Array = []
var _stap_reken := true      ## was the last step a suitcase in (maths) or out (play)

func spel_def() -> Dictionary:
	return {"id": "koffertoren", "naam": "De koffertoren", "kamer": "kelder", "obj": "kelder_lift",
		"icoon": "🧳", "label": "Koffertoren", "taak": "Stapel de koffers in de lift", "hoog": 46}

func maak_beurt(n: int, band: int, dag: int, nr: int) -> Dictionary:
	return Beurt.maak(n, band, dag, nr)

func maak_bord() -> BordVlak:
	return KoffertorenBord.new()

func gast_plek() -> Vector2:
	return Vector2(60, 40)

func slotzin() -> String:
	return "Beide liften precies vol!"

## The lift of this question.
func lift() -> Dictionary:
	var l: Array = B.get("liften", [])
	return l[clampi(stap(), 0, l.size() - 1)] if not l.is_empty() else {}

## The suitcases the child put in, in the order they went in.
func _erin() -> Array:
	var uit: Array = []
	for i in eigen().get("erin", []):
		if int(i) >= 0 and int(i) < (lift()["bak"] as Array).size() and not uit.has(int(i)):
			uit.append(int(i))
	return uit

func bord_params() -> Dictionary:
	var erin := _erin()
	var l := lift()
	# the ride and the end show the full lift; the ride's own order is the child's
	if fase() != "vraag" and Beurt.stand(l, erin) != "raak":
		erin = _vol if Beurt.stand(l, _vol) == "raak" else (l["past"] as Array)
	return {"nr": stap(), "maat": _maat(), "lijn": int(l["lijn"]), "vast": int(l["vast"]), "bak": l["bak"], "erin": erin,
		"fase": fase(), "gast": gast_id(), "zaad": int(S["dag"]) + int(S["nr"]), "rust": Ui.rust_modus()}

var _vol: Array = []

## The highest lift and the tallest suitcase of the turn: both lifts are drawn on that
## one scale, so the second one IS higher.
func _maat() -> Vector2:
	var m := Vector2.ZERO
	for l in B["liften"]:
		m = m.max(Vector2(float(l["lijn"]), float((l["bak"] as Array).max())))
	return m

func op_keus(id: String, waarde):
	var i := int(waarde)
	var erin := _erin()
	_stap_reken = not id.begins_with("terug")
	if not _stap_reken:
		erin.erase(i)
		ctx.snd.terug()
		bewaar_eigen({"erin": erin})
		return null
	if erin.has(i):
		return null
	erin.append(i)
	ctx.snd.plop(erin.size())
	_land()
	match Beurt.stand(lift(), erin):
		"verder":
			bewaar_eigen({"erin": erin})
			return null
		"raak":
			_vol = erin
			S["eigen"] = {"erin": erin}
		var soort:
			_mis_soort = soort
			_mis_stapel = erin
			S["eigen"] = {}
	return Beurt.sleutel(erin)

func stap_is_reken() -> bool:
	return _stap_reken

func _land() -> void:
	if await na(KoffertorenBord.HOP * 0.9):
		ctx.snd.plof()

## The wrong stack comes down again; `bord.gd` plays it, without a number.
func mis(_waarde) -> void:
	var b := bord() as KoffertorenBord
	if b != null:
		b.film_mis(_mis_soort, _mis_stapel)
	_klap(_mis_soort)

func _klap(soort: String) -> void:
	if not await na(KoffertorenBord.HOP):
		return
	if soort == "hoog":
		ctx.snd.gewicht()
	else:
		ctx.snd.deur()
	if await na(KoffertorenBord.MIS_T - KoffertorenBord.HOP):
		ctx.snd.zwiep()

## Full: the gate shuts and up it goes.  The first one leaves alone, the animal waves
## after it.  On the second one he jumps on the roof, and in the lobby the tower moves
## to the trolley.
func feest(i: int) -> void:
	var b := bord() as KoffertorenBord
	if b == null:
		await na(0.3)
		return
	if i + 1 < (B["vragen"] as Array).size():
		await _eerste(b)
		_vol = []
		return
	if Ui.rust_modus():
		# no ride: the gate is shut and the animal sits on the roof, and then they are upstairs
		b.film_rit(KoffertorenBord.RIT_WEG)
		ctx.snd.lift(true)
		if not await na(0.6):
			return
		b.film_rit(KoffertorenBord.RIT)
		await na(0.6)
		return
	b.film_rit()
	ctx.snd.deur()
	if not await na(0.25):
		return
	ctx.snd.hup()
	if not await na(KoffertorenBord.RIT_WEG - 0.25):
		return
	ctx.snd.lift(true)
	if not await na(KoffertorenBord.RIT_OP - KoffertorenBord.RIT_WEG):
		return
	ctx.snd.ding()
	if not await na(KoffertorenBord.RIT_UIT - KoffertorenBord.RIT_OP):
		return
	var n: int = (lift()["past"] as Array).size() + int(int(lift()["vast"]) > 0)
	for k in n:
		ctx.snd.plop(k)
		if not await na(KoffertorenBord.RIT_STAP):
			return
	ctx.snd.hup()
	if not await na(0.5):
		return
	ctx.snd.plof()
	ctx.snd.dier_blij(gast_id())
	await na(maxf(0.1, KoffertorenBord.RIT - KoffertorenBord.RIT_UIT - KoffertorenBord.RIT_STAP * n - 0.5))

## The first lift: shut, up, gone.
func _eerste(b: KoffertorenBord) -> void:
	if Ui.rust_modus():
		b.film_weg(KoffertorenBord.WEG_VAN)
		ctx.snd.lift(true)
		await na(0.6)
		return
	b.film_weg()
	ctx.snd.deur()
	if not await na(KoffertorenBord.WEG_VAN):
		return
	ctx.snd.lift(true)
	ctx.snd.dier_blij(gast_id())
	if not await na(KoffertorenBord.WEG_OP - KoffertorenBord.WEG_VAN):
		return
	ctx.snd.ding()
	await na(KoffertorenBord.WEG_T - KoffertorenBord.WEG_OP)
