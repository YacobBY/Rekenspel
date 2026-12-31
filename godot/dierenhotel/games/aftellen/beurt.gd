class_name AftellenBeurt
extends RefCounted
## Aftellen maar! — the maths, pure and static (`docs/ontwerp/tien-kamers.md`): a row of
## numbers that counts down in equal jumps, three of them given.  The child finds the jump
## and writes the next two; then the row goes on FURTHER DOWN and hides one in the middle:
##
##   94 · 87 · 80 · ▢ · ▢      ⋮      45 · ▢ · 31
##
## so the rule is used on a number he did not just write (play round of 2026-12-31: with
## three in a row the third was the same step again).
##
##   groep 4: d = 4, 6, 7, 8 or 9 from the guests and the turn, from 100 − (day mod d); so
##            94, 87, 80 → 73, 66 … 45, ▢, 31.  The hidden one always lies across a ten.
##   groep 5: d = 15 .. 120 up to 1000, the hidden one across a hundred; one turn in three
##            the row HALVES instead: 832, 416, 208 → 104, 52, and there it simply goes on:
##            52, ▢, 13 (every half is a new sum, and there is nothing left to skip).
##
## (The design also names a doubling row: a rocket counts DOWN, so it is left out; and jumps
## to 150: with those a row to 1000 is too short to go on further down.)

const GEGEVEN := 3
const SPRONG4: Array[int] = [4, 6, 7, 8, 9]
const SPRONG5: Array[int] = [15, 25, 30, 40, 60, 70, 75, 120]
## ... and what the first number is a multiple of, per jump.
const KORREL5: Array[int] = [5, 5, 10, 10, 10, 10, 25, 10]
## The last number of a halving row; the first is 64 times as much (576 .. 960).
const HALF5: Array[int] = [9, 10, 11, 12, 13, 14, 15]
const ZIN := "Welk getal komt nu?"
const ZIN_TUSSEN := "Welk getal hoort ertussen?"
## The three further down begin at the 7th number of the row at the earliest (one is
## skipped then), at the 11th at the latest.
const VER_VAN := 6
const VER_TOT := 10

## {"soort": "min" | "half", "d": the jump (0 when halving), "rij": the numbers that come on
## the tower, down, "gat": before which of them the row skips some, -1 = nowhere,
## "over": how many it skips}.  The jump moves on with the TURN alone: day and turn go up
## together for a child who plays once a day, and with both in it he would only ever meet
## two of the jumps.
static func rij(n: int, band: int, dag: int, nr: int) -> Dictionary:
	var r := Sommen.Prng.new(n * 7919 + dag * 104729 + nr * 1299709 + 5)
	if band <= 4:
		var d := SPRONG4[posmod(n + 2 + 2 * nr, SPRONG4.size())]
		return _min(100 - posmod(dag + 2 * nr, d), d, 10, r)
	if posmod(n + nr, 3) == 0:
		var eind := HALF5[posmod(n + 5 * dag + 7 * nr + int(r.volgende() * 3.0), HALF5.size())]
		var uit: Array[int] = []
		for i in 7:
			uit.append(eind << (6 - i))
		return {"soort": "half", "d": 0, "rij": uit, "gat": -1, "over": 0}
	var k := posmod(n + 3 * nr, SPRONG5.size())
	var starts := starts5(k)
	return _min(starts[int(r.volgende() * float(starts.size())) % starts.size()], SPRONG5[k], 100, r)

static func _min(s: int, d: int, maat: int, r: Sommen.Prng) -> Dictionary:
	var kan := verder(s, d, maat)
	var k := kan[int(r.volgende() * float(kan.size())) % kan.size()]
	var uit: Array[int] = []
	for i in [0, 1, 2, 3, 4, k, k + 1, k + 2]:
		uit.append(s - int(i) * d)
	return {"soort": "min", "d": d, "rij": uit, "gat": 5, "over": k - 5}

## Where the row may go on further down: the hidden number lies across a ten (a hundred)
## from the one before it, has two digits, and the last one stays above nought.
static func verder(s: int, d: int, maat: int) -> Array[int]:
	var uit: Array[int] = []
	for k in range(VER_VAN, VER_TOT + 1):
		var van := s - k * d
		if van - 2 * d > 0 and van - d >= 10 and van % maat != 0 and van / maat != (van - d) / maat:
			uit.append(k)
	return uit

## The first numbers a row with jump `k` may have.
static func starts5(k: int) -> Array[int]:
	var uit: Array[int] = []
	var s := 1000
	while s >= 400:
		if not verder(s, SPRONG5[k], 100).is_empty():
			uit.append(s)
		s -= KORREL5[k]
	return uit

## Which numbers of the row are asked, one per tank.
static func gevraagd(b: Dictionary) -> Array[int]:
	var uit: Array[int] = [3, 4, 5]
	if int(b["gat"]) >= 0:
		uit[2] = 6
	return uit

static func maak(n: int, band: int, dag: int, nr: int) -> Dictionary:
	var b := rij(n, band, dag, nr)
	var r: Array[int] = b["rij"]
	var vragen: Array = []
	for i in gevraagd(b):
		var tussen: bool = vragen.size() == 2
		vragen.append({"soort": "getal", "zin": ZIN_TUSSEN if tussen else ZIN, "icoon": "🚀",
			"som": ("%d · __ · %d" % [r[i - 1], r[i + 1]]) if tussen \
				else "%d · %d · %d · __" % [r[i - 3], r[i - 2], r[i - 1]],
			"goed": r[i], "liever": fouten(b, i, band),
			"min": 0, "max": 99 if band <= 4 else 999})
	return {"vragen": vragen, "rij": r, "soort": b["soort"], "d": b["d"], "gat": b["gat"], "over": b["over"]}

## The slips a child really makes on number `i` of the row, never the answer itself nor a
## number that stands beside it.
static func fouten(b: Dictionary, i: int, band: int) -> Array[int]:
	var r: Array[int] = b["rij"]
	var goed := r[i]
	var van := r[i - 1]
	var na := r[i + 1] if i + 1 < r.size() else -1
	var wens: Array[int] = []
	if str(b["soort"]) == "half":
		# a ten too much or too little when halving an odd ten; the jump before once more
		wens = [goed + 10, goed - 10, goed + 5, goed - 5, van - 10]
	else:
		var d := int(b["d"])
		wens = [kleinste_van_grootste(van, d), goed + (10 if band <= 4 or d < 100 else 100),
			goed - 1 if band <= 4 else goed - 10, goed + 1 if band <= 4 else goed + 5,
			goed - 10 if band <= 4 else goed - 100, van + d]
	var uit: Array[int] = []
	for w in wens:
		if w != goed and w != van and w != na and w > 0 and w <= (99 if band <= 4 else 999) and not uit.has(w):
			uit.append(w)
	return uit

## 86 − 7 = 81: in every column the small digit from the large one.
static func kleinste_van_grootste(a: int, b: int) -> int:
	var uit := 0
	var tien := 1
	while a > 0 or b > 0:
		uit += absi(a % 10 - b % 10) * tien
		a = a / 10
		b = b / 10
		tien *= 10
	return uit
