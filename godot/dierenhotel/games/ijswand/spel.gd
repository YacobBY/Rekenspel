extends BordSpel
## De ijswand 🧗 — Berghut (2026-12-31; design `docs/ontwerp/tien-kamers.md`, spec
## `.fanout/specs/godot/games-i-ijswand.md`).
##
## Only a number of the table holds your weight.  The animal hangs on a rope under a
## row of three holds; the child taps the one that is in the table on the card, he
## climbs onto it and the window goes up a row.  Four rows of that; the last hold hangs
## alone and has no number, only `9 × 8`: the child WRITES it (or says it, or taps it,
## as the hotel answers), it lights up on the hold, he climbs onto it, plants his flag
## on the summit and slides down past the five he lit: the table, in order.
##
## FOUR JUDGED TAPS IN ONE QUESTION.  The rows are one question of kind `beeld` whose
## right act is given four times, once per row:
##   * a wrong hold in ANY row is a miss like every other (`op_keus` hands the
##     number on, `juist` says no, `BordSpel._oordeel` does the rest): nothing moves
##     on, the same three stay;
##   * a right hold in row 1 … 3 is a STEP (`op_keus` returns null after judging it
##     itself): counted as maths, the row it reached goes into the save at once
##     (`eigen.rij`), so a reload hangs him where he hung;
##   * the right hold of row 4 is the answer of the question; the written number is the
##     second question, a card like every number card.
## The rekenwacht pays the rows back at that last one (`Reken.goed` gives back every
## maths tap since the last pay-back), and the dutje sees every row as a question of its
## own (`_open_rij`): three holds, so the second miss in one row — when only the right
## one is left untried — is the nap, and after it that row has two new wrong numbers
## (`eigen.wissel`).

const Beurt := preload("res://games/ijswand/beurt.gd")
const RIJEN := 5                 ## = `IjswandBeurt.RIJEN`
const KIES := 4                  ## = `IjswandBeurt.KIES`: the rows that are chosen, the last is written
const STAP_S := 0.03             ## one picture of the film
const KLIM_S := 0.85
const VAL_S := 1.1               ## shorter than `Ui.MIS_PAUZE`: the wall is whole before he may again
const VOET_X := -0.3             ## where he stands in the snow, the dog beside him
const PEGELS_MAX := 4            ## icicles that ring per turn: R1 holds whatever the child taps

var F: Dictionary = {}           ## the film's picture (`IjswandBord.film`); {} = at rest
var _bezig := false              ## a film runs: nothing can be tapped
var _toon: Array = []            ## the three numbers on the wall while a hold breaks off
var _mis_top := ""               ## what was written wrong, on the last hold while it breaks off
var _groot := false              ## the last climb: the card is gone, the picture has the whole frame
var _pegels := 0
var _open_ms := 0                ## since when he may tap; the thinking time runs from here ...
var _denk_ms := 0                ## ... is summed over the taps of the climb ...
var _denk_n := 0                 ## ... and over the rows that were climbed since this start

func spel_def() -> Dictionary:
	return {"id": "ijswand", "naam": "De ijswand", "kamer": "berghut", "obj": "berghut_ijswand",
		"icoon": "🧗", "label": "IJswand", "taak": "Klim naar de top", "hoog": 44}

func maak_beurt(n: int, band: int, dag: int, nr: int) -> Dictionary:
	return Beurt.maak(n, band, dag, nr)

func maak_bord() -> BordVlak:
	var b := IjswandBord.new()
	b.ijspegel.connect(_op_ijspegel)
	return b

func gast_plek() -> Vector2:
	return Vector2(58, 50)

func slotzin() -> String:
	return "De vlag staat op de top!"

# ------------------------------------------------------------------ de stand

## The row in reach, 0 … 4.
func rij() -> int:
	return RIJEN - 1 if stap() > 0 else clampi(int(eigen().get("rij", 0)), 0, KIES - 1)

## The three numbers of that row; none at the last hold, which is written.
func getallen() -> Array:
	return [] if stap() > 0 else Beurt.greep_getallen(B, rij(), int(eigen().get("wissel", 0)))

## A climb that is on its way goes on, whatever day it is (`BordSpel._hervat` only
## knows whole questions).
func _hervat(dag: int, n: int, band: int) -> bool:
	return super(dag, n, band) or (fase() == "vraag" and rij() > 0)

func bord_params() -> Dictionary:
	if S.is_empty():
		return {}
	var af := fase() != "vraag"
	var gehaald: Array = []
	for i in rij() + (1 if af else 0):
		gehaald.append([int(B["rijen"][i]["kol"]), int(B["rijen"][i]["goed"])])
	var film := F if not F.is_empty() else _rust(af)
	film["bezig"] = _bezig
	return {"t": int(B["t"]), "fase": fase(), "gast": gast_id(), "rij": rij(),
		"getallen": [] if af else (_toon if not _toon.is_empty() else getallen()),
		"som": str(B["rijen"][RIJEN - 1]["som"]) if stap() > 0 and not af else "", "mis": _mis_top,
		"gehaald": gehaald, "film": film}

## Where he hangs when nothing moves: on the hold of the row before, or in the snow.
func _rust(af := false) -> Dictionary:
	var i := rij()
	return {"cam": float(i), "x": _kol_x(i - 1), "h": float(i - 1), "pose": "rust",
		"spiegel": _kol_x(i - 1) > 0.5, "licht": i + 1 if af else i,
		"slaapt": Ui.dutje.slaapt() and not af}

func _kol_x(i: int) -> float:
	return VOET_X if i < 0 else float(int(B["rijen"][i]["kol"]) - 1)

func mag_tikken() -> bool:
	return super() and not _bezig

## At the end the picture is as high as it was in the rows, over one sentence.
func _in_beeld() -> bool:
	return super() or (stap() > 0 and fase() == "af")

## The way to the summit and down again has the whole frame, over the empty panel.
func bord_vrij() -> Rect2:
	return Rect2(Vector2.ZERO, World.speel_rect().size) if _groot else super()

func stop() -> void:
	F = {}
	_toon = []
	_mis_top = ""
	_groot = false
	_bezig = false
	super()

func _begin() -> void:
	F = {}
	_toon = []
	_mis_top = ""
	_groot = false
	_bezig = false
	_pegels = 0
	_denk_ms = 0
	_denk_n = 0
	if fase() == "vraag" and Ui.dutje.slaapt():
		_wacht_dutje()
	super()

func _kaart_neer() -> void:
	super()
	_open_rij()

## A new row is a new question for the dutje: its own misses, its own clock.
func _open_rij() -> void:
	_open_ms = Time.get_ticks_msec()
	if _kaart != null and fase() == "vraag" and stap() == 0:
		_kaart.set_meta(Ui.MISSERS_META, 0)
		_kaart.set_meta(Ui.KEUZES_META, 3)
		_kaart.set_meta(Ui.OPEN_META, Ui.dutje.nu())

func teken() -> void:
	super()
	if actief and OS.has_feature("web") and not S.is_empty() and fase() == "vraag" and stap() == 0 and not _bezig:
		print("[probe] ijswand rij=%d/%d tafel=%d getallen=%s greep=%d" % [rij() + 1, RIJEN, int(B["t"]),
			str(getallen()), int(B["rijen"][rij()]["kol"])])

# ------------------------------------------------------------------ de tik

func op_keus(id: String, waarde):
	_denk_ms += Time.get_ticks_msec() - _open_ms
	if Beurt.in_tafel(int(B["t"]), waarde):
		_denk_n += 1
	if not Beurt.in_tafel(int(B["t"]), waarde) or rij() + 1 >= KIES:
		_bij = int(id.trim_prefix("greep"))
		return waarde
	_raak()
	return null

var _bij := 0                    ## the hold of the last judged tap

## A right hold that is not the last: it holds, he climbs, the next row is free.
func _raak() -> void:
	var i := rij()
	F = _rust()
	F["licht"] = i + 1
	_bezig = true
	S["eigen"] = {"rij": i + 1}
	_bewaar()
	ctx.snd.ja()
	Ui.dutje.goed()                 # a right answer: he is a little less tired of guessing
	if World.dier(gast_id()) != null:
		World.juich(gast_id())
	if not await _klim(i, KLIM_S):
		return
	F = {}
	_bezig = false
	_open_rij()
	teken()

func _oordeel(waarde, strook: bool) -> void:
	if strook and actief and not S.is_empty() and fase() == "vraag":
		_denk_ms += Time.get_ticks_msec() - _open_ms
		_denk_n += 1 if is_juist(vraag(), waarde) else 0
	super(waarde, strook)
	if not actief or S.is_empty() or fase() != "vraag" or not Ui.dutje.slaapt():
		return
	if stap() > 0:
		_wacht_dutje()               # the written one: the card gets its new numbers from `Ui`
	else:
		# the miss that put him to sleep: this row wakes up with two new wrong numbers
		_toon = getallen()
		var e := eigen().duplicate()
		e["wissel"] = int(e.get("wissel", 0)) + 1
		bewaar_eigen(e)
		_wacht_dutje()

func _wacht_dutje() -> void:
	while Ui.dutje.slaapt() or _bezig:
		if not await na(0.2):
			return
		if not _bezig and S.size() > 0:
			_beeld()
	_toon = []
	_open_ms = Time.get_ticks_msec()
	teken()

## The wrong hold breaks off under him: he swings back on the rope to where he hung,
## and the hold freezes on again.  Nothing about the right one.  On the last hold stands
## for that moment what the child wrote.
func mis(waarde) -> void:
	if stap() > 0:
		_mis_top = str(waarde)
		_val(1)
		return
	if _toon.is_empty():
		_toon = getallen()
	_val(_bij)

func _val(k: int) -> void:
	_bezig = true
	F = _rust()
	F["slaapt"] = false
	var van := F.duplicate()
	var x0: float = van["x"]
	var naar := float(k) - 1.0
	var uitwijk := (naar - x0) * 0.72 if absf(naar - x0) > 0.1 else 0.0
	ctx.snd.hup()
	if Ui.rust_modus():
		F["barst"] = [k, 0.3]
		F["pose"] = "sip"
		_beeld()
		if not await na(0.7):
			return
	else:
		var geluid := [false, false]
		if not await _film(VAL_S, func(f: float) -> void:
				if f < 0.2:
					var e := smoothstep(0.0, 1.0, f / 0.2)
					F["x"] = x0 + uitwijk * e
					F["h"] = float(van["h"]) + 0.42 * e
					F["pose"] = "loopA"
					F["spiegel"] = naar < x0 - 0.1
				else:
					var g := (f - 0.2) / 0.8
					F["barst"] = [k, g]
					# he drops on the rope and swings out
					F["h"] = float(van["h"]) + 0.42 * pow(maxf(0.0, 1.0 - g * 5.0), 2.0)
					var slinger := cos(g * 15.0) * pow(1.0 - g, 1.5)
					var uit := x0 + (uitwijk if uitwijk != 0.0 else 0.3) * slinger
					# past an outer hold he only goes a little: he stays in the picture
					F["x"] = clampf(uit, -1.0, 1.0) + (uit - clampf(uit, -1.0, 1.0)) * 0.22
					F["hoek"] = -0.55 * signf(uitwijk if uitwijk != 0.0 else 1.0) * slinger
					F["til"] = 0.16 * minf(1.0, (1.0 - g) * 3.0)
					F["pose"] = "sip"
					if not geluid[0]:
						geluid[0] = true
						ctx.snd.klik()
					if g > 0.3 and not geluid[1]:
						geluid[1] = true
						ctx.snd.plof()):
			return
	F = {}
	_bezig = false
	_mis_top = ""
	_open_ms = Time.get_ticks_msec()
	if not Ui.dutje.slaapt():
		_toon = []
	teken()

## An icicle rings (free play, and never more of it than the climb is maths).
func _op_ijspegel(i: int) -> void:
	if not actief or S.is_empty() or _pegels >= PEGELS_MAX or Ui.dutje.slaapt():
		return
	if not Reken.laat_door("spel", "ijswand:ijspegel", bord(), true):
		return
	_pegels += 1
	ctx.snd.plop(3 + i)
	(bord() as IjswandBord).ting(i)

# ------------------------------------------------------------------ de film

## Show the film's picture, and nothing else (`teken()` also reports to the tools).
func _beeld() -> void:
	var b := bord()
	if b != null and not S.is_empty():
		b.zet(bord_params())

## Run `fn(f)` from 0 to 1 in `duur` seconds; false when the game was stopped.
func _film(duur: float, fn: Callable) -> bool:
	var t0 := Time.get_ticks_msec()
	while true:
		var f := clampf(float(Time.get_ticks_msec() - t0) / (duur * 1000.0), 0.0, 1.0)
		fn.call(f)
		_beeld()
		if f >= 1.0:
			break
		if not await na(STAP_S) or S.is_empty():
			return false
	return actief and not S.is_empty()

## From the hold under row `i` onto its lit one, three pulls, the window with him.
func _klim(i: int, duur: float, cam_naar := NAN) -> bool:
	var x0 := _kol_x(i - 1)
	var x1 := _kol_x(i)
	var tot := float(i) + 1.0 if is_nan(cam_naar) else cam_naar
	if Ui.rust_modus():
		F.merge({"x": x1, "h": float(i), "cam": tot}, true)
		_beeld()
		return await na(0.05) and not S.is_empty()
	var getrokken := [-1]
	return await _film(duur, func(f: float) -> void:
			var trek := mini(2, int(f * 3.0))
			var e := (float(trek) + smoothstep(0.0, 0.8, f * 3.0 - float(trek))) / 3.0
			F["x"] = lerpf(x0, x1, e)
			F["h"] = lerpf(float(i) - 1.0, float(i), e) + 0.10 * sin(minf(1.0, f) * PI)
			F["cam"] = lerpf(float(i), tot, smoothstep(0.12, 1.0, f))
			F["pose"] = "rust" if f >= 1.0 else ("loopA" if trek % 2 == 0 else "loopB")
			var kant := -1.0 if x1 < x0 - 0.1 else 1.0
			F["spiegel"] = kant < 0.0
			F["hoek"] = -0.42 * kant * sin(f * PI)
			F["gloed"] = [i, 1.0 - f]
			if trek != int(getrokken[0]):
				getrokken[0] = trek
				ctx.snd.krijt()
			if f >= 1.0:
				ctx.snd.plop(i))

## Row 4 holds: up onto it, under the hold without a number.  And the last one: up onto
## the summit, his own flag, and down the rope past the five lit numbers into the snow;
## then the window steps back and the table lights up in order, from the foot to the top.
func feest(i: int) -> void:
	if i == 0:
		_bezig = true
		F = _rust(true)
		await _klim(KIES - 1, KLIM_S)
		F = {}
		_bezig = false
		return
	await _boven(i)
	_groot = false
	# what counts for the band is the time to think per row, not the films
	_t0 = Time.get_ticks_msec() - (int(float(_denk_ms) / float(_denk_n)) if _denk_n > 0 else 20000)

func _boven(_i: int) -> void:
	_bezig = true
	F = _rust()
	F["licht"] = RIJEN
	F["pose"] = "blijA"
	# the ticked card with the sum goes, and the picture takes its room
	if _kaart != null:
		_kaart.weg()
		_kaart = null
		_kaart_van = ""
	_groot = true
	teken()
	if Ui.rust_modus():
		F.merge({"x": 0.0, "h": 5.0, "cam": 5.0, "vlag": 1.0}, true)
		_beeld()
		ctx.snd.tover()
		if not await na(0.7) or S.is_empty():
			return
		F.merge({"h": -1.0, "cam": 0.0, "zoom": 1.0, "poef": 1.0, "x": VOET_X}, true)
		_beeld()
		await na(0.4)
		return
	if not await _klim(RIJEN - 1, 0.55, 4.45):
		return
	var x0: float = F["x"]
	if not await _film(0.5, func(f: float) -> void:
			var e := smoothstep(0.0, 1.0, f)
			F["x"] = lerpf(x0, 0.0, e)
			F["h"] = lerpf(4.0, 5.0, e) + 0.22 * sin(f * PI)
			F["cam"] = lerpf(4.45, 5.0, e)
			F["pose"] = "loopB"
			F["hoek"] = 0.0):
		return
	ctx.snd.tover()
	if not await _film(0.65, func(f: float) -> void:
			F["vlag"] = f
			F["til"] = 0.22 * absf(sin(f * PI * 2.0))
			F["pose"] = "blijB" if sin(f * PI * 4.0) > 0.0 else "blijA"):
		return
	# down: always beside the lit number he passes, never over it
	ctx.snd.zwiep()
	var langs := [_langs(0), _langs(1), _langs(2), _langs(3), _langs(4)]
	var laatst := [5]
	if not await _film(1.4, func(f: float) -> void:
			var h := lerpf(5.0, -1.0, f * (0.45 + 0.55 * f))
			F["h"] = h
			F["cam"] = clampf(h + 0.62, 0.0, 5.0)
			var onder := clampi(int(floor(h)), -1, 4)
			var a: float = VOET_X if onder < 0 else float(langs[onder])
			var b: float = 0.0 if onder >= 4 else float(langs[onder + 1])
			F["x"] = lerpf(a, b, smoothstep(0.0, 1.0, h - floorf(h)))
			F["hoek"] = 0.16 * sin(f * 19.0)
			F["til"] = 0.12
			F["pose"] = "blijB" if int(f * 14.0) % 2 == 0 else "blijA"
			F["spiegel"] = sin(f * 19.0) < 0.0
			var dicht := int(ceil(h - 0.25))
			if dicht < int(laatst[0]) and dicht >= 0:
				laatst[0] = dicht
				ctx.snd.plop(dicht)
			F["gloed"] = [int(laatst[0]), clampf(1.0 - absf(h - float(laatst[0])) * 0.8, 0.0, 1.0)]):
		return
	F["til"] = 0.0
	F["hoek"] = 0.0
	F["gloed"] = []
	ctx.snd.plof()
	if not await _film(0.45, func(f: float) -> void:
			F["poef"] = maxf(0.02, f)
			F["zak"] = 1.6 - 0.6 * f
			F["pose"] = "knipper" if f < 0.6 else "blijA"):
		return
	if not await _film(0.5, func(f: float) -> void: F["zoom"] = f):
		return
	# the table of t, in order
	laatst[0] = -1
	if not await _film(0.9, func(f: float) -> void:
			var k := mini(RIJEN - 1, int(f * float(RIJEN)))
			F["gloed"] = [k, 1.0 - fposmod(f * float(RIJEN), 1.0) if f < 1.0 else 0.0]
			F["pose"] = "blijA" if k % 2 == 0 else "blijB"
			if k != int(laatst[0]):
				laatst[0] = k
				ctx.snd.plop(k)):
		return
	F["pose"] = "blijA"
	_beeld()

## The free column beside lit hold `i`, on the way down.
func _langs(i: int) -> float:
	var x := _kol_x(i)
	return -0.35 * x if x != 0.0 else (0.95 if i % 2 == 0 else -0.95)
