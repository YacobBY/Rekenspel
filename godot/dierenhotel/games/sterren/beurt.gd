extends RefCounted
## Sterren tellen — de getallen en de zinnen van één beurt (U3, dakterras).
## Puur en statisch: geen wereld, geen ctx, zodat de tests elke groep, elk
## aantal gasten en elke beurt kunnen aflopen zonder dat er een beurt loopt.
##
## HET REKENEN IS VAN HET SPEL ZELF; `core/sommen.gd` blijft bevroren.  De
## sterren hangen in PATRONEN (dobbelsteenogen, tienvelden, rijen, blokken van
## tien en honderd) zodat een kind ze in één oogopslag ziet in plaats van één
## voor één te tellen.  N = het aantal gasten schaalt het patroon (meer rijen,
## meer blokken met meer gasten).
##
##   groep 3  `patroon`  één patroon 1..10 → hoeveel?
##            `samen`    twee sterrenbeelden (a, b ≤ 10, a+b ≤ 20) → samen?
##            `tot_tien` een tienveld met k sterren en 10 − k lege vakjes → erbij tot tien?
##   groep 4  (eind groep 4, owner 2026-11-15)
##            `rijen`    r rijen van s, r en s 3 … 9, r·s ≥ 18, los van N
##                       (regel 2, 2026-12-11) → 18 … 81
##            `dubbel`   hetzelfde sterrenbeeld twee keer: k = t tienvelden +
##                       e losse (k = 15 … 49, e = 5 … 9) → 2k, over het
##                       tiental heen tot 98 (37 + 37 = 74)
##   groep 5  `bundels`     h blokken van honderd + t tienvelden (t 10 … 19,
##                          gebundeld) + e losse → 100h + 10t + e
##                          (2 H + 13 T + 4 E = 334; regel 2, 2026-12-11)
##            `honderden`   h blokken van honderd + t tienvelden → 100h + 10t
##            `rijen_van`   r rijen van s, r 4 … 10, s 6 … 9, los van N → r·s
## Regel 1 (tot 2026-12-11) blijft voor een beurt die al in de opslag staat
## (R2): groep 4 `rijen` r 2 … N+2 × de tafels, groep 5 `tientallen`
## (t tienvelden + e losse → 10t + e) en `rijen_van` r 2 … N+3 × 3 … 10.
## Een fout antwoord: geen hulp, dezelfde vraag blijft (`Ui.misser`).

const ZAAD := 90317
## The number rule of a NEW turn.  A turn in the save keeps the rule it was
## made with (`stand.versie`, absent = 1): an open question comes back unchanged.
##   1  until 2026-12-11: rows tied to N, groep 5 `tientallen`;
##   2  rows 3 … 9 × 3 … 9 (≥ 18) in groep 4, 4 … 10 × 6 … 9 in groep 5, and
##      groep 5 `bundels`: hundreds, BUNDLED tens and ones up to 999.
const REGEL := 2

## The pictogram of the game: on the card, the entry button and the task card.
## (🔭 is in the emoji subset of `fonts/tekens.txt` since F1; ⭐ stays the
## hotel's reward star.)
const ICOON := "🔭"
const T_KNOP := "Sterren tellen"            ## the entry button on the telescope
const T_TAAK := "Tel de sterren"            ## the task card on the board (≤ 6 words)
const T_LEEG := "nog geen gasten"           ## the bubble when nobody has a bed yet
## The card sentences, without the pictogram (the card puts 🔭 in front: with it
## every one is ≤ 8 words and ≤ 40 characters, HOTEL.md §9).
const T_PATROON := "Hoeveel sterren zie je?"
const T_SAMEN := "Hoeveel sterren zijn het samen?"
const T_TOT_TIEN := "Hoeveel sterren erbij tot 10?"
const T_DUBBEL := "Dubbel: hoeveel sterren samen?"
const T_BIJ_ELKAAR := "Hoeveel sterren bij elkaar?"
const T_RIJEN := "Hoeveel sterren in %d rijen van %d?"

## Eind groep 4: every table up to 10, the tables of 3, 4 and 5 twice.
const TAFELS_4 := [2, 3, 4, 5, 6, 7, 8, 9, 10, 3, 4, 5]

## A pattern of `k` stars, as cells (Vector2i: column, row) in a small grid
## `breed` columns wide and `hoog` rows high, and — for a ten-frame — the cells
## that stay empty (`leeg`), so the frame of ten shows how many are missing.
## `waarde` is what it counts for: a block of a hundred counts 100.
static func patroon(vorm: String, k: int, s := 5) -> Dictionary:
	var cellen: Array = []
	var leeg: Array = []
	var breed := 3
	match vorm:
		"dobbel":
			breed = 3
			var ogen := {
				1: [[1, 1]],
				2: [[0, 0], [2, 2]],
				3: [[0, 0], [1, 1], [2, 2]],
				4: [[0, 0], [2, 0], [0, 2], [2, 2]],
				5: [[0, 0], [2, 0], [1, 1], [0, 2], [2, 2]],
				6: [[0, 0], [2, 0], [0, 1], [2, 1], [0, 2], [2, 2]],
			}
			for c in ogen.get(clampi(k, 1, 6), []):
				cellen.append(Vector2i(c[0], c[1]))
		"tien":
			breed = 5
			for i in 10:
				if i < clampi(k, 0, 10):
					cellen.append(Vector2i(i % 5, i / 5))
				else:
					leeg.append(Vector2i(i % 5, i / 5))
		"rij":
			breed = maxi(1, s)
			for i in maxi(0, k):
				cellen.append(Vector2i(i % breed, i / breed))
		"honderd":
			breed = 10
			for i in 100:
				cellen.append(Vector2i(i % 10, i / 10))
		_:
			breed = 5
			for i in maxi(0, k):
				cellen.append(Vector2i(i % 5, i / 5))
	var hoog := 1
	for c in cellen + leeg:
		hoog = maxi(hoog, (c as Vector2i).y + 1)
	if vorm == "dobbel":
		hoog = 3
	return {"vorm": vorm, "k": cellen.size(), "cellen": cellen, "leeg": leeg,
		"breed": breed, "hoog": hoog,
		"waarde": 100 if vorm == "honderd" else cellen.size()}

## The natural pattern for a count up to 10: dice to six, a ten-frame beyond.
static func vorm_voor(k: int) -> String:
	return "dobbel" if k <= 6 else "tien"

## How many stars the patterns hold together (a `honderd` block counts 100).
static func aantal(patronen: Array) -> int:
	var n := 0
	for p in patronen:
		n += int((p as Dictionary)["waarde"])
	return n

## How many digits the answer box needs (and so how high the strip may go).
static func cijfers(goed: int) -> int:
	return 3 if goed >= 100 else 2

## The digits of the box of a turn: rule 2 (`spreid`) also gives a two-digit
## answer of 70 or more a box of three, so three ten-slips fit above it (`94`:
## 104, 114 — not 95, 97 right next to it, which end differently).
static func cijfers_van(b: Dictionary) -> int:
	return int(b.get("cijfers", cijfers(int(b.get("goed", 0)))))

static func _cijfers_spreid(goed: int) -> int:
	return 3 if goed + 30 > 99 else 2

static func _rng(band: int, n: int, beurt_nr: int, zaad: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = int(zaad) * 1000003 + beurt_nr * 7919 + n * 131 + band
	return r

## Which kind of question this turn asks: a round robin per band, so a child
## meets every kind; with one guest groep 3 has no second constellation.
static func soort(band: int, n: int, beurt_nr: int, regel := REGEL) -> String:
	if band <= 3:
		var s: String = ["patroon", "samen", "tot_tien"][posmod(beurt_nr, 3)]
		return "patroon" if s == "samen" and n < 2 else s
	if band == 4:
		return ["rijen", "dubbel"][posmod(beurt_nr, 2)]
	if regel < 2:
		return ["tientallen", "honderden", "rijen_van"][posmod(beurt_nr, 3)]
	return ["bundels", "honderden", "rijen_van"][posmod(beurt_nr, 3)]

## r rows of `per` (regel 2): r in rlo … rhi, per in plo … phi, and r·per at
## least `minimum` (no `3 × 4` at the end of groep 4).  Drawn again until it
## fits — the same rng, so the same turn every time.
static func _rij_maat(rng: RandomNumberGenerator, rlo: int, rhi: int, plo: int, phi: int,
		minimum: int) -> Vector2i:
	var r := rhi
	var per := phi
	for _i in 40:
		r = rng.randi_range(rlo, rhi)
		per = rng.randi_range(plo, phi)
		if r * per >= minimum:
			return Vector2i(r, per)
	return Vector2i(rhi, phi)

## The slips of r rows of `per` (regel 2, fix round 2026-12-13): the tens
## wrong, ten, twenty, thirty off on EITHER side — every wrong answer has the
## answer's last digit — and a row too few or too many only where the tens run
## out of room.  The strip is `spreid`, so the answer's place comes from the
## seed (it was "the one just below the odd one out": a row too many sat right
## above the answer).
static func _rij_liever(goed: int, r: int, per: int) -> Array:
	return _tien_rond(goed, [goed - per, goed + per, goed - r, goed + r])

## Ten-slips on both sides of `goed` (−10, +10, −20, +20, −30, +30), after the
## game's own slips `eerst`, then `reserve`; the strip (`spreid`) takes the
## slips per side in this order.
static func _tien_rond(goed: int, reserve: Array, eerst: Array = []) -> Array:
	var plafond := int(pow(10, _cijfers_spreid(goed))) - 1
	var uit: Array = []
	var tien := [goed - 10, goed + 10, goed - 20, goed + 20, goed - 30, goed + 30]
	if goed - 20 < 1:
		# only one ten fits below (20): 30 would make 10, 20, 30 a row with the
		# answer in the middle — 40 first above
		tien = [goed - 10, goed + 20, goed + 10, goed + 30]
	for v in eerst + tien + reserve:
		var w := int(v)
		if w >= 1 and w <= plafond and w != goed and not uit.has(w):
			uit.append(w)
	return uit

## One turn: `{band, soort, patronen, goed, regel, liever, n, beurt_nr, versie}`
## (`versie` = the number rule `REGEL` it was made with).  The
## same arguments give the same turn (a reload asks the same question).
## `regel` is the card's sentence WITHOUT the pictogram (`zin()` has it).
static func maak(band: int, n: int, beurt_nr: int, zaad := ZAAD, regel := REGEL) -> Dictionary:
	var rng := _rng(band, n, beurt_nr, zaad)
	var s := soort(band, n, beurt_nr, regel)
	var patronen: Array = []
	var goed := 0
	var zin_regel := ""
	## The sum line, where the sentence already holds the sum in words: "3 rijen
	## van 8" is `3 × 8 =` (owner, 2026-12-06: "de notatie van de sommen is
	## een beetje raar soms. Met missende keer"); a pattern to count has none.
	var som := ""
	var liever: Array = []
	match s:
		"patroon":
			var k := rng.randi_range(1, 10)
			patronen.append(patroon(vorm_voor(k), k))
			goed = k
			zin_regel = T_PATROON
			liever = [k - 1, k + 1]
		"samen":
			var a := rng.randi_range(1, 10)
			var b := rng.randi_range(1, mini(10, 20 - a))
			patronen.append(patroon(vorm_voor(a), a))
			patronen.append(patroon(vorm_voor(b), b))
			goed = a + b
			zin_regel = T_SAMEN
			liever = [goed - 1, goed + 1]
		"tot_tien":
			var k := rng.randi_range(1, 9)
			patronen.append(patroon("tien", k))
			goed = 10 - k
			zin_regel = T_TOT_TIEN
			liever = [goed - 1, goed + 1, k]
		"rijen":
			var r := 0
			var per := 0
			if regel < 2:
				per = TAFELS_4[rng.randi_range(0, TAFELS_4.size() - 1)]
				r = rng.randi_range(2, maxi(2, mini(10, n + 2)))
			else:
				# eind groep 4, not tied to N: 3 … 9 rows of 3 … 9, at least 18
				var m := _rij_maat(rng, 3, 9, 3, 9, 18)
				r = m.x
				per = m.y
			patronen.append(patroon("rij", r * per, per))
			goed = r * per
			zin_regel = T_RIJEN % [r, per]
			som = "%d × %d =" % [r, per]
			liever = [goed - per, goed + per] if regel < 2 else _rij_liever(goed, r, per)
		"dubbel":
			# one constellation of t ten-frames and e loose stars, twice; the
			# ones 5 … 9, so doubling crosses the ten (the forgotten ten is a
			# choice on the strip)
			@warning_ignore("integer_division")
			var t := clampi(1 + n / 3 + rng.randi_range(0, 1), 1, 4)
			var e := rng.randi_range(5, 9)
			var k := 10 * t + e
			for _kopie in 2:
				for _i in t:
					patronen.append(patroon("tien", 10))
				patronen.append(patroon(vorm_voor(e), e))
			goed = 2 * k
			zin_regel = T_DUBBEL
			liever = [goed - 10, goed + 10, k]
			if regel >= 2:
				# the forgotten ten first, then the tens on either side; the one
				# constellation alone (k) only where they run out of room
				liever = _tien_rond(goed, [k])
		"tientallen":
			var t := rng.randi_range(1, mini(9, n + 2))
			var e := rng.randi_range(0, 9)
			for _i in t:
				patronen.append(patroon("tien", 10))
			if e > 0:
				patronen.append(patroon(vorm_voor(e), e))
			goed = 10 * t + e
			zin_regel = T_BIJ_ELKAAR
			liever = [goed - 10, goed + 10, goed - 1]
		"bundels":
			# hundreds, tens and ones up to 999 with the tens BUNDLED (10 … 19
			# ten-frames: `2 H + 13 T + 4 E = 334`): ten frames make a hundred.
			# The slips: the bundle not carried (−100), a ten-frame miscounted
			# (±10) and a block too many (+100) — all with the answer's last digit
			var h := rng.randi_range(1, 6)
			var t := rng.randi_range(10, 19)
			var e := rng.randi_range(1, 9)
			for _i in h:
				patronen.append(patroon("honderd", 100))
			for _i in t:
				patronen.append(patroon("tien", 10))
			patronen.append(patroon(vorm_voor(e), e))
			goed = 100 * h + 10 * t + e
			zin_regel = T_BIJ_ELKAAR
			# the bundle not carried (−100) first below, a block too many (+100)
			# after two ten-frames miscounted above: with `spreid` the answer is
			# no longer "the middle of three 100 apart" (verify golf 3: 90 of 90)
			liever = _tien_rond(goed, [], [goed - 100, goed + 10, goed + 20, goed + 100])
		"honderden":
			var h := rng.randi_range(1, mini(3, maxi(1, n)))
			var t := rng.randi_range(0, 9)
			for _i in h:
				patronen.append(patroon("honderd", 100))
			for _i in t:
				patronen.append(patroon("tien", 10))
			goed = 100 * h + 10 * t
			zin_regel = T_BIJ_ELKAAR
			liever = [goed - 100, goed + 100, goed - 10]
			if regel >= 2:
				# as `bundels` (the answer was the 3rd button in 87 of 90)
				liever = _tien_rond(goed, [], [goed - 100, goed + 10, goed + 20, goed + 100])
		"rijen_van":
			var r := 0
			var per := 0
			if regel < 2:
				r = rng.randi_range(2, mini(10, n + 3))
				per = rng.randi_range(3, 10)
			else:
				# never easier than eind groep 4's rows, not tied to N: 4 … 10
				# rows of the tables groep 5 leans on, 6 … 9 (IDEAS.md) → 24 … 90
				var m := _rij_maat(rng, 4, 10, 6, 9, 24)
				r = m.x
				per = m.y
			patronen.append(patroon("rij", r * per, per))
			goed = r * per
			zin_regel = T_RIJEN % [r, per]
			som = "%d × %d =" % [r, per]
			liever = [goed - per, goed + per, goed - r] if regel < 2 \
				else _rij_liever(goed, r, per)
	var schoon: Array = []
	for l in liever:
		if int(l) > 0 and int(l) != goed and not schoon.has(int(l)):
			schoon.append(int(l))
	# regel 2, groep 4 and 5: the place of the answer on the strip comes from
	# the seed (`Afleiders._gespreid`), the slips on both sides of it
	var spreid := regel >= 2 and band >= 4
	return {"band": band, "soort": s, "patronen": patronen, "goed": goed,
		"regel": zin_regel, "som": som, "liever": schoon, "n": n, "beurt_nr": beurt_nr,
		"versie": regel, "spreid": spreid,
		"cijfers": _cijfers_spreid(goed) if spreid else cijfers(goed)}

## The sentence as the card shows it: the pictogram first.
static func zin(beurt: Dictionary) -> String:
	return "%s %s" % [ICOON, str(beurt.get("regel", ""))]

## True when `antwoord` is the answer of `beurt`.
static func keur(beurt: Dictionary, antwoord: int) -> bool:
	return int(beurt.get("goed", -1)) == antwoord
