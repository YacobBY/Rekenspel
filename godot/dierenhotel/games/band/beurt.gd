extends RefCounted
## band — the numbers and the sentences of one turn of De dierenband (U2, the
## music room; owner 2026-10-07: "Verzin nog vier kamers met activiteiten").
## Pure and static: no world, no ctx, so the tests can walk every band and
## every day without a turn running.
##
## THE MATHS IS THE GAME'S OWN.  `core/sommen.gd` is frozen; this file only
## READS `Sommen.Prng`, the seeded mulberry32 every game shares, so a day
## always gives the same rhythm and a reload the same question.
##
## RHYTHM IS COUNTING MADE AUDIBLE.  The drum plays bars of ticks; every tick
## is a `plop` AND a lit note on the stave above the drum, so a muted tablet
## loses nothing.  One bar per guest (N = guests, clamped 2..6): more guests,
## more bars — the one scale rule.
##   band 3 (groep 3): one rhythm of T ticks (T ≤ 10)       "hoeveel tikken?"   T
##                     from day 3 half the time two short rhythms, two colours
##                                                          "hoeveel samen?"    A + B ≤ 20
##   band 4 (eind groep 4, rule 2 of 2026-12-11): M = 3 + (dag + nr) % 7 bars
##                     (3..9, NOT one per guest: a small hotel asked `2 × 2`),
##                     k = a table 2 … 10 with k × M in 18..100
##                                                          "tikken in M maten?" k × M
##                     every third turn ((dag + nr) % 3 == 0) the inverse, a
##                     deeltafel: ONE bar of k is shown     "maten voor D tikken?" D : k = M
##   band 5 (groep 5): the same M, k ∈ {3, 4, 6, 7, 8, 9} with k × M in 24..100,
##                     every other turn ((dag + nr) % 2 == 0) the inverse
##   (rule 1, before 2026-12-11: M = N clamped 2..6, band 4 never inverse, band 5
##   inverse on even days — still played for a turn an older save kept open, R2)
## Distractors come from `ui/afleiders.gd` through `goed`, `min`, `max` and
## `liever` — the slips a child really makes.  Rule 1: one bar off (the
## neighbouring table, k × (M ± 1)), k + M instead of k × M; for the inverse
## one bar off (M ± 1) and the ticks of ONE bar (k).  Rule 2 (fix round
## 2026-12-13): the tens wrong on either side (`56` among `36`, `46`, `66` or
## `46`, `66`, `76` — the last digit gives nothing away), for the inverse one,
## two or three bars off; both strips `spreid`, so the answer stands on every
## place of the strip about as often.
##
## A day has more than one turn: `nr` counts the turns finished today (the
## game keeps it in its save drawer), so the second turn of a day is another
## rhythm, while a reload in the middle of a turn asks the very same one.

const ZAAD := 60487

## Child text, verbatim.  The pictogram is the card's `icoon`.
## The music glyphs are in the bundled subset since F1 (`fonts/tekens.txt`:
## 🥁 🎵 🎶 👂 🔁 🎹 🎺).  The replay button carries 🔁, so it no longer looks
## like the miss bubble "🔄 Nog een keer" (`Ui.misser`).
const ICOON := "🥁"
const ICOON_LUISTER := "👂"
const ICOON_NOG := "🔁"
const ICOON_AF := "🎉"
const ICOON_AF2 := "🎵"
const ICOON_LEEG := "🛏"
const ICOON_BLIJ := "😍"
const T_TITEL := "Speel mee in de band"                 ## 5 woorden, 20 tekens (taakkaart)
const T_KNOP := "Dierenband"                            ## de knop op de trommel
const T_LUISTER := "Luister en kijk goed"               ## 4 woorden, 20 tekens
const T_TEL := "Hoeveel tikken hoorde je?"              ## 4 woorden, 25 tekens
const T_SAMEN := "Hoeveel tikken samen?"                ## 3 woorden, 21 tekens
const T_MATEN := "Hoeveel tikken in %d maten?"          ## 5 woorden, ≤ 27 tekens
const T_OMGEKEERD := "Hoeveel maten voor %d tikken?"    ## 5 woorden, ≤ 29 tekens
const T_NOG := "Nog een keer luisteren"                 ## 4 woorden, 22 tekens (knop)
const T_AF := "De band speelt!"                         ## 3 woorden, 15 tekens (eindkaart)
const T_AF2 := "%d tikken, goed geteld"                 ## 4 woorden, ≤ 23 tekens (regel 2)
const T_LEEG := "nog geen gasten"                       ## wolk: niemand heeft een bed
const T_BLIJ := "mooi!"                                 ## wolk boven het dier van de beurt

## The rule a NEW turn is made by (kept in the turn's save drawer as `regel`).
## A turn an older save kept open has no `regel` and is rule 1: it comes back
## exactly as it was asked (R2).
const REGEL := 2
const MATEN_MIN := 2
const MATEN_MAX := 6
## Rule 2: the bars of a turn come from the day, 3..9, and the product lies in
## these bounds (band 5 from its own, higher floor).
const DAG_MATEN_MIN := 3
const DAG_MATEN_MAX := 9
const PRODUCT_MIN_4 := 18
const PRODUCT_MIN_5 := 24
const PRODUCT_MAX := 100
## Eind groep 4: every table up to 10 (the brief of 2026-11-15 relaxes
## IDEAS.md's "7 × 8 is groep 5" for band 4: allowed as a harder item); the
## tables of 3, 4 and 5 twice, the others once.
const TAFELS_4 := [2, 3, 4, 5, 6, 7, 8, 9, 10, 3, 4, 5]
const TAFELS := [3, 4, 6, 7, 8, 9]    ## groep 5: the tables without the easy 2, 5, 10
const SOORTEN := ["tel", "samen", "maten", "tafel", "omgekeerd"]

## Seconds between two ticks and the rest between two bars — the beats a child
## of six can still count along with.  Groep 3 counts every tick, so its
## rhythm keeps that pace; from groep 4 the child counts BARS (the notes of a
## bar stand on the stave), so a long bar is played a little quicker: a bar
## lasts about `MAAT_S`, never quicker than `TIK_MIN_S` a tick.
const TIK_S := 0.42
const TIK_MIN_S := 0.22
const MAAT_S := 2.1
const MAAT_RUST_S := 0.5
## The card does not wait for a long rhythm to end: after this many seconds
## it asks, and the drum plays on (6 bars of 10 last 16 s).
const KAART_NA_S := 8.0
## The `hup` that says "here it comes", then the first tick this much later.
const VOOR_S := 0.6

## Rule 1: one bar per guest, never fewer than two, never more than six.
static func maten_voor(n: int) -> int:
	return clampi(n, MATEN_MIN, MATEN_MAX)

## Rule 2: the bars of a turn, 3..9, from the day and the turn number — every
## count comes round within a week, whatever the size of the hotel.
static func maten_van_dag(dag: int, nr: int) -> int:
	return DAG_MATEN_MIN + posmod(dag + maxi(nr, 0), DAG_MATEN_MAX - DAG_MATEN_MIN + 1)

## Rule 2: the tables `k` from `tafels` whose product with `m` lies in
## `laag`..PRODUCT_MAX (never empty for m in 3..9).
static func tafels_voor(m: int, tafels: Array, laag: int) -> Array:
	var uit: Array = []
	for t in tafels:
		var k := int(t)
		if not uit.has(k) and k * m >= laag and k * m <= PRODUCT_MAX:
			uit.append(k)
	uit.sort()
	return uit

## The turn for `n` guests in `band` on `dag`:
##   {soort, band, n, dag, nr, maten: [[1..k], …], toon_maten, goed, min, max,
##    liever, vraag, som, tikken, k, m [, doel]}
## `toon_maten` is how many bars the stave SHOWS while the drum plays; only the
## inverse question shows fewer than it has.
## `regel` is the rule the turn was made by (`REGEL` for a new turn, 1 for a
## turn an older save kept open); band 3 is the same under both.
static func opzet(n: int, band: int, dag: int, nr: int = 0, regel: int = REGEL) -> Dictionary:
	var b := clampi(band, 3, 5)
	var gasten := maxi(n, 1)
	var rnd := Sommen.Prng.new(ZAAD + dag * 7919 + gasten * 131 + b * 17 + maxi(nr, 0) * 104729)
	var o := {"band": b, "n": gasten, "dag": dag, "nr": maxi(nr, 0), "k": 0, "m": 1}
	if b >= 4 and regel >= 2:
		_regel2(o, rnd, b, dag, maxi(nr, 0))
		o["toon_maten"] = 1 if o["soort"] == "omgekeerd" else (o["maten"] as Array).size()
		o["tikken"] = tel_tikken(o["maten"])
		return o
	match b:
		3:
			if dag >= 3 and _tussen(rnd, 0, 1) == 1:
				var a := _tussen(rnd, 3, 10)
				var c := _tussen(rnd, 2, 10)
				o["soort"] = "samen"
				o["maten"] = [_ritme(a), _ritme(c)]
				o["k"] = a
				o["m"] = 2
				o["goed"] = a + c
				o["vraag"] = T_SAMEN
				o["som"] = "%d + %d =" % [a, c]
				o["min"] = 2
				o["max"] = 20
				o["liever"] = [maxi(a, c), a + c + 1, a + c - 1]
			else:
				var t := _tussen(rnd, 2, 10)
				o["soort"] = "tel"
				o["maten"] = [_ritme(t)]
				o["k"] = t
				o["goed"] = t
				o["vraag"] = T_TEL
				o["som"] = ""
				o["min"] = 1
				o["max"] = 10
				o["liever"] = [t - 1, t + 1]
		4:
			var k: int = TAFELS_4[_tussen(rnd, 0, TAFELS_4.size() - 1)]
			var m := maten_voor(gasten)
			o["soort"] = "maten"
			o["maten"] = herhaal(k, m)
			o["k"] = k
			o["m"] = m
			o["goed"] = k * m
			o["vraag"] = T_MATEN % m
			o["som"] = "%d × %d =" % [m, k]
			o["min"] = 1
			o["max"] = k * m + 10
			o["liever"] = [k * (m - 1), k * (m + 1), k + m]
		_:
			var k: int = TAFELS[_tussen(rnd, 0, TAFELS.size() - 1)]
			var m := maten_voor(gasten)
			o["k"] = k
			o["m"] = m
			o["maten"] = herhaal(k, m)
			if dag % 2 == 0:
				o["soort"] = "omgekeerd"
				o["doel"] = k * m
				o["goed"] = m
				o["vraag"] = T_OMGEKEERD % (k * m)
				o["som"] = "%d : %d =" % [k * m, k]
				o["min"] = 1
				o["max"] = 9
				o["liever"] = [m - 1, m + 1, k]
			else:
				o["soort"] = "tafel"
				o["goed"] = k * m
				o["vraag"] = T_MATEN % m
				o["som"] = "%d × %d =" % [m, k]
				o["min"] = 1
				o["max"] = k * m + 10
				o["liever"] = [k * (m - 1), k * (m + 1), k + m]
	o["toon_maten"] = 1 if o["soort"] == "omgekeerd" else (o["maten"] as Array).size()
	o["tikken"] = tel_tikken(o["maten"])
	return o

## Rule 2 for band 4 and 5 (2026-12-11, "eind groep 4, begin groep 5"): M bars
## from the day, k from the tables whose product fits, the inverse every third
## (band 4) or every other (band 5) turn.
static func _regel2(o: Dictionary, rnd, b: int, dag: int, nr: int) -> void:
	var m := maten_van_dag(dag, nr)
	var reeks: Array = TAFELS_4 if b == 4 else TAFELS
	var kan := tafels_voor(m, reeks, PRODUCT_MIN_4 if b == 4 else PRODUCT_MIN_5)
	# the weights of the list stay: a table twice in TAFELS_4 comes twice as often
	var pot: Array = []
	for t in reeks:
		if kan.has(int(t)):
			pot.append(int(t))
	var k: int = pot[_tussen(rnd, 0, pot.size() - 1)]
	o["k"] = k
	o["m"] = m
	o["maten"] = herhaal(k, m)
	if posmod(dag + nr, 3 if b == 4 else 2) == 0:
		o["soort"] = "omgekeerd"
		o["doel"] = k * m
		o["goed"] = m
		o["vraag"] = T_OMGEKEERD % (k * m)
		o["som"] = "%d : %d =" % [k * m, k]
		o["min"] = 1
		o["max"] = 10
		# a bar (two, three) too few or too many; the ticks of ONE bar (k) only
		# when that side is out of room — next to M ± 1 it made M the middle
		# one of three (`54 : 9` → 5, 6, 7 and 9)
		o["liever"] = [m - 1, m + 1, m - 2, m + 2, m - 3, m + 3, k]
		o["spreid"] = true
		return
	var goed := k * m
	o["soort"] = "maten" if b == 4 else "tafel"
	o["goed"] = goed
	o["vraag"] = T_MATEN % m
	o["som"] = "%d × %d =" % [m, k]
	o["min"] = 1
	# room for three tens above the answer (`9 × 10` = 90: 100, 110, 120), so
	# the top of the strip never fills up with 91, 93 — numbers that end
	# differently right next to the answer
	o["max"] = maxi(99, goed + 30)
	o["liever"] = tiental_slips(goed, k, m)
	o["spreid"] = true

## The slips of k × M (fix round 2026-12-13, verify golf 3): the tens wrong,
## ten, twenty, thirty off on either side — every wrong answer has the last
## digit of `goed`, so "the ones" give nothing away, and the strip is `spreid`
## (`Afleiders._gespreid`): the place of the answer comes from the seed, so the
## strip is not "the number that ends like two others just below the odd one"
## any more (a bar too many, k × (M + 1), stood just above the answer in 99 of
## 100 strips).  One bar off only where the tens run out of room (`90`).
static func tiental_slips(goed: int, k: int, m: int) -> Array:
	if goed - 20 < 1:
		# only one ten fits below (`4 × 5` = 20): then 30 would make 10, 20, 30
		# a row with the answer in the middle — 40 first above
		return [goed - 10, goed + 20, goed + 10, goed + 30, k * (m - 1), k * (m + 1)]
	return [goed - 10, goed + 10, goed - 20, goed + 20, goed - 30, goed + 30,
		k * (m - 1), k * (m + 1)]

## The seed of the answer strip (`spel.gd::_kaart_neer`): the card and the
## turn's own day, not today's — an open question keeps its four numbers across
## a new day (R2).  Rule 2 (`spreid`) also the turn's own N and number, so the
## place of the answer is drawn anew for every turn, not once per day.
static func strook_zaad(o: Dictionary, kaart: String) -> int:
	var z := (hash(kaart) % 100003) + int(o["dag"]) * 17
	if bool(o.get("spreid", false)):
		z += int(o["n"]) * 131 + int(o["nr"]) * 7919
	return z

## `m` bars of `k` ticks each.
static func herhaal(k: int, m: int) -> Array:
	var uit: Array = []
	for _i in m:
		uit.append(_ritme(k))
	return uit

## Every tick of every bar, counted.
static func tel_tikken(maten: Array) -> int:
	var n := 0
	for maat in maten:
		n += (maat as Array).size()
	return n

## The sentence after the right answer: "%d tikken, goed geteld".
static func af2(o: Dictionary) -> String:
	return T_AF2 % int(o["tikken"])

## The question of a turn, pictogram first — the string the card gets as `regel`.
static func vraag(o: Dictionary) -> String:
	return String(o["vraag"])

## Every child-facing sentence a turn can show, for the text-rule test.
static func zinnen() -> Array[String]:
	return [T_TITEL, T_KNOP, T_LUISTER, T_TEL, T_SAMEN, T_MATEN % 6, T_OMGEKEERD % 48,
		T_NOG, T_AF, T_AF2 % 48, T_LEEG, T_BLIJ]

## The bars the drum plays and the stave shows: all of them, or for the
## inverse question the one bar the child gets to see.
static func toon(o: Dictionary) -> Array:
	var maten: Array = o.get("maten", [])
	return maten.slice(0, clampi(int(o.get("toon_maten", maten.size())), 0, maten.size()))

## The colour of every bar on the stave: the second rhythm of "samen" is the
## blue one, everything else the red of the drum.
static func kleuren(o: Dictionary) -> Array:
	var uit: Array = []
	for m in toon(o).size():
		uit.append(1 if str(o.get("soort", "")) == "samen" and m == 1 else 0)
	return uit

## Seconds between two ticks of this turn (see TIK_S).
static func tik_s(o: Dictionary) -> float:
	var soort := str(o.get("soort", ""))
	if soort == "tel" or soort == "samen":
		return TIK_S
	var k := maxi(1, int(o.get("k", 1)))
	return clampf(MAAT_S / float(k), TIK_MIN_S, TIK_S)

## How long the rhythm plays, from the `hup` to the end of its last tick.
static func duur(o: Dictionary) -> float:
	var bars := toon(o)
	var t := VOOR_S
	for m in bars.size():
		t += float((bars[m] as Array).size()) * tik_s(o)
		if m < bars.size() - 1:
			t += MAAT_RUST_S
	return t

# ------------------------------------------------------------------ hulp

static func _ritme(t: int) -> Array:
	var uit: Array = []
	for i in t:
		uit.append(i + 1)
	return uit

## A whole number in [a, b], from the shared PRNG.
static func _tussen(rnd, a: int, b: int) -> int:
	return a + int(floor(rnd.volgende() * float(b - a + 1)))
