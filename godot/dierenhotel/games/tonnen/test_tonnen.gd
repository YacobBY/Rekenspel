extends BordProef
## De tonnentoren (`games/tonnen`): the exam of every tall game (`tests/bordproef.gd`) and
## what only this game has to prove.

func spel() -> String:
	return "tonnen"

func beurt(n: int, band: int, dag: int, nr: int) -> Dictionary:
	return TonnenBeurt.maak(n, band, dag, nr)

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

# ------------------------------------------------------------- het rekenmuurtje

## Every drum is the sum of the two under it, both lower sums cross the ten (the
## hundred), the top stays inside the band, six different numbers.
func test_elke_ton_is_de_som_van_de_twee_eronder() -> void:
	var gaten := {4: 0, 5: 0}
	var soorten := {4: {}, 5: {}}
	var aantal := {4: 0, 5: 0}
	elke_beurt(func(b: Dictionary, n: int, band: int, dag: int, nr: int) -> void:
		var wat := "groep %d, %d gasten, dag %d, beurt %d" % [band, n, dag, nr]
		var g: Array = b["getal"]
		var stap := 10 if band == 4 else 100
		for i in TonnenBeurt.ONDER:
			var o: Array = TonnenBeurt.ONDER[i]
			gelijk(int(g[i]), int(g[o[0]]) + int(g[o[1]]), "%s: ton %d" % [wat, i])
			if i < 5:
				waar(int(g[o[0]]) % stap + int(g[o[1]]) % stap >= stap, "%s: ton %d gaat over het tiental" % [wat, i])
		waar(int(g[5]) <= (99 if band == 4 else 995) and int(g[5]) >= (60 if band == 4 else 600),
			"%s: de top past bij de groep (%d)" % [wat, int(g[5])])
		var alle := {}
		for x in g:
			alle[x] = true
		gelijk(alle.size(), 6, "%s: zes verschillende getallen" % wat)
		# the questions are the drums that are not given, and the top comes last
		var volg: Array = b["volg"]
		gelijk(volg.size(), 3, "%s: drie vragen" % wat)
		gelijk(int(volg[2]), 5, "%s: de top het laatst" % wat)
		for j in 3:
			var v: Dictionary = b["vragen"][j]
			gelijk(int(v["goed"]), int(g[volg[j]]), "%s: vraag %d is die ton" % [wat, j])
			waar((v["liever"] as Array).size() >= 1, "%s: vraag %d heeft afleiders" % [wat, j])
			_klopt(b, j, "%s vraag %d" % [wat, j])
		aantal[band] += 1
		soorten[band][int(b["gat"])] = true
		if int(b["gat"]) >= 0:
			gaten[band] += 1)
	gelijk(gaten[4] * 3, aantal[4], "groep 4: een op de drie beurten mist een ton op de grond")
	gelijk(str(soorten[4].keys().size()), "2", "groep 4: alleen de middelste")
	gelijk(gaten[5] * 2, aantal[5], "groep 5: een op de twee")
	gelijk(soorten[5].size(), 4, "groep 5: elk van de drie")

## The card does not say the sum, the picture does and whole: a plus between two drums, `=`
## under the third; two of the three show their number, and the third is what is asked.
func _klopt(b: Dictionary, j: int, wat: String) -> void:
	var v: Dictionary = b["vragen"][j]
	waar(str(v.get("som", "")) == "" and not RegEx.create_from_string("[0-9]").search(str(v["zin"])),
		"%s: geen getal en geen som op de kaart (%s)" % [wat, v["zin"]])
	var t := TonnenBeurt.toren(b, j)
	var twee: Array = TonnenBeurt.samen(b, j)
	var som := TonnenBeurt.boven(b, j)
	gelijk(twee.size(), 2, "%s: twee tonnen" % wat)
	gelijk(str(TonnenBeurt.ONDER[som]), str(twee), "%s: en de ton erboven" % wat)
	var getal: Array = []
	var te_zien := 0
	for i in [twee[0], twee[1], som]:
		te_zien += 1 if int(t[i]["n"]) >= 0 else 0
		getal.append(int(t[i]["n"]) if int(t[i]["n"]) >= 0 else int(v["goed"]))
	gelijk(te_zien, 2, "%s: twee van de drie getallen staan er" % wat)
	gelijk(int(getal[0]) + int(getal[1]), int(getal[2]), "%s: de som klopt (%s)" % [wat, str(getal)])

## `+` and `=` lie clear of each other and of every number that counts, on each size.
func test_plus_en_is_staan_vrij() -> void:
	for maat in [Vector2(352, 310), Vector2(352, 414), Vector2(472, 306), Vector2(732, 200), Vector2(708, 140), Vector2(990, 430)]:
		for geval in [[5, 4, 2, 0], [5, 4, 3, 0], [1, 5, 1, 0]]:
			var b := beurt(geval[0], geval[1], geval[2], geval[3])
			var bord := TonnenBord.new()
			bord.size = maat
			var m := bord.maten(bord.vak())
			var h := TonnenBeurt.hangt(int(b["gat"])) >= 0
			var q := TonnenBord.is_mid(m, h)
			var br: float = m["b"]
			waar(q.length() >= br * (0.145 + 0.145 * (0.94 if h else 0.80)) - 1.0 or maat.y < 250.0,
				"%s %s: plus en is raken elkaar niet (%.1f)" % [str(maat), str(geval), q.length()])
			bord.free()

## Four buttons instead of the slate: the answer is never the middle of three numbers that
## look alike (`26 36 46`, play round 2026-12-31: half of all strips), and nothing on the
## strip is thrown out at a glance (`2` for 17 + 19).
func test_de_knoppen_verraden_het_antwoord_niet() -> void:
	var plek := [0, 0, 0, 0]
	elke_beurt(func(b: Dictionary, n: int, band: int, dag: int, nr: int) -> void:
		for i in 3:
			var v: Dictionary = b["vragen"][i]
			var g := int(v["goed"])
			var stap := 10 if band == 4 else 100
			var strook := Afleiders.vier(g, n * 131 + dag * 17 + nr * 101 + i, {"liever": v["liever"], "min": 0, "max": v["max"], "spreid": true})
			var wat := "groep %d, %d gasten, dag %d, beurt %d, vraag %d: %s" % [band, n, dag, nr, i, str(strook)]
			waar(not (strook.has(g - stap) and strook.has(g + stap)), "%s: %d is niet het midden van drie" % [wat, g])
			waar(g < 2 * stap or strook[0] * 2 >= g, "%s: geen antwoord dat meteen afvalt" % wat)
			plek[strook.find(g)] += 1)
	for k in 4:
		waar(plek[k] * 10 >= (plek[0] + plek[1] + plek[2] + plek[3]), "elke plek komt voor (%s)" % str(plek))

## The guests are in it: another number of guests is another middle drum, which
## counts twice in the top.
func test_het_aantal_gasten_zit_in_de_toren() -> void:
	for band in [4, 5]:
		var midden := {}
		for n in range(1, 9):
			midden[int(beurt(n, band, 4, 0)["getal"][1])] = true
		waar(midden.size() >= 7, "groep %d: het midden hangt van de gasten af (%s)" % [band, str(midden.keys())])

# ------------------------------------------------- niets verraden voor het antwoord

## A drum shows its number only when the child knows it: given, or answered.
func test_het_plaatje_verraadt_niets() -> void:
	elke_beurt(func(b: Dictionary, n: int, band: int, dag: int, nr: int) -> void:
		var wat := "groep %d, %d gasten, dag %d, beurt %d" % [band, n, dag, nr]
		for stap in 3:
			var t := TonnenBeurt.toren(b, stap)
			var gevraagd := 0
			for i in 6:
				var later: bool = (b["volg"] as Array).find(i) >= stap
				if str(t[i]["s"]) == "vraag":
					gevraagd += 1
				gelijk(int(t[i]["n"]), -1 if later else int(b["getal"][i]), "%s: vraag %d, ton %d" % [wat, stap, i])
			gelijk(gevraagd, 1, "%s: vraag %d wijst een plek aan" % [wat, stap])
			# the plus stands between two drums that are there or asked, never a later one
			for i in TonnenBeurt.samen(b, stap):
				waar(str(t[i]["s"]) != "leeg", "%s: vraag %d telt geen ton die er nog niet is" % [wat, stap])
			gelijk(int(TonnenBeurt.toren(b, stap, true)[b["volg"][stap]]["n"]), int(b["getal"][b["volg"][stap]]),
				"%s: na het antwoord staat het getal op de ton" % wat))

func test_ook_in_het_spel_verraadt_het_bord_niets() -> void:
	op()
	wereld(5, 4, 2)
	waar(Games.start(spel()), "het spel start")
	waar(await tot_vraag(0), "de vraag komt")
	await beelden(3)
	var g := draait()
	for i in 6:
		var d: Dictionary = g.bord().p["toren"][i]
		if str(d["s"]) in ["vraag", "leeg"]:
			gelijk(int(d["n"]), -1, "ton %d heeft nog geen getal" % i)
	waar(not JSON.stringify(g.bord().p).contains(str(int(g.vraag()["goed"]))), "het antwoord staat nergens")
	af()

# ---------------------------------------------------------------- het filmpje

func _los_bord(b: Dictionary, stap: int, maat: Vector2) -> TonnenBord:
	var bord := TonnenBord.new()
	bord.size = maat
	bord.zet({"fase": "feest", "stap": stap, "gast": "hond", "mis": -100000, "toeter": 2, "samen": [],
		"toren": TonnenBeurt.toren(b, stap, true),
		"film": {"naam": "klim" if stap == 2 else ("rol" if int(b["volg"][stap]) < 3 else "val"),
			"i": int(b["volg"][stap]), "t0": Time.get_ticks_msec()}})
	return bord

## Whatever falls, rolls or hangs: at the end every drum stands where it belongs,
## and the animal stands on the top.
func test_elk_filmpje_eindigt_met_een_toren_die_staat() -> void:
	for geval in [[5, 4, 2, 0], [5, 4, 3, 0], [1, 5, 1, 0], [2, 5, 2, 0], [3, 5, 1, 0], [4, 5, 2, 0]]:
		var b := beurt(geval[0], geval[1], geval[2], geval[3])
		for stap in 3:
			var bord := _los_bord(b, stap, Vector2(352, 310))
			var m := bord.maten(bord.vak())
			for i in 6:
				if str(bord.p["toren"][i]["s"]) != "vast":
					continue
				var s := bord._stand(i, m, 8.0)
				waar((s["o"] as Vector2).length() < 0.1 and absf(float(s["sy"]) - 1.0) < 0.01 and is_equal_approx(float(s["n"]), 1.0)
					and not bool(s["touw"]), "%s vraag %d: ton %d staat stil op zijn plek" % [str(geval), stap, i])
			if stap == 2:
				var d := bord._dier_plek(m, 8.0)
				waar(absf((d["p"] as Vector2).x - float(m["cx"])) < 0.5, "het dier staat op de top")
				waar((d["p"] as Vector2).y - float(m["da"]) >= -1.0, "en past onder het zeil")
			bord.free()

## The real thing, with everything moving: every frame is drawn without an error,
## the film ends by itself and the next question comes.
func test_de_film_loopt_echt() -> void:
	op()
	Ui.zet_rust_modus(false)
	World.sfeer.aan = true
	wereld(5, 4, 3)
	waar(Games.start(spel()), "het spel start")
	var g := draait()
	gelijk(int(g.B["gat"]) if g != null and not g.B.is_empty() else -9, 1, "een beurt met een ton die hangt")
	for i in 3:
		waar(await tot_vraag(i, 30.0), "vraag %d" % i)
		await beelden(3)
		await antwoord_goed(g, g.vraag())
	waar(await tot_vraag(-1, 30.0), "de toren staat")
	await beelden(3)
	var b := g.bord() as TonnenBord
	waar(b != null and b.film_naam() == "klim" and b.film_t() > TonnenBord.T_LAND, "het slot blijft staan")
	World.sfeer_voor_test()
	af()

# --------------------------------------------------------- vingers en letters

## On the S23 in a Chrome tab the numbers are large, they fit on their labels, and
## the horn hangs clear of every number.
func test_de_getallen_zijn_groot_genoeg() -> void:
	for maat in [Vector2(352, 310), Vector2(352, 414), Vector2(472, 306), Vector2(732, 200), Vector2(708, 140), Vector2(990, 430)]:
		var b := beurt(8, 5, 2, 0)
		var bord := _los_bord(b, 2, maat)
		var m := bord.maten(bord.vak())
		var br: float = m["b"]
		# never under 18 (`_getal`), and upright well over it
		var hoog := maxf(18.0, br * 0.31)
		waar(hoog >= (24.0 if maat.x < 480.0 else 18.0), "%s: een getal is groot (%.1f)" % [str(maat), hoog])
		waar(UiThema.laad_font(true).get_string_size("888", HORIZONTAL_ALIGNMENT_LEFT, -1, int(hoog)).x <= br * 0.66,
			"%s: drie cijfers passen op de buik" % str(maat))
		var alles := Rect2(Vector2.ZERO, maat)
		waar(alles.encloses(bord.toeter_vak()), "%s: de toeter hangt in het plaatje" % str(maat))
		waar(bord.toeter_vak().size.x >= 44.0, "%s: ... en is met een vinger te raken" % str(maat))
		for i in 6:
			var c: Vector2 = (m["voet"][i] as Vector2) + Vector2(0, TonnenBord.KIJK_RY * float(m["e"]) - float(m["op"]) * 0.5)
			var buik := Rect2(c - Vector2(br * 0.35, br * 0.22), Vector2(br * 0.70, br * 0.44))
			waar(alles.encloses(buik), "%s: ton %d staat in het plaatje" % [str(maat), i])
			waar(not buik.intersects(bord.toeter_vak()), "%s: de toeter hangt niet voor ton %d" % [str(maat), i])
		bord.free()

# ----------------------------------------------------------------- de toeter

## The clown's horn is play: it honks twice a turn, then it is flat — so there is
## always more maths than play (R1) — and it changes nothing in the question.
func test_de_toeter_toetert_twee_keer() -> void:
	op()
	wereld(5, 4)
	Reken.voor_test()
	waar(Games.start(spel()), "het spel start")
	waar(await tot_vraag(0), "de vraag komt")
	await beelden(3)
	var g := draait()
	var voor := gezien(g)
	for i in 4:
		g.bord().druk((g.bord() as TonnenBord).toeter_vak().get_center())
		await beelden(2)
	gelijk(int(Reken.beurt()["spel"]), 2, "vier keer knijpen is twee keer toeteren")
	gelijk(int(g.bord().p["toeter"]), 0, "daarna is hij leeg")
	gelijk(gezien(g), voor, "de vraag blijft wat hij was")
	for i in 3:
		waar(await tot_vraag(i), "vraag %d" % i)
		await beelden(2)
		await antwoord_goed(g, g.vraag())
	waar(await tot_vraag(-1), "de beurt is af")
	var r := Reken.beurt()
	waar(int(r["reken"]) >= int(r["spel"]) + 1, "R1, ook met de toeter (%s)" % str(r))
	af()
