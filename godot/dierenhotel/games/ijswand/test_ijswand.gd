extends BordProef
## De ijswand (`games/ijswand`): the exam of every tall game (`tests/bordproef.gd`) and
## what only this game has to prove — the four rows are ONE question of four judged taps, so
## every row has to keep R1 and R2 by itself; the last hold is written.

const RIJEN := IjswandBeurt.RIJEN
const KIES := IjswandBeurt.KIES

func spel() -> String:
	return "ijswand"

func beurt(n: int, band: int, dag: int, nr: int) -> Dictionary:
	return IjswandBeurt.maak(n, band, dag, nr)

## The right act of the question: the right hold of every row that is left, or the number
## of the last one.
func antwoord_goed(g: BordSpel, v: Dictionary) -> void:
	if str(v["soort"]) == "getal":
		super(g, v)
		return
	for i in range(int(g.call("rij")), KIES):
		await _tik_goed(g)

## From wherever he hangs up to the summit.
func _naar_boven(g: BordSpel) -> void:
	if g.stap() == 0:
		await antwoord_goed(g, g.vraag())
	waar(await tot_vraag(1), "het lege blok")
	await beelden(3)
	await antwoord_goed(g, g.vraag())

func _tik_goed(g: BordSpel) -> void:
	await _mag(g)
	var kol := int(g.B["rijen"][int(g.call("rij"))]["kol"])
	waar(g.bord().proef_tik("greep%d" % kol), "greep %d is er" % kol)

func _tik_mis(g: BordSpel, welke := 1) -> void:
	await _mag(g)
	g.bord().proef_tik("greep%d" % ((int(g.B["rijen"][int(g.call("rij"))]["kol"]) + welke) % 3))

func _mag(g: BordSpel) -> void:
	var t0 := Time.get_ticks_msec()
	while is_instance_valid(g) and not g.mag_tikken() and Time.get_ticks_msec() - t0 < 6000:
		await (Engine.get_main_loop() as SceneTree).process_frame
	waar(is_instance_valid(g) and g.mag_tikken(), "er mag weer getikt worden")

func _start(n: int, band: int, dag := 2) -> BordSpel:
	op()
	wereld(n, band, dag)
	waar(Games.start(spel()), "het spel start")
	waar(await tot_vraag(0), "de vraag komt")
	await beelden(3)
	return draait()

# ------------------------------------------------------------- het examen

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

# ------------------------------------------------------------ de getallen

func test_in_elke_rij_draagt_er_precies_een() -> void:
	var toppen := {4: {}, 5: {}}
	var plek := {4: [0, 0, 0], 5: [0, 0, 0]}
	var rang := {4: [0, 0, 0], 5: [0, 0, 0]}
	elke_beurt(func(b: Dictionary, n: int, band: int, dag: int, nr: int) -> void:
		var wat := "groep %d, %d gasten, dag %d, beurt %d" % [band, n, dag, nr]
		var t := int(b["t"])
		waar(t >= 6 and t <= 9, "%s: tafel %d" % [wat, t])
		gelijk((b["rijen"] as Array).size(), RIJEN, "%s: vijf rijen" % wat)
		var vorige := 0
		var kol := [0, 0, 0]
		var rg := [0, 0, 0]
		for i in RIJEN:
			var goed := int(b["rijen"][i]["goed"])
			var k := int(b["rijen"][i]["kol"])
			waar(goed > vorige, "%s: de getallen worden groter (%d na %d)" % [wat, goed, vorige])
			vorige = goed
			waar(goed <= (100 if band == 4 else 1000), "%s: %d past bij de groep" % [wat, goed])
			waar(band == 4 or goed > 10 * t, "%s: %d ligt voorbij tien keer" % [wat, goed])
			if i == RIJEN - 1:
				# the written one: a real product, never the gift of ten times, and alone
				var v: Dictionary = b["vragen"][1]
				var keer := int(b["rijen"][i]["keer"])
				gelijk(int(v["goed"]), goed, "%s: het lege blok is de tweede vraag" % wat)
				gelijk(str(v["som"]), ("%d × %d = __" % [t, keer]) if band == 5 else ("%d × %d = __" % [keer, t]), "%s: zijn som" % wat)
				waar(keer in ([7, 8, 9] if band == 4 else [60, 70, 80, 90]), "%s: %d keer moet je weten" % [wat, keer])
				waar((v["liever"] as Array).size() >= 3, "%s: echte vergissingen (%s)" % [wat, str(v["liever"])])
				gelijk(k, 1, "%s: hij hangt alleen, in het midden" % wat)
				(toppen[band] as Dictionary)[str(v["som"])] = true
				continue
			var gezien := {}
			for wissel in 3:
				var g: Array = IjswandBeurt.greep_getallen(b, i, wissel)
				var draagt := 0
				var even := false
				for j in 3:
					waar(int(g[j]) > 0, "%s: %s zijn gewone getallen" % [wat, str(g)])
					if IjswandBeurt.in_tafel(t, g[j]):
						draagt += 1
						gelijk(j, k, "%s rij %d: het goede hangt op zijn plek" % [wat, i])
					else:
						even = even or int(g[j]) % 2 == 0
						waar(not gezien.has(g[j]), "%s rij %d: na een dutje nieuwe getallen (%s)" % [wat, i, str(g)])
						gezien[g[j]] = true
				gelijk(draagt, 1, "%s rij %d: precies een in de tafel van %d (%s)" % [wat, i, t, str(g)])
				waar(t % 2 == 1 or even, "%s rij %d: even of oneven verraadt niets (%s)" % [wat, i, str(g)])
				if wissel == 0:
					kol[k] += 1
					plek[band][k] += 1
					var kleiner := 0
					for q in g:
						kleiner += 1 if int(q) < goed else 0
					rg[kleiner] += 1
					rang[band][kleiner] += 1
		for j in 3:
			waar(kol[j] >= 1 and kol[j] <= 2, "%s: links, midden en rechts dragen (%s)" % [wat, str(kol)])
			waar(rg[j] >= 1 and rg[j] <= 2, "%s: de kleinste, de middelste en de grootste (%s)" % [wat, str(rg)]))
	gelijk((toppen[4] as Dictionary).size(), 12, "groep 4: elke tafel van 6 tot 9 met 7, 8 en 9")
	gelijk((toppen[5] as Dictionary).size(), 16, "groep 5: ... en met 60, 70, 80 en 90")
	for band in [4, 5]:
		for lijst: Array in [plek[band], rang[band]]:
			var som: int = lijst[0] + lijst[1] + lijst[2]
			for j in 3:
				waar(lijst[j] > 0.29 * som and lijst[j] < 0.38 * som, "groep %d: eerlijk verdeeld (%s)" % [band, str(lijst)])

## Every next climb is the next table, whether he climbs once a day, twice, or four times on
## one day (2026-12-31: once a day with five guests it was 8, 6, 8, 6 for ever).
func test_elke_tafel_komt_langs() -> void:
	for band in [4, 5]:
		for n in range(1, 9):
			for per_dag in [1, 2, 4]:
				var gezien := {}
				for nr in 4:
					gezien[int(IjswandBeurt.maak(n, band, 1 + nr / per_dag, nr)["t"])] = true
				gelijk(gezien.size(), 4, "groep %d, %d gasten, %d per dag: vier klimmen, vier tafels" % [band, n, per_dag])

func test_het_plaatje_verraadt_niets() -> void:
	var g := await _start(5, 4)
	var p := g.bord_params()
	for sleutel in ["goed", "beurt", "rijen", "kol"]:
		waar(not JSON.stringify(p).contains("\"%s\"" % sleutel), "het plaatje kent geen %s" % sleutel)
	gelijk(p["gehaald"], [], "nog niets gehaald")
	gelijk((p["getallen"] as Array).size(), 3, "alleen de rij die hij kan pakken heeft getallen")
	af()

# ------------------------------------------------------ vijf rijen, een vraag

## R2 in every row and at the last hold: a miss keeps the question and its numbers, and
## nothing comes in.  R1: five maths acts and one per miss, and icicles can never overtake them.
func test_elke_rij_is_een_vraag() -> void:
	var g := await _start(5, 4)
	Reken.voor_test()
	var sterren := int(State.s["sterren"])
	for i in RIJEN:
		if i < KIES:
			await _mag(g)
		else:
			waar(await tot_vraag(1), "het lege blok")
			await beelden(3)
		gelijk(int(g.call("rij")), i, "rij %d" % i)
		var voor := gezien(g)
		if i < KIES:
			await _tik_mis(g)
		else:
			await antwoord_mis(g, g.vraag())
		gelijk(int(g.call("rij")), i, "een misser klimt niet")
		await wacht(Ui.MIS_PAUZE + 0.2)
		gelijk(gezien(g), voor, "rij %d: dezelfde vraag" % i)
		gelijk(int(State.s["sterren"]), sterren, "en nog geen ster")
		for k in 6:
			g.call("_op_ijspegel", k)
		if i < KIES:
			await _tik_goed(g)
		else:
			await antwoord_goed(g, g.vraag())
	waar(await tot_vraag(-1), "boven")
	gelijk(int(State.s["sterren"]), sterren + 1, "een ster")
	var r := Reken.beurt()
	gelijk(int(r["reken"]), 2 * RIJEN, "elke greep is rekenen")
	waar(int(r["spel"]) >= 1 and int(r["reken"]) >= int(r["spel"]) + 1, "R1 ook met de ijspegels (%s)" % str(r))
	af()

## R1 (`tests/test_rekenaandeel_alle.gd`): four holds and a written one against whatever
## the child taps beside them.
func test_rekenaandeel() -> void:
	for geval in [[1, 4], [8, 4], [1, 5], [8, 5]]:
		var g := await _start(geval[0], geval[1], 3)
		for k in 20:
			g.call("_op_ijspegel", k % 6)
		await _naar_boven(g)
		waar(await tot_vraag(-1), "de beurt is af")
		var r := int(Reken.beurt()["reken"])
		var s := int(Reken.beurt()["spel"])
		gelijk([r, s], [RIJEN, 4], "groep %d, %d gasten: vijf grepen, en van twintig ijspegels rinkelen er vier" % [geval[1], geval[0]])
		waar(r >= s + 1, "groep %d, %d gasten: R1 (%d tegen %d)" % [geval[1], geval[0], r, s])
		af()

## The last hold: no number on it and nothing to tap, only its sum; what is written wrong
## breaks off with it, what is written right lights up on it.
func test_het_lege_blok() -> void:
	for band in [4, 5]:
		var g := await _start(5, band)
		gelijk(str(g.bord_params()["som"]), "", "in de rijen is het lege blok nog niet gevraagd")
		await antwoord_goed(g, g.vraag())
		waar(await tot_vraag(1), "de laatste is een vraag van zichzelf")
		await beelden(3)
		var p := g.bord_params()
		var goed := int(g.vraag()["goed"])
		gelijk(p["getallen"], [], "er is niets te kiezen")
		gelijk(g.bord().doelen(), [], "en niets te tikken")
		gelijk(str(p["som"]) + " = __", str(g.vraag()["som"]), "op het blok staat zijn som")
		waar(not JSON.stringify(p).contains(str(goed)), "het antwoord staat nergens (%d in %s)" % [goed, JSON.stringify(p)])
		gelijk((p["gehaald"] as Array).size(), KIES, "vier getallen branden")
		await antwoord_mis(g, g.vraag())
		waar(str(g.bord_params()["mis"]) != "" and str(g.bord_params()["mis"]) != str(goed), "zijn eigen getal breekt af")
		await wacht(Ui.MIS_PAUZE + 0.2)
		gelijk(str(g.bord_params()["mis"]), "", "en is weg")
		await antwoord_goed(g, g.vraag())
		gelijk(int((g.bord_params()["gehaald"] as Array)[KIES][1]), goed, "goed: het getal staat op het blok")
		waar(await tot_vraag(-1), "boven")
		af()

## A reload, a new day, another band and a guest less leave him where he hangs — also
## when nothing went wrong yet.
func test_de_rij_blijft_bewaard() -> void:
	for met_misser in [false, true]:
		var g := await _start(6, 5)
		await _tik_goed(g)
		await _tik_goed(g)
		if met_misser:
			await _tik_mis(g)
			await wacht(Ui.MIS_PAUZE + 0.2)
		await _mag(g)
		await beelden(3)
		var voor := gezien(g)
		for weg in ["terug", "herladen", "een nieuwe dag", "een andere band"]:
			Games.stop()
			match weg:
				"herladen": State.s = JSON.parse_string(JSON.stringify(State.s))
				"een nieuwe dag": State.s["dag"] = int(State.s["dag"]) + 1
				"een andere band":
					State.s["kunnen"] = 3
					State.s["sprong"] = 0
			World.sync(State.s["gasten"])
			waar(Games.start(spel()), "%s: het spel start" % weg)
			g = draait()
			waar(await tot_vraag(0), "%s: de vraag" % weg)
			await _mag(g)
			await beelden(3)
			gelijk(int(g.call("rij")), 2, "%s: nog in de derde rij" % weg)
			gelijk(gezien(g), voor, "%s: dezelfde drie" % weg)
		await _naar_boven(g)
		waar(await tot_vraag(-1), "en hij komt boven")
		af()

## The dutje sees a row as a question: the second miss in ONE row (three holds) puts him
## to sleep, one miss in each of two rows does not; after the nap that row has two new
## wrong numbers and the same right one, in the same place, also after a reload.
func test_het_dutje() -> void:
	var g := await _start(5, 4)
	var nu := [1000.0]
	Ui.dutje.aan = true
	Ui.dutje.klok = func() -> float: return nu[0]
	var mis := func(welke: int) -> void:
		nu[0] = float(nu[0]) + 5.0
		await _tik_mis(g, welke)
		await wacht(Ui.MIS_PAUZE + 0.2)
	await mis.call(1)
	waar(not Ui.dutje.slaapt(), "een misser: wakker")
	nu[0] = float(nu[0]) + 5.0
	await _tik_goed(g)
	await _mag(g)
	await mis.call(1)
	waar(not Ui.dutje.slaapt(), "een misser in de volgende rij: nog wakker")
	var voor: Array = g.call("getallen")
	await mis.call(2)
	waar(Ui.dutje.slaapt(), "de tweede in een rij: een dutje")
	waar(not g.mag_tikken(), "er is niets te tikken")
	gelijk(int(g.call("rij")), 1, "hij hangt nog in zijn rij")
	nu[0] = float(nu[0]) + 60.0
	await wacht(0.6)
	var na: Array = g.call("getallen")
	var kol := int(g.B["rijen"][1]["kol"])
	for k in 3:
		if k == kol:
			gelijk(na[k], voor[k], "het goede getal blijft")
		else:
			waar(not voor.has(na[k]), "%d is nieuw (%s, was %s)" % [int(na[k]), str(na), str(voor)])
	Games.stop()
	State.s = JSON.parse_string(JSON.stringify(State.s))
	World.sync(State.s["gasten"])
	waar(Games.start(spel()), "herladen")
	g = draait()
	await tot_vraag(0)
	await beelden(3)
	gelijk(str(g.call("getallen")), str(na), "na het herladen dezelfde nieuwe drie")
	af()

## With the animations on: the fall is over before he may tap again, the whole film runs
## and leaves him in the snow with the wall in the picture.
func test_de_film() -> void:
	var g := await _start(5, 4)
	Ui.zet_rust_modus(false)
	var voor := gezien(g)
	await _tik_mis(g)
	await beelden(2)
	waar((g.get("F") as Dictionary).size() > 0, "hij valt")
	await wacht(Ui.MIS_PAUZE + 0.2)
	waar(g.mag_tikken(), "en hangt weer")
	gelijk(gezien(g), voor, "de greep is weer heel")
	await _naar_boven(g)
	waar(await tot_vraag(-1, 12.0), "de film loopt af")
	var f: Dictionary = g.bord_params()["film"]
	gelijk([float(f["zoom"]), float(f["vlag"]), float(f["h"])], [1.0, 1.0, -1.0], "de hele wand, zijn vlag, hij beneden")
	gelijk((g.bord_params()["gehaald"] as Array).size(), RIJEN, "vijf getallen aan de wand")
	af()

## On every row, on every screen: three holds in the picture, finger-sized and apart.
func test_de_grepen_liggen_goed() -> void:
	for maat: Vector2 in [Vector2(352, 436), Vector2(352, 556), Vector2(472, 420), Vector2(980, 560), Vector2(720, 230), Vector2(610, 250), Vector2(300, 300)]:
		var b := IjswandBord.new()
		b.size = maat
		for i in KIES:
			b.zet({"t": 7, "fase": "vraag", "gast": "hond", "rij": i, "getallen": [12, 14, 15], "gehaald": [],
				"film": {"cam": float(i), "x": 0.0, "h": float(i) - 1.0, "licht": i}})
			var ds := b.doelen()
			gelijk(ds.size(), 3, "drie grepen")
			for j in ds.size():
				var v: Rect2 = ds[j]["vak"]
				waar(b.vak().encloses(v), "%s rij %d: greep %d in beeld (%s)" % [str(maat), i, j, str(v)])
				waar(v.size.x >= 56.0 and v.size.y >= 34.0, "%s: groot genoeg (%s)" % [str(maat), str(v.size)])
				waar(maat.x < 340.0 or v.size.x >= 72.0, "%s: breed genoeg (%s)" % [str(maat), str(v.size)])
				if j > 0:
					waar((ds[j - 1]["vak"] as Rect2).end.x + 4.0 <= v.position.x, "%s: los van elkaar" % str(maat))
		b.free()

## The last hold on every screen: its sum is a letter a child reads, whole on the ice.
func test_de_som_past_op_het_lege_blok() -> void:
	op()
	wereld(5, 5)
	for maat: Vector2 in [Vector2(352, 310), Vector2(352, 414), Vector2(472, 300), Vector2(980, 440), Vector2(480, 330), Vector2(620, 250)]:
		var b := IjswandBord.new()
		_lg.add_child(b)
		b.size = maat
		b.zet({"t": 7, "fase": "vraag", "gast": State.s["gasten"][0]["id"], "rij": 4, "getallen": [], "som": "7 × 60", "mis": "",
			"gehaald": [[0, 84], [2, 126], [1, 210], [0, 350]], "film": {"cam": 4.0, "x": -1.0, "h": 3.0, "licht": 4}})
		await beelden(2)
		var r := b.leeg_vak(b.vak())
		waar(b.vak().encloses(r), "%s: het lege blok is heel in beeld (%s)" % [str(maat), str(r)])
		var m := b.som_maat(r.size, "7 × 60")
		waar(m >= 18.0, "%s: de som is te lezen (%.0f)" % [str(maat), m])
		waar(b.letter().get_string_size("7 × 60", HORIZONTAL_ALIGNMENT_LEFT, -1, int(m)).x <= r.size.x - 6.0, "%s: en past op het blok (%s)" % [str(maat), str(r.size)])
		b.queue_free()
	af()
