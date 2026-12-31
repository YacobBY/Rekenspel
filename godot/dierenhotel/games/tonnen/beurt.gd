class_name TonnenBeurt
extends RefCounted
## De tonnentoren — the maths, pure and static (`docs/ontwerp/tien-kamers.md`,
## `.fanout/specs/godot/games-i-tonnen.md`): the "rekenmuurtje".  Six drums, every
## drum the sum of the two it stands on:
##
##         5            0, 1, 2  the row on the ground
##       3   4          3 = 0 + 1,  4 = 1 + 2
##     0   1   2        5 = 3 + 4
##
## Three questions a turn, and the third is the sum of the child's own answers:
##   gewoon   the three on the ground are numbered, 3, 4 and 5 are asked
##   een gat  one of the ground drums is missing and the drum over it hangs on its
##            rope with its number (17 and ? under 43); then the other one, then the top
##
##   groep 4 (band 4): 17, 26, 18 -> 43, 44 -> 87.  Both lower sums cross the ten,
##            the top stays under 100; the MIDDLE drum is missing one day in three.
##   groep 5 (band 5): 175, 240, 160 -> 415, 400 -> 815.  Steps of five, both
##            lower sums cross the hundred, the top under 1000; a drum is missing in
##            every second turn, and it can be any of the three.
##
## The middle drum — it counts twice — comes from the guests and the day.

## The card asks, the DRUMS say the sum: it is not on the card (2026-12-31, after the play
## round: with `29 + 17 =` written out nobody had to look at the tower).
const T_TON := "Hoeveel zijn de twee samen?"
const T_GAT := "Welke ton past eronder?"
const T_TOP := "Welk getal komt bovenaan?"

## The two drums under drum 3, 4 and 5.
const ONDER := {3: [0, 1], 4: [1, 2], 5: [3, 4]}

static func maak(n: int, band: int, dag: int, nr: int) -> Dictionary:
	var r := Sommen.Prng.new(n * 7919 + dag * 104729 + nr * 1299709 + band * 31)
	for _i in 3:
		r.volgende()
	var vijf := band >= 5
	var y := midden(n, vijf, dag, nr)
	var paren := _paren(y, vijf)
	# the top across the ten (the hundred) too, two turns out of three
	var over := paren.filter(func(q: Vector2i) -> bool: return _over(q.x + y, y + q.y, 100 if vijf else 10))
	if not over.is_empty() and r.volgende() < 0.67:
		paren = over
	var paar: Vector2i = paren[mini(paren.size() - 1, int(r.volgende() * float(paren.size())))]
	var getal := [paar.x, y, paar.y, paar.x + y, y + paar.y, paar.x + 2 * y + paar.y]
	var gat := -1
	if vijf:
		if (dag + n + nr) % 2 == 0:
			gat = int(r.volgende() * 3.0)
	elif (dag + nr) % 3 == 0:
		gat = 1
	return {"getal": getal, "gat": gat, "volg": volgorde(gat), "vragen": _vragen(getal, gat, vijf)}

## The drums in the order they are asked.  The one that hangs over the gap — 3,
## or 4 when the right one is missing — is given.
static func volgorde(gat: int) -> Array:
	return [[3, 4, 5], [0, 4, 5], [1, 4, 5], [2, 3, 5]][gat + 1]

## The drum that hangs on its rope in a turn with a gap, -1 without one.
static func hangt(gat: int) -> int:
	return -1 if gat < 0 else (4 if gat == 2 else 3)

## The middle drum: 11..24 from the guests and the day (110..245 in groep 5),
## never one with a nought at the end that no neighbour can carry across the ten.
static func midden(n: int, vijf: bool, dag: int, nr: int) -> int:
	var i := posmod(n + dag + 5 * nr, 14)
	if vijf:
		var g := 110 + 10 * i + (5 if (dag + nr) % 2 == 1 else 0)
		return g if g % 100 >= 10 else g + 50
	var k := 11 + i
	return 25 if k == 20 else k

static func _over(a: int, b: int, stap: int) -> bool:
	return a % stap + b % stap >= stap

## Every pair of outer drums that goes with `y`: both sums cross the ten (the
## hundred), all numbers of the wall different, the top not small and not over.
static func _paren(y: int, vijf: bool) -> Array:
	var stap := 100 if vijf else 10
	var van := 105 if vijf else 12
	var tot := 395 if vijf else 39
	var per := 5 if vijf else 1
	var uit: Array = []
	for x in range(van, tot + 1, per):
		if not _over(x, y, stap):
			continue
		for z in range(van, tot + 1, per):
			var top := x + 2 * y + z
			if not _over(y, z, stap) or top > (995 if vijf else 99) or top < (600 if vijf else 60):
				continue
			var alle := {x: 1, y: 1, z: 1, x + y: 1, y + z: 1, top: 1}
			if alle.size() == 6:
				uit.append(Vector2i(x, z))
	return uit

static func _vragen(getal: Array, gat: int, vijf: bool) -> Array:
	# not 100 and 1000: the slate would have a box more for that one number
	var tot := 999 if vijf else 99
	var uit: Array = []
	for i in volgorde(gat):
		var v := {"soort": "getal", "min": 0, "max": tot, "goed": int(getal[i])}
		if i < 3:
			# the missing drum on the ground: 17 + ? = 43, ? + 26 = 43
			var haak := hangt(gat)
			var o: Array = ONDER[haak]
			var ander: int = getal[o[0]] if o[1] == i else getal[o[1]]
			v["icoon"] = "🥁"
			v["zin"] = T_GAT
			# the ten that was not borrowed (43 − 17 → 36), the two numbers just added
			v["liever"] = _liever([_plus(v["goed"], vijf), getal[haak] + ander], v["goed"], tot)
		else:
			v["icoon"] = "⭐" if i == 5 else "🥁"
			v["zin"] = T_TOP if i == 5 else T_TON
			# the carry forgotten; at the top the middle drum counted once.  Never a ten too
			# many beside a ten too few (play round 2026-12-31): `26 36 46` gives the answer
			# away as the middle of three, and `2` for 17 + 19 fools nobody
			var l: Array = [_min(v["goed"], vijf)]
			if i == 5:
				l.push_front(int(getal[0]) + int(getal[1]) + int(getal[2]))
			v["liever"] = _liever(l, v["goed"], tot)
		uit.append(v)
	return uit

static func _plus(g: int, vijf: bool) -> int:
	return g + (100 if vijf else 10)

static func _min(g: int, vijf: bool) -> int:
	return g - (100 if vijf else 10)

static func _liever(l: Array, goed: int, tot: int) -> Array:
	var uit: Array = []
	for x in l:
		if int(x) != goed and int(x) > 0 and int(x) <= tot and not uit.has(int(x)):
			uit.append(int(x))
	return uit

## What the child may see of the six drums while question `stap` stands (or, with
## `klaar`, after its right answer): per drum {n, s} — s = "vast" it stands,
## "hangt" on its rope, "vraag" it is asked, "leeg" its place, not asked yet; the
## number only where the child knows it, else -1.
static func toren(b: Dictionary, stap: int, klaar := false) -> Array:
	var uit: Array = []
	var volg: Array = b.get("volg", [])
	var gat := int(b.get("gat", -1))
	for i in 6:
		var w := volg.find(i)
		var s := "vast"
		if w > stap or (w == stap and not klaar):
			s = "vraag" if w == stap else "leeg"
		elif i == hangt(gat) and stap == 0 and not klaar:
			s = "hangt"
		uit.append({"s": s, "n": int(b["getal"][i]) if s in ["vast", "hangt"] else -1})
	return uit

## The drum that is the sum of the two in the question: `=` stands under it.
static func boven(b: Dictionary, stap: int) -> int:
	var volg: Array = b.get("volg", [])
	if stap >= volg.size():
		return -1
	return int(volg[stap]) if int(volg[stap]) >= 3 else hangt(int(b.get("gat", -1)))

## The two drums the question adds up: the plus sign stands between them.
static func samen(b: Dictionary, stap: int) -> Array:
	var volg: Array = b.get("volg", [])
	if stap >= volg.size():
		return []
	var i := int(volg[stap])
	return ONDER[i] if i >= 3 else ONDER[hangt(int(b.get("gat", -1)))]
