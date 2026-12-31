extends BordProef
## Het peilglas (`games/peilglas`): the exam of every tall game (`tests/bordproef.gd`) and
## what only this game has to prove.

func spel() -> String:
	return "peilglas"

func beurt(n: int, band: int, dag: int, nr: int) -> Dictionary:
	return PeilglasBeurt.maak(n, band, dag, nr)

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

# --------------------------------------------------------------- de sommen

## The three answers, worked out again from what the child sees: the sign, the
## marks and what a full glass holds.  Each has exactly one right mark.
func test_de_som_klopt_met_wat_je_ziet() -> void:
	var breuken := {4: {}, 5: {}}
	var rond := {4: 0, 5: 0}
	var tel := {4: 0, 5: 0}
	elke_beurt(func(b: Dictionary, n: int, band: int, dag: int, nr: int) -> void:
		var wat := "groep %d, %d gasten, dag %d, beurt %d" % [band, n, dag, nr]
		var t: int = b["t"]
		var d: int = b["d"]
		var vol: int = b["vol"]
		breuken[band]["%d/%d" % [t, d]] = true
		tel[band] += 1
		if vol % (20 if band == 4 else 100) == 0:
			rond[band] += 1
		waar(t >= 1 and t < d, "%s: een echte breuk" % wat)
		var raak: Array = []
		for k in range(0, int(b["m1"]) + 1):
			if k * d == t * int(b["m1"]):
				raak.append(k)
		gelijk(str(raak), str([int(b["vragen"][0]["goed"])]), "%s: één streepje is %d/%d" % [wat, t, d])
		gelijk(int(b["vragen"][1]["goed"]) * d, vol * t, "%s: %d/%d van %d" % [wat, t, d, vol])
		raak = []
		for k in range(0, int(b["m2"]) + 1):
			if k * vol == int(b["doel"]) * int(b["m2"]):
				raak.append(k)
		gelijk(str(raak), str([int(b["vragen"][2]["goed"])]), "%s: één streepje is %d liter" % [wat, b["doel"]])
		waar(vol % d == 0 and vol % int(b["m2"]) == 0, "%s: elk deel is heel" % wat)
		for deel in [[vol / d, d], [vol / int(b["m2"]), int(b["m2"])]]:
			var een := int(deel[0])
			waar(een <= 12 or een % 10 == 0 or int(deel[1]) <= 4 if band == 4
				else een % 10 == 0 or (een % 5 == 0 and een < 50) or een in [75, 125],
				"%s: %d : %d = %d is uit te rekenen" % [wat, vol, deel[1], een])
		waar(int(b["m1"]) != int(b["m2"]), "%s: het tweede glas heeft andere streepjes" % wat)
		waar(int(b["vragen"][0]["goed"]) != int(b["vragen"][2]["goed"]), "%s: en een andere plek" % wat)
		waar(int(b["doel"]) != int(b["vragen"][1]["goed"]), "%s: en een ander getal" % wat)
		waar(maxi(int(b["m1"]), int(b["m2"])) <= 8, "%s: hooguit acht streepjes" % wat)
		waar(vol <= (100 if band == 4 else 1000), "%s: %d past bij de groep" % [wat, vol])
		waar((b["vragen"][1]["liever"] as Array).size() >= 2, "%s: afleiders" % wat))
	for f in ["1/2", "1/4", "3/4"]:
		waar(breuken[4].has(f), "groep 4 krijgt %s" % f)
	gelijk(breuken[4].size(), 3, "en niets anders")
	for f in ["1/3", "2/3", "2/5", "3/5", "4/5", "3/8", "5/8", "7/8"]:
		waar(breuken[5].has(f), "groep 5 krijgt %s" % f)
	for band in [4, 5]:
		waar(float(rond[band]) >= 0.5 * float(tel[band]), "groep %d: meestal een rond vol glas (%d van %d)"
			% [band, rond[band], tel[band]])

func test_meer_gasten_een_groter_glas() -> void:
	for band in [4, 5]:
		var som := [0.0, 0.0]
		for dag in range(1, 61):
			som[0] += float(beurt(1, band, dag, 0)["vol"])
			som[1] += float(beurt(8, band, dag, 0)["vol"])
		waar(som[1] > som[0] * 1.5, "groep %d: 8 gasten vragen een groter glas dan 1 (%d, %d)" % [band, som[1] / 60, som[0] / 60])

# ------------------------------------------------------------- het plaatje

## Nothing the board is given before the answer says which mark it is.
func test_het_plaatje_verklapt_niets() -> void:
	op()
	wereld(6, 4)
	waar(Games.start(spel()), "het spel start")
	var g := draait()
	waar(await tot_vraag(0), "vraag 0")
	await beelden(3)
	var q := g.bord_params()
	gelijk(int(q["peil"]), 0, "het glas is leeg")
	for k in ["goed", "vol", "liter", "beurt", "vragen"]:
		waar(not q.has(k), "%s staat niet in het plaatje" % k)
	gelijk(str(q["label"]), "", "geen getal bij het water")
	gelijk(g.bord().doelen().size(), int(g.B["m1"]), "elk streepje is even goed te raken")
	await antwoord_goed(g, g.vraag())
	waar(await tot_vraag(1), "vraag 1")
	q = g.bord_params()
	gelijk(int(q["peil"]), int(g.B["vragen"][0]["goed"]), "het water staat waar het kind het zette")
	gelijk(str(q["label"]), "? liter", "hoeveel liter is de vraag")
	kies(g.vraag()["goed"])
	waar(await tot_vraag(2), "vraag 2")
	q = g.bord_params()
	gelijk(int(q["peil"]), 0, "een nieuw, leeg glas")
	gelijk(int(q["m"]), int(g.B["m2"]), "met andere streepjes")
	gelijk(str(q["label"]), "", "en geen getal bij het water")
	af()

## The sign may not lie behind the animal: on a small phone on its side the cat stood
## in front of the 2 of 1/2.
func test_het_dier_staat_niet_voor_het_bordje() -> void:
	var b := PeilglasBord.new()
	for m in [4, 8]:
		b.zet({"m": m, "stap": 1, "fase": "vraag"})
		for maat in [Vector2(465, 165), Vector2(465, 230), Vector2(540, 170), Vector2(700, 170), Vector2(700, 285), Vector2(960, 440),
				Vector2(352, 310), Vector2(352, 414), Vector2(352, 446), Vector2(352, 565), Vector2(472, 310), Vector2(472, 440)]:
			var q := b.maten(Rect2(Vector2.ZERO, maat))
			var h := float(q["dier_h"])
			var dier := Rect2((q["dier"] as Vector2) - Vector2(h * 0.55, h), Vector2(h * 1.1, h))
			var bord_: Rect2 = q["bord"]
			waar(not bord_.grow(-1.0).intersects(dier), "%s: het bordje staat vrij (%s, %s)" % [str(maat), str(bord_), str(dier)])
			waar(Rect2(Vector2.ZERO, maat).encloses(bord_), "%s: en in beeld (%s)" % [str(maat), str(bord_)])
			waar(not bord_.intersects(q["glas"]), "%s: en naast het glas" % str(maat))
	b.free()

## The finger: the water comes along from mark to mark, only letting go answers,
## and back at the bottom it is no answer at all.
func test_schuiven_en_terug() -> void:
	op()
	wereld(5, 4)
	waar(Games.start(spel()), "het spel start")
	var g := draait()
	waar(await tot_vraag(0), "vraag 0")
	await beelden(3)
	var b := g.bord() as PeilglasBord
	var q := b.maten(b.vak())
	var x: float = (q["glas"] as Rect2).get_center().x
	var goed := int(g.vraag()["goed"])
	var mis_ := 1 if goed != 1 else 2
	b.druk(Vector2(x, b._y(0, q)))
	for k in range(1, int(q["m"]) + 1):
		b.sleep(Vector2(x, b._y(k, q)))
		gelijk(b._hand, k, "het water staat bij streepje %d" % k)
	gelijk(int(stand()["pog"]), 0, "schuiven is nog geen antwoord")
	b.sleep(Vector2(x, b._y(0, q)))
	b.laat_los(Vector2(x, b._y(0, q)))
	gelijk(int(stand()["pog"]), 0, "onderin loslaten is geen misser")
	gelijk(str(stand()["fase"]), "vraag", "en geen antwoord")
	waar(b.proef_schuif("water", Vector2(x, b._y(0, q)), Vector2(x, b._y(mis_, q))), "het water is vast te pakken")
	gelijk(int(stand()["pog"]), 1, "bij een ander streepje loslaten wel")
	await wacht(Ui.MIS_PAUZE + 0.25)
	gelijk(b._toon, 0.0, "het water is weggelopen")
	# a finger that is off by a third of a part still means that mark
	var y := b._y(goed, q) + float(q["stap"]) * 0.33
	b.druk(Vector2(x, y))
	b.laat_los(Vector2(x, y))
	gelijk(str(stand()["fase"]), "feest", "een tik bij het goede streepje is goed")
	af()

## Lying, the card stands under the picture, not over the glass.
func test_liggend_ligt_de_kaart_onder_het_plaatje() -> void:
	for kader in [Vector2(1000, 648), Vector2(740, 340)]:
		op(kader)
		wereld(4, 4)
		waar(Games.start(spel()), "het spel start")
		await tot_vraag(0)
		await beelden(5)
		var d := Hits.debug()
		var k: Rect2 = d["peilglas_kaart"]["rect"]
		var p: Rect2 = d["peilglas_bord"]["rect"]
		waar(k.position.y >= p.end.y, "%s: de kaart ligt eronder (%s, %s)" % [str(kader), str(k), str(p)])
		waar(Rect2(Vector2.ZERO, kader).encloses(k), "%s: en in beeld" % str(kader))
		af()

## The films, with everything moving: every picture of a whole turn is drawn
## without an error, and the turn ends as it does in reduced motion.
func test_de_film_met_beweging() -> void:
	op()
	wereld(5, 4)
	Ui.zet_rust_modus(false)
	var aan := World.sfeer.aan
	World.sfeer.aan = true
	for gast in State.s["gasten"]:
		World.zet(str(gast["id"]), "aquarium", 64.0, 56.0, {})
	waar(Games.start(spel()), "het spel start")
	var g := draait()
	waar(await tot_vraag(0), "vraag 0")
	await beelden(3)
	await antwoord_mis(g, g.vraag())
	gelijk(str(g._film["soort"]), "mis", "het water loopt zo weer weg")
	await wacht(Ui.MIS_PAUZE + 0.25)
	waar((g._film as Dictionary).is_empty(), "en is weg")
	await antwoord_goed(g, g.vraag())
	waar(await tot_vraag(1), "vraag 1")
	kies(g.vraag()["goed"])
	waar(await tot_vraag(2), "vraag 2")
	await beelden(3)
	await antwoord_goed(g, g.vraag())
	waar(await tot_vraag(-1), "de beurt is af")
	waar(bool(g.bord_params().get("schildpad", false)), "de schildpad zwemt erbij")
	gelijk((g.bord_params()["vis_in"] as Array).size(), 3, "met drie vissen")
	World.sfeer.aan = aan
	af()
