class_name MozaiekBeest
extends RefCounted
## What the tiles of Het mozaïek turn out to be: an animal in small square stones,
## painted afresh for ANY rectangle and any moment `t` (seconds), so it is as large
## as the wall the child made and it moves.  Pure: a colour per little stone, no
## node, no state.
##
## Each animal is drawn with `_o` (an ellipse) in units of its own, its middle on
## (0, 0), x right, y down; `_midden` fits those units into the wall.

var w := 0
var h := 0
var k := PackedColorArray()
## Where its water comes out, in stones from the top left.
var mond := Vector2.ZERO

var _s := 1.0
var _m := Vector2.ZERO
var _t := 0.0

const ZEE := [Color("#BDEFEF"), Color("#92E0E4"), Color("#67CDD9"), Color("#45B6CC"), Color("#2F9DBB")]
const ZAND := [Color("#F6DFA6"), Color("#EED08C")]
const WIT := Color("#FFFDF6")
const ZWART := Color("#3B3340")
const BLOS := Color("#FF9FA8")

static func maak(soort: String, breed: int, hoog: int, t := 0.0, spuit := false) -> MozaiekBeest:
	var b := MozaiekBeest.new()
	b.w = breed
	b.h = hoog
	b.k.resize(breed * hoog)
	b._t = t
	b._zee(soort == "eend")
	match soort:
		"walvis": b._walvis(spuit)
		"eend": b._eend(spuit)
		"krab": b._krab(spuit)
		"inktvis": b._inktvis(spuit)
		"kwal": b._kwal(spuit)
		"zeepaard": b._zeepaard(spuit)
		_: b._vis(spuit)
	return b

func kleur(x: int, y: int) -> Color:
	return k[y * w + x]

## Pixels of one stone in `plaat()`: enough to stay a square when it is enlarged.
const PX := 6
static var _korrels := {}

## The whole animal as one texture, no two stones quite the same shade.
func plaat() -> ImageTexture:
	var maat := Vector2i(w, h)
	if not _korrels.has(maat):
		var nieuw := PackedFloat32Array()
		for y in h:
			for x in w:
				nieuw.append(0.90 + 0.17 * KamerBadhuis.ruis(x, y))
		_korrels[maat] = nieuw
	var korrel: PackedFloat32Array = _korrels[maat]
	var b := PackedByteArray()
	b.resize(w * h * 3)
	for i in k.size():
		var c: Color = k[i] * korrel[i]
		b[i * 3] = mini(255, c.r8)
		b[i * 3 + 1] = mini(255, c.g8)
		b[i * 3 + 2] = mini(255, c.b8)
	var img := Image.create_from_data(w, h, false, Image.FORMAT_RGB8, b)
	img.resize(w * PX, h * PX, Image.INTERPOLATE_NEAREST)
	return ImageTexture.create_from_image(img)

# ------------------------------------------------------------------- het water

func _zee(licht: bool) -> void:
	for y in h:
		var f := float(y) / float(maxi(1, h - 1))
		for x in w:
			var golf := sin(float(x) * 0.7 + _t * 2.0) * 0.6
			var i := clampi(int(f * 4.4 + 0.3 + golf * 0.35), 0, 4)
			var kl: Color = ZEE[i]
			if licht:
				kl = Color("#FFF1CF") if y < h * 0.55 else ZEE[clampi(i, 1, 4)]
				if y < h * 0.55 and (x * 3 + y * 5) % 11 == 0:
					kl = Color("#FFE3A6")
			elif float(y) < 1.2 + golf:
				kl = WIT
			k[y * w + x] = kl
	if licht:
		return
	# the floor of the sea, and weed that sways
	for x in w:
		for y in range(h - 2 - (1 if sin(float(x) * 0.9) > 0.55 else 0), h):
			if y >= 0:
				k[y * w + x] = ZAND[(x + y) % 2]
	for q in [[0.06, 0.30], [0.94, 0.36]]:
		var lang := int(float(h) * float(q[1]))
		for j in lang:
			var x := int(float(w) * float(q[0]) + sin(float(j) * 0.7 + _t * 2.2) * 1.1)
			_stip(x, h - 2 - j, Color("#4FAE72") if j % 3 else Color("#7CCB86"))

func _stip(x: int, y: int, kl: Color) -> void:
	if x >= 0 and y >= 0 and x < w and y < h:
		k[y * w + x] = kl

## Fit an animal of `br` × `ho` units into the wall, its middle a little lower or
## higher (`dy`, part of the wall).
func _midden(br: float, ho: float, dy := 0.0) -> void:
	_s = minf(float(w) / br, float(h) * 0.86 / ho)
	_m = Vector2(float(w) * 0.5, float(h) * (0.48 + dy))
	# a wall higher than the animal: it swims a little up, company under it
	var over := float(h) - ho * _s
	if over > 9.0 and k[(h / 2) * w] != Color("#FFF1CF"):
		_m.y -= over * 0.16
		var y := _m.y + ho * _s * 0.5 + 1.5
		_visje(y + 1.0, 1.0, 0.0, Color("#FFD23F"))
		if float(h) - y > 8.0:
			_visje(y + 5.5, -1.0, 2.6, Color("#FF8A6B"))

## A small fish of eight stones that swims from side to side.
func _visje(y: float, op: float, fase: float, kl: Color) -> void:
	var x := float(w) * 0.5 + sin(_t * 0.9 + fase + 0.8) * float(w) * 0.26
	var kant := op * (1.0 if cos(_t * 0.9 + fase + 0.8) >= 0.0 else -1.0) * op
	var px := int(x)
	var py := int(y)
	for q in [[0, 0], [1, 0], [2, 0], [0, 1], [1, 1], [2, 1], [-1, 0], [-1, 1], [-2, -1], [-2, 2], [1, -1]]:
		_stip(px + int(q[0] * kant), py + int(q[1]), kl)
	_stip(px + int(2 * kant), py, ZWART)

## An ellipse in the animal's own units; `op` = only on stones of these colours.
func _o(x: float, y: float, rx: float, ry: float, kl: Color, op: Array = [], ymax := INF) -> void:
	var c := _m + Vector2(x, y) * _s
	# a touch fuller than the sum says: a small round is then a block, not a cross
	var r := Vector2(maxf(0.52, rx * _s + 0.12), maxf(0.52, ry * _s + 0.12))
	for py in range(maxi(0, int(c.y - r.y) - 1), mini(h, int(c.y + r.y) + 2)):
		for px in range(maxi(0, int(c.x - r.x) - 1), mini(w, int(c.x + r.x) + 2)):
			var d := (Vector2(px + 0.5, py + 0.5) - c)
			if d.y > ymax * _s - y * _s:
				continue
			if pow(d.x / r.x, 2.0) + pow(d.y / r.y, 2.0) > 1.0:
				continue
			if not op.is_empty() and not op.has(k[py * w + px]):
				continue
			k[py * w + px] = kl

func _oog(x: float, y: float, r: float, knipoog := false) -> void:
	# whole stones, or a small eye turns into a cross: a white block with its
	# corners off, the pupil toward where it looks, a glint in a large one
	var n := maxi(3, roundi(2.0 * r * _s))
	var hoek := (_m + Vector2(x, y) * _s - Vector2(n, n) * 0.5).round()
	if knipoog and fmod(_t, 1.6) > 0.7 and fmod(_t, 1.6) < 1.05:
		# a wink: one bow of stones, its ends down
		for i in n:
			_stip(int(hoek.x) + i, int(hoek.y) + int(n / 2.0) - (0 if i == 0 or i == n - 1 else 1), ZWART)
		return
	for j in n:
		for i in n:
			var rand: bool = (i == 0 or i == n - 1) and (j == 0 or j == n - 1)
			if n < 4 or not rand:
				_stip(int(hoek.x) + i, int(hoek.y) + j, WIT)
	var m := maxi(1, roundi(float(n) * 0.5))
	var px := int(hoek.x) + n - m - (1 if n >= 4 else 0)
	var py := int(hoek.y) + int(ceil(float(n - m) * 0.5))
	for j in m:
		for i in m:
			_stip(px + i, py + j, ZWART)
	if m >= 3:
		_stip(px, py, WIT)

func _bellen(x: float, y: float) -> void:
	for i in 3:
		var f := fposmod(_t * 0.7 + float(i) * 0.33, 1.0)
		_o(x + sin(f * 6.0 + i) * 0.8, y - f * 7.0, 0.5 + 0.3 * f, 0.5 + 0.3 * f, WIT)

# ------------------------------------------------------------------- de dieren

func _vis(spuit: bool) -> void:
	_midden(23.0, 16.0)
	_m.y += sin(_t * 3.0) * 0.6
	var kl := Color("#FF8A4C")
	var d := Color("#EE6B3B")
	var zwaai := sin(_t * 9.0) * 1.5
	for j in 5:
		_o(-6.6 - j * 0.95, zwaai * j * 0.16, 1.1, 1.0 + j * 0.95, d)
	_o(0.0, -5.4, 4.0, 2.0, d)
	_o(-0.5, 5.2, 2.6, 1.8, d)
	_o(1.0, 0.0, 8.0, 5.7, kl)
	_o(-2.8, 0.0, 1.25, 6.0, WIT, [kl])
	_o(3.0, 0.0, 1.1, 6.0, WIT, [kl])
	_o(-0.2, 1.6, 2.0, 1.2, d)
	_oog(6.2, -1.6, 1.7, true)
	_o(5.6, 1.6, 1.0, 0.7, BLOS)
	_o(9.0, 1.0, 1.1 if spuit else 0.7, 1.1 if spuit else 0.5, ZWART if spuit else d)
	_bellen(10.0, -2.0)
	mond = _m + Vector2(9.4, 0.8) * _s

func _walvis(spuit: bool) -> void:
	_midden(27.0, 20.0, 0.06)
	_m.y += sin(_t * 2.2) * 0.7
	var kl := Color("#4F6CB8")
	var d := Color("#3D569C")
	var zwaai := sin(_t * 5.0) * 1.2
	_o(-8.6, -0.6 + zwaai * 0.3, 3.2, 2.0, d)
	_o(-11.4, -3.0 + zwaai, 2.3, 1.5, d)
	_o(-12.2, 0.0 + zwaai, 1.6, 1.4, d)
	_o(1.0, 0.8, 9.6, 6.0, kl)
	_o(2.6, 5.0, 8.4, 3.6, Color("#E6F1FA"), [kl])
	_o(-0.5, 3.6, 2.4, 1.5, d)
	_oog(6.6, -0.6, 1.35, true)
	_o(5.4, 1.9, 1.0, 0.7, BLOS, [kl, Color("#E6F1FA")])
	# the fountain
	var hoog := (5.6 if spuit else 2.6) + sin(_t * 7.0) * 0.5
	for j in 6:
		var f := float(j) / 5.0
		_o(1.5 - f * f * 3.4, -5.4 - hoog * sin(f * 2.3), 0.7, 0.8, WIT)
		_o(1.5 + f * f * 3.4, -5.4 - hoog * sin(f * 2.3), 0.7, 0.8, WIT)
	mond = _m + Vector2(1.5, -6.6) * _s

func _eend(spuit: bool) -> void:
	_midden(20.0, 18.0, -0.02)
	_m.y += sin(_t * 3.4) * 0.7
	var kl := Color("#FFC928")
	var d := Color("#F2A91E")
	_o(-8.0, 0.6, 2.2, 1.7, kl)
	_o(-1.0, 3.6, 7.8, 4.8, kl)
	_o(3.6, -3.6, 4.4, 4.2, kl)
	_o(-2.4, 2.9, 3.4, 2.1 + 0.5 * sin(_t * 8.0), d)
	var open := 0.9 if spuit or fmod(_t, 0.9) > 0.6 else 0.0
	_o(8.4, -3.2 - open * 0.6, 2.2, 0.75, Color("#F58A3C"))
	_o(8.2, -2.2 + open * 0.6, 1.9, 0.7, Color("#E2702B"))
	_oog(4.9, -4.8, 1.35, true)
	_o(4.4, -2.2, 0.9, 0.6, BLOS)
	# it swims: the waves run in front of it
	var lijn := _m.y + 5.0 * _s
	for x in w:
		var g := lijn + sin(float(x) * 0.8 + _t * 4.0) * 0.9
		for y in range(maxi(0, int(g)), h):
			k[y * w + x] = WIT if float(y) < g + 1.0 else ZEE[clampi(1 + int((float(y) - g) / 3.0), 1, 4)]
	mond = _m + Vector2(9.6, -2.8) * _s

func _krab(spuit: bool) -> void:
	_midden(27.0, 18.0, 0.10)
	var kl := Color("#F0604D")
	var d := Color("#D14A3E")
	var stap := sin(_t * 8.0)
	for z in [-1.0, 1.0]:
		for j in 3:
			var x: float = z * (5.4 + j * 1.9)
			_o(x, 4.6 + j * 0.3, 1.0, 0.9, d)
			_o(x + z * 1.2, 6.3 + 0.5 * stap * (1.0 if j % 2 == 0 else -1.0), 0.8, 1.2, d)
		var op: float = -1.0 + 1.2 * sin(_t * 6.0 + z)
		_o(z * 8.4, 0.2 + op * 0.3, 1.2, 1.6, d)
		_o(z * 10.0, -3.2 + op, 2.9, 2.7, kl)
		_o(z * 9.6, -5.6 + op, 0.9, 1.7, ZEE[1])
		_o(z * 2.6, -4.2, 0.6, 2.2, d)
		_oog(z * 2.6, -6.0, 1.6, z > 0.0)
	_o(0.0, 1.8, 7.6, 4.9, kl)
	_o(-3.6, 1.6, 1.1, 0.8, BLOS)
	_o(3.6, 1.6, 1.1, 0.8, BLOS)
	_o(0.0, 2.6, 1.9 if not spuit else 1.2, 0.6 if not spuit else 1.2, ZWART)
	_o(0.0, 2.0, 1.4, 0.5, kl if not spuit else ZWART)
	mond = _m + Vector2(0.0, 2.4) * _s

func _inktvis(spuit: bool) -> void:
	_midden(20.0, 22.0)
	_m.y += sin(_t * 2.6) * 0.7
	var kl := Color("#C77BD8")
	var d := Color("#A75FC0")
	for j in 6:
		var z := float(j) - 2.5
		for s in 11:
			var f := float(s)
			var x := z * 1.25 + z * 0.27 * f + sin(f * 0.65 + _t * 4.0 + z) * 0.09 * f
			var y := 0.4 + f * 1.02 - (0.0 if f < 8.0 else (f - 8.0) * 1.4)
			_o(x, y, 1.15 - f * 0.055, 1.1 - f * 0.04, d if j % 2 == 0 else kl)
			if s in [4, 7] and _s > 0.8:
				_o(x, y, 0.4, 0.4, Color("#F3C9F0"))
	_o(0.0, -4.6, 6.4, 6.4, kl)
	_o(-2.6, -8.0, 1.8, 1.3, Color("#E0A6EC"))
	_oog(-2.7, -3.8, 1.8)
	_oog(2.7, -3.8, 1.8, true)
	_o(-4.4, -1.4, 1.0, 0.7, BLOS)
	_o(4.4, -1.4, 1.0, 0.7, BLOS)
	_o(0.0, -0.8, 1.0 if spuit else 1.6, 1.0 if spuit else 0.5, ZWART)
	mond = _m + Vector2(0.0, -0.8) * _s

func _kwal(spuit: bool) -> void:
	_midden(15.0, 24.0)
	var duw := sin(_t * 3.4)
	_m.y += duw * 0.8
	var kl := Color("#FF9EBB")
	var d := Color("#F07BA2")
	for j in 5:
		var x0 := (float(j) - 2.0) * 2.3
		for s in 13:
			var f := float(s)
			_o(x0 + sin(f * 0.75 + _t * 4.0 + j) * (0.3 + f * 0.09), -1.6 + f * 0.95, 0.72, 0.8, d if j % 2 == 0 else Color("#FFD0DE"))
	_o(0.0, -4.0, 6.6 + duw * 0.3, 7.0, kl, [], -1.2)
	for j in 5:
		_o((float(j) - 2.0) * 2.6, -1.4, 1.4, 1.1, Color("#FFC4D6"))
	_o(-2.8, -8.2, 1.6, 1.2, Color("#FFD9E5"))
	_oog(-2.4, -5.2, 1.5)
	_oog(2.4, -5.2, 1.5, true)
	_o(0.0, -3.0, 0.9 if spuit else 1.3, 0.9 if spuit else 0.5, ZWART)
	mond = _m + Vector2(0.0, -3.0) * _s

func _zeepaard(spuit: bool) -> void:
	_midden(14.0, 23.0)
	_m.x -= 0.8 * _s
	_m.y += sin(_t * 2.8) * 0.9
	var kl := Color("#FFB53C")
	var d := Color("#EE8F2C")
	var fl := sin(_t * 12.0) * 0.5
	_o(-4.2, 0.0, 1.9 + fl, 2.4, Color("#F7715F"))
	for q in [[-1.8, -10.2], [-3.2, -8.4], [-3.5, -6.2], [-3.4, -4.0]]:
		_o(q[0], q[1], 1.2, 1.2, Color("#F7715F"))
	for q in [[0.3, 5.2, 2.5], [0.2, 7.0, 2.0], [0.8, 8.7, 1.6], [2.2, 9.7, 1.35], [3.9, 9.3, 1.2], [4.6, 7.9, 1.05], [3.6, 7.2, 0.9]]:
		_o(q[0], q[1], q[2], q[2], d)
	_o(-0.6, -4.6, 2.6, 3.0, kl)
	_o(-0.2, 0.8, 3.5, 5.0, kl)
	for j in 4:
		_o(1.6, -2.0 + j * 2.0, 1.7, 0.6, Color("#FFE08C"), [kl])
	_o(0.4, -7.6, 3.1, 2.8, kl)
	_o(4.2, -6.8, 2.5, 1.0, kl)
	_o(6.4, -6.8, 0.9, 1.4, d)
	_oog(1.2, -8.2, 1.35, true)
	_o(1.8, -6.0, 0.8, 0.55, BLOS)
	mond = _m + Vector2(7.2, -6.8) * _s
	if spuit:
		_o(7.0, -6.8, 0.6, 0.8, ZWART)
