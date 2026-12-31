class_name UitstapBord
extends BordVlak
## Wie stapt uit? — the lift from the front, cut open: the red cabin stands still
## in the picture and the SHAFT slides past it.  Over the cabin the next landing with
## its doors shut and its plate dark, under it the plate of the one before.  Each
## passenger stands in a column of his own (the thing to tap, `_doelen`) over the key
## tag that hangs on the gate.
##
## `p` (the turn, from `spel.gd:bord_params`): reizigers, passagiers, decors, stap,
## fase.  `film` (what moves, a Dictionary shared with the game, empty = at rest):
##   rit        where the lift is: i = under landing i, i + 0.5 = in front of it
##   k          the landing it is busy with; open, vlieg, uit, juich: 0..1 its doors,
##              the tag that flies to the plate, the animal that steps out, his party
##   tegen      0..1 the counterweight comes by, the mechanic on top of it
##   overzicht  0..1 the whole hotel at once: four doors from low to high
##   val, luik, golf   the empty cabin drops, the hatch, the wave of the four animals
##   mis        {j, t}: passenger j bumps his head
## Nothing here says which number is the lowest: the plate stays dark until the
## animal stands there.

const LAK := Color("#D8544B")
const LAK_D := Color("#B23F3B")
const LAK_L := Color("#EE7B6C")
const MESSING := Color("#EDB84A")
const MESSING_D := Color("#B9822A")
const MESSING_L := Color("#FFE19A")
const HOUT := Color("#F6E2BE")
const HOUT_D := Color("#E4C594")
const STAAL := Color("#7FA9B2")
const STAAL_D := Color("#5B8792")
const STAAL_L := Color("#A9CCD1")
const ROTS := Color("#352E4C")
const ROTS_D := Color("#2A2440")
const ROTS_L := Color("#443B60")
const INKT := Color("#4A3B33")
const PAPIER := Color("#FFFDF6")
const DOF := Color("#4B4560")            ## a plate without a number
const LICHT := Color("#FFE28C")
const BEHANG := [Color("#F7CDB5"), Color("#BFE0CE"), Color("#C6D5F0"), Color("#E6CDEB")]
const FEEST_KL := [Color("#F2657A"), Color("#F6CB45"), Color("#66B8E8"), Color("#7CC97F"), Color("#B58BE0")]

var film: Dictionary = {}
var _tijd := 0.0
var _beeldje := -1

func _process(delta: float) -> void:
	if not World.levendig() or p.is_empty():
		return
	_tijd = fmod(_tijd + delta, 600.0)
	var nu := int(_tijd * 8.0)
	if nu != _beeldje:
		_beeldje = nu
		queue_redraw()

## The numbers in the hotel's bold letter.
func letter() -> Font:
	return UiThema.laad_font(true)

## ... with the DIGITS in the middle: the base centres the whole line, whose height
## is that of the pictogram font behind it.
func tekst(mid: Vector2, zin: String, maat: float, kl: Color, omlijn := Color.TRANSPARENT) -> void:
	var f := letter()
	var m := int(maxf(12.0, maat))
	super(mid + Vector2(0, float(m) * 0.355 - (f.get_ascent(m) - f.get_descent(m)) * 0.5), zin, maat, kl, omlijn)

func _f(wat: String, anders := 0.0) -> float:
	return float(film.get(wat, anders))

func stap() -> int:
	return int(p.get("stap", 0))

## Where the lift is (see `film.rit`).
func rit() -> float:
	return _f("rit", float(stap()))

# ----------------------------------------------------------------- de maten

## Everything the picture is laid out from, out of its size alone.
func maten() -> Dictionary:
	var w := size.x
	var h := size.y
	var hc := floorf(h * 0.49)                              # the cabin
	var voet := floorf(h * 0.115)                           # what shows under it
	var kolom := minf((w - 16.0) / 4.0, maxf(92.0, hc * 0.52))
	var wc := kolom * 4.0 + 10.0
	var c := Rect2(floorf((w - wc) * 0.5), h - voet - hc, wc, hc)
	var hd := floorf(hc * 0.53)                             # a door, and its plate
	var hp := clampf(hc * 0.2, 26.0, 54.0)
	return {"c": c, "hc": hc, "kolom": kolom, "hd": hd, "wd": minf(wc * 0.42, hd * 1.5), "hp": hp,
		"hek": hek_van(hc), "dak": floorf(hc * 0.14), "etage": hd + hp + 10.0,
		"stap": hc + hd + hp + 18.0}

## The gate with the tags: high enough for a number of 18 units, also in the low
## picture of a phone on its side.
static func hek_van(hc: float) -> float:
	return floorf(clampf(hc * 0.30, minf(38.0, hc * 0.45), hc * 0.45))

## The floor of landing `k` on the glass now.
func vloer_y(m: Dictionary, k: int) -> float:
	var c: Rect2 = m["c"]
	var s := rit()
	var i := floorf(s)
	var f := s - i
	var haak: float = c.size.y - float(m["hek"]) + 4.0       # as far as the roof is from the floor
	var af: float = i * float(m["stap"])
	if f <= 0.5:
		af += haak * f * 2.0
	else:
		af += lerpf(haak, float(m["stap"]), f * 2.0 - 1.0)
	return c.position.y + af - float(k) * float(m["stap"])

func deur_vak(m: Dictionary, k: int) -> Rect2:
	var c: Rect2 = m["c"]
	return Rect2(c.get_center().x - float(m["wd"]) * 0.5, vloer_y(m, k) - float(m["hd"]), float(m["wd"]), float(m["hd"]))

func plaat_vak(m: Dictionary, k: int) -> Rect2:
	var d := deur_vak(m, k)
	var b := maxf(74.0, float(m["hp"]) * 2.1)
	return Rect2(d.get_center().x - b * 0.5, d.position.y - float(m["hp"]) - 3.0, b, float(m["hp"]))

## Is the picture a lying one?  Then the four doors of the end stand as a staircase.
func ligt() -> bool:
	return size.x > size.y * 1.65

## The whole hotel at once: shaft on the left, then a door and a plate per floor.
func hotel_schacht() -> Rect2:
	var b := clampf(size.x * 0.21, 62.0, 110.0)
	return Rect2(8, 6, b, size.y - 12)

func hotel_deur(k: int) -> Rect2:
	var s := hotel_schacht()
	if ligt():
		var cel := (size.x - s.end.x - 16.0) / 4.0
		var h := size.y * 0.5
		var ruimte := size.y - 14.0 - h - 34.0
		return Rect2(s.end.x + 10.0 + cel * float(k) + cel * 0.05, size.y - 10.0 - h - ruimte * float(k) / 3.0,
			minf(cel * 0.88, h * 1.5), h)
	var rij := (size.y - 16.0) / 4.0
	return Rect2(s.end.x + 12.0, size.y - 10.0 - rij * float(k) - (rij - 12.0), size.x * 0.44, rij - 12.0)

func hotel_plaat(k: int) -> Rect2:
	var d := hotel_deur(k)
	if ligt():
		return Rect2(d.get_center().x - 38.0, d.position.y - 32.0, 76.0, 29.0)
	var x := d.end.x + 10.0
	var hp := minf(48.0, d.size.y * 0.62)
	return Rect2(x, d.end.y - hp - (d.size.y - hp) * 0.5, size.x - x - 10.0, hp)

static func _mix(a: Rect2, b: Rect2, t: float) -> Rect2:
	return Rect2(a.position.lerp(b.position, t), a.size.lerp(b.size, t))

# --------------------------------------------------------------- de reizigers

func reizigers() -> Array:
	return (p.get("beurt", {}) as Dictionary).get("reizigers", [])

## The place of passenger `j` in the row from low to high: his floor.
func verdieping(j: int) -> int:
	var rij := UitstapBeurt.volgorde(reizigers())
	return rij.find(int(reizigers()[j]["w"]))

func wie_op(k: int) -> int:
	for j in reizigers().size():
		if verdieping(j) == k:
			return j
	return 0

## How many have stepped out for good (their landing carries them now).
func uitgestapt() -> int:
	if str(p.get("fase", "")) == "af":
		return 4
	return maxi(stap(), int(film.get("klaar", 0)))

## Who is still in the cabin, in the order they stand.
func binnen() -> Array:
	var uit: Array = []
	for j in reizigers().size():
		if verdieping(j) >= uitgestapt():
			uit.append(j)
	return uit

func _kolom(m: Dictionary, j: int, wie: Array) -> float:
	var c: Rect2 = m["c"]
	return c.get_center().x + (float(wie.find(j)) - float(wie.size() - 1) * 0.5) * _kolom_breed(m, wie.size())

func _kolom_breed(m: Dictionary, n: int) -> float:
	return minf((float((m["c"] as Rect2).size.x) - 10.0) / float(maxi(1, n)), float(m["kolom"]) * 1.35)

## The middle of the column of passenger `j` on the glass: there his tag hangs.
## While the lift goes on, the columns of who are left spread out.
func kolom_x(m: Dictionary, j: int) -> float:
	var wie := binnen()
	var x := _kolom(m, j, wie)
	if _f("opzij") > 0.0 and int(film.get("k", -1)) < 0:
		var met := []
		for q in reizigers().size():
			if verdieping(q) >= uitgestapt() - 1:
				met.append(q)
		x = lerpf(x, _kolom(m, j, met), _f("opzij"))
	elif int(film.get("k", -1)) >= 0 and uitgestapt() > int(film["k"]):
		var met2 := wie.duplicate()
		for q in reizigers().size():
			if verdieping(q) == int(film["k"]):
				met2.append(q)
		met2.sort()
		x = _kolom(m, j, met2)
	return x

## Fewer animals, more room for each: how much larger they and their tags are now.
func groei() -> float:
	var n := binnen().size()
	var k := int(film.get("k", -1))
	if k >= 0 and uitgestapt() > k:
		n += 1                               # the one who just got out: nothing jumps yet
	var maat: float = [1.32, 1.32, 1.32, 1.14, 1.0][clampi(n, 0, 4)]
	if k < 0 and _f("opzij") > 0.0:
		maat = lerpf(maat, [1.32, 1.32, 1.32, 1.14, 1.0][clampi(n + 1, 0, 4)], _f("opzij"))
	return maat

## Where he stands himself: they make room for the one who gets out.
func dier_x(m: Dictionary, j: int) -> float:
	var x := kolom_x(m, j)
	var opzij := _f("opzij")
	if opzij <= 0.0:
		return x
	var k := int(film.get("k", -1))
	var rest := binnen().filter(func(q: int) -> bool: return verdieping(q) != k)
	var ri := rest.find(j)
	if ri < 0:
		return x
	var c: Rect2 = m["c"]
	var links := ceili(rest.size() / 2.0)
	var vrij := (c.size.x - float(m["wd"])) * 0.5
	var kant := ri < links
	var stuk := (float(ri if kant else ri - links) + 0.5) / float(maxi(1, links if kant else rest.size() - links)) * vrij
	# inside the posts, whoever stands at the edge
	var rand := float(m["kolom"]) * 0.5 * AAN_DE_KANT + 6.0
	return lerpf(x, clampf(c.position.x + stuk if kant else c.end.x - vrij + stuk, c.position.x + rand, c.end.x - rand), opzij)

## Who waits beside an open door makes himself a little smaller.
const AAN_DE_KANT := 0.86

func _doelen(_v: Rect2) -> Array:
	var uit: Array = []
	if str(p.get("fase", "")) != "vraag" or reizigers().is_empty():
		return uit
	var m := maten()
	var c: Rect2 = m["c"]
	var wie := binnen()
	var b := _kolom_breed(m, wie.size())
	for j in wie:
		var x := _kolom(m, j, wie)
		uit.append({"id": "r%d" % j, "waarde": int(reizigers()[j]["w"]),
			"vak": Rect2(x - b * 0.5 + 1.5, c.position.y + float(m["dak"]) + 2.0, b - 3.0, c.size.y - float(m["dak"]) - 4.0)})
	uit.append({"id": "bel", "vak": bel_vak(m)})
	return uit

## The bell on the roof of the cabin: only for fun.
func bel_vak(m: Dictionary) -> Rect2:
	var c: Rect2 = m["c"]
	var h := maxf(28.0, float(m["dak"]))
	return Rect2(c.get_center().x - 26.0, c.position.y + float(m["dak"]) - h, 52.0, h)

# ----------------------------------------------------------------- het tekenen

func _teken(v: Rect2) -> void:
	if reizigers().is_empty():
		return
	var ov := 1.0 if str(p.get("fase", "")) == "af" else _f("overzicht")
	var m := maten()
	var c: Rect2 = m["c"]
	if ov < 1.0:
		_schacht(v, m)
		for k in 4:
			_overloop(m, k)
			_muizenhol(m, k)
		_tegenwicht(m)
		_kabels(m)
	if ov > 0.0:
		_hotel(v, ov)
	for k in 4:
		var d := _mix(deur_vak(m, k), hotel_deur(k), ov)
		if d.end.y < -4.0 or d.position.y > v.size.y + 4.0:
			continue
		_deur(k, d)
	var hc := _mix(c, _val_vak(), ov)
	if ov >= 1.0 and _f("luik", 1.0) > 0.0:
		_monteur(Vector2(hc.get_center().x, hc.position.y + hc.size.y * 0.16), hc.size.x * 0.86,
			_f("luik", 1.0) if str(p.get("fase", "")) != "af" else 1.0)
	# a plate hangs in front of the roof while the lift stands at its door, and goes
	# down BEHIND the cabin, never over the tags
	for voor in [false, true]:
		for k in 4:
			var q := _mix(plaat_vak(m, k), hotel_plaat(k), ov)
			var ervoor: bool = ov > 0.0 or q.position.y < c.position.y + float(m["dak"])
			if ervoor == voor and q.end.y > -4.0 and q.position.y < v.size.y + 4.0:
				_plaat_met_getal(k, q)
		if not voor:
			_cabine(hc, m, ov)
	if ov <= 0.0:
		_vliegend_kaartje(m)
	_confetti(m, ov)

## The dark of the shaft: rock, and beams that slide past.
func _schacht(v: Rect2, m: Dictionary) -> void:
	draw_rect(v, ROTS_D)
	var stap_h: float = float(m["stap"]) * 0.25
	var y0 := fposmod(vloer_y(m, 0), stap_h)
	var i0 := int(floorf((vloer_y(m, 0) - y0) / stap_h))
	for q in range(-1, int(v.size.y / stap_h) + 2):
		var y := y0 + float(q) * stap_h
		var nr := q - i0
		for b in 5:
			var x := fposmod(float((nr * 73 + b * 151) % 397) / 397.0, 1.0) * v.size.x
			var r := stap_h * (0.22 + 0.05 * float((nr * 5 + b * 3) % 4))
			draw_colored_polygon(_bol(Vector2(x, y + stap_h * (0.2 + 0.15 * float(b % 4))), r), ROTS if (nr + b) % 3 != 0 else ROTS_L)
		draw_rect(Rect2(0, y, v.size.x, 5), Color(STAAL_D, 0.35))
	var c: Rect2 = m["c"]
	for x: float in [c.position.x - 7.0, c.end.x + 1.0]:
		draw_rect(Rect2(x, 0, 6, v.size.y), STAAL_D)
		draw_rect(Rect2(x + 1, 0, 2, v.size.y), STAAL_L)
	# the pit under the lowest floor, with its two springs
	var put := vloer_y(m, 0) + c.size.y + 16.0
	if put < v.size.y + 10.0 and _f("overzicht") <= 0.0:
		draw_rect(Rect2(0, put + 14.0, v.size.x, v.size.y), ROTS_L)
		for x: float in [c.position.x + c.size.x * 0.25, c.position.x + c.size.x * 0.75]:
			for j in 4:
				draw_line(Vector2(x - 14, put + 14.0 - j * 4.0), Vector2(x + 14, put + 11.0 - j * 4.0), MESSING, 3.0)

static func _bol(mid: Vector2, r: float, hoeken := 7) -> PackedVector2Array:
	var u := PackedVector2Array()
	for j in hoeken:
		var h := TAU * (float(j) + 0.3) / float(hoeken)
		u.append(mid + Vector2(cos(h), sin(h) * 0.86) * r)
	return u

## The landing round door `k`: wallpaper, a lamp on both sides, its floor.
func _overloop(m: Dictionary, k: int) -> void:
	var c: Rect2 = m["c"]
	var y := vloer_y(m, k)
	var h: float = m["etage"]
	if y - h > size.y or y + 12.0 < 0.0:
		return
	var kl: Color = BEHANG[k]
	var r := Rect2(c.position.x, y - h, c.size.x, h)
	draw_rect(r, kl)
	for i in range(0, int(r.size.x / 22.0) + 1):
		draw_rect(Rect2(r.position.x + float(i) * 22.0, r.position.y, minf(9.0, r.end.x - r.position.x - float(i) * 22.0), h), Color(1, 1, 1, 0.16))
	draw_rect(Rect2(r.position.x, y - h, r.size.x, 5), LAK_D)
	draw_rect(Rect2(r.position.x, y - h * 0.16, r.size.x, h * 0.16), kl.darkened(0.16))
	draw_rect(Rect2(r.position.x - 6.0, y, r.size.x + 12.0, 9), MESSING_D)
	draw_rect(Rect2(r.position.x - 6.0, y, r.size.x + 12.0, 3), MESSING_L)
	var d := deur_vak(m, k)
	var licht := _open(k) > 0.0
	for kant: float in [-1.0, 1.0]:
		var x := d.get_center().x + kant * (d.size.x * 0.5 + (c.size.x - d.size.x) * 0.25)
		var ly := y - h * 0.62
		if licht:
			draw_circle(Vector2(x, ly), h * 0.17, Color(1.0, 0.93, 0.6, 0.4))
		draw_rect(Rect2(x - 2, ly, 4, h * 0.14), MESSING_D)
		draw_colored_polygon(PackedVector2Array([Vector2(x - 11, ly + 3), Vector2(x + 11, ly + 3), Vector2(x + 7, ly - 13), Vector2(x - 7, ly - 13)]),
			LICHT if licht else Color("#FFF6E2"))
		# a pot with a plant at the foot
		if kant * (1.0 if k % 2 == 0 else -1.0) > 0.0:
			var pv := Vector2(x, y)
			for b in 5:
				draw_colored_polygon(_bol(pv + Vector2((float(b) - 2.0) * 7.0, -22.0 - 6.0 * float(b % 2)), 9.0), Color("#6FB26B") if b % 2 == 0 else Color("#8CC97E"))
			draw_colored_polygon(PackedVector2Array([pv + Vector2(-10, -17), pv + Vector2(10, -17), pv + Vector2(7, 0), pv + Vector2(-7, 0)]), Color("#D98E6A"))

## Between two floors lives a mouse, in a room of its own in the rock: you only see
## it while the lift stands at the landing under it.  At home, or on the way to the
## cheese, and it cheers along.
func _muizenhol(m: Dictionary, k: int) -> void:
	var c: Rect2 = m["c"]
	var h := float(m["hc"]) * 0.30
	var b := h * 2.3
	var r := Rect2(c.get_center().x - b * 0.5, vloer_y(m, k) - float(m["etage"]) - float(m["hc"]) * 0.16 - h, b, h)
	if r.end.y < 0.0 or r.position.y > c.position.y:
		return
	var u := h / 60.0
	paneel(r.grow(5.0 * u), ROTS_L, 22.0 * u)
	paneel(r, Color("#F9D79A"), 17.0 * u)
	draw_rect(Rect2(r.position.x + 6.0 * u, r.end.y - 10.0 * u, r.size.x - 12.0 * u, 7.0 * u), Color("#C98F5B"))
	var vloer := Vector2(r.position.x, r.end.y - 9.0 * u)
	var hup := absf(sin(_f("juich") * PI * 3.0)) * 9.0 * u if film.has("juich") else 0.0
	match k % 3:
		0:
			# a piece of cheese as large as the mouse
			var q := vloer + Vector2(82.0 * u, 0)
			draw_colored_polygon(PackedVector2Array([q, q + Vector2(38, 0) * u, q + Vector2(38, -26) * u]), Color("#F6C23E"))
			for g in [[27.0, -7.0, 3.6], [33.0, -16.0, 2.6], [15.0, -4.0, 2.4]]:
				draw_circle(q + Vector2(g[0], g[1]) * u, float(g[2]) * u, Color("#D99A22"))
			_muis(vloer + Vector2(46.0 * u, -hup), u)
		1:
			# in bed in a match box
			paneel(Rect2(vloer + Vector2(24, -17) * u, Vector2(92, 17) * u), Color("#5B93C7"), 3.0 * u)
			paneel(Rect2(vloer + Vector2(28, -24) * u, Vector2(24, 13) * u), Color.WHITE, 5.0 * u)
			_muis(vloer + Vector2(40.0 * u, -14.0 * u - hup), u)
			paneel(Rect2(vloer + Vector2(50, -22) * u, Vector2(64, 15) * u), Color("#F2A7C0"), 6.0 * u)
		_:
			# at a table made of a reel of thread, with a lamp over it
			draw_line(Vector2(vloer.x + 92.0 * u, r.position.y), vloer + Vector2(92, -40) * u, INKT, 1.5)
			draw_colored_polygon(PackedVector2Array([vloer + Vector2(82, -34) * u, vloer + Vector2(102, -34) * u, vloer + Vector2(96, -42) * u, vloer + Vector2(88, -42) * u]), LAK)
			paneel(Rect2(vloer + Vector2(80, -17) * u, Vector2(24, 4) * u), Color("#B98F62"), 2.0)
			paneel(Rect2(vloer + Vector2(84, -14) * u, Vector2(16, 14) * u), Color("#66B8E8"), 2.0)
			paneel(Rect2(vloer + Vector2(87, -25) * u, Vector2(9, 8) * u), Color.WHITE, 2.0)
			_muis(vloer + Vector2(56.0 * u, -hup), u)

func _muis(voet: Vector2, u: float) -> void:
	var grijs := Color("#9A93A8")
	var roze := Color("#F4B6C6")
	draw_arc(voet + Vector2(-14, -8) * u, 9.0 * u, PI * 0.5, PI * 1.35, 10, roze, 2.4 * u)
	draw_circle(voet + Vector2(0, -11) * u, 11.0 * u, grijs)
	draw_circle(voet + Vector2(11, -20) * u, 8.5 * u, grijs)
	for o in [Vector2(5, -29), Vector2(16, -30)]:
		draw_circle(voet + o * u, 5.6 * u, grijs)
		draw_circle(voet + o * u, 3.4 * u, roze)
	draw_circle(voet + Vector2(19.5, -18) * u, 2.2 * u, roze)
	var knippert := int(_tijd * 8.0) % 23 == 0
	if knippert:
		draw_rect(Rect2(voet + Vector2(11.5, -21.5) * u, Vector2(4, 1.2) * u), INKT)
	else:
		draw_circle(voet + Vector2(13.5, -21.5) * u, 1.8 * u, INKT)
	draw_circle(voet + Vector2(-4, -1.5) * u, 3.0 * u, roze)
	draw_circle(voet + Vector2(6, -1.5) * u, 3.0 * u, roze)

func _kabels(m: Dictionary) -> void:
	var c: Rect2 = m["c"]
	for kant: float in [-0.44, 0.44]:
		var x := c.get_center().x + c.size.x * kant
		draw_line(Vector2(x, 0), Vector2(x, c.position.y + 4.0), IJZER_KL, 4.0)
		var loop := fposmod(vloer_y(m, 0), 26.0)
		for q in range(-1, int(c.position.y / 26.0) + 1):
			var y := loop + float(q) * 26.0
			draw_line(Vector2(x, clampf(y, 0, c.position.y)), Vector2(x, clampf(y + 9.0, 0, c.position.y)), STAAL_L, 2.0)

const IJZER_KL := Color("#3C3852")

## The counterweight comes down as the lift goes up, and the mechanic rides on it.
func _tegenwicht(m: Dictionary) -> void:
	if not film.has("tegen") or _f("tegen") >= 1.0:
		return
	var c: Rect2 = m["c"]
	var b := clampf(c.size.y * 0.3, 40.0, 74.0)
	var x := c.end.x - b * 0.5 - 12.0
	if size.x - c.end.x > b + 14.0:
		x = c.end.x + b * 0.5 + 10.0
	var y := lerpf(-10.0, size.y + b * 2.0, _f("tegen"))
	draw_line(Vector2(x, 0), Vector2(x, y - b * 0.4), IJZER_KL, 3.0)
	_monteur(Vector2(x, y), b * 1.25, 1.0)
	paneel(Rect2(x - b * 0.5, y - 2.0, b, b * 0.62), Color("#55597A"), 5.0, IJZER_KL)
	draw_rect(Rect2(x - b * 0.5 + 3.0, y + b * 0.2, b - 6.0, 6.0), MESSING)

## The mechanic of the room: a brown fox with a yellow cap.  `op` 0..1 = how far he
## has come out of the hatch.
func _monteur(voet: Vector2, breed: float, op: float) -> void:
	var pose := "blijA" if int(_tijd * 5.0) % 2 == 0 else "blijB"
	var par := {"pak": "monteur", "vacht": "vos_bruin"}
	var rust = World.plaat("gast_vos", 6, _met_pose(par, "rust"), 0)
	var pl = World.plaat("gast_vos", 6, _met_pose(par, pose), 0)
	if rust == null or pl == null:
		return
	var f: float = breed / float(rust.w)
	_teken_plaat(pl, rust, voet + Vector2(0, float(rust.h) * f * (1.0 - op) * 0.9), f, false)

static func _met_pose(par: Dictionary, pose: String) -> Dictionary:
	var u := par.duplicate()
	u["pose"] = pose
	return u

## A plate of the baker on its feet, held by the animal's anchor so that it does
## not jump from one pose to the next.
func _teken_plaat(pl, rust, voet: Vector2, f: float, spiegel: bool) -> void:
	var mid := float(rust.dx) + float(rust.w) * 0.5
	var dx := (float(pl.dx) - mid) * f
	var y := voet.y + (float(pl.dy) - float(rust.dy) - float(rust.h)) * f
	var w := float(pl.w) * f
	var h := float(pl.h) * f
	if spiegel:
		# a negative width turns the picture round where it lies
		draw_texture_rect(pl.tex, Rect2(voet.x - dx - w, y, -w, h), false)
	else:
		draw_texture_rect(pl.tex, Rect2(voet.x + dx, y, w, h), false)

func _plaat_van(j: int, pose: String):
	var q: Dictionary = (p.get("passagiers", []) as Array)[j]
	if q.has("pak"):
		return World.plaat("gast_" + str(q["kind"]), 6, _met_pose({"pak": q["pak"], "vacht": q["vacht"]}, pose), 0)
	return Art.dier(str(q["kind"]), pose, 6, q.get("acc", []))

func _maat(rust, ruimte: Vector2) -> float:
	return minf(ruimte.x / float(rust.w), ruimte.y / float(rust.h))

func _hoogte(j: int, ruimte: Vector2) -> float:
	var rust = _plaat_van(j, "rust")
	return 0.0 if rust == null else float(rust.h) * _maat(rust, ruimte)

## Passenger `j` on his feet at `voet`, inside `ruimte` (width, height).
func _reiziger(j: int, voet: Vector2, ruimte: Vector2, pose := "rust", spiegel := false) -> void:
	var rust = _plaat_van(j, "rust")
	var pl = _plaat_van(j, pose)
	if rust == null or pl == null:
		return
	_teken_plaat(pl, rust, voet, _maat(rust, ruimte), spiegel)

# ------------------------------------------------------------------- een deur

func _open(k: int) -> float:
	if k < uitgestapt():
		return 1.0
	return _f("open") if k == int(film.get("k", -1)) else 0.0

## Has the animal of floor `k` arrived there?  0..1 while he steps out.
func _aangekomen(k: int) -> float:
	if k < uitgestapt():
		return 1.0
	return _f("uit") if k == int(film.get("k", -1)) else 0.0

## Landing door `k` in `d`: what is behind it, who stands in it, its two halves.
func _deur(k: int, d: Rect2) -> void:
	var rand := maxf(4.0, d.size.y * 0.05)
	paneel(d.grow_individual(rand, rand, rand, 0.0), MESSING_D, 8.0)
	paneel(d.grow_individual(rand - 2.0, rand - 2.0, rand - 2.0, 0.0), MESSING, 7.0)
	var open := _open(k)
	if open > 0.0:
		var hier := _aangekomen(k)
		var naam := str((p["beurt"]["decors"] as Array)[k])
		_decor(naam, d, k, false)
		if hier >= 1.0:
			var j := wie_op(k)
			var sprong := _sprong(k) * d.size.y * 0.16
			var pose := "blijA"
			if World.levendig() or not film.is_empty():
				pose = ["blijA", "blijB"][int(_tijd * 4.0 + float(k)) % 2]
				if naam == "taart" and _f("overzicht") <= 0.0 and int(_tijd * 2.0) % 3 == 0:
					pose = "hap1"
			_reiziger(j, Vector2(d.get_center().x, d.end.y - _hoogte_in(naam, d) - sprong), _ruimte_in(d), pose)
		_decor(naam, d, k, true)
	if open < 1.0:
		var half := d.size.x * 0.5 * (1.0 - open)
		for kant in 2:
			var r := Rect2(d.position.x if kant == 0 else d.end.x - half, d.position.y, half, d.size.y)
			draw_rect(r, STAAL)
			draw_rect(Rect2(r.position.x if kant == 1 else r.end.x - 3.0, r.position.y, 3.0, r.size.y), STAAL_D)
			if half > d.size.x * 0.2:
				var mid := Vector2(r.position.x + half * 0.5 if kant == 0 else r.end.x - half * 0.5, r.position.y + r.size.y * 0.36)
				var s := minf(half * 0.27, d.size.y * 0.14)
				draw_circle(mid, s + 3.0, STAAL_D)
				draw_circle(mid, s, Color("#2F3A55"))
				draw_circle(mid + Vector2(-s * 0.3, -s * 0.35), s * 0.24, Color(1, 1, 1, 0.5))
			draw_rect(Rect2(r.position.x + 3.0, r.end.y - r.size.y * 0.2, maxf(0.0, half - 8.0), 4.0), STAAL_L)

## The four hop: as the cabin falls past them, and once more in a wave.
func _sprong(k: int) -> float:
	var u := 0.0
	if k == int(film.get("k", -1)) and film.has("juich"):
		u = maxf(u, absf(sin(_f("juich") * PI * 3.0)) * (1.0 - _f("juich") * 0.5))
	if film.has("val"):
		var s := (_f("val") - 0.12 - 0.11 * float(3 - k)) / 0.3
		if s > 0.0 and s < 1.0:
			u = maxf(u, sin(s * PI))
	if film.has("golf"):
		var g := (_f("golf") - 0.16 * float(k)) / 0.4
		if g > 0.0 and g < 1.0:
			u = maxf(u, sin(g * PI))
	return u

## As large as an animal may be behind door `d`.
static func _ruimte_in(d: Rect2) -> Vector2:
	return Vector2(d.size.x * 0.8, d.size.y * 0.72)

## How far from the ground the animal stands in this room.
func _hoogte_in(naam: String, d: Rect2) -> float:
	match naam:
		"bed": return d.size.y * 0.24
		"bad": return d.size.y * 0.10
		"ballen": return d.size.y * 0.06
	return d.size.y * 0.04

## What is behind the door, in two layers: behind the animal and before it.
func _decor(naam: String, d: Rect2, k: int, voor: bool) -> void:
	var w := d.size.x
	var h := d.size.y
	var o := d.position
	match naam:
		"bed":
			if not voor:
				draw_rect(d, Color("#4C5A9A"))
				draw_circle(o + Vector2(w * 0.18, h * 0.22), h * 0.10, Color("#FFF1B8"))
				draw_circle(o + Vector2(w * 0.225, h * 0.19), h * 0.085, Color("#4C5A9A"))
				for s in [[0.45, 0.12], [0.62, 0.24], [0.86, 0.14], [0.78, 0.36], [0.08, 0.45]]:
					draw_rect(Rect2(o + Vector2(w * s[0], h * s[1]), Vector2(3, 3)), Color("#FFF1B8"))
				draw_rect(Rect2(o + Vector2(w * 0.06, h * 0.42), Vector2(w * 0.07, h * 0.58)), Color("#B98F62"))
				paneel(Rect2(o + Vector2(w * 0.1, h * 0.60), Vector2(w * 0.3, h * 0.18)), Color.WHITE, 8.0)
				paneel(Rect2(o + Vector2(w * 0.08, h * 0.72), Vector2(w * 0.86, h * 0.2)), Color("#F2A7C0"), 7.0)
			else:
				paneel(Rect2(o + Vector2(w * 0.08, h * 0.80), Vector2(w * 0.86, h * 0.12)), Color("#E58BAA"), 5.0)
				for i in 5:
					draw_circle(o + Vector2(w * (0.18 + 0.165 * float(i)), h * 0.86), h * 0.022, Color("#FFE3EC"))
				for x: float in [0.09, 0.87]:
					draw_rect(Rect2(o + Vector2(w * x, h * 0.92), Vector2(w * 0.06, h * 0.08)), Color("#B98F62"))
		"bad":
			if not voor:
				draw_rect(d, Color("#CDEBF2"))
				for i in range(1, 6):
					draw_line(o + Vector2(w * float(i) / 6.0, 0), o + Vector2(w * float(i) / 6.0, h), Color(1, 1, 1, 0.7), 2.0)
				for i in range(1, 5):
					draw_line(o + Vector2(0, h * float(i) / 5.0), o + Vector2(w, h * float(i) / 5.0), Color(1, 1, 1, 0.7), 2.0)
				draw_rect(Rect2(o + Vector2(w * 0.88, h * 0.18), Vector2(w * 0.04, h * 0.5)), Color("#8FA5B5"))
				paneel(Rect2(o + Vector2(w * 0.72, h * 0.14), Vector2(w * 0.24, h * 0.08)), Color("#8FA5B5"), 4.0)
			else:
				paneel(Rect2(o + Vector2(w * 0.06, h * 0.62), Vector2(w * 0.88, h * 0.34)), Color("#FFFDF6"), h * 0.14, Color("#BFD0D8"))
				for i in 9:
					var bx := 0.1 + 0.1 * float(i)
					draw_circle(o + Vector2(w * bx, h * (0.62 - 0.025 * float(i % 3))), h * (0.055 + 0.014 * float(i % 2)), Color(1, 1, 1, 0.95))
				for i in 4:
					var q := fposmod(_tijd * 0.35 + float(i) * 0.27, 1.0)
					draw_arc(o + Vector2(w * (0.14 + 0.23 * float(i)), h * (0.52 - 0.45 * q)), h * 0.035, 0, TAU, 10, Color("#8CC6DD"), 1.5)
				# a yellow duck on the edge
				var e := o + Vector2(w * 0.84, h * 0.58)
				draw_circle(e, h * 0.07, Color("#F6CB45"))
				draw_circle(e + Vector2(h * 0.05, -h * 0.08), h * 0.048, Color("#F6CB45"))
				draw_rect(Rect2(e + Vector2(h * 0.09, -h * 0.085), Vector2(h * 0.045, h * 0.025)), Color("#F08A3C"))
		"feest":
			if not voor:
				draw_rect(d, Color("#F7A9BF"))
				for i in 7:
					var a := o + Vector2(w * float(i) / 7.0, h * (0.06 + 0.04 * sin(float(i) * 0.9)))
					draw_colored_polygon(PackedVector2Array([a, a + Vector2(w / 7.0 - 3.0, 0), a + Vector2(w / 14.0 - 1.5, h * 0.13)]), FEEST_KL[(i + k) % 5])
				for i in 4:
					var bx: float = [0.13, 0.27, 0.74, 0.88][i]
					var by: float = [0.42, 0.30, 0.28, 0.44][i] + 0.015 * sin(_tijd * 2.0 + float(i))
					draw_line(o + Vector2(w * bx, h * by), o + Vector2(w * bx, h * 0.98), Color(1, 1, 1, 0.7), 1.5)
					draw_circle(o + Vector2(w * bx, h * by), h * 0.105, FEEST_KL[(i * 2 + k) % 5])
					draw_circle(o + Vector2(w * bx - h * 0.03, h * by - h * 0.035), h * 0.022, Color(1, 1, 1, 0.7))
		"ballen":
			if not voor:
				draw_rect(d, Color("#FBE3A1"))
				for i in 4:
					draw_rect(Rect2(o + Vector2(w * 0.25 * float(i), 0), Vector2(w * 0.125, h)), Color("#F8D884"))
				_ballen(d, k, 0.70, 0)
			else:
				_ballen(d, k, 0.80, 3)
				_ballen(d, k, 0.91, 5)
		"taart":
			if not voor:
				draw_rect(d, Color("#D9C4F0"))
				var t := o + Vector2(w * 0.77, h)
				for q in [[0.40, 0.30, Color("#F2A7C0")], [0.30, 0.24, Color("#FFF3D6")], [0.20, 0.18, Color("#F2A7C0")]]:
					t.y -= h * float(q[1])
					paneel(Rect2(t.x - w * float(q[0]) * 0.5, t.y, w * float(q[0]), h * float(q[1]) + 2.0), q[2], 4.0)
					for i in 4:
						draw_circle(Vector2(t.x - w * float(q[0]) * 0.5 + w * float(q[0]) * (float(i) + 0.5) / 4.0, t.y + 1.0), h * 0.03, Color.WHITE)
				draw_rect(Rect2(t + Vector2(-2, -h * 0.10), Vector2(4, h * 0.1)), Color("#66B8E8"))
				draw_circle(t + Vector2(0, -h * 0.13), h * 0.03, Color("#F6A623") if int(_tijd * 5.0) % 2 == 0 else Color("#F6CB45"))
		_:
			if not voor:
				draw_rect(d, Color("#BFE6C4"))
				draw_circle(o + Vector2(w * 0.82, h * 0.18), h * 0.11, Color("#F9E08A"))
				for i in 9:
					draw_colored_polygon(_bol(o + Vector2(w * (0.06 + 0.11 * float(i)), h * (0.42 - 0.12 * absf(float(i) - 4.0) * 0.4 + 0.2)), h * 0.14), Color("#7DBE78") if i % 2 == 0 else Color("#94CF8A"))
				draw_rect(Rect2(o + Vector2(0, h * 0.86), Vector2(w, h * 0.14)), Color("#8ACB7C"))
			else:
				for x: float in [0.05, 0.95]:
					for i in 4:
						var naar := Vector2((0.5 - x) * w * (0.16 + 0.12 * float(i)), -h * (0.42 - 0.09 * float(i)))
						draw_line(o + Vector2(w * x, h), o + Vector2(w * x, h) + naar, Color("#4F9A58"), maxf(3.0, h * 0.05))
				var vl := o + Vector2(w * (0.3 + 0.1 * sin(_tijd * 1.7)), h * (0.22 + 0.05 * sin(_tijd * 2.9)))
				for s: float in [-1.0, 1.0]:
					draw_circle(vl + Vector2(s * h * 0.035, 0), h * 0.04, Color("#F2657A"))
				draw_rect(Rect2(vl + Vector2(-1, -h * 0.03), Vector2(2, h * 0.07)), INKT)

func _ballen(d: Rect2, k: int, y: float, s: int) -> void:
	var r := minf(d.size.y * 0.085, d.size.x * 0.09)
	var n := maxi(3, int(d.size.x / (r * 1.9)))
	for i in n:
		draw_circle(Vector2(d.position.x + (float(i) + 0.5) * d.size.x / float(n), d.position.y + d.size.y * y + r * 0.3 * float((i + s) % 2)), r, FEEST_KL[(i * 2 + k + s) % 5])

## Does the plate over door `k` carry its number?  Only once its animal is there.
func brandt(k: int) -> bool:
	return k < uitgestapt() or (k == int(film.get("k", -1)) and _f("vlieg") >= 1.0)

## The numbers that can be read on the plates now, from the lowest floor up.
func platen() -> Array:
	var uit: Array = []
	for k in 4:
		if brandt(k):
			uit.append(int(reizigers()[wie_op(k)]["w"]))
	return uit

## The plate over door `k`: dark, or lit with its number.
func _plaat_met_getal(k: int, q: Rect2) -> void:
	var aan := brandt(k)
	paneel(q, MESSING_D, 8.0)
	paneel(q.grow(-2.5), LICHT if aan else DOF, 6.0)
	if aan:
		tekst(q.get_center(), str(int(reizigers()[wie_op(k)]["w"])), minf(q.size.y * 0.74, 38.0), INKT)
	else:
		for i in 3:
			draw_circle(q.get_center() + Vector2((float(i) - 1.0) * 13.0, 0), 2.6, Color("#6C6585"))

# ------------------------------------------------------------------ de cabine

func _cabine(c: Rect2, m: Dictionary, ov: float) -> void:
	var dak := c.size.y * 0.14
	var hek := hek_van(c.size.y)
	var paal := maxf(4.0, c.size.y * 0.035)
	var bin := Rect2(c.position.x + paal - 1.0, c.position.y + dak, c.size.x - 2.0 * paal + 2.0, c.size.y - dak - hek)
	# the back wall: two panels that slide aside in front of a door
	var weg := clampf(_f("opzij"), 0.0, 1.0) * 0.44 if ov <= 0.0 else 0.0
	var half := bin.size.x * (0.5 - weg)
	for kant in 2:
		var r := Rect2(bin.position.x if kant == 0 else bin.end.x - half, bin.position.y, half, bin.size.y + 4.0)
		draw_rect(r, HOUT)
		var n := 4
		for i in n:
			draw_rect(Rect2(r.position.x + r.size.x * (float(i) + 0.86) / float(n), r.position.y, r.size.x * 0.03, r.size.y), HOUT_D)
		draw_rect(Rect2(r.position.x, r.position.y + r.size.y * 0.62, r.size.x, maxf(2.0, c.size.y * 0.018)), LAK)
	# the lamp in the ceiling
	draw_colored_polygon(PackedVector2Array([Vector2(c.get_center().x - c.size.x * 0.14, bin.position.y), Vector2(c.get_center().x + c.size.x * 0.14, bin.position.y),
		Vector2(c.get_center().x + c.size.x * 0.3, bin.position.y + bin.size.y), Vector2(c.get_center().x - c.size.x * 0.3, bin.position.y + bin.size.y)]), Color(1.0, 0.97, 0.75, 0.28 * (1.0 - weg * 2.2)))
	if ov <= 0.0:
		_binnen_tekenen(m, bin)
	# posts, gate and roof
	for x: float in [c.position.x, c.end.x - paal]:
		draw_rect(Rect2(x, c.position.y + dak * 0.6, paal, c.size.y - dak * 0.6), MESSING)
	var gate := Rect2(c.position.x, c.end.y - hek, c.size.x, hek)
	paneel(gate, LAK, 6.0, LAK_D)
	draw_rect(Rect2(gate.position, Vector2(gate.size.x, maxf(3.0, c.size.y * 0.025))), MESSING)
	draw_rect(Rect2(gate.position.x + 3.0, gate.end.y - maxf(3.0, c.size.y * 0.03), gate.size.x - 6.0, maxf(2.0, c.size.y * 0.02)), MESSING_D)
	var schok := 0.0
	if film.has("mis"):
		var t := float(film["mis"]["t"])
		if t > 0.2 and t < 0.45:
			schok = sin((t - 0.2) / 0.25 * PI * 2.0) * 2.5
	var top := Rect2(c.position.x - 3.0, c.position.y - schok, c.size.x + 6.0, dak)
	paneel(top, LAK, 7.0, LAK_D)
	draw_rect(Rect2(top.position + Vector2(4, 3), Vector2(top.size.x - 8.0, maxf(2.0, dak * 0.14))), LAK_L)
	draw_rect(Rect2(top.position.x + 2.0, top.end.y - maxf(3.0, dak * 0.2), top.size.x - 4.0, maxf(3.0, dak * 0.2)), MESSING)
	if ov <= 0.0:
		for i in 6:
			var lx := top.position.x + top.size.x * float([0.07, 0.17, 0.27, 0.73, 0.83, 0.93][i])
			var aan := int(_tijd * 3.0 + float(i)) % 3 == 0
			draw_circle(Vector2(lx, top.position.y + dak * 0.48), clampf(dak * 0.14, 2.5, 5.0), LICHT if aan else MESSING_D)
		_bel(Rect2(bel_vak(m).position - Vector2(0, schok), bel_vak(m).size))
		_kaartjes(m)

func _bel(r: Rect2) -> void:
	var ding := _f("bel")
	var mid := Vector2(r.get_center().x, r.end.y - r.size.y * 0.2)
	var s := r.size.y * 0.52
	var scheef := sin(ding * PI * 6.0) * 0.25 * (1.0 - ding) if ding > 0.0 else 0.0
	draw_set_transform(mid, scheef)
	var klok := PackedVector2Array()
	for j in 11:
		var h := PI + PI * float(j) / 10.0
		klok.append(Vector2(cos(h) * s * 1.15, sin(h) * s))
	draw_colored_polygon(klok, MESSING)
	draw_rect(Rect2(-s * 1.4, -1.0, s * 2.8, 4.0), MESSING_D)
	draw_circle(Vector2(0, -s - 1.0), 3.0, MESSING_D)
	draw_circle(Vector2(-s * 0.4, -s * 0.5), s * 0.16, MESSING_L)
	draw_set_transform(Vector2.ZERO)

## The passengers behind the gate.
func _binnen_tekenen(m: Dictionary, bin: Rect2) -> void:
	var wie := binnen()
	var voet_y := bin.end.y + 5.0
	var ruim := Vector2(float(m["kolom"]) * 1.1 * groei(), bin.size.y * 0.86)
	var k := int(film.get("k", -1))
	for i in wie.size():
		var j: int = wie[i]
		var x := dier_x(m, j)
		var y := voet_y
		var ruimte := ruim * (1.0 if verdieping(j) == k else lerpf(1.0, AAN_DE_KANT, _f("opzij")))
		var pose := "rust"
		var spiegel := j % 2 == 1
		if verdieping(j) == k and _f("uit") > 0.0:
			# in one hop through the door
			var u := _f("uit")
			var d := deur_vak(m, k)
			ruimte = ruim.lerp(_ruimte_in(d), u)
			x = lerpf(x, d.get_center().x, smoothstep(0.0, 1.0, u))
			y = lerpf(y, d.end.y - _hoogte_in(str((p["beurt"]["decors"] as Array)[k]), d), u) - sin(u * PI) * bin.size.y * 0.2
			pose = "blijB"
		elif film.has("mis") and int(film["mis"]["j"]) == j:
			var t := float(film["mis"]["t"])
			var hoog := maxf(8.0, bin.size.y - _hoogte(j, ruimte) + 6.0)
			if t < 0.22:
				y -= hoog * sin(t / 0.22 * PI * 0.5)
				pose = "tril"
			elif t < 0.42:
				y -= hoog * (1.0 - pow((t - 0.22) / 0.2, 2.0))
				pose = "sip"
			else:
				pose = "sip"
			if t > 0.2 and t < 0.6:
				for q in 5:
					var w := (t - 0.2) / 0.4
					draw_circle(Vector2(x + (float(q) - 2.0) * (6.0 + 16.0 * w), bin.position.y + 4.0 + 10.0 * w * float(q % 2)), 5.0 * (1.0 - w), Color(1, 1, 1, 0.8))
		elif film.has("rit") and film.has("k"):
			y -= absf(sin(rit() * PI * 5.0 + float(i))) * 2.5
			pose = "tril" if int(_tijd * 4.0 + float(i)) % 2 == 0 else "rust"
		elif World.levendig():
			# waiting: a blink, a wag, a small bob, each at his own moment
			var s := fposmod(_tijd + float(j) * 1.7, 5.0)
			if s < 0.2:
				pose = "knipper"
			elif s > 3.0 and s < 4.2:
				pose = "kwispelA" if int(_tijd * 5.0) % 2 == 0 else "kwispelB"
			if _f("bel") > 0.0:
				y -= sin(clampf(_f("bel") * 2.0 - float(i) * 0.18, 0.0, 1.0) * PI) * 12.0
		_reiziger(j, Vector2(x, y), ruimte, pose, spiegel)

## The size of the writing on the tags: as large as the widest of the four allows.
func kaart_letter(m: Dictionary) -> float:
	var ruim := float(m["kolom"]) - 9.0
	var maat := minf(30.0, float(m["hek"]) * 0.5)
	for q in reizigers():
		maat = minf(maat, 40.0 * ruim / tekst_breed(str(q["tekst"]), 40.0))
	return maxf(12.0, floorf(minf(maat * groei(), float(m["hek"]) * 0.5)))

func kaart_vak(m: Dictionary, x: float) -> Rect2:
	var c: Rect2 = m["c"]
	var hek: float = m["hek"]
	var b := float(m["kolom"]) * groei() - 3.0
	return Rect2(x - b * 0.5, c.end.y - hek + hek * 0.22, b, hek * 0.62)

func _kaartjes(m: Dictionary) -> void:
	var k := int(film.get("k", -1))
	for j in binnen():
		if verdieping(j) == k and _f("vlieg") > 0.0:
			continue
		var zwaai := 0.0
		if film.has("mis") and int(film["mis"]["j"]) == j:
			var t := float(film["mis"]["t"])
			zwaai = sin(t * PI * 7.0) * 0.12 * (1.0 - t)
		_kaartje(kaart_vak(m, kolom_x(m, j)), str(reizigers()[j]["tekst"]), kaart_letter(m), zwaai)

## A key tag: a card on a brass ring.
func _kaartje(r: Rect2, zin: String, maat: float, zwaai := 0.0) -> void:
	var haak := Vector2(r.get_center().x, r.position.y - 2.0)
	draw_set_transform(haak, zwaai)
	var q := Rect2(r.position - haak, r.size)
	paneel(Rect2(q.position + Vector2(0, 2), q.size), Color(0.35, 0.12, 0.12, 0.35), 8.0)
	paneel(q, PAPIER, 8.0, MESSING)
	draw_arc(Vector2(0, -1), 5.0, 0, TAU, 14, MESSING_D, 3.0)
	tekst(q.get_center() + Vector2(0, 2), zin, maat, INKT)
	draw_set_transform(Vector2.ZERO)

## The tag flies up to the plate over the door.
func _vliegend_kaartje(m: Dictionary) -> void:
	var u := _f("vlieg")
	var k := int(film.get("k", -1))
	if k < 0 or u <= 0.0 or u >= 1.0:
		return
	var j := wie_op(k)
	var van := kaart_vak(m, kolom_x(m, j))
	var naar := plaat_vak(m, k)
	var r := _mix(van, naar, smoothstep(0.0, 1.0, u))
	r.position.x += sin(u * PI) * 24.0
	_kaartje(r, str(reizigers()[j]["tekst"]), kaart_letter(m), sin(u * PI * 2.0) * 0.25)

func _confetti(m: Dictionary, ov: float) -> void:
	if not film.has("juich") or _f("juich") >= 1.0 or ov > 0.0:
		return
	var d := deur_vak(m, int(film.get("k", 0)))
	var t := _f("juich")
	for i in 26:
		var h := TAU * fposmod(float(i) * 0.381, 1.0)
		var v := Vector2(cos(h), sin(h) - 0.7) * d.size.y * (0.55 + 0.35 * float(i % 4) / 3.0)
		var q := d.get_center() + Vector2(0, -d.size.y * 0.1) + v * t + Vector2(0, d.size.y * 0.9 * t * t)
		var s := 6.0 if i % 2 == 0 else 4.5
		draw_rect(Rect2(q - Vector2(s, s) * 0.5, Vector2(s, s)), Color(FEEST_KL[i % 5], 1.0 - t * t))

# ------------------------------------------------------- het hele hotel ineens

## Where the empty cabin is in the shaft beside the four floors.
func _val_vak() -> Rect2:
	var s := hotel_schacht()
	var h := size.y * (0.34 if ligt() else 0.17)
	var boven := s.position.y + 6.0
	var onder := s.end.y - h - 12.0
	var t := 1.0 if str(p.get("fase", "")) == "af" else _f("val")
	var u := 0.0
	if t < 0.55:
		u = pow(t / 0.55, 2.0)
	else:
		var b := (t - 0.55) / 0.45
		u = 1.0 - (sin(b / 0.6 * PI) * 0.16 if b < 0.6 else sin((b - 0.6) / 0.4 * PI) * 0.05)
	return Rect2(s.position.x + 6.0, lerpf(boven, onder, u), s.size.x - 12.0, h)

## The hotel slides up over the shaft, from the lowest floor to the highest.
func _hotel(v: Rect2, ov: float) -> void:
	var zicht := Rect2(0, v.size.y * (1.0 - smoothstep(0.0, 0.85, ov)), v.size.x, v.size.y)
	draw_rect(zicht.intersection(v), Color("#F3DDC0"))
	var s := hotel_schacht()
	paneel(s.grow(2.0).intersection(zicht), MESSING_D, 8.0)
	paneel(s.grow(-1.0).intersection(zicht), ROTS, 7.0)
	if ov >= 1.0:
		draw_line(Vector2(s.get_center().x, s.position.y), Vector2(s.get_center().x, _val_vak().position.y + 4.0), STAAL_L, 2.5)
	for j in 4:
		draw_line(Vector2(s.get_center().x - 13, s.end.y - 3.0 - j * 3.0), Vector2(s.get_center().x + 13, s.end.y - 5.0 - j * 3.0), MESSING, 2.0)
	for k in 4:
		var d := hotel_deur(k)
		var r := Rect2(s.end.x + 4.0, d.position.y - 5.0, v.size.x - s.end.x - 8.0, d.size.y + 5.0)
		if ligt():
			r = d.merge(hotel_plaat(k)).grow_individual(8.0, 3.0, 8.0, 0.0)
			r.size.y = v.size.y - r.position.y
		if zicht.intersects(r):
			draw_rect(r.intersection(zicht), BEHANG[k])
			draw_rect(Rect2(r.position.x, d.end.y, r.size.x, 5.0).intersection(zicht), MESSING_D)
