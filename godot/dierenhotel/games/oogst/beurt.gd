extends RefCounted
## oogst — the numbers and the sentences of one turn (games-c.md §2.3, §2.9).
## Pure and static: no world, no ctx, so the tests can walk every band and
## every day without a turn running.
##
## THE MATHS IS THE GAME'S OWN.  `core/sommen.gd` is frozen (PLAN.md R8); this
## file only READS `Sommen.Prng`, the seeded mulberry32 every game shares, so a
## day always gives the same table and a reload the same question.
##
## A turn is place value on a table of punnets of ten (the ten-frame and the
## hundred-field of the Dutch classroom):
##   band 3 (groep 3):  0 or 1 full punnet and one open one  -> tot 20;
##                      how many to fill the open punnet     -> splitsen tot 10
##   band 4 (eind groep 4, owner 2026-11-15): 3 … 8 full punnets and one open
##                      one -> tot 100; how many until one to three punnets
##                      more are full -> aanvullen over het tiental heen tot een
##                      tiental verder (37 + __ = 60) or tot 100 (64 + __ = 100)
##   band 5 (groep 5), since 2026-12-11 (`regel` 2, audit golf 3 #9: band 5 was
##                      "always to 100", the hardest of band 4), by the day:
##                      "tientallen": 1 … 8 crates of a hundred and 1 … 9 full
##                      punnets -> 110 … 890; how many until 200, 500 or 1000
##                      (370 + __ = 500, in tens, at least 100 to go);  "twee stappen": 5 … 8 full
##                      punnets and an open one -> how many until 110 … 150
##                      (64 + __ = 120: via 100, then on).  A full table (100)
##                      becomes a crate while the guest picks.
##   band 5, `regel` 1 (a turn saved before 2026-12-11, R2): 5 … 8 full punnets
##                      and an open one; how many until all ten are full -> tot 100
## The number of full punnets grows with the hotel: one punnet per guest but
## the guest of the turn, whose punnet is the open one (T = 10·(N − 1) + r);
## band 4 adds a fixed part of two punnets plus 0 … 1 of the day
## (T = 10·(N + 1 + d) + r), so even a small hotel counts past 30.

const ZAAD := 60617

## Child text, verbatim (games-c.md §2.9).  The pictogram is the card's `icoon`.
const ICOON := "🍓"
const T_TEL := "Hoeveel aardbeien liggen er?"            ## 4 woorden, 28 tekens
const T_TEL2 := "Een vol bakje heeft 10 aardbeien"       ## 6 woorden, 32 tekens
const T_BIJ := "Hoeveel passen er nog bij?"              ## 5 woorden, 26 tekens
## Not "Hoeveel nog tot 100 aardbeien?": one line too wide for the maths bar
## of a 360-wide phone, and the card floated over the room (the 🍓 says what).
const T_HONDERD := "Hoeveel nog tot 100?"                ## 4 woorden, 20 tekens
## Band 4: to a ten further on ("Hoeveel nog tot 60?").
const T_TOT := "Hoeveel nog tot %d?"                     ## 4 woorden, ≤ 21 tekens
## Band 5 with crates on the floor: the one fact the count stands on.
const T_KIST := "Een kist heeft 100 aardbeien"           ## 5 woorden, 28 tekens
## The rule of a NEW turn; a turn saved without `regel` is rule 1 (R2).
const REGEL := 2
## While the answer is picked (wave 2, R1): the guest of the turn picks by
## himself, so no tap of the child is play — and no line on the card gives a
## number away ("Pluk er nog %d" told the answer to the picking).
const T_PLUKT := "Kijk, de bakjes worden vol"            ## 5 woorden, 26 tekens
const T_AF := "Alle bakjes zijn vol!"                    ## 4 woorden, 21 tekens
const T_AF2 := "%d aardbeien voor de gasten"             ## 5 woorden
const T_LEEG := "nog geen gasten"
const T_LEKKER := "lekker!"
const ICOON_AF := "✅"
const ICOON_LEKKER := "😋"

## The table of today.  `vol` full punnets, one open punnet with `los` berries,
## `doel` punnets that are full at the end of the turn, and `nodig` berries to
## pick to get there.
## `regel` is the number rule the turn was dealt with (a turn saved without
## one is rule 1, R2); `nr` counts the turns finished on this day (fix round
## 2026-12-13: a second turn on the same day was the very same table) — it
## only changes the table from the second turn on, so every turn of an older
## save comes back as it was.
static func opzet(n: int, band: int, dag: int, regel := REGEL, nr := 0) -> Dictionary:
	var b := clampi(band, 3, 5)
	var gasten := maxi(1, n)
	var rnd := Sommen.Prng.new(ZAAD + dag * 7919 + gasten * 131 + b * 17 + maxi(nr, 0) * 104729)
	if b == 5 and regel >= 2:
		var o5 := _opzet5(gasten, dag, rnd)
		o5["regel"] = regel
		return o5
	var vol := 0
	var los := 0
	match b:
		3:
			# alternating: a lone open punnet (subitising in the ten-frame, tot
			# 10) and one full punnet beside it (the numbers 11 … 19)
			vol = 0 if gasten == 1 or (dag + gasten) % 2 == 0 else 1
			los = (3 if vol == 0 else 1) + int(rnd.volgende() * (7.0 if vol == 0 else 9.0))
		4:
			los = 1 + int(rnd.volgende() * 9.0)
			vol = clampi(gasten + 1 + int(rnd.volgende() * 2.0), 3, 8)
		_:
			vol = clampi(gasten - 1, 5, 8)
			los = 1 + int(rnd.volgende() * 9.0)
	los = clampi(los, 1, 9)
	var t := 10 * vol + los
	var doel := 10 if b == 5 else vol + 1
	if b == 4:
		# one, two or three punnets past the open one, never past the tenth:
		# the sum crosses the ten and lands on a ten further on (or on 100)
		doel = mini(10, vol + 2 + int(rnd.volgende() * 3.0))
	return {"band": b, "vol": vol, "los": los, "T": t, "doel": doel,
		"nodig": doel * 10 - t, "kist": 0, "D": doel * 10, "regel": regel}

## Band 5, rule 2.  `kist` crates of a hundred on the floor beside the table,
## `D` the number to reach (`doel` = D / 10 for the old readers).
static func _opzet5(gasten: int, dag: int, rnd) -> Dictionary:
	var kist := 0
	var vol := 0
	var los := 0
	var d := 0
	if (dag + gasten) % 2 == 1:
		# tientallen: whole punnets and crates up to 200, 500 or 1000, at least
		# a hundred to go.  The goal first (fix round 2026-12-13, verify golf 3:
		# "the first of 200 / 500 / 1000 a hundred away" from 110 … 890 never
		# was 200): 200 from 10 … 90 (no crate yet, 70 -> 200), 500 from
		# 110 … 390 (370 -> 500), 1000 from 410 … 890 (650 -> 1000)
		d = [200, 500, 1000][mini(2, int(rnd.volgende() * 3.0))]
		match d:
			200: kist = 0
			500: kist = 1 + int(rnd.volgende() * 3.0)
			_: kist = 4 + int(rnd.volgende() * 5.0)
		vol = 1 + int(rnd.volgende() * 9.0)
	else:
		# twee stappen: 51 … 89 on the table, to 110 … 150 (via 100); the full
		# punnets 5 … 8 from the draw (it was N − 1, so every hotel of up to
		# six guests had 5: 51 … 59)
		vol = 5 + mini(3, int(rnd.volgende() * 4.0))
		los = 1 + int(rnd.volgende() * 9.0)
		d = 100 + 10 * (1 + int(rnd.volgende() * 5.0))
	var t := 100 * kist + 10 * vol + los
	return {"band": 5, "vol": vol, "los": los, "T": t, "doel": int(d / 10.0),
		"nodig": d - t, "kist": kist, "D": d}

## Is this a band-5 table of rule 2 (crates, a goal past 100)?
static func ver(o: Dictionary) -> bool:
	return o.has("kist") and int(o["band"]) >= 5 and int(o.get("D", 100)) > 100

## A table of the crates kind (rule 2): whole punnets and crates, the goal
## 200, 500 or 1000 — also the 200 one with no crate on the floor yet.
static func tientallen(o: Dictionary) -> bool:
	return ver(o) and int(o.get("D", 0)) >= 200

## Rule 2 in groep 4 and 5 (fix round 2026-12-13, verify golf 3: in a crate
## turn the answer was always the 2nd button): the strips are `spreid` — the
## place of the answer comes from the card's seed (`Afleiders._gespreid`) and
## the slips (`liever_tel`, `liever_bij`) lie on both sides of it.
static func spreid(o: Dictionary) -> bool:
	return int(o.get("regel", 1)) >= 2 and int(o["band"]) >= 4

## The slips of a `spreid` strip, per side in this order: the big slip below
## (a crate too few, `groot` 100), a punnet (ten) off on either side, two
## punnets, the big slip above, three punnets — every one with the answer's
## last digit — then the game's own slips as a reserve.  With a crate this
## leaves no "middle of three 100 apart" and no row of three tens with the
## answer in the middle more often than one strip in four.
static func _rond(goed: int, groot: int, reserve: Array) -> Array:
	var uit: Array = []
	if groot > 0:
		uit.append(goed - groot)
	if goed - 20 < 1:
		# only one punnet fits below (`17`): 27 would make 7, 17, 27 a row with
		# the answer in the middle — 37 first above
		uit.append_array([goed - 10, goed + 20, goed + 10, goed + 30])
	else:
		uit.append_array([goed + 10, goed - 10, goed + 20, goed - 20])
	if groot > 0:
		uit.append(goed + groot)
	uit.append_array([goed + 30, goed - 30])
	return uit + reserve

## The largest number a strip of this table may show.
static func max_getal(o: Dictionary) -> int:
	return 1000 if ver(o) else 100

## The four answers of the first question: the right one, the digits turned
## round (the Dutch slip: "veertien" is four-ten, so 14 becomes 41), the digits
## added, and one punnet too many.
static func liever_tel(o: Dictionary) -> Array:
	var vol := int(o["vol"])
	var los := int(o["los"])
	var t := int(o["T"])
	var uit: Array = []
	if tientallen(o):
		# a crate too many or too few, a punnet off (the same last digit), and
		# the crates counted as tens (370 -> 37) as a reserve
		return _rond(t, 100, [10 * int(o["kist"]) + vol])
	if ver(o) or spreid(o):
		# via 100 (groep 5) or a ten further on (groep 4, rule 2): a punnet
		# off on either side, then the digits turned round ("veertien" is
		# four-ten) — after the tens, so it never makes the answer the middle
		# one of three
		var tel := [t - 10, t + 10, t - 20, t + 20]
		if los != vol and los > 0:
			tel.append(10 * los + vol)
		return tel + [t - 30, t + 30, vol + los]
	if vol > 0 and los != vol:
		uit.append(10 * los + vol)
	uit.append(vol + los if vol > 0 else 10 - los)
	uit.append(t + 10)
	return uit

## ... and of the second: what is already in the punnet, a whole punnet, and
## (band 5) only the ones or only the tens.
## Band 4: only the open punnet filled, the carry forgotten (ten too many or
## too few), one off.
static func liever_bij(o: Dictionary) -> Array:
	var los := int(o["los"])
	var nodig := int(o["nodig"])
	if ver(o):
		var t := int(o["T"])
		var naar_100 := 100 - t % 100
		if tientallen(o):
			# 370 -> 500: a hundred off (230 / 30: the hundreds borrowed twice,
			# or only to the next hundred), a ten off — all ending in 0 like
			# the answer; only to the next hundred as a reserve (650 -> 1000)
			return _rond(nodig, 100, [naar_100])
		# 64 -> 120: the carry forgotten (66 / 46) — the same last digit as the
		# answer — and only to 100 (36) as a reserve
		return _rond(nodig, 0, [naar_100])
	if int(o["band"]) >= 5:
		return [10 - los, 100 - 10 * int(o["vol"]), nodig + 10]
	if int(o["band"]) == 4:
		if spreid(o):
			# rule 2: the carry forgotten on either side, then only the open
			# punnet filled (it is one of those: 37 -> 60 gives 3) and one off
			return _rond(nodig, 0, [10 - los, nodig + 1])
		return [10 - los, nodig + 10, nodig - 10, nodig + 1]
	return [los, 10, nodig + 1]

## The second question: to the full punnet, to a ten further on (band 4:
## "Hoeveel nog tot 60?"), or to a hundred.
static func vraag_bij(o: Dictionary) -> Array:
	if ver(o):
		return [T_TOT % int(o["D"])]
	if int(o["band"]) >= 5 or (int(o["band"]) == 4 and int(o["doel"]) >= 10):
		return [T_HONDERD]
	if int(o["band"]) == 4:
		return [T_TOT % (10 * int(o["doel"]))]
	return [T_BIJ]

## ... and its sum line, the missing addend written out with the gap the key
## board uses (`__`, games-a.md §4): `7 + __ = 10`, `63 + __ = 100`.  Never
## a "?" between two expressions (HOTEL.md §9).
static func som_bij(o: Dictionary) -> String:
	if ver(o):
		return "%d + __ = %d" % [int(o["T"]), int(o["D"])]
	if int(o["band"]) >= 5:
		return "%d + __ = 100" % int(o["T"])
	if int(o["band"]) == 4:
		return "%d + __ = %d" % [int(o["T"]), 10 * int(o["doel"])]
	return "%d + __ = 10" % int(o["los"])

## The berries on the table right now: one entry per place, -1 = no punnet.
## The full punnets first, then the open one, then (band 5) the punnets that
## picking filled, and the empty punnets still to fill.
static func bakjes(o: Dictionary, geplukt: int) -> Array:
	if ver(o):
		return _bakjes_ver(o, geplukt)
	var vol := int(o["vol"])
	var los := int(o["los"])
	var doel := int(o["doel"])
	var b: Array = []
	for i in 10:
		b.append(-1)
	for i in vol:
		b[i] = 10
	var in_open := mini(10 - los, maxi(0, geplukt))
	b[vol] = los + in_open
	var extra := maxi(0, geplukt - (10 - los))
	for i in range(vol + 1, doel):
		var n := mini(10, maxi(0, extra - (i - vol - 1) * 10))
		b[i] = n
	return b

## What one pick step brings in: one berry while the open punnet is not full,
## then (band 4 and 5, towards a ten further on) a whole punnet at a time — the strategy
## "via the ten" made physical.  Since wave 2 the guest picks by himself, step
## by step, after the second answer.
static func pluk_stap(o: Dictionary, geplukt: int) -> int:
	var rest := int(o["nodig"]) - geplukt
	if rest <= 0:
		return 0
	if ver(o):
		# band 5, rule 2: the open punnet berry by berry, then punnets, and from
		# a full table on a whole crate at a time while a hundred is still to go
		var nu := int(o["T"]) + geplukt
		if nu % 10 != 0:
			return 1
		if nu % 100 == 0 and rest >= 100:
			return 100
		return mini(10, rest)
	var tot_vol := (10 - int(o["los"])) - geplukt
	if tot_vol > 0:
		return 1
	return mini(10, rest)

## Band 5, rule 2: the crates of a hundred on the floor beside the table.  A
## table that just became full stays a full table (the crate count goes up on
## the next step), so the end of the turn shows ten full punnets.
static func kisten(o: Dictionary, geplukt: int) -> int:
	if not ver(o):
		return 0
	var nu := int(o["T"]) + maxi(0, geplukt)
	if nu % 100 == 0 and nu > int(o["T"]):
		return int(nu / 100.0) - 1
	return int(nu / 100.0)

## ... and the table: full punnets, the open one, and empty punnets on the
## places still to fill in this hundred (up to the goal `D`).
static func _bakjes_ver(o: Dictionary, geplukt: int) -> Array:
	var nu := int(o["T"]) + maxi(0, geplukt)
	var rest := nu - 100 * kisten(o, geplukt)
	var tot := mini(10, int(ceil((int(o["D"]) - 100 * kisten(o, geplukt)) / 10.0)))
	var b: Array = []
	for i in 10:
		var n := mini(10, maxi(0, rest - 10 * i))
		if n > 0 or i < tot:
			b.append(n)
		else:
			b.append(-1)
	return b
