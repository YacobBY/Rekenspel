class_name GlijdenBord
extends BordVlak
## Glijden maar! — the tall picture: a tower high in the sky, one water slide with
## two forks, three paddling pools at its foot and the three swim rings.
##
## This paints what stands still (sky, tower, slide, gates' planks, tray); what
## moves — animals, water, gates, rings, bucket — is its child `GlijdenFilm`, drawn
## over it.  Where everything lies: `GlijdenBaan.plan`.
##
## NOTHING here says where a ring goes: the gates stand in the middle, no value of a
## sum is shown, and the three rings look the same but for what is written on them.

const LUCHT := [Color("#7CC3EC"), Color("#DDF3FB")]
const WOLK := Color("#F6FCFF")
const HOUT := Color("#D9AE7C")
const HOUT_D := Color("#B5875A")
const HOUT_L := Color("#EFCFA3")
const INKT := Color("#4A3B33")
const PLANK := Color("#FFF6E2")
const WATER := Color("#8FD6F2")
const WATER_L := Color("#C9EFFB")
const WATER_D := Color("#5FB9DF")
## The slide's stretches: [side, dark side, light rim].
const BAAN := {
	"start": [Color("#F2775C"), Color("#C9533B"), Color("#FFA68F")],
	"door": [Color("#F2775C"), Color("#C9533B"), Color("#FFA68F")],
	"uit0": [Color("#F6C13C"), Color("#CF9820"), Color("#FFE08A")],
	"uit1": [Color("#A98CE4"), Color("#7E61BF"), Color("#CDB8F7")],
	"uit2": [Color("#5FC08D"), Color("#3C9768"), Color("#9BE0BB")],
}

var film: GlijdenFilm = null
var _groot := Vector2.ZERO       ## the size of the picture while the question is asked
var _vraag_ms := 0               ## since when this question is asked
const NA_MS := 700               ## the card of the next question has settled by then

func _init() -> void:
	super()
	film = GlijdenFilm.new()
	film.bord = self
	add_child(film)

## The words of the picture are signs: bold, whatever the theme says.
static func vet() -> Font:
	return UiThema.laad_font(true)

func letter() -> Font:
	return vet()

func zet(params: Dictionary) -> void:
	if str(params.get("fase", "")) == "vraag" and str(p.get("fase", "")) != "vraag":
		_vraag_ms = Time.get_ticks_msec()
	super(params)
	film.nieuw(params)

## What everything is laid out in.  After a right answer the card under the picture
## grows (its ✓) and takes a strip off the foot: the slide may not jump just when he
## lands, so the picture keeps the measure of its question and only its foot is covered.
func grond() -> Vector2:
	if is_equal_approx(size.x, _groot.x) and _groot.y > size.y and size.y > _groot.y * 0.6:
		return _groot
	return size

## (called by the film on every frame)
func bijhouden() -> void:
	if _groot == size or str(p.get("fase", "")) != "vraag" or Time.get_ticks_msec() - _vraag_ms < NA_MS:
		return
	_groot = size
	queue_redraw()
	film.queue_redraw()

func _notification(wat: int) -> void:
	if wat == NOTIFICATION_RESIZED and film != null:
		film.size = size
		film.queue_redraw()

func ringen() -> Array:
	var v: Array = (p.get("beurt", {}) as Dictionary).get("vragen", [])
	var i := int(p.get("stap", 0))
	return v[i]["ringen"] if i < v.size() else []

func _doelen(v: Rect2) -> Array:
	var uit: Array = []
	if str(p.get("fase", "")) != "vraag" or v.size.x < 16.0:
		return uit
	var pl := GlijdenBaan.plan(grond())
	var r := ringen()
	for i in r.size():
		uit.append({"id": "r%d" % i, "vak": pl["ringen"][i], "waarde": int(r[i]["w"])})
	if bool(p.get("emmer_mag", false)):
		var e: Vector2 = pl["emmer"]
		var m: Vector2 = pl["emmer_maat"]
		var b := Vector2(maxf(46.0, m.x), maxf(44.0, m.y))
		uit.append({"id": "emmer", "vak": Rect2(e.x - b.x * 0.5, e.y, b.x, b.y), "waarde": "emmer"})
	return uit

# ---------------------------------------------------------------- het plaatje

func _teken(v: Rect2) -> void:
	var pl := GlijdenBaan.plan(grond())
	var u: float = pl["u"]
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(v.size.x, 0), v.size, Vector2(0, v.size.y)]),
		PackedColorArray([LUCHT[0], LUCHT[0], LUCHT[1], LUCHT[1]]))
	_wolken(pl)
	_toren(pl)
	# the pools' backs first: the slide runs over the rim into the water
	for k in 3:
		_bad_achter(pl["baden"][k], k, u)
	for naam in ["uit0", "uit2", "uit1", "door", "start"]:
		_goot(pl["bocht"][naam], naam, pl["breed"], u)
	for i in 2:
		var c: Vector2 = pl["vorken"][i]
		var r: float = float(pl["breed"]) * 0.72
		draw_circle(c, r + 2.5 * u, BAAN["start"][1], true, -1.0, true)
		draw_circle(c, r, BAAN["start"][0], true, -1.0, true)
		draw_circle(c, r * 0.72, WATER, true, -1.0, true)
	_borden(pl)
	paneel(pl["bak"], Color("#FFFDF6", 0.94), 14.0, Color("#E6C48F"))

func _wolken(pl: Dictionary) -> void:
	var m: Vector2 = pl["veld"].size
	for w in [[0.06, 0.06, 0.05], [0.62, 0.32, 0.045], [0.93, 0.42, 0.055], [0.50, 0.70, 0.045]]:
		var c := Vector2(float(w[0]) * m.x, float(w[1]) * m.y)
		var r: float = float(w[2]) * minf(m.x, m.y * 1.2)
		for b in [Vector2(-1.5, 0.3), Vector2(-0.6, -0.25), Vector2(0.5, -0.45), Vector2(1.4, 0.25), Vector2(0.0, 0.4)]:
			draw_circle(c + b * r, r * (0.95 if b.y < 0.0 else 0.7), WOLK, true, -1.0, true)

## The wooden tower behind the slide, the platform, the ladder he climbs back on and
## the gallows of the bucket.
func _toren(pl: Dictionary) -> void:
	var u: float = pl["u"]
	var vl: Rect2 = pl["vloer"]
	var onder: float = pl["veld"].end.y - 6.0
	var dik := 6.0 * u
	var l := vl.position.x + 6.0 * u
	var r := vl.end.x - 10.0 * u
	# the gallows on the right: post and beam
	var e: Vector2 = pl["emmer"]
	var px: float = pl["veld"].size.x - 9.0 * u
	draw_rect(Rect2(px - dik * 0.5, e.y - 9.0 * u, dik, onder - e.y), HOUT_D)
	draw_rect(Rect2(px - dik * 0.5, e.y - 9.0 * u, dik * 0.4, onder - e.y), HOUT)
	draw_rect(Rect2(e.x - float(pl["emmer_maat"].x) * 0.62, e.y - 12.0 * u, px + dik * 0.5 - e.x + float(pl["emmer_maat"].x) * 0.62, 7.0 * u), HOUT)
	draw_line(Vector2(px, e.y + 18.0 * u), Vector2(px - 20.0 * u, e.y - 6.0 * u), HOUT_D, 4.0 * u, true)
	# legs and braces
	var h := (onder - vl.end.y) / 3.0
	for i in 3:
		var y := vl.end.y + h * float(i)
		draw_line(Vector2(l, y), Vector2(r, y + h), HOUT_D.lerp(LUCHT[1], 0.35), 3.0 * u, true)
		draw_line(Vector2(r, y), Vector2(l, y + h), HOUT_D.lerp(LUCHT[1], 0.35), 3.0 * u, true)
		draw_rect(Rect2(l, y + h - 2.0 * u, r - l, 4.0 * u), HOUT_D.lerp(LUCHT[1], 0.2))
	for x in [l, r]:
		draw_rect(Rect2(x - dik * 0.5, vl.end.y, dik, onder - vl.end.y), HOUT)
		draw_rect(Rect2(x + dik * 0.1, vl.end.y, dik * 0.4, onder - vl.end.y), HOUT_D)
	# the ladder
	var la: Vector2 = pl["ladder"]
	var lb := 9.0 * u
	var sport := la.y - 6.0 * u
	while sport > vl.position.y + 4.0 * u:
		draw_rect(Rect2(la.x - lb, sport, lb * 2.0, 3.0 * u), HOUT_L)
		sport -= 11.0 * u
	for s in [-1.0, 1.0]:
		draw_rect(Rect2(la.x + s * lb - 2.0 * u, vl.position.y - 14.0 * u, 4.0 * u, la.y - vl.position.y + 14.0 * u), HOUT_D)
	draw_rect(Rect2(la.x - lb, vl.position.y, vl.position.x - la.x + lb + 4.0 * u, 5.0 * u), HOUT)
	# the flags on their posts at both ends of the platform
	var top := maxf(4.0, vl.position.y - float(pl["dier"]) * 1.22)
	for x in [l - 2.0 * u, r + 4.0 * u]:
		draw_rect(Rect2(x - 1.5 * u, top, 3.0 * u, vl.position.y - top), HOUT_D)
		draw_circle(Vector2(x, top), 3.5 * u, Color("#F6C13C"), true, -1.0, true)
	var kl := [Color("#F2775C"), Color("#F6C13C"), Color("#5FC08D"), Color("#A98CE4"), Color("#5FB9DF")]
	var va := Vector2(l - 2.0 * u, top + 2.0 * u)
	var vb := Vector2(r + 4.0 * u, top + 2.0 * u)
	for i in 7:
		var a := va.lerp(vb, float(i) / 7.0) + Vector2(0, sin(PI * float(i) / 7.0) * 9.0 * u)
		var b := va.lerp(vb, float(i + 1) / 7.0) + Vector2(0, sin(PI * float(i + 1) / 7.0) * 9.0 * u)
		draw_colored_polygon(PackedVector2Array([a, b, (a + b) * 0.5 + Vector2(0, 9.0 * u)]), kl[i % kl.size()])
	# the platform
	paneel(vl.grow_individual(0, 0, 0, 2.0 * u), HOUT_D, 4.0)
	paneel(Rect2(vl.position, Vector2(vl.size.x, vl.size.y * 0.55)), HOUT_L, 3.0)

## One stretch of the slide: its sides, the ribs of the plastic, the water in it.
func _goot(lijn: PackedVector2Array, naam: String, breed: float, u: float) -> void:
	var kl: Array = BAAN[naam]
	var eind := lijn[lijn.size() - 1]
	draw_circle(eind, breed * 0.5 + 2.5 * u, kl[1], true, -1.0, true)
	draw_polyline(lijn, kl[1], breed + 5.0 * u, true)
	draw_circle(eind, breed * 0.5, kl[0], true, -1.0, true)
	draw_polyline(lijn, kl[0], breed, true)
	for i in range(2, lijn.size() - 1, 3):
		var n := (lijn[i + 1] - lijn[i - 1]).normalized().orthogonal() * breed * 0.5
		draw_line(lijn[i] - n, lijn[i] + n, kl[1], 2.0 * u, true)
	draw_polyline(lijn, WATER_D, breed * 0.62, true)
	draw_polyline(lijn, WATER, breed * 0.52, true)
	draw_circle(eind, breed * 0.31, WATER, true, -1.0, true)
	var rim := PackedVector2Array()
	for i in lijn.size():
		var a := lijn[maxi(0, i - 1)]
		var b := lijn[mini(lijn.size() - 1, i + 1)]
		var n := (b - a).normalized().orthogonal()
		if n.y > 0.0:
			n = -n
		rim.append(lijn[i] + n * breed * 0.42)
	draw_polyline(rim, kl[2], 2.4 * u, true)

static func bad_kleur(k: int) -> Array:
	return BAAN["uit%d" % k]

## The back of a paddling pool and its water; the front wall is the film's, it lies
## over the animals.
func _bad_achter(r: Rect2, k: int, u: float) -> void:
	var kl := bad_kleur(k)
	var c := bad_mid(r)
	var s := bad_straal(r)
	ovaal(self, Vector2(c.x, r.end.y - 3.0 * u), Vector2(s.x * 1.04, s.y * 0.7), Color(0.2, 0.35, 0.45, 0.16))
	ovaal(self, c, s, kl[1])
	ovaal(self, c, s - Vector2(3, 2) * u, kl[0])
	ovaal(self, c + Vector2(0, 1.0 * u), s - Vector2(8, 5) * u, WATER_D)
	ovaal(self, c + Vector2(0, 3.0 * u), s - Vector2(10, 7) * u, WATER)

static func bad_mid(r: Rect2) -> Vector2:
	return Vector2(r.get_center().x, r.position.y + r.size.y * 0.36)

static func bad_straal(r: Rect2) -> Vector2:
	return Vector2(r.size.x * 0.5, r.size.y * 0.3)

static func ovaal(op: CanvasItem, c: Vector2, s: Vector2, kl: Color) -> void:
	var v := PackedVector2Array()
	for i in 28:
		var h := TAU * float(i) / 28.0
		v.append(c + Vector2(cos(h) * maxf(0.5, s.x), sin(h) * maxf(0.5, s.y)))
	op.draw_colored_polygon(v, kl)

# ---------------------------------------------------------------- de poorten

## The planks: [text, box, side] per gate, `< 45` left and `> 45` right.
func planken(pl: Dictionary) -> Array:
	var uit: Array = []
	var u: float = pl["u"]
	var poorten: Array = (p.get("beurt", {}) as Dictionary).get("poorten", [])
	var m := clampf(21.0 * u, 19.0, 30.0)
	for i in poorten.size():
		var c: Vector2 = pl["vorken"][i]
		for kant in [-1, 1]:
			var t: String = ("< " if kant < 0 else "> ") + str(poorten[i]["t"])
			var b := tekst_breed(t, m) + 26.0 + 10.0 * u
			var h := m * 1.42
			var x := c.x + float(kant) * (float(pl["breed"]) * 0.86) - (b if kant < 0 else 0.0)
			x = clampf(x, 3.0, float(pl["veld"].size.x) - b - 3.0)
			uit.append({"t": t, "m": m, "kant": kant, "vak": Rect2(x, c.y - 13.0 * u - h, b, h)})
	return uit

## An arrow-shaped plank: its point goes the way the slide goes.
static func pijl(r: Rect2, links: bool) -> PackedVector2Array:
	var punt := r.size.y * 0.42
	if links:
		return PackedVector2Array([Vector2(r.position.x + punt, r.position.y), Vector2(r.end.x, r.position.y), r.end,
			Vector2(r.position.x + punt, r.end.y), Vector2(r.position.x, r.get_center().y)])
	return PackedVector2Array([r.position, Vector2(r.end.x - punt, r.position.y), Vector2(r.end.x, r.get_center().y),
		Vector2(r.end.x - punt, r.end.y), Vector2(r.position.x, r.end.y)])

func _borden(pl: Dictionary) -> void:
	var u: float = pl["u"]
	for q in planken(pl):
		var r: Rect2 = q["vak"]
		var links: bool = int(q["kant"]) < 0
		var v := pijl(r, links)
		var sch := PackedVector2Array()
		for q2 in v:
			sch.append(q2 + Vector2(0, 3.0 * u))
		draw_colored_polygon(sch, HOUT_D)
		draw_colored_polygon(v, PLANK)
		var om := v.duplicate()
		om.append(v[0])
		draw_polyline(om, HOUT_D, 2.0, true)
		tekst(r.get_center() + Vector2((3.0 if links else -3.0) * u, 0), str(q["t"]), float(q["m"]), INKT)
