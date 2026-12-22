class_name BallonBord
extends Control
## The sky with the hot-air balloon and its height meter LARGE and seen from the
## front, while De luchtballon runs (the way `groei` brings its measuring stick
## forward with `GroeiBord`).  Through the window of kamer 2 the balloon is a
## few voxels; this draws the meter flat:
##   groep 3/4: the meter 0 … 100 m, a number every 10, a mark every 5; the
##     balloon beside it with a line from the bottom of its basket to the
##     meter.  On card 1, when the balloon is not on a mark, a magnifier from
##     the ten below to the ten above with a mark per metre and only the two
##     tens numbered — that is what card 1 reads.
##   groep 5: the meter 0 … 1000 m, a number every 100, a mark every 50; the
##     magnifier goes from hundred to hundred with a mark per 10.
##   Card 2: the magnifier is gone, the balloon carries its height ("37 m")
##   and a second tag right against it carries the jump with a small arrow
##   inside ("⬆ 25 m"): nothing points at a height on the meter, so where the
##   balloon ends cannot be read off, only worked out.
##   After the last right answer the balloon glides to its new height (or to
##   1000 m) and its tag says so.
##
## Not a button: a tap goes through it.  `Hits` puts it down (`kind: "eigen"`);
## its size it asks the game at every placement (`meet`).

const KL_PAPIER := Color("#FFF7EC")
const KL_PAPIER_D := Color("#E8DCCB")
const KL_LUCHT := Color("#DDEFFA")
const KL_WOLK := Color("#FFFFFF")
const KL_GRAS := Color("#9CCB86")
const KL_GRAS_D := Color("#86B86F")
const KL_LAT := Color("#FFFFFF")
const KL_LAT_B := Color("#E3F0FA")      ## every other ten a pale blue band
const KL_LAT_RAND := Color("#B8C7D3")
const KL_INKT := Color("#4A3B33")
const KL_ZACHT := Color("#9C8B7E")
const KL_LOEP := Color("#7C9CB4")
const KL_BORD := Color("#FFFDF6")
const KL_PIJL := Color("#E07A5F")
const KL_MAND := Color("#B98A5E")
const KL_MAND_D := Color("#9C7148")
const KL_TOUW := Color("#8C7A6B")
const KL_BALLON := [Color("#F28B82"), Color("#F7D26A"), Color("#7FC4EA")]
const KL_SCHADUW := Color(0.29, 0.231, 0.2, 0.16)

## In units (u):
const PAD := 0.3
const OV_H := 7.0           ## the sky panel
const OV_W := 5.0           ## numbers, meter, balloon, tag and arrow
const GAT := 0.4
const ZW := 2.7             ## the magnifier
const TOP := 1.35           ## above the top of the meter: the envelope of a balloon at the very top
const GROND := 0.45         ## the grass under 0
const LAT_X := 1.25         ## room for "1000" left of it
const LAT_W := 0.34
const BALLON_X := 2.55
const R := 0.4              ## the envelope's radius
const MAND := 0.24          ## the basket's side

var p: Dictionary = {}
var meet: Callable = Callable()
var _font: Font = null

func _init() -> void:
	name = "BallonBord"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE

func inhoud_maat() -> Vector2:
	var m: Vector2 = meet.call() if meet.is_valid() else custom_minimum_size
	if meet.is_valid():
		custom_minimum_size = Vector2.ZERO
	return Vector2(maxf(48.0, m.x), maxf(48.0, m.y))

## Show this (`spel.gd:bord_params`): band, H, J, soort, uitkomst, stap, vlieg.
func zet(params: Dictionary) -> void:
	p = params.duplicate(true)
	queue_redraw()

## Is the magnifier there?  Only on card 1, when the balloon is not on a mark.
static func loep(q: Dictionary) -> bool:
	var band := int(q.get("band", 4))
	var streep := int(BallonBeurt.schaal(band)["streep"])
	return str(q.get("stap", "v1")) == "v1" and int(q.get("H", 0)) % streep != 0

## Where the balloon hangs now: H, on its way to the new height while it flies.
static func hoogte(q: Dictionary) -> float:
	var h := float(int(q.get("H", 0)))
	var stap := str(q.get("stap", "v1"))
	if stap != "vlieg" and stap != "af":
		return h
	var doel := 1000.0 if str(q.get("soort", "")) == BallonBeurt.TOT else float(int(q.get("uitkomst", 0)))
	var t := 1.0 if stap == "af" else clampf(float(int(q.get("vlieg", 0))) / float(maxi(1, VLIEG_N)), 0.0, 1.0)
	return lerpf(h, doel, t)

const VLIEG_N := 6

## On an upright phone (`Ui.staand`) no number on the board is under this, and
## the two tags of card 2 — the sum itself — are written larger.
const LETTER_STAAND := 12.0
const TAG_STAAND := 17.0

## What the board shows in words and numbers now — the test reads this to prove
## nothing gives an answer away before its tap.  {tags: [..], fijn: the
## magnifier, venster: [lo, hi] or []}.  The numbers of the meter itself are
## `BallonBeurt.meter_getallen`.
static func inhoud(q: Dictionary) -> Dictionary:
	var stap := str(q.get("stap", "v1"))
	var h := int(q.get("H", 0))
	var band := int(q.get("band", 4))
	var tags: Array[String] = []
	var venster: Array = []
	if stap == "v2":
		tags.append(BallonBeurt.T_M % h)
		if str(q.get("soort", "")) != BallonBeurt.TOT:
			tags.append(BallonBeurt.T_M % int(q.get("J", 0)))
	elif stap == "vlieg" or stap == "af":
		var doel := 1000 if str(q.get("soort", "")) == BallonBeurt.TOT else int(q.get("uitkomst", 0))
		tags.append(BallonBeurt.T_M % doel)
	if loep(q):
		var v := BallonBeurt.venster(h, band)
		venster = [v.x, v.y]
	return {"tags": tags, "fijn": loep(q), "venster": venster}

## The size of the board in units for these params.
static func cellen(q: Dictionary) -> Vector2:
	var w := 2.0 * PAD + OV_W
	if loep(q):
		w += GAT + ZW
	return Vector2(w, 2.0 * PAD + OV_H)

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
	var ov := Rect2(o + Vector2(PAD, PAD) * u, Vector2(OV_W, OV_H) * u)
	_paneel(ov, u)
	if loep(p):
		var z := Rect2(Vector2(ov.end.x + GAT * u, ov.position.y), Vector2(ZW, OV_H) * u)
		_loep(ov, z, u)

func _max() -> int:
	return int(BallonBeurt.schaal(int(p.get("band", 4)))["max"])

## Where `m` metres stand on the panel.
func _y(ov: Rect2, u: float, m: float) -> float:
	var y0 := ov.end.y - GROND * u
	var y1 := ov.position.y + TOP * u
	return y0 - (y0 - y1) * m / maxf(1.0, float(_max()))

func _paneel(ov: Rect2, u: float) -> void:
	var f := _lettertype()
	var band := int(p.get("band", 4))
	var s := BallonBeurt.schaal(band)
	var mx := int(s["max"])
	var getal := int(s["getal"])
	var streep := int(s["streep"])
	var stap := str(p.get("stap", "v1"))
	draw_style_box(_vlak(KL_LUCHT, u * 0.18), ov)
	# a few clouds, always in the same places
	for w in [[0.62, 0.16, 0.5], [0.78, 0.48, 0.42], [0.55, 0.72, 0.36]]:
		var m := ov.position + Vector2(ov.size.x * float(w[0]), ov.size.y * float(w[1]))
		var r := float(w[2]) * u
		draw_circle(m, r * 0.7, KL_WOLK)
		draw_circle(m + Vector2(-r * 0.7, r * 0.15), r * 0.5, KL_WOLK)
		draw_circle(m + Vector2(r * 0.7, r * 0.18), r * 0.45, KL_WOLK)
	var y0 := _y(ov, u, 0.0)
	var gras := Rect2(Vector2(ov.position.x, y0), Vector2(ov.size.x, ov.end.y - y0))
	draw_style_box(_vlak(KL_GRAS, u * 0.14), gras)
	draw_rect(Rect2(gras.position, Vector2(gras.size.x, maxf(2.0, u * 0.08))), KL_GRAS_D)
	# the meter: a pale band per other ten (hundred), marks, numbers on the left
	var lx := ov.position.x + LAT_X * u
	var lw := LAT_W * u
	var ytop := _y(ov, u, float(mx))
	draw_rect(Rect2(Vector2(lx - 1.0, ytop - 1.0), Vector2(lw + 2.0, y0 - ytop + 2.0)), KL_LAT_RAND)
	draw_rect(Rect2(Vector2(lx, ytop), Vector2(lw, y0 - ytop)), KL_LAT)
	for t in range(0, mx, getal):
		if t % (2 * getal) >= getal:
			var a := _y(ov, u, float(t + getal))
			var b := _y(ov, u, float(t))
			draw_rect(Rect2(Vector2(lx, a), Vector2(lw, b - a)), KL_LAT_B)
	var fs := clampf(u * 0.3, LETTER_STAAND if Ui.staand() else 10.0, 24.0)
	var stap_getal := getal
	if absf(_y(ov, u, 0.0) - _y(ov, u, float(getal))) < fs * 1.1:
		stap_getal = getal * 2
	for c in range(0, mx + 1, streep):
		var y := _y(ov, u, float(c))
		var lang := lw if c % getal == 0 else lw * 0.5
		draw_line(Vector2(lx, y), Vector2(lx + lang, y), KL_INKT, maxf(1.0, u * 0.035))
		if c % stap_getal == 0:
			_tekst(f, str(c), Rect2(Vector2(ov.position.x, y - fs), Vector2(lx - ov.position.x - u * 0.15, fs * 2.0)),
				fs, KL_INKT, HORIZONTAL_ALIGNMENT_RIGHT)
	# the balloon, the bottom of its basket at its height
	var hm := hoogte(p)
	var yb := _y(ov, u, hm)
	var bx := ov.position.x + BALLON_X * u
	_wijzer(Vector2(lx + lw, yb), bx - MAND * u * 0.5, u)
	_ballon(Vector2(bx, yb), u)
	if loep(p):
		var v := BallonBeurt.venster(int(p.get("H", 0)), band)
		var a := _y(ov, u, float(v.y))
		var b := _y(ov, u, float(v.x))
		draw_rect(Rect2(Vector2(lx - u * 0.06, a), Vector2(lw + u * 0.12, b - a)), KL_LOEP, false,
			maxf(2.0, u * 0.07))
	var tags := (inhoud(p)["tags"] as Array)
	if tags.is_empty():
		return
	# the tag right of the basket: its height
	var tx := bx + R * u + u * 0.12
	var tw := ov.end.x - tx - u * 0.1
	if Ui.staand():
		fs = clampf(u * 0.44, fs, TAG_STAAND)
	var th := fs * 1.5
	var ty := clampf(yb - th * 0.5, ov.position.y + u * 0.05, ov.end.y - th - u * 0.05)
	_label(f, str(tags[0]), Rect2(Vector2(tx, ty), Vector2(tw, th)), fs, KL_INKT)
	if stap == "v2" and tags.size() > 1:
		# the jump: a tag of its own right against the height tag, with a small
		# arrow INSIDE it — nothing points at a height on the meter, so where the
		# balloon ends cannot be read off, only worked out
		var op := str(p.get("soort", "")) == BallonBeurt.STIJG
		var gat := u * 0.08
		var jy := ty - th - gat if op else ty + th + gat
		if jy < ov.position.y + u * 0.05 or jy + th > ov.end.y - u * 0.05:
			jy = ty + th + gat if op else ty - th - gat
		var r := Rect2(Vector2(tx, jy), Vector2(tw, th))
		draw_style_box(_vlak(KL_PIJL, r.size.y * 0.3), r.grow(1.5))
		draw_style_box(_vlak(KL_BORD, r.size.y * 0.3), r)
		var pw := minf(th * 0.8, tw * 0.3)
		var px := r.position.x + pw * 0.35 + u * 0.06
		var py0 := r.position.y + th * 0.18
		var py1 := r.end.y - th * 0.18
		if op:
			_pijl(Vector2(px + pw * 0.5, py1), Vector2(px + pw * 0.5, py0), u * 0.55)
		else:
			_pijl(Vector2(px + pw * 0.5, py0), Vector2(px + pw * 0.5, py1), u * 0.55)
		var rest := Rect2(Vector2(px + pw, r.position.y), Vector2(r.end.x - px - pw, th))
		if Ui.staand():
			# "260 m" beside the arrow: as large as its room, never cut off
			while fs > LETTER_STAAND and f != null and f.get_string_size(str(tags[1]),
					HORIZONTAL_ALIGNMENT_LEFT, -1, int(fs)).x > rest.size.x - 3.0:
				fs -= 1.0
		_tekst(f, str(tags[1]), rest, fs, KL_PIJL)

## A balloon whose basket's bottom stands at `voet`.
func _ballon(voet: Vector2, u: float) -> void:
	var m := MAND * u
	var mand := Rect2(voet - Vector2(m * 0.5, m), Vector2(m, m))
	var mid := Vector2(voet.x, voet.y - m - u * 0.32 - R * u * 0.9)
	var r := R * u
	draw_line(mand.position, mid + Vector2(-r * 0.62, r * 0.6), KL_TOUW, maxf(1.0, u * 0.03))
	draw_line(Vector2(mand.end.x, mand.position.y), mid + Vector2(r * 0.62, r * 0.6), KL_TOUW,
		maxf(1.0, u * 0.03))
	draw_style_box(_vlak(KL_MAND, m * 0.2), mand)
	draw_rect(Rect2(mand.position, Vector2(m, m * 0.22)), KL_MAND_D)
	# the envelope: three coloured slices and a narrow neck
	var pts := PackedVector2Array()
	for i in 25:
		var a := PI * 1.25 - PI * 1.5 * float(i) / 24.0
		pts.append(mid + Vector2(cos(a), -sin(a)) * r)
	pts.append(mid + Vector2(r * 0.25, r * 1.05))
	pts.append(mid + Vector2(-r * 0.25, r * 1.05))
	draw_colored_polygon(pts, KL_BALLON[0])
	var smal := PackedVector2Array()
	for i in 24:
		var a := TAU * float(i) / 24.0
		smal.append(mid + Vector2(cos(a) * r * 0.42, -sin(a) * r * 0.98))
	draw_colored_polygon(smal, KL_BALLON[1])
	var midden := PackedVector2Array()
	for i in 24:
		var a := TAU * float(i) / 24.0
		midden.append(mid + Vector2(cos(a) * r * 0.14, -sin(a) * r * 0.98))
	draw_colored_polygon(midden, KL_BALLON[2])

## The line from the bottom of the basket to the meter, with a small arrow on it.
func _wijzer(op_lat: Vector2, ballon_x: float, u: float) -> void:
	var dik := maxf(2.0, u * 0.05)
	_streep(op_lat, Vector2(ballon_x, op_lat.y), KL_INKT, dik)
	var s := u * 0.13
	draw_colored_polygon(PackedVector2Array([op_lat, op_lat + Vector2(s * 1.4, -s),
		op_lat + Vector2(s * 1.4, s)]), KL_INKT)

func _streep(a: Vector2, b: Vector2, kl: Color, dik: float) -> void:
	var lengte := a.distance_to(b)
	if lengte <= 0.0:
		return
	var stuk := maxf(4.0, dik * 3.0)
	var t := 0.0
	while t < lengte:
		draw_line(a.lerp(b, t / lengte), a.lerp(b, minf(lengte, t + stuk) / lengte), kl, dik)
		t += stuk * 2.0

func _pijl(van: Vector2, naar: Vector2, u: float) -> void:
	var dik := maxf(3.0, u * 0.12)
	var richting := (naar - van).normalized()
	var punt := u * 0.28
	draw_line(van, naar - richting * punt * 0.8, KL_PIJL, dik)
	var dwars := Vector2(-richting.y, richting.x)
	draw_colored_polygon(PackedVector2Array([naar, naar - richting * punt + dwars * punt * 0.75,
		naar - richting * punt - dwars * punt * 0.75]), KL_PIJL)

## A tag: a rounded white label with a number.
func _label(f: Font, t: String, r: Rect2, fs: float, kl: Color) -> void:
	draw_style_box(_vlak(KL_LAT_RAND, r.size.y * 0.3), r.grow(1.5))
	draw_style_box(_vlak(KL_BORD, r.size.y * 0.3), r)
	_tekst(f, t, r, fs, kl)

## The magnifier: from the number below to the number above, a mark per fine
## step, the half mark longer, only the two ends numbered, a small basket with
## its bottom on its height.
func _loep(ov: Rect2, z: Rect2, u: float) -> void:
	var band := int(p.get("band", 4))
	var s := BallonBeurt.schaal(band)
	var e := int(s["fijn"])
	var streep := int(s["streep"])
	var h := int(p.get("H", 0))
	var v := BallonBeurt.venster(h, band)
	var f := _lettertype()
	var lx := ov.position.x + LAT_X * u
	var lw := LAT_W * u
	var a := _y(ov, u, float(v.y))
	var b := _y(ov, u, float(v.x))
	draw_line(Vector2(lx + lw + u * 0.06, a), z.position, KL_LOEP, maxf(1.0, u * 0.03))
	draw_line(Vector2(lx + lw + u * 0.06, b), Vector2(z.position.x, z.end.y), KL_LOEP, maxf(1.0, u * 0.03))
	draw_style_box(_vlak(KL_LOEP, u * 0.3), z)
	var binnen := z.grow(-maxf(3.0, u * 0.09))
	draw_style_box(_vlak(KL_LUCHT, u * 0.24), binnen)
	var y1 := binnen.position.y + u * 0.45
	var y0 := binnen.end.y - u * 0.45
	var sx := binnen.position.x + u * 1.05
	var sw := u * 0.5
	var span := float(v.y - v.x)
	var yc := func(c: float) -> float: return y0 - (y0 - y1) * (c - float(v.x)) / span
	draw_rect(Rect2(Vector2(sx - 1.0, y1 - u * 0.2), Vector2(sw + 2.0, y0 - y1 + u * 0.4)), KL_LAT_RAND)
	draw_rect(Rect2(Vector2(sx, y1 - u * 0.2), Vector2(sw, y0 - y1 + u * 0.4)), KL_LAT)
	var fs := clampf(u * 0.34, 14.0 if Ui.staand() else 10.0, 26.0)
	for c in range(v.x, v.y + 1, e):
		var y: float = yc.call(float(c))
		var lang := sw * 0.4
		if c == v.x or c == v.y:
			lang = sw
		elif c % streep == 0:
			lang = sw * 0.72
		draw_line(Vector2(sx, y), Vector2(sx + lang, y), KL_INKT,
			maxf(1.0, u * (0.05 if c % streep == 0 else 0.032)))
		if c == v.x or c == v.y:
			_tekst(f, str(c), Rect2(Vector2(binnen.position.x, y - fs), Vector2(sx - binnen.position.x - u * 0.08, fs * 2.0)),
				fs, KL_INKT, HORIZONTAL_ALIGNMENT_RIGHT)
	var yh: float = yc.call(float(h))
	var m := u * 0.42
	var kx := binnen.end.x - m * 0.5 - u * 0.25
	var mand := Rect2(Vector2(kx - m * 0.5, yh - m), Vector2(m, m))
	draw_line(mand.position, mand.position + Vector2(-m * 0.15, -m * 0.9), KL_TOUW, maxf(1.0, u * 0.04))
	draw_line(Vector2(mand.end.x, mand.position.y), Vector2(mand.end.x + m * 0.15, mand.position.y - m * 0.9),
		KL_TOUW, maxf(1.0, u * 0.04))
	draw_style_box(_vlak(KL_MAND, m * 0.2), mand)
	draw_rect(Rect2(mand.position, Vector2(m, m * 0.22)), KL_MAND_D)
	_wijzer(Vector2(sx + sw, yh), mand.position.x, u)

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
