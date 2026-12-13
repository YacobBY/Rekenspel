extends RefCounted
## spiegel — the numbers and the sentences of one turn of Spiegelmaskers
## (PLAN.md §3.7.2, M3).  Pure and static: no world, no ctx, so the tests can
## walk every band and every day without a turn running.
##
## THE MATHS IS THE GAME'S OWN.  `core/sommen.gd` is frozen; this file only
## READS `Sommen.Prng`, the seeded mulberry32 every game shares, so a day
## always gives the same mask and a reload the same question.
##
## A mask is a board of R rows × K columns with a fold line down the middle —
## and in groep 5 a second one across it.  One side is already stuck full of
## pink dots; the other side has to become its mirror image:
##   band 3 (groep 3): left L dots, right already R0 of their mirrors
##                     "how many more on the right?"          L − R0 =   (minus)
##   band 4 (eind groep 4, owner 2026-11-15): a board of 6 × 8, four columns a
##                     side; left L = 11 … 18 dots in ROWS of four (full rows
##                     from the top, the rest loose below), right already the
##                     mirror of all but the last four
##                     "how many dots will the mask have?"    L + L =    (doubling a
##                     two-digit number, 14 + 14, 17 + 17 across the ten)
##   band 5 (groep 5, rule 2 since 2026-12-11): a board of 6 × 10, two fold
##                     lines, so four quarters of 3 × 5; the top left quarter
##                     Q dots in ROWS of five (a full ten-frame from Q = 10 on),
##                     Q from the day in lo … 12, lo = 6 (N ≤ 2) … 9 (N ≥ 7);
##                     the top right its mirror, the bottom half the mirror of
##                     all but four
##                     "how many dots will the mask have?"    4 × Q =    (4 × 12:
##                     beyond the tables, the distributive strategy 4 × 10 + 4 × 2)
##                     Wrong answers: the forgotten ten and a ten too many
##                     (4Q ∓ 10, the same last digit), one quarter forgotten (3Q;
##                     2Q when 3Q is already there).
##                     Rule 1 (before 2026-12-11, a turn stored without `regel`):
##                     the 6 × 8 board, Q = 6 … 10 in rows of four, `Q × 4 =` —
##                     kept so an open question in an older save comes back
##                     unchanged (R2).
## The board cannot hold 50 + 50 dots (a dot is a cell, the cells must stay
## large enough to tap on a phone), so band 4 doubles what 24 cells a side can
## show — a two-digit count laid out in rows of four so it can be counted — and
## does not ask every dot: the four last ones are placed.
## After the sum every missing dot is placed one by one, and each placement is
## a mirror question of its own: of three coloured marks on the empty side,
## which one is the mirror image of the dot that shines?  The wrong marks are
## the classic slips: the dot SHIFTED instead of mirrored, and the mirror one
## row off.  More guests, more dots (T grows with N, the one scale rule).

const ZAAD := 51329

## The number rule of a NEW turn; stored in the turn (`regel`), so an older
## open question keeps its own rule (R2).  1: band 5 `Q × 4`, Q 6 … 10 on 6 × 8;
## 2 (2026-12-11): band 5 `4 × Q`, Q lo … 12 on 6 × 10.  Band 3 is the same
## under both; band 4 has the same sum, and under rule 2 (fix-ronde
## 2026-12-13) bands 4 and 5 get the strip of `_strook`.
const REGEL := 2
## Band 5, rule 2: the most dots in a quarter (3 × 5 cells: three stay free,
## so the last dot to place still has two wrong marks).
const Q5_HOOG := 12
## The strip's ceiling for band 5, rule 2 (4 × 12 + 10 = 58 must fit).
const MAX5 := 99

## Band 5, rule 2: the fewest dots in a quarter — more guests, more dots (the
## one scale rule): 6 for 1–2 guests, 7 for 3–4, 8 for 5–6, 9 from 7.
static func q5_laag(n: int) -> int:
	return clampi(6 + (maxi(1, n) - 1) / 2, 6, 9)

## Child text, verbatim.  The pictogram is the card's `icoon`.
const ICOON := "🎭"
const ICOON_PLAK := "🪞"
const ICOON_AF := "✨"
const T_NOG := "Hoeveel stippen nog rechts?"              ## 4 woorden, 27 tekens
## Short enough for one line of the maths bar on a 360 wide phone (≈ 28
## characters, like oogst's questions): "Hoeveel stippen krijgt het masker?"
## and "Waar komt de stip in de spiegel?" were not, and the card floated.
const T_SAMEN := "Hoeveel stippen samen?"                 ## 3 woorden, 22 tekens
const T_PLAK := "Waar komt de spiegelstip?"               ## 4 woorden, 25 tekens
const T_AF := "Het masker is af!"                         ## 4 woorden, 17 tekens
const T_AF2 := "%d stippen, links en rechts gelijk"       ## 6 woorden
const T_AF2_VIER := "%d stippen, in alle vier gelijk"     ## 6 woorden
const T_LEEG := "nog geen gasten"
const T_MOOI := "mooi!"
const ICOON_MOOI := "😍"
const T_KNOP := "Maskers"
const T_TITEL := "Maak een masker"

## The three marks on the board and their buttons on the strip: a heart and
## the colour's own word (HOTEL.md §9: pictogram AND word).
## Band 4 and 5: the dots that are still to place (the rest is on the board).
const PLAK := 4

const MERKEN := [
	{"id": "blauw", "icoon": "💙", "tekst": "blauw"},
	{"id": "groen", "icoon": "💚", "tekst": "groen"},
	{"id": "geel", "icoon": "💛", "tekst": "geel"},
]

## The mask of today.
##   `band`, `R` rows, `K` columns, `as`: "v" (one fold line down the middle)
##   or "vh" (and one across), `stip`: the dots already on it, `doel`: the
##   dots to place, in the order they are asked, each `{cel, bron, merk}` —
##   the cell it goes to, its twin that shines while it is asked, and the
##   three marked cells in the order blauw, groen, geel —, `goed`: the answer
##   of the sum, `som`: the sum line, `basis`: the dots on the board before
##   the first one is placed, `liever`: the wrong answers the strip prefers.
##   `regel`: the rule the turn was made under (`REGEL` for a new turn; a turn
##   stored before rule 2 has none and is read as 1, so it comes back as it was).
static func opzet(n: int, band: int, dag: int, regel: int = REGEL) -> Dictionary:
	var b := clampi(band, 3, 5)
	var gasten := maxi(1, n)
	var rnd := Sommen.Prng.new(ZAAD + dag * 7919 + gasten * 131 + b * 17)
	var r := 4 if b == 3 else 6
	var k := 4 if b == 3 else 8
	if b == 5 and regel >= 2:
		k = 10
	var h := k / 2
	var as_ := "vh" if b == 5 else "v"
	var o := {"band": b, "R": r, "K": k, "as": as_}
	var stip: Array = []
	var doel: Array = []
	match b:
		3:
			# left: L of the 8 cells; right: R0 of their mirrors already there
			var l := clampi(3 + gasten / 3 + int(rnd.volgende() * 2.0), 3, 5)
			var links := _kies(rnd, _cellen(0, r, 0, h), l)
			var r0 := clampi(1 + int(rnd.volgende() * 2.0), 1, l - 2)
			for i in links.size():
				stip.append(links[i])
			for i in links.size():
				var m := spiegel_v(links[i], k)
				if i < r0:
					stip.append(m)
				else:
					doel.append({"cel": m, "bron": links[i]})
			o["goed"] = l - r0
			o["som"] = "%d − %d =" % [l, r0]
			o["liever"] = [l, l + r0, r0]
			o["basis"] = l + r0
		4:
			# left: L dots in rows of four; right: the mirror of all but the
			# last PLAK of them (reading order), which the child places
			var l := clampi(10 + gasten + int(rnd.volgende() * 3.0), 11, 18)
			var links := _rijen(rnd, r, h, l)
			for c in links:
				stip.append(c)
			for i in links.size():
				var m := spiegel_v(links[i], k)
				if i < links.size() - PLAK:
					stip.append(m)
				else:
					doel.append({"cel": m, "bron": links[i]})
			o["goed"] = 2 * l
			o["som"] = "%d + %d =" % [l, l]
			# the forgotten ten, one side only, the double of one more
			o["liever"] = [2 * l - 10, l, 2 * l + 2]
			o["basis"] = 2 * l - PLAK
		_:
			var q := 0
			if regel >= 2:
				var lo := q5_laag(gasten)
				q = clampi(lo + int(rnd.volgende() * float(Q5_HOOG + 1 - lo)), lo, Q5_HOOG)
			else:
				q = clampi(5 + gasten / 2 + int(rnd.volgende() * 2.0), 6, 10)
			var kwart := _rijen(rnd, r / 2, h, q)
			var boven: Array = []
			for c in kwart:
				boven.append(c)
			for c in kwart:
				boven.append(spiegel_v(c, k))
			for c in boven:
				stip.append(c)
			# the bottom half: the mirror of every top dot but the last two of
			# the left quarter and their twins on the right (left first)
			var vraag: Array = []
			for j in range(q - PLAK / 2, q):
				vraag.append(j)
			for j in range(q - PLAK / 2, q):
				vraag.append(q + j)
			for j in boven.size():
				if not vraag.has(j):
					stip.append(spiegel_h(boven[j], r))
			for j in vraag:
				doel.append({"cel": spiegel_h(boven[j], r), "bron": boven[j]})
			o["goed"] = 4 * q
			o["basis"] = 4 * q - PLAK
			if regel >= 2:
				o["Q"] = q
				o["som"] = "4 × %d =" % q
				# the forgotten ten, a ten too many (both with the answer's last
				# digit), then one quarter forgotten — or, when that is the
				# forgotten ten already (Q = 10), only the top half
				o["liever"] = [4 * q - 10, 4 * q + 10, 3 * q, 2 * q]
				o["max_getal"] = MAX5
			else:
				o["som"] = "%d × 4 =" % q
				o["liever"] = [3 * q, q + 4, 2 * q]
	if regel >= 2 and b >= 4:
		_strook(o, Sommen.Prng.new(ZAAD + 3 + dag * 7919 + gasten * 131 + b * 17))
	# every mark in its own place: the right one, the slips, then any free cell
	var bezet := {}
	for c in stip:
		bezet[_sleutel(c)] = true
	for d in doel:
		bezet[_sleutel(d["cel"])] = true
	var vorige := -1
	for i in doel.size():
		var d: Dictionary = doel[i]
		var foute := _slips(d, o, stip, doel, i)
		var drie: Array = [d["cel"]]
		for f in foute:
			if drie.size() < 3 and not _bevat(drie, f):
				drie.append(f)
		# the colour of the right one changes from dot to dot — never the same
		# colour twice in a row, or a child just taps that colour again
		var volgorde := [0, 1, 2]
		_schud(rnd, volgorde)
		if int(volgorde[0]) == vorige:
			var j := 1 + int(rnd.volgende() * 2.0)
			var t = volgorde[0]
			volgorde[0] = volgorde[j]
			volgorde[j] = t
		vorige = int(volgorde[0])
		var merk: Array = [null, null, null]
		for j in 3:
			merk[volgorde[j]] = drie[j]
		d["merk"] = merk
		d["goed"] = int(volgorde[0])
	o["stip"] = stip
	o["doel"] = doel
	return o

## Rule 2, bands 4 and 5 (fix-ronde 2026-12-13, verify-w2: the answer was
## always the third of four buttons and ten below the largest): the three
## wrong numbers of `strook_rond`, from the turn's own seed, with the slips of
## the mask — one side only (`2L` → L), the double of one more or one less
## (2L ± 2), a quarter forgotten or one too many (3Q, 5Q), the top half only
## (2Q), a dot more or less per quarter (4Q ± 4).
static func _strook(o: Dictionary, rnd: Sommen.Prng) -> void:
	var goed := int(o["goed"])
	var onder: Array = []
	var boven: Array = []
	var naast: Array = []
	if int(o["band"]) == 4:
		@warning_ignore("integer_division")
		onder = [goed / 2, goed - 2]
		boven = [goed + 2]
		naast = [goed - 2, goed + 2]
	else:
		@warning_ignore("integer_division")
		var q := goed / 4
		onder = [3 * q, 2 * q, goed - 4]
		boven = [5 * q, goed + 4]
		naast = [goed - 4, goed + 4]
	o["liever"] = strook_rond(goed, 10, 1, MAX5, rnd, onder, boven, naast)
	o["max_getal"] = MAX5

## Three wrong numbers for a strip that only the sum can answer (fix-ronde
## 2026-12-13; the same helper as `koekjes/beurt.gd`).  The turn's seed (`rnd`)
## picks:
##   - mostly a RUN of four with step `stap` — the tens from 20 on (the
##     forgotten or the extra ten), else the neighbours — with the right one on
##     place 0 … 3 of the run: only the sum says which; every last digit (step
##     10) or even/odd (step 1) comes up as often as the others;
##   - one turn in three, when the game names a slip next to the answer
##     (`naast`), two PAIRS: the answer with its neighbour in the run, the slip
##     with its own (the side from the seed) — the real mistake is on the
##     strip, and still two numbers end on each digit.
## A run member outside `laag` … `hoog` gives its place to a slip of that side
## (`onder`, `boven`), or else the run moves.  Three different numbers, never
## the right one: the strip shows exactly these.
static func strook_rond(goed: int, stap: int, laag: int, hoog: int, rnd: Sommen.Prng,
		onder: Array, boven: Array, naast: Array) -> Array:
	var plek := _tot(rnd, 4)
	var paar := rnd.volgende() < 1.0 / 3.0
	var kant := 1 if rnd.volgende() < 0.5 else -1
	var kant_s := 1 if rnd.volgende() < 0.5 else -1
	var geldig := func(v: int, al: Array) -> bool:
		return v >= laag and v <= hoog and v != goed and not al.has(v)
	if paar and not naast.is_empty():
		var slip := int(naast[_tot(rnd, naast.size())])
		var twee: Array = []
		for v in [goed + kant * stap, slip, slip + kant_s * stap]:
			if geldig.call(int(v), twee):
				twee.append(int(v))
		if twee.size() == 3:
			return twee
	var uit: Array = []
	for i in 4:
		if i == plek:
			continue
		var v := goed + (i - plek) * stap
		if not geldig.call(v, uit):
			for x in (onder if v < goed else boven):
				if (int(x) < goed) == (v < goed) and geldig.call(int(x), uit):
					v = int(x)
					break
		if geldig.call(v, uit):
			uit.append(v)
	if uit.size() == 3:
		return uit
	# no room for the run here: the nearest place where it fits
	for d in [1, -1, 2, -2, 3, -3]:
		var q: int = plek + int(d)
		if q < 0 or q > 3 or goed - q * stap < laag or goed + (3 - q) * stap > hoog:
			continue
		uit.clear()
		for i in 4:
			if i != q:
				uit.append(goed + (i - q) * stap)
		return uit
	return uit

static func _tot(rnd: Sommen.Prng, n: int) -> int:
	return mini(int(floor(rnd.volgende() * n)), n - 1)

## The mirror of a cell over the fold line down the middle.
static func spiegel_v(c: Array, k: int) -> Array:
	return [int(c[0]), k - 1 - int(c[1])]

## The mirror of a cell over the fold line across the middle.
static func spiegel_h(c: Array, r: int) -> Array:
	return [r - 1 - int(c[0]), int(c[1])]

## Two wrong marks for dot `i`, both empty when it is asked and on the side
## that is being filled: the dot SHIFTED across the fold instead of mirrored,
## the mirror one row (or column) off, and then any other free cell there.
static func _slips(d: Dictionary, o: Dictionary, stip: Array, doel: Array, i: int) -> Array:
	var r := int(o["R"])
	var k := int(o["K"])
	var h := k / 2
	var cel: Array = d["cel"]
	var bron: Array = d["bron"]
	var kandidaten: Array = []
	var zijde: Array = []
	if str(o["as"]) == "vh":
		kandidaten.append([int(bron[0]) + r / 2, int(bron[1])] if int(bron[0]) < r / 2 else [int(bron[0]) - r / 2, int(bron[1])])
		kandidaten.append([int(cel[0]), int(cel[1]) + 1])
		kandidaten.append([int(cel[0]), int(cel[1]) - 1])
		zijde = _cellen(r / 2, r, 0, k)
	else:
		kandidaten.append([int(bron[0]), int(bron[1]) + h])
		kandidaten.append([int(cel[0]) + 1, int(cel[1])])
		kandidaten.append([int(cel[0]) - 1, int(cel[1])])
		zijde = _cellen(0, r, h, k)
	for c in zijde:
		kandidaten.append(c)
	# empty right now: not a dot on the board, not a dot placed before this one
	var vol := {}
	for c in stip:
		vol[_sleutel(c)] = true
	for j in i:
		vol[_sleutel((doel[j] as Dictionary)["cel"])] = true
	var uit: Array = []
	for c in kandidaten:
		if int(c[0]) < 0 or int(c[0]) >= r or int(c[1]) < 0 or int(c[1]) >= k:
			continue
		if not _bevat(zijde, c) or vol.has(_sleutel(c)) or _zelfde(c, cel) or _bevat(uit, c):
			continue
		uit.append(c)
	return uit

## Every cell [row, column] in rows r0..r1 − 1 and columns k0..k1 − 1.
static func _cellen(r0: int, r1: int, k0: int, k1: int) -> Array:
	var uit: Array = []
	for rij in range(r0, r1):
		for kol in range(k0, k1):
			uit.append([rij, kol])
	return uit

## `n` dots on the left `breed` columns of rows 0 … `rijen` − 1, in rows: the
## full rows from the top, then the rest loose (drawn) in the rows below —
## in reading order, so the loose ones are the last.
static func _rijen(rnd, rijen: int, breed: int, n: int) -> Array:
	@warning_ignore("integer_division")
	var vol := mini(n / breed, rijen)
	var uit: Array = _cellen(0, vol, 0, breed)
	var los := _kies(rnd, _cellen(vol, rijen, 0, breed), n - uit.size())
	for c in los:
		uit.append(c)
	return uit

## `n` different cells out of `uit`, in reading order (top to bottom, left to
## right), so the dots are asked the way a child reads the board.
static func _kies(rnd, uit: Array, n: int) -> Array:
	var pot := uit.duplicate()
	_schud(rnd, pot)
	var keuze := pot.slice(0, mini(n, pot.size()))
	keuze.sort_custom(func(a, b) -> bool:
		return int(a[0]) < int(b[0]) or (int(a[0]) == int(b[0]) and int(a[1]) < int(b[1])))
	return keuze

static func _schud(rnd, a: Array) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j := int(rnd.volgende() * float(i + 1))
		var t = a[i]
		a[i] = a[j]
		a[j] = t

static func _sleutel(c: Array) -> String:
	return "%d,%d" % [int(c[0]), int(c[1])]

static func _zelfde(a: Array, b: Array) -> bool:
	return int(a[0]) == int(b[0]) and int(a[1]) == int(b[1])

static func _bevat(lijst: Array, c: Array) -> bool:
	for x in lijst:
		if _zelfde(x, c):
			return true
	return false

## The first line of the sum card for this band.
static func vraag(o: Dictionary) -> String:
	return T_NOG if int(o["band"]) == 3 else T_SAMEN

## The last line when the mask is done.
static func af2(o: Dictionary, totaal: int) -> String:
	return (T_AF2_VIER if str(o["as"]) == "vh" else T_AF2) % totaal
