extends BordProef
## Aftellen maar! (`games/aftellen`): the exam of every tall game (`tests/bordproef.gd`) and
## what only this game has to prove.

func spel() -> String:
	return "aftellen"

func beurt(n: int, band: int, dag: int, nr: int) -> Dictionary:
	return AftellenBeurt.maak(n, band, dag, nr)

func test_de_beurten() -> void:
	keur_beurten()

func test_het_antwoord_heeft_geen_vaste_plek() -> void:
	keur_plek_antwoord()

func test_een_hele_beurt() -> void:
	await keur_beurt()

func test_een_gemiste_vraag_komt_onveranderd_terug() -> void:
	await keur_terug()

func test_op_elk_scherm() -> void:
	await keur_schermen()

func test_zonder_gasten() -> void:
	await keur_zonder_gasten()

# ------------------------------------------------------------- het rekenwerk

func test_het_voorbeeld_van_het_ontwerp() -> void:
	gelijk(str(AftellenBeurt.rij(5, 4, 6, 0)["rij"]), str([94, 87, 80, 73, 66, 59]), "5 gasten, dag 6")

## One rule, seen in the three numbers that are given, makes the three that are asked; the
## asked part crosses a ten (groep 4) or a hundred (groep 5): never a row that only peels
## off units.
func test_elke_rij_telt_af_met_een_regel() -> void:
	var soorten := {4: {}, 5: {}}
	elke_beurt(func(b: Dictionary, n: int, band: int, dag: int, nr: int) -> void:
		var wat := "groep %d, %d gasten, dag %d, beurt %d" % [band, n, dag, nr]
		var r: Array = b["rij"]
		gelijk(r.size(), 6, "%s: zes treden" % wat)
		waar(int(r[0]) <= (100 if band == 4 else 1000) and int(r[5]) > 0, "%s: %s past bij de groep" % [wat, str(r)])
		var over := false
		for i in range(1, 6):
			waar(int(r[i]) < int(r[i - 1]), "%s: hij telt AF" % wat)
			if str(b["soort"]) == "half":
				gelijk(int(r[i]) * 2, int(r[i - 1]), "%s: telkens de helft" % wat)
			else:
				gelijk(int(r[i - 1]) - int(r[i]), int(b["d"]), "%s: telkens dezelfde sprong" % wat)
			var maat := 10 if band == 4 else 100
			if i >= 3 and int(r[i]) / maat < int(r[i - 1]) / maat:
				over = true
		waar(over, "%s: het gevraagde stuk %s gaat over een %s" % [wat, str(r), "tiental" if band == 4 else "honderdtal"])
		for i in 3:
			var v: Dictionary = b["vragen"][i]
			gelijk(int(v["goed"]), int(r[3 + i]), "%s: vraag %d is trede %d" % [wat, i, 3 + i])
			gelijk(str(v["som"]), "%d · %d · %d · __" % [r[i], r[i + 1], r[i + 2]], "%s: de som is de rij" % wat)
			waar((v["liever"] as Array).size() >= 3, "%s: echte vergissingen genoeg" % wat)
		(soorten[band] as Dictionary)["%s%d" % [b["soort"], int(b["d"])]] = true)
	gelijk((soorten[4] as Dictionary).size(), 7, "groep 4: alle sprongen 3 tot en met 9")
	gelijk((soorten[5] as Dictionary).size(), 9, "groep 5: acht sprongen en halveren")

func test_de_vergissingen() -> void:
	gelijk(AftellenBeurt.kleinste_van_grootste(86, 7), 81, "86 − 7 = 81: het kleine cijfer van het grote")
	gelijk(AftellenBeurt.kleinste_van_grootste(910, 30), 920, "910 − 30 = 920")

## More guests is another jump: N is in the numbers.
func test_de_gasten_zitten_in_de_sprong() -> void:
	var d := {}
	for n in range(1, 8):
		d[AftellenBeurt.rij(n, 4, 3, 0)["d"]] = true
	gelijk(d.size(), 7, "zeven groepen gasten, zeven sprongen")

## Every jump comes round, however many turns a day he plays (2026-12-31: once a day it was
## two of the eight jumps of groep 5, twice a day two of the seven of groep 4).
func test_elke_sprong_komt_langs() -> void:
	for n in range(1, 9):
		for per_dag in [1, 2, 3]:
			var vier := {}
			var vijf := {}
			for nr in 24:
				var dag: int = 1 + nr / per_dag
				if nr < 7:
					vier[int(AftellenBeurt.rij(n, 4, dag, nr)["d"])] = true
				vijf[int(AftellenBeurt.rij(n, 5, dag, nr)["d"])] = true
			gelijk(vier.size(), 7, "groep 4, %d gasten, %d per dag: zeven beurten, zeven sprongen" % [n, per_dag])
			gelijk(vijf.size(), 9, "groep 5, %d gasten, %d per dag: acht sprongen en halveren (%s)" % [n, per_dag, str(vijf.keys())])

## A guest who strolls stands where the child sees him: not behind the desk (2026-12-31:
## after his flight every animal went and stood there, only his ears over the screens).
func test_niemand_kuiert_achter_de_lessenaar() -> void:
	var k = Rooms.get_kamer("raketbasis")
	waar(k.plekken.size() >= 8, "plekken genoeg om te kuieren (%d)" % k.plekken.size())
	for p in k.plekken:
		waar(not (p[0] > 72 and p[1] < 46), "(%d, %d) ligt niet achter de lessenaar" % [p[0], p[1]])

# ------------------------------------------------------------- het plaatje

## What the picture knows never holds the number that is asked.
func test_het_bord_verklapt_niets() -> void:
	for geval in [[5, 4], [8, 5]]:
		op()
		wereld(geval[0], geval[1])
		Games.start(spel())
		var g := draait()
		for i in 3:
			waar(await tot_vraag(i), "vraag %d komt" % i)
			await beelden(2)
			gelijk((g.bord().p["rij"] as Array).size(), 3 + i, "er staan %d getallen op de toren" % (3 + i))
			waar(not JSON.stringify(g.bord().p).contains(str(int(g.vraag()["goed"]))) \
				or str(g.bord().p["rij"]).contains(str(int(g.vraag()["goed"]))), "het antwoord staat nergens")
			waar(not g.bord().p.has("beurt"), "de beurt zelf gaat niet mee")
			await antwoord_goed(g, g.vraag())
			gelijk((g.bord().p["rij"] as Array).size(), 4 + i, "goed: het getal gaat aan")
		af()

## A miss leaves the panel dark; the picture only shows that nothing came.
func test_na_een_misser_blijft_het_paneel_donker() -> void:
	op()
	wereld(5, 4)
	Games.start(spel())
	var g := draait()
	waar(await tot_vraag(0), "de vraag komt")
	await beelden(3)
	await antwoord_mis(g, g.vraag())
	var b := g.bord() as AftellenBord
	gelijk(b.film, "mis", "de slang zakt")
	gelijk((b.p["rij"] as Array).size(), 3, "er komt geen getal bij")
	gelijk(b._vol(0), 0.0, "en er zit niets in de tank")
	await wacht(AftellenBord.MIS_S + 0.2)
	gelijk(b.film, "", "daarna is alles weer als eerst")
	af()

## Too much guessing: the animal in the window sleeps, and is awake again with the question.
func test_het_dutje_zie_je_in_het_raam() -> void:
	op()
	wereld(5, 4)
	Games.start(spel())
	var g := draait()
	waar(await tot_vraag(0), "de vraag komt")
	await beelden(3)
	var b := g.bord() as AftellenBord
	waar(not b._slaapt(), "wakker")
	var nu := [1000.0]
	Ui.dutje.aan = true
	Ui.dutje.klok = func() -> float: return nu[0]
	for k in 4:
		if not Ui.dutje.slaapt():
			await antwoord_mis(g, g.vraag())
			await wacht(Ui.MIS_PAUZE + 0.2)
	waar(Ui.dutje.slaapt(), "te vaak gegokt: een dutje")
	await wacht(AftellenBord.MIS_S)
	waar(b._slaapt(), "hij slaapt in het raam")
	gelijk(b._pose(), "knipper", "met zijn ogen dicht")
	nu[0] = float(nu[0]) + 60.0
	await wacht(0.3)
	waar(not b._slaapt(), "en is weer wakker")
	af()

func _druk(g: BordSpel) -> bool:
	return g.bord().proef_tik("knop")

## The big red button: a toot at most once a turn, counted as play; and at the end the REAL
## one.  With both, maths still has the upper hand (R1).
func test_de_grote_rode_knop() -> void:
	op()
	wereld(5, 4)
	Reken.voor_test()
	Games.start(spel())
	var g := draait()
	waar(await tot_vraag(0), "de vraag komt")
	await beelden(3)
	var voor := gezien(g)
	waar(_druk(g), "de knop is er")
	await beelden(2)
	gelijk((g.bord() as AftellenBord).film, "toet", "lampjes en een pufje")
	gelijk(int(stand()["stap"]), 0, "het rondt niets af")
	waar(gezien(g).begins_with(voor.get_slice(" | ", 0)), "de vraag blijft")
	waar(not _druk(g), "een keer per beurt")
	for i in 3:
		await tot_vraag(i)
		await beelden(2)
		await antwoord_goed(g, g.vraag())
	# the third tank is full: the button is the real one
	var t0 := Time.get_ticks_msec()
	while (g.bord() as AftellenBord).film != "klaar" and Time.get_ticks_msec() - t0 < 5000:
		await beelden(1)
	gelijk((g.bord() as AftellenBord).film, "klaar", "de raket staat klaar")
	await beelden(4)
	waar(g.bord().size.y > 600.0, "de lancering heeft het hele scherm (%s)" % str(g.bord().size))
	waar(_druk(g), "druk maar")
	await wacht(0.25)
	gelijk((g.bord() as AftellenBord).film, "tel", "drie, twee, een")
	waar(await tot_vraag(-1), "de beurt is af")
	var r := Reken.beurt()
	gelijk(int(r["spel"]), 2, "twee keer gespeeld")
	waar(int(r["reken"]) >= int(r["spel"]) + 1, "R1 (%s)" % str(r))
	af()

## R1 with the real Rekenwacht, at its worst: the free toot AND the real start pressed, no
## miss.  Per band a small and a large hotel.
func test_rekenaandeel() -> void:
	for geval in [[1, 4], [8, 4], [2, 5], [8, 5]]:
		op()
		wereld(geval[0], geval[1])
		Reken.voor_test()
		waar(Games.start(spel()), "het spel start")
		var g := draait()
		for i in 3:
			waar(await tot_vraag(i), "vraag %d komt" % i)
			await beelden(2)
			if i == 0:
				waar(_druk(g), "de toeter")
			await antwoord_goed(g, g.vraag())
		var t0 := Time.get_ticks_msec()
		while (g.bord() as AftellenBord).film != "klaar" and Time.get_ticks_msec() - t0 < 5000:
			await beelden(1)
		waar(_druk(g), "de echte start")
		var beurt_ := Reken.beurt()
		var r := int(beurt_["reken"])
		var s := int(beurt_["spel"])
		var wat := "groep %d, %d gasten: %s" % [geval[1], geval[0], str(beurt_)]
		gelijk(int(beurt_["goed"]), 3, "drie goede antwoorden, %s" % wat)
		gelijk(s, 2, "meer valt er niet te spelen, %s" % wat)
		waar(r >= s + 1, "R1, %s" % wat)
		af()

## With the budget for free play used up the rocket still goes, by itself.
func test_zonder_vrij_budget_gaat_hij_ook() -> void:
	op()
	wereld(3, 4)
	Reken.voor_test()
	Games.start(spel())
	var g := draait()
	waar(await tot_vraag(0), "de vraag komt")
	for _i in 14:
		Reken.tik("spel", "test")
	await beelden(2)
	_druk(g)
	await beelden(1)
	gelijk((g.bord() as AftellenBord).film, "", "eerst rekenen")
	for i in 3:
		await tot_vraag(i)
		await beelden(2)
		await antwoord_goed(g, g.vraag())
	waar(await tot_vraag(-1), "de beurt is af")
	af()

## The world sinks away without a jump, and it is out in space at the end.
func test_de_vlucht_heeft_geen_schokken() -> void:
	var vorig := 0.0
	var stap_ := 0.0
	for j in range(1, 401):
		var d := AftellenBord.gezakt(float(j) * 0.01)
		waar(d >= vorig, "hij gaat alleen omhoog")
		waar(absf((d - vorig) - stap_) < 0.35, "zonder schok op %.2f s" % (float(j) * 0.01))
		stap_ = d - vorig
		vorig = d
	waar(vorig > 1500.0, "ver weg (%d)" % int(vorig))

## Every film draws at every size, from the lowest lying picture to the whole phone.
func test_elke_film_tekent_op_elk_formaat() -> void:
	op()
	wereld(8, 5)
	for maat in [Vector2(352, 310), Vector2(360, 640), Vector2(700, 170), Vector2(1000, 480)]:
		var b := AftellenBord.new()
		_lg.add_child(b)
		b.size = maat
		for film in ["", "vul", "mis", "toet", "klaar", "tel", "vlucht", "ruimte"]:
			b.zet({"rij": [992, 496, 248, 124, 62, 31], "stap": 2, "fase": "vraag" if film in ["", "mis", "toet"] else "feest",
				"gast": State.s["gasten"][0]["id"], "band": 5, "anderen": [State.s["gasten"][1]["id"]], "knop": true})
			for tijd in [0.0, 0.9, 3.0]:
				b.proef_film(film, tijd)
				await beelden(1)
		var k: Rect2 = b.doelen()[0]["vak"]
		waar(b.vak().encloses(k) and k.size.x >= 44.0 and k.size.y >= 28.0, "%s: de knop is te raken (%s)" % [str(maat), str(k)])
		var m := b._maten(b.vak())
		for i in 6:
			var r := b._paneel_vak(m, i)
			waar(b.vak().encloses(r) and r.size.y >= 26.0, "%s: trede %d ligt in het plaatje (%s)" % [str(maat), i, str(r)])
			waar(r.end.y <= k.position.y + 4.0, "%s: ... en boven de knop" % str(maat))
		b.queue_free()
	af()

## Three, two, one is the loudest thing of the whole game: it lies whole in the picture and
## not over the window with the animal, on every shape the launch gets.
func test_het_aftellen_staat_heel_in_beeld() -> void:
	op()
	wereld(3, 4)
	for maat in [Vector2(360, 538), Vector2(360, 658), Vector2(480, 516), Vector2(480, 640), Vector2(1000, 640),
			Vector2(700, 335), Vector2(720, 300)]:
		var b := AftellenBord.new()
		_lg.add_child(b)
		b.size = maat
		b.zet({"rij": [94, 87, 80, 73, 66, 59], "stap": 2, "fase": "feest", "gast": State.s["gasten"][0]["id"]})
		var m := b._maten(b.vak())
		var q := b.tel_plek(b.vak(), m)
		var vak := Rect2(Vector2(q.x, q.y) - Vector2(q.z * 0.32, q.z * 0.36), Vector2(q.z * 0.64, q.z * 0.72))
		waar(b.vak().encloses(vak), "%s: het cijfer staat heel in beeld (%s)" % [str(maat), str(vak)])
		var s := b._start_maat(b.vak(), m, 1.0)
		var raam: Vector2 = b._start_plek(b.vak(), m, 1.0) + Vector2(0, -67) * s
		waar(not vak.has_point(raam) and vak.get_center().distance_to(raam) > 16.0 * s, "%s: ... en niet over het raam" % str(maat))
		b.queue_free()
	af()
