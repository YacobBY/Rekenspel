class_name KoffertorenBeurt
extends RefCounted
## De koffertoren — the maths, pure and static (`docs/ontwerp/tien-kamers.md`).
##
## Two lifts a turn, the second one higher and with another belt.  A lift is LIJN cm
## high.  Band 4: one suitcase (`vast`) is in already, and exactly TWO of the five on
## the belt fill the rest: 85 − 40 = 45 = 27 + 18, always across the ten.  Band 5: the
## lift is empty and exactly THREE of the five fill it: 240 = 85 + 65 + 90.  The other
## suitcases are the mistakes a child makes: the partner one off, the partner ten more
## or ten less (the forgotten ten), a set that comes out just beside the line.  `past`
## is proven to be the ONLY subset of any size that fits.
##
## A turn: {liften: [LIFT, LIFT], vragen: [one question in the picture per lift]},
## LIFT = {lijn, vast (0 = empty), bak: [5 lengths in cm], past: [places in bak]}.

const AANTAL := 5
const ZIN := "Welke koffers maken de lift vol?"

const LIFTEN := 2

static func maak(n: int, band: int, dag: int, nr: int) -> Dictionary:
	var r := Sommen.Prng.new(n * 7919 + dag * 104729 + nr * 1299709 + band * 31)
	var liften: Array = []
	var vragen: Array = []
	for k in LIFTEN:
		var b := een_lift(r, lijn(n, band, dag, nr, k), band)
		liften.append(b)
		vragen.append({"soort": "beeld", "icoon": "🧳", "zin": ZIN, "goed": sleutel(b["past"])})
	return {"liften": liften, "vragen": vragen}

## One lift of `h` cm with its belt.
static func een_lift(r: Sommen.Prng, h: int, band: int) -> Dictionary:
	for _poging in 4000:
		var b := _groep5(r, h) if band >= 5 else _groep4(r, h)
		if not b.is_empty():
			return b
	return {"lijn": 85, "vast": 40, "bak": [27, 19, 28, 18, 37], "past": [0, 3]}

## The height of lift `k`: by the guests and the day, a second turn another one, and
## the second lift always the higher of the two (groep 4 by 15 or 20 cm, groep 5 by
## 60 to 110).
static func lijn(n: int, band: int, dag: int, nr: int, k: int) -> int:
	var d := posmod(dag + 2 * nr + 2 * k, 5)
	var g := clampi(n, 1, 8)
	if band >= 5:
		return (150 if k == 0 else 240) + 10 * g + 10 * (d if k == 0 else mini(d, 3))
	return (58 if k == 0 else 76) + 2 * g + d

static func _tussen(r: Sommen.Prng, a: int, b: int) -> int:
	return a + int(r.volgende() * float(b - a + 1))

static func _groep4(r: Sommen.Prng, h: int) -> Dictionary:
	var x := _tussen(r, 15, 44)
	var y := _tussen(r, 15, 44)
	var nodig := x + y
	# across the ten, two suitcases a child can tell apart, a rest that is worth it
	if x % 10 + y % 10 < 11 or absi(x - y) < 4:
		return {}
	if nodig * 100 < h * 40 or nodig * 100 > h * 74 or h - nodig < 14:
		return {}
	var af := 1 if r.volgende() < 0.5 else -1
	# the forgotten ten: this one with its partner makes ten too much — or ten too
	# little, or the tallest suitcase of the belt would hardly ever be a right one
	var tien := (x if r.volgende() < 0.5 else y) + (10 if r.volgende() < 0.35 else -10)
	return _pak(r, h, h - nodig, [x, y], [x + af, y + af, tien])

static func _groep5(r: Sommen.Prng, h: int) -> Dictionary:
	var laag := maxi(7, int(h * 0.042))
	var hoog := int(h * 0.094)
	var x := 5 * _tussen(r, laag, hoog)
	var y := 5 * _tussen(r, laag, hoog)
	var z := h - x - y
	if z < 5 * laag or z > 5 * hoog or x == y or y == z or x == z:
		return {}
	# two of the three end in a five, so it goes across the ten
	var vijven := 0
	for q in [x, y, z]:
		vijven += int(q % 10 == 5)
	if vijven != 2:
		return {}
	var drie := [x, y, z]
	var a: int = drie[_tussen(r, 0, 2)] + (10 if r.volgende() < 0.5 else -10)
	var b: int = drie[_tussen(r, 0, 2)] + (5 if r.volgende() < 0.5 else -5)
	return _pak(r, h, 0, drie, [a, b])

## Put it on the belt in a random order — or not, when it is not a clean question.
static func _pak(r: Sommen.Prng, h: int, vast: int, goed: Array, mis: Array) -> Dictionary:
	var alle := goed + mis
	for i in alle.size():
		if int(alle[i]) < 14 or int(alle[i]) == vast:
			return {}
		for j in i:
			if alle[i] == alle[j]:
				return {}
	var orde: Array = range(alle.size())
	for i in range(orde.size() - 1, 0, -1):
		var j := int(r.volgende() * float(i + 1))
		var t = orde[i]
		orde[i] = orde[j]
		orde[j] = t
	var bak: Array = []
	var past: Array = []
	for i in orde.size():
		bak.append(int(alle[orde[i]]))
		if int(orde[i]) < goed.size():
			past.append(i)
	var b := {"lijn": h, "vast": vast, "bak": bak, "past": past}
	if passende(b).size() != 1 or not _bijna(b):
		return {}
	return b

## Every set of suitcases that fills the lift exactly, whatever its size.
static func passende(b: Dictionary) -> Array:
	var uit: Array = []
	var bak: Array = b["bak"]
	for m in range(1, 1 << bak.size()):
		var som := int(b["vast"])
		var wie: Array = []
		for i in bak.size():
			if m & (1 << i):
				som += int(bak[i])
				wie.append(i)
		if som == int(b["lijn"]):
			uit.append(wie)
	return uit

## Is there a set of the right size that comes out just beside the line?  Without
## one the eye alone would find the answer.
static func _bijna(b: Dictionary) -> bool:
	var bak: Array = b["bak"]
	var hoeveel: int = (b["past"] as Array).size()
	var dicht := 1 if int(b["vast"]) > 0 else 10
	for m in range(1, 1 << bak.size()):
		var som := int(b["vast"])
		var tel := 0
		for i in bak.size():
			if m & (1 << i):
				som += int(bak[i])
				tel += 1
		if tel == hoeveel and som != int(b["lijn"]) and absi(som - int(b["lijn"])) <= dicht:
			return true
	return false

# --------------------------------------------------------------- het stapelen

## The set as one value, in the order of the belt: it does not matter which
## suitcase went in first.
static func sleutel(erin: Array) -> String:
	var s: Array = erin.map(func(q) -> int: return int(q))
	s.sort()
	return "+".join(s.map(func(q) -> String: return str(q)))

static func hoogte(b: Dictionary, erin: Array) -> int:
	var som := int(b["vast"])
	for i in erin:
		som += int((b["bak"] as Array)[int(i)])
	return som

## What the lift does with this stack: `raak` it is full, `hoog` it pokes over the
## line, `laag` nothing on the belt fits in what is left, `verder` go on.
static func stand(b: Dictionary, erin: Array) -> String:
	var over := int(b["lijn"]) - hoogte(b, erin)
	if over == 0:
		return "raak"
	if over < 0:
		return "hoog"
	for i in (b["bak"] as Array).size():
		if not erin.has(i) and int(b["bak"][i]) <= over:
			return "verder"
	return "laag"
