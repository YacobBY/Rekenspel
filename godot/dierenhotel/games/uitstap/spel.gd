extends BordSpel
## Wie stapt uit? 🛗 — Liftkamer (2026-12-31; design `docs/ontwerp/tien-kamers.md`, spec
## `.fanout/specs/godot/games-i-uitstap.md`).
##
## Four animals in the lift, each with a key tag.  The child taps the one with the
## lowest number: the lift rides up to his floor, his tag flies to the plate over
## the door, he hops into his room.  Three times; the last one gets out by himself,
## then the empty cabin drops past the four doors: a sorted number line.
## The picture is `bord.gd`, the maths `beurt.gd`, what moves is `_film`.

const Beurt := preload("res://games/uitstap/beurt.gd")
## The bellhops who fill the lift up when the hotel has fewer than four guests.
const PICCOLOS := [{"kind": "hond", "vacht": "hond_wit"}, {"kind": "poes", "vacht": "poes_zwart"},
	{"kind": "konijn", "vacht": "konijn_grijs"}]

var _film: Dictionary = {}
var _belt := false
var _mis_nr := 0
var _vraag_vak := Rect2()
var _vraag_kader := Vector2.ZERO

func spel_def() -> Dictionary:
	return {"id": "uitstap", "naam": "Wie stapt uit?", "kamer": "liftkamer", "obj": "liftkamer_cabine",
		"icoon": "🛗", "label": "Uitstappen", "taak": "Laat de dieren uitstappen", "hoog": 30}

func maak_beurt(n: int, band: int, dag: int, nr: int) -> Dictionary:
	return Beurt.maak(n, band, dag, nr)

func maak_bord() -> BordVlak:
	var b := UitstapBord.new()
	b.film = _film
	return b

func gast_plek() -> Vector2:
	return Vector2(56, 60)

func start(c: SpelCtx) -> void:
	_film.clear()
	_belt = false
	super(c)

func stop() -> void:
	_film.clear()
	super()

func bord_params() -> Dictionary:
	var u := super()
	u["passagiers"] = passagiers()
	return u

## Who the four are: the animal of the turn, then other guests (another row every
## day), then bellhops.  `beurt.reizigers[j].wie` says which of these stands where.
func passagiers() -> Array:
	var rij: Array = [gast_id()]
	var ids := spelers()
	for i in ids.size():
		var id: String = ids[(i + int(S.get("dag", 0)) + int(S.get("nr", 0))) % ids.size()]
		if not rij.has(id) and rij.size() < 4:
			rij.append(id)
	var wie: Array = []
	for id in rij:
		var g := State.gast_van(str(id))
		if not g.is_empty():
			wie.append({"kind": str(g.get("kind", "hond")), "acc": (g.get("accessoires", []) as Array).duplicate()})
	var i := 0
	while wie.size() < 4:
		wie.append({"kind": PICCOLOS[i % 3]["kind"], "vacht": PICCOLOS[i % 3]["vacht"], "pak": "piccolo"})
		i += 1
	return (B.get("reizigers", []) as Array).map(func(q: Dictionary) -> Dictionary: return wie[int(q["wie"])])

## Two things of its own.  On a lying screen the card floats at the TOP of the
## frame, so the picture hangs under it instead of over a strip at the foot.  And
## the card grows with its tick: the picture keeps the size of the question while
## the lift rides (the tick lies over the rock then), or everything would jump at
## the very moment of the right answer.  Only the end, whose lowest floor may not
## lie behind it, takes what is left.
func bord_vrij() -> Rect2:
	var r := super()
	if not Ui.staand() and not Ui.balk_aan():
		r.position.y += _kaart_ruimte()
	var kader := World.speel_rect().size
	if fase() == "vraag":
		_vraag_vak = r
		_vraag_kader = kader
	elif fase() == "feest" and stap() < 2 and _vraag_kader == kader:
		return _vraag_vak
	return r

# ------------------------------------------------------- de vinger in het plaatje

func op_keus(id: String, waarde):
	_belt = id == "bel"
	if _belt:
		_ding()
		return null
	return waarde

## The bell is only for fun.
func stap_is_reken() -> bool:
	return not _belt

func _ding() -> void:
	ctx.snd.ding()
	if not Ui.rust_modus():
		_beweeg(0.7, func(t: float) -> void: _film["bel"] = t if t < 1.0 else 0.0)

## The wrong one jumps for the way out, bumps his head on the roof and is sad.  The
## lift does not move and nothing says who it should have been.
func mis(waarde) -> void:
	for j in (B["reizigers"] as Array).size():
		if gelijk_antwoord(B["reizigers"][j]["w"], waarde):
			_bots(j)

func _bots(j: int) -> void:
	_mis_nr += 1
	var nr := _mis_nr
	ctx.snd.au()
	if await _beweeg(1.0, func(t: float) -> void:
			if nr == _mis_nr:
				_film["mis"] = {"j": j, "t": t}):
		if nr == _mis_nr:
			_film.erase("mis")
			_verf()

# --------------------------------------------------------------------- de film

func _verf() -> void:
	var b := bord()
	if b != null:
		b.queue_redraw()

## `fn(t)` from 0 to 1 in `s` seconds, the picture drawn at every step; with
## reduced motion only its end.  False when the game stopped meanwhile.
func _beweeg(s: float, fn: Callable) -> bool:
	if Ui.rust_modus():
		fn.call(1.0)
		_verf()
		return await na(minf(s, 0.12))
	var t0 := Time.get_ticks_msec()
	while true:
		var t := clampf(float(Time.get_ticks_msec() - t0) / (s * 1000.0), 0.0, 1.0)
		fn.call(t)
		_verf()
		if t >= 1.0:
			return true
		if not await na(0.016):
			return false
	return false

func feest(i: int) -> void:
	_mis_nr += 1
	_film.clear()
	if not await _rit(i):
		return
	if i < 2:
		# on to the next one: the landing with the waving animal sinks under the lift
		if await _door(i):
			# at rest under the next landing, as `bord.gd` draws it by itself
			_film.clear()
			_film["rit"] = float(i + 1)
			_film["klaar"] = i + 1
		return
	if not await _door(2):
		return
	if not await _rit(3):
		return
	await _heel_het_hotel()

static func _zacht(t: float) -> float:
	return smoothstep(0.0, 1.0, t)

## Up to landing `k`: the doors, the tag to the plate, out he hops.
func _rit(k: int) -> bool:
	_film["k"] = k
	_film["klaar"] = k
	_film["opzij"] = 0.0
	_film["open"] = 0.0
	_film["vlieg"] = 0.0
	_film["uit"] = 0.0
	_film.erase("juich")
	ctx.snd.lift(true)
	if not await _beweeg(1.0 if k < 3 else 0.8, func(t: float) -> void:
			_film["rit"] = float(k) + 0.5 * _zacht(t)
			_film["tegen"] = t
			_film["opzij"] = _zacht(clampf((t - 0.45) / 0.55, 0.0, 1.0))):
		return false
	_film.erase("tegen")
	ctx.snd.sleutel()
	if not await _beweeg(0.4, func(t: float) -> void:
			_film["vlieg"] = t
			_film["open"] = _zacht(clampf((t - 0.3) / 0.7, 0.0, 1.0))):
		return false
	ctx.snd.hup()
	if not await _beweeg(0.42, func(t: float) -> void: _film["uit"] = t):
		return false
	_film["klaar"] = k + 1
	_geluid(k)
	# the last two follow each other without a question between them: shorter
	return await _beweeg(0.7 if k < 2 else 0.45, func(t: float) -> void: _film["juich"] = t)

## What the room behind the door sounds like.
func _geluid(k: int) -> void:
	match str((B["decors"] as Array)[k]):
		"bad": ctx.snd.plons()
		"ballen": ctx.snd.plof()
		"taart": ctx.snd.knabbel()
		"bed": ctx.snd.bubbel()
		"oerwoud": ctx.snd.vogel()
		_: ctx.snd.tover()

func _door(k: int) -> bool:
	_film["k"] = -1
	return await _beweeg(0.75 if k < 2 else 0.5, func(t: float) -> void:
		_film["rit"] = float(k) + 0.5 + 0.5 * _zacht(t)
		_film["opzij"] = 1.0 - _zacht(clampf(t / 0.6, 0.0, 1.0)))

## The end: the four floors at once, the empty cabin falls down past them, bounces,
## and the mechanic looks out of its hatch.
func _heel_het_hotel() -> void:
	_film["k"] = -1
	_film["luik"] = 0.0
	_film["val"] = 0.0
	if not await _beweeg(0.55, func(t: float) -> void:
			_film["overzicht"] = _zacht(t)
			_film["opzij"] = 1.0 - _zacht(t)):
		return
	ctx.snd.lift(false)
	if not await _beweeg(1.15, func(t: float) -> void: _film["val"] = t):
		return
	ctx.snd.ding()
	if not await _beweeg(0.25, func(t: float) -> void: _film["luik"] = t):
		return
	for q in 4:
		ctx.snd.plop(q)
		var van := 0.25 * float(q)
		if not await _beweeg(0.16, func(t: float) -> void: _film["golf"] = van + 0.25 * t):
			return
	_film.erase("golf")
	_verf()

func slotzin() -> String:
	return "Iedereen is thuis!"
