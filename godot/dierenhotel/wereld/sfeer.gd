class_name WereldSfeer
extends RefCounted
## Sfeer: the small life of a room that nobody has to tap (owner 2026-12-15:
## "Misschien extra animaties en geluid om het allemaal levendig te laten
## voelen").  Steam over the stove, smoke from the baker's oven, soap bubbles
## over the washing machines, a glint on the pool, butterflies over flowers, a
## leaf from a tree, notes from a music box, fireflies round the lanterns of the
## roof terrace and now and then a falling star.
##
## Pure decoration, kept apart from everything a game or a test counts:
##   * its own list (`World.deeltjes()` stays the games' particles only), its own
##     generator (the day's wandering never moves), its own layer
##     (`wereld/sfeer_laag.gd`, drawn over the room) — no hotspot, no tap, no state;
##   * only the room in view lives; another room starts empty;
##   * nothing in reduced motion (`World.rust()`), and OFF under the test runner
##     (`World.sfeer_voor_test()`); `tests/test_kamerleven.gd` switches it on.
##
## The sources come from the room's own furniture by NAME (`Rooms.Kamer.decor`),
## so a moved stove takes its steam along; the pool, the oven of the bakery and
## the night sky are read from the room data itself.

const MAX := 110                  ## never more particles than this in a room (rain takes ~50)

## One kind of source per piece of decor.  `y` = where it starts above the
## floor (voxels), `elke` = one particle per that many ticks (15 ticks = 1 s).
const DECOR := {
	"fornuis": {"soort": "stoom", "dx": 0.0, "dz": 3.0, "y": 17.0, "elke": 6},
	"wasmachine": {"soort": "bubbel", "dx": 0.0, "dz": 2.0, "y": 15.0, "elke": 14},
	"boom": {"soort": "blad", "dx": 0.0, "dz": 0.0, "y": 34.0, "elke": 120},
	"muziekdoos": {"soort": "noot", "dx": 0.0, "dz": 0.0, "y": 12.0, "elke": 34},
}
## Flowers: the butterflies keep near them.
const BLOEMEN := ["bloemstruik", "zonnebloem", "rozenboog", "moesbak", "bloembak",
	"bloemen", "kaspot", "aardbeienbakz"]
const VLINDER_KL := [Color("#F2A0C0"), Color("#FFD26A"), Color("#9CC8F2"), Color("#C6A6F2")]
const NOOT_KL := [Color("#E07A9A"), Color("#6AA8E0"), Color("#F0B040"), Color("#7CC490")]
const STOOM_KL := Color("#FFFFFF")
const ROOK_KL := Color("#B8AEA6")
const BUBBEL_KL := Color("#CFEFFF")
const BLAD_KL := [Color("#8DBF5A"), Color("#D9A441"), Color("#C9763E")]
const GLANS_KL := Color("#FFFFFF")
const VUURVLIEG_KL := Color("#FFE680")
const STER_KL := Color("#FFF6D0")

var aan := true
## The evening round (`State.s.ronde == "avond"`): the room dims to dusk (the
## layer's tint, `avond_alfa`), outdoors the fireflies come out among the
## flowers and the birds and the clouds stop.
var avond := false
var avond_alfa := 0.0            ## 0..1, follows `avond` over three seconds
## A rainy day (`regen_dag(dag)`, about one day in five from day 3): outdoors
## in the day it rains — drops, little splashes, a grey sky (`regen_alfa`) —
## and no butterflies, birds, clouds or dust; `Snd` plays the rain.
var regen := false
var regen_alfa := 0.0
## Winter (December to February on the tablet's clock): a wet day snows
## instead — slow flakes, a pale sky, no rain sound.
var winter := false
## What the room says this tick (`vogel`, `bloop`, `sterval`, `dier`): `World`
## plays it (`Snd`) or lets a guest hop and say his happy sound.
var geluiden: Array[String] = []
var deeltjes: Array = []          ## {soort, x, z, y, vx, vz, vy, t, t0, c, s, fase}
var versie := 0                   ## goes up whenever something moved: the layer redraws
var _kamer := ""
var _bronnen: Array = []          ## {soort, x, z, y, elke, fase}
var _bloemen: Array[Vector2] = []
var _bad: Dictionary = {}
var _nacht := false
var _lantaarns: Array[Vector2] = []
var _rnd := RandomNumberGenerator.new()
var _tik := 0
var _buiten := false
var _glas := false                ## the glass house: bees
var _vogel_na := 0               ## the tick of the next bird
var _dier_na := 0                ## the tick a guest of this room says something

## Is the room in view `kamer` alive right now?
func leeft() -> bool:
	return aan and not deeltjes.is_empty()

## Empty: the room changed, reduced motion came on, or the runner switched it off.
func wis() -> void:
	if not deeltjes.is_empty():
		deeltjes.clear()
		versie += 1

## One think tick of the room in view.
func tik(kamer: String, rust: bool, is_avond := false, dag := 1, is_winter := false) -> void:
	if not aan or rust:
		wis()
		_kamer = ""
		avond_alfa = 0.0
		regen_alfa = 0.0
		return
	var nat := regen_dag(dag)
	if kamer != _kamer or is_avond != avond or nat != regen or is_winter != winter:
		avond = is_avond
		regen = nat
		winter = is_winter
		_lees(kamer)
	avond_alfa = move_toward(avond_alfa, 1.0 if avond else 0.0, 1.0 / 45.0)
	regen_alfa = move_toward(regen_alfa, 1.0 if (regent() or sneeuwt()) else 0.0, 1.0 / 45.0)
	_tik += 1
	geluiden.clear()
	_stap()
	if deeltjes.size() < MAX:
		_bron_tik()
	_geluid_tik()
	versie += 1

## Now and then the room makes a sound of its own: a bird outdoors in the day,
## a bubble that pops over the washing machines; and once in a long while a
## guest of the room hops and says something (`dier`).
func _geluid_tik() -> void:
	if _buiten and not _nacht and not regen and _tik >= _vogel_na:
		if _vogel_na > 0:
			geluiden.append("vogel")
		_vogel_na = _tik + 240 + _rnd.randi() % 260
	if _tik % 210 == 105:
		geluiden.append("snurk")        # World plays it only when a guest sleeps in view
	if _tik >= _dier_na:
		if _dier_na > 0:
			geluiden.append("dier")
		_dier_na = _tik + 600 + _rnd.randi() % 450

## Outdoors in the day (the garden, the pool): where paws kick up dust.
func buiten() -> bool:
	return _buiten and not _nacht and not regen

## Is day `dag` a rainy day?  About one in five, never the first two days.
static func regen_dag(dag: int) -> bool:
	return dag >= 3 and (dag * 7 + 3) % 5 == 0

## Does it rain in the room in view right now?  (In winter it snows instead.)
func regent() -> bool:
	return regen and not winter and _buiten and not _nacht

## Does it snow in the room in view right now?
func sneeuwt() -> bool:
	return regen and winter and _buiten and not _nacht

## A little puff of dust behind a walking guest's paws (outdoors).
func stofje(x: float, z: float) -> void:
	if not aan or deeltjes.size() >= MAX:
		return
	_maak("stofje", x + _r(-2, 2), z + _r(-2, 2), 0.6, _r(-0.08, 0.08), _r(-0.08, 0.08),
		0.12, 12, Color("#D8C8A8"), 0.9)

## A number 0..n-1 from the sfeer's own generator (which guest says it).
func kies(n: int) -> int:
	return 0 if n <= 0 else _rnd.randi() % n

## The sources of a room, read once when it comes into view.
func _lees(kamer: String) -> void:
	wis()
	_kamer = kamer
	_bronnen.clear()
	_bloemen.clear()
	_lantaarns.clear()
	_bad = {}
	_nacht = false
	_tik = 0
	_rnd.seed = hash(kamer) & 0x7fffffff
	var r = Rooms.get_kamer(kamer)
	if r == null:
		return
	_nacht = bool(r.nacht) or (avond and bool(r.erf))
	# a room under a sky of its own (`Kamer.kleuren.lucht`) has no weather: high over the clouds
	_buiten = bool(r.erf) and not r.kleuren.has("lucht")
	_glas = bool(r.glas)
	_vogel_na = 0
	_dier_na = 0
	_bad = r.bad
	var i := 0
	for stuk in r.decor:
		var n := str(stuk.get("n", ""))
		var p := Vector2(float(stuk.get("x", 0)), float(stuk.get("z", 0)))
		if DECOR.has(n):
			var b: Dictionary = DECOR[n]
			_bronnen.append({"soort": b["soort"], "x": p.x + float(b["dx"]),
				"z": p.y + float(b["dz"]), "y": float(b["y"]), "elke": int(b["elke"]),
				"fase": (i * 7) % int(b["elke"])})
		if BLOEMEN.has(n):
			_bloemen.append(p)
		if n == "lantaarn" and _nacht:
			_lantaarns.append(p)
		i += 1
	if regen and _buiten and not _nacht:
		_bloemen.clear()            # the butterflies shelter
		_bronnen.append({"soort": "sneeuw" if winter else "regen", "x": 0.0, "z": 0.0, "y": 0.0,
			"elke": 1 if not winter else 2, "fase": 0})
	elif _buiten and not _nacht:
		# a cloud's shadow drifts over the grass now and then
		_bronnen.append({"soort": "wolk", "x": 0.0, "z": 0.0, "y": 0.0, "elke": 330, "fase": 200})
	elif not _buiten and not _nacht and _bad.is_empty():
		# dust in the light of a window
		for stuk in r.decor:
			if str(stuk.get("n", "")) == "raam":
				_bronnen.append({"soort": "stof", "x": float(stuk.get("x", 0)),
					"z": float(stuk.get("z", 0)), "y": float(stuk.get("y", 25)),
					"elke": 40, "fase": i * 3})
				break
	# a room's own sources (`Kamer.leven`, the rooms of `kamers/`)
	for b in r.leven:
		var e: Dictionary = (b as Dictionary).duplicate()
		e["fase"] = (_bronnen.size() * 7) % maxi(1, int(e.get("elke", 20)))
		_bronnen.append(e)
	if kamer == "bakkerij":
		# the stone oven of `koekjes` (x 17..43, z 1..20): smoke out of its chimney
		_bronnen.append({"soort": "rook", "x": 30.0, "z": 4.0, "y": 36.0, "elke": 16, "fase": 0})
	if avond and _buiten and not bool(r.nacht):
		# the evening garden: fireflies among the flowers instead of butterflies
		for k in mini(4, _bloemen.size()):
			_lantaarns.append(_bloemen[k])
		_bloemen.clear()
	elif avond and not _buiten:
		# no sunlight through the window in the evening
		for k in range(_bronnen.size() - 1, -1, -1):
			if _bronnen[k]["soort"] == "stof":
				_bronnen.remove_at(k)
	# a few living things start at once, so a room is alive the moment you enter
	for k in mini(2, _bloemen.size()):
		_vlinder(k)
	for k in _lantaarns.size():
		_vuurvlieg(_lantaarns[k], k)
		_vuurvlieg(_lantaarns[k], k + 3)

func _bron_tik() -> void:
	for b in _bronnen:
		if (_tik + int(b["fase"])) % int(b["elke"]) != 0:
			continue
		match str(b["soort"]):
			"stoom":
				_maak("stoom", b["x"] + _r(-3, 3), b["z"], b["y"], _r(-0.08, 0.08), 0.0,
					_r(0.28, 0.4), 34, b.get("kl", STOOM_KL), 1.4)
			"rook":
				_maak("rook", b["x"] + _r(-2, 2), b["z"], b["y"], _r(0.02, 0.12), 0.0,
					_r(0.22, 0.32), 48, ROOK_KL, 1.8)
			"bubbel":
				_maak("bubbel", b["x"] + _r(-4, 4), b["z"] + _r(-1, 1), b["y"], 0.0, 0.0,
					_r(0.2, 0.32), 44, b.get("kl", BUBBEL_KL), 1.8)
			"vonk":
				# a spark: up, out and gone
				_maak("fonkel", b["x"] + _r(-2, 2), b["z"], b["y"], _r(-0.3, 0.3), _r(-0.1, 0.3),
					_r(0.3, 0.6), 16, b.get("kl", FONKEL_KL[_rnd.randi() % FONKEL_KL.size()]), 1.1)
			"vlok":
				# a flake (snow, a petal, a feather) that drifts down round its point
				_maak("sneeuw", b["x"] + _r(-14, 14), b["z"] + _r(-14, 14), b["y"] + _r(-4, 6),
					_r(-0.06, 0.1), _r(-0.04, 0.08), _r(-0.4, -0.25), 130,
					b.get("kl", Color("#FFFFFF")), _r(0.7, 1.1))
			"blad":
				_maak("blad", b["x"] + _r(-8, 8), b["z"] + _r(-6, 6), b["y"] + _r(-4, 6),
					_r(-0.1, 0.1), _r(-0.05, 0.15), -0.32, 110,
					BLAD_KL[_rnd.randi() % BLAD_KL.size()], 1.3)
			"regen":
				var rk = Rooms.get_kamer(_kamer)
				if rk != null:
					for k in 5:
						_maak("regen", _r(-10.0, float(rk.w) + 10.0), _r(-10.0, float(rk.d) + 10.0),
							_r(50, 70), 0.0, 0.0, -4.5, 18, Color("#E8F2FF"), 1.0)
			"sneeuw":
				var rs = Rooms.get_kamer(_kamer)
				if rs != null:
					for k in 2:
						_maak("sneeuw", _r(-20.0, float(rs.w) + 10.0), _r(-20.0, float(rs.d) + 10.0),
							_r(45, 65), _r(0.05, 0.15), _r(0.0, 0.1), _r(-0.5, -0.35), 150,
							Color("#FFFFFF"), _r(0.7, 1.1))
			"wolk":
				var r = Rooms.get_kamer(_kamer)
				if r != null and _tel("wolk") == 0:
					# from the back-left edge across the room, slowly
					_maak("wolk", -30.0, _r(0.0, float(r.d)), 0.0, 0.18, _r(-0.03, 0.03),
						0.0, int((float(r.w) + 60.0) / 0.18), Color("#3A4A5A"), 1.0)
			"stof":
				# a mote in the window light: it drifts slowly down and into the room
				_maak("stof", b["x"] + _r(-10, 10), b["z"] + _r(4, 16), b["y"] + _r(-8, 6),
					_r(-0.03, 0.03), _r(0.02, 0.06), -0.03, 110, Color("#FFF4D0"), 0.5)
			"noot":
				_maak("noot", b["x"] + _r(-2, 2), b["z"], b["y"], _r(-0.1, 0.15), 0.0,
					0.3, 40, NOOT_KL[_rnd.randi() % NOOT_KL.size()], 1.4)
	if not _bad.is_empty() and _tik % 5 == 0:
		# a glint on the water
		_maak("glans", _r(float(_bad["x0"]) + 4, float(_bad["x1"]) - 4),
			_r(float(_bad["z0"]) + 3, float(_bad["z1"]) - 3), 0.5, 0.0, 0.0, 0.0, 12, GLANS_KL, 1.0)
	if _nacht and _tik % 260 == 130:
		# a falling star over the back railing, left to right down the sky
		_maak("ster", _r(10, 70), -40.0, _r(95, 120), 2.6, -0.9, -1.1, 22, STER_KL, 1.2)
		geluiden.append("sterval")
	if not _bloemen.is_empty() and _tik % 300 == 0 and _tel("vlinder") < 3:
		_vlinder(_tik / 300)
	if _buiten and not _nacht and not regen and _tik % 540 == 270:
		# a bird flies over, high, from the left to the right of the screen
		var r = Rooms.get_kamer(_kamer)
		if r != null:
			var z0 := _r(float(r.d) * 0.6, float(r.d) * 1.1)
			_maak("vogel", -30.0, z0, _r(55, 75), 0.9, -0.9, 0.0,
				int((float(r.w) + float(r.d) + 80.0) / 1.8), Color("#5A4A50"), 1.0)
	if _glas and _tik % 200 == 60 and _tel("bij") < 2 and not _bloemen.is_empty():
		# a bee in the glass house, busy round the plants
		var q := _maak("bij", _bloemen[0].x, _bloemen[0].y, 12.0, 0.0, 0.0, 0.0, 420,
			Color("#F2C230"), 0.8)
		if not q.is_empty():
			q["thuis"] = _bloemen[_tik % _bloemen.size()]

## A burst of gold sparkles round (x, z) at height y: a right answer.
const FONKEL_KL := [Color("#FFD54A"), Color("#FFF1A8"), Color("#FFB84A")]
func fonkel(x: float, z: float, y: float) -> void:
	if not aan:
		return
	for i in 9:
		var hoek := TAU * float(i) / 9.0 + _r(-0.2, 0.2)
		_maak("fonkel", x, z, y + _r(-2, 4), cos(hoek) * 0.55, sin(hoek) * 0.55,
			_r(0.15, 0.45), 16 + _rnd.randi() % 6, FONKEL_KL[i % FONKEL_KL.size()], 1.3)
	versie += 1

## Confetti over (x, z): a turn is done and a star comes in — for taking part,
## never for being right (HOTEL.md §9).
const CONFETTI_KL := [Color("#F27BA0"), Color("#FFD54A"), Color("#7CC4F2"),
	Color("#8EDB8A"), Color("#C6A6F2"), Color("#FFA65A")]
func confetti(x: float, z: float) -> void:
	if not aan:
		return
	for i in 26:
		if deeltjes.size() >= MAX + 26:
			break
		var q := {"soort": "confetti", "x": x + _r(-22, 22), "z": z + _r(-22, 22),
			"y": _r(38, 62), "vx": _r(-0.12, 0.12), "vz": _r(-0.12, 0.12),
			"vy": _r(-0.5, -0.3), "t": 55 + _rnd.randi() % 30, "t0": 85,
			"c": CONFETTI_KL[i % CONFETTI_KL.size()], "s": 1.1, "fase": _r(0.0, TAU)}
		deeltjes.append(q)
	versie += 1

## Hearts rising from (x, z) at height y: a wish came true.
func hartjes(x: float, z: float, y: float) -> void:
	if not aan:
		return
	for i in 4:
		if deeltjes.size() >= MAX + 4:
			break
		deeltjes.append({"soort": "hart", "x": x + _r(-5, 5), "z": z + _r(-5, 5),
			"y": y + _r(0, 4), "vx": 0.0, "vz": 0.0, "vy": _r(0.22, 0.32),
			"t": 34 + i * 6, "t0": 34 + i * 6, "c": Color("#F27BA0"), "s": 1.0,
			"fase": _r(0.0, TAU)})
	versie += 1

## A bill is paid (2026-12-17): `n` coins hop one after the other in a small
## arc from (x0, z0, y0) — the guest — onto (x1, z1, y1) — the till — and
## shine there a moment.  The first one to land rings the till (`kassa`).
const MUNT_KL := [Color("#FFD54A"), Color("#F5C13A"), Color("#FFE38A")]
const MUNT_VLUCHT := 9           ## ticks one coin is in the air
const MUNT_NA := 3               ## ticks between two coins
const MUNT_BLIJF := 5            ## ticks a coin shines on the till before it goes
func munten(x0: float, z0: float, y0: float, x1: float, z1: float, y1: float, n := 6) -> void:
	if not aan:
		return
	for i in n:
		var t := i * MUNT_NA + MUNT_VLUCHT + MUNT_BLIJF
		deeltjes.append({"soort": "munt", "x": x0, "z": z0, "y": y0, "vx": 0.0, "vz": 0.0,
			"vy": 0.0, "t": t, "t0": t, "c": MUNT_KL[i % MUNT_KL.size()], "s": 2.0,
			"fase": 0.0, "van": Vector3(x0, y0, z0), "naar": Vector3(x1, y1, z1),
			"wacht": i * MUNT_NA, "eerste": i == 0})
	versie += 1

func _vlinder(k: int) -> void:
	var p: Vector2 = _bloemen[k % _bloemen.size()]
	var q := _maak("vlinder", p.x + _r(-6, 6), p.y + _r(-6, 6), _r(8, 16), 0.0, 0.0, 0.0,
		600 + _rnd.randi() % 300, VLINDER_KL[k % VLINDER_KL.size()], 1.0)
	if not q.is_empty():
		q["thuis"] = p

func _vuurvlieg(p: Vector2, k: int) -> void:
	var q := _maak("vuurvlieg", p.x + _r(-8, 8), p.y + _r(-8, 8), _r(10, 22), 0.0, 0.0, 0.0,
		100000, VUURVLIEG_KL, 1.0)
	if not q.is_empty():
		q["thuis"] = p
		q["fase"] = float(k) * 1.7

func _maak(soort: String, x: float, z: float, y: float, vx: float, vz: float, vy: float,
		t: int, kl: Color, s: float) -> Dictionary:
	if deeltjes.size() >= MAX:
		return {}
	var q := {"soort": soort, "x": x, "z": z, "y": y, "vx": vx, "vz": vz, "vy": vy,
		"t": t, "t0": t, "c": kl, "s": s, "fase": _r(0.0, TAU)}
	deeltjes.append(q)
	return q

func _stap() -> void:
	for i in range(deeltjes.size() - 1, -1, -1):
		var q: Dictionary = deeltjes[i]
		q["t"] = int(q["t"]) - 1
		if int(q["t"]) <= 0:
			deeltjes.remove_at(i)
			continue
		var f: float = q["fase"]
		match str(q["soort"]):
			"stoom", "rook":
				q["x"] += q["vx"] + sin(_tik * 0.12 + f) * 0.05
				q["y"] += q["vy"]
				q["s"] = minf(2.6, float(q["s"]) + 0.04)
			"bubbel":
				q["x"] += sin(_tik * 0.2 + f) * 0.12
				q["y"] += q["vy"]
				if int(q["t"]) == 1 and _rnd.randf() < 0.18:
					geluiden.append("bloop")
			"blad":
				q["x"] += q["vx"] + sin(_tik * 0.15 + f) * 0.35
				q["z"] += q["vz"]
				q["y"] = maxf(0.3, float(q["y"]) + float(q["vy"]))
			"hart":
				q["x"] += sin(_tik * 0.18 + f) * 0.12
				q["y"] += q["vy"]
			"noot":
				q["x"] += q["vx"] + sin(_tik * 0.25 + f) * 0.1
				q["y"] += q["vy"]
			"fonkel":
				q["x"] += q["vx"]
				q["z"] += q["vz"]
				q["y"] += q["vy"]
				q["vy"] = float(q["vy"]) - 0.03
				q["vx"] = float(q["vx"]) * 0.9
				q["vz"] = float(q["vz"]) * 0.9
			"confetti":
				q["x"] += q["vx"] + sin(_tik * 0.3 + f) * 0.15
				q["z"] += q["vz"]
				q["y"] = maxf(0.2, float(q["y"]) + float(q["vy"]))
			"munt":
				# waits its turn, hops over in an arc, lands on the till
				var k := int(q["t0"]) - int(q["t"]) - int(q["wacht"])
				var van: Vector3 = q["van"]
				var naar: Vector3 = q["naar"]
				var u := clampf(float(k) / float(MUNT_VLUCHT), 0.0, 1.0)
				var p := van.lerp(naar, u)
				q["x"] = p.x
				q["z"] = p.z
				q["y"] = p.y + 9.0 * 4.0 * u * (1.0 - u)
				if k == MUNT_VLUCHT and bool(q["eerste"]):
					geluiden.append("kassa")
			"regen":
				q["y"] = float(q["y"]) + float(q["vy"])
				if float(q["y"]) <= 0.0:
					q["t"] = 0
					deeltjes.remove_at(i)
					if _rnd.randf() < 0.5:
						_maak("plas", q["x"], q["z"], 0.2, 0.0, 0.0, 0.0, 7, Color("#D8E8F8"), 0.8)
					continue
			"plas":
				q["s"] = float(q["s"]) + 0.12
			"sneeuw":
				q["x"] += q["vx"] + sin(_tik * 0.08 + f) * 0.18
				q["z"] += q["vz"]
				if float(q["y"]) > 0.3:
					q["y"] = maxf(0.3, float(q["y"]) + float(q["vy"]))
				else:
					q["t"] = mini(int(q["t"]), 20)      # landed: melt away
			"stofje":
				q["x"] += q["vx"]
				q["z"] += q["vz"]
				q["y"] += q["vy"]
				q["s"] = float(q["s"]) + 0.06
			"ster", "wolk":
				q["x"] += q["vx"]
				q["z"] += q["vz"]
				q["y"] += q["vy"]
			"stof":
				q["x"] += q["vx"] + sin(_tik * 0.05 + f) * 0.04
				q["z"] += q["vz"]
				q["y"] += q["vy"]
			"vlinder":
				# flutter about home: a wandering heading, a bobbing height
				var thuis: Vector2 = q.get("thuis", Vector2(q["x"], q["z"]))
				var hoek := f + _tik * 0.03 + sin(_tik * 0.07 + f) * 1.4
				q["x"] += cos(hoek) * 0.45 + (thuis.x - float(q["x"])) * 0.01
				q["z"] += sin(hoek) * 0.45 + (thuis.y - float(q["z"])) * 0.01
				q["y"] = clampf(float(q["y"]) + sin(_tik * 0.3 + f) * 0.35, 5.0, 24.0)
			"vogel":
				q["x"] += q["vx"]
				q["z"] += q["vz"]
				q["y"] = float(q["y"]) + sin(_tik * 0.15 + f) * 0.2
			"bij":
				var thuis: Vector2 = q.get("thuis", Vector2(q["x"], q["z"]))
				var hoek := f + _tik * 0.21 + sin(_tik * 0.13 + f) * 2.0
				q["x"] += cos(hoek) * 0.7 + (thuis.x - float(q["x"])) * 0.03
				q["z"] += sin(hoek) * 0.7 + (thuis.y - float(q["z"])) * 0.03
				q["y"] = clampf(float(q["y"]) + sin(_tik * 0.5 + f) * 0.4, 6.0, 20.0)
			"vuurvlieg":
				var thuis: Vector2 = q.get("thuis", Vector2(q["x"], q["z"]))
				q["x"] += sin(_tik * 0.05 + f) * 0.12 + (thuis.x - float(q["x"])) * 0.004
				q["z"] += cos(_tik * 0.04 + f * 1.3) * 0.12 + (thuis.y - float(q["z"])) * 0.004
				q["y"] = clampf(float(q["y"]) + sin(_tik * 0.06 + f) * 0.08, 6.0, 26.0)

## How visible a particle is now, 0..1.
func alfa(q: Dictionary) -> float:
	var t := float(q["t"])
	var t0 := maxf(1.0, float(q["t0"]))
	match str(q["soort"]):
		"stoom":
			return 0.72 * minf(1.0, t / t0 * 1.6) * minf(1.0, (t0 - t + 1.0) / 4.0)
		"rook":
			return 0.6 * minf(1.0, t / t0 * 1.4) * minf(1.0, (t0 - t + 1.0) / 5.0)
		"glans":
			return sin(PI * t / t0) * 0.85
		"vuurvlieg":
			return 0.35 + 0.65 * maxf(0.0, sin(_tik * 0.11 + float(q["fase"])))
		"vlinder", "bij":
			return minf(1.0, t / 20.0) * minf(1.0, (t0 - t + 1.0) / 20.0)
		"vogel":
			return 0.85
		"ster":
			return minf(1.0, t / 6.0)
		"wolk":
			# a soft shadow: in and out over the first and last 60 ticks
			return 0.08 * minf(1.0, t / 60.0) * minf(1.0, (t0 - t + 1.0) / 60.0)
		"stof":
			return 0.7 * sin(PI * t / t0)
		"stofje":
			return 0.55 * t / t0
		"regen":
			return 0.75
		"sneeuw":
			return 0.9 * minf(1.0, t / 20.0)
		"plas":
			return 0.6 * t / t0
		"munt":
			# not there before its turn, then whole, fading on the till
			if t0 - t < float(q.get("wacht", 0)):
				return 0.0
			return minf(1.0, t / 4.0)
	return minf(1.0, t / 8.0)

## Wings open or closed: the butterflies beat their wings every few ticks.
func vleugel_open(q: Dictionary) -> bool:
	return int(_tik + int(float(q["fase"]) * 3.0)) % 6 < 3

func _tel(soort: String) -> int:
	var n := 0
	for q in deeltjes:
		if q["soort"] == soort:
			n += 1
	return n

func _r(a: float, b: float) -> float:
	return _rnd.randf_range(a, b)
