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

func test_de_kamer_zegt_soms_iets() -> void:
	var sf := _sf()
	var gehoord := {}
	for i in 1200:
		sf.tik("tuin", false)
		for g in sf.geluiden:
			gehoord[g] = int(gehoord.get(g, 0)) + 1
	waar(gehoord.has("vogel"), "een vogeltje in de tuin (%s)" % str(gehoord))
	waar(int(gehoord.get("vogel", 0)) <= 6, "maar niet steeds: hooguit om de 16 s (%s)" % str(gehoord))
	waar(gehoord.has("dier"), "en een gast zegt eens iets")
	var dak := _sf()
	var ster := false
	var vogel := false
	for i in 600:
		dak.tik("dakterras", false)
		ster = ster or dak.geluiden.has("sterval")
		vogel = vogel or dak.geluiden.has("vogel")
	waar(ster, "de vallende ster klinkt")
	waar(not vogel, "'s nachts zingt er geen vogel")
	var gang := _sf()
	for i in 1200:
		gang.tik("gang", false)
		waar(not gang.geluiden.has("vogel"), "binnen geen vogel")

func test_wolken_buiten_en_stof_binnen() -> void:
	var tuin := _sf()
	_draai(tuin, "tuin", 600)
	waar(_soorten(tuin).has("wolk"), "een wolkschaduw over de tuin (%s)" % str(_soorten(tuin)))
	var dak := _sf()
	_draai(dak, "dakterras", 600)
	waar(not _soorten(dak).has("wolk"), "'s nachts geen wolkschaduw")
	var keuken := _sf()
	_draai(keuken, "keuken", 200)
	waar(_soorten(keuken).has("stof"), "stof in het licht van het keukenraam (%s)" % str(_soorten(keuken)))

func test_confetti_bij_een_ster() -> void:
	var sf := _sf()
	sf.tik("gang", false)
	sf.confetti(40.0, 40.0)
	waar(int(_soorten(sf).get("confetti", 0)) >= 20, "confetti (%s)" % str(_soorten(sf)))
	_draai(sf, "gang", 100)
	gelijk(int(_soorten(sf).get("confetti", 0)), 0, "en na een paar seconden is het weer opgeruimd")
	# the world: off under the runner, so a star gives no confetti there
	World.naar("gang")
	var voor := World.sfeer.deeltjes.size()
	Econ.sterren(1)
	gelijk(World.sfeer.deeltjes.size(), voor, "onder de testrunner geen confetti")

func test_stofjes_alleen_buiten() -> void:
	var tuin := _sf()
	tuin.tik("tuin", false)
	waar(tuin.buiten(), "de tuin is buiten")
	tuin.stofje(30.0, 30.0)
	waar(_soorten(tuin).has("stofje"), "een stofje achter de poten")
	var gang := _sf()
	gang.tik("gang", false)
	waar(not gang.buiten(), "de gang niet")
	var dak := _sf()
	dak.tik("dakterras", false)
	waar(not dak.buiten(), "'s nachts op het dak ook niet")

func test_de_avond_valt() -> void:
	var sf := _sf()
	for i in 60:
		sf.tik("tuin", false, true)
	waar(sf.avond_alfa > 0.99, "na drie seconden is het schemer (%.2f)" % sf.avond_alfa)
	var s := _soorten(sf)
	waar(s.has("vuurvlieg"), "vuurvliegjes tussen de bloemen (%s)" % str(s))
	waar(not s.has("vlinder"), "geen vlinders meer")
	var gehoord := false
	for i in 900:
		sf.tik("tuin", false, true)
		gehoord = gehoord or sf.geluiden.has("vogel")
	waar(not gehoord, "'s avonds zingen er geen vogels")
	for i in 60:
		sf.tik("tuin", false, false)
	waar(sf.avond_alfa < 0.01, "en de ochtend haalt de schemer weg")

func test_hartjes_bij_een_vervulde_wens() -> void:
	var sf := _sf()
	sf.tik("gang", false)
	sf.hartjes(30.0, 30.0, 16.0)
	gelijk(int(_soorten(sf).get("hart", 0)), 4, "vier hartjes")
	_draai(sf, "gang", 70)
	gelijk(int(_soorten(sf).get("hart", 0)), 0, "en ze vervliegen")

func test_een_regendag() -> void:
	var natte: Array = []
	for dag in range(1, 31):
		if WereldSfeer.regen_dag(dag):
			natte.append(dag)
	waar(not natte.has(1) and not natte.has(2), "de eerste twee dagen regent het nooit (%s)" % str(natte))
	waar(natte.size() >= 4 and natte.size() <= 8, "ongeveer een dag op de vijf (%s)" % str(natte))
	var dag: int = natte[0]
	var sf := _sf()
	for i in 60:
		sf.tik("tuin", false, false, dag)
	waar(sf.regent(), "het regent in de tuin")
	waar(sf.regen_alfa > 0.99, "een grijze lucht")
	var s := _soorten(sf)
	waar(s.has("regen"), "druppels (%s)" % str(s))
	waar(not s.has("vlinder"), "de vlinders schuilen")
	waar(not sf.buiten(), "en geen stofjes van natte poten")
	var vogel := false
	for i in 900:
		sf.tik("tuin", false, false, dag)
		vogel = vogel or sf.geluiden.has("vogel")
	waar(not vogel, "geen vogels in de regen")
	waar(sf.deeltjes.size() <= WereldSfeer.MAX, "nooit meer dan MAX")
	sf.tik("keuken", false, false, dag)
	waar(not sf.regent(), "binnen regent het niet")
	sf.tik("dakterras", false, false, dag)
	waar(not sf.regent(), "en op het nachtdak ook niet")

func test_de_regen_klinkt_zacht() -> void:
	var buf := Snd.sfeer_monster("regen")
	var top := 0.0
	for v in buf:
		top = maxf(top, absf(v))
	waar(top > 0.001, "de regen klinkt")
	waar(top <= Snd.MEESTER * Snd.SFEER_TOP + 0.001, "en blijft onder een derde van de meester (%.4f)" % top)
	waar(not Snd.regen, "de runner zet de regen uit")
	gelijk(Snd.sfeer_naam("tuin"), "wind", "zonder regen waait de tuin")
	Snd.regen = true
	gelijk(Snd.sfeer_naam("tuin"), "regen", "met regen regent de tuin")
	gelijk(Snd.sfeer_naam("receptie"), "tiktak", "binnen tikt de klok gewoon")
	Snd.regen = false

func test_in_de_winter_sneeuwt_het() -> void:
	var dag := 6
	waar(WereldSfeer.regen_dag(dag), "dag 6 is nat")
	var sf := _sf()
	for i in 80:
		sf.tik("tuin", false, false, dag, true)
	waar(sf.sneeuwt() and not sf.regent(), "sneeuw, geen regen")
	var s := _soorten(sf)
	waar(s.has("sneeuw") and not s.has("regen"), "vlokken (%s)" % str(s))
	waar(sf.regen_alfa > 0.99, "een bleke lucht")
	sf.tik("tuin", false, false, dag + 1, true)
	waar(not sf.sneeuwt(), "een droge winterdag: geen sneeuw")

func test_een_vogel_vliegt_over_en_bijen_in_de_kas() -> void:
	var sf := _sf()
	var vogel := false
	for i in 600:
		sf.tik("tuin", false)
		vogel = vogel or _soorten(sf).has("vogel")
	waar(vogel, "een vogel vliegt over de tuin")
	var kas := _sf()
	var bij := false
	for i in 300:
		kas.tik("kas", false)
		bij = bij or _soorten(kas).has("bij")
	waar(bij, "een bij in de kas")

func test_een_gast_zegt_iets_en_zoekt_een_vriend() -> void:
	State.nieuw_spel()
	World.naar("gang")
	World.zet("kl2", "gang", 20.0, 20.0, {"kind": "hond", "naam": "Boef"})
	World.zet("kl3", "gang", 50.0, 30.0, {"kind": "poes", "naam": "Muis"})
	World.sfeer.aan = true
	if not World.rust():
		for i in 8:
			World.sfeer.tik("gang", false)
			World.sfeer.geluiden.clear()
			World.sfeer.geluiden.append("dier")
			World._sfeer_geluid()
			for k in 40:
				World._tik()
		for id in ["kl2", "kl3"]:
			var d = World.dier(id)
			waar(d != null and d.kamer == "gang", "%s blijft in de gang" % id)
	World.sfeer_voor_test()
	World.weg("kl2")
	World.weg("kl3")

## The turn of the day (`ui/dagwissel.gd`): a sun with "☀️ Dag 4", a moon with
## "🌙 Avond".  Decoration: it catches no finger, replaces itself, frees itself,
## and is not there at all while the room is not `levendig`.
func test_de_dagwissel_is_alleen_versiering() -> void:
	var boom := Engine.get_main_loop() as SceneTree
	var laag := Control.new()
	laag.size = Vector2(1000, 648)
	boom.root.add_child(laag)
	Ui.registreer_lagen(laag, laag, laag)
	var telt := func() -> Array:
		var uit: Array = []
		for kind in laag.get_children():
			if kind is UiDagwissel and not kind.is_queued_for_deletion():
				uit.append(kind)
		return uit
	Ui.dagwissel("dag", "☀️ Dag 4")
	gelijk(telt.call().size(), 0, "onder de testloper (niet levendig) komt er niets")
	World.sfeer.aan = true
	if not World.rust():
		Ui.dagwissel("dag", "☀️ Dag 4")
		var een: Array = telt.call()
		gelijk(een.size(), 1, "levendig: de zon komt op")
		var d := een[0] as UiDagwissel
		gelijk(d.mouse_filter, Control.MOUSE_FILTER_IGNORE, "zij vangt geen vinger")
		gelijk(d.tekst, "☀️ Dag 4", "met de dag erop")
		for zin in ["☀️ Dag 4", "🌙 Avond"]:
			gelijk(Ui.mist_tekens(zin).size(), 0, "elk teken van '%s' staat in de fonts" % zin)
		Ui.dagwissel("avond", "🌙 Avond")
		var twee: Array = telt.call()
		gelijk(twee.size(), 1, "een tweede vervangt de eerste")
		gelijk((twee[0] as UiDagwissel).soort, "avond", "de maan nu")
		(twee[0] as UiDagwissel)._process(UiDagwissel.DUUR + 0.1)
		gelijk(telt.call().size(), 0, "na haar tijd ruimt zij zichzelf op")
	World.sfeer_voor_test()
	Ui.registreer_lagen(null, null, null)
	laag.queue_free()
