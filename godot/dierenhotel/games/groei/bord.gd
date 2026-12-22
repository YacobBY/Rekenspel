class_name GroeiBord
extends Control
## The sunflower and its measuring stick LARGE and seen from the front, while
## De zonnebloem runs (the way `feesttafel` brings its pattern forward with
## `FeesttafelBord`).  In the kas the stick is a striped pole of 36 voxels: on a
## phone a centimetre is not even a pixel.  This draws it flat:
##   groep 3/4: the stick up to 100 cm with a number every 10 cm and a tick
##     every 5, the flower beside it with a line from the top of its head to
##     the stick, and a magnifier of 30 cm round the head with a tick every
##     cm — that is what card 1 reads.  From card 2 on the magnifier is gone
##     and two lines carry their numbers ("eerst 47", "nu 63"): no centimetre
##     ticks between them, so the growth is computed, not counted.
##   groep 5: the stick up to 2 m ("1 m", "2 m"), a sign in the soil under the
##     flower ("1 m 35 cm"); from card 2 on a second, shorter flower with its
##     own sign ("48 cm").
##   After the last right answer a watering can pours and the flower grows a
##   little (a bigger head), at the end a few sparkles.
##
## Not a button: a tap goes through it.  `Hits` puts it down (`kind: "eigen"`);
## its size it asks the game at every placement (`meet`).

const KL_PAPIER := Color("#FFF7EC")
const KL_PAPIER_D := Color("#E8DCCB")
const KL_LUCHT := Color("#EAF5EC")
const KL_GROND := Color("#8C6A4E")
const KL_GROND_D := Color("#77583F")
const KL_LAT := Color("#FFFFFF")
const KL_LAT_B := Color("#F9D7D2")      ## every other ten a pale red, as on a garden pole
const KL_LAT_RAND := Color("#C9B8A6")
const KL_STENGEL := Color("#7FA85F")
const KL_BLAD := Color("#86B86F")
const KL_ZON := Color("#FFD45C")
const KL_ZON_D := Color("#F2B33D")
const KL_HART := Color("#8A5A36")
const KL_INKT := Color("#4A3B33")
const KL_ZACHT := Color("#9C8B7E")
const KL_LOEP := Color("#7C9CB4")
const KL_BORD := Color("#FFFDF6")
const KL_GIETER := Color("#7DB3A0")
const KL_GIETER_D := Color("#679B89")
const KL_DRUP := Color("#7FC4EA")
const KL_GOUD := Color("#F2C14E")
const KL_SCHADUW := Color(0.29, 0.231, 0.2, 0.16)

## In units (u):
const PAD := 0.3
const OV_H := 7.0           ## the stick's panel
const OV_W4 := 4.6          ## groep 3/4: numbers, stick, flower, the two tags
const OV_W5 := 5.2          ## groep 5: labels, stick, two flowers
const GAT := 0.4
const ZW := 3.0             ## the magnifier
const TOP := 0.45           ## above the top of the stick (its label, the head)
const GROND4 := 0.45
const GROND5 := 1.05        ## groep 5: the signs stand in the soil
const LAT_X := 0.95
const LAT_W := 0.42
const BLOEM4 := 2.25
const BLOEM5_A := 2.35
const BLOEM5_B := 4.15
const KOP4 := 0.42
const KOP5 := 0.34
const GIET_MAX := 4

## An upright phone (`Ui.staand`): the board stands beside the gardener over the
## whole height of the room part, so there it is narrow and high: the stick gets
## every pixel of the height (`p.hoog`: the panel's height in u, 0 = elsewhere),
## the magnifier nestles against it, letters and tags are bigger.
const STAAND_W := 6.2         ## panel (+ magnifier) in u
const STAAND_PAD := 0.15
const STAAND_HOOG_MIN := 6.4
const STAAND_HOOG_MAX := 9.6

## The measures in u for these params.
static func maten(q: Dictionary) -> Dictionary:
	var groot := int(q.get("band", 4)) >= 5
	var hoog := float(q.get("hoog", 0.0))
	if hoog <= 0.0:
		return {"pad": PAD, "ov_h": OV_H, "ov_w": OV_W5 if groot else OV_W4, "gat": GAT, "zw": ZW,
			"lat_x": LAT_X, "bloem4": BLOEM4, "a5": BLOEM5_A, "b5": BLOEM5_B, "fs": 0.32,
			"fs_tag": 0.32, "loep_rand": 0.4}
	var gat := 0.25
	var zw := 2.95
	return {"pad": STAAND_PAD, "ov_h": hoog, "gat": gat, "zw": zw,
		"ov_w": STAAND_W - gat - zw if loep(q) else STAAND_W,
		"lat_x": 1.05, "bloem4": 2.3 if loep(q) else 2.7, "a5": 2.6, "b5": 4.95, "fs": 0.36,
		"fs_tag": 0.46, "loep_rand": 0.27}

var p: Dictionary = {}
var meet: Callable = Callable()
var _font: Font = null

func _init() -> void:
	name = "GroeiBord"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE

func inhoud_maat() -> Vector2:
	var m: Vector2 = meet.call() if meet.is_valid() else custom_minimum_size
	if meet.is_valid():
		custom_minimum_size = Vector2.ZERO
	return Vector2(maxf(48.0, m.x), maxf(48.0, m.y))

## Show this (`spel.gd:bord_params`): band, lat, H, G, K, stap, giet, hoog.
func zet(params: Dictionary) -> void:
	p = params.duplicate(true)
	queue_redraw()

## Is the magnifier there?  Only while card 1 of groep 3/4 is asked.
static func loep(q: Dictionary) -> bool:
	return int(q.get("band", 4)) <= 4 and str(q.get("stap", "v1")) == "v1"

## What the board shows in words and numbers now — the test reads this to prove
## nothing gives an answer away before its tap.  {tags: [..], cm_streepjes,
## venster: [lo, hi] or []}.
static func inhoud(q: Dictionary) -> Dictionary:
	var band := int(q.get("band", 4))
	var stap := str(q.get("stap", "v1"))
	var h := int(q.get("H", 0))
	var tags: Array[String] = []
	var venster: Array = []
	if band <= 4:
		if stap != "v1":
			tags.append(GroeiBeurt.T_EERST % int(q.get("G", 0)))
			tags.append(GroeiBeurt.T_NU % h)
		else:
			var v := GroeiBeurt.venster(h, int(q.get("lat", GroeiBeurt.LAT_KLEIN)))
			venster = [v.x, v.y]
	else:
		tags.append(GroeiBeurt.maat(h) if stap == "v1" else "%d cm" % h)
		if stap != "v1":
			tags.append(GroeiBeurt.maat(int(q.get("K", 0))))
	return {"tags": tags, "cm_streepjes": loep(q), "venster": venster}

## The size of the board in units for these params.
static func cellen(q: Dictionary) -> Vector2:
	var m := maten(q)
	var w: float = 2.0 * float(m["pad"]) + float(m["ov_w"])
	if loep(q):
		w += float(m["gat"]) + float(m["zw"])
	return Vector2(w, 2.0 * float(m["pad"]) + float(m["ov_h"]))

static func maat_bij(cel: float, q: Dictionary) -> Vector2:
	return (cellen(q) * cel).floor()

func _cel() -> float:
	var c := cellen(p)
	return minf(size.x / c.x, size.y / c.y)

func _draw() -> void:
	if size.x < 16.0 or size.y < 16.0 or p.is_empty():
		return
	var u := _cel()
	var heel := Rect2(Vector2.ZERO, size)
	draw_style_box(_vlak(KL_SCHADUW, u * 0.3), heel.grow_individual(0, 0, 0, u * 0.08))
	draw_style_box(_vlak(KL_PAPIER_D, u * 0.28), heel)
	draw_style_box(_vlak(KL_PAPIER, u * 0.24), heel.grow_individual(0, 0, 0, -u * 0.08))
	var o := (size - cellen(p) * u) * 0.5
	var band := int(p.get("band", 4))
	var m := maten(p)
	var ov := Rect2(o + Vector2(m["pad"], m["pad"]) * u, Vector2(m["ov_w"], m["ov_h"]) * u)
	_paneel(ov, u, band)
	if loep(p):
		var z := Rect2(Vector2(ov.end.x + float(m["gat"]) * u, ov.position.y),
			Vector2(m["zw"], m["ov_h"]) * u)
		_loep(ov, z, u)

## Where c centimetres stand on the panel.
func _y(ov: Rect2, u: float, band: int, c: float) -> float:
	var grond := GROND5 if band >= 5 else GROND4
	var y0 := ov.end.y - grond * u
	var y1 := ov.position.y + TOP * u
	var lat := float(int(p.get("lat", GroeiBeurt.LAT_GROOT if band >= 5 else GroeiBeurt.LAT_KLEIN)))
	return y0 - (y0 - y1) * c / maxf(1.0, lat)

func _paneel(ov: Rect2, u: float, band: int) -> void:
	var f := _lettertype()
	var mt := maten(p)
	var bloem4: float = mt["bloem4"]
	var bloem5_a: float = mt["a5"]
	var bloem5_b: float = mt["b5"]
	var lat := int(p.get("lat", GroeiBeurt.LAT_GROOT if band >= 5 else GroeiBeurt.LAT_KLEIN))
	var stap := str(p.get("stap", "v1"))
	var h := int(p.get("H", 0))
	draw_style_box(_vlak(KL_LUCHT, u * 0.18), ov)
	var y0 := _y(ov, u, band, 0.0)
	var grond := Rect2(Vector2(ov.position.x, y0), Vector2(ov.size.x, ov.end.y - y0))
	draw_style_box(_vlak(KL_GROND, u * 0.14), grond)
	draw_rect(Rect2(grond.position, Vector2(grond.size.x, maxf(2.0, u * 0.08))), KL_GROND_D)
	# the stick: a pale band per other ten, ticks, numbers on the left
	var lx: float = ov.position.x + float(maten(p)["lat_x"]) * u
	var lw := LAT_W * u
	var ytop := _y(ov, u, band, float(lat))
	draw_rect(Rect2(Vector2(lx - 1.0, ytop - 1.0), Vector2(lw + 2.0, y0 - ytop + 2.0)), KL_LAT_RAND)
	draw_rect(Rect2(Vector2(lx, ytop), Vector2(lw, y0 - ytop)), KL_LAT)
	for t in range(0, lat, 10):
		if t % 20 >= 10:
			var a := _y(ov, u, band, float(t + 10))
			var b := _y(ov, u, band, float(t))
			draw_rect(Rect2(Vector2(lx, a), Vector2(lw, b - a)), KL_LAT_B)
	var fs := clampf(u * float(mt["fs"]), 10.0, 24.0)
	var stap10 := 10
	if band <= 4 and absf(_y(ov, u, band, 0.0) - _y(ov, u, band, 10.0)) < fs * 1.1:
		stap10 = 20
	for c in range(0, lat + 1, 5 if band <= 4 else 10):
		var y := _y(ov, u, band, float(c))
		var lang := lw * 0.3
		if band <= 4:
			lang = lw if c % 10 == 0 else lw * 0.5
		else:
			lang = lw if c % 100 == 0 else (lw * 0.6 if c % 50 == 0 else lw * 0.3)
		draw_line(Vector2(lx, y), Vector2(lx + lang, y), KL_INKT, maxf(1.0, u * 0.03))
		var label := ""
		if band <= 4:
			if c % stap10 == 0:
				label = str(c)
		elif c % 100 == 0:
			label = "0" if c == 0 else GroeiBeurt.T_METER % roundi(c / 100.0)
		if not label.is_empty():
			_tekst(f, label, Rect2(Vector2(ov.position.x, y - fs), Vector2(lx - ov.position.x - u * 0.2, fs * 2.0)),
				fs, KL_INKT, HORIZONTAL_ALIGNMENT_RIGHT)
	var giet := clampi(int(p.get("giet", 0)), 0, GIET_MAX)
	var groei := 1.0 + 0.07 * float(giet)
	if band <= 4:
		var bx := ov.position.x + bloem4 * u
		var r := KOP4 * u
		if stap != "v1":
			var g := int(p.get("G", 0))
			var yg := _y(ov, u, band, float(g))
			_streep(Vector2(lx + lw, yg), Vector2(bx + r * 1.2, yg), KL_ZACHT, maxf(1.5, u * 0.05), true)
		_bloem(bx, y0, _y(ov, u, band, float(h)), r, groei, u)
		_wijzer(Vector2(lx + lw, _y(ov, u, band, float(h))), bx, u)
		if loep(p):
			var v := GroeiBeurt.venster(h, lat)
			var a := _y(ov, u, band, float(v.y))
			var b := _y(ov, u, band, float(v.x))
			var kader := Rect2(Vector2(lx - u * 0.06, a), Vector2(lw + u * 0.12, b - a))
			draw_rect(kader, KL_LOEP, false, maxf(2.0, u * 0.07))
		else:
			# the two tags: "eerst 47" low, "nu 63" high, never on top of each other
			var tx := bx + r * 1.35
			var tw := ov.end.x - tx - u * 0.08
			var ft := clampf(u * float(mt["fs_tag"]), 10.0, 24.0)
			var th := ft * 1.5
			if float(p.get("hoog", 0.0)) > 0.0:
				tw = minf(tw, ft * 5.4)       # a tag, not a bar over the whole panel
			var yh := _y(ov, u, band, float(h))
			var yg := _y(ov, u, band, float(int(p.get("G", 0))))
			var ty_h := yh - th * 0.5
			var ty_g := maxf(yg - th * 0.5, ty_h + th + 2.0)
			_label(f, GroeiBeurt.T_NU % h, Rect2(Vector2(tx, ty_h), Vector2(tw, th)), ft, KL_INKT)
			_label(f, GroeiBeurt.T_EERST % int(p.get("G", 0)), Rect2(Vector2(tx, ty_g), Vector2(tw, th)),
				ft, KL_ZACHT)
		_gieter(bx, _y(ov, u, band, float(h)), r * groei, giet, u)
	else:
		var r := KOP5 * u
		var ax := ov.position.x + bloem5_a * u
		var bx2 := ov.position.x + bloem5_b * u
		var tekst_a := GroeiBeurt.maat(h) if stap == "v1" else "%d cm" % h
		_wijzer(Vector2(lx + lw, _y(ov, u, band, float(h))), ax, u)
		_bloem(ax, y0, _y(ov, u, band, float(h)), r, groei, u)
		var bw := (bloem5_b - bloem5_a) * u - u * 0.15
		_bordje(f, tekst_a, Vector2(ax, y0), bw, u)
		if stap != "v1":
			var k := int(p.get("K", 0))
			_bloem(bx2, y0, _y(ov, u, band, float(k)), r, 1.0, u)
			_bordje(f, GroeiBeurt.maat(k), Vector2(bx2, y0), minf(bw, (ov.end.x - bx2) * 2.0 - u * 0.1), u)
		_gieter(ax, _y(ov, u, band, float(h)), r * groei, giet, u)
	if stap == "af":
		var hx := ov.position.x + (bloem4 if band <= 4 else bloem5_a) * u
		var hy := _y(ov, u, band, float(h))
		for i in 6:
			var hoek := TAU * float(i) / 6.0 + 0.3
			var m := Vector2(hx, hy + KOP4 * u) + Vector2(cos(hoek), sin(hoek)) * u * 0.85
			draw_circle(m, u * 0.07, KL_GOUD)

## A flower: a stem from the soil, two leaves, and a head whose TOP is at `ytop`.
func _bloem(x: float, y0: float, ytop: float, r: float, groei: float, u: float) -> void:
	var rr := r * groei
	var midden := Vector2(x, ytop + rr)
	draw_line(Vector2(x, y0), midden, KL_STENGEL, maxf(2.0, u * 0.11))
	var lengte := y0 - midden.y
	for i in 2:
		var y := y0 - lengte * (0.3 + 0.28 * float(i))
		var kant := -1.0 if i == 0 else 1.0
		_blad(Vector2(x + kant * u * 0.26, y), u * 0.26 * groei, u * 0.12 * groei, kant)
	draw_circle(midden, rr, KL_ZON_D)
	draw_circle(midden, rr * 0.86, KL_ZON)
	draw_circle(midden, rr * 0.48, KL_HART)

func _blad(m: Vector2, rx: float, ry: float, kant: float) -> void:
	var pts := PackedVector2Array()
	for i in 12:
		var a := TAU * float(i) / 12.0
		var v := Vector2(cos(a) * rx, sin(a) * ry).rotated(-0.45 * kant)
		pts.append(m + v)
	draw_colored_polygon(pts, KL_BLAD)

## The line from the top of the head to the stick, with a small arrow on it.
func _wijzer(op_lat: Vector2, bloem_x: float, u: float) -> void:
	var dik := maxf(2.0, u * 0.06)
	draw_line(op_lat, Vector2(bloem_x, op_lat.y), KL_INKT, dik)
	var s := u * 0.14
	draw_colored_polygon(PackedVector2Array([op_lat, op_lat + Vector2(s * 1.4, -s),
		op_lat + Vector2(s * 1.4, s)]), KL_INKT)

func _streep(a: Vector2, b: Vector2, kl: Color, dik: float, gestreept: bool) -> void:
	if not gestreept:
		draw_line(a, b, kl, dik)
		return
	var lengte := a.distance_to(b)
	var stuk := maxf(4.0, dik * 3.0)
	var t := 0.0
	while t < lengte:
		draw_line(a.lerp(b, t / lengte), a.lerp(b, minf(lengte, t + stuk) / lengte), kl, dik)
		t += stuk * 2.0

## A plant sign stuck in the soil under a flower (groep 5).
func _bordje(f: Font, t: String, voet: Vector2, breed: float, u: float) -> void:
	var h := (GROND5 - 0.3) * u
	var r := Rect2(Vector2(voet.x - breed * 0.5, voet.y + u * 0.14), Vector2(breed, h))
	draw_style_box(_vlak(KL_LAT_RAND, u * 0.1), r.grow(1.5))
	draw_style_box(_vlak(KL_BORD, u * 0.1), r)
	# one size for every sign (the longest is "1 m 88 cm"), so no sign shouts
	var fs := clampf(minf(h * 0.62, breed / 9.0 * 1.75), 10.0, 26.0)
	_tekst(f, t, r, fs, KL_INKT)

## A tag beside the stick: a rounded white label with a number.
func _label(f: Font, t: String, r: Rect2, fs: float, kl: Color) -> void:
	draw_style_box(_vlak(KL_BORD, r.size.y * 0.3), r)
	_tekst(f, t, r, fs, kl)

## The magnifier: 30 cm of the stick round the head, a tick per cm, a number
## per ten, the top of the head touching the line.
func _loep(ov: Rect2, z: Rect2, u: float) -> void:
	var band := int(p.get("band", 4))
	var h := int(p.get("H", 0))
	var lat := int(p.get("lat", GroeiBeurt.LAT_KLEIN))
	var v := GroeiBeurt.venster(h, lat)
	var f := _lettertype()
	# the two lines from the frame on the stick to the magnifier
	var lx: float = ov.position.x + float(maten(p)["lat_x"]) * u
	var lw := LAT_W * u
	var a := _y(ov, u, band, float(v.y))
	var b := _y(ov, u, band, float(v.x))
	draw_line(Vector2(lx + lw + u * 0.06, a), z.position, KL_LOEP, maxf(1.0, u * 0.03))
	draw_line(Vector2(lx + lw + u * 0.06, b), Vector2(z.position.x, z.end.y), KL_LOEP, maxf(1.0, u * 0.03))
	draw_style_box(_vlak(KL_LOEP, u * 0.3), z)
	var binnen := z.grow(-maxf(3.0, u * 0.09))
	draw_style_box(_vlak(KL_LAT, u * 0.24), binnen)
	var rand: float = float(maten(p)["loep_rand"]) * u
	var y1 := binnen.position.y + rand
	var y0 := binnen.end.y - rand
	var sx := binnen.position.x + u * 0.95
	var sw := u * 0.5
	var yc := func(c: float) -> float: return y0 - (y0 - y1) * (c - float(v.x)) / float(GroeiBeurt.VENSTER)
	draw_rect(Rect2(Vector2(sx - 1.0, y1 - rand * 0.5), Vector2(sw + 2.0, y0 - y1 + rand)), KL_LAT_RAND)
	draw_rect(Rect2(Vector2(sx, y1 - rand * 0.5), Vector2(sw, y0 - y1 + rand)), KL_LAT)
	for t in range(v.x, v.y, 10):
		if t % 20 >= 10:
			draw_rect(Rect2(Vector2(sx, yc.call(float(t + 10))), Vector2(sw, yc.call(float(t)) - yc.call(float(t + 10)))), KL_LAT_B)
	var fs := clampf(u * 0.34, 10.0, 26.0)
	for c in range(v.x, v.y + 1):
		var y: float = yc.call(float(c))
		var lang := sw * 0.35
		if c % 10 == 0:
			lang = sw
		elif c % 5 == 0:
			lang = sw * 0.65
		draw_line(Vector2(sx, y), Vector2(sx + lang, y), KL_INKT, maxf(1.0, u * (0.045 if c % 5 == 0 else 0.03)))
		if c % 10 == 0:
			_tekst(f, str(c), Rect2(Vector2(binnen.position.x, y - fs), Vector2(sx - binnen.position.x - u * 0.08, fs * 2.0)),
				fs, KL_INKT, HORIZONTAL_ALIGNMENT_RIGHT)
	# the head, its top on the line
	var yh: float = yc.call(float(h))
	var rz := u * 0.45
	var kx := binnen.end.x - rz - u * 0.12
	draw_circle(Vector2(kx, yh + rz), rz, KL_ZON_D)
	draw_circle(Vector2(kx, yh + rz), rz * 0.86, KL_ZON)
	draw_circle(Vector2(kx, yh + rz), rz * 0.48, KL_HART)
	_wijzer(Vector2(sx + sw, yh), kx, u)

## The watering can over the head while it pours (giet 1 … 4), and its drops.
func _gieter(x: float, ytop: float, r: float, giet: int, u: float) -> void:
	if giet <= 0:
		return
	var c := Vector2(x + r + u * 0.55, ytop - u * 0.35)
	if float(p.get("hoog", 0.0)) > 0.0:
		# clear of the tag beside the head ("nu 63"), but never out of the panel
		c.y = maxf(u * 0.45, ytop - u * 0.72)
	var lijf := Rect2(c - Vector2(u * 0.3, u * 0.22), Vector2(u * 0.6, u * 0.44))
	draw_style_box(_vlak(KL_GIETER, u * 0.08), lijf)
	draw_line(lijf.position + Vector2(0, u * 0.3), lijf.position + Vector2(-u * 0.38, u * 0.12),
		KL_GIETER_D, maxf(2.0, u * 0.08))
	draw_line(lijf.end - Vector2(0, u * 0.12), lijf.end + Vector2(u * 0.12, -u * 0.36),
		KL_GIETER_D, maxf(2.0, u * 0.06))
	var tuit := lijf.position + Vector2(-u * 0.4, u * 0.12)
	for i in giet:
		var d := tuit + Vector2(-u * 0.05 * float(i), u * (0.16 + 0.14 * float(i)))
		draw_circle(d, u * 0.05, KL_DRUP)

func _lettertype() -> Font:
	if _font == null:
		_font = UiThema.laad_font(true)
		if _font == null:
			_font = ThemeDB.fallback_font
	return _font

func _tekst(f: Font, t: String, r: Rect2, hoog: float, kl := KL_INKT,
		uitlijn := HORIZONTAL_ALIGNMENT_CENTER) -> void:
	if f == null:
		return
	var maat := maxi(10, int(hoog))
	var asc := f.get_ascent(maat)
	var desc := f.get_descent(maat)
	var y := r.position.y + (r.size.y + asc - desc) * 0.5
	draw_string(f, Vector2(r.position.x, y), t, uitlijn, r.size.x, maat, kl)

func _vlak(kl: Color, hoek: float) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = kl
	s.set_corner_radius_all(int(hoek))
	s.anti_aliasing = true
	return s
