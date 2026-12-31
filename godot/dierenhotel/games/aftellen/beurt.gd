class_name AftellenBeurt
extends RefCounted
## Aftellen maar! — the maths, pure and static (`docs/ontwerp/tien-kamers.md`): a row of six
## numbers that counts down in equal jumps, three of them given.  The child finds the jump
## and writes the next three.
##
##   groep 4: d = 3..9 from the guests and the turn, from 100 − (day mod d); so 94, 87, 80
##            → 73, 66, 59.  Every row crosses a ten in the part that is asked.
##   groep 5: d = 15 .. 150 up to 1000, always across a hundred; one turn in three the row
##            HALVES instead: 800, 400, 200 → 100, 50, 25.
##
## (The design also names a doubling row: a rocket counts DOWN, so it is left out.)

const AANTAL := 6            ## the rungs of the launch tower
const GEGEVEN := 3
const SPRONG5: Array[int] = [15, 25, 30, 40, 60, 70, 125, 150]
## ... and what the first number is a multiple of, per jump.
const KORREL5: Array[int] = [5, 5, 10, 10, 10, 10, 25, 10]
## The last number of a halving row; the first is 32 times as much (480 .. 992).
const HALF5: Array[int] = [15, 18, 20, 21, 22, 23, 24, 25, 27, 28, 30, 31]
const ZIN := "Welk getal komt nu?"

## The jump moves on with the TURN alone: day and turn go up together for a child who plays
## once a day, and with both in it he would only ever meet two of the jumps.
## {"soort": "min" | "half", "d": the jump (0 when halving), "rij": six numbers, down}
static func rij(n: int, band: int, dag: int, nr: int) -> Dictionary:
	if band <= 4:
		var d := 3 + posmod(n - 1 + 3 * nr, 7)
		return _min(100 - posmod(dag + 2 * nr, d), d)
	var r := Sommen.Prng.new(n * 7919 + dag * 104729 + nr * 1299709 + 5)
	if posmod(n + nr, 3) == 0:
		var eind := HALF5[posmod(n + 5 * dag + 7 * nr + int(r.volgende() * 3.0), HALF5.size())]
		var uit: Array[int] = []
		for i in AANTAL:
			uit.append(eind << (AANTAL - 1 - i))
		return {"soort": "half", "d": 0, "rij": uit}
	var k := posmod(n + 3 * nr, SPRONG5.size())
	var starts := starts5(k)
	return _min(starts[int(r.volgende() * float(starts.size())) % starts.size()], SPRONG5[k])

static func _min(s: int, d: int) -> Dictionary:
	var uit: Array[int] = []
	for i in AANTAL:
		uit.append(s - i * d)
	return {"soort": "min", "d": d, "rij": uit}

## The first numbers a row with jump `k` may have: the last one stays above nought, and one
## of the three jumps that are ASKED goes across a hundred.
static func starts5(k: int) -> Array[int]:
	var d := SPRONG5[k]
	var uit: Array[int] = []
	var s := 1000
	while s >= 400 and s - (AANTAL - 1) * d > 0:
		var over := false
		for i in range(GEGEVEN, AANTAL):
			var van := s - (i - 1) * d
			if floori(float(van) / 100.0) != floori(float(van - d) / 100.0) and van % 100 != 0:
				over = true
		if over:
			uit.append(s)
		s -= KORREL5[k]
	return uit

static func maak(n: int, band: int, dag: int, nr: int) -> Dictionary:
	var b := rij(n, band, dag, nr)
	var r: Array[int] = b["rij"]
	var vragen: Array = []
	for i in range(GEGEVEN, AANTAL):
		vragen.append({"soort": "getal", "zin": ZIN, "icoon": "🚀",
			"som": "%d · %d · %d · __" % [r[i - 3], r[i - 2], r[i - 1]],
			"goed": r[i], "liever": fouten(b, i, band),
			"min": 0, "max": 99 if band <= 4 else 999})
	return {"vragen": vragen, "rij": r, "soort": b["soort"], "d": b["d"]}

## The slips a child really makes on rung `i`, never the answer itself.
static func fouten(b: Dictionary, i: int, band: int) -> Array[int]:
	var r: Array[int] = b["rij"]
	var goed := r[i]
	var van := r[i - 1]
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
		if w != goed and w != van and w > 0 and w <= (99 if band <= 4 else 999) and not uit.has(w):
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
