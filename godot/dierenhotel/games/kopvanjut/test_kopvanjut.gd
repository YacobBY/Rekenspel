extends BordProef
## Kop van Jut (`games/kopvanjut`): the exam of every tall game (`tests/bordproef.gd`) and
## what only this game has to prove.

func spel() -> String:
	return "kopvanjut"

func beurt(n: int, band: int, dag: int, nr: int) -> Dictionary:
	return KopvanjutBeurt.maak(n, band, dag, nr)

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

## The graph: every score is a whole number of lamps, three towers, three heights,
## the legend of the group, and every wrong lamp gives another score.
func test_de_grafiek_klopt() -> void:
	elke_beurt(func(b: Dictionary, n: int, band: int, dag: int, nr: int) -> void:
		var wat := "groep %d, %d gasten, dag %d, beurt %d" % [band, n, dag, nr]
		var l := int(b["waarde"])
		if band == 5:
			waar(l in KopvanjutBeurt.GROOT, "%s: een grote legenda (%d)" % [wat, l])
		elif n >= 4:
			waar(l >= 6 and l <= 9 and l >= n and l <= n + 3, "%s: een tafel rond N (%d)" % [wat, l])
		else:
			waar(l in KopvanjutBeurt.TAFELS, "%s: ook met weinig gasten een tafel van eind groep 4 (%d)" % [wat, l])
		var h := {}
		for i in 3:
			var k := int(b["lees"]) if i == 0 else int(b["vragen"][i]["goed"])
			h[k] = true
			waar(k >= KopvanjutBeurt.K_MIN and k <= KopvanjutBeurt.LAMPEN, "%s: %d lampjes" % [wat, k])
			gelijk(int(b["punten"][i]), k * l, "%s: toren %d" % [wat, i])
			if i > 0:
				waar(str(b["vragen"][i]["zin"]).contains(" %d " % (k * l)), "%s: de zin noemt de punten" % wat)
		gelijk(h.size(), 3, "%s: drie verschillende hoogtes" % wat)
		gelijk(int(b["vragen"][0]["goed"]), int(b["punten"][0]), "%s: het lezen" % wat))

## Every legend of a group comes by, whatever the number of guests.
func test_de_legenda_wisselt() -> void:
	for band in [4, 5]:
		for n in range(1, 9):
			var gezien := {}
			for dag in range(1, 13):
				gezien[KopvanjutBeurt.waarde(n, band, dag, 0)] = true
			waar(gezien.size() >= 2, "groep %d, %d gasten: %s" % [band, n, str(gezien.keys())])

## The picture never knows what it may not show: no answer among its params, no lit
## lamp on a tower that is still asked, no points on the tower that is read.
func test_het_plaatje_verklapt_niets() -> void:
	op()
	wereld(6, 4)
	waar(Games.start(spel()), "het spel start")
	var g := draait()
	waar(await tot_vraag(0), "de eerste vraag")
	await beelden(3)
	for i in 3:
		waar(await tot_vraag(i), "vraag %d" % i)
		await beelden(3)
		var q: Dictionary = g.bord_params()
		waar(not JSON.stringify(q).contains("goed"), "vraag %d: het antwoord staat er niet in" % i)
		for j in 3:
			var t: Dictionary = q["torens"][j]
			if j == 0:
				gelijk(int(t["punten"]) < 0, i == 0, "vraag %d: de punten van de leestoren" % i)
			else:
				gelijk(int(t["lampen"]) > 0, j < i, "vraag %d: de lampen van toren %d" % [i, j])
			gelijk(int((g.bord() as KopvanjutBord)._stand(j)["tel"]), 0, "vraag %d: geen getallen in de lampen" % i)
		if i > 0:
			var ids: Array = []
			for d in g.bord().doelen():
				if str(d["id"]).begins_with("lamp"):
					ids.append(int(d["waarde"]))
			gelijk(str(ids), str([1, 2, 3, 4, 5, 6]), "vraag %d: elke lamp is een antwoord" % i)
		await antwoord_goed(g, g.vraag())
	af()

## Play round 2026-12-31: the animal of the turn hits the hammer himself, at every tower.
func test_het_dier_van_de_beurt_slaat_zelf() -> void:
	for n in [1, 2, 5]:
		op()
		wereld(n, 4)
		waar(Games.start(spel()), "%d gasten: start" % n)
		var g := draait() as Node
		for i in 3:
			waar(await tot_vraag(i), "%d gasten: vraag %d" % [n, i])
			var w: Array = g.call("wie")
			gelijk(w.size(), 3, "%d gasten: bij elke toren staat er een (%s)" % [n, str(w)])
			gelijk(str(w[i]), str(stand()["gast"]), "%d gasten: het dier van de beurt staat bij toren %d (%s)" % [n, i, str(w)])
			waar(str(w[0]) != str(w[1]) and str(w[1]) != str(w[2]) and str(w[0]) != str(w[2]), "%d gasten: drie verschillende" % n)
			await antwoord_goed(draait(), draait().vraag())
		af()

## Play round 2026-12-31: at the end the picture shrank to the room part, over an empty
## panel.  It keeps the size and the layout of the last question.
func test_het_slot_houdt_het_grote_plaatje() -> void:
	await op_staand(Vector2i(360, 660), 5, 4)
	var g := draait()
	for i in 3:
		waar(await tot_vraag(i), "vraag %d" % i)
		await beelden(3)
		if i < 2:
			await antwoord_goed(g, g.vraag())
	var maat := g.bord_rect().size
	var lampen := KopvanjutBord._lamp_r((g.bord() as KopvanjutBord)._maten()["torens"][1])
	waar(maat.y > 420.0, "de laatste vraag heeft het hoge plaatje (%s)" % str(maat))
	await antwoord_goed(g, g.vraag())
	var tot := Time.get_ticks_msec() + 12000
	while Time.get_ticks_msec() < tot and str(stand().get("fase", "")) != "af":
		await beelden(1)
	gelijk(str(stand().get("fase", "")), "af", "het slot")
	await beelden(4)
	waar(absf(g.bord_rect().size.y - maat.y) <= 24.0, "het slot is even groot: %s, was %s" % [str(g.bord_rect().size), str(maat)])
	waar(absf(KopvanjutBord._lamp_r((g.bord() as KopvanjutBord)._maten()["torens"][1]) - lampen) <= 2.0, "en de lampen ook")
	await af_staand()

## Play round 2026-12-31: on a lying screen the card lay over the lowest lamps, so a tower
## seemed to have five.  Nothing of a tower lies under the card, in questions 2 and 3.
func test_liggend_ligt_de_kaart_niet_op_de_lampen() -> void:
	for kader in [Vector2(1000, 648), Vector2(740, 300), Vector2(480, 296)]:
		op(kader)
		wereld(5, 4)
		waar(Games.start(spel()), "%s: start" % str(kader))
		var g := draait()
		for i in 3:
			waar(await tot_vraag(i), "%s: vraag %d" % [str(kader), i])
			await beelden(5)
			if i > 0:
				var k := Hits.spot("kopvanjut_kaart")
				var kaart := (k.knoop as Control).get_global_rect()
				var b := g.bord() as KopvanjutBord
				var o := b.get_global_rect().position
				for t in b._maten()["torens"]:
					for c in t["cellen"]:
						var over := kaart.intersection(Rect2((c as Rect2).position + o, (c as Rect2).size))
						waar(over.size.x < 1.0 or over.size.y < 1.0, "%s vraag %d: de kaart %s ligt op een lamp %s" % [str(kader), i, str(kaart), str(c)])
				for d in b.doelen():
					waar(str(d["id"]).begins_with("bel") or (d["vak"] as Rect2).size.y >= 28.0, "%s: een rij is te raken (%s)" % [str(kader), str(d["vak"])])
			if i < 2:
				await antwoord_goed(g, g.vraag())
		af()

## The films: a right puck lights its lamps one by one and rings the bell, a wrong
## one lights nothing, shows no number and is back on the pad.
func test_de_filmpjes() -> void:
	var b := KopvanjutBord.new()
	b.size = Vector2(352, 450)
	b.zet({"stap": 1, "fase": "feest", "waarde": 7, "wie": ["hond", "poes", "gans"], "bel": [],
		"torens": [{"klaar": true, "punten": 28, "lampen": 4}, {"klaar": false, "punten": 42, "lampen": 0},
			{"klaar": false, "punten": 21, "lampen": 0}]})
	var kreeg: Array = []
	b.moment.connect(func(naam: String, i: int) -> void: kreeg.append("%s%d" % [naam, i]))
	gelijk(int(b._stand(1)["lit"]), 0, "voor de klap brandt er niets")
	b.speel("slag", 1, 3)
	var t := 0.0
	var hoogste := 0
	while t <= b.duur():
		b._t = t
		var st := b._stand(1)
		waar(int(st["lit"]) <= 3 and int(st["tel"]) == int(st["lit"]) and int(st["lit"]) >= hoogste, "een voor een (%s)" % str(st))
		hoogste = int(st["lit"])
		t += 0.03
	gelijk(hoogste, 3, "tot de getikte lamp")
	var ms: Array = b._film["momenten"]
	var namen: Array = []
	for m in ms:
		namen.append("%s%d" % [m[1], m[2]])
	gelijk(str(namen), str(["zwaai0", "klap0", "lamp1", "lamp2", "lamp3", "bel1", "juich1"]), "wat je hoort")
	for i in range(1, ms.size()):
		waar(float(ms[i][0]) > float(ms[i - 1][0]), "op volgorde")
	waar(b.duur() >= 2.0 and KopvanjutBord.film_duur("slag", 6) <= 4.0, "twee tot vier seconden")
	b.speel("mis", 1, 5)
	t = 0.0
	var top := 0.0
	while t <= b.duur():
		b._t = t
		var st := b._stand(1)
		gelijk(int(st["lit"]) + int(st["tel"]), 0, "mis: geen licht, geen getal")
		top = maxf(top, float(st["puck"]))
		t += 0.01
	waar(top > 4.9, "mis: de puck gaat naar de getikte lamp (%s)" % str(top))
	gelijk(float(b._stand(1)["puck"]), 0.0, "mis: en ligt weer op zijn plek")
	b.free()

## The free bell: one ring per finished tower, and it is play, not maths.
func test_de_bel_van_een_toren_die_klaar_is() -> void:
	op()
	wereld(5, 4)
	waar(Games.start(spel()), "het spel start")
	var g := draait()
	waar(await tot_vraag(0), "vraag 0")
	await antwoord_goed(g, g.vraag())
	waar(await tot_vraag(1), "vraag 1")
	await beelden(3)
	var r := Reken.beurt()
	waar(g.bord().proef_tik("bel0"), "de bel van toren 1 luidt")
	await beelden(2)
	gelijk(int(Reken.beurt()["spel"]), int(r["spel"]) + 1, "dat is spelen")
	gelijk(str(stand().get("fase", "")), "vraag", "en geen antwoord")
	gelijk(int(stand().get("missers", 0)), 0, "en geen misser")
	waar(not g.bord().proef_tik("bel0"), "een keer per beurt")
	af()

## On a low lying screen the rows stay finger-sized: the animals stand beside
## their towers there.
func test_de_indeling() -> void:
	for m in [Vector2(352, 440), Vector2(352, 560), Vector2(472, 430), Vector2(880, 480), Vector2(640, 230)]:
		var d := KopvanjutBord.indeling(m)
		var vlak := Rect2(Vector2.ZERO, m)
		for t in d["torens"]:
			for c in t["cellen"]:
				waar(vlak.encloses(c) and c.size.y >= 28.0 and c.size.x >= 60.0, "%s: een rij is te raken (%s)" % [str(m), str(c)])
			waar(vlak.encloses(t["kaart"]), "%s: het kaartje ligt erin (%s)" % [str(m), str(t["kaart"])])
			waar(float(t["dier_h"]) >= 34.0, "%s: het dier is te zien (%s)" % [str(m), str(t["dier_h"])])
