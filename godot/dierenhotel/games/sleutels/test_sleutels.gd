extends Proef
## HET SLEUTELBORD — de speeltest (games-a.md §4, architecture.md §12.2).
##
## Alles wordt door de ctx heen gespeeld: een sleutel wordt op een haakje
## gehangen door op de knop te tikken of hem erop te slepen, precies zoals een
## kind dat doet.  Geen enkele test roept een interne functie van het spel aan;
## de stand wordt uit `State.spel_data("sleutels")` gelezen, want dat IS
## `ctx.data()`.

const ID := "sleutels"
const BRON := "res://games/sleutels/spel.gd"

## De vier kaders van de opdracht, en de vier schermen waar ze bij horen.
const SCHERMEN := [Vector2i(1024, 768), Vector2i(768, 1024), Vector2i(360, 740),
	Vector2i(740, 360)]
## De opstelling die elk van die vier schermen hoort te kiezen, gemeten op de
## echte schil.  Drift hierin is een echte verandering, geen detail.
##
## 1024×768 was `gewoon` tot 2026-09-23.  Toen kreeg de wereld op een ruim kader
## grotere letters (eigenaar: "de tekst is er klein"), de vraagkaart werd hoger
## en paste niet meer boven de rij zonder tegen de bovenrand te komen; dan
## stapelt het spel, zoals het ook staand al deed.  Op beeld nagekeken: de kaart
## linksboven, de rij over de wand, de strook onderaan bij de vinger.
##
## Sinds 2026-09-23 hangen de haakjes op beide tabletschermen ÓP de muur
## (`wand`; eigenaar: "ja" op "zal ik het sleutelspel ombouwen zodat de haakjes
## langs de muur hangen?"): van boven het sleutelbord schuin omhoog naar
## achteren, boven de koffer en het bankje.  Op beeld nagekeken.  Een LIGGENDE
## telefoon is te klein voor vier tikdoelen langs één muur en houdt zijn opstelling.
## 2026-12-29: (768, 1024) without the tablet's zoom is no device any more (an
## upright tablet is laid out as a large phone, `test_staand_de_rij_hangt_bij_het_bord`):
## it is a nearly square window.  There the lobby's CORE fills the glass, the
## left wall is cut 17 voxels in front of the board and its top is off the glass:
## five plates do not fit on it (four voxels short) and the row is stacked.
const MODUS := {"(1024, 768)": "wand", "(768, 1024)": "stapel",
	# upright the camera stands close to the wall of the board (2026-12-22, `definitie().
	# dichtbij`): the row hangs on it there too; it was "stapel", loose in the lobby
	"(360, 740)": "wand", "(740, 360)": "naast"}

var _laag: Control = null
var _bewaard: Dictionary = {}
var _rust_voor := false

# ------------------------------------------------------------------ gereedschap

## Rustmodus voor de hele reeks: het bord wacht tot de gast van de sleutel aan
## de balie staat (eigenaar, 2026-09-23: "Zorg dat de minigame pas begint
## wanneer het dier er is"), en in rustmodus is elke wandeling meteen klaar
## (world.md §2.5) — dus een beurt begint nog steeds zonder wachttijd.
## `test_het_bord_wacht_op_de_gast` laat de gasten echt lopen.
func _op(kader := Vector2(990, 637)) -> void:
	_bewaard = State.s.duplicate(true)
	_rust_voor = Ui.rust_modus()
	Ui.zet_rust_modus(true)
	var boom := Engine.get_main_loop() as SceneTree
	_laag = Control.new()
	_laag.size = kader
	boom.root.add_child(_laag)
	Ui.registreer_lagen(_laag, _laag, _laag, _laag, _laag)
	World.meet(Rect2(Vector2.ZERO, kader))
	World.naar("receptie")


func _af() -> void:
	if Games.actief() != "":
		Games.stop()
	Ui.naamplaten_leeg()
	Hits.wis_alles()
	Ui.registreer_lagen(null, null, null)
	if _laag != null:
		_laag.queue_free()
		_laag = null
	if not _bewaard.is_empty():
		State.s = _bewaard
		_bewaard = {}
	Ui.zet_rust_modus(_rust_voor)


## `n` gasten uit de pool; de eerste vier krijgen een echt bed van het hotel.
## `kunnen` bepaalt samen met `n` de band (`max(3, min(bandVanN(n), kunnen+1))`).
func _wereld(n: int, kunnen: int, dag := 1) -> Array:
	State.nieuw_spel()
	State.start_gekozen()
	State.s["dag"] = dag
	State.s["kunnen"] = kunnen
	State.s["taken"] = []
	var pool := State.gasten_pool()
	var bedden := State.alle_bedden()
	var uit: Array = []
	for i in n:
		var g: Dictionary = pool[i % pool.size()]
		g["id"] = "%s_%d" % [str(g["id"]), i] if i >= pool.size() else str(g["id"])
		if i < bedden.size():
			g["kamer"] = str(bedden[i]["kamer"])
			g["bed"] = str(bedden[i]["slot"])
		else:
			g["kamer"] = ""
			g["bed"] = ""
		g["waar"] = str(g["kamer"]) if not str(g["kamer"]).is_empty() else "receptie"
		g["nachten"] = 100
		uit.append(g)
	State.s["gasten"] = uit
	State.s["band"] = State.band()
	Hotel.herstel_wereld()
	World.naar("receptie")
	return uit


func _bord() -> Dictionary:
	var d := State.spel_data(ID)
	var b = d.get("bord", null)
	return b if typeof(b) == TYPE_DICTIONARY else {}


## Het spel dat NU draait.  `Games` maakt zijn knoop vrij met `queue_free()`, dus
## de knoop van een vorige test hangt er nog tot het einde van het beeld; alleen
## de draaiende heeft `actief`.
func _spel() -> Node:
	for k in Games.get_children():
		if k.has_method("debug") and bool(k.get("actief")):
			return k
	return null


## K1: de strook met de vier getalknoppen onder de vraagkaart.
func _strook() -> Node:
	var s := Hits.spot("sl_kaart_keuzes")
	if s == null or not is_instance_valid(s.knoop):
		return null
	return s.knoop.get_node_or_null("Rij")


## Staat de strook op slot onder de mispauze van `Ui.misser()` (S5)?
func _strook_slot() -> bool:
	var rij := _strook()
	if rij == null or rij.get_child_count() == 0:
		return false
	var k = rij.get_child(0)
	return k is BaseButton and (k as BaseButton).disabled


## Het getal van de sleutel die NU in de hand zit.
func _nummer_nu() -> int:
	var p := _bord()
	var nu := int(p.get("nu", 0))
	var lijst: Array = p.get("sleutels", [])
	if nu < 0 or nu >= lijst.size():
		return -1
	return int((lijst[nu] as Dictionary).get("nummer", -1))


## Drukt op de knop met getal `n` van de strook.
func _kies(n: int) -> bool:
	var rij := _strook()
	if rij == null:
		return false
	var kn := rij.get_node_or_null("Kn%d" % n)
	if kn == null or not (kn is BaseButton):
		return false
	(kn as BaseButton).emit_signal("pressed")
	return true


## Drukt op een knop die níét het goede getal draagt; geeft dat getal terug.
func _kies_fout() -> int:
	var rij := _strook()
	if rij == null:
		return -1
	var goed := "Kn%d" % _nummer_nu()
	for k in rij.get_children():
		if str(k.name) != goed and k is BaseButton:
			(k as BaseButton).emit_signal("pressed")
			return int(str(k.name).trim_prefix("Kn"))
	return -1


## Wacht de mispauze af die `Ui.misser()` op de strook legt (S5), plus lucht.
## Komt direct terug als de strook open staat.
func _wacht_mispauze() -> void:
	var boom := Engine.get_main_loop() as SceneTree
	var eind := Time.get_ticks_msec() + int(Ui.MIS_PAUZE * 1000.0) + 250
	while Time.get_ticks_msec() < eind:
		if not _strook_slot():
			return
		await boom.process_frame


## Beantwoordt de openingsvraag goed; daarna pas mag de sleutel opgehangen
## worden (K1).
func _beantwoord() -> bool:
	if str(_bord().get("stap", "reken")) != "reken":
		return true
	await _wacht_mispauze()
	if not _kies(_nummer_nu()):
		return false
	Hits.plaats()
	return str(_bord().get("stap", "")) == "hang"

## De sleutel op haakje `i` hangen — slepen of tikken, allebei de weg van een kind.
##
## K1: eerst gaat de vraag over het getal, want zolang dat niet gekozen is
## hangt er niets op.  Het antwoord wordt door dezelfde knop gedrukt die een
## kind zou drukken.
##
## Het slepen loopt door de KNOP, niet langs hem heen: een haakje heeft geen
## voorwerpvlak, dus zijn vangvlak ís zijn knop, en een kind laat de sleutel
## midden op dat plaatje los.  Rechtstreeks op `s.vangvlak` mikken dekte de bug
## van Z1 af — dan raakte de drop wél aan terwijl hij in het spel stil sneuvelde
## op de knop erboven.
func _hang(i: int, slepen := true) -> void:
	await _beantwoord()
	var s := Hits.spot("sl_h%d" % i)
	if s == null:
		fout("haakje %d staat er niet" % i)
		return
	var knop := s.knoop as Control
	if knop == null:
		fout("haakje %d is geen knop" % i)
		return
	if slepen and s.vangvlak != null:
		Hits.plaats()          # anders heeft het vangvlak nog geen maat
		var lading := {"sleep": "haak", "bron": "sl_key"}
		var midden := knop.size * 0.5
		waar(knop._can_drop_data(midden, lading),
			"haakje %d neemt een sleutel aan" % i)
		knop._drop_data(midden, lading)
		return
	if knop is BaseButton:
		(knop as BaseButton).emit_signal("pressed")
	else:
		fout("haakje %d is geen knop" % i)


## Een haakje dat NIET van deze sleutel is, om de misser mee te maken.  Een
## ander LEEG haakje gaat voor: dan staat er een `?` in het getallenlijntje,
## precies het voorbeeld van games-a.md §4.6 (`10 … ? … 20`).
func _fout_haakje(p: Dictionary, behalve: Array[int]) -> int:
	var nu := int(p.get("nu", 0))
	var s: Dictionary = (p["sleutels"] as Array)[nu]
	var b: Dictionary = (p["borden"] as Array)[int(s["bord"])]
	var haken: Array = b["haken"]
	for leeg in [true, false]:
		for i in haken.size():
			if i == int(s["haak"]) or behalve.has(i):
				continue
			if bool((haken[i] as Dictionary).get("blanco", false)) == leeg:
				return i
	return -1

# ------------------------------------------------------------- 1. aanmelding

## De mapnaam IS het id; de definitie staat woordelijk in games-a.md §1.1 en
## architecture.md §12.2.
func test_aanmelding_en_definitie() -> void:
	waar(Games.lijst().has(ID), "de mapscan vindt sleutels")
	var def := Games.definitie(ID)
	gelijk(str(def.get("naam", "")), "Het sleutelbord", "naam")
	gelijk(str(def.get("kamer", "")), "receptie", "kamer")
	var hs: Dictionary = def.get("hotspot", {})
	gelijk(str(hs.get("obj", "")), "sleutelbordz", "de knop hangt aan het sleutelbord")
	gelijk(str(hs.get("icoon", "")), "🔑", "pictogram")
	gelijk(str(hs.get("label", "")), "Sleutels", "en het woord erbij (HOTEL.md §9)")
	gelijk(int(hs.get("hoog", 0)), 13, "hoogte 13")
	gelijk(int(hs.get("dz", 0)), 6, "dz 6")
	var taak: Dictionary = def.get("taak", {})
	gelijk(str(taak.get("id", "")), "sleutels", "taak-id")
	gelijk(str(taak.get("icoon", "")), "🔑", "taakpictogram")
	gelijk(str(taak.get("tekst", "")), "Hang de sleutels op", "taaktekst, woordelijk")
	gelijk(int(taak.get("prio", 0)), 5, "prio 5, een gewoon klusje")
	waar(Ui.keur_taak("sleutels", str(taak.get("tekst", ""))), "≤ 6 woorden")


## `unlock`: N >= 2, en het prikbordkaartje verschijnt bij dezelfde grens.
func test_ontgrendeling_bij_twee_gasten() -> void:
	_op()
	_wereld(1, 3)
	waar(not Games.ontgrendeld(ID), "met één gast is er niets op te hangen")
	_wereld(2, 3)
	waar(Games.ontgrendeld(ID), "vanaf twee gasten mag het")
	var def := Games.definitie(ID)
	var wanneer = (def.get("taak", {}) as Dictionary).get("wanneer", null)
	waar(wanneer is Callable and bool((wanneer as Callable).call(State.s)),
		"en dan staat het kaartje op het bord")
	_af()

# ---------------------------------------------------------- 2. kinderteksten

## games-a.md §4.6: elke kindertekst woordelijk, met het echte U+2026 en de
## spatie eromheen.  Zowel in de bron als op het scherm.
func test_alle_teksten_staan_er_woordelijk() -> void:
	var f := FileAccess.open(BRON, FileAccess.READ)
	waar(f != null, "de bron is te lezen")
	if f == null:
		return
	var bron := f.get_as_text()
	f.close()
	for zin in ["Het sleutelbord", "Sleutels", "Hang de sleutels op", "nog geen gasten",
			"Welk nummer mist er?", "Welk kamernummer mist er?",
			"Hang %d op het lege haakje", "%s wacht op zijn sleutel",
			"%s krijgt nummer %d", "tel met de sprongen mee",
			"sleep of tik het lege haakje", "kies eerst het getal",
			"De rij is nu af", "hang mij op", "leeg haakje",
			"de sleutel van ", "nummer %d", "kamer %d",
			"naar mijn kamer", "alle sleutels hangen",
			" · ", " en ", "slaapt hier: ", "💡 "]:
		waar(bron.contains(zin), 'de tekst "%s" staat woordelijk in de bron' % zin)
	# de hulpladder is weg (eigenaar 2026-09-24): geen buren, geen Els, geen tip
	var re := RegEx.new()
	re.compile("\"((?:[^\"\\\\]|\\\\.)*)\"")
	var teksten: Array[String] = []
	for m in re.search_all(bron):
		teksten.append(m.get_string(1))
		waar(not m.get_string(1).contains("..."),
			"geen drie punten in een tekst, alleen het echte …: %s" % m.get_string(1))
	for weg in ["kijk bij de buren", "hier hoort ", "buurvrouw Els doet het voor",
			"om en om", "sl_els"]:
		var nog := false
		for t in teksten:
			nog = nog or t.contains(weg)
		waar(not nog, 'de hulptekst "%s" staat niet meer in de bron' % weg)
	var spreek_geroepen := false
	for regel in bron.split("\n"):
		if regel.strip_edges().begins_with("Ui.spreek("):
			spreek_geroepen = true
	waar(not spreek_geroepen,
		"de lege Ui.spreek() wordt nergens meer aangeroepen (K1 punt 7)")


## F4: de verplichte zin van de sommenkaart, ≤ 8 woorden en ≤ 40 tekens.
## K1: de zinnen van beide stappen, met de langste naam en het langste getal erin.
func test_de_zinnen_passen_in_het_budget() -> void:
	for zin in ["Welk nummer mist er?", "Welk kamernummer mist er?",
			"Stampertje wacht op zijn sleutel", "Stampertje krijgt nummer 1000",
			"Hang 1000 op het lege haakje", "tel met de sprongen mee",
			"sleep of tik het lege haakje", "kies eerst het getal",
			"De rij is nu af"]:
		waar(Ui.keur_regel("proef", zin), '"%s" past in het budget' % zin)


## `rijTekst` precies zoals hij op de kaart komt te staan, en na een misser op
## een haakje GEEN buurlijntje (eigenaar 2026-09-24): de vaste doe-regel blijft.
func test_rijtekst_en_geen_burenlijn() -> void:
	_op()
	_wereld(5, 3, 3)
	waar(Games.start(ID), "het spel start")
	var p := _bord()
	# eind groep 4 (2026-11-15): de buren over het tiental heen
	gelijk(str(p.get("variant", "")), "buren", "N 5, band 4, dag 3 -> buren")
	var spel := _spel()
	waar(spel != null, "het spel hangt in de boom")
	if spel != null:
		gelijk(str(spel.debug()["rij_tekst"]), "58, __, 60, ?, 62",
			"het actieve gat is __ en een later gat is ? (K1)")
		gelijk(int(spel.debug()["gat"]), 1, "het actieve gat is het meest linkse lege")
		gelijk(str(spel.debug()["stap"]), "reken", "het spel begint in de reken-stap")
		gelijk(str(spel.debug()["hulp_tekst"]), "tel met de sprongen mee",
			"de hulpregel is meteen gevuld")
		waar(_kies(60), "een fout getal is te kiezen")
		gelijk(int(p["missers"]), 1, "dat is een misser")
		waar(int(p.get("gekozen", 0)) == 0, "er is niets gekozen")
		waar(str(p.get("stap", "")) == "reken", "de stap blijft reken")
		var strook := _strook()
		waar(strook != null and strook.get_child_count() == 4,
			"dezelfde vier keuzes staan er nog (%d)"
				% (0 if strook == null else strook.get_child_count()))
		await _wacht_mispauze()
		waar(_kies(59), "het goede getal is te kiezen")
		gelijk(str(p.get("stap", "")), "hang", "de beurt is overgegaan naar hang")
		gelijk(int(p.get("gekozen", 0)), 59, "het gekozen getal staat in de save")
	# een misser op een haakje zet GEEN getallenlijntje in het hulpregeltje
	var i := _fout_haakje(p, [])
	await _hang(i)
	gelijk(int(p["missers"]), 2, "de misser op het haakje is geteld")
	if spel != null:
		waar(not spel.debug().has("buren_tekst"), "er bestaat geen buurlijntje meer")
		gelijk(str(spel.debug()["hulp_tekst"]), "sleep of tik het lege haakje",
			"de hulpregel blijft de vaste doe-regel")
		gelijk(str(spel.debug()["rij_tekst"]), "58, __, 60, ?, 62", "en de rij blijft de rij")
	_af()

# ------------------------------------------------- 2b. K1: eerst het getal

## Hangt zonder de vraag te beantwoorden — om de bewaking van de hang-stap te
## testen (K1).
func _hang_rauw(i: int) -> void:
	var s := Hits.spot("sl_h%d" % i)
	if s == null or not (s.knoop is BaseButton):
		fout("haakje %d is er niet om op te tikken")
		return
	(s.knoop as BaseButton).emit_signal("pressed")


## Vóór het antwoord draagt de sleutel geen getal en is hij niet te slepen:
## er valt niets weg te lezen, en ophangen kan nog niet (K1 acceptatie 1).
func test_de_sleutel_draagt_nog_geen_getal() -> void:
	_op()
	_wereld(5, 3)
	waar(Games.start(ID), "het spel start")
	var p := _bord()
	gelijk(str(p.get("stap", "")), "reken", "de beurt begint met rekenen")
	var bron := Ui.bron_van("sl_key")
	waar(bron != null, "de sleutel ligt bij de poot van de gast")
	if bron != null:
		gelijk(bron.aantal, 0, "de sleutel draagt geen getal")
		var lading = bron._get_drag_data(Vector2.ZERO)
		waar(lading == null, "en hij is niet sleepbaar")
	var missers := int(p.get("missers", 0))
	var sterren := int(State.s["sterren"])
	var gat := int(_spel().debug()["gat"])
	_hang_rauw(gat)
	gelijk(int(p.get("missers")), missers, "tikken zonder antwoord is geen misser")
	gelijk(int(State.s["sterren"]), sterren, "en kost geen ster")
	gelijk(str(p.get("stap", "")), "reken", "de vraag staat er nog")
	_af()


## De sleutel rinkelt aan zijn haakje (eigenaar 2026-10-01: "Ik wil sound
## effects voor het spel") — niet meer het muntje van de toonbank.
func test_de_sleutel_rinkelt_aan_zijn_haakje() -> void:
	_op()
	_wereld(5, 3)
	waar(Games.start(ID), "het spel start")
	waar(await _beantwoord(), "het getal is gekozen")
	var p := _bord()
	var s: Dictionary = (p["sleutels"] as Array)[int(p.get("nu", 0))]
	var hoor := Snd.luister(func() -> void: _hang_rauw(int(s["haak"])))
	waar(bool(s.get("op", false)), "de sleutel hangt")
	waar(hoor.has("sleutel"), "en rinkelt aan zijn haakje (%s)" % str(hoor))
	waar(not hoor.has("munt"), "geen munt meer")
	_af()


## Zoekt een kind op naam, hoe diep het ook hangt (de `Regel` van de kaart
## zit in een kolom, niet direct onder de kaart).
func _kind(node: Node, naam: String) -> Node:
	if node == null:
		return null
	if str(node.name) == naam:
		return node
	for c in node.get_children():
		var v := _kind(c, naam)
		if v != null:
			return v
	return null


## Bij N ≤ 3 is er precies één gat op het bord en toch een som met vier
## keuzes; bij N = 4 zijn het er twee en krijgt elk gat zijn eigen vraag.
## Deze aanname ligt vast: de kern is bevroren en mag hem niet meer veranderen
## zonder deze test mee te nemen (K1 acceptatie 5).
func test_bij_vier_gasten_is_er_precies_een_gat() -> void:
	for n in [2, 3, 4]:
		_op()
		_wereld(n, 3)
		waar(Games.start(ID), "het spel start met %d gasten" % n)
		var p := _bord()
		var gaten := 0
		var haken_totaal := 0
		for bo in (p.get("borden", []) as Array):
			var b: Dictionary = bo
			for h in (b.get("haken", []) as Array):
				haken_totaal += 1
				if bool((h as Dictionary).get("blanco", false)):
					gaten += 1
		var sl: Array = p.get("sleutels", [])
		gelijk(gaten, sl.size(), "N=%d: elk gat heeft precies één sleutel" % n)
		waar(haken_totaal >= 4, "N=%d: er staan minstens vier plaatjes" % n)
		if n <= 3:
			gelijk(gaten, 1, "N=%d: precies één blanco gat over alle borden" % n)
		var strook := _strook()
		waar(strook != null and strook.get_children().size() == 4,
			"N=%d: er is toch een som met vier keuzes" % n)
		gelijk(str(p.get("stap", "")), "reken", "N=%d: de vraag staat er" % n)
		var spel := _spel()
		if spel != null:
			gelijk(int(spel.debug()["gat"]), int((sl[0] as Dictionary).get("haak", -2)),
				"N=%d: het gat is het haakje van de sleutel" % n)
		_af()


## Een fout antwoord kost niets: dezelfde vier keuzes, geen ster en geen munt
## weg, en de vraag blijft staan tot het goede getal is gekozen (K1 acceptatie 2).
func test_een_fout_antwoord_straft_niet() -> void:
	_op()
	_wereld(5, 3)
	waar(Games.start(ID), "het spel start")
	var p := _bord()
	var sterren := int(State.s["sterren"])
	var munten := int(State.s["munten"])
	var goed := _nummer_nu()
	var strook := _strook()
	waar(strook != null and strook.get_child_count() == 4, "er staan vier keuzes")
	var fout_getal := _kies_fout()
	waar(fout_getal > 0 and fout_getal != goed, "er stond een fout getal tussen")
	gelijk(int(State.s["sterren"]), sterren, "een fout antwoord kost geen ster (F5)")
	gelijk(int(State.s["munten"]), munten, "en geen munt")
	gelijk(str(p.get("stap", "")), "reken", "de vraag blijft staan")
	waar(int(p.get("gekozen", 0)) == 0, "er is niets gekozen")
	var na := _strook()
	waar(na != null and na.get_child_count() == 4, "het zijn dezelfde vier keuzes")
	var namen: Array[String] = []
	if na != null:
		for k in na.get_children():
			namen.append(str(k.name))
	waar(namen.has("Kn%d" % goed), "het goede getal staat er nog tussen")
	await _wacht_mispauze()
	waar(_kies(goed), "het goede getal is te kiezen")
	gelijk(str(p.get("stap", "")), "hang", "en dan pas mag de sleutel op")
	_af()


## De vier keuzes blijven binnen de band: 20, 100, 1000 (K1 acceptatie 3).
func test_de_keuzes_blijven_binnen_de_band() -> void:
	for geval in [{"n": 2, "kunnen": 3, "band": 3, "plafond": 20},
			{"n": 5, "kunnen": 3, "band": 4, "plafond": 100},
			{"n": 7, "kunnen": 4, "band": 5, "plafond": 1000}]:
		# groep 3 alleen onder de vloer van groep 4 (2026-11-15)
		State.vloer = mini(State.BAND_MIN, int(geval["band"]))
		_op()
		_wereld(int(geval["n"]), int(geval["kunnen"]))
		gelijk(State.band(), int(geval["band"]), "band bij N %d" % int(geval["n"]))
		waar(Games.start(ID), "het spel start op band %d" % int(geval["band"]))
		var strook := _strook()
		waar(strook != null, "band %d: de strook staat er" % int(geval["band"]))
		if strook != null:
			var n := 0
			for k in strook.get_children():
				var v := int(str(k.name).trim_prefix("Kn"))
				waar(v >= 1 and v <= int(geval["plafond"]),
					"band %d: keuze %d ligt binnen 1..%d"
						% [int(geval["band"]), v, int(geval["plafond"])])
				n += 1
			gelijk(n, 4, "band %d: vier knoppen" % int(geval["band"]))
		_af()


## De stap en het gekozen getal overleven een herlaad (K1 acceptatie 4).
func test_de_stap_overleeft_een_herlaad() -> void:
	_op()
	_wereld(5, 3)
	Games.start(ID)
	var p := _bord()
	var goed := _nummer_nu()
	waar(_kies(goed), "het getal is gekozen")
	gelijk(str(p.get("stap", "")), "hang", "de stap staat op hang")
	Games.stop()
	var doc = JSON.parse_string(JSON.stringify(State.s))
	waar(typeof(doc) == TYPE_DICTIONARY, "de savegame overleeft JSON")
	if typeof(doc) == TYPE_DICTIONARY:
		State.s = doc
	Hotel.herstel_wereld()
	World.naar("receptie")
	Games.start(ID)
	var q := _bord()
	gelijk(str(q.get("stap", "")), "hang", "na de herlaad staat de stap nog op hang")
	gelijk(int(q.get("gekozen", 0)), goed, "en het gekozen getal is er nog")
	var bron := Ui.bron_van("sl_key")
	waar(bron != null and bron.aantal == goed, "de sleutel draagt het gekozen getal")
	_af()


## De hulpregel is altijd gevuld — en altijd dezelfde vaste regel: "tel met de
## sprongen mee" bij de vraag, "sleep of tik het lege haakje" bij het hangen.
## Twee missers veranderen er niets aan en brengen geen buurvrouw Els
## (eigenaar 2026-09-24: "geef geen hulp na fouten").
func test_de_hulpregel_staat_vast() -> void:
	_op()
	_wereld(5, 3)
	Games.start(ID)
	var p := _bord()
	var spel := _spel()
	if spel == null:
		fout("het spel draait niet")
		_af()
		return
	gelijk(str(spel.debug()["hulp_tekst"]), "tel met de sprongen mee",
		"bij de vraag staat de telregel")
	await _beantwoord()
	gelijk(str(spel.debug()["hulp_tekst"]), "sleep of tik het lege haakje",
		"bij het hangen staat de doe-regel")
	var eerste := _fout_haakje(p, [])
	await _hang(eerste)
	var tweede := _fout_haakje(p, [eerste])
	await _hang(tweede)
	gelijk(int(p["missers"]), 2, "twee missers")
	waar(Hits.spot("sl_els") == null, "er komt geen buurvrouw Els")
	gelijk(str(spel.debug()["hulp_tekst"]), "sleep of tik het lege haakje",
		"en de regel is nog steeds de doe-regel")
	_af()


## De regel die op de kaart getekend wordt past in het budget, in beide
## stappen en over alle banden (K1 acceptatie 6: geen te lange regel).
func test_getekende_regels_passen() -> void:
	for geval in [{"n": 2, "kunnen": 3}, {"n": 5, "kunnen": 3}, {"n": 7, "kunnen": 4}]:
		_op()
		_wereld(int(geval["n"]), int(geval["kunnen"]))
		waar(Games.start(ID), "het spel start met N %d" % int(geval["n"]))
		for fase in ["reken", "hang"]:
			var s := Hits.spot("sl_kaart")
			waar(s != null and is_instance_valid(s.knoop),
				"N %d %s: de kaart staat er" % [int(geval["n"]), fase])
			if s == null or not is_instance_valid(s.knoop):
				continue
			var regel_node := _kind(s.knoop, "Regel")
			waar(regel_node != null, "N %d %s: de kaart heeft een regel" % [int(geval["n"]), fase])
			if regel_node == null:
				continue
			var regel := str((regel_node as Label).text)
			waar(Ui.keur_regel("k1-%s" % fase, regel),
				"N %d %s: '%s' (%d woorden, %d tekens) past"
					% [int(geval["n"]), fase, regel,
						regel.split(" ", false).size(), regel.length()])
			var r2 := _kind(s.knoop, "Regel2")
			if r2 != null and not str((r2 as Label).text).is_empty():
				var regel2 := str((r2 as Label).text)
				waar(Ui.keur_regel("k1-%s-r2" % fase, regel2),
					"N %d %s: '%s' (%d woorden, %d tekens) past"
						% [int(geval["n"]), fase, regel2,
							regel2.split(" ", false).size(), regel2.length()])
			if fase == "reken":
				await _beantwoord()
		_af()

# ------------------------------------------------------------- 3. de beurt

## Eén hele beurt op band 3, 4 en 5: de opdracht klopt, elke sleutel hangt op
## precies één haakje, en er komt precies één ster bij — voor het meedoen.
func test_een_hele_beurt_op_elke_band() -> void:
	for geval in [{"n": 2, "kunnen": 3, "band": 3}, {"n": 5, "kunnen": 3, "band": 4},
			{"n": 7, "kunnen": 4, "band": 5}]:
		State.vloer = mini(State.BAND_MIN, int(geval["band"]))   # groep 3 onder de vloer
		_op()
		_wereld(int(geval["n"]), int(geval["kunnen"]))
		gelijk(State.band(), int(geval["band"]), "band bij N %d" % int(geval["n"]))
		waar(Games.start(ID), "het spel start op band %d" % int(geval["band"]))
		var p := _bord()
		waar(not p.is_empty(), "er is een opdracht")
		gelijk(str(Sommen.Sleutels.controleer(p)["fout"]), "[]",
			"de opdracht rekent na op band %d" % int(geval["band"]))
		gelijk(int(p.get("band", 0)), int(geval["band"]), "de opdracht draagt de band")
		var sleutels: Array = p["sleutels"]
		waar(sleutels.size() >= 1, "er is minstens één sleutel")
		var sterren := int(State.s["sterren"])
		for beurt in sleutels.size():
			var s: Dictionary = sleutels[int(p["nu"])]
			waar(Hits.spot("sl_key") != null, "de sleutel ligt bij zijn poot")
			await _hang(int(s["haak"]), beurt % 2 == 0)
			waar(bool(s["op"]), "sleutel %d hangt" % int(s["nummer"]))
			var g := State.gast_van(str(s["gast"]))
			gelijk(str(g.get("waar", "")), str(g.get("kamer", "")),
				"%s ging naar zijn eigen kamer" % str(s["naam"]))
		gelijk(int(p["nu"]), sleutels.size(), "alle sleutels zijn geweest")
		waar(bool(p["klaar"]), "de ronde staat als klaar in ctx.data()")
		gelijk(int(State.s["sterren"]), sterren + 1, "precies één ster, voor het meedoen")
		gelijk(int(p["missers"]), 0, "zonder missers gespeeld")
		gelijk(World.kamer_nu(), "gang", "de finale hangt in de gang")
		# de deurplaatjes: één per kamer met opgehangen sleutels
		var platen := 0
		for id in Hits.lijst():
			if id.begins_with("sl_deur_"):
				platen += 1
		waar(platen >= 1, "er hangt een 💡-plaatje boven een deur")
		Games.stop()
		_af()


## De taak wordt afgevinkt op de naam én op de spel-id (world.md §5.3).
func test_taak_wordt_afgevinkt() -> void:
	alleen_spellen(["sleutels"])      # three chips fit; with ten games the chip rotates by day
	_op()
	# elk bed bezet, anders neemt het prio-0 kaartje "nog een bed vrij" de plek
	# van het klusje op het bord in (er passen er maar drie)
	_wereld(State.alle_bedden().size(), 3)
	Hotel.bouw_taken(true)
	var staat := false
	for q in State.s["taken"]:
		if str((q as Dictionary).get("id", "")) == "sleutels":
			staat = true
	waar(staat, "het kaartje staat op het prikbord")
	waar(Games.start(ID), "het spel start")
	var p := _bord()
	for beurt in (p["sleutels"] as Array).size():
		var s: Dictionary = (p["sleutels"] as Array)[int(p["nu"])]
		await _hang(int(s["haak"]))
	var af := false
	for q in State.s["taken"]:
		if str((q as Dictionary).get("id", "")) == "sleutels" \
				and bool((q as Dictionary).get("klaar", false)):
			af = true
	waar(af, "het kaartje op het prikbord staat afgevinkt")
	_af()

# --------------------------------------------------- 4. missen zonder straf

## De eigenaar, 2026-09-24: "Nee geef geen hulp na fouten.  Kinderen moeten
## zelf leren rekenen.  Fout antwoord kiezen moet niet beloond worden met hulp
## maar juist een teleurgesteld dier."  Eén, twee en drie missers bij de vraag
## (een fout getal) en bij het hangen (het verkeerde haakje): elke keer is de
## gast aan de balie sip met `🔄 Nog een keer`, en na de pauze staat het bord
## er precies zo bij — geen buren die oplichten, geen buurlijntje, geen "kijk
## bij de buren", geen buurvrouw Els, geen spookcijfers.  Dezelfde vraag
## blijft, er gaat niets af, en het goede getal en het goede haakje werken.
func test_geen_hulp_na_een_fout() -> void:
	_op()
	_wereld(5, 3)
	waar(Games.start(ID), "het spel start")
	var p := _bord()
	var sterren := int(State.s["sterren"])
	var munten := int(State.s["munten"])
	var s: Dictionary = (p["sleutels"] as Array)[0]
	var gast := str(s["gast"])
	# de vraag: drie foute getallen
	var voor := beeld(ID)
	waar(voor.has(Spel_KAART) and voor.has(Spel_KAART + "_keuzes"),
		"het beeld kent de kaart en de strook")
	var keuzes := _strook_namen()
	for i in 3:
		var wat := "vraag, misser %d" % (i + 1)
		waar(_kies_fout() > 0, "%s: een fout getal gekozen" % wat)
		waar(is_sip(gast), "%s: de gast is teleurgesteld" % wat)
		waar(mis_wolk(Spel_KAART), "%s: met 🔄 Nog een keer" % wat)
		waar(_strook_slot(), "%s: de strook staat even op slot" % wat)
		await _wacht_mispauze()
		await _pauze_voorbij()
		niets_erbij(voor, beeld(ID), wat)
		gelijk(str(p.get("stap", "")), "reken", "%s: dezelfde vraag" % wat)
		gelijk(str(_strook_namen()), str(keuzes), "%s: dezelfde vier keuzes" % wat)
	waar(_kies(int(s["nummer"])), "het goede getal is te kiezen")
	Hits.plaats()
	gelijk(str(p.get("stap", "")), "hang", "en dan mag de sleutel op")
	# het hangen: drie keer het verkeerde haakje (het korte "krijgt nummer"-
	# wolkje van het goede antwoord eerst weg: dat gaat vanzelf, na 1,6 s)
	await _pauze_voorbij()
	var boom := Engine.get_main_loop() as SceneTree
	var tot := Time.get_ticks_msec() + 2500
	while Hits.spot("sl_kies") != null and Time.get_ticks_msec() < tot:
		await boom.process_frame
	voor = beeld(ID)
	var fouten: Array[int] = []
	for i in 3:
		var wat := "haakje, misser %d" % (i + 1)
		var h := _fout_haakje(p, fouten)
		if h < 0:
			h = fouten[0]
		fouten.append(h)
		await _hang(h)
		waar(is_sip(gast), "%s: de gast is teleurgesteld" % wat)
		waar(mis_wolk(Spel_KAART), "%s: met 🔄 Nog een keer" % wat)
		waar(Hits.spot("sl_els") == null, "%s: geen buurvrouw Els" % wat)
		var tag := Hits.spot("sl_tag")
		waar(tag == null or not (tag.knoop as Control).tooltip_text.contains("buren"),
			"%s: de gast zegt niets over de buren" % wat)
		await _pauze_voorbij()
		niets_erbij(voor, beeld(ID), wat)
		gelijk(int(p["nu"]), 0, "%s: de beurt blijft van dezelfde gast" % wat)
		gelijk(_kaart_vak(), str(int(s["nummer"])), "%s: het getal staat nog op de kaart" % wat)
	gelijk(int(p["missers"]), 6, "zes missers geteld, voor het adaptieve signaal")
	gelijk(int(State.s["sterren"]), sterren, "een misser kost geen ster (F5)")
	gelijk(int(State.s["munten"]), munten, "en geen munt")
	# en het goede haakje werkt gewoon, en de ster komt: meedoen is genoeg
	for beurt in (p["sleutels"] as Array).size():
		var q: Dictionary = (p["sleutels"] as Array)[int(p["nu"])]
		await _hang(int(q["haak"]))
	gelijk(int(State.s["sterren"]), sterren + 1, "de ster komt er ondanks de missers")
	_af()


const Spel_KAART := "sl_kaart"

## De namen van de knoppen op de strook, in volgorde.
func _strook_namen() -> Array[String]:
	var uit: Array[String] = []
	var rij := _strook()
	if rij == null:
		return uit
	for k in rij.get_children():
		uit.append(str(k.name))
	return uit


## Wat er in het antwoordvakje van de kaart staat.
func _kaart_vak() -> String:
	var s := Hits.spot(Spel_KAART)
	if s == null or not is_instance_valid(s.knoop):
		return ""
	var l := s.knoop.get_node_or_null("Kolom/Rij/Vak") as Label
	return "" if l == null else l.text


## Wacht tot ook een pauze zonder strook (het hangen) voorbij is.
func _pauze_voorbij() -> void:
	var boom := Engine.get_main_loop() as SceneTree
	var eind := Time.get_ticks_msec() + int(Ui.MIS_PAUZE * 1000.0) + 400
	while Time.get_ticks_msec() < eind:
		if Hits.spot(Ui.MIS_WOLK + Spel_KAART) == null:
			return
		await boom.process_frame


## Een sleutel op een bezet haakje is ook een misser, nooit een straf.
func test_bezet_haakje_is_een_misser() -> void:
	_op()
	_wereld(5, 3)
	Games.start(ID)
	var p := _bord()
	if (p["sleutels"] as Array).size() < 2:
		_af()
		return
	var eerste: Dictionary = (p["sleutels"] as Array)[0]
	await _hang(int(eerste["haak"]))
	var missers := int(p["missers"])
	await _hang(int(eerste["haak"]))          # het haakje is nu bezet
	gelijk(int(p["missers"]), missers + 1, "op een bezet haakje is een misser")
	gelijk(int(p["nu"]), 1, "en de beurt blijft staan waar hij stond")
	_af()

# ------------------------------------------------------- 5. herstel en stop

## De beurt overleeft een herlaad: de stand staat in `ctx.data()` en die gaat
## door de savegame heen (dus ook door JSON, waar een int een float wordt).
func test_beurt_overleeft_een_herlaad() -> void:
	_op()
	_wereld(5, 3)
	Games.start(ID)
	var p := _bord()
	var sig := str(p["sig"])
	var eerste: Dictionary = (p["sleutels"] as Array)[0]
	await _hang(int(eerste["haak"]))
	var nu := int(_bord()["nu"])
	waar(nu >= 1, "er hangt een sleutel")
	Games.stop()
	# de herlaad: de savegame gaat door JSON en komt terug
	var doc = JSON.parse_string(JSON.stringify(State.s))
	waar(typeof(doc) == TYPE_DICTIONARY, "de savegame overleeft JSON")
	if typeof(doc) == TYPE_DICTIONARY:
		State.s = doc
	Hotel.herstel_wereld()
	World.naar("receptie")
	Games.start(ID)
	var q := _bord()
	gelijk(str(q["sig"]), sig, "dezelfde opdracht")
	gelijk(int(q["nu"]), nu, "en de beurt hervat precies waar hij was")
	var eerste2: Dictionary = (q["sleutels"] as Array)[0]
	waar(bool(eerste2["op"]), "de opgehangen sleutel hangt er nog")
	_af()


## "Een methode om te wisselen met welk dier je de spellen speelt" (eigenaar,
## 2026-09-23): iedereen met een bed mag een sleutel krijgen, in check-in
## volgorde; zonder keuze deelt het bord zijn sleutels uit zoals altijd.  Het
## dier op de spelbalk geeft de eerste sleutel aan het volgende dier — hetzelfde
## bord, opnieuw uitgedeeld, en wie aan de balie wachtte gaat terug naar bed —
## en een bord waarop het gekozen dier zijn sleutel al had, gaat gewoon verder.
func test_het_kind_kiest_wie_zijn_sleutel_krijgt() -> void:
	_op()
	var gasten := _wereld(5, 3)
	var ids: Array[String] = []
	for g in gasten:
		if not str(g.get("bed", "")).is_empty():
			ids.append(str(g["id"]))
	waar(ids.size() >= 3, "minstens drie gasten met een bed (%d)" % ids.size())
	waar(Games.start(ID), "het spel start")
	gelijk(str(Games.spelers()), str(ids), "wie een sleutel mag krijgen: iedereen met een bed")
	var p := _bord()
	var sleutels: Array = p["sleutels"]
	waar(sleutels.size() >= 2, "er zijn twee sleutels (%d)" % sleutels.size())
	gelijk(Games.speler(), ids[0], "zonder keuze is de eerste sleutel van de eerste gast")
	var sig := str(p["sig"])
	var nummer := _nummer_nu()
	var sterren := int(State.s["sterren"])
	waar(await _beantwoord(), "het getal is al gekozen")
	waar(Games.wissel_speler(), "het dier op de balk geeft de beurt door")
	gelijk(Games.actief(), ID, "het sleutelbord draait nog")
	var q := _bord()
	gelijk(Games.speler(), ids[1], "nu krijgt het volgende dier de eerste sleutel")
	gelijk(str(q["sig"]), sig, "op hetzelfde bord")
	gelijk(int(q["nu"]), 0, "vanaf de eerste sleutel")
	gelijk(str(q.get("stap", "")), "reken", "en weer met de vraag naar het getal")
	gelijk(str(((q["sleutels"] as Array)[0] as Dictionary)["gast"]), ids[1],
		"de eerste sleutel is van hem")
	gelijk(str(((q["sleutels"] as Array)[1] as Dictionary)["gast"]), ids[2],
		"de tweede van wie na hem komt")
	gelijk(_nummer_nu(), nummer, "met hetzelfde nummer: de kern zaait op dag, N en band")
	gelijk(int(State.s["sterren"]), sterren, "er ging geen ster af")
	var eerste := State.gast_van(ids[0])
	gelijk(str(eerste.get("waar", "")), str(eerste.get("kamer", "")),
		"wie aan de balie wachtte, ging terug naar zijn kamer")
	gelijk(str(State.gast_van(ids[1]).get("waar", "")), "receptie", "en de nieuwe komt naar de balie")
	# zijn sleutel hangt: dan is de volgende sleutel aan de beurt ...
	await _hang(int(((q["sleutels"] as Array)[0] as Dictionary)["haak"]))
	gelijk(int(_bord()["nu"]), 1, "de sleutel hangt")
	gelijk(Games.speler(), ids[2], "en de balk toont wie nu wacht")
	# ... en na een stop gaat dat bord verder: het gekozen dier had zijn sleutel al
	Games.stop()
	waar(Games.start(ID), "het spel start opnieuw")
	gelijk(int(_bord()["nu"]), 1, "het bord gaat verder waar het was")
	gelijk(Games.speler(), ids[2], "met de sleutel die nog wacht")
	_af()


## Eigenaar, 2026-09-23: "Zorg dat de minigame pas begint wanneer het dier er
## is."  De gasten liggen in bed: het bord wacht tot de gast van de sleutel aan
## de balie staat — geen vraag, geen haakjes — en zijn wolkje "komt eraan" met
## `👀 Volg` hangt aan de deur, ook nu het spel loopt.  Na de eerste sleutel
## komt de volgende gast naar voren, en ook zijn vraag wacht op hem.
func test_het_bord_wacht_op_de_gast() -> void:
	_op()
	Ui.zet_rust_modus(false)
	_wereld(5, 3)
	World.pauzeer(true)                     # de test tikt de wereld zelf
	waar(Games.start(ID), "het spel start")
	var sleutels: Array = _bord()["sleutels"]
	waar(sleutels.size() >= 2, "er zijn twee sleutels (%d)" % sleutels.size())
	var eerste := str((sleutels[0] as Dictionary)["gast"])
	gelijk(Games.speler(), eerste, "de gast van de eerste sleutel")
	waar(Hits.spot("sl_kaart") == null, "nog geen vraag")
	waar(Hits.spot("sl_h0") == null, "en geen haakjes")
	waar(Games.verwacht_dier(eerste), "het bord wacht op hem")
	waar(_komt_eraan_in_beeld(eerste), "zijn wolkje 'komt eraan' hangt aan de deur")
	waar(_tik_tot_hij_binnen_is(eerste, "receptie"), "hij stapt de receptie in")
	await (Engine.get_main_loop() as SceneTree).create_timer(0.35).timeout
	waar(Hits.spot("sl_kaart") == null, "zolang hij naar de balie loopt, is er geen vraag")
	waar(_tik_tot_hij_staat(eerste, "receptie"), "hij loopt naar de balie")
	waar(await _staat_er_binnen("sl_kaart_keuzes", 1500), "aan de balie: de vraag met de strook")
	waar(Hits.spot("sl_h0") != null, "en de haakjes")
	await _hang(int((sleutels[0] as Dictionary)["haak"]))
	gelijk(int(_bord()["nu"]), 1, "de eerste sleutel hangt")
	var tweede := str(((_bord()["sleutels"] as Array)[1] as Dictionary)["gast"])
	gelijk(Games.speler(), tweede, "nu is de volgende gast aan de beurt")
	waar(Hits.spot("sl_kaart") == null, "zijn vraag wacht tot hij er is")
	waar(Games.verwacht_dier(tweede), "het bord wacht op hem")
	waar(_tik_tot_hij_staat(tweede, "receptie"), "hij loopt naar de balie")
	waar(await _staat_er_binnen("sl_kaart_keuzes", 1500), "aan de balie: zijn vraag")
	World.pauzeer(false)
	_af()


## Tick until `id` stands still in `kamer`: arrived, not walking any more.
func _tik_tot_hij_staat(id: String, kamer: String) -> bool:
	var d = World.dier(id)
	var t := 0
	while d != null and t < 5000 and not (d.kamer == kamer and str(d.reis_doel).is_empty()
			and (d.route as Array).is_empty() and (d.punten as Array).is_empty()):
		World._tik()
		t += 1
	return d != null and d.kamer == kamer and (d.punten as Array).is_empty()

## Tick until `id` has stepped into `kamer` (and may still walk on in it).
func _tik_tot_hij_binnen_is(id: String, kamer: String) -> bool:
	var d = World.dier(id)
	var t := 0
	while d != null and d.kamer != kamer and t < 5000:
		World._tik()
		t += 1
	return d != null and d.kamer == kamer

## Real time, frames running, until hotspot `id` exists.
func _staat_er_binnen(id: String, ms: int) -> bool:
	var boom := Engine.get_main_loop() as SceneTree
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < ms:
		if Hits.spot(id) != null:
			return true
		await boom.process_frame
	return Hits.spot(id) != null

## The hotel's "komt eraan" bubble of `id` hangs in the room in view, and stands
## on the glass while the game runs.
func _komt_eraan_in_beeld(id: String) -> bool:
	Hotel.komt_eraan()
	Hits.plaats()
	var w := Hits.spot("komt_" + id)
	return w != null and is_instance_valid(w.knoop) and w.knoop.visible

## Een verse dag geeft een verse opdracht (de handtekening klopt niet meer).
func test_nieuwe_dag_geeft_nieuwe_opdracht() -> void:
	_op()
	_wereld(5, 3, 3)
	Games.start(ID)
	var sig := str(_bord()["sig"])
	var rij := str((_spel() as Node).debug()["rij_tekst"])
	Games.stop()
	State.s["dag"] = 4
	Games.start(ID)
	waar(str(_bord()["sig"]) != sig, "een nieuwe dag geeft een nieuwe handtekening")
	waar(str((_spel() as Node).debug()["rij_tekst"]) != rij, "en een andere rij")
	_af()


## `stop()` laat de wereld schoon achter: geen knop, geen decor, en wie nog met
## zijn sleutellabel aan de balie stond ligt weer in zijn eigen bed.
func test_stop_laat_de_wereld_schoon_achter() -> void:
	_op()
	_wereld(5, 3)
	# eigenaar "keurmeester": alles behalve "hotel", want `Hotel.render()` bouwt
	# zijn eigen knoppen tijdens het starten terecht opnieuw op
	Hits.maak({"id": "hotelknop", "kamer": "receptie", "x": 8.0, "z": 8.0, "y": 10.0,
		"icoon": "🔔", "label": "Bel", "door": "keurmeester",
		"aan": func(_s) -> void: pass})
	Games.start(ID)
	var eigen := 0
	for id in Hits.lijst():
		if Hits.spot(id).door == ID:
			eigen += 1
	waar(eigen >= 3, "het spel plaatste zijn eigen knoppen (%d)" % eigen)
	Games.stop()
	for id in Hits.lijst():
		waar(Hits.spot(id).door != ID, "geen knop van het spel bleef staan: %s" % id)
	waar(Hits.spot("hotelknop") != null, "de knop van het hotel bleef wel staan")
	gelijk(World.decor_lijst().filter(func(d): return str(d.get("door", "")) == ID).size(), 0,
		"en geen los decor")
	for g in State.s["gasten"]:
		var gast: Dictionary = g
		if not str(gast.get("bed", "")).is_empty():
			gelijk(str(gast.get("waar", "")), str(gast.get("kamer", "")),
				"%s ligt weer in zijn eigen kamer" % str(gast.get("naam", "")))
	_af()


## Geen enkele gast heeft een bed: één wolkje, geen dood scherm.
func test_zonder_bedden_zegt_het_spel_het_zelf() -> void:
	_op()
	_wereld(2, 3)
	for g in State.s["gasten"]:
		(g as Dictionary)["bed"] = ""
		(g as Dictionary)["kamer"] = ""
	Games.start(ID)
	var wolk := Hits.spot("sl_leeg")
	waar(wolk != null, "er hangt een wolkje aan het sleutelbord")
	if wolk != null and is_instance_valid(wolk.knoop):
		var tekst := (wolk.knoop as Control).tooltip_text
		waar(tekst.contains("nog geen gasten") and tekst.contains("🛏"),
			'het wolkje zegt "🛏 nog geen gasten", nu: %s' % tekst)
	waar(_bord().is_empty(), "en er is geen opdracht gemaakt")
	_af()

# ------------------------------------------------- 6. de vier opstellingen

## `opbouw()` koos in de HTML uit vier opstellingen ná een DOM-meting; hier
## kiest hij ze vóór de eerste tekenbeurt, uit de kadermaat en de gemeten
## Controlmaat van de kaart.  Elke opstelling is bereikbaar, en op een kader dat
## te smal is voor vijf tikdoelen naast elkaar gaat de rij op twee regels verder
## in plaats van dat er één plaatje uit de rij wordt getild.
func test_de_vier_opstellingen() -> void:
	var gezien := {}
	for kader in [Vector2(990, 637), Vector2(734, 788), Vector2(326, 558),
			Vector2(558, 322), Vector2(236, 236)]:
		_op(kader)
		_wereld(5, 3)
		Games.start(ID)
		var spel := _spel()
		waar(spel != null, "het spel draait bij kader %s" % str(kader))
		if spel != null:
			var lay: Dictionary = spel.debug()["opbouw"]
			var modus := str(lay.get("modus", ""))
			waar(["gewoon", "stapel", "naast", "krap", "rechts", "wand"].has(modus),
				"kader %s koos een opstelling: %s" % [str(kader), modus])
			gezien[modus] = 1
			var per_regel := int(lay.get("per_regel", 0))
			var regels := int(lay.get("regels", 0))
			waar(per_regel >= 1 and regels >= 1,
				"kader %s deelt de rij in (%d per regel, %d regels)"
					% [str(kader), per_regel, regels])
			if kader.x < 250.0:
				waar(regels >= 2, "op een heel smal kader gaat de rij op twee regels")
			else:
				gelijk(regels, 1, "kader %s houdt de rij op één regel" % str(kader))
		Games.stop()
		_af()
	for modus in ["stapel", "naast", "krap"]:
		waar(gezien.has(modus), "de opstelling %s is een keer gekozen" % modus)


## De rij zelf: elk plaatje is een tikdoel, ze staan waterpas en op volgorde,
## niet op elkaar, en geen enkel plaatje is aan een meubelstuk blijven plakken.
## Aan de muur (`wand`) loopt de rij schuin omhoog naar achteren: elk volgend
## plaatje staat rechts van én hoger dan zijn buurman, in gelijke stappen, en
## ze raken elkaar niet.
func _keur_rij(kader: Vector2, regels: int, per_regel: int, wand := false) -> void:
	var dbg := Hits.debug()
	var vorige := -INF
	var vorige_y := -INF
	var vorige_r := Rect2()
	var stap := Vector2.INF
	var n := 0
	for i in 8:
		var id := "sl_h%d" % i
		if not dbg.has(id):
			continue
		var d: Dictionary = dbg[id]
		var r: Rect2 = d["rect"]
		waar(r.size.x >= 44.0 and r.size.y >= 44.0,
			"%s: %s is een tikdoel (%s)" % [str(kader), id, str(r.size)])
		waar(r.position.x >= 0.0 and r.position.y >= 0.0
			and r.end.x <= kader.x + 0.01 and r.end.y <= kader.y + 0.01,
			"%s: %s staat in het kader" % [str(kader), id])
		waar(not bool(d["krap"]), "%s: %s vond een echte plek" % [str(kader), id])
		var vlak: Rect2 = d["vlak"]
		gelijk(maxf(0.0, vlak.size.x * vlak.size.y), 0.0,
			"%s: %s plakt niet aan een meubelstuk" % [str(kader), id])
		if wand:
			if n > 0:
				var nu := r.position - vorige_r.position
				waar(nu.x > 0.0 and nu.y < 0.0,
					"%s: %s hangt rechts van en hoger dan zijn buurman, langs de muur (%s)"
						% [str(kader), id, str(nu)])
				if stap != Vector2.INF:
					waar(nu.distance_to(stap) <= 1.5,
						"%s: %s hangt op dezelfde stap (%s tegen %s)" % [str(kader), id, str(nu), str(stap)])
				stap = nu
				var snij := r.intersection(vorige_r)
				gelijk(maxf(0.0, snij.size.x) * maxf(0.0, snij.size.y), 0.0,
					"%s: %s raakt zijn buurman niet" % [str(kader), id])
			vorige_r = r
			n += 1
			continue
		if per_regel > 0 and n % per_regel == 0:
			vorige = -INF          # nieuwe regel: weer van links af
		else:
			gelijk(r.position.y, vorige_y, "%s: %s staat waterpas" % [str(kader), id])
		waar(r.position.x > vorige, "%s: %s staat rechts van zijn buurman" % [str(kader), id])
		vorige = r.position.x
		vorige_y = r.position.y
		n += 1
	waar(n >= 4, "%s: de hele rij staat er (%d plaatjes)" % [str(kader), n])
	waar(regels >= 1, "%s: de rij heeft regels" % str(kader))

# ----------------------------------------------- 7. dekking in vier kaders

## De echte receptie in de echte schil, op de vier schermen van de opdracht:
## geen enkele knop van dit spel staat op een voorwerp — niet op zijn eigen en
## niet op dat van een ander (architecture.md §4.3, §12.2).
func test_dekking_is_nul_op_vier_schermen() -> void:
	var bewaard: Dictionary = State.s.duplicate(true)
	var rust_voor := Ui.rust_modus()
	Ui.zet_rust_modus(true)            # de gast staat meteen aan de balie (zie `_op`)
	# De schil vertelt `Ui` de CSS-maat van het HELE scherm, en daar hangt de
	# 44/48 px tikregel aan.  Een test die een schil bouwt laat die maat staan,
	# en `res://games/...` draait vóór `res://tests/...` — dus zonder dit
	# teruggeven meet `tests/test_hits.gd` zijn cijferpad op ons laatste scherm.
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
		_wereld(5, 3)
		Hotel.start()
		for _f in 4:
			await boom.process_frame
		waar(Games.start(ID), "%s: het spel start" % str(maat))
		for _f in 4:
			await boom.process_frame
		var kader: Control = shell.get_node("Scherm/Kolom/Middenrij/Kaderdoos/Kader")
		var dbg := Hits.debug()
		var vakken: Array[Rect2] = []
		for id in dbg.keys():
			var v: Rect2 = dbg[id]["vlak"]
			if v.size.x > 0.0 and v.size.y > 0.0:
				vakken.append(v)
		var eigen := 0
		for id in dbg.keys():
			var spot := Hits.spot(id)
			if spot == null or spot.door != ID:
				continue
			eigen += 1
			var d: Dictionary = dbg[id]
			var r: Rect2 = d["rect"]
			gelijk(Hits.dekking(id), 0.0, "%s: %s dekt zijn voorwerp niet" % [str(maat), id])
			if maat == Vector2i(740, 360) and id == "sl_kaart_keuzes":
				_keur_gestapelde_strook(dbg, id, r, str(maat))
			else:
				waar(not bool(d["krap"]), "%s: %s vond een echte plek" % [str(maat), id])
			waar(r.position.x >= -0.01 and r.position.y >= -0.01
				and r.end.x <= kader.size.x + 0.01 and r.end.y <= kader.size.y + 0.01,
				"%s: %s staat binnen het kader" % [str(maat), id])
			if spot.kind == "tag" or int(d["laag"]) == Hits.Laag.VAST:
				continue          # een kaart en een cijfer mogen over de wereld
			waar(r.size.x >= 44.0 and r.size.y >= 44.0,
				"%s: %s is een tikdoel" % [str(maat), id])
			for v in vakken:
				var snij := r.intersection(v)
				gelijk(maxf(0.0, snij.size.x) * maxf(0.0, snij.size.y), 0.0,
					"%s: %s staat op een voorwerp" % [str(maat), id])
		waar(eigen >= 5, "%s: het spel staat echt op het scherm (%d knoppen)"
			% [str(maat), eigen])
		# de rij zelf, op de echte camera: waterpas, op volgorde, los van alles
		var spel := _spel()
		var modus := ""
		if spel != null:
			var lay: Dictionary = spel.debug()["opbouw"]
			modus = str(lay.get("modus", ""))
			_keur_rij(kader.size, int(lay.get("regels", 1)), int(lay.get("per_regel", 0)),
				modus == "wand")
			gelijk(modus, str(MODUS.get(str(maat), modus)),
				"%s kiest de verwachte opstelling" % str(maat))
		print("[probe] sleutels dekking scherm=", maat, " knoppen=", eigen,
			" kader=", kader.size, " opbouw=", modus)
		Games.stop()
		Ui.naamplaten_leeg()
		Hits.wis_alles()
		vp.queue_free()
		await boom.process_frame
		Ui.registreer_lagen(null, null, null)
	State.s = bewaard
	Ui.set("_scherm", scherm_terug)
	Ui.zet_rust_modus(rust_voor)


## De liggende telefoon (740 x 360), open voor de plaatsing: sinds het bord wacht
## tot de gast aan de balie staat (eigenaar, 2026-09-23) meet de dekkingstest het
## bord MET de gast erbij — tot dan keek hij vóór diens aankomst.  Op dit kader
## neemt de gast de vloer naast de kaart in waar de strook hoorde (K1), en de
## strook stapelt boven in de kolom van de kaart; het bandenrooster noemt dat
## `krap` omdat het eerste haakje in dezelfde kolom van het rooster valt.  Zo
## stond het ook in het oude spel zodra de gast er was, toen met de strook óp
## het eerste haakje.  Wat hier moet: de strook ligt op niets anders — geen
## haakje, geen kaart, geen naambordje — en laat de gast heel.
func _keur_gestapelde_strook(dbg: Dictionary, id: String, r: Rect2, wat: String) -> void:
	for ander in dbg.keys():
		if str(ander) == id:
			continue
		var o: Rect2 = dbg[ander]["rect"]
		var snij := r.intersection(o)
		gelijk(maxf(0.0, snij.size.x) * maxf(0.0, snij.size.y), 0.0,
			"%s: de gestapelde strook ligt niet op %s" % [wat, str(ander)])
	var spel := _spel()
	var wie := str((spel._sleutel_nu() as Dictionary).get("gast", "")) if spel != null else ""
	var gast := r.intersection(World.vlak_van_dier(wie))
	gelijk(maxf(0.0, gast.size.x) * maxf(0.0, gast.size.y), 0.0,
		"%s: de strook laat de gast aan de balie heel" % wat)


## Eigenaar, 2026-09-23: "ja" op "zal ik het sleutelspel ombouwen zodat de
## haakjes langs de muur hangen?".  Op een liggende tablet hangen de plaatjes in
## BEIDE stappen aan de muur (`wand`), en ze blijven hangen waar ze hingen als
## het kind het getal gekozen heeft: de ophangkaart gaat niet de rekenbalk in,
## anders krimpt de wereld en springen de haakjes van de muur naar een rij
## bovenin.
func test_de_haakjes_blijven_aan_de_muur() -> void:
	var bewaard: Dictionary = State.s.duplicate(true)
	var rust_voor := Ui.rust_modus()
	Ui.zet_rust_modus(true)            # de gast staat meteen aan de balie (zie `_op`)
	var scherm_terug = Ui.get("_scherm")
	var boom := Engine.get_main_loop() as SceneTree
	var vp := SubViewport.new()
	vp.size = Vector2i(1024, 768)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	boom.root.add_child(vp)
	var shell = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	shell.set_meta("geen_start", true)
	vp.add_child(shell)
	for _f in 4:
		await boom.process_frame
	_wereld(5, 3)
	Hotel.start()
	for _f in 4:
		await boom.process_frame
	waar(Games.start(ID), "het spel start")
	for _f in 4:
		await boom.process_frame
	var spel := _spel()
	waar(spel != null, "het spel draait")
	if spel != null:
		gelijk(str(spel.debug()["opbouw"].get("modus", "")), "wand", "rekenstap: de rij hangt aan de muur")
		var voor := {}
		var dbg := Hits.debug()
		for i in 5:
			if dbg.has("sl_h%d" % i):
				voor[i] = dbg["sl_h%d" % i]["rect"]
		waar(voor.size() >= 4, "de rij staat er (%d plaatjes)" % voor.size())
		# het goede getal: door naar de ophangstap
		spel._op_getal(int(spel._sleutel_nu().get("nummer", 0)), null)
		for _f in 6:
			await boom.process_frame
		gelijk(str(spel.debug()["stap"]), "hang", "nu hangen we de sleutel op")
		gelijk(str(spel.debug()["opbouw"].get("modus", "")), "wand", "ophangstap: nog steeds aan de muur")
		waar(Ui.balk_kaart() != "sl_kaart", "de ophangkaart staat niet in de rekenbalk")
		dbg = Hits.debug()
		for i in voor.keys():
			var r: Rect2 = dbg["sl_h%d" % i]["rect"] if dbg.has("sl_h%d" % i) else Rect2()
			waar(r.position.distance_to((voor[i] as Rect2).position) <= 1.0,
				"plaatje %d blijft hangen waar het hing (%s, was %s)" % [i, str(r), str(voor[i])])
	Games.stop()
	Ui.naamplaten_leeg()
	Hits.wis_alles()
	vp.queue_free()
	await boom.process_frame
	Ui.registreer_lagen(null, null, null)
	State.s = bewaard
	Ui.set("_scherm", scherm_terug)
	Ui.zet_rust_modus(rust_voor)


# ------------------------------------------- golf 2: rekenen eerst (R1, R2)

var _teller := {"reken": 0, "spel": 0}

## Every tap the test performs, labelled the way R1 counts it: the number on
## the strip and hanging the key on an empty hook — checked against its number,
## a wrong hook is a miss without help (`reken: true`) — are maths.
func _tel(soort: String) -> void:
	_teller[soort] = int(_teller.get(soort, 0)) + 1

## R1 (wave 2, owner: "rekenen moet minstens 50% van de interactie zijn"): a
## whole board, from the start (the entry tap not counted), in every group and
## for a small and a large hotel: per key the number on the strip and the key
## on its hook, both maths — a miss on the strip and on a hook too.
func test_rekenaandeel() -> void:
	for geval in [[2, 3, 3, "strook"], [3, 3, 3, ""], [4, 3, 4, ""], [6, 3, 4, "strook"],
			[7, 4, 5, "haak"], [8, 4, 5, ""]]:
		var n: int = geval[0]
		var band: int = geval[2]
		var mis: String = geval[3]
		var wat := "groep %d, %d gasten" % [band, n]
		_teller = {"reken": 0, "spel": 0}
		State.vloer = mini(State.BAND_MIN, band)   # groep 3 onder de vloer (2026-11-15)
		_op()
		_wereld(n, int(geval[1]))
		gelijk(State.band(), band, "%s: de band" % wat)
		var va_b := _va_begin()
		waar(Games.start(ID), "%s: het spel start" % wat)
		var p := _bord()
		var sleutels: Array = p.get("sleutels", [])
		waar(sleutels.size() >= 1, "%s: er is minstens een sleutel" % wat)
		for k in sleutels.size():
			var s: Dictionary = sleutels[int(p["nu"])]
			if k == 0 and mis == "strook":
				_tel("reken")
				_kies_fout()
				gelijk(str(_bord().get("stap", "")), "reken", "%s: een misser kiest niets" % wat)
				await _wacht_mispauze()
			_tel("reken")
			waar(await _beantwoord(), "%s: het getal van sleutel %d" % [wat, k + 1])
			if k == 0 and mis == "haak":
				# the key dragged onto the wrong hook: on another EMPTY hook that
				# is checked against its number — maths (`reken: true`); a plate
				# with a number is a free action (a tap reads it aloud), so a
				# drop there counts as play — counted the strict way here
				var fout_i := _fout_haakje(p, [])
				var haken: Array = ((p["borden"] as Array)[int(s["bord"])] as Dictionary)["haken"]
				var leeg := fout_i >= 0 and bool((haken[fout_i] as Dictionary).get("blanco", false))
				_tel("reken" if leeg else "spel")
				await _hang(fout_i, true)
				waar(not bool(s["op"]), "%s: aan het verkeerde haakje hangt niets" % wat)
				gelijk(int(s.get("mis", 0)), 1, "%s: een misser" % wat)
				await _wacht_mispauze()
			_tel("reken")
			await _hang(int(s["haak"]), k % 2 == 0)
			waar(bool(s["op"]), "%s: sleutel %d hangt" % [wat, int(s["nummer"])])
		waar(bool(_bord().get("klaar", false)), "%s: het bord is af" % wat)
		var reken := int(_teller["reken"])
		var spel := int(_teller["spel"])
		waar(reken >= spel + 1, "%s: R1 reken %d >= spel %d + 1" % [wat, reken, spel])
		_va_eind("sleutels " + wat, _teller, va_b)
		Games.stop()
		_af()


## R2 (wave 2): a key whose number was answered wrong comes back UNCHANGED
## after any exit — a new day, another band, another hotel size, the animal on
## the game bar picking somebody who had no key yet — on the same board with
## the same four numbers; only when it hangs does the board go on.
func test_een_gemiste_sleutel_komt_onveranderd_terug() -> void:
	_op()
	var gasten := _wereld(5, 3)
	waar(Games.start(ID), "het spel start")
	var p := _bord()
	var sig := str(p["sig"])
	var nummer := _nummer_nu()
	var rij := str((_spel() as Node).debug()["rij_tekst"])
	var keuzes: Array[String] = []
	for k in _strook().get_children():
		keuzes.append(str(k.name))
	var laatste := str(gasten[gasten.size() - 2]["id"])
	_kies_fout()
	gelijk(int(_bord().get("missers", 0)), 1, "een misser")
	await _wacht_mispauze()
	for stap in ["een nieuwe dag", "een andere band", "een gast minder", "het dier op de balk"]:
		Games.stop()
		match stap:
			"een nieuwe dag":
				State.s["dag"] = 2
			"een andere band":
				State.s["kunnen"] = 2
				groep3()   # de vloer is groep 4 (2026-11-15): alleen zo zakt de band
				gelijk(State.band(), 3, "nu groep 3")
			"een gast minder":
				(State.s["gasten"] as Array).pop_back()
				Hotel.herstel_wereld()
			_:
				State.s["speler"] = laatste
		waar(Games.start(ID), "%s: het spel start" % stap)
		gelijk(str(_bord().get("sig", "")), sig, "%s: hetzelfde bord" % stap)
		gelijk(int(_bord().get("nu", -1)), 0, "%s: dezelfde sleutel" % stap)
		gelijk(_nummer_nu(), nummer, "%s: met hetzelfde nummer" % stap)
		gelijk(str(_bord().get("stap", "")), "reken", "%s: de vraag staat nog open" % stap)
		gelijk(str((_spel() as Node).debug()["rij_tekst"]), rij, "%s: dezelfde rij" % stap)
		var nu: Array[String] = []
		if _strook() != null:
			for k in _strook().get_children():
				nu.append(str(k.name))
		gelijk(str(nu), str(keuzes), "%s: dezelfde vier getallen" % stap)
	var s: Dictionary = (_bord()["sleutels"] as Array)[0]
	await _hang(int(s["haak"]))
	waar(bool(s["op"]), "nu hangt hij")
	gelijk(int(_bord()["nu"]), 1, "en het bord gaat verder")
	State.s.erase("speler")
	_af()

# ------------------------------------------- VA: de echte Rekenwacht (R1)

## VA (2026-10-09): next to the in-test counter, the REAL classifier.  Every
## turn starts from a fresh Rekenwacht with half a budget (so a right answer
## has room to pay back); after the turn `Reken.beurt()` must hold R1 by
## itself, agree with the counter tap for tap, and show that a right answer
## paid back (`Reken.goed` fired and the budget rose over the turn).
const VA_BUDGET := 6

func _va_begin() -> int:
	Reken.voor_test()
	for _i in Reken.BUDGET_MAX - VA_BUDGET:
		Reken.tik("spel", "test:va")
	return Reken.budget()

func _va_eind(wat: String, teller: Dictionary, budget_voor: int) -> void:
	var b := Reken.beurt()
	var r := int(b["reken"])
	var s := int(b["spel"])
	print("[VA] %s: reken=%d spel=%d goed=%d budget=%d->%d" % [wat, r, s, int(b["goed"]),
		budget_voor, Reken.budget()])
	waar(r >= s + 1, "%s: Reken.beurt() reken %d >= spel %d + 1" % [wat, r, s])
	gelijk(r, int(teller["reken"]), "%s: Reken.beurt().reken = de teller" % wat)
	gelijk(s, int(teller["spel"]), "%s: Reken.beurt().spel = de teller" % wat)
	waar(int(b["goed"]) >= 1, "%s: Reken.goed() vuurde" % wat)
	waar(Reken.budget() > budget_voor, "%s: het budget steeg (%d -> %d)" % [wat, budget_voor,
		Reken.budget()])


## Eind groep 4 (eigenaar, 2026-11-15): band 4 telt ook TERUG (93, 83, __, 63)
## en de rij leest dan als een getallenlijn van groot naar klein; een rij die
## bij 100 begint krijgt drie cijfers in het antwoordvakje.
func test_band_4_telt_ook_terug() -> void:
	_op()
	var dag := 0
	for d in range(1, 15):
		if Sommen.Sleutels.variant_van(4, d) == "terug5":
			dag = d
			break
	waar(dag > 0, "er is een dag met terugtellen per 5")
	_wereld(5, 3, dag)
	waar(Games.start(ID), "het spel start")
	var p := _bord()
	gelijk(str(p.get("variant", "")), "terug5", "band 4 telt terug")
	var b: Dictionary = p["borden"][0]
	gelijk(int(b["stap"]), -5, "per vijf terug")
	var haken: Array = b["haken"]
	waar(int(haken[0]["w"]) > int(haken[haken.size() - 1]["w"]), "van groot naar klein")
	gelijk(str(Sommen.Sleutels.controleer(p)["fout"]), "[]", "het bord klopt")
	var spel := _spel()
	if spel != null:
		gelijk(spel._drie_cijfers({"van": 100, "n": 5, "stap": -5}), true,
			"een rij die bij 100 begint heeft drie cijfers")
		gelijk(spel._drie_cijfers({"van": 85, "n": 5, "stap": -5}), false,
			"85 … 65 heeft er twee")
	_af()

# --------------------------------------------- een staande telefoon (2026-12-22)

var _vp: SubViewport = null
var _scherm_terug = null

## De echte schil op een staande telefoon, met `n` gasten; het spel draait en de
## gast staat er (rust: lopen is verspringen).
func _staand_op(maat: Vector2i, n: int, kunnen: int, dag := 1) -> void:
	_bewaard = State.s.duplicate(true)
	_rust_voor = Ui.rust_modus()
	Ui.zet_rust_modus(true)
	_scherm_terug = Ui.get("_scherm")
	var boom := Engine.get_main_loop() as SceneTree
	_vp = SubViewport.new()
	_vp.size = maat
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	boom.root.add_child(_vp)
	var schil = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	schil.set_meta("geen_start", true)
	_vp.add_child(schil)
	await _beelden(4)
	_wereld(n, kunnen, dag)
	Hotel.start()
	await _beelden(4)
	waar(Games.start(ID), "%s: het spel start" % str(maat))
	await _beelden(6)

func _staand_af() -> void:
	Games.stop()
	Ui.naamplaten_leeg()
	Hits.wis_alles()
	_vp.queue_free()
	await _beelden(1)
	Ui.registreer_lagen(null, null, null)
	State.s = _bewaard
	_bewaard = {}
	Ui.set("_scherm", _scherm_terug)
	Ui.zet_rust_modus(_rust_voor)

func _beelden(n: int) -> void:
	for _f in n:
		await (Engine.get_main_loop() as SceneTree).process_frame

## Upright the camera stands close to the wall of the key board (`definitie().
## dichtbij`): four or five plates hang ON that wall, large numbers on them, the
## guest is whole under them, and the key lies on the same place in both steps.
func test_staand_de_rij_hangt_bij_het_bord() -> void:
	for maat in [Vector2i(360, 660), Vector2i(360, 780), Vector2i(412, 915)]:
		for n in [4, 5, 7]:
			await _staand_op(maat, n, 5)
			var wat := "%s N=%d" % [str(maat), n]
			waar(Ui.staand() and World.kijkt_dichtbij(), "%s: de camera staat dichtbij" % wat)
			var spel := _spel()
			gelijk(str(spel.debug()["opbouw"].get("modus", "")), "wand", "%s: de rij hangt aan de muur" % wat)
			var kamer := Ui.kamer_deel()
			var wie := str((spel._sleutel_nu() as Dictionary).get("gast", ""))
			var dier := World.vlak_van_dier(wie)
			waar(kamer.grow(0.5).encloses(dier), "%s: de gast staat heel in beeld (%s)" % [wat, str(dier)])
			var sleutel := Rect2()
			for stap in ["reken", "hang"]:
				gelijk(str(spel.debug()["stap"]), stap, "%s: de stap" % wat)
				var dbg := Hits.debug()
				var aantal := 0
				for i in 5:
					if not dbg.has("sl_h%d" % i):
						continue
					aantal += 1
					var r: Rect2 = dbg["sl_h%d" % i]["rect"]
					waar(kamer.grow(0.5).encloses(r), "%s %s: haakje %d hangt in de kamer (%s)" % [wat, stap, i, str(r)])
					waar(not r.intersects(dier), "%s %s: haakje %d hangt niet voor de gast" % [wat, stap, i])
					var knop := Hits.spot("sl_h%d" % i).knoop as Button
					waar(knop.get_theme_font_size("font_size") >= 16, "%s %s: het getal is groot" % [wat, stap])
					waar(r.size.x <= 53.0, "%s %s: het getal past op het plaatje (%s)" % [wat, stap, str(r.size)])
				waar(aantal >= 4, "%s %s: de hele rij" % [wat, stap])
				var k: Rect2 = dbg["sl_key"]["rect"]
				waar(kamer.grow(0.5).encloses(k) and not k.intersects(dier), "%s %s: de sleutel ligt vrij (%s)" % [wat, stap, str(k)])
				if stap == "reken":
					sleutel = k
					spel._op_getal(int(spel._sleutel_nu().get("nummer", 0)), null)
					await _beelden(6)
				else:
					waar(k.get_center().distance_to(sleutel.get_center()) <= 16.0,
						"%s: de sleutel blijft liggen (%s, was %s)" % [wat, str(k), str(sleutel)])
			await _staand_af()
