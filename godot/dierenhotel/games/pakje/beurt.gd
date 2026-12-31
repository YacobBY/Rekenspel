extends RefCounted
## pakje — the numbers, the circle and the sentences of one turn of "Pakje
## doorgeven" (the music room; owner's choice of 2026-11-19 from
## `docs/SPELLEN-ONDERZOEK-2026-11.md` §A1).  Pure and static: no world, no
## ctx, so the tests can walk every band and every day without a turn running.
##
## THE MATHS IS THE GAME'S OWN.  `core/sommen.gd` is frozen; this file only
## READS `Sommen.Prng`, the seeded mulberry32 every game shares, so a day
## always gives the same turn and a reload the same question.
##
## DIVISION WITH A REST, AS A PLACE.  The guests sit in a circle (N = the
## animals with a bed, 4 … 8).  One of them holds the parcel; the music stand
## says how many ticks the band will play: P = k·N + r (the one scale rule,
## literally: k whole rounds and r more), 1 ≤ r < N.  Every tick the parcel
## goes one animal further, clockwise on the screen.  Who has it at the end?
## The animal r places after the holder — the k rounds change nothing.
##   band 3 (groep 3, only as a fallback): k = 0, 2 ≤ r < N   "3 tikken, plek 3"
##   band 4 (eind groep 4): P = 21 … 40, so k = 2 … 9           "37 = 9 × 4 + 1"
##   band 5 (groep 5): P = 31 … 70 with k ≤ 10, and a second card: how many
##                     rounds?  (k)                              "59 = 8 × 7 + 3"
## (`REGEL` 2, 2026-12-11, audit golf 3: counting along must take longer than
## working it out.  Rule 1 — band 4 k = 2 … 3, band 5 k = 4 … 6 — stays for a
## turn a save already holds: `opzet(..., regel = 1)`, R2.)
## The four animals on the strip are the right one and the slips a child
## really makes (`afleiders`): the holder counted as tick 1 (r − 1), the other
## way round (N − r), the number of rounds taken as the place (k), one too far
## (r + 1), the holder himself.
##
## A day has more than one turn: `nr` counts the turns finished today (the
## game keeps it in its save drawer), so the second turn of a day is another
## one, while a reload in the middle of a turn asks the very same question.

const ZAAD := 51151

## The number rule of a NEW turn.  A turn in a save without `regel` was made
## by rule 1 and keeps it (R2: an open question comes back unchanged).
##   1 (2026-11-19): band 4 k = 2 … 3, band 5 k = 4 … 6
##   2 (2026-12-11): band 4 P = 21 … 40, band 5 P = 31 … 70 and k ≤ 10
const REGEL := 2
const B4_MIN := 21
const B4_MAX := 40
const B5_MIN := 31
const B5_MAX := 70
## "How many rounds" stays inside the tafels: k ≤ 10.
const B5_K_MAX := 10

## Child text, verbatim.  The pictogram is the card's `icoon`; every sentence
## is ≤ 8 words and ≤ 40 characters WITH its pictogram (HOTEL.md §9).
const ICOON := "🎁"
const ICOON_TIKKEN := "🎵"
const ICOON_AF := "🎉"
const ICOON_BLIJ := "🥳"
const ICOON_LEEG := "🛏"
const T_TITEL := "Geef het pakje door"                  ## taakkaart: 4 woorden
const T_KNOP := "Pakje"                                 ## de knop op de kussenhoek
const T_WIE := "Wie krijgt het pakje?"                  ## 🎁 + 4 woorden, 23 tekens
const T_RONDJES := "Hoeveel rondjes gaat het pakje?"    ## 🎁 + 5 woorden, 33 tekens
## The rule of the game on the card itself (owner, 2026-12-06: "het is niet
## duidelijk wat je precies moet doen in een som"): 7 woorden, 33 tekens.
const T_REGEL := "Elke tik gaat het één dier verder"
const T_TIKKEN := "tikken"                              ## op de standaard: 🎵 15 tikken
const T_AF := "%s pakt het pakje uit!"                  ## eindkaart, ≤ 32 tekens met 🎉
const T_AF2 := "%d tikken: %d rondjes en %d"            ## regel 2 (band 4/5), ≤ 26 tekens
const T_AF2_KORT := "%d tikken, %d plekken verder"      ## regel 2 (groep 3), ≤ 26 tekens
const T_BLIJ := "Hoera!"                                ## wolk boven het dier dat uitpakt
const T_LEEG := "nog te weinig gasten"                  ## wolk: minder dan vier met een bed

## Pictogram per kind of guest (`ArtGasten.SOORTEN`), as the hotel shows them.
const DIER_ICOON := {"hond": "🐶", "poes": "🐱", "konijn": "🐰", "gans": "🦆",
	"vos": "🦊", "varken": "🐷", "beer": "🐻", "kikker": "🐸", "pinguin": "🐧", "olifant": "🐘"}

## The circle: at least four animals (four on the strip), at most the eight
## beds of the hotel.
const KRING_MIN := 4
const KRING_MAX := 8

## The circle on the floor of the music room (100 × 90): an ellipse on the
## stage, wider along x because an animal is 28 long and 16 deep, clear of
## the music box (left), the cushion corner (front) and the walls.  Its middle
## stays empty: anything standing there hides the animal at the top.  Seat
## 0 is at the top of the screen; the seats follow each other clockwise on the
## screen (screen x = x − z, screen y = (x + z) / 2: a larger angle turns from
## the right through the bottom to the left).
const MIDDEN := Vector2(44.0, 40.0)
const RX := 30.0
const RZ := 27.0
const BEGIN_GRADEN := 225.0

## Seconds.  A whole round always lasts `ROND_S` (quick: the rounds change
## nothing), the ticks of the last part of a round are slow, so the child sees
## where it ends; after every whole round the bell (`Snd.ding`).
const VOOR_S := 0.6
const ROND_S := 1.2
const REST_TIK_S := 0.45
const DING_S := 0.3

## How many animals sit in the circle for `n` guests with a bed.
static func kring_voor(n: int) -> int:
	return clampi(n, KRING_MIN, KRING_MAX)

## The turn for a circle of `n` animals in `band` on `dag`:
##   {band, n, dag, nr, k, r, tikken, houder, doel, afleiders: [seat × 3],
##    strook: [seat × 4], som, rondjes: {goed, min, max, liever} (band 5)}
## Seats are 0 … n − 1, clockwise from the top of the screen.
## `regel`: the number rule the turn was made by (`REGEL` for a new one, 1 for
## a turn an older save holds).
static func opzet(n: int, band: int, dag: int, nr: int = 0, regel: int = REGEL) -> Dictionary:
	var b := clampi(band, 3, 5)
	var kring := kring_voor(n)
	var rnd := Sommen.Prng.new(ZAAD + dag * 7919 + kring * 131 + b * 17 + maxi(nr, 0) * 104729)
	var k := 0
	var r := 0
	if regel <= 1 or b == 3:
		match b:
			3:
				k = 0
			4:
				k = _tussen(rnd, 2, 3)
			_:
				k = _tussen(rnd, 4, 6)
		# groep 3 starts at two: one place further the jump to the neighbour shows
		r = _tussen(rnd, 2 if b == 3 else 1, kring - 1)
	else:
		# rule 2: first the rest (a real place, 1 ≤ r < N), then as many whole
		# rounds as put P inside the band's window — every N of 4 … 8 allows it
		r = _tussen(rnd, 1, kring - 1)
		var laag := B4_MIN if b == 4 else B5_MIN
		var hoog := B4_MAX if b == 4 else B5_MAX
		var k_laag := maxi(2, ceili(float(laag - r) / float(kring)))
		var k_hoog: int = (hoog - r) / kring
		if b == 5:
			k_hoog = mini(k_hoog, B5_K_MAX)
		k = _tussen(rnd, k_laag, maxi(k_laag, k_hoog))
	var houder := _tussen(rnd, 0, kring - 1)
	var doel := plek_na(houder, r, kring)
	var afl := afleiders(houder, k, r, kring)
	var strook: Array = [doel]
	strook.append_array(afl)
	# the order on the strip: shuffled with the turn's own seed, so a slip
	# brings back the same four in the same order (R2)
	for i in range(strook.size() - 1, 0, -1):
		var j := _tussen(rnd, 0, i)
		var t = strook[i]
		strook[i] = strook[j]
		strook[j] = t
	var o := {"band": b, "n": kring, "dag": dag, "nr": maxi(nr, 0),
		"regel": clampi(regel, 1, REGEL), "k": k, "r": r,
		"tikken": k * kring + r, "houder": houder, "doel": doel, "afleiders": afl,
		"strook": strook}
	o["som"] = "%s %d" % [ICOON_TIKKEN, int(o["tikken"])]
	if b == 5:
		# rule 1 never went past 6 rounds; rule 2 goes to 10, so k + 1 must fit
		o["rondjes"] = {"goed": k, "min": 1, "max": 9 if regel <= 1 else 12,
			"liever": [k - 1, k + 1, r]}
		if regel >= 2:
			# fix-ronde 2026-12-13 (verify-w2: with k − 1 and k + 1 the answer
			# was the middle of three in a row on 17–30 of 30 days): the three
			# wrong numbers of `strook_rond`, from the turn's own seed — the
			# slips: the rest instead of the rounds (r), the circle's size (N),
			# dividing by one animal more or fewer (P div (N ± 1))
			var p := k * kring + r
			@warning_ignore("integer_division")
			var meer := p / (kring + 1)
			@warning_ignore("integer_division")
			var minder := p / maxi(1, kring - 1)
			var zaad := ZAAD + 11 + dag * 7919 + kring * 131 + maxi(nr, 0) * 104729
			o["rondjes"]["liever"] = strook_rond(k, 1, 1, 12, Sommen.Prng.new(zaad),
				[meer, r, kring], [minder, kring, r], [r, meer, minder])
	return o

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

## The seat `stappen` places after `van`, clockwise, in a circle of `n`.
static func plek_na(van: int, stappen: int, n: int) -> int:
	return posmod(van + stappen, maxi(1, n))

## The three wrong animals of the strip, as seats, in order of how often a
## child makes that slip: the holder counted as tick 1 (r − 1), the other way
## round (r places back), the rounds taken as the place (k), one too far
## (r + 1), the holder himself (the rest forgotten), then two further off.
## Never the right seat, never twice the same.
static func afleiders(houder: int, k: int, r: int, n: int, overslaan: Array = []) -> Array:
	var doel := plek_na(houder, r, n)
	var uit: Array = []
	for stap in [r - 1, -r, k, r + 1, 0, r - 2, r + 2, r + 3, r - 3]:
		var p := plek_na(houder, int(stap), n)
		if p == doel or uit.has(p) or overslaan.has(p):
			continue
		uit.append(p)
		if uit.size() == 3:
			break
	return uit

## The strip after `wissel` naps against guessing on this question
## (`ui/dutje.gd`, owner 2026-11-19: "1 na dutje"): the right seat with the
## next slips in line, without the three animals shown before where the circle
## has more (N > 4), topped up with them where it has not; in an order of its
## own, the same after a reload.
static func strook_na_dutje(o: Dictionary, wissel: int) -> Array:
	var oud: Array = o["afleiders"]
	var fout: Array = afleiders(int(o["houder"]), int(o["k"]), int(o["r"]), int(o["n"]), oud)
	if wissel % 2 == 0:
		fout = []
	for p in oud:
		if fout.size() >= 3:
			break
		if not fout.has(p):
			fout.append(p)
	var strook: Array = [int(o["doel"])]
	strook.append_array(fout.slice(0, 3))
	var rnd := Sommen.Lcg31.new(int(o["tikken"]) * 31 + wissel * 7919 + 3)
	for i in range(strook.size() - 1, 0, -1):
		var j := mini(i, int(floor(float(rnd.volgende()) * float(i + 1))))
		var t = strook[i]
		strook[i] = strook[j]
		strook[j] = t
	return strook

## Where seat `i` of a circle of `n` is on the floor (voxels).  `rek` pulls the
## circle taller on the SCREEN, its width stays: down from the top seat (along
## x + z), so nobody ends up behind the conductor at the left wall.  An upright
## phone has height to spare, and in a circle of seven the name of the animal in
## front lay over the parcel on the back of the one behind.
static func plek(i: int, n: int, rek := 1.0) -> Vector2:
	var hoek := deg_to_rad(BEGIN_GRADEN + 360.0 * float(i) / float(maxi(1, n)))
	var v := Vector2(RX * cos(hoek), RZ * sin(hoek))
	return midden(rek) + v + Vector2.ONE * ((v.x + v.y) * 0.5 * (rek - 1.0))

## The middle of the circle pulled by `rek`.
static func midden(rek := 1.0) -> Vector2:
	return MIDDEN + Vector2.ONE * REK_TOP * (rek - 1.0)

## How far the top seat lies from the middle along x and z (half of RX + RZ, at 45°).
const REK_TOP := 20.0

## The floor arrows inside the circle: one between every two seats, pulled
## in towards the middle (clear of the animals), pointing from seat i to seat
## i + 1 — the way the parcel goes.  `[{x, z, hoek}]`, `hoek` in whole degrees.
const PIJL_IN := 0.62

static func pijlen(n: int, rek := 1.0) -> Array:
	var uit: Array = []
	for i in n:
		var a := plek(i, n, rek)
		var b := plek(posmod(i + 1, n), n, rek)
		var m := midden(rek) + ((a + b) * 0.5 - midden(rek)) * PIJL_IN
		var r := b - a
		uit.append({"x": m.x, "z": m.y, "hoek": int(round(rad_to_deg(atan2(r.y, r.x))))})
	return uit

static func plekken(n: int) -> Array[Vector2]:
	var uit: Array[Vector2] = []
	for i in n:
		uit.append(plek(i, n))
	return uit

## Seconds of tick `i` (1-based) of the band: a tick of a whole round, or one
## of the slow last part.
static func tik_s(o: Dictionary, i: int) -> float:
	var n := maxi(1, int(o.get("n", 1)))
	if i <= int(o.get("k", 0)) * n:
		return rond_s(o) / float(n)
	return REST_TIK_S

## Seconds of one whole round: `ROND_S`, but all rounds together never take
## longer than `RONDEN_MAX_S` (six rounds, the most rule 1 played): ten rounds
## of four go quicker, the slow rest stays as it was.
const RONDEN_MAX_S := 7.2

static func rond_s(o: Dictionary) -> float:
	return minf(ROND_S, RONDEN_MAX_S / float(maxi(1, int(o.get("k", 0)))))

## How long the band plays, from the `hup` to the end of its last tick.
static func duur(o: Dictionary) -> float:
	var t := VOOR_S
	for i in range(1, int(o.get("tikken", 0)) + 1):
		t += tik_s(o, i)
	return t + DING_S * float(int(o.get("k", 0)))

## The bars the stave shows while the band plays: one bar per whole round (N
## notes) and one more of r notes — after the right answer the child SEES
## P = k·N + r.
static func maten(o: Dictionary) -> Array:
	var uit: Array = []
	var n := int(o.get("n", 0))
	for _i in int(o.get("k", 0)):
		uit.append(_ritme(n))
	uit.append(_ritme(int(o.get("r", 0))))
	return uit

## The colour of every bar on the stave: the rounds red (the drum), the rest
## blue — the part that decides who gets it.
static func kleuren(o: Dictionary) -> Array:
	var uit: Array = []
	var m := maten(o).size()
	for i in m:
		uit.append(1 if i == m - 1 and int(o.get("k", 0)) > 0 else 0)
	return uit

## The end card's second line.
static func af2(o: Dictionary) -> String:
	if int(o.get("k", 0)) == 0:
		return T_AF2_KORT % [int(o["tikken"]), int(o["r"])]
	return T_AF2 % [int(o["tikken"]), int(o["k"]), int(o["r"])]

static func af(naam: String) -> String:
	return T_AF % naam

static func icoon_van(kind: String) -> String:
	return str(DIER_ICOON.get(kind, "🐾"))

## Every child-facing sentence a turn can show, for the text-rule test; the
## names are the longest of the pool.
static func zinnen() -> Array[String]:
	return ["%s %s" % [ICOON, T_TITEL], "%s %s" % [ICOON, T_KNOP], "%s %s" % [ICOON, T_WIE],
		"%s %s" % [ICOON, T_RONDJES], "%s 70 %s" % [ICOON_TIKKEN, T_TIKKEN],
		"%s %s" % [ICOON_AF, T_AF % "Stampertje"], T_AF2 % [70, 10, 7], T_AF2_KORT % [7, 7],
		"%s %s" % [ICOON_BLIJ, T_BLIJ], "%s %s" % [ICOON_LEEG, T_LEEG]]

# ------------------------------------------------------------------ hulp

static func _ritme(t: int) -> Array:
	var uit: Array = []
	for i in t:
		uit.append(i + 1)
	return uit

## A whole number in [a, b], from the shared PRNG.
static func _tussen(rnd, a: int, b: int) -> int:
	return a + int(floor(rnd.volgende() * float(b - a + 1)))
