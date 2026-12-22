extends Proef
## Pannenkoeken delen — de keuken (golf3, 2026-12-11), headless.
##
## Fase 1: de pure beurt van `TaartBeurt` per groep, per aantal gasten en per
## dag; de afleiders (de klassieke vergissingen), wat er op de plaat en de
## bordjes ligt per stap, en de tekstregels (HOTEL.md §9).

const SPEL := "taart"
const Beurt := preload("res://games/taart/beurt.gd")

const DAGEN := 60

## Elke beurt van groep `band` voor N = 1 … 8 en dag 1 … 60, als [N, beurt].
func _alle(band: int) -> Array:
	var uit: Array = []
	for n in range(1, 9):
		for dag in range(1, DAGEN + 1):
			uit.append([n, Beurt.maak(n, band, dag)])
	return uit

## The scale rule and the size of the tray hold for every turn of every band.
func _schaal(n: int, b: Dictionary, laag: int, hoog: int) -> void:
	var t := int(b["totaal"])
	gelijk(t, int(b["k"]) * n + int(b["r"]), "T = k·N + r (%d)" % t)
	waar(int(b["r"]) >= 0 and int(b["r"]) < n, "r 0 … N − 1")
	waar(t >= laag and t <= hoog, "T %d tussen %d en %d" % [t, laag, hoog])
	waar(t % 2 == 0, "T is even: de helft is heel (%d)" % t)

# ------------------------------------------------------------ de getallen

## Eind groep 4 (de normale stand): de helft van een plaat tot 100, en op de
## andere dagen daarna de helft van de rest (= een kwart, op het bordje ¼).
func test_groep4_helft_en_helft_van_de_rest() -> void:
	var soorten := {}
	var vlag := {}
	for p in _alle(4):
		var n: int = p[0]
		var b: Dictionary = p[1]
		soorten[b["soort"]] = true
		waar(["helft", "kwart"].has(b["soort"]), "groep 4 soort " + str(b["soort"]))
		var t := int(b["totaal"])
		var h := t / 2
		var k1 := Beurt.kaart(b, 0)
		gelijk(str(k1["som"]), "%d : 2 =" % t, "de eerste som is de helft")
		gelijk(int(k1["goed"]), h, "de helft van %d" % t)
		gelijk(str(k1["regel"]), Beurt.T_HELFT, "de eerste kaart vraagt de helft")
		gelijk(str(k1["deel"]), Beurt.HALF, "na het goede antwoord: een bordje ½")
		if b["soort"] == "helft":
			_schaal(n, b, 22, 98)
			gelijk(t % 4, 2, "helft: T ≡ 2 (mod 4), de helft is oneven (%d)" % t)
			gelijk(Beurt.aantal(b), 1, "helft: één kaart")
			if (t / 10) % 2 == 1:
				vlag["tien"] = true
		else:
			_schaal(n, b, 20, 100)
			gelijk(t % 4, 0, "kwart: T is een viervoud (%d)" % t)
			gelijk(Beurt.aantal(b), 2, "kwart: twee kaarten")
			var k2 := Beurt.kaart(b, 1)
			gelijk(str(k2["som"]), "%d : 2 =" % h, "de tweede som is de helft van de rest")
			gelijk(int(k2["goed"]), t / 4, "de helft van de helft is een kwart")
			gelijk(str(k2["regel"]), Beurt.T_REST_HELFT, "de tweede kaart vraagt de helft van de rest")
			gelijk(str(k2["deel"]), Beurt.KWART, "na het goede antwoord: een bordje ¼")
			waar(str(k2["som"]).ends_with(" : 2 ="), "groep 4 deelt door 2, nooit door 4: " + str(k2["som"]))
	waar(soorten.has("helft") and soorten.has("kwart"), "beide soorten komen voor")
	waar(vlag.has("tien"), "een oneven tiental halveren (70 : 2, 38 : 2) komt voor")

## The examples of the ticket, through the same building blocks.
func test_voorbeelden_van_het_ontwerp() -> void:
	gelijk(Beurt.cijferhelft(70), 30, "70: elk cijfer apart gehalveerd is 30")
	gelijk(Beurt.cijferhelft(90), 40, "90 → 40")
	gelijk(Beurt.cijferhelft(36), 13, "36 → 13")
	gelijk(Beurt.cijferhelft(38), 14, "38 → 14")
	gelijk(Beurt.cijferhelft(46), 23, "46 → 23: dan is het geen vergissing")
	# a pinned turn per band, so a change of the generator is noticed
	for band in [4, 5]:
		var b := Beurt.maak(4, band, 3)
		var t := int(b["totaal"])
		waar(t >= 20 and t <= 100, "groep %d, N 4, dag 3: T %d" % [band, t])
		var regels: Array = b["kaarten"].map(func(k): return "%s %d" % [k["som"], k["goed"]])
		print("    [taart] groep %d N 4 dag 3: %s %s" % [band, b["soort"], str(regels)])
		# pinned (golf3 minor finding): a change of the generator is noticed
		var vast: Array = ["80 : 2 = 40", "40 : 2 = 20"] if band == 4 else ["96 : 4 = 24", "96 − 24 = 72"]
		gelijk(regels, vast, "groep %d, N 4, dag 3: de vastgezette beurt" % band)

## Groep 5: een kwart van een plaat tot 100, dan "hoeveel blijven er over?" na
## ½ en ¼ (½ + ¼ + ¼: de rest is weer een kwart).
func test_groep5_kwart_en_wat_er_over_is() -> void:
	for p in _alle(5):
		var n: int = p[0]
		var b: Dictionary = p[1]
		gelijk(str(b["soort"]), "kwart5", "groep 5 soort")
		_schaal(n, b, 40, 100)
		var t := int(b["totaal"])
		gelijk(t % 4, 0, "T is een viervoud (%d)" % t)
		gelijk(Beurt.aantal(b), 2, "twee kaarten")
		var h := t / 2
		var q := t / 4
		var k1 := Beurt.kaart(b, 0)
		gelijk(str(k1["som"]), "%d : 4 =" % t, "de eerste som is een kwart")
		gelijk(int(k1["goed"]), q, "een kwart van %d" % t)
		gelijk(str(k1["regel"]), Beurt.T_KWART, "de kaart vraagt een kwart")
		waar(q >= 10 and q <= 25, "een kwart 10 … 25 (%d)" % q)
		var k2 := Beurt.kaart(b, 1)
		gelijk(str(k2["som"]), "%d − %d =" % [t, q], "wat er over is na ¼")
		gelijk(int(k2["goed"]), t - q, "de rest")
		# finding 1 (golf3): card 2's answer is never card 1's and never a
		# number printed in its own sum line
		waar(int(k2["goed"]) != int(k1["goed"]), "kaart 2 is niet het antwoord van kaart 1")
		waar(not (str(k2["som"]).split(" ") as Array).has(str(int(k2["goed"]))),
			"het antwoord staat niet in de somregel: " + str(k2["som"]))
		waar(h > 0, "h gebruikt")
		gelijk(str(k2["regel"]), Beurt.T_OVER, "de kaart vraagt wat er over is")
		gelijk(str(k2["deel"]), "over", "het deksel gaat eraf")

## Groep 3 is alleen een vloer voor een test (`groep3()`): de helft van een
## even aantal tot 20, in woorden.
func test_groep3_alleen_de_helft_tot_twintig() -> void:
	groep3()
	for p in _alle(3):
		var n: int = p[0]
		var b: Dictionary = p[1]
		gelijk(str(b["soort"]), "helft3", "groep 3 soort")
		_schaal(n, b, 4, 20)
		gelijk(Beurt.aantal(b), 1, "één kaart")
		var t := int(b["totaal"])
		var k := Beurt.kaart(b, 0)
		gelijk(str(k["som"]), "helft van %d =" % t, "groep 3 zegt helft in woorden")
		gelijk(int(k["goed"]), t / 2, "de helft")

func test_zelfde_dag_zelfde_vraag() -> void:
	for band in [3, 4, 5]:
		for n in [1, 4, 8]:
			var a := Beurt.maak(n, band, 7)
			gelijk(str(a), str(Beurt.maak(n, band, 7)),
				"herladen geeft dezelfde beurt in groep %d, N %d" % [band, n])
			var anders := false
			for dag in range(8, 20):
				anders = anders or str(Beurt.maak(n, band, dag)) != str(a)
			waar(anders, "groep %d, N %d: een andere dag geeft een andere vraag" % [band, n])
	# N and band are part of the turn: another N gives (on some day) another tray
	var verschil := false
	for dag in range(1, 20):
		verschil = verschil or int(Beurt.maak(3, 4, dag)["totaal"]) != int(Beurt.maak(6, 4, dag)["totaal"])
	waar(verschil, "een ander aantal gasten geeft een andere plaat")

## Exactly one right answer among the four numbers of the strip: three
## distinct distractors, none equal to the answer, all above zero and close
## enough to be a real slip (never more than T away), and up to 100.
func test_een_goed_antwoord_tussen_vier() -> void:
	for band in [3, 4, 5]:
		if band == 3:
			groep3()
		for p in _alle(band):
			var n: int = p[0]
			var b: Dictionary = p[1]
			var t := int(b["totaal"])
			for k in b["kaarten"]:
				var goed := int(k["goed"])
				var liever: Array = k["liever"]
				# review 2026-12-13: at least three (per side as far as 1 … 99 allows)
				waar(liever.size() >= 3, "minstens drie afleiders: %s %s" % [k["som"], str(liever)])
				waar(not (liever.has(goed - 10) and liever.has(goed + 10)),
					"hooguit één tiental ernaast: %s %s" % [k["som"], str(liever)])
				var alle := {goed: true}
				for x in liever:
					waar(int(x) > 0, "afleider boven nul: " + str(liever))
					waar(int(x) != goed, "afleider is niet het antwoord: %s %s" % [k["som"], str(liever)])
					waar(int(x) <= 100, "afleider hooguit 100: " + str(liever))
					waar(absi(int(x) - goed) <= t, "afleider dichtbij: %s %s" % [k["som"], str(liever)])
					alle[int(x)] = true
				gelijk(alle.size(), liever.size() + 1, "allemaal verschillend: %s %s" % [k["som"], str(liever)])
				waar(Beurt.keur(b, (b["kaarten"] as Array).find(k), goed), "keur kent het antwoord")

## Findings 1 and 2 (golf3): the place of the right answer on the sorted strip,
## built as the game screen builds it (`spreid`, the card's own seed, max 99),
## is first / second / third / last in 15–35 % of the turns per band and card.
## Review 2026-12-13, per card kind: the strip never holds goed − 10, goed and
## goed + 10 together, and where three share the answer's last digit the answer
## is not mostly the middle one ("tap the middle of three" is no rule).
func test_plek_van_het_antwoord_verspreid() -> void:
	for band in [4, 5]:
		var per := {}
		for n in range(1, 9):
			for dag in range(1, DAGEN + 1):
				var b := Beurt.maak(n, band, dag)
				for nr in range(Beurt.aantal(b)):
					var k := Beurt.kaart(b, nr)
					var goed := int(k["goed"])
					var rij := _rij(b, nr)
					gelijk(rij.size(), 4, "vier knoppen: " + str(k["som"]))
					var i := rij.find(goed)
					waar(i >= 0, "het antwoord staat op de strook: " + str(k["som"]))
					gelijk(_rij(b, nr), rij, "dezelfde strook bij hetzelfde zaad (R2)")
					var sleutel := "groep %d %s kaart %d" % [band, b["soort"], nr]
					if not per.has(sleutel):
						per[sleutel] = {"plek": [0, 0, 0, 0], "totaal": 0, "beide": 0, "trio": 0, "midden": 0}
					var st: Dictionary = per[sleutel]
					if i >= 0:
						st["plek"][i] += 1
					st["totaal"] = int(st["totaal"]) + 1
					if rij.has(goed - 10) and rij.has(goed + 10):
						st["beide"] = int(st["beide"]) + 1
					var zelfde: Array = rij.filter(func(v): return int(v) % 10 == goed % 10)
					if zelfde.size() >= 3:
						st["trio"] = int(st["trio"]) + 1
						if goed != zelfde.min() and goed != zelfde.max():
							st["midden"] = int(st["midden"]) + 1
		for sleutel in per:
			var st: Dictionary = per[sleutel]
			var totaal := int(st["totaal"])
			print("    [taart] %s: plek %s, ±10 samen %d, trio %d (midden %d)" % [sleutel, str(st["plek"]),
				int(st["beide"]), int(st["trio"]), int(st["midden"])])
			for i in 4:
				var aandeel := float(st["plek"][i]) / float(totaal)
				waar(aandeel >= 0.15 and aandeel <= 0.35,
					"%s: plek %d heeft het antwoord in %.0f %% (%s)" % [sleutel, i + 1, aandeel * 100.0, str(st["plek"])])
			gelijk(int(st["beide"]), 0, sleutel + ": nooit goed − 10, goed en goed + 10 samen")
			waar(int(st["midden"]) <= totaal * 0.05 or float(st["midden"]) / float(st["trio"]) <= 0.55,
				"%s: drie met hetzelfde eindcijfer — het middelste is %d van %d keer goed" % [
					sleutel, int(st["midden"]), int(st["trio"])])

## The four numbers card `nr` of turn `b` shows, built as `spel.gd` builds them.
func _rij(b: Dictionary, nr: int) -> Array[int]:
	var k := Beurt.kaart(b, nr)
	return Afleiders.vier(int(k["goed"]), Spel.zaad(int(b["dag"]), nr, int(b.get("nr", 0))),
		{"min": 1, "max": 99, "liever": k["liever"], "spreid": true})

## Review 2026-12-13: the strip ON THE SCREEN is the spread one (the test above
## builds it itself and could not see a lost `spreid`), every card kind.
func test_de_echte_strook_is_de_gespreide() -> void:
	alleen_spellen([SPEL])
	for geval in [[4, 4, "helft"], [6, 4, "kwart"], [5, 5, "kwart5"]]:
		var n: int = geval[0]
		var band: int = geval[1]
		var dag := _dag_voor(n, band, str(geval[2]))
		_op()
		_wereld(n, band, dag)
		waar(Games.start(SPEL), "het spel start")
		var b := Beurt.maak(n, band, dag)
		for nr in Beurt.aantal(b):
			var verwacht: Array[String] = []
			for g in _rij(b, nr):
				verwacht.append("Kn%d" % g)
			gelijk(_strook(), verwacht, "%s kaart %d: de strook op het scherm" % [str(geval[2]), nr])
			_kies(int(Beurt.kaart(b, nr)["goed"]))
			if nr + 1 < Beurt.aantal(b):
				await _naar_kaart(nr + 1)
		_af()

## Review 2026-12-13 (theme 1): the turn number is part of the seed — a child
## who plays twice on one day gets another tray; the number moves only after a
## finished turn.
func test_een_tweede_beurt_op_een_dag_is_een_andere() -> void:
	alleen_spellen([SPEL])
	for band in [4, 5]:
		var verschil := 0
		for n in range(1, 9):
			for dag in range(1, 21):
				if str(Beurt.maak(n, band, dag, 1)["kaarten"]) != str(Beurt.maak(n, band, dag, 0)["kaarten"]):
					verschil += 1
				gelijk(str(Beurt.maak(n, band, dag, 2)), str(Beurt.maak(n, band, dag, 2)), "nr 2: dezelfde beurt")
		waar(verschil >= 150, "groep %d: de tweede beurt van een dag is (bijna) altijd anders (%d van 160)" % [band, verschil])
	_op()
	_wereld(4, 4, 3)
	waar(Games.start(SPEL), "het spel start")
	var b0 := Beurt.maak(4, 4, 3, 0)
	for nr in Beurt.aantal(b0):
		_kies(int(Beurt.kaart(b0, nr)["goed"]))
		if nr + 1 < Beurt.aantal(b0):
			await _naar_kaart(nr + 1)
	gelijk(str(_stand().get("stap", "")), "af", "de eerste beurt is af")
	gelijk(int(State.spel_data(SPEL).get("beurt_nr", 0)), 1, "één beurt afgerond")
	Games.stop()
	waar(Games.start(SPEL), "dezelfde dag nog een keer")
	gelijk(int(_stand().get("nr", -1)), 1, "beurt 1")
	var b1 := Beurt.maak(4, 4, 3, 1)
	waar(str(b1["kaarten"]) != str(b0["kaarten"]), "een andere plaat dan de eerste beurt")
	gelijk(_kaart_tekst("Kolom/Rij/Som"), UiTekst.schoolteken(str(Beurt.kaart(b1, 0)["som"])), "de som van beurt 1 op de kaart")
	_druk(_foute_knop(int(Beurt.kaart(b1, 0)["goed"])))
	await _wacht(Ui.MIS_PAUZE + 0.25)
	Games.stop()
	waar(Games.start(SPEL), "na een misser weer open")
	gelijk(int(_stand().get("nr", -1)), 1, "nog steeds beurt 1: een misser telt niet als af")
	gelijk(_kaart_tekst("Kolom/Rij/Som"), UiTekst.schoolteken(str(Beurt.kaart(b1, 0)["som"])), "dezelfde som")
	_af()

## Review 2026-12-13: the tray on the stove counts exactly what the big board
## counts (38 showed as 36: at most six loose ones, at most eight stacks).
func test_de_plaat_op_het_fornuis_telt_als_het_bord() -> void:
	for n in [0, 9, 19, 38, 59, 98, 100]:
		var vox: Array = TaartModellen.plaat({"plaat": n})
		var los := 0
		var stapels := {}
		for v in vox:
			var dv: Dictionary = v
			var kl: Color = dv["k"]
			if kl != TaartModellen.PANNENKOEK and kl != TaartModellen.PANNENKOEK_D:
				continue
			if int(dv["z"]) >= 0:
				los += 1
			else:
				stapels["%d,%d" % [int(dv["x"]), int(dv["z"])]] = true
		gelijk(stapels.size(), n / 10, "%d: %d stapels van tien" % [n, n / 10])
		gelijk(los, n % 10, "%d: %d los" % [n, n % 10])

## Finding 3 (golf3): at a fixed N no question comes back more than 6 times in
## 60 days (band 4 and 5), and every N sees at least 12 different trays.
func test_variatie_per_aantal_gasten() -> void:
	for band in [4, 5]:
		for n in range(1, 9):
			var tel := {}
			var platen := {}
			for dag in range(1, DAGEN + 1):
				var b := Beurt.maak(n, band, dag)
				var sleutel := str(b["kaarten"].map(func(k): return k["som"]))
				tel[sleutel] = int(tel.get(sleutel, 0)) + 1
				platen[int(b["totaal"])] = true
			var meest := 0
			for v in tel.values():
				meest = maxi(meest, int(v))
			waar(meest <= 6, "groep %d, N %d: een vraag hooguit 6 keer in 60 dagen (%d)" % [band, n, meest])
			waar(platen.size() >= 12, "groep %d, N %d: minstens 12 platen (%d)" % [band, n, platen.size()])

## The distractors are the classic slips of halving and quartering.
func test_afleiders_zijn_de_vergissingen() -> void:
	var vlag := {}
	for p in _alle(4):
		var _n: int = p[0]
		var b: Dictionary = p[1]
		var t := int(b["totaal"])
		var k1 := Beurt.kaart(b, 0)
		var l1: Array = k1["liever"]
		var slip := Beurt.cijferhelft(t)
		if slip != t / 2 and slip > 0:
			waar(l1.has(slip), "elk cijfer apart halveren is een keuze: %d → %s" % [t, str(l1)])
			vlag["cijfer"] = true
		waar(l1.has(t / 2 + 10) or l1.has(t / 2 - 10), "een tiental ernaast: %d → %s" % [t, str(l1)])
		if b["soort"] == "kwart":
			var l2: Array = Beurt.kaart(b, 1)["liever"]
			waar(l2.has(t / 2), "vergeten te halveren (de rest zelf) is een keuze: " + str(l2))
	waar(vlag.has("cijfer"), "de cijfer-vergissing komt voor")
	for p in _alle(5):
		var _n: int = p[0]
		var b: Dictionary = p[1]
		var t := int(b["totaal"])
		var l1: Array = Beurt.kaart(b, 0)["liever"]
		waar(l1.has(t / 2), "de helft waar een kwart gevraagd is: %d → %s" % [t, str(l1)])
		var l2: Array = Beurt.kaart(b, 1)["liever"]
		waar(l2.has(t / 2), "de helft in plaats van driekwart: " + str(l2))
		waar(l2.has(t / 4), "wat er weg is in plaats van wat er over is: " + str(l2))

# ------------------------------------------------------- plaat en bordjes

## What lies on the tray and the plates after each right answer: always the
## whole T, and the answer of a card only AFTER that card was right.
func test_de_plaat_en_de_bordjes_per_stap() -> void:
	for band in [3, 4, 5]:
		if band == 3:
			groep3()
		for p in _alle(band):
			var _n: int = p[0]
			var b: Dictionary = p[1]
			var t := int(b["totaal"])
			for stap in range(0, Beurt.aantal(b) + 1):
				var tl := Beurt.toestand(b, stap)
				gelijk(Beurt.op_tafel(tl), t, "alle %d pannenkoeken liggen er (stap %d)" % [t, stap])
			var begin := Beurt.toestand(b, 0)
			gelijk((begin["borden"] as Array).size(), 0, "voor het eerste goede antwoord: lege bordjes")
			gelijk(int(begin["plaat"]), t, "de hele plaat")
			var na1 := Beurt.toestand(b, 1)
			if str(b["soort"]) != "kwart5":
				gelijk(str(na1["borden"][0]["deel"]), Beurt.HALF, "het eerste bordje is ½")
				gelijk(int(na1["borden"][0]["n"]), t / 2, "met de helft erop")
			match str(b["soort"]):
				"kwart":
					gelijk((na1["borden"] as Array).size(), 1, "kwart: na kaart 1 alleen ½")
					var na2 := Beurt.toestand(b, 2)
					gelijk(str(na2["borden"][1]["deel"]), Beurt.KWART, "dan ¼")
					gelijk(int(na2["borden"][1]["n"]), t / 4, "met een kwart erop")
				"kwart5":
					gelijk((na1["borden"] as Array).size(), 1, "kwart5: alleen ¼ na kaart 1")
					gelijk(str(na1["borden"][0]["deel"]), Beurt.KWART, "het bordje is ¼")
					gelijk(int(na1["borden"][0]["n"]), t / 4, "met een kwart erop")
					waar(bool(na1["deksel"]), "de rest onder het deksel tot kaart 2 goed is")
					waar(not bool(Beurt.toestand(b, 2)["deksel"]), "na kaart 2 gaat het deksel eraf")
					waar(not bool(begin["deksel"]), "voor kaart 1: geen deksel, de hele plaat")

func test_stapels_van_tien() -> void:
	gelijk(Beurt.stapels(36), {"tien": 3, "los": 6}, "36 = 3 stapels en 6 los")
	gelijk(Beurt.stapels(100), {"tien": 10, "los": 0}, "100 = 10 stapels")
	gelijk(Beurt.stapels(9), {"tien": 0, "los": 9}, "9 los")

# ------------------------------------------------------------ de zinnen

## Every sentence the child reads fits the card rules (HOTEL.md §9) — with its
## pictogram in front, as the card shows it — and every character is in the
## font subset (`Ui.mist_tekens`).
func test_zinnen_volgen_de_tekstregels() -> void:
	if Ui.thema == null or Ui.thema.default_font == null:
		Ui._bouw_thema(17)
	for zin in Beurt.vragen():
		waar(Ui.keur_regel(SPEL, Beurt.zin(zin)), "past op de kaart: %s" % Beurt.zin(zin))
	var alles: Array = [Beurt.ICOON, Beurt.ICOON_AF, Beurt.ICOON_LEKKER]
	alles.append_array(Beurt.zinnen())
	for zin in alles:
		var s := str(zin)
		waar(s.split(" ", false).size() <= 8, "≤ 8 woorden: " + s)
		waar(s.length() <= 40, "≤ 40 tekens: " + s)
		gelijk(Ui.mist_tekens(s).size(), 0, "elk teken staat in de lettertypen: " + s)
	gelijk(Ui.mist_tekens("%s %s" % [Beurt.ICOON, Beurt.KNOP]).size(), 0, "de ingang")
	# the sum lines are no sentences, but they must fit and render as well
	for band in [3, 4, 5]:
		for n in range(1, 9):
			for dag in range(1, 15):
				for k in Beurt.maak(n, band, dag)["kaarten"]:
					var som := str(k["som"])
					waar(som.length() <= 24, "de som past op de kaart: " + som)
					gelijk(Ui.mist_tekens(som).size(), 0, "elk teken van de som staat erin: " + som)
	waar(Ui.keur_taak(SPEL, Beurt.TAAK), "taakkaartje ≤ 6 woorden")

# ================================================================ fase 2
# The game in the world, driven the way a child drives it: an answer is a
# `pressed` on a button of the real strip under the card.

const KAMER := "keuken"
const KAART := "ta_kaart"
const STROOK := "ta_kaart_keuzes"
const PLAAT := "ta_plaat"
const BORD := "ta_bord"
const LEKKER := "ta_lekker"
const Spel := preload("res://games/taart/spel.gd")

const SCHERMEN := [Vector2i(1024, 768), Vector2i(768, 1024), Vector2i(360, 740),
	Vector2i(740, 360)]

var _laag: Control = null
var _bewaard: Dictionary = {}
var _rust_voor := false

func _op(kader := Vector2(1000, 648)) -> void:
	_bewaard = State.s.duplicate(true)
	_rust_voor = Ui.rust_modus()
	Ui.zet_rust_modus(true)
	var boom := Engine.get_main_loop() as SceneTree
	_laag = Control.new()
	_laag.size = kader
	boom.root.add_child(_laag)
	Ui.registreer_lagen(_laag, _laag, _laag, _laag, _laag)
	World.meet(Rect2(Vector2.ZERO, kader))

func _af() -> void:
	Games.stop()
	Ui.naamplaten_leeg()
	Hits.wis_alles()
	Ui.zet_rust_modus(_rust_voor)
	if "_scherm" in Ui:
		Ui.vergeet_scherm()
	if _laag != null:
		_laag.queue_free()
		_laag = null
	Ui.registreer_lagen(null, null, null)
	if not _bewaard.is_empty():
		State.s = _bewaard
		_bewaard = {}
	Games.hersteek()

func _wereld(n: int, band: int, dag := 2) -> Array:
	State.nieuw_spel()
	State.s["taken"] = []
	State.s["kunnen"] = 5
	State.s["dag"] = dag
	var pool := State.gasten_pool()
	var bedden := State.alle_bedden()
	var uit: Array = []
	for i in n:
		var g: Dictionary = pool[i]
		if i < bedden.size():
			g["kamer"] = str(bedden[i]["kamer"])
			g["bed"] = str(bedden[i]["slot"])
		else:
			g["kamer"] = ""
			g["bed"] = ""
		g["waar"] = str(g["kamer"]) if not str(g["kamer"]).is_empty() else "receptie"
		g["nachten"] = 100
		g["behoefte"] = "eten"
		g["blij"] = false
		uit.append(g)
	State.s["gasten"] = uit
	World.sync(uit)
	World.zet_dag(dag)
	if band > 0:
		# the band the test asks for, whatever N: the floor at it and the
		# adaptive cap one under it (`State.band`); `herstel_spellen` puts the
		# floor back after the test
		State.vloer = band
		State.s["kunnen"] = band - 1
		gelijk(State.band(), band, "de band is %d bij %d gasten" % [band, n])
	return uit

func _dag_voor(n: int, band: int, soort: String) -> int:
	for dag in range(1, 200):
		if str(Beurt.maak(n, band, dag)["soort"]) == soort:
			return dag
	fout("geen dag met %s voor %d gasten in groep %d" % [soort, n, band])
	return 1

func _knoop(id: String) -> Control:
	var s := Hits.spot(id)
	return null if s == null or not is_instance_valid(s.knoop) else s.knoop

func _druk(naam: String) -> bool:
	var strook := _knoop(STROOK)
	if strook == null:
		fout("er is geen antwoordstrook")
		return false
	var k := strook.get_node_or_null("Rij/" + naam)
	if k == null:
		fout("%s staat niet op de strook (%s)" % [naam, str(_strook())])
		return false
	(k as BaseButton).pressed.emit()
	return true

func _kies(getal: int) -> bool:
	return _druk("Kn%d" % getal)

func _strook() -> Array[String]:
	var uit: Array[String] = []
	var strook := _knoop(STROOK)
	var rij := strook.get_node_or_null("Rij") if strook != null else null
	if rij == null:
		return uit
	for k in rij.get_children():
		uit.append(str(k.name))
	return uit

func _foute_knop(goed: int) -> String:
	for k in _strook():
		if k != "Kn%d" % goed:
			return k
	return ""

func _kaart_tekst(deel: String) -> String:
	var k := _knoop(KAART)
	if k == null:
		return ""
	var l := k.get_node_or_null(deel) as Label
	return "" if l == null else l.text

func _stand() -> Dictionary:
	var d = State.spel_data(SPEL).get("stand", {})
	return d if typeof(d) == TYPE_DICTIONARY else {}

func _plaat() -> Dictionary:
	return World.decor_plek(PLAAT, KAMER)

func _bord() -> TaartBord:
	return _knoop(BORD) as TaartBord

func _wacht(s: float) -> void:
	var boom := Engine.get_main_loop() as SceneTree
	await boom.create_timer(s).timeout

## Waits until the card for card number `nr` is on screen (the slide between
## two cards takes 2 × SCHUIF_S).
func _naar_kaart(nr: int) -> void:
	await _wacht(2.0 * Spel.SCHUIF_S + 0.3)
	gelijk(int(_stand().get("kaart", -1)), nr, "kaart %d staat open" % nr)

# ------------------------------------------------------------- aanmelding

func test_aanmelding() -> void:
	var def := Games.definitie(SPEL)
	waar(not def.is_empty(), "het spel is aangemeld")
	gelijk(str(def.get("kamer", "")), KAMER, "in de keuken")
	var hs: Dictionary = def.get("hotspot", {})
	gelijk(str(hs.get("icoon", "")), Beurt.ICOON, "de ingang heeft een pictogram")
	gelijk(str(hs.get("label", "")), Beurt.KNOP, "en een woord")
	gelijk(str((def.get("taak", {}) as Dictionary).get("tekst", "")), Beurt.TAAK, "het takenbriefje")
	waar(Art.heeft_model(Spel.MODEL), "het model is geregistreerd")
	for p in [{"plaat": 0}, {"plaat": 36}, {"plaat": 100}, {"plaat": 15, "deksel": true,
			"borden": [{"deel": "½", "n": 30}, {"deel": "¼", "n": 15}]}]:
		waar(TaartModellen.plaat(p).size() > 0, "het model bouwt: " + str(p))

# ----------------------------------------------------------- een hele beurt

## A whole turn per kind, with a miss on the first card: the cook sulks,
## nothing moves on the tray, the same four numbers; then right, the
## pancakes go to their plate, the next card (if any), right, one star at the
## end, the game closes itself.
func test_een_beurt_per_soort() -> void:
	alleen_spellen([SPEL])
	for geval in [[4, 4, "helft"], [4, 4, "kwart"], [6, 5, "kwart5"], [3, 3, "helft3"]]:
		var n: int = geval[0]
		var band: int = geval[1]
		var soort: String = geval[2]
		var dag := _dag_voor(n, band, soort)
		_op()
		_wereld(n, band, dag)
		var wat := "groep %d (%s)" % [band, soort]
		var b := Beurt.maak(n, band, dag)
		var sterren := int(State.s["sterren"])
		waar(Games.start(SPEL), "%s: het spel start" % wat)
		gelijk(World.kamer_nu(), KAMER, "%s: de camera is in de keuken" % wat)
		gelijk(str(_stand().get("stap", "")), "som", "%s: eerst de som" % wat)
		var gast := str(_stand().get("gast", ""))
		var d = World.dier(gast)
		waar(d != null and d.kamer == KAMER, "%s: de kok is in de keuken" % wat)
		if d != null:
			waar(absf(d.x - Spel.GAST_X) + absf(d.z - Spel.GAST_Z) <= 1.0, "%s: bij het fornuis" % wat)
		var bord := _bord()
		waar(bord != null, "%s: de plaat staat groot in beeld" % wat)
		if bord != null:
			gelijk(int(bord.p["plaat"]), int(b["totaal"]), "%s: alle pannenkoeken op de plaat" % wat)
			gelijk((bord.p["borden"] as Array).size(), 0, "%s: de bordjes zijn leeg" % wat)
		gelijk(int(_plaat().get("params", {}).get("plaat", -1)), int(b["totaal"]), "%s: ook op het fornuis" % wat)
		for nr in Beurt.aantal(b):
			var k := Beurt.kaart(b, nr)
			gelijk(_kaart_tekst("Kolom/Regel"), Beurt.zin(str(k["regel"])), "%s: de vraag %d" % [wat, nr])
			gelijk(_kaart_tekst("Kolom/Rij/Som"), UiTekst.schoolteken(str(k["som"])), "%s: de som %d" % [wat, nr])
			var keuzes := _strook()
			gelijk(keuzes.size(), 4, "%s: vier getallen" % wat)
			waar(keuzes.has("Kn%d" % int(k["goed"])), "%s: het goede getal staat erbij" % wat)
			# a miss: the cook sulks, nothing moves, nothing helps
			var voor := beeld(SPEL)
			var plaat_voor := str(_bord().p) if _bord() != null else ""
			_druk(_foute_knop(int(k["goed"])))
			waar(is_sip(gast), "%s: de kok is teleurgesteld" % wat)
			waar(mis_wolk(KAART, gast), "%s: 🔄 Nog een keer" % wat)
			gelijk(str(_stand().get("stap", "")), "som", "%s: dezelfde vraag" % wat)
			gelijk(int(_stand().get("kaart", -1)), nr, "%s: dezelfde kaart" % wat)
			gelijk(int(State.s["sterren"]), sterren, "%s: een misser kost niets en geeft niets" % wat)
			gelijk(_kaart_tekst("Kolom/Hulp"), "", "%s: geen hulpregel" % wat)
			await _wacht(Ui.MIS_PAUZE + 0.25)
			niets_erbij(voor, beeld(SPEL), wat)
			gelijk(str(_bord().p) if _bord() != null else "", plaat_voor, "%s: geen pannenkoek is verschoven" % wat)
			gelijk(str(_strook()), str(keuzes), "%s: dezelfde vier getallen" % wat)
			_kies(int(k["goed"]))
			var laatste := nr + 1 >= Beurt.aantal(b)
			if not laatste:
				gelijk(int(State.s["sterren"]), sterren, "%s: nog geen ster na kaart 1" % wat)
				await _naar_kaart(nr + 1)
				var na := Beurt.toestand(b, nr + 1)
				gelijk(int(_bord().p["plaat"]), int(na["plaat"]), "%s: de plaat na kaart 1" % wat)
				gelijk(str(_bord().p["borden"]), str(na["borden"]), "%s: de bordjes na kaart 1" % wat)
				# the plate the board draws carries the picture of ITS part (review
				# golf3: groep 5 showed "½ = 15" for a quarter)
				var delen: Array = _bord().p.get("delen", [])
				for bd in na["borden"]:
					waar(delen.has(str(bd["deel"])), "%s: het bordje %s staat getekend" % [wat, str(bd["deel"])])
				if soort == "kwart5":
					gelijk(str(delen), str([Beurt.KWART]), "%s: één bordje, een kwart" % wat)
					# review 2026-12-13: the ¾ under the cover is seen, not read
					gelijk(_bord().onder_deksel(), 3, "%s: drie kwart onder het deksel" % wat)
		gelijk(int(State.s["sterren"]), sterren + 1, "%s: één ster voor het meedoen" % wat)
		gelijk(str(_stand().get("stap", "")), "af", "%s: de beurt is af" % wat)
		await _wacht(Spel.SCHUIF_S + 0.3)
		var eind := Beurt.toestand(b, Beurt.aantal(b))
		waar(_bord() != null and str(_bord().p["borden"]) == str(eind["borden"]),
			"%s: alle bordjes liggen er" % wat)
		waar(_knoop(LEKKER) != null, "%s: de kok vindt het lekker" % wat)
		waar(_knoop(STROOK) == null, "%s: geen strook meer" % wat)
		await _wacht(Spel.AF_S + 0.3)
		gelijk(Games.actief(), "", "%s: het spel is vanzelf dicht" % wat)
		gelijk(int(State.s["sterren"]), sterren + 1, "%s: nog steeds één ster" % wat)
		waar(World.decor_plek(PLAAT, KAMER).is_empty(), "%s: de plaat is weg van het fornuis" % wat)
		gelijk(World.decor_lijst(KAMER).size(), 0, "%s: geen los decor in de keuken (test_voerkar)" % wat)
		_af()

func test_zonder_gasten() -> void:
	alleen_spellen([SPEL])
	_op()
	_wereld(0, 0)
	waar(Games.start(SPEL), "het spel start")
	await _wacht(Spel.LEEG_S + 0.3)
	gelijk(Games.actief(), "", "zonder gasten gaat het spel vanzelf dicht")
	_af()

# ------------------------------------------- R2: dezelfde vraag blijft

func test_herladen_geeft_dezelfde_vraag() -> void:
	alleen_spellen([SPEL])
	_op()
	_wereld(4, 4)
	waar(Games.start(SPEL), "het spel start")
	var gast := str(_stand().get("gast", ""))
	var b := Beurt.maak(4, 4, 2)
	var k := Beurt.kaart(b, 0)
	var keuzes := _strook()
	var som := _kaart_tekst("Kolom/Rij/Som")
	_druk(_foute_knop(int(k["goed"])))
	gelijk(int(_stand().get("missers", 0)), 1, "een misser")
	State.start_gekozen()
	waar(State.bewaar(), "de opslag is geschreven")
	Games.stop()
	State.s = State.standaard()
	waar(State.lees(), "en teruggelezen")
	World.sync(State.s["gasten"])
	waar(Games.start(SPEL), "het spel start opnieuw")
	gelijk(typeof(_stand()["missers"]), TYPE_INT, "JSON gaf komma-getallen; ze zijn weer geheel")
	gelijk(int(_stand().get("missers", 0)), 1, "de misser is er nog")
	gelijk(str(_stand().get("gast", "")), gast, "dezelfde kok")
	gelijk(_kaart_tekst("Kolom/Rij/Som"), som, "dezelfde som")
	gelijk(str(_strook()), str(keuzes), "met dezelfde vier getallen in dezelfde volgorde")
	Games.stop()
	var dir := DirAccess.open("user://")
	if dir != null:
		dir.remove("dierenhotel.json")
		dir.remove("dierenhotel.json.tmp")
	State.nieuw_spel()
	_af()

## R2: a card answered wrong comes back UNCHANGED after any exit — ⬅ Terug
## (stop), a new day (`Hotel.morgen`-like), another band, a guest less, the
## animal on the game bar — also the SECOND card of a two-card turn.
func test_een_gemiste_vraag_komt_onveranderd_terug() -> void:
	alleen_spellen([SPEL])
	var dag := _dag_voor(5, 4, "kwart")
	_op()
	var gasten := _wereld(5, 4, dag)
	waar(Games.start(SPEL), "het spel start")
	var b := Beurt.maak(5, 4, dag)
	_kies(int(Beurt.kaart(b, 0)["goed"]))
	await _naar_kaart(1)
	var k := Beurt.kaart(b, 1)
	var som := _kaart_tekst("Kolom/Rij/Som")
	gelijk(som, UiTekst.schoolteken(str(k["som"])), "kaart 2 staat er")
	var keuzes := _strook()
	var kok := str(_stand().get("gast", ""))
	var ander := ""
	for i in 4:
		if str(gasten[i]["id"]) != kok:
			ander = str(gasten[i]["id"])
			break
	_druk(_foute_knop(int(k["goed"])))
	gelijk(int(_stand().get("mis_kaart", 0)), 1, "een misser op kaart 2")
	await _wacht(Ui.MIS_PAUZE + 0.25)
	for stap in ["terug", "een nieuwe dag", "een andere band", "een gast minder", "het dier op de balk"]:
		Games.stop()
		match stap:
			"terug":
				pass
			"een nieuwe dag":
				State.s["dag"] = dag + 1
				World.zet_dag(dag + 1)
				Hotel.morgen()
			"een andere band":
				State.s["kunnen"] = 5
				State.vloer = 5
				gelijk(State.band(), 5, "nu groep 5")
			"een gast minder":
				(State.s["gasten"] as Array).pop_back()
				World.sync(State.s["gasten"])
			_:
				State.s["speler"] = ander
		waar(Games.start(SPEL), "%s: het spel start" % stap)
		gelijk(str(_stand().get("stap", "")), "som", "%s: de vraag staat nog open" % stap)
		gelijk(int(_stand().get("kaart", -1)), 1, "%s: nog steeds kaart 2" % stap)
		gelijk(_kaart_tekst("Kolom/Rij/Som"), som, "%s: dezelfde som" % stap)
		gelijk(str(_strook()), str(keuzes), "%s: dezelfde vier getallen" % stap)
		gelijk(int(_bord().p["plaat"]) if _bord() != null else -1,
			int(Beurt.toestand(b, 1)["plaat"]), "%s: dezelfde plaat" % stap)
	gelijk(str(_stand().get("gast", "")), ander, "het gekozen dier bakt, aan dezelfde vraag")
	_kies(int(k["goed"]))
	waar(str(_stand().get("stap", "")) == "af", "nu goed")
	Games.stop()
	State.s.erase("speler")
	State.vloer = State.BAND_MIN
	_af()

# ------------------------------------------- R1: rekenen eerst

var _teller := {"reken": 0, "spel": 0}

func _tel(soort: String) -> void:
	_teller[soort] = int(_teller.get(soort, 0)) + 1

const VA_BUDGET := 6

func _va_begin() -> int:
	Reken.voor_test()
	for _i in Reken.BUDGET_MAX - VA_BUDGET:
		Reken.tik("spel", "test:va")
	return Reken.budget()

## R1 with the REAL classifier: per band, a small and a large hotel, with and
## without a miss: every tap of the turn is an answer on a maths strip.
func test_rekenaandeel() -> void:
	alleen_spellen([SPEL])
	for geval in [[1, 3, true], [3, 3, false], [1, 4, false], [4, 4, true], [8, 4, false],
			[2, 5, true], [8, 5, false]]:
		var n: int = geval[0]
		var band: int = geval[1]
		var mis: bool = geval[2]
		var wat := "groep %d, %d gasten" % [band, n]
		_teller = {"reken": 0, "spel": 0}
		_op()
		_wereld(n, band, 2)
		var va_b := _va_begin()
		waar(Games.start(SPEL), "%s: het spel start" % wat)
		var b := Beurt.maak(n, band, 2)
		for nr in Beurt.aantal(b):
			var k := Beurt.kaart(b, nr)
			if mis:
				_tel("reken")
				_druk(_foute_knop(int(k["goed"])))
				await _wacht(Ui.MIS_PAUZE + 0.25)
			_tel("reken")
			_kies(int(k["goed"]))
			if nr + 1 < Beurt.aantal(b):
				await _naar_kaart(nr + 1)
		gelijk(str(_stand().get("stap", "")), "af", "%s: de beurt is af" % wat)
		var rb := Reken.beurt()
		var r := int(rb["reken"])
		var s := int(rb["spel"])
		print("[VA] taart %s: reken=%d spel=%d goed=%d budget=%d->%d" % [wat, r, s,
			int(rb["goed"]), va_b, Reken.budget()])
		waar(r >= s + 1, "%s: Reken.beurt() reken %d >= spel %d + 1" % [wat, r, s])
		gelijk(r, int(_teller["reken"]), "%s: Reken.beurt().reken = de teller" % wat)
		gelijk(s, int(_teller["spel"]), "%s: Reken.beurt().spel = de teller" % wat)
		waar(int(rb["goed"]) >= 1, "%s: Reken.goed() vuurde" % wat)
		waar(Reken.budget() > va_b, "%s: het budget steeg" % wat)
		_af()

# ------------------------------------------- vier schermen

## The game in the real shell at the four screens: every spot inside the
## frame and a real tap target; the card and its strip not over the cook or
## the tray; the big board large enough and over neither the cook nor the card.
func test_op_vier_schermen() -> void:
	alleen_spellen([SPEL])
	var bewaard: Dictionary = State.s.duplicate(true)
	var scherm_terug = Ui.get("_scherm")
	var rust_voor := Ui.rust_modus()
	Ui.zet_rust_modus(true)
	var boom := Engine.get_main_loop() as SceneTree
	for maat in SCHERMEN:
		var vp := SubViewport.new()
		vp.size = maat
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		boom.root.add_child(vp)
		var shell = (load("res://scenes/main.tscn") as PackedScene).instantiate()
		shell.set_meta("geen_start", true)
		vp.add_child(shell)
		for _f in 4:
			await boom.process_frame
		_wereld(4, 4)
		Hotel.start()
		for _f in 4:
			await boom.process_frame
		waar(Games.start(SPEL), "%s: het spel start" % str(maat))
		for _f in 4:
			await boom.process_frame
		var kader: Control = shell.get_node("Scherm/Kolom/Middenrij/Kaderdoos/Kader")
		_keur(kader.size, "%s som" % str(maat))
		gelijk(_strook().size(), 4, "%s: vier getallen op de strook" % str(maat))
		var dbg := Hits.debug()
		var gast := str(_stand().get("gast", ""))
		var dier := World.vlak_van_dier(gast)
		var dok: bool = maat.y >= 400
		if dok:
			gelijk(Ui.balk_kaart(), KAART, "%s: de som staat in de rekenbalk" % str(maat))
		for id in [KAART, STROOK]:
			if not dbg.has(id) or not dok:
				continue
			var r: Rect2 = dbg[id]["rect"]
			if dier.size.x > 0.0:
				waar(not r.has_point(dier.get_center()),
					"%s: %s staat niet over de kok (%s, %s)" % [str(maat), id, str(r), str(dier)])
		waar(dbg.has(BORD), "%s: het grote bord staat er" % str(maat))
		if dbg.has(BORD) and _bord() != null:
			var br: Rect2 = dbg[BORD]["rect"]
			var c := TaartBord.cellen(_bord().p)
			waar(br.size.x / c.x >= Spel.CEL_MIN - 0.5, "%s: een pannenkoek op het bord is groot genoeg (%s)"
				% [str(maat), str(br)])
			if dier.size.x > 0.0:
				waar(not br.has_point(dier.get_center()),
					"%s: het bord staat niet over de kok (%s, %s)" % [str(maat), str(br), str(dier)])
			for id in [KAART, STROOK]:
				if dbg.has(id):
					var andere: Rect2 = dbg[id]["rect"]
					var snij := br.intersection(andere)
					waar(snij.size.x <= 0.5 or snij.size.y <= 0.5,
						"%s: het bord ligt niet over %s (%s, %s)" % [str(maat), id, str(br), str(andere)])
		Games.stop()
		Ui.naamplaten_leeg()
		Hits.wis_alles()
		vp.queue_free()
		await boom.process_frame
		Ui.registreer_lagen(null, null, null)
	State.s = bewaard
	Ui.set("_scherm", scherm_terug)
	Ui.zet_rust_modus(rust_voor)
	Games.hersteek()

func _keur(kader: Vector2, wat: String) -> void:
	var dbg := Hits.debug()
	var eigen := 0
	for id in dbg.keys():
		var spot := Hits.spot(id)
		if spot == null or spot.door != SPEL:
			continue
		eigen += 1
		var d: Dictionary = dbg[id]
		var r: Rect2 = d["rect"]
		var s5_laag := str(id).begins_with(Ui.MIS_WOLK) and kader.y < 300.0
		waar(not bool(d["krap"]) or s5_laag, "%s: %s vond een echte plek" % [wat, id])
		waar(r.position.x >= -0.01 and r.position.y >= -0.01
			and r.end.x <= kader.x + 0.01 and r.end.y <= kader.y + 0.01,
			"%s: %s staat binnen het kader (%s)" % [wat, id, str(r)])
		if spot.kind == "tag" or int(d["laag"]) == Hits.Laag.VAST:
			continue
		waar(r.size.x >= 44.0 and r.size.y >= 44.0, "%s: %s is een tikdoel" % [wat, id])
	waar(eigen >= 1, "%s: het spel staat op het scherm (%d)" % [wat, eigen])

## The entry button on the stove in the full kitchen (voerkar and the other
## kitchen buttons beside it): inside the frame, no overlap, at four screens.
func test_de_ingang_past_in_de_keuken() -> void:
	var bewaard: Dictionary = State.s.duplicate(true)
	var scherm_terug = Ui.get("_scherm")
	var boom := Engine.get_main_loop() as SceneTree
	for maat in SCHERMEN:
		var vp := SubViewport.new()
		vp.size = maat
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		boom.root.add_child(vp)
		var shell = (load("res://scenes/main.tscn") as PackedScene).instantiate()
		shell.set_meta("geen_start", true)
		vp.add_child(shell)
		for _f in 4:
			await boom.process_frame
		_wereld(4, 4)
		Hotel.start()
		World.naar(KAMER)
		Hits.herbouw() if Hits.has_method("herbouw") else null
		for _f in 6:
			await boom.process_frame
		var dbg := Hits.debug()
		var ingang := ""
		for id in dbg.keys():
			var sp := Hits.spot(id)
			if sp != null and str(id).contains(SPEL) and sp.kind != "tag":
				ingang = str(id)
		waar(not ingang.is_empty(), "%s: de ingang staat in de keuken (%s)" % [str(maat), str(dbg.keys())])
		var kader: Control = shell.get_node("Scherm/Kolom/Middenrij/Kaderdoos/Kader")
		if not ingang.is_empty():
			var r: Rect2 = dbg[ingang]["rect"]
			waar(r.position.x >= -0.01 and r.position.y >= -0.01 and r.end.x <= kader.size.x + 0.01
				and r.end.y <= kader.size.y + 0.01, "%s: de ingang binnen het kader (%s)" % [str(maat), str(r)])
			for id in dbg.keys():
				if id == ingang or int(dbg[id]["laag"]) == Hits.Laag.VAST:
					continue
				var sp2 := Hits.spot(id)
				if sp2 == null or sp2.kind == "tag" or not sp2.knoop.visible:
					continue
				var snij := r.intersection(dbg[id]["rect"])
				waar(snij.size.x <= 0.5 or snij.size.y <= 0.5,
					"%s: de ingang overlapt %s niet (%s, %s)" % [str(maat), id, str(r), str(dbg[id]["rect"])])
		Hits.wis_alles()
		Ui.naamplaten_leeg()
		vp.queue_free()
		await boom.process_frame
		Ui.registreer_lagen(null, null, null)
	State.s = bewaard
	Ui.set("_scherm", scherm_terug)
	Games.hersteek()

# ------------------------------------------- de staande telefoon (2026-12-21)

## An upright phone (`Ui.staand`; before: a board of 200 x 130 beside the cook,
## a pancake of 11 and the number T in letters of 10): the camera stands so that
## the cook is at the foot of the room part (`DICHTBIJ`) and the tray has the
## whole width over him.
func test_staand_het_bord_boven_de_kok() -> void:
	alleen_spellen([SPEL])
	var bewaard: Dictionary = State.s.duplicate(true)
	var scherm_terug = Ui.get("_scherm")
	var rust_voor := Ui.rust_modus()
	Ui.zet_rust_modus(true)
	var boom := Engine.get_main_loop() as SceneTree
	for geval in [[Vector2i(360, 660), 4, 4, 1], [Vector2i(360, 660), 8, 5, 2], [Vector2i(360, 780), 8, 5, 3]]:
		var maat: Vector2i = geval[0]
		var wat := "%s, %d gasten, groep %d, dag %d" % [str(maat), geval[1], geval[2], geval[3]]
		var vp := SubViewport.new()
		vp.size = maat
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		boom.root.add_child(vp)
		var shell = (load("res://scenes/main.tscn") as PackedScene).instantiate()
		shell.set_meta("geen_start", true)
		vp.add_child(shell)
		for _f in 4:
			await boom.process_frame
		_wereld(geval[1], geval[2], geval[3])
		Hotel.start()
		for _f in 4:
			await boom.process_frame
		waar(Games.start(SPEL), "%s: het spel start" % wat)
		for _f in 8:
			await boom.process_frame
		waar(Ui.staand(), "%s: een staande telefoon" % wat)
		var kamer := Ui.kamer_deel().size
		var gast := str(_stand().get("gast", ""))
		var dier := World.vlak_van_dier(gast)
		waar(dier.size.x > 0.0 and dier.position.x >= 0.0 and dier.end.x <= kamer.x
			and dier.end.y <= kamer.y + 2.0, "%s: het dier staat heel in het kamerdeel (%s)" % [wat, str(dier)])
		var dbg := Hits.debug()
		waar(dbg.has(BORD), "%s: het grote bord staat er" % wat)
		if dbg.has(BORD):
			var r: Rect2 = dbg[BORD]["rect"]
			waar(r.position.x >= -0.01 and r.position.y >= -0.01 and r.end.x <= kamer.x + 0.01
				and r.end.y <= kamer.y + 0.01, "%s: het bord blijft boven het paneel (%s)" % [wat, str(r)])
			waar(not r.intersects(dier), "%s: het bord ligt niet over het dier (%s, %s)" % [wat, str(r), str(dier)])
			var c := TaartBord.cellen(_bord().p)
			var cel := minf(r.size.x / c.x, r.size.y / c.y)
			print("[probe] taart staand ", wat, " cel=%.1f bord=%s dier=%s" % [cel, str(r), str(dier)])
			waar(cel >= 17.0, "%s: een pannenkoek is te tellen (%.1f)" % [wat, cel])
		var plaatje: Rect2 = dbg.get(Ui.PLAAT + gast, {}).get("rect", Rect2())
		waar(not plaatje.has_point(dier.get_center()), "%s: zijn naam staat niet over zijn snuit" % wat)
		Games.stop()
		Ui.naamplaten_leeg()
		Hits.wis_alles()
		vp.queue_free()
		await boom.process_frame
		Ui.registreer_lagen(null, null, null)
	State.s = bewaard
	Ui.set("_scherm", scherm_terug)
	Ui.zet_rust_modus(rust_voor)
	Games.hersteek()
