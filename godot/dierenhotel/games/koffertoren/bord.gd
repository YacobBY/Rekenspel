class_name KoffertorenBord
extends BordVlak
## De koffertoren — the tall picture: the goods lift seen from the front, a red line
## in its top, and on the belt at the foot five suitcases, each as TALL as its number.
## Tap one and it hops on the stack (tap it there and it hops back).
##
## What the child may see before the answer: the height of the lift (`85 cm`), the
## numbers on the tags and how high the stack is now.  Never a total, never what is
## still to go: one centimetre is under three units, so the last step has to be
## worked out.
##
## Four little films, all of them made here from one clock (`_ft`), so the game only
## says which one: `hoog` (it pokes over the line, bumps, everything slides back),
## `laag` (nothing fits any more: the gate tries to shut, rattles, everything back),
## `weg` (the first lift is full: the gate shuts, up it goes, what is left on the belt
## rolls away; the next question lets a higher one down) and `rit` (the second one: the
## animal jumps on the roof, up through the rock, and in the lobby the tower goes on the
## trolley with the animal on top of it).

const HOP := 0.34            ## a suitcase in the air
const MIS_T := 0.95          ## a film of a miss: the stack stands this long
const RIT_DICHT := 0.45      ## the gate is shut
const RIT_WEG := 0.7         ## ... the lift leaves
const RIT_OP := 2.6          ## ... and is upstairs
const RIT_UIT := 2.95        ## the first suitcase jumps out
const RIT_STAP := 0.2        ## ... and the next one after it
const RIT := 4.7             ## the whole ride
const WEG_VAN := 0.5         ## the first lift: the gate is shut, it leaves
const WEG_OP := 1.5          ## ... and is out of sight
const WEG_T := 1.7
const NEER := 0.7            ## the next one comes down

const INKT := Color("#4A3B33")
const KOOI := Color("#4A3A54")
const KOOI_D := Color("#3B2E46")
const LAMP := Color("#FFE2A0")
const GOED := Color("#8FD17A")
const HAL := Color("#F9E3C6")
const HAL_L := Color("#FDEFD9")
const HAL_D := Color("#EBCBA4")
const SLAB := 12.0

var _film := ""
var _ft := 0.0
var _stapel: Array = []      ## what stood in the lift when it went wrong
var _vlucht := {}            ## suitcase -> {van: Rect2, t: float}
var _t := 0.0
var _oud := 0
var _m := {}                 ## the measures of the last question, kept for the end
var _nieuw := 0.0            ## the belt brings the suitcases in
var _neer := 0.0             ## the second lift is on its way down (seconds to go)
var stil := false            ## reduced motion: no clock at all
var _pan := 0.0              ## how far the camera looks to the right (≤ 0)

# -------------------------------------------------------------------- de maten

## Everything the picture and the finger need, from its size alone.
static func maten(v: Rect2, q: Dictionary) -> Dictionary:
	var w := v.size.x
	var h := v.size.y
	var lijn := float(q.get("lijn", 85))
	var bak: Array = q.get("bak", [])
	var hoogste := 20.0
	var kleinste := INF
	for b in bak:
		hoogste = maxf(hoogste, float(b))
		kleinste = minf(kleinste, float(b))
	# (the two lifts of a turn on one scale: the second one is really higher)
	var maat: Vector2 = q.get("maat", Vector2.ZERO)
	maat = maat.max(Vector2(lijn, hoogste))
	var rechtop := h > w * 0.8
	var voet := 30.0                       # the belt
	var kop := 44.0 if rechtop else 34.0   # roof, wheel and cable
	# 1 cm (groep 4) and 5 cm (groep 5) stay too little for the eye; a large lying
	# picture may be a little larger
	var ruim := not rechtop and h > 400.0
	var top := (4.4 if ruim else 3.1) if lijn < 120.0 else (1.9 if ruim else 1.5)
	var m := {"rechtop": rechtop, "band_y": h - voet}
	if rechtop:
		var s := minf(top, (h - kop - SLAB - 16.0 - voet) / (maat.x + maat.y))
		m["s"] = s
		m["vloer"] = floorf(h - voet - maat.y * s - 16.0 - SLAB)
		m["cx"] = w * 0.5
		m["band_x"] = 0.0
		m["band_b"] = w
	else:
		# (on a flat picture the smallest suitcase still has to carry its number)
		m["s"] = minf(minf(top, (h - kop - voet - 4.0) / maxf(lijn, hoogste)),
			maxf((h - kop - voet - 4.0) / maxf(maat.x, maat.y), 22.0 / kleinste))
		m["vloer"] = h - voet
		m["cx"] = w * 0.25
		m["band_x"] = w * 0.45
		m["band_b"] = w * 0.55
	var steek: float = (float(m["band_b"]) - 10.0) / float(maxi(1, bak.size()))
	m["steek"] = steek
	m["kb"] = floorf(minf(steek - 6.0, 92.0 if ruim else 78.0))
	m["kw"] = float(m["kb"]) + 32.0
	m["dier"] = clampf(float(m["vloer"]) * 0.34, 48.0, 104.0)
	return m

## Suitcase `i` on the belt.
static func op_de_band(m: Dictionary, bak: Array, i: int) -> Rect2:
	var hoog: float = float(bak[i]) * float(m["s"])
	var b: float = m["kb"]
	var x: float = float(m["band_x"]) + 5.0 + float(m["steek"]) * (float(i) + 0.5) - b * 0.5
	return Rect2(x, float(m["band_y"]) - hoog, b, hoog)

## The `k`-th suitcase of `erin` in the lift, on the one that was in it.
static func in_de_lift(m: Dictionary, q: Dictionary, erin: Array, k: int) -> Rect2:
	var s: float = m["s"]
	var y: float = float(m["vloer"]) - float(q.get("vast", 0)) * s
	for j in k + 1:
		y -= float(q["bak"][int(erin[j])]) * s
	return Rect2(float(m["cx"]) - float(m["kb"]) * 0.5, y, m["kb"], float(q["bak"][int(erin[k])]) * s)

static func _waar(m: Dictionary, q: Dictionary, erin: Array, i: int) -> Rect2:
	var k := erin.find(i)
	return op_de_band(m, q["bak"], i) if k < 0 else in_de_lift(m, q, erin, k)

# ------------------------------------------------------------------- de vinger

func _doelen(v: Rect2) -> Array:
	var uit: Array = []
	if str(p.get("fase", "")) != "vraag":
		return uit
	var m := maten(v, p)
	var erin: Array = p.get("erin", [])
	for i in (p["bak"] as Array).size():
		if erin.has(i):
			continue
		var r := op_de_band(m, p["bak"], i)
		# a low one takes a finger over it too
		var hoog := maxf(r.size.y, 48.0)
		uit.append({"id": "k%d" % i, "waarde": i,
			"vak": Rect2(r.position.x, r.end.y - hoog, r.size.x, hoog + 12.0)})
	for k in erin.size():
		uit.append({"id": "terug%d" % int(erin[k]), "waarde": int(erin[k]), "vak": in_de_lift(m, p, erin, k)})
	return uit

# --------------------------------------------------------------------- de tijd

func _ready() -> void:
	set_process(true)

## What stands in the lift in the picture now.
func _erin() -> Array:
	if _film in ["hoog", "laag"] and _ft < MIS_T:
		return _stapel
	return p.get("erin", [])

func zet(params: Dictionary) -> void:
	var eerst := p.is_empty()
	var ander := not eerst and int(p.get("nr", 0)) != int(params.get("nr", 0))
	var voor := _erin().duplicate() if not eerst else []
	super(params)
	stil = bool(p.get("rust", false))
	if eerst or ander:
		_nieuw = 0.0 if stil or not (p.get("erin", []) as Array).is_empty() else 0.8
	if ander:
		# the next lift with its own belt: nothing of the last one flies there
		_film = ""
		_ft = 0.0
		_vlucht.clear()
		_neer = 0.0 if stil else NEER
	if eerst or ander:
		return
	# the child goes on before the last film is out
	if _film in ["hoog", "laag"] and not (p.get("erin", []) as Array).is_empty():
		voor = _erin().duplicate()
		_film = ""
	_wissel(voor, _erin())

## Every suitcase that got another place flies there.
func _wissel(voor: Array, na: Array) -> void:
	if stil or size.x < 16.0 or str(voor) == str(na):
		return
	var m := maten(vak(), p)
	for i in (p["bak"] as Array).size():
		var a := _waar(m, p, voor, i)
		var b := _waar(m, p, na, i)
		if a.position.distance_to(b.position) > 0.5:
			var los: Dictionary = _vlucht.get(i, {})
			_vlucht[i] = {"van": _in_de_lucht(los, a) if not los.is_empty() else a, "t": 0.0,
				"boog": voor.has(i) != na.has(i)}

## The film of a miss: `stapel` is what stood in the lift.
func film_mis(soort: String, stapel: Array) -> void:
	var voor := _erin().duplicate()
	_film = soort
	_ft = 0.0
	_stapel = stapel.duplicate()
	_wissel(voor, _erin())

func film_weg(vanaf := 0.0) -> void:
	_film_op("weg", vanaf)

func film_rit(vanaf := 0.0) -> void:
	_film_op("rit", vanaf)

func _film_op(welke: String, vanaf: float) -> void:
	_film = welke
	_ft = vanaf
	_vlucht.clear()
	queue_redraw()

func _process(dt: float) -> void:
	if p.is_empty():
		return
	if stil:
		# reduced motion: the wrong stack stands there for a moment and is gone
		if _film in ["hoog", "laag"]:
			_ft += dt
			if _ft >= MIS_T:
				_film = ""
				queue_redraw()
		return
	_t += dt
	var druk := not _vlucht.is_empty() or _nieuw > 0.0 or _neer > 0.0
	for i in _vlucht.keys():
		_vlucht[i]["t"] = float(_vlucht[i]["t"]) + dt
		if float(_vlucht[i]["t"]) >= HOP:
			_vlucht.erase(i)
	_nieuw = maxf(0.0, _nieuw - dt)
	_neer = maxf(0.0, _neer - dt)
	if _film != "":
		druk = true
		var was := _ft
		_ft += dt
		if _film in ["hoog", "laag"]:
			if was < MIS_T and _ft >= MIS_T:
				_wissel(_stapel, p.get("erin", []))
			elif _ft > MIS_T + HOP:
				_film = ""
	# at rest a few pictures a second are plenty
	var nu := int(_t * 14.0)
	if druk or (nu != _oud and World.levendig()):
		_oud = nu
		queue_redraw()

static func _zacht(t: float) -> float:
	var q := clampf(t, 0.0, 1.0)
	return q * q * (3.0 - 2.0 * q)

static func _deel(t: float, van: float, tot: float) -> float:
	return clampf((t - van) / maxf(0.001, tot - van), 0.0, 1.0)

func _in_de_lucht(vl: Dictionary, naar: Rect2) -> Rect2:
	var t := _zacht(float(vl["t"]) / HOP)
	var van: Rect2 = vl["van"]
	var o := van.position.lerp(naar.position, t)
	if bool(vl.get("boog", true)):
		o.y -= sin(t * PI) * minf(46.0, 20.0 + absf(van.position.x - naar.position.x) * 0.25)
	return Rect2(o, naar.size)

# ------------------------------------------------------------------ het beeld

func _teken(v: Rect2) -> void:
	var fase := str(p.get("fase", ""))
	var m := maten(v, p)
	_pan = 0.0
	if fase == "vraag" or _film == "weg":
		_m = m
	elif bool(m["rechtop"]) and not _m.is_empty() and is_equal_approx(float(_m.get("cx", 0.0)), float(m["cx"])):
		# the card with its ✓ is taller, so the picture ends sooner: the same picture,
		# cut off at the foot — it does not jump at the moment the lift is full
		m = _m.duplicate()
		m["vloer"] = minf(float(m["vloer"]), v.size.y - 14.0)
	if _film == "rit" or fase == "af":
		_rit(v, m, _ft if _film == "rit" else RIT)
	else:
		_vraag(v, m)
	# the frame of the picture
	_pan = 0.0
	_tf(Vector2.ZERO)
	var s := StyleBoxFlat.new()
	s.draw_center = false
	s.set_corner_radius_all(3)
	s.set_border_width_all(4)
	s.border_color = Color("#8A6A6E")
	draw_style_box(s, v)

func _vraag(v: Rect2, m: Dictionary) -> void:
	var erin := _erin()
	var mis := _film in ["hoog", "laag"] and _ft < MIS_T
	# after the landing: a bump, dying out
	var klap := _deel(_ft, HOP, MIS_T) if mis else 0.0
	var schud := sin(_ft * 52.0) * 4.0 * (1.0 - klap) if mis and klap > 0.0 and not stil else 0.0
	_kelder(v, m, 0.0)
	var pose := "rust"
	var hup := 0.0
	# the first lift leaves, the second one comes down: `op` is how far over its place
	var weg := _film == "weg"
	var ver := float(m["vloer"]) + 60.0
	var op := 0.0
	if weg:
		op = ver * pow(_deel(_ft, WEG_VAN, WEG_OP), 2.0)
	elif _neer > 0.0:
		op = ver * pow(_neer / NEER, 2.0)
	if mis and (klap > 0.0 or stil):
		pose = "sip"
	elif weg:
		pose = "blijA" if stil or int(_ft * 6.0) % 2 == 0 else "blijB"
		hup = 0.0 if stil else absf(sin(_ft * 8.0)) * 9.0
	elif not stil and fmod(_t, 5.0) > 4.4:
		pose = "kijk"
	_gast(_dier_plek(m) - Vector2(0.0, hup), m["dier"], pose)
	if not weg:
		_maatlat(m)
	var dicht := 0.0
	if weg:
		dicht = _zacht(_deel(_ft, 0.1, WEG_VAN - 0.05))
	if mis and _film == "laag" and not stil:
		# the gate wants to shut, and springs open again: twice
		dicht = 0.62 * absf(sin(clampf(klap, 0.0, 1.0) * PI * 2.0))
	_kabel(m, float(m["vloer"]) - op - float(p["lijn"]) * float(m["s"]) - 30.0)
	if op < ver:
		_kooi(m, Vector2(float(m["cx"]) + schud * 0.4, float(m["vloer"]) - op), 1.0, dicht, erin, schud,
			"raak" if weg else (_film if mis and klap > 0.0 else ""))
	_lopende_band(m, 0.0)
	# the suitcases on the belt, and over everything what is in the air
	var los: Array = []
	for i in (p["bak"] as Array).size():
		if _vlucht.has(i):
			los.append(i)
		elif not erin.has(i):
			var r := op_de_band(m, p["bak"], i)
			if _nieuw > 0.0:
				r.position.x += float(v.size.x) * 0.9 * pow(clampf(_nieuw / 0.8, 0.0, 1.0), 1.6)
			elif weg:
				r.position.x -= float(v.size.x) * pow(_deel(_ft, WEG_VAN + 0.2, WEG_T), 1.6)
			_wiebel(r, i)
	for i in los:
		_koffer(_in_de_lucht(_vlucht[i], _waar(m, p, erin, i)), i, int(p["bak"][i]))
	if mis and _film == "hoog" and klap > 0.0 and klap < 0.75:
		_boem(Vector2(m["cx"], float(m["vloer"]) - float(p["lijn"]) * float(m["s"]) - 14.0), klap)

## Every drawing goes through here, so the camera can look aside.
func _tf(o: Vector2, hoek := 0.0, maat := Vector2.ONE) -> void:
	draw_set_transform(o + Vector2(_pan, 0.0), hoek, maat)

## An animal in any pose at the size and on the feet of its resting one (`BordVlak.dier`
## fits every pose to the same height, so a hanging head would make it grow).
func _beest(rust, pl, voet: Vector2, hoog: float, spiegel := false) -> void:
	if rust == null or pl == null:
		return
	var f := hoog / float(rust.h)
	var o := voet + (Vector2(pl.dx, pl.dy) - Vector2(float(rust.dx) + rust.w * 0.5, rust.dy + rust.h)) * f
	var mt := Vector2(pl.w, pl.h) * f
	if spiegel:
		# (a negative width mirrors the picture; its place stays the LEFT edge)
		draw_texture_rect(pl.tex, Rect2(Vector2(2.0 * voet.x - o.x - mt.x, o.y), Vector2(-mt.x, mt.y)), false)
	else:
		draw_texture_rect(pl.tex, Rect2(o, mt), false)

func _gast(voet: Vector2, hoog: float, pose: String) -> void:
	var g := State.gast_van(str(p.get("gast", "")))
	var kind := str(g.get("kind", "hond")) if not g.is_empty() else "hond"
	var acc = g.get("accessoires", []) if not g.is_empty() else []
	_beest(Art.dier(kind, "rust", 6, acc), Art.dier(kind, pose, 6, acc), voet, hoog)

func _piccolo(voet: Vector2, hoog: float, pose: String) -> void:
	var o := {"pose": "rust", "pak": "piccolo", "vacht": "vos_pool"}
	var q := o.duplicate()
	q["pose"] = pose
	_beest(World.plaat("gast_vos", 6, o, 0), World.plaat("gast_vos", 6, q, 0), voet, hoog, true)

func _dier_plek(m: Dictionary) -> Vector2:
	var links: float = float(m["cx"]) - float(m["kw"]) * 0.5 - 8.0
	return Vector2(links * 0.5 + 2.0, float(m["vloer"]) + 3.0)

## One suitcase at a time stirs on the belt — as if there is somebody in it.
func _wiebel(r: Rect2, i: int) -> void:
	var hoek := 0.0
	var kier := 0.0
	if not stil and World.levendig():
		var ronde := int(_t / 1.9)
		var t := fmod(_t, 1.9)
		if ronde % (p["bak"] as Array).size() == i and t < 0.7:
			hoek = sin(t * 27.0) * 0.045 * (1.0 - t / 0.7)
			if ronde % 3 == 2:
				kier = sin(t / 0.7 * PI)
	_tf(Vector2(r.get_center().x, r.end.y), hoek)
	_koffer(Rect2(-r.size.x * 0.5, -r.size.y, r.size.x, r.size.y), i, int(p["bak"][i]), kier)
	_tf(Vector2.ZERO)

# ----------------------------------------------------------------- een koffer

## Suitcase number `i` (its colour goes with its place on the belt, never with its
## number), `r` = exactly as tall as it is.  `i` −1: the old trunk that was in already.
func _koffer(r: Rect2, i: int, getal: int, kier := 0.0) -> void:
	var stijl: int = 7 if i < 0 else (i + int(p.get("zaad", 0))) % 7
	var kl: Color = KamerKelder.KOFFERS[stijl][0]
	var riem: Color = KamerKelder.KOFFERS[stijl][1]
	var h := r.size.y
	var b := r.size.x
	paneel(r, riem.darkened(0.25), 6.0)
	var lijf := r.grow(-1.8)
	paneel(lijf, kl, 5.0)
	# block shading: light on top, shadow at the foot, a darker side
	draw_rect(Rect2(lijf.position + Vector2(4, 1.4), Vector2(lijf.size.x - 8, minf(4.0, h * 0.12))), kl.lightened(0.38))
	draw_rect(Rect2(lijf.position + Vector2(3, lijf.size.y - minf(6.0, h * 0.16)), Vector2(lijf.size.x - 6, minf(5.0, h * 0.14))), kl.darkened(0.16))
	draw_rect(Rect2(lijf.end.x - 5.0, lijf.position.y + 5.0, 4.0, maxf(0.0, lijf.size.y - 10.0)), kl.darkened(0.1))
	if h > 34.0:
		_stof(lijf, stijl, kl)
	# somebody looks out
	if kier > 0.05 and h > 58.0:
		var spleet := Rect2(lijf.position + Vector2(5, 3), Vector2(lijf.size.x - 10, 11.0 * kier))
		draw_rect(spleet, Color("#2E2333"))
		if kier > 0.5:
			for kant in [-6.0, 6.0]:
				draw_circle(spleet.get_center() + Vector2(kant, 0.5), 3.6, Color.WHITE)
				draw_circle(spleet.get_center() + Vector2(kant + 1.0, 1.0), 1.8, Color("#2E2333"))
	# two straps with a buckle, brass corners
	for kant in [0.13, 0.87]:
		var x := r.position.x + b * float(kant)
		draw_rect(Rect2(x - 3.5, r.position.y + 1.0, 7.0, h - 2.0), riem)
		draw_rect(Rect2(x - 3.5, r.position.y + 1.0, 2.0, h - 2.0), riem.lightened(0.18))
		var gy := r.position.y + minf(h * 0.5, 16.0)
		draw_rect(Rect2(x - 4.5, gy - 3.0, 9.0, 6.0), KamerKelder.MESSING)
		draw_rect(Rect2(x - 2.0, gy - 1.2, 4.0, 2.4), riem.darkened(0.2))
	var hk := minf(8.0, h * 0.22)
	for hx in [r.position.x, r.end.x - hk]:
		for hy in [r.position.y, r.end.y - hk]:
			paneel(Rect2(hx, hy, hk, hk), KamerKelder.MESSING, 2.5, KamerKelder.MESSING_D, 1)
	# its handle, and its tag with how tall it is
	var mid := r.get_center()
	if h > 50.0:
		var g := Rect2(mid.x - 13.0, r.position.y + 7.0, 26.0, 9.0)
		paneel(g, riem.darkened(0.15), 4.0)
		draw_rect(Rect2(g.position + Vector2(4, 4), Vector2(18, 5)), kl.darkened(0.12))
		mid.y = minf(mid.y + minf(6.0, (h - 50.0) * 0.3), r.position.y + 48.0)
		draw_line(Vector2(mid.x, g.end.y - 1.0), Vector2(mid.x, mid.y - 12.0), TAG_TOUW, 1.6)
	var letter_h := clampf(h - 14.0, 18.0, 25.0)
	var br := maxf(34.0, tekst_breed(str(getal), letter_h) + 12.0)
	var kaartje := Rect2(mid.x - br * 0.5, mid.y - (letter_h + 3.0) * 0.5, br, letter_h + 3.0)
	paneel(kaartje, KamerKelder.TAG, 5.0, riem, 2)
	_getal(kaartje.get_center(), str(getal), letter_h)

const TAG_TOUW := Color("#F7EBD6")

## The cloth of a suitcase: stripes, dots, a check — so each is somebody's own.
func _stof(l: Rect2, stijl: int, kl: Color) -> void:
	var licht := Color(kl.lightened(0.24), 0.75)
	var b0 := l.position.x + l.size.x * 0.22
	var b1 := l.position.x + l.size.x * 0.78
	match stijl:
		1, 5:
			var y := l.position.y + 12.0
			var n := 0
			while y < l.end.y - 9.0:
				for k in 3:
					var x := lerpf(b0 + 5.0, b1 - 5.0, (float(k) + (0.5 if n % 2 else 0.0)) / 2.5)
					if x < b1 - 2.0:
						draw_circle(Vector2(x, y), 2.4, licht)
				y += 10.0
				n += 1
		2, 4:
			for k in 3:
				draw_rect(Rect2(lerpf(b0, b1, (float(k) + 0.35) / 3.0), l.position.y + 7.0, 3.6, l.size.y - 14.0), licht)
		3:
			var y2 := l.position.y + 12.0
			while y2 < l.end.y - 10.0:
				draw_rect(Rect2(b0, y2, b1 - b0, 3.2), licht)
				y2 += 11.0
		6:
			# a sticker from the sea
			if l.size.y > 60.0:
				draw_circle(Vector2(b1 - 8.0, l.end.y - 15.0), 7.0, KamerKelder.TAG)
				draw_circle(Vector2(b1 - 8.0, l.end.y - 15.0), 4.6, KamerKelder.KOFFERS[4][0])
		0:
			if l.size.y > 60.0:
				var c := Vector2(b0 + 8.0, l.end.y - 15.0)
				draw_circle(c, 7.0, KamerKelder.TAG)
				draw_colored_polygon(PackedVector2Array([c + Vector2(0, -5), c + Vector2(4.6, 3), c + Vector2(-4.6, 3)]), KamerKelder.KOFFERS[2][0])

# --------------------------------------------------------------------- de lift

## The cage with its floor's middle on `o`, `z` times its size.  `dicht` = how far the
## gate is shut, `wat` = `hoog` / `laag` while it bumps, `raak` when it is full.
func _kooi(m: Dictionary, o: Vector2, z: float, dicht: float, erin: Array, schud := 0.0, wat := "",
		leeg := 0, val := 0.0) -> void:
	var s: float = m["s"]
	var kw: float = m["kw"]
	var kb: float = m["kb"]
	var hoog := float(p["lijn"]) * s
	var dak := -hoog - 12.0
	_tf(o, 0.0, Vector2(z, z))
	# the inside, with a lattice at the back and light from above
	draw_rect(Rect2(-kw * 0.5, dak, kw, -dak), KOOI)
	draw_colored_polygon(PackedVector2Array([Vector2(-16, dak), Vector2(16, dak), Vector2(kw * 0.5, 0), Vector2(-kw * 0.5, 0)]), Color(LAMP, 0.10))
	var y := -14.0
	while y > dak + 6.0:
		draw_rect(Rect2(-kw * 0.5, y, kw, 1.6), KOOI_D)
		y -= 22.0
	for k in 5:
		draw_rect(Rect2(lerpf(-kw * 0.5, kw * 0.5, (float(k) + 0.5) / 5.0) - 0.8, dak, 1.6, -dak), KOOI_D)
	# what is in it: from the bottom up, a wrong one leaning a little
	# (`leeg` = how many went out at the bottom already, `val` = how far the rest still
	# has to drop)
	var yy := -val
	var rij: Array = []
	if int(p.get("vast", 0)) > 0:
		rij.append(-1)
	rij.append_array(erin)
	for k in range(leeg, rij.size()):
		var i := int(rij[k])
		var cm := int(p["vast"]) if i < 0 else int(p["bak"][i])
		var h := float(cm) * s
		yy -= h
		if _vlucht.has(i):
			continue
		var scheef := schud * (float(k + 1) / float(rij.size())) * (0.0 if i < 0 else 1.0)
		_koffer(Rect2(-kb * 0.5 + scheef, yy, kb, h), i, cm)
	_tf(o, 0.0, Vector2(z, z))
	# the gate: two halves of crossed bars
	if dicht > 0.01:
		for kant in [-1.0, 1.0]:
			var breed: float = kw * 0.5 * dicht
			var x0: float = -kw * 0.5 if kant < 0.0 else kw * 0.5 - breed
			draw_rect(Rect2(x0, dak, breed, -dak), Color(KOOI_D, 0.25))
			var ruit := 26.0
			var ry := dak
			while ry < -2.0:
				var tot := minf(ry + ruit, 0.0)
				draw_line(Vector2(x0, ry), Vector2(x0 + breed, tot), KamerKelder.MESSING_D, 2.4)
				draw_line(Vector2(x0 + breed, ry), Vector2(x0, tot), KamerKelder.MESSING, 2.4)
				ry += ruit
			var rand: float = x0 + breed - 5.0 if kant < 0.0 else x0
			draw_rect(Rect2(rand, dak, 5.0, -dak), KamerKelder.MESSING)
			draw_rect(Rect2(rand, dak * 0.5 - 8.0, 5.0, 16.0), KamerKelder.ROOD)
	# the red line: this high
	var rood: Color = KamerKelder.ROOD
	if wat == "raak":
		rood = GOED
	elif wat == "hoog" and int(_ft * 14.0) % 2 == 0:
		rood = Color.WHITE
	var ly := -hoog
	draw_rect(Rect2(-kw * 0.5 - 10.0, ly - 2.0, kw + 20.0, 4.0), rood)
	draw_rect(Rect2(-kw * 0.5 - 10.0, ly - 2.0, kw + 20.0, 1.4), rood.lightened(0.35))
	# posts, floor and roof
	for x in [-kw * 0.5 - 8.0, kw * 0.5]:
		draw_rect(Rect2(x, dak, 8.0, -dak), KamerKelder.MESSING)
		draw_rect(Rect2(x, dak, 2.4, -dak), KamerKelder.MESSING.lightened(0.3))
		draw_rect(Rect2(x + 6.0, dak, 2.0, -dak), KamerKelder.MESSING_D)
	for kant in [-1.0, 1.0]:
		draw_colored_polygon(PackedVector2Array([Vector2(kant * (kw * 0.5 + 10.0), ly - 6.0),
			Vector2(kant * (kw * 0.5 + 10.0), ly + 6.0), Vector2(kant * (kw * 0.5 - 1.0), ly)]), rood)
	var fl := Rect2(-kw * 0.5 - 12.0, 0.0, kw + 24.0, SLAB)
	paneel(fl, KamerKelder.STAAL_D, 3.0)
	var sx := fl.position.x + 3.0
	while sx < fl.end.x - 9.0:
		draw_colored_polygon(PackedVector2Array([Vector2(sx, SLAB - 2.0), Vector2(sx + 7.0, SLAB - 2.0),
			Vector2(sx + 11.0, 3.0), Vector2(sx + 4.0, 3.0)]), KamerKelder.MESSING)
		sx += 15.0
	var bult := -4.0 * sin(_deel(_ft, HOP, HOP + 0.25) * PI) if wat == "hoog" else 0.0
	var dk := Rect2(-kw * 0.5 - 14.0, dak - 14.0 + bult, kw + 28.0, 15.0)
	paneel(dk, KamerKelder.ROOD, 5.0, Color("#B94A48"), 2)
	draw_rect(Rect2(dk.position + Vector2(5, 2.6), Vector2(dk.size.x - 10, 2.6)), KamerKelder.ROOD.lightened(0.35))
	# the lamp in the roof: gold, green when it is full
	draw_circle(Vector2(0, dk.end.y), 6.5, Color("#B94A48"))
	draw_circle(Vector2(0, dk.end.y), 4.6, GOED if wat == "raak" else LAMP)
	# the wheel
	var wy := dk.position.y - 9.0
	draw_circle(Vector2(0, wy), 11.0, KamerKelder.STAAL_D)
	draw_circle(Vector2(0, wy), 8.6, KamerKelder.STAAL_L)
	var draai := 0.0 if stil else (_ft * 9.0 if _film in ["rit", "weg"] else 0.4)
	for k in 3:
		var r := Vector2.from_angle(draai + TAU * float(k) / 3.0) * 8.0
		draw_line(Vector2(0, wy), Vector2(0, wy) + r, KamerKelder.STAAL_D, 2.0)
	draw_circle(Vector2(0, wy), 2.8, KamerKelder.MESSING)
	_tf(Vector2.ZERO)

## How high the lift is, beside it: from its floor to the red line, with the number on
## a plate.  No marks on it: it is no ruler.
func _maatlat(m: Dictionary) -> void:
	var y0: float = m["vloer"]
	var y1 := y0 - float(p["lijn"]) * float(m["s"])
	var x: float = float(m["cx"]) + float(m["kw"]) * 0.5 + 8.0
	var tot: float = size.x if bool(m["rechtop"]) else float(m["band_x"])
	var mid := (x + tot) * 0.5 - 1.0
	for q in [0.0, 1.0, 2.0, 3.0, 4.0, 5.0]:
		var a := lerpf(x + 4.0, mid + 12.0, float(q) / 6.0)
		draw_rect(Rect2(a, y1 - 1.5, 6.0, 3.0), KamerKelder.ROOD)
	draw_rect(Rect2(mid - 2.0, y1 + 4.0, 4.0, y0 - y1 - 8.0), KamerKelder.TAG)
	for q in [[y1 + 1.0, 1.0], [y0 - 1.0, -1.0]]:
		draw_colored_polygon(PackedVector2Array([Vector2(mid, q[0]), Vector2(mid - 8.0, q[0] + 13.0 * q[1]),
			Vector2(mid + 8.0, q[0] + 13.0 * q[1])]), KamerKelder.TAG)
	var zin := "%d cm" % int(p["lijn"])
	var maat := 26.0
	while maat > 18.0 and tekst_breed(zin, maat) + 18.0 > tot - x - 4.0:
		maat -= 1.0
	var b := tekst_breed(zin, maat) + 18.0
	var bord := Rect2(mid - b * 0.5, (y0 + y1) * 0.5 - (maat + 14.0) * 0.5, b, maat + 14.0)
	paneel(Rect2(bord.position + Vector2(0, 3), bord.size), Color(0.15, 0.1, 0.15, 0.35), 8.0)
	paneel(bord, KamerKelder.TAG, 8.0, KamerKelder.ROOD, 3)
	_getal(bord.get_center(), zin, maat)

## A number, a little bolder than the letter it is written in and right in the middle.
func _getal(mid: Vector2, zin: String, maat: float) -> void:
	var f := letter()
	var k := int(maat)
	var b := f.get_string_size(zin, HORIZONTAL_ALIGNMENT_LEFT, -1, k)
	var o := mid + Vector2(-b.x * 0.5, maat * 0.355)
	draw_string_outline(f, o, zin, HORIZONTAL_ALIGNMENT_LEFT, -1, k, 1, INKT)
	draw_string(f, o, zin, HORIZONTAL_ALIGNMENT_LEFT, -1, k, INKT)

func _boem(o: Vector2, t: float) -> void:
	var g := 8.0 + 26.0 * t
	for k in 7:
		var r := Vector2.from_angle(PI + PI * float(k) / 6.0)
		draw_line(o + r * g, o + r * (g + 11.0 * (1.0 - t)), Color(LAMP, 1.0 - t), 4.0)

# ------------------------------------------------------------------- de kelder

func _stenen(r: Rect2, licht: Color, donker: Color, steen := Vector2(34, 15)) -> void:
	var rij := 0
	var y := r.position.y
	while y < r.end.y:
		var x := r.position.x - (steen.x * 0.5 if rij % 2 else 0.0)
		var kol := 0
		while x < r.end.x:
			var toeval := posmod(rij * 7 + kol * 13 + (rij * kol) % 5, 6)
			if toeval < 3:
				var a := Rect2(x + 1.0, y + 1.0, steen.x - 2.0, steen.y - 2.0).intersection(r)
				if a.size.x > 1.0 and a.size.y > 1.0:
					draw_rect(a, licht if toeval < 2 else donker)
			x += steen.x
			kol += 1
		y += steen.y
		rij += 1

func _schacht(m: Dictionary, y0: float, y1: float) -> void:
	var b: float = float(m["kw"]) + 44.0
	var x: float = float(m["cx"]) - b * 0.5
	draw_rect(Rect2(x - 5.0, y0, b + 10.0, y1 - y0), KamerKelder.NIS_D)
	draw_rect(Rect2(x, y0, b, y1 - y0), Color("#2E2536"))
	for q in [x + 2.0, x + b - 6.0]:
		draw_rect(Rect2(q, y0, 4.0, y1 - y0), KamerKelder.STAAL_D)

## The cable, from the wheel up out of the picture.
func _kabel(m: Dictionary, y: float) -> void:
	draw_rect(Rect2(float(m["cx"]) - 1.5, -4.0, 3.0, maxf(0.0, y + 4.0)), KamerKelder.STAAL_L)

## One vault from `x`, `b` wide: rock over it, a ring of stones that touch each other.
func _gewelf(o: Vector2, x: float, b: float, ry: float) -> void:
	_tf(o)
	var pt := func(h: float, af: float) -> Vector2:
		return Vector2(x + b * 0.5 + cos(h) * (b * 0.5 - af), ry - sin(h) * (ry - 14.0 - af))
	# (in two halves: a sky over a round arch is no convex shape)
	for kant in [0, 1]:
		var rots := PackedVector2Array([Vector2(x + b * (1.0 - kant), 0.0)])
		for k in 9:
			rots.append(pt.call(PI * 0.5 * (float(k) / 8.0 + kant), 0.0))
		if kant == 0:
			rots.append(Vector2(x + b * 0.5, 0.0))
		else:
			rots.insert(1, Vector2(x + b * 0.5, 0.0))
		draw_colored_polygon(rots, KamerKelder.ROTS)
	for k in 15:
		var p0: Vector2 = pt.call(PI * float(k) / 15.0, 3.0)
		var p1: Vector2 = pt.call(PI * float(k + 1) / 15.0, 3.0)
		var l := p0.distance_to(p1)
		_tf(o + (p0 + p1) * 0.5, (p0 - p1).angle())
		draw_rect(Rect2(-l * 0.5 - 1.5, -7.0, l + 3.0, 14.0), KamerKelder.VOEG)
		draw_rect(Rect2(-l * 0.5 + 0.8, -6.0, l - 1.6, 12.0), KamerKelder.STEEN_LL if k % 2 == 0 else KamerKelder.STEEN_L)

func _kelder(v: Rect2, m: Dictionary, dy: float) -> void:
	_tf(Vector2(0, dy))
	var vl: float = m["vloer"]
	var w := v.size.x
	draw_rect(Rect2(0, 0, w, vl + 4.0), KamerKelder.STEEN)
	_stenen(Rect2(0, 0, w, vl), KamerKelder.STEEN_L, KamerKelder.STEEN_D)
	# the vault over it — a wide picture has more of them — and the dark near the floor
	var n := 1 if bool(m["rechtop"]) else maxi(2, int(round(w / 330.0)))
	for k in n:
		_gewelf(Vector2(0, dy), w * float(k) / float(n), w / float(n), minf(vl * 0.42, 130.0))
	_tf(Vector2(0, dy))
	draw_polygon(PackedVector2Array([Vector2(0, vl - 70.0), Vector2(w, vl - 70.0), Vector2(w, vl), Vector2(0, vl)]),
		PackedColorArray([Color(KamerKelder.NIS_D, 0.0), Color(KamerKelder.NIS_D, 0.0), Color(KamerKelder.NIS_D, 0.5), Color(KamerKelder.NIS_D, 0.5)]))
	_schacht(m, 0.0, vl)
	# a lamp on the left, over the animal: it swings a little
	var lx := _dier_plek(m).x
	var hoek := 0.0 if stil else 0.07 * sin(_t * 1.4)
	var ltop := maxf(24.0, vl * 0.12) if bool(m["rechtop"]) else 8.0
	var lk := Vector2(lx, ltop) + Vector2(sin(hoek), cos(hoek)) * vl * 0.14
	draw_colored_polygon(PackedVector2Array([lk + Vector2(-9, 4), lk + Vector2(9, 4), Vector2(lx + 58.0 + hoek * 200.0, vl), Vector2(lx - 58.0 + hoek * 200.0, vl)]), Color(LAMP, 0.20))
	draw_line(Vector2(lx, ltop - 8.0), lk, KamerKelder.RUBBER, 2.4)
	draw_colored_polygon(PackedVector2Array([lk + Vector2(-13, 5), lk + Vector2(13, 5), lk + Vector2(5, -8), lk + Vector2(-5, -8)]), KamerKelder.KOFFERS[1][1])
	draw_circle(lk + Vector2(0, 6), 5.0, LAMP)
	# the platform: stone edge with a yellow line, its dark face under it
	draw_rect(Rect2(0, vl, w, v.size.y - vl + 2.0), KamerKelder.NIS_D)
	_stenen(Rect2(0, vl + 14.0, w, maxf(0.0, v.size.y - vl - 14.0)), KamerKelder.NIS, KamerKelder.NIS_D.lightened(0.04), Vector2(40, 18))
	draw_rect(Rect2(0, vl, w, 12.0), Color("#CDB79E"))
	draw_rect(Rect2(0, vl, w, 3.0), Color("#E6D6BF"))
	draw_rect(Rect2(0, vl + 9.0, w, 3.0), KamerKelder.MESSING)
	_tf(Vector2.ZERO)

func _lopende_band(m: Dictionary, dy: float) -> void:
	_tf(Vector2(0, dy))
	var x: float = m["band_x"]
	var b: float = m["band_b"]
	var y: float = m["band_y"]
	paneel(Rect2(x + 2.0, y - 1.0, b - 4.0, 21.0), KamerKelder.RUBBER, 10.0, Color("#332D3A"), 2)
	draw_rect(Rect2(x + 10.0, y + 1.0, b - 20.0, 3.0), KamerKelder.RUBBER_L)
	var n := int(b / 30.0)
	var loop := _nieuw * -8.0 - (maxf(0.0, _ft - WEG_VAN) * 8.0 if _film == "weg" else 0.0)
	for k in n:
		var c := Vector2(x + b * (float(k) + 0.5) / float(n), y + 10.5)
		draw_circle(c, 6.4, KamerKelder.STAAL)
		draw_circle(c, 4.6, KamerKelder.STAAL_L)
		var r := Vector2.from_angle(loop + 0.6) * 4.6
		draw_line(c - r, c + r, KamerKelder.STAAL_D, 1.8)
	draw_rect(Rect2(x, y + 21.0, b, 10.0), Color("#332D3A"))
	_tf(Vector2.ZERO)

# ---------------------------------------------------------------------- de rit

const ROTS_HOOG := 430.0

## The whole ride from one clock.  The lift stays where it is in the picture and the
## world comes down past it: the cellar, the rock with what is in it, the lobby.
func _rit(v: Rect2, m: Dictionary, t: float) -> void:
	var vl: float = m["vloer"]
	var cx: float = m["cx"]
	var s: float = m["s"]
	var erin: Array = p.get("erin", [])
	var toren := float(p["lijn"]) * s
	var dh := clampf(vl * 0.24, 44.0, 66.0)
	# so small that the tower fits on the trolley with the animal on it
	var z1 := minf(1.0, (vl - 12.0 - dh - 26.0) / toren)
	var z := lerpf(1.0, z1, _zacht(_deel(t, RIT_DICHT - 0.2, RIT_WEG + 0.5)))
	var reis := vl + 16.0 + ROTS_HOOG
	var o := reis * _zacht(_deel(t, RIT_WEG, RIT_OP))
	var rijdt := t > RIT_WEG and t < RIT_OP and not stil
	# where the trolley comes to stand; upright the camera follows the tower there
	var kb: float = float(m["kb"]) * z1
	var kx := cx + (float(m["kw"]) * 0.5 + 14.0) * z1 + 16.0 + kb * 0.5 + 16.0
	var ver := clampf(kx - v.size.x * 0.54, 0.0, 120.0) if bool(m["rechtop"]) else 0.0
	_pan = -ver * _zacht(_deel(t, RIT_OP - 0.1, RIT_UIT + 0.6))
	_tf(Vector2.ZERO)
	var ruim := Rect2(v.position, v.size + Vector2(ver, 0.0))
	# --- the world
	if o < v.size.y:
		_kelder(v, m, o)
		_lopende_band(m, o)
		for i in (p["bak"] as Array).size():
			if not erin.has(i):
				var r := op_de_band(m, p["bak"], i)
				_koffer(Rect2(r.position + Vector2(0, o), r.size), i, int(p["bak"][i]))
	if o > 0.5:
		_rots(ruim, m, o - reis + vl + 16.0, o, t)
		_hal(ruim, m, o - reis, z1)
	_kabel(m, vl)
	# --- the lift with what is in it
	var n := erin.size() + int(int(p.get("vast", 0)) > 0)
	var uit := 0                       # how many jumped out, from the bottom up
	for k in n:
		uit += int(t >= RIT_UIT + RIT_STAP * k)
	var af0 := RIT_UIT + RIT_STAP * n + 0.1      # the animal jumps to the tower
	var af1 := af0 + 0.4
	var dicht := _zacht(_deel(t, 0.15, RIT_DICHT)) * (1.0 - _zacht(_deel(t, RIT_OP + 0.05, RIT_UIT)))
	var tril := Vector2(sin(t * 60.0), cos(t * 47.0)) * 0.9 if rijdt else Vector2.ZERO
	var ko := Vector2(cx, vl) + tril
	var rij: Array = []
	if int(p.get("vast", 0)) > 0:
		rij.append(-1)
	rij.append_array(erin)
	# the bottom one is pulled out first and the rest drops, so the tower stands on
	# the trolley in the same order
	var val := 0.0
	if uit > 0:
		var laatst := int(rij[uit - 1])
		val = float(int(p["vast"]) if laatst < 0 else int(p["bak"][laatst])) * s \
			* (1.0 - _zacht(_deel(t, RIT_UIT + RIT_STAP * (uit - 1), RIT_UIT + RIT_STAP * (uit - 1) + 0.17)))
	_kooi(m, ko, z, dicht, erin, 0.0, "raak", uit, val)
	# --- the trolley, and the suitcases on their way to it
	var ky := vl - 20.0
	var wieb := 0.0 if stil else 0.03 * sin(_t * 3.1)
	if t > RIT_OP - 0.7:
		# the bellhop pushes it in, from the right
		var rol := _deel(t, RIT_OP - 0.5, RIT_OP + 0.2)
		var bij := (1.0 - _zacht(rol)) * (v.size.x - kx + 80.0)
		var ph := clampf(vl * 0.32, 52.0, 84.0)
		var pose := "rust"
		if t >= af1:
			pose = "blijA" if stil or int(_t * 4.0) % 2 == 0 else "blijB"
		elif rol < 1.0:
			pose = "loopA" if int(t * 9.0) % 2 == 0 else "loopB"
		_piccolo(Vector2(kx + bij + kb * 0.5 + 20.0 + ph * 0.5, vl + 3.0 + (o - reis)), ph, pose)
		_kar(Vector2(kx + bij, vl + (o - reis)), kb)
	var y := 0.0
	var af := t > RIT_UIT + RIT_STAP * n + HOP * 0.6
	for k in rij.size():
		var i := int(rij[k])
		var cm := int(p["vast"]) if i < 0 else int(p["bak"][i])
		var h := float(cm) * s * z1
		var naar := Vector2(kx, ky - y)
		var van := Vector2(cx, vl)
		y += h
		if k >= uit:
			continue
		var q := _deel(t, RIT_UIT + RIT_STAP * k, RIT_UIT + RIT_STAP * k + HOP)
		var c := van.lerp(naar, _zacht(q))
		c.y -= sin(q * PI) * 30.0
		# the standing tower sways, the higher the more
		var over := wieb * (y - h * 0.5) if af else 0.0
		_tf(c + Vector2(over, 0), wieb * 0.6 if af else sin(q * PI) * 0.2)
		_koffer(Rect2(-kb * 0.5, -h, kb, h), i, cm)
	_tf(Vector2.ZERO)
	# --- the animal: beside the lift, on its roof, on the tower
	var dak := Vector2(cx + float(m["kw"]) * 0.18 * z, vl - (toren + 25.0) * z) + tril
	var op_toren := Vector2(kx + wieb * y, ky - y + 3.0)
	var sprong1 := _deel(t, 0.2, 0.62)
	var sprong2 := _deel(t, af0, af0 + 0.4)
	var hier := _dier_plek(m).lerp(dak, _zacht(sprong1))
	hier.y -= sin(sprong1 * PI) * 34.0
	var maat := lerpf(m["dier"], dh, _zacht(sprong1))
	if sprong2 > 0.0:
		hier = dak.lerp(op_toren, _zacht(sprong2))
		hier.y -= sin(sprong2 * PI) * 26.0
	elif sprong1 >= 1.0 and not stil:
		hier.y -= absf(sin(t * 9.0)) * 3.0
	var blij := "blijA" if stil or int(t * 6.0) % 2 == 0 else "blijB"
	if t >= RIT:
		blij = "blijA" if stil or int(_t * 3.0) % 2 == 0 else "blijB"
	_gast(hier, maat, blij if sprong1 > 0.0 else "rust")
	if sprong2 >= 1.0:
		_slingers(ruim, t - af1)

func _kar(o: Vector2, kb: float) -> void:
	var b := kb + 26.0
	for kant in [-1.0, 1.0]:
		var x: float = o.x + kant * (b * 0.5 - 3.0)
		draw_rect(Rect2(x - 2.0, o.y - 74.0, 4.0, 60.0), KamerKelder.MESSING)
		draw_circle(Vector2(x, o.y - 76.0), 4.5, KamerKelder.MESSING.lightened(0.2))
		draw_circle(Vector2(o.x + kant * (b * 0.5 - 12.0), o.y - 5.0), 6.5, KamerKelder.RUBBER)
		draw_circle(Vector2(o.x + kant * (b * 0.5 - 12.0), o.y - 5.0), 2.6, KamerKelder.STAAL_L)
	paneel(Rect2(o.x - b * 0.5, o.y - 20.0, b, 11.0), KamerKelder.KOFFERS[0][1], 4.0, KamerKelder.MESSING, 2)

## The rock between the cellar and the lobby, from `y0` to `y1` in the picture: bones,
## a chest, gems, and the mole of the cellar, who looks up when the lift goes by.
func _rots(v: Rect2, m: Dictionary, y0: float, y1: float, t: float) -> void:
	var w := v.size.x
	var a := maxf(y0, 0.0)
	var b := minf(y1, v.size.y)
	if b <= a:
		return
	draw_rect(Rect2(0, a, w, b - a), KamerKelder.ROTS)
	for k in 5:
		var ly := y0 + 20.0 + k * 92.0
		if ly > v.size.y or ly < -70.0:
			continue
		var golf := PackedVector2Array()
		for q in 9:
			golf.append(Vector2(w * q / 8.0, ly + 7.0 * sin(float(q) * 1.3 + k * 2.0)))
		for q in range(8, -1, -1):
			golf.append(Vector2(w * q / 8.0, ly + 40.0 + 6.0 * sin(float(q) * 1.1 + k)))
		draw_colored_polygon(golf, KamerKelder.ROTS_L if k % 2 == 0 else KamerKelder.ROTS_D)
	var links: float = (float(m["cx"]) - float(m["kw"]) * 0.5 - 27.0) * 0.5
	var rechts: float = (float(m["cx"]) + float(m["kw"]) * 0.5 + 27.0 + minf(w, float(m["cx"]) * 2.0 + 40.0)) * 0.5
	for q in [[links - 30.0, 44.0, 9.0], [rechts + 26.0, 130.0, 12.0], [links + 24.0, 176.0, 8.0], [rechts - 24.0, 250.0, 10.0],
			[links - 20.0, 330.0, 12.0], [rechts + 20.0, 380.0, 9.0]]:
		draw_circle(Vector2(q[0], y0 + q[1]), q[2], KamerKelder.ROTS_LL)
	# a gem or three
	for q in [[rechts - 22.0, 150.0, 1], [links + 20.0, 60.0, 5], [rechts + 18.0, 330.0, 2], [links + 6.0, 380.0, 4]]:
		var c := Vector2(q[0], y0 + q[1])
		var kl: Color = KamerKelder.KOFFERS[q[2]][0]
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -13), c + Vector2(9, 0), c + Vector2(0, 11), c + Vector2(-9, 0)]), kl)
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -13), c + Vector2(2, 0), c + Vector2(-9, 0)]), kl.lightened(0.4))
	_schacht(m, a, b)
	_botten(Vector2(links, y0 + 260.0))
	_kist(Vector2(rechts, y0 + 205.0))
	_mol(Vector2(rechts, y0 + 66.0), t)

func _botten(c: Vector2) -> void:
	for k in 6:
		var o := c + Vector2(-38.0 + k * 11.0, 4.0 * sin(k * 1.1))
		draw_circle(o, 5.0, KamerKelder.BOT if k % 2 == 0 else KamerKelder.BOT_D)
		if k in [1, 2, 3, 4]:
			draw_line(o, o + Vector2(4, 24 - absi(k - 2) * 4), KamerKelder.BOT, 4.0)
	var kop := c + Vector2(32, -8)
	draw_colored_polygon(PackedVector2Array([kop + Vector2(-10, -12), kop + Vector2(8, -13), kop + Vector2(22, -2), kop + Vector2(20, 5), kop + Vector2(-9, 7)]), KamerKelder.BOT)
	draw_line(kop + Vector2(-6, 12), kop + Vector2(18, 11), KamerKelder.BOT_D, 5.0)
	draw_circle(kop + Vector2(1, -4), 3.6, KamerKelder.ROTS_D)

func _kist(c: Vector2) -> void:
	paneel(Rect2(c + Vector2(-26, -6), Vector2(52, 24)), KamerKelder.KOFFERS[7][1], 4.0, KamerKelder.MESSING, 3)
	paneel(Rect2(c + Vector2(-26, -26), Vector2(52, 14)), KamerKelder.KOFFERS[7][0], 6.0, KamerKelder.MESSING, 3)
	for k in 5:
		draw_circle(c + Vector2(-17 + k * 8.5, -8.0 - (k % 2) * 3.0), 5.0, KamerKelder.MESSING.lightened(0.15 if k % 2 else 0.0))

func _mol(c: Vector2, t: float) -> void:
	draw_circle(c, 32.0, KamerKelder.ROTS_D.darkened(0.15))
	draw_rect(Rect2(c.x, c.y - 21.0, 60.0, 42.0), KamerKelder.ROTS_D.darkened(0.15))
	var zwaai := 0.0 if stil else sin((t + _t) * 9.0) * 5.0
	var vacht := Color("#8A7988")
	paneel(Rect2(c + Vector2(-17, -12), Vector2(34, 40)), vacht, 16.0)
	paneel(Rect2(c + Vector2(-11, 6), Vector2(22, 20)), vacht.lightened(0.25), 9.0)
	# a paw that waves, a nose, two happy eyes, a helmet with its lamp
	draw_line(c + Vector2(-14, 8), c + Vector2(-25 + zwaai, -10), vacht, 8.0)
	draw_circle(c + Vector2(-25 + zwaai, -11), 6.0, KamerKelder.KOFFERS[5][0])
	draw_circle(c + Vector2(0, 0), 4.6, KamerKelder.KOFFERS[5][0])
	for kant in [-8.0, 8.0]:
		draw_arc(c + Vector2(kant, -3), 3.4, PI, TAU, 8, Color("#2E2333"), 2.2)
	paneel(Rect2(c + Vector2(-16, -21), Vector2(32, 12)), KamerKelder.MESSING, 6.0)
	draw_circle(c + Vector2(0, -16), 5.4, LAMP)

## The lobby, its floor where the lift's floor is at `dy` = 0.
func _hal(v: Rect2, m: Dictionary, dy: float, z1: float) -> void:
	var vl: float = m["vloer"]
	var w := v.size.x
	if vl + 16.0 + dy < 0.0:
		return
	_tf(Vector2(0, dy))
	# (its wall runs on upwards: while the lift comes in there is no edge to see)
	draw_rect(Rect2(0, -dy - 4.0, w, vl + dy + 8.0), HAL)
	var k := 0
	while k * 44.0 < w:
		draw_rect(Rect2(k * 44.0 + 9.0, -dy - 4.0, 20.0, vl + dy + 4.0), HAL_L)
		k += 1
	draw_rect(Rect2(0, vl - 46.0, w, 46.0), HAL_D)
	draw_rect(Rect2(0, vl - 48.0, w, 4.0), Color("#D9A978"))
	k = 0
	while k * 44.0 < w:
		paneel(Rect2(k * 44.0 + 6.0, vl - 39.0, 32.0, 32.0), HAL_D.lightened(0.16), 4.0)
		k += 1
	# the lift's doorway, as wide as the lift is by now
	var kb: float = (float(m["kw"]) + 28.0) * z1 + 10.0
	var cx: float = m["cx"]
	draw_rect(Rect2(cx - kb * 0.5 - 7.0, -dy - 4.0, kb + 14.0, vl + dy + 4.0), KamerKelder.MESSING)
	draw_rect(Rect2(cx - kb * 0.5, -dy - 4.0, kb, vl + dy + 4.0), Color("#6A5270"))
	draw_rect(Rect2(cx - kb * 0.5, vl - 40.0, kb, 40.0), Color(LAMP, 0.12))
	# lying there is room beside it: a plant, the board with the keys; and the carpet
	if not bool(m["rechtop"]):
		model("plant", Vector2(w - 60.0, vl + 2.0), minf(90.0, vl * 0.5))
		model("sleutelbord", Vector2(w - 170.0, vl * 0.55), minf(74.0, vl * 0.34))
	draw_rect(Rect2(0, vl, w, 16.0), Color("#C98F5E"))
	draw_rect(Rect2(0, vl, w, 6.0), KamerKelder.ROOD)
	draw_rect(Rect2(0, vl + 6.0, w, 2.0), KamerKelder.MESSING)
	_tf(Vector2.ZERO)

## Paper from the ceiling.
func _slingers(v: Rect2, t: float) -> void:
	for k in 30:
		var x := fposmod(float(k) * 61.8 + 17.0, v.size.x)
		var y := (t * 0.62 + 0.35 if stil else t * (0.42 + 0.05 * (k % 5))) * v.size.y - 26.0 - float((k * 37) % 90)
		if y < -8.0 or y > v.size.y:
			continue
		var kl: Color = KamerKelder.KOFFERS[k % 7][0]
		_tf(Vector2(x + sin(t * 3.0 + k) * 7.0, y), t * 4.0 + k)
		draw_rect(Rect2(-4.0, -2.6, 8.0, 5.2), kl)
	_tf(Vector2.ZERO)
