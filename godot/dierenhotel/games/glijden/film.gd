class_name GlijdenFilm
extends BordVlak
## Glijden maar! — everything that moves in the picture, drawn over `GlijdenBord`:
## the animals, the water in the slide, the two gates, the pools' front walls, the
## four rings, the bucket.  It has its own clock; `spel.gd` starts a film with
## `speel(name, seconds, …)` and waits for it:
##   rit     the ring over his head, down the slide, into pool `bad` (`GlijdenBaan.rit_op`)
##   klim    out of pool `bad` and up the ladder; `vriend`: the friend dives under
##   juich   the right pool: his splash throws the friend into the air
##   emmer   the third time: the giant bucket tips over everybody — water, and ducks
##   nieuw   new rings drop into the tray, the friend comes up in another pool
## Without a film it shows the turn as it stands, so a reload is a good picture too.
## In reduced motion a film is its stations, no drops, no tumbling.

const JUICH := 1.9
const KLIM := 0.95
const EMMER := 4.7
const REUS := 3.25               ## when the giant duck lands
const NIEUW := 0.5
const TIKKEN := 24.0             ## pictures a second while nothing happens
const EENDEN := 26
const ROOD := Color("#EE5F57")
const ROOD_D := Color("#C8453F")
const WIT := Color("#FFFFFF")
const EMMER_KL := [Color("#F2775C"), Color("#C9533B"), Color("#FFF3DC")]
const EEND_KL := Color("#FFD23F")

var bord: GlijdenBord = null
var _nu := 0.0
var _film := {}
var _klop := 0.0                 ## when the bucket was tapped
var _beeld := -1
var _stap := -1

func _init() -> void:
	super()
	name = "Film"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_klop = -9.0

func letter() -> Font:
	return GlijdenBord.vet()

func rust() -> bool:
	return Ui.rust_modus()

## How long something takes: reduced motion shows only its stations.
static func duur(s: float) -> float:
	return s * (0.36 if Ui.rust_modus() else 1.0)

func nieuw(params: Dictionary) -> void:
	p = params
	var i := int(params.get("stap", 0))
	if str(params.get("fase", "")) == "vraag" and i != _stap:
		if _stap >= 0:
			speel("nieuw", NIEUW)
		_stap = i
	queue_redraw()

func speel(naam: String, s: float, o := {}) -> void:
	_film = {"naam": naam, "t0": _nu, "s": s}
	_film.merge(o)
	queue_redraw()

func stil() -> void:
	_film = {}
	queue_redraw()

func bezig() -> String:
	return str(_film.get("naam", ""))

func klop() -> void:
	_klop = _nu
	queue_redraw()

## Seconds into the running film, as if it ran at full length.
func _t() -> float:
	var t := _nu - float(_film.get("t0", 0.0))
	return minf(t / (0.36 if rust() else 1.0), float(_film.get("s", 0.0)))

func _process(delta: float) -> void:
	_nu += delta
	if p.is_empty():
		return
	bord.bijhouden()
	if bezig() == "nieuw" and _t() >= NIEUW:
		_film = {}
		queue_redraw()
	if bezig() != "" or _nu - _klop < 1.6:
		queue_redraw()
		return
	if rust():
		return
	var b := int(_nu * TIKKEN)
	if b != _beeld:
		_beeld = b
		queue_redraw()

# ------------------------------------------------------------ wat is er te zien

func _vraag(i := -1) -> Dictionary:
	var v: Array = (p.get("beurt", {}) as Dictionary).get("vragen", [])
	var j := int(p.get("stap", 0)) if i < 0 else i
	return v[j] if j < v.size() else {}

func _vriend(i: int) -> Dictionary:
	var v: Array = p.get("vrienden", [])
	return v[i] if i < v.size() else {"kind": "gans", "naam": ""}

## Up and down, −1 .. 1; still in reduced motion.
func _golf(hz: float, fase := 0.0) -> float:
	return 0.0 if rust() else sin(_nu * TAU * hz + fase)

func _teken(_v: Rect2) -> void:
	if bord == null:
		return
	var pl := GlijdenBaan.plan(bord.grond())
	var naam := bezig()
	var fase := str(p.get("fase", ""))
	var t := _t() if naam != "" else 0.0
	_stroom(pl)
	var rit := {}
	if naam == "rit":
		rit = GlijdenBaan.rit_op(pl, int(_film["bad"]), t if not rust() else _station(int(_film["bad"]), t))
	# in the water the way he went stays open and lit: which way THIS number goes, right
	# or not — nothing about the other two
	var weg := rit
	if naam == "mis" or naam == "juich":
		weg = GlijdenBaan.rit_op(pl, int(_film["bad"]), 99.0)
	_poorten(pl, weg)
	_oplichten(pl, weg)
	_emmer(pl, naam, t)
	_baden(pl, naam, t, fase, rit)
	if naam == "" and fase == "vraag" or naam == "nieuw":
		_op_toren(pl)
	elif naam == "rit" and str(rit["fase"]) in ["gooi", "glij", "wacht"]:
		_rijder(pl, rit)
	elif naam == "klim" and t > KLIM * 0.18:
		_ladder(pl, (t / KLIM - 0.18) / 0.82)
	_bak(pl, naam, t, fase)
	if naam == "emmer" or fase == "af":
		_eindscene(pl, t if naam == "emmer" else EMMER)

## Reduced motion: at the first gate, at the second, in the water.
func _station(k: int, t: float) -> float:
	var heel := GlijdenBaan.rit_duur(k)
	var een := GlijdenBaan.GOOI + GlijdenBaan.GLIJ_EEN + GlijdenBaan.WACHT * 0.99
	if t < heel * 0.4:
		return een
	if k > 0 and t < heel * 0.75:
		return een + GlijdenBaan.GLIJ_DOOR + GlijdenBaan.WACHT
	return heel + 1.0

# ------------------------------------------------------------------ het water

## White streaks that run down with the water.
func _stroom(pl: Dictionary) -> void:
	var u: float = pl["u"]
	for naam in ["start", "door", "uit0", "uit1", "uit2"]:
		var lijn: PackedVector2Array = pl["bocht"][naam]
		for i in 4:
			var q := fmod(float(i) / 4.0 + (0.0 if rust() else _nu * 0.55), 1.0)
			var a: Array = GlijdenBaan.op(lijn, q)
			var b: Array = GlijdenBaan.op(lijn, minf(1.0, q + 0.10))
			var n: Vector2 = (a[1] as Vector2).orthogonal() * (4.0 if i % 2 == 0 else -4.0) * u
			draw_line((a[0] as Vector2) + n, (b[0] as Vector2) + n, Color(1, 1, 1, 0.75), 2.4 * u, true)
	# foam where it runs into the pools
	for k in 3:
		var e: Vector2 = pl["uit"][k]
		for i in 5:
			var h := float(i) * 1.7 + (0.0 if rust() else _nu * 9.0)
			draw_circle(e + Vector2(cos(h) * 11.0, 13.0 + sin(h * 1.3) * 3.0) * u, (3.2 + float(i % 3)) * u,
				Color(1, 1, 1, 0.8), true, -1.0, true)

## The gate at a fork: a paddle on a pin.  In the middle it points at nothing.
func _poorten(pl: Dictionary, rit: Dictionary) -> void:
	var u: float = pl["u"]
	for i in 2:
		var kant := float(rit["poort"][i]) if not rit.is_empty() else 0.0
		var c: Vector2 = pl["vorken"][i]
		var lang := float(pl["breed"]) * 0.62
		# standing up it is in the middle; open to the left it lies over the right mouth
		var hoek := kant * -1.05
		var r := Vector2(0, -1).rotated(hoek)
		var n := r.orthogonal()
		var top := c + r * lang
		draw_colored_polygon(PackedVector2Array([c - n * 5.0 * u, c + n * 5.0 * u, top + n * 3.0 * u, top - n * 3.0 * u]),
			Color("#FFF6E2"))
		draw_polyline(PackedVector2Array([c - n * 5.0 * u, top - n * 3.0 * u, top + n * 3.0 * u, c + n * 5.0 * u]), GlijdenBord.HOUT_D, 1.8 * u, true)
		draw_circle(c, 6.0 * u, GlijdenBord.HOUT_D, true, -1.0, true)
		draw_circle(c, 3.6 * u, Color("#F6C13C"), true, -1.0, true)

## The plank whose word is true lights up when its gate has swung.
func _oplichten(pl: Dictionary, rit: Dictionary) -> void:
	if rit.is_empty():
		return
	for i in 2:
		var kant := float(rit["poort"][i])
		if absf(kant) < 0.75:
			continue
		var q: Dictionary = bord.planken(pl)[i * 2 + (0 if kant < 0.0 else 1)]
		var v := GlijdenBord.pijl((q["vak"] as Rect2).grow(2.0), kant < 0.0)
		var om := v.duplicate()
		om.append(v[0])
		om.append(v[1])
		draw_colored_polygon(v, Color("#FFE27A"))
		draw_polyline(om, Color("#F29A2E"), 3.5 * float(pl["u"]), true)
		tekst((q["vak"] as Rect2).get_center() + Vector2((3.0 if kant < 0.0 else -3.0) * float(pl["u"]), 0), str(q["t"]), float(q["m"]), GlijdenBord.INKT)

## `n` drops thrown up from `c`, `t` seconds ago.
func _plons(c: Vector2, t: float, kracht: float, n := 16) -> void:
	if rust() or t < 0.0 or t > 1.1:
		return
	for i in n:
		var h := -PI * (0.12 + 0.76 * (float(i) + 0.5) / float(n))
		var s := kracht * (0.72 + 0.5 * fmod(float(i) * 0.618, 1.0))
		var q := c + Vector2(cos(h) * s * 0.8, sin(h) * s) * t * 2.1 + Vector2(0, kracht * 2.6 * t * t)
		var r := kracht * 0.055 * (1.0 + fmod(float(i) * 0.37, 1.0)) * (1.0 - t * 0.6)
		if q.y < c.y + kracht * 0.3:
			draw_circle(q, r, GlijdenBord.WATER_D if i % 3 == 0 else WIT, true, -1.0, true)
	# the crown of the splash
	if t < 0.4:
		var w := t / 0.4
		for i in 7:
			var x := (float(i) - 3.0) / 3.0
			var top := c + Vector2(x * kracht * (0.45 + 0.4 * w), -kracht * (0.9 - 0.5 * absf(x)) * sin(w * PI))
			draw_colored_polygon(PackedVector2Array([c + Vector2((x - 0.2) * kracht * 0.5, 0), c + Vector2((x + 0.2) * kracht * 0.5, 0), top]),
				Color(1, 1, 1, 0.85))

# ----------------------------------------------------------------- de dieren

## An animal of the hotel (`{kind, acc}`, or one of the staff with `pak`, `vacht`).
## `tot` = the waterline: what is under it is not drawn.
func _wezen(w: Dictionary, voet: Vector2, hoog: float, pose: String, spiegel := false, tot := INF) -> void:
	var pl = null
	if str(w.get("pak", "")) != "":
		pl = Art.plaat(World.gast_model(str(w["kind"])), 6, {"pose": pose, "acc": "",
			"pak": str(w["pak"]), "vacht": str(w["vacht"])})
	else:
		pl = Art.dier(str(w.get("kind", "hond")), pose, 6, w.get("acc", []))
	if pl == null or tot >= voet.y:
		_plaat(pl, voet, hoog, spiegel)
		return
	var f := (tot - voet.y + hoog) / hoog
	if f <= 0.0:
		return
	var b := float(pl.w) * hoog / float(pl.h)
	draw_texture_rect_region(pl.tex, Rect2(voet.x - b * 0.5, voet.y - hoog, -b if spiegel else b, hoog * f),
		Rect2(0, 0, pl.w, float(pl.h) * f))

## Just under the water of pool `k`.
func _waterlijn(pl: Dictionary, k: int) -> float:
	var r: Rect2 = pl["baden"][k]
	return GlijdenBord.bad_mid(r).y + GlijdenBord.bad_straal(r).y * 0.5

func _ik() -> Dictionary:
	var g := State.gast_van(str(p.get("gast", "")))
	return {"kind": str(g.get("kind", "hond")), "acc": g.get("accessoires", [])}

## A swim ring lying round somebody: its back half (−1) or its front half (1).
func _band(c: Vector2, rx: float, deel: int) -> void:
	var ry := rx * 0.36
	var dik := rx * 0.42
	var van := PI if deel < 0 else 0.0
	for q in [[0.0, ROOD_D], [-dik * 0.12, ROOD]]:
		var lijn := PackedVector2Array()
		for i in 15:
			var h := van + PI * float(i) / 14.0
			lijn.append(c + Vector2(cos(h) * rx, sin(h) * ry + float(q[0])))
		draw_polyline(lijn, q[1], dik * (1.0 if q[1] == ROOD_D else 0.82), true)
	for j in 2:
		var m := van + PI * (0.27 + 0.46 * float(j))
		var wit := PackedVector2Array()
		for i in 5:
			var h := m + (float(i) - 2.0) * 0.09
			wit.append(c + Vector2(cos(h) * rx, sin(h) * ry - dik * 0.12))
		draw_polyline(wit, WIT, dik * 0.82, true)
	for s in [-1.0, 1.0]:
		draw_circle(c + Vector2(s * rx, -dik * 0.06), dik * 0.44, ROOD, true, -1.0, true)

func _slaapt() -> bool:
	return Ui.dutje != null and Ui.dutje.slaapt()

## The animal of the turn on the platform: it looks down and waits for a ring.
func _op_toren(pl: Dictionary) -> void:
	var a: float = pl["dier"]
	var plek: Vector2 = pl["sta"]
	if _slaapt():
		# (a lying animal is a low picture: as high as a standing one it would be a giant)
		_wezen(_ik(), plek, a * 0.72, "lig")
		tekst(plek + Vector2(a * 0.45, -a * (0.75 + 0.05 * _golf(0.4))), "💤", a * 0.36, GlijdenBord.INKT)
		return
	var b := int(_nu * 2.0) % 9 if not rust() else 0
	var pose: String = ["rust", "rust", "kijk", "kijk", "rust", "knipper", "kwispelA", "kwispelB", "kwispelA"][b]
	_wezen(_ik(), plek + Vector2(0, 1), a, pose)

func _rijder(pl: Dictionary, rit: Dictionary) -> void:
	var a := float(pl["dier"])
	var plek: Vector2 = rit["plek"]
	var hoek: float = rit["hoek"]
	if str(rit["fase"]) == "gooi":
		# the ring flies up out of the tray and comes down over his head
		var q: float = rit["deel"]
		var van := GlijdenBaan.ring_mid(pl["ringen"][int(_film["ring"])])
		var c := van.lerp(plek + Vector2(0, -a * 0.95), minf(1.0, q / 0.72))
		if q > 0.72:
			c = plek + Vector2(0, -a * lerpf(0.95, 0.3, (q - 0.72) / 0.28))
		else:
			c.y -= sin(q / 0.72 * PI) * a * 0.7
		_band(c, a * 0.36, -1)
		_wezen(_ik(), plek + Vector2(0, 1), a, "blijA")
		_band(c, a * 0.36, 1)
		return
	var links := hoek < -0.02
	draw_set_transform(plek + Vector2(0, -2.0 * float(pl["u"])), hoek, Vector2.ONE)
	var schud := (_golf(9.0) * a * 0.015) if str(rit["fase"]) == "glij" else 0.0
	var pose := "kijk" if str(rit["fase"]) == "wacht" else ("blijA" if int(_nu * 8.0) % 2 == 0 else "blijB")
	_band(Vector2(0, -a * 0.12 + schud), a * 0.36, -1)
	_wezen(_ik(), Vector2(0, a * 0.12 + schud), a * 0.92, pose, links)
	_band(Vector2(0, -a * 0.12 + schud), a * 0.36, 1)
	draw_set_transform(Vector2.ZERO)
	if str(rit["fase"]) == "glij" and not rust():
		for i in 6:
			var h := float(i) * 2.1 + _nu * 23.0
			draw_circle(plek + Vector2(cos(h) * a * 0.42, sin(h * 1.7) * a * 0.2), a * 0.05, Color(1, 1, 1, 0.8), true, -1.0, true)
	# what is written on his ring rides along: the sum, never what it comes to — upright,
	# over the spray: a 61 on its side could be a 19
	var wat := str(bord.ringen()[int(_film["ring"])]["t"])
	var m := clampf(a * 0.23, 14.0, 24.0)
	var b := Vector2(tekst_breed(wat, m) + m * 0.9, m * 1.35)
	var bij := plek + Vector2(0, a * 0.03 - 2.0 * float(pl["u"]) + schud)
	bij.x = clampf(bij.x, b.x * 0.5 + 2.0, size.x - b.x * 0.5 - 2.0)
	paneel(Rect2(bij - b * 0.5, b), WIT, b.y * 0.45, Color("#E0A96A"), 2)
	tekst(bij, wat, m, GlijdenBord.INKT)

## Up the ladder again, dripping, and a hop onto the platform.
func _ladder(pl: Dictionary, q: float) -> void:
	var a := float(pl["dier"])
	var voet: Vector2 = pl["ladder"]
	var boven := Vector2(voet.x, (pl["sta"] as Vector2).y)
	var plek := voet.lerp(boven, minf(1.0, q / 0.72))
	if q > 0.72:
		var w := (q - 0.72) / 0.28
		plek = boven.lerp(pl["sta"], w) - Vector2(0, sin(w * PI) * a * 0.25)
	plek.x = maxf(plek.x, a * 0.64)
	var blij := bool(_film.get("vriend", false))
	var pose := ("loopA" if int(_nu * 9.0) % 2 == 0 else "loopB") if blij else ("sjokA" if int(_nu * 6.0) % 2 == 0 else "sjokB")
	_wezen(_ik(), plek + Vector2(_golf(4.0) * a * 0.03, 1), a, pose)
	if not rust():
		for i in 3:
			var d := fmod(_nu * 1.6 + float(i) * 0.33, 1.0)
			draw_circle(plek + Vector2((float(i) - 1.0) * a * 0.22, -a * 0.2 + d * a * 0.9), a * 0.035, GlijdenBord.WATER_D, true, -1.0, true)

# ------------------------------------------------------------------ de baden

## Who is in which pool, the splashes, and the front walls over them.
func _baden(pl: Dictionary, naam: String, t: float, fase: String, rit: Dictionary) -> void:
	var a := float(pl["dier"])
	var u: float = pl["u"]
	var v := _vraag()
	if v.is_empty():
		return
	var i := int(p.get("stap", 0))
	var goed := int(v["bad"])
	var einde := naam == "emmer" or fase == "af"
	for k in 3:
		var r: Rect2 = pl["baden"][k]
		var land: Vector2 = pl["land"][k]
		var vr: Vector2 = pl["vriend"][k]
		var c := GlijdenBord.bad_mid(r)
		var naamplaat := ""
		if einde:
			for j in 3:
				if int(_vraag(j)["bad"]) == k and _nog_te_zien(j):
					naamplaat = str(_vriend(j).get("naam", ""))
					# the friends of the first two rounds come up out of the water again
					var op := 1.0 if j == i or rust() else clampf((t - 0.1) / 0.35, 0.0, 1.0)
					_zwemmer(_vriend(j), vr, a, _feestpose(j), float(j), _waterlijn(pl, k), a * (1.0 - op) * 1.2)
			if k == goed:
				_in_band(land, a, _feestpose(5), 5.0, _waterlijn(pl, k))
		elif k == goed:
			naamplaat = str(_vriend(i).get("naam", ""))
			_vriend_in_bad(pl, k, naam, t, fase)
		if not einde and k == _rijder_bad(naam, fase, rit):
			_rijder_in_bad(pl, k, naam, t, rit)
		# the water over their legs, then the front wall
		var s := GlijdenBord.bad_straal(r)
		var water := PackedVector2Array()
		var rx := s.x - 9.0 * u
		for j in 15:
			var h := lerpf(0.32, PI - 0.32, float(j) / 14.0)
			water.append(c + Vector2(cos(h) * rx, sin(h) * s.y + 2.0 * u))
		for j in 9:
			var x := lerpf(-0.94, 0.94, float(j) / 8.0)
			water.append(c + Vector2(x * rx, s.y * 0.26 + _golf(1.1, x * 5.0) * 1.3 * u))
		draw_colored_polygon(water, Color(GlijdenBord.WATER, 0.86))
		_voorwand(r, k, u)
		if naamplaat != "":
			var m := clampf(13.5 * u, 13.0, 19.0)
			tekst(Vector2(c.x, r.end.y - r.size.y * 0.235), naamplaat, m, GlijdenBord.INKT, Color("#FFFDF6"))

## In the last picture nobody is in two pools: with few guests a friend waited twice,
## and he stands where he waited last.
func _nog_te_zien(j: int) -> bool:
	for q in range(j + 1, 3):
		if str(_vriend(q).get("naam", "")) == str(_vriend(j).get("naam", "")):
			return false
	return true

func _voorwand(r: Rect2, k: int, u: float) -> void:
	var kl := GlijdenBord.bad_kleur(k)
	var c := GlijdenBord.bad_mid(r)
	var s := GlijdenBord.bad_straal(r)
	var hoog := r.end.y - c.y - s.y - 2.0 * u
	var dik := hoog / 1.75
	for j in [2, 1, 0]:
		var y := hoog * float(j) / 2.0
		for q in [[0.0, dik * 1.12, kl[1]], [-dik * 0.06, dik * 0.94, kl[0] if j != 1 else Color("#FFFDF6")]]:
			var boog := PackedVector2Array()
			for i in 21:
				var h := PI * float(i) / 20.0
				boog.append(c + Vector2(cos(h) * (s.x - dik * 0.32), sin(h) * s.y + y + float(q[0])))
			draw_polyline(boog, q[2], float(q[1]), true)
		var glans := PackedVector2Array()
		for i in 9:
			var h := PI * (0.62 + 0.28 * float(i) / 8.0)
			glans.append(c + Vector2(cos(h) * (s.x - dik * 0.32), sin(h) * s.y + y - dik * 0.28))
		draw_polyline(glans, Color(1, 1, 1, 0.55), dik * 0.14, true)

func _rijder_bad(naam: String, fase: String, rit: Dictionary) -> int:
	if naam == "rit":
		return int(_film["bad"]) if str(rit["fase"]) in ["spring", "in"] else -1
	if naam == "klim" or naam == "mis":
		return int(_film["bad"])
	return int(_vraag()["bad"]) if fase == "feest" else -1

func _rijder_in_bad(pl: Dictionary, k: int, naam: String, t: float, rit: Dictionary) -> void:
	var a := float(pl["dier"])
	var land: Vector2 = pl["land"][k]
	if naam == "rit" and str(rit["fase"]) == "spring":
		draw_set_transform(rit["plek"], float(rit["hoek"]) * (-1.0 if k < 2 else 1.0), Vector2.ONE)
		_band(Vector2(0, -a * 0.3), a * 0.36, -1)
		_wezen(_ik(), Vector2.ZERO, a * 0.92, "fladder" if _ik()["kind"] == "gans" else "blijB", k < 2)
		_band(Vector2(0, -a * 0.3), a * 0.36, 1)
		draw_set_transform(Vector2.ZERO)
		return
	if naam == "rit":
		var sinds := t - GlijdenBaan.rit_duur(k)
		var diep := maxf(0.0, 1.0 - absf(sinds - 0.1) / 0.18) * a * 0.35
		_in_band(land + Vector2(0, diep), a, "blijA", 0.0, _waterlijn(pl, k))
		_plons(land + Vector2(0, -a * 0.28), sinds, a * 1.05)
	elif naam == "mis":
		# nobody here: he looks round, dripping
		_in_band(land, a, "sip", 0.0, _waterlijn(pl, k))
	elif naam == "klim":
		var w := clampf(t / (KLIM * 0.2), 0.0, 1.0)
		if w < 1.0:
			_in_band(land + Vector2(0, w * a * 0.9), a, "blijA" if bool(_film.get("vriend", false)) else "sip", 0.0, _waterlijn(pl, k))
		_plons(land + Vector2(0, -a * 0.2), t - KLIM * 0.1, a * 0.4, 8)
	else:
		_in_band(land, a, _feestpose(5), 5.0, _waterlijn(pl, k))

## Somebody floating in his ring.
func _in_band(plek: Vector2, a: float, pose: String, fase: float, tot: float) -> void:
	var q := plek + Vector2(0, _golf(0.7, fase) * a * 0.03)
	if pose == "blijB":
		q.y -= a * 0.1
	# (the ring floats on the water, which comes to his waist)
	var c := Vector2(q.x, minf(q.y - a * 0.46, tot - a * 0.16))
	_band(c, a * 0.40, -1)
	_wezen(_ik(), q, a, pose, false, tot)
	_band(c, a * 0.40, 1)

func _zwemmer(w: Dictionary, plek: Vector2, a: float, pose: String, fase: float, tot: float, diep := 0.0) -> void:
	if diep > a:
		return
	var y := _golf(0.6, fase) * a * 0.03 + diep - (a * 0.1 if pose == "blijB" else 0.0)
	_wezen(w, plek + Vector2(0, y), a, pose, true, tot)

func _feestpose(i: int) -> String:
	if rust():
		return "blijA"
	return "blijA" if int(_nu * 5.0 + float(i) * 0.7) % 2 == 0 else "blijB"

func _vriend_in_bad(pl: Dictionary, k: int, naam: String, t: float, fase: String) -> void:
	var a := float(pl["dier"])
	var u: float = pl["u"]
	var i := int(p.get("stap", 0))
	var w := _vriend(i)
	var plek: Vector2 = pl["vriend"][k]
	if naam == "juich":
		# his splash throws the friend high into the air, once or twice round
		var land: Vector2 = pl["land"][k]
		_plons(land + Vector2(0, -a * 0.28), t, a * 1.3, 22)
		const LUCHT_S := 0.95
		if t < LUCHT_S and not rust():
			var q := t / LUCHT_S
			var hoog := sin(q * PI) * a * 1.9
			# the jet of water under him
			var b := a * 0.2
			var top := plek + Vector2(0, -hoog - a * 0.1)
			draw_colored_polygon(PackedVector2Array([plek + Vector2(-b, 0), plek + Vector2(b, 0), top + Vector2(b * 0.7, 0), top + Vector2(-b * 0.7, 0)]),
				Color(GlijdenBord.WATER_L, 0.95))
			for j in 5:
				draw_circle(top + Vector2((float(j) - 2.0) * b * 0.45, sin(_nu * 20.0 + float(j)) * 2.0), b * 0.42, WIT, true, -1.0, true)
			draw_set_transform(plek + Vector2(0, -hoog - a * 0.5), q * TAU * (1.0 + float(i % 2)), Vector2.ONE)
			_wezen(w, Vector2(0, a * 0.5), a, "blijB", true)
			draw_set_transform(Vector2.ZERO)
		else:
			_zwemmer(w, plek, a, _feestpose(i), float(i), _waterlijn(pl, k))
			_plons(plek + Vector2(0, -a * 0.25), t - LUCHT_S, a * 1.1, 18)
		_hartjes(((plek + land) * 0.5) + Vector2(0, -a * 0.9), t - LUCHT_S, a)
		return
	var diep := 0.0
	var pose := "rust"
	if naam == "klim" and bool(_film.get("vriend", false)):
		diep = clampf((t / KLIM - 0.45) / 0.3, 0.0, 1.0) * a * 1.2
		pose = "blijA"
		_plons(plek + Vector2(0, -a * 0.2), t - KLIM * 0.6, a * 0.4, 8)
	elif naam == "nieuw":
		diep = (1.0 - clampf(t / (NIEUW * 0.8), 0.0, 1.0)) * a * 1.2
		pose = "blijB"
		_plons(plek + Vector2(0, -a * 0.2), t, a * 0.4, 8)
	elif fase == "feest":
		pose = _feestpose(i)
	elif naam == "rit" or naam == "mis":
		pose = "kijk"
	elif not rust():
		pose = ["zwaai", "blijA", "blijB", "blijA", "blijB", "rust", "kijk", "rust"][int(_nu * 3.0 + 1.0) % 8]
	_zwemmer(w, plek, a, pose, 0.0, _waterlijn(pl, k), diep)
	if naam in ["", "nieuw"] and fase == "vraag" and diep <= 0.0:
		_roept(plek + Vector2(0, -a * 1.04), k, u)

## "Hier!" — the friend calls from his pool.
func _roept(punt: Vector2, k: int, u: float) -> void:
	var m := clampf(15.0 * u, 14.0, 22.0)
	var b := Vector2(tekst_breed("Hier!", m) + 16.0 * u, m * 1.5)
	var c := punt + Vector2(0, -b.y * 0.72 + _golf(1.3) * 2.5 * u)
	c.x = clampf(c.x, b.x * 0.5 + 3.0, size.x - b.x * 0.5 - 3.0)
	var kl := GlijdenBord.bad_kleur(k)
	draw_colored_polygon(PackedVector2Array([c + Vector2(-6 * u, b.y * 0.4), c + Vector2(6 * u, b.y * 0.4), c + Vector2(0, b.y * 0.86)]), kl[1])
	paneel(Rect2(c - b * 0.5, b), Color("#FFFFFF"), b.y * 0.5, kl[1], maxi(2, int(2.0 * u)))
	draw_colored_polygon(PackedVector2Array([c + Vector2(-4 * u, b.y * 0.36), c + Vector2(4 * u, b.y * 0.36), c + Vector2(0, b.y * 0.68)]), Color.WHITE)
	tekst(c, "Hier!", m, GlijdenBord.INKT)

func _hartjes(c: Vector2, t: float, a: float) -> void:
	if t < 0.0 or rust():
		return
	for i in 4:
		var q := t - float(i) * 0.12
		if q <= 0.0:
			continue
		var h := c + Vector2((float(i) - 1.5) * a * 0.42 + sin(q * 6.0 + float(i)) * 4.0, -q * a * 0.9)
		_hart(h, a * 0.13 * minf(1.0, q * 5.0), Color("#F0607F", clampf(1.4 - q, 0.0, 1.0)))

func _hart(c: Vector2, r: float, kl: Color) -> void:
	var v := PackedVector2Array()
	for i in 22:
		var h := TAU * float(i) / 22.0
		v.append(c + Vector2(16.0 * pow(sin(h), 3.0), -(13.0 * cos(h) - 5.0 * cos(2.0 * h) - 2.0 * cos(3.0 * h) - cos(4.0 * h))) * r / 14.0)
	draw_colored_polygon(v, kl)

# ------------------------------------------------------------------ de ringen

func _bak(pl: Dictionary, naam: String, t: float, fase: String) -> void:
	if fase == "af" or naam == "emmer":
		return
	var r := bord.ringen()
	var weg := int(_film.get("ring", -1)) if naam in ["rit", "mis", "klim", "juich"] else -1
	if fase == "feest" and weg < 0:
		weg = _goede_ring()
	# one size of letter for all four: the longest sum decides
	var m := letter_ring(pl["ringen"][0], r)
	for i in r.size():
		var vk: Rect2 = pl["ringen"][i]
		var c := GlijdenBaan.ring_mid(vk)
		var s := 1.0
		if i == weg:
			# back in its place when he climbs up again after a miss
			if naam == "klim" and not bool(_film.get("vriend", false)) and t > KLIM * 0.55:
				s = clampf((t / KLIM - 0.55) / 0.35, 0.0, 1.0)
			else:
				var leeg := GlijdenBaan.ring_maat(vk) * (0.40 if GlijdenBaan.naast(vk) else 0.36)
				draw_arc(c, leeg, 0, TAU, 30, Color("#E6C48F", 0.6), 2.0, true)
				continue
		if naam == "nieuw":
			var q := clampf((t - float(i) * 0.09) / 0.28, 0.0, 1.0)
			c.y -= (1.0 - q) * minf(vk.size.y * 0.5, 30.0)
			s = 0.6 + 0.4 * q
		elif naam == "" and not _slaapt():
			# one after the other they breathe: tap me
			s = 1.0 + 0.035 * maxf(0.0, _golf(0.45, -float(i) * 1.3))
		_ring_plat(c, vk, str(r[i]["t"]), m, s, naam in ["", "nieuw", "klim"] and not _slaapt())

## How large the numbers in the tray are: the longest one fits its place, all alike.
func letter_ring(vk: Rect2, ringen: Array) -> float:
	var naast := GlijdenBaan.naast(vk)
	var m := clampf(vk.size.y * (0.52 if naast else 0.29), 20.0, 34.0)
	var ruim := vk.size.x - (GlijdenBaan.ring_maat(vk) + 20.0 if naast else 9.0)
	for q in ringen:
		while m > 16.0 and tekst_breed(str(q["t"]), m) > ruim:
			m -= 0.5
	return m

func _goede_ring() -> int:
	var r := bord.ringen()
	for i in r.size():
		if int(r[i]["bad"]) == int(_vraag()["bad"]):
			return i
	return -1

## A swim ring seen from above, its number on a white band across it — or, in a low
## place, on a plate that sticks out from under it (`GlijdenBaan.naast`).
func _ring_plat(c: Vector2, plek: Rect2, wat: String, m: float, s: float, helder: bool) -> void:
	var vk := plek.size
	var naast := GlijdenBaan.naast(plek)
	var ring := GlijdenBaan.ring_maat(plek)
	var straal := ring * 0.5 - 3.0
	var dik := straal * 0.46
	var r := straal - dik * 0.5
	draw_set_transform(c, 0.0, Vector2(s, s))
	if naast:
		# as wide in every place: its length says nothing
		var hoog := maxf(m * 1.64, vk.y - 14.0)
		var pr := Rect2(0.0, -hoog * 0.5, vk.x - ring * 0.5 - 6.0, hoog)
		paneel(Rect2(pr.position + Vector2(0, 2), pr.size), Color("#D9B98C"), pr.size.y * 0.42)
		paneel(pr, Color("#FFFFFF"), pr.size.y * 0.42, Color("#E0A96A"), 2)
	draw_circle(Vector2(0, 3), straal, Color(0.3, 0.22, 0.18, 0.16), true, -1.0, true)
	if naast:
		draw_circle(Vector2.ZERO, straal * 0.6, Color("#FFFDF6"), true, -1.0, true)
	draw_arc(Vector2.ZERO, r, 0, TAU, 40, ROOD_D, dik, true)
	draw_arc(Vector2.ZERO, r, 0, TAU, 40, ROOD, dik * 0.84, true)
	for i in 4:
		var h := TAU * (float(i) + 0.5) / 4.0
		draw_arc(Vector2.ZERO, r, h - 0.3, h + 0.3, 8, Color("#F1E6DC"), dik, true)
		draw_arc(Vector2.ZERO, r, h - 0.3, h + 0.3, 8, WIT, dik * 0.84, true)
	draw_arc(Vector2.ZERO, r + dik * 0.2, PI * 1.12, PI * 1.6, 12, Color(1, 1, 1, 0.5), dik * 0.13, true)
	if naast:
		# (a number has no tail: it sits a little lower than `tekst` puts it)
		tekst(Vector2((straal + vk.x - ring * 0.5 - 8.0) * 0.5, m * 0.07), wat, m, GlijdenBord.INKT)
	else:
		var b := Vector2(minf(vk.x + 2.0, maxf(straal * 1.5, tekst_breed(wat, m) + 14.0)), m * 1.5)
		paneel(Rect2(-b * 0.5 + Vector2(0, 2), b), Color("#D9B98C"), b.y * 0.42)
		paneel(Rect2(-b * 0.5, b), Color("#FFFFFF"), b.y * 0.42, Color("#E0A96A"), 2)
		tekst(Vector2(0.0, m * 0.07), wat, m, GlijdenBord.INKT)
	draw_set_transform(Vector2.ZERO)
	if not helder:
		paneel(plek, Color("#FFFDF6", 0.55), 10.0)

# ------------------------------------------------------------------ de emmer

## The giant bucket: a little fuller after every right answer, and the third time …
func _emmer(pl: Dictionary, naam: String, t: float) -> void:
	var u: float = pl["u"]
	var as_: Vector2 = pl["emmer"]
	var m: Vector2 = pl["emmer_maat"]
	var fase := str(p.get("fase", ""))
	var vol := float(p.get("stap", 0))
	if fase == "feest" and naam != "rit":
		vol += clampf(t / 1.2, 0.0, 1.0) if naam == "juich" else (0.0 if naam == "" else 1.0)
	if naam == "emmer" or fase == "af":
		vol = 3.0
	var hoek := _golf(0.32) * 0.025
	var kl := _nu - _klop
	if kl < 1.5 and not rust():
		hoek += sin(kl * 13.0) * 0.16 * (1.0 - kl / 1.5)
	if naam == "emmer" and rust():
		# (it has tipped: the picture is the last one from the start)
		vol = 0.0
	elif naam == "emmer":
		if t < 0.7:
			hoek = sin(t * 30.0) * 0.07 * minf(1.0, t * 3.0)
		else:
			var q := clampf((t - 0.7) / 0.45, 0.0, 1.0)
			hoek = -2.25 * (1.0 - pow(1.0 - q, 2.0))
			if t > 2.5:
				hoek *= 1.0 - _zacht((t - 2.5) / 0.9)
		if t > 0.95:
			vol = 0.0
	elif fase == "af":
		vol = 0.0
	# it hangs in its handle: the handle stays under the beam, the bucket turns in it
	var spil := Vector2(0, m.y * 0.42)
	# the tap over it: it runs while the bucket fills
	var kraan := as_ + Vector2(m.x * 0.18, -5.0 * u)
	if (naam == "juich" and t < 1.2) and not rust():
		draw_rect(Rect2(kraan.x - 3.0 * u, kraan.y, 6.0 * u, m.y * 0.6), GlijdenBord.WATER)
	paneel(Rect2(kraan.x - 5.0 * u, kraan.y - 7.0 * u, 10.0 * u, 10.0 * u), Color("#9AA3B5"), 3.0)
	# a duck looks out when the child taps the bucket
	var bo := m.x * 0.5
	var on := m.x * 0.36
	var y0 := m.y * 0.24
	var y1 := m.y
	draw_set_transform(as_, hoek * 0.12, Vector2.ONE)
	var beugel := PackedVector2Array([spil + Vector2(-bo * 1.02, 0)])
	for i in 13:
		var h := PI + PI * float(i) / 12.0
		beugel.append(Vector2(cos(h) * bo * 1.02, y0 + sin(h) * y0 * 0.95))
	beugel.append(spil + Vector2(bo * 1.02, 0))
	draw_polyline(beugel, Color("#8A93A5"), 3.2 * u, true)
	draw_set_transform(as_ + spil - spil.rotated(hoek), hoek, Vector2.ONE)
	if kl < 1.5:
		var op := sin(clampf(kl / 1.5, 0.0, 1.0) * PI)
		_eend(Vector2(-m.x * 0.12, m.y * 0.30 - op * m.y * 0.17), m.x * 0.17, 0.0)
	GlijdenBord.ovaal(self, Vector2(0, y0), Vector2(bo, 7.0 * u), EMMER_KL[1])
	if vol > 0.0:
		GlijdenBord.ovaal(self, Vector2(0, y0 + 2.0 * u), Vector2(bo * 0.9, 5.0 * u * minf(1.0, 0.4 + vol * 0.25)), GlijdenBord.WATER)
	var kuip := PackedVector2Array([Vector2(-bo, y0), Vector2(bo, y0), Vector2(on, y1), Vector2(-on, y1)])
	draw_colored_polygon(kuip, EMMER_KL[0])
	var st := func(f: float) -> float: return lerpf(bo, on, f)
	for q in [[0.0, 0.10, EMMER_KL[1]], [0.9, 1.0, EMMER_KL[1]]]:
		draw_colored_polygon(PackedVector2Array([Vector2(-st.call(q[0]), lerpf(y0, y1, q[0])), Vector2(st.call(q[0]), lerpf(y0, y1, q[0])),
			Vector2(st.call(q[1]), lerpf(y0, y1, q[1])), Vector2(-st.call(q[1]), lerpf(y0, y1, q[1]))]), q[2])
	draw_colored_polygon(PackedVector2Array([Vector2(bo * 0.62, y0), Vector2(bo, y0), Vector2(on, y1), Vector2(on * 0.62, y1)]), Color(EMMER_KL[1], 0.55))
	# the window: how full it is, a stripe per right answer
	var raam := Rect2(-m.x * 0.17, lerpf(y0, y1, 0.2), m.x * 0.34, (y1 - y0) * 0.62)
	paneel(raam, EMMER_KL[2], 5.0 * u, EMMER_KL[1], maxi(2, int(1.6 * u)))
	var binnen := raam.grow(-3.0 * u)
	var hv := binnen.size.y * clampf(vol / 3.0, 0.0, 1.0)
	if hv > 1.0:
		draw_rect(Rect2(binnen.position.x, binnen.end.y - hv, binnen.size.x, hv), GlijdenBord.WATER_D)
		draw_rect(Rect2(binnen.position.x, binnen.end.y - hv, binnen.size.x, minf(hv, 2.5 * u)), GlijdenBord.WATER_L)
	for i in [1, 2]:
		var y := binnen.end.y - binnen.size.y * float(i) / 3.0
		draw_line(Vector2(binnen.position.x, y), Vector2(binnen.position.x + binnen.size.x * 0.45, y), EMMER_KL[1], 1.5 * u)
	draw_set_transform(Vector2.ZERO)

static func _zacht(q: float) -> float:
	var w := clampf(q, 0.0, 1.0)
	return w * w * (3.0 - 2.0 * w)

func _eend(c: Vector2, r: float, hoek: float) -> void:
	var m := func(x: float, y: float) -> Vector2: return c + Vector2(x, y).rotated(hoek) * r
	draw_circle(m.call(0.0, 0.25), r * 0.72, Color("#E0A91E"), true, -1.0, true)
	draw_circle(m.call(-0.04, 0.18), r * 0.68, EEND_KL, true, -1.0, true)
	draw_colored_polygon(PackedVector2Array([m.call(0.45, -0.1), m.call(1.05, -0.32), m.call(0.62, 0.42)]), EEND_KL)
	draw_circle(m.call(-0.42, -0.55), r * 0.46, EEND_KL, true, -1.0, true)
	draw_colored_polygon(PackedVector2Array([m.call(-0.76, -0.72), m.call(-1.22, -0.46), m.call(-0.72, -0.34)]), Color("#F08A3C"))
	draw_circle(m.call(-0.55, -0.64), r * 0.10, GlijdenBord.INKT, true, -1.0, true)
	draw_circle(m.call(0.12, 0.2), r * 0.3, Color("#F2BE2C"), true, -1.0, true)

## Over everybody: a wall of water comes down, ducks and all.  The last picture has
## a duck on every head.
func _eindscene(pl: Dictionary, t: float) -> void:
	var v: Vector2 = pl["maat"]
	var a := float(pl["dier"])
	var u: float = pl["u"]
	if not rust() and t > 0.9 and t < 2.7:
		# the slug of water: its front falls first, its tail follows
		var voor := v.y * pow(clampf((t - 0.9) / 0.7, 0.0, 1.0), 1.4) * 1.12
		var staart := v.y * pow(clampf((t - 1.65) / 0.8, 0.0, 1.0), 1.3) * 1.15
		var lip: Vector2 = pl["emmer"] + Vector2(-float(pl["emmer_maat"].x) * 0.5, float(pl["emmer_maat"].y) * 0.35)
		if staart < v.y:
			var rand := PackedVector2Array()
			for i in 25:
				var x := float(i) / 24.0
				# it starts at the bucket's lip and widens to the whole picture
				var breed := clampf(voor / (v.y * 0.45), 0.12, 1.0)
				var px := lerpf(lip.x, x * v.x, breed)
				rand.append(Vector2(px, maxf(lip.y, voor) + sin(x * 21.0 + _nu * 14.0) * 7.0 * u))
			if staart > 0.0:
				for i in 25:
					draw_circle(Vector2(v.x * float(i) / 24.0, staart + sin(float(i) * 1.3 + _nu * 11.0) * 5.0 * u), 8.0 * u, Color(1, 1, 1, 0.75), true, -1.0, true)
			var vlak := PackedVector2Array()
			var bo := maxf(staart, 0.0)
			var begin := lip.x - 12.0 * u if staart <= 0.0 else 0.0
			var eind := lip.x + 12.0 * u if staart <= 0.0 else v.x
			vlak.append(Vector2(begin, maxf(lip.y, bo) if staart <= 0.0 else bo))
			vlak.append(Vector2(eind, maxf(lip.y, bo) if staart <= 0.0 else bo))
			for i in range(rand.size() - 1, -1, -1):
				vlak.append(rand[i])
			if (rand[0].y - vlak[0].y) > 4.0 and not Geometry2D.triangulate_polygon(vlak).is_empty():
				draw_colored_polygon(vlak, Color(GlijdenBord.WATER_D, 0.62))
			for q in rand:
				draw_circle(q, 11.0 * u, Color(1, 1, 1, 0.95), true, -1.0, true)
	# the ducks
	var rust_ := rust()
	for i in EENDEN:
		var h1 := fmod(float(i) * 0.618 + 0.13, 1.0)
		var h2 := fmod(float(i) * 0.377 + 0.4, 1.0)
		var doel := _eend_doel(pl, i, h1, h2)
		var r := a * (0.16 if i < 4 else 0.13 + 0.05 * h2)
		if t >= EMMER or rust_:
			_eend(doel + Vector2(0, _golf(0.6, h1 * 9.0) * 1.5 * u), r, 0.0)
			continue
		var begin := 1.0 + 0.65 * h2
		if t < begin:
			continue
		var q := t - begin
		var val := 0.62
		if q < val:
			var w := q / val
			var van := Vector2(lerpf(float(pl["emmer"].x), doel.x, 0.55 + 0.45 * w), -a * 0.3)
			_eend(Vector2(van.x, lerpf(float(pl["emmer"].y), doel.y, w * w)), r, (1.0 - w) * TAU * (1.0 if i % 2 == 0 else -1.0))
		else:
			# two hops, then it sits
			var n := q - val
			var hop := 0.0
			if n < 0.36:
				hop = sin(n / 0.36 * PI) * a * 0.38
			elif n < 0.58:
				hop = sin((n - 0.36) / 0.22 * PI) * a * 0.14
			# ... and once more when the giant lands
			if t > REUS and t < REUS + 0.4:
				hop = sin((t - REUS) / 0.4 * PI) * a * (0.3 + 0.2 * h1)
			_eend(doel - Vector2(0, hop), r, sin(n * 18.0) * 0.25 * maxf(0.0, 1.0 - n * 1.6))
	_reus(pl, t)
	if not rust_ and t > REUS:
		for k in 3:
			_plons((pl["baden"][k] as Rect2).get_center() - Vector2(0, a * 0.2), t - REUS, a * 0.6, 10)
	if not rust_ and t > 1.35 and t < 2.4:
		for k in 3:
			_plons((pl["baden"][k] as Rect2).get_center() - Vector2(0, a * 0.2), t - 1.4 - 0.08 * float(k), a * 1.2, 16)

## And when everybody thinks it is over: one giant duck, plop, in the empty tray.
func _reus(pl: Dictionary, t: float) -> void:
	var b: Rect2 = pl["bak"]
	var r := minf(b.size.x * 0.36, b.size.y * 0.40)
	# (on what is left of the tray: the card may lie over its foot)
	var c := Vector2(b.get_center().x, minf(b.end.y, size.y - 3.0) - r * 0.98)
	var s := Vector2.ONE
	if not rust() and t < EMMER:
		var q := (t - REUS + 0.42) / 0.42
		if q < 0.0:
			return
		if q < 1.0:
			c.y = lerpf(-r * 1.5, c.y, q * q)
			s = Vector2(0.92, 1.1)
		else:
			# it squashes and wobbles until it is round again
			var w := t - REUS
			var d := cos(w * 19.0) * exp(-w * 4.2) * 0.42
			s = Vector2(1.0 + d, 1.0 - d)
	draw_set_transform(c + Vector2(0, r * 0.95), 0.0, s)
	_eend(Vector2(0, -r * 0.95), r, 0.0)
	draw_set_transform(Vector2.ZERO)

## Where duck `i` ends: the first four on a head, the rest in the water and beside it.
func _eend_doel(pl: Dictionary, i: int, h1: float, h2: float) -> Vector2:
	var a := float(pl["dier"])
	var u: float = pl["u"]
	if i < 3:
		for j in 3:
			if int(_vraag(j)["bad"]) == i and _nog_te_zien(j):
				return (pl["vriend"][i] as Vector2) + Vector2(-a * 0.16, -a * 1.06)
		return GlijdenBord.bad_mid(pl["baden"][i]) + Vector2(0, 4.0 * u)
	var goed := int(_vraag()["bad"])
	if i == 3:
		return (pl["land"][goed] as Vector2) + Vector2(a * 0.16, -a * 1.06)
	if i < 13:
		var k := i % 3
		var r: Rect2 = pl["baden"][k]
		var c := GlijdenBord.bad_mid(r)
		return Vector2(c.x + (h1 - 0.5) * r.size.x * 0.78, c.y + GlijdenBord.bad_straal(r).y * (0.34 + 0.3 * h2))
	if i < 18:
		var vl: Rect2 = pl["vloer"]
		return Vector2(lerpf(vl.position.x + 10.0 * u, vl.end.x - 8.0 * u, h1), vl.position.y - a * 0.12)
	# in the empty tray
	# (the middle is the giant's)
	var b: Rect2 = pl["bak"]
	b.end.y = maxf(b.position.y + 34.0 * u, minf(b.end.y, size.y))
	var kant := h1 * 0.29 if i % 2 == 0 else 1.0 - h1 * 0.29
	if b.size.y > b.size.x:
		return Vector2(lerpf(b.position.x + 16.0 * u, b.end.x - 16.0 * u, h2), lerpf(b.position.y + 18.0 * u, b.end.y - 14.0 * u, kant if i % 2 == 0 else h1 * 0.5))
	return Vector2(lerpf(b.position.x + 14.0 * u, b.end.x - 14.0 * u, kant), lerpf(b.position.y + 20.0 * u, b.end.y - 13.0 * u, h2))
