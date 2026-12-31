extends BordProef
## Het mozaïek (`games/mozaiek`): the exam of every tall game (`tests/bordproef.gd`) and
## what only this game has to prove.

const Beurt := preload("res://games/mozaiek/beurt.gd")

func spel() -> String:
	return "mozaiek"

func beurt(n: int, band: int, dag: int, nr: int) -> Dictionary:
	return MozaiekBeurt.maak(n, band, dag, nr)

## The first place that is really a try: a frame of 2 × 2 or less is no answer at all.
func antwoord_mis(g: BordSpel, v: Dictionary) -> void:
	for d in g.bord().doelen():
		if not BordSpel.is_juist(v, d["waarde"]) and not Beurt.te_klein(str(d["waarde"])):
			g.bord().proef_tik(str(d["id"]))
			return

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

# ------------------------------------------------------------------ de sommen

## Of the 35 places one to three are right, never the shell's row or column alone;
## the second wall is always the larger; groep 5 asks ten times the tiles in stones, or
## a product that no side of the wall can hold.
func test_de_rechthoeken() -> void:
	elke_beurt(func(b: Dictionary, n: int, band: int, dag: int, nr: int) -> void:
		var wat := "groep %d, %d gasten, dag %d, beurt %d" % [band, n, dag, nr]
		var v: Array = b["vragen"]
		gelijk(v.size(), 2, "%s: twee muren" % wat)
		waar(int(v[0]["t"]) < int(v[1]["t"]), "%s: de tweede muur is groter" % wat)
		for q in v:
			var t := int(q["t"])
			waar(t >= 12 and t <= 35, "%s: %d tegels past bij eind groep 4" % [wat, t])
			var goed := 0
			for a in range(1, 6):
				for h in range(1, 8):
					var vorm := "%dx%d" % [a, h]
					var past: bool = BordSpel.is_juist(q, vorm)
					gelijk(past, a * h == t, "%s: %s voor %d" % [wat, vorm, t])
					if past:
						goed += 1
						waar(a >= 2 and h >= 3, "%s: %s is echt een rechthoek" % [wat, vorm])
			waar(goed >= 1 and goed <= 3, "%s: een tot drie goede plekken (%d)" % [wat, goed])
			waar(BordSpel.is_juist(q, q["goed"]), "%s: het voorbeeld klopt zelf" % wat)
			for mis in ["weg", "eend", "", "0x0", "4x", "7x4x1"]:
				waar(not BordSpel.is_juist(q, mis), "%s: '%s' is geen rechthoek" % [wat, mis])
			gelijk(int(q["per"]), 10 if band == 5 and not str(q["op"]).contains("×") else 1, "%s: stenen in een tegel" % wat)
			gelijk(str(q["zin"]).ends_with("stenen?"), int(q["per"]) == 10, "%s: de zin zegt waarin de krat telt (%s)" % [wat, q["zin"]])
			gelijk(int(q["per"]), int(v[0]["per"]), "%s: de twee muren van een beurt zijn van een soort" % wat)
			if int(q["per"]) == 10:
				gelijk(int(q["op"]), t * 10, "%s: het getal van de krat telt stenen" % wat)
			elif band == 5:
				var p: PackedStringArray = str(q["op"]).split(" × ")
				gelijk(int(p[0]) * int(p[1]), t, "%s: het product van de krat" % wat)
				waar(not BordSpel.is_juist(q, "%sx%s" % [p[0], p[1]]) and not BordSpel.is_juist(q, "%sx%s" % [p[1], p[0]]),
					"%s: %s past zelf niet op de muur" % [wat, q["op"]])
			else:
				gelijk(str(q["op"]), str(t), "%s: het getal van de krat" % wat))

## More guests, more tiles (the one scale rule).
func test_meer_gasten_meer_tegels() -> void:
	for band in [4, 5]:
		var som := {}
		for n in [1, 8]:
			som[n] = 0
			for dag in range(1, 61):
				for q in beurt(n, band, dag, 0)["vragen"]:
					som[n] += int(q["t"])
		waar(int(som[8]) > int(som[1]) * 1.1, "groep %d: 8 gasten leggen meer dan 1 (%s)" % [band, str(som)])

## Groep 5: the two kinds of crate take turns, by the turn and by the day.
func test_groep_5_wisselt_stenen_en_producten() -> void:
	for n in range(1, 9):
		for k in 40:
			var nu := int(beurt(n, 5, 1 + k, k)["vragen"][0]["per"])
			waar(int(beurt(n, 5, 1 + k, k + 1)["vragen"][0]["per"]) != nu, "%d gasten, beurt %d: de volgende is van de andere soort" % [n, k])
			waar(int(beurt(n, 5, 2 + k, k + 1)["vragen"][0]["per"]) != nu, "%d gasten, dag %d: morgen ook" % [n, k + 1])

## The next turn and the turn of tomorrow (`nr` counts on) lay other walls: 28 today
## and 28 again tomorrow is a thing to remember, not a sum.
func test_niet_steeds_dezelfde_muur() -> void:
	for band in [4, 5]:
		var weer := 0
		var totaal := 0
		for n in range(1, 9):
			for k in range(0, 60):
				var nu: Array = beurt(n, band, 1 + k, k)["vragen"].map(func(q): return int(q["t"]))
				for straks in [beurt(n, band, 1 + k, k + 1), beurt(n, band, 2 + k, k + 1)]:
					totaal += 1
					weer += int((straks["vragen"] as Array).any(func(q): return nu.has(int(q["t"]))))
		# groep 5 has only four or five sizes in a hotel (`TELAAT`)
		var hoogstens := 0.1 if band == 4 else 0.25
		waar(float(weer) <= hoogstens * float(totaal), "groep %d: %d van de %d keer een muur opnieuw" % [band, weer, totaal])

# ------------------------------------------------------------------ de vinger

func _start(n := 5, band := 4) -> BordSpel:
	op()
	wereld(n, band)
	waar(Games.start(spel()), "het spel start")
	waar(await tot_vraag(0), "de eerste muur")
	await beelden(3)
	return draait()

func _vak(g: BordSpel, id: String) -> Rect2:
	for d in g.bord().doelen():
		if str(d["id"]) == id:
			return d["vak"]
	return Rect2()

## The act: from the shell to the opposite corner, and let go.
func test_slepen_van_de_schelp() -> void:
	var g := await _start()
	var goed := str(g.vraag()["goed"])
	var gezien_kader: Array = []
	g.bord().geschoven.connect(func(_id: String, w, _klaar: bool) -> void: gezien_kader.append(str(w)))
	var voor: Dictionary = Reken.beurt()
	waar(g.bord().proef_schuif("muur", _vak(g, "1x1").get_center(), _vak(g, goed).get_center()), "het kader is te pakken")
	gelijk(gezien_kader.front(), "1x1", "het begint bij de schelp")
	gelijk(gezien_kader.back(), goed, "en eindigt onder de vinger")
	gelijk(g.fase(), "feest", "losgelaten op %s: goed" % goed)
	gelijk(int(Reken.beurt()["reken"]), int(voor["reken"]) + 1, "de hele sleep is een rekendaad")
	af()

## Let go beside the wall: nothing happened, not even a miss; the next try counts.
func test_loslaten_naast_de_muur_is_niets() -> void:
	var g := await _start()
	var muur: Rect2 = g.bord()._grepen(g.bord().vak())[0]["vak"]
	var voor: Dictionary = Reken.beurt().duplicate()
	g.bord().proef_schuif("muur", _vak(g, "1x1").get_center(), muur.end + Vector2(40, 10))
	gelijk(g.fase(), "vraag", "nog steeds de vraag")
	gelijk(int(stand()["missers"]), 0, "geen misser")
	gelijk(str(Reken.beurt()), str(voor), "en geen tik geteld")
	gelijk(str(g.bord_params()["kader"]), "", "het kader is terug bij de schelp")
	await antwoord_goed(g, g.vraag())
	gelijk(g.fase(), "feest", "daarna telt het gewoon")
	af()

## A child taps the shining knob first, just to see: that is no answer.
func test_een_tik_op_de_knop_is_niets() -> void:
	var g := await _start()
	for id in ["1x1", "2x1", "1x2", "2x2"]:
		g.bord().proef_tik(id)
		gelijk(int(stand()["missers"]), 0, "%s: geen misser" % id)
		gelijk(g.fase(), "vraag", "%s: nog steeds de vraag" % id)
	g.bord().proef_tik("3x1")
	gelijk(int(stand()["missers"]), 1, "drie op een rij is wel een antwoord")
	af()

## 4 × 5 and 5 × 4 are both right, and what is laid is what the child made.
func test_beide_kanten_zijn_goed() -> void:
	var g := await _start()
	g.B["vragen"][0]["t"] = 20
	g.B["vragen"][0]["juist"] = func(w) -> bool: return Beurt.past(str(w), 20)
	g.B["vragen"][0]["goed"] = "4x5"
	waar(g.bord().proef_tik("5x4"), "tik op 5 bij 4")
	gelijk(g.fase(), "feest", "ook goed")
	await wacht(BordSpel.SOM_S + 0.2)
	gelijk(str(State.spel_data(spel())["stand"]["muren"][0][0]), "5x4", "zo ligt het er")
	af()

## The picture is told the crate's number and the child's own frame, nothing else.
func test_het_plaatje_weet_het_antwoord_niet() -> void:
	var g := await _start(6, 5)
	var p := g.bord_params()
	gelijk(int(p["per"]), int(g.vraag()["per"]), "wel hoeveel stenen een tegel heeft")
	for k in ["beurt", "goed", "t", "juist"]:
		waar(not p.has(k), "geen '%s' in het plaatje" % k)
	waar((p["film"] as Dictionary).is_empty(), "geen film voor het antwoord")
	waar((p["muren"] as Array).is_empty(), "en geen muur")
	af()

## R1 with the real rekenwacht: a turn without a miss, everything tapped that is not
## maths (the duck, on both walls), is still at least one maths act more than play.
func test_rekenaandeel() -> void:
	for geval in [[1, 4], [8, 4], [1, 5], [8, 5]]:
		var g := await _start(geval[0], geval[1])
		for i in 2:
			waar(await tot_vraag(i), "muur %d" % i)
			await beelden(2)
			g.bord().proef_tik("eend")
			await antwoord_goed(g, g.vraag())
		waar(await tot_vraag(-1), "de beurt is af")
		var b := Reken.beurt()
		var r := int(b["reken"])
		var s := int(b["spel"])
		waar(r >= s + 1, "groep %d, %d gasten: rekenen %d, spelen %d" % [geval[1], geval[0], r, s])
		gelijk(s, 1, "de eend heeft een keer gepiept")
		gelijk(int(b["goed"]), 2, "twee goede antwoorden")
		af()

## The duck squeaks once a turn: play, never an answer.
func test_de_eend_is_spelen() -> void:
	var g := await _start()
	var voor: Dictionary = Reken.beurt().duplicate()
	for _i in 4:
		g.bord().proef_tik("eend")
	gelijk(int(Reken.beurt()["spel"]), int(voor["spel"]) + 1, "een keer spelen, hoe vaak je ook tikt")
	gelijk(int(Reken.beurt()["reken"]), int(voor["reken"]), "en geen rekenen")
	gelijk(int(stand()["missers"]), 0, "geen misser")
	af()

## Gone in the middle of the film: the same rectangle and the same animal again.
func test_het_feest_komt_terug() -> void:
	var g := await _start()
	await antwoord_goed(g, g.vraag())
	await wacht(BordSpel.SOM_S + 0.3)
	var muren := str(stand()["muren"])
	Games.stop()
	State.s = JSON.parse_string(JSON.stringify(State.s))
	World.sync(State.s["gasten"])
	waar(Games.start(spel()), "weer open")
	waar(await tot_vraag(1), "het feest loopt af en de tweede muur komt")
	gelijk(str(stand()["muren"]), muren, "dezelfde muur")
	af()

## The sum in stones: rows times the stones in a row, also at the end.
func test_de_som_in_stenen() -> void:
	var dag := 1
	while int(beurt(6, 5, dag, 0)["vragen"][0]["per"]) != 10:
		dag += 1
	op()
	wereld(6, 5, dag)
	waar(Games.start(spel()), "het spel start")
	waar(await tot_vraag(0), "de eerste muur")
	await beelden(3)
	var g := draait()
	var v := g.vraag()
	gelijk(str(g.bord_params()["op"]), str(int(v["t"]) * 10), "de krat telt stenen")
	var m := Beurt.maten(str(v["goed"]))
	await antwoord_goed(g, v)
	await wacht(BordSpel.SOM_S + 0.2)
	gelijk(str(State.spel_data(spel())["stand"]["muren"][0][2]), "%d × %d = %d" % [m.y, m.x * 10, int(v["t"]) * 10], "7 × 40 = 280")
	af()

# ------------------------------------------------------------------ het plaatje

## The wall lies whole in the picture on every size, its places finger-sized, the
## foot under or beside it.
func test_de_maten() -> void:
	var b := MozaiekBord.new()
	for per in [1, 10]:
		b.zet({"per": per, "fase": "vraag"})
		for m in [Vector2(352, 440), Vector2(352, 560), Vector2(472, 480), Vector2(472, 600), Vector2(984, 560),
				Vector2(724, 236), Vector2(660, 330), Vector2(1240, 640)]:
			var v := Rect2(Vector2.ZERO, m)
			var q := b.maat(v)
			var muur: Rect2 = q["muur"]
			var c: Vector2 = q["cel"]
			waar(v.encloses(muur.grow_individual(float(q["pil"]) - 1.0, 0, float(q["pil"]) - 1.0, 0)), "%s: de muur met zijn zuilen past (%s)" % [str(m), str(muur)])
			waar(c.x >= 44.0 and c.y >= 28.0, "%s: een plek is een vinger groot (%s)" % [str(m), str(c)])
			if per > 1:
				waar(muur.position.y >= 31.0, "%s: de balk draagt het bordje (%.0f)" % [str(m), muur.position.y])
			waar(v.grow(1.0).encloses(b.eend_vak(q)), "%s: de eend past" % str(m))
			waar(not muur.intersects(b.eend_vak(q)), "%s: de eend staat los van de muur" % str(m))
			if not q["staand"]:
				waar(b.krat_plaat(q, "2 × 10").end.y <= b.eend_vak(q).position.y + 4.5, "%s: het getal van de krat ligt niet over de eend" % str(m))
	b.free()

## Every animal in every rectangle it can get: a colour for every stone, its own
## colours in it, its mouth inside the wall — and not the same a moment later.
func test_de_dieren() -> void:
	for a in range(2, 6):
		for h in range(3, 8):
			if a * h < 12:
				continue
			var vorm := "%dx%d" % [a, h]
			for soort in Beurt.beesten(vorm):
				for t in [0.0, 0.7, 2.3]:
					var beest := MozaiekBeest.maak(soort, a * 6, h * 5, t, t > 1.0)
					gelijk(beest.k.size(), a * 6 * h * 5, "%s %s: elk steentje" % [soort, vorm])
					waar(Rect2(0, 0, beest.w, beest.h).has_point(beest.mond), "%s %s: zijn mond ligt op de muur (%s)" % [soort, vorm, str(beest.mond)])
					var zwart := 0
					for kl in beest.k:
						if kl == MozaiekBeest.ZWART:
							zwart += 1
					waar(zwart >= 2, "%s %s: het kijkt je aan (%d)" % [soort, vorm, zwart])
				waar(MozaiekBeest.maak(soort, a * 6, h * 5, 0.0).k != MozaiekBeest.maak(soort, a * 6, h * 5, 0.5).k,
					"%s %s: het leeft" % [soort, vorm])
	gelijk(Beurt.beest("4x4", 0, "vis") != "vis", true, "nooit twee keer hetzelfde dier")
