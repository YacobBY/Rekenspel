class_name IjswandBord
extends BordVlak
## De ijswand — the tall picture: a spire of ice seen from right in front of it, the
## animal roped up under the row of holds that is his to choose from.
##
## The window travels with him (`film.cam`, in rows).  What lies under his row is
## drawn as large as it is; what is still to come is squeezed together towards the
## top, the way a wall looks when you stand at its foot and look up — so the summit
## with its flag is ALWAYS in the picture, far away at first and nearer with every
## number that holds.  The rows to come are under snow: only the row in reach shows
## numbers, so nothing else asks to be tapped.
##
## Nothing here knows which number is right.  A hold that was climbed is lit and
## keeps its number; `spel.gd` moves the animal, the window and the rest of the film
## through `film`:
##   cam       the row at eye height (0 … 5; it slides between two)
##   x, h      the animal: columns from the middle (−1 … 1), row he stands on (−1 =
##             the snow at the foot, 5 = the summit)
##   pose, spiegel, hoek, til   how he is drawn (til = lifted, in his own heights)
##   licht     so many rows are lit
##   barst     [column, 0 … 1]: a hold breaking off, and freezing on again
##   gloed     [row, 0 … 1]: the flash of a lit hold
##   vlag      0 … 1 his own flag at the top unfolds
##   zoom      0 … 1 the window steps back until the whole wall is in it
##   poef, zak 0 … 1 the snow flies where he lands, and how deep he sank in it
##   slaapt    the nap after too much guessing
## The last hold hangs alone in the middle and has no number: `som` ("9 × 8") is on it
## while it is asked, and `mis` = what was written wrong, while it breaks off.

const RIJEN := 5
const TOP := 5.0
const LEEG := Vector2(1.3, 1.08)      ## the hold without a number, larger than the others

const LUCHT_H := [Color("#8CC4EC"), Color("#3E7FC1")]      ## the top of the sky, low and high on the wall
const LUCHT_L := [Color("#EAF6FD"), Color("#A9D6F2")]
const VER := Color("#A9C6DD")
const VER_D := Color("#93B4CF")
const IJS_VOET := Color("#7FBCE0")
const IJS_TOP := Color("#C4E6F7")
const IJS_L := Color("#DDF2FB")
const IJS_D := Color("#5FA3CF")
const SNEEUW := Color("#FFFFFF")
const SNEEUW_D := Color("#DCEBF6")
const INKT := Color("#23405C")
const BLOK := Color("#F1FAFF")
const BLOK_ONDER := Color("#C5E4F5")
const BLOK_ZIJ := Color("#8FC4E4")
const BLOK_RAND := Color("#4C8DBB")
const LICHT := Color("#FFD95F")
const LICHT_ONDER := Color("#FFBE3D")
const LICHT_TOP := Color("#FFF3B8")
const LICHT_ZIJ := Color("#DE9428")
const LICHT_RAND := Color("#B8721B")
const INKT_LICHT := Color("#5B3508")
const TOUW := Color("#E4574B")
const HOUT := Color("#B98556")
const HOUT_D := Color("#8E6340")
const VLAG := Color("#E4574B")

## A tap on an icicle (free play: `spel.gd` counts it).
signal ijspegel(i: int)

var _t := 0.0                    ## seconds, standing still without `World.levendig()`
var _beeld := -1
var _facetten: Array = []
var _ting: Dictionary = {}       ## icicle -> `_t` of its last tap

func _process(delta: float) -> void:
	if not is_visible_in_tree() or not World.levendig():
		return
	_t += delta
	var nu := int(_t * 14.0)
	if nu != _beeld:
		_beeld = nu
		queue_redraw()

func letter() -> Font:
	return UiThema.laad_font(true)

func film() -> Dictionary:
	return p.get("film", {})

func _f(naam: String, anders := 0.0) -> float:
	return float(film().get(naam, anders))

# ------------------------------------------------------------------ de maten

## Everything the picture measures itself by, from its size alone.
func maten(v: Rect2) -> Dictionary:
	var w := v.size.x
	var h := v.size.y
	var hh := clampf(h * 0.135, 34.0, 66.0)              # a hold, high
	var rij := h * 0.36                                   # from row to row
	var gat := clampf(w * 0.025, 8.0, 22.0)
	var hw := clampf((minf(w, h * 1.5) - 4.0 * gat - 0.32 * hh) / 3.0, 56.0, 2.05 * hh + 8.0)
	return {"hh": hh, "hw": hw, "gat": gat, "rij": rij, "oog": h * 0.435,
		"dier": clampf(rij - hh - 9.0, 34.0, 136.0),
		"half": minf(w * 0.5 + 12.0, maxf(h * 0.62, hw * 1.5 + gat * 2.0 + 22.0))}

const WIMPEL := 62.0             ## the pennant on the summit, at full size

## How strongly the rows to come are squeezed: just so much that the summit and its
## pennant stand under the upper edge, whatever is still to climb (0: it is near).
func _knijp(m: Dictionary, cam: float) -> float:
	var d := TOP - cam
	var past := func(k: float) -> bool:
		var s := 1.0 / (1.0 + k * d)
		var y: float = float(m["oog"]) - float(m["rij"]) * (d if k <= 0.0001 else log(1.0 + k * d) / k)
		return y >= 12.0 + float(m["hh"]) * 0.5 * s + WIMPEL * maxf(0.5, s)
	if d <= 0.0 or past.call(0.0):
		return 0.0
	var a := 0.0
	var b := 80.0
	for _i in 24:
		var k := (a + b) * 0.5
		if past.call(k):
			b = k
		else:
			a = k
	return b

## Where row height `h` lies: x = its y on the paper, y = its scale.
func _hoogte(v: Rect2, m: Dictionary, h: float) -> Vector2:
	var cam := _f("cam")
	var d := h - cam
	var y: float = float(m["oog"]) - d * float(m["rij"])
	var s := 1.0
	if d > 0.0:
		var k: float = _knijp_nu
		if k > 0.0:
			y = float(m["oog"]) - float(m["rij"]) * log(1.0 + k * d) / k
			s = 1.0 / (1.0 + k * d)
	var z := smoothstep(0.0, 1.0, _f("zoom"))
	if z > 0.0:
		var o := _overzicht(v, h)
		y = lerpf(y, o.x, z)
		s = lerpf(s, o.y, z)
	return Vector2(y, s)

var _knijp_nu := 0.0

## The same with the whole wall in the picture.
func _overzicht(v: Rect2, h: float) -> Vector2:
	var onder := v.size.y - 46.0
	var boven := minf(110.0, v.size.y * 0.28)
	var stap := (onder - boven) / (TOP + 1.0)
	return Vector2(onder - (h + 1.0) * stap - stap * 0.1, clampf(stap * 0.80 / float(maten(v)["hh"]), 0.2, 1.0))

## Half the width of the wall at height `h`.
func _halve(v: Rect2, m: Dictionary, h: float, s: float) -> float:
	var smal := 1.0 if h <= 4.1 else lerpf(1.0, 0.36, clampf((h - 4.1) / 0.9, 0.0, 1.0))
	# wider towards the foot, as a mountain is
	var voet := 1.0 + 0.16 * maxf(0.0, _f("cam") - h)
	var gewoon: float = float(m["half"]) * pow(s, 0.72) * smal * voet
	var z := smoothstep(0.0, 1.0, _f("zoom"))
	if z <= 0.0:
		return gewoon
	var berg := lerpf(minf(v.size.x * 0.5, v.size.y * 0.62), 26.0, clampf((h + 1.0) / 6.0, 0.0, 1.0))
	return lerpf(gewoon, berg, z)

## The middle of hold place `x` (−1 left, 0, 1 right) in row `h`.
func _plek(v: Rect2, m: Dictionary, x: float, h: float) -> Vector2:
	var o := _hoogte(v, m, h)
	var stap: float = (float(m["hw"]) + float(m["gat"])) * pow(o.y, 0.8)
	var z := smoothstep(0.0, 1.0, _f("zoom"))
	if z > 0.0:
		stap = lerpf(stap, _halve(v, m, h, o.y) * 0.44 + 6.0, z)
	return Vector2(v.size.x * 0.5 + x * stap, o.x)

## Hold `k` of the row in reach.
func greep_vak(v: Rect2, k: int) -> Rect2:
	var m := maten(v)
	_knijp_nu = _knijp(m, _f("cam"))
	var mid := _plek(v, m, float(k - 1), float(p.get("rij", 0)))
	var maat := Vector2(float(m["hw"]), float(m["hh"]))
	return Rect2(mid - maat * 0.5, maat)

## The hold without a number, while it is asked.
func leeg_vak(v: Rect2) -> Rect2:
	var r := greep_vak(v, 1)
	return Rect2(r.get_center() - r.size * LEEG * 0.5, r.size * LEEG)

func _doelen(v: Rect2) -> Array:
	var uit: Array = []
	if str(p.get("fase", "")) != "vraag" or bool(film().get("bezig", false)):
		return uit
	var g: Array = p.get("getallen", [])
	for k in g.size():
		uit.append({"id": "greep%d" % k, "vak": greep_vak(v, k), "waarde": int(g[k])})
	return uit

## A tap beside the holds may be on an icicle.
func _tik(punt: Vector2) -> void:
	if doel_bij(punt) == null:
		for i in _pegels(vak()).size():
			var q: Array = _pegels(vak())[i]
			if Rect2(float(q[0]) - 6.0, 0.0, float(q[1]) + 12.0, float(q[2]) + 22.0).has_point(punt):
				ijspegel.emit(i)
				return
	super(punt)

func ting(i: int) -> void:
	_ting[i] = _t
	queue_redraw()

# ------------------------------------------------------------------ tekenen

func _teken(v: Rect2) -> void:
	var m := maten(v)
	_knijp_nu = _knijp(m, _f("cam"))
	_lucht(v)
	_wand(v, m)
	_grond(v, m)
	_touw(v, m)
	_rijen(v, m)
	_top(v, m)
	_klimmer(v, m)
	_wolken(v)
	_sneeuwval(v)
	_dakrand(v)
	_bordje(v)
	paneel(Rect2(Vector2.ZERO, v.size), Color.TRANSPARENT, 12.0, Color("#FFFFFF"), 3)

static func _toeval(a: int, b := 0) -> float:
	return float(absi(hash(Vector2i(a * 7 + 3, b * 13 + 5))) % 1000) / 1000.0

func _verloop(a: Rect2, boven: Color, onder: Color) -> void:
	draw_polygon(PackedVector2Array([a.position, Vector2(a.end.x, a.position.y), a.end, Vector2(a.position.x, a.end.y)]),
		PackedColorArray([boven, boven, onder, onder]))

func _lucht(v: Rect2) -> void:
	var f := clampf(_f("cam") / 5.0, 0.0, 1.0) * (1.0 - _f("zoom"))
	_verloop(v, (LUCHT_H[0] as Color).lerp(LUCHT_H[1], f), (LUCHT_L[0] as Color).lerp(LUCHT_L[1], f))
	# the sun, over the left shoulder of the mountain
	var zon := Vector2(v.size.x * 0.13, 74.0 + f * 40.0)
	draw_circle(zon, 34.0, Color(1, 0.96, 0.75, 0.35))
	draw_circle(zon, 21.0, Color("#FFF3C4"))
	# far peaks: they sink as he climbs
	var horizon := v.size.y * (0.50 + 0.30 * f) if _f("zoom") < 0.5 else v.size.y * 0.62
	var n := maxi(4, int(v.size.x / 80.0))
	for laag in 2:
		var kl := VER.lightened(0.25) if laag == 0 else VER_D
		for i in n + 1:
			var x := (float(i) + 0.5 * laag) * v.size.x / float(n)
			var h := (110.0 if laag == 0 else 78.0) * (0.7 + 0.6 * _toeval(i, laag))
			var y := horizon + 26.0 * laag
			draw_colored_polygon(PackedVector2Array([Vector2(x - h * 0.8, y), Vector2(x, y - h), Vector2(x + h * 0.8, y)]), kl)
			draw_colored_polygon(PackedVector2Array([Vector2(x, y - h), Vector2(x - h * 0.2, y - h * 0.75), Vector2(x - h * 0.05, y - h * 0.8),
				Vector2(x + h * 0.06, y - h * 0.7), Vector2(x + h * 0.2, y - h * 0.75)]), Color("#F3F9FD"))
	# they stand in the mist
	var mist := horizon + 25.0
	_verloop(Rect2(0, mist, v.size.x, maxf(40.0, v.size.y - mist)), VER_D, Color("#E4F0F8"))

## The wall: strips of ice from under the edge up to the summit, each as wide as the
## mountain is there; flat facets over them, and a shaded flank on the right.
func _wand(v: Rect2, m: Dictionary) -> void:
	var cx := v.size.x * 0.5
	var laag := maxf(-1.25, _f("cam") - (v.size.y - float(m["oog"])) / float(m["rij"]) - 0.1)
	if _f("zoom") > 0.0:
		laag = -1.25
	var links := PackedVector2Array()
	var rechts := PackedVector2Array()
	var rug := PackedVector2Array()
	var kls := PackedColorArray()
	var h := laag
	while true:
		var hh := minf(h, TOP)
		var o := _hoogte(v, m, hh)
		var b := _halve(v, m, hh, o.y)
		var ruw := int(round(hh * 5.0))
		links.append(Vector2(cx - b - 20.0 * o.y * _toeval(ruw, 1), o.x))
		rechts.append(Vector2(cx + b + 20.0 * o.y * _toeval(ruw, 2), o.x))
		rug.append(Vector2(cx + b * (0.46 + 0.16 * _toeval(int(round(hh * 2.5)), 3)), o.x))
		var kl := IJS_VOET.lerp(IJS_TOP, clampf((hh + 1.0) / 5.0, 0.0, 1.0))
		kls.append(kl.lightened(0.06 * _toeval(ruw, 4)))
		if h >= TOP:
			break
		h = (floorf(h * 5.0 + 0.001) + 1.0) / 5.0
	for i in links.size() - 1:
		if links[i].y - links[i + 1].y < 0.2:
			continue
		draw_polygon(PackedVector2Array([links[i], rechts[i], rechts[i + 1], links[i + 1]]),
			PackedColorArray([kls[i], kls[i].darkened(0.05), kls[i + 1].darkened(0.05), kls[i + 1]]))
	_teken_facetten(v, m)
	for i in links.size() - 1:
		if links[i].y - links[i + 1].y < 0.2:
			continue
		draw_colored_polygon(PackedVector2Array([rug[i], rechts[i], rechts[i + 1], rug[i + 1]]), Color(IJS_D, 0.34))
	# a bright edge down the left side
	draw_polyline(links, Color(1, 1, 1, 0.8), 2.5)

func _teken_facetten(v: Rect2, m: Dictionary) -> void:
	if _facetten.is_empty():
		var r := Sommen.Prng.new(90211)
		for i in 96:
			_facetten.append([-0.98 + 1.9 * r.volgende(), -1.1 + 5.6 * r.volgende(), 0.10 + 0.22 * r.volgende(),
				0.12 + 0.30 * r.volgende(), i % 5, r.volgende()])
	for q: Array in _facetten:
		var h0: float = q[1]
		var o0 := _hoogte(v, m, h0)
		if o0.x < -20.0 or o0.x > v.size.y + 90.0:
			continue
		var h1 := minf(4.7, h0 + float(q[3]))
		var o1 := _hoogte(v, m, h1)
		var b0 := _halve(v, m, h0, o0.y)
		var b1 := _halve(v, m, h1, o1.y)
		if o0.x - o1.x < 2.0:
			continue
		var cx := v.size.x * 0.5
		var u: float = q[0]
		var du: float = q[2]
		var pol := PackedVector2Array([Vector2(cx + u * b0, o0.x), Vector2(cx + minf(1.0, u + du) * b0, o0.x - (o0.x - o1.x) * 0.3),
			Vector2(cx + (u + du * float(q[5])) * b1, o1.x)])
		var kl: Color = [Color(IJS_L, 0.55), Color(IJS_D, 0.30), Color(SNEEUW, 0.35), Color(IJS_D, 0.22), Color(IJS_L, 0.4)][int(q[4])]
		draw_colored_polygon(pol, kl)

## The snow at the foot, with who stands there: the rescue dog on the rope.
func _grond(v: Rect2, m: Dictionary) -> void:
	var y := _voet_y(v, m, -1.0)
	if y > v.size.y + 30.0:
		return
	var w := v.size.x
	var z := _f("zoom")
	var s := lerpf(1.0, 0.72, z)
	# both drifts end under the paper, wherever the snow lies on it
	var bodem := maxf(v.size.y, y) + 60.0
	var punten := PackedVector2Array([Vector2(0, bodem)])
	for i in 13:
		var x := w * float(i) / 12.0
		punten.append(Vector2(x, y - 5.0 + 5.0 * sin(float(i) * 1.7) - 9.0 * absf(float(i) - 6.0) / 6.0))
	punten.append(Vector2(w, bodem))
	# the trees and the snowman behind the drift
	var uit := minf(w * 0.5 - 34.0, float(m["half"]) * 0.80)
	model("berghut_spar", Vector2(w * 0.5 - uit - 4.0, y + 4.0), 118.0 * s)
	model("berghut_sneeuwpop", Vector2(w * 0.5 + uit - 4.0, y + 4.0), 84.0 * s)
	draw_colored_polygon(punten, SNEEUW)
	var schaduw := PackedVector2Array([Vector2(0, bodem)])
	for i in 13:
		schaduw.append(Vector2(w * float(i) / 12.0, y + 24.0 + 6.0 * sin(float(i) * 1.1 + 2.0)))
	schaduw.append(Vector2(w, bodem))
	draw_colored_polygon(schaduw, SNEEUW_D)
	for i in 7:
		var q := Vector2(w * (0.04 + 0.055 * i), y + 34.0 * s + (4.0 if i % 2 == 0 else -2.0) - 3.0 * i)
		draw_circle(q, 2.6, Color("#C4D8E8"))
	# in front: the sledge, and the rescue dog who holds the rope
	model("berghut_slee", Vector2(w * 0.5 - minf(w * 0.32, 170.0), y + 46.0 * s), 46.0 * s)
	var kwispel := "kwispelA" if int(_t * 5.0) % 2 == 0 else "kwispelB"
	model(World.gast_model("hond"), _hond(v, m), _hond_hoog(v, m) * s, {"pose": kwispel if World.levendig() else "rust",
		"acc": "", "pak": "reddingshond", "vacht": "hond_bernard"}, true)

func _hond_hoog(v: Rect2, m: Dictionary) -> float:
	return clampf(float(m["dier"]) * 0.88, 40.0, 92.0)

func _hond(v: Rect2, m: Dictionary) -> Vector2:
	var y := _voet_y(v, m, -1.0)
	return Vector2(v.size.x * 0.5 + minf(v.size.x * 0.5 - 52.0, float(m["half"]) * 0.56),
		lerpf(y + minf(56.0, float(m["rij"]) * 0.34), v.size.y - 10.0, smoothstep(0.0, 1.0, _f("zoom"))))

## The rope: from his back to the summit, and down to the dog.  It hangs behind the
## holds, so it never crosses a number.
func _touw(v: Rect2, m: Dictionary) -> void:
	var rug := _rug(v, m)
	var top := _plek(v, m, 0.0, TOP) - Vector2(0, float(m["hh"]) * 0.4 * _hoogte(v, m, TOP).y)
	draw_line(rug, top, TOUW.darkened(0.25), 4.0, true)
	draw_line(rug, top, TOUW, 2.4, true)
	var hond := _hond(v, m) + Vector2(-0.34, -0.52) * _hond_hoog(v, m) * lerpf(1.0, 0.72, _f("zoom"))
	var lijn := PackedVector2Array()
	for i in 13:
		var f := float(i) / 12.0
		lijn.append(rug.lerp(hond, f) + Vector2(sin(f * PI) * 10.0, sin(f * PI) * 26.0))
	draw_polyline(lijn, TOUW.darkened(0.1), 2.4, true)

func _voet(v: Rect2, m: Dictionary, x: float, h: float) -> Vector2:
	var q := _plek(v, m, x, h)
	# when the window steps back he stands in front, clear of the lowest number
	return Vector2(q.x, lerpf(_voet_y(v, m, h), v.size.y - 15.0, smoothstep(0.0, 1.0, _f("zoom")) if h < 0.0 else 0.0))

## The top of the things on height `h`: where he puts his paws.
func _voet_y(v: Rect2, m: Dictionary, h: float) -> float:
	var o := _hoogte(v, m, h)
	return o.x - float(m["hh"]) * 0.5 * o.y - 1.0

## How high he is drawn: smaller where the wall is squeezed or far away.
func _dier_hoog(v: Rect2, m: Dictionary) -> float:
	var s := _hoogte(v, m, _f("h", -1.0)).y
	var z := smoothstep(0.0, 1.0, _f("zoom"))
	return lerpf(float(m["dier"]) * maxf(0.55, s), clampf(v.size.y * 0.20, 48.0, 84.0), z)

func _rug(v: Rect2, m: Dictionary) -> Vector2:
	var a := _dier_hoog(v, m)
	return _voet(v, m, _f("x"), _f("h", -1.0)) - Vector2(0, a * (0.55 + _f("til")))

# --------------------------------------------------------------- de grepen

func _rijen(v: Rect2, m: Dictionary) -> void:
	var licht := int(film().get("licht", 0))
	var nu := int(p.get("rij", 0))
	var gehaald: Array = p.get("gehaald", [])
	var z := _f("zoom")
	# the light first, so that it never lies over the number of another row
	for i in mini(licht, gehaald.size()):
		var o := _hoogte(v, m, float(i))
		_gloed(_plek(v, m, float(int(gehaald[i][0]) - 1), float(i)), _greep_maat(m, o.y, z), i)
	for i in range(RIJEN - 1, -1, -1):
		var o := _hoogte(v, m, float(i))
		var maat := _greep_maat(m, o.y, z)
		if o.x + maat.y < -10.0 or o.x - maat.y > v.size.y + 20.0:
			continue
		var komt := clampf((_f("cam") - float(i) + 1.0 - 0.5) / 0.5, 0.0, 1.0)      # the snow falls off
		for k in 3:
			if i == RIJEN - 1 and k != 1:
				continue                     # the last hold hangs alone
			var mid := _plek(v, m, float(k - 1), float(i))
			if i < licht and i < gehaald.size():
				if int(gehaald[i][0]) == k:
					_blok(mid, maat, true, str(gehaald[i][1]), 1.0)
				elif z < 0.4:
					_stomp(mid, maat, 0.55 * (1.0 - z / 0.4))
				continue
			if i == nu and komt > 0.0 and str(p.get("som", "")) != "":
				_leeg_blok(mid, maat * LEEG, komt)
				if komt < 1.0:
					_bult(mid + Vector2(0, komt * maat.y * 1.5), maat * lerpf(1.0, 0.7, komt), 1.0 - komt)
			elif i == nu and komt > 0.0 and p.get("getallen", []).size() == 3:
				var b: Array = film().get("barst", [])
				if b.size() == 2 and int(b[0]) == k:
					_barst(mid, maat, str(p["getallen"][k]), float(b[1]))
				else:
					_blok(mid, maat, false, str(p["getallen"][k]), komt)
				if komt < 1.0:
					_bult(mid + Vector2(0, komt * maat.y * 1.5), maat * lerpf(1.0, 0.7, komt), 1.0 - komt)
			elif z < 0.5:
				_bult(mid, maat, 1.0)

func _greep_maat(m: Dictionary, s: float, z: float) -> Vector2:
	var maat := Vector2(float(m["hw"]), float(m["hh"])) * s
	return Vector2(lerpf(maat.x, maxf(maat.x, 48.0), z), maat.y)

## A hold: a block of ice that sticks out of the wall, snow on top, its number.
func _blok(mid: Vector2, maat: Vector2, licht: bool, getal: String, alfa: float) -> void:
	var r := Rect2(mid - maat * 0.5, maat)
	var c := maat.y * 0.16
	var d := Vector2(maat.y * 0.16, -maat.y * 0.17)
	var zij := LICHT_ZIJ if licht else BLOK_ZIJ
	var boven := LICHT_TOP if licht else SNEEUW
	var rand := LICHT_RAND if licht else BLOK_RAND
	# the shadow on the ice
	draw_colored_polygon(_hoekig(Rect2(r.position + Vector2(4, 7) * (maat.y / 56.0), maat), c), Color(0.13, 0.3, 0.45, 0.28 * alfa))
	# the right side and the top
	draw_colored_polygon(PackedVector2Array([Vector2(r.end.x, r.position.y + c), Vector2(r.end.x, r.position.y + c) + d,
		Vector2(r.end.x, r.end.y - c) + d, Vector2(r.end.x, r.end.y - c), Vector2(r.end.x - c, r.end.y)]), Color(zij, alfa))
	draw_colored_polygon(PackedVector2Array([r.position + Vector2(c * 0.4, c * 0.5), r.position + Vector2(c, 0) + d,
		Vector2(r.end.x - c * 0.2, r.position.y) + d, Vector2(r.end.x, r.position.y + c) + d, Vector2(r.end.x, r.position.y + c),
		Vector2(r.end.x - c, r.position.y + c * 0.5)]), Color(boven, alfa))
	# the front, lighter above
	var front := _hoekig(r, c)
	var kls := PackedColorArray()
	for q in front:
		kls.append(Color((LICHT if licht else BLOK).lerp(LICHT_ONDER if licht else BLOK_ONDER,
			(q.y - r.position.y) / maat.y), alfa))
	draw_polygon(front, kls)
	front.append(front[0])
	draw_polyline(front, Color(rand, alfa), maxf(1.2, maat.y * 0.035), true)
	# snow over the upper edge, uneven
	var sn := PackedVector2Array([r.position + Vector2(c, 0) + d * 0.6, Vector2(r.end.x - c * 0.6, r.position.y) + d * 0.6])
	for i in 7:
		var f := 1.0 - float(i) / 6.0
		sn.append(Vector2(lerpf(r.position.x + c * 0.4, r.end.x - c * 0.4, f),
			r.position.y + maat.y * (0.06 + 0.10 * float((i * 3 + int(mid.x)) % 3) * 0.5)))
	draw_colored_polygon(sn, Color(SNEEUW, alfa))
	# far up the wall only the light is left of it
	if alfa > 0.35 and maat.y >= 21.0:
		tekst(mid + Vector2(0, maat.y * 0.08), getal, maxf(18.0, minf(maat.y * 0.62, maat.x * 0.40)),
			Color(INKT_LICHT if licht else INKT, alfa))

## The hold without a number: its sum, and a golden rim that beats.  What is written
## wrong stands on it until it has broken off.
func _leeg_blok(mid: Vector2, maat: Vector2, alfa: float) -> void:
	var b: Array = film().get("barst", [])
	var f := float(b[1]) if b.size() == 2 else 1.0
	if f < 0.7:
		_barst(mid, maat, str(p.get("mis", "")), f)
		return
	if b.size() == 2:
		alfa *= (f - 0.7) / 0.3
	elif str(p.get("mis", "")) != "":
		_blok(mid, maat, false, str(p["mis"]), alfa)      # he reaches for it
		return
	var klop := 0.5 + 0.5 * sin(_t * 4.0)
	var om := _hoekig(Rect2(mid - maat * 0.5, maat).grow(5.0 + 2.0 * klop), maat.y * 0.2)
	draw_colored_polygon(om, Color(LICHT, (0.40 + 0.25 * klop) * alfa))
	_blok(mid, maat, false, "", alfa)
	om = _hoekig(Rect2(mid - maat * 0.5, maat), maat.y * 0.16)
	om.append(om[0])
	draw_polyline(om, Color(LICHT_ONDER, alfa), 3.0, true)
	var som := str(p.get("som", ""))
	tekst(mid + Vector2(0, maat.y * 0.08), som, som_maat(maat, som), Color(INKT, alfa))

func som_maat(maat: Vector2, som: String) -> float:
	return maxf(18.0, minf(maat.y * 0.62, maat.x * 1.55 / float(maxi(1, som.length()))))

static func _hoekig(r: Rect2, c: float) -> PackedVector2Array:
	return PackedVector2Array([r.position + Vector2(c, 0), Vector2(r.end.x - c, r.position.y), Vector2(r.end.x, r.position.y + c),
		Vector2(r.end.x, r.end.y - c), Vector2(r.end.x - c, r.end.y), Vector2(r.position.x + c * 1.6, r.end.y),
		Vector2(r.position.x, r.end.y - c * 1.4), Vector2(r.position.x, r.position.y + c)])

## A hold that is still under the snow.
func _bult(mid: Vector2, maat: Vector2, alfa: float) -> void:
	draw_colored_polygon(_hoekig(Rect2(mid - maat * Vector2(0.42, 0.30), maat * Vector2(0.84, 0.72)), maat.y * 0.18), Color(BLOK_ZIJ, alfa))
	var bol := PackedVector2Array()
	for i in 13:
		var h := PI * float(i) / 12.0
		bol.append(mid + Vector2(-cos(h) * maat.x * 0.5, -sin(h) * maat.y * 0.62 + maat.y * 0.10))
	bol.append(mid + Vector2(maat.x * 0.30, maat.y * 0.26))
	bol.append(mid + Vector2(-maat.x * 0.05, maat.y * 0.16))
	bol.append(mid + Vector2(-maat.x * 0.32, maat.y * 0.28))
	draw_colored_polygon(bol, Color(SNEEUW, alfa))

## A hold of a row he left behind, frozen into the wall again.
func _stomp(mid: Vector2, maat: Vector2, alfa: float) -> void:
	var r := Rect2(mid - maat * Vector2(0.40, 0.34), maat * Vector2(0.80, 0.68))
	draw_colored_polygon(_hoekig(r, maat.y * 0.16), Color(BLOK_ONDER, alfa))
	draw_colored_polygon(_hoekig(Rect2(r.position, Vector2(r.size.x, r.size.y * 0.24)), maat.y * 0.05), Color(SNEEUW, alfa))

## The light round a hold that is lit.
func _gloed(mid: Vector2, maat: Vector2, i: int) -> void:
	var g: Array = film().get("gloed", [])
	var f := float(g[1]) if g.size() == 2 and int(g[0]) == i else 0.0
	draw_circle(mid, maat.x * (0.62 + 0.25 * f), Color(1.0, 0.86, 0.42, 0.20 + 0.25 * f))
	draw_circle(mid, maat.x * (0.50 + 0.12 * f), Color(1.0, 0.90, 0.55, 0.22 + 0.25 * f))
	if f > 0.0:
		for j in 10:
			var h := TAU * float(j) / 10.0 + 0.3
			var a := mid + Vector2(cos(h), sin(h) * 0.7) * maat.x * (0.55 + 0.45 * (1.0 - f))
			draw_circle(a, 4.0 * f + 1.0, LICHT_TOP)

## Hold breaks off (0 … 0.7) and freezes on again (0.7 … 1).
func _barst(mid: Vector2, maat: Vector2, getal: String, f: float) -> void:
	if f >= 0.7:
		_blok(mid, maat, false, getal, (f - 0.7) / 0.3)
		return
	if f < 0.14:
		var tril := Vector2(3.0 if int(f * 100.0) % 4 < 2 else -3.0, 0)
		_blok(mid + tril, maat, false, getal, 1.0)
		var kl := Color(BLOK_RAND.darkened(0.3))
		draw_polyline(PackedVector2Array([mid + tril + maat * Vector2(-0.1, -0.5), mid + tril + maat * Vector2(0.06, -0.15),
			mid + tril + maat * Vector2(-0.12, 0.12), mid + tril + maat * Vector2(0.04, 0.5)]), kl, 3.0)
		draw_polyline(PackedVector2Array([mid + tril + maat * Vector2(0.06, -0.15), mid + tril + maat * Vector2(0.45, -0.3)]), kl, 2.5)
		return
	# the pit it leaves, and the lumps on their way down
	draw_colored_polygon(_hoekig(Rect2(mid - maat * 0.42, maat * 0.84), maat.y * 0.2), Color(IJS_D, 0.55))
	var t := (f - 0.14) / 0.56
	for i in 9:
		var kx := float(i % 3) - 1.0
		var ky := float(int(i / 3.0)) - 1.0
		var o := mid + Vector2(kx * maat.x * 0.30 * (1.0 + t * 0.7) + (_toeval(i, 8) - 0.5) * 30.0 * t,
			ky * maat.y * 0.3 - 26.0 * t * (1.0 + _toeval(i, 9)) + 330.0 * t * t)
		var r := maat.y * (0.16 + 0.10 * _toeval(i, 7))
		var draai := t * (4.0 * _toeval(i, 6) - 2.0) * 2.0
		var pol := PackedVector2Array()
		for j in 5:
			var h := draai + TAU * float(j) / 5.0
			pol.append(o + Vector2(cos(h), sin(h)) * r * (0.8 + 0.4 * _toeval(i, j + 20)))
		draw_colored_polygon(pol, BLOK if i % 2 == 0 else BLOK_ZIJ)

# ------------------------------------------------------ de top en de klimmer

## The snow cap, the pennant that shows where he is going, and his own flag.
func _top(v: Rect2, m: Dictionary) -> void:
	var o := _hoogte(v, m, TOP)
	var mid := _plek(v, m, 0.0, TOP)
	var y := _voet_y(v, m, TOP)
	var b := _halve(v, m, TOP, o.y)
	var laag := _hoogte(v, m, 4.55)
	var bl := _halve(v, m, 4.55, laag.y)
	var kap := PackedVector2Array([Vector2(mid.x - b * 0.7, y - 1.0), Vector2(mid.x, y - 5.0 * o.y - 2.0), Vector2(mid.x + b * 0.7, y - 1.0),
		Vector2(mid.x + b * 1.02 + 2.0, o.x)])
	for i in 7:
		var f := 1.0 - float(i) / 6.0
		kap.append(Vector2(mid.x + lerpf(-bl, bl, f) * 0.99, lerpf(o.x, laag.x, 0.95 if i % 2 == 0 else 0.45)))
	kap.append(Vector2(mid.x - b * 1.02 - 2.0, o.x))
	draw_colored_polygon(kap, SNEEUW)
	# the goal: a small red pennant, never too small to see
	var s := maxf(0.5, o.y)
	var paal := Vector2(mid.x - b * 0.42 - minf(26.0, b * 0.36) * smoothstep(0.5, 1.0, o.y), y + 2.0)
	_vlaggetje(paal, WIMPEL * s, 30.0 * s, 1.0, false)
	var vlag := _f("vlag")
	if vlag > 0.0:
		var ss := lerpf(clampf(o.y * 1.1, 0.45, 1.0), 0.60, smoothstep(0.0, 1.0, _f("zoom")))
		_vlaggetje(Vector2(mid.x + minf(b * 0.80, 58.0), y + 3.0), 112.0 * ss * minf(1.0, vlag * 2.0), 70.0 * ss, clampf(vlag * 2.0 - 1.0, 0.0, 1.0), true)

func _vlaggetje(voet: Vector2, hoog: float, breed: float, uit: float, van_hem: bool) -> void:
	draw_line(voet, voet - Vector2(0, hoog), HOUT_D, maxf(2.0, hoog * 0.045))
	draw_circle(voet - Vector2(0, hoog), maxf(1.6, hoog * 0.045), LICHT)
	if uit <= 0.02:
		return
	var h := hoog * (0.42 if van_hem else 0.45)
	var boven := PackedVector2Array()
	var onder := PackedVector2Array()
	for i in 9:
		var f := float(i) / 8.0
		var golf := sin(f * 5.0 - _t * 5.0) * breed * 0.05 * f
		var x := voet.x + f * breed * uit
		boven.append(Vector2(x, voet.y - hoog + hoog * 0.05 + golf))
		onder.append(Vector2(x, voet.y - hoog + hoog * 0.05 + (h if van_hem else h * (1.0 - f)) + golf))
	onder.reverse()
	var pol := boven.duplicate()
	pol.append_array(onder)
	if not van_hem:
		pol.remove_at(pol.size() - 9)
	draw_colored_polygon(pol, Color("#4AA3DF") if van_hem else VLAG)
	if van_hem and uit > 0.6:
		# a paw print on it
		var c := Vector2(voet.x + breed * uit * 0.5, voet.y - hoog + hoog * 0.05 + h * 0.58)
		var r := h * 0.19
		draw_circle(c, r, SNEEUW)
		for i in 4:
			var a := PI + PI * (float(i) + 0.5) / 4.0
			draw_circle(c + Vector2(cos(a), sin(a)) * r * 1.75, r * 0.48, SNEEUW)

func _klimmer(v: Rect2, m: Dictionary) -> void:
	var a := _dier_hoog(v, m)
	var voet := _voet(v, m, _f("x"), _f("h", -1.0))
	var pose := str(film().get("pose", "rust"))
	if bool(film().get("slaapt", false)):
		pose = "lig"
	elif pose == "rust" and World.levendig() and fposmod(_t, 3.4) > 3.2:
		pose = "knipper"
	voet.y += 3.0
	var poef := _f("poef")
	if poef > 0.0:
		voet.y += a * 0.20 * _f("zak", 1.0)
	var hoek := _f("hoek")
	var draai := voet - Vector2(0, a * (0.55 + _f("til")))
	draw_set_transform(draai, hoek, Vector2.ONE)
	var gast := str(p.get("gast", "hond"))
	dier(gast, Vector2(0, a * 0.55), a * _pose_hoog(gast, pose), pose, bool(film().get("spiegel", false)))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if bool(film().get("slaapt", false)):
		for i in 3:
			var f := fposmod(_t * 0.5 + float(i) / 3.0, 1.0) if World.levendig() else float(i + 1) / 4.0
			tekst(voet + Vector2(a * 0.35 + 22.0 * f, -a * 0.6 - 34.0 * f), "z", 14.0 + 12.0 * f, Color(SNEEUW, 1.0 - f * 0.5), Color(INKT, 0.5))
	if poef > 0.0:
		# he lands up to his belly in the snow
		draw_colored_polygon(PackedVector2Array([voet + Vector2(-a * 0.75, 6), voet + Vector2(-a * 0.4, -a * 0.16), voet + Vector2(-a * 0.12, -a * 0.07),
			voet + Vector2(a * 0.2, -a * 0.15), voet + Vector2(a * 0.5, -a * 0.10), voet + Vector2(a * 0.8, 7)]), SNEEUW)
		if poef < 1.0:
			for i in 14:
				var h := PI + PI * (float(i) + 0.5) / 14.0
				var r := a * (0.35 + 1.0 * poef * (0.7 + 0.6 * _toeval(i, 40)))
				var q := voet + Vector2(cos(h) * r, sin(h) * r * 0.9 + 60.0 * poef * poef)
				draw_circle(q, (11.0 - 8.0 * poef) * (0.7 + 0.6 * _toeval(i, 41)), Color(SNEEUW, 1.0 - poef * 0.6))

## A picture is as high as its pose: lying down is a low one.  Its share of the standing
## one, or he would grow when he sulks or sleeps.
func _pose_hoog(gast: String, pose: String) -> float:
	var g := State.gast_van(gast)
	var kind := str(g.get("kind", "hond")) if not g.is_empty() else gast
	var acc = g.get("accessoires", []) if not g.is_empty() else []
	var staat = Art.dier(kind, "rust", 6, acc)
	var nu = Art.dier(kind, pose, 6, acc)
	return float(nu.h) / float(staat.h) if staat != null and nu != null and staat.h > 0 else 1.0

# ----------------------------------------------------- ervoor en eromheen

## High on the wall the clouds lie under him.
func _wolken(v: Rect2) -> void:
	var f := clampf((_f("cam") - 1.0) / 1.5, 0.0, 1.0) * (1.0 - _f("zoom"))
	if f <= 0.0:
		return
	var y := v.size.y + 34.0 - 30.0 * f
	var n := maxi(4, int(v.size.x / 74.0))
	for i in n + 1:
		var x := fposmod(float(i) * v.size.x / float(n) + _t * 5.0, v.size.x + 90.0) - 45.0
		var r := 30.0 + 18.0 * _toeval(i, 60)
		draw_circle(Vector2(x, y + 8.0 * _toeval(i, 61)), r, Color(1, 1, 1, 0.92 * f))

func _sneeuwval(v: Rect2) -> void:
	for i in int(clampf(v.size.x * v.size.y / 9000.0, 14.0, 44.0)):
		var snel := 16.0 + 22.0 * _toeval(i, 50)
		var y := fposmod(_toeval(i, 51) * v.size.y + _t * snel + _f("cam") * 90.0 * (0.6 + _toeval(i, 53)), v.size.y + 8.0) - 4.0
		var x := fposmod(_toeval(i, 52) * v.size.x + sin(_t * 0.8 + float(i)) * 8.0, v.size.x)
		var m := 1.5 + 2.5 * _toeval(i, 54)
		draw_rect(Rect2(x, y, m, m), Color(1, 1, 1, 0.85))

## The icicles that hang into the picture in its two upper corners: [x, breed, lang].
func _pegels(v: Rect2) -> Array:
	var b := clampf(v.size.x * 0.045, 14.0, 24.0)
	var l := clampf(v.size.y * 0.10, 26.0, 60.0)
	return [[8.0, b, l * 1.05], [12.0 + b, b, l * 0.66], [16.0 + b * 2.0, b, l * 0.85],
		[v.size.x - 16.0 - 3.0 * b, b, l * 0.7], [v.size.x - 12.0 - 2.0 * b, b, l], [v.size.x - 8.0 - b, b, l * 0.78]]

func _dakrand(v: Rect2) -> void:
	var al := _pegels(v)
	for i in al.size():
		var q: Array = al[i]
		var x: float = q[0]
		var b: float = q[1]
		var l: float = q[2]
		var tril := 0.0
		var sinds: float = _t - float(_ting.get(i, -99.0))
		if sinds >= 0.0 and sinds < 0.7:
			tril = sin(sinds * 46.0) * 4.0 * (1.0 - sinds / 0.7)
			draw_circle(Vector2(x + b * 0.5, 14.0 + l), 3.0 + sinds * 26.0, Color(1, 1, 1, 0.5 * (1.0 - sinds / 0.7)))
		var punt := Vector2(x + b * 0.5 + tril, 12.0 + l)
		draw_polygon(PackedVector2Array([Vector2(x, 6), Vector2(x + b, 6), punt]),
			PackedColorArray([Color("#EAF7FE"), Color("#BFE2F5"), Color("#93C8E8")]))
		draw_line(Vector2(x + b * 0.3, 8), punt - Vector2(b * 0.05, l * 0.35), Color(1, 1, 1, 0.9), 2.0, true)
	# the snow they hang from
	for kant in 2:
		var x0 := 0.0 if kant == 0 else v.size.x - float(al[2][0]) - float(al[2][1]) - 14.0
		var br := float(al[2][0]) + float(al[2][1]) + 14.0
		draw_rect(Rect2(x0, 0, br, 9), SNEEUW)
		for i in 5:
			draw_circle(Vector2(x0 + br * (float(i) + 0.5) / 5.0, 9), 7.0 + float((i * 2 + kant) % 3), SNEEUW)

## The table he climbs with, on a little board in the corner: a child who does not
## read the sentence sees what it is about.  Gone at the last hold: the whole sum is on it.
func _bordje(v: Rect2) -> void:
	if str(p.get("fase", "")) == "af" or _f("zoom") > 0.0 or int(p.get("rij", 0)) == RIJEN - 1:
		return
	var maat := Vector2(76.0, 40.0)
	var r := Rect2(Vector2(9.0, v.size.y - maat.y - 9.0), maat)
	paneel(Rect2(r.position + Vector2(0, 3), r.size), HOUT_D, 9.0)
	paneel(r, HOUT, 9.0, HOUT_D, 2)
	paneel(r.grow(-5.0), Color("#FFF6E2"), 6.0)
	tekst(r.get_center(), "× %d" % int(p.get("t", 7)), 25.0, INKT_LICHT)
