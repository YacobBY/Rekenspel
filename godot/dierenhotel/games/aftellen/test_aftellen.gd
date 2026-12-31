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
	gelijk(str((AftellenBeurt.rij(5, 4, 6, 0)["rij"] as Array).slice(0, 5)), str([94, 87, 80, 73, 66]), "5 gasten, dag 6")

## One rule, seen in the three numbers that are given, makes the two that come next and the
## one that is hidden further down; that one lies across a ten (groep 4) or a hundred
## (groep 5) from the number before it, which the child did not write himself.
func test_elke_rij_telt_af_met_een_regel() -> void:
	var soorten := {4: {}, 5: {}}
	var over := {}
	elke_beurt(func(b: Dictionary, n: int, band: int, dag: int, nr: int) -> void:
		var wat := "groep %d, %d gasten, dag %d, beurt %d" % [band, n, dag, nr]
		var r: Array = b["rij"]
		var half: bool = str(b["soort"]) == "half"
		gelijk(r.size(), 7 if half else 8, "%s: %s" % [wat, str(r)])
		waar(int(r[0]) <= (100 if band == 4 else 1000) and int(r[-1]) > 0, "%s: %s past bij de groep" % [wat, str(r)])
		for i in range(1, r.size()):
			waar(int(r[i]) < int(r[i - 1]), "%s: hij telt AF" % wat)
			if half:
				gelijk(int(r[i]) * 2, int(r[i - 1]), "%s: telkens de helft" % wat)
			elif i == int(b["gat"]):
				gelijk(int(r[i - 1]) - int(r[i]), int(b["d"]) * (int(b["over"]) + 1), "%s: over het gat dezelfde regel" % wat)
				waar(int(b["over"]) >= 1, "%s: er is echt iets overgeslagen" % wat)
			else:
				gelijk(int(r[i - 1]) - int(r[i]), int(b["d"]), "%s: telkens dezelfde sprong" % wat)
		gelijk(int(b["gat"]), -1 if half else 5, "%s: waar de rij overslaat" % wat)
		if not half:
			var maat := 10 if band == 4 else 100
			waar(int(r[6]) / maat < int(r[5]) / maat, "%s: %d naar %d gaat over een %s" % [wat, r[5], r[6], "tiental" if band == 4 else "honderdtal"])
			over[int(b["over"])] = true
		var asked := AftellenBeurt.gevraagd(b)
		gelijk((b["vragen"] as Array).size(), 3, "%s: drie tanks" % wat)
		for i in 3:
			var v: Dictionary = b["vragen"][i]
			var j: int = asked[i]
			gelijk(int(v["goed"]), int(r[j]), "%s: vraag %d is getal %d" % [wat, i, j])
			gelijk(str(v["som"]), "%d · __ · %d" % [r[j - 1], r[j + 1]] if i == 2 else "%d · %d · %d · __" % [r[j - 3], r[j - 2], r[j - 1]], "%s: de som is de rij" % wat)
			waar((v["liever"] as Array).size() >= 3, "%s: echte vergissingen genoeg (%s)" % [wat, str(v["liever"])])
			waar(i < 2 or not (v["liever"] as Array).has(int(r[j + 1])), "%s: wat ernaast staat is geen antwoord" % wat)
		(soorten[band] as Dictionary)["%s%d" % [b["soort"], int(b["d"])]] = true)
	gelijk(str((soorten[4] as Dictionary).keys().size()), "5", "groep 4: de sprongen 4, 6, 7, 8 en 9")
	waar(not soorten[4].has("min3") and not soorten[4].has("min5"), "groep 4: geen sprong van 3 of 5 meer")
	gelijk((soorten[5] as Dictionary).size(), 9, "groep 5: acht sprongen en halveren")
	waar(over.size() >= 4, "het gat is niet altijd even groot (%s)" % str(over.keys()))

func test_de_vergissingen() -> void:
	gelijk(AftellenBeurt.kleinste_van_grootste(86, 7), 81, "86 − 7 = 81: het kleine cijfer van het grote")
	gelijk(AftellenBeurt.kleinste_van_grootste(910, 30), 920, "910 − 30 = 920")

## More guests is another jump: N is in the numbers.
func test_de_gasten_zitten_in_de_sprong() -> void:
	var d := {}
	for n in range(1, 6):
		d[AftellenBeurt.rij(n, 4, 3, 0)["d"]] = true
	gelijk(d.size(), 5, "vijf groepen gasten, vijf sprongen")

## Every jump comes round, however many turns a day he plays (2026-12-31: once a day it was
## two of the eight jumps of groep 5, twice a day never a halving row).
func test_elke_sprong_komt_langs() -> void:
	for n in range(1, 9):
		for per_dag in [1, 2, 3]:
			var vier := {}
			var vijf := {}
			for nr in 24:
				var dag: int = 1 + nr / per_dag
				if nr < 5:
					vier[int(AftellenBeurt.rij(n, 4, dag, nr)["d"])] = true
				vijf[int(AftellenBeurt.rij(n, 5, dag, nr)["d"])] = true
			gelijk(vier.size(), 5, "groep 4, %d gasten, %d per dag: vijf beurten, vijf sprongen" % [n, per_dag])
			gelijk(vijf.size(), 9, "groep 5, %d gasten, %d per dag: acht sprongen en halveren (%s)" % [n, per_dag, str(vijf.keys())])

## A guest who strolls stands where the child sees him: not behind the desk (2026-12-31:
## after his flight every animal went and stood there, only his ears over the screens).
func test_niemand_kuiert_achter_de_lessenaar() -> void:
	var k = Rooms.get_kamer("raketbasis")
	waar(k.plekken.size() >= 8, "plekken genoeg om te kuieren (%d)" % k.plekken.size())
	for p in k.plekken:
		waar(not (p[0] > 72 and p[1] < 46), "(%d, %d) ligt niet achter de lessenaar" % [p[0], p[1]])

# ------------------------------------------------------------- het plaatje

## What the picture knows never holds the number that is asked, nor the ones further down
## before the tower has rolled there: with 45 in sight the two before it are no question.
func test_het_bord_verklapt_niets() -> void:
	for geval in [[5, 4], [8, 5], [3, 5]]:
		op()
		wereld(geval[0], geval[1])
		Games.start(spel())
		var g := draait()
		var half: bool = str(g.B["soort"]) == "half"
		var rij: Array = g.B["rij"]
		for i in 3:
			waar(await tot_vraag(i), "vraag %d komt" % i)
			await beelden(2)
			var p: Dictionary = g.bord().p
			var treden: Array = p["treden"]
			var plek: int = p["tanks"][i]
			gelijk(int(treden[plek]), AftellenBord.DONKER, "vraag %d: die trede is donker" % i)
			waar(not treden.has(int(g.vraag()["goed"])), "het antwoord staat nergens")
			waar(plek >= int(p["van"]) and plek < int(p["van"]) + AftellenBord.RUITEN, "de gevraagde trede is in beeld")
			gelijk(treden.count(AftellenBord.SPRONG), 0 if half else 1, "het gat")
			if i < 2:
				waar(not treden.has(int(rij[-1])), "wat verder naar onder staat is nog niet te zien")
			else:
				gelijk([int(treden[plek - 1]), int(treden[plek + 1])], [int(rij[-3]), int(rij[-1])], "de buren van het gat staan er")
				waar(plek + 1 < int(p["van"]) + AftellenBord.RUITEN, "allebei in beeld")
			waar(not p.has("beurt"), "de beurt zelf gaat niet mee")
			await antwoord_goed(g, g.vraag())
			gelijk(int((g.bord().p["treden"] as Array)[plek]), int(rij[AftellenBeurt.gevraagd(g.B)[i]]), "goed: het getal gaat aan")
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
	gelijk((b.p["treden"] as Array).count(AftellenBord.DONKER), 5, "er komt geen getal bij")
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
			b.zet({"treden": [985, 910, 835, 760, 685, AftellenBord.SPRONG, 535, 460, 385], "tanks": [3, 4, 7], "van": 3,
				"stap": 2, "fase": "vraag" if film in ["", "mis", "toet"] else "feest",
				"gast": State.s["gasten"][0]["id"], "band": 5, "anderen": [State.s["gasten"][1]["id"]], "knop": true})
			for tijd in [0.0, 0.9, 3.0]:
				b.proef_film(film, tijd)
				await beelden(1)
		var k: Rect2 = b.doelen()[0]["vak"]
		waar(b.vak().encloses(k) and k.size.x >= 44.0 and k.size.y >= 28.0, "%s: de knop is te raken (%s)" % [str(maat), str(k)])
		var m := b._maten(b.vak())
		for i in range(3, 9):
			var r := b._paneel_vak(m, i)
			waar(b._zicht(m, i) > 0.98, "%s: trede %d is er helemaal" % [str(maat), i])
			waar(b.vak().encloses(r) and r.size.y >= 26.0, "%s: trede %d ligt in het plaatje (%s)" % [str(maat), i, str(r)])
			waar(r.end.y <= k.position.y + 4.0, "%s: ... en boven de knop" % str(maat))
		for i in 3:
			waar(b._zicht(m, i) < 0.02, "%s: trede %d is weggerold" % [str(maat), i])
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
		b.zet({"treden": [94, 87, 80, 73, 66, AftellenBord.SPRONG, 45, 38, 31], "tanks": [3, 4, 7], "van": 3, "stap": 2, "fase": "feest", "gast": State.s["gasten"][0]["id"]})
		var m := b._maten(b.vak())
		var q := b.tel_plek(b.vak(), m)
		var vak := Rect2(Vector2(q.x, q.y) - Vector2(q.z * 0.32, q.z * 0.36), Vector2(q.z * 0.64, q.z * 0.72))
		waar(b.vak().encloses(vak), "%s: het cijfer staat heel in beeld (%s)" % [str(maat), str(vak)])
		var s := b._start_maat(b.vak(), m, 1.0)
		var raam: Vector2 = b._start_plek(b.vak(), m, 1.0) + Vector2(0, -67) * s
		waar(not vak.has_point(raam) and vak.get_center().distance_to(raam) > 16.0 * s, "%s: ... en niet over het raam" % str(maat))
		b.queue_free()
	af()

## The row the child made hangs whole under the space picture, also with eight numbers of
## three digits, and no number runs out of its frame.
func test_de_hele_rij_past_onder_de_sterren() -> void:
	for maat in [Vector2(352, 310), Vector2(352, 414), Vector2(472, 300), Vector2(700, 170), Vector2(1000, 480)]:
		var e := minf(maat.x, maat.y * 1.15)
		var letter := clampf(e * 0.05, 14.0, 26.0)
		var stap_ := minf((maat.x - 12.0) / 8.34, letter * 2.7)
		var breed := AftellenBord.VET.get_string_size("985", HORIZONTAL_ALIGNMENT_LEFT, -1, int(letter)).x
		waar(breed <= stap_ * 0.92 - 2.0, "%s: 985 past in zijn lijst (%.0f in %.0f)" % [str(maat), breed, stap_ * 0.92])
