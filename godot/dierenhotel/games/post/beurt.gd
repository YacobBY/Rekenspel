extends RefCounted
## De post sorteren — de getallen en de zinnen van één beurt (U4, 2026-10-07).
## Puur en statisch: geen wereld, geen ctx, zodat de tests elke groep en elke
## dag kunnen aflopen zonder dat er een beurt loopt.  `core/sommen.gd` blijft
## bevroren; dit bestand leest niets daaruit.
##
## De vakkenkast is een GETALLENLIJN in vier stukken (de vakjes); de vraag is
## altijd dezelfde: "📮 In welk vakje hoort deze brief?"  Wat op de brief staat
## en hoe groot de vakjes zijn, bepaalt de groep:
##
##   groep 3  getallen tot 20, vakjes van vijf: 1-5 · 6-10 · 11-15 · 16-20;
##            op de brief staat een los getal 1..20.
##   groep 4  getallen tot 100, vakjes van TIEN, een venster van vier
##            tientallen (a0-a9 … d0-d9, a uit 0..6).  Eind groep 4 (owner,
##            2026-11-15): op de brief staat een PLUS- of MINSOM over het
##            tiental heen ("35 + 7", "50 − 8", "27 + 15", "61 − 19") waarvan
##            de uitkomst in het venster valt: het huisnummer uitrekenen en
##            dan het tiental kiezen.  Wie de tien vergeet, kiest het vakje
##            ernaast — de echte misser staat zo vanzelf op de strook.
##   groep 5  hetzelfde venster, maar op de brief staat een KEERSOM uit de
##            tafels (k × m, 2..10) waarvan het product in het venster valt.
##
## Eén schaalregel (HOTEL.md §3): N = het aantal gasten geeft het aantal
## brieven (één per gast, 2..6) en verschuift het venster van de dag.  Een
## tweede beurt op dezelfde dag (`ronde`) krijgt een nieuwe stapel bij dezelfde
## vakjes.  Binnen één stapel staat elke brief er één keer.

# ------------------------------------------------------------------ zinnen

## Child-facing strings (HOTEL.md §9: ≤ 8 words AND ≤ 40 characters with the
## pictogram in front).  📮 is in the bundled font subset since F1
## (`fonts/tekens.txt`, `Ui.mist_tekens`); 💌 stays the hotel's own letter
## pictogram ("💌 Er is post!", the letter wall).
const ICOON := "📮"
const ICOON_AF := "✅"
const T_KNOP := "Post"                              ## the entry on the cart
const T_TAAK := "Sorteer de post"                   ## the board card, ≤ 6 words
const T_VRAAG := "In welk vakje hoort deze brief?"  ## 📮 + 31 = 33 tekens, 7 woorden
## The question when the letter carries a sum (groep 4 and 5): it says what to
## do with the sum first (owner, 2026-12-06: "het is niet duidelijk wat je
## precies moet doen in een som").  One line, so the card still docks in the
## maths bar on a phone: 📮 + 22 = 24 tekens, 4 woorden.
const T_VRAAG_SOM := "Reken uit: welk vakje?"
const T_KEUZE_TITEL := "kies een vakje"
const T_AF := "Alle post is gesorteerd!"            ## ✅ + 24 = 26 tekens, 5 woorden
const T_TITEL := "de postkar"

# ------------------------------------------------------------------ getallen

const VAKJES := 4
const MIN_BRIEVEN := 2
const MAX_BRIEVEN := 6

## Which number rule a turn was made with (2026-12-11, audit golf 3 §2 #2).  A
## turn keeps the rule it was dealt in its own save (`stand.regel`): a turn
## from an older save has no `regel` and is rule 1, so its pile — and an open
## letter with a miss on it — comes back unchanged (R2).  Only new turns get
## the current rule.
##   1  until 2026-12-11: groep 4 every letter across the ten, two letters in
##      three with a one-digit second number ("tens of the first number, one
##      hole further for plus" sorted it without adding); groep 5 products of
##      the tables ≤ 100 in tens holes — no harder than groep 4.
##   2  groep 4: the second number has two digits in at least two letters of
##      three, one letter in four stays inside its ten, never both numbers
##      ≤ 20, and the forgotten ten has a hole of its own on the shelf;
##      groep 5: holes per HUNDRED (`300 - 399`) up to 999 with `6 × 40`,
##      `250 + 80`, `400 − 35` — one plus/minus letter in four stays inside
##      its hundred.
const REGEL := 2

## One letter per guest, never fewer than two or more than six.
static func aantal(n_gasten: int) -> int:
	return clampi(n_gasten, MIN_BRIEVEN, MAX_BRIEVEN)

## The first ten of the groep 4/5 window: shifts with the day and the guests.
static func venster(n: int, dag: int) -> int:
	return posmod(n + dag, 7)

## The first hundred of the groep 5 window (rule 2): 1..6, so the four holes
## run from 100 - 199 at the lowest to 900 - 999 at the highest.
static func venster5(n: int, dag: int) -> int:
	return 1 + posmod(n + dag, 6)

## The four pigeonholes, left to right: [{van, tot}, …].
static func vakjes(band: int, n: int, dag: int, regel: int = REGEL) -> Array:
	var uit: Array = []
	if band <= 3:
		for j in VAKJES:
			uit.append({"van": 1 + 5 * j, "tot": 5 + 5 * j})
	elif band >= 5 and regel >= 2:
		var h := venster5(n, dag)
		for j in VAKJES:
			uit.append({"van": 100 * (h + j), "tot": 100 * (h + j) + 99})
	else:
		var a := venster(n, dag)
		for j in VAKJES:
			uit.append({"van": 10 * (a + j), "tot": 10 * (a + j) + 9})
	return uit

## Which hole a number belongs in (index into `vakjes`), −1 when none.
static func vak_van(getal: int, vakken: Array) -> int:
	for j in vakken.size():
		var v: Dictionary = vakken[j]
		if getal >= int(v["van"]) and getal <= int(v["tot"]):
			return j
	return -1

## The plate on a hole: both numbers, so the hole shows its own range.  A
## hyphen, as on a street sign ("huisnummers 1 - 15"); the sums of this game
## never show a minus, and the hotel writes its minus as "−" (U+2212).
static func plaat(vak: Dictionary) -> String:
	return "%d - %d" % [int(vak["van"]), int(vak["tot"])]

## The same plate without the spaces.
static func kort(vak: Dictionary) -> String:
	return "%d-%d" % [int(vak["van"]), int(vak["tot"])]

## A hole's button on the strip: the post's pictogram and the words of its
## plate (HOTEL.md §9: pictogram AND word), "📮 30 - 39".
static func knop(vak: Dictionary) -> String:
	return "%s %s" % [ICOON, plaat(vak)]

## The same button when the strip has to take its short words (a phone): the
## pictogram over the numbers, so four of them fit the phone's maths bar
## (69 units a button there; "📮 30-39" on one line needs about 100).
static func knop_kort(vak: Dictionary) -> String:
	return "%s\n%s" % [ICOON, kort(vak)]

## What the letter on top of the pile shows in the world: "📮 34", "📮 7 × 8".
static func adres(brief_: Dictionary) -> String:
	return "%s %s" % [ICOON, str(brief_.get("tekst", ""))]

## Letter `i` of the day: {getal, tekst, vak}.  `tekst` is what the letter
## shows — the number itself, or in groep 5 the keersom that makes it.
static func brief(band: int, n: int, dag: int, i: int, ronde: int = 0,
		regel: int = REGEL) -> Dictionary:
	var vakken := vakjes(band, n, dag, regel)
	if band <= 3:
		var g := 1 + posmod(i * 7 + dag * 3 + n + ronde * 11, 20)
		return {"getal": g, "tekst": str(g), "vak": vak_van(g, vakken)}
	if regel >= 2:
		var t := brief4(n, dag, i, ronde) if band == 4 else brief5(n, dag, i, ronde)
		return {"getal": waarde(t), "tekst": t, "vak": vak_van(waarde(t), vakken)}
	var a := venster(n, dag)
	var laag := 10 * a
	var hoog := laag + 39
	if band >= 5:
		var paren := _tafels_in(laag, hoog)
		if not paren.is_empty():
			var p: Vector2i = paren[posmod(i * 5 + dag * 3 + n + ronde * 7, paren.size())]
			var g5 := p.x * p.y
			return {"getal": g5, "tekst": "%d × %d" % [p.x, p.y], "vak": vak_van(g5, vakken)}
	var g4 := laag + posmod(i * 13 + dag * 7 + n * 3 + ronde * 17, 40)
	if g4 == 0:
		g4 = 10          # 0 has no sum across the ten: the ten beside it
	return {"getal": g4, "tekst": som4(g4, i + dag + ronde, i * 3 + dag + n),
		"vak": vak_van(g4, vakken)}

## The sum on a groep 4 letter whose answer is `g`, always across the ten:
## `soort` picks plus or minus (and every third letter a two-digit second
## number), `zaad` the ones of the second number.  Plus `x + y` crosses when
## the ones of y are larger than those of g (35 + 7 = 42; 35 + 5 = 40 lands
## on the next ten); minus `x − y` borrows when the ones of y are 10 − (ones
## of g) or more (50 − 8 = 42).  A g ending in 9 has no crossing plus, a g
## ending in 0 no borrowing minus.
static func som4(g: int, soort: int, zaad: int) -> String:
	var e := posmod(g, 10)
	var plus := posmod(soort, 2) == 0
	if e == 9:
		plus = false
	if e == 0:
		plus = true
	var tien := 10 * (1 + posmod(zaad, 2)) if posmod(soort, 3) == 2 else 0
	for _poging in 2:
		if plus:
			var een := e + 1 + posmod(zaad, 9 - e)
			for y in [tien + een, een, e + 1]:
				if g - int(y) >= 1:
					return "%d + %d" % [g - int(y), int(y)]
		else:
			var een := 10 - e + posmod(zaad, e)
			for y in [tien + een, een, 10 - e]:
				if g + int(y) <= 100:
					return "%d − %d" % [g + int(y), int(y)]
		if e == 0 or e == 9:
			break
		plus = not plus
	return str(g)

## Rule 2, groep 4: the sum on letter `i` (end of groep 4: + and − up to 100).
## The house number g is spread over the forty numbers of the window as in
## rule 1; what kind of sum makes it comes from the letter's place:
##   * every third letter (i = 2, 5) a one-digit second number, the others two
##     digits ("68 + 27", "91 − 46") — so "the tens of the first number" no
##     longer sorts the letter;
##   * one letter in four (by i + day + round) stays inside its ten ("43 + 25",
##     "68 − 25") — so "always one hole further" is no rule either;
##   * never both numbers ≤ 20 ("5 + 5", "10 − 8" are groep 3);
##   * across the ten the forgotten ten has its own hole: a plus never lands in
##     the leftmost hole, a minus never in the rightmost.
## When no sum fits the wish (g = 10 has no plus with a number over 20) the
## nearest one does: the other sign first, then the other length, then inside
## the ten, then without the hole for the slip.
static func brief4(n: int, dag: int, i: int, ronde: int) -> String:
	var a := venster(n, dag)
	var zaad := i * 13 + dag * 7 + n * 3 + ronde * 17
	var g := 10 * a + posmod(zaad, 40)
	if g == 0:
		g = 1 + posmod(i + dag + ronde, 9)   # 0 has no sum: a number of the first hole
	var j := floori(g / 10.0) - a
	var twee := posmod(i, 3) != 2
	var over := posmod(i + dag + ronde, 4) != 0
	var plus := posmod(i + dag + n + ronde, 2) == 0
	for w in [[plus, over, twee, true], [not plus, over, twee, true],
			[plus, over, not twee, true], [not plus, over, not twee, true],
			[plus, not over, twee, true], [not plus, not over, twee, true],
			[plus, over, twee, false], [not plus, over, twee, false],
			[plus, not over, not twee, true], [not plus, not over, not twee, true]]:
		var k := _sommen4(g, j, w[0], w[1], w[2], w[3])
		if not k.is_empty():
			return str(k[posmod(i * 7 + dag * 5 + n + ronde * 3, k.size())])
	return str(g)

## Every groep 4 sum with answer `g` (in hole `j`) of one kind; see `brief4`.
static func _sommen4(g: int, j: int, plus: bool, over: bool, twee: bool, slip: bool) -> Array:
	var uit: Array = []
	if over and slip and ((plus and j == 0) or (not plus and j == VAKJES - 1)):
		return uit
	for y in range(2, 100):
		if (y >= 10) != twee or posmod(y, 10) == 0:
			continue
		var x := g - y if plus else g + y
		if x < 10 or x > 100 or maxi(x, y) <= 20:
			continue
		var t := ("%d + %d" if plus else "%d − %d") % [x, y]
		if over_de_tien(t) == over:
			uit.append(t)
	return uit

## Rule 2, groep 5: the sum on letter `i`, its answer in one of the four
## hundreds of the window (the hole goes round with the letter, so a pile fills
## several holes).  Three kinds in turn: a table with a ten (`6 × 40`, also
## `3 × 200`), tens across the hundred (`250 + 80`) and back across it
## (`400 − 35`, `430 − 60`).  One plus/minus letter in four stays inside its
## hundred (`320 + 50`, `480 − 60`), so "one hundred further" is no rule; across
## the hundred the forgotten hundred has its own hole, as in groep 4.
static func brief5(n: int, dag: int, i: int, ronde: int) -> String:
	var h := venster5(n, dag)
	var zaad := i * 13 + dag * 7 + n * 3 + ronde * 17
	var j := posmod(zaad, VAKJES)
	var soort := posmod(i + dag + ronde, 3)          # 0 keer, 1 plus, 2 min
	var over := posmod(i + 2 * dag + ronde, 4) != 0
	var lijst := [[soort, over, true], [posmod(soort + 1, 3), over, true],
		[posmod(soort + 2, 3), over, true], [soort, not over, true],
		[posmod(soort + 1, 3), not over, true], [posmod(soort + 2, 3), not over, true],
		[soort, over, false], [posmod(soort + 1, 3), over, false], [posmod(soort + 2, 3), over, false]]
	for w in lijst:
		var k := _sommen5(100 * (h + j), w[0], w[1], w[2], j)
		if not k.is_empty():
			return str(k[posmod(i * 7 + dag * 5 + n + ronde * 3, k.size())])
	return str(100 * (h + j) + 50)

## Every groep 5 sum of one kind whose answer lies in the hundred starting at
## `laag` (hole `j`); see `brief5`.
static func _sommen5(laag: int, soort: int, over: bool, slip: bool, j: int) -> Array:
	var uit: Array = []
	var hoog := laag + 99
	if soort == 0:
		# a product has no "inside the hundred": `over` is the plus and minus
		# letters' business only
		for k in range(2, 10):
			for t in range(2, 10):
				if k * t * 10 >= laag and k * t * 10 <= hoog:
					uit.append("%d × %d" % [k, t * 10])
			for t in range(2, 5):
				if k * t * 100 >= laag and k * t * 100 <= hoog:
					uit.append("%d × %d" % [k, t * 100])
		return uit
	var plus := soort == 1
	if over and slip and ((plus and j == 0) or (not plus and j == VAKJES - 1)):
		return uit
	for g in range(laag, hoog + 1):
		if plus:
			if posmod(g, 10) != 0:
				continue
			for y in range(20, 100, 10):
				var x := g - y
				if x < 110 or posmod(x, 100) == 0:
					continue
				if (_honderd(x) != _honderd(g)) == over:
					uit.append("%d + %d" % [x, y])
		else:
			if over and posmod(g, 10) != 0:
				# a round hundred minus a two-digit number: 400 − 35
				var y := (_honderd(g) + 1) * 100 - g
				if y >= 11 and y <= 99:
					uit.append("%d − %d" % [g + y, y])
				continue
			if posmod(g, 10) != 0:
				continue
			for y in range(20, 100, 10):
				var x := g + y
				if x > 1000 or posmod(x, 100) == 0:
					continue
				if (_honderd(x) != _honderd(g)) == over:
					uit.append("%d − %d" % [x, y])
	return uit

## The hundreds of `v` (no integer division warning).
static func _honderd(v: int) -> int:
	return floori(v / 100.0)

## True when the sum on a letter crosses the hundred (groep 5, for the tests).
static func over_de_honderd(tekst: String) -> bool:
	if " + " in tekst:
		var d := tekst.split(" + ")
		return _honderd(int(d[0])) != _honderd(int(d[0]) + int(d[1]))
	if " − " in tekst:
		var d := tekst.split(" − ")
		return _honderd(int(d[0])) != _honderd(int(d[0]) - int(d[1]))
	return false

## True when the sum on a letter crosses the ten (for the tests).
static func over_de_tien(tekst: String) -> bool:
	if " + " in tekst:
		var d := tekst.split(" + ")
		return posmod(int(d[0]), 10) + posmod(int(d[1]), 10) >= 10
	if " − " in tekst:
		var d := tekst.split(" − ")
		return posmod(int(d[0]), 10) < posmod(int(d[1]), 10)
	return false

## What a letter's text adds up to: "35 + 7" is 42, "50 − 8" is 42, "7 × 8"
## is 56, "34" is 34 (for the tests and the browser tools).
static func waarde(tekst: String) -> int:
	if " + " in tekst:
		var d := tekst.split(" + ")
		return int(d[0]) + int(d[1])
	if " − " in tekst:
		var d := tekst.split(" − ")
		return int(d[0]) - int(d[1])
	if " × " in tekst:
		var d := tekst.split(" × ")
		return int(d[0]) * int(d[1])
	return int(tekst)

## Every k × m of the tables (2..10 × 2..10) whose product lies in [laag, hoog].
static func _tafels_in(laag: int, hoog: int) -> Array:
	var uit: Array = []
	for k in range(2, 11):
		for m in range(2, 11):
			if k * m >= laag and k * m <= hoog:
				uit.append(Vector2i(k, m))
	return uit

## The whole turn: the holes and the pile, in the order the child gets them.
## Every letter of one pile is a different letter (a text that came up already
## is skipped), so the child never sorts the same letter twice in a row.
## `regel` is the number rule the turn was dealt with (`REGEL`; an older save's
## turn is rule 1 and keeps its own pile).
static func maak(band: int, n_gasten: int, dag: int, ronde: int = 0,
		regel: int = REGEL) -> Dictionary:
	var n := aantal(n_gasten)
	var brieven: Array = []
	var gehad := {}
	var i := 0
	while brieven.size() < n and i < 200:
		var br := brief(band, n, dag, i, ronde, regel)
		i += 1
		if gehad.has(str(br["tekst"])):
			continue
		gehad[str(br["tekst"])] = true
		brieven.append(br)
	return {"vakjes": vakjes(band, n, dag, regel), "brieven": brieven}

## How many letters lie in each hole once the first `klaar` letters are sorted.
static func vol(brieven: Array, klaar: int) -> Array:
	var uit: Array = []
	for j in VAKJES:
		uit.append(0)
	for k in mini(klaar, brieven.size()):
		var j := int((brieven[k] as Dictionary).get("vak", -1))
		if j >= 0 and j < VAKJES:
			uit[j] = int(uit[j]) + 1
	return uit
