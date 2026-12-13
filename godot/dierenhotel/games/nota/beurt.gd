extends RefCounted
class_name NotaBeurt
## Stip en de nota — de getallen en de zinnen van één beurt (postkamer;
## MINIGAMES-RESEARCH.md §1 #11, spec `.fanout/specs/godot/games-g-nota.md`).
## Puur en statisch: geen wereld, geen ctx, zodat de tests elke groep, elk
## aantal gasten en elke dag kunnen aflopen zonder dat er een beurt loopt.
##
## HET REKENEN IS VAN HET SPEL ZELF; `core/sommen.gd` blijft bevroren.  Stip,
## het konijn dat nog leert, schreef een nota van drie regels (pictogram + som +
## bedrag).  Het kind CONTROLEERT: welke regel klopt niet (of 👍 alles klopt,
## ongeveer één beurt op vier), en daarna: wat moet er staan?  De foute regel is
## altijd een klassieke vergissing (plus in plaats van keer, één groep te veel of
## te weinig, het tiental vergeten, het kleinste van het grootste).
##
##   groep 4  🛏 4 × €6 = €24    🍪 €35 + €27 = €62    🎁 €50 − €18 = €32
##            (keer: alle tafels 3 … 9 met N gasten; plus over het tiental tot
##            100; min van een tiental 30 … 90 met lenen)
##   groep 5  🛏 7 × €8 = €56    🍪 €38 + €45 = €83    🎁 €100 − €46 = €54
##            (de tafels van 6 … 9, terug van €100) en daarna de TOTAALREGEL
##            over de drie: €56 + €83 + €54 = __ (tot €200)
##   groep 3  🛏 €2 + €2 + €2 = €6   🍪 €7 + €5 = €12   🎁 €10 − €4 = €6
##            (vloer, alleen via `groep3()`)
## Eén schaalregel (AGENTS.md §1): de keer-regel is N × p (één bed per gast),
## N teruggevouwen in het bereik van de groep.  Hele euro's, geen kommageld.
## Een fout antwoord: geen hulp, dezelfde vraag blijft (`Ui.misser`).

const ZAAD := 41161

## The pictograms (every one in the emoji subset of `fonts/tekens.txt`; 🔍 and
## ✏ are not, so the magnifier is 👀 and the pen is 💶).
const ICOON := "🧾"                ## the game: the bill
const ICOON_KIJK := "👀"           ## card 1: look for the wrong line
const ICOON_GELD := "💶"           ## card 2: the right amount
const ICOON_KLOPT := "👍"          ## the fourth choice: everything is right
const ICOON_AF := "✔"              ## Stip's stamp after a right answer
const ICOON_REGEL := ["🛏", "🍪", "🎁"]   ## the three lines: beds, biscuits, a gift
const SOORTEN := ["keer", "plus", "min"]

const T_KNOP := "Nota"                         ## the entry button
const T_TAAK := "Controleer de nota"           ## the task card (3 words)
const T_LEEG := "nog geen gasten"              ## nobody has a bed yet
## The card sentences WITHOUT the pictogram (the card puts it in front).
const T_KIES := "Welke regel klopt niet?"      ## 👀 … 5 words, 25 characters
const T_HERSTEL := "Wat moet er staan?"        ## 💶 … 5 words, 20 characters
const T_TOTAAL := "Hoeveel is het samen?"      ## 🧾 … 5 words, 23 characters
const T_KLOPT := "Alles klopt"                 ## the 👍 choice
const T_AF := "Stip stempelt de nota"          ## ✔ … after the last right answer
const T_STROOK := "kies een bedrag"            ## the strip's title

const KLOPT := "klopt"                         ## the id of the 👍 choice

static func euro(n: int) -> String:
	return "€%d" % n

static func _rng(n: int, band: int, dag: int, nr: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = ZAAD * 1000003 + dag * 7919 + nr * 104729 + n * 131 + band
	return r

## The number of beds on the keer-line: N guests, folded into the band's range.
static func aantal(n: int, band: int) -> int:
	if band <= 3:
		# at most three terms: `€5 + €5 + €5 + €5 = €20` breaks the 8-word rule
		return clampi(n, 2, 3)
	if band == 4:
		return clampi(n, 2, 8)
	# one bed per guest, also in groep 5: `7 × €8` with 6 guests was a bed the
	# child could not find in the hotel (review golf3); only the floor is raised
	return clampi(n, 3, 9)

# ------------------------------------------------------------ the three lines

## The keer-line: `a × €p` (groep 3: `€p + €p + …`).
static func _keer(rng: RandomNumberGenerator, n: int, band: int) -> Dictionary:
	var a := aantal(n, band)
	var p: int
	if band <= 3:
		p = rng.randi_range(2, 5)
		while a * p > 20:
			p -= 1
	elif band == 4:
		p = rng.randi_range(3, 9)
	else:
		p = rng.randi_range(6, 9)
	var som := ""
	if band <= 3:
		var delen: PackedStringArray = []
		for i in a:
			delen.append(euro(p))
		som = " + ".join(delen)
	else:
		som = "%d × %s" % [a, euro(p)]
	return {"soort": "keer", "a": a, "p": p, "som": som, "goed": a * p, "herhaald": band <= 3}

## The plus-line: `€x + €y`, across the ten.
static func _plus(rng: RandomNumberGenerator, band: int) -> Dictionary:
	var x := 0
	var y := 0
	for poging in 80:
		if band <= 3:
			x = rng.randi_range(3, 9)
			y = rng.randi_range(2, 9)
		elif band == 4:
			x = rng.randi_range(13, 58)
			y = rng.randi_range(12, 49)
		else:
			x = rng.randi_range(24, 69)
			y = rng.randi_range(17, 59)
		var s := x + y
		var kruist := (x % 10) + (y % 10) >= 10
		var ok := s <= 20 if band <= 3 else (s <= 99 and kruist and x % 10 != 0 and y % 10 != 0)
		if band >= 5:
			ok = ok and s >= 50
		if ok:
			break
	return {"soort": "plus", "x": x, "y": y, "som": "%s + %s" % [euro(x), euro(y)], "goed": x + y}

## The min-line: `€s − €x` from a round amount, borrowing.
static func _min(rng: RandomNumberGenerator, band: int) -> Dictionary:
	var s := 0
	var x := 0
	if band <= 3:
		s = [10, 20][rng.randi_range(0, 1)]
		x = rng.randi_range(2, 9)
	elif band == 4:
		s = rng.randi_range(3, 9) * 10
		x = rng.randi_range(11, s - 6)
		while x % 10 == 0:
			x += 1
	else:
		s = 100
		x = rng.randi_range(21, 79)
		while x % 10 == 0:
			x += 1
	return {"soort": "min", "s": s, "x": x, "som": "%s − %s" % [euro(s), euro(x)], "goed": s - x}

## The classic slips of one line, most typical first.  The first two are the
## mistakes Stip writes on the bill; all of them are distractors of the repair.
static func vergissingen(regel: Dictionary) -> Array:
	var g := int(regel["goed"])
	var uit: Array = []
	match str(regel["soort"]):
		"keer":
			var a := int(regel["a"])
			var p := int(regel["p"])
			if bool(regel.get("herhaald", false)):
				# groep 3 adds p again and again: one p too many or too few
				uit = [(a + 1) * p, (a - 1) * p, g + 1, g - 1, g + 2, g - 2]
			else:
				uit = [a + p, (a + 1) * p, (a - 1) * p, g + 10, g - 10, a * (p + 1), a * (p - 1), g + 1, g - 1]
		"plus":
			uit = [g - 10, g + 10, g + 1, g - 1, g + 11, g - 9, g + 2, g - 2]
		"min":
			var s := int(regel["s"])
			var x := int(regel["x"])
			# the smaller from the larger in the ones: 50 − 18 → 48
			@warning_ignore("integer_division")
			var klein := (s / 10 - x / 10) * 10 + absi(s % 10 - x % 10)
			uit = [klein, g + 10, g - 10, g + 1, g - 1, g + 2, g - 2]
		"totaal":
			var delen: Array = regel["delen"]
			uit = [g - int(delen[2]), g + 10, g - 10, g - int(delen[0]), g + 1, g - 1, g + 2, g - 2]
	return uit

## A wrong amount a child could believe: at least €1 and not tiny next to the
## right one (40 − 29 = 11: €1 is no slip anybody makes, €29 is).
static func aannemelijk(v: int, goed: int) -> bool:
	return v >= 1 and v * 5 >= goed

## Four amounts for the repair strip: the right one and three slips, never the
## wrong amount on the bill (`staat`), never one in `mijd` (the wrong choices
## seen before a nap), small to large.  The PLACE of the right one comes from
## the turn's seed (`plek` = how many wrong amounts lie below it, 0..3, each as
## likely; `zaad` shuffles the named slips), so it cannot be picked by where
## it stands on the strip (verifier 2026-12-11).  The named slips come first
## per side, then neighbours with the same last digit (± 10, ± 20, ± 30), then
## the rest.  Same regel + mijd → the same four (R2).
static func herstel_keuzes(regel: Dictionary, mijd: Array = []) -> Array:
	var g := int(regel["goed"])
	var staat := int(regel.get("staat", g))
	var plek := clampi(int(regel.get("plek", g % 4)), 0, 3)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(regel.get("zaad", g * 7919 + 17))
	var slips: Array = vergissingen(regel)
	for i in range(slips.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t = slips[i]
		slips[i] = slips[j]
		slips[j] = t
	var kandidaten: Array = slips
	for k in [10, 20, 30]:
		kandidaten.append(g + k)
		kandidaten.append(g - k)
	for k in range(1, 30):
		kandidaten.append(g + k)
		kandidaten.append(g - k)
	var onder: Array = []
	var boven: Array = []
	for c in kandidaten:
		var v := int(c)
		if not aannemelijk(v, g) or v == g or v == staat or mijd.has(v) or onder.has(v) or boven.has(v):
			continue
		if v < g:
			onder.append(v)
		else:
			boven.append(v)
	var n_onder := mini(plek, onder.size())
	var n_boven := mini(3 - n_onder, boven.size())
	n_onder = mini(3 - n_boven, onder.size())
	var uit: Array = [g]
	uit.append_array(onder.slice(0, n_onder))
	uit.append_array(boven.slice(0, n_boven))
	uit.sort()
	return uit

# ------------------------------------------------------------ one turn

## One turn: `{band, n, dag, nr, regels, fout, goed_id, herstel, totaal}`.
## `regels`: three lines `{soort, icoon, som, goed, staat, fout}` — `staat` is
## the amount Stip wrote.  `fout`: the index of the wrong line, or -1 when
## everything is right (`goed_id` = "r0" … "r2" or `KLOPT`).  `herstel`: the
## repair `{som, goed, staat, keuzes, ...}`, empty when everything is right.
## `totaal`: groep 5 only, the total line over the three right amounts.
## The same arguments give the same turn (a reload asks the same question with
## the same four choices in the same order).
static func maak(n: int, band: int, dag: int, nr := 0) -> Dictionary:
	var b := clampi(band, 3, 5)
	var nn := clampi(n, 1, 8)
	var rng := _rng(nn, b, dag, nr)
	var regels: Array = []
	var fout := -1
	for poging in 40:
		regels = [_keer(rng, nn, b), _plus(rng, b), _min(rng, b)]
		fout = -1 if rng.randi_range(0, 3) == 0 else rng.randi_range(0, 2)
		for i in 3:
			var r: Dictionary = regels[i]
			r["icoon"] = ICOON_REGEL[i]
			r["fout"] = i == fout
			r["staat"] = int(r["goed"])
		if fout >= 0:
			var slips: Array = vergissingen(regels[fout])
			var g := int(regels[fout]["goed"])
			var bruikbaar: Array = []
			for s in slips.slice(0, 2):
				if aannemelijk(int(s), g) and int(s) != g and int(s) <= _plafond(b):
					bruikbaar.append(int(s))
			if bruikbaar.is_empty():
				continue
			regels[fout]["staat"] = bruikbaar[rng.randi_range(0, bruikbaar.size() - 1)]
		var bedragen := {}
		for r in regels:
			bedragen[int(r["staat"])] = true
		if bedragen.size() < 3:
			continue
		if b >= 5 and _som(regels) > 200:
			continue
		break
	var uit := {"band": b, "n": nn, "dag": dag, "nr": nr, "regels": regels, "fout": fout,
		"goed_id": KLOPT if fout < 0 else "r%d" % fout, "herstel": {}, "totaal": {}}
	# the place of the right amount on each strip, drawn from the turn's seed
	var plekken := [rng.randi_range(0, 3), rng.randi_range(0, 3)]
	var zaden := [rng.randi(), rng.randi()]
	if fout >= 0:
		var h: Dictionary = (regels[fout] as Dictionary).duplicate()
		h["plek"] = plekken[0]
		h["zaad"] = zaden[0]
		h["keuzes"] = herstel_keuzes(h)
		h["vraag"] = "%s = __" % str(h["som"])
		uit["herstel"] = h
	if b >= 5:
		var delen: Array = []
		var teksten: PackedStringArray = []
		for r in regels:
			delen.append(int(r["goed"]))
			teksten.append(euro(int(r["goed"])))
		var t := {"soort": "totaal", "delen": delen, "goed": _som(regels),
			"som": " + ".join(teksten)}
		t["staat"] = int(t["goed"])
		t["plek"] = plekken[1]
		t["zaad"] = zaden[1]
		t["keuzes"] = herstel_keuzes(t)
		t["vraag"] = "%s = __" % str(t["som"])
		uit["totaal"] = t
	return uit

static func _som(regels: Array) -> int:
	var t := 0
	for r in regels:
		t += int(r["goed"])
	return t

## The highest amount a line may show per band.
static func _plafond(band: int) -> int:
	return 20 if band <= 3 else 100

# ------------------------------------------------------------ the cards

## The four choices of card 1: the three lines (pictogram + the amount Stip
## wrote) and 👍 Alles klopt, always in this order.
static func kies_keuzes(beurt: Dictionary) -> Array:
	var uit: Array = []
	var regels: Array = beurt.get("regels", [])
	for i in regels.size():
		var r: Dictionary = regels[i]
		uit.append({"id": "r%d" % i, "icoon": str(r["icoon"]), "tekst": euro(int(r["staat"])),
			"kort": euro(int(r["staat"]))})
	uit.append({"id": KLOPT, "icoon": ICOON_KLOPT, "tekst": T_KLOPT, "kort": T_KLOPT})
	return uit

## A line as the bill shows it: `🛏 4 × €6 = €28`.
static func regel_tekst(regel: Dictionary) -> String:
	return "%s %s = %s" % [str(regel["icoon"]), str(regel["som"]), euro(int(regel["staat"]))]

## True when `id` is the answer of card 1.
static func keur_kies(beurt: Dictionary, id: String) -> bool:
	return str(beurt.get("goed_id", "")) == id

## The cards of a turn, in order: "kies", then "herstel" when a line was
## wrong, then "totaal" in groep 5.
static func kaarten(beurt: Dictionary) -> Array:
	var uit: Array = ["kies"]
	if not (beurt.get("herstel", {}) as Dictionary).is_empty():
		uit.append("herstel")
	if not (beurt.get("totaal", {}) as Dictionary).is_empty():
		uit.append("totaal")
	return uit

## A card sentence as the card shows it: the pictogram first.
static func zin(kaart: String) -> String:
	match kaart:
		"herstel":
			return "%s %s" % [ICOON_GELD, T_HERSTEL]
		"totaal":
			return "%s %s" % [ICOON, T_TOTAAL]
	return "%s %s" % [ICOON_KIJK, T_KIES]

## Every child-facing string of the game (for the glyph test).
static func alle_teksten() -> Array:
	return [ICOON, ICOON_KIJK, ICOON_GELD, ICOON_KLOPT, ICOON_AF, T_KNOP, T_TAAK, T_LEEG,
		T_KIES, T_HERSTEL, T_TOTAAL, T_KLOPT, T_AF, T_STROOK, zin("kies"), zin("herstel"),
		zin("totaal"), "%s %s" % [ICOON_AF, T_AF], "%s %s" % [ICOON_KLOPT, T_KLOPT]] + ICOON_REGEL
