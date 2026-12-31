class_name GlijdenBeurt
extends RefCounted
## Glijden maar! — the maths, pure and static (`.fanout/specs/godot/games-i-glijden.md`,
## design `docs/ontwerp/tien-kamers.md`).
##
## A number slides down and meets two gates, `< g1 | > g1` and, for what is more,
## `< g2 | > g2`: so g1 < g2 cut the numbers in three pools (0 left, 1 middle, 2
## right).  A round gives three swim rings, ONE for every pool, and a friend waits
## in one of the pools: which ring slides to him?  Three rounds a turn, the friend
## in another pool each time, the gates stay.
##
## The three rings of a round are always one table, one plus or minus and one bare
## number; over the three rounds each of those is the right one once, so neither
## the look of a ring nor its place says anything.
##   groep 4  gates 35..55 and 15, 20 or 25 further; all tables to 10 × 10,
##            + and − to 100 across the ten
##   groep 5  gates 200..400 and 250, 300 or 350 further; 4 × 70, 380 + 150,
##            1000 − 420, 605; some days the first gate is a sum itself (6 × 50)
## The numbers lie near a gate, and where it can be done a WRONG ring is a trap:
## its known mistake (the ten forgotten, a table beside it, the digits turned round)
## would have gone to the friend.

const KEER := "keer"
const SOM := "som"
const GETAL := "getal"
const MIN_TEKEN := "−"
const PROBEER := 14          ## draws per ring; the one with the best trap wins
const HOOGUIT := 400         ## ... and on until there is one at all

static func maak(n: int, band: int, dag: int, nr: int) -> Dictionary:
	var r := Sommen.Prng.new(n * 7919 + dag * 104729 + nr * 1299709 + band * 31 + 3)
	r.volgende()
	var b := 5 if band >= 5 else 4
	var g := poorten(n, b, dag, nr, r)
	var baden := schud([0, 1, 2], r)
	var goede := schud([KEER, SOM, GETAL], r)
	var vragen: Array = []
	var al := {}
	for i in 3:
		var bad: int = baden[i]
		var ringen := _ringen(b, g, bad, str(goede[i]), al, r)
		var goed := 0
		for q in ringen:
			al[str(q["t"])] = true
			if int(q["bad"]) == bad:
				goed = int(q["w"])
		vragen.append({"soort": "beeld", "icoon": "🛟", "zin": "Welke band glijdt naar je vriend?",
			"goed": goed, "bad": bad, "ringen": ringen})
	return {"poorten": [{"g": g[0], "t": _poort_tekst(g[0], b, dag + n + nr, r)}, {"g": g[1], "t": str(g[1])}],
		"vragen": vragen}

## The two gates of the turn, from the number of guests and the day.
static func poorten(n: int, band: int, dag: int, nr: int, r) -> Array:
	var stap: int = posmod(n + dag * 2 + nr, 5)
	var extra := kies(r, 3)
	if band == 4:
		var g1 := 35 + 5 * stap
		return [g1, g1 + 15 + 5 * extra]
	var h1 := 200 + 50 * stap
	return [h1, mini(700, h1 + 250 + 50 * extra)]

## Band 5, one day in three: the first gate carries a sum, the same on both planks.
static func _poort_tekst(g: int, band: int, dag: int, r) -> String:
	if band == 4 or posmod(dag, 3) != 1:
		return str(g)
	var uit: Array = []
	for a in range(3, 10):
		if g % (a * 10) == 0 and g / (a * 10) <= 9:
			uit.append("%d × %d" % [a, g / a])
	return str(g) if uit.is_empty() else str(uit[kies(r, uit.size())])

## Where a number goes: 0, 1 or 2.  Never asked for a number that IS a gate.
static func bad_van(w: int, g: Array) -> int:
	return 0 if w < int(g[0]) else (1 if w < int(g[1]) else 2)

## From where to where the numbers of a pool are drawn: beside its gate(s).
static func bereik(bad: int, g: Array, band: int) -> Vector2i:
	var naast := 1 if band == 4 else 5
	var ver := 16 if band == 4 else 130
	match bad:
		0: return Vector2i(maxi(10 if band == 4 else 100, int(g[0]) - ver), int(g[0]) - naast)
		1: return Vector2i(int(g[0]) + naast, int(g[1]) - naast)
	# (groep 5: to 200 past the gate, or 8 × 90, 9 × 80 and 9 × 90 are not all there)
	return Vector2i(int(g[1]) + naast, mini(100, int(g[1]) + 19) if band == 4 else mini(1000, int(g[1]) + 200))

static func _ringen(band: int, g: Array, vriend: int, goede: String, al: Dictionary, r) -> Array:
	var rest: Array = [KEER, SOM, GETAL]
	rest.erase(goede)
	rest = schud(rest, r)
	var uit: Array = []
	for bad in 3:
		var soort: String = goede if bad == vriend else str(rest.pop_back())
		var beste := {}
		var punten := -1
		for p in HOOGUIT:
			if p >= PROBEER and not beste.is_empty():
				break
			var q := _ring(soort, bereik(bad, g, band), band, r)
			if q.is_empty() or al.has(str(q["t"])):
				continue
			# the known mistake: for the right ring one that leads away from the
			# friend, for a wrong one one that leads straight to him
			var bij := false
			for m in q["mis"]:
				if (bad_van(int(m), g) == vriend) != (bad == vriend):
					bij = true
			var s := 1 if bij else 0
			if s > punten:
				punten = s
				beste = q
			if s == 1:
				break
		beste["bad"] = bad
		beste.erase("mis")
		uit.append(beste)
	return schud(uit, r)

## One ring of a kind with its value in [van, tot]: {w, t, mis: [known mistakes]}; {} when
## this draw found none.
static func _ring(soort: String, b: Vector2i, band: int, r) -> Dictionary:
	match soort:
		KEER: return _keer(b, band, r)
		SOM: return _plus(b, band, r) if kies(r, 2) == 0 else _min(b, band, r)
	var w := b.x + kies(r, b.y - b.x + 1)
	# digits that can be read the wrong way round, and in groep 5 often a nought
	if band == 5 and kies(r, 2) == 0:
		w -= posmod(w, 10) if kies(r, 2) == 0 else posmod(w, 100) - posmod(w, 10)
	if w < b.x or w > b.y or posmod(w, 10 if band == 4 else 100) == 0:
		return {}
	var t := str(w)
	var mis: Array = [int(t[1] + t[0])] if band == 4 else [int(t[0] + t[2] + t[1]), int(t[1] + t[0] + t[2])]
	return {"w": w, "t": t, "mis": mis}

static func _keer(b: Vector2i, band: int, r) -> Dictionary:
	var maal := 1 if band == 4 else 10
	var alle: Array = []
	for x in range(2, 11 if band == 4 else 10):
		for y in range(2, 11 if band == 4 else 10):
			var w := x * y * maal
			if w >= b.x and w <= b.y and (x < 10 or y < 10):
				alle.append([x, y])
	if alle.is_empty():
		return {}
	var k: Array = alle[kies(r, alle.size())]
	var x: int = k[0]
	var y: int = int(k[1]) * maal
	return {"w": x * y, "t": "%d × %d" % [x, y], "mis": [(x - 1) * y, (x + 1) * y]}

## Across the ten (groep 4) or the hundred (groep 5): the ten that is forgotten.
static func _plus(b: Vector2i, band: int, r) -> Dictionary:
	var u := 1 if band == 4 else 10
	var w := _rond(b.x + kies(r, b.y - b.x + 1), u)
	if w < b.x or w > b.y or posmod(w / u, 10) == 9:
		return {}
	var klein := (6 + kies(r, 34 if band == 4 else 24)) * u
	var groot := w - klein
	if groot < (11 if band == 4 else 110) or groot < klein:
		return {}
	if posmod(groot / u, 10) + posmod(klein / u, 10) < 10:
		return {}
	return {"w": w, "t": "%d + %d" % [groot, klein], "mis": [w - 10 * u]}

static func _min(b: Vector2i, band: int, r) -> Dictionary:
	var u := 1 if band == 4 else 10
	var w := _rond(b.x + kies(r, b.y - b.x + 1), u)
	if w < b.x or w > b.y:
		return {}
	var af := (6 + kies(r, 50)) * u
	var van := w + af
	# from a whole hundred or thousand is the best known one of all
	if kies(r, 3) == 0:
		van = 100 * u
		af = van - w
	if van > 100 * u or af < 6 * u or af > 79 * u or posmod(w / u, 10) == 0:
		return {}
	if posmod(van / u, 10) >= posmod(af / u, 10):
		return {}
	return {"w": w, "t": "%d %s %d" % [van, MIN_TEKEN, af], "mis": [w + 10 * u]}

static func _rond(w: int, u: int) -> int:
	return w - posmod(w, u)

static func kies(r, n: int) -> int:
	return mini(n - 1, int(r.volgende() * float(n)))

static func schud(rij: Array, r) -> Array:
	var uit := rij.duplicate()
	for i in range(uit.size() - 1, 0, -1):
		var j := kies(r, i + 1)
		var h = uit[i]
		uit[i] = uit[j]
		uit[j] = h
	return uit
