extends Proef
## `sprong` (2026-12-13, review geheel.md §3, owner "maak het af"): a child who
## plays band 4 well and quickly reaches band 5 without seven guests.
##   band = max(vloer, min(5, max(min(bandVanN(N), kunnen + 1), sprong)))
## `sprong` becomes 5 after two windows in a row on band 4 with at least 80 %
## right the first time and a mean thinking time under 7 s, while `kunnen` is
## already 5; it falls back to 0 below 50 % right.  Without it (0) the band is
## exactly the old formula — the many tests that set `kunnen = 5` and pick the
## band through the guest count stay as they were.  N still sets the SIZE of
## every sum; `core/sommen.gd` is untouched.

func _op(n: int, kunnen: int) -> void:
	State.nieuw_spel()
	var gasten: Array = []
	for i in n:
		gasten.append(State.mk_gast("sb%d" % i, "S%d" % i, "hond", "puppy", 1, "Spelen", 15))
	State.s["gasten"] = gasten
	State.s["kunnen"] = kunnen
	State.herbereken()

## One window: six turns right the first time, `ms` each (no strip: `t = ms`).
func _venster(ms: int, goed := true) -> void:
	for i in 6:
		State.tel(goed, ms)

func test_zonder_sprong_precies_de_oude_formule() -> void:
	for vloer in [3, 4]:
		State.vloer = vloer
		for n in range(0, 10):
			for kunnen in range(3, 6):
				for sprong in [0, State.SPRONG_HALF]:
					_op(n, kunnen)
					State.s["sprong"] = sprong
					var oud := maxi(vloer, mini(Sommen.band_van_n(n), kunnen + 1))
					gelijk(State.band(), oud, "vloer %d, N %d, kunnen %d, sprong %d" % [
						vloer, n, kunnen, sprong])
	State.vloer = State.BAND_MIN

func test_met_sprong_band_5_bij_weinig_gasten() -> void:
	for n in range(0, 7):
		_op(n, 5)
		gelijk(State.band(), 4, "N %d, kunnen 5: band 4 (het plafond van N)" % n)
		State.s["sprong"] = 5
		gelijk(State.band(), 5, "N %d met sprong: band 5" % n)
	_op(8, 5)
	State.s["sprong"] = 5
	gelijk(State.band(), 5, "nooit boven band 5")

func test_twee_goede_vensters_op_band_4_geven_de_sprong() -> void:
	_op(4, 5)
	var gehoord: Array = []
	var oor := func(b: int) -> void: gehoord.append(b)
	State.band_veranderd.connect(oor)
	_venster(3000)
	gelijk(int(State.s["sprong"]), State.SPRONG_HALF, "één goed venster: half op weg")
	gelijk(State.band(), 4, "nog band 4")
	gelijk((State.s["signaal"] as Array).size(), 0, "het venster is geteld en leeg")
	_venster(3000)
	gelijk(int(State.s["sprong"]), 5, "twee goede vensters achter elkaar: de sprong")
	gelijk(State.band(), 5, "band 5 met 4 gasten")
	gelijk(int(State.s["band"]), 5, "ook in de opslag")
	gelijk(gehoord, [5], "band_veranderd(5) ging af")
	State.band_veranderd.disconnect(oor)

func test_kunnen_eerst_dan_pas_de_sprong() -> void:
	_op(5, 3)
	_venster(3000)
	gelijk(int(State.s["kunnen"]), 4, "venster 1: kunnen 4")
	_venster(3000)
	gelijk(int(State.s["kunnen"]), 5, "venster 2: kunnen 5")
	gelijk(int(State.s["sprong"]), 0, "nog geen sprong")
	gelijk(State.band(), 4, "N 5 houdt band 4")
	_venster(3000)
	_venster(3000)
	gelijk(int(State.s["sprong"]), 5, "venster 3 en 4: de sprong")
	gelijk(State.band(), 5, "band 5")

func test_traag_of_onnauwkeurig_geeft_geen_sprong() -> void:
	_op(4, 5)
	_venster(7000)
	gelijk(int(State.s["sprong"]), 0, "precies 7 s is niet vlot")
	State.s["signaal"] = []
	# five of six right is 83 %: vlot; four of six (67 %) is not
	for i in 4:
		State.tel(true, 2000)
	State.tel(false, 2000)
	State.tel(false, 2000)
	gelijk(int(State.s["sprong"]), 0, "67 % goed: geen sprong")
	gelijk(State.band(), 4, "band 4")

func test_niet_achter_elkaar_dan_opnieuw() -> void:
	_op(4, 5)
	_venster(3000)
	gelijk(int(State.s["sprong"]), State.SPRONG_HALF, "één goed venster")
	# a whole window (ten turns) at 70 %, never vlot on the way (every third
	# one wrong): the next good one is not "in a row"
	for i in 10:
		State.tel(i % 3 != 2, 3000)
		if i < 9:
			gelijk(int(State.s["sprong"]), State.SPRONG_HALF, "na beurt %d nog half op weg" % (i + 1))
	gelijk(int(State.s["sprong"]), 0, "een heel venster niet vlot: weer van voren af")
	gelijk(int(State.s["kunnen"]), 5, "kunnen blijft")
	State.s["signaal"] = []
	_venster(3000)
	gelijk(int(State.s["sprong"]), State.SPRONG_HALF, "weer half op weg, nog geen band 5")
	gelijk(State.band(), 4, "band 4")

func test_onder_de_helft_terug_naar_band_4() -> void:
	_op(3, 5)
	State.s["sprong"] = 5
	State.herbereken()
	gelijk(State.band(), 5, "band 5 met de sprong")
	_venster(2000, false)
	gelijk(int(State.s["sprong"]), 0, "minder dan 50 % goed: de sprong is weg")
	gelijk(int(State.s["kunnen"]), 4, "en kunnen zakt één")
	gelijk(State.band(), 4, "terug naar band 4, nooit eronder")
	# half-way also falls back
	_op(3, 5)
	State.s["sprong"] = State.SPRONG_HALF
	_venster(2000, false)
	gelijk(int(State.s["sprong"]), 0, "half op weg en dan fout: weer 0")

func test_band_5_door_gasten_is_geen_sprong() -> void:
	_op(8, 5)
	gelijk(State.band(), 5, "N 8: band 5 de gewone weg")
	_venster(3000)
	_venster(3000)
	gelijk(int(State.s["sprong"]), 0, "op band 5 telt een venster niet voor de sprong")
	State.vloer = 3
	_op(2, 5)
	gelijk(State.band(), 3, "groep 3 (een test met de oude vloer)")
	_venster(3000)
	_venster(3000)
	gelijk(int(State.s["sprong"]), 0, "op band 3 geen sprong")
	State.vloer = State.BAND_MIN

func test_sprong_overleeft_herladen() -> void:
	_op(4, 5)
	State.s["sprong"] = 5
	State.herbereken()
	State.start_gekozen()
	waar(State.bewaar(), "bewaar()")
	State.s = State.standaard()
	gelijk(int(State.s["sprong"]), 0, "een nieuw hotel begint zonder sprong")
	waar(State.lees(), "lees()")
	gelijk(int(State.s["sprong"]), 5, "de sprong komt terug")
	gelijk(typeof(State.s["sprong"]), TYPE_INT, "als geheel getal")
	gelijk(State.band(), 5, "band 5 na herladen")

func test_ontleed_kent_het_veld() -> void:
	State.nieuw_spel()
	var s: Dictionary = State.s.duplicate(true)
	s.erase("sprong")
	var oud := State.ontleed(JSON.stringify({"v": State.VERSIE, "s": s}))
	waar(not oud.is_empty(), "een oude opslag zonder sprong laadt")
	gelijk(int(oud.get("sprong", -1)), 0, "en krijgt sprong 0")
	s["sprong"] = 5.0
	var vijf := State.ontleed(JSON.stringify({"v": State.VERSIE, "s": s}))
	gelijk(vijf.get("sprong"), 5, "sprong 5 (JSON-getal) wordt een int")
	s["sprong"] = "ja"
	gelijk(State.ontleed(JSON.stringify({"v": State.VERSIE, "s": s})), {},
		"sprong als woord: geen hotel")
	waar(State.INT_VELDEN.has("sprong"), "sprong staat in INT_VELDEN")
