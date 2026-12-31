extends BordProef
## De torenklok (`games/torenklok`): the exam of every tall game (`tests/bordproef.gd`) and
## what only this game has to prove: its sums, its wheels, its rope.

const B := preload("res://games/torenklok/beurt.gd")

func spel() -> String:
	return "torenklok"

func beurt(n: int, band: int, dag: int, nr: int) -> Dictionary:
	return TorenklokBeurt.maak(n, band, dag, nr)

func _tik(g: BordSpel, id: String) -> void:
	waar(g.bord().proef_tik(id), "%s is er" % id)

## Turn both wheels, row by row, to the right time and pull the rope.
func antwoord_goed(g: BordSpel, v: Dictionary) -> void:
	_zet(g, int(v["wijzer"]) + int(v["later"]))
	_tik(g, "touw")

## The wheels never start on the answer: pulling the rope at once is a miss.
func antwoord_mis(g: BordSpel, _v: Dictionary) -> void:
	_tik(g, "touw")

func _zet(g: BordSpel, tijd: int) -> void:
	var band := int(g.B["band"])
	var wil := B.op_wielen(tijd, band)
	for k in 2:
		var n: int = (g.B["uren"] if k == 0 else g.B["minuten"]).size()
		var af := posmod(int(wil[k]) - int(g.wiel()[k]), n)
		for _i in mini(af, n - af):
			_tik(g, ("uur" if k == 0 else "min") + ("_af" if af <= n - af else "_op"))
	gelijk(str(g.wiel()), str(wil), "de wielen staan op %s" % B.tekst(tijd, band))

# ---------------------------------------------------------------- het examen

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

# ----------------------------------------------------------------- de sommen

## Every turn: exactly one time on the wheels is right, the wheels start at least
## two rows away from it, and what the band promises.
func test_een_tijd_is_goed_en_de_wielen_staan_er_nooit_vlakbij() -> void:
	elke_beurt(func(b: Dictionary, n: int, band: int, dag: int, nr: int) -> void:
		var wat := "groep %d, %d gasten, dag %d, beurt %d" % [band, n, dag, nr]
		for i in 2:
			var v: Dictionary = b["vragen"][i]
			var raak := 0
			for u in (b["uren"] as Array).size():
				for m in (b["minuten"] as Array).size():
					if BordSpel.is_juist(v, B.op_scherm(u, m, band)):
						raak += 1
			gelijk(raak, 1, "%s vraag %d: een stand is goed" % [wat, i])
			var staat := B.op_scherm(int(v["begin"][0]), int(v["begin"][1]), band)
			waar(staat != str(v["goed"]), "%s vraag %d: hij staat niet al goed" % [wat, i])
			var doel := B.op_wielen(int(v["wijzer"]) + int(v["later"]), band)
			var rijen := B._af(int(v["begin"][0]), int(doel[0]), (b["uren"] as Array).size()) \
				+ B._af(int(v["begin"][1]), int(doel[1]), (b["minuten"] as Array).size())
			waar(rijen >= 2, "%s vraag %d: meer dan een tik ver (%d)" % [wat, i, rijen])
		var later := int(b["vragen"][1]["later"])
		var nu := int(b["vragen"][0]["wijzer"])
		var zin := str(b["vragen"][1]["zin"])
		gelijk(zin.contains("eerder"), later < 0, "%s: de kaart zegt eerder of later (%s, %d)" % [wat, zin, later])
		gelijk(str(b["vragen"][1]["icoon"]), "⏪" if later < 0 else "🕒", "%s: en het plaatje ervoor ook" % wat)
		if band == 4:
			waar(later in [15, 30, 45, 75, -30, -60] and nu % 15 == 0 and nu < 720, "%s: kwartieren (%d, %d)" % [wat, nu, later])
			waar(not (str(b["vragen"][0]["goed"]).begins_with("0:")), "%s: twaalf uur heet 12" % wat)
			gelijk(str(b["hemel"]), "", "%s: geen zon of maan" % wat)
		else:
			waar(absi(later) >= 20 and absi(later) <= 95 and later % 5 == 0 and absi(later) != 60, "%s: %d minuten" % [wat, later])
			waar(nu % 60 + later >= 60 or nu % 60 + later < 0, "%s: over het uur heen" % wat)
			# the sun or the moon says WHICH of the two hours it is, and only one fits
			var uur := int(nu / 60.0)
			gelijk(str(b["hemel"]), "zon" if B.is_dag(uur) else "maan", "%s: %d uur" % [wat, uur])
			waar(B.is_dag(uur) != B.is_dag((uur + 12) % 24), "%s: het andere uur hoort bij de andere helft" % wat)
			waar(not uur in [6, 7, 18, 19], "%s: geen schemeruur (%d)" % [wat, uur])
			# where the hour wheel starts does not tell the half of the day
			var af: int = B._af(int(b["vragen"][0]["begin"][0]), uur, 24)
			waar(af >= 5 and af <= 7, "%s: even ver van beide helften (%d)" % [wat, af]))

func test_groep_4_gaat_vaak_over_het_uur_en_zelden_heel_uur() -> void:
	for n in range(1, 9):
		for dag in range(1, 61):
			var vorige := {}
			for nr in 3:
				var b := beurt(n, 4, dag, nr)
				var nu := int(b["vragen"][0]["wijzer"])
				var naar := nu % 60 + int(b["vragen"][1]["later"])
				var over := naar >= 60 or naar < 0
				if not vorige.is_empty():
					waar(over or vorige["over"], "%d gasten, dag %d, beurt %d: om de beurt over het uur" % [n, dag, nr])
					waar(nu % 60 != 0 or not vorige["heel"], "%d gasten, dag %d, beurt %d: niet twee keer een heel uur" % [n, dag, nr])
				vorige = {"over": over, "heel": nu % 60 == 0}
			waar(int(beurt(n, 4, dag, 0)["vragen"][0]["wijzer"]) % 60 != 0 \
				or int(beurt(n, 4, dag + 1, 0)["vragen"][0]["wijzer"]) % 60 != 0, "%d gasten, dag %d en %d" % [n, dag, dag + 1])

## Back in time: groep 5 one turn in three, groep 4 now and then and only half an hour or
## an hour; for a whole hour the wheels do not stand one tap from the answer.
func test_eerder_komt_af_en_toe() -> void:
	for band in [4, 5]:
		var soort := {}
		var terug := 0
		var alle := 0
		for n in range(1, 9):
			var bij_n := 0
			for dag in range(1, 61):
				for nr in 3:
					alle += 1
					var v: Dictionary = B.maak(n, band, dag, nr)["vragen"][1]
					if int(v["later"]) >= 0:
						continue
					terug += 1
					bij_n += 1
					soort[int(v["later"])] = int(soort.get(int(v["later"]), 0)) + 1
					waar(Ui.keur_regel(spel(), "%s %s" % [v["icoon"], v["zin"]]), "de zin past: %s" % v["zin"])
			waar(bij_n * 100 >= 180 * (8 if band == 4 else 30), "groep %d, %d gasten: %d van 180 keer eerder" % [band, n, bij_n])
		if band == 5:
			gelijk(terug * 3, alle, "groep 5: een op de drie")
			waar(soort.size() >= 12, "groep 5: veel verschillende stukken (%s)" % str(soort.keys()))
		else:
			waar(terug * 100 >= alle * 12 and terug * 100 <= alle * 25, "groep 4: af en toe (%d van %d)" % [terug, alle])
			gelijk(soort.size(), 2, "groep 4: alleen een half uur en een uur (%s)" % str(soort))
			waar(int(soort.get(-30, 0)) * 4 >= terug and int(soort.get(-60, 0)) * 4 >= terug, "groep 4: allebei (%s)" % str(soort))
	gelijk(B.tekst(20 - 45, 5), "23:35", "0:20 en 45 minuten eerder: gisteravond")
	gelijk(B.tekst(15 - 30, 4), "11:45", "kwart over twaalf en een half uur eerder")

## A whole turn that goes back, played: the board has the minus sign's minutes, the hands
## run back, and the bells ring the earlier hour.
func test_een_beurt_die_teruggaat() -> void:
	for band in [4, 5]:
		var geval := []
		for dag in range(1, 40):
			if geval.is_empty() and int(B.maak(5, band, dag, 0)["vragen"][1]["later"]) < 0:
				geval = [dag]
		waar(not geval.is_empty(), "groep %d: er is er een" % band)
		op()
		wereld(5, band, int(geval[0]))
		waar(Games.start(spel()), "groep %d: start" % band)
		var g := draait()
		waar(await tot_vraag(0), "groep %d: vraag 0" % band)
		await beelden(3)
		await antwoord_goed(g, g.vraag())
		waar(await tot_vraag(1), "groep %d: vraag 1" % band)
		await beelden(3)
		var v := g.vraag()
		waar(int(v["later"]) < 0, "groep %d: terug in de tijd" % band)
		gelijk(int(g.bord_params()["later"]), int(v["later"]), "groep %d: het bordje weet hoeveel" % band)
		_zet(g, int(v["wijzer"]) - int(v["later"]))
		_tik(g, "touw")
		gelijk(int(stand()["missers"]), 1, "groep %d: later is mis als er eerder staat" % band)
		await wacht(Ui.MIS_PAUZE + 0.2)
		await antwoord_goed(g, v)
		waar(await tot_vraag(-1), "groep %d: de beurt is af" % band)
		gelijk(int(g.bord_params()["wijzer"]), int(v["wijzer"]) + int(v["later"]), "groep %d: de klok staat terug" % band)
		af()

func test_hoe_een_tijd_er_staat() -> void:
	gelijk(B.tekst(225, 4), "3:45", "kwart voor vier")
	gelijk(B.tekst(0, 4), "12:00", "twaalf uur")
	gelijk(B.tekst(720 + 15, 4), "12:15", "kwart over twaalf")
	# 75 minutes is more than an hour: groep 4 meets it now and then, not every third turn
	var lang := 0
	var alle := 0
	for n in range(1, 9):
		for dag in range(1, 61):
			for nr in 2:
				alle += 1
				lang += 1 if int(B.maak(n, 4, dag, nr)["vragen"][1]["later"]) == 75 else 0
	waar(lang * 5 <= alle and lang * 20 >= alle, "groep 4: 75 minuten later is er af en toe (%d van %d)" % [lang, alle])
	gelijk(B.tekst(765 + 30, 4), "1:15", "12:45 en een half uur later")
	gelijk(B.tekst(920, 5), "15:20", "twintig over drie, overdag")
	gelijk(B.tekst(1430 + 40, 5), "0:30", "over middernacht heen")
	gelijk(B.stappen(0, 45, 4), 1, "drie kwartier vooruit is een rij terug")
	gelijk(B.stappen(225, 270, 4), 2, "3:45 en drie kwartier: een uur en een rij")

# ------------------------------------------------------- wat het bord verraadt

func test_het_bord_weet_het_antwoord_niet() -> void:
	op()
	wereld(5, 4)
	waar(Games.start(spel()), "start")
	await tot_vraag(0)
	await beelden(3)
	var g := draait()
	for i in 2:
		await tot_vraag(i)
		var pr: Dictionary = g.bord_params()
		waar(not JSON.stringify(pr).contains("goed"), "vraag %d: `goed` zit er niet in" % i)
		gelijk(int(pr["wijzer"]), int(g.vraag()["wijzer"]), "vraag %d: de klok staat op de oude tijd" % i)
		waar(str(pr["wiel"]) != str(B.op_wielen(int(g.vraag()["wijzer"]) + int(g.vraag()["later"]), 4)),
			"vraag %d: de wielen staan er nog niet" % i)
		await antwoord_goed(g, g.vraag())
	waar(await tot_vraag(-1), "af")
	gelijk(int(g.bord_params()["wijzer"]), int(g.B["vragen"][1]["wijzer"]) + int(g.B["vragen"][1]["later"]),
		"aan het eind loopt de klok bij")
	af()

# ----------------------------------------------------------- wiel, touw, vogel

## A slide turns the wheel with the finger; let go, the save has the new row.  A
## short press on the same wheel is a tap on a row.
func test_een_wiel_schuift_en_het_touw_trekt() -> void:
	op()
	wereld(5, 5)
	waar(Games.start(spel()), "start")
	await tot_vraag(0)
	await beelden(3)
	var g := draait()
	var b := g.bord() as TorenklokBord
	var w: Rect2 = TorenklokBord.plan(b.size)["wiel"][0]
	var rij := w.size.y / 3.0
	var voor := int(g.wiel()[0])
	var telt := int(Reken.beurt()["reken"])
	waar(b.proef_schuif("uur", w.get_center(), w.get_center() + Vector2(3, 2.1 * rij)), "het wiel pakt")
	gelijk(int(g.wiel()[0]), posmod(voor - 2, 24), "twee rijen naar beneden is twee uur terug")
	gelijk(int(stand()["eigen"]["u"]), posmod(voor - 2, 24), "en het staat in de bewaring")
	gelijk(int(Reken.beurt()["reken"]), telt + 1, "een veeg is een rekenstap")
	b.proef_schuif("uur", w.get_center(), w.get_center() + Vector2(0, -3.0 * rij))
	gelijk(int(g.wiel()[0]), posmod(voor + 1, 24), "drie rijen omhoog is drie uur verder")
	gelijk(int(stand()["missers"]), 0, "draaien is nooit mis")
	# the middle row is no button
	b.druk(w.get_center())
	b.laat_los(w.get_center())
	gelijk(int(g.wiel()[0]), posmod(voor + 1, 24), "een tik op het midden doet niets")
	# a short pull is nothing yet, a real one rings
	var t: Rect2 = TorenklokBord.plan(b.size)["greep"]
	b.proef_schuif("touw", t.get_center(), t.get_center() + Vector2(0, 14))
	gelijk(int(stand()["missers"]), 0, "een klein rukje trekt de bel niet")
	b.proef_schuif("touw", t.get_center(), t.get_center() + Vector2(0, 40))
	gelijk(int(stand()["missers"]), 1, "een echte ruk wel, en dit is de tijd niet")
	gelijk(int(g.wiel()[0]), posmod(voor + 1, 24), "de wielen blijven staan waar het kind ze zette")
	af()

func test_de_koekoek_is_vrij_en_doet_verder_niets() -> void:
	op()
	wereld(5, 4)
	waar(Games.start(spel()), "start")
	await tot_vraag(0)
	await beelden(3)
	var g := draait()
	Reken.voor_test()
	var voor := gezien(g)
	var spel_ := int(Reken.beurt()["spel"])
	var reken := int(Reken.beurt()["reken"])
	var hoort := Snd.luister(func() -> void: _tik(g, "koekoek"))
	waar(hoort.has("vogel"), "hij roept (%s)" % str(hoort))
	gelijk(int(Reken.beurt()["spel"]), spel_ + 1, "een vrije tik")
	gelijk(int(Reken.beurt()["reken"]), reken, "geen rekentik")
	gelijk(gezien(g), voor, "de vraag is dezelfde")
	gelijk(int(stand()["missers"]), 0, "en niets is mis")
	af()

func test_de_klokken_slaan_het_uur() -> void:
	var s = load("res://games/torenklok/spel.gd")
	gelijk(s.slagen_van(225), 3, "kwart voor vier: drie slagen")
	gelijk(s.slagen_van(920), 3, "15:20 ook")
	gelijk(s.slagen_van(11 * 60), 11, "elf uur: elf slagen, een kind telt mee")
	gelijk(s.slagen_van(10), 12, "twaalf uur")

## The picture is laid out from its size: on every shape its parts lie in it and the
## display never covers the dial.
## Lying, the card lies whole in the frame, under the picture (play round 2026-12-31: its
## foot hung over the edge).
func test_liggend_ligt_de_kaart_heel_in_beeld() -> void:
	for kader in [Vector2(1000, 648), Vector2(740, 300), Vector2(480, 296)]:
		op(kader)
		wereld(5, 4)
		waar(Games.start(spel()), "%s: start" % str(kader))
		for i in 2:
			waar(await tot_vraag(i), "%s: vraag %d" % [str(kader), i])
			await beelden(5)
			var k := (Hits.spot("torenklok_kaart").knoop as Control).get_global_rect()
			var b := draait().bord().get_global_rect()
			waar(Rect2(Vector2.ZERO, kader).encloses(k), "%s vraag %d: de kaart ligt heel in het kader (%s)" % [str(kader), i, str(k)])
			var over := k.intersection(b)
			waar(over.size.x < 1.0 or over.size.y < 1.0, "%s vraag %d: niet over het plaatje (%s, %s)" % [str(kader), i, str(k), str(b)])
			await antwoord_goed(draait(), draait().vraag())
		af()

func test_het_plan_past_op_elke_vorm() -> void:
	for m in [Vector2(352, 444), Vector2(352, 565), Vector2(352, 408), Vector2(472, 500), Vector2(472, 630), Vector2(472, 454), Vector2(734, 610),
			Vector2(984, 540), Vector2(984, 600), Vector2(724, 232), Vector2(640, 260), Vector2(1240, 620), Vector2(477, 240)]:
		var pl := TorenklokBord.plan(m)
		var vak := Rect2(Vector2.ZERO, m)
		var dial := Rect2(pl["hart"] - Vector2.ONE * float(pl["r"]), Vector2.ONE * 2.0 * float(pl["r"]))
		waar(float(pl["r"]) >= 66.0, "%s: de klok is groot (%d)" % [str(m), int(pl["r"])])
		for q in ["scherm", "greep", "deurtje", "bordje"]:
			waar(vak.grow(0.5).encloses(pl[q]), "%s: %s ligt erin (%s)" % [str(m), q, str(pl[q])])
		waar(vak.encloses(dial), "%s: de wijzerplaat ook (%s)" % [str(m), str(dial)])
		waar(not dial.grow(-3.0).intersects(pl["scherm"]), "%s: het scherm dekt de klok niet" % str(m))
		waar(not (pl["bordje"] as Rect2).intersects(pl["scherm"]), "%s: het bordje dekt het scherm niet" % str(m))
		waar((pl["bordje"] as Rect2).size.x >= 68.0, "%s: `minuten` past op het bordje (%s)" % [str(m), str(pl["bordje"])])
		waar((pl["greep"] as Rect2).size.x >= 80.0 and (pl["greep"] as Rect2).size.y >= 90.0,
			"%s: het touw is breed genoeg voor het dier en een hand (%s)" % [str(m), str(pl["greep"])])
		for w in pl["wiel"]:
			waar((w as Rect2).size.y / 3.0 >= 44.0, "%s: een rij is een vinger hoog (%s)" % [str(m), str(w)])

## With reduced motion nothing swings, but nothing stays stuck either: the cuckoo
## goes in again and the wheels stand on their row at once.
func test_rustmodus_laat_niets_hangen() -> void:
	op()
	wereld(5, 4)
	waar(Games.start(spel()), "start")
	await tot_vraag(0)
	await beelden(3)
	var g := draait()
	var b := g.bord() as TorenklokBord
	_tik(g, "koekoek")
	gelijk(b._koek_uit(), 1.0, "de koekoek is er")
	_tik(g, "uur_af")
	gelijk(posmod(int(b._pos[0]), 12), int(g.wiel()[0]), "het wiel staat meteen op zijn rij")
	await wacht(1.7)
	gelijk(b._koek_uit(), 0.0, "en hij gaat weer naar binnen")
	af()
