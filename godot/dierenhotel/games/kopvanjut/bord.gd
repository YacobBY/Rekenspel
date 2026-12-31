class_name KopvanjutBord
extends BordVlak
## Kop van Jut — the tall picture: three high strikers under the lights of the
## fair, six lamps each, a bell on top, an animal with a hammer at the foot and a
## ticket with its points.  The plate over them is the legend of the graph.
##
## Upright the animals stand UNDER their tower, on a wide or low screen BESIDE it,
## so the six rows of lamps get the whole height there (`indeling`, pure).
##
## The films (`speel`) are functions of the time alone: `_stand(i)` says how tower
## `i` stands at `_t`, and `moment` says when a sound is due.  Nothing in the
## picture says how high a tower must get before the child tapped it: the board
## does not know (`spel.gd:bord_params`).

## A film reached a moment that is heard: zwaai, klap, lamp (i = its number), bel,
## juich (i = the tower), plof.
signal moment(naam: String, i: int)

const LAMPEN := KopvanjutBeurt.LAMPEN

const NACHT_H := Color("#18204A")
const NACHT_L := Color("#4B4A8E")
const VER := Color("#2B3268")               ## the fair in the distance
const DEK := [Color("#8A6E86"), Color("#7E637C")]
const DEK_RAND := Color("#A78AA0")
const STER := Color("#FFF2C4")
const TOREN := [Color("#EC7C70"), Color("#4FB6AA"), Color("#9A80CE")]
const TOREN_D := [Color("#C95A52"), Color("#35938A"), Color("#7860AF")]
const TOREN_L := [Color("#F7A99C"), Color("#8AD6CC"), Color("#BFABE6")]
const PAPIER := Color("#FFF8E6")
const PAPIER_D := Color("#E9CF9F")
const INKT := Color("#4A3B33")
const GOUD := Color("#F5C64A")
const GOUD_D := Color("#CF9526")
const GOUD_L := Color("#FFE79A")
const LAMP := Color("#FFD94F")
const LAMP_L := Color("#FFF6C8")
const LAMP_UIT := Color("#6C6A93")
const LAMP_UIT_L := Color("#908EB4")
const KOKER := Color("#2C2A4A")             ## the slot the puck flies in
const ROOD := Color("#E2574C")
const ROOD_D := Color("#B53F38")
const HOUT := Color("#C99A66")
const HOUT_D := Color("#9A6F43")
const SLINGER := [Color("#FFD166"), Color("#FF8FA3"), Color("#7BE0AD"), Color("#9AD0FF")]

# ---- the films, in seconds
const ZWAAI := 0.34          ## the hammer goes back …
const KLAP := 0.48           ## … and lands
const VLUCHT := 0.10         ## from the pad to the first lamp
const PER_LAMP := 0.24       ## from lamp to lamp: slow enough to say the numbers
const VONK := 0.26           ## the spark from the last lamp up to the bell
const NAGALM := 1.35         ## the bell, the confetti, the hops
const MIS_OP := 0.34         ## a wrong puck: up …
const MIS_HANG := 0.10       ## … hangs …
const MIS_NEER := 0.24       ## … and drops
const MIS_STOF := 0.40

var _film := {}              ## {soort, toren, k} or {}
var _t := 0.0
var _gehoord := 0            ## how many moments of the film were reported
var _idee := 0.0             ## the clock of the small life: chasing lights
var _tik_na := 0.0
var _luid := {}              ## tower -> the `_idee` its bell was struck

func _init() -> void:
	super()
	name = "KopvanjutBord"

const VET := preload("res://fonts/Nunito-Bold.ttf")

## The numbers of the sum in bold (the theme has no "bold" font for a Label).
func letter() -> Font:
	return VET

## A number has no tail under the line: it sits a little lower than `tekst` puts it.
func getal(mid: Vector2, zin: String, maat: float, kl: Color) -> void:
	tekst(mid + Vector2(0.0, maat * 0.07), zin, maat, kl)

# ------------------------------------------------------------------ de indeling

## Where everything stands on a picture of size `m`.  Pure.  `tik`: the rows of
## lamps are tapped now, so they are finger-sized before anything else; when a
## number is written they may be lower and the animals larger.
static func indeling(m: Vector2, tik := true) -> Dictionary:
	# beside each other where the rows would get too low under the animals
	var breed := m.x > m.y * 1.55 or (tik and m.y < 388.0 and m.x > m.y)
	var uit := {"breed": breed, "torens": []}
	var w := m.x
	var h := m.y
	var links := 0.0
	var kop := clampf(h * 0.09, 34.0, 58.0)
	var bel := clampf(h * 0.07, 28.0, 50.0)
	var voet := 0.0
	var cel := 0.0
	if breed:
		voet = clampf(h * 0.06, 9.0, 34.0)
		if h < 380.0:
			# low: the plate hangs beside the towers and every unit goes to the lamps
			links = clampf(w * 0.17, 104.0, 170.0)
			kop = 2.0
			bel = clampf(h * 0.11, 26.0, 34.0)
		cel = (h - kop - bel - voet) / float(LAMPEN)
	else:
		var rest := h - kop - bel
		cel = maxf(45.0, rest * 0.118) if tik else rest * 0.105
		cel = minf(cel, (rest - 56.0) / float(LAMPEN))
		voet = rest - cel * float(LAMPEN)
	uit["zij"] = links > 0.0
	uit["kop"] = Rect2(Vector2(4.0, 10.0), Vector2(links - 8.0, minf(96.0, h * 0.5))) if links > 0.0 \
		else Rect2(Vector2(w * 0.5 - minf(w * 0.34, kop * 2.6), 4.0), Vector2(minf(w * 0.68, kop * 5.2), kop - 6.0))
	var kol := (w - links) / 3.0
	var tb := minf(kol - 8.0, 158.0) if not breed else clampf(kol * 0.46, 76.0, 156.0)
	var onder := h - voet
	var dek := clampf(voet * 0.42, 16.0, 44.0) if not breed else clampf(h * 0.12, 22.0, 56.0)
	uit["dek"] = h - dek
	uit["cel"] = cel
	for i in 3:
		var kx := links + kol * float(i)
		var x0 := kx + (kol - tb) * 0.5 if not breed else kx + kol - tb - clampf(kol * 0.05, 4.0, 18.0)
		var t := {"vak": Rect2(x0, kop + bel * 0.62, tb, h - 6.0 - kop - bel * 0.62), "cellen": []}
		for j in LAMPEN:
			(t["cellen"] as Array).append(Rect2(x0, onder - cel * float(j + 1) + 1.0, tb, cel - 2.0))
		t["bel"] = Vector2(x0 + tb * 0.5, kop + bel * 0.5)
		t["bel_r"] = bel * 0.5
		var gleuf := clampf(tb * 0.17, 15.0, 24.0)
		t["gleuf"] = gleuf
		if breed:
			t["puck_x"] = x0 + gleuf * 0.72
			t["pad"] = Vector2(x0 + gleuf * 0.72, h - 8.0)
			var ruim := x0 - kx
			var dh := minf(minf(ruim * 0.86, h * 0.46), 150.0)
			t["dier_h"] = dh
			t["voet"] = Vector2(kx + ruim * 0.44, h - 8.0)
			var kh := clampf(h * 0.13, 28.0, 50.0)
			t["kaart"] = Rect2(kx + ruim * 0.5 - minf(ruim * 0.42, kh * 1.25), h - 14.0 - dh - kh - 6.0,
				minf(ruim * 0.84, kh * 2.5), kh)
		else:
			t["puck_x"] = x0 + tb - gleuf * 0.72
			t["pad"] = Vector2(x0 + tb - gleuf * 0.8, h - 8.0)
			var kh := clampf(voet * 0.3, 25.0, 42.0)
			t["kaart"] = Rect2(x0 + 5.0, onder + 2.0, tb - 10.0, kh)
			t["dier_h"] = voet - kh - 10.0
			t["voet"] = Vector2(x0 + tb * 0.36, h - 7.0)
			# the tower ends under its ticket; the animal stands on the deck
			t["vak"] = Rect2(x0, kop + bel * 0.62, tb, onder + kh + 6.0 - kop - bel * 0.62)
		(uit["torens"] as Array).append(t)
	return uit

## `indeling` for the picture as it lies now: on a lying screen the card of a
## question floats over its top edge, and the towers stand under it.
var boven := Callable()      ## func() -> float

func _maten() -> Dictionary:
	var dy := float(boven.call()) if boven.is_valid() else 0.0
	var tik := int(p.get("stap", 0)) > 0 and str(p.get("fase", "")) != "af"
	var uit := indeling(Vector2(size.x, maxf(120.0, size.y - dy)), tik)
	if dy <= 0.0:
		return uit
	var op := Vector2(0.0, dy)
	uit["dek"] = float(uit["dek"]) + dy
	uit["kop"] = Rect2((uit["kop"] as Rect2).position + op, (uit["kop"] as Rect2).size)
	for t in uit["torens"]:
		for k in ["vak", "kaart"]:
			t[k] = Rect2((t[k] as Rect2).position + op, (t[k] as Rect2).size)
		for k in ["bel", "pad", "voet"]:
			t[k] = (t[k] as Vector2) + op
		t["cellen"] = (t["cellen"] as Array).map(func(c: Rect2) -> Rect2: return Rect2(c.position + op, c.size))
	return uit

## The middle of lamp `j` (1…6) in tower `t`: the bulb stands clear of the slot.
static func _lamp_mid(t: Dictionary, j: int, breed: bool) -> Vector2:
	return _rij(t, j, breed).get_center()

## The part of row `j` beside the slot.
static func _rij(t: Dictionary, j: int, breed: bool) -> Rect2:
	var c: Rect2 = t["cellen"][j - 1]
	var px := float(t["puck_x"])
	var g := float(t["gleuf"]) * 0.62
	var van := px + g if breed else c.position.x + 5.0
	var tot := c.end.x - 5.0 if breed else px - g
	return Rect2(van, c.position.y + 1.0, tot - van, c.size.y - 2.0)

static func _lamp_r(t: Dictionary) -> float:
	var c: Rect2 = t["cellen"][0]
	return minf(c.size.y * 0.42, (c.size.x - float(t["gleuf"]) * 1.5) * 0.36)

## Which tower the question is about.
func _actief() -> int:
	return clampi(int(p.get("stap", 0)), 0, 2)

func _doelen(_v: Rect2) -> Array:
	var uit: Array = []
	if str(p.get("fase", "")) != "vraag" or int(p.get("stap", 0)) < 1:
		return uit
	var m := _maten()
	var t: Dictionary = m["torens"][_actief()]
	for j in LAMPEN:
		uit.append({"id": "lamp%d" % (j + 1), "waarde": j + 1, "vak": t["cellen"][j]})
	# play: the bell of a tower that is done rings once more
	for i in p.get("bel", []):
		var b: Dictionary = m["torens"][int(i)]
		var r := float(b["bel_r"])
		uit.append({"id": "bel%d" % int(i), "waarde": "bel%d" % int(i),
			"vak": Rect2((b["bel"] as Vector2) - Vector2(26.0, maxf(14.0, r)), Vector2(52.0, maxf(28.0, r * 2.0)))})
	return uit

# ---------------------------------------------------------------------- de films

## Play `soort` ("slag", "tel", "mis", "schud") on tower `toren` up to lamp `k`.
func speel(soort: String, toren: int, k: int) -> void:
	_film = {"soort": soort, "toren": toren, "k": k, "momenten": _momenten(soort, toren, k)}
	_t = 0.0
	_gehoord = 0
	queue_redraw()

func duur() -> float:
	return 0.0 if _film.is_empty() else film_duur(str(_film["soort"]), int(_film["k"]))

## What is left of the running film, and is it the payoff of tower `i`?
func rest() -> float:
	return maxf(0.0, duur() - _t)

func viert(i: int) -> bool:
	return not _film.is_empty() and int(_film["toren"]) == i and str(_film["soort"]) in ["slag", "tel"]

static func film_duur(soort: String, k: int) -> float:
	match soort:
		"slag": return _bel_op(soort, k) + NAGALM
		"tel": return _bel_op(soort, k) + NAGALM
		"mis": return KLAP + MIS_OP + MIS_HANG + MIS_NEER + MIS_STOF
	return 0.5

## When lamp `j` lights, when the bell rings.
static func _lamp_op(soort: String, j: int) -> float:
	return (KLAP + VLUCHT if soort == "slag" else 0.15) + PER_LAMP * float(j - 1)

static func _bel_op(soort: String, k: int) -> float:
	return _lamp_op(soort, k) + PER_LAMP + VONK

static func _momenten(soort: String, toren: int, k: int) -> Array:
	var uit: Array = []
	match soort:
		"slag", "tel":
			if soort == "slag":
				uit.append([ZWAAI - 0.06, "zwaai", 0])
				uit.append([KLAP, "klap", 0])
			for j in range(1, k + 1):
				uit.append([_lamp_op(soort, j), "lamp", j])
			uit.append([_bel_op(soort, k), "bel", toren])
			uit.append([_bel_op(soort, k) + 0.35, "juich", toren])
		"mis":
			uit.append([ZWAAI - 0.06, "zwaai", 0])
			uit.append([KLAP, "klap", 0])
			uit.append([KLAP + MIS_OP + MIS_HANG + MIS_NEER, "plof", 0])
	return uit

func zet(params: Dictionary) -> void:
	# a film belongs to one question; its last frame stays until the next one
	if not _film.is_empty() and (int(params.get("stap", 0)) != int(p.get("stap", 0))
			or str(params.get("fase", "")) == "af"):
		_film = {}
	super(params)

func luid(i: int) -> void:
	_luid[i] = _idee
	queue_redraw()

func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_idee += delta
	if not _film.is_empty() and _t < duur() + 0.1:
		_t += delta
		var ms: Array = _film["momenten"]
		while _gehoord < ms.size() and _t >= float(ms[_gehoord][0]):
			var q: Array = ms[_gehoord]
			_gehoord += 1
			if str(q[1]) == "bel":
				_luid[int(q[2])] = _idee
			moment.emit(str(q[1]), int(q[2]))
		queue_redraw()
		return
	if not _film.is_empty() and str(_film["soort"]) in ["mis", "schud"]:
		_film = {}
		queue_redraw()
	var luidt := false
	for i in _luid:
		luidt = luidt or _idee - float(_luid[i]) < 1.6
	_tik_na -= delta
	if luidt or (World.levendig() and _tik_na <= 0.0):
		_tik_na = 0.1
		queue_redraw()

## How tower `i` stands now: {lit, tel (numbers in the lamps), puck (0 = on the
## pad … 6, 7 = the bell), hamer (1 on the pad, −1 back), klap, vonk, stof, bel}.
func _stand(i: int) -> Dictionary:
	var d: Dictionary = (p.get("torens", []) as Array)[i]
	var lit := int(d["lampen"])
	var uit := {"lit": lit, "tel": 0, "puck": float(lit), "hamer": 1.0,
		"klap": -1.0, "vonk": -1.0, "stof": -1.0, "feest": -1.0, "pose": "rust", "hup": 0.0, "groei": 0}
	if _film.is_empty() or int(_film["toren"]) != i:
		# the others look on, and hop along when the bell rings
		if not _film.is_empty() and str(_film["soort"]) in ["slag", "tel"]:
			var b := _t - _bel_op(str(_film["soort"]), int(_film["k"]))
			if b > 0.1:
				uit["pose"] = "blijA" if int(b * 5.0) % 2 == 0 else "blijB"
				uit["hup"] = absf(sin(b * 7.0 + float(i))) * maxf(0.0, 1.0 - b)
		return uit
	var k := int(_film["k"])
	var soort := str(_film["soort"])
	if soort == "schud":
		uit["schud"] = sin(_t * 46.0) * maxf(0.0, 1.0 - _t * 2.2)
		return uit
	if soort == "tel":
		var n := 0
		for j in range(1, k + 1):
			if _t >= _lamp_op(soort, j):
				n = j
		uit["tel"] = n
		uit["groei"] = n
		uit["groei_t"] = _t - _lamp_op(soort, maxi(1, n))
	else:
		# the hammer: back, down with a bang, and it stays there a moment
		if _t < ZWAAI:
			uit["hamer"] = lerpf(1.0, -1.0, ease(_t / ZWAAI, 0.5))
			uit["pose"] = "blijB"
		elif _t < KLAP:
			uit["hamer"] = lerpf(-1.0, 1.0, pow((_t - ZWAAI) / (KLAP - ZWAAI), 2.0))
			uit["pose"] = "hap1"
		else:
			uit["hamer"] = 1.0
			uit["pose"] = "hap1" if _t < KLAP + 0.16 else "kijk"
			uit["klap"] = _t - KLAP
			# the bang lifts the one who swings it
			uit["hup"] = maxf(0.0, sin(clampf((_t - KLAP) / 0.3, 0.0, 1.0) * PI)) * 0.8
	if soort == "slag":
		uit["puck"] = 0.0
		uit["lit"] = 0
		var v := (_t - KLAP - VLUCHT) / PER_LAMP + 1.0
		if _t >= KLAP:
			uit["puck"] = clampf(v if v >= 1.0 else (_t - KLAP) / VLUCHT, 0.0, float(k))
			uit["lit"] = clampi(int(floor(v)), 0, k)
			uit["vliegt"] = v < float(k)
			uit["tel"] = uit["lit"]
			uit["groei"] = uit["lit"]
			uit["groei_t"] = _t - _lamp_op(soort, maxi(1, int(uit["lit"])))
	if soort == "mis":
		var a := _t - KLAP
		if a >= 0.0 and a < MIS_OP:
			uit["puck"] = float(k) * ease(a / MIS_OP, 0.45)
			uit["vliegt"] = true
		elif a >= MIS_OP and a < MIS_OP + MIS_HANG:
			uit["puck"] = float(k)
		elif a >= MIS_OP + MIS_HANG:
			var f := (a - MIS_OP - MIS_HANG) / MIS_NEER
			uit["puck"] = float(k) * (1.0 - f * f) if f < 1.0 else 0.0
			uit["pose"] = "kijk" if f < 1.0 else "sip"
			if f >= 1.0:
				uit["stof"] = a - MIS_OP - MIS_HANG - MIS_NEER
		return uit
	var bel := _bel_op(soort, k)
	if _t >= bel - VONK and _t < bel:
		uit["vonk"] = (_t - bel + VONK) / VONK
	if _t >= bel:
		var b := _t - bel
		uit["feest"] = b
		uit["pose"] = "blijA" if int(b * 6.0) % 2 == 0 else "blijB"
		uit["hup"] = absf(sin(b * 8.0)) * maxf(0.0, 1.2 - b)
	return uit

# --------------------------------------------------------------- het tekenen

func _teken(v: Rect2) -> void:
	if (p.get("torens", []) as Array).size() < 3:
		return
	var m := _maten()
	var stil := Ui.rust_modus()
	var standen: Array = []
	for i in 3:
		standen.append(_stand(i))
	# the bang shakes the whole picture
	if not stil:
		for st in standen:
			var a := float(st["klap"])
			if a >= 0.0 and a < 0.28:
				draw_set_transform(Vector2(0.0, sin(a * 70.0) * 5.0 * (1.0 - a / 0.28)))
	_achtergrond(v, m)
	var af := str(p.get("fase", "")) == "af"
	var top := -1
	if af:
		for i in 3:
			if top < 0 or int(p["torens"][i]["lampen"]) > int(p["torens"][top]["lampen"]):
				top = i
	if not af:
		_spot(m["torens"][_actief()]["vak"])
	for i in 3:
		_toren(i, m, standen[i], af, i == top)
	_legenda(m["kop"], bool(m["zij"]))
	for i in 3:
		_dier_en_hamer(i, m, standen[i], af)
	for i in 3:
		if float(standen[i]["feest"]) >= 0.0 and not stil:
			_confetti(m["torens"][i]["bel"], float(standen[i]["feest"]), minf(v.size.x, v.size.y))
	draw_set_transform(Vector2.ZERO)

func _achtergrond(v: Rect2, m: Dictionary) -> void:
	var dek := float(m["dek"])
	draw_polygon(PackedVector2Array([v.position + Vector2(0, -8), Vector2(v.end.x, -8), Vector2(v.end.x, dek), Vector2(0, dek)]),
		PackedColorArray([NACHT_H, NACHT_H, NACHT_L, NACHT_L]))
	for j in 46:
		var x := fposmod(float(j) * 0.6180339, 1.0) * v.size.x
		var y := fposmod(float(j) * 0.7548776, 1.0) * dek * 0.8
		var aan := 0.45 + 0.35 * sin(_idee * 1.7 + float(j) * 2.1)
		var g := 1.0 + float(j % 3) * 0.6
		draw_rect(Rect2(x, y, g, g), Color(STER, aan))
	# the fair in the distance: a wheel and two tents
	var r := clampf(dek * 0.24, 40.0, 110.0)
	var wm := Vector2(v.size.x * 0.17, dek - r * 1.05)
	draw_arc(wm, r, 0.0, TAU, 40, VER, 4.0, true)
	for j in 8:
		var a := TAU * float(j) / 8.0 + _idee * 0.12
		draw_line(wm, wm + Vector2(cos(a), sin(a)) * r, VER, 2.0, true)
		draw_circle(wm + Vector2(cos(a), sin(a)) * r, r * 0.1, VER.lightened(0.08))
	for t in [[0.52, 0.30, 0.17], [0.86, 0.36, 0.24]]:
		var bx := v.size.x * float(t[0])
		var th := r * 4.0 * float(t[1])
		var tw := maxf(60.0, v.size.x * float(t[2]))
		draw_colored_polygon(PackedVector2Array([Vector2(bx - tw * 0.5, dek), Vector2(bx - tw * 0.5, dek - th * 0.45),
			Vector2(bx, dek - th), Vector2(bx + tw * 0.5, dek - th * 0.45), Vector2(bx + tw * 0.5, dek)]), VER)
		draw_line(Vector2(bx, dek - th), Vector2(bx, dek - th - 12.0), VER, 2.0)
		draw_colored_polygon(PackedVector2Array([Vector2(bx, dek - th - 12.0), Vector2(bx + 10.0, dek - th - 8.0),
			Vector2(bx, dek - th - 4.0)]), VER.lightened(0.1))
	# the deck
	draw_rect(Rect2(0, dek, v.size.x, v.size.y - dek + 8.0), DEK[0])
	var mid := v.size.x * 0.5
	for j in range(-9, 10, 2):
		var a := mid + float(j) * v.size.x * 0.07
		var b := mid + float(j) * v.size.x * 0.1
		draw_colored_polygon(PackedVector2Array([Vector2(a, dek), Vector2(a + v.size.x * 0.07, dek),
			Vector2(b + v.size.x * 0.1, v.size.y + 8.0), Vector2(b, v.size.y + 8.0)]), DEK[1])
	draw_rect(Rect2(0, dek, v.size.x, 2.5), DEK_RAND)
	# strings of lights over the sky, running
	var kop: Rect2 = m["kop"]
	var y0 := kop.position.y + 2.0
	_slinger(Vector2(-4.0, y0 + 14.0), Vector2(kop.position.x + 4.0, y0 + 8.0), 14.0)
	_slinger(Vector2(kop.end.x - 4.0, y0 + 8.0), Vector2(v.size.x + 4.0, y0 + 14.0), 14.0)

func _slinger(a: Vector2, b: Vector2, zak: float) -> void:
	var n := maxi(3, int(absf(b.x - a.x) / 17.0))
	if b.x - a.x < 20.0:
		return
	var lijn := PackedVector2Array()
	for j in n + 1:
		var f := float(j) / float(n)
		lijn.append(a.lerp(b, f) + Vector2(0.0, sin(f * PI) * zak))
	draw_polyline(lijn, Color("#0F1430"), 1.5, true)
	var loop := int(_idee * 4.0)
	for j in range(1, n):
		var kl: Color = SLINGER[j % 4]
		var aan := (j + loop) % 3 != 0
		var q := lijn[j] + Vector2(0.0, 3.0)
		if aan:
			draw_circle(q, 6.0, Color(kl, 0.22))
		draw_circle(q, 2.8, kl.lightened(0.25) if aan else kl.darkened(0.35))

## The one who is asked stands in the light; under every tower.
func _spot(vak: Rect2) -> void:
	for q in [[0.10, 0.18], [0.20, 0.34]]:
		var g := vak.size.x * float(q[0])
		var u := vak.size.x * float(q[1])
		draw_polygon(PackedVector2Array([Vector2(vak.get_center().x - g, -8.0), Vector2(vak.get_center().x + g, -8.0),
			Vector2(vak.end.x + u, vak.end.y + 24.0), Vector2(vak.position.x - u, vak.end.y + 24.0)]),
			PackedColorArray([Color(1.0, 0.86, 0.5, 0.26), Color(1.0, 0.86, 0.5, 0.26), Color(1.0, 0.86, 0.5, 0.12), Color(1.0, 0.86, 0.5, 0.12)]))

## One tower: body, rows, lamps, slot, puck, bell, ticket.
func _toren(i: int, m: Dictionary, st: Dictionary, af: bool, wint: bool) -> void:
	var t: Dictionary = m["torens"][i]
	var breed: bool = m["breed"]
	var vak: Rect2 = t["vak"]
	var fase := str(p.get("fase", ""))
	var aan_zet := i == _actief() and not af
	var klaar := bool(p["torens"][i]["klaar"])
	if wint:
		_stralen(t["bel"], float(t["bel_r"]) * 2.6)
	# the body
	paneel(vak.grow_individual(0, 0, 0, 4), TOREN_D[i], 16.0)
	paneel(vak, TOREN[i], 16.0, GOUD if aan_zet else TOREN_D[i], 3 if aan_zet else 2)
	# the slot the puck flies in, from the pad to the bell
	var px := float(t["puck_x"])
	var gb := float(t["gleuf"])
	var c1: Rect2 = t["cellen"][0]
	var c6: Rect2 = t["cellen"][LAMPEN - 1]
	paneel(Rect2(px - gb * 0.36, c6.position.y - 4.0, gb * 0.72, c1.end.y - c6.position.y + 8.0), KOKER, gb * 0.36)
	# the rows with their lamps
	var r := _lamp_r(t)
	var vraagt := aan_zet and fase == "vraag" and int(p.get("stap", 0)) > 0
	for j in range(1, LAMPEN + 1):
		paneel(_rij(t, j, breed), TOREN_L[i] if j % 2 == 0 else TOREN[i].lerp(TOREN_L[i], 0.55), 9.0)
		var q := _lamp_mid(t, j, breed)
		var aan := j <= int(st["lit"])
		var g := 1.0
		if int(st["groei"]) == j:
			g = 1.0 + 0.28 * maxf(0.0, 1.0 - float(st.get("groei_t", 1.0)) * 5.0)
		if aan and float(st["feest"]) >= 0.0:
			# the bell rang: the light runs up the tower
			g = 1.0 + 0.16 * maxf(0.0, sin(float(st["feest"]) * 11.0 - float(j) * 0.9)) * clampf(1.6 - float(st["feest"]), 0.0, 1.0)
		# while he waits for the tap a soft ring climbs along ALL the lamps
		if vraagt and _film.is_empty() and World.levendig():
			var f := fposmod(_idee * 3.2 - float(j), float(LAMPEN) + 3.0)
			if f < 1.0:
				draw_circle(q, r * 1.42, Color(LAMP_L, 0.5 * (1.0 - f)))
		_lamp(q, r * g, aan)
		if j <= int(st["tel"]):
			var zin := str(j * int(p.get("waarde", 0)))
			getal(q, zin, clampf(r * (1.0 if zin.length() < 3 else 0.78), 13.0, 34.0), INKT)
	# the puck: on its pad, on its way, or resting at the last lamp
	var ph := float(st["puck"])
	var py := _puck_y(t, ph)
	if ph > 0.05:
		if bool(st.get("vliegt", false)):
			draw_rect(Rect2(px - gb * 0.2, py, gb * 0.4, minf(gb * 1.6, _puck_y(t, 0.0) - py)), Color(GOUD_L, 0.55))
		_puck(Vector2(px, py), gb * 0.62)
	if float(st["vonk"]) >= 0.0:
		var y1 := (t["bel"] as Vector2).y
		var a := Vector2(px, lerpf(py, y1, float(st["vonk"])))
		_ster(a, gb * 0.8, GOUD_L, _idee * 9.0)
		draw_line(a, Vector2(px, py), Color(GOUD_L, 0.55), 4.0)
	# who is not asked now stands a little in the dark
	if not aan_zet and not af and not klaar:
		paneel(vak.grow(1.0), Color(NACHT_H, 0.42), 16.0)
	elif klaar and not af:
		paneel(vak.grow(1.0), Color(NACHT_H, 0.05), 16.0)
	var los := _idee - float(_luid.get(i, -9.0))
	_bel(t["bel"], float(t["bel_r"]), sin(los * 15.0) * 0.7 * exp(-los * 1.9) if los < 1.6 else 0.0, los < 0.2)
	_kaartje(t["kaart"], i, st, aan_zet, wint)

func _puck_y(t: Dictionary, hoogte: float) -> float:
	var c1: Rect2 = t["cellen"][0]
	var stap := c1.size.y + 2.0
	return c1.get_center().y - (hoogte - 1.0) * stap if hoogte >= 1.0 \
		else lerpf((t["pad"] as Vector2).y - 14.0, c1.get_center().y, clampf(hoogte, 0.0, 1.0))

func _lamp(q: Vector2, r: float, aan: bool) -> void:
	if aan:
		draw_circle(q, r * 1.5, Color(LAMP, 0.22))
		draw_circle(q, r * 1.25, Color(LAMP, 0.35))
	draw_circle(q, r * 1.1, KOKER if not aan else GOUD_D, true, -1.0, true)
	draw_circle(q, r * 0.96, LAMP if aan else LAMP_UIT, true, -1.0, true)
	draw_circle(q + Vector2(-r * 0.12, -r * 0.14), r * 0.72, LAMP.lerp(LAMP_L, 0.55) if aan else LAMP_UIT.lerp(LAMP_UIT_L, 0.6), true, -1.0, true)
	draw_circle(q + Vector2(-r * 0.36, -r * 0.42), r * 0.17, Color(1, 1, 1, 0.9 if aan else 0.45), true, -1.0, true)

func _puck(q: Vector2, r: float) -> void:
	draw_circle(q + Vector2(0, r * 0.2), r, ROOD_D, true, -1.0, true)
	draw_circle(q, r, ROOD, true, -1.0, true)
	draw_circle(q, r * 0.62, GOUD, true, -1.0, true)
	draw_circle(q + Vector2(-r * 0.2, -r * 0.24), r * 0.2, Color(1, 1, 1, 0.85), true, -1.0, true)

func _bel(q: Vector2, r: float, hoek: float, flits: bool) -> void:
	var top := q - Vector2(0.0, r * 0.95)
	var g := func(x: float, y: float) -> Vector2: return top + Vector2(x, y).rotated(hoek) * r
	if flits:
		draw_circle(q, r * 1.9, Color(GOUD_L, 0.55))
	# the clapper swings the other way
	draw_circle(top + Vector2(-hoek * r * 0.5, r * 1.78), r * 0.24, GOUD_D, true, -1.0, true)
	draw_colored_polygon(PackedVector2Array([g.call(-0.28, 0.12), g.call(0.28, 0.12), g.call(0.56, 0.5), g.call(0.68, 1.1),
		g.call(0.98, 1.5), g.call(0.98, 1.68), g.call(-0.98, 1.68), g.call(-0.98, 1.5), g.call(-0.68, 1.1), g.call(-0.56, 0.5)]), GOUD)
	draw_colored_polygon(PackedVector2Array([g.call(-0.2, 0.2), g.call(-0.02, 0.2), g.call(-0.24, 0.62), g.call(-0.36, 1.2),
		g.call(-0.6, 1.2), g.call(-0.44, 0.56)]), GOUD_L)
	draw_line(g.call(-0.94, 1.55), g.call(0.94, 1.55), GOUD_D, maxf(2.0, r * 0.14), true)
	draw_circle(top, r * 0.2, GOUD_D, true, -1.0, true)

## A tower's ticket: its points, or what the child has to find out.
func _kaartje(k: Rect2, i: int, st: Dictionary, aan_zet: bool, wint: bool) -> void:
	k.position.x += float(st.get("schud", 0.0)) * 7.0
	var n := int(p["torens"][i]["punten"])
	paneel(k.grow_individual(0, 0, 0, 2), Color(0, 0, 0, 0.22), 7.0)
	if float(st["feest"]) >= 0.0:
		k = k.grow(3.0 * maxf(0.0, sin(float(st["feest"]) * 9.0)) * clampf(1.4 - float(st["feest"]), 0.0, 1.0))
	paneel(k, GOUD_L if wint or float(st["feest"]) >= 0.0 else PAPIER, 7.0, GOUD if aan_zet or wint else PAPIER_D, 2)
	for x in [k.position.x, k.end.x]:
		draw_circle(Vector2(x, k.get_center().y), k.size.y * 0.13, TOREN_D[i], true, -1.0, true)
	var zin := "?" if n < 0 else str(n)
	var maat := clampf(k.size.y * 0.78, 18.0, 38.0)
	if n < 0 and aan_zet and World.levendig():
		maat *= 1.0 + 0.08 * sin(_idee * 5.0)
	getal(k.get_center(), zin, maat, ROOD_D if n < 0 else INKT)
	if wint:
		# the highest tower of the graph: a crown on both sides of its points
		var ruim := (k.size.x - tekst_breed(zin, maat)) * 0.5 - k.size.y * 0.13
		var r := minf(k.size.y * 0.32, ruim * 0.36)
		for x in [k.position.x + k.size.y * 0.13 + ruim * 0.5, k.end.x - k.size.y * 0.13 - ruim * 0.5]:
			_kroon(Vector2(x, k.get_center().y), r)

func _kroon(q: Vector2, r: float) -> void:
	draw_colored_polygon(PackedVector2Array([q + Vector2(-r, r * 0.7), q + Vector2(-r, -r * 0.5), q + Vector2(-r * 0.45, r * 0.05),
		q + Vector2(0, -r * 0.85), q + Vector2(r * 0.45, r * 0.05), q + Vector2(r, -r * 0.5), q + Vector2(r, r * 0.7)]), GOUD_D)
	for x in [-1.0, 0.0, 1.0]:
		draw_circle(q + Vector2(x * r, -r * (0.85 if x == 0.0 else 0.5)), r * 0.2, ROOD, true, -1.0, true)

## The legend of the graph: one lamp = so many points.
func _legenda(r: Rect2, zij: bool) -> void:
	var n := int(p.get("waarde", 0))
	if zij:
		for x in [r.position.x + r.size.x * 0.25, r.position.x + r.size.x * 0.75]:
			draw_line(Vector2(x, -8.0), Vector2(x, r.position.y + 4.0), Color("#0F1430"), 2.0)
	paneel(r.grow_individual(0, 0, 0, 3), Color(0, 0, 0, 0.25), 12.0)
	paneel(r, PAPIER, 12.0, GOUD, 3)
	var zin := "= %d" % n
	if zij:
		var h := r.size.y
		var m1 := minf(h * 0.36, 30.0)
		var b := h * 0.17
		var breed := b * 2.4 + 6.0 + tekst_breed(zin, m1)
		if breed > r.size.x - 18.0:
			var f := (r.size.x - 18.0) / breed
			m1 = maxf(18.0, m1 * f)
			b *= f
			breed = b * 2.4 + 6.0 + tekst_breed(zin, m1)
		var x := r.get_center().x - breed * 0.5
		_lamp(Vector2(x + b * 1.2, r.position.y + h * 0.36), b, true)
		getal(Vector2(x + b * 2.4 + 6.0 + tekst_breed(zin, m1) * 0.5, r.position.y + h * 0.36), zin, m1, INKT)
		tekst(Vector2(r.get_center().x, r.position.y + h * 0.75), "punten", clampf(h * 0.2, 14.0, 20.0), INKT)
		return
	var maat := clampf(r.size.y * 0.72, 18.0, 34.0)
	var klein := clampf(maat * 0.72, 14.0, 24.0)
	var lr := r.size.y * 0.33
	var ln := tekst_breed(zin, maat)
	var lp := tekst_breed("punten", klein)
	var x := r.get_center().x - (lr * 2.3 + 8.0 + ln + 6.0 + lp) * 0.5
	_lamp(Vector2(x + lr * 1.15, r.get_center().y), lr, true)
	x += lr * 2.3 + 8.0
	getal(Vector2(x + ln * 0.5, r.get_center().y), zin, maat, INKT)
	tekst(Vector2(x + ln + 6.0 + lp * 0.5, r.get_center().y + (maat - klein) * 0.16 + maat * 0.05), "punten", klein, INKT)

## The animal of the tower, his hammer and the pad.
func _dier_en_hamer(i: int, m: Dictionary, st: Dictionary, af: bool) -> void:
	var t: Dictionary = m["torens"][i]
	var h := float(t["dier_h"])
	var voet: Vector2 = t["voet"]
	var pad: Vector2 = t["pad"]
	var pose := str(st["pose"])
	var hup := float(st["hup"])
	if af:
		pose = "blijA" if int(_idee * 4.0 + float(i)) % 2 == 0 else "blijB"
		hup = absf(sin(_idee * 5.0 + float(i) * 1.1)) * 0.5 if World.levendig() else 0.0
	# the pad gives way under the hammer
	var a := float(st["klap"])
	var plat := 0.45 if a >= 0.0 and a < 0.12 else 1.0
	var pb := clampf(h * 0.22, 11.0, 26.0)
	draw_colored_polygon(_ovaal(Vector2(voet.x, voet.y - 1.0), h * 0.42, h * 0.07), Color(0, 0, 0, 0.2))
	paneel(Rect2(pad.x - pb * 1.15, pad.y - pb * 0.42, pb * 2.3, pb * 0.55), KOKER, 4.0)
	paneel(Rect2(pad.x - pb * 0.85, pad.y - pb * 0.42 - pb * 0.55 * plat, pb * 1.7, pb * 0.6 * plat + 2.0), ROOD, pb * 0.3, ROOD_D, 1)
	var slag := pad + Vector2(-pb * 0.1, -pb * 0.42 - pb * 0.55 * plat - pb * 0.3)
	dier(str((p["wie"] as Array)[i]), voet - Vector2(0.0, hup * h * 0.24), h, pose)
	# the hammer turns round his front paw
	var spil := voet + Vector2(h * 0.24, -h * 0.34 - hup * h * 0.24)
	var lang := (slag - spil).length()
	var neer := (slag - spil).angle()
	var terug := deg_to_rad(-158.0)
	var hs := float(st["hamer"])
	# 1 = its head on the pad (at rest and after the bang), −1 = far back over him
	var hoek := lerpf(terug, neer, (hs + 1.0) * 0.5)
	_hamer(spil, hoek, lang, h)
	if a >= 0.0 and a < 0.2:
		_ster(slag, h * (0.45 + a * 2.0), GOUD_L, 0.3)
		_ster(slag, h * (0.25 + a * 1.4), Color.WHITE, 0.9)
	var s := float(st["stof"])
	if s >= 0.0:
		for j in 6:
			var w := (float(j) - 2.5) / 2.5
			var q := pad + Vector2(w * h * (0.18 + s * 0.9), -h * (0.12 + s * 0.5 * (1.0 - absf(w) * 0.5)))
			draw_circle(q, h * (0.11 + s * 0.22) * (1.0 - absf(w) * 0.3), Color(1, 1, 1, maxf(0.0, 0.85 - s * 1.9)))

func _hamer(spil: Vector2, hoek: float, lang: float, h: float) -> void:
	var r := Vector2.from_angle(hoek)
	var kop := spil + r * lang
	var dwars := r.orthogonal()
	draw_line(spil - r * h * 0.12, kop, HOUT_D, maxf(4.0, h * 0.1), true)
	draw_line(spil - r * h * 0.12, kop, HOUT, maxf(2.0, h * 0.055), true)
	var hl := h * 0.24
	var hb := h * 0.15
	var vier := func(l: float, b: float, van := -1.0, tot := 1.0) -> PackedVector2Array:
		return PackedVector2Array([kop + dwars * l * van - r * b, kop + dwars * l * tot - r * b,
			kop + dwars * l * tot + r * b, kop + dwars * l * van + r * b])
	draw_colored_polygon(vier.call(hl + 1.5, hb + 1.5), ROOD_D)
	draw_colored_polygon(vier.call(hl, hb), ROOD)
	draw_colored_polygon(vier.call(hl, hb, -1.0, -0.62), GOUD)
	draw_colored_polygon(vier.call(hl, hb, 0.62, 1.0), GOUD)

func _ovaal(q: Vector2, rx: float, ry: float) -> PackedVector2Array:
	var uit := PackedVector2Array()
	for j in 18:
		var a := TAU * float(j) / 18.0
		uit.append(q + Vector2(cos(a) * rx, sin(a) * ry))
	return uit

func _ster(q: Vector2, r: float, kl: Color, draai: float) -> void:
	var v := PackedVector2Array()
	for j in 16:
		var a := draai + TAU * float(j) / 16.0
		v.append(q + Vector2(cos(a), sin(a)) * (r if j % 2 == 0 else r * 0.45))
	draw_colored_polygon(v, kl)

## The best one of the three stands in rays.
func _stralen(q: Vector2, r: float) -> void:
	for j in 10:
		var a := TAU * float(j) / 10.0 + _idee * 0.5
		draw_colored_polygon(PackedVector2Array([q, q + Vector2.from_angle(a - 0.14) * r, q + Vector2.from_angle(a + 0.14) * r]),
			Color(GOUD_L, 0.42))

## Paper out of the bell: thrown up, turning, coming down.
func _confetti(q: Vector2, t: float, maat: float) -> void:
	if t > NAGALM + 0.4:
		return
	for j in 44:
		var a := -PI * (0.08 + 0.84 * fposmod(float(j) * 0.618, 1.0))
		var v := maat * (0.45 + 0.5 * fposmod(float(j) * 0.7548776, 1.0))
		var pt := q + Vector2(cos(a) * v * t * 0.8, sin(a) * v * t * 0.75 + maat * 0.72 * t * t)
		var kl: Color = SLINGER[j % 4]
		var b := absf(sin(t * 9.0 + float(j))) * 5.0 + 1.6
		draw_rect(Rect2(pt - Vector2(4.0, b * 0.5), Vector2(8.0, b)), Color(kl, clampf((NAGALM + 0.4 - t) * 2.0, 0.0, 1.0)))
