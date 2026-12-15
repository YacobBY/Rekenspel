extends Proef
## De sfeer van een kamer (`wereld/sfeer.gd`, owner 2026-12-15: "extra animaties
## en geluid om het allemaal levendig te laten voelen"): steam, smoke, bubbles,
## a glint on the pool, butterflies, notes, fireflies and a falling star.  Pure
## decoration: its own list, its own generator, nothing in reduced motion.

func _sf() -> WereldSfeer:
	var sf := WereldSfeer.new()
	sf.aan = true
	return sf

func _soorten(sf: WereldSfeer) -> Dictionary:
	var uit := {}
	for q in sf.deeltjes:
		uit[str(q["soort"])] = int(uit.get(str(q["soort"]), 0)) + 1
	return uit

func _draai(sf: WereldSfeer, kamer: String, n: int, rust := false) -> void:
	for i in n:
		sf.tik(kamer, rust)

func test_elke_kamer_krijgt_zijn_eigen_leven() -> void:
	var verwacht := {"keuken": "stoom", "bakkerij": "rook", "wasserij": "bubbel",
		"zwembad": "glans", "tuin": "vlinder", "kas": "vlinder", "dakterras": "vuurvlieg",
		"muziekkamer": "noot"}
	for kamer in verwacht:
		var sf := _sf()
		_draai(sf, kamer, 120)
		var s := _soorten(sf)
		waar(s.has(verwacht[kamer]), "%s: %s (%s)" % [kamer, verwacht[kamer], str(s)])
		waar(sf.deeltjes.size() <= WereldSfeer.MAX, "%s: nooit meer dan %d" % [kamer, WereldSfeer.MAX])

func test_een_vallende_ster_op_het_dak() -> void:
	var sf := _sf()
	var gezien := false
	for i in 400:
		sf.tik("dakterras", false)
		if _soorten(sf).has("ster"):
			gezien = true
			break
	waar(gezien, "binnen 400 tikken valt er een ster")

func test_een_lege_gang_blijft_stil() -> void:
	var sf := _sf()
	_draai(sf, "gang", 200)
	gelijk(sf.deeltjes.size(), 0, "de gang heeft niets om te leven")

func test_rustmodus_en_uit() -> void:
	var sf := _sf()
	_draai(sf, "keuken", 60)
	waar(not sf.deeltjes.is_empty(), "eerst stoom")
	sf.tik("keuken", true)
	gelijk(sf.deeltjes.size(), 0, "rustmodus: alles weg")
	_draai(sf, "keuken", 60)
	sf.aan = false
	sf.tik("keuken", false)
	gelijk(sf.deeltjes.size(), 0, "uit: alles weg")

func test_een_andere_kamer_begint_leeg() -> void:
	var sf := _sf()
	_draai(sf, "tuin", 50)
	waar(_soorten(sf).has("vlinder"), "vlinders in de tuin")
	sf.tik("keuken", false)
	waar(not _soorten(sf).has("vlinder"), "geen vlinder van de tuin in de keuken")

func test_hetzelfde_elke_keer() -> void:
	var a := _sf()
	var b := _sf()
	_draai(a, "zwembad", 80)
	_draai(b, "zwembad", 80)
	gelijk(str(a.deeltjes), str(b.deeltjes), "dezelfde kamer, dezelfde sfeer: een eigen generator")

func test_de_wereld_houdt_haar_eigen_deeltjes() -> void:
	# the runner switched the world's sfeer off; switch it on here and tick
	var voor := World.deeltjes().size()
	World.sfeer.aan = true
	World.naar("keuken")
	for i in 60:
		World._tik()
	waar(not World.sfeer.deeltjes.is_empty() or World.rust(), "de keuken leeft")
	gelijk(World.deeltjes().size(), voor, "de deeltjes van de spellen tellen geen stoom mee")
	World.sfeer_voor_test()
	gelijk(World.sfeer.deeltjes.size(), 0, "en de runner zet hem weer uit")

func test_een_goed_antwoord_geeft_een_sprongetje() -> void:
	State.nieuw_spel()
	World.naar("receptie")
	World.zet("kl1", World.kamer_nu(), 20.0, 20.0, {"kind": "hond", "naam": "Boef"})
	var d = World.dier("kl1")
	waar(d != null, "de gast staat er")
	if d == null:
		return
	World.juich("kl1")
	gelijk(int(d.hup), 0, "uit (runner): geen sprong")
	World.sfeer.aan = true
	var staat := str(d.staat)
	World.juich("kl1")
	if World.rust():
		gelijk(int(d.hup), 0, "rustmodus: geen sprong")
	else:
		gelijk(int(d.hup), World.HUP_TIKKEN, "een sprongetje")
		gelijk(str(d.staat), staat, "zijn opdracht blijft: alleen getekend")
		waar(World.hup_hoogte(d) >= 0.0, "omhoog, niet omlaag")
		var fonkels := 0
		for q in World.sfeer.deeltjes:
			if q["soort"] == "fonkel":
				fonkels += 1
		waar(fonkels > 0, "en goud fonkelt om hem heen")
		for i in World.HUP_TIKKEN + 1:
			World._tik()
		gelijk(int(d.hup), 0, "na een halve seconde staat hij weer")
	World.sfeer_voor_test()
	World.weg("kl1")
