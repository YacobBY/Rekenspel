class_name TorenklokBord
extends BordVlak
## De torenklok — the tall picture: the top of the hotel's tower.  From top to
## bottom two bells with the cuckoo's door between them, the large dial, and
## under it, built into the tower, the display of TWO WHEELS (hours, minutes)
## the child spins; beside it the bell rope with the animal of the turn.
##
## Hours are blue and minutes are pink, on the hands and on the wheels alike.
## Everything is laid out from the size of the picture (`plan`): upright a tower
## with a narrow strip of sky beside it, lying a tower with the display and the
## rope next to it.
##
## Params (`TorenklokSpel.bord_params`): uren, minuten, wiel [index, index],
## wijzer (minutes on the dial), later (the sign, 0 = none, < 0 = earlier), hemel, fase, stap,
## gast.  What moves is the board's own (`slag`, `klonk`, `vlieg`, `koek`,
## `draai`, `hang`): a film the game starts, never kept in the save.

const UUR := KamerKlokzolder.UUR_KL
const MINUUT := KamerKlokzolder.MIN_KL
const GOUD := KamerKlokzolder.MESSING
const GOUD_L := KamerKlokzolder.MESSING_L
const GOUD_D := KamerKlokzolder.MESSING_D
const INKT := Color("#54435F")
const PLAAT := Color("#FFFBEF")
const MUUR := Color("#F4DDC0")
const MUUR_L := Color("#FBEBD5")
const MUUR_D := Color("#E2C3A0")
const DAK := ArtDecor.DAK
const HOUT := Color("#8A5F45")
const HOUT_L := Color("#B78359")
const HOUT_D := Color("#6B4836")
const NACHT := Color("#27356E")
const EERDER := Color("#23877A")          ## what goes back in time: never the pink of later
const EERDER_L := Color("#DDF3EA")

const RIJ_MIN := 45.0        ## a row of a wheel is never lower than this
const VEER := 11.0           ## how eagerly a wheel runs to its row
const WORP_S := 0.16         ## a flick rolls on for this much of its speed

var _t := 0.0                ## the board's own clock
var _beeld := -1
var _pos := [NAN, NAN]       ## where the wheels stand, in rows, unwrapped
var _doel := [0.0, 0.0]
var _sleep_van := [0.0, 0.0]
var _spoor: Array = []       ## [ms, y] of the finger, for the flick
var _worp := false
var _touw_hand := 0.0        ## the rope pulled down by the finger
var _slag := -99.0           ## when the bells were struck last ...
var _slag_nr := 0
var _klonk := -99.0
var _vlucht := -99.0
var _koek := -99.0
var _weg := false            ## the pigeons flew off and are not back yet
var _hangt := false
var _loop: Array = []        ## the hands on their way: [from, to, start, seconds]
var _bordje := -99.0         ## when the sign came
var _stap := -1
var _hoog_vol := 0.0         ## the height it had while the child played
var _breed_vol := 0.0

# --------------------------------------------------------------- wat het spel zegt

func zet(params: Dictionary) -> void:
	super(params)
	var w: Array = p.get("wiel", [0, 0])
	for k in 2:
		var n := _lijst(k).size()
		var wil := float(int(w[k]))
		if n > 0 and not is_nan(_pos[k]):
			# the nearest turn of the wheel that shows this row
			wil += roundf((float(_pos[k]) - wil) / n) * n
		_doel[k] = wil
		if is_nan(_pos[k]):
			_pos[k] = wil - 2.4 if _leeft() else wil
		elif not _leeft() and not houdt(_naam(k)):
			_pos[k] = wil
	if int(p.get("stap", 0)) != _stap:
		_stap = int(p.get("stap", 0))
		_bordje = _t
		_hangt = false
		_weg = false
	if str(p.get("fase", "")) == "vraag":
		_loop = []

## The bells ring once; every stroke lifts the animal on the rope.
func slag() -> void:
	_slag = _t
	_slag_nr += 1
	queue_redraw()

## The rope was pulled and it is not that time: one dull clonk.
func klonk() -> void:
	_klonk = _t
	queue_redraw()

func vlieg() -> void:
	_vlucht = _t
	_weg = true
	queue_redraw()

func koek() -> void:
	_koek = _t
	queue_redraw()

## The hands run on from one time to the other in `s` seconds.
func draai(van: float, naar: float, s: float) -> void:
	_loop = [van, naar, _t, s if _leeft() else 0.0]
	queue_redraw()

## The animal did not let go of the rope: it dangles up there.
func hang() -> void:
	_hangt = true
	queue_redraw()

func _leeft() -> bool:
	return World.levendig()

## The clock of what drifts, twinkles and breathes: 0 with reduced motion.
func _stil() -> float:
	return _t if _leeft() else 0.0

func _process(delta: float) -> void:
	if p.is_empty():
		return
	var weer := false
	for k in 2:
		if houdt(_naam(k)) or is_nan(_pos[k]):
			continue
		var af: float = float(_doel[k]) - float(_pos[k])
		if af != 0.0:
			weer = true
			_pos[k] = _doel[k] if absf(af) < 0.012 or not _leeft() else _pos[k] + af * (1.0 - exp(-VEER * delta))
	if not houdt("touw") and _touw_hand > 0.0:
		_touw_hand = maxf(0.0, _touw_hand - delta * 260.0) if _leeft() else 0.0
		weer = true
	_t += delta
	if not _leeft():
		# nothing moves by itself, but the cuckoo goes in again
		if int(_t * 3.0) != _beeld:
			_beeld = int(_t * 3.0)
			weer = _koek > -1.0 and _t - _koek < 2.5
	else:
		var druk_: bool = _t - _slag < 2.0 or _t - _klonk < 1.6 or _t - _vlucht < 3.0 or _t - _koek < 1.8 \
			or _t - _bordje < 1.2 or not _loop.is_empty()
		if druk_ or int(_t * 12.0) != _beeld:
			_beeld = int(_t * 12.0)
			weer = true
	if weer:
		queue_redraw()

# ------------------------------------------------------------------ de wielen

func _lijst(k: int) -> Array:
	return p.get("uren" if k == 0 else "minuten", [])

static func _naam(k: int) -> String:
	return "uur" if k == 0 else "min"

func _bezig() -> bool:
	return str(p.get("fase", "")) == "vraag"

## The two outer rows of each wheel, the rope, and the cuckoo's door.  Their
## values say what a tap DOES, never what the wheels say.
func _doelen(v: Rect2) -> Array:
	if not _bezig():
		return []
	var pl := plan(v.size)
	var uit: Array = []
	for k in 2:
		var w: Rect2 = pl["wiel"][k]
		var h := w.size.y / 3.0
		uit.append({"id": _naam(k) + "_op", "waarde": -1, "vak": Rect2(w.position, Vector2(w.size.x, h))})
		uit.append({"id": _naam(k) + "_af", "waarde": 1, "vak": Rect2(w.position + Vector2(0, 2.0 * h), Vector2(w.size.x, h))})
	uit.append({"id": "touw", "waarde": "trek", "vak": pl["greep"]})
	uit.append({"id": "koekoek", "waarde": "koekoek", "vak": pl["deurtje"]})
	return uit

func _grepen(v: Rect2) -> Array:
	if not _bezig():
		return []
	var pl := plan(v.size)
	return [{"id": "uur", "vak": pl["wiel"][0], "los": true}, {"id": "min", "vak": pl["wiel"][1], "los": true},
		{"id": "touw", "vak": pl["greep"], "los": true}]

func druk(punt: Vector2) -> void:
	_spoor = []
	for k in 2:
		_sleep_van[k] = _pos[k] if not is_nan(_pos[k]) else _doel[k]
	super(punt)

func laat_los(punt: Vector2) -> void:
	_worp = true
	super(punt)
	_worp = false
	queue_redraw()

## A wheel follows the finger; let go, it rolls on a little with a flick and
## falls into a row.  The value is how many rows it turned.
func _schuif(id: String, punt: Vector2, van: Vector2):
	if id == "touw":
		_touw_hand = clampf(punt.y - van.y, 0.0, 46.0)
		queue_redraw()
		return "trek" if _touw_hand >= 24.0 or _laatste_waarde != null else null
	var k := 0 if id == "uur" else 1
	var w: Rect2 = plan(size)["wiel"][k]
	var rij := w.size.y / 3.0
	var ms := Time.get_ticks_msec()
	var weg := (punt.y - van.y) / rij
	if _worp:
		weg += _vaart(ms) * WORP_S / rij
	else:
		_spoor.append([ms, punt.y])
		while _spoor.size() > 2 and ms - int(_spoor[0][0]) > 90:
			_spoor.pop_front()
	var n := _lijst(k).size()
	weg = clampf(weg, -n * 0.5, n * 0.5)
	if not _worp:
		_pos[k] = float(_sleep_van[k]) - weg
		queue_redraw()
	# from the row the wheel stood on (or was still running to)
	var rijen := int(roundf(float(_sleep_van[k]) - weg - float(_doel[k])))
	return null if rijen == 0 and _laatste_waarde == null else rijen

## Units a second the finger still had when it let go.
func _vaart(ms: int) -> float:
	if _spoor.size() < 2:
		return 0.0
	var a: Array = _spoor[0]
	var b: Array = _spoor[_spoor.size() - 1]
	var dt := (int(b[0]) - int(a[0])) / 1000.0
	if dt < 0.012 or ms - int(b[0]) > 70:
		return 0.0
	return clampf((float(b[1]) - float(a[1])) / dt, -1400.0, 1400.0)

# ------------------------------------------------------------------- het plan

## Where everything lies, from the size alone.
static func plan(m: Vector2) -> Dictionary:
	return _staand(m) if is_staand(m) else _liggend(m)

## One tower with everything in it, also in a picture that is nearly square (an
## upright tablet); only a clearly lying one has the display beside the dial.
static func is_staand(m: Vector2) -> bool:
	return m.y > m.x * 0.8

static func _staand(m: Vector2) -> Dictionary:
	var kol := clampf(m.x * 0.25, 84.0, 128.0)
	var toren := Rect2(8.0, 0.0, m.x - kol - 14.0, m.y)
	var schermh := clampf(m.y * 0.345, 3.0 * RIJ_MIN + 20.0, 250.0)
	var r := minf(toren.size.x * 0.5 - 12.0, (m.y - schermh - 76.0 - 18.0) * 0.5)
	var top := m.y - schermh - 2.0 * r - 18.0
	var scherm := Rect2(toren.position.x + 2.0, m.y - schermh - 4.0, toren.size.x - 4.0, schermh)
	var arm := top + 8.0
	var touw := m.x - 20.0
	return _af({"toren": toren, "top": top, "r": r, "hart": Vector2(toren.get_center().x, top + 6.0 + r),
		"scherm": scherm, "arm": arm, "touw": touw,
		"zon": Vector2(m.x - kol * 0.48, arm * 0.46), "zon_r": minf(24.0, arm * 0.34),
		"bordje": Rect2(toren.end.x - 12.0, arm + 16.0, touw - 8.0 - toren.end.x + 12.0, 106.0),
		"voet": Vector2(m.x - kol * 0.56, m.y - 10.0), "dier": minf(kol * 0.98, 116.0),
		"greep": Rect2(toren.end.x + 6.0, m.y - schermh - 34.0, m.x - toren.end.x - 8.0, schermh + 32.0)}, m)

## `kaal`: without the display — the end of a turn on a phone on its side, where
## the card takes a column of the frame: the tower and the animal on its rope.
static func _liggend(m: Vector2, kaal := false) -> Dictionary:
	var top := maxf(50.0, m.y * 0.23)
	var r := minf((m.y - top - 14.0) * 0.5, m.x * 0.215)
	top = m.y - 14.0 - 2.0 * r if m.y - 14.0 - 2.0 * r < m.y * 0.32 else m.y * 0.32
	# a phone in a browser tab on its side: the display gives way, or the sign is a sliver
	var smal := m.x < 560.0 and not kaal
	var toren := Rect2(10.0, 0.0, 2.0 * r + (22.0 if smal else 30.0), m.y)
	var schermh := clampf(m.y * 0.62, minf(3.0 * RIJ_MIN + 20.0, m.y - 24.0), 320.0)
	var schermb := maxf(152.0 if smal else 200.0, minf(schermh * 1.25, minf(m.x * 0.38, m.x - toren.end.x - 170.0)))
	if smal:
		schermb = 152.0
	var scherm := Rect2(toren.end.x + (8.0 if smal else 14.0), m.y - schermh - 8.0, schermb, schermh)
	if kaal:
		scherm = Rect2(toren.end.x, m.y, 0.0, 0.0)
	var arm := clampf(top * 0.9, 44.0, maxf(46.0, m.y - schermh - 40.0))
	if kaal:
		arm = top * 0.9
	var kol := m.x - scherm.end.x
	var touw := m.x - (20.0 if smal else maxf(34.0, kol * 0.24))
	var dierh := clampf(minf(m.y * 0.34, kol * 0.62), 70.0, 190.0)
	return _af({"toren": toren, "top": top, "r": r, "hart": Vector2(toren.get_center().x, top + 4.0 + r),
		"scherm": scherm, "arm": arm, "touw": touw,
		"zon": Vector2(m.x - kol * 0.62, arm * 0.48), "zon_r": minf(30.0, arm * 0.4),
		"bordje": Rect2(scherm.end.x + 8.0, arm + 12.0, minf(110.0, touw - 14.0 - scherm.end.x - 8.0), 106.0),
		"voet": Vector2(touw - dierh * 0.42, m.y - 10.0), "dier": dierh,
		"greep": Rect2(scherm.end.x + 10.0, m.y - maxf(dierh + 16.0, m.y * 0.45), kol - 14.0, maxf(dierh + 16.0, m.y * 0.45) - 4.0)}, m)

static func _af(pl: Dictionary, m: Vector2) -> Dictionary:
	var s: Rect2 = pl["scherm"]
	var punt := maxf(16.0, s.size.x * 0.075)
	var rand := 12.0
	var wb := (s.size.x - 2.0 * rand - punt) * 0.5
	var wh := s.size.y - 20.0
	pl["wiel"] = [Rect2(s.position + Vector2(rand, 10.0), Vector2(wb, wh)),
		Rect2(s.position + Vector2(rand + wb + punt, 10.0), Vector2(wb, wh))]
	var t: Rect2 = pl["toren"]
	var top: float = pl["top"]
	var goot := top * 0.3
	pl["goot"] = goot
	var db := clampf(t.size.x * 0.2, 48.0, 80.0)
	var dh := clampf(top - goot - 4.0, 44.0, 84.0)
	pl["deurtje"] = Rect2(t.get_center().x - db * 0.5, top - dh + 1.0, db, dh)
	pl["maat"] = m
	return pl

## The picture becomes lower after a right answer (the card grows a tick) and
## again when the turn is over (the panel comes back): the tower stands still
## then, and only its foot goes out of sight.
func _maat_plan(v: Rect2) -> Vector2:
	if not _bezig() and v.size.x == _breed_vol and v.size.y < _hoog_vol and is_staand(Vector2(v.size.x, _hoog_vol)):
		return Vector2(v.size.x, _hoog_vol)
	_breed_vol = v.size.x
	_hoog_vol = v.size.y
	return v.size

# ----------------------------------------------------------------- het tekenen

func _is_nacht() -> bool:
	return str(p.get("hemel", "")) == "maan"

## The tower's own colours, in moonlight a good deal bluer.
func _k(c: Color) -> Color:
	return c.lerp(NACHT, 0.42) if _is_nacht() else c

func _teken(v: Rect2) -> void:
	var m := _maat_plan(v)
	var pl := plan(m)
	if str(p.get("fase", "")) == "af" and not is_staand(m) and (pl["greep"] as Rect2).size.x < 130.0:
		pl = _liggend(m, true)
	_lucht(pl)
	_toren(pl)
	_klokhuis(pl)
	_uurplaat(pl)
	_arm(pl)
	if (pl["scherm"] as Rect2).size.x > 1.0:
		_scherm(pl)
	_duiven_zitten(pl)
	_bordje_teken(pl)
	_touw_en_gast(pl)
	_koekoek_teken(pl)
	_duiven_vliegen(pl)
	_klonk_teken(pl)

func _lucht(pl: Dictionary) -> void:
	var m: Vector2 = pl["maat"]
	var hoog := Color("#6DBBEA") if not _is_nacht() else Color("#141C46")
	var laag := Color("#DDF2FA") if not _is_nacht() else Color("#45539A")
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(m.x, 0), m, Vector2(0, m.y)]),
		PackedColorArray([hoog, hoog, laag, laag]))
	var zon: Vector2 = pl["zon"]
	var zr: float = pl["zon_r"]
	if _is_nacht():
		var r := Sommen.Prng.new(77)
		for i in 26:
			var q := Vector2(r.volgende() * m.x, r.volgende() * m.y * 0.8)
			var tw := 0.55 + 0.45 * sin(_stil() * 2.0 + i)
			draw_circle(q, 1.0 + r.volgende() * 1.2, Color(1, 0.96, 0.8, tw))
		draw_circle(zon, zr * 1.5, Color(1, 0.95, 0.7, 0.12))
		draw_circle(zon, zr, Color("#FFE9A6"))
		draw_circle(zon + Vector2(zr * 0.42, -zr * 0.2), zr * 0.84, hoog.lerp(laag, 0.12))
	else:
		_wolk(Vector2(fposmod(m.x * 0.93 + _stil() * 4.0, m.x + 120.0) - 60.0, m.y * 0.56), 13.0)
		_wolk(Vector2(fposmod(m.x * 0.2 + _stil() * 2.6, m.x + 120.0) - 60.0, m.y * 0.32), 10.0)
		if str(p.get("hemel", "")) == "zon":
			for i in 10:
				var h := TAU * i / 10.0 + _stil() * 0.15
				var d := Vector2(cos(h), sin(h))
				draw_line(zon + d * zr * 1.18, zon + d * zr * 1.55, Color("#FFD85E"), 4.0, true)
			draw_circle(zon, zr, Color("#FFD85E"))
			draw_circle(zon + Vector2(-zr * 0.32, -zr * 0.12), zr * 0.11, INKT)
			draw_circle(zon + Vector2(zr * 0.32, -zr * 0.12), zr * 0.11, INKT)
			draw_arc(zon + Vector2(0, zr * 0.08), zr * 0.42, 0.3, PI - 0.3, 12, INKT, 2.0, true)
	# the roofs of the town, far below
	var stad := Color("#B9CFDD") if not _is_nacht() else Color("#303C78")
	var x := -10.0
	var i2 := 0
	while x < m.x:
		var b := 26.0 + (i2 * 17) % 22
		var h2 := 16.0 + (i2 * 29) % 26
		draw_rect(Rect2(x, m.y - h2, b, h2), stad)
		draw_colored_polygon(PackedVector2Array([Vector2(x - 2, m.y - h2), Vector2(x + b * 0.5, m.y - h2 - 11.0),
			Vector2(x + b + 2, m.y - h2)]), stad.darkened(0.06))
		if _is_nacht():
			draw_rect(Rect2(x + b * 0.4, m.y - h2 + 5.0, 4, 5), Color("#FFD98A"))
		x += b + 1.0
		i2 += 1

func _wolk(c: Vector2, r: float) -> void:
	for q in [[-1.1, 0.25, 0.75], [0.0, 0.0, 1.0], [1.1, 0.25, 0.75]]:
		draw_circle(c + Vector2(q[0], q[1]) * r, r * float(q[2]), Color(1, 1, 1, 0.85))

func _toren(pl: Dictionary) -> void:
	var t: Rect2 = pl["toren"]
	var m: Vector2 = pl["maat"]
	var top: float = pl["top"]
	var goot: float = pl["goot"]
	# lying: a low wing beside the tower, the display is in its wall
	var s: Rect2 = pl["scherm"]
	if s.position.x > t.end.x and s.size.x > 1.0:
		var w := Rect2(t.end.x - 4.0, s.position.y - 14.0, s.size.x + 32.0, m.y)
		_stenen(w)
		var dakh := minf(26.0, w.position.y - 2.0)
		if dakh > 6.0:
			draw_colored_polygon(PackedVector2Array([w.position + Vector2(-2, 0), w.position + Vector2(-2, -dakh),
				Vector2(w.end.x - 12.0, w.position.y - dakh), Vector2(w.end.x + 10.0, w.position.y)]), _k(DAK))
			draw_rect(Rect2(w.position + Vector2(-2, -4), Vector2(w.size.x + 12.0, 5)), _k(DAK.darkened(0.16)))
	_stenen(Rect2(t.position.x, top - 2.0, t.size.x, m.y - top + 2.0))
	# round: light on the left, shade on the right
	var sch := Color(0.35, 0.2, 0.2, 0.16)
	var niets := Color(0.35, 0.2, 0.2, 0.0)
	draw_polygon(PackedVector2Array([Vector2(t.end.x - t.size.x * 0.3, top), Vector2(t.end.x, top),
		Vector2(t.end.x, m.y), Vector2(t.end.x - t.size.x * 0.3, m.y)]), PackedColorArray([niets, sch, sch, niets]))
	# the belfry: dark behind, posts, an arch over each bell
	draw_rect(Rect2(t.position.x + 4.0, goot, t.size.x - 8.0, top - goot), _k(Color("#5D4A6B")))
	# the roof runs up out of the picture
	var mx := t.get_center().x
	var hel := t.size.x * 0.34
	draw_colored_polygon(PackedVector2Array([Vector2(t.position.x - 7.0, goot + 5.0), Vector2(mx, goot - hel),
		Vector2(t.end.x + 7.0, goot + 5.0)]), _k(DAK))
	var y := goot - 6.0
	while y > 0.0:
		var half := (y - goot + hel) / hel * (t.size.x * 0.5 + 4.0)
		draw_line(Vector2(mx - half, y), Vector2(mx + half, y), _k(DAK.darkened(0.13)), 2.0)
		y -= 9.0
	draw_rect(Rect2(t.position.x - 7.0, goot + 1.0, t.size.x + 14.0, 6.0), _k(DAK.darkened(0.2)))
	for x in [t.position.x + 2.0, t.end.x - 12.0]:
		draw_rect(Rect2(x, goot + 6.0, 10.0, top - goot - 6.0), _k(MUUR_L))
	draw_rect(Rect2(t.position.x - 4.0, top - 3.0, t.size.x + 8.0, 7.0), _k(MUUR_L))
	draw_rect(Rect2(t.position.x - 4.0, top + 3.0, t.size.x + 8.0, 2.0), _k(MUUR_D))

func _stenen(r: Rect2) -> void:
	draw_rect(r, _k(MUUR))
	var toeval := Sommen.Prng.new(41)
	var y := r.position.y + 6.0
	var rij := 0
	while y < r.end.y:
		var x := r.position.x - (17.0 if rij % 2 == 0 else 0.0)
		while x < r.end.x:
			var q := toeval.volgende()
			if q > 0.62:
				var a := maxf(r.position.x + 1.0, x + 1.0)
				var b := minf(r.end.x - 1.0, x + 33.0)
				if b > a:
					draw_rect(Rect2(a, y, b - a, minf(13.0, r.end.y - y)), _k(MUUR_L if q > 0.84 else MUUR_D.lerp(MUUR, 0.45)))
			x += 34.0
		y += 15.0
		rij += 1

## The two bells, hung on their crown, and the cuckoo's door between them.
func _klokhuis(pl: Dictionary) -> void:
	var t: Rect2 = pl["toren"]
	var d: Rect2 = pl["deurtje"]
	var goot: float = pl["goot"]
	var top: float = pl["top"]
	var vakb := d.position.x - t.position.x - 14.0
	for k in 2:
		var x := t.position.x + 12.0 + vakb * 0.5 if k == 0 else t.end.x - 12.0 - vakb * 0.5
		var hoog := minf(top - goot - 2.0, vakb * 0.86)
		_bel(Vector2(x, goot + 5.0), hoog, _zwaai(k), k == 1)
	# the door: a little house front with two green shutters
	draw_rect(d, _k(HOUT_L))
	draw_rect(d.grow(-4.0), _k(Color("#4A3640")))
	var open := _koek_uit()
	var lb := (d.size.x - 10.0) * 0.5 * (1.0 - 0.72 * clampf(open * 1.4, 0.0, 1.0))
	for kant in 2:
		var x0 := d.position.x + 5.0 if kant == 0 else d.end.x - 5.0 - lb
		var luik := Rect2(x0, d.position.y + 5.0, lb, d.size.y - 9.0)
		draw_rect(luik, _k(Color("#79BE86")))
		draw_rect(Rect2(luik.position, Vector2(lb, 3)), _k(Color("#9AD6A3")))
		if lb > 12.0:
			_hartje(luik.get_center(), minf(5.0, lb * 0.24), _k(Color("#FFE3EA")))
	draw_rect(d, _k(HOUT_D), false, 2.0)

func _hartje(c: Vector2, r: float, kl: Color) -> void:
	draw_circle(c + Vector2(-r * 0.48, -r * 0.3), r * 0.56, kl)
	draw_circle(c + Vector2(r * 0.48, -r * 0.3), r * 0.56, kl)
	draw_colored_polygon(PackedVector2Array([c + Vector2(-r, -r * 0.05), c + Vector2(r, -r * 0.05), c + Vector2(0, r)]), kl)

func _zwaai(k: int) -> float:
	if not _leeft():
		return 0.0
	var af := _t - _slag
	if af < 2.6:
		return (0.62 if k == _slag_nr % 2 else 0.4) * exp(-af * 1.5) * sin(af * 9.0 + k * 0.7) * (1.0 if k == 0 else -1.0)
	af = _t - _klonk
	if af < 0.5 and k == 0:
		return 0.1 * exp(-af * 7.0) * sin(af * 26.0)
	return 0.0

func _bel(haak: Vector2, hoog: float, hoek: float, koper: bool) -> void:
	var pl = World.plaat("klokzolder_bel", 4, {"koper": koper}, 0)
	if pl == null:
		return
	var f := hoog / float(pl.h)
	draw_set_transform(haak, hoek, Vector2(f, f))
	draw_texture(pl.tex, Vector2(-pl.w * 0.5, 0.0), Color.WHITE.lerp(Color("#9FA9DC"), 0.5) if _is_nacht() else Color.WHITE)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

# ------------------------------------------------------------- de wijzerplaat

## The time the hands show now, in minutes.
func _nu() -> float:
	if _loop.is_empty():
		return float(p.get("wijzer", 0))
	var duur := float(_loop[3])
	var w := 1.0 if duur <= 0.0 else clampf((_t - float(_loop[2])) / duur, 0.0, 1.0)
	w = w * w * (3.0 - 2.0 * w)
	return lerpf(float(_loop[0]), float(_loop[1]), w)

func _uurplaat(pl: Dictionary) -> void:
	var c: Vector2 = pl["hart"]
	var r: float = pl["r"]
	if _is_nacht():
		draw_circle(c, r * 1.12, Color(1, 0.93, 0.62, 0.22))
	draw_circle(c + Vector2(0, 3), r, Color(0.3, 0.2, 0.2, 0.22))
	draw_circle(c, r, GOUD_D)
	draw_circle(c, r * 0.975, GOUD)
	draw_circle(c, r * 0.9, GOUD_D)
	draw_circle(c, r * 0.885, PLAAT if not _is_nacht() else Color("#FFF3C4"))
	var nu := _nu()
	# the minutes that went by: the slice of the sign, now on the dial itself; back in
	# time it lies on the other side of where the long hand stood
	if not _loop.is_empty():
		var weg := absf(nu - float(_loop[0]))
		var kl := MINUUT if float(_loop[1]) >= float(_loop[0]) else EERDER
		if weg >= 60.0:
			draw_circle(c, r * 0.6, Color(kl, 0.2))
		var deel := fposmod(weg, 60.0) / 60.0
		_taartpunt(c, r * 0.6, fposmod(float(_loop[0]), 60.0) / 60.0 - (0.0 if kl == MINUUT else deel), deel, Color(kl, 0.32))
	for i in 60:
		var h := TAU * i / 60.0
		var uit := Vector2(sin(h), -cos(h))
		if i % 5 == 0:
			draw_line(c + uit * r * 0.76, c + uit * r * 0.86, INKT, maxf(2.5, r * 0.035), true)
		else:
			draw_line(c + uit * r * 0.82, c + uit * r * 0.86, Color(INKT, 0.5), maxf(1.0, r * 0.012), true)
	var um := fposmod(nu, 720.0) / 720.0 * TAU
	var mm := fposmod(nu, 60.0) / 60.0 * TAU
	_wijzer(c, um, r * 0.42, maxf(5.0, r * 0.095), UUR)
	_wijzer(c, mm, r * 0.74, maxf(3.5, r * 0.06), MINUUT)
	for i in range(1, 13):
		var h := TAU * i / 12.0
		tekst(c + Vector2(sin(h), -cos(h)) * r * 0.625, str(i), maxf(15.0, r * 0.19), INKT, PLAAT)
	draw_circle(c, r * 0.08, GOUD_D)
	draw_circle(c, r * 0.05, GOUD_L)

func _wijzer(c: Vector2, h: float, lang: float, dik: float, kl: Color) -> void:
	var uit := Vector2(sin(h), -cos(h))
	var dw := Vector2(uit.y, -uit.x) * dik * 0.5
	draw_colored_polygon(PackedVector2Array([c - uit * lang * 0.2 - dw, c - uit * lang * 0.2 + dw,
		c + uit * lang * 0.82 + dw, c + uit * lang, c + uit * lang * 0.82 - dw]), kl)

## A slice of a circle from `van`, `deel` of the way round (0..1), clockwise.
func _taartpunt(c: Vector2, r: float, van: float, deel: float, kl: Color) -> void:
	if deel <= 0.004:
		return
	if deel >= 0.996:
		draw_circle(c, r, kl)
		return
	var v := PackedVector2Array([c])
	var n := maxi(3, int(deel * 48.0))
	for i in n + 1:
		var h := TAU * (van + deel * i / float(n))
		v.append(c + Vector2(sin(h), -cos(h)) * r)
	draw_colored_polygon(v, kl)

# ---------------------------------------------------------------- het scherm

func _scherm(pl: Dictionary) -> void:
	var s: Rect2 = pl["scherm"]
	paneel(Rect2(s.position + Vector2(0, 3), s.size), Color(0.25, 0.15, 0.2, 0.3), 16.0)
	paneel(s, _k(HOUT), 16.0, GOUD_D, 3)
	paneel(s.grow(-5.0), _k(HOUT_D), 12.0)
	for k in 2:
		_wiel(pl["wiel"][k], k)
	# the window over the middle row: what stands in it is the time that is set
	var w: Rect2 = pl["wiel"][0]
	var rij := w.size.y / 3.0
	var band := Rect2(s.position.x + 5.0, w.get_center().y - rij * 0.5, s.size.x - 10.0, rij)
	var klaar := not _bezig()
	var glans := Color(1, 0.86, 0.35, 0.0)
	if klaar:
		glans.a = 0.10 + (0.08 * sin(_t * 9.0) if _leeft() else 0.0)
		paneel(band.grow(5.0), Color(1, 0.86, 0.35, 0.35 + (0.25 * sin(_t * 9.0) if _leeft() else 0.0)), 12.0)
		for k in 2:
			_wiel(pl["wiel"][k], k)
		paneel(band, glans, 8.0)
	paneel(band, Color.TRANSPARENT, 9.0, GOUD if not klaar else Color("#FFD84F"), 4 if not klaar else 6)
	var dp: float = band.get_center().x
	for dy in [-0.16, 0.16]:
		draw_circle(Vector2(dp, band.get_center().y + rij * float(dy)), maxf(3.5, rij * 0.075), Color("#FFF3DA"))

## One wheel, seen from the front: a drum whose rows roll away over its edge.
func _wiel(w: Rect2, k: int) -> void:
	var kl := UUR if k == 0 else MINUUT
	var lijst := _lijst(k)
	var n := lijst.size()
	if n == 0:
		return
	var pos: float = _pos[k] if not is_nan(_pos[k]) else _doel[k]
	paneel(w, kl, 9.0)
	var b := Rect2(w.position + Vector2(6, 0), Vector2(w.size.x - 12, w.size.y))
	draw_rect(b, Color("#FFF9EC"))
	var half := w.size.y * 0.5
	var rij := w.size.y / 3.0
	# a row takes this much of the turn, so that the outer two still fill a third
	var stap := asin(clampf(rij * 0.94 / half, 0.0, 1.0))
	var mid := int(roundf(pos))
	for i in range(mid - 2, mid + 3):
		var h := (i - pos) * stap
		# the ridge between two rows, and the cogs on the rim that move along
		var hr := (i + 0.5 - pos) * stap
		if absf(hr) < 1.5:
			var yr := w.get_center().y + sin(hr) * half
			draw_line(Vector2(b.position.x, yr), Vector2(b.end.x, yr), Color(kl, 0.35), 2.0)
		for deel in [0.0, 0.25, 0.5, 0.75]:
			var ht := (i + float(deel) - pos) * stap
			if absf(ht) < 1.45:
				var y := w.get_center().y + sin(ht) * half
				var d := 3.4 * cos(ht) + 0.6
				draw_rect(Rect2(w.position.x + 1.0, y - d * 0.5, 4.0, d), Color(1, 1, 1, 0.55))
				draw_rect(Rect2(w.end.x - 5.0, y - d * 0.5, 4.0, d), Color(1, 1, 1, 0.55))
		if absf(h) > 1.3:
			continue
		var get := str(lijst[posmod(i, n)]) if k == 0 else "%02d" % int(lijst[posmod(i, n)])
		var maat := minf(rij * 0.86, b.size.x * 0.56)
		var pc := cos(h)
		draw_set_transform(Vector2(b.get_center().x, w.get_center().y + sin(h) * half), 0.0, Vector2(0.72 + 0.28 * pc, pc))
		tekst(Vector2(0, maat * 0.085), get, maat, kl.darkened(0.12).lerp(Color("#FFF9EC"), 0.42 * (1.0 - pc) / 0.4 if pc > 0.6 else 0.42))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# the drum's shade: dark where it turns away
	var don := Color(0.24, 0.15, 0.25, 0.5)
	var licht := Color(0.24, 0.15, 0.25, 0.0)
	draw_polygon(PackedVector2Array([w.position, Vector2(w.end.x, w.position.y), Vector2(w.end.x, w.position.y + rij * 0.9),
		Vector2(w.position.x, w.position.y + rij * 0.9)]), PackedColorArray([don, don, licht, licht]))
	draw_polygon(PackedVector2Array([Vector2(w.position.x, w.end.y - rij * 0.9), Vector2(w.end.x, w.end.y - rij * 0.9), w.end,
		Vector2(w.position.x, w.end.y)]), PackedColorArray([licht, licht, don, don]))
	if _bezig():
		# up and down: they breathe, so a finger knows where to go
		var a := 2.0 * sin(_t * 4.0) if _leeft() else 0.0
		for op in [-1.0, 1.0]:
			var c := Vector2(w.get_center().x, w.position.y + 7.0 - a * 0.5 if op < 0.0 else w.end.y - 7.0 + a * 0.5)
			draw_colored_polygon(PackedVector2Array([c + Vector2(-9, 3.5 * -op), c + Vector2(9, 3.5 * -op), c + Vector2(0, 5.0 * op)]), Color("#FFE9A8"))

# ------------------------------------------------------- arm, bordje en touw

func _arm(pl: Dictionary) -> void:
	var t: Rect2 = pl["toren"]
	var y: float = pl["arm"]
	var x: float = pl["touw"]
	draw_line(Vector2(t.end.x - 2.0, y + 26.0), Vector2(t.end.x + 24.0, y + 3.0), _k(HOUT_D), 5.0, true)
	draw_rect(Rect2(t.end.x - 4.0, y - 4.0, x - t.end.x + 8.0, 8.0), _k(HOUT))
	draw_rect(Rect2(t.end.x - 4.0, y - 4.0, x - t.end.x + 8.0, 3.0), _k(HOUT_L))

## The sign: how much later.  A slice of an hour for each part of it.  EARLIER is another
## sign at a glance: green, its board points back, its slice lies left of the twelve with
## an arrow that runs back round the clock, and a minus.
func _bordje_teken(pl: Dictionary) -> void:
	var later := int(p.get("later", 0))
	if later == 0 or (pl["scherm"] as Rect2).size.x < 1.0:
		return
	var terug := later < 0
	var duur := absi(later)
	var b: Rect2 = pl["bordje"]
	var haak := Vector2(b.get_center().x, float(pl["arm"]))
	var af := _t - _bordje
	var hoek := 0.0
	var val := 0.0
	if _leeft():
		hoek = 0.22 * exp(-af * 2.4) * cos(af * 7.0) + 0.012 * sin(_t * 1.3)
		val = -70.0 * maxf(0.0, 1.0 - af * 4.0)
	draw_set_transform(haak + Vector2(0, val), hoek, Vector2.ONE)
	var o := b.position - haak
	var r := Rect2(o, b.size)
	for x in [r.position.x + 12.0, r.end.x - 12.0]:
		draw_line(Vector2(x, 0), Vector2(x, r.position.y + 4.0), GOUD_D, 3.0)
	if terug:
		# (its point lies over the wall of the tower, or over the display's roof)
		for q in [[0.0, 3.0, Color(0.25, 0.15, 0.2, 0.28)], [0.0, 0.0, HOUT_D], [3.0, 0.0, HOUT_L], [7.0, 0.0, EERDER_L]]:
			draw_colored_polygon(_pijlbord(r.grow(-float(q[0])), 15.0), q[2])
			draw_set_transform(haak + Vector2(0, val), hoek, Vector2.ONE)
	else:
		paneel(Rect2(r.position + Vector2(0, 3), r.size), Color(0.25, 0.15, 0.2, 0.28), 10.0)
		paneel(r, HOUT_L, 10.0, HOUT_D, 3)
		paneel(r.grow(-6.0), Color("#FFF7E6"), 6.0)
	# (the point makes the middle of the board lie further left)
	var mx := r.get_center().x - (4.0 if terug else 0.0)
	var kl := EERDER if terug else MINUUT
	var klokjes := [1.0, (duur - 60) / 60.0] if duur > 60 else [duur / 60.0]
	if terug:
		# the part first: the arrow has the point of the board to itself
		klokjes.reverse()
	var kr := minf(17.0 if klokjes.size() == 1 else 14.0, (b.size.x - 20.0) / (2.2 * klokjes.size()))
	if terug:
		kr = minf(kr, 15.0 if klokjes.size() == 1 else 12.5)
	for i in klokjes.size():
		var c := Vector2(mx + (i - (klokjes.size() - 1) * 0.5) * kr * 2.25, r.position.y + 12.0 + kr)
		draw_circle(c, kr, INKT)
		draw_circle(c, kr - 2.0, Color.WHITE)
		_taartpunt(c, kr - 2.0, -float(klokjes[i]) if terug else 0.0, float(klokjes[i]), kl)
		if terug and i == 0:
			_pijl_terug(c, kr + 4.0, kl)
		for q in 4:
			var h := TAU * q / 4.0
			draw_line(c + Vector2(sin(h), -cos(h)) * (kr - 5.0), c + Vector2(sin(h), -cos(h)) * (kr - 1.0), INKT, 1.5)
	# groep 4 goes back in halves and wholes, and the sign says it as the card does
	var uren_ := terug and int(p.get("band", 4)) < 5
	var zoveel := ("1" if duur == 60 else "½") if uren_ else str(duur)
	tekst(Vector2(mx, r.end.y - 41.0), ("− " if terug else "+ ") + zoveel, 27.0, kl.darkened(0.12))
	tekst(Vector2(mx, r.end.y - 17.0), "uur" if uren_ else "minuten", 14.0, INKT)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

## A board with a point at its left: it points back.
static func _pijlbord(r: Rect2, punt: float) -> PackedVector2Array:
	return PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y),
		Vector2(r.position.x - punt, r.get_center().y)])

## An arrow that runs back round a little clock, from past the twelve to the eight.
func _pijl_terug(c: Vector2, r: float, kl: Color) -> void:
	draw_arc(c, r, deg_to_rad(-62.0), deg_to_rad(-196.0), 20, kl, 3.0, true)
	var eind := c + Vector2.from_angle(deg_to_rad(-196.0)) * r
	var langs := Vector2.from_angle(deg_to_rad(-196.0 - 90.0))
	var dwars := langs.orthogonal()
	draw_colored_polygon(PackedVector2Array([eind + langs * 8.5, eind + dwars * 5.5, eind - dwars * 5.5]), kl)

## How far the rope is down (+) or up (−) from its rest.
func _trek() -> float:
	if _touw_hand > 0.0:
		return _touw_hand
	if not _leeft():
		return 0.0
	var af := _t - _klonk
	if af < 0.5:
		return 26.0 * sin(PI * clampf(af / 0.5, 0.0, 1.0))
	af = _t - _slag
	if af < 0.12:
		return 24.0 * af / 0.12
	if af < 0.46:
		return 24.0 - 24.0 * (af - 0.12) / 0.34 - 58.0 * sin(PI * (af - 0.12) / 0.34)
	# at rest it dances a little now and then: pull me
	var f := fmod(_t, 5.0)
	return 5.0 * absf(sin((f - 4.2) * PI / 0.4)) if f > 4.2 and _bezig() else 0.0

func _touw_en_gast(pl: Dictionary) -> void:
	var m: Vector2 = pl["maat"]
	var x: float = pl["touw"]
	var y: float = pl["arm"]
	var t: Rect2 = pl["toren"]
	var voet: Vector2 = pl["voet"]
	var dh: float = pl["dier"]
	var trek := _trek()
	# the ledge they stand on
	var rand := Rect2(minf(voet.x - dh * 0.55, t.end.x + 2.0) if is_staand(m) else (pl["scherm"] as Rect2).end.x + 16.0, m.y - 12.0, m.x, 14.0)
	draw_rect(rand, _k(MUUR_D))
	draw_rect(Rect2(rand.position, Vector2(rand.size.x, 4.0)), _k(MUUR_L))
	var greep := voet.y - dh - 46.0
	if _hangt:
		trek = -(greep - _hang_y(pl) - dh * 0.2)
	var einde := voet.y - dh * 0.34 + trek
	# the rope: two strands that wind round each other
	draw_line(Vector2(x, y), Vector2(x, einde), Color("#C79F6C"), 6.0, true)
	var yy := y + 6.0 + fposmod(trek, 9.0)
	while yy < einde - 3.0:
		draw_line(Vector2(x - 2.6, yy + 3.0), Vector2(x + 2.6, yy - 1.0), Color("#F0D9B0"), 2.0)
		yy += 9.0
	# the woolly grip, striped
	var gr := Rect2(x - 11.0, greep + trek - 12.0, 22.0, 60.0)
	paneel(gr, Color("#FFF6E8"), 11.0)
	for i in 3:
		draw_rect(Rect2(gr.position.x, gr.position.y + 8.0 + i * 17.0, 22.0, 9.0), Color("#E4574B") if i != 1 else Color("#4467A6"))
	paneel(gr, Color.TRANSPARENT, 11.0, Color(0.35, 0.2, 0.25, 0.45), 2)
	draw_circle(Vector2(x, einde + 2.0), 6.0, Color("#E4574B"))
	# the pulley
	draw_circle(Vector2(x - 6.0, y), 9.0, _k(GOUD_D))
	draw_circle(Vector2(x - 6.0, y), 6.0, _k(GOUD))
	draw_circle(Vector2(x - 6.0, y), 2.0, _k(HOUT_D))
	# the animal: every stroke takes it up, and at the end it stays there
	var pose := "rust"
	var hup := 0.0
	if _hangt:
		hup = voet.y - _hang_y(pl) - dh
		pose = "blijA" if not _leeft() or int(_t * 3.0) % 2 == 0 else "blijB"
	elif _leeft() and _t - _slag < 0.46:
		hup = maxf(0.0, -trek)
		pose = "blijA"
	elif _leeft() and _t - _klonk < 1.5:
		pose = "sip"
	elif not _bezig():
		pose = "blijA"
	_gast(voet - Vector2(0, hup), dh, (pl["greep"] as Rect2).size.x + 12.0, pose)

## The animal of the turn, in every pose as large as it is standing (`dier` makes
## each pose `hoog` high, and a head that hangs would make it a giant).
func _gast(voet: Vector2, hoog: float, breed: float, pose: String) -> void:
	var g := State.gast_van(str(p.get("gast", "")))
	var kind := str(g.get("kind", "hond"))
	var acc = g.get("accessoires", [])
	var pl = Art.dier(kind, pose, 6, acc)
	var rust = Art.dier(kind, "rust", 6, acc)
	if pl == null or rust == null:
		return
	var f := minf(hoog / float(rust.h), breed / float(rust.w))
	var m := Vector2(pl.w, pl.h) * f
	draw_texture_rect(pl.tex, Rect2(voet - Vector2(m.x * 0.5, m.y), m), false)

## The top of the animal when it hangs on the rope: under the sign, whole in
## sight also when the panel comes back over the foot of the picture.
func _hang_y(pl: Dictionary) -> float:
	var m: Vector2 = pl["maat"]
	if is_staand(m):
		return minf((pl["bordje"] as Rect2).end.y + 6.0, m.y * 0.66 - float(pl["dier"]))
	return m.y - 10.0 - float(pl["dier"]) * 1.42

# -------------------------------------------------------- duiven en koekoek

## Where the three pigeons sit: on the arm, and on the display left and right.
func _zitplekken(pl: Dictionary) -> Array:
	var s: Rect2 = pl["scherm"]
	var t: Rect2 = pl["toren"]
	var h := clampf(float(pl["r"]) * 0.34, 28.0, 46.0)
	if s.position.x > t.end.x:
		return [[Vector2(s.position.x + s.size.x * 0.3, s.position.y - 14.0 - minf(26.0, s.position.y - 16.0)), h, false],
			[Vector2(s.end.x - 14.0, s.position.y - 14.0 - minf(26.0, s.position.y - 16.0)), h, true]] if s.position.y > 60.0 \
			else [[Vector2(t.end.x + 18.0, float(pl["arm"]) - 3.0), h, false]]
	return [[Vector2(s.position.x + h * 0.55, s.position.y + 2.0), h, false],
		[Vector2(s.end.x - h * 0.5, s.position.y + 2.0), h, true]]

func _duiven_zitten(pl: Dictionary) -> void:
	if _weg:
		return
	var plekken := _zitplekken(pl)
	# for the next question they come down again
	var w := clampf((_t - _bordje) / 0.9, 0.0, 1.0) if _stap > 0 and _leeft() and _bezig() else 1.0
	for i in plekken.size():
		var q: Array = plekken[i]
		if w < 1.0:
			var h := 1.0 - w
			_duif(q[0] + Vector2((70.0 if q[2] else -70.0) * h, -150.0 * h * h), q[1], "op" if int(_t * 11.0) % 2 == 0 else "neer", q[2])
			continue
		var kijkt: bool = _leeft() and fmod(_t + i * 2.7, 6.0) > 5.0
		var mis: bool = _leeft() and _t - _klonk < 1.6
		_duif(q[0], q[1], "kijk" if kijkt or mis else "zit", q[2])

func _duif(voet: Vector2, hoog: float, pose: String, spiegel: bool) -> void:
	var pl = World.plaat("klokzolder_duif", 3, {"pose": pose}, 0)
	if pl == null:
		return
	var zit = World.plaat("klokzolder_duif", 3, {"pose": "zit"}, 0)
	var f := hoog / float(zit.h)
	var m := Vector2(pl.w, pl.h) * f
	# a negative width flips the picture where it is
	draw_texture_rect(pl.tex, Rect2(voet - Vector2(m.x * 0.5, m.y), Vector2(-m.x if spiegel else m.x, m.y)), false)

## Out they burst: the ones that sat, and more from behind the bells.
func _duiven_vliegen(pl: Dictionary) -> void:
	var af := _t - _vlucht
	if not _leeft() or af < 0.0 or af > 2.6:
		return
	var m: Vector2 = pl["maat"]
	var t: Rect2 = pl["toren"]
	var top: float = pl["top"]
	var van: Array = []
	for q in _zitplekken(pl):
		van.append(q[0])
	for x in [0.16, 0.24, 0.78, 0.86]:
		van.append(Vector2(t.position.x + t.size.x * float(x), top - 4.0))
	var h := clampf(float(pl["r"]) * 0.36, 30.0, 52.0)
	for i in van.size():
		var w := (af - i * 0.07) / 1.7
		if w <= 0.0 or w > 1.0:
			continue
		var a: Vector2 = van[i]
		var naar_rechts: bool = i % 2 == 1
		var eind := Vector2(m.x * (1.15 if naar_rechts else -0.15), m.y * (0.02 + 0.13 * ((i * 3) % 5)))
		var via := Vector2(lerpf(a.x, eind.x, 0.35), minf(a.y, eind.y) - m.y * 0.10 + m.y * 0.07 * (i % 3))
		var c := a.lerp(via, w).lerp(via.lerp(eind, w), w)
		_duif(c + Vector2(0, h * 0.5), h * (1.0 + w * 0.9), "op" if int((af + i * 0.05) * 11.0) % 2 == 0 else "neer", not naar_rechts)
	# feathers
	for i in 9:
		var w := af / 2.6
		var x := t.position.x + t.size.x * (0.08 + 0.105 * i)
		var y := top + af * (34.0 + 9.0 * (i % 4)) + 8.0 * (i % 3)
		var c := Vector2(x + 9.0 * sin(af * 4.0 + i), y)
		draw_set_transform(c, sin(af * 4.0 + i) * 0.9, Vector2.ONE)
		draw_colored_polygon(PackedVector2Array([Vector2(-7, 0), Vector2(0, -3), Vector2(7, 0), Vector2(0, 3)]), Color(0.86, 0.9, 0.97, 1.0 - w))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

## How far the cuckoo is out of its door: 0..1, with a spring in it.
func _koek_uit() -> float:
	var af := _t - _koek
	if _koek < -1.0 or af < 0.0 or af > 1.5:
		return 0.0
	if not _leeft():
		return 1.0
	if af < 0.5:
		return 1.0 - exp(-af * 9.0) * cos(af * 22.0)
	return 1.0 if af < 1.25 else (1.5 - af) / 0.25

func _koekoek_teken(pl: Dictionary) -> void:
	var u := _koek_uit()
	if u <= 0.02:
		return
	var d: Rect2 = pl["deurtje"]
	var r: float = pl["r"]
	var van := d.get_center()
	var hoog := lerpf(d.size.y * 0.7, clampf(r * 0.78, 60.0, 130.0), clampf(u, 0.0, 1.2))
	var naar := van + Vector2(0, (r * 0.3 + hoog * 0.35) * u)
	if _leeft():
		naar += Vector2(sin(_t * 23.0) * 3.0, sin(_t * 31.0) * 2.0)
	# the spring it sits on
	var v := PackedVector2Array()
	for i in 10:
		v.append(van.lerp(naar, i / 9.0) + Vector2(8.0 if i % 2 == 0 else -8.0, 0))
	draw_polyline(v, Color("#77718F"), 4.0, true)
	draw_polyline(v, Color("#C9C6DA"), 1.5, true)
	model("klokzolder_koekoek", naar + Vector2(0, hoog * 0.55), hoog)
	if u > 0.7:
		var b := Rect2(naar + Vector2(hoog * 0.42, -hoog * 0.62), Vector2(86.0, 26.0))
		b.position.x = minf(b.position.x, float((pl["maat"] as Vector2).x) - 90.0)
		paneel(b, Color.WHITE, 13.0, INKT, 2)
		tekst(b.get_center(), "Koekoek!", 16.0, INKT)

## The dull sound of a rope that was pulled too soon, and a pigeon that wonders.
func _klonk_teken(pl: Dictionary) -> void:
	var af := _t - _klonk
	if not _leeft() or af > 1.5:
		return
	var t: Rect2 = pl["toren"]
	var top: float = pl["top"]
	var a := clampf((1.5 - af) * 3.0, 0.0, 1.0)
	# just under the bell that made it, in the corner beside the dial
	var c := Vector2(t.position.x + 40.0, top + 22.0 - 5.0 * sin(PI * minf(1.0, af * 3.0)))
	draw_set_transform(c, -0.14, Vector2.ONE)
	paneel(Rect2(-34, -14, 68, 28), Color(1, 1, 1, a), 14.0, Color(INKT, a), 2)
	tekst(Vector2.ZERO, "klonk", 19.0, Color(INKT, a))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var q: Array = _zitplekken(pl)[0]
	var v: Vector2 = q[0] + Vector2(float(q[1]) * 0.6, -float(q[1]) * 1.1)
	draw_circle(v, 12.0, Color(1, 1, 1, a))
	tekst(v, "?", 18.0, Color(INKT, a))
