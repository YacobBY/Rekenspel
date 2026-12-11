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
