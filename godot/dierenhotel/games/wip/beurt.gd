class_name WipBeurt
extends RefCounted
## De wip — de getallen en de zinnen van één beurt (speelzaal; spec
## `.fanout/specs/godot/games-g-wip.md`).  Puur en statisch: geen wereld, geen
## ctx, zodat de tests elke groep, elk aantal gasten en elke dag kunnen aflopen
## zonder dat er een beurt loopt.
##
## HET REKENEN IS VAN HET SPEL ZELF; `core/sommen.gd` blijft bevroren — dit
## bestand LEEST alleen `Sommen.Prng` (en `Afleiders.vier`, dezelfde strook die
## `Ui` bouwt, zodat de test de vier knoppen al kent).
##
## Het domein is GELIJKHEID: "=" betekent "weegt even zwaar", niet "schrijf de
## uitkomst".  Links op de wip liggen m zandzakken van k kilo (k·m, tafels
## 6–9); rechts zit het dier van de beurt (W kilo) met een lege plek ernaast.
## Hoeveel kilo moet erbij zodat de wip recht hangt?  (Groep 5 "keer": hoeveel
## weegt één van de blauwe zakken met het vraagteken?)
##   groep 3 (vloer)  2 + 2 + 2 = 4 + __  → 2      (herhaald optellen, ≤ 20, geen kg)
##   groep 4          4 × 7 = 19 + __     → 9      (tafels 6–9, de min over het tiental)
##   groep 5 "keer"   6 × 8 = 4 × __      → 12     (beide kanten een product)
##   groep 5 "plus"   8 × 6 = 29 + __     → 19     (een groter gat, over het tiental)
## De schaalregel: m groeit met N (groep 4 m = N, minstens 3; groep 5 m = N + 1,
## minstens 4), k is de tafel van de dag.  Een fout antwoord: geen hulp, de wip
## wiebelt symmetrisch op zijn plek en dezelfde vraag blijft (`Ui.misser`).

const ZAAD := 70411

## The pictogram of the game: the card, the strip, the entry button and the
## task card (⚖️ is the scale of `weeg`; it is in the fonts already).
const ICOON := "⚖️"
const T_KNOP := "Wip"                         ## the entry button on the seesaw
const T_TAAK := "Maak de wip gelijk"          ## the task card on the board
const T_LEEG := "nog geen gasten"             ## the bubble when nobody has a bed yet
## The card's sentence WITHOUT the pictogram (the card puts ⚖️ in front,
## HOTEL.md §9).  Groep 3 has no kilo yet.  Review 2026-12-11: "Hoeveel kilo
## maakt de wip gelijk?" had two answers — the bag that goes ON (9) and the
## whole right side (28, which is also a slip on the strip); in "keer" the
## total of the blue bags (40) or one bag (10).  Now each says which one.
const T_VRAAG := "Hoeveel kilo moet erbij?"               ## plus: ⚖️ + 5 words, 26 chars
const T_VRAAG_KEER := "Hoeveel kilo weegt één blauwe zak?"  ## keer: ⚖️ + 6 words, 37 chars
const T_VRAAG3 := "Hoeveel moet erbij?"
const T_AF := "De wip hangt recht!"           ## the card after the right answer
const T_STROOK := "kies een getal"            ## the strip's title
const T_KG := "%d kg"                         ## a tag on a sandbag or the animal
const T_VRAAGTEKEN := "?"                     ## the tag on an unknown bag (groep 5 "keer")
const T_GAT := "__"                           ## the box in the gap of the sum line

## The strip's bounds: never 0 kilo, never three digits.
const MIN := 1
const MAX := 99

## The turn for N guests (1 … 8), band 3/4/5, the day and the turn of that day
## (`nr`, the game's `beurt_nr`: a second turn on one day is another sum —
## review 2026-12-11, the same sum all day was answered from memory).
## Deterministic: the same n/band/dag/nr always give the same turn, strip
## included.
static func maak(n: int, band: int, dag: int, nr: int = 0) -> Dictionary:
	var b := clampi(band, 3, 5)
	var g := clampi(n, 1, 8)
	var zaad := ZAAD + dag * 7919 + g * 131 + b * 17 + nr * 104729
	var rnd := Sommen.Prng.new(zaad)
	var t := {}
	if b == 3:
		t = _groep3(rnd, g)
	elif b == 4:
		t = _plus(rnd, clampi(g, 3, 8), 4, 29, 5)
	elif (dag + g + nr) % 2 == 0:
		t = _keer(rnd, clampi(g + 1, 4, 9))
		if t.is_empty():
			t = _plus(rnd, clampi(g + 1, 4, 9), 12, 49, 8)
	else:
		t = _plus(rnd, clampi(g + 1, 4, 9), 12, 49, 8)
	t["band"] = b
	t["n"] = g
	t["dag"] = dag
	t["nr"] = nr
	t["zaad"] = zaad
	t["min"] = MIN
	t["max_getal"] = MAX
	t["som"] = som_regel(t)
	t["liever"] = liever(t)
	t["keuzes"] = keuzes(t)
	t["icoon"] = ICOON
	if b == 3:
		t["regel"] = T_VRAAG3
	elif str(t["soort"]) == "keer":
		t["regel"] = T_VRAAG_KEER
	else:
		t["regel"] = T_VRAAG
	return t

## Groep 3 (only as the floor): m bags of k (2 … 5), the animal W, the gap at
## most 10, everything at most 20 and without crossing the ten.
static func _groep3(rnd: Sommen.Prng, g: int) -> Dictionary:
	var m := clampi(g, 2, 4)
	var k := 2 + int(rnd.volgende() * 4.0)
	while m * k > 20:
		k -= 1
	var p := m * k
	var rustig: Array = []
	var alle: Array = []
	for w in range(2, p):
		var a := p - w
		if a < 1 or a > 10:
			continue
		alle.append(w)
		if w != k and a != w and (p < 10 or w % 10 <= p % 10):
			rustig.append(w)
	var kan: Array = rustig if not rustig.is_empty() else alle
	var w: int = kan[mini(kan.size() - 1, int(rnd.volgende() * float(kan.size())))]
	return {"soort": "plus", "links_aantal": m, "links_kg": k, "links": p,
		"rechts_kg": w, "rechts_aantal": 1, "goed": p - w}

## m bags of k (the tafel of the day, 6 … 9) against the animal W and a gap of
## lo … hi kilo; W is at least `w_min`.  Across the ten when it can (the units
## of W are more than those of m·k: `28 = 19 + __`), never a round W or answer.
static func _plus(rnd: Sommen.Prng, m: int, lo: int, hi: int, w_min: int) -> Dictionary:
	var k := 6 + int(rnd.volgende() * 4.0)
	var p := m * k
	var kruis: Array = []
	var alle: Array = []
	for w in range(w_min, p):
		var a := p - w
		if a < lo or a > hi or w % 10 == 0 or a % 10 == 0:
			continue
		alle.append(w)
		if w % 10 > p % 10:
			kruis.append(w)
	var kan: Array = kruis if not kruis.is_empty() else alle
	if kan.is_empty():
		# no room for a gap this big (a small hotel): the widest one there is
		for w in range(maxi(2, w_min), p):
			if (p - w) >= 2:
				kan.append(w)
	var w: int = kan[mini(kan.size() - 1, int(rnd.volgende() * float(kan.size())))]
	return {"soort": "plus", "links_aantal": m, "links_kg": k, "links": p,
		"rechts_kg": w, "rechts_aantal": 1, "goed": p - w}

## Groep 5, both sides a product: m bags of k against a bags of the same
## unknown weight, `6 × 8 = 4 × __`.  Never the swap (a = k), never a = m,
## the answer 3 … 40 and not k.  Empty when no k of 6 … 9 has such an a.
static func _keer(rnd: Sommen.Prng, m: int) -> Dictionary:
	var start := int(rnd.volgende() * 4.0)
	for i in 4:
		var k := 6 + (start + i) % 4
		var p := m * k
		var kan: Array = []
		for a in range(2, 10):
			if a == m or a == k or p % a != 0:
				continue
			@warning_ignore("integer_division")
			var x := p / a
			if x >= 3 and x <= 40 and x != k and x != m:
				kan.append(a)
		if not kan.is_empty():
			var a: int = kan[mini(kan.size() - 1, int(rnd.volgende() * float(kan.size())))]
			@warning_ignore("integer_division")
			return {"soort": "keer", "links_aantal": m, "links_kg": k, "links": m * k,
				"rechts_kg": 0, "rechts_aantal": a, "goed": (m * k) / a}
	return {}

## The sum line under the question (HOTEL.md §9: real × and the box in the
## gap): `4 × 7 = 19 + __`, `6 × 8 = 4 × __`; groep 3 adds: `2 + 2 + 2 = 4 + __`.
static func som_regel(t: Dictionary) -> String:
	var m := int(t["links_aantal"])
	var k := int(t["links_kg"])
	var links := ""
	if int(t.get("band", 4)) <= 3:
		var delen := PackedStringArray()
		for i in m:
			delen.append(str(k))
		links = " + ".join(delen)
	else:
		links = "%d × %d" % [m, k]
	if str(t["soort"]) == "keer":
		return "%s = %d × %s" % [links, int(t["rechts_aantal"]), T_GAT]
	return "%s = %d + %s" % [links, int(t["rechts_kg"]), T_GAT]

## The slips a child really makes, most likely first, on BOTH sides of the
## answer.  The card asks `Afleiders.vier` for a `spreid` strip: the place of the
## right answer on the sorted strip (1st … 4th) is drawn from the turn's seed,
## each as likely, and the slips are taken per side in this order — so neither
## "always the smallest" nor "the top of three in a row" is a rule to learn.
##   plus: the left total itself ("=" read as "write the answer"), the
##         borrowed ten forgotten (28 − 19 → 19), smaller-from-bigger per digit
##         (28 − 19 → 11), a ten too many off, counting on off by one;
##   keer: additive compensation (6 × 8 = 4 × __: "6 is 2 more than 4, so
##         8 + 2" → 10), the factor copied (8), the left total (48), the other
##         factor, off by one;
##   groep 3: the left total, the number on the right copied, off by one.
static func liever(t: Dictionary) -> Array:
	var a := int(t["goed"])
	var p := int(t["links"])
	var kandidaten: Array = []
	if int(t.get("band", 4)) <= 3:
		kandidaten = [p, int(t["rechts_kg"]), a - 1, a + 1]
	elif str(t["soort"]) == "keer":
		var m := int(t["links_aantal"])
		var k := int(t["links_kg"])
		var r := int(t["rechts_aantal"])
		kandidaten = [k + (m - r), k, p, m, a - 1, a + 1]
	else:
		var w := int(t["rechts_kg"])
		@warning_ignore("integer_division")
		var tien := (p / 10 - w / 10) * 10
		var cijfer := tien + absi(p % 10 - w % 10)
		kandidaten = [p, cijfer, a - 10, a + 10, a - 1, a + 1]
	var uit: Array = []
	for v in kandidaten:
		var x := int(v)
		if x == a or x < MIN or x > MAX or uit.has(x):
			continue
		uit.append(x)
	return uit

## The four numbers of the strip exactly as `Ui` draws them for this card
## (`Ui._getal_keuzes` with the turn's own seed, `liever`, `min` and `max`).
static func keuzes(t: Dictionary) -> Array:
	var v := Afleiders.vier(int(t["goed"]), int(t["zaad"]),
		{"min": MIN, "max": MAX, "liever": t.get("liever", liever(t)), "spreid": true})
	return Array(v)

## Is the seesaw level with `x` in the gap?
static func gelijk(t: Dictionary, x: int) -> bool:
	if str(t["soort"]) == "keer":
		return int(t["rechts_aantal"]) * x == int(t["links"])
	return int(t["rechts_kg"]) + x == int(t["links"])

## The whole sentence of the card, pictogram first.
static func vraag(t: Dictionary) -> String:
	return "%s %s" % [ICOON, str(t["regel"])]

## The tag of one thing on the seesaw: "7 kg" (groep 3: "7").
static func tag(band: int, kilo: int) -> String:
	if band <= 3:
		return str(kilo)
	return T_KG % kilo

## The tag over the left bags: the left side of the sum, so the world says
## what the sum says ("4 × 7 kg", groep 3 "2 + 2 + 2") — one "7 kg" over a
## heap of four bags read as "left weighs 7" (review 2026-12-11).
static func tag_links(t: Dictionary) -> String:
	var m := int(t["links_aantal"])
	var k := int(t["links_kg"])
	if int(t.get("band", 4)) <= 3:
		var delen := PackedStringArray()
		for i in m:
			delen.append(str(k))
		return " + ".join(delen)
	return "%d × %s" % [m, T_KG % k]

## The tag on the right: the crate ("19 kg", after the right answer
## "19 kg + 9 kg"), or the blue bags of "keer" ("4 × ? kg", then "4 × 10 kg").
static func tag_rechts(t: Dictionary, af: bool) -> String:
	var band := int(t.get("band", 4))
	if str(t["soort"]) == "keer":
		var a := int(t["rechts_aantal"])
		var per := (T_KG % int(t["goed"])) if af else ("%s kg" % T_VRAAGTEKEN)
		return "%d × %s" % [a, per]
	var rechts := tag(band, int(t["rechts_kg"]))
	if af:
		rechts += " + " + tag(band, int(t["goed"]))
	return rechts

## Every child sentence of the game, for the text tests.
static func zinnen() -> Array:
	return ["%s %s" % [ICOON, T_VRAAG], "%s %s" % [ICOON, T_VRAAG_KEER], "%s %s" % [ICOON, T_VRAAG3],
		"%s %s" % [ICOON, T_AF], "%s %s" % [ICOON, T_TAAK], "%s %s" % [ICOON, T_KNOP]]
