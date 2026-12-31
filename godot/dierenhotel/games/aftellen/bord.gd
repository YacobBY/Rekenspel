class_name AftellenBord
extends BordVlak
## Aftellen maar! — the tall picture.  On the left the rocket with the animal of the turn in
## its window and three glass tanks; on the right the launch tower with the row of numbers
## from top to bottom, and at its foot the desk with the pump and the big red button.  The
## hose runs from the desk to the rocket.
##
## The tower is longer than the picture: it shows `RUITEN` rungs of it, from `p.van` on, and
## rolls up when the count goes on further down.  Where the row skips numbers there is a gap
## in the tower with three dots (`SPRONG`), so nobody takes the next number for the next step.
##
## It plays its own little films (`speel(naam)`), drawn from two clocks: `t` (its small life:
## stars, steam, a blink; stands still in reduced motion) and `ft` (seconds into the film):
##   vul     the panel lights, the pump runs, the tank fills
##   mis     the hose droops and the rocket hiccups; the panel stays dark
##   toet    the free button: lamps run up the tower, a puff
##   klaar   full: everything trembles, the big button waits
##   tel     3, 2, 1 — the tower rolls away
##   vlucht  lift-off, through the clouds, into the dark
##   ruimte  the animal floats beside its rocket; the row it made hangs in the sky
## Everything is laid out from the size of the picture: 352 × 310 in a Chrome tab, the whole
## frame during the launch, whatever is free on a lying screen.

const R := preload("res://kamers/raketbasis.gd")
const VET := preload("res://fonts/Nunito-Bold.ttf")
const MIS_S := 1.3
const TOET_S := 1.2
const VLUCHT_S := 4.0
const RUIMTE_S := 1.9

const NACHT := [Color("#141D42"), Color("#3C4A8C")]
const RUIM := [Color("#0C1030"), Color("#2A1F5C")]
const RUITEN := 6             ## the rungs in the picture
const DONKER := -1            ## a rung whose number is not known yet ...
const SPRONG := -2            ## ... and the place where the row skips some
const INKT := Color("#20284A")
const BORD := Color("#2A3358")
const BORD_UIT := Color("#212947")
const CIJFER := Color("#FFF1C9")
const GOUD := Color("#FFD25A")
const DEK := Color("#93A0BC")
const DEK_L := Color("#B9C4DA")

var film := ""
var ft := 0.0
var t := 0.0
var _na := 0.0
var _proef := false
var _rol := -1.0              ## the first rung in the picture; it slides to `p.van`

func speel(naam: String) -> void:
	film = naam
	ft = 0.0
	queue_redraw()

var _sliep := false           ## the animal in the window takes the nap after too much guessing

func _process(delta: float) -> void:
	if _proef or not is_visible_in_tree():
		return
	var leeft := World.levendig()
	if leeft:
		t += delta
	var doel := float(p.get("van", 0))
	if _rol != doel and not p.is_empty():
		_rol = doel if _rol < 0.0 or Ui.rust_modus() else move_toward(_rol, doel, delta * 3.0)
		queue_redraw()
	if Ui.dutje.slaapt() != _sliep:       # without the living world nobody else redraws
		_sliep = not _sliep
		queue_redraw()
	if film != "":
		ft += delta
		if (film == "mis" and ft > MIS_S) or (film == "toet" and ft > TOET_S):
			film = ""
		queue_redraw()
	elif leeft:
		_na += delta
		if _na > 0.045:
			_na = 0.0
			queue_redraw()

## Only for looking at one moment of a film (a test, a contact sheet).
func proef_film(naam: String, tijd: float) -> void:
	_proef = true
	film = naam
	ft = tijd
	t = tijd + 0.4
	_rol = float(p.get("van", 0))
	queue_redraw()

# --------------------------------------------------------------- hulpjes

static func _kans(i: int, k: int) -> float:
	return fposmod(sin(float(i) * 12.9898 + float(k) * 78.233) * 43758.5453, 1.0)

static func _zacht(van: float, tot: float, x: float) -> float:
	return smoothstep(van, tot, x)

## One sharpness for the rocket and one for every animal, whatever the size they are drawn at:
## a plate that has to be baked again in the middle of the launch is a hitch.
var _g_raket := 0

func raket_g(s: float) -> int:
	if _g_raket == 0:
		_g_raket = clampi(int(round(s * World.scherm_dicht())), 3, 6)
	return _g_raket

static func dier_g() -> int:
	return clampi(int(ceil(1.25 * World.scherm_dicht())), 2, 4)

## The plates of the launch, one per call, while the big button waits; false = all there.
func bak_vooruit(n: int) -> bool:
	var wie: Array = [p.get("gast", "")] + (p.get("anderen", []) as Array).slice(0, 2)
	var poses := ["blijA", "blijB", "kijk"]
	if n >= wie.size() * poses.size():
		return false
	var g := State.gast_van(str(wie[n / poses.size()]))
	Art.dier(str(g.get("kind", "hond")), poses[n % poses.size()], dier_g(), g.get("accessoires", []))
	return true

## The bold letter of the hotel: a number on the tower must be read from an arm's length.
func letter() -> Font:
	return VET

## Everything written here is a number: centred on the height of its digits (0.71 of the
## letter), not on that of the font, which carries the emoji behind it.
func tekst(mid: Vector2, zin: String, maat: float, kl: Color, omlijn := Color.TRANSPARENT) -> void:
	var m := int(maxf(12.0, maat))
	var b := VET.get_string_size(zin, HORIZONTAL_ALIGNMENT_LEFT, -1, m).x
	var o := mid + Vector2(-b * 0.5, float(m) * 0.355)
	if omlijn.a > 0.0:
		draw_string_outline(VET, o, zin, HORIZONTAL_ALIGNMENT_LEFT, -1, m, maxi(3, int(m / 4.0)), omlijn)
	draw_string(VET, o, zin, HORIZONTAL_ALIGNMENT_LEFT, -1, m, kl)

func _stap() -> int:
	return int(p.get("stap", 0))

func _treden() -> Array:
	return p.get("treden", [])

func _doelen(v: Rect2) -> Array:
	if not bool(p.get("knop", false)) or p.is_empty():
		return []
	return [{"id": "knop", "waarde": "knop", "vak": _maten(v)["knop"]}]

## Where everything stands in a picture of this size.
func _maten(v: Rect2) -> Dictionary:
	var w := v.size.x
	var h := v.size.y
	var ligt := w > h * 1.45
	var voet := clampf(h * 0.17, 44.0, 62.0)
	# a rung of the tower holds a number of at least 18: two columns when it is low
	var hoog := h - voet - 20.0
	var kol := 1 if hoog / 6.0 >= 33.0 else 2
	var per := 6 / kol
	var rh := minf(hoog / float(per), 62.0)
	var pw := clampf(w * 0.32, 96.0, 118.0) if not ligt else clampf(rh * 2.7, 92.0, 150.0)
	if kol == 2:
		pw = 88.0
	var tb := pw * float(kol) + 6.0 * float(kol - 1) + 26.0
	var s := (h - 18.0) / 168.0
	s = minf(s, (w - tb - 26.0) / 104.0) if not ligt else minf(s, 2.9)
	s = minf(s, 2.5)
	var breed := 104.0 * s + 34.0 + tb
	var x0 := (w - breed) * 0.5 if ligt else maxf(4.0, (w - 14.0 - tb - 104.0 * s) * 0.42)
	var rx := x0 + 52.0 * s
	var ry := h - 9.0 - 27.0 * s
	var tx := x0 + breed - tb * 0.5 if ligt else w - 8.0 - tb * 0.5
	var top := h - voet - rh * float(per) - 8.0
	var knop := Rect2(tx - 37.0, h - voet - 2.0, 74.0, voet - 6.0)
	return {"s": s, "raket": Vector2(rx, ry), "tx": tx, "tb": tb, "pw": pw, "rh": rh, "kol": kol,
		"per": per, "top": top, "voet": voet, "grond": ry - 20.0 * s, "knop": knop, "ligt": ligt}

## Place `i` of the tower as it is rolled now.  In two columns it rolls sideways.
func _paneel_vak(m: Dictionary, i: int) -> Rect2:
	var per := int(m["per"])
	var van := maxf(0.0, _rol)
	var links: float = m["tx"] - (float(m["pw"]) * float(m["kol"]) + 6.0 * float(int(m["kol"]) - 1)) * 0.5
	var k := 0.0
	var r := float(i) - van
	if int(m["kol"]) == 2:
		# only by whole columns, or a rung would jump from one to the other
		van = van / maxf(1.0, float(p.get("van", 0))) * float(per) if float(p.get("van", 0)) > 0.0 else 0.0
		k = float(i / per) - van / float(per)
		r = float(i % per)
	return Rect2(links + k * (float(m["pw"]) + 6.0), float(m["top"]) + r * float(m["rh"]) + 2.5,
		float(m["pw"]), float(m["rh"]) - 5.0)

## How much of place `i` is in the picture: 1 on the tower, 0 rolled off it.
func _zicht(m: Dictionary, i: int) -> float:
	var r := _paneel_vak(m, i)
	var tl: float = m["top"]
	if int(m["kol"]) == 2:
		var stap_ := float(m["pw"]) + 6.0
		var x0: float = float(m["tx"]) - stap_
		return clampf(1.0 - maxf(x0 - r.position.x, r.end.x - x0 - 2.0 * stap_) / (stap_ * 0.6), 0.0, 1.0)
	var rh: float = m["rh"]
	return clampf(1.0 - maxf(tl - r.position.y, r.end.y - tl - rh * float(RUITEN)) / (rh * 0.6), 0.0, 1.0)

# --------------------------------------------------------------- het tekenen

func _teken(v: Rect2) -> void:
	if film == "vlucht":
		_vlucht(v)
	elif film == "ruimte" or str(p.get("fase", "")) == "af":
		_ruimte(v)
	else:
		_basis(v)

func _basis(v: Rect2) -> void:
	var m := _maten(v)
	var weg := _zacht(0.1, 1.3, ft) if film == "tel" else 0.0
	_lucht(v, 0.0)
	_sterren(v, 0.0, 0.0, float(m["grond"]))
	_noorderlicht(v, 0.0)
	if bool(m["ligt"]):
		_planeet(Vector2(v.size.x * 0.12, v.size.y * 0.2), 24.0)
	elif film in ["klaar", "tel"]:
		_planeet(Vector2(v.size.x * 0.17, v.size.y * 0.09), 17.0)     # clear of the count
	else:
		_planeet(Vector2(v.size.x * 0.47, minf(38.0, float(m["top"]) + 20.0)), 15.0)
	_wolkenbank(v, float(m["grond"]) - 6.0)
	_grond(v, m, 0.0)
	if bool(m["ligt"]) or film == "tel":
		_publiek(v, m, 0.0)
	var schuif := Vector2(weg * (v.size.x - float(m["tx"]) + float(m["tb"])), 0.0)
	_toren(m, schuif)
	var s: float = m["s"]
	var q := _start_plek(v, m, weg)
	var o := q + _tril()
	_raket(o, _start_maat(v, m, weg), 0.0, {})
	if weg < 0.15:
		_slang(m, o, weg / 0.15)
	_lessenaar(m, schuif)
	if film == "toet" or film == "mis":
		_pufje(m, q, s)
	if film in ["klaar", "tel"] or _stap() >= 2:
		_stoom(q, s)
	if film == "tel":
		_drie_twee_een(v, m)

## The rocket stands left of its tower; when that rolls away it takes the middle.
func _start_plek(v: Rect2, m: Dictionary, weg: float) -> Vector2:
	var q: Vector2 = m["raket"]
	var s2 := _start_maat(v, m, 1.0)
	return q.lerp(Vector2(v.size.x * 0.5, v.size.y - 9.0 - 27.0 * s2), weg)

func _start_maat(v: Rect2, m: Dictionary, weg: float) -> float:
	var past := minf(minf(v.size.x * 0.62 / 104.0, v.size.y * 0.64 / 168.0), 2.6)
	# a wide picture has room for the count beside the rocket; elsewhere it stands over it, and
	# a rocket that fills the picture (an upright tablet) steps back for it
	if v.size.x > v.size.y * 1.2:
		past = maxf(past, float(m["s"]))
	return lerpf(float(m["s"]), past, weg)

func _tril() -> Vector2:
	var f := 0.0
	match film:
		"klaar": f = 0.7
		"tel": f = 0.8 + ft * 0.5
		"vul":
			if ft > 1.3:
				return Vector2(0.0, -7.0 * sin(PI * clampf((ft - 1.3) / 0.35, 0.0, 1.0)))
		"mis":
			return Vector2(0.0, -4.0 * absf(sin(ft * 9.0)) * maxf(0.0, 1.0 - ft / 0.7))
	if f == 0.0 or Ui.rust_modus():
		return Vector2.ZERO
	return Vector2(sin(ft * 61.0), cos(ft * 47.0)) * f

# ------------------------------------------------------------------ de lucht

## `a` = how high: 0 on the deck, 1 out in space.
func _lucht(v: Rect2, a: float) -> void:
	var b: Color = (NACHT[0] as Color).lerp(RUIM[0], a)
	var o: Color = (NACHT[1] as Color).lerp(RUIM[1], a)
	draw_polygon(PackedVector2Array([v.position, Vector2(v.end.x, v.position.y), v.end, Vector2(v.position.x, v.end.y)]),
		PackedColorArray([b, b, o, o]))

## Pinpoints, a few that sparkle; `zak` moves them down, `streep` draws them out.
func _sterren(v: Rect2, zak: float, streep: float, tot: float) -> void:
	var n := clampi(int(v.size.x * tot / 2600.0), 18, 90)
	for i in n:
		var diep := 0.35 + 0.65 * _kans(i, 3)
		var x := _kans(i, 1) * v.size.x
		var y := fposmod(_kans(i, 2) * (tot + 20.0) + zak * diep, tot + 20.0) - 10.0
		var kl := Color("#FFF6D5")
		if streep > 2.0:
			draw_line(Vector2(x, y - streep * diep), Vector2(x, y), Color(kl, 0.55 * diep), 1.0 + diep)
		elif i % 9 == 0:
			var h := 4.0 + 2.0 * sin(t * 2.1 + float(i))
			_ster(Vector2(x, y), h, Color("#FFE28A"))
		else:
			draw_rect(Rect2(x, y, 0.8 + diep, 0.8 + diep), Color(kl, 0.45 + 0.4 * diep))

func _ster(m: Vector2, h: float, kl: Color) -> void:
	var d := h * 0.24
	draw_colored_polygon(PackedVector2Array([m + Vector2(0, -h), m + Vector2(d, -d), m + Vector2(h, 0),
		m + Vector2(d, d), m + Vector2(0, h), m + Vector2(-d, d), m + Vector2(-h, 0), m + Vector2(-d, -d)]), kl)

func _noorderlicht(v: Rect2, zak: float) -> void:
	for k in 2:
		var pt := PackedVector2Array()
		var kl := PackedColorArray()
		var ix := PackedInt32Array()
		var c: Color = R.LICHT[k]
		for j in 21:
			var u := float(j) / 20.0
			var y := zak + v.size.y * (0.34 - 0.12 * float(k)) + sin(u * 6.0 + t * 0.35 + float(k) * 2.0) * 16.0
			var h := v.size.y * 0.17 + 14.0 * sin(u * 13.0 + t * 0.6 + float(k))
			var a := (0.30 + 0.14 * sin(u * 21.0 + t * 0.9)) * (0.35 + 0.65 * sin(PI * u))
			for q in [[0.0, 0.0], [-8.0, a], [-h, 0.0]]:
				pt.append(Vector2(u * v.size.x, y + float(q[0])))
				kl.append(Color(c, float(q[1])))
			if j > 0:
				var b := j * 3
				ix.append_array([b - 3, b, b + 1, b - 3, b + 1, b - 2, b - 2, b + 1, b + 2, b - 2, b + 2, b - 1])
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), ix, pt, kl)

func _planeet(m: Vector2, r: float) -> void:
	for voor in [false, true]:
		if voor:
			draw_circle(m, r, Color("#F3AE92"))
			draw_circle(m + Vector2(-r * 0.12, -r * 0.14), r * 0.84, Color("#FFCFA0"))
			draw_line(m + Vector2(-r * 0.93, r * 0.24), m + Vector2(r * 0.93, r * 0.16), Color("#F0A187"), r * 0.2)
		var pt := PackedVector2Array()
		for j in 17:
			var h := PI * float(j) / 16.0 + (0.0 if voor else PI)
			pt.append(m + (Vector2(cos(h) * r * 1.8, sin(h) * r * 0.42)).rotated(-0.32))
		draw_polyline(pt, Color("#FFD9C2") if voor else Color("#C98BA6"), r * 0.2, true)

const WOLK := [Color("#4A5897"), Color("#6877B8"), Color("#94A2DA")]

## The sea of clouds the deck sticks out of.
func _wolkenbank(v: Rect2, y: float) -> void:
	for laag in 3:
		var x := -30.0 - 13.0 * float(laag) + 7.0 * sin(t * 0.12 + float(laag))
		var i := laag * 40
		while x < v.size.x + 30.0:
			var r := 20.0 + 12.0 * _kans(i, 5)
			draw_circle(Vector2(x, y - 16.0 + 11.0 * float(laag) + 8.0 * _kans(i, 6)), r, WOLK[laag])
			x += r * 1.05
			i += 1
	draw_rect(Rect2(0, y, v.size.x, 30), WOLK[2])

func _grond(v: Rect2, m: Dictionary, zak: float) -> void:
	var y: float = float(m["grond"]) + zak
	if y > v.size.y:
		return
	# the railing at the back
	for x in range(-6, int(v.size.x) + 20, 26):
		draw_rect(Rect2(x, y - 17.0, 3, 18), R.STAAL)
	var j := 0
	for x in range(-10, int(v.size.x) + 10, 18):
		draw_rect(Rect2(x, y - 19.0, 18, 5), R.ROOD if j % 2 == 0 else R.WIT)
		j += 1
	draw_rect(Rect2(0, y, v.size.x, v.size.y - y + 4.0), DEK)
	draw_rect(Rect2(0, y, v.size.x, 3), DEK_L)
	for x in range(0, int(v.size.x), 58):
		draw_line(Vector2(x + 20, y + 3.0), Vector2(x, v.size.y + zak), Color("#7F8CAB"), 1.5)
	# the pad under the rocket
	var weg := 1.0 if film == "vlucht" else (_zacht(0.1, 1.3, ft) if film == "tel" else 0.0)
	var q := _start_plek(v, m, weg) + Vector2(0, zak)
	var s := _start_maat(v, m, weg)
	_ellips(q, 56.0 * s, 25.0 * s, R.DONKER)
	for k in 24:
		if k % 2 == 0:
			var h0 := TAU * float(k) / 24.0
			var h1 := TAU * float(k + 1) / 24.0
			var pt := PackedVector2Array()
			for e in [[h0, 1.0], [h1, 1.0], [h1, 0.88], [h0, 0.88]]:
				pt.append(q + Vector2(cos(e[0]) * 56.0 * s, sin(e[0]) * 25.0 * s) * float(e[1]))
			draw_colored_polygon(pt, R.GEEL)
	_ellips(q, 48.0 * s, 21.0 * s, Color("#56617F"))
	_ellips(q, 30.0 * s, 13.0 * s, Color(1.0, 0.72, 0.35, 0.28))

func _ellips(m: Vector2, rx: float, ry: float, kl: Color) -> void:
	var pt := PackedVector2Array()
	for j in 32:
		var h := TAU * float(j) / 32.0
		pt.append(m + Vector2(cos(h) * rx, sin(h) * ry))
	draw_colored_polygon(pt, kl)

## The other guests come to wave: beside the rocket where there is room.
func _publiek(v: Rect2, m: Dictionary, zak: float) -> void:
	var wie: Array = p.get("anderen", [])
	var ligt := bool(m["ligt"])
	var h := clampf(v.size.y * (0.24 if ligt else 0.13), 44.0, 92.0)
	var y: float = lerpf(float(m["grond"]), v.size.y, 0.42 if ligt else 0.94) + zak
	var ruim: float = (float((m["raket"] as Vector2).x) - 52.0 * float(m["s"])) if ligt else v.size.x * 0.27
	for i in wie.size():
		var links := i % 2 == 0
		var breed := h * 1.05
		var x: float
		if ligt:
			x = ruim - breed * (0.55 + 0.95 * float(i))
			if x < breed * 0.5:
				break
		else:
			if i > 1:
				break
			# they walk in from the sides while the tower rolls away
			var komt := (1.0 - _zacht(0.3, 1.2, ft)) * breed if film == "tel" else 0.0
			x = breed * 0.5 - komt if links else v.size.x - breed * 0.5 + komt
		var hup := 0.0
		var pose := "rust"
		if film in ["klaar", "tel", "vlucht", "vul"] and (film != "vul" or ft > 1.2):
			hup = absf(sin(ft * 7.0 + float(i) * 1.3)) * 9.0
			pose = "blijB" if hup > 4.0 else "blijA"
		elif fmod(t + float(i) * 1.7, 4.3) < 0.16:
			pose = "knipper"
		_ellips(Vector2(x, y - 2.0), h * 0.32, h * 0.07, Color(0.1, 0.12, 0.25, 0.22))
		_gast(str(wie[i]), Vector2(x, y - hup + (10.0 if ligt and i % 2 == 1 else 0.0)), h, pose, not ligt and not links)

func _gast(id: String, voet: Vector2, hoog: float, pose: String, spiegel := false) -> void:
	var g := State.gast_van(id)
	var pl = Art.dier(str(g.get("kind", "hond")), pose, dier_g(), g.get("accessoires", []))
	_plaat(pl, voet, hoog, spiegel)

# ------------------------------------------------------- de toren met de rij

func _toren(m: Dictionary, schuif: Vector2) -> void:
	var tx: float = m["tx"] + schuif.x
	var hb: float = float(m["tb"]) * 0.5 - 6.0
	var top: float = m["top"]
	var onder: float = size.y - float(m["voet"]) + 4.0
	# two striped posts and the bars between them
	for kant in [-1.0, 1.0]:
		var y := top - 4.0
		var j := 0
		while y < onder:
			draw_rect(Rect2(tx + kant * hb - 4.0, y, 8.0, minf(14.0, onder - y)), R.ROOD if j % 2 == 0 else R.WIT)
			draw_rect(Rect2(tx + kant * hb + 2.0, y, 2.0, minf(14.0, onder - y)), Color(0, 0, 0, 0.13))
			y += 14.0
			j += 1
	for i in 7:
		var y2 := top + float(i) * float(m["rh"]) * float(m["per"]) / 6.0
		draw_rect(Rect2(tx - hb, y2 - 1.0, hb * 2.0, 3.0), R.STAAL)
	var aan := 0.5 + 0.5 * cos(t * 2.6)
	draw_circle(Vector2(tx, top - 6.0), 11.0, Color(1.0, 0.4, 0.34, 0.25 * aan))
	draw_circle(Vector2(tx, top - 6.0), 5.0, Color("#FF6B5E").lightened(0.35 * aan))
	for i in _treden().size():
		var a := _zicht(m, i)
		if a > 0.02:
			_trede(m, i, schuif, a)

## One rung: a number that stands there, the one that is asked, or one still dark; or the
## gap where the row skips some.  `a` = how much of it is there while the tower rolls.
func _trede(m: Dictionary, i: int, schuif: Vector2, a: float) -> void:
	var r := _paneel_vak(m, i)
	r.position += schuif
	var getal := int(_treden()[i])
	if getal == SPRONG:
		_sprong(r, a)
		return
	var vraag: int = (p.get("tanks", []) as Array).find(i)
	var staat := getal != DONKER
	var nu := vraag == _stap() and str(p.get("fase", "")) == "vraag"
	var kleur: Color = R.BRANDSTOF[vraag] if vraag >= 0 else R.STAAL
	var vlak := BORD if staat or nu else BORD_UIT
	var rand := kleur if staat else (R.STAAL.darkened(0.45))
	var pop := 1.0
	if film == "vul" and vraag == _stap():
		pop = 1.0 + 0.45 * maxf(0.0, 1.0 - ft / 0.3) * cos(ft * 14.0)
		vlak = vlak.lerp(kleur, 0.75 * maxf(0.0, 1.0 - ft / 0.7))
	if nu:
		var f := 0.5 + 0.5 * sin(t * 4.0)
		rand = GOUD.lerp(Color.WHITE, 0.35 * f)
		paneel(r.grow(2.5 + 1.5 * f), Color(GOUD, (0.22 + 0.16 * f) * a), 11.0)
		if film == "mis":
			vlak = BORD_UIT
			rand = GOUD.darkened(0.55 if fmod(ft, 0.24) < 0.12 and ft < 0.8 else 0.3)
	paneel(r, Color(vlak, a), 8.0, Color(rand, a), 3 if staat or nu else 2)
	# the colour of its tank, a tab along the left side
	if vraag >= 0:
		paneel(Rect2(r.position + Vector2(6, 6), Vector2(7, r.size.y - 12.0)), Color(kleur, a if staat else 0.42 * a), 3.0)
	var maat := clampf(minf(r.size.y * 0.80, r.size.x * 0.34), 18.0, 36.0)
	var mid := r.get_center() + Vector2(2.0 if vraag >= 0 else -3.0, 0.0)
	if staat:
		tekst(mid, str(getal), maat * pop, Color(CIJFER if vraag < 0 else kleur.lightened(0.55), a))
	elif nu:
		var w := sin(ft * 26.0) * 4.0 * maxf(0.0, 1.0 - ft / 0.6) if film == "mis" else 0.0
		tekst(mid + Vector2(w, 0), "?", maat, Color(GOUD if film != "mis" else GOUD.darkened(0.35), a))
	# its lamp; the light runs over the rungs that are in the picture
	var lp := Vector2(r.end.x - 12.0, r.get_center().y)
	var licht := 1.0 if staat else 0.0
	var lk := Color("#8CF0B0") if vraag < 0 else kleur
	var hoog := float(RUITEN - 1 - i + int(p.get("van", 0)))
	if film == "toet":
		var af := ft * 8.0 - hoog
		licht = clampf(1.0 - absf(af - 1.0) * 0.6, 0.0, 1.0)
		lk = GOUD
	elif film == "klaar" or film == "tel":
		licht = 0.35 + 0.65 * maxf(0.0, sin(ft * 9.0 - hoog * 0.9))
		lk = GOUD
	draw_circle(lp, 5.0, Color(Color("#46517A").lerp(lk, licht), a))
	if licht > 0.3:
		draw_circle(lp, 9.0, Color(lk, 0.22 * licht * a))

## Here the count goes on without us: no rung, only the bare tower and three dots.
func _sprong(r: Rect2, a: float) -> void:
	var c := r.get_center()
	for j in 3:
		draw_circle(c + Vector2(0, (float(j) - 1.0) * r.size.y * 0.32), clampf(r.size.y * 0.09, 2.6, 4.5), Color(CIJFER, 0.9 * a))

## The desk at the foot of the tower: the pump on the left, the big red button on top.
func _lessenaar(m: Dictionary, schuif: Vector2) -> void:
	var k: Rect2 = m["knop"]
	k.position += schuif
	var hb: float = float(m["tb"]) * 0.5 + 2.0
	var y := k.position.y + k.size.y * 0.46
	var tx: float = m["tx"] + schuif.x
	var d := Rect2(tx - hb, y, hb * 2.0, size.y - y - 3.0)
	paneel(Rect2(d.position + Vector2(0, 3), d.size), Color(0.08, 0.1, 0.2, 0.35), 8.0)
	paneel(d, R.STAAL_L, 8.0, R.DONKER, 2)
	var x := d.position.x + 5.0
	var j := 0
	while x < d.end.x - 9.0:
		draw_rect(Rect2(x, d.end.y - 8.0, minf(8.0, d.end.x - 5.0 - x), 5.0), R.GEEL if j % 2 == 0 else R.DONKER)
		x += 8.0
		j += 1
	# a dial that runs while the pump works
	var wp := Vector2(d.position.x + 15.0, d.position.y + 11.0)
	draw_circle(wp, 7.5, R.DONKER)
	draw_circle(wp, 5.8, R.WIT)
	var hoek := -2.3 + (4.4 * _zacht(0.4, 1.3, ft) if film == "vul" else 0.0) + (1.6 * sin(ft * 20.0) * maxf(0.0, 1.0 - ft) if film == "mis" else 0.0)
	draw_line(wp, wp + Vector2(sin(hoek), -cos(hoek)) * 5.0, R.ROOD, 1.8)
	for q in [[R.MUNT, 0.0], [R.ROZE, 9.0]]:
		draw_rect(Rect2(d.end.x - 22.0 + float(q[1]), d.position.y + 8.0, 6, 6), q[0])
	# the button
	var in_ := 0.0
	if film == "toet":
		in_ = maxf(0.0, 1.0 - ft / 0.3)
	elif film == "tel":
		in_ = maxf(0.0, 1.0 - ft / 0.4)
	var c := Vector2(k.get_center().x, y + 3.0)
	var actief_ := bool(p.get("knop", false))
	var klop := 0.0
	if film == "klaar":
		klop = 0.5 + 0.5 * sin(ft * 7.5)
		for r in 2:
			var u := fmod(ft * 0.9 + 0.5 * float(r), 1.0)
			_ellips(c + Vector2(0, -6), 28.0 + 34.0 * u, 17.0 + 24.0 * u, Color(GOUD, 0.42 * (1.0 - u)))
	var g := 1.0 + 0.13 * klop
	_ellips(c + Vector2(0, 1), 27.0 * g, 10.5 * g, R.DONKER)
	_ellips(c, 25.0 * g, 9.0 * g, R.GEEL)
	var rood: Color = R.ROOD if actief_ or film in ["toet", "klaar", "tel"] else R.ROOD.lerp(R.STAAL, 0.35)
	var dh := (k.size.y * 0.44 - 1.0) * (1.0 - 0.55 * in_) * g
	var pt := PackedVector2Array()
	for h in 17:
		var a := PI + PI * float(h) / 16.0
		pt.append(c + Vector2(cos(a) * 19.0 * g, sin(a) * dh))
	for h in 9:
		var a2 := PI * float(h) / 8.0
		pt.append(c + Vector2(cos(a2) * 19.0 * g, sin(a2) * 6.0 * g))
	draw_colored_polygon(pt, rood.lerp(Color("#FF8D7A"), 0.5 * klop))
	_ellips(c + Vector2(-6.0, -dh * 0.55) * g, 6.0 * g, 3.4 * g, Color(1, 1, 1, 0.42))

## The hose from the desk to the rocket.  Fuel runs through it in blobs; after a miss it
## droops and comes back.
func _slang(m: Dictionary, raket: Vector2, los: float) -> void:
	var k: Rect2 = m["knop"]
	var s: float = m["s"]
	var a := Vector2(float(m["tx"]) - float(m["tb"]) * 0.5 - 1.0, k.position.y + k.size.y * 0.75)
	var b := raket + Vector2(17.0, -7.0) * s
	b += Vector2(26.0, 40.0) * los
	var zak := 14.0
	if film == "mis":
		zak += 9.0 * sin(PI * clampf(ft / MIS_S, 0.0, 1.0)) * (1.0 + 0.3 * sin(ft * 18.0))
	var ver := maxf(16.0, (a.x - b.x) * 0.55)
	var pt := PackedVector2Array()
	for j in 19:
		var u := float(j) / 18.0
		pt.append(a.bezier_interpolate(a + Vector2(-ver, zak * 0.4), b + Vector2(ver * 0.9, zak + 12.0), b, u))
	for q in pt.size():
		pt[q].y = minf(pt[q].y, size.y - 7.0)
	draw_polyline(pt, R.DONKER, 11.0, true)
	draw_polyline(pt, R.ROOD_D, 7.5, true)
	draw_polyline(pt, Color("#F39A8D"), 2.2, true)
	if film == "vul" and ft > 0.3 and ft < 1.35:
		var kl: Color = R.BRANDSTOF[mini(2, _stap())]
		for j in 5:
			var u2 := (ft - 0.3) * 1.7 - float(j) * 0.2
			if u2 < 0.0 or u2 > 1.0:
				continue
			var i := clampi(int(u2 * 18.0), 0, 17)
			var q2 := pt[i].lerp(pt[i + 1], u2 * 18.0 - float(i))
			draw_circle(q2, 9.0, R.DONKER)
			draw_circle(q2, 7.2, kl)
			draw_circle(q2 + Vector2(-2, -2.4), 2.2, Color(1, 1, 1, 0.6))
	draw_circle(b, 7.5, R.DONKER)
	draw_circle(b, 5.2, R.GEEL)
	if film == "mis" and ft > 0.25:
		# one sorry drop
		var dy := 60.0 * pow(ft - 0.25, 2.0)
		if b.y + 8.0 + dy < size.y - 4.0:
			draw_circle(b + Vector2(2, 9.0 + dy), 2.6, Color("#B7C2DC"))

# ----------------------------------------------------------------- de raket

## How full tank `i` is.
func _vol(i: int) -> float:
	if film == "vlucht":
		return clampf(1.0 - 0.8 * ft / VLUCHT_S, 0.0, 1.0)
	if film == "ruimte" or str(p.get("fase", "")) == "af":
		return 0.2
	if i < _stap():
		return 1.0
	if i > _stap() or str(p.get("fase", "")) == "vraag":
		return 0.0
	return _zacht(0.6, 1.35, ft) if film == "vul" else 1.0

func _pose() -> String:
	match film:
		"mis":
			return "sip"
		"vul":
			if ft > 0.35:
				return "blijB" if fmod(ft, 0.4) < 0.2 else "blijA"
		"klaar":
			return "kwispelB" if fmod(ft, 0.5) < 0.25 else "kwispelA"
		"tel":
			return "blijB" if fmod(ft, 0.62) < 0.25 else "kijk"
		"vlucht", "ruimte":
			return "blijB" if fmod(ft, 0.5) < 0.25 else "blijA"
	if str(p.get("fase", "")) == "feest":
		return "blijA"
	if _slaapt():
		return "knipper"
	return "knipper" if fmod(t, 3.7) > 3.55 else "rust"

## The nap (`ui/dutje.gd`): his eyes are shut and he snores against the glass.
func _slaapt() -> bool:
	return Ui.dutje.slaapt() and film == "" and str(p.get("fase", "")) == "vraag"

## The rocket, `o` = its floor point on the glass, `s` = units per voxel-px.
func _raket(o: Vector2, s: float, hoek: float, wat: Dictionary) -> void:
	var g := raket_g(s)
	var pl = World.plaat("raketbasis_raket", g, {"dik": true}, 0)
	if pl == null:
		return
	var m := R.raket_maat(true)
	draw_set_transform(o, hoek, Vector2(s, s))
	var vlam: float = wat.get("vlam", 0.0)
	if vlam > 0.0:
		_vlam(vlam)
	draw_texture_rect(pl.tex, Rect2(Vector2(pl.dx, pl.dy) / float(g), Vector2(pl.w, pl.h) / float(g)), false)
	for i in 3:
		_tank(m["tanks"][i], R.BRANDSTOF[i], _vol(i), i)
	var raam: Vector2 = m["raam"]
	var r: float = m["raam_r"]
	draw_circle(raam, r + 3.6, R.GEEL_D)
	draw_circle(raam + Vector2(-0.4, -0.6), r + 3.0, R.GEEL)
	draw_circle(raam, r + 0.6, R.DONKER)
	draw_circle(raam, r, Color("#F0B27C"))
	draw_circle(raam + Vector2(0, -r * 0.2), r * 0.78, Color("#FFDDA0"))
	if bool(wat.get("binnen", true)):
		_kop(raam, r, _pose())
	draw_arc(raam, r - 2.2, PI * 1.05, PI * 1.45, 10, Color(1, 1, 1, 0.75), 1.8, true)
	draw_circle(raam + Vector2(-r * 0.2, -r * 0.82), 1.0, Color(1, 1, 1, 0.8))
	if _slaapt():
		for i in 3:
			var f := fposmod(t * 0.5 + float(i) / 3.0, 1.0) if World.levendig() else float(i + 1) / 4.0
			tekst(raam + Vector2(r * 0.75 + 7.0 * f, -r * 0.7 - 13.0 * f), "z", (15.0 + 13.0 * f) / s,
				Color(1, 1, 1, 1.0 - f * 0.5), Color(R.DONKER, 0.8))
	draw_set_transform(Vector2.ZERO)

func _tank(r: Rect2, kl: Color, vol: float, i: int) -> void:
	paneel(r.grow(1.6), R.STAAL_L, 5.0)
	paneel(r, Color("#27304F"), 4.0)
	# empty it shows its colour as a thin line of what is to come
	paneel(r.grow(-1.2), Color(kl, 0.16), 3.0, Color(kl, 0.5), 1)
	if vol > 0.01:
		var b := r.grow(-1.2)
		var y := b.end.y - b.size.y * vol
		var pt := PackedVector2Array()
		for j in 9:
			var u := float(j) / 8.0
			var golf := sin(u * 9.0 + t * 5.0 + float(i)) * (0.8 if vol < 0.98 else 0.0)
			pt.append(Vector2(b.position.x + b.size.x * u, clampf(y + golf, b.position.y, b.end.y)))
		pt.append(Vector2(b.end.x, b.end.y))
		pt.append(Vector2(b.position.x, b.end.y))
		if b.end.y - y > 1.0:
			draw_colored_polygon(pt, kl)
			for j in 4:
				var q := fmod(t * (0.5 + 0.2 * _kans(j, i)) + _kans(j, i + 7), 1.0)
				var by := b.end.y - 1.0 - q * (b.size.y * vol - 1.5)
				draw_circle(Vector2(b.position.x + 3.0 + _kans(j, i + 3) * (b.size.x - 6.0), by), 0.9, Color(1, 1, 1, 0.7))
	draw_rect(Rect2(r.position + Vector2(3, 1.6), Vector2(r.size.x - 9.0, 1.4)), Color(1, 1, 1, 0.45))

## The head of the animal of the turn, cut out round: the window looks in on it.
func _kop(m: Vector2, r: float, pose: String) -> void:
	var g := State.gast_van(str(p.get("gast", "")))
	var kind := str(g.get("kind", "hond"))
	var sc := dier_g()
	var pl = Art.dier(kind, pose, sc, g.get("accessoires", []))
	if pl == null:
		return
	var h := _kop_punt(kind, pose)
	var zoom := 1.42
	var pt := PackedVector2Array()
	var uv := PackedVector2Array()
	for j in 36:
		var a := TAU * float(j) / 36.0
		var e := Vector2(cos(a), sin(a)) * r
		pt.append(m + e)
		uv.append(((h + e * zoom) * float(sc) - Vector2(pl.dx, pl.dy)) / Vector2(pl.w, pl.h))
	draw_colored_polygon(pt, Color.WHITE, uv, pl.tex)

## The middle of an animal's head in its own voxel-px.
static func _kop_punt(kind: String, pose: String) -> Vector2:
	var k: Array = ArtGasten.ankers(kind, ArtGasten.pose_van(pose))["kop"]
	return Vector2(2.0 * (float(k[0]) - 7.5) + 2.0, float(k[0]) + 7.5 - 2.0 * (float(k[1]) - 4.2))

func _vlam(sterk: float) -> void:
	var f := 1.0 + 0.16 * sin(ft * 43.0) + 0.1 * sin(ft * 71.0)
	for laag in [[13.0, 62.0, Color("#FF8A4C")], [9.0, 44.0, Color("#FFC94F")], [5.0, 25.0, Color("#FFF6D8")]]:
		var b: float = laag[0]
		var l: float = float(laag[1]) * sterk * f
		var pt := PackedVector2Array()
		for j in 13:
			var u := float(j) / 12.0
			pt.append(Vector2(-b * (1.0 + 0.35 * sin(PI * u)) * (1.0 - u * u), 6.0 + l * u))
		for j in range(11, -1, -1):
			var u2 := float(j) / 12.0
			pt.append(Vector2(b * (1.0 + 0.35 * sin(PI * u2)) * (1.0 - u2 * u2), 6.0 + l * u2))
		draw_colored_polygon(pt, laag[2])

# ------------------------------------------------------------- rook en stoom

func _pufje(m: Dictionary, q: Vector2, s: float) -> void:
	var u := ft / 1.0
	if u > 1.0:
		return
	var grijs := Color("#C9CFDF") if film == "mis" else Color("#F4F6FF")
	for j in 5:
		var kant := -1.0 if j % 2 == 0 else 1.0
		var x := kant * (10.0 + 34.0 * _zacht(0.0, 1.0, u) * (0.5 + 0.5 * _kans(j, 2)))
		draw_circle(q + Vector2(x, 4.0 - 16.0 * u * _kans(j, 4)) * s * 0.8, (4.0 + 8.0 * u) * s * 0.7, Color(grijs, 0.8 * (1.0 - u)))

func _stoom(q: Vector2, s: float) -> void:
	for j in 6:
		var u := fmod(t * 0.55 + float(j) / 6.0, 1.0)
		var kant := -1.0 if j % 2 == 0 else 1.0
		draw_circle(q + Vector2(kant * (14.0 + 30.0 * u), 6.0 - 12.0 * u) * s, (3.0 + 7.0 * u) * s * 0.7, Color(0.95, 0.97, 1.0, 0.5 * (1.0 - u)))

## Where three, two, one stand: the middle (x, y) and the size of the digit (z).
func tel_plek(v: Rect2, m: Dictionary) -> Vector3:
	var s := _start_maat(v, m, 1.0)
	var boven := v.size.y - 9.0 - 169.0 * s
	if boven >= 90.0:
		return Vector3(v.size.x * 0.5, boven * 0.52, clampf(boven * 0.8, 60.0, 170.0))
	return Vector3(v.size.x * 0.5 - 52.0 * s - 90.0, v.size.y * 0.36, clampf(v.size.y * 0.4, 70.0, 170.0))

func _drie_twee_een(v: Rect2, m: Dictionary) -> void:
	var tel := int(ft / 0.62)
	if tel > 2:
		return
	var u := ft / 0.62 - float(tel)
	var plek := tel_plek(v, m)
	var mid := Vector2(plek.x, plek.y)
	var maat := plek.z
	var pop := 1.0 + 0.7 * pow(1.0 - minf(1.0, u * 3.5), 2.0)
	tekst(mid, str(3 - tel), maat * pop, Color(R.BRANDSTOF[tel] as Color, 1.0 - _zacht(0.75, 1.0, u)),
		Color(INKT, 1.0 - _zacht(0.75, 1.0, u)))

# ------------------------------------------------------------------ de vlucht

const V_TOP := 820.0         ## units a second at full speed
const F := [0.55, 1.75, 3.1, 4.0]

## How far the world has sunk away `f` seconds after the fire was lit.
static func gezakt(f: float) -> float:
	var a: float = F[1] - F[0]
	var r: float = F[3] - F[2]
	if f <= F[0]:
		return 0.0
	if f <= F[1]:
		return 0.5 * V_TOP / a * pow(f - F[0], 2.0)
	var d := 0.5 * V_TOP * a
	if f <= F[2]:
		return d + V_TOP * (f - F[1])
	d += V_TOP * (F[2] - F[1])
	var u := minf(f - F[2], r)
	return d + V_TOP * u - 0.5 * V_TOP / r * u * u

func _vlucht(v: Rect2) -> void:
	var m := _maten(v)
	var d := gezakt(ft)
	var vaart := (gezakt(ft + 0.02) - d) / 0.02 / V_TOP
	var a := _zacht(1.7, 2.9, ft)
	_lucht(v, a)
	_sterren(v, d * 0.35, 34.0 * vaart * a, v.size.y)
	var s := _start_maat(v, m, 1.0)
	var voet := _start_plek(v, m, 1.0)
	if d * 0.45 < v.size.y:
		# the lights and the planet stay behind, slower than the deck
		_noorderlicht(v, d * 0.45)
		_planeet(Vector2(v.size.x * (0.12 if bool(m["ligt"]) else 0.17), v.size.y * (0.2 if bool(m["ligt"]) else 0.09) + d * 0.4),
			24.0 if bool(m["ligt"]) else 17.0)
	if d < v.size.y * 1.2:
		_wolkenbank_af(v, float(m["grond"]) + d * 0.75)
		_grond(v, m, d)
		_publiek(v, m, d)
	# the clouds it goes through: the far ones behind it, the near ones over it
	_wolken_langs(v, d, 0.72, 0)
	var klim := _zacht(F[0], 1.9, ft)
	var o := voet.lerp(Vector2(v.size.x * 0.5, v.size.y * 0.56 + 62.0 * s * 0.8), klim)
	var tril := Vector2.ZERO
	if not Ui.rust_modus():
		tril = Vector2(sin(ft * 67.0), cos(ft * 53.0)) * (2.6 if ft < 1.6 else 1.1) * (0.4 + 0.6 * vaart if ft > 1.6 else 1.0)
	_raket(o + tril, s * lerpf(1.0, 0.8, klim), 0.0, {"vlam": _zacht(0.0, 0.35, ft) * (1.0 - 0.8 * _zacht(3.3, 4.0, ft))})
	_rookwolk(voet + Vector2(0, d), s)
	_wolken_langs(v, d, 1.35, 1)

func _wolkenbank_af(v: Rect2, y: float) -> void:
	if y - 60.0 < v.size.y:
		_wolkenbank(v, y)

## The big smoke of the launch: it billows to both sides over the deck.
func _rookwolk(q: Vector2, s: float) -> void:
	for j in 34:
		var geboren := 0.045 * float(j)
		var u := (ft - geboren) / 1.5
		if u < 0.0 or u > 1.0:
			continue
		var kant := -1.0 if j % 2 == 0 else 1.0
		var ver := (18.0 + 96.0 * _kans(j, 1)) * (1.0 - pow(1.0 - u, 2.2))
		var op := (10.0 + 40.0 * _kans(j, 2)) * u
		# whole balls that shrink at the end: smoke of blocks, not a haze
		var r := (7.0 + 21.0 * _zacht(0.0, 0.6, u)) * (0.7 + 0.5 * _kans(j, 3)) * (1.0 - _zacht(0.7, 1.0, u))
		var kl := Color("#FFC983").lerp(Color("#EEF1FF"), minf(1.0, u * 3.0)).darkened(0.09 * _kans(j, 4))
		draw_circle(q + Vector2(kant * ver, 8.0 - op) * s, r * s, kl)

func _wolken_langs(v: Rect2, d: float, diep: float, laag: int) -> void:
	for j in 11:
		var hoogte := 520.0 + 108.0 * float(j) + 60.0 * _kans(j, laag + 11)
		var y := v.size.y * 0.5 + (d - hoogte) * diep
		if y < -90.0 or y > v.size.y + 90.0:
			continue
		var kant := -1.0 if (j + laag) % 2 == 0 else 1.0
		var x := v.size.x * (0.5 + kant * (0.2 + 0.32 * _kans(j, laag + 5)))
		var g := (0.8 + 0.6 * _kans(j, laag + 8)) * (1.25 if laag == 1 else 0.9)
		var kl := Color("#8E9BD6") if laag == 0 else Color("#F1F4FF")
		var kl2 := Color("#7785C4") if laag == 0 else Color("#C9D3F6")
		for q in [[-44.0, 6.0, 26.0], [-14.0, -10.0, 36.0], [24.0, -2.0, 30.0], [52.0, 9.0, 21.0]]:
			draw_circle(Vector2(x + float(q[0]) * g, y + (float(q[1]) + 5.0) * g), float(q[2]) * g, kl2)
		for q in [[-44.0, 6.0, 26.0], [-14.0, -10.0, 36.0], [24.0, -2.0, 30.0], [52.0, 9.0, 21.0]]:
			draw_circle(Vector2(x + float(q[0]) * g, y + float(q[1]) * g), float(q[2]) * g * 0.96, kl)

# ------------------------------------------------------------------ de ruimte

func _ruimte(v: Rect2) -> void:
	var u := _zacht(0.0, RUIMTE_S * 0.8, ft) if film == "ruimte" else 1.0
	var w := v.size.x
	var h := v.size.y
	var e := minf(w, h * 1.15)           # the measure of everything here
	var mx := w * 0.5
	var zweef := sin(t * 0.9)
	_lucht(v, 1.0)
	_sterren(v, gezakt(VLUCHT_S) * 0.35, 0.0, h)
	_maan(Vector2(mx + e * 0.33, h * 0.17 - (1.0 - u) * 90.0), e * 0.115)
	_planeet(Vector2(mx - e * 0.38, h * 0.13 - (1.0 - u) * 70.0), e * 0.042)
	_aarde(v, e, (1.0 - u) * h * 0.4)
	# the row the child made: six stars from the hotel up to the rocket
	var m := _maten(v)
	var s0 := _start_maat(v, m, 1.0) * 0.8
	var s := lerpf(s0, minf(e * 0.32 / 104.0, h * 0.5 / 168.0), u)
	var o := Vector2(mx, h * 0.56 + 62.0 * s0).lerp(Vector2(mx - e * 0.20, h * (0.50 if h > w else 0.47) + 3.0 * zweef), u)
	_spoor(v, e, u, o)
	_raket(o, s, 0.36 * u, {"vlam": 0.22 * (1.0 - _zacht(0.3, 0.9, ft)) if film == "ruimte" else 0.0, "binnen": u < 0.25})
	if u >= 0.25:
		var uit := _zacht(0.25, 1.0, u)
		var luik := o + (Vector2(0, -67) * s).rotated(0.36 * u)
		var naar := Vector2(mx + e * 0.21, h * (0.44 if h > w else 0.49) + 5.0 * sin(t * 0.7 + 1.0))
		var q := luik.lerp(naar, uit) + Vector2(0, -26.0 * sin(PI * uit))
		_lijntje(luik, q, uit)
		_koekje(q + Vector2(e * 0.17, e * 0.13).rotated(0.12 * sin(t * 0.6)) * uit, e * 0.030 * uit)
		_astronaut(q, e * 0.30 / 66.0 * lerpf(0.35, 1.0, uit), lerpf(TAU * 1.0, -0.42, uit) + 0.14 * sin(t * 0.8))

func _maan(m: Vector2, r: float) -> void:
	draw_circle(m, r * 1.35, Color(1.0, 0.93, 0.7, 0.10))
	draw_circle(m, r * 1.16, Color(1.0, 0.93, 0.7, 0.14))
	draw_circle(m, r, Color("#EBD9A6"))
	draw_circle(m + Vector2(-r * 0.07, -r * 0.07), r * 0.9, Color("#FFF0C2"))
	for k in [[-0.55, -0.38, 0.17], [0.5, -0.5, 0.13], [0.6, 0.32, 0.2], [-0.62, 0.42, 0.12]]:
		draw_circle(m + Vector2(k[0], k[1]) * r, float(k[2]) * r, Color("#EBD6A0"))
	# he sleeps, with a smile
	for kant in [-1.0, 1.0]:
		draw_arc(m + Vector2(kant * r * 0.3, -r * 0.05), r * 0.14, 0.15, PI - 0.15, 8, Color("#8A6A45"), maxf(1.5, r * 0.06), true)
		draw_circle(m + Vector2(kant * r * 0.5, r * 0.2), r * 0.1, Color("#F7B8A0", 0.7))
	draw_arc(m + Vector2(0, r * 0.18), r * 0.22, 0.3, PI - 0.3, 10, Color("#8A6A45"), maxf(1.5, r * 0.06), true)

## The round earth along the foot of the picture with the hotel on it, very small.
func _aarde(v: Rect2, e: float, zak: float) -> void:
	var r := e * 0.95
	var m := Vector2(v.size.x * 0.5, v.size.y - e * 0.13 + r + zak)
	draw_circle(m, r + 10.0, Color(0.55, 0.78, 1.0, 0.16))
	draw_circle(m, r + 4.0, Color(0.62, 0.84, 1.0, 0.3))
	draw_circle(m, r, Color("#5EA7E4"))
	for k in [[-0.42, 0.955, 0.10], [-0.32, 0.93, 0.13], [0.12, 0.95, 0.12], [0.26, 0.925, 0.10], [0.5, 0.93, 0.08]]:
		var h: float = float(k[0]) - PI * 0.5
		draw_circle(m + Vector2(cos(h), sin(h)) * r * float(k[1]), r * float(k[2]) * 0.5, Color("#7CC98F"))
	for k in [[-0.2, 0.0], [0.36, 1.0], [-0.52, 2.0]]:
		var h2: float = float(k[0]) - PI * 0.5 + 0.01 * sin(t * 0.3 + float(k[1]))
		for q in [[-0.03, 0.022], [0.0, 0.03], [0.032, 0.02]]:
			var h3: float = h2 + float(q[0])
			draw_circle(m + Vector2(cos(h3), sin(h3)) * r * 0.985, r * float(q[1]), Color("#F3F6FF"))
	_hotel(m + Vector2(0, -r), _hotel_maat(v, e))

## A floor of the little hotel: smaller where the picture is low, the rocket needs the room.
static func _hotel_maat(v: Rect2, e: float) -> float:
	return e * (0.032 if v.size.y > v.size.x else 0.024)

func _hotel(q: Vector2, b: float) -> void:
	for i in 6:
		var y := q.y - float(i) * b * 1.05
		var br := b * (3.0 - 0.28 * float(i))
		draw_rect(Rect2(q.x - br * 0.5, y - b, br, b * 1.08), Color("#F6E2C8") if i % 2 == 0 else Color("#EBCFAE"))
		for k in 3:
			draw_rect(Rect2(q.x + (float(k) - 1.0) * br * 0.29 - b * 0.16, y - b * 0.72, b * 0.32, b * 0.42), Color("#FFC75A"))
	var top := q.y - 6.0 * b * 1.05
	draw_rect(Rect2(q.x - b * 1.0, top - b * 0.2, b * 2.0, b * 0.3), R.ROOD)
	draw_line(Vector2(q.x, top), Vector2(q.x, top - b * 1.5), R.STAAL_L, 1.5)
	var w := b * 0.9
	draw_colored_polygon(PackedVector2Array([Vector2(q.x, top - b * 1.5), Vector2(q.x + w, top - b * 1.2), Vector2(q.x, top - b * 0.9)]), R.ROOD)

## The way they came: a dotted line from the roof of the hotel to the rocket ...
func _spoor(v: Rect2, e: float, u: float, raket: Vector2) -> void:
	var mx := v.size.x * 0.5
	var a := Vector2(mx, v.size.y - e * 0.13 - 8.6 * _hotel_maat(v, e))
	var weg := Vector2(0, 1).rotated(0.36 * u)
	var b := raket + weg * 14.0
	if a.y - b.y < e * 0.16:
		# a low picture has no room for the way they came
		_rijtje(v, e, u)
		return
	var c1 := a + Vector2(e * 0.02, -e * 0.10)
	var c2 := b + weg * e * 0.13
	var pt := PackedVector2Array()
	for j in 25:
		pt.append(a.bezier_interpolate(c1, c2, b, float(j) / 24.0))
	for j in 24:
		if j % 2 == 0 and float(j) / 24.0 < u:
			draw_line(pt[j], pt[j + 1], Color(1, 1, 1, 0.45), 2.0)
	_rijtje(v, e, u)

## ... and its numbers along the foot, in the order of the count.
func _rijtje(v: Rect2, e: float, u: float) -> void:
	var rij := _treden()
	var tanks: Array = p.get("tanks", [])
	# the gap is a third as wide as a number
	var n := 0.0
	for g in rij:
		n += 0.34 if int(g) == SPRONG else 1.0
	var maat := clampf(e * 0.05, 14.0, 26.0)
	var stap_ := minf((v.size.x - 12.0) / maxf(1.0, n), maat * 2.7)
	var x := v.size.x * 0.5 - n * stap_ * 0.5
	for i in rij.size():
		var br := stap_ * (0.34 if int(rij[i]) == SPRONG else 1.0)
		var q := Vector2(x + br * 0.5, v.size.y - maat * 1.05)
		x += br
		var aan := _zacht(float(i) * 0.1, float(i) * 0.1 + 0.3, u)
		if aan <= 0.0:
			continue
		if int(rij[i]) == SPRONG:
			for j in 3:
				draw_circle(q + Vector2((float(j) - 1.0) * br * 0.32, 0), 1.7, Color(CIJFER, aan))
			continue
		var tank := tanks.find(i)
		var kl: Color = CIJFER if tank < 0 else (R.BRANDSTOF[tank] as Color).lightened(0.35)
		paneel(Rect2(q - Vector2(stap_ * 0.46, maat * 0.78), Vector2(stap_ * 0.92, maat * 1.56)), Color(INKT, 0.86 * aan), 7.0, Color(kl, aan), 2)
		tekst(q, str(int(rij[i])), maat * (0.6 + 0.4 * aan), Color(kl, aan))

func _lijntje(a: Vector2, b: Vector2, u: float) -> void:
	var pt := PackedVector2Array()
	for j in 17:
		var x := float(j) / 16.0
		var q := a.lerp(b, x)
		q.y += sin(PI * x) * 22.0 * u + sin(x * 9.0 + t * 1.4) * 5.0 * sin(PI * x)
		pt.append(q)
	draw_polyline(pt, Color("#FFFFFF"), 3.0, true)
	draw_polyline(pt, Color("#F39A8D"), 1.2, true)

## His biscuit came along, and it floats just out of reach.
func _koekje(q: Vector2, r: float) -> void:
	if r < 1.0:
		return
	draw_circle(q, r, Color("#B97F45"))
	draw_circle(q + Vector2(-r * 0.06, -r * 0.08), r * 0.88, Color("#E0AC6B"))
	for k in [[-0.35, -0.3], [0.25, -0.42], [0.4, 0.2], [-0.15, 0.3], [-0.6, 0.12]]:
		draw_circle(q + Vector2(k[0], k[1]) * r, r * 0.15, Color("#6E4630"))

## The animal with a glass bowl on its head, weightless.
func _astronaut(q: Vector2, s: float, hoek: float) -> void:
	var g := State.gast_van(str(p.get("gast", "")))
	var kind := str(g.get("kind", "hond"))
	var pose := "blijB" if fmod(t, 1.4) < 0.5 else "blijA"
	var sc := dier_g()
	var pl = Art.dier(kind, pose, sc, g.get("accessoires", []))
	if pl == null:
		return
	var mid := Vector2(9, 0)
	draw_set_transform(q, hoek, Vector2(s, s))
	draw_texture_rect(pl.tex, Rect2(Vector2(pl.dx, pl.dy) / float(sc) - mid, Vector2(pl.w, pl.h) / float(sc)), false)
	var k := _kop_punt(kind, pose) - mid + Vector2(0, -2)
	var r := 19.5
	draw_circle(k, r, Color(0.75, 0.93, 1.0, 0.26))
	draw_arc(k, r, 0.0, TAU, 40, Color(0.92, 0.98, 1.0, 0.95), 1.6, true)
	draw_arc(k, r - 3.4, PI * 1.08, PI * 1.42, 10, Color(1, 1, 1, 0.9), 2.4, true)
	draw_circle(k + Vector2(-r * 0.12, -r * 0.8), 1.3, Color(1, 1, 1, 0.9))
	draw_set_transform(Vector2.ZERO)
