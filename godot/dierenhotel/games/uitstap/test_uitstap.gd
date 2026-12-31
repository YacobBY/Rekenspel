extends BordProef
## Wie stapt uit? (`games/uitstap`): the exam of every tall game (`tests/bordproef.gd`) and
## what only this game has to prove: one lowest number in every question, tags that
## say what they are worth, no kind and no place that is mostly right, and plates
## that stay dark until the animal stands there.

func spel() -> String:
	return "uitstap"

func beurt(n: int, band: int, dag: int, nr: int) -> Dictionary:
	return UitstapBeurt.maak(n, band, dag, nr)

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

# ------------------------------------------------------------------- de som

## What a tag is worth, worked out from its words.
static func _reken(tekst: String) -> int:
	for teken in [" + ", " − ", " × "]:
		if tekst.contains(teken):
			var d := tekst.split(teken)
			var a := int(d[0])
			var b := int(d[1])
			return a + b if teken == " + " else a - b if teken == " − " else a * b
	return int(tekst)

func test_vier_kaartjes_een_laagste() -> void:
	elke_beurt(func(b: Dictionary, n: int, band: int, dag: int, nr: int) -> void:
		var wat := "groep %d, %d gasten, dag %d, beurt %d" % [band, n, dag, nr]
		var rz: Array = b["reizigers"]
		gelijk(rz.size(), 4, "%s: vier reizigers" % wat)
		var anders := {}
		var wie := {}
		for q in rz:
			gelijk(_reken(str(q["tekst"])), int(q["w"]), "%s: %s klopt" % [wat, q["tekst"]])
			anders[int(q["w"])] = true
			wie[int(q["wie"])] = true
			waar(int(q["w"]) >= (20 if band == 4 else 100) and int(q["w"]) <= (99 if band == 4 else 990),
				"%s: %d past bij de groep" % [wat, int(q["w"])])
			var d := str(q["tekst"]).split(" ")
			if d.size() == 3:
				var t := 10 if band == 4 else 100
				if d[1] == "+":
					waar(int(d[0]) % t + int(d[2]) % t >= t, "%s: %s gaat over het tiental" % [wat, q["tekst"]])
				elif d[1] == "−":
					waar(int(d[0]) % t < int(d[2]) % t, "%s: %s gaat over het tiental" % [wat, q["tekst"]])
		gelijk(anders.size(), 4, "%s: vier verschillende getallen" % wat)
		gelijk(wie.size(), 4, "%s: vier verschillende dieren" % wat)
		var rij := UitstapBeurt.volgorde(rz)
		waar(str(rij) != str(rz.map(func(q): return int(q["w"]))), "%s: niet al op volgorde" % wat)
		for i in 3:
			gelijk(int(b["vragen"][i]["goed"]), int(rij[i]), "%s: vraag %d vraagt het laagste van wie er nog is" % [wat, i])
		waar(int(rij[1]) - int(rij[0]) <= (16 if band == 4 else 95), "%s: het laagste ligt niet ver onder de rest (%s)" % [wat, str(rij)]))

func test_geen_soort_en_geen_plek_is_meestal_goed() -> void:
	for band in [4, 5]:
		for i in 3:
			var soort := {}
			var plek := {}
			var totaal := 0
			for n in range(1, 9):
				for dag in range(1, 61):
					for nr in 3:
						var b := beurt(n, band, dag, nr)
						var over: Array = (b["reizigers"] as Array).filter(func(q): return int(q["w"]) >= int(b["vragen"][i]["goed"]))
						for j in over.size():
							if int(over[j]["w"]) == int(b["vragen"][i]["goed"]):
								soort[over[j]["soort"]] = int(soort.get(over[j]["soort"], 0)) + 1
								plek[j] = int(plek.get(j, 0)) + 1
						totaal += 1
			for j in 4 - i:
				var d := float(plek.get(j, 0)) / float(totaal) * float(4 - i)
				waar(d > 0.7 and d < 1.35, "groep %d vraag %d: plek %d is niet meestal of nooit goed (%s)" % [band, i, j, str(plek)])
			for s in soort:
				waar(float(soort[s]) / float(totaal) <= 0.55, "groep %d vraag %d: %s is niet meestal het laagste (%s)" % [band, i, s, str(soort)])

# ---------------------------------------------------------------- het plaatje

func test_een_plaatje_boven_een_deur_blijft_donker_tot_het_dier_er_is() -> void:
	op()
	wereld(5, 4)
	waar(Games.start(spel()), "het spel start")
	var g := draait()
	for i in 3:
		waar(await tot_vraag(i), "vraag %d" % i)
		await beelden(2)
		var b := g.bord() as UitstapBord
		var rij := UitstapBeurt.volgorde(g.B["reizigers"])
		gelijk(str(b.platen()), str(rij.slice(0, i)), "vraag %d: alleen wie er al uit is staat boven een deur" % i)
		gelijk(b.binnen().size(), 4 - i, "vraag %d: de rest staat nog in de lift" % i)
		await antwoord_mis(g, g.vraag())
		gelijk(str(b.platen()), str(rij.slice(0, i)), "vraag %d: een misser verklapt niets" % i)
		await wacht(Ui.MIS_PAUZE + 0.25)
		await antwoord_goed(g, g.vraag())
	waar(await tot_vraag(-1), "de beurt is af")
	await beelden(2)
	gelijk(str((g.bord() as UitstapBord).platen()), str(UitstapBeurt.volgorde(g.B["reizigers"])), "aan het eind staan ze op volgorde")
	af()

func test_de_bel_is_vrij_spelen() -> void:
	op()
	wereld(4, 4)
	waar(Games.start(spel()), "het spel start")
	waar(await tot_vraag(0), "de vraag")
	await beelden(2)
	var g := draait()
	Reken.voor_test()
	var voor: Dictionary = Reken.totaal().duplicate()
	var was := gezien(g)
	waar(g.bord().proef_tik("bel"), "er is een bel")
	gelijk(int(Reken.totaal()["spel"]), int(voor["spel"]) + 1, "de bel telt als spelen")
	gelijk(int(Reken.totaal()["reken"]), int(voor["reken"]), "en niet als rekenen")
	gelijk(int(stand()["missers"]), 0, "het is geen misser")
	gelijk(gezien(g), was, "en de vraag blijft")
	af()

func test_wie_er_in_de_lift_staat() -> void:
	for n in [1, 3, 8]:
		op()
		wereld(n, 4)
		waar(Games.start(spel()), "het spel start")
		await tot_vraag(0)
		var g := draait()
		var wie: Array = g.call("passagiers")
		var piccolo := wie.filter(func(q): return q.has("pak"))
		gelijk(wie.size(), 4, "%d gasten: vier dieren" % n)
		gelijk(piccolo.size(), maxi(0, 4 - n), "%d gasten: de piccolo's vullen aan" % n)
		waar(wie.any(func(q): return str(q["kind"]) == str(State.gast_van(g.gast_id())["kind"]) and not q.has("pak")),
			"%d gasten: het dier van de beurt is erbij" % n)
		af()

## The numbers of the sum are at least 18 units high on both S23 screens, also the
## widest ones of band 5, and stand inside their tag.
func test_de_kaartjes_zijn_te_lezen() -> void:
	var b := UitstapBord.new()
	for maat in [Vector2(352, 446), Vector2(352, 565), Vector2(472, 440), Vector2(707, 240)]:
		b.size = maat
		for band in [4, 5]:
			for dag in range(1, 61):
				b.zet({"beurt": beurt(8, band, dag, 0), "stap": 0, "fase": "vraag"})
				var m := b.maten()
				var l := b.kaart_letter(m)
				waar(l >= 18.0, "%s groep %d dag %d: de letter is %d" % [str(maat), band, dag, int(l)])
				for q in b.reizigers():
					waar(b.tekst_breed(str(q["tekst"]), l) <= b.kaart_vak(m, 100.0).size.x - 4.0,
						"%s: %s past op zijn kaartje" % [str(maat), q["tekst"]])
	b.free()

## Lying, the card of the question lies under the picture: it hung over the number
## tags, half of the sum behind it.
func test_liggend_ligt_de_kaart_niet_over_de_kaartjes() -> void:
	for kader in [Vector2(1000, 648), Vector2(740, 300), Vector2(478, 290)]:
		op(kader)
		wereld(5, 4)
		waar(Games.start(spel()), "%s: start" % str(kader))
		var g := draait()
		for i in 2:
			waar(await tot_vraag(i), "%s vraag %d" % [str(kader), i])
			await beelden(5)
			var d := Hits.debug()
			var k: Rect2 = d["uitstap_kaart"]["rect"]
			var r: Rect2 = d["uitstap_bord"]["rect"]
			waar(k.position.y >= r.end.y, "%s vraag %d: de kaart ligt eronder (%s, %s)" % [str(kader), i, str(k), str(r)])
			waar(Rect2(Vector2.ZERO, kader).encloses(k), "%s vraag %d: en in beeld" % [str(kader), i])
			await antwoord_goed(g, g.vraag())
		af()
