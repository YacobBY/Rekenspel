class_name TonnenBord
extends BordVlak
## De tonnentoren — the tall picture: the ring at night, the tower of drums as far
## as the child has built it, the animal that wants to go up and the audience.
##
## Params (`games/tonnen/spel.gd::bord_params`, never the right answer):
##   toren   six drums `{n, s}` (`TonnenBeurt.toren`)
##   samen   the two drums the question adds up: the plus stands between them
##   boven   the drum that is their sum: `=` stands under it
##   fase    vraag | feest | af
##   film    {naam: "val" | "rol" | "klim", i: drum, t0: ms} or {}
##   mis     when the last miss was (ms): the animal is sad, the place shivers
##   gast    who climbs; toeter: how often the horn can still honk
##
## Every film is a function of the seconds since `t0`, so a frame can be drawn
## for any moment (`tests`) and a film long over is its last picture: that is what
## reduced motion shows and what stays standing at the end (`fase` af).

## The horn on its string was squeezed (play, the game counts it).
signal getoeterd()

const PLAAT_W := 49.0            ## the drum's plate in voxel-px (`KamerCircus.ton`)
const KIJK_RX := 23.4            ## its round head, half as wide ...
const KIJK_RY := 11.9            ## ... and half as high

const T_VAL := 0.42              ## a drum falls this long
const T_ROL := 0.62              ## one rolls in this long, then hops into the gap
const T_HUP := 0.86
const T_LOS := 1.0               ## ... and the rope lets go of the one over it
const T_ZIT := 1.18
const T_KLIM := 0.74             ## the climb starts, a drum every T_STAP
const T_STAP := 0.28
const T_TOP := T_KLIM + 3.0 * T_STAP
const T_DUIK := T_TOP + 0.36     ## off the tower ...
const T_NET := T_DUIK + 0.52     ## ... into the net ...
const T_LAND := T_NET + 0.62     ## ... and back on top
const MIS_S := 1.3

const INKT := Color("#4A3328")
const LAKEN_A := Color("#7C2F42")
const LAKEN_B := Color("#5C2749")
const NACHT := Color("#2B1838")
const KOP := Color("#5A3A6E")
const KOP_D := Color("#432A58")
const GOUD := Color("#FFD35A")
const GOUD_D := Color("#D79A2E")
const CREME := Color("#FFF8E6")
const CONFETTI: Array[Color] = [Color("#F27BA0"), Color("#FFD54A"), Color("#7CC4F2"),
	Color("#8EDB8A"), Color("#C6A6F2"), Color("#FFA65A")]

var _toet := -100000             ## when the horn was squeezed (ms)
var _beeld := 0.0

func _process(delta: float) -> void:
	# a film at the screen's own pace, the rest (a glow, a hop) at some 15 a second
	_beeld += delta
	if _loopt() or (World.levendig() and _beeld >= 0.066):
		_beeld = 0.0
		queue_redraw()

func _loopt() -> bool:
	var t := film_t()
	return (t >= 0.0 and t < 6.0) or _sinds(int(p.get("mis", -100000))) < MIS_S + 0.1 or _sinds(_toet) < 0.6

static func _sinds(ms: int) -> float:
	return float(Time.get_ticks_msec() - ms) / 1000.0

## Seconds into the film; -1 without one.  A turn that is over is the last film,
## long done.
func film_t() -> float:
	if str(p.get("fase", "")) == "af":
		return 1000.0
	var f: Dictionary = p.get("film", {})
	return -1.0 if f.is_empty() else _sinds(int(f.get("t0", 0)))

func film_naam() -> String:
	return "klim" if str(p.get("fase", "")) == "af" else str((p.get("film", {}) as Dictionary).get("naam", ""))

## A slow clock for what only breathes; it stands still in reduced motion.
func _adem() -> float:
	return float(Time.get_ticks_msec() % 600000) / 1000.0 if World.levendig() else 0.4

# ----------------------------------------------------------------- de maten

## Everything from the size of the paper: `b` a drum wide, `e` a voxel-px, `h` the
## layers of a drum (a taller picture gets taller drums), `voet` where each of the
## six stands (the middle of its foot), `dier` where the animal waits, `da` its
## height.
func maten(v: Rect2) -> Dictionary:
	var w := v.size.x
	var hoog := v.size.y
	var b := (w - 8.0) / 3.68
	var h := clampi(int((((hoog - 16.0) / b) - 1.18) * PLAAT_W / 6.0), 13, 28)
	b = minf(b, (hoog - 16.0) / (1.18 + 6.0 * float(h) / PLAAT_W))
	if b < 60.0:
		# a very low picture (a small phone on its side): flat drums, so they are
		# wide enough for a number of three digits
		h = 9
		b = minf((w - 8.0) / 3.68, (hoog - 16.0) / (1.18 + 6.0 * float(h) / PLAAT_W))
	var e := b / PLAAT_W
	var stap := b * 0.94
	var links := v.position.x + (w - 3.68 * b) * 0.5
	var cx := links + 0.80 * b + 1.45 * b
	var g := v.end.y - 13.5 * e - 7.0
	var op := 2.0 * float(h) * e
	return {"b": b, "e": e, "h": h, "op": op, "g": g, "cx": cx,
		"voet": [Vector2(cx - stap, g), Vector2(cx, g), Vector2(cx + stap, g),
			Vector2(cx - stap * 0.5, g - op), Vector2(cx + stap * 0.5, g - op), Vector2(cx, g - 2.0 * op)],
		"dier": Vector2(links + 0.42 * b, g + 9.0 * e), "da": 0.84 * b,
		"net": Vector2(cx + stap * 0.86, g + 11.0 * e)}

## Where the horn hangs: right of the top, over the lower rows.
func toeter_vak() -> Rect2:
	var v := vak()
	var m := maten(v)
	var b: float = m["b"]
	var z := maxf(46.0, b * 0.62)
	var x := minf(v.end.x - z - 4.0, float(m["cx"]) + b * 1.05)
	return Rect2(Vector2(x, maxf(20.0, float(m["g"]) - 2.5 * float(m["op"]) - z * 0.5)), Vector2(z, z))

func druk(punt: Vector2) -> void:
	if int(p.get("toeter", 0)) > 0 and toeter_vak().grow(4.0).has_point(punt):
		getoeterd.emit()
		return
	super(punt)

func toet() -> void:
	_toet = Time.get_ticks_msec()
	queue_redraw()

# --------------------------------------------------------------- het schilderij

func _teken(v: Rect2) -> void:
	var m := maten(v)
	var t := film_t()
	var klim := film_naam() == "klim"
	var feest := klim and t >= T_LAND
	_tent(v, m)
	_publiek(v, m, t, klim)
	_piste(v, m)
	_schijnwerper(v, m, t, klim)
	if feest:
		_stralen(v, m, t)
	_toeter()
	if not (klim and t >= T_TOP):
		_doelster(m)
	for i in volgorde(t):
		_ton(i, m, t)
	_plus(m)
	_dier(m, t, klim)
	if feest:
		_confetti(v, m, t)

## The big top at night: cloth fanning out from one point over the picture, a
## valance along the top.
func _tent(v: Rect2, m: Dictionary) -> void:
	paneel(v, NACHT, 14.0)
	var top := Vector2(m["cx"], v.position.y - v.size.y * 0.9)
	var onder: float = float(m["g"]) - float(m["op"]) - float(m["b"]) * 0.10
	var n := 16
	var breed := v.size.x * 1.24
	for i in n:
		var x0 := float(m["cx"]) - breed + 2.0 * breed * float(i) / float(n)
		var x1 := x0 + 2.0 * breed / float(n)
		var a0 := top.lerp(Vector2(x0, onder), _deel(top.y, onder, v.position.y))
		var a1 := top.lerp(Vector2(x1, onder), _deel(top.y, onder, v.position.y))
		var pt := _knip_x([a0, a1, Vector2(x1, onder), Vector2(x0, onder)], v.position.x + 1.0, v.end.x - 1.0)
		if pt.size() < 3:
			continue
		var kl := LAKEN_A if i % 2 == 0 else LAKEN_B
		var kls := PackedColorArray()
		for q in pt:
			kls.append(kl.lerp(NACHT, 0.55 * clampf((q.y - v.position.y) / maxf(1.0, onder - v.position.y), 0.0, 1.0)))
		draw_polygon(pt, kls)
	var z := clampf(float(m["b"]) * 0.24, 13.0, 26.0)
	var aantal := int(ceil(v.size.x / (z * 1.5)))
	var s := v.size.x / float(aantal)
	for i in aantal:
		var kl2 := Color("#3F78B4") if i % 2 == 0 else GOUD_D
		var x := v.position.x + (float(i) + 0.5) * s
		_ellips(Vector2(x, v.position.y + z * 0.45), s * 0.5, z * 0.55, kl2)
		draw_rect(Rect2(x - s * 0.5, v.position.y, s, z * 0.45), kl2)
		draw_circle(Vector2(x + s * 0.5, v.position.y + z * 0.72), 2.2, Color("#FFF0B0"))

static func _deel(a: float, b: float, y: float) -> float:
	return clampf((y - a) / maxf(1.0, b - a), 0.0, 1.0)

## A shape cut to the picture's own width (its corners are the panel's).
static func _knip_x(pt: Array, x0: float, x1: float) -> PackedVector2Array:
	var uit: Array = pt
	for kant in 2:
		var g := x0 if kant == 0 else x1
		var teken := 1.0 if kant == 0 else -1.0
		var nieuw: Array = []
		for j in uit.size():
			var a: Vector2 = uit[j]
			var b: Vector2 = uit[(j + 1) % uit.size()]
			var ina := (a.x - g) * teken >= 0.0
			var inb := (b.x - g) * teken >= 0.0
			if ina:
				nieuw.append(a)
			if ina != inb:
				nieuw.append(a.lerp(b, (g - a.x) / (b.x - a.x)))
		uit = nieuw
	return PackedVector2Array(uit)

## Two rows of animals on the seats across the ring, dark, with bright eyes; at
## the end they jump for joy.
func _publiek(v: Rect2, m: Dictionary, t: float, klim: bool) -> void:
	var b: float = m["b"]
	var r := clampf(b * 0.15, 9.0, 17.0)
	var blij := klim and t >= T_LAND
	var klok := _adem()
	for rij in 2:
		var y := float(m["g"]) - float(m["op"]) - b * (0.34 if rij == 0 else 0.04)
		var n := int(v.size.x / (r * 2.5)) + 1
		var s := v.size.x / float(n)
		draw_rect(Rect2(v.position.x + 1.0, y + r * 0.6, v.size.x - 2.0, maxf(b * 0.4, float(m["g"]) - b * 0.2 - y - r * 0.6)), KOP_D if rij == 0 else KOP)
		for i in n:
			var x := v.position.x + (float(i) + (0.5 if rij == 0 else 0.18)) * s
			if x < v.position.x + r or x > v.end.x - r:
				continue
			var hup := 0.0
			if blij:
				hup = absf(sin((klok if t > 20.0 else t) * 7.0 + float(i * 3 + rij))) * r * (0.75 if t < 6.0 else 0.4)
			_kop(Vector2(x, y - hup), r, (i * 3 + int(i / 5.0) + rij * 2) % 5, KOP_D if rij == 0 else KOP, blij, (i * 7 + rij) % 11 == int(klok * 0.7) % 11)

func _kop(c: Vector2, r: float, soort: int, kl: Color, blij: bool, knipper: bool) -> void:
	match soort:
		0:
			_ellips(c + Vector2(-r * 0.4, -r * 1.35), r * 0.26, r * 0.85, kl)
			_ellips(c + Vector2(r * 0.4, -r * 1.35), r * 0.26, r * 0.85, kl)
		1:
			for s in [-1.0, 1.0]:
				draw_colored_polygon(PackedVector2Array([c + Vector2(s * r * 0.98, -r * 0.2),
					c + Vector2(s * r * 0.85, -r * 1.5), c + Vector2(s * r * 0.1, -r * 0.8)]), kl)
		2:
			_ellips(c + Vector2(-r * 0.95, 0), r * 0.34, r * 0.7, kl)
			_ellips(c + Vector2(r * 0.95, 0), r * 0.34, r * 0.7, kl)
		3:
			_ellips(c + Vector2(-r * 0.7, -r * 0.78), r * 0.4, r * 0.4, kl)
			_ellips(c + Vector2(r * 0.7, -r * 0.78), r * 0.4, r * 0.4, kl)
		_:
			draw_rect(Rect2(c.x - r * 0.55, c.y - r * 1.9, r * 1.1, r * 1.2), kl)
			draw_rect(Rect2(c.x - r * 0.95, c.y - r * 0.95, r * 1.9, r * 0.24), kl)
	_ellips(c, r, r * 0.95, kl)
	var oog := Color("#F6E7C8")
	for s in [-1.0, 1.0]:
		var o := c + Vector2(s * r * 0.36, -r * 0.08)
		if blij:
			draw_arc(o + Vector2(0, r * 0.1), r * 0.2, PI, TAU, 6, oog, maxf(1.2, r * 0.11))
		elif knipper:
			draw_line(o - Vector2(r * 0.17, 0), o + Vector2(r * 0.17, 0), oog, 1.2)
		else:
			draw_circle(o, maxf(1.3, r * 0.15), oog)

## The sawdust and the curb of the ring behind the tower.
func _piste(v: Rect2, m: Dictionary) -> void:
	var b: float = m["b"]
	var y := float(m["g"]) - b * 0.20
	var mid := v.position.x + v.size.x * 0.5
	var rx := v.size.x * 0.86
	var bol := clampf(b * 0.16, 8.0, 18.0)
	var vloer: Array = []
	var n := 26
	for i in n + 1:
		var x := v.position.x + 1.0 + (v.size.x - 2.0) * float(i) / float(n)
		vloer.append(Vector2(x, y + bol * pow((x - mid) / rx, 2.0) * 3.0))
	var hoog := clampf(b * 0.11, 7.0, 13.0)
	for i in n:
		var a: Vector2 = vloer[i]
		var c: Vector2 = vloer[i + 1]
		draw_colored_polygon(PackedVector2Array([a - Vector2(0, hoog), c - Vector2(0, hoog), c, a]),
			Color("#D9534A") if i % 2 == 0 else Color("#FBE9C4"))
		draw_line(a - Vector2(0, hoog), c - Vector2(0, hoog), Color("#FFF6DC"), 1.4)
	var pt := PackedVector2Array(vloer)
	pt.append(Vector2(v.end.x - 1.0, v.end.y - 10.0))
	pt.append(Vector2(v.end.x - 10.0, v.end.y - 1.0))
	pt.append(Vector2(v.position.x + 10.0, v.end.y - 1.0))
	pt.append(Vector2(v.position.x + 1.0, v.end.y - 10.0))
	draw_colored_polygon(pt, Color("#D9A566"))
	_ellips(Vector2(m["cx"], float(m["g"]) + 1.0), b * 1.78, 15.5 * float(m["e"]), Color("#B98147"))

## The spotlight: on the drum that is asked, on the animal as it climbs.
func _schijnwerper(v: Rect2, m: Dictionary, t: float, klim: bool) -> void:
	var b: float = m["b"]
	var doel := Vector2(m["cx"], m["g"])
	var r := b * 0.72
	if klim and t >= T_KLIM:
		doel = _dier_plek(m, t)["p"] - Vector2(0, float(m["da"]) * 0.45)
		r = b * 0.66
	else:
		for i in 6:
			if str(p["toren"][i]["s"]) == "vraag":
				doel = m["voet"][i] - Vector2(0, float(m["op"]) * 0.45)
	var van := Vector2(clampf(doel.x + v.size.x * 0.34, v.position.x + 20.0, v.end.x - 20.0), v.position.y)
	var dwars := (doel - van).orthogonal().normalized() * r
	var pt := _knip_x([van - dwars * 0.10, van + dwars * 0.10, doel + dwars, doel - dwars], v.position.x + 1.0, v.end.x - 1.0)
	if pt.size() >= 3:
		draw_colored_polygon(pt, Color(1.0, 0.95, 0.7, 0.13))
	draw_circle(doel, r, Color(1.0, 0.95, 0.7, 0.16))

func _stralen(v: Rect2, m: Dictionary, t: float) -> void:
	var c: Vector2 = (m["voet"][5] as Vector2) - Vector2(0, float(m["op"]) + float(m["da"]) * 0.5)
	var draai := (_adem() if t > 20.0 else t) * 0.5
	var lang := minf(v.size.x * 0.62, v.size.y) * clampf((t - T_LAND) * 3.0, 0.0, 1.0)
	for i in 12:
		var h := TAU * float(i) / 12.0 + draai
		var pt := _knip_x([c, c + Vector2.from_angle(h - 0.12) * lang, c + Vector2.from_angle(h + 0.12) * lang],
			v.position.x + 1.0, v.end.x - 1.0)
		for j in pt.size():
			pt[j].y = clampf(pt[j].y, v.position.y + 1.0, v.end.y - 1.0)
		if pt.size() < 3 or _oppervlak(pt) < 2.0:
			continue
		var kls := PackedColorArray()
		for q in pt:
			kls.append(Color(1.0, 0.86, 0.4, 0.42 * maxf(0.0, 1.0 - q.distance_to(c) / maxf(1.0, lang))))
		draw_polygon(pt, kls)
	_sterretje(c + Vector2(0, float(m["b"]) * 0.06), float(m["b"]) * 0.52 * (1.0 + 0.04 * sin(_adem() * 5.0)), Color(1.0, 0.83, 0.35, 0.9))

static func _oppervlak(pt: PackedVector2Array) -> float:
	var s := 0.0
	for j in pt.size():
		s += pt[j].cross(pt[(j + 1) % pt.size()])
	return absf(s) * 0.5

## The star that waits over the top: where the climb goes.
func _doelster(m: Dictionary) -> void:
	var b: float = m["b"]
	var c: Vector2 = (m["voet"][5] as Vector2) - Vector2(0, float(m["op"]) + b * (0.42 + 0.03 * sin(_adem() * 2.6)))
	draw_circle(c, b * 0.38, Color(1.0, 0.85, 0.35, 0.18))
	_sterretje(c, b * 0.29, GOUD)

func _sterretje(c: Vector2, r: float, kl: Color) -> void:
	var pt := PackedVector2Array()
	for i in 10:
		pt.append(c + Vector2.from_angle(-PI * 0.5 + TAU * float(i) / 10.0) * (r if i % 2 == 0 else r * 0.46))
	draw_colored_polygon(pt, kl)
	pt.append(pt[0])
	draw_polyline(pt, Color(GOUD_D, kl.a), maxf(1.4, r * 0.07))

func _ellips(c: Vector2, rx: float, ry: float, kl: Color) -> void:
	var pt := PackedVector2Array()
	for i in 24:
		var h := TAU * float(i) / 24.0
		pt.append(c + Vector2(cos(h) * rx, sin(h) * ry))
	draw_colored_polygon(pt, kl)

# ---------------------------------------------------------------- de tonnen

## A spring that rings out after a landing at `u` = 0: 1 at first, then smaller
## swings; 0 before it.
static func _veer(u: float, demp := 6.0, snel := 21.0) -> float:
	return 0.0 if u < 0.0 else exp(-demp * u) * cos(snel * u)

## How drum `i` stands at `t`: {o: its offset, sy: squashed (1 = not), rot, n: how
## large its number is painted (0 = not yet), touw: does it hang}.
func _stand(i: int, m: Dictionary, t: float) -> Dictionary:
	var b: float = m["b"]
	var uit := {"o": Vector2.ZERO, "sy": 1.0, "rot": 0.0, "n": 1.0, "touw": false}
	if str(p["toren"][i]["s"]) == "hangt":
		uit["o"] = Vector2(sin(_adem() * 1.7) * b * 0.03, -b * 0.30)
		uit["touw"] = true
		return uit
	if t < 0.0:
		return uit
	var f := film_naam()
	var wie := 5 if f == "klim" else int((p["film"] as Dictionary).get("i", 5))
	if f == "rol":
		var boven := TonnenBeurt.hangt(wie)
		if i == wie:
			var plek: Vector2 = m["voet"][i]
			if t < T_ROL:
				# in front of the tower from the right, spinning
				var q := 1.0 - pow(1.0 - t / T_ROL, 2.0)
				var x := lerpf(size.x + b - plek.x, 0.0, q)
				uit["o"] = Vector2(x, b * 0.12)
				uit["rot"] = x / (b * 0.5)
			elif t < T_HUP:
				var q := (t - T_ROL) / (T_HUP - T_ROL)
				uit["o"] = Vector2(0, b * 0.12 * (1.0 - q) - sin(q * PI) * b * 0.22)
			else:
				uit["sy"] = 1.0 - 0.24 * _veer(t - T_HUP) - 0.14 * _veer(t - T_ZIT)
			uit["n"] = _verf(t - T_HUP)
		elif i == boven:
			if t < T_LOS:
				uit["o"] = Vector2(sin(_adem() * 1.7) * b * 0.03 * (1.0 - t), -b * 0.30)
				uit["touw"] = true
			elif t < T_ZIT:
				uit["o"] = Vector2(0, -b * 0.30 * (1.0 - pow((t - T_LOS) / (T_ZIT - T_LOS), 2.0)))
			else:
				uit["sy"] = 1.0 - 0.22 * _veer(t - T_ZIT)
		return uit
	# a drum out of the top of the tent, and the two under it take the blow
	var u := t - T_VAL
	if i == wie:
		if u < 0.0:
			var ver: float = (m["voet"][i] as Vector2).y + b * 0.6
			uit["o"] = Vector2(0, -ver * (1.0 - pow(t / T_VAL, 2.0)))
			uit["sy"] = 1.10
		else:
			uit["sy"] = 1.0 - 0.30 * _veer(u)
		uit["n"] = _verf(u)
	elif (TonnenBeurt.ONDER.get(wie, []) as Array).has(i):
		uit["sy"] = 1.0 - 0.15 * _veer(u, 7.0)
	elif u >= 0.0:
		uit["o"] = Vector2(sin(u * 42.0) * 2.4 * exp(-6.0 * u), 0.0)
	if f == "klim":
		# every hop on it, and the landing out of the net through the whole tower
		var trap: int = [0, 3, 5].find(i)
		if trap >= 0:
			uit["sy"] = float(uit["sy"]) - 0.12 * _veer(t - T_KLIM - T_STAP * float(trap + 1), 9.0)
		uit["sy"] = float(uit["sy"]) - [0.05, 0.05, 0.05, 0.11, 0.11, 0.22][i] * _veer(t - T_LAND)
	return uit

## What is drawn over what: the places not asked yet first (and a gap in the
## ground row, under the drum that hangs there), then the drums from the ground up,
## then the place that is asked, for it stands ON two of them — and the drum that
## rolls in, as long as it is in front of the tower.
func volgorde(t: float) -> Array:
	var uit: Array = []
	for laag in 3:
		for i in 6:
			var s := str(p["toren"][i]["s"])
			var hoort := 1
			if s == "leeg" or (s == "vraag" and i < 3):
				hoort = 0
			elif s == "vraag":
				hoort = 2
			if hoort == laag:
				uit.append(i)
	if film_naam() == "rol" and t >= 0.0 and t < T_HUP - 0.08:
		var wie := int((p["film"] as Dictionary).get("i", 0))
		uit.erase(wie)
		uit.append(wie)
	return uit

## The number goes on with a dab: from nothing over too large to right.
static func _verf(u: float) -> float:
	return 0.0 if u < 0.0 else (1.0 if u > 0.24 else lerpf(1.7, 1.0, u / 0.24))

func _ton(i: int, m: Dictionary, t: float) -> void:
	var d: Dictionary = p["toren"][i]
	var voet: Vector2 = m["voet"][i]
	if str(d["s"]) in ["leeg", "vraag"]:
		_lege_plek(i, m, str(d["s"]) == "vraag")
		return
	var s := _stand(i, m, t)
	var e: float = m["e"]
	var op: float = m["op"]
	# what stands on a drum sinks with it
	if i >= 3 and not bool(s["touw"]):
		var o: Array = TonnenBeurt.ONDER[i]
		var zak := 0.0
		for j in o:
			zak += 1.0 - float(_stand(j, m, t)["sy"])
		s["o"] = (s["o"] as Vector2) + Vector2(0, op * zak * 0.5)
	var plek: Vector2 = voet + (s["o"] as Vector2)
	if bool(s["touw"]):
		_touw(plek - Vector2(0, op), m)
	var pl = World.plaat("circus_ton", 6, {"k": i, "h": int(m["h"])}, 0)
	if pl == null:
		return
	var sy: float = s["sy"]
	var maat := Vector2(sqrt(1.0 / maxf(0.5, sy)), sy)
	var rot: float = s["rot"]
	# it turns round its own middle, it is squashed onto its foot
	var mid := Vector2(0, -op * 0.5)
	draw_set_transform_matrix(Transform2D(0.0, plek) * Transform2D(0.0, maat, 0.0, Vector2.ZERO)
		* Transform2D(rot, mid) * Transform2D(0.0, -mid))
	var f := e / 6.0
	draw_texture_rect(pl.tex, Rect2(Vector2(pl.dx, pl.dy) * f, Vector2(pl.w, pl.h) * f), false)
	if int(d["n"]) >= 0 and float(s["n"]) > 0.0:
		var plus := (p.get("samen", []) as Array).find(i) if t < 0.0 else -1
		if t < 0.0 and i == int(p.get("boven", -1)) and not (p.get("samen", []) as Array).is_empty():
			plus = 2
		_getal(Vector2(0, KIJK_RY * e - op * 0.5), int(d["n"]), m, float(s["n"]), plus)
	draw_set_transform_matrix(Transform2D.IDENTITY)

## The number on the belly of a drum; gold round it while it is in the sum: `plus`
## 0 the left one of the two, 1 the right one (both a little away from the plus
## sign between them), 2 the drum over them that is their sum, -1 not in it.
func _getal(c: Vector2, n: int, m: Dictionary, groot: float, plus: int) -> void:
	var b: float = m["b"]
	var telt := plus >= 0
	var letter := maxf(18.0, b * (0.38 if n < 100 else 0.31) * groot)
	var maat := Vector2(b * 0.70, maxf(minf(b * 0.44, float(m["op"]) * 0.72), 17.0)) * groot
	var r := Rect2(c - maat * 0.5, maat)
	if telt:
		paneel(r.grow(b * 0.045), GOUD, b * 0.18)
	paneel(r, CREME, b * 0.14, GOUD_D if not telt else CREME, 2)
	if telt and plus < 2:
		c.x += b * (0.035 if plus == 1 else -0.035)
	_cijfers(c, str(n), letter, INKT)

## Digits in the hotel's bold letter, their middle exactly on `mid` (a capital is
## 0.7 of the letter high; the font's own ascent counts the emoji behind it).
func _cijfers(mid: Vector2, zin: String, maat: float, kl: Color, omlijn := Color.TRANSPARENT) -> void:
	var f := UiThema.laad_font(true)
	if f == null:
		tekst(mid, zin, maat, kl, omlijn)
		return
	var m := int(maat)
	var o := mid + Vector2(-f.get_string_size(zin, HORIZONTAL_ALIGNMENT_LEFT, -1, m).x * 0.5, 0.353 * float(m))
	if omlijn.a > 0.0:
		draw_string_outline(f, o, zin, HORIZONTAL_ALIGNMENT_LEFT, -1, m, maxi(3, int(m / 4.0)), omlijn)
	draw_string(f, o, zin, HORIZONTAL_ALIGNMENT_LEFT, -1, m, kl)

## The rope a drum hangs on over a gap.
func _touw(top: Vector2, m: Dictionary) -> void:
	var b: float = m["b"]
	var haak := top - Vector2(0, b * 0.42)
	draw_line(Vector2(haak.x, 1.0), haak, Color("#E9CF9C"), 3.0)
	for s in [-1.0, 1.0]:
		draw_line(haak, top + Vector2(s * b * 0.40, 0.0), Color("#E9CF9C"), 2.4)
	draw_circle(haak, b * 0.05, GOUD_D)

## The place of a drum that is not there yet: its dashed outline, and lit with a
## question mark when it is the one that is asked.
func _lege_plek(i: int, m: Dictionary, vraag: bool) -> void:
	var b: float = m["b"]
	var e: float = m["e"]
	var op: float = m["op"]
	var c: Vector2 = m["voet"][i]
	var mis := _sinds(int(p.get("mis", -100000)))
	if vraag and mis < 0.5:
		c.x += sin(mis * 46.0) * 5.0 * (1.0 - mis * 2.0)
	var rand := PackedVector2Array()
	for j in 13:
		var h := PI + PI * float(j) / 12.0
		rand.append(c + Vector2(cos(h) * KIJK_RX * e, -op + sin(h) * KIJK_RY * e))
	for j in 13:
		var h := PI * float(j) / 12.0
		rand.append(c + Vector2(cos(h) * KIJK_RX * e, sin(h) * KIJK_RY * e))
	var gloed := 0.5 + 0.5 * sin(_adem() * 4.2)
	draw_colored_polygon(rand, Color(1.0, 0.87, 0.45, 0.34 + 0.14 * gloed) if vraag else Color(1, 1, 1, 0.10))
	_streepjes(rand, GOUD if vraag else Color(1, 1, 1, 0.42), 3.4 if vraag else 1.8, b * 0.085)
	if vraag:
		_cijfers(c + Vector2(0, KIJK_RY * e * 0.35 - op * 0.5), "?", b * (0.60 + 0.04 * gloed), CREME, Color("#7A4A22"))

func _streepjes(rand: PackedVector2Array, kl: Color, dik: float, lang: float) -> void:
	var over := lang
	var aan := true
	for j in rand.size():
		var a := rand[j]
		var b := rand[(j + 1) % rand.size()]
		var af := a.distance_to(b)
		var deel := 0.0
		while af - deel > 0.01:
			var s := minf(over, af - deel)
			if aan:
				draw_line(a.lerp(b, deel / af), a.lerp(b, (deel + s) / af), kl, dik, true)
			deel += s
			over -= s
			if over <= 0.01:
				over = lang
				aan = not aan

## The plus between the two drums of the question and `=` under the drum that is their
## sum: the sum itself, read from the ground up.
func _plus(m: Dictionary) -> void:
	var samen: Array = p.get("samen", [])
	if samen.size() != 2 or film_t() >= 0.0:
		return
	var b: float = m["b"]
	var bruin := Color("#7A4A22")
	var c: Vector2 = ((m["voet"][samen[0]] as Vector2) + (m["voet"][samen[1]] as Vector2)) * 0.5
	c += Vector2(0, KIJK_RY * float(m["e"]) - float(m["op"]) * 0.5)
	var r := b * 0.145
	draw_circle(c, r + 2.0, bruin)
	draw_circle(c, r, GOUD)
	draw_line(c - Vector2(r * 0.55, 0), c + Vector2(r * 0.55, 0), bruin, r * 0.30)
	draw_line(c - Vector2(0, r * 0.55), c + Vector2(0, r * 0.55), bruin, r * 0.30)
	var i := int(p.get("boven", -1))
	if i < 3:
		return
	# halfway between the plus and the number over it
	var hangt: bool = str(p["toren"][i]["s"]) == "hangt"
	var q := is_mid(m, hangt)
	var g := r * (0.94 if hangt else 0.80)
	draw_circle(c + q, g + 2.0, bruin)
	draw_circle(c + q, g, GOUD)
	for s in [-1.0, 1.0]:
		draw_line(c + q + Vector2(-g * 0.52, s * g * 0.27), c + q + Vector2(g * 0.52, s * g * 0.27), bruin, g * 0.27)

## Where `=` stands, from the plus.
static func is_mid(m: Dictionary, hangt: bool) -> Vector2:
	return Vector2(0, -float(m["op"]) * 0.5 - (float(m["b"]) * 0.15 if hangt else 0.0))

# ------------------------------------------------------------------ het dier

## Where the animal is at `t` of the climb: {p: its feet, rot, pose, sy}.
func _dier_plek(m: Dictionary, t: float) -> Dictionary:
	var b: float = m["b"]
	var op: float = m["op"]
	var top := func(i: int, dx: float) -> Vector2:
		return (m["voet"][i] as Vector2) + Vector2(dx * b, -op + KIJK_RY * float(m["e"]) * 0.55)
	var pad: Array = [m["dier"], top.call(0, -0.26), top.call(3, -0.22), top.call(5, 0.0)]
	var uit := {"p": pad[0], "rot": 0.0, "pose": "rust", "sy": 1.0}
	if t < T_KLIM:
		return uit
	if t < T_TOP:
		var k := int((t - T_KLIM) / T_STAP)
		var q := (t - T_KLIM) / T_STAP - float(k)
		uit["p"] = _boog(pad[k], pad[k + 1], q, b * 0.34)
		uit["pose"] = "loopA" if k % 2 == 0 else "loopB"
		uit["rot"] = -0.24 * (1.0 - q * 2.0)
	elif t < T_DUIK:
		# there!  one look round, and then ...
		uit["p"] = pad[3]
		uit["pose"] = "blijA" if int(t * 9.0) % 2 == 0 else "blijB"
		uit["sy"] = 1.0 - 0.16 * _veer(t - T_TOP, 8.0)
	elif t < T_NET:
		var q := (t - T_DUIK) / (T_NET - T_DUIK)
		uit["p"] = _boog(pad[3], m["net"], q, b * 0.40)
		uit["rot"] = TAU * q
		uit["pose"] = "strek"
	elif t < T_LAND:
		var q := (t - T_NET) / (T_LAND - T_NET)
		uit["p"] = _boog(m["net"], pad[3], q, b * 0.62)
		uit["rot"] = -TAU * 2.0 * q
		uit["pose"] = "blijA"
	else:
		uit["p"] = pad[3]
		var klok := _adem() if t > 20.0 else t
		uit["pose"] = "blijA" if int(klok * 5.0) % 2 == 0 else "blijB"
		uit["sy"] = 1.0 - 0.26 * _veer(t - T_LAND)
	return uit

static func _boog(a: Vector2, b: Vector2, q: float, hoog: float) -> Vector2:
	return a.lerp(b, q) - Vector2(0, sin(q * PI) * hoog)

func _dier(m: Dictionary, t: float, klim: bool) -> void:
	var s := _dier_plek(m, t if klim else -1.0)
	var b: float = m["b"]
	var da: float = m["da"]
	if klim and t >= T_TOP:
		_net(m, t)
	if not klim:
		# he cannot wait: a hop when a drum lands, his ears hanging after a miss
		if _sinds(int(p.get("mis", -100000))) < MIS_S:
			s["pose"] = "sip"
		elif t >= 0.0:
			var u := t - (T_HUP if film_naam() == "rol" else T_VAL)
			s["pose"] = "blijA" if u > 0.0 and u < 0.7 else "kijk"
			s["p"] = (s["p"] as Vector2) - Vector2(0, maxf(0.0, sin(clampf(u / 0.45, 0.0, 1.0) * PI)) * b * 0.3)
		elif fmod(_adem(), 5.0) < 0.9:
			s["pose"] = "kijk"
	var plek: Vector2 = s["p"]
	if not klim or t < T_KLIM:
		_ellips(m["dier"] + Vector2(0, -2.0), da * 0.42, da * 0.10, Color(0.30, 0.16, 0.10, 0.28))
	var mid := Vector2(0, -da * 0.45)
	var sy: float = s["sy"]
	draw_set_transform_matrix(Transform2D(0.0, plek) * Transform2D(0.0, Vector2(sqrt(1.0 / maxf(0.5, sy)), sy), 0.0, Vector2.ZERO)
		* Transform2D(float(s["rot"]), mid) * Transform2D(0.0, -mid))
	_gast(da, str(s["pose"]))
	draw_set_transform_matrix(Transform2D.IDENTITY)

## The guest on (0, 0) in pose `pose`, as large in every pose as he is when he
## stands: `BordVlak.dier` gives every plate the same height, and a hanging head
## would make him grow.
func _gast(hoog: float, pose: String) -> void:
	var g := State.gast_van(str(p.get("gast", "")))
	var kind := str(g.get("kind", "hond"))
	var acc = g.get("accessoires", [])
	var staat = Art.dier(kind, "rust", 6, acc)
	var pl = Art.dier(kind, pose, 6, acc)
	if staat == null or pl == null:
		return
	# a long one (the fox with his tail, the elephant) is a little smaller: he has
	# the room left of the tower and no more
	var f := hoog / maxf(float(staat.h), float(staat.w) * 0.98)
	var hoek := Vector2(float(pl.dx) - float(staat.dx) - float(staat.w) * 0.5, float(pl.dy - staat.dy - staat.h)) * f
	draw_texture_rect(pl.tex, Rect2(hoek, Vector2(pl.w, pl.h) * f), false)

## The net in front of the tower: it slides in while he looks round, sags under
## him and throws him back up.
func _net(m: Dictionary, t: float) -> void:
	var b: float = m["b"]
	var in_beeld := clampf((t - T_TOP) / 0.26, 0.0, 1.0)
	var c: Vector2 = (m["net"] as Vector2) + Vector2((1.0 - in_beeld) * b * 2.0, 0.0)
	var rx := b * 0.54
	var ry := b * 0.115
	var zak := b * 0.16 * maxf(0.0, _veer(t - T_NET, 5.0, 16.0))
	_ellips(c, rx, ry, Color("#C9463F"))
	_ellips(c, rx * 0.86, ry * 0.78, Color("#33283F"))
	for i in range(-3, 4):
		var x := float(i) / 3.6
		var d := sqrt(maxf(0.0, 1.0 - x * x))
		draw_line(c + Vector2(x * rx * 0.84, -d * ry * 0.74), c + Vector2(x * rx * 0.70, d * ry * 0.5 + zak * d), Color("#F3E6CF"), 1.3)
	for i in range(-1, 2):
		var y := float(i) / 2.0
		var d := sqrt(maxf(0.0, 1.0 - y * y))
		draw_line(c + Vector2(-d * rx * 0.82, y * ry), c + Vector2(d * rx * 0.82, y * ry), Color("#F3E6CF"), 1.3)

func _confetti(v: Rect2, m: Dictionary, t: float) -> void:
	var u := t - T_LAND
	var laag := float(m["g"]) + 7.0 * float(m["e"])
	for i in 60:
		var a := fposmod(float(i) * 0.6180339, 1.0)
		var c := fposmod(float(i) * 0.7548776, 1.0)
		var x := v.position.x + 8.0 + a * (v.size.x - 16.0)
		# at last it lies in front of the drums, never over a number
		var eind := lerpf(laag, v.end.y - 6.0, fposmod(c * 7.3, 1.0))
		var y := v.position.y - v.size.y * 0.9 * c + v.size.y * (0.9 + 0.35 * a) * u
		var ligt := t > 20.0 or y >= eind
		if ligt:
			y = eind
		elif y < v.position.y + 2.0:
			continue
		else:
			x += sin(u * 5.0 + float(i)) * 6.0
		var z := 4.0 + 2.5 * a
		var plat := 0.5 if ligt else absf(sin(u * 8.0 + float(i) * 1.7))
		draw_rect(Rect2(clampf(x, v.position.x + 4.0, v.end.x - 8.0), y, z, maxf(1.6, z * plat)), CONFETTI[i % CONFETTI.size()])

# --------------------------------------------------------------- de toeter

## The clown's horn on a string: squeeze it.  When it has honked twice its ball
## is flat (`toeter` 0) until the next turn.
func _toeter() -> void:
	var r := toeter_vak()
	var u := _sinds(_toet)
	var knijp := 0.35 * exp(-7.0 * u) * absf(cos(17.0 * u)) if u < 0.7 else 0.0
	var leeg := int(p.get("toeter", 0)) <= 0
	var c := r.get_center()
	var z := r.size.x
	draw_line(Vector2(c.x, 1.0), c - Vector2(0, z * 0.22), Color("#E9CF9C"), 2.0)
	draw_set_transform(c, -0.35 + (0.16 * sin(u * 40.0) * exp(-6.0 * u) if u < 0.7 else 0.0), Vector2.ONE)
	# the brass bell to the left, the rubber ball to the right
	draw_colored_polygon(PackedVector2Array([Vector2(z * 0.14, -z * 0.06), Vector2(-z * 0.20, -z * 0.09),
		Vector2(-z * 0.42, -z * 0.27), Vector2(-z * 0.42, z * 0.27), Vector2(-z * 0.20, z * 0.09), Vector2(z * 0.14, z * 0.06)]), GOUD)
	draw_colored_polygon(PackedVector2Array([Vector2(z * 0.14, z * 0.01), Vector2(-z * 0.20, z * 0.02),
		Vector2(-z * 0.42, z * 0.10), Vector2(-z * 0.42, z * 0.27), Vector2(-z * 0.20, z * 0.09), Vector2(z * 0.14, z * 0.06)]), GOUD_D)
	_ellips(Vector2(-z * 0.42, 0), z * 0.07, z * 0.27, Color("#8A5A20"))
	_ellips(Vector2(z * 0.28, 0), z * 0.18 * (1.0 - knijp), z * (0.09 if leeg else 0.18) * (1.0 + knijp * 0.6), Color("#D9534A"))
	if not leeg:
		_ellips(Vector2(z * 0.24, -z * 0.07), z * 0.05, z * 0.035, Color("#F4A79C"))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if u < 0.45:
		for i in 3:
			var h := PI + (float(i) - 1.0) * 0.5 - 0.35
			var a := c + Vector2.from_angle(h) * z * 0.55
			draw_line(a, a + Vector2.from_angle(h) * z * 0.2, GOUD, 3.0)
