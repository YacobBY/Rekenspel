extends BordSpel
## De tonnentoren 🥁 — Circus (2026-12-31; design `docs/ontwerp/tien-kamers.md`, spec
## `.fanout/specs/godot/games-i-tonnen.md`).
##
## A tower of six drums, every drum the sum of the two under it: the picture says the
## sum (a plus between the two, `=` under the third), the card only asks.  The child
## writes a number and THAT drum comes: it falls out of the top of the tent and
## lands with a boing, or rolls into the gap under a drum that hangs on its rope.
## The third number is the top, the sum of the child's own two answers; then the
## animal of the turn climbs the drums, jumps into the net, is thrown back up and
## stands in the spotlight.
##
## R1: three maths acts, and at most TOETERS squeezes of the clown's horn.
## R2: nothing falls before its number is right; the plumbing is `BordSpel`'s.

const Beurt := preload("res://games/tonnen/beurt.gd")

## How often the horn honks in one turn: play, one less than the maths acts.
const TOETERS := 2

var _film: Dictionary = {}       ## what falls or climbs right now (`TonnenBord`)
var _mis := -100000              ## when the last miss was (ms)

func spel_def() -> Dictionary:
	return {"id": "tonnen", "naam": "De tonnentoren", "kamer": "circus", "obj": "circus_toren",
		"icoon": "🥁", "label": "Tonnentoren", "taak": "Bouw de toren van tonnen", "hoog": 44}

func maak_beurt(n: int, band: int, dag: int, nr: int) -> Dictionary:
	return Beurt.maak(n, band, dag, nr)

func maak_bord() -> BordVlak:
	var b := TonnenBord.new()
	b.getoeterd.connect(_op_toeter)
	return b

## In the middle of the ring.
func gast_plek() -> Vector2:
	return Vector2(57, 53)

func slotzin() -> String:
	return "Applaus voor de tonnentoren!"

func stop() -> void:
	_film = {}
	_mis = -100000
	super()

## Never the answer: a drum has its number only once the child knows it.
func bord_params() -> Dictionary:
	return {"fase": fase(), "stap": stap(), "gast": gast_id(), "film": _film, "mis": _mis,
		"toren": Beurt.toren(B, stap(), fase() == "af" or not _film.is_empty()),
		"samen": Beurt.samen(B, stap()) if fase() != "af" else [], "boven": Beurt.boven(B, stap()),
		"toeter": TOETERS - int(S.get("toeters", 0))}

func mis(_waarde) -> void:
	_mis = Time.get_ticks_msec()

func _op_toeter() -> void:
	if not actief or S.is_empty() or fase() != "vraag" or int(S.get("toeters", 0)) >= TOETERS \
			or Ui.dutje.slaapt():
		return
	var b := bord() as TonnenBord
	if b == null or not Reken.laat_door("spel", ctx.id + ":toeter", b, true):
		return
	S["toeters"] = int(S.get("toeters", 0)) + 1
	_bewaar()
	ctx.snd.dier_blij("gans")
	teken()
	b.toet()

## What the written number does.
func feest(i: int) -> void:
	var ton := int((B["volg"] as Array)[i])
	var naam := "klim" if ton == 5 else ("rol" if ton < 3 else "val")
	_film = {"naam": naam, "i": ton, "t0": Time.get_ticks_msec()}
	if World.rust():
		# reduced motion: the picture after it
		_film["t0"] = Time.get_ticks_msec() - 60000
		teken()
		ctx.snd.plof()
		await na(0.6)
	else:
		teken()
		await _speel(naam)
	_film = {}

## The sounds of the film, in its own time (`TonnenBord.T_…`).
func _speel(naam: String) -> void:
	var tijd := 0.0
	for s in _geluiden(naam):
		if not await na(maxf(0.01, float(s[0]) - tijd)):
			return
		tijd = float(s[0])
		if s[1] != "":
			ctx.snd.call(s[1])

func _geluiden(naam: String) -> Array:
	var b := TonnenBord
	match naam:
		"rol":
			return [[0.02, "kar"], [b.T_HUP, "hup"], [b.T_ZIT, "plof"], [b.T_ZIT + 0.62, ""]]
		"val":
			return [[0.02, "zwiep"], [b.T_VAL, "plof"], [b.T_VAL + 0.1, "hup"], [b.T_VAL + 0.78, ""]]
	return [[0.02, "zwiep"], [b.T_VAL, "plof"], [b.T_KLIM, "hup"], [b.T_KLIM + b.T_STAP, "hup"],
		[b.T_KLIM + 2.0 * b.T_STAP, "hup"], [b.T_TOP, "ster"], [b.T_DUIK, "zwiep"], [b.T_NET, "hup"],
		[b.T_LAND, "plof"], [b.T_LAND + 0.12, "tover"], [b.T_LAND + 1.0, ""]]
