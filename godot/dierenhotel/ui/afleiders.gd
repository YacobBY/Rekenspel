class_name Afleiders
extends RefCounted
## Four answers to choose from for a number question, exactly one of them right
## (owner, 2026-09-14: "altijd alles multiple choice met max 4 opties", one tap
## answers, there is no ✓ key any more).
##
## The wrong ones are the slips a child really makes, in this order:
##   1. what the game names in `liever` (the two numbers in the sum, the price
##      instead of the change, …) — the same "numbers you can see" rule as the
##      frozen `Sommen.Zwembad.keuze_getallen`;
##   2. neighbours of the answer (± 1, 2, 10, 3, 5, 4), in an order drawn from
##      the seed, so the right button is not always the second from the left;
##   3. counting on from the answer, as filler.
## Never below `min` (0), never above `max`, never a duplicate; the strip is
## sorted, so the child reads it like a number line.  Same seed, same strip:
## after a slip the card comes back with the very same four choices.
## `mijd` (2026-11-19, the dutje): numbers to leave out when the strip can be
## filled without them — after a nap the question shows new wrong ones.

const AANTAL := 4
const BUREN: Array[int] = [1, -1, 2, -2, 10, -10, 3, -3, 5, -5, 4, -4]

static func vier(goed: int, zaad: int, o: Dictionary = {}) -> Array[int]:
	if bool(o.get("spreid", false)):
		return _gespreid(goed, zaad, o)
	var laag: int = int(o.get("min", 0))
	var hoog: int = int(o.get("max", 99))
	var uit: Array[int] = [goed]
	var mijd: Array = o.get("mijd", [])
	var streng := [not mijd.is_empty()]
	var neem := func(v: int) -> void:
		if uit.size() < AANTAL and v >= laag and v <= hoog and not uit.has(v) \
				and not (streng[0] and mijd.has(v)):
			uit.append(v)
	for v in o.get("liever", []):
		neem.call(int(v))
	var rnd := Sommen.Lcg31.new(zaad * 31 + goed * 7 + 1)
	var buren: Array[int] = BUREN.duplicate()
	for i in range(buren.size() - 1, 0, -1):
		var j: int = mini(i, int(rnd.volgende() * float(i + 1)))
		var t := buren[i]
		buren[i] = buren[j]
		buren[j] = t
	for b in buren:
		neem.call(goed + b)
	var v2 := goed + 1
	while uit.size() < AANTAL and v2 <= hoog:
		neem.call(v2)
		v2 += 1
	v2 = goed - 1
	while uit.size() < AANTAL and v2 >= laag:
		neem.call(v2)
		v2 -= 1
	if uit.size() < AANTAL and streng[0]:
		# no room without them (a tight min/max): fill as before
		streng[0] = false
		for b in buren:
			neem.call(goed + b)
		v2 = goed + 1
		while uit.size() < AANTAL and v2 <= hoog:
			neem.call(v2)
			v2 += 1
	uit.sort()
	return uit

## `spreid: true` (2026-12-11, after the blind check of the eighteen new games:
## with three named slips a strip had the same shape every turn, so the right
## answer always stood on the same button and a child could pass without doing
## the sum).  The place of the right answer on the sorted strip is drawn from the
## seed — first, second, third or last, each as likely where `min`/`max` leave
## room — and the wrong ones are then taken per side: the slips the game names
## first, then the neighbours (from 20 on the two with the same last digit
## first: ± 10, the forgotten ten — but never both on one strip), then
## counting on.  Same seed, same strip;
## `mijd` as in `vier`: left out while the strip can be filled without them.
## A game opts in per card; a card that does not ask for it gets the strip it
## always got.
##
## The seed is MIXED first (`_meng`, review kern F7, 2026-12-13): `Ui` seeds a
## card with `hash(id) % 100003 + dag · 17`, so from one day to the next the
## seed moves by a fixed step, and the third draw of the LCG is linear in its
## seed — the place walked a staircase over the days (3 3 2 2 1 1 0 0 …) or
## stood still for five days in a row: even in count, learnable in order.
## Where `min`/`max` leave no room on one side the place is drawn evenly from
## the places that are open: an answer AT `min` is always first (inherent to a
## sorted strip), one just above it first or second.  And where the
## range does not hold three wrong numbers near the answer (`max − min < 3`, or
## an answer outside `min`..`max`) this is the old `vier` exactly (F6).
static func _gespreid(goed: int, zaad: int, o: Dictionary) -> Array[int]:
	var laag: int = int(o.get("min", 0))
	var hoog: int = int(o.get("max", 99))
	var mijd: Array = o.get("mijd", [])
	var h := _meng(zaad * 31 + goed * 7 + 1)
	var rnd := Sommen.Lcg31.new(_meng(h + 0x9E3779B9) & 0x7FFFFFFF)
	var buren: Array[int] = BUREN.duplicate()
	for i in range(buren.size() - 1, 0, -1):
		var j: int = mini(i, int(rnd.volgende() * float(i + 1)))
		var t := buren[i]
		buren[i] = buren[j]
		buren[j] = t
	if goed >= 20:
		buren.erase(10)
		buren.erase(-10)
		buren.push_front(-10)
		buren.push_front(10)
	var wens: Array[int] = []
	for v in o.get("liever", []):
		wens.append(int(v))
	for b in buren:
		wens.append(goed + b)
	for d in range(1, 13):
		wens.append(goed + d)
		wens.append(goed - d)
	var onder: Array[int] = []
	var boven: Array[int] = []
	for ronde in 2:
		# round 0 leaves `mijd` out; round 1 (no room without them) lets them in
		for v in wens:
			if v == goed or v < laag or v > hoog or onder.has(v) or boven.has(v):
				continue
			if ronde == 0 and mijd.has(v):
				continue
			if v < goed:
				onder.append(v)
			else:
				boven.append(v)
		if onder.size() + boven.size() >= AANTAL - 1:
			break
	if onder.size() + boven.size() < AANTAL - 1:
		# no three wrong numbers near the answer: the old way, which counts on
		# through the whole range (and is never shorter)
		var oud := o.duplicate()
		oud.erase("spreid")
		return vier(goed, zaad, oud)
	# the place = how many wrong ones stand below the answer, drawn evenly from
	# the places `min`/`max` leave open (a free draw clamped to the room piled
	# the shut places onto the nearest open one: an answer 1 above `min` stood
	# second three times out of four)
	var n_min: int = maxi(0, AANTAL - 1 - boven.size())
	var n_max: int = mini(AANTAL - 1, onder.size())
	var n_onder: int = n_min + h % (n_max - n_min + 1)
	var n_boven: int = AANTAL - 1 - n_onder
	var laag_deel: Array[int] = onder.slice(0, n_onder)
	var hoog_deel: Array[int] = boven.slice(0, n_boven)
	# Never BOTH tens (2026-12-13): `goed − 10, goed, goed + 10` on one strip
	# gives the answer away as the middle of three with the same last digit —
	# after a nap (no named slips) that was most strips.  One goes: the one the
	# game did not name, else the seed picks; its side takes its next number.
	var min10 := goed - 10
	var plus10 := goed + 10
	var genoemd: Array = o.get("liever", [])
	var min_genoemd := genoemd.has(min10)
	var plus_genoemd := genoemd.has(plus10)
	# a game that names BOTH tens as its own slips (foto, oogst) keeps them:
	# there the tens are the real mistakes, and dropping one puts a neighbour
	# with another last digit beside the answer (a worse tell, measured)
	if laag_deel.has(min10) and hoog_deel.has(plus10) and not (min_genoemd and plus_genoemd):
		var weg_laag: bool = plus_genoemd if min_genoemd != plus_genoemd else (((h >> 8) & 1) == 0)
		if weg_laag and onder.size() <= n_onder:
			weg_laag = false
		elif not weg_laag and boven.size() <= n_boven:
			weg_laag = true
		if weg_laag and onder.size() > n_onder:
			laag_deel.erase(min10)
			laag_deel.append(onder[n_onder])
		elif not weg_laag and boven.size() > n_boven:
			hoog_deel.erase(plus10)
			hoog_deel.append(boven[n_boven])
	var uit: Array[int] = [goed]
	uit.append_array(laag_deel)
	uit.append_array(hoog_deel)
	uit.sort()
	return uit

## A 32-bit integer mix (murmur3's `fmix32`): a step of one in `x` changes
## every bit of the result, so seeds that walk by a fixed step give places that
## do not.  Pure integer arithmetic, the same on every platform.
static func _meng(x: int) -> int:
	x = x & 0xFFFFFFFF
	x ^= x >> 16
	x = _maal32(x, 0x85EBCA6B)
	x ^= x >> 13
	x = _maal32(x, 0xC2B2AE35)
	x ^= x >> 16
	return x

## `a · b` modulo 2³², without a 64-bit overflow: b in two 16-bit halves.
static func _maal32(a: int, b: int) -> int:
	var laag := a * (b & 0xFFFF)
	var hoog := ((a * (b >> 16)) & 0xFFFF) << 16
	return (laag + hoog) & 0xFFFFFFFF
