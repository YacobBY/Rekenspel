class_name WeegpostBord
extends Control
## The parcel scale LARGE and seen from the front, while De pakjesweger runs
## (the way `groei` brings its stick forward with `GroeiBord`).  In the
## postkamer the scale is a model of a dozen voxels: its dial is a few pixels.
## This draws it flat:
##   the scale: a red body with a big round dial (270°, 0 lower left), a grey
##     platform on top with the parcel on it, a red needle.
##     groep 3/4: 0 … 10 / 20 kg, a number every 5, a long mark per kilo, a
##     short one per half;  groep 5: 0 … 2000 g, a number every 500, a mark
##     per 100, a short one per 50.  That is what card 1 reads.
##   From card 2 on only the numbered marks are left (nothing to count, only to
##   compute), the parcel carries what card 1 found ("13 kg", "1350 g"), and on
##   the right stands the second parcel with its tag ("8 kg", "1 kg 300 g") or
##   the postage sign ("tot 2 kg").
##   After the last right answer a stamp goes on the parcel, the little cart
##   comes, the parcel goes onto it (the needle back to 0) and it rolls off.
##
## Not a button: a tap goes through it.  `Hits` puts it down (`kind: "eigen"`);
## its size it asks the game at every placement (`meet`).

const KL_PAPIER := Color("#FFF7EC")
const KL_PAPIER_D := Color("#E8DCCB")
const KL_MUUR := Color("#F4E9DA")
const KL_VLOER := Color("#D9B98F")
const KL_VLOER_D := Color("#C4A275")
const KL_ROOD := Color("#E4574B")
const KL_ROOD_D := Color("#C9463B")
const KL_METAAL := Color("#B9BEC6")
const KL_METAAL_D := Color("#959BA5")
const KL_PLAAT := Color("#FFFDF6")
const KL_INKT := Color("#4A3B33")
const KL_ZACHT := Color("#9C8B7E")
const KL_KARTON := Color("#D9A766")
const KL_KARTON_D := Color("#C08C4C")
const KL_KARTON_L := Color("#E6BC82")
const KL_TAPE := Color("#F3DDB4")
const KL_LABEL := Color("#FFFFFF")
const KL_ZEGEL := Color("#E4574B")
const KL_KAR := Color("#8FB8DE")
const KL_KAR_D := Color("#6E98C2")
const KL_WIEL := Color("#6E5A4A")
const KL_SCHADUW := Color(0.29, 0.231, 0.2, 0.16)

## In units (u):
const PAD := 0.3
const OV_W := 7.2           ## the panel: the scale (4.6) and the right-hand side (2.6)
const OV_H := 6.4
const WEGER_X := 2.25       ## the middle of the scale
const ZIJ_X := 5.85         ## the middle of the right-hand side
const VLOER := 0.45         ## the floor strip at the bottom
const VOET := 0.25
const LIJF_W := 3.6
const LIJF_H := 3.9         ## the body, from the floor up
const WIJZER_Y := 2.15      ## the dial's middle, above the floor
const WIJZER_R := 1.65
const PLANK_W := 4.0
const PLANK_H := 0.22
const KAR_N := 5            ## the steps of the stamp and the cart (spel.gd)
const ZAKT := 3             ## from this cart step on the parcel is off the scale

## The measures in u: the lying board everywhere, and the high one of an upright
## phone (`p.staand`), where the board stands beside the clerk: the dial takes the
## whole width, and what comes beside the scale (the second parcel, the postage
## sign, the cart) stands on a shelf beside the platform, `zij_y` over the floor.
const LIGGEND := {"pad": PAD, "ov": Vector2(OV_W, OV_H), "weger": WEGER_X, "zij": ZIJ_X,
	"zij_y": 0.0, "vloer": VLOER, "lijf_w": LIJF_W, "lijf_h": LIJF_H, "y": WIJZER_Y,
	"r": WIJZER_R, "plank_w": PLANK_W, "plank_x": WEGER_X, "tag": 0.3, "kar": 1.0}
const STAAND := {"pad": 0.2, "ov": Vector2(7.1, 8.1), "weger": 3.55, "zij": 5.75,
	"zij_y": 6.32, "vloer": 0.2, "lijf_w": 6.4, "lijf_h": 5.95, "y": 3.05,
	"r": 2.75, "plank_w": 4.0, "plank_x": 2.3, "tag": 0.37, "kar": 0.7}

static func maten(q: Dictionary) -> Dictionary:
	return STAAND if bool(q.get("staand", false)) else LIGGEND

## The radius of the dial in u.
static func straal(q: Dictionary) -> float:
	return float(maten(q)["r"])

var p: Dictionary = {}
var meet: Callable = Callable()
var _font: Font = null

func _init() -> void:
	name = "WeegpostBord"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE

func inhoud_maat() -> Vector2:
	var m: Vector2 = meet.call() if meet.is_valid() else custom_minimum_size
	if meet.is_valid():
		custom_minimum_size = Vector2.ZERO
	return Vector2(maxf(48.0, m.x), maxf(48.0, m.y))

## Show this (`spel.gd:bord_params`): band, eenheid, max, W, soort, Q, doel,
## stap, kar, staand.
func zet(params: Dictionary) -> void:
	p = params.duplicate(true)
	queue_redraw()

## Are the fine marks there?  Only while card 1 is asked: from card 2 on the
## difference is computed, not counted.
static func fijn(q: Dictionary) -> bool:
	return str(q.get("stap", "v1")) == "v1"

## The tag on the first parcel (from card 2 on): "13 kg" or "1350 g".
static func tag_pakje(q: Dictionary) -> String:
	var w := int(q.get("W", 0))
	return WeegpostBeurt.maat(w, "kg") if str(q.get("eenheid", "kg")) == "kg" \
		else WeegpostBeurt.in_gram(w)

## What stands on the right-hand side from card 2 on.
static func tag_zij(q: Dictionary) -> String:
	match str(q.get("soort", "")):
		WeegpostBeurt.TOT:
			return WeegpostBeurt.T_BORD_TOT % int(q.get("doel", 0))
		WeegpostBeurt.GRAM:
			return WeegpostBeurt.maat(int(q.get("Q", 0)), "g")
		WeegpostBeurt.SAMEN, WeegpostBeurt.ZWAARDER:
			return WeegpostBeurt.maat(int(q.get("Q", 0)), "kg")
	return ""

## What the board shows in words and numbers now — the test reads this to prove
## nothing gives an answer away before its tap.
## {getallen: the numbers on the dial, tags: [..], fijn: the fine marks}.
static func inhoud(q: Dictionary) -> Dictionary:
	var tags: Array[String] = []
	if not fijn(q):
		tags.append(tag_pakje(q))
		var zij := tag_zij(q)
		if not zij.is_empty():
			tags.append(zij)
	return {"getallen": WeegpostBeurt.plaat_getallen(int(q.get("band", 4))), "tags": tags,
		"fijn": fijn(q)}

## The size of the board in units (the same for every step: it never jumps).
static func cellen(q: Dictionary = {}) -> Vector2:
	var m := maten(q)
	return Vector2(2.0 * float(m["pad"]), 2.0 * float(m["pad"])) + (m["ov"] as Vector2)

static func maat_bij(cel: float, q: Dictionary) -> Vector2:
	return (cellen(q) * cel).floor()

func _cel() -> float:
	var c := cellen(p)
	return minf(size.x / c.x, size.y / c.y)

## The angle of value v on the dial: 0 lower left, the top in the middle,
## the maximum lower right (270°).
static func hoek(v: float, hoogste: float) -> float:
	return deg_to_rad(135.0 + 270.0 * clampf(v / maxf(1.0, hoogste), 0.0, 1.0))

func _draw() -> void:
	if size.x < 16.0 or size.y < 16.0 or p.is_empty():
		return
	var u := _cel()
	var heel := Rect2(Vector2.ZERO, size)
	draw_style_box(_vlak(KL_SCHADUW, u * 0.3), heel.grow_individual(0, 0, 0, u * 0.08))
	draw_style_box(_vlak(KL_PAPIER_D, u * 0.28), heel)
	draw_style_box(_vlak(KL_PAPIER, u * 0.24), heel.grow_individual(0, 0, 0, -u * 0.08))
	var o := (size - cellen(p) * u) * 0.5
	var m := maten(p)
	var ov := Rect2(o + Vector2(m["pad"], m["pad"]) * u, (m["ov"] as Vector2) * u)
	draw_style_box(_vlak(KL_MUUR, u * 0.18), ov)
	var y0 := ov.end.y - float(m["vloer"]) * u
	var vloer := Rect2(Vector2(ov.position.x, y0), Vector2(ov.size.x, ov.end.y - y0))
	draw_style_box(_vlak(KL_VLOER, u * 0.14), vloer)
	draw_rect(Rect2(vloer.position, Vector2(vloer.size.x, maxf(2.0, u * 0.06))), KL_VLOER_D)
	var kar := clampi(int(p.get("kar", 0)), 0, KAR_N)
	var stap := str(p.get("stap", "v1"))
	var cx := ov.position.x + float(m["weger"]) * u
	_weger(cx, y0, u, kar < ZAKT)
	cx = ov.position.x + float(m["plank_x"]) * u       # the middle of the platform
	# the parcel on the platform, until it goes onto the cart
	var plank_top := y0 - (float(m["lijf_h"]) + PLANK_H + 0.25) * u
	var maat := _doos_maat(int(p.get("W", 0)), u)
	if kar < ZAKT:
		_doos(Vector2(cx, plank_top), maat, u, tag_pakje(p) if stap != "v1" else "", kar >= 1)
	# the right-hand side
	var sx := ov.position.x + float(m["zij"]) * u
	if float(m["zij_y"]) > 0.0:
		_zijplank(Rect2(Vector2(sx - 1.2 * u, y0 - float(m["zij_y"]) * u),
			Vector2(ov.end.x - sx + 1.2 * u, 0.2 * u)), u)
		y0 -= float(m["zij_y"]) * u
	if kar >= 2:
		var dx := float(maxi(0, kar - ZAKT)) * 0.25 * u
		var ku := u * float(m["kar"])
		_kar(Vector2(sx + dx, y0), ku, _doos_maat(int(p.get("W", 0)), ku) if kar >= ZAKT else Vector2.ZERO,
			tag_pakje(p) if kar >= ZAKT else "")
	elif stap != "v1":
		var soort := str(p.get("soort", ""))
		if soort == WeegpostBeurt.TOT:
			_bordje(Vector2(sx, y0), tag_zij(p), u, 0.4 if float(m["zij_y"]) > 0.0 else 1.35)
		else:
			var q := int(p.get("Q", 0))
			_doos(Vector2(sx, y0), _doos_maat(q, u), u, tag_zij(p), false)

## A parcel of weight w: a heavier one is a bigger box.
func _doos_maat(w: int, u: float) -> Vector2:
	var f := clampf(float(w) / maxf(1.0, float(int(p.get("max", 20)))), 0.0, 1.0)
	return Vector2(1.35 + 0.75 * f, 0.85 + 0.5 * f) * u

## The scale: feet, the red body, the platform on its neck, the dial.
func _weger(cx: float, y0: float, u: float, beladen: bool) -> void:
	var m := maten(p)
	var lijf_w: float = m["lijf_w"]
	var lijf_h: float = m["lijf_h"]
	var plank_w: float = m["plank_w"]
	var px := cx + (float(m["plank_x"]) - float(m["weger"])) * u
	draw_rect(Rect2(Vector2(cx - lijf_w * 0.55 * u, y0 - VOET * u), Vector2(lijf_w * 1.1 * u, VOET * u)),
		KL_METAAL_D)
	var lijf := Rect2(Vector2(cx - lijf_w * 0.5 * u, y0 - lijf_h * u), Vector2(lijf_w * u, (lijf_h - VOET) * u))
	draw_style_box(_vlak(KL_ROOD_D, u * 0.4), lijf.grow(maxf(1.5, u * 0.05)))
	draw_style_box(_vlak(KL_ROOD, u * 0.36), lijf)
	# the neck and the platform
	draw_rect(Rect2(Vector2(px - 0.25 * u, y0 - (lijf_h + 0.25) * u), Vector2(0.5 * u, 0.3 * u)), KL_METAAL_D)
	var plank := Rect2(Vector2(px - plank_w * 0.5 * u, y0 - (lijf_h + 0.25 + PLANK_H) * u),
		Vector2(plank_w * u, PLANK_H * u))
	draw_style_box(_vlak(KL_METAAL, u * 0.08), plank)
	draw_rect(Rect2(Vector2(plank.position.x, plank.end.y - maxf(1.5, u * 0.05)),
		Vector2(plank.size.x, maxf(1.5, u * 0.05))), KL_METAAL_D)
	_wijzerplaat(Vector2(cx, y0 - float(m["y"]) * u), float(m["r"]) * u, u, beladen)

## The shelf beside the platform (an upright phone): a plank on two brackets.
func _zijplank(r: Rect2, u: float) -> void:
	for x in [r.position.x + 0.35 * u, r.end.x - 0.45 * u]:
		draw_rect(Rect2(Vector2(x, r.end.y), Vector2(0.12 * u, 0.24 * u)), KL_KARTON_D)
	draw_style_box(_vlak(KL_VLOER, u * 0.06), r)
	draw_rect(Rect2(Vector2(r.position.x, r.end.y - maxf(1.5, u * 0.06)), Vector2(r.size.x, maxf(1.5, u * 0.06))),
		KL_VLOER_D)

## The dial's layout around its middle (0, 0), in pixels, for face radius
## `binnen`: the numbers sit in a ring OUTSIDE the marks, against the rim, and
## the needle ends where the marks begin, so whatever it points at it never
## crosses a number.  {fs, getallen: [[text, Rect2 of the digits]], tik: the
## outer radius of the marks, punt: the needle's tip radius}.
func wijzer_maten(binnen: float, band: int) -> Dictionary:
	var f := _lettertype()
	var plaat: Dictionary = WeegpostBeurt.PLAAT[clampi(band, 3, 5)]
	var hoogste := float(int(plaat["max"]))
	var getal := float(plaat["getal"])
	var fs := clampf(binnen * (0.2 if hoogste < 100.0 else 0.14), 9.0, 28.0)
	var maat := maxi(10, int(fs))
	var rand := binnen * 0.05
	var getallen: Array = []
	var tik := binnen
	var v := 0.0
	while v <= hoogste + 0.001:
		var t := str(roundi(v))
		var b := (f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, maat).x if f != null
			else fs * 0.6 * t.length())
		var h := fs * 0.78
		var a := hoek(v, hoogste)
		var rich := Vector2(cos(a), sin(a))
		# how far the digits reach along the radius: the rect's support
		var uit := b * 0.5 * absf(rich.x) + h * 0.5 * absf(rich.y)
		var c := rich * (binnen - rand - uit)
		getallen.append([t, Rect2(c - Vector2(b, h) * 0.5, Vector2(b, h))])
		tik = minf(tik, binnen - rand - 2.0 * uit)
		v += getal
	tik -= binnen * 0.04
	return {"fs": fs, "getallen": getallen, "tik": tik, "punt": tik - binnen * 0.01}

## The dial: the white face, the numbers, the marks, the unit, the needle.
func _wijzerplaat(m: Vector2, r: float, u: float, beladen: bool) -> void:
	var f := _lettertype()
	draw_circle(m, r + maxf(2.0, u * 0.08), KL_ROOD_D)
	draw_circle(m, r, KL_INKT)
	draw_circle(m, r - maxf(2.0, u * 0.06), KL_PLAAT)
	var band := int(p.get("band", 4))
	var plaat: Dictionary = WeegpostBeurt.PLAAT[clampi(band, 3, 5)]
	var hoogste := float(int(plaat["max"]))
	var getal := float(plaat["getal"])
	var streep := float(plaat["streep"])
	var kort := float(plaat["kort"])
	var alles := fijn(p)
	var binnen := r - maxf(2.0, u * 0.06)
	var wm := wijzer_maten(binnen, band)
	var fs := float(wm["fs"])
	var tik := float(wm["tik"])
	var n := roundi(hoogste / kort)
	for i in n + 1:
		var v := float(i) * kort
		var lang := is_equal_approx(fmod(v, getal), 0.0)
		var mid := is_equal_approx(fmod(v, streep), 0.0)
		if not lang and not alles:
			continue
		var l := binnen * (0.17 if lang else (0.11 if mid else 0.06))
		var dik := maxf(1.0, u * (0.06 if lang else (0.04 if mid else 0.025)))
		var a := hoek(v, hoogste)
		var rich := Vector2(cos(a), sin(a))
		draw_line(m + rich * tik, m + rich * (tik - l), KL_INKT, dik)
	for g in wm["getallen"]:
		var vak: Rect2 = g[1]
		# _tekst centres the digits in a box of 2·fs high around the same middle
		var mid_g := m + vak.get_center()
		_tekst(f, str(g[0]), Rect2(mid_g - Vector2(fs * 1.6, fs), Vector2(fs * 3.2, fs * 2.0)),
			fs, KL_INKT)
	# the unit under the hub
	var eenheid := str(plaat["eenheid"])
	_tekst(f, eenheid, Rect2(m + Vector2(-r * 0.4, r * 0.24), Vector2(r * 0.8, r * 0.32)),
		clampf(r * 0.18, 9.0, 26.0), KL_ZACHT)
	# the needle: at the parcel's weight while it stands on the scale; its tip
	# reaches into the marks and stops before the numbers
	var w := float(int(p.get("W", 0))) if beladen else 0.0
	var a := hoek(w, hoogste)
	var rich := Vector2(cos(a), sin(a))
	var punt := float(wm["punt"])
	draw_line(m - rich * r * 0.14, m + rich * punt * 0.9, KL_ROOD, maxf(2.0, u * 0.06))
	draw_colored_polygon(PackedVector2Array([m + rich * punt,
		m + rich * punt * 0.8 + rich.orthogonal() * u * 0.08,
		m + rich * punt * 0.8 - rich.orthogonal() * u * 0.08]), KL_ROOD)
	draw_circle(m, maxf(3.0, u * 0.12), KL_ROOD_D)
	draw_circle(m, maxf(1.5, u * 0.05), KL_PLAAT)

## A parcel standing with its bottom middle on `voet`: the box, its lid, the
## tape, a tag on its front, a stamp in its corner.
func _doos(voet: Vector2, maat: Vector2, u: float, tag: String, zegel: bool) -> void:
	var r := Rect2(voet - Vector2(maat.x * 0.5, maat.y), maat)
	draw_rect(Rect2(r.position + Vector2(u * 0.06, u * 0.06), r.size), KL_SCHADUW)
	draw_style_box(_vlak(KL_KARTON, u * 0.06), r)
	draw_rect(Rect2(r.position, Vector2(r.size.x, r.size.y * 0.18)), KL_KARTON_L)
	draw_rect(Rect2(Vector2(r.position.x, r.position.y + r.size.y * 0.18), Vector2(r.size.x, maxf(1.0, u * 0.03))),
		KL_KARTON_D)
	draw_rect(Rect2(Vector2(voet.x - u * 0.09, r.position.y), Vector2(u * 0.18, r.size.y)), KL_TAPE)
	if zegel:
		var z := u * 0.36
		var zr := Rect2(Vector2(r.end.x - z - u * 0.1, r.position.y + r.size.y * 0.24), Vector2(z, z * 1.15))
		draw_rect(zr.grow(maxf(1.0, u * 0.03)), KL_LABEL)
		draw_rect(zr, KL_ZEGEL)
		draw_circle(zr.get_center(), z * 0.22, KL_LABEL)
	if not tag.is_empty():
		var f := _lettertype()
		var fs := clampf(u * float(maten(p)["tag"]), 10.0, 26.0)
		if bool(p.get("staand", false)):
			fs = maxf(12.0, fs)
		var bw := maxf(r.size.x * 0.92, f.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1,
			maxi(10, int(fs))).x + u * 0.25)
		var th := fs * 1.45
		var tr := Rect2(Vector2(voet.x - bw * 0.5, r.position.y + r.size.y * 0.55 - th * 0.5), Vector2(bw, th))
		draw_style_box(_vlak(KL_ZACHT, th * 0.25), tr.grow(1.0))
		draw_style_box(_vlak(KL_LABEL, th * 0.25), tr)
		_tekst(f, tag, tr, fs, KL_INKT)

## The postage sign on a little stand: "tot 2 kg", its foot `paal` u high.
func _bordje(voet: Vector2, tekst: String, u: float, paal := 1.35) -> void:
	var f := _lettertype()
	var fs := clampf(u * (float(maten(p)["tag"]) + 0.02), 10.0, 26.0)
	var bw := f.get_string_size(tekst, HORIZONTAL_ALIGNMENT_LEFT, -1, maxi(10, int(fs))).x + u * 0.4
	draw_rect(Rect2(Vector2(voet.x - u * 0.05, voet.y - u * (paal + 0.05)), Vector2(u * 0.1, u * (paal + 0.05))), KL_KARTON_D)
	var r := Rect2(Vector2(voet.x - bw * 0.5, voet.y - u * (paal + 0.85)), Vector2(bw, u * 0.85))
	draw_style_box(_vlak(KL_ROOD_D, u * 0.12), r.grow(maxf(1.5, u * 0.05)))
	draw_style_box(_vlak(KL_LABEL, u * 0.12), r)
	# a stamp-like edge of little red dots on top
	var stip := r.position.x + u * 0.15
	while stip < r.end.x - u * 0.1:
		draw_circle(Vector2(stip, r.position.y + u * 0.1), maxf(1.0, u * 0.035), KL_ZEGEL)
		stip += u * 0.22
	_tekst(f, tekst, r.grow_individual(0, -u * 0.12, 0, 0), fs, KL_INKT)

## The little post cart, its middle on `voet`; with a parcel on it once the
## parcel left the scale.
func _kar(voet: Vector2, u: float, doos: Vector2, tag: String) -> void:
	var w := 1.9 * u
	var bak := Rect2(Vector2(voet.x - w * 0.5, voet.y - 0.75 * u), Vector2(w, 0.4 * u))
	draw_line(Vector2(bak.position.x, bak.position.y), Vector2(bak.position.x - 0.3 * u, bak.position.y - 0.7 * u),
		KL_KAR_D, maxf(2.0, u * 0.07))
	draw_style_box(_vlak(KL_KAR_D, u * 0.08), bak.grow(maxf(1.0, u * 0.03)))
	draw_style_box(_vlak(KL_KAR, u * 0.08), bak)
	for x in [bak.position.x + 0.35 * u, bak.end.x - 0.35 * u]:
		draw_circle(Vector2(x, voet.y - 0.17 * u), 0.17 * u, KL_WIEL)
		draw_circle(Vector2(x, voet.y - 0.17 * u), 0.06 * u, KL_METAAL)
	if doos.x > 0.0:
		_doos(Vector2(voet.x, bak.position.y), doos, u, tag, true)

func _lettertype() -> Font:
	if _font == null:
		_font = UiThema.laad_font(true)
		if _font == null:
			_font = ThemeDB.fallback_font
	return _font

func _tekst(f: Font, t: String, r: Rect2, hoog: float, kl := KL_INKT,
		uitlijn := HORIZONTAL_ALIGNMENT_CENTER, rand := 0) -> void:
	if f == null:
		return
	var maat := maxi(10, int(hoog))
	var asc := f.get_ascent(maat)
	var desc := f.get_descent(maat)
	var y := r.position.y + (r.size.y + asc - desc) * 0.5
	if rand > 0:
		draw_string_outline(f, Vector2(r.position.x, y), t, uitlijn, r.size.x, maat, rand, KL_PLAAT)
	draw_string(f, Vector2(r.position.x, y), t, uitlijn, r.size.x, maat, kl)

func _vlak(kl: Color, hoek_r: float) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = kl
	s.set_corner_radius_all(int(hoek_r))
	s.anti_aliasing = true
	return s
