extends RefCounted
class_name TrommelBeurt
## De koekjestrommel — de getallen en de zinnen van één beurt (bakkerij;
## MINIGAMES-RESEARCH.md §2 "De koekjestrommel", spec games-g-trommel.md).
## Puur en statisch: geen wereld, geen ctx, zodat de tests elke groep, elk
## aantal gasten en elke dag kunnen aflopen zonder dat er een beurt loopt.
##
## HET REKENEN IS VAN HET SPEL ZELF; `core/sommen.gd` blijft bevroren (alleen
## zijn generator `Sommen.Prng` wordt gelezen).  Het is DELEN ALS OPHALEN: N
## gasten eten elk p koekjes per dag, dus d = N·p per dag; de trommel heeft T
## koekjes.  Na hoeveel dagen is hij leeg?
##
##   groep 4 (vloer)  d = N·p in 3 … 10, D 3 … 10 dagen, T = d·D ≤ 100, precies
##                    (vb. 4 gasten × 2 = 8 per dag, T 72: `72 : 8 = __` → 9)
##   groep 5          d = N·p in 6 … 20, T = d·D + R ≤ 100 met een rest
##                    1 ≤ R < d, twee kaarten: hele dagen, dan de rest
##                    (vb. 6 × 3 = 18 per dag, T 100: `100 : 18 = __ rest …`
##                    → 5, dan `100 : 18 = 5 rest __` → 10)
##   groep 3 (alleen via `groep3()`)  d 2 … 5 (bij N > 5: d = N), T ≤ 20,
##                    geen deelteken: "12 koekjes, elke dag 3" → 4
## Eén schaalregel (AGENTS.md §1): T = k·N + r met k = p·D, r = R.
##
## De drie foute getallen op de strook zijn klassieke vergissingen: een dag te
## veel (de lege dag of de rest meegeteld), een dag te weinig, het getal per dag
## zelf, de trommel voor één dier (T : p), en voor de rest: een dag te vroeg
## gestopt (R + d), wat er voor nog een dag mist (d − R), een tiental mis
## (R ± 10).  Klein naar groot op de strook; de plek van het goede getal en
## of zijn buurgetal erbij staat komen uit het zaad (`keuzes`).  Een fout
## antwoord: geen hulp, dezelfde vraag (`Ui.misser`).

const ZAAD := 40417

## The pictograms (both in `fonts/tekens.txt` already): the cookie for the
## game, its entry, its task card and the rest card; the calendar for the days.
const ICOON := "🍪"
const ICOON_DAG := "📅"
const T_KNOP := "Trommel"                        ## the entry button on the tin
const T_TAAK := "Hoeveel dagen eten ze koekjes?" ## the task card (5 words)
const T_LEEG := "nog geen gasten"                ## the bubble when nobody has a bed yet
## The card sentences WITHOUT the pictogram (the card puts it in front).
## "gaat mee" (lasts) reads as "comes along" to a child of seven (review
## 2026-12-11): the question names what the time-lapse then shows.
const T_DAGEN := "Na hoeveel dagen is de trommel leeg?"   ## groep 3/4, exact
const T_HELE := "Hoeveel hele dagen kunnen ze eten?"      ## groep 5, with a rest
const T_REST := "Hoeveel koekjes blijven er over?"        ## groep 5, card 2
const T_STROOK := "kies een getal"               ## the strip's title (tooltip)
## The gap of the answer box in a sum line (`ui/kaart.gd` GAT).
const GAT := "__"

## The largest tin per band.
const MAX_T := {3: 20, 4: 100, 5: 100}
## The cookies per day (d = N·p) a band may ask, and the days.
const PER_DAG := {3: Vector2i(2, 5), 4: Vector2i(3, 10), 5: Vector2i(6, 20)}
const DAGEN := {3: Vector2i(2, 5), 4: Vector2i(3, 10), 5: Vector2i(2, 9)}
## The most cookies ONE animal eats a day (a single digit).
const P_MAX := 9

static func _b(band: int) -> int:
	return clampi(band, 3, 5)

## The cookies one animal may eat a day for `n` guests: every p with
## d = n·p inside the band's range.  Never empty: with more guests than the
## range holds (groep 3, N > 5) it is p = 1.
static func per_bereik(n: int, band: int) -> Vector2i:
	var b := _b(band)
	var nn := clampi(n, 1, 8)
	var r: Vector2i = PER_DAG[b]
	@warning_ignore("integer_division")
	var lo := maxi(1, (r.x + nn - 1) / nn)
	@warning_ignore("integer_division")
	var hi := mini(P_MAX, r.y / nn)
	if hi < lo:
		return Vector2i(1, 1)
	return Vector2i(lo, hi)

## The whole days a tin of at most MAX_T may last at d a day (groep 5 keeps
## room for a rest of at least 1).
static func dagen_bereik(d: int, band: int) -> Vector2i:
	var b := _b(band)
	var r: Vector2i = DAGEN[b]
	var ruimte: int = int(MAX_T[b]) - (1 if b >= 5 else 0)
	@warning_ignore("integer_division")
	var hi := mini(r.y, ruimte / maxi(1, d))
	return Vector2i(r.x, maxi(r.x, hi))

static func _tussen(rnd: Sommen.Prng, a: int, b: int) -> int:
	if b <= a:
		return a
	return mini(b, a + int(floor(rnd.volgende() * float(b - a + 1))))

static func _rnd(n: int, band: int, dag: int, nr: int) -> Sommen.Prng:
	return Sommen.Prng.new(ZAAD * 1009 + dag * 7919 + nr * 131 + n * 17 + band)

## One turn for `n` guests in `band` on day `dag` (`nr` = the turn of that
## day).  Deterministic: the same arguments give the same turn — a reload asks
## the same question with the same four numbers in the same order.
static func maak(n: int, band: int, dag: int, nr: int = 0) -> Dictionary:
	var b := _b(band)
	var nn := clampi(n, 1, 8)
	var rnd := _rnd(nn, b, dag, nr)
	var pr := per_bereik(nn, b)
	var p := _tussen(rnd, pr.x, pr.y)
	var d := nn * p
	var dr := dagen_bereik(d, b)
	var dagen := _tussen(rnd, dr.x, dr.y)
	var rest := 0
	if b >= 5:
		rest = _tussen(rnd, 1, mini(d - 1, int(MAX_T[b]) - d * dagen))
	var zaad := _tussen(rnd, 1, 999999)
	var o := bouw(b, nn, p, dagen, rest, zaad)
	o["dag"] = dag
	o["nr"] = nr
	return o

## A turn from its own numbers (the tests pin the design's examples with it):
## `{band, n, per, per_dag, totaal, dagen, rest, kaarten, regel_dagen,
## som_dagen, keuzes_dagen, regel_rest, som_rest, keuzes_rest, zaad}`.
static func bouw(band: int, n: int, p: int, dagen: int, rest: int, zaad: int = 1) -> Dictionary:
	var b := _b(band)
	var d := n * p
	var t := d * dagen + rest
	var o := {"band": b, "n": n, "per": p, "per_dag": d, "totaal": t,
		"dagen": dagen, "rest": rest, "zaad": zaad,
		"kaarten": 2 if b >= 5 else 1}
	if b >= 5:
		o["regel_dagen"] = T_HELE
		o["som_dagen"] = "%d : %d = %s rest …" % [t, d, GAT]
		o["regel_rest"] = T_REST
		o["som_rest"] = "%d : %d = %d rest %s" % [t, d, dagen, GAT]
	elif b == 4:
		o["regel_dagen"] = T_DAGEN
		o["som_dagen"] = "%d : %d = %s" % [t, d, GAT]
		o["regel_rest"] = ""
		o["som_rest"] = ""
	else:
		o["regel_dagen"] = T_DAGEN
		o["som_dagen"] = "%d koekjes, elke dag %d" % [t, d]
		o["regel_rest"] = ""
		o["som_rest"] = ""
	o["keuzes_dagen"] = keuzes(o, "dagen", 0)
	o["keuzes_rest"] = keuzes(o, "rest", 0) if b >= 5 else []
	return o

## The classic slips for a card, most common first (duplicates and
## impossible numbers are filtered later).
static func slips(o: Dictionary, welke: String) -> Array:
	var b := int(o["band"])
	var n := int(o["n"])
	var p := int(o["per"])
	var d := int(o["per_dag"])
	var dd := int(o["dagen"])
	var r := int(o["rest"])
	if welke == "rest":
		return [r + d, d - r, r + 10, r - 10, r + 1, r - 1, dd, 0, r + 2, r - 2,
			r + 3, r - 3, r + 4, r + 5]
	var uit: Array = [dd + 1, dd - 1]
	if b >= 5 and r > 0:
		uit.append(r)                  # the rest read as days
	if p > 1 and n > 1:
		uit.append(n * dd)             # the tin for one animal: T : p
	uit.append_array([dd + 2, dd - 2, 2 * dd])
	uit.append(d)                      # the number per day (in the sum line: last)
	uit.append_array([dd + 3, dd - 3, dd + 4, dd + 5, dd + 6, dd + 7])
	return uit

## The right number of a card.
static func goed(o: Dictionary, welke: String) -> int:
	return int(o["rest"]) if welke == "rest" else int(o["dagen"])

## The lowest and highest number a strip of that card may show.
static func grenzen(o: Dictionary, welke: String) -> Vector2i:
	if welke == "rest":
		# the rest card only exists in band 5, where the rest is ≥ 1: a 0 on
		# the strip could be ruled out without calculating
		return Vector2i(1, int(o["totaal"]) - 1)
	return Vector2i(1, maxi(int(o["totaal"]), 12))

## The strip of a card: the right number and three slips, small to large.
## `wissel` = the naps against guessing on this question (`ui/dutje.gd`,
## "1 na dutje"): 0 is the turn's own strip; after a nap the three wrong
## numbers are new where the slips allow it, topped up with the old ones.
##
## Nothing in the SHAPE of the strip may point at the right number (review
## 2026-12-11, 3b: with D − 1 and D + 1 always first, the answer was always the
## one with a neighbour, and in half the turns the middle of three in a row):
##   * its place (0 = left … 3 = right) comes from the seed, each as likely;
##   * per side the seed decides whether the next-door number (g ∓ 1) comes
##     first or only as a last resort, so the answer has a neighbour on the
##     strip in about half of the turns, not in all;
##   * never a pair that mirrors around the answer (g − a and g + a): the answer
##     is never the middle of three in a row, nor halfway between two choices.
static func keuzes(o: Dictionary, welke: String, wissel: int) -> Array:
	var g := goed(o, welke)
	var grens := grenzen(o, welke)
	var mijd: Array = []
	if wissel > 0:
		for c in keuzes(o, welke, 0):
			if int(c) != g:
				mijd.append(int(c))
	var rnd := Sommen.Prng.new(int(o["zaad"]) * 31 + wissel * 7919 + (7 if welke == "rest" else 3))
	var plek := _tussen(rnd, 0, 3)
	var buur_onder := rnd.volgende() < 0.5
	var buur_boven := rnd.volgende() < 0.5
	# Per side the slips come first (most common first), then the numbers
	# g ∓ 2, 3, … inside the bounds.
	var wens: Array = slips(o, welke)
	for k in range(1, 40):
		wens.append(g - k)
		wens.append(g + k)
	var onder: Array = []
	var boven: Array = []
	for c in wens:
		var v := int(c)
		if v == g or v < grens.x or v > grens.y or mijd.has(v) or onder.has(v) or boven.has(v):
			continue
		if v < g:
			onder.append(v)
		else:
			boven.append(v)
	_buur_vooraan(onder, g - 1, g - 2, buur_onder)
	_buur_vooraan(boven, g + 1, g + 2, buur_boven)
	# a side that is too short (g = 1 has nothing below) moves the place
	plek = clampi(plek, maxi(0, 3 - boven.size()), mini(3, onder.size()))
	var fout: Array = []
	for v in onder:
		if fout.size() >= plek:
			break
		fout.append(v)
	for v in boven:
		if fout.size() >= 3:
			break
		if not fout.has(2 * g - int(v)):
			fout.append(v)
	for v in onder + boven:
		# the bounds left no room without a mirrored pair: any slip
		if fout.size() >= 3:
			break
		if not fout.has(v):
			fout.append(v)
	for c in mijd:
		if fout.size() >= 3:
			break
		if not fout.has(c) and int(c) != g:
			fout.append(c)
	var strook: Array = [g]
	strook.append_array(fout)
	strook.sort()
	return strook

## The number next door (`v` = g ∓ 1) first on its side, or last (only when the
## side has nothing else left).  When it comes first, the one after it (`v2` =
## g ∓ 2) goes last: no row of three that ends on the answer.
static func _buur_vooraan(kant: Array, v: int, v2: int, eerst: bool) -> void:
	if not kant.has(v):
		return
	kant.erase(v)
	if eerst:
		kant.push_front(v)
		if kant.has(v2):
			kant.erase(v2)
			kant.push_back(v2)
	else:
		kant.push_back(v)

## The tin day by day: [T, T − d, …, the rest]; the time-lapse after a right
## answer plays exactly these numbers.
static func verloop(o: Dictionary) -> Array:
	var uit: Array = []
	var t := int(o["totaal"])
	for i in int(o["dagen"]) + 1:
		uit.append(t - i * int(o["per_dag"]))
	return uit

## True when `antwoord` is the answer of that card.
static func keur(o: Dictionary, welke: String, antwoord: int) -> bool:
	return goed(o, welke) == antwoord

## The card's sentence as it shows: the pictogram first.
static func zin(o: Dictionary, welke: String) -> String:
	if welke == "rest":
		return "%s %s" % [ICOON, str(o.get("regel_rest", T_REST))]
	return "%s %s" % [ICOON_DAG, str(o.get("regel_dagen", T_DAGEN))]

## A strip button's text: pictogram and number.
static func knop(welke: String, getal: int) -> String:
	return "%s %d" % [ICOON if welke == "rest" else ICOON_DAG, getal]

## Every fixed child-facing sentence (the tests check them all).
static func zinnen() -> Array[String]:
	return ["%s %s" % [ICOON_DAG, T_DAGEN], "%s %s" % [ICOON_DAG, T_HELE],
		"%s %s" % [ICOON, T_REST], "%s %s" % [ICOON, T_KNOP], "%s %s" % [ICOON, T_TAAK],
		"🛏 %s" % T_LEEG]
