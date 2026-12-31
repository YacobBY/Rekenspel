extends BordSpel
## Het mozaïek 🟦 — Badhuis (2026-12-31; design `docs/ontwerp/tien-kamers.md`, spec
## `.fanout/specs/godot/games-i-mozaiek.md`).
##
## A crate with T tiles (or, in groep 5, with ten times as many stones: ten in a tile)
## and a wall of 5 × 7 places.  The child pulls a frame from
## the shell in the corner to the place that makes the rectangle of exactly T
## tiles (`MozaiekBord`), twice a turn.  Right: the tiles fly out of the crate, row
## by row, the count climbs beside them, they turn round, and what was laid is an
## animal — alive, and it squirts the tiler wet.

const Beurt := preload("res://games/mozaiek/beurt.gd")

const RIJ_S := 0.27          ## one row of tiles
const KEER_S := 1.15         ## they turn round and the animal is there
const STRAAL_S := 1.75       ## the water, and what the animal thinks of it
const WEG_S := 0.6           ## on to the next wall

## The frame in the child's hand, "4x7", or "".
var _kader := ""
## The wrong frame while it is still on the wall.
var _mis := ""
var _mis_nr := 0
var _film := {}
var _piep := -9.0            ## when the duck was tapped (the board's clock)

func spel_def() -> Dictionary:
	return {"id": "mozaiek", "naam": "Het mozaïek", "kamer": "badhuis", "obj": "badhuis_mozaiek",
		"icoon": "🟦", "label": "Mozaïek", "taak": "Leg een mozaïek op de muur", "hoog": 30}

func maak_beurt(n: int, band: int, dag: int, nr: int) -> Dictionary:
	return Beurt.maak(n, band, dag, nr)

func maak_bord() -> BordVlak:
	return MozaiekBord.new()

func gast_plek() -> Vector2:
	return Vector2(74, 30)

## Only what the child may know: the crate's number and its own frame.
func bord_params() -> Dictionary:
	return {"stap": stap(), "fase": fase(), "gast": gast_id(), "op": str(vraag().get("op", "")), "per": int(vraag().get("per", 1)),
		"kader": _kader, "mis": _mis, "film": _film, "piep": _piep, "muren": S.get("muren", [])}

## A right answer clears the card's own tick at once: the box would make the card
## taller and the picture jump at the very moment it comes alive.
func _vier() -> void:
	if _kaart != null:
		_kaart.zet("")
	await super()

func start(c: SpelCtx) -> void:
	_kader = ""
	_mis = ""
	_film = {}
	_piep = -9.0
	super(c)

## On a lying screen the card of the question floats over the top of the frame:
## there the picture starts under it (the sum on the beam stays free), and the room
## the base keeps at the foot for a card is the picture's.
func bord_vrij() -> Rect2:
	var r := super()
	if Ui.staand() or Ui.balk_aan():
		return r
	var k := Hits.spot(_id("kaart"))
	if k == null or not is_instance_valid(k.knoop):
		return r
	var kr := Rect2(k.knoop.position, k.knoop.size)
	var kader := World.speel_rect().size
	if kr.size.y <= 0.0 or kr.get_center().y > kader.y * 0.4:
		return r
	r.position.y = kr.end.y + float(Hits.GAT)
	r.size.y = kader.y - float(Hits.RAND) - r.position.y
	return r

# ------------------------------------------------------------------ de vinger

## The frame runs along; nothing is judged and nothing is said yet.
func op_schuif(_id_: String, waarde) -> void:
	_kader = "" if str(waarde) == "weg" else str(waarde)
	if _kader != "":
		ctx.snd.tik()
	var b := bord()
	if b != null:
		b.zet(bord_params())

## Let go beside the wall, or at the shell itself (a tap on the knob, just to see) =
## nothing happened: the frame springs back.
func _op_geschoven(id: String, waarde, klaar: bool) -> void:
	if klaar and (str(waarde) == "weg" or Beurt.te_klein(str(waarde))):
		_kader = ""
		teken()
		return
	super(id, waarde, klaar)

func op_keus(_id_: String, waarde):
	_kader = str(waarde)
	return waarde

## The duck is play, once a TURN (R1: two walls are two maths acts, so there is room
## for one); kept in the save, or ⬅ and back would make it squeak again.
func _op_tik(id: String, waarde) -> void:
	if id != "eend":
		super(id, waarde)
		return
	if not mag_tikken() or int(S.get("piep", 0)) > 0:
		return
	if not Reken.laat_door("spel", ctx.id + ":eend", bord(), true):
		return
	S["piep"] = 1
	_bewaar()
	_piep = (bord() as MozaiekBord)._tijd
	ctx.snd.vogel()
	ctx.snd.bubbel()
	teken()

## The wrong frame goes pale, shakes, and is gone when the question is open again.
func mis(waarde) -> void:
	_mis = str(waarde)
	_kader = ""
	_mis_nr += 1
	_mis_af(_mis_nr)

func _mis_af(nr: int) -> void:
	if not await na(Ui.MIS_PAUZE - 0.1):
		return
	if nr == _mis_nr:
		_mis = ""
		teken()

# ------------------------------------------------------------------ het feest

func feest(i: int) -> void:
	var muren: Array = S.get("muren", [])
	if muren.size() <= i:
		var v := vraag()
		var vorm := _kader if Beurt.past(_kader, int(v["t"])) else str(v["goed"])
		var m := Beurt.maten(vorm)
		var eerder := str(muren[0][1]) if muren.size() > 0 else ""
		muren.append([vorm, Beurt.beest(vorm, int(v["k"]), eerder), _som(m, int(v["per"]))])
		S["muren"] = muren
		_bewaar()
	_kader = ""
	var maten := Beurt.maten(str(muren[i][0]))
	_film = {"vak": str(muren[i][0]), "beest": str(muren[i][1]), "rijen": 0}
	teken()
	var kort := Ui.rust_modus()
	for y in maten.y:
		_film["rijen"] = y + 1
		teken()
		if not await na(0.12 if kort else RIJ_S):
			return
		ctx.snd.plop(y)
	if not await na(0.2 if kort else 0.35):
		return
	# the whole rectangle as a sum: rows times what is in a row
	# (groep 5: beside the product of the crate: 7 × 4 = 2 × 14)
	var op := str(vraag()["op"])
	_film["som"] = "%d × %d = %s" % [maten.y, maten.x, op] if op.contains("×") else str(muren[i][2])
	ctx.snd.sticker()
	teken()
	if not await na(0.25):
		return
	_film["beeld"] = true
	ctx.snd.tover()
	teken()
	if not await na(0.5 if kort else KEER_S):
		return
	_film["straal"] = true
	ctx.snd.plons()
	teken()
	if not await na(0.2 if kort else MozaiekBord.RAAK):
		return
	ctx.snd.dier_blij(gast_id(), 0.25)
	if not await na(0.4 if kort else STRAAL_S - MozaiekBord.RAAK):
		return
	if i + 1 < (B["vragen"] as Array).size():
		_film["weg"] = true
		ctx.snd.zwiep()
		teken()
		if not await na(0.1 if kort else WEG_S):
			return
	_film = {}

## Rows times what is in a row; with ten stones in a tile that is `7 × 40 = 280`.
static func _som(m: Vector2i, per: int) -> String:
	return "%d × %d = %d" % [m.y, m.x * per, m.x * m.y * per]

func slotzin() -> String:
	return "Wat een mooie muur!"
