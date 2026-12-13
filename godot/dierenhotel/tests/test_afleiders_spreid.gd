extends Proef
## `Afleiders.vier(..., {spreid: true})` (2026-12-11): the place of the right
## answer on the sorted strip comes from the seed, not from the shape of the
## slips a game names.  Without the option nothing changes.

const SLIPS := [  # goed, liever — shapes the eighteen games of 2026-12-11 really pass
	[24, [48, 34, 19]],       # taart band 5: {q − 5, q, q + 10, 2q}
	[35, [70, 25, 45]],       # a half with ± 10
	[56, [15, 63, 49]],       # a tafel with its neighbours
	[18, [9, 20, 27]],
	[120, [110, 12, 240]],
	[7, [8, 6, 14]],
]

func test_zonder_spreid_blijft_de_strook_zoals_hij_was() -> void:
	for zaad in 40:
		for rij in SLIPS:
			var goed: int = rij[0]
			var oud := Afleiders.vier(goed, zaad, {"liever": rij[1], "max": 999})
			var weer := Afleiders.vier(goed, zaad, {"liever": rij[1], "max": 999, "spreid": false})
			gelijk(weer, oud, "spreid uit = de oude strook (goed %d, zaad %d)" % [goed, zaad])
			for v in rij[1]:
				waar(oud.has(int(v)), "de oude strook houdt elke genoemde slip (%d)" % int(v))

func test_vier_verschillende_getallen_met_precies_een_goed() -> void:
	for zaad in 200:
		for rij in SLIPS:
			var goed: int = rij[0]
			var s := Afleiders.vier(goed, zaad, {"liever": rij[1], "max": 999, "spreid": true})
			gelijk(s.size(), 4, "vier knoppen (goed %d, zaad %d)" % [goed, zaad])
			gelijk(s.count(goed), 1, "het goede antwoord staat er één keer")
			var uniek := {}
			for v in s:
				uniek[v] = true
				waar(v >= 0 and v <= 999, "binnen min en max (%d)" % v)
			gelijk(uniek.size(), 4, "geen dubbele (%s)" % str(s))
			var gesorteerd := s.duplicate()
			gesorteerd.sort()
			gelijk(s, gesorteerd, "de strook is een getallenlijn")

func test_zelfde_zaad_zelfde_strook() -> void:
	for zaad in 60:
		for rij in SLIPS:
			var a := Afleiders.vier(rij[0], zaad, {"liever": rij[1], "max": 999, "spreid": true})
			var b := Afleiders.vier(rij[0], zaad, {"liever": rij[1], "max": 999, "spreid": true})
			gelijk(a, b, "zelfde zaad, zelfde strook (R2)")

func test_de_plek_van_het_goede_antwoord_is_niet_te_leren() -> void:
	# 480 turns per shape, as the blind check counted them (N 1..8 × 60 days).
	for rij in SLIPS:
		var goed: int = rij[0]
		var tel := [0, 0, 0, 0]
		for zaad in 480:
			var s := Afleiders.vier(goed, zaad * 17 + 3, {"liever": rij[1], "max": 999, "spreid": true})
			tel[s.find(goed)] += 1
		for plek in 4:
			waar(tel[plek] >= 72 and tel[plek] <= 168,
				"goed %d staat op plek %d in 15–35 %% van de beurten (%s)" % [goed, plek + 1, str(tel)])

func test_de_genoemde_slips_gaan_voor_per_kant() -> void:
	# Whenever a side has room, the first wrong number on that side is a named slip.
	for zaad in 200:
		var goed := 56
		var liever := [15, 63, 49]
		var s := Afleiders.vier(goed, zaad, {"liever": liever, "max": 999, "spreid": true})
		var plek := s.find(goed)
		if plek >= 1:
			waar(s.has(15), "onder het antwoord eerst de genoemde slip 15 (%s)" % str(s))
		if plek >= 2:
			waar(s.has(49), "dan de tweede genoemde slip 49 (%s)" % str(s))
		if plek <= 2:
			waar(s.has(63), "boven het antwoord eerst de genoemde slip 63 (%s)" % str(s))

func test_vanaf_twintig_het_vergeten_tiental_eerst() -> void:
	# No named slips: the wrong ones with the same last digit (± 10) come first
	# on their side, so the last digit alone does not give the answer away.
	var met_tiental := 0
	var beurten := 300
	for zaad in beurten:
		var goed := 47
		var s := Afleiders.vier(goed, zaad, {"max": 99, "spreid": true})
		var zelfde := 0
		for v in s:
			if v != goed and v % 10 == goed % 10:
				zelfde += 1
		if zelfde >= 1:
			met_tiental += 1
	gelijk(met_tiental, beurten, "elke strook heeft een fout getal met hetzelfde eenhedencijfer")

func test_krappe_grenzen_en_mijd() -> void:
	# Near 0 there is no room below: the strip is still four numbers.
	for zaad in 60:
		var s := Afleiders.vier(1, zaad, {"max": 20, "spreid": true})
		gelijk(s.size(), 4, "vier knoppen bij goed = 1 (%s)" % str(s))
		waar(s.has(1), "met het goede antwoord")
	# `mijd`: left out while the strip can be filled without them …
	for zaad in 60:
		var gezien := [46, 48, 37, 57]
		var s2 := Afleiders.vier(47, zaad, {"max": 99, "spreid": true, "mijd": gezien})
		for v in s2:
			waar(v == 47 or not gezien.has(v), "na een dutje geen getal dat al getoond is (%s)" % str(s2))
	# … and let in when there is no room without them.
	var s3 := Afleiders.vier(2, 5, {"min": 0, "max": 4, "spreid": true, "mijd": [0, 1, 3, 4]})
	gelijk(s3.size(), 4, "krappe grenzen: toch vier knoppen (%s)" % str(s3))

# ------------------------------------------- review kern F6/F7 (2026-12-13)

## The seed a card really gets (`Ui._getal_keuzes`): `hash(id) % 100003 + dag · 17`.
func _echt_zaad(id: String, dag: int) -> int:
	return (hash(id) % 100003) + dag * 17

## Card shapes as the spreid games pass them, per N: [id, goed(N), liever(N)].
func _vormen() -> Array:
	return [
		["wip_som", func(n: int) -> int: return 6 * n + 3,
			func(n: int) -> Array: return [6 * n, 6 * n + 13, 6 * (n + 1) + 3]],
		["sjoel_kaart0", func(n: int) -> int: return 7 * n,
			func(n: int) -> Array: return [7 * n + 7, 7 * n - 7, 7 * n + 10]],
		["taart_som", func(n: int) -> int: return 4 * n + 12,
			func(n: int) -> Array: return [2 * n + 6, 4 * n + 2, 8 * n + 24]],
		["kegels_som", func(n: int) -> int: return 10 * n + 5,
			func(_n: int) -> Array: return []],
		["eendjes_som", func(n: int) -> int: return 3 * n + 1,
			func(n: int) -> Array: return [3 * n, 3 * n + 2]],
	]

## The place of the right answer for N 1..8 × dag 1..60 with the real seed:
## every place gets 10–45 % (BRIEF theme 4), per card shape.
func test_echt_zaad_elke_plek_tien_tot_45_procent() -> void:
	for vorm in _vormen():
		var id: String = vorm[0]
		var tel := [0, 0, 0, 0]
		for n in range(1, 9):
			var goed: int = (vorm[1] as Callable).call(n)
			var liever: Array = (vorm[2] as Callable).call(n)
			for dag in range(1, 61):
				var s := Afleiders.vier(goed, _echt_zaad(id, dag),
					{"liever": liever, "max": 999, "spreid": true})
				tel[s.find(goed)] += 1
		for plek in 4:
			waar(tel[plek] >= 48 and tel[plek] <= 216,
				"%s: plek %d in 10–45 %% van 480 beurten (%s)" % [id, plek + 1, str(tel)])

## F7: not only the counts — the ORDER over consecutive days.  With the raw
## seed the place walked a staircase (3 3 2 2 1 1 0 0 …) or stood still for
## days: the step from one day to the day k later took one or two values.
## Now, for every lag k = 1..4, each step (0, +1, +2, +3 places, mod 4) occurs
## in 10–45 % of the day pairs.
func test_echt_zaad_de_reeks_over_de_dagen_loopt_geen_vaste_cyclus() -> void:
	for vorm in _vormen():
		var id: String = vorm[0]
		for k in range(1, 5):
			var stap := [0, 0, 0, 0]
			var paren := 0
			for n in range(1, 9):
				var goed: int = (vorm[1] as Callable).call(n)
				var liever: Array = (vorm[2] as Callable).call(n)
				var reeks: Array[int] = []
				for dag in range(1, 61):
					var s := Afleiders.vier(goed, _echt_zaad(id, dag),
						{"liever": liever, "max": 999, "spreid": true})
					reeks.append(s.find(goed))
				for d in range(0, reeks.size() - k):
					stap[(reeks[d + k] - reeks[d] + 4) % 4] += 1
					paren += 1
			for v in 4:
				var deel := float(stap[v]) / float(paren)
				waar(deel >= 0.10 and deel <= 0.45,
					"%s, %d dag(en) later: stap +%d in %d %% van de paren (%s)" % [
						id, k, v, int(round(deel * 100.0)), str(stap)])

## F6: where `min`..`max` holds fewer than four numbers no strip can have four;
## then (and wherever the answer has no three wrong ones near it) `spreid`
## gives exactly the old strip — never a shorter one.
func test_krappe_grenzen_nooit_korter_dan_de_oude_strook() -> void:
	for laag in [0, 1, 5]:
		for breed in range(0, 7):
			var hoog: int = laag + breed
			for goed in range(laag, hoog + 1):
				for zaad in 12:
					var oud := Afleiders.vier(goed, zaad, {"min": laag, "max": hoog})
					var s := Afleiders.vier(goed, zaad, {"min": laag, "max": hoog, "spreid": true})
					var wat := "goed %d in %d..%d, zaad %d" % [goed, laag, hoog, zaad]
					gelijk(s.size(), mini(4, breed + 1), "%s: zoveel knoppen als er passen (%s)" % [wat, str(s)])
					gelijk(s.size(), oud.size(), "%s: even lang als de oude strook" % wat)
					if breed < 3:
						gelijk(s, oud, "%s: max − min < 3 → de oude strook" % wat)
					gelijk(s.count(goed), 1, "%s: het goede antwoord één keer" % wat)
	# an answer above `max` (a card's digits cap it): the old way counts down
	# through the range, so it still has four numbers
	for zaad in 12:
		var s2 := Afleiders.vier(120, zaad, {"max": 99, "spreid": true})
		gelijk(s2, Afleiders.vier(120, zaad, {"max": 99}), "goed boven max: de oude strook (%s)" % str(s2))
		gelijk(s2.size(), 4, "goed boven max: vier knoppen")

## The mix is plain integer arithmetic: fixed values, the same on every platform.
func test_meng_is_vast() -> void:
	gelijk(Afleiders._meng(0), 0, "fmix32(0) = 0")
	gelijk(Afleiders._meng(1), 0x514E28B7, "fmix32(1)")
	gelijk(Afleiders._meng(0xFFFFFFFF), 0x81F16F39, "fmix32(0xFFFFFFFF)")
	gelijk(Afleiders._meng(-1), Afleiders._meng(0xFFFFFFFF), "negatief = de lage 32 bits")
	gelijk(Afleiders._maal32(0xFFFFFFFF, 0xFFFFFFFF), 1, "(2³² − 1)² mod 2³² = 1")

## Never both tens (2026-12-13): with `goed − 10` AND `goed + 10` on the strip
## the answer is the middle one of three with the same last digit.  Over many
## seeds and answers — with and without named slips (after a nap there are
## none), and with `mijd` — never both (a game that names BOTH tens itself keeps them: foto, oogst); and from 20
## on, one of them is still there (the forgotten ten stays a slip).
func test_nooit_allebei_de_tientallen() -> void:
	var met_tien := 0
	var beurten := 0
	var boven := 0
	for goed in range(20, 90, 3):
		for zaad in 80:
			var gevallen := [
				{"max": 99, "spreid": true},
				{"max": 99, "spreid": true, "liever": [goed - 10, goed + 10, goed * 2]},
				{"max": 99, "spreid": true, "liever": [goed + 10, goed - 1]},
				{"max": 99, "spreid": true, "mijd": [goed - 1, goed + 1, goed - 2]},
			]
			for o in gevallen:
				var s := Afleiders.vier(goed, zaad * 17 + 5, o)
				var wat := "goed %d, zaad %d, %s: %s" % [goed, zaad, str(o), str(s)]
				var beide_genoemd: bool = (o.get("liever", []) as Array).has(goed - 10) \
						and (o.get("liever", []) as Array).has(goed + 10)
				if not beide_genoemd:
					waar(not (s.has(goed - 10) and s.has(goed + 10)), "nooit beide tientallen (%s)" % wat)
				gelijk(s.size(), 4, "vier knoppen (%s)" % wat)
				if (o as Dictionary).size() == 2:
					beurten += 1
					if s.has(goed - 10) or s.has(goed + 10):
						met_tien += 1
					if s.has(goed + 10):
						boven += 1
	gelijk(met_tien, beurten, "zonder genoemde slips staat er steeds één tiental op")
	var deel := float(boven) / float(beurten)
	waar(deel >= 0.3 and deel <= 0.7,
		"het tiental staat niet steeds aan dezelfde kant (+10 in %d %%)" % int(round(deel * 100.0)))
	# a game that names only one keeps that one
	for zaad in 80:
		var s2 := Afleiders.vier(56, zaad, {"max": 99, "spreid": true, "liever": [66, 15, 49]})
		waar(not s2.has(46) or not s2.has(66), "56: niet 46 en 66 samen (%s)" % str(s2))
		if s2.has(46):
			waar(not s2.has(66), "46 alleen als 66 er niet staat")
		var plek := s2.find(56)
		if plek <= 2:
			waar(s2.has(66), "boven het antwoord de genoemde 66, niet weggegooid (%s)" % str(s2))
