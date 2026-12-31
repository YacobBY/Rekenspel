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
			waar(l in KopvanjutBeurt.WEINIG, "%s: een kleine legenda (%d)" % [wat, l])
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
