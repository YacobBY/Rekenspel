extends BordSpel
## Het peilglas 💧 — Aquarium (2026-12-31; design `docs/ontwerp/tien-kamers.md`, spec
## `.fanout/specs/godot/games-i-peilglas.md`).
##
## One tall glass with marks in equal parts.  The child slides the water up to a
## fraction, says how many litres that is, and fills a second glass (other marks)
## to a number of litres.  Right: the impatient fish jump from their bucket into
## the glass, and at the very end the tap coughs up a turtle.  Wrong: the water
## runs away again — never a word about which mark it should have been.

const Beurt := preload("res://games/peilglas/beurt.gd")
const BEELD_S := 0.04          ## s between two pictures of a film

var _film: Dictionary = {}

func spel_def() -> Dictionary:
	return {"id": "peilglas", "naam": "Het peilglas", "kamer": "aquarium", "obj": "aquarium_peilglas",
		"icoon": "💧", "label": "Peilglas", "taak": "Vul het glas voor de vissen", "hoog": 40}

func maak_beurt(n: int, band: int, dag: int, nr: int) -> Dictionary:
	return Beurt.maak(n, band, dag, nr)

func maak_bord() -> BordVlak:
	return PeilglasBord.new()

func gast_plek() -> Vector2:
	return Vector2(64, 56)

func slotzin() -> String:
	return "Wat een blije vissen!"

## Only what the child may see: the sign, the marks, what a full glass holds —
## and the water only where an answer already put it.
func bord_params() -> Dictionary:
	if B.is_empty():
		return {}
	var s := stap()
	var klaar := fase() != "vraag"
	var school: Array = B["vissen"]
	var peil := 0
	if s == 1 or (s == 0 and klaar):
		peil = int(B["vragen"][0]["goed"])
	elif s == 2 and klaar:
		peil = int(B["vragen"][2]["goed"])
	var uit := {"stap": s, "fase": fase(), "gast": gast_id(), "m": int(B["m1"] if s < 2 else B["m2"]),
		"peil": peil, "film": _film, "vis_in": [], "vis_uit": [], "label": ""}
	if s < 2:
		uit["t"] = int(B["t"])
		uit["d"] = int(B["d"])
	else:
		uit["liter"] = int(B["doel"])
	if s > 0:
		uit["vol"] = int(B["vol"])
	match s:
		0:
			uit["vis_uit"] = school[0]
		1:
			uit["vis_in"] = school[0]
			uit["vis_uit"] = school[1]
			uit["label"] = "%d liter" % int(B["vragen"][1]["goed"]) if klaar else "? liter"
			if klaar:
				uit["m_na"] = int(B["m2"])
		2:
			uit["vis_uit"] = school[1]
			if klaar:
				uit["label"] = "%d liter" % int(B["doel"])
			if fase() == "af":
				uit["vis_in"] = school[1]
				uit["vis_uit"] = []
				uit["schildpad"] = true
	return uit

## On a lying screen the card of a question in the picture floats, and `Hits` hung
## it over the glass it asks about: it gets the strip `bord_vrij` keeps free for it
## under the picture.
func _kaart_neer() -> void:
	super()
	var k := Hits.spot(_id("kaart")) if ctx != null else null
	if k != null and str(vraag().get("soort", "")) == "beeld" and fase() != "af":
		k.rechthoek = _kaart_plek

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
	return m.y + float(Hits.GAT) if m.y > 0.0 and str(vraag().get("soort", "")) == "beeld" else super()

# ------------------------------------------------------------------ de vinger

func op_schuif(_id_: String, waarde) -> void:
	ctx.snd.plop(clampi(int(waarde), 0, 8))

func op_keus(_id_: String, waarde):
	return int(waarde)

## The water the child let in runs away again, and the fish pull in their heads.
func mis(waarde) -> void:
	if str(vraag().get("soort", "")) == "beeld":
		_loopt_leeg(int(waarde))
	else:
		_sip()

## Another number than it is: the water stays, only the animal and the fish are sad.
func _sip() -> void:
	_film = {"soort": "sip"}
	_beeld()
	if await na(1.0):
		_film = {}
		_beeld()

func _loopt_leeg(k: int) -> void:
	_film = {"soort": "mis", "peil": k}
	_beeld()
	if not await na(0.45):
		return
	ctx.snd.bubbel()
	_film = {"soort": "leeg"}
	_beeld()
	if not await na(0.7):
		return
	_film = {}
	_beeld()

# ------------------------------------------------------------------ het feest

func feest(i: int) -> void:
	match i:
		0:
			if not await _springen():
				return
			await na(0.5)
		1:
			ctx.snd.tover()
			if not await _speel("rondje", 1.0):
				return
			ctx.snd.kar()
			await _speel("wissel", 0.9)
		2:
			if not await _springen():
				return
			await _schildpad()
	# (after the last question the end card shows the same picture by itself)
	if i < 2:
		_film = {}

## The three fish leap out of the bucket, one after the other, each with a salto.
func _springen() -> bool:
	if Ui.rust_modus():
		_film = {"soort": "spring", "s": 9.0}
		_beeld()
		ctx.snd.plons()
		return await na(0.4)
	var af_ := [false, false, false]
	var op := [false, false, false]
	var kijk := func(s: float) -> void:
		for j in 3:
			if not op[j] and s >= j * PeilglasBord.SPRONG_NA:
				op[j] = true
				ctx.snd.hup()
			if not af_[j] and s >= j * PeilglasBord.SPRONG_NA + PeilglasBord.SPRONG_S * 0.86:
				af_[j] = true
				ctx.snd.plons()
	return await _speel("spring", PeilglasBord.SPRONG_NA * 2.0 + PeilglasBord.SPRONG_S + 0.25, kijk)

## The tap rumbles, something far too big comes down the pipe — and out it pops.
func _schildpad() -> void:
	if Ui.rust_modus():
		_film = {"soort": "plof", "s": 9.0}
		_beeld()
		await na(0.3)
		return
	var beurten := [0.0, 0.28, 0.56]
	var kijk := func(s: float) -> void:
		if not beurten.is_empty() and s >= beurten[0]:
			beurten.pop_front()
			ctx.snd.bubbel()
			ctx.snd.gewicht()
	if not await _speel("kraan", PeilglasBord.KRAAN_S, kijk):
		return
	ctx.snd.plop(8)
	var nat := [false]
	var plons := func(s: float) -> void:
		if not nat[0] and s >= PeilglasBord.VAL_S:
			nat[0] = true
			ctx.snd.plons()
			ctx.snd.dier_blij(gast_id())
	await _speel("plof", 1.3, plons)

## One little film: the board draws it from the seconds it runs.
func _speel(soort: String, duur: float, elk := Callable()) -> bool:
	if Ui.rust_modus():
		_film = {"soort": soort, "s": 9.0}
		_beeld()
		return await na(0.3)
	var t0 := Time.get_ticks_msec()
	while true:
		var s := (Time.get_ticks_msec() - t0) / 1000.0
		if s >= duur:
			return true
		_film = {"soort": soort, "s": s}
		if elk.is_valid():
			elk.call(s)
		_beeld()
		if not await na(BEELD_S):
			return false
	return false

## The picture alone: no new place, no probe line (`teken` does those).
func _beeld() -> void:
	var b := bord()
	if b != null and actief and not S.is_empty():
		b.zet(bord_params())

func stop() -> void:
	_film = {}
	super()
