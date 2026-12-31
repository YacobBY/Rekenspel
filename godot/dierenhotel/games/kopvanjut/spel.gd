extends BordSpel
## Kop van Jut 🔔 — Kermis (2026-12-31; design `docs/ontwerp/tien-kamers.md`, spec
## `.fanout/specs/godot/games-i-kopvanjut.md`).
##
## THE ACT: the child taps the lamp the puck must reach, the animal swings the
## hammer and the puck flies there, lighting the lamps one by one (7, 14, 21 …)
## until the bell rings.  A wrong lamp is played out too — without light and
## without a number: the puck rises to it and drops with a "poef".
## The little films run in the picture (`KopvanjutBord.speel`), which says when a
## sound is due (`moment`), so what is heard and what is seen cannot drift apart.

const Beurt := preload("res://games/kopvanjut/beurt.gd")
## Who else is at the fair when the hotel has fewer than three guests.
const BEZOEK := ["konijn", "vos", "gans", "poes", "varken", "hond"]

## The bells of the finished towers the child already rang (one ring each: play).
var _gebeld := {}
var _speeltik := false

func spel_def() -> Dictionary:
	return {"id": "kopvanjut", "naam": "Kop van Jut", "kamer": "kermis", "obj": "kermis_jut",
		"icoon": "🔔", "label": "Kop van Jut", "taak": "Sla de bel op de kermis", "hoog": 44}

func maak_beurt(n: int, band: int, dag: int, nr: int) -> Dictionary:
	_gebeld = {}
	return Beurt.maak(n, band, dag, nr)

func maak_bord() -> BordVlak:
	var b := KopvanjutBord.new()
	b.moment.connect(_op_moment)
	b.boven = _boven
	return b

func gast_plek() -> Vector2:
	return Vector2(66, 56)

func slotzin() -> String:
	return "Drie keer raak: ding ding ding!"

# ------------------------------------------------------------------ de kaart

## While the puck flies the card says so.
func vraag() -> Dictionary:
	var v := super()
	if fase() == "feest" and stap() > 0 and not v.is_empty():
		v = v.duplicate()
		v["zin"] = Beurt.Z_RAAK % int(B["punten"][stap()])
	return v

## The hammer falls the moment the lamp is tapped, not half a second later.  And a
## card without a sum line grows a tick when it is answered, so the picture over
## it would shrink just then: a question that was answered IN the picture gets a
## fresh card of the same height.
func _vier() -> void:
	if _feestend:
		return
	if stap() > 0:
		if _kaart != null:
			_kaart.weg()
			_kaart = null
			_kaart_neer()
		_film(stap())
	await super()

# ------------------------------------------------------------------ het bord

## The picture is a scene, not a sheet on a table: it runs from edge to edge.  At
## the end it keeps the size of the last question: the crown comes in a large
## picture, not in a small one over an empty panel.
func bord_vrij() -> Rect2:
	var r := super()
	var frame := World.speel_rect().size
	var beeld := str(vraag().get("soort", "")) == "beeld"
	if Ui.staand():
		return Rect2(0.0, 0.0, frame.x, r.end.y if beeld else Ui.kamer_deel().size.y)
	if Ui.balk_aan():
		return Rect2(0.0, 0.0, frame.x, r.end.y + float(Hits.GAT))
	# the card of a lamp to tap lies in the strip UNDER the picture (`BordSpel._kaart_plek`):
	# a picture that ran on behind it lost its lowest lamps, and then the child counts five
	return Rect2(0.0, 0.0, frame.x, r.end.y if _in_beeld() else frame.y)

## On a lying screen without a bar the card of a NUMBER floats along the top (it hangs
## over the tall striker in the room): the towers begin under it.
func _boven() -> float:
	if ctx == null or Ui.staand() or Ui.balk_aan() or _in_beeld():
		return 0.0
	return minf(_kaart_ruimte() + 12.0, World.speel_rect().size.y * 0.4)

## What the picture may know.  The lamps of a tower that is still asked are not
## in here, only its ticket; the points of tower 1 only once they are written.
func bord_params() -> Dictionary:
	var uit := {"stap": stap(), "fase": fase(), "band": int(S.get("band", 4)), "gast": gast_id(),
		"waarde": int(B.get("waarde", 0)), "wie": wie(), "torens": [], "bel": []}
	var punten: Array = B.get("punten", [])
	var vragen: Array = B.get("vragen", [])
	for i in punten.size():
		var klaar := fase() == "af" or i < stap()
		var t := {"klaar": klaar, "punten": -1 if i == 0 and not klaar and fase() == "vraag" else int(punten[i]),
			"lampen": 0}
		if i == 0:
			t["lampen"] = int(B["lees"])
		elif klaar:
			t["lampen"] = int((vragen[i] as Dictionary)["goed"])
		uit["torens"].append(t)
		if klaar and fase() == "vraag" and not _gebeld.has(i):
			uit["bel"].append(i)
	return uit

## The animal at the foot of every tower.  The one whose turn it is stands at the tower that
## is asked, so HE swings the hammer (until the play round of 2026-12-31 he stood at tower 1,
## where nobody hits anything); beside him the other guests, then visitors of the fair.
func wie() -> Array:
	var uit: Array = [gast_id()]
	for g in spelers():
		if uit.size() < 3 and not uit.has(g):
			uit.append(g)
	var soorten := {}
	for g in uit:
		soorten[str(State.gast_van(str(g)).get("kind", ""))] = true
	for k in BEZOEK:
		if uit.size() < 3 and not soorten.has(k):
			uit.append(k)
	uit.erase(gast_id())
	uit.insert(clampi(stap(), 0, uit.size()), gast_id())
	return uit

# ------------------------------------------------------------------- de tik

func op_keus(id: String, waarde):
	_speeltik = id.begins_with("bel")
	if not _speeltik:
		return waarde
	var i := int(id.trim_prefix("bel"))
	_gebeld[i] = true
	ctx.snd.ding()
	var b := bord() as KopvanjutBord
	if b != null:
		b.luid(i)
	return null

func stap_is_reken() -> bool:
	return not _speeltik

func mis(waarde) -> void:
	var b := bord() as KopvanjutBord
	if b == null:
		return
	if stap() == 0:
		b.speel("schud", 0, 0)
	else:
		b.speel("mis", stap(), int(waarde))

## The payoff.  The film stands on its last frame until the next question.
func feest(i: int) -> void:
	var b := bord() as KopvanjutBord
	if b == null:
		await na(0.6)
		return
	if not b.viert(i):
		_film(i)
	if not await na(maxf(0.1, b.rest())):
		return
	ctx.wereld.vuil()

func _film(i: int) -> void:
	teken()
	var b := bord() as KopvanjutBord
	if b != null:
		b.speel("tel" if i == 0 else "slag", i, int(B["lees"]) if i == 0 else int((B["vragen"][i] as Dictionary)["goed"]))

func _op_moment(naam: String, i: int) -> void:
	if not actief or ctx == null:
		return
	match naam:
		"zwaai": ctx.snd.zwiep()
		"klap": ctx.snd.gewicht()
		"lamp": ctx.snd.plop(i * 2)
		"bel": ctx.snd.ding()
		"juich": ctx.snd.dier_blij(str(wie()[clampi(i, 0, 2)]))
		"plof": ctx.snd.plof()
