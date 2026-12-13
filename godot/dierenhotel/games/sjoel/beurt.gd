class_name SjoelBeurt
extends RefCounted
## De sjoelbak — de getallen en de zinnen van één beurt (speelzaal, golf3).
## Puur en statisch: geen wereld, geen ctx; leest alleen een eigen
## `RandomNumberGenerator` met een vast zaad.  `core/sommen.gd` blijft bevroren.
##
## De sjoelbak heeft vier poortjes, van links naar rechts 2 · 3 · 4 · 1 punten
## (de echte Nederlandse sjoelbak).  Het dier van de beurt heeft zijn schijven
## al geschoven (geschreven, geen natuurkunde): de meeste liggen in de vakjes,
## een paar gleden terug en tellen niet (`terug`).
##
## Eén schaalregel: schijven in de vakjes S = k·N + r.
##   groep 3 (vloer)  S = 3 + N/3, hooguit 3 per vakje, totaal ≤ 20:
##                    `samen` "3 + 2 + 8 + 1 =" → 14
##   groep 4          S = 2·N + (4 … 6):
##                    `vak`   tel de schijven in het vak van 3 of 4 → c × v (7 × 4 = 28)
##                    `samen` de vier vakjes samen, de som staat eronder
##                            ("4 + 9 + 28 + 2 =" → 43), totaal ≤ 100
##   groep 5          S = 3·N + (3 … 6), de rijtjesbonus: één schijf in elk
##                    vakje = 20 punten (VOORGEDAAN: het bordje toont één rijtje
##                    met de waarden 2 3 4 1, op de bak is één rijtje omlijnd)
##                    `rijtjes` s volle rijtjes (2 … 6) → 20 × s (4 rijtjes → 80)
##                    `samen`   20 × s + de punten die er over zijn, die na kaart 1
##                              onder elk vakje staan (80 + 10 + 15 + 12 = 117), ≤ 150
## Een fout antwoord: geen hulp, dezelfde vraag blijft (`Ui.misser`).

const ZAAD := 61733

## The pictogram of the game (🥏 is not in the fonts; 🪵: the sjoelbak is wood).
const ICOON := "🪵"
const T_KNOP := "Sjoelbak"                 ## the entry button
const T_TAAK := "Sjoel met de gasten"      ## the task card (≤ 6 words)
const T_LEEG := "nog geen gasten"          ## bubble without guests
## The rule plate of groep 5, said once when it is shown (pictogram in front).
const T_REGEL := "Een rijtje is 20 punten"
## Card sentences WITHOUT the pictogram (`zin()` puts it in front).
const T_VAK := "Hoeveel punten in het vak van %d?"
const T_RIJTJES := "Hoeveel punten voor de rijtjes?"
const T_SAMEN := "Hoeveel punten samen?"

## The gates, left to right, as on a real sjoelbak.
const WAARDEN := [2, 3, 4, 1]
## One disc in each gate counts 20 instead of 2 + 3 + 4 + 1 = 10 (groep 5).
const RIJTJE := 20
## At most this many discs in one gate (the tafel stays ≤ 10 × 4).
const MAX_VAK := 10

static func _rng(n: int, band: int, dag: int, nr: int, zaad: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = int(zaad) * 1000003 + dag * 7919 + nr * 104729 + n * 131 + band
	return r

## Points of the gates, without the bonus: [c·2, c·3, c·4, c·1].
static func punten(vakken: Array) -> Array:
	var uit: Array = []
	for i in WAARDEN.size():
		uit.append(int(vakken[i]) * int(WAARDEN[i]))
	return uit

## Complete rows: one disc in each gate (the smallest gate).
static func rijtjes_in(vakken: Array) -> int:
	var s := 1 << 30
	for c in vakken:
		s = mini(s, int(c))
	return s

## The score: with `bonus` every complete row counts 20, the rest at face value.
static func score(vakken: Array, bonus: bool) -> int:
	var s := rijtjes_in(vakken) if bonus else 0
	var t := RIJTJE * s
	for i in WAARDEN.size():
		t += (int(vakken[i]) - s) * int(WAARDEN[i])
	return t

## Spread `aantal` discs over the gates `over`, each at most MAX_VAK, first one
## each to `eerst` of them (so the sum has its parts).
static func _strooi(rng: RandomNumberGenerator, vakken: Array, over: Array, aantal: int, eerst: int) -> void:
	var rest := aantal
	for i in mini(eerst, over.size()):
		if rest <= 0:
			break
		vakken[over[i]] = int(vakken[over[i]]) + 1
		rest -= 1
	var veilig := 0
	while rest > 0 and veilig < 500:
		veilig += 1
		var g: int = over[rng.randi_range(0, over.size() - 1)]
		if int(vakken[g]) < MAX_VAK:
			vakken[g] = int(vakken[g]) + 1
			rest -= 1

## Distractors: positive, not the answer, no doubles, in the given order
## (`Afleiders.vier` takes the first ones, the slips a child really makes);
## `mijd` stays off the list.
static func _schoon(goed: int, lijst: Array, mijd: Array = []) -> Array:
	var uit: Array = []
	for l in lijst:
		if int(l) > 0 and int(l) != goed and not uit.has(int(l)) and not mijd.has(int(l)):
			uit.append(int(l))
	return uit

## The slips of adding up a row of points (`delen`, the numbers in view):
## one ten off — ONE side only, `tien` +10 or −10 from the seed, so the strip
## never holds goed − 10, goed and goed + 10 together (the middle one of three
## with the same last digit is no rule to learn, review 2026-12-13) — a part
## forgotten or counted twice, one off.  At least three on each side of the
## answer, so `spreid` never needs the ±10 neighbours.
static func slips_optellen(goed: int, delen: Array, tien: int, extra: Array = []) -> Array:
	var los: Array = []
	for p in delen:
		if int(p) > 0 and not los.has(int(p)):
			los.append(int(p))
	los.sort()
	var lijst: Array = [goed + tien]
	for i in mini(2, los.size()):
		lijst.append(goed - int(los[i]))
		lijst.append(goed + int(los[i]))
	lijst.append_array(extra)
	lijst.append_array([goed - 1, goed + 1, goed - 2, goed + 2])
	return _schoon(goed, lijst, [goed - tien])

## The sum line of `samen` in groep 3/4: the points per gate, empty gates left out.
static func som_samen(vakken: Array) -> String:
	var delen: Array = []
	for p in punten(vakken):
		if int(p) > 0:
			delen.append(str(p))
	return " + ".join(PackedStringArray(delen)) + " ="

## One turn: `{band, n, dag, nr, zaad, vakken, terug, rijtjes, vraag_vak,
## kaarten, totaal}`.  `kaarten` is the row of cards of the turn, each
## `{soort, regel, som, goed, liever}`; `regel` WITHOUT the pictogram.  The same
## arguments give the same turn (a reload asks the same question).
static func maak(n: int, band: int, dag: int, nr := 0, zaad := ZAAD) -> Dictionary:
	n = clampi(n, 1, 8)
	var rng := _rng(n, band, dag, nr, zaad)
	var vakken: Array = [0, 0, 0, 0]
	var terug := rng.randi_range(1, 3)
	var s := 0
	var vraag_vak := -1
	var kaarten: Array = []
	if band <= 3:
		# groep 3: a few discs (3 … 5), at most 3 per gate, total ≤ 20
		@warning_ignore("integer_division")
		var aantal := 3 + n / 3
		for _poging in 60:
			vakken = [0, 0, 0, 0]
			var rest := aantal
			var veilig := 0
			while rest > 0 and veilig < 200:
				veilig += 1
				var g := rng.randi_range(0, 3)
				if int(vakken[g]) < 3:
					vakken[g] = int(vakken[g]) + 1
					rest -= 1
			if score(vakken, false) <= 20:
				break
		if score(vakken, false) > 20:
			vakken = [2, 1, 2, 0]
		var goed := score(vakken, false)
		kaarten.append({"soort": "samen", "regel": T_SAMEN, "som": som_samen(vakken),
			"goed": goed, "liever": _schoon(goed, [_schijven(vakken), goed - 1, goed + 1])})
	elif band == 4:
		var aantal := 2 * n + rng.randi_range(4, 6)
		vraag_vak = [1, 2][rng.randi_range(0, 1)]       # the gate of 3 or of 4
		var hier := rng.randi_range(3, mini(9, aantal - 3))
		vakken[vraag_vak] = hier
		var anderen: Array = [0, 1, 2, 3]
		anderen.erase(vraag_vak)
		_schud(rng, anderen)
		_strooi(rng, vakken, anderen, aantal - hier, 3)
		var v: int = WAARDEN[vraag_vak]
		var c: int = int(vakken[vraag_vak])
		var goed_vak := c * v
		kaarten.append({"soort": "vak", "regel": T_VAK % v, "som": "",
			"goed": goed_vak, "liever": _schoon(goed_vak, [c + v, goed_vak + v, goed_vak - v, c])})
		var goed := score(vakken, false)
		var tien := 10 if rng.randi_range(0, 1) == 0 else -10
		kaarten.append({"soort": "samen", "regel": T_SAMEN, "som": som_samen(vakken),
			"goed": goed, "liever": slips_optellen(goed, punten(vakken), tien)})
	else:
		var aantal := 3 * n + rng.randi_range(3, 6)
		# s_max at least 3 (review 2026-12-13): at N = 1 and 2 the discs allowed
		# only 2 rows, so card 1 was 40 every turn — a number to learn by heart
		@warning_ignore("integer_division")
		var s_max := clampi((aantal - 2) / 4, 3, 6)
		@warning_ignore("integer_division")
		var s_min := clampi(n / 2, 2, s_max)
		s = rng.randi_range(s_min, s_max)
		# at least two rows (the plate shows that ONE row is 20: a turn of one
		# row would ask for the number on the plate), and room for two over
		aantal = maxi(aantal, 4 * s + 2)
		vakken = [s, s, s, s]
		var leeg := rng.randi_range(0, 3)              # this gate has nothing over
		var anderen: Array = [0, 1, 2, 3]
		anderen.erase(leeg)
		_schud(rng, anderen)
		_strooi(rng, vakken, anderen, aantal - 4 * s, 2)
		var goed_r := RIJTJE * s
		kaarten.append({"soort": "rijtjes", "regel": T_RIJTJES, "som": "",
			"goed": goed_r, "liever": _schoon(goed_r, [10 * s, RIJTJE * (s + 1), RIJTJE * (s - 1), 4 * s])})
		var goed := score(vakken, true)
		var naief := score(vakken, false)              # no bonus: every disc at face value
		# after card 1 the board shows the plate (20 × s) and the points of what
		# is left in each gate (review 2026-12-13): card 2 adds what is in view
		var rest: Array = []
		for i in WAARDEN.size():
			rest.append((int(vakken[i]) - s) * int(WAARDEN[i]))
		var tien5 := 10 if rng.randi_range(0, 1) == 0 else -10
		kaarten.append({"soort": "samen", "regel": T_SAMEN, "som": "",
			"goed": goed, "liever": slips_optellen(goed, rest, tien5, [naief, goed - goed_r])})
	return {"band": band, "n": n, "dag": dag, "nr": nr, "zaad": zaad,
		"vakken": vakken, "terug": terug, "rijtjes": s, "vraag_vak": vraag_vak,
		"kaarten": kaarten, "totaal": int(kaarten[kaarten.size() - 1]["goed"])}

static func _schijven(vakken: Array) -> int:
	var t := 0
	for c in vakken:
		t += int(c)
	return t

## Discs in the gates (not the ones that slid back).
static func schijven(beurt: Dictionary) -> int:
	return _schijven(beurt.get("vakken", []))

static func _schud(rng: RandomNumberGenerator, a: Array) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t = a[i]
		a[i] = a[j]
		a[j] = t

## Card `k` of the turn ({} past the last).
static func kaart(beurt: Dictionary, k: int) -> Dictionary:
	var ks: Array = beurt.get("kaarten", [])
	return ks[k] if k >= 0 and k < ks.size() else {}

## The sentence as the card shows it: the pictogram first.
static func zin(kaart_: Dictionary) -> String:
	return "%s %s" % [ICOON, str(kaart_.get("regel", ""))]

## The rule bubble of groep 5, with its pictogram.
static func zin_regel() -> String:
	return "%s %s" % [ICOON, T_REGEL]

## The task card, with its pictogram.
static func zin_taak() -> String:
	return "%s %s" % [ICOON, T_TAAK]

## True when `antwoord` is the answer of card `kaart_`.
static func keur(kaart_: Dictionary, antwoord: int) -> bool:
	return int(kaart_.get("goed", -1)) == antwoord

## The strip ceiling for a card: 2 digits below 100, else 3.
static func plafond(goed: int) -> int:
	return 999 if goed >= 100 else 99
