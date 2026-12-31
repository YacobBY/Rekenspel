class_name PeilglasBord
extends BordVlak
## Het peilglas — the tall picture: a glass as high as the picture allows, with
## marks in equal parts and no number at any of them; a tap over it; beside it the
## sign that says how full, and the animal of the turn with a bucket of fish.
##
## The child takes hold of the water anywhere in the glass and slides it up or
## down, or taps where it should stand: the water jumps from mark to mark, letting
## go is the answer.  Letting go at the bottom is nothing (no answer, no miss).
##
## Params (`spel.gd:bord_params`): stap, fase, gast, m (marks), peil (the mark the
## water stands at, 0 = empty), t/d or liter (the sign), vol (what a full glass
## holds, from question 2 on), label (at the water line), vis_in / vis_uit (kinds
## of fish in the glass and in the bucket), schildpad, film {soort, s}:
## mis, leeg, sip, spring, rondje, wissel, kraan, plof (the turtle).

const NACHT := Color("#123F63")
const DIEP := Color("#1D6A93")
const LICHT := Color("#46AECB")
const WATER := Color("#3FB6E3")
const WATER_D := Color("#1F86C2")
const SCHUIM := Color("#E4FAFF")
const GLAS := Color("#E9FBFF")
const INKT := Color("#3E342F")
const PAPIER := Color("#FFF7E4")
const PAPIER_D := Color("#E2BE8E")
const ROOD := Color("#E4574B")
const GEEL := Color("#FFD666")

const SPRONG_S := 0.70         ## one fish is in the air this long
const SPRONG_NA := 0.28        ## ... and the next leaves this much later
const KRAAN_S := 1.65          ## the turtle on its way through the pipe
const VAL_S := 0.32            ## ... and falling into the water
const BREED_VANAF := 560.0     ## wider than this the sign stands at the left of the glass
const PLAT := 1.8              ## ... and flatter than this too (an upright tablet is 1.55)
const WIELEN_S := 0.9          ## the next glass rolling in
const KOP_UIT := 0.85          ## the lump is at the spout: out comes a head

var _hand := -1                ## the mark under the finger, -1 = no finger
var _toon := 0.0               ## the water that is drawn, on its way to where it belongs
var _t := 0.0
var _golf := 0.0               ## how wild the surface is
var _golf_t := 0.0
var _beeldje := 0.0

# ------------------------------------------------------------------- de maten

## Where everything lies for this size of picture; `u` = 1 at 360 x 450.
func maten(v: Rect2) -> Dictionary:
	var w := v.size.x
	var h := v.size.y
	# by its WIDTH alone: an upright tablet's picture gets lower between the questions
	# and during the payoff, and the glass must not jump to another place then.  Only
	# the flat strip of a small phone on its side is wide too: there the animal has no
	# room under the sign and stood in front of the number on it.
	var breed := w > BREED_VANAF or w > h * PLAT
	var u := h / 450.0 if breed else minf(h / 450.0, w / 352.0)
	u = clampf(u, 0.45, 1.5)
	var m := maxi(1, int(p.get("m", 4)))
	var top := maxf(34.0, 60.0 * u) + 8.0 * u
	var bodem := h - maxf(20.0, 30.0 * u) - 8.0 * u
	var gw := minf(w * 0.24, h * 0.44) if breed else minf(w * 0.40, h * 0.5)
	# upright: the glass, and beside it 194 for the sign and the animal, in the middle
	var gx := w * 0.42 - gw * 0.5 if breed else maxf(w * 0.065, (w - gw - 194.0 * u) * 0.5)
	var glas := Rect2(gx, top, gw, bodem - top)
	var rx := glas.end.x + 24.0 * u
	var uit := {"u": u, "breed": breed, "m": m, "glas": glas, "stap": glas.size.y / float(m)}
	# the plate at the full mark, the sign under it, the animal under that
	var pw := minf(w - rx - 8.0, 168.0 * maxf(u, 0.72))
	uit["plaat"] = Rect2(rx, maxf(8.0, top - 17.0 * u), pw, maxf(26.0, 34.0 * u))
	var dier_h := minf(132.0 * u, h * 0.36)
	var vloer := h - maxf(8.0, 14.0 * u)
	if breed:
		var sw := minf(gx - 44.0 * u, 170.0 * u)
		uit["bord"] = Rect2(gx * 0.5 - sw * 0.5, h * 0.20, sw, 150.0 * u)
		dier_h = minf(190.0 * u, h * 0.46)
		uit["emmer"] = Vector2(rx + 52.0 * u, vloer)
		uit["emmer_h"] = 104.0 * u
		uit["dier"] = Vector2(minf(rx + 170.0 * u, w - dier_h * 0.6), vloer - 10.0 * u)
	else:
		var sy: float = (uit["plaat"] as Rect2).end.y + 12.0 * u
		uit["bord"] = Rect2(rx + (pw - 118.0 * u) * 0.5, sy, 118.0 * u,
			maxf(84.0, minf(138.0 * u, h - dier_h - sy - 26.0 * u)))
		uit["emmer"] = Vector2(rx + 34.0 * u, vloer)
		uit["emmer_h"] = 78.0 * u
		uit["dier"] = Vector2(minf(rx + 104.0 * u, w - dier_h * 0.60), vloer - 14.0 * u)
	uit["dier_h"] = dier_h
	uit["vloer"] = vloer
	return uit

func _y(k: float, q: Dictionary) -> float:
	return (q["glas"] as Rect2).end.y - k * float(q["stap"])

# ----------------------------------------------------------------- de vinger

func _vraagt() -> bool:
	return str(p.get("fase", "")) == "vraag" and int(p.get("stap", 0)) != 1

func _doelen(v: Rect2) -> Array:
	var uit: Array = []
	if not _vraagt():
		return uit
	var q := maten(v)
	var g: Rect2 = q["glas"]
	var s: float = q["stap"]
	# too flat for a finger per mark (a phone on its side): there the slide is all
	if s < 29.0:
		return uit
	for k in range(1, int(q["m"]) + 1):
		uit.append({"id": "m%d" % k, "waarde": k,
			"vak": Rect2(g.position.x, _y(k, q) - s * 0.48, g.size.x + 14.0 * float(q["u"]), s * 0.96)})
	return uit

func _grepen(v: Rect2) -> Array:
	if not _vraagt():
		return []
	var q := maten(v)
	var g: Rect2 = q["glas"]
	var half: float = float(q["stap"]) * 0.5
	return [{"id": "water", "vak": Rect2(maxf(2.0, g.position.x - 14.0), maxf(2.0, g.position.y - half),
		g.size.x + 40.0 * float(q["u"]), minf(v.size.y - 4.0, g.end.y + 14.0) - maxf(2.0, g.position.y - half))}]

func _schuif(_id: String, punt: Vector2, _van_punt: Vector2):
	var q := maten(vak())
	var k := clampi(int(round(((q["glas"] as Rect2).end.y - punt.y) / float(q["stap"]))), 0, int(q["m"]))
	if k != _hand:
		_hand = k
		queue_redraw()
	if k == 0:
		_laatste_waarde = null      # back at the bottom: the child takes it back
		return null
	return k

func laat_los(punt: Vector2) -> void:
	super(punt)
	_hand = -1
	queue_redraw()

func zet(params: Dictionary) -> void:
	super(params)
	if not _houdt.is_empty() and not _vraagt():
		_houdt = ""
	if _rustig():
		_toon = _doel()

# ------------------------------------------------------------------- de tijd

func _rustig() -> bool:
	return Ui.rust_modus()

func _film() -> String:
	return "" if str(p.get("fase", "")) == "af" else str((p.get("film", {}) as Dictionary).get("soort", ""))

func _s() -> float:
	return float((p.get("film", {}) as Dictionary).get("s", 0.0))

## The mark the water is on its way to.
func _doel() -> float:
	if _hand >= 0:
		return float(_hand)
	match _film():
		"mis": return float(int(p["film"]["peil"]))
		"leeg": return 0.0
	return float(int(p.get("peil", 0)))

func _process(delta: float) -> void:
	if p.is_empty():
		return
	var doel := _doel()
	if _rustig():
		if _toon != doel:
			_toon = doel
			queue_redraw()
		return
	if World.levendig():
		_t = fmod(_t + delta, 3600.0)
	var voor := _toon
	var m := float(maxi(1, int(p.get("m", 4))))
	# it fills quickly under the finger and runs away in half a second
	_toon = move_toward(_toon, doel, delta * m * (2.6 if doel > _toon else 1.9))
	if _toon != voor:
		_golf = maxf(_golf, 3.0)
	_golf = maxf(0.0, _golf - delta * 4.0)
	_golf_t += delta
	_beeldje += delta
	if _toon != voor or _beeldje >= 0.05:
		_beeldje = 0.0
		queue_redraw()

# ----------------------------------------------------------------- het beeld

func _teken(v: Rect2) -> void:
	var q := maten(v)
	_zee(v, q)
	var dx := 0.0
	if _film() == "wissel":
		# the full glass rolls away to the left, the next one comes in behind it
		var f := smoothstep(0.0, 1.0, clampf(_s() / WIELEN_S, 0.0, 1.0))
		dx = -f * (v.size.x * (0.75 if bool(q["breed"]) else 1.05))
		var weg := v.size.x * (0.75 if bool(q["breed"]) else 1.05)
		draw_set_transform(Vector2(dx + weg, 0.0))
		_glas(q, int(p.get("m_na", p["m"])), 0.0, [], false)
	draw_set_transform(Vector2(dx, 0.0))
	_glas(q, int(q["m"]), _toon, p.get("vis_in", []), true)
	draw_set_transform(Vector2.ZERO)
	_kraan(q)
	_plaat_vol(q)
	_bordje(q)
	_dier_en_emmer(q)
	_vliegers(q)
	_lijst(v)

## The sea behind it all: light from above, reef and sand below.
func _zee(v: Rect2, q: Dictionary) -> void:
	var u: float = q["u"]
	var w := v.size.x
	var h := v.size.y
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(w, 0), Vector2(w, h * 0.55), Vector2(0, h * 0.55)]),
		PackedColorArray([LICHT, LICHT, DIEP, DIEP]))
	draw_polygon(PackedVector2Array([Vector2(0, h * 0.55), Vector2(w, h * 0.55), Vector2(w, h), Vector2(0, h)]),
		PackedColorArray([DIEP, DIEP, NACHT, NACHT]))
	var straal := Color(1, 1, 0.92, 0.13)
	var niets := Color(1, 1, 0.92, 0.0)
	for j in 4:
		var x := w * (0.16 + 0.27 * j) + sin(_t * 0.3 + j) * 6.0 * u
		var b := (26.0 + 14.0 * (j % 2)) * u
		draw_polygon(PackedVector2Array([Vector2(x, 0), Vector2(x + b, 0),
			Vector2(x + b * 1.6 - h * 0.28, h * 0.8), Vector2(x - b * 0.7 - h * 0.28, h * 0.8)]),
			PackedColorArray([straal, straal, niets, niets]))
	# far hills and far fish
	for j in 5:
		_heuvel(Vector2(w * (0.04 + 0.25 * j), h), w * 0.17 + 14.0 * (j % 2), h * (0.24 + 0.09 * ((j * 2) % 3)),
			Color("#1B5F88") if j % 2 == 0 else Color("#1F6B95"))
	for j in 5:
		var x2 := fposmod(w * 0.31 * j + _t * (7.0 + 2.0 * (j % 3)) * u, w + 60.0) - 30.0
		# never behind the glass: it would look as if they were in it already
		var g: Rect2 = q["glas"]
		var af := clampf(maxf(g.position.x - x2, x2 - g.end.x) / (24.0 * u) - 0.8, 0.0, 1.0)
		if af > 0.0:
			_visje(Vector2(x2, h * (0.16 + 0.13 * ((j * 3) % 4))), (6.0 + 2.0 * (j % 2)) * u, Color(Color("#3A8FB3"), af))
	# the sand, with coral and weed on it
	var zand: float = float(q["vloer"]) - 26.0 * u
	draw_rect(Rect2(0, zand, w, h - zand), KamerAquarium.ZAND_D)
	draw_rect(Rect2(0, zand, w, 4.0 * u), KamerAquarium.ZAND)
	var plekken: Array = [0.02, 0.93] if not bool(q["breed"]) else [0.03, 0.12, 0.24, 0.80, 0.9, 0.97]
	for j in plekken.size():
		_wier(Vector2(w * plekken[j], zand + 6.0 * u), (92.0 + 40.0 * ((j * 2) % 3)) * u, u, j)
	if bool(q["breed"]):
		model("aquarium_koraal", Vector2(w * 0.075, zand + 22.0 * u), 96.0 * u)
		model("aquarium_waaier", Vector2(w * 0.93, zand + 14.0 * u), 104.0 * u)

## Digits have no tail: on a sign they look too high when the line is centred.
func _tekst(mid: Vector2, zin: String, maat: float) -> void:
	tekst(mid + Vector2(0, maat * 0.055), zin, maat, INKT)

func _heuvel(voet: Vector2, rx: float, ry: float, kl: Color) -> void:
	var r := PackedVector2Array()
	for j in 15:
		var a := PI * j / 14.0
		r.append(voet + Vector2(cos(a) * rx, -sin(a) * ry))
	draw_colored_polygon(r, kl)

func _visje(m: Vector2, r: float, kl: Color) -> void:
	draw_colored_polygon(PackedVector2Array([m + Vector2(r * 1.6, 0), m + Vector2(0, -r * 0.8), m + Vector2(-r, 0),
		m + Vector2(0, r * 0.8)]), kl)
	draw_colored_polygon(PackedVector2Array([m + Vector2(-r * 0.7, 0), m + Vector2(-r * 1.9, -r * 0.8),
		m + Vector2(-r * 1.9, r * 0.8)]), kl)

func _wier(voet: Vector2, hoog: float, u: float, nr: int) -> void:
	for tak in 2:
		var links := PackedVector2Array()
		var rechts: Array = []
		for j in 7:
			var f := j / 6.0
			var x := voet.x + (tak * 13.0 - 6.0) * u + sin(_t * 1.1 + nr + tak + f * 3.0) * 9.0 * u * f
			var b := 5.0 * u * (1.0 - f * 0.8)
			var y := voet.y - hoog * (1.0 - 0.3 * tak) * f
			links.append(Vector2(x - b, y))
			rechts.push_front(Vector2(x + b, y))
		links.append_array(PackedVector2Array(rechts))
		draw_colored_polygon(links, KamerAquarium.WIER if tak == 0 else KamerAquarium.WIER_D)

# ------------------------------------------------------------------- het glas

## One glass: the water at mark `peil`, the fish in it, the marks, the brass.
func _glas(q: Dictionary, m: int, peil: float, vissen: Array, echt: bool) -> void:
	var g: Rect2 = q["glas"]
	var u: float = q["u"]
	var s := g.size.y / float(maxi(1, m))
	var rand := 9.0 * u
	var lip := g.position.y - 13.0 * u
	# the glass itself: a pale panel against the dark sea
	paneel(Rect2(g.position.x - rand, lip, g.size.x + 2.0 * rand, g.end.y - lip + 10.0 * u),
		Color(GLAS, 0.30), 12.0 * u, Color(GLAS, 0.95), maxi(2, int(round(4.0 * u))))
	var y0 := g.end.y - peil * s
	if peil > 0.02:
		_water(g, y0, u, echt)
	if echt and str(p.get("fase", "")) != "":
		_in_het_water(q, g, y0, vissen)
	# the marks: all alike, one line across and a brass peg outside
	for k in range(1, m + 1):
		var y := g.end.y - k * s
		var hier: bool = echt and _hand == k
		var dik := maxf(2.0, 2.6 * u)
		draw_rect(Rect2(g.position.x - 2.0 * u, y - dik * 0.5, g.size.x + 4.0 * u, dik),
			GEEL if hier else Color(1, 1, 1, 0.8))
		var peg := Rect2(g.end.x + rand - 3.0 * u, y - 5.0 * u, 19.0 * u, 10.0 * u)
		paneel(peg, GEEL if hier else KamerAquarium.MESSING_L, 4.0 * u, KamerAquarium.MESSING_D, 1)
	# a glint down the left side
	draw_rect(Rect2(g.position.x + 5.0 * u, g.position.y + 6.0 * u, 5.0 * u, g.size.y * 0.62), Color(1, 1, 1, 0.34))
	draw_rect(Rect2(g.position.x + 14.0 * u, g.position.y + 6.0 * u, 2.0 * u, g.size.y * 0.42), Color(1, 1, 1, 0.26))
	# the brass foot on its little wheels, and the rim
	var voet := Rect2(g.position.x - 15.0 * u, g.end.y + 6.0 * u, g.size.x + 30.0 * u, 17.0 * u)
	for x in [voet.position.x + 18.0 * u, voet.end.x - 18.0 * u]:
		draw_circle(Vector2(x, voet.end.y + 1.0 * u), 8.0 * u, KamerAquarium.MESSING_D)
		draw_circle(Vector2(x, voet.end.y + 1.0 * u), 3.0 * u, KamerAquarium.MESSING_L)
	paneel(voet, KamerAquarium.MESSING, 6.0 * u, KamerAquarium.MESSING_D, 2)
	draw_rect(Rect2(voet.position + Vector2(6, 4) * u, Vector2(voet.size.x - 12.0 * u, 3.0 * u)), KamerAquarium.MESSING_L)
	paneel(Rect2(g.position.x - 13.0 * u, lip - 3.0 * u, g.size.x + 26.0 * u, 7.0 * u), KamerAquarium.MESSING_L, 3.0 * u, KamerAquarium.MESSING_D, 1)
	if echt:
		_dobber(q, y0)
		_label(q, y0)

func _water(g: Rect2, y0: float, u: float, echt: bool) -> void:
	var hoogte := _golf_hoog() * u if echt else 0.0
	var boven := PackedVector2Array()
	for j in 13:
		var f := j / 12.0
		var y := y0 + sin(f * 7.0 + _golf_t * 9.0) * hoogte + sin(f * 11.0 - _t * 2.2) * minf(1.2 * u, (g.end.y - y0) * 0.2)
		boven.append(Vector2(g.position.x - 4.0 * u + f * (g.size.x + 8.0 * u), minf(y, g.end.y - 0.5)))
	var vorm := boven.duplicate()
	vorm.append(Vector2(g.end.x + 4.0 * u, g.end.y + 3.0 * u))
	vorm.append(Vector2(g.position.x - 4.0 * u, g.end.y + 3.0 * u))
	var kls := PackedColorArray()
	for j in vorm.size():
		kls.append(WATER if j < 13 else WATER_D)
	draw_polygon(vorm, kls)
	draw_polyline(boven, SCHUIM, maxf(2.0, 4.0 * u))
	# bubbles that rise
	var diep := g.end.y - y0
	if diep > 24.0 * u:
		for j in 7:
			var f2 := fposmod(j * 0.37 + _t * (0.16 + 0.04 * (j % 3)), 1.0)
			draw_circle(Vector2(g.position.x + g.size.x * (0.12 + 0.13 * j) + sin(f2 * 9.0 + j) * 3.0 * u,
				g.end.y - 6.0 * u - f2 * (diep - 12.0 * u)), (2.0 + j % 3) * u, Color(1, 1, 1, 0.42))

func _golf_hoog() -> float:
	var a := _golf
	if _film() == "plof":
		a += 15.0 * maxf(0.0, 1.0 - (_s() - VAL_S) / 1.0) if _s() > VAL_S else 0.0
	elif _film() == "spring":
		for j in 3:
			var na_ := _s() - j * SPRONG_NA - SPRONG_S
			if na_ > 0.0:
				a += 6.0 * maxf(0.0, 1.0 - na_ / 0.5)
	return minf(a, 15.0)

## Something to take hold of: a life buoy on the water, with arrows, as long as
## there is something to slide.
func _dobber(q: Dictionary, y0: float) -> void:
	if not _vraagt() or _film() in ["mis", "leeg"]:
		return
	var g: Rect2 = q["glas"]
	var u: float = q["u"]
	var r := clampf(21.0 * u, 13.0, 27.0)
	var hupje := absf(sin(_t * 2.6)) * 5.0 * u if _hand < 0 else 0.0
	var m := Vector2(g.get_center().x, minf(y0, g.end.y - r * 0.55) - r * 0.35 - hupje)
	var dik := r * 0.62
	draw_arc(m + Vector2(0, 2.0 * u), r - dik * 0.5, 0.0, TAU, 28, Color(0, 0, 0, 0.22), dik + 3.0 * u)
	draw_arc(m, r - dik * 0.5, 0.0, TAU, 28, ROOD, dik)
	for j in 4:
		var a := TAU * j / 4.0 + PI / 4.0
		draw_arc(m, r - dik * 0.5, a - 0.34, a + 0.34, 6, Color.WHITE, dik)
	draw_arc(m, r - 1.0 * u, PI * 1.1, PI * 1.55, 8, Color(1, 1, 1, 0.55), 2.0 * u)
	var pijl := 9.0 * u
	var y1 := m.y - r - 8.0 * u - hupje * 0.6
	for j in 2:
		var y := y1 - j * pijl * 1.15
		draw_colored_polygon(PackedVector2Array([Vector2(m.x - pijl * 1.1, y), Vector2(m.x, y - pijl),
			Vector2(m.x + pijl * 1.1, y)]), Color(1, 1, 1, 0.95 - 0.4 * j))

## "? liter" at the water line, and the number once it was found.
func _label(q: Dictionary, y0: float) -> void:
	var zin := str(p.get("label", ""))
	if zin.is_empty():
		return
	var g: Rect2 = q["glas"]
	var u: float = q["u"]
	var maat := clampf(23.0 * u, 18.0, 30.0)
	var b := Vector2(tekst_breed(zin, maat) + 22.0 * u, maat + 12.0)
	var f := 1.0
	if _film() == "rondje" and _s() < 0.35:
		f = 1.0 + 0.35 * sin(_s() / 0.35 * PI)
	# under the line when there is water enough for the fish as well, else over it
	var mid := Vector2(g.get_center().x, y0 + b.y * 0.5 + 8.0 * u)
	if g.end.y - y0 < g.size.y * 0.55:
		mid.y = y0 - b.y * 0.5 - 8.0 * u
	paneel(Rect2(mid - b * 0.5 * f, b * f), Color.WHITE, 12.0, GEEL if not zin.begins_with("?") else KamerAquarium.MESSING_L, 3)
	_tekst(mid, zin, maat)

# ----------------------------------------------------------------- de vissen

func _vis_hoog(q: Dictionary, diep: float) -> float:
	return clampf(minf(diep * 0.52, (q["glas"] as Rect2).size.x * 0.29), 18.0 * float(q["u"]), 60.0)

## Where fish `j` of `n` swims now: [middle, looks left].
func _zwem(q: Dictionary, y0: float, j: int, n: int) -> Array:
	var g: Rect2 = q["glas"]
	var diep := g.end.y - y0
	var hv := _vis_hoog(q, diep)
	var fase_ := _t * (0.7 + 0.17 * j) + j * 2.3 + 0.6
	var ruim := maxf(0.0, g.size.x * 0.5 - hv * 0.66)
	var x := g.get_center().x + sin(fase_) * ruim
	var speel := maxf(0.0, diep - hv)
	var y := y0 + hv * 0.5 + speel * (float(j) + 0.55) / (float(n) + 0.1) + sin(_t * 1.3 + j * 1.9) * minf(4.0, speel * 0.1)
	if _film() == "rondje":
		# a lap of honour: round and round
		var a := _s() * TAU * 1.2 + j * TAU / float(maxi(1, n))
		var w := clampf(minf(_s(), 1.0 - _s()) * 5.0, 0.0, 1.0)
		var rond := Vector2(g.get_center().x + cos(a) * ruim, y0 + diep * 0.5 + sin(a) * speel * 0.42)
		return [Vector2(x, y).lerp(rond, w), sin(a) > 0.0 if w > 0.5 else cos(fase_) < 0.0]
	return [Vector2(x, minf(y, g.end.y - hv * 0.5)), cos(fase_) < 0.0]

func _in_het_water(q: Dictionary, g: Rect2, y0: float, vissen: Array) -> void:
	var lijst: Array = vissen
	var n := lijst.size()
	if _film() == "spring" or _film() == "kraan" or _film() == "plof":
		lijst = p.get("vis_uit", [])
		n = lijst.size()
	if n == 0:
		return
	var diep := g.end.y - y0
	for j in n:
		var na_ := 9.0
		if _film() == "spring":
			na_ = _s() - j * SPRONG_NA - SPRONG_S
		if na_ < 0.0:
			continue
		var z := _zwem(q, y0, j, n)
		var m: Vector2 = z[0]
		if na_ < 0.4:
			m = Vector2(g.get_center().x + g.size.x * 0.1, y0 + _vis_hoog(q, diep) * 0.4).lerp(m, smoothstep(0.0, 0.4, na_))
		var hv := _vis_hoog(q, diep)
		model("aquarium_vis", m + Vector2(0, hv * 0.5), hv, {"kl": int(lijst[j])}, bool(z[1]))
	# the turtle in front of them all: it is what the turn was for
	if _film() == "plof" and _s() >= VAL_S:
		_zeeschildpad(q, y0, _s() - VAL_S)
	elif bool(p.get("schildpad", false)):
		_zeeschildpad(q, y0, 9.0)

## The turtle in the glass, `na_` seconds after it fell in.
func _zeeschildpad(q: Dictionary, y0: float, na_: float) -> void:
	var g: Rect2 = q["glas"]
	var hs := _schildpad_hoog(q, y0)
	var diep := g.end.y - y0
	var x := g.get_center().x + sin(_t * 0.5) * g.size.x * 0.06
	var y := y0 + clampf(diep * 0.5, hs * 0.36, maxf(hs * 0.36, diep - hs * 0.5))
	if na_ < 0.7:
		y = lerpf(y0 + hs * 0.2, y, smoothstep(0.0, 0.7, na_)) + sin(na_ * 9.0) * 6.0 * (0.7 - na_)
	else:
		y += sin(_t * 1.1) * 3.0
	model("aquarium_schildpad", Vector2(x, y + hs * 0.5), hs, {"slag": int(_t * 1.6) % 2})

func _schildpad_hoog(q: Dictionary, y0: float) -> float:
	var g: Rect2 = q["glas"]
	return clampf((g.end.y - y0) * 0.9, 40.0 * float(q["u"]), g.size.x * 0.46)

# ------------------------------------------------------------------ de kraan

func _tuit(q: Dictionary) -> Vector2:
	var g: Rect2 = q["glas"]
	var u: float = q["u"]
	return Vector2(g.position.x + g.size.x * 0.34, g.position.y - 16.0 * u)

func _kraan(q: Dictionary) -> void:
	var u: float = q["u"]
	var t := _tuit(q)
	var hoog: float = maxf(13.0, 21.0 * u)
	var y := maxf(hoog * 0.5 + 5.0, t.y - 24.0 * u)
	var dikte := maxf(12.0, 17.0 * u)
	var schud := Vector2.ZERO
	if _film() == "kraan":
		schud = Vector2(sin(_s() * 60.0), cos(_s() * 47.0)) * 2.4 * u * clampf(_s() * 1.5, 0.2, 1.0)
	# water falls while the level is rising
	if _toon < _doel() - 0.02 or (_hand > 0 and _toon > 0.0):
		var g: Rect2 = q["glas"]
		var y0 := g.end.y - _toon * float(q["stap"])
		draw_rect(Rect2(t.x - 6.0 * u, t.y, 12.0 * u, maxf(0.0, y0 - t.y)), Color(WATER, 0.95))
		draw_rect(Rect2(t.x - 3.0 * u, t.y, 3.0 * u, maxf(0.0, y0 - t.y)), SCHUIM)
		for j in 5:
			draw_circle(Vector2(t.x + (j - 2) * 7.0 * u, y0 - absf(sin(_golf_t * 14.0 + j * 1.9)) * 8.0 * u), (2.0 + j % 2) * u, SCHUIM)
	# the turtle's head comes out first, upside down, and looks about
	if _film() == "kraan" and _s() > KOP_UIT:
		var f := clampf((_s() - KOP_UIT) / 0.25, 0.0, 1.0)
		var hk := clampf(40.0 * u, 26.0, 60.0)
		draw_set_transform(t + schud + Vector2(sin(_s() * 22.0) * 2.0 * u, lerpf(-0.6, 0.42, f) * hk), 1.0 + sin(_s() * 14.0) * 0.16)
		model("aquarium_schildpad", Vector2(0, hk * 0.5), hk, {"kop": 1})
		draw_set_transform(Vector2.ZERO)
	# pipe, elbow, spout
	var b := schud
	paneel(Rect2(Vector2(-12.0, y - dikte * 0.5) + b, Vector2(t.x + dikte * 0.6 + 12.0, dikte)), KamerAquarium.MESSING, 6.0 * u, KamerAquarium.MESSING_D, 2)
	draw_rect(Rect2(Vector2(0.0, y - dikte * 0.26) + b, Vector2(t.x, maxf(2.0, 3.0 * u))), KamerAquarium.MESSING_L)
	paneel(Rect2(Vector2(t.x - dikte * 0.62, y - dikte * 0.5) + b, Vector2(dikte * 1.24, t.y - y + dikte * 0.5)), KamerAquarium.MESSING, 5.0 * u, KamerAquarium.MESSING_D, 2)
	paneel(Rect2(Vector2(t.x - dikte * 0.82, t.y - 5.0 * u) + b, Vector2(dikte * 1.64, 7.0 * u)), KamerAquarium.MESSING_L, 3.0 * u, KamerAquarium.MESSING_D, 1)
	if _film() == "kraan" and _s() > KOP_UIT:
		var rb := dikte * (1.22 + 0.08 * sin(_s() * 30.0))
		var mb := Vector2(t.x, t.y - dikte * 0.75) + b
		draw_circle(mb, rb + 2.0, KamerAquarium.MESSING_D)
		draw_circle(mb, rb, KamerAquarium.MESSING)
		draw_circle(mb + Vector2(-rb * 0.35, -rb * 0.35), rb * 0.28, KamerAquarium.MESSING_L)
	# the red wheel on top
	paneel(Rect2(Vector2(t.x - 3.0 * u, y - dikte * 0.5 - 7.0 * u) + b, Vector2(6.0 * u, 9.0 * u)), KamerAquarium.MESSING_D, 2.0)
	paneel(Rect2(Vector2(t.x - 17.0 * u, maxf(3.0, y - dikte * 0.5 - 13.0 * u)) + b, Vector2(34.0 * u, 8.0 * u)), ROOD, 4.0 * u, Color("#B5372E"), 1)
	# something far too big in the pipe
	if _film() == "kraan" and _s() <= KOP_UIT:
		var f2 := clampf(_s() / KOP_UIT, 0.0, 1.0)
		var p0 := Vector2(-10.0, y)
		var hoek := Vector2(t.x, y)
		var m := p0.lerp(hoek, f2 / 0.8) if f2 < 0.8 else hoek.lerp(t, (f2 - 0.8) / 0.2)
		var r := dikte * (0.98 + 0.12 * sin(_s() * 30.0))
		draw_circle(m + b, r + 2.0, KamerAquarium.MESSING_D)
		draw_circle(m + b, r, KamerAquarium.MESSING)
		draw_circle(m + b + Vector2(-r * 0.3, -r * 0.4), r * 0.3, KamerAquarium.MESSING_L)

# ------------------------------------------------------- bordjes, dier, emmer

## At the full mark: "vol", and from question 2 on how much that is.
func _plaat_vol(q: Dictionary) -> void:
	var r: Rect2 = q["plaat"]
	var u: float = q["u"]
	var zin := "vol" if not p.has("vol") else "vol = %d liter" % int(p["vol"])
	var maat := clampf(21.0 * u, 18.0, 28.0)
	while maat > 13.0 and tekst_breed(zin, maat) > r.size.x - 14.0:
		maat -= 1.0
	r.size.x = minf(r.size.x, tekst_breed(zin, maat) + 26.0 * u)
	var g: Rect2 = q["glas"]
	var y := clampf(g.position.y, r.position.y + 8.0, r.end.y - 8.0)
	draw_colored_polygon(PackedVector2Array([Vector2(r.position.x + 3.0, y - 8.0 * u), Vector2(g.end.x + 22.0 * u, g.position.y),
		Vector2(r.position.x + 3.0, y + 8.0 * u)]), PAPIER_D)
	paneel(r, PAPIER, 9.0, PAPIER_D, 2)
	_tekst(r.get_center(), zin, maat)

## The sign on its post: a fraction, or a number of litres.
func _bordje(q: Dictionary) -> void:
	var r: Rect2 = q["bord"]
	var u: float = q["u"]
	var paal := maxf(7.0, 11.0 * u)
	draw_rect(Rect2(r.get_center().x - paal * 0.5, r.end.y - 4.0, paal, float(q["vloer"]) - r.end.y - 6.0 * u), KamerAquarium.MESSING_D)
	draw_rect(Rect2(r.get_center().x - paal * 0.5, r.end.y - 4.0, paal * 0.35, float(q["vloer"]) - r.end.y - 6.0 * u), KamerAquarium.MESSING)
	paneel(Rect2(r.position + Vector2(0, 4.0 * u), r.size), Color(0, 0, 0, 0.2), 13.0 * u)
	paneel(r, PAPIER, 13.0 * u, KamerAquarium.MESSING, maxi(3, int(5.0 * u)))
	var c := r.get_center()
	if p.has("liter"):
		var groot := minf(r.size.y * 0.46, 58.0 * u)
		var zin := str(int(p["liter"]))
		while groot > 22.0 and tekst_breed(zin, groot) > r.size.x - 22.0 * u:
			groot -= 1.0
		_tekst(c + Vector2(0, -r.size.y * 0.13), zin, groot)
		_tekst(c + Vector2(0, r.size.y * 0.27), "liter", maxf(18.0, 25.0 * u))
	else:
		var letter_ := r.size.y * 0.37
		_tekst(c + Vector2(0, -r.size.y * 0.225), str(int(p.get("t", 1))), letter_)
		_tekst(c + Vector2(0, r.size.y * 0.235), str(int(p.get("d", 2))), letter_)
		var streep := maxf(4.0, 6.0 * u)
		paneel(Rect2(c.x - r.size.x * 0.27, c.y - streep * 0.5, r.size.x * 0.54, streep), INKT, streep)

func _dier_en_emmer(q: Dictionary) -> void:
	var u: float = q["u"]
	var f := _film()
	var pose := "rust"
	var hup := 0.0
	if f in ["mis", "leeg", "sip"]:
		pose = "sip"
	elif f == "plof" and _s() > VAL_S:
		# a shower from the splash first, then the giggles
		pose = "tril" if _s() < 0.65 else ("blijA" if int(_s() * 6.0) % 2 == 0 else "blijB")
		hup = absf(sin((_s() - 0.65) * 7.0)) * 9.0 * u if _s() > 0.65 else 0.0
	elif str(p.get("fase", "")) == "af":
		pose = "blijB" if int(_t * 3.0) % 2 == 0 else "blijA"
		hup = absf(sin(_t * 4.0)) * 7.0 * u
	elif f in ["spring", "rondje"]:
		pose = "blijA" if int(_s() * 5.0) % 2 == 0 else "blijB"
	elif f == "kraan":
		pose = "kijk"
	elif int(_t) % 7 == 3:
		pose = "kijk"
	dier(str(p.get("gast", "hond")), (q["dier"] as Vector2) - Vector2(0, hup), float(q["dier_h"]), pose, true)
	# the bucket, with who is still in it
	var in_emmer: Array = p.get("vis_uit", [])
	if f == "spring":
		in_emmer = []
		var alle: Array = p.get("vis_uit", [])
		for j in alle.size():
			if _s() < j * SPRONG_NA:
				in_emmer.append(alle[j])
	elif f in ["kraan", "plof"]:
		in_emmer = []
	var op := 0 if f in ["mis", "leeg", "sip"] else (2 if f == "wissel" or int(_t * 1.4) % 5 == 4 else 1)
	model("aquarium_emmer", q["emmer"], float(q["emmer_h"]) * (1.0 if op == 1 else (0.935 if op == 0 else 1.05)),
		{"op": op, "vis": in_emmer, "om": int(_t * 1.4) % 2})

# ---------------------------------------------------------- wat er door de lucht gaat

func _vliegers(q: Dictionary) -> void:
	var g: Rect2 = q["glas"]
	var u: float = q["u"]
	var y0 := g.end.y - _toon * float(q["stap"])
	if _film() == "spring":
		var alle: Array = p.get("vis_uit", [])
		for j in alle.size():
			var f := (_s() - j * SPRONG_NA) / SPRONG_S
			if f > 0.0 and f < 1.0:
				_sprong(q, y0, f, int(alle[j]))
			var na_ := _s() - j * SPRONG_NA - SPRONG_S * 0.9
			if na_ > 0.0 and na_ < 0.5:
				_spat(Vector2(g.get_center().x + g.size.x * 0.1, y0), na_, 8, 0.7 * u, j)
	elif _film() == "plof":
		if _s() < VAL_S:
			var f3 := _s() / VAL_S
			var t := _tuit(q)
			var hs := _schildpad_hoog(q, y0)
			var m := Vector2(t.x, t.y + hs * 0.2).lerp(Vector2(g.get_center().x, y0), f3 * f3)
			draw_set_transform(m, 1.05 * (1.0 - f3), Vector2(1, 1) * lerpf(0.72, 1.0, f3))
			model("aquarium_schildpad", Vector2(0, hs * 0.5), hs, {"slag": 1})
			draw_set_transform(Vector2.ZERO)
		else:
			_spat(Vector2(g.get_center().x, y0), _s() - VAL_S, 22, 1.45 * u, 3)

## One fish through the air: up over the rim, a salto, and in.
func _sprong(q: Dictionary, y0: float, f: float, kl: int) -> void:
	var g: Rect2 = q["glas"]
	var u: float = q["u"]
	var van: Vector2 = (q["emmer"] as Vector2) - Vector2(0, float(q["emmer_h"]) * 0.8)
	var naar := Vector2(g.get_center().x + g.size.x * 0.1, y0)
	var top := maxf(26.0 * u, g.position.y - 30.0 * u)
	# two halves: up to just over the rim, then straight down into the glass
	var m := Vector2.ZERO
	if f < 0.55:
		var a := f / 0.55
		m = Vector2(lerpf(van.x, g.end.x - g.size.x * 0.12, a * a * 0.55 + a * 0.45), lerpf(van.y, top, 1.0 - (1.0 - a) * (1.0 - a)))
	else:
		var a2 := (f - 0.55) / 0.45
		m = Vector2(lerpf(g.end.x - g.size.x * 0.12, naar.x, sqrt(a2)), lerpf(top, naar.y, a2 * a2))
	var hv := 40.0 * u
	draw_set_transform(m, -f * TAU * 1.12)
	model("aquarium_vis", Vector2(0, hv * 0.5), hv, {"kl": kl, "hap": 1}, true)
	draw_set_transform(Vector2.ZERO)

## Drops that fly up from the water and fall again.
func _spat(m: Vector2, s: float, n: int, kracht: float, zaad: int) -> void:
	var leven := 0.95 if n > 10 else 0.5
	if s > leven:
		return
	for j in n:
		var a := -PI * (0.12 + 0.76 * fposmod(sin(j * 12.99 + zaad) * 437.5, 1.0))
		var v := (150.0 + 210.0 * fposmod(sin(j * 78.23 + zaad * 3.0) * 437.5, 1.0)) * kracht
		var d := m + Vector2(cos(a) * v * 0.62, sin(a) * v) * s + Vector2(0, 520.0 * kracht * s * s)
		draw_circle(d, (3.0 + j % 4) * kracht * (1.0 - s / leven * 0.6), SCHUIM if j % 3 != 0 else WATER)

## The brass edge of the porthole the picture is, with its rivets.
func _lijst(v: Rect2) -> void:
	var s := StyleBoxFlat.new()
	s.draw_center = false
	s.border_color = KamerAquarium.MESSING
	s.set_border_width_all(5)
	for c in [[Vector2.ZERO, 1, 1], [Vector2(v.size.x, 0), -1, 1], [Vector2(0, v.size.y), 1, -1], [v.size, -1, -1]]:
		var h: Vector2 = c[0]
		draw_colored_polygon(PackedVector2Array([h, h + Vector2(27 * c[1], 0), h + Vector2(0, 27 * c[2])]), KamerAquarium.MESSING)
	draw_style_box(s, v)
	for c in [Vector2(11, 11), Vector2(v.size.x - 11, 11), Vector2(11, v.size.y - 11), v.size - Vector2(11, 11)]:
		draw_circle(c, 4.0, KamerAquarium.MESSING_D)
		draw_circle(c - Vector2(0.6, 0.8), 2.6, KamerAquarium.MESSING_L)
