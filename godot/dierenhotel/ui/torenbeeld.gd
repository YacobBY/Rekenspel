class_name UiTorenbeeld
extends RefCounted
## The picture behind the cells of the map (`UiPlattegrond`, 2026-12-31): the
## whole hotel from the side, eleven floors high.  Bottom up: the cellars in the
## earth, with a bone and a treasure nobody dug up; the hotel in its peach walls
## with windows where no room stands; the roof with the fair on it; and over the
## roof a slim tower through the sky — a water slide in the clouds (5), the
## tower clock (6), snowy mountains (7), and at the very top a rocket under the
## stars (8).  It is what a child climbs towards, so a floor that is still shut
## is there already, as a pale silhouette in the colour of the sky behind it,
## and gets its colours the day it opens.
##
## Nothing here knows a room, a save or a finger: `teken` and `leven` draw on
## the canvas item they are handed, from the measures of
## `UiPlattegrond.beeld_maten()`.  `teken` is the still picture, `leven` what
## moves in it (`t` seconds; at 0 it is a good picture too).  Colours are the
## hotel's own (`UiThema`, `ArtDecor`, `ArtVloer`), shapes are big and simple.
##
## `w` in the small functions is the HAZE of a shut floor: every colour goes most
## of the way to it (`_k`), opaque, so that shapes over each other stay one
## silhouette; its alpha 0 = an open floor, its own colours.

const MUUR := Color("#F7E6D0")
const MUUR_L := Color("#FCF1E2")
const MUUR_RAND := Color("#E9CDAE")
const AARDE := Color("#DDC2A6")
const AARDE_D := Color("#A9825F")
const STEEN := Color("#C9AA8B")
const BOT := Color("#FBF3E2")
const GRAS := Color("#A9D7A0")
const GRAS_D := Color("#8CC487")
const GLAS := Color("#BFE3F2")
const GLAS_AAN := Color("#FFE7A6")
const STAAL := Color("#C9CCDC")
const STAAL_D := Color("#9EA5BE")
const LILA := Color("#B8A6CF")
const LILA_D := Color("#8E7BA6")
const ROOD := Color("#E98A7C")
const HELDER := Color("#FFF8E6")

## The sky from the top of the picture to the roof: its colour at the top, and
## at the foot of every floor of the slim tower from the top one down.
const LUCHT := [Color("#1F2553"), Color("#4B5299"), Color("#A3B8E6"), Color("#9CCDF1"), Color("#BDE5F8")]
const LUCHT_DAK := Color("#E4F5FB")
const NOOIT := Color(0, 0, 0, 0)
const RAKET_BREED := 0.31      ## the rocket's body, of its height

# ------------------------------------------------------------ gereedschap

## A colour on a floor with haze `w`.
static func _k(kl: Color, w: Color) -> Color:
	return kl if w.a <= 0.0 else Color(kl.lerp(Color(w, 1.0), 0.72), kl.a)

static func verloop(c: CanvasItem, r: Rect2, boven: Color, onder: Color) -> void:
	c.draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end,
		Vector2(r.position.x, r.end.y)]), PackedColorArray([boven, boven, onder, onder]))

static func _blok(c: CanvasItem, r: Rect2, kl: Color, rond := 3) -> void:
	c.draw_style_box(UiThema.vlak(kl, rond), r)

static func _vorm(c: CanvasItem, punten: Array, kl: Color) -> void:
	c.draw_colored_polygon(PackedVector2Array(punten), kl)

static func _rond(c: CanvasItem, p: Vector2, r: float, kl: Color) -> void:
	c.draw_circle(p, r, kl, true, -1.0, true)

static func _ring(c: CanvasItem, p: Vector2, r: float, kl: Color, dik: float) -> void:
	c.draw_circle(p, r, kl, false, dik, true)

static func _lijn(c: CanvasItem, a: Vector2, b: Vector2, kl: Color, dik: float) -> void:
	c.draw_line(a, b, kl, dik, true)

## Always the same "random" number 0..1 for place `i`.
static func _toeval(i: int, zout := 0) -> float:
	return float(hash(Vector2i(i, zout)) & 0xffff) / 65535.0

## The rows over the roof, top down.
static func _toren(m: Dictionary) -> Array:
	return (m["rijen"] as Array).filter(func(r) -> bool: return int(r["e"]) > int(m["dak"]))

static func _rij(m: Dictionary, e: int) -> Dictionary:
	for r in m["rijen"]:
		if int(r["e"]) == e:
			return r
	return {}

static func _lucht_op(i: int) -> Color:
	return LUCHT[clampi(i, 0, LUCHT.size() - 1)]

## The haze of the i-th tower row (0 = the top one) when it is shut.
static func _waas(m: Dictionary, i: int, r: Dictionary) -> Color:
	if not bool(r.get("op_slot", false)):
		return NOOIT
	if i < 0 or int(r["e"]) <= int(m["dak"]):
		return LUCHT_DAK.lerp(Color.WHITE, 0.25)
	return _lucht_op(i).lerp(_lucht_op(i + 1), 0.6).lerp(Color.WHITE, 0.5 if i == 0 else 0.32)

# ------------------------------------------------------------ het stille beeld

static func teken(c: CanvasItem, m: Dictionary) -> void:
	_lucht(c, m)
	var toren := _toren(m)
	for i in toren.size():
		_toren_natuur(c, m, i, toren[i])
	_dakfeest(c, m)
	for i in range(toren.size() - 1, -1, -1):      # bottom up: a ledge lies over the floor under it
		_toren_etage(c, m, i, toren[i])
	_aarde(c, m)
	_hotel(c, m)

static func _lucht(c: CanvasItem, m: Dictionary) -> void:
	var b := float(m["breed"])
	var y := 0.0
	var kl: Color = LUCHT[0] if not _toren(m).is_empty() else LUCHT[LUCHT.size() - 1]
	var i := 1
	for r in _toren(m):
		var kl2 := _lucht_op(i)
		var y2 := float(r["vloer"])
		verloop(c, Rect2(0.0, y, b, y2 - y), kl, kl2)
		y = y2
		kl = kl2
		i += 1
	verloop(c, Rect2(0.0, y, b, maxf(1.0, float(m["dak_y"]) - y)), kl, LUCHT_DAK)

## What stands in the sky beside a floor of the slim tower.
static func _toren_natuur(c: CanvasItem, m: Dictionary, i: int, r: Dictionary) -> void:
	var w := _waas(m, i, r)
	var x := float(m["toren"])
	var vlak := Rect2(x, float(r["top"]), float(m["breed"]) - x, float(r["vloer"]) - float(r["top"]))
	match (r["kamers"] as Dictionary).keys()[0] if not (r["kamers"] as Dictionary).is_empty() else "":
		"raketbasis": _raket(c, vlak, w)
		"berghut": _bergen(c, vlak, w)
		"klokzolder": _klok(c, vlak, w)
		"glijbaan": _glijbaan(c, vlak, w)

## One floor of the slim tower: its wall, the ledge under it, and on top of the
## top floor the edge of the tower with its mast.
static func _toren_etage(c: CanvasItem, m: Dictionary, i: int, r: Dictionary) -> void:
	var w := _waas(m, i, r)
	var b := float(m["toren"])
	var top := float(r["top"]) if i > 0 else float(r["y"]) - 14.0
	var vloer := float(r["vloer"])
	c.draw_rect(Rect2(1.0, top, b - 1.0, vloer - top), _k(MUUR, w))
	verloop(c, Rect2(b - 9.0, top, 8.0, vloer - top), _k(MUUR, w), _k(MUUR_RAND, w))
	c.draw_rect(Rect2(1.0, top, 2.0, vloer - top), _k(MUUR_RAND, w))
	c.draw_rect(Rect2(b - 2.0, top, 2.0, vloer - top), _k(MUUR_RAND, w))
	if i > 0:
		_lampramen(c, m, float(r["y"]) - 13.0, w)
	# the ledge, a little wider than the wall, with its lip in the shade
	c.draw_rect(Rect2(0.0, vloer - 5.0, b + 4.0, 5.0), _k(UiThema.LUIFEL_A, w))
	c.draw_rect(Rect2(0.0, vloer - 1.5, b + 4.0, 1.5), _k(UiThema.LUIFEL_RAND, w))
	if str(r["kamers"].keys()[0]) == "berghut":
		_sneeuwrand(c, 0.0, b + 4.0, top - 5.0, w)
	if i > 0:
		return
	c.draw_rect(Rect2(0.0, top - 6.0, b + 3.0, 7.0), _k(UiThema.LUIFEL_A, w))
	c.draw_rect(Rect2(0.0, top - 0.5, b + 3.0, 1.5), _k(UiThema.LUIFEL_RAND, w))
	var n := 5
	for k in n:
		_blok(c, Rect2(b / n * k + 3.0, top - 12.0, b / n - 6.0, 8.0),
			_k(UiThema.LUIFEL_A if k % 2 == 0 else UiThema.LUIFEL_B, w), 2)
	_lijn(c, mast(m, r), Vector2(mast(m, r).x, top - 8.0), _k(UiThema.KNOP_RAND, w), 2.5)

## Two small windows in the strip over a cell of the tower, lit when its floor is
## open.
static func _lampramen(c: CanvasItem, m: Dictionary, y: float, w: Color) -> void:
	var s := float(m["schacht"])
	for k in 2:
		var x := s + (float(m["toren"]) - s) * (0.3 + 0.4 * k)
		_blok(c, Rect2(x - 6.0, y - 6.0, 12.0, 11.0), _k(HELDER, w), 5)
		_blok(c, Rect2(x - 4.0, y - 4.0, 8.0, 9.0), _k(GLAS_AAN if w.a <= 0.0 else GLAS, w), 4)

## The top of the mast on the tower: where the flag waves (`leven`).
static func mast(m: Dictionary, r: Dictionary) -> Vector2:
	return Vector2(float(m["schacht"]) * 0.5, maxf(6.0, float(r["y"]) - 14.0 - 34.0))

## Snow on a ledge and what drips from it.
static func _sneeuwrand(c: CanvasItem, x0: float, x1: float, y: float, w: Color) -> void:
	var kl := _k(Color.WHITE, w)
	_blok(c, Rect2(x0, y - 3.0, x1 - x0, 7.0), kl, 3)
	var x := x0 + 5.0
	var i := 0
	while x < x1 - 5.0:
		var diep := 6.0 + 7.0 * _toeval(i, 5)
		_vorm(c, [Vector2(x - 3.0, y + 3.0), Vector2(x + 3.0, y + 3.0), Vector2(x, y + 3.0 + diep)],
			_k(Color("#D9EEFA"), w))
		x += 11.0
		i += 1

## The rocket on its platform, with a cat behind the window, and the launch
## tower with its lamps beside it.
static func raket_plek(vlak: Rect2) -> Dictionary:
	var hoog := minf(vlak.size.y - 18.0, 108.0)
	return {"voet": Vector2(vlak.position.x + 44.0, vlak.end.y - 12.0), "hoog": hoog, "breed": hoog * RAKET_BREED}

static func _raket(c: CanvasItem, vlak: Rect2, w: Color) -> void:
	var pl := raket_plek(vlak)
	var p: Vector2 = pl["voet"]
	var h: float = pl["hoog"]
	var b: float = pl["breed"]
	var x1 := minf(p.x + 62.0, vlak.end.x - 6.0)
	# the platform, held up by a strut to the tower
	_vorm(c, [Vector2(vlak.position.x, vlak.end.y + 26.0), Vector2(vlak.position.x, vlak.end.y),
		Vector2(vlak.position.x + 34.0, vlak.end.y)], _k(STAAL_D, w))
	_blok(c, Rect2(vlak.position.x - 2.0, vlak.end.y - 9.0, x1 - vlak.position.x + 2.0, 9.0), _k(STAAL, w), 2)
	c.draw_rect(Rect2(vlak.position.x, vlak.end.y - 2.5, x1 - vlak.position.x, 2.5), _k(STAAL_D, w))
	var s := vlak.position.x + 5.0
	while s < x1 - 7.0:                             # hazard stripes on its edge
		_vorm(c, [Vector2(s, vlak.end.y - 3.0), Vector2(s + 5.0, vlak.end.y - 3.0),
			Vector2(s + 8.0, vlak.end.y - 7.0), Vector2(s + 3.0, vlak.end.y - 7.0)], _k(UiThema.GOUD, w))
		s += 13.0
	# the launch tower
	var tx := p.x + b * 0.5 + 17.0
	var th := h * 0.82
	for dx in [0.0, 11.0]:
		_lijn(c, Vector2(tx + dx, p.y + 3.0), Vector2(tx + dx, p.y - th), _k(ROOD, w), 2.5)
	var y := p.y
	var links := true
	while y > p.y - th + 4.0:
		var y2 := maxf(p.y - th, y - 13.0)
		_lijn(c, Vector2(tx, y2), Vector2(tx + 11.0, y2), _k(ROOD, w), 2.0)
		_lijn(c, Vector2(tx if links else tx + 11.0, y), Vector2(tx + 11.0 if links else tx, y2), _k(ROOD, w), 1.5)
		links = not links
		y = y2
	for deel in [0.34, 0.66]:                       # its two arms to the rocket
		_lijn(c, Vector2(tx, p.y - h * deel), Vector2(p.x + b * 0.4, p.y - h * deel), _k(STAAL_D, w), 3.0)
	raket(c, p, h, w)

## The rocket itself, `h` high on `p` (also the one that flies up when its room
## opens, `UiAvontuurBanner`).
static func raket(c: CanvasItem, p: Vector2, h: float, w := NOOIT) -> void:
	var b := h * RAKET_BREED
	# fins, nozzle, body, nose
	var romp := p.y - 7.0
	_blok(c, Rect2(p.x - b * 0.24, romp - 2.0, b * 0.48, 8.0), _k(STAAL_D, w), 2)
	for kant in [-1.0, 1.0]:
		_vorm(c, [Vector2(p.x + kant * b * 0.36, romp - h * 0.36), Vector2(p.x + kant * b * 0.86, romp - h * 0.1),
			Vector2(p.x + kant * b * 0.86, romp + 5.0), Vector2(p.x + kant * b * 0.36, romp - 3.0)],
			_k(UiThema.PERZIK_D if kant < 0.0 else UiThema.PERZIK_D.darkened(0.12), w))
	var kap := romp - h * 0.66
	_blok(c, Rect2(p.x - b * 0.5, kap - 4.0, b, romp - kap + 4.0), _k(Color.WHITE, w), 5)
	c.draw_rect(Rect2(p.x + b * 0.2, kap, b * 0.3, romp - kap - 5.0), _k(Color("#DDE4F0"), w))
	c.draw_rect(Rect2(p.x - b * 0.5, romp - h * 0.2, b, 6.0), _k(UiThema.GOUD, w))
	_vorm(c, [Vector2(p.x - b * 0.5, kap), Vector2(p.x - b * 0.44, kap - h * 0.1), Vector2(p.x - b * 0.24, kap - h * 0.21),
		Vector2(p.x, kap - h * 0.27), Vector2(p.x + b * 0.24, kap - h * 0.21), Vector2(p.x + b * 0.44, kap - h * 0.1),
		Vector2(p.x + b * 0.5, kap)], _k(UiThema.PERZIK_D, w))
	# the window, and who is in it
	var r := b * 0.33
	var v := Vector2(p.x, kap + r + 5.0)
	_rond(c, v, r + 2.5, _k(STAAL_D, w))
	_rond(c, v, r, _k(Color("#6FA8D8"), w))
	var vacht := _k(Color("#F0B27C"), w)
	for kant in [-1.0, 1.0]:
		_vorm(c, [v + Vector2(kant * r * 0.7, r * 0.05), v + Vector2(kant * r * 0.62, -r * 0.72),
			v + Vector2(kant * r * 0.1, -r * 0.3)], vacht)
	_rond(c, v + Vector2(0.0, r * 0.18), r * 0.68, vacht)
	var oog := _k(UiThema.INKT, w)
	for kant in [-1.0, 1.0]:
		_rond(c, v + Vector2(kant * r * 0.28, r * 0.08), maxf(0.9, r * 0.11), oog)
	_vorm(c, [v + Vector2(-r * 0.12, r * 0.28), v + Vector2(r * 0.12, r * 0.28), v + Vector2(0.0, r * 0.44)],
		_k(Color("#D9727A"), w))

## Snowy mountains behind the mountain hut, with fir trees at their foot and a
## sea of clouds under them.
static func _bergen(c: CanvasItem, vlak: Rect2, w: Color) -> void:
	var voet := vlak.end.y - 4.0
	var x := vlak.position.x
	var b := vlak.size.x
	var toppen: Array = [[0.2, 0.62, 58.0], [0.52, 0.94, 86.0], [0.84, 0.7, 66.0]]
	if b > 300.0:
		toppen = [[0.1, 0.62, 58.0], [0.27, 0.94, 90.0], [0.48, 0.66, 74.0], [0.7, 0.98, 96.0], [0.9, 0.6, 70.0]]
	for volg in [0, 1]:                     # the lower peaks first, the high ones before them
		for t in toppen:
			if (float(t[1]) > 0.8) != (volg == 1):
				continue
			var p := Vector2(x + b * float(t[0]), voet - vlak.size.y * float(t[1]) * 0.86)
			var half := float(t[2]) * 0.5
			var berg := _k(Color("#8FA9CF") if volg == 0 else Color("#7F9BC6"), w)
			_vorm(c, [p, Vector2(p.x + half, voet), Vector2(p.x - half, voet)], berg)
			_vorm(c, [p, Vector2(p.x + half, voet), Vector2(p.x + half * 0.14, voet)], _k(berg.darkened(0.1) if w.a <= 0.0 else berg, w))
			var s := 0.4                    # the snow on it, a jagged edge
			var y := lerpf(p.y, voet, s)
			_vorm(c, [p, Vector2(p.x + half * s, y), Vector2(p.x + half * s * 0.45, y - 6.0),
				Vector2(p.x + half * s * 0.05, y + 3.0), Vector2(p.x - half * s * 0.45, y - 5.0),
				Vector2(p.x - half * s, y)], _k(Color.WHITE, w))
	_blok(c, Rect2(x + 2.0, voet - 6.0, b - 4.0, 10.0), _k(Color("#F4FAFF"), w), 5)
	var n := 3 if b < 300.0 else 6
	for i in n:
		var p := Vector2(x + 18.0 + (b - 40.0) * (float(i) + 0.4 * _toeval(i, 2)) / float(n), voet - 3.0)
		_spar(c, p, 17.0 + 6.0 * _toeval(i, 3), w)

static func _spar(c: CanvasItem, p: Vector2, h: float, w: Color) -> void:
	c.draw_rect(Rect2(p.x - 1.5, p.y - 4.0, 3.0, 4.0), _k(ArtDecor.STAM, w))
	for i in 3:
		var y := p.y - 3.0 - h * 0.26 * i
		var br := h * (0.36 - 0.08 * i)
		_vorm(c, [Vector2(p.x, y - h * 0.42), Vector2(p.x + br, y), Vector2(p.x - br, y)], _k(Color("#79AE8B"), w))
	_vorm(c, [Vector2(p.x, p.y - 3.0 - h * 0.94), Vector2(p.x + h * 0.11, p.y - 3.0 - h * 0.74),
		Vector2(p.x - h * 0.11, p.y - 3.0 - h * 0.74)], _k(Color.WHITE, w))

## The tower clock: an oriel of its own on the side of the tower, with its dial,
## its pointed roof and the bell under it.
static func _klok(c: CanvasItem, vlak: Rect2, w: Color) -> void:
	var b := 70.0
	var x := vlak.position.x
	var voet := vlak.end.y
	var top := vlak.position.y + 22.0
	_vorm(c, [Vector2(x, voet + 20.0), Vector2(x, voet - 1.0), Vector2(x + b, voet - 1.0)], _k(LILA_D, w))
	c.draw_rect(Rect2(x, top, b, voet - top), _k(LILA, w))
	c.draw_rect(Rect2(x + b - 10.0, top, 10.0, voet - top), _k(LILA.darkened(0.08), w))
	c.draw_rect(Rect2(x - 1.0, voet - 5.0, b + 4.0, 5.0), _k(LILA_D, w))
	_vorm(c, [Vector2(x - 1.0, top + 1.0), Vector2(x + b * 0.5, vlak.position.y - 8.0), Vector2(x + b + 6.0, top + 1.0)],
		_k(ArtDecor.DAK, w))
	_vorm(c, [Vector2(x + b * 0.5, vlak.position.y - 8.0), Vector2(x + b + 6.0, top + 1.0), Vector2(x + b * 0.66, top + 1.0)],
		_k(ArtDecor.DAK.darkened(0.1), w))
	_rond(c, Vector2(x + b * 0.5, vlak.position.y - 9.0), 3.0, _k(UiThema.GOUD, w))
	var r := minf(27.0, (voet - top - 10.0) * 0.5)
	var p := Vector2(x + b * 0.5, (top + voet - 5.0) * 0.5)
	_rond(c, p, r + 3.0, _k(UiThema.GOUD, w))
	_rond(c, p, r, _k(HELDER, w))
	for i in 12:
		var ri := Vector2(sin(TAU * i / 12.0), -cos(TAU * i / 12.0))
		_lijn(c, p + ri * r * (0.74 if i % 3 == 0 else 0.84), p + ri * r * 0.92, _k(UiThema.INKT2, w), 2.5 if i % 3 == 0 else 1.5)
	# ten past ten: the hands that smile
	for w2 in [[10.0 / 12.0 + 1.0 / 72.0, 0.46, 4.0], [1.0 / 6.0, 0.7, 2.8]]:
		var ri := Vector2(sin(TAU * float(w2[0])), -cos(TAU * float(w2[0])))
		_lijn(c, p, p + ri * r * float(w2[1]), _k(UiThema.INKT, w), float(w2[2]))
	_rond(c, p, 3.0, _k(UiThema.PERZIK_D, w))

## The water slide: a striped tube out of the tower, round and round, into a tub
## on a wooden deck.  `glij_pad` is its middle line, what slides down follows it.
static func glij_pad(vlak: Rect2) -> PackedVector2Array:
	var x := vlak.position.x
	var y0 := vlak.position.y + 20.0
	var y1 := vlak.end.y - 16.0
	var b := minf(vlak.size.x - 60.0, 104.0)
	var uit := PackedVector2Array()
	for i in 37:
		var f := float(i) / 36.0
		var slag := sin(f * TAU * 1.25)                    # out, back, out again
		uit.append(Vector2(x + 6.0 + b * (0.16 + 0.62 * f) + slag * b * 0.24, lerpf(y0, y1, f)))
	uit[0].x = x - 3.0
	return uit

static func _glijbaan(c: CanvasItem, vlak: Rect2, w: Color) -> void:
	var pad := glij_pad(vlak)
	var eind := pad[pad.size() - 1]
	var x := vlak.position.x
	# the deck on its two struts, and the tub on it
	var dek := Rect2(x - 1.0, vlak.end.y - 6.0, minf(eind.x + 44.0, vlak.end.x - 4.0) - x, 6.0)
	_vorm(c, [Vector2(x, vlak.end.y + 24.0), Vector2(x, vlak.end.y - 1.0), Vector2(x + 30.0, vlak.end.y - 1.0)], _k(ArtDecor.HOUT_D, w))
	_blok(c, dek, _k(ArtDecor.HOUT, w), 2)
	c.draw_rect(Rect2(dek.position.x, dek.end.y - 2.0, dek.size.x, 2.0), _k(ArtDecor.HOUT_D, w))
	var tub := Rect2(eind.x - 12.0, vlak.end.y - 21.0, minf(48.0, dek.end.x - eind.x + 10.0), 16.0)
	_blok(c, tub, _k(ArtDecor.HOUT_L, w), 4)
	_blok(c, Rect2(tub.position + Vector2(3.0, -3.0), Vector2(tub.size.x - 6.0, 8.0)), _k(Color("#7CC6E8"), w), 4)
	# posts under the tube, then the tube: a dark edge, the stripes, the light on it
	for f in [0.34, 0.62]:
		var p: Vector2 = pad[int(f * 36.0)]
		_lijn(c, p, Vector2(p.x, vlak.end.y - 5.0), _k(ArtDecor.HOUT_D, w), 3.0)
	for laag in 3:
		for i in pad.size() - 1:
			var kl := UiThema.PERZIK_D.darkened(0.14)
			if laag == 1:
				kl = Color("#F27BA0") if (i / 3) % 2 == 0 else UiThema.ZON
			elif laag == 2:
				kl = Color("#FFF6E6")
			var dik := 17.0 if laag == 0 else (13.0 if laag == 1 else 2.5)
			var op := Vector2(0.0, -3.5) if laag == 2 else Vector2.ZERO
			_lijn(c, pad[i] + op, pad[i + 1] + op, _k(kl, w), dik)
			if laag < 2:
				_rond(c, pad[i + 1] + op, dik * 0.5, _k(kl, w))
	# the splash
	for i in 3:
		_rond(c, Vector2(eind.x + 6.0 + 8.0 * i, vlak.end.y - 25.0 - 5.0 * (i % 2)), 2.5, _k(Color("#DFF3FB"), w))

## The roof: a rail round it, the circus tent, a string of lamps and, where no
## room stands, a parasol with a plant.  (The wheel turns: `leven`.)
static func _dakfeest(c: CanvasItem, m: Dictionary) -> void:
	var r := _rij(m, int(m["dak"]))
	if r.is_empty():
		return
	var b := float(m["breed"])
	var vloer := float(r["vloer"])
	var kamers: Dictionary = r["kamers"]
	var x0 := float(m["toren"]) if not _toren(m).is_empty() else 0.0
	if kamers.has("circus"):
		var w := NOOIT if not bool(r["dicht"]["circus"]) else LUCHT_DAK.lerp(Color.WHITE, 0.25)
		_tent(c, kamers["circus"], w)
	# the string of lamps from the tower to the far end
	var y := float(r["y"]) - 32.0
	var n := maxi(1, int(round((b - x0) / 90.0)))
	for i in n:
		var a := Vector2(x0 + (b - x0) * i / n, y)
		var e := Vector2(x0 + (b - x0) * (i + 1) / n, y)
		var vorig := a
		for k in range(1, 9):
			var f := k / 8.0
			var p := a.lerp(e, f) + Vector2(0.0, 11.0 * 4.0 * f * (1.0 - f))
			_lijn(c, vorig, p, Color(UiThema.INKT2, 0.55), 1.2)
			vorig = p
			if k < 8:
				_rond(c, p + Vector2(0.0, 2.5), 2.4,
					[UiThema.GOUD, Color("#F27BA0"), Color("#7CC4F2"), Color("#8EDB8A")][(i * 7 + k) % 4])
	# the tower goes on down behind the terrace, and the rail in front of the sky
	if not _toren(m).is_empty():
		c.draw_rect(Rect2(1.0, float(r["top"]), x0 - 1.0, vloer - float(r["top"])), MUUR)
		c.draw_rect(Rect2(1.0, float(r["top"]), 2.0, vloer - float(r["top"])), MUUR_RAND)
		c.draw_rect(Rect2(x0 - 2.0, float(r["top"]), 2.0, vloer - float(r["top"])), MUUR_RAND)
		_lampramen(c, m, float(r["y"]) - 20.0, NOOIT)
	var i := 0
	for vak: Rect2 in r["leeg"]:
		if i == 0:
			_parasol(c, Vector2(vak.get_center().x, vloer))
		elif i == 1:
			_plant(c, Vector2(vak.get_center().x, vloer), 1.0)
		i += 1
	var hek := UiThema.WIT
	c.draw_rect(Rect2(x0, vloer - 15.0, b - x0, 3.0), hek)
	var x := x0 + 4.0
	while x < b:
		c.draw_rect(Rect2(x, vloer - 15.0, 2.5, 15.0), hek)
		x += 12.0

static func _tent(c: CanvasItem, cel: Rect2, w: Color) -> void:
	var p := Vector2(cel.get_center().x, cel.position.y - 31.0)
	var b := cel.size.x * 0.96
	var voet := cel.position.y + 8.0
	var n := 7
	for i in n:
		var x0 := p.x - b * 0.5 + b * i / n
		var x1 := p.x - b * 0.5 + b * (i + 1) / n
		_vorm(c, [p, Vector2(x1, voet), Vector2(x0, voet)], _k(ROOD if i % 2 == 0 else HELDER, w))
	_lijn(c, p, p + Vector2(0.0, -7.0), _k(UiThema.KNOP_RAND, w), 2.0)
	_vorm(c, [p + Vector2(0.5, -8.0), p + Vector2(10.0, -5.0), p + Vector2(0.5, -2.0)], _k(UiThema.GOUD, w))

static func _parasol(c: CanvasItem, p: Vector2) -> void:
	_lijn(c, p, p + Vector2(0.0, -44.0), ArtDecor.HOUT_D, 3.0)
	for i in 6:
		_vorm(c, [p + Vector2(0.0, -58.0), p + Vector2(-30.0 + 10.0 * i + 10.0, -38.0), p + Vector2(-30.0 + 10.0 * i, -38.0)],
			UiThema.LUIFEL_A if i % 2 == 0 else UiThema.LUIFEL_B)
	_blok(c, Rect2(p.x + 8.0, p.y - 17.0, 22.0, 4.0), ArtDecor.HOUT, 2)
	_lijn(c, p + Vector2(19.0, -14.0), p + Vector2(19.0, 0.0), ArtDecor.HOUT_D, 3.0)

static func _plant(c: CanvasItem, p: Vector2, maat: float) -> void:
	for i in 3:
		_blok(c, Rect2(p.x + (-14.0 + 9.0 * i) * maat, p.y - (30.0 + 6.0 * (i % 2)) * maat, 12.0 * maat, 18.0 * maat),
			ArtDecor.BLAD if i % 2 == 0 else ArtDecor.BLAD_B, 5)
	_blok(c, Rect2(p.x - 9.0 * maat, p.y - 15.0 * maat, 18.0 * maat, 15.0 * maat), ArtDecor.POT, 3)
	_blok(c, Rect2(p.x - 11.0 * maat, p.y - 16.0 * maat, 22.0 * maat, 5.0 * maat), ArtDecor.POT.lightened(0.15), 2)

## The hotel itself: its walls from the grass to the roof, a slab between the
## floors, the roof edge with its scallops, and a window where no room stands.
static func _hotel(c: CanvasItem, m: Dictionary) -> void:
	var b := float(m["breed"])
	var top := float(m["dak_y"])
	var grond := float(m["grond"])
	c.draw_rect(Rect2(0.0, top, b, grond - top), MUUR)
	c.draw_rect(Rect2(0.0, top, 2.0, grond - top), MUUR_RAND)
	c.draw_rect(Rect2(b - 2.0, top, 2.0, grond - top), MUUR_RAND)
	for r in m["rijen"]:
		var e := int(r["e"])
		if e >= int(m["dak"]) or e < 0:
			continue
		if e > 0:
			c.draw_rect(Rect2(2.0, float(r["vloer"]) - 1.0, b - 4.0, 2.0), MUUR_RAND)
		var i := 0
		for vak: Rect2 in r["leeg"]:
			if e == 0 and i == 0:
				_voordeur(c, vak, grond)
			elif e == 0:
				_plant(c, Vector2(vak.get_center().x, grond), 1.2)
			elif e == 2:
				_etalage(c, vak, i)
			else:
				_raam(c, vak, e + i)
			i += 1
	# the roof edge: a peach band and an awning's scallops hanging from it
	c.draw_rect(Rect2(0.0, top, b, 7.0), UiThema.LUIFEL_A)
	var n := maxi(5, int(round(b / 18.0)))
	var s := b / float(n)
	for i in n:
		var kl := UiThema.LUIFEL_A if i % 2 == 0 else UiThema.LUIFEL_B
		c.draw_rect(Rect2(s * i, top + 5.0, s, 4.0), kl)
		_rond(c, Vector2(s * (i + 0.5), top + 9.0), s * 0.5, kl)
	c.draw_rect(Rect2(0.0, top + 5.0, b, 1.5), UiThema.LUIFEL_RAND)
	# grass at its foot
	_blok(c, Rect2(0.0, grond - 1.0, b, 8.0), GRAS, 2)
	var x := 7.0
	var k := 0
	while x < b - 5.0:
		_lijn(c, Vector2(x, grond), Vector2(x - 2.0, grond - 5.0), GRAS_D, 1.8)
		_lijn(c, Vector2(x + 2.0, grond), Vector2(x + 3.5, grond - 6.0), GRAS_D, 1.8)
		if k % 3 == 1:
			_rond(c, Vector2(x + 9.0, grond - 3.0), 2.4, [Color("#F27BA0"), UiThema.GOUD, Color.WHITE][(k / 3) % 3])
		x += 19.0
		k += 1

## A bedroom window with curtains and a flower box; every third one is lit, with
## a cat on the sill.
static func _raam(c: CanvasItem, vak: Rect2, nr: int) -> void:
	var maat := Vector2(minf(38.0, vak.size.x * 0.52), minf(40.0, vak.size.y * 0.66))
	var r := Rect2(vak.get_center() - maat * 0.5 - Vector2(0.0, 2.0), maat)
	var aan := nr % 3 == 0
	_blok(c, r.grow(3.0), HELDER, 5)
	_blok(c, r, GLAS_AAN if aan else GLAS, 3)
	if aan:
		var p := Vector2(r.get_center().x, r.end.y)
		var kl := Color("#8A6A55")
		_rond(c, p + Vector2(0.0, -14.0), 6.0, kl)
		_blok(c, Rect2(p.x - 6.0, p.y - 11.0, 12.0, 11.0), kl, 4)
		for kant in [-1.0, 1.0]:
			_vorm(c, [p + Vector2(kant * 5.5, -14.0), p + Vector2(kant * 5.0, -22.0), p + Vector2(kant * 0.8, -18.5)], kl)
	else:
		c.draw_rect(Rect2(r.get_center().x - 1.0, r.position.y, 2.0, r.size.y), HELDER)
		c.draw_rect(Rect2(r.position.x, r.get_center().y - 1.0, r.size.x, 2.0), HELDER)
	for kant in [0.0, 1.0]:                      # the curtains
		var x := r.position.x if kant == 0.0 else r.end.x
		var naar := 1.0 if kant == 0.0 else -1.0
		_vorm(c, [Vector2(x, r.position.y), Vector2(x + naar * r.size.x * 0.34, r.position.y), Vector2(x, r.end.y - 6.0)],
			UiThema.ROZE)
	var bak := Rect2(r.position.x - 4.0, r.end.y + 1.0, r.size.x + 8.0, 6.0)
	for i in 4:
		_rond(c, Vector2(bak.position.x + bak.size.x * (i + 0.5) / 4.0, bak.position.y - 1.0), 2.8,
			[Color("#F27BA0"), ArtDecor.BLAD, UiThema.GOUD, ArtDecor.BLAD][(i + nr) % 4])
	_blok(c, bak, ArtDecor.POT, 2)

## A shop window with its awning: hats, boots, presents, balls.
static func _etalage(c: CanvasItem, vak: Rect2, nr: int) -> void:
	var b := minf(vak.size.x * 0.78, 74.0)
	var r := Rect2(vak.get_center().x - b * 0.5, vak.position.y + 14.0, b, vak.size.y - 20.0)
	_blok(c, r.grow(2.5), HELDER, 4)
	_blok(c, r, GLAS_AAN, 3)
	c.draw_rect(Rect2(r.position.x, r.end.y - 6.0, r.size.x, 6.0), ArtDecor.HOUT)
	for i in 3:
		var p := Vector2(r.position.x + r.size.x * (i + 0.5) / 3.0, r.end.y - 6.0)
		var kl: Color = [Color("#7CC4F2"), Color("#F27BA0"), Color("#8EDB8A"), LILA][(i + nr * 2) % 4]
		match nr % 4:
			0:                                  # hats
				_blok(c, Rect2(p.x - 7.0, p.y - 3.0, 14.0, 3.0), kl, 1)
				_blok(c, Rect2(p.x - 4.0, p.y - 11.0, 8.0, 10.0), kl, 2)
			1:                                  # boots
				_blok(c, Rect2(p.x - 5.0, p.y - 12.0, 5.0, 12.0), kl, 2)
				_blok(c, Rect2(p.x - 5.0, p.y - 5.0, 11.0, 5.0), kl, 2)
			2:                                  # presents
				_blok(c, Rect2(p.x - 7.0, p.y - 12.0, 14.0, 12.0), kl, 2)
				c.draw_rect(Rect2(p.x - 1.5, p.y - 12.0, 3.0, 12.0), HELDER)
				c.draw_rect(Rect2(p.x - 7.0, p.y - 8.0, 14.0, 2.5), HELDER)
			_:                                  # balls
				_rond(c, p + Vector2(0.0, -7.0), 7.0, kl)
				_rond(c, p + Vector2(-2.0, -9.0), 2.6, kl.lightened(0.5))
	var n := 6
	for i in n:
		var kl: Color = [Color("#8FCFC0"), Color("#F3A9BE"), Color("#A9C8EE"), Color("#F5C77E")][nr % 4] if i % 2 == 0 else HELDER
		var x := r.position.x - 4.0 + (b + 8.0) * i / n
		c.draw_rect(Rect2(x, r.position.y - 9.0, (b + 8.0) / n, 10.0), kl)
		_rond(c, Vector2(x + (b + 8.0) / n * 0.5, r.position.y + 1.0), (b + 8.0) / n * 0.5, kl)

## The hotel's own front door, on the grass, with a bell over it.
static func _voordeur(c: CanvasItem, vak: Rect2, grond: float) -> void:
	var x := vak.get_center().x
	var h := minf(50.0, grond - vak.position.y - 6.0)
	_blok(c, Rect2(x - 19.0, grond - h - 4.0, 38.0, h + 4.0), HELDER, 16)
	_blok(c, Rect2(x - 15.0, grond - h, 30.0, h), Color("#C98A5E"), 13)
	c.draw_rect(Rect2(x - 15.0, grond - h * 0.5, 30.0, h * 0.5), Color("#C98A5E"))
	_blok(c, Rect2(x - 10.0, grond - h + 6.0, 20.0, h * 0.36), GLAS_AAN, 8)
	c.draw_rect(Rect2(x - 1.0, grond - h + 6.0, 2.0, h * 0.36), Color("#C98A5E"))
	_rond(c, Vector2(x + 9.0, grond - h * 0.38), 2.5, UiThema.GOUD)
	if vak.size.x > 74.0:
		for kant in [-1.0, 1.0]:
			_plant(c, Vector2(x + kant * 32.0, grond), 0.62)

## The earth with the cellars in it: darker the deeper, stones, and in the
## places no room stands what lies there: a bone, a treasure, a shell of stone.
static func _aarde(c: CanvasItem, m: Dictionary) -> void:
	var b := float(m["breed"])
	var grond := float(m["grond"])
	var onder := float(m["hoog"])
	if onder - grond < 1.0:
		return
	verloop(c, Rect2(0.0, grond, b, onder - grond), AARDE, AARDE_D)
	for i in 26:
		var p := Vector2(b * _toeval(i, 1), lerpf(grond + 14.0, onder - 4.0, _toeval(i, 4)))
		var maat := 3.0 + 5.0 * _toeval(i, 9)
		_blok(c, Rect2(p, Vector2(maat * 1.5, maat)), Color(STEEN.lerp(AARDE_D, _toeval(i, 6)), 0.55), 3)
	var schat := 0
	for r in m["rijen"]:
		if int(r["e"]) >= 0:
			continue
		for vak: Rect2 in r["leeg"]:
			match schat % 5:
				0: _bot(c, vak.get_center())
				1: _kist(c, vak.get_center())
				2: _schelp(c, vak.get_center())
				3: _mol(c, vak.get_center())
				4: _steentjes(c, vak.get_center())
			schat += 1

static func _bot(c: CanvasItem, p: Vector2) -> void:
	var ri := Vector2(0.94, -0.34)
	var dw := ri.orthogonal()
	_lijn(c, p - ri * 15.0, p + ri * 15.0, BOT, 7.0)
	for kant in [-1.0, 1.0]:
		for dk in [-1.0, 1.0]:
			_rond(c, p + ri * 17.0 * kant + dw * 4.5 * dk, 5.2, BOT)
	for i in 3:
		_lijn(c, p + Vector2(-24.0 + 20.0 * i, 17.0), p + Vector2(-18.0 + 20.0 * i, 20.0), Color(BOT, 0.4), 2.0)

static func _kist(c: CanvasItem, p: Vector2) -> void:
	_blok(c, Rect2(p.x - 18.0, p.y - 14.0, 36.0, 16.0), ArtDecor.HOUT_D, 7)
	_blok(c, Rect2(p.x - 18.0, p.y - 3.0, 36.0, 17.0), ArtDecor.HOUT, 3)
	for i in 4:
		_rond(c, Vector2(p.x - 11.0 + 7.5 * i, p.y - 4.0 - (i % 2) * 2.0), 4.0, UiThema.GOUD)
	for x in [-13.0, 10.0]:
		c.draw_rect(Rect2(p.x + x, p.y - 1.0, 3.0, 15.0), UiThema.GOUD.darkened(0.1))
	_blok(c, Rect2(p.x - 3.5, p.y + 1.0, 7.0, 7.0), UiThema.GOUD, 2)

static func _schelp(c: CanvasItem, p: Vector2) -> void:
	_rond(c, p, 15.0, STEEN.lightened(0.25))
	var vorig := p
	for i in 34:
		var f := i / 33.0
		var q := p + Vector2(cos(f * TAU * 2.4), sin(f * TAU * 2.4)) * 13.0 * f
		_lijn(c, vorig, q, AARDE_D, 2.0)
		vorig = q

## A mole in his hole, looking up.
static func _mol(c: CanvasItem, p: Vector2) -> void:
	_rond(c, p, 19.0, AARDE_D.darkened(0.22))
	var vacht := Color("#6D5B66")
	_blok(c, Rect2(p.x - 12.0, p.y - 9.0, 24.0, 27.0), vacht, 12)
	_vorm(c, [p + Vector2(-5.0, 0.0), p + Vector2(5.0, 0.0), p + Vector2(0.0, 7.0)], Color("#F1B6C0"))
	for kant in [-1.0, 1.0]:
		_rond(c, p + Vector2(kant * 5.0, -3.0), 1.6, Color.WHITE)
		_blok(c, Rect2(p.x + kant * 13.0 - 5.0, p.y + 8.0, 10.0, 7.0), Color("#F1B6C0"), 3)

## Gems between the stones.
static func _steentjes(c: CanvasItem, p: Vector2) -> void:
	for d in [[-14.0, 5.0, 9.0, Color("#7CC4F2")], [3.0, -6.0, 11.0, Color("#F27BA0")], [16.0, 8.0, 8.0, Color("#8EDB8A")]]:
		var q := p + Vector2(d[0], d[1])
		var r: float = d[2]
		var kl: Color = d[3]
		_vorm(c, [q + Vector2(-r, -r * 0.35), q + Vector2(-r * 0.5, -r), q + Vector2(r * 0.5, -r), q + Vector2(r, -r * 0.35), q + Vector2(0.0, r)], kl)
		_vorm(c, [q + Vector2(-r, -r * 0.35), q + Vector2(-r * 0.5, -r), q + Vector2(-r * 0.2, -r * 0.35), q + Vector2(0.0, r)], kl.lightened(0.35))

# ------------------------------------------------------------ wat beweegt

static func leven(c: CanvasItem, m: Dictionary, t: float) -> void:
	var toren := _toren(m)
	var b := float(m["breed"])
	var x := float(m["toren"])
	for i in toren.size():
		var r: Dictionary = toren[i]
		var w := _waas(m, i, r)
		var vlak := Rect2(x, float(r["top"]), b - x, float(r["vloer"]) - float(r["top"]))
		if i == 0:
			_vlag(c, mast(m, r), t, w)
		match str((r["kamers"] as Dictionary).keys()[0]) if not (r["kamers"] as Dictionary).is_empty() else "":
			"raketbasis":
				_nacht(c, vlak, t, w)
			"berghut":
				for k in 16:
					var val := fposmod(_toeval(k, 3) + t * (0.07 + 0.05 * _toeval(k, 8)), 1.0)
					var p := Vector2(vlak.position.x + 6.0 + (vlak.size.x - 12.0) * _toeval(k, 1)
						+ 4.0 * sin(t * 1.3 + k), vlak.position.y + vlak.size.y * val)
					var zij := 2.0 + 1.5 * _toeval(k, 5)
					c.draw_rect(Rect2(p, Vector2(zij, zij)), Color(1.0, 1.0, 1.0, 0.95 if w.a <= 0.0 else 0.6))
			"klokzolder":
				for k in 2:
					_duif(c, Vector2(vlak.position.x + 96.0 + 34.0 * k + 5.0 * sin(t * 0.7 + k),
						vlak.position.y + 22.0 + 17.0 * k + 3.0 * sin(t * 1.1 + 2.0 * k)), t + k, w)
				_wolk(c, Vector2(vlak.end.x - 34.0 + 6.0 * sin(t * 0.21), vlak.end.y - 16.0), 0.8)
			"glijbaan":
				_zon(c, Vector2(vlak.end.x - 27.0, vlak.position.y + 4.0), t)
				_wolk(c, Vector2(vlak.end.x - 33.0 + 7.0 * sin(t * 0.17), vlak.position.y + 26.0), 0.9)
				if vlak.size.x > 300.0:
					_wolk(c, Vector2(vlak.position.x + 215.0 + 9.0 * sin(t * 0.13 + 1.0), vlak.end.y - 24.0), 1.15)
				if w.a <= 0.0:
					_glijder(c, vlak, t)
	var dak := _rij(m, int(m["dak"]))
	if not dak.is_empty() and (dak["kamers"] as Dictionary).has("kermis"):
		_rad(c, dak["kamers"]["kermis"], t,
			NOOIT if not bool(dak["dicht"]["kermis"]) else LUCHT_DAK.lerp(Color.WHITE, 0.25))

## Stars, a moon, and on a wide sheet a planet: the night at the top is there for
## everyone, also while the rocket is still a silhouette.
static func _nacht(c: CanvasItem, vlak: Rect2, t: float, w: Color) -> void:
	var pl := raket_plek(vlak)
	var vrij: float = (pl["voet"] as Vector2).x + float(pl["breed"]) * 0.5 + 34.0
	for i in 34:
		var p := Vector2((vlak.end.x - 6.0) * _toeval(i, 1), 5.0 + (vlak.end.y - 26.0) * _toeval(i, 2))
		if p.x < vlak.position.x + 6.0 and p.y > vlak.position.y + 10.0:
			continue
		if p.x > vlak.position.x and p.x < vrij and p.y > vlak.position.y + 12.0:
			continue
		var a := 0.55 + 0.45 * sin(t * (1.2 + _toeval(i, 3)) + i)
		var zij := 1.6 + 1.8 * _toeval(i, 7)
		c.draw_rect(Rect2(p - Vector2(zij, zij) * 0.5, Vector2(zij, zij)), Color(1.0, 0.96, 0.8, a))
		if i % 7 == 0:                          # a big one: a cross of light
			_lijn(c, p - Vector2(5.0, 0.0), p + Vector2(5.0, 0.0), Color(1.0, 0.96, 0.8, a * 0.8), 1.3)
			_lijn(c, p - Vector2(0.0, 5.0), p + Vector2(0.0, 5.0), Color(1.0, 0.96, 0.8, a * 0.8), 1.3)
	var maan := Vector2(vlak.end.x - 24.0, vlak.position.y + 24.0)
	_rond(c, maan, 19.0, Color(1.0, 0.95, 0.75, 0.12))
	_rond(c, maan, 14.0, Color("#FFF1C4"))
	for k in [[-4.0, -3.0, 3.2], [4.0, 3.0, 2.4], [-2.0, 6.0, 1.8]]:
		_rond(c, maan + Vector2(k[0], k[1]), k[2], Color("#EBD79F"))
	if vlak.size.x > 300.0:
		var p := Vector2(vlak.position.x + vlak.size.x * 0.6, vlak.position.y + 46.0)
		_rond(c, p, 13.0, Color("#E6A5C0"))
		_rond(c, p + Vector2(-3.5, -4.0), 5.0, Color("#F1BDD2"))
		_lijn(c, p + Vector2(-22.0, 6.0), p + Vector2(22.0, -6.0), Color("#FFE3A8"), 3.0)
	if w.a <= 0.0:                               # the lamps of the launch tower run up
		var tx := (pl["voet"] as Vector2).x + float(pl["breed"]) * 0.5 + 22.5
		for k in 4:
			var aan := int(t * 2.5) % 4 == k
			_rond(c, Vector2(tx, (pl["voet"] as Vector2).y - float(pl["hoog"]) * (0.16 + 0.22 * k)), 2.6,
				UiThema.GOUD if aan else Color("#B8584E"))

static func _vlag(c: CanvasItem, p: Vector2, t: float, w: Color) -> void:
	var boven := PackedVector2Array()
	var onder := PackedVector2Array()
	for i in 6:
		var g := 1.6 * sin(t * 4.0 - i * 0.9) * i / 5.0
		boven.append(p + Vector2(4.4 * i, g + 0.6 * i))
		onder.append(p + Vector2(4.4 * i, 13.0 + g - 0.6 * i))
	onder.reverse()
	boven.append_array(onder)
	c.draw_colored_polygon(boven, _k(UiThema.PERZIK_D, w))
	_rond(c, p, 2.6, _k(UiThema.GOUD, w))

static func _wolk(c: CanvasItem, p: Vector2, maat: float) -> void:
	var kl := Color(1.0, 1.0, 1.0, 0.92)
	_blok(c, Rect2(p.x - 24.0 * maat, p.y - 4.0 * maat, 48.0 * maat, 12.0 * maat), kl, 6)
	_blok(c, Rect2(p.x - 13.0 * maat, p.y - 13.0 * maat, 20.0 * maat, 16.0 * maat), kl, 7)
	_blok(c, Rect2(p.x + 1.0 * maat, p.y - 9.0 * maat, 15.0 * maat, 12.0 * maat), kl, 6)

static func _zon(c: CanvasItem, p: Vector2, t: float) -> void:
	for i in 8:
		var ri := Vector2.from_angle(TAU * i / 8.0 + t * 0.12)
		_lijn(c, p + ri * 16.0, p + ri * 21.0, UiThema.GOUD, 3.0)
	_rond(c, p, 12.5, UiThema.ZON)
	_rond(c, p, 9.5, Color("#FFE9AE"))

static func _duif(c: CanvasItem, p: Vector2, t: float, w: Color) -> void:
	var kl := _k(Color("#FFFFFF"), w)
	var op := 5.0 * sin(t * 7.0)
	_blok(c, Rect2(p.x - 6.0, p.y - 2.5, 12.0, 6.0), kl, 3)
	_rond(c, p + Vector2(-7.0, -2.5), 3.0, kl)
	_vorm(c, [p + Vector2(-3.0, -1.0), p + Vector2(4.0, -1.0), p + Vector2(3.0, -4.0 - op)], _k(Color("#CBD6E6"), w))
	_vorm(c, [p + Vector2(-9.5, -3.0), p + Vector2(-9.5, -1.0), p + Vector2(-12.5, -1.5)], _k(UiThema.PERZIK_D, w))

## Somebody comes down the slide: a small rabbit on a yellow ring, every few seconds.
static func _glijder(c: CanvasItem, vlak: Rect2, t: float) -> void:
	var f := fposmod(t, 6.0) / 2.6
	if f >= 1.0:
		return
	var pad := glij_pad(vlak)
	var k := f * f * float(pad.size() - 1)
	var i := mini(int(k), pad.size() - 2)
	var p := pad[i].lerp(pad[i + 1], k - i) + Vector2(0.0, -8.0)
	_rond(c, p + Vector2(0.0, 5.0), 7.0, UiThema.GOUD)
	for kant in [-1.0, 1.0]:
		_blok(c, Rect2(p.x + kant * 3.0 - 1.5, p.y - 12.0, 3.0, 9.0), Color("#EFE6DC"), 1)
	_rond(c, p, 5.5, Color("#FBF6EF"))
	for kant in [-1.0, 1.0]:
		_rond(c, p + Vector2(kant * 2.0, -0.5), 0.9, UiThema.INKT)

## The Ferris wheel over the fair's cell: its upper half looks over it.
static func _rad(c: CanvasItem, cel: Rect2, t: float, w: Color) -> void:
	var p := Vector2(cel.get_center().x, cel.position.y - 5.0)
	var r := minf(29.0, cel.size.x * 0.4)
	_ring(c, p, r, _k(UiThema.PERZIK_D, w), 3.0)
	_ring(c, p, r * 0.72, _k(UiThema.PERZIK, w), 1.5)
	for i in 8:
		var ri := Vector2.from_angle(TAU * i / 8.0 + t * 0.22)
		_lijn(c, p, p + ri * r, _k(HELDER.darkened(0.08), w), 1.8)
	for i in 8:
		var ri := Vector2.from_angle(TAU * i / 8.0 + t * 0.22)
		var g := p + ri * r
		_blok(c, Rect2(g.x - 5.0, g.y - 1.0, 10.0, 8.0),
			_k([Color("#F27BA0"), UiThema.GOUD, Color("#7CC4F2"), Color("#8EDB8A")][i % 4], w), 3)
	_rond(c, p, 4.0, _k(UiThema.GOUD, w))
