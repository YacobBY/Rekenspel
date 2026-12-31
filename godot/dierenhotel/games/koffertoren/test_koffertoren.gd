extends BordProef
## De koffertoren (`games/koffertoren`): the exam of every tall game (`tests/bordproef.gd`) and
## what only this game has to prove: one set of suitcases fits, the lift bumps when it is
## too high and rattles when nothing fits, a suitcase comes out again, every suitcase is
## as tall as its number, and the picture gives nothing away.

const Beurt := preload("res://games/koffertoren/beurt.gd")

func spel() -> String:
	return "koffertoren"

func beurt(n: int, band: int, dag: int, nr: int) -> Dictionary:
	return KoffertorenBeurt.maak(n, band, dag, nr)

func antwoord_goed(g: BordSpel, _v: Dictionary) -> void:
	for i in g.B["past"]:
		waar(g.bord().proef_tik("k%d" % int(i)), "koffer %d is te tikken" % int(i))
		await beelden(1)

## The shortest way to a stack that does not fit.
func antwoord_mis(g: BordSpel, _v: Dictionary) -> void:
	for i in misweg(g.B):
		waar(g.bord().proef_tik("k%d" % int(i)), "koffer %d is te tikken" % int(i))
		await beelden(1)

func misweg(b: Dictionary, soort := "") -> Array:
	var rij: Array = [[]]
	while not rij.is_empty():
		var nu: Array = rij.pop_front()
		for i in (b["bak"] as Array).size():
			if nu.has(i):
				continue
			var na: Array = nu + [i]
			var st := Beurt.stand(b, na)
			if st == "verder":
				rij.append(na)
			elif st != "raak" and (soort == "" or st == soort):
				return na
	return []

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

# ------------------------------------------------------------ alleen dit spel

func test_er_past_maar_een_stel_koffers() -> void:
	elke_beurt(func(b: Dictionary, n: int, band: int, dag: int, nr: int) -> void:
		var wat := "groep %d, %d gasten, dag %d, beurt %d (%s)" % [band, n, dag, nr, str(b["bak"])]
		var bak: Array = b["bak"]
		gelijk(bak.size(), 5, "%s: vijf koffers" % wat)
		gelijk(int(b["lijn"]), Beurt.lijn(n, band, dag, nr), "%s: de lift hoort bij de gasten en de dag" % wat)
		var goed := Beurt.passende(b)
		gelijk(goed.size(), 1, "%s: precies een stel past" % wat)
		gelijk(Beurt.sleutel(goed[0]), str(b["vragen"][0]["goed"]), "%s: en dat is het antwoord" % wat)
		for i in bak.size():
			waar(bak.count(bak[i]) == 1, "%s: elke koffer is anders" % wat)
		var past: Array = b["past"]
		if band == 4:
			waar(int(b["lijn"]) >= 60 and int(b["lijn"]) <= 99, "%s: tussen 60 en 99" % wat)
			waar(int(b["vast"]) >= 14, "%s: er staat al een koffer" % wat)
			gelijk(past.size(), 2, "%s: twee koffers erbij" % wat)
			waar(int(bak[past[0]]) % 10 + int(bak[past[1]]) % 10 > 10, "%s: over het tiental" % wat)
			var x := int(bak[past[0]])
			var y := int(bak[past[1]])
			waar([x + 10, y + 10, x - 10, y - 10].any(func(q) -> bool: return bak.has(q)), "%s: het vergeten tiental ligt erbij" % wat)
			waar((bak.has(x + 1) and bak.has(y + 1)) or (bak.has(x - 1) and bak.has(y - 1)), "%s: een ernaast ook" % wat)
		else:
			waar(int(b["lijn"]) >= 170 and int(b["lijn"]) <= 350, "%s: tussen 170 en 350" % wat)
			gelijk(int(b["vast"]), 0, "%s: de lift is leeg" % wat)
			gelijk(past.size(), 3, "%s: drie koffers" % wat)
			for q in bak:
				gelijk(int(q) % 5, 0, "%s: hele vijftallen" % wat))

## "Never the tallest" was right nine times out of ten in groep 4 (the forgotten ten
## was always ten MORE).  No suitcase may be told by its height alone: with 2 (3) of
## the 5 right, the tallest and the shortest belong to it 20 to 70 % of the time.
func test_de_grootste_koffer_hoort_er_soms_bij() -> void:
	for band in [4, 5]:
		var tel := {"grootste": 0, "kleinste": 0}
		var totaal := 0
		for n in range(1, 9):
			for dag in range(1, 61):
				for nr in 3:
					var b := beurt(n, band, dag, nr)
					var bak: Array = b["bak"]
					var past: Array = b["past"]
					totaal += 1
					tel["grootste"] += int(past.has(bak.find(bak.max())))
					tel["kleinste"] += int(past.has(bak.find(bak.min())))
		for q in tel:
			var d := float(tel[q]) / float(totaal)
			waar(d >= 0.2 and d <= 0.7, "groep %d: de %s hoort er soms bij (%.0f %%)" % [band, q, d * 100.0])

func test_wat_de_lift_van_een_stapel_vindt() -> void:
	var b := {"lijn": 85, "vast": 40, "bak": [27, 18, 28, 19, 37], "past": [0, 1]}
	gelijk(Beurt.stand(b, []), "verder", "leeg: kies maar")
	gelijk(Beurt.stand(b, [0]), "verder", "27 erin: er past nog wat")
	gelijk(Beurt.stand(b, [1, 0]), "raak", "18 en 27: vol")
	gelijk(Beurt.stand(b, [2, 1]), "hoog", "28 en 18: een te veel")
	gelijk(Beurt.stand(b, [4]), "laag", "37: er past niets meer bij")
	gelijk(Beurt.sleutel([1, 0]), Beurt.sleutel([0, 1]), "de volgorde maakt niet uit")
	gelijk(Beurt.passende(b), [[0, 1]], "het voorbeeld van het ontwerp")

## Whatever stands in the lift and lies on the belt has the same scale, on every size
## of picture; the numbers can be read; and one centimetre is less than what a child
## can see.
func test_een_koffer_is_zo_hoog_als_zijn_getal() -> void:
	for maat in [Vector2(352, 440), Vector2(352, 560), Vector2(472, 428), Vector2(980, 540), Vector2(730, 230), Vector2(900, 300)]:
		for geval in [[1, 4], [8, 4], [1, 5], [8, 5]]:
			var b := beurt(geval[0], geval[1], 3, 0)
			var q := {"lijn": b["lijn"], "vast": b["vast"], "bak": b["bak"], "fase": "vraag", "erin": []}
			var m := KoffertorenBord.maten(Rect2(Vector2.ZERO, maat), q)
			var s: float = m["s"]
			var wat := "%s groep %d, %d gasten" % [str(maat), geval[1], geval[0]]
			var ruim: bool = maat.x > maat.y and maat.y > 400.0
			waar(s * (1.0 if geval[1] == 4 else 2.0) <= (4.5 if ruim else 3.2), "%s: een ernaast zie je niet (%.2f)" % [wat, s])
			waar(float(m["vloer"]) - float(b["lijn"]) * s >= 24.0, "%s: het dak past erop" % wat)
			for i in 5:
				var r := KoffertorenBord.op_de_band(m, b["bak"], i)
				waar(absf(r.size.y - float(b["bak"][i]) * s) < 0.01, "%s: koffer %d op maat" % [wat, i])
				waar(r.size.y >= 21.0 and r.size.x >= 52.0, "%s: koffer %d draagt zijn getal (%s)" % [wat, i, str(r.size)])
				waar(r.position.y >= 0.0 and r.end.y <= maat.y, "%s: koffer %d in beeld" % [wat, i])
			var vol := KoffertorenBord.in_de_lift(m, q, b["past"], (b["past"] as Array).size() - 1)
			waar(absf(vol.position.y - (float(m["vloer"]) - float(b["lijn"]) * s)) < 0.01, "%s: vol is gelijk met de streep" % wat)

## Too high and too low are both a miss, the stack is empty again, the question the same.
func test_te_hoog_en_te_laag() -> void:
	for soort in ["hoog", "laag"]:
		op()
		# a day on which both exist
		var dag := 1
		while misweg(beurt(5, 4, dag, 0), soort).is_empty():
			dag += 1
		wereld(5, 4, dag)
		waar(Games.start(spel()), "het spel start")
		await tot_vraag(0)
		await beelden(3)
		var g := draait()
		var voor := gezien(g)
		for i in misweg(g.B, soort):
			g.bord().proef_tik("k%d" % int(i))
			await beelden(1)
		gelijk(int(stand().get("missers", 0)), 1, "te %s is een misser" % soort)
		gelijk((g.eigen().get("erin", []) as Array).size(), 0, "te %s: de lift is weer leeg" % soort)
		await wacht(Ui.MIS_PAUZE + 0.3)
		gelijk(gezien(g), voor, "te %s: dezelfde koffers op de band" % soort)
		await antwoord_goed(g, g.vraag())
		gelijk(str(stand().get("fase", "")), "feest", "en daarna past het wel")
		af()

## A suitcase comes out with a tap, is saved half way, and in and out never makes a
## turn with more play than maths.
func test_een_koffer_gaat_er_weer_uit() -> void:
	op()
	wereld(5, 5)
	waar(Games.start(spel()), "het spel start")
	await tot_vraag(0)
	await beelden(3)
	var g := draait()
	var past: Array = g.B["past"]
	for _k in 4:
		g.bord().proef_tik("k%d" % int(past[0]))
		await beelden(1)
		gelijk((g.eigen()["erin"] as Array).size(), 1, "hij staat erin")
		waar(not g.bord().doelen().any(func(d) -> bool: return d["id"] == "k%d" % int(past[0])), "en ligt niet meer op de band")
		waar(g.bord().proef_tik("terug%d" % int(past[0])), "een tik erop")
		await beelden(1)
		gelijk((g.eigen()["erin"] as Array).size(), 0, "en hij is er weer uit")
	g.bord().proef_tik("k%d" % int(past[1]))
	await beelden(1)
	Games.stop()
	waar(Games.start(spel()), "even weg en terug")
	await tot_vraag(0)
	await beelden(3)
	g = draait()
	gelijk(str(g.eigen().get("erin", [])), str([past[1]]), "wat erin stond staat er nog")
	g.bord().proef_tik("k%d" % int(past[0]))
	await beelden(1)
	g.bord().proef_tik("k%d" % int(past[2]))
	await beelden(1)
	gelijk(str(stand().get("fase", "")), "feest", "de volgorde maakt niet uit")
	gelijk(int(stand().get("missers", 0)), 0, "zonder misser")
	af()

func test_in_en_uit_blijft_rekenen() -> void:
	op()
	wereld(5, 4)
	waar(Games.start(spel()), "het spel start")
	await tot_vraag(0)
	await beelden(3)
	var g := draait()
	var past: Array = g.B["past"]
	for _k in 3:
		g.bord().proef_tik("k%d" % int(past[0]))
		await beelden(1)
		g.bord().proef_tik("terug%d" % int(past[0]))
		await beelden(1)
	await antwoord_goed(g, g.vraag())
	var r := Reken.beurt()
	waar(int(r["reken"]) >= int(r["spel"]) + 1, "R1 (%s)" % str(r))
	af()

## What the picture is told holds no answer and no total.
func test_het_plaatje_verklapt_niets() -> void:
	op()
	wereld(5, 4)
	waar(Games.start(spel()), "het spel start")
	await tot_vraag(0)
	await beelden(3)
	var g := draait()
	g.bord().proef_tik("k%d" % int(g.B["past"][0]))
	await beelden(1)
	var q := g.bord_params()
	for k in ["goed", "past", "beurt", "vragen", "som", "rest"]:
		waar(not q.has(k), "het plaatje weet niets van '%s'" % k)
	var ids: Array = g.bord().doelen().map(func(d) -> String: return str(d["id"]))
	gelijk(ids.size(), 5, "alle vijf blijven te tikken, ook wat niet past")
	af()

## The films: a wrong stack stands there and flies back, the ride ends upstairs.
func test_de_films() -> void:
	var b := beurt(5, 4, 3, 0)
	var q := {"lijn": b["lijn"], "vast": b["vast"], "bak": b["bak"], "erin": [], "fase": "vraag", "gast": "hond", "zaad": 1}
	var v := KoffertorenBord.new()
	v.size = Vector2(352, 440)
	v.zet(q)
	var fout_stapel := misweg(b)
	v.film_mis(Beurt.stand(b, fout_stapel), fout_stapel)
	v.zet(q)
	gelijk(str(v._erin()), str(fout_stapel), "de verkeerde stapel staat er even")
	v._process(KoffertorenBord.MIS_T + 0.01)
	gelijk(v._erin().size(), 0, "dan glijdt alles terug")
	gelijk(v._vlucht.size(), fout_stapel.size(), "elke koffer vliegt")
	v._process(KoffertorenBord.HOP + 0.01)
	gelijk(v._film, "", "en dan is het stil")
	v.film_rit()
	for _k in 60:
		v._process(0.1)
	waar(v._ft >= KoffertorenBord.RIT, "de rit komt aan")
	v.free()
