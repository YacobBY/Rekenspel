extends Proef
## Het recept — de bakkerij (golf3, 2026-12-11), headless.
##
## Fase 1: de sommen van `ReceptBeurt` per groep en per dag, het zaad, de
## afleiders (klassieke slips, precies één goed antwoord op de strook) en de
## tekstregels (HOTEL.md §9).

const SPEL := "recept"
const KAMER := "bakkerij"
const KAART := "rc_kaart"
const STROOK := "rc_kaart_keuzes"
const TABEL := "rc_tabel"
const BORD := "rc_bord"
const RUST := "rust_rc_bord"
const LEKKER := "rc_lekker"
const Beurt := preload("res://games/recept/beurt.gd")
const Spel := preload("res://games/recept/spel.gd")

const SCHERMEN := [Vector2i(1024, 768), Vector2i(768, 1024), Vector2i(360, 740),
	Vector2i(740, 360)]

var _laag: Control = null
var _bewaard: Dictionary = {}
var _rust_voor := false

## Elke N (1 … 8) en 60 dagen in groep `band`.
func _elke(band: int, fn: Callable) -> void:
	for n in range(1, 9):
		for dag in range(1, 61):
			fn.call(n, dag, Beurt.maak(n, band, dag))

## De vier knoppen van de strook zoals het spel ze bouwt (`ui/afleiders.gd`).
func _strook(v: Dictionary, zaad: int) -> Array[int]:
	return Afleiders.vier(int(v["goed"]), zaad, {"liever": v["liever"],
		"min": int(v["min"]), "max": int(v["max"]), "spreid": true})

## De strook van vraag `i` op dag `dag` precies zoals het scherm hem bouwt
## (`spel.gd::_kaart_neer`: het zaad van het spel en `spreid: true`).
func _strook_spel(v: Dictionary, dag: int, i: int) -> Array[int]:
	return _strook(v, SpelScript.zaad(dag, i))

const SpelScript := preload("res://games/recept/spel.gd")

## Blinde controle 2026-12-11: met drie vaste slips stond het goede antwoord in
## groep 4 in 94 % van de beurten op knop 3 en op kaart 2 van groep 5 altijd op
## knop 2.  Nu: over N 1 … 8 × 60 dagen staat het goede antwoord per kaart op
## elk van de vier plekken in 15 … 35 % van de beurten.
func test_de_plek_van_het_goede_antwoord_is_gespreid() -> void:
	groep3()
	for band in [3, 4, 5]:
		var tel := {}
		_elke(band, func(n: int, dag: int, b: Dictionary) -> void:
			var i := 0
			for v in b["vragen"]:
				var vier := _strook_spel(v, dag, i)
				var sleutel := "%d" % i
				if not tel.has(sleutel):
					tel[sleutel] = [0, 0, 0, 0]
				tel[sleutel][vier.find(int(v["goed"]))] += 1
				i += 1)
		for sleutel in tel:
			var p: Array = tel[sleutel]
			var som := 0
			for x in p:
				som += int(x)
			print("  plek van goed, groep %d kaart %s: %s" % [band, sleutel, str(p)])
			for k in 4:
				var deel := float(p[k]) / float(som)
				waar(deel >= 0.15 and deel <= 0.35,
					"groep %d kaart %s: plek %d in %.0f %% (%s)" % [band, sleutel, k + 1, deel * 100.0, str(p)])

## Eén tabel: de kolom van de groep is b·m, elke rij is per · m, het lege vakje
## is het goede antwoord van de eerste kaart.
func _tabel_klopt(b: Dictionary) -> void:
	var t: Dictionary = b["tabel"]
	var k: Array = t["kolommen"]
	var m := int(b["factor"])
	gelijk(int(k[1]), int(k[0]) * m, "de groep is %d × zoveel dieren" % m)
	for r in t["rijen"]:
		gelijk(int(r["getallen"][1]), int(r["getallen"][0]) * m, "elke rij gaat × %d" % m)
	var leeg: Array = t["leeg"]
	gelijk(int(leeg[1]), 1, "het lege vakje staat in de kolom van de groep")
	var x := int(t["rijen"][int(leeg[0])]["getallen"][1])
	gelijk(int(b["vragen"][0]["goed"]), x, "het lege vakje is het antwoord")

func test_groep4_een_tabel_met_een_leeg_vakje() -> void:
	var factoren := {}
	var dingen := {}
	_elke(4, func(n: int, dag: int, b: Dictionary) -> void:
		gelijk(str(b["soort"]), "tabel", "groep 4 soort")
		gelijk((b["vragen"] as Array).size(), 1, "groep 4: één kaart")
		gelijk((b["tabel"]["rijen"] as Array).size(), 1, "groep 4: één rij")
		_tabel_klopt(b)
		var m := int(b["factor"])
		factoren[m] = true
		waar(m >= 2 and m <= 5, "factor 2 … 5 (%d)" % m)
		var lo := clampi(2 + (n - 1) / 3, 2, 5)
		waar(m >= lo and m <= mini(lo + 1, 5), "de factor groeit met N (N %d, m %d)" % [n, m])
		var bb := int(b["tabel"]["kolommen"][0])
		var e := int(b["tabel"]["rijen"][0]["getallen"][0])
		waar(bb >= 2 and bb <= 5, "het recept is voor 2 … 5 dieren")
		waar(bb != e, "dieren en eieren verschillen: + is nooit even goed als ×")
		var v: Dictionary = b["vragen"][0]
		waar(int(v["goed"]) <= 60, "hooguit 60 (%s)" % v["som"])
		gelijk(int(v["goed"]), e * m, "het antwoord is %d × %d" % [m, e])
		waar((v["liever"] as Array).has(e + bb * m - bb), "de optelslip is een keuze: " + str(v["som"]))
		dingen[str(b["tabel"]["rijen"][0]["ding"])] = true)
	for m in [2, 3, 4, 5]:
		waar(factoren.has(m), "factor %d komt voor" % m)
	gelijk(dingen.size(), Beurt.DINGEN.size(), "elk ding komt voor")

func test_groep4_concreet() -> void:
	# één vaste beurt, zodat de spec een echt voorbeeld noemt
	var b := Beurt.maak(4, 4, 1)
	var v: Dictionary = b["vragen"][0]
	var t: Dictionary = b["tabel"]
	var bb := int(t["kolommen"][0])
	var g := int(t["kolommen"][1])
	var e := int(t["rijen"][0]["getallen"][0])
	gelijk(str(v["som"]), "%d ▸ %d · %d ▸ __" % [bb, e, g],
		"de som noemt de getallen van het bord")
	gelijk(int(v["goed"]), e * g / bb, "het goede antwoord")
	print("  voorbeeld groep 4 (N 4, dag 1): %s ▸ %d, liever %s" % [v["som"], v["goed"], str(v["liever"])])

func test_groep5_twee_rijen_en_het_ding_dat_op_is() -> void:
	var lege_rij := {}
	var op := {}
	_elke(5, func(n: int, dag: int, b: Dictionary) -> void:
		gelijk(str(b["soort"]), "tabel2", "groep 5 soort")
		gelijk((b["vragen"] as Array).size(), 2, "groep 5: twee kaarten")
		var rijen: Array = b["tabel"]["rijen"]
		gelijk(rijen.size(), 2, "groep 5: twee rijen")
		waar(str(rijen[0]["ding"]) != str(rijen[1]["ding"]), "twee verschillende dingen")
		waar(int(rijen[0]["getallen"][0]) != int(rijen[1]["getallen"][0]), "twee verschillende hoeveelheden")
		_tabel_klopt(b)
		lege_rij[int(b["tabel"]["leeg"][0])] = true
		var v1: Dictionary = b["vragen"][0]
		waar(int(v1["goed"]) <= 100, "kaart 1 hooguit 100 (%s)" % v1["som"])
		var ander := int(rijen[1 - int(b["tabel"]["leeg"][0])]["getallen"][1])
		waar((v1["liever"] as Array).has(ander), "de andere rij is een keuze: " + str(v1["som"]))
		# kaart 2: de voorraadkast
		var vr: Dictionary = b["voorraad"]
		var v2: Dictionary = b["vragen"][1]
		gelijk(str(v2["id"]), "genoeg", "kaart 2 is de voorraadkast")
		var kan: Array = []
		for i in 2:
			var r: Dictionary = vr["rijen"][i]
			gelijk(int(r["per"]), int(rijen[i]["getallen"][0]), "één keer bakken = het recept")
			waar(int(r["heb"]) <= 99, "hooguit 99 in de kast (%d)" % int(r["heb"]))
			# review 2026-12-11: delers tot 17 (`97 : 16`) waren boven groep 5
			waar(int(r["per"]) >= 2 and int(r["per"]) <= 10,
				"delen binnen de tafels: het recept vraagt hooguit 10 (%s)" % str(v2["som"]))
			kan.append(int(r["heb"]) / int(r["per"]))
		waar(int(kan[0]) != int(kan[1]), "precies één ding is het eerst op")
		gelijk(int(v2["goed"]), mini(int(kan[0]), int(kan[1])), "het ding dat op is beslist")
		waar(int(v2["goed"]) >= 2 and int(v2["goed"]) <= 9, "2 … 9 keer bakken (%d)" % int(v2["goed"]))
		waar((v2["liever"] as Array).has(maxi(int(kan[0]), int(kan[1]))),
			"de slip 'het meeste beslist' is een keuze: " + str(v2["som"]))
		op[int(vr["op"])] = true)
	waar(lege_rij.has(0) and lege_rij.has(1), "het lege vakje staat in beide rijen")
	waar(op.has(0) and op.has(1), "elk van beide dingen is soms het eerst op")

func test_groep5_concreet() -> void:
	var b := Beurt.maak(6, 5, 3)
	var v2: Dictionary = b["vragen"][1]
	var r: Array = b["voorraad"]["rijen"]
	gelijk(str(v2["som"]), "%s %d : %d · %s %d : %d" % [r[0]["icoon"], r[0]["heb"], r[0]["per"],
		r[1]["icoon"], r[1]["heb"], r[1]["per"]], "de som noemt de voorraad en het recept, met pictogrammen")
	print("  voorbeeld groep 5 (N 6, dag 3): %s ▸ %d; %s ▸ %d" % [b["vragen"][0]["som"],
		b["vragen"][0]["goed"], v2["som"], v2["goed"]])

func test_groep3_het_dubbele() -> void:
	groep3()
	_elke(3, func(n: int, dag: int, b: Dictionary) -> void:
		gelijk(str(b["soort"]), "dubbel", "groep 3 soort")
		gelijk(int(b["factor"]), 2, "groep 3 verdubbelt")
		_tabel_klopt(b)
		var v: Dictionary = b["vragen"][0]
		waar(int(v["goed"]) <= 12, "groep 3 blijft tot 12 (%s)" % v["som"])
		waar(not str(v["som"]).contains("×") and not str(v["som"]).contains(" : "), "geen × of :"))

func test_zelfde_dag_zelfde_vraag() -> void:
	for band in [3, 4, 5]:
		var a := Beurt.maak(4, band, 7)
		gelijk(str(a), str(Beurt.maak(4, band, 7)), "herladen geeft dezelfde beurt in groep %d" % band)
		var anders := false
		for dag in range(8, 15):
			anders = anders or str(Beurt.maak(4, band, dag)) != str(a)
		waar(anders, "groep %d: een andere dag geeft een andere vraag" % band)

## Review 2026-12-11: `maak(N, band, dag)` alone gave the same sum all day (one
## remembered tap per replay).  The turn number of the day is in the seed.
func test_een_tweede_beurt_op_een_dag_is_een_andere_som() -> void:
	var anders := 0
	var totaal := 0
	for band in [4, 5]:
		for n in range(1, 9):
			for dag in range(1, 21):
				var a := Beurt.maak(n, band, dag, 0)
				var b := Beurt.maak(n, band, dag, 1)
				gelijk(str(Beurt.maak(n, band, dag)), str(a), "zonder beurtnummer: beurt 0")
				gelijk(str(Beurt.maak(n, band, dag, 1)), str(b), "zelfde nummer, zelfde beurt")
				totaal += 1
				if str(a["vragen"]) != str(b["vragen"]):
					anders += 1
	waar(anders * 10 >= totaal * 9, "de tweede beurt vraagt iets anders (%d van %d)" % [anders, totaal])

## Op de strook (vier knoppen, `Afleiders.vier`) staat precies één goed
## antwoord, alle vier verschillend, binnen min … max, en de slips van het
## spel staan erop (de eerste afleider is altijd een slip, nooit opvulling).
func test_de_strook_heeft_precies_een_goed_antwoord() -> void:
	for band in [3, 4, 5]:
		_elke(band, func(n: int, dag: int, b: Dictionary) -> void:
			var i := 0
			for v in b["vragen"]:
				var vier := _strook_spel(v, dag, i)
				gelijk(vier.size(), 4, "vier knoppen")
				gelijk(vier.count(int(v["goed"])), 1, "precies één goed: %s %s" % [v["som"], vier])
				var uniek := {}
				for x in vier:
					uniek[x] = true
					waar(x >= int(v["min"]) and x <= int(v["max"]), "binnen het bereik: %d" % x)
				gelijk(uniek.size(), 4, "vier verschillende getallen")
				# gespreid: per kant gaan de slips voor; minstens één staat erop
				var slips := 0
				for x in v["liever"]:
					if vier.has(int(x)):
						slips += 1
				waar(slips >= 1, "een slip staat op de strook: %s %s" % [v["som"], vier])
				waar((v["liever"] as Array).size() >= 3, "minstens drie slips")
				i += 1)

func test_zinnen_volgen_de_tekstregels() -> void:
	if Ui.thema == null or Ui.thema.default_font == null:
		Ui._bouw_thema(17)
	for regel in Beurt.vragen():
		waar(Ui.keur_regel(SPEL, regel), "past op de kaart: %s" % regel)
		waar(regel.length() <= 28, "één regel op een telefoon van 360: %s" % regel)
		gelijk(Ui.mist_tekens(regel).size(), 0, "elk teken staat in de lettertypen: " + regel)
	var alles: Array = [Beurt.ICOON, Beurt.ICOON_AF, "🛏"]
	alles.append_array(Beurt.zinnen())
	for d in Beurt.DINGEN:
		alles.append(str(d["icoon"]))
	for zin in alles:
		var s := str(zin)
		waar(s.split(" ", false).size() <= 8, "≤ 8 woorden: " + s)
		waar(s.length() <= 40, "≤ 40 tekens: " + s)
		gelijk(Ui.mist_tekens(s).size(), 0, "elk teken staat in de lettertypen: " + s)
	for band in [3, 4, 5]:
		for n in range(1, 9):
			for dag in range(1, 15):
				for v in Beurt.maak(n, band, dag)["vragen"]:
					var som := str(v["som"])
					waar(som.length() <= 20, "de som past op een telefoon: " + som)
					waar(som.contains("__") or str(v["id"]) == "genoeg", "het vakje in de som: " + som)
					gelijk(Ui.mist_tekens(som).size(), 0, "elk teken van de som staat erin: " + som)
	waar(Ui.keur_taak(SPEL, "%s %s" % [Beurt.ICOON, Beurt.TAAK]), "taakkaartje ≤ 6 woorden")

## Pas na het goede antwoord is het vakje gevuld (`tabel_af`); de tabel van de
## vraag zelf laat het leeg.
func test_het_vakje_vult_zich_pas_na_goed() -> void:
	var b := Beurt.maak(5, 4, 2)
	gelijk((b["tabel"]["leeg"] as Array).size(), 2, "de vraag heeft een leeg vakje")
	gelijk((Beurt.tabel_af(b)["leeg"] as Array).size(), 0, "na goed is het vakje vol")
	gelijk((b["tabel"]["leeg"] as Array).size(), 2, "tabel_af verandert de beurt zelf niet")
	waar(Beurt.af_regel(b, 0).begins_with(Beurt.ICOON_AF), "de af-zin")

# ================================================================ fase 2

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
		State.vloer = mini(State.BAND_MIN, band)
		State.s["kunnen"] = band
		gelijk(State.band(), band, "de band is %d bij %d gasten" % [band, n])
	return uit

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
		fout("%s staat niet op de strook (%s)" % [naam, str(_strook_namen())])
		return false
	(k as BaseButton).pressed.emit()
	return true

func _kies(getal: int) -> bool:
	return _druk("Kn%d" % getal)

func _strook_namen() -> Array[String]:
	var uit: Array[String] = []
	var strook := _knoop(STROOK)
	var rij := strook.get_node_or_null("Rij") if strook != null else null
	if rij == null:
		return uit
	for k in rij.get_children():
		uit.append(str(k.name))
	return uit

func _foute_knop(goed: int) -> String:
	for k in _strook_namen():
		if k != "Kn%d" % goed:
			return k
	return ""

func _kaart_tekst(deel: String) -> String:
	var k := _knoop(KAART)
	if k == null:
		return ""
	var l := k.get_node_or_null(deel) as Label
	return "" if l == null else l.text

## De som zoals de kaart hem toont: het vakje `__` is een eigen hokje.
func _som(v: Dictionary) -> String:
	return str(v["som"]).split("__")[0].strip_edges()

func _stand() -> Dictionary:
	var d = State.spel_data(SPEL).get("stand", {})
	return d if typeof(d) == TYPE_DICTIONARY else {}

func _tabel() -> ReceptTabel:
	return _knoop(TABEL) as ReceptTabel

func _wacht(s: float) -> void:
	var boom := Engine.get_main_loop() as SceneTree
	await boom.create_timer(s).timeout

func _hoor(s: float, fn: Callable) -> Array[String]:
	var gehoord: Array[String] = []
	var hoor := func(naam: String) -> void: gehoord.append(naam)
	var was := [Snd._wakker, Snd._uit]
	Snd._wakker = true
	Snd._uit = false
	for naam in Snd.WERELD_MS:
		Snd._laatst.erase(naam)
	Snd.gespeeld.connect(hoor)
	fn.call()
	if s > 0.0:
		await _wacht(s)
	Snd.gespeeld.disconnect(hoor)
	Snd._wakker = bool(was[0])
	Snd._uit = bool(was[1])
	if not Snd._wakker or Snd._uit:
		Snd._zwijg()
	return gehoord

func test_aanmelding() -> void:
	waar(Games.lijst().has(SPEL), "de mapscan vindt het recept")
	var d := Games.definitie(SPEL)
	gelijk(str(d.get("naam", "")), "Het recept", "naam")
	gelijk(str(d.get("kamer", "")), KAMER, "in de bakkerij")
	gelijk(bool(d.get("stub", true)), false, "speelbaar")
	var hs: Dictionary = d.get("hotspot", {})
	gelijk(str(hs.get("rust", "")), RUST, "de ingang hangt aan het rustende bord")
	gelijk(str(hs.get("icoon", "")), Beurt.ICOON, "icoon")
	gelijk(str(hs.get("label", "")), Beurt.KNOP, "label: pictogram én woord")
	var anker := World.mik(Spel.ANKER, KAMER)
	waar(not anker.is_empty(), "de meelzak staat in de bakkerij")
	gelijk(float(anker.get("x", 0)) + float(hs["dx"]), float(Spel.BORD_X), "x van het bord")
	gelijk(float(anker.get("z", 0)) + float(hs["dz"]), float(Spel.BORD_Z), "z van het bord")
	waar(Art.heeft_model(Spel.MODEL_BORD), "Art kent het bord")
	waar(not Art.model(Spel.MODEL_BORD, {}).is_empty(), "het rustende bord heeft voxels")
	waar(not Art.model(Spel.MODEL_BORD, {"vol": true}).is_empty(), "het volle bord ook")
	var unlock: Callable = d["unlock"]
	waar(not unlock.call(0, 4) and unlock.call(1, 4), "vanaf één gast")
	var kan: Callable = d["kan"]
	waar(not kan.call({"gasten": [{"bed": ""}]}), "een gast zonder bed bakt nog niet")
	waar(kan.call({"gasten": [{"bed": "bed1"}]}), "een gast met een bed wel")
	var taak: Dictionary = d.get("taak", {})
	gelijk(str(taak.get("id", "")), SPEL, "taak id")
	waar(Ui.keur_taak(SPEL, str(taak.get("tekst", ""))), "het briefje heeft ≤ 6 woorden")

## Een hele beurt per groep, met een misser op de laatste kaart: de bakker is
## sip, het vakje blijft leeg, dezelfde vier getallen; dan goed: één ster.
func test_een_beurt_per_band() -> void:
	alleen_spellen([SPEL])
	for geval in [[3, 3], [4, 4], [7, 5]]:
		var n: int = geval[0]
		var band: int = geval[1]
		var dag := 2
		_op()
		_wereld(n, band, dag)
		var wat := "groep %d" % band
		var b := Beurt.maak(n, band, dag)
		var sterren := int(State.s["sterren"])
		waar(Games.start(SPEL), "%s: het spel start" % wat)
		gelijk(World.kamer_nu(), KAMER, "%s: in de bakkerij" % wat)
		var gast := str(_stand().get("gast", ""))
		var dier = World.dier(gast)
		waar(dier != null and absf(dier.x - Spel.GAST_X) + absf(dier.z - Spel.GAST_Z) <= 1.0,
			"%s: de bakker staat bij het bord" % wat)
		var t := _tabel()
		waar(t != null, "%s: het receptenbord staat groot in beeld" % wat)
		if t != null:
			var vak: Array = ReceptTabel.vakjes(t.p)
			var leeg := int(b["tabel"]["leeg"][0])
			gelijk(str(vak[leeg + 1][2]), "", "%s: het vakje is leeg" % wat)
			waar((t.p["kast"] as Array).is_empty(), "%s: de kast is nog dicht" % wat)
		var vragen: Array = b["vragen"]
		for i in vragen.size():
			var v: Dictionary = vragen[i]
			gelijk(_kaart_tekst("Kolom/Regel"), "%s %s" % [v["icoon"], v["regel"]], "%s kaart %d: de vraag" % [wat, i + 1])
			gelijk(_kaart_tekst("Kolom/Rij/Som"), UiTekst.schoolteken(_som(v)), "%s kaart %d: de som" % [wat, i + 1])
			var keuzes := _strook_namen()
			gelijk(keuzes.size(), 4, "%s: vier getallen" % wat)
			# review 2026-12-11: the spread test builds the strip itself; the
			# REAL strip must be that same strip (`spreid` reaches Afleiders)
			var verwacht: Array[String] = []
			for x in _strook_spel(v, dag, i):
				verwacht.append("Kn%d" % x)
			gelijk(str(keuzes), str(verwacht), "%s kaart %d: de strook op het scherm is de gespreide" % [wat, i + 1])
			if i == vragen.size() - 1:
				var voor := beeld(SPEL)
				var mis := _foute_knop(int(v["goed"]))
				_druk(mis)
				waar(is_sip(gast), "%s: de bakker is teleurgesteld" % wat)
				waar(mis_wolk(KAART, gast), "%s: 🔄 Nog een keer" % wat)
				gelijk(str(_stand().get("stap", "")), "som", "%s: dezelfde vraag" % wat)
				gelijk(int(State.s["sterren"]), sterren, "%s: een misser geeft niets" % wat)
				gelijk(_kaart_tekst("Kolom/Hulp"), "", "%s: geen hulpregel" % wat)
				await _wacht(Ui.MIS_PAUZE + 0.25)
				niets_erbij(voor, beeld(SPEL), wat)
				gelijk(str(_strook_namen()), str(keuzes), "%s: dezelfde vier getallen" % wat)
				gelijk(int(State.s["sterren"]), sterren, "%s: nog geen ster" % wat)
			var gehoord := await _hoor(0.0, func() -> void: _kies(int(v["goed"])))
			waar(gehoord.has("ja"), "%s kaart %d: dat klopt (%s)" % [wat, i + 1, str(gehoord)])
			if i < vragen.size() - 1:
				gelijk(int(State.s["sterren"]), sterren, "%s: nog geen ster na kaart 1" % wat)
				gelijk(int(_stand().get("vraag", 0)), 1, "%s: nu kaart 2" % wat)
				await _wacht(Spel.KAST_S + 0.2)
				t = _tabel()
				waar(t != null and not (t.p["kast"] as Array).is_empty(), "%s: de kast is open" % wat)
				waar(t != null and bool(t.p.get("recept", false)), "%s: het recept (één keer bakken) is omlijnd" % wat)
				if t != null:
					gelijk(str(ReceptTabel.vakjes(t.p)[int(b["tabel"]["leeg"][0]) + 1][2]),
						str(int(v["goed"])), "%s: het getal staat in het vakje" % wat)
		gelijk(int(State.s["sterren"]), sterren + 1, "%s: één ster" % wat)
		gelijk(str(_stand().get("stap", "")), "af", "%s: af" % wat)
		var later := await _hoor(Spel.BAK_S + 0.4, func() -> void: pass)
		waar(later.has("hoera"), "%s: hoera (%s)" % [wat, str(later)])
		gelijk(_kaart_tekst("Kolom/Regel"), "%s %s" % [Beurt.ICOON_AF, Beurt.slot_zin(b)],
			"%s: de slotzin past bij de laatste vraag" % wat)
		waar(_knoop(STROOK) == null, "%s: geen strook meer" % wat)
		await _wacht(Spel.AF_S + 0.3)
		gelijk(Games.actief(), "", "%s: het spel is vanzelf dicht" % wat)
		waar(not World.decor_plek(RUST, KAMER).is_empty(), "%s: het rustende bord is terug" % wat)
		_af()

## Review 2026-12-11: a second turn on the same day asked the same sum.  The
## finished turn raises `beurt_nr`; the next one is built from it.
func test_een_tweede_beurt_op_dezelfde_dag() -> void:
	alleen_spellen([SPEL])
	var dag := 2
	while str(Beurt.maak(4, 4, dag, 0)["vragen"]) == str(Beurt.maak(4, 4, dag, 1)["vragen"]):
		dag += 1
	_op()
	_wereld(4, 4, dag)
	waar(Games.start(SPEL), "het spel start")
	var b1 := Beurt.maak(4, 4, dag, 0)
	gelijk(str((Games._knoop as Node).beurt()), str(b1), "de eerste beurt van de dag")
	_kies(int(b1["vragen"][0]["goed"]))
	gelijk(str(_stand().get("stap", "")), "af", "de eerste beurt is af")
	gelijk(int(State.spel_data(SPEL).get("beurt_nr", 0)), 1, "de beurt telt")
	await _wacht(Spel.BAK_S + Spel.AF_S + 0.4)
	gelijk(Games.actief(), "", "het spel is dicht")
	waar(Games.start(SPEL), "nog een keer, dezelfde dag")
	gelijk(int(_stand().get("nr", -1)), 1, "de tweede beurt van de dag")
	var b2: Dictionary = (Games._knoop as Node).beurt()
	gelijk(str(b2), str(Beurt.maak(4, 4, dag, 1)), "de beurt komt uit beurt 1")
	waar(str(b2["vragen"]) != str(b1["vragen"]), "een andere som dan de eerste")
	_af()

## R2: een gemiste vraag komt onveranderd terug na stoppen, herladen, een
## nieuwe dag, een andere groep en een gast minder; in groep 5 ook kaart 2.
func test_een_gemiste_vraag_komt_onveranderd_terug() -> void:
	alleen_spellen([SPEL])
	for band in [4, 5]:
		var n := 5 if band == 4 else 8
		_op()
		_wereld(n, band, 2)
		waar(Games.start(SPEL), "het spel start")
		var b := Beurt.maak(n, band, 2)
		var st0 := int(State.s["sterren"])
		if band == 5:
			_kies(int(b["vragen"][0]["goed"]))
			await _wacht(Spel.KAST_S + 0.2)
			# card 1 right, no miss yet: leaving and coming back asks card 2,
			# the kast stays open, card 1 is not asked again (review: untested)
			Games.stop()
			waar(Games.start(SPEL), "groep 5: na kaart 1 weer open")
			gelijk(int(_stand().get("vraag", 0)), 1, "groep 5: nog steeds kaart 2")
			gelijk(_kaart_tekst("Kolom/Rij/Som"), UiTekst.schoolteken(_som(b["vragen"][1])), "groep 5: kaart 2, niet kaart 1")
			var tk := _tabel()
			waar(tk != null and not (tk.p["kast"] as Array).is_empty(), "groep 5: de kast blijft open")
		var v: Dictionary = b["vragen"][(b["vragen"] as Array).size() - 1]
		var som := _kaart_tekst("Kolom/Rij/Som")
		gelijk(som, UiTekst.schoolteken(_som(v)), "groep %d: de laatste kaart" % band)
		var keuzes := _strook_namen()
		_druk(_foute_knop(int(v["goed"])))
		await _wacht(Ui.MIS_PAUZE + 0.25)
		for stap in ["terug", "herladen", "een nieuwe dag", "een andere band", "een gast minder"]:
			Games.stop()
			match stap:
				"herladen":
					State.s = JSON.parse_string(JSON.stringify(State.s))
				"een nieuwe dag":
					Hotel.morgen()
				"een andere band":
					groep3()
					State.s["kunnen"] = 2
				"een gast minder":
					(State.s["gasten"] as Array).pop_back()
					World.sync(State.s["gasten"])
			waar(Games.start(SPEL), "groep %d, %s: het spel start" % [band, stap])
			gelijk(str(_stand().get("stap", "")), "som", "groep %d, %s: de vraag staat open" % [band, stap])
			gelijk(_kaart_tekst("Kolom/Rij/Som"), som, "groep %d, %s: dezelfde som" % [band, stap])
			gelijk(str(_strook_namen()), str(keuzes), "groep %d, %s: dezelfde vier getallen" % [band, stap])
			gelijk(int(State.s["sterren"]), st0, "groep %d, %s: geen ster" % [band, stap])
		var st := int(State.s["sterren"])
		_kies(int(v["goed"]))
		gelijk(int(State.s["sterren"]), st + 1, "groep %d: nu de ster" % band)
		_af()

## R1 met de echte Rekenwacht: per groep een kleine en een grote N.
func test_rekenaandeel() -> void:
	alleen_spellen([SPEL])
	for geval in [[1, 4, true], [6, 4, false], [7, 5, false], [8, 5, true], [3, 3, false]]:
		var n: int = geval[0]
		var band: int = geval[1]
		var mis: bool = geval[2]
		var wat := "groep %d, %d gasten" % [band, n]
		_op()
		_wereld(n, band, 2)
		Reken.voor_test()
		for _i in Reken.BUDGET_MAX - 6:
			Reken.tik("spel", "test:va")
		var budget := Reken.budget()
		waar(Games.start(SPEL), "%s: het spel start" % wat)
		var b := Beurt.maak(n, band, 2)
		var tikken := 0
		for i in (b["vragen"] as Array).size():
			var v: Dictionary = b["vragen"][i]
			if mis:
				_druk(_foute_knop(int(v["goed"])))
				tikken += 1
				await _wacht(Ui.MIS_PAUZE + 0.25)
			_kies(int(v["goed"]))
			tikken += 1
			if i < (b["vragen"] as Array).size() - 1:
				await _wacht(Spel.KAST_S + 0.2)
		var rb := Reken.beurt()
		print("[VA] recept %s: reken=%d spel=%d goed=%d" % [wat, int(rb["reken"]), int(rb["spel"]), int(rb["goed"])])
		var r := int(rb["reken"])
		var s := int(rb["spel"])
		waar(r >= s + 1, "%s: R1 reken %d >= spel %d + 1" % [wat, r, s])
		gelijk(int(rb["reken"]), tikken, "%s: elke tik op de strook is rekenen" % wat)
		gelijk(int(rb["spel"]), 0, "%s: geen spel-tik" % wat)
		waar(Reken.budget() > budget, "%s: het budget steeg" % wat)
		_af()

func test_op_vier_schermen() -> void:
	alleen_spellen([SPEL])
	var bewaard: Dictionary = State.s.duplicate(true)
	var scherm_terug = Ui.get("_scherm")
	var rust_voor := Ui.rust_modus()
	Ui.zet_rust_modus(true)
	var boom := Engine.get_main_loop() as SceneTree
	for maat in SCHERMEN:
		for band in [4, 5]:
			var n := 4 if band == 4 else 7
			var vp := SubViewport.new()
			vp.size = maat
			vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
			boom.root.add_child(vp)
			var shell = (load("res://scenes/main.tscn") as PackedScene).instantiate()
			shell.set_meta("geen_start", true)
			vp.add_child(shell)
			for _f in 4:
				await boom.process_frame
			_wereld(n, band)
			Hotel.start()
			for _f in 4:
				await boom.process_frame
			var wat := "%s groep %d" % [str(maat), band]
			waar(Games.start(SPEL), "%s: het spel start" % wat)
			for _f in 4:
				await boom.process_frame
			var kader: Control = shell.get_node("Scherm/Kolom/Middenrij/Kaderdoos/Kader")
			var b := Beurt.maak(n, band, 2)
			for i in (b["vragen"] as Array).size():
				_keur(kader.size, "%s kaart %d" % [wat, i + 1])
				gelijk(_strook_namen().size(), 4, "%s: vier getallen" % wat)
				var dbg := Hits.debug()
				var dier := World.vlak_van_dier(str(_stand().get("gast", "")))
				waar(dbg.has(TABEL), "%s: het grote bord staat er" % wat)
				if dbg.has(TABEL):
					var br: Rect2 = dbg[TABEL]["rect"]
					var c := ReceptTabel.cellen(_tabel().p)
					waar(br.size.y / c.y >= Spel.CEL_MIN - 0.5, "%s: het bord is groot genoeg (%s)" % [wat, str(br)])
					if dier.size.x > 0.0:
						waar(not br.has_point(dier.get_center()), "%s: het bord staat niet over de bakker" % wat)
					for id in [KAART, STROOK]:
						if dbg.has(id):
							var snij := br.intersection(dbg[id]["rect"])
							waar(snij.size.x <= 0.5 or snij.size.y <= 0.5,
								"%s: het bord ligt niet over %s (%s, %s)" % [wat, id, str(br), str(dbg[id]["rect"])])
				_kies(int(b["vragen"][i]["goed"]))
				await _wacht(Spel.KAST_S + 0.3)
				for _f in 3:
					await boom.process_frame
			_keur(kader.size, "%s af" % wat)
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

# ------------------------------------------------------------ de beloning

## The payoff (2026-12-17, "levendig"): while the dough bakes the right column
## of the big board counts up recipe by recipe (4, 8, 12, 16 animals; 11, 22,
## 33, 44 scoops) — never after a miss, gone with `stop()`, and with levendig
## off the turn ends exactly as before.
func _tot_de_laatste_vraag(levendig: bool) -> Dictionary:
	alleen_spellen([SPEL])
	_op()
	if levendig:
		Ui.zet_rust_modus(false)
		World.sfeer.aan = true
	_wereld(4, 4, 2)
	World.naar(KAMER)
	waar(Games.start(SPEL), "het spel start")
	var eind := Time.get_ticks_msec() + 12000
	while Time.get_ticks_msec() < eind and _knoop(STROOK) == null:
		await (Engine.get_main_loop() as SceneTree).process_frame
	waar(_knoop(STROOK) != null, "de vraag staat er")
	return Beurt.maak(4, 4, 2)

## Frames for `s` seconds: every count the big board showed, in order.
func _tellen(s: float) -> Array:
	var uit: Array = []
	var eind := Time.get_ticks_msec() + int(s * 1000.0)
	while Time.get_ticks_msec() < eind:
		var t := _tabel()
		if t != null and t.p.has("tel") and (uit.is_empty() or int(uit.back()) != int(t.p["tel"])):
			uit.append(int(t.p["tel"]))
		await (Engine.get_main_loop() as SceneTree).process_frame
	return uit

func test_beloning_het_recept_telt_op() -> void:
	var b: Dictionary = await _tot_de_laatste_vraag(true)
	var spel := Games._knoop
	var v: Dictionary = (b["vragen"] as Array).back()
	var k: Array = b["tabel"]["kolommen"]
	var m := int(k[1]) / int(k[0])
	waar(m >= 2, "het recept gaat %d keer" % m)
	_druk(_foute_knop(int(v["goed"])))
	gelijk(await _tellen(Ui.MIS_PAUZE + 0.3), [], "na een misser telt het bord niet")
	gelijk(int(spel.feest_n()), 0, "geen beloning na een misser")
	_kies(int(v["goed"]))
	var gezien := await _tellen(Spel.FEEST_EERST + Spel.FEEST_TEL * m + 0.4)
	gelijk(gezien, range(1, m + 1), "recept voor recept tot de hele groep")
	gelijk(int(spel.feest_n()), m, "elke stap telt")
	var t := _tabel()
	waar(t != null and not t.p.has("tel"), "daarna staat de tabel zoals beantwoord")
	if t != null:
		var leeg := int(b["tabel"]["leeg"][0])
		gelijk(str(ReceptTabel.vakjes(t.p)[leeg + 1][2]), str(int(v["goed"])), "met het antwoord in het vakje")
	gelijk(Games.actief(), SPEL, "het spel is nog niet dicht")
	await _wacht(Spel.BAK_S + Spel.AF_S - Spel.FEEST_EERST - Spel.FEEST_TEL * m)
	gelijk(Games.actief(), "", "het spel sluit wanneer het altijd sloot")
	World.sfeer_voor_test()
	_af()

func test_beloning_de_tabel_telt_mee() -> void:
	var q := {"kolommen": [4, 16], "leeg": [], "tel": 3,
		"rijen": [{"ding": "meel", "icoon": "🌾", "getallen": [11, 44]}]}
	gelijk(ReceptTabel.vakjes(q), [["🐾", "4", "12"], ["🌾", "11", "33"]],
		"drie recepten: 12 dieren, 33 scheppen")
	q.erase("tel")
	gelijk(ReceptTabel.vakjes(q), [["🐾", "4", "16"], ["🌾", "11", "44"]], "zonder tel: de tabel")

func test_beloning_stop_laat_niets_achter() -> void:
	var b: Dictionary = await _tot_de_laatste_vraag(true)
	var v: Dictionary = (b["vragen"] as Array).back()
	_kies(int(v["goed"]))
	var eind := Time.get_ticks_msec() + 3000
	while Time.get_ticks_msec() < eind and not (_tabel() != null and _tabel().p.has("tel")):
		await (Engine.get_main_loop() as SceneTree).process_frame
	waar(_tabel() != null and _tabel().p.has("tel"), "midden in het tellen")
	Games.stop()
	await _wacht(0.8)
	waar(_knoop(TABEL) == null and _knoop(KAART) == null and _knoop(LEKKER) == null,
		"bord, kaart en wolkje zijn weg")
	gelijk(World.decor_lijst(KAMER).filter(func(d): return d["door"] == SPEL).size(), 0,
		"geen eigen decor blijft achter")
	World.sfeer_voor_test()
	_af()

func test_beloning_niet_levendig_zoals_vroeger() -> void:
	var b: Dictionary = await _tot_de_laatste_vraag(false)
	waar(not World.levendig(), "niet levendig")
	var spel := Games._knoop
	var v: Dictionary = (b["vragen"] as Array).back()
	_kies(int(v["goed"]))
	gelijk(await _tellen(Spel.BAK_S + 0.3), [], "het bord telt niet")
	gelijk(int(spel.feest_n()), 0, "geen beloning")
	await _wacht(Spel.AF_S)
	gelijk(Games.actief(), "", "het spel sluit zoals vroeger")
	_af()

# ------------------------------------------- de staande telefoon (2026-12-21)

## Een staande telefoon (`Ui.staand`): de camera staat zo dat de bakker onderaan
## het kamerdeel staat (`DICHTBIJ`) en de tabel de hele breedte boven hem heeft.
func test_staand_de_tabel_boven_de_bakker() -> void:
	alleen_spellen([SPEL])
	var bewaard: Dictionary = State.s.duplicate(true)
	var scherm_terug = Ui.get("_scherm")
	var rust_voor := Ui.rust_modus()
	Ui.zet_rust_modus(true)
	var boom := Engine.get_main_loop() as SceneTree
	for geval in [[Vector2i(360, 660), 4, 4, 1], [Vector2i(360, 660), 8, 5, 2], [Vector2i(360, 780), 8, 5, 2]]:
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
		waar(dbg.has(TABEL), "%s: het grote bord staat er" % wat)
		if dbg.has(TABEL):
			var r: Rect2 = dbg[TABEL]["rect"]
			waar(r.position.x >= -0.01 and r.position.y >= -0.01 and r.end.x <= kamer.x + 0.01
				and r.end.y <= kamer.y + 0.01, "%s: het bord blijft boven het paneel (%s)" % [wat, str(r)])
			waar(not r.intersects(dier), "%s: het bord ligt niet over het dier (%s, %s)" % [wat, str(r), str(dier)])
			var c := ReceptTabel.cellen(Games._knoop.bord_params())
			var cel := minf(r.size.x / c.x, r.size.y / c.y)
			print("[probe] recept staand ", wat, " cel=%.1f bord=%s dier=%s" % [cel, str(r), str(dier)])
			waar(cel >= 34.0, "%s: de tabel is te tellen (%.1f)" % [wat, cel])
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
