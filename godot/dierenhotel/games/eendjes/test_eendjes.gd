extends Proef
## eendjes — Eendjes vissen in het zwembad (golf3, 2026-12-11), headless.
##
## Phase 1: the pure turn logic in `beurt.gd` — the numbers per band, the
## handy pairs, the golden duck, the cards, the strips, the sentences.

const Beurt := preload("res://games/eendjes/beurt.gd")
const Spel := preload("res://games/eendjes/spel.gd")
const SPEL := "eendjes"
const KAMER := "zwembad"
const SCHERMEN := [Vector2i(1024, 768), Vector2i(768, 1024), Vector2i(360, 740),
	Vector2i(740, 360)]

const DAGEN := 60

func _alle(band: int, f: Callable) -> void:
	for n in range(1, 9):
		for dag in DAGEN:
			f.call(n, dag, Beurt.maak(n, band, dag))

func _strook_van(kaart: Dictionary, dag: int, nr := 0) -> Array[int]:
	return Afleiders.vier(int(kaart["goed"]), hash("ee_" + str(kaart["id"])) % 100003 + dag * 17
		+ nr * 29, {"min": kaart["min"], "max": kaart["max"], "liever": kaart["liever"], "spreid": true})

func _som_waarde(som: String) -> int:
	var s := 0
	for deel in som.trim_suffix(" =").split(" + "):
		s += int(deel)
	return s

# ------------------------------------------------------------------ concreet

func test_groep4_concrete_beurten() -> void:
	# N 3: three ducks, one handy pair (two numbers whose ones make ten)
	var b := Beurt.maak(3, 4, 5)
	gelijk(b["aantal"], 3, "drie eendjes bij drie gasten")
	gelijk((b["kaarten"] as Array).size(), 1, "groep 4: één kaart")
	gelijk(_som_waarde(str(b["som"])), int(b["totaal"]), "de somregel telt op tot het totaal")
	# N 6: four ducks, one handy pair and two loose ducks: the total keeps its
	# ones (review golf3: two pairs made every total a whole ten)
	var c := Beurt.maak(6, 4, 5)
	gelijk(c["aantal"], 4, "vier eendjes bij zes gasten")
	gelijk((c["paren"] as Array).size(), 1, "één handig paar")
	waar(posmod(int(c["totaal"]), 10) != 0, "vier eendjes: het totaal is geen heel tiental")
	gelijk(c["goud"], -1, "groep 4 heeft geen gouden eend")
	gelijk(str(b["som"]), "13 + 17 + 34 =", "groep 4, N 3, dag 5")
	gelijk(int(b["totaal"]), 64, "13 + 17 + 34")
	gelijk(str(c["som"]), "23 + 16 + 17 + 21 =", "groep 4, N 6, dag 5: 23 + 17, dan 16 en 21")
	gelijk(int(c["totaal"]), 77, "23 + 16 + 17 + 21")

func test_groep5_concrete_beurten() -> void:
	var b := Beurt.maak(6, 5, 5)
	var k: Array = b["kaarten"]
	gelijk(k.size(), 2, "groep 5: twee kaarten")
	gelijk(str((k[0] as Dictionary)["id"]), "dubbel", "eerst het dubbele")
	var g := int((b["eendjes"][int(b["goud"])] as Dictionary)["getal"])
	gelijk(int((k[0] as Dictionary)["goed"]), 2 * g, "het dubbele van de gouden eend")
	gelijk(str((k[0] as Dictionary)["som"]), "2 × %d =" % g, "de somregel van het dubbele")
	gelijk(int((k[1] as Dictionary)["goed"]), int(b["totaal"]), "dan het totaal")
	waar(str(b["som"]).contains(str(2 * g)), "het totaal rekent met het dubbele")
	gelijk(g, 23, "groep 5, N 6, dag 5: de gouden eend is 23")
	gelijk(str(b["som"]), "14 + 46 + 76 + 12 =", "groep 5, N 6, dag 5: 14 + 76 is het handige paar")
	gelijk(int(b["totaal"]), 148, "14 + 46 + 76 + 12")

func test_groep3_vloer() -> void:
	groep3()
	for n in range(1, 9):
		for dag in DAGEN:
			var b := Beurt.maak(n, 3, dag)
			gelijk((b["eendjes"] as Array).size(), 3, "groep 3: drie eendjes")
			waar(int(b["totaal"]) <= 19 and int(b["totaal"]) >= 12, "groep 3: samen 12..19")
			var p: Array = (b["paren"] as Array)[0]
			gelijk(int(b["eendjes"][p[0]]["getal"]) + int(b["eendjes"][p[1]]["getal"]), 10,
				"groep 3: het paar maakt tien")
			for e in b["eendjes"]:
				waar(int(e["getal"]) >= 1 and int(e["getal"]) <= 9, "groep 3: getallen 1..9")

# ------------------------------------------------------------------ regels

func test_dezelfde_dag_dezelfde_beurt() -> void:
	for band in [3, 4, 5]:
		for n in range(1, 9):
			for dag in [0, 1, 7, 30, 59]:
				gelijk(Beurt.maak(n, band, dag), Beurt.maak(n, band, dag), "bepaald: %d/%d/%d" % [band, n, dag])
	waar(Beurt.maak(4, 4, 1) != Beurt.maak(4, 4, 2), "een andere dag, andere eendjes")

func test_groep4_bereik() -> void:
	var per_n := {}
	_alle(4, func(n: int, dag: int, b: Dictionary) -> void:
		var eendjes: Array = b["eendjes"]
		gelijk(eendjes.size(), Beurt.aantal(n), "aantal eendjes N %d" % n)
		var gezien := {}
		var som := 0
		for e in eendjes:
			var v := int(e["getal"])
			waar(v >= 11 and v <= 89, "twee cijfers: %d" % v)
			waar(not gezien.has(v), "elk eendje een eigen getal (N %d dag %d)" % [n, dag])
			gezien[v] = true
			som += v
		gelijk(int(b["totaal"]), som, "het totaal")
		waar(som <= 100 and som >= 40, "groep 4: samen 40..100, niet %d" % som)
		for p in b["paren"]:
			var x := int(eendjes[p[0]]["getal"])
			var y := int(eendjes[p[1]]["getal"])
			gelijk(posmod(x + y, 10), 0, "een handig paar maakt een tiental")
			waar(posmod(x, 10) != 0 and posmod(y, 10) != 0, "over de tien heen: %d + %d" % [x, y])
		gelijk((b["paren"] as Array).size(), 1, "één handig paar per beurt")
		waar(posmod(som, 10) != 0, "N %d dag %d: het totaal is geen heel tiental (%d)" % [n, dag, som])
		gelijk(_som_waarde(str(b["som"])), som, "de somregel")
		per_n[n] = int(per_n.get(n, 0)) + som)
	for n in range(2, 9):
		waar(int(per_n[n]) >= int(per_n[n - 1]) - 3 * DAGEN, "meer gasten, niet kleiner (N %d)" % n)
	waar(int(per_n[8]) > int(per_n[1]), "meer gasten, een groter totaal")

func test_groep5_bereik() -> void:
	_alle(5, func(n: int, dag: int, b: Dictionary) -> void:
		var eendjes: Array = b["eendjes"]
		gelijk(eendjes.size(), Beurt.aantal(n), "aantal eendjes N %d" % n)
		var goud := 0
		var gezien := {}
		for e in eendjes:
			var v := int(e["getal"])
			waar(v >= 11 and v <= 89, "twee cijfers: %d" % v)
			waar(not gezien.has(v), "elk eendje een eigen getal")
			gezien[v] = true
			if bool(e["goud"]):
				goud += 1
				waar(posmod(v, 10) != 0, "de gouden eend is geen tiental")
		gelijk(goud, 1, "precies één gouden eend")
		var t := int(b["totaal"])
		waar(t >= 80 and t <= 200, "groep 5: samen 80..200, niet %d" % t)
		gelijk(_som_waarde(str(b["som"])), t, "de somregel met het dubbele")
		gelijk(Beurt.totaal(eendjes), t, "totaal telt goud dubbel")
		gelijk(int(b["dubbel"]), 2 * int(eendjes[int(b["goud"])]["getal"]), "dubbel"))

func test_strook_precies_een_goed() -> void:
	for band in [3, 4, 5]:
		_alle(band, func(_n: int, dag: int, b: Dictionary) -> void:
			for k in b["kaarten"]:
				var strook := _strook_van(k, dag)
				gelijk(strook.size(), 4, "vier keuzes")
				var goed := 0
				var gezien := {}
				for v in strook:
					if v == int(k["goed"]):
						goed += 1
					waar(not gezien.has(v), "geen dubbele keuze")
					gezien[v] = true
					waar(v >= int(k["min"]) and v <= int(k["max"]), "binnen min..max")
				gelijk(goed, 1, "precies één goed")
				waar(not (k["liever"] as Array).is_empty(), "de kaart noemt een echte misser")
				for l in k["liever"]:
					waar(int(l) != int(k["goed"]), "een misser is nooit het goede getal")
					waar(absi(int(l) - int(k["goed"])) <= maxi(10, int(k["goed"])),
						"een misser ligt in de buurt: %d bij %d" % [int(l), int(k["goed"])])
				var genoemd := 0
				for l in k["liever"]:
					if strook.has(int(l)):
						genoemd += 1
				waar(genoemd >= 1, "minstens één genoemde misser staat op de strook"))

## Blind check 2026-12-11: the right answer was never the leftmost box and the
## third box was right 52-56 %.  Built the way the screen builds it (`spreid`),
## each of the four places holds the answer in 15-35 % of the turns, per band
## and per card, over N = 1..8 x 60 days.
func test_plek_van_het_goede_antwoord_gespreid() -> void:
	for band in [3, 4, 5]:
		var tel := {}
		for nr in 3:
			for n in range(1, 9):
				for dag in DAGEN:
					var b := Beurt.maak(n, band, dag, nr)
					for k in b["kaarten"]:
						var strook := _strook_van(k, dag, nr)
						var id := str(k["id"])
						if not tel.has(id):
							tel[id] = [0, 0, 0, 0]
						var rij0: Array = tel[id]
						rij0[strook.find(int(k["goed"]))] += 1
		for id in tel:
			var rij: Array = tel[id]
			gelijk(int(rij[0]) + int(rij[1]) + int(rij[2]) + int(rij[3]), 8 * DAGEN * 3, "band %d %s: elke beurt" % [band, id])
			var som := 0
			for x in rij:
				som += int(x)
			for plek in 4:
				var deel := float(rij[plek]) / float(som)
				waar(deel >= 0.15 and deel <= 0.35, "band %d %s: plek %d %d van %d (%s)" % [
					band, id, plek, int(rij[plek]), som, str(rij)])

## Blind check 2026-12-11: 21 of 480 groep-4 turns had a loose duck that was a
## whole ten (`11 + 19 + 20`): too easy for end of groep 4.
func test_groep4_geen_rond_los_eendje() -> void:
	_alle(4, func(n: int, dag: int, b: Dictionary) -> void:
		for e in b["eendjes"]:
			waar(posmod(int((e as Dictionary)["getal"]), 10) != 0,
				"N %d dag %d: geen eendje van een heel tiental (%s)" % [n, dag, str(b["som"])]))

## Review golf3: with four ducks (N ≥ 4) the total was always a whole ten and
## one or two values per N (N 5: always 70) — a child stops adding up and says
## "70".  Per N over 60 days: at least eight different totals, under 30 % whole
## tens (four ducks: none), over at least three tens.
func test_groep4_het_totaal_wisselt_per_n() -> void:
	for n in range(1, 9):
		var totalen := {}
		var tientallen := {}
		var rond := 0
		for dag in DAGEN:
			var t := int(Beurt.maak(n, 4, dag)["totaal"])
			totalen[t] = true
			@warning_ignore("integer_division")
			tientallen[t / 10] = true
			if posmod(t, 10) == 0:
				rond += 1
		waar(totalen.size() >= 8, "N %d: %d verschillende totalen" % [n, totalen.size()])
		waar(rond * 10 < DAGEN * 3, "N %d: %d van %d een heel tiental" % [n, rond, DAGEN])
		if n >= 4:
			gelijk(rond, 0, "N %d: vier eendjes, nooit een heel tiental" % n)
			waar(tientallen.size() >= 3, "N %d: over %d tientallen" % [n, tientallen.size()])

## Review golf3 / BRIEF theme 4: with T − 10 AND T + 10 on one strip the answer
## is "the middle of three with the same last digit".  Never both, on any card,
## in any band, for any N, day or turn of the day — on the real `spreid` strip.
func test_nooit_beide_tientallen_op_de_strook() -> void:
	for band in [4, 5]:
		for nr in 3:
			for n in range(1, 9):
				for dag in DAGEN:
					var b := Beurt.maak(n, band, dag, nr)
					for k in b["kaarten"]:
						var g := int(k["goed"])
						var strook := _strook_van(k, dag, nr)
						if strook.has(g - 10) and strook.has(g + 10):
							fout("band %d N %d dag %d nr %d %s: %s" % [band, n, dag, nr, str(k["id"]),
								str(strook)])
							return
						var lief: Array = k["liever"]
						if lief.has(g - 10) and lief.has(g + 10):
							fout("band %d N %d dag %d nr %d %s: beide tientallen genoemd %s" % [band, n,
								dag, nr, str(k["id"]), str(lief)])
							return
	waar(true, "nooit beide tientallen")

## Review golf3: the turn counter `nr` was saved but never used — a second turn
## on the same day was the same sum with the same four numbers, tapped from
## memory (a fake fast "right" for the adaptive signal).  nr 0 is the turn of
## before; another nr is (almost always) another sum.
func test_een_tweede_beurt_op_een_dag_is_een_andere_som() -> void:
	for band in [4, 5]:
		var anders := 0
		var alle := 0
		for n in range(1, 9):
			for dag in range(1, 31):
				var een := Beurt.maak(n, band, dag)
				gelijk(een, Beurt.maak(n, band, dag, 0), "nr 0 is de beurt van altijd")
				for nr in [1, 2]:
					alle += 1
					if str(Beurt.maak(n, band, dag, nr)["som"]) != str(een["som"]):
						anders += 1
		waar(anders * 10 >= alle * 9, "band %d: een volgende beurt, een andere som (%d van %d)" % [
			band, anders, alle])
	# in play: the second turn of the day asks the turn of number 1
	_op()
	_wereld(4, 4)
	waar(Games.start(SPEL), "het spel start")
	await _tot_de_kaart()
	gelijk(int(_stand().get("nr", -1)), 0, "de eerste beurt van de dag")
	var eerste := _beurt()
	_druk("Kn%d" % _goed_nu())
	gelijk(_stap(), "af", "goed opgeteld")
	await _wacht(Spel.PRIJS_S + 0.3)
	gelijk(Games.actief(), "", "dicht")
	waar(Games.start(SPEL), "dezelfde dag nog een keer")
	await _tot_de_kaart()
	gelijk(int(_stand().get("nr", -1)), 1, "de tweede beurt van de dag")
	gelijk(_beurt(), Beurt.maak(4, 4, 2, 1), "de eendjes van beurt 1")
	waar(str(_beurt()["som"]) != str(eerste["som"]), "een andere som (%s / %s)" % [
		str(eerste["som"]), str(_beurt()["som"])])
	_af()

## Blind check 2026-12-11: groep 3 said four ducks while it made three.
func test_aantal_is_wat_er_gemaakt_is() -> void:
	for band in [3, 4, 5]:
		for n in range(1, 9):
			for dag in range(1, 31):
				var b := Beurt.maak(n, band, dag)
				gelijk(int(b["aantal"]), (b["eendjes"] as Array).size(),
					"band %d N %d dag %d: aantal = eendjes" % [band, n, dag])

func test_missers_zijn_de_klassieke_fouten() -> void:
	var b := Beurt.maak(3, 4, 5)
	var k: Dictionary = (b["kaarten"] as Array)[0]
	var t := int(b["totaal"])
	var lief: Array = k["liever"]
	waar(lief.has(t - 10) or lief.has(t + 10), "de vergeten of dubbele tien")
	var laatste := int((b["eendjes"] as Array).back()["getal"])
	waar(lief.has(t - laatste), "een eendje vergeten")
	var c := Beurt.maak(6, 5, 5)
	var dub: Dictionary = (c["kaarten"] as Array)[0]
	var g := int(c["eendjes"][int(c["goud"])]["getal"])
	waar((dub["liever"] as Array).has(g), "het getal niet verdubbeld")
	var sam: Dictionary = (c["kaarten"] as Array)[1]
	waar((sam["liever"] as Array).has(int(c["totaal"]) - g), "goud maar één keer geteld")

func test_prijs_altijd_en_hoger_is_mooier() -> void:
	for band in [3, 4, 5]:
		var vorige := -1
		for t in range(1, 230):
			var p := Beurt.prijs(band, t)
			waar(not str(p["icoon"]).is_empty(), "altijd een prijs")
			waar(int(p["niveau"]) >= vorige, "hoger totaal, nooit een mindere prijs")
			vorige = int(p["niveau"])
	gelijk(Beurt.prijs(4, 45)["naam"], "ballon", "45 punten: een ballon")
	gelijk(Beurt.prijs(4, 100)["naam"], "kroon", "100 punten: de kroon")
	gelijk(Beurt.prijs(5, 130)["naam"], "beer", "130 punten: de beer")

func test_zinnen_zijn_kort_en_te_tekenen() -> void:
	var zinnen: Array = Beurt.zinnen()
	for band in [3, 4, 5]:
		for k in Beurt.maak(5, band, 3)["kaarten"]:
			zinnen.append(str(k["regel"]))
			waar(Ui.mist_tekens(str(k["som"])).is_empty(), "de somregel is te tekenen")
	for zin in zinnen:
		waar(Ui.keur_regel("ee_test", str(zin)), "kort genoeg: %s" % zin)
		gelijk(Ui.mist_tekens(str(zin)), [] as Array[String], "elk teken in de fonts: %s" % zin)
	for e in Beurt.maak(5, 5, 3)["eendjes"]:
		gelijk(Ui.mist_tekens(Beurt.label(e)), [] as Array[String], "het label op een eendje")

# ================================================================== fase 2
# Whole turns driven the way a child drives them: an answer is a `pressed` on
# a button of the real strip under the card (harness after games/sterren).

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
		State.vloer = mini(State.BAND_MIN, band)
		gelijk(State.band(), band, "de band is %d bij %d gasten" % [band, n])
	return uit

func _knoop(id: String) -> Control:
	var s := Hits.spot(id)
	return null if s == null or not is_instance_valid(s.knoop) else s.knoop

func _kaart_id() -> String:
	return Spel.KAART_DUBBEL if _stap() == "dubbel" else Spel.KAART_SAMEN

func _druk(naam: String) -> bool:
	var strook := _knoop(_kaart_id() + "_keuzes")
	if strook == null:
		fout("er is geen antwoordstrook (stap %s)" % _stap())
		return false
	var k := strook.get_node_or_null("Rij/" + naam)
	if k == null:
		fout("%s staat niet op de strook (%s)" % [naam, str(_strook())])
		return false
	(k as BaseButton).pressed.emit()
	return true

func _strook() -> Array[String]:
	var uit: Array[String] = []
	var strook := _knoop(_kaart_id() + "_keuzes")
	var rij := strook.get_node_or_null("Rij") if strook != null else null
	if rij == null:
		return uit
	for k in rij.get_children():
		uit.append(str(k.name))
	return uit

func _kaart_tekst(deel: String) -> String:
	var k := _knoop(_kaart_id())
	if k == null:
		return ""
	var l := k.get_node_or_null(deel) as Label
	return "" if l == null else l.text

func _stand() -> Dictionary:
	var d = State.spel_data(SPEL).get("stand", {})
	return d if typeof(d) == TYPE_DICTIONARY else {}

func _stap() -> String:
	return str(_stand().get("stap", ""))

func _spel() -> Node:
	return Games._knoop if Games.actief() == SPEL else null

func _beurt() -> Dictionary:
	var spel := _spel()
	return spel.beurt() if spel != null else {}

func _wacht(s: float) -> void:
	var boom := Engine.get_main_loop() as SceneTree
	await boom.create_timer(s).timeout

## The fishing runs by itself: wait until the card is up.
func _tot_de_kaart() -> void:
	for _i in 40:
		if _stap() in ["dubbel", "samen"] and _knoop(_kaart_id()) != null:
			return
		await _wacht(0.05)

func _goed_nu() -> int:
	var b := _beurt()
	var k: Array = b.get("kaarten", [])
	if k.is_empty():
		return -1
	return int((k[0] if _stap() == "dubbel" else k[k.size() - 1])["goed"])

func _foute_keuze(goed: int) -> String:
	for k in _strook():
		if k != "Kn%d" % goed:
			return k
	return ""

func test_de_definitie_in_het_zwembad() -> void:
	var def: Dictionary = Games.definitie(SPEL)
	gelijk(str(def.get("kamer", "")), KAMER, "in het zwembad")
	gelijk(str(def["hotspot"]["label"]), Beurt.T_KNOP, "de ingang")
	gelijk(str(def["hotspot"]["icoon"]), Beurt.ICOON, "met de eend")
	waar(Ui.keur_taak("ee", Beurt.T_TAAK), "het briefje is kort")
	var vlak := World.vlak_van(Spel.M_PLANK, Spel.PLANK_X, Spel.PLANK_Z, 0.0)
	waar(vlak.size.x > 0.0, "de prijzenplank bakt")
	waar(Art.heeft_model(Spel.M_EEND), "het eendje is geregistreerd")

func test_een_beurt_per_band() -> void:
	for geval in [[2, 3], [4, 4], [8, 5]]:
		var n: int = geval[0]
		var band: int = geval[1]
		_op()
		_wereld(n, band)
		var sterren := int(State.s["sterren"])
		var signaal := (State.s["signaal"] as Array).size()
		waar(Games.start(SPEL), "band %d: het spel start" % band)
		gelijk(World.kamer_nu(), KAMER, "band %d: de camera bij het zwembad" % band)
		waar(World.decor_plek(Spel.RUST_PLANK, KAMER).is_empty(), "band %d: de rustende plank is weg" % band)
		waar(not World.decor_plek(Spel.PLANK_ID, KAMER).is_empty(), "band %d: de plank van het spel" % band)
		await _tot_de_kaart()
		var b := _beurt()
		gelijk(b, Beurt.maak(n, band, 2), "band %d: de beurt van N/band/dag" % band)
		var gast := str(_stand().get("gast", ""))
		var d = World.dier(gast)
		waar(d != null and d.kamer == KAMER, "band %d: het dier is bij het bad" % band)
		for i in (b["eendjes"] as Array).size():
			var plek := World.decor_plek("ee_eend_%d" % i, KAMER)
			waar(not plek.is_empty() and absf(float(plek.get("z", 0)) - Spel.KANT_Z) < 0.5,
				"band %d: eendje %d is gevist" % [band, i])
			waar(Hits.spot("ee_tal_%d" % i) != null, "band %d: eendje %d toont zijn getal" % [band, i])
		if band == 5:
			gelijk(_stap(), "dubbel", "band 5: eerst het dubbele")
			gelijk(_kaart_tekst("Kolom/Rij/Som"), str(b["kaarten"][0]["som"]), "band 5: 2 × g")
			var voor5 := _strook()
			_druk(_foute_keuze(_goed_nu()))
			gelijk(_stap(), "dubbel", "band 5: een misser, dezelfde vraag")
			waar(is_sip(gast), "band 5: het dier is teleurgesteld")
			await _wacht(Ui.MIS_PAUZE + 0.25)
			gelijk(str(_strook()), str(voor5), "band 5: dezelfde vier getallen")
			_druk("Kn%d" % _goed_nu())
			gelijk(_stap(), "samen", "band 5: dan het totaal")
			await _tot_de_kaart()
		gelijk(_stap(), "samen", "band %d: de kaart samen" % band)
		gelijk(_kaart_tekst("Kolom/Rij/Som"), str(b["som"]), "band %d: de somregel" % band)
		var keuzes := _strook()
		var goed := int(b["totaal"])
		gelijk(keuzes.size(), 4, "band %d: vier getallen" % band)
		waar(keuzes.has("Kn%d" % goed), "band %d: het goede getal staat erbij" % band)
		var voor := beeld(SPEL)
		_druk(_foute_keuze(goed))
		gelijk(_stap(), "samen", "band %d: een misser, dezelfde vraag" % band)
		waar(is_sip(gast), "band %d: het dier is teleurgesteld" % band)
		waar(mis_wolk(Spel.KAART_SAMEN, gast), "band %d: 🔄 Nog een keer" % band)
		gelijk(_kaart_tekst("Kolom/Hulp"), "", "band %d: geen hulpregel" % band)
		gelijk(int(State.s["sterren"]), sterren, "band %d: een misser kost niets en geeft niets" % band)
		waar(Hits.spot(Spel.PRIJS_ID) == null, "band %d: geen prijs na een misser" % band)
		await _wacht(Ui.MIS_PAUZE + 0.25)
		niets_erbij(voor, beeld(SPEL), "band %d" % band)
		gelijk(str(_strook()), str(keuzes), "band %d: dezelfde vier getallen" % band)
		var hoor := Snd.luister(func() -> void: _druk("Kn%d" % goed))
		waar(hoor.has("ja"), "band %d: het klopt, hoorbaar (%s)" % [band, str(hoor)])
		gelijk(_stap(), "af", "band %d: goed opgeteld" % band)
		gelijk(int(State.s["sterren"]), sterren + 1, "band %d: één ster voor het meedoen" % band)
		var sig: Array = State.s["signaal"]
		gelijk(sig.size(), signaal + 1, "band %d: één keer geteld" % band)
		gelijk(int((sig.back() as Dictionary)["g"]), 0, "band %d: niet de eerste keer goed" % band)
		waar(Hits.spot(Spel.PRIJS_ID) != null, "band %d: de prijs van de plank" % band)
		await _wacht(Spel.PRIJS_S + 0.3)
		gelijk(Games.actief(), "", "band %d: het spel sluit zichzelf" % band)
		waar(not World.decor_plek(Spel.RUST_PLANK, KAMER).is_empty(), "band %d: de plank rust weer" % band)
		_af()

func test_zonder_gasten() -> void:
	_op()
	_wereld(0, 0)
	waar(Games.start(SPEL), "het spel start")
	waar(Hits.spot(Spel.LEEG_ID) != null, "nog geen gasten")
	await _wacht(Spel.LEEG_S + 0.3)
	gelijk(Games.actief(), "", "dicht")
	_af()

func test_herladen_dezelfde_eendjes() -> void:
	_op()
	_wereld(4, 4)
	waar(Games.start(SPEL), "het spel start")
	await _tot_de_kaart()
	var b := _beurt()
	var keuzes := _strook()
	_druk(_foute_keuze(int(b["totaal"])))
	await _wacht(Ui.MIS_PAUZE + 0.25)
	Games.stop()
	State.s = JSON.parse_string(JSON.stringify(State.s))
	waar(Games.start(SPEL), "na herladen")
	await _tot_de_kaart()
	gelijk(_beurt(), b, "dezelfde eendjes")
	gelijk(str(_strook()), str(keuzes), "dezelfde vier getallen")
	gelijk(int(_stand().get("missers", 0)), 1, "met de misser")
	_af()

func test_op_vier_schermen() -> void:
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
		World.naar(KAMER)
		for _f in 4:
			await boom.process_frame
		var kader: Control = shell.get_node("Scherm/Kolom/Middenrij/Kaderdoos/Kader")
		var dbg0 := Hits.debug()
		var ingang := "spel_" + SPEL if dbg0.has("spel_" + SPEL) else ""
		waar(not ingang.is_empty(), "%s: de ingang staat in het zwembad" % str(maat))
		if not ingang.is_empty():
			var r: Rect2 = dbg0[ingang]["rect"]
			waar(r.position.x >= -0.01 and r.end.x <= kader.size.x + 0.01 and r.position.y >= -0.01
				and r.end.y <= kader.size.y + 0.01, "%s: de ingang binnen het kader (%s)" % [str(maat), str(r)])
			waar(not bool(dbg0[ingang]["krap"]), "%s: de ingang vond een echte plek" % str(maat))
		waar(Games.start(SPEL), "%s: het spel start" % str(maat))
		await _tot_de_kaart()
		for _f in 6:
			await boom.process_frame
		gelijk(_strook().size(), 4, "%s: vier getallen op de strook" % str(maat))
		var dbg := Hits.debug()
		var eigen := 0
		for id in dbg.keys():
			var spot := Hits.spot(id)
			if spot == null or spot.door != SPEL:
				continue
			eigen += 1
			var d: Dictionary = dbg[id]
			var r: Rect2 = d["rect"]
			waar(not bool(d["krap"]), "%s: %s vond een echte plek" % [str(maat), id])
			waar(r.position.x >= -0.01 and r.position.y >= -0.01
				and r.end.x <= kader.size.x + 0.01 and r.end.y <= kader.size.y + 0.01,
				"%s: %s staat binnen het kader (%s)" % [str(maat), id, str(r)])
		waar(eigen >= 2, "%s: het spel staat op het scherm (%d)" % [str(maat), eigen])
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

# ------------------------------------------- rekenen eerst (R1, R2)

const VA_BUDGET := 6

func _va_begin() -> int:
	Reken.voor_test()
	for _i in Reken.BUDGET_MAX - VA_BUDGET:
		Reken.tik("spel", "test:va")
	return Reken.budget()

## R1 with the REAL `Reken.beurt()`: groep 3/4 one maths tap (plus a miss),
## groep 5 two; no other tap from the start on.
func test_rekenaandeel() -> void:
	alleen_spellen([SPEL])
	for geval in [[1, 3, true], [3, 3, false], [4, 4, false], [6, 4, true], [7, 5, true],
			[8, 5, false]]:
		var n: int = geval[0]
		var band: int = geval[1]
		var mis: bool = geval[2]
		var wat := "groep %d, %d gasten" % [band, n]
		var reken := 0
		_op()
		_wereld(n, band, 2)
		var budget_voor := _va_begin()
		waar(Games.start(SPEL), "%s: het spel start" % wat)
		await _tot_de_kaart()
		if _stap() == "dubbel":
			reken += 1
			_druk("Kn%d" % _goed_nu())
			await _tot_de_kaart()
		if mis:
			reken += 1
			_druk(_foute_keuze(_goed_nu()))
			await _wacht(Ui.MIS_PAUZE + 0.25)
		reken += 1
		_druk("Kn%d" % _goed_nu())
		gelijk(_stap(), "af", "%s: goed opgeteld" % wat)
		var b := Reken.beurt()
		print("[VA] eendjes %s: reken=%d spel=%d goed=%d" % [wat, int(b["reken"]), int(b["spel"]), int(b["goed"])])
		var r := int(b["reken"])
		var s := int(b["spel"])
		waar(r >= s + 1, "%s: R1 reken %d >= spel %d + 1" % [wat, r, s])
		gelijk(int(b["reken"]), reken, "%s: Reken.beurt().reken = de tikken" % wat)
		gelijk(int(b["spel"]), 0, "%s: geen spel-tik" % wat)
		waar(Reken.budget() > budget_voor, "%s: het budget steeg" % wat)
		_af()

## R2: a question answered wrong comes back UNCHANGED after ⬅ Terug, a new day
## (`Hotel.morgen()`), another band, a guest less and the animal on the bar.
func test_een_gemiste_vraag_komt_onveranderd_terug() -> void:
	alleen_spellen([SPEL])
	_op()
	var gasten := _wereld(5, 4, 2)
	waar(Games.start(SPEL), "het spel start")
	await _tot_de_kaart()
	var b := _beurt()
	var keuzes := _strook()
	var visser := str(_stand().get("gast", ""))
	var ander := ""
	for i in 4:
		if str(gasten[i]["id"]) != visser:
			ander = str(gasten[i]["id"])
			break
	var sterren := int(State.s["sterren"])
	_druk(_foute_keuze(int(b["totaal"])))
	gelijk(int(_stand().get("missers", 0)), 1, "een misser")
	await _wacht(Ui.MIS_PAUZE + 0.25)
	for stap in ["terug", "morgen", "een andere band", "een gast minder", "het dier op de balk"]:
		Games.stop()
		match stap:
			"terug":
				pass
			"morgen":
				Hotel.morgen()
				Games.stop()
			"een andere band":
				groep3()
				State.s["kunnen"] = 2
				gelijk(State.band(), 3, "nu groep 3")
			"een gast minder":
				(State.s["gasten"] as Array).pop_back()
				World.sync(State.s["gasten"])
			_:
				State.s["speler"] = ander
		waar(Games.start(SPEL), "%s: het spel start" % stap)
		await _tot_de_kaart()
		gelijk(_stap(), "samen", "%s: de vraag staat nog open" % stap)
		gelijk(int(_stand().get("missers", 0)), 1, "%s: met zijn misser" % stap)
		gelijk(_beurt(), b, "%s: dezelfde eendjes" % stap)
		gelijk(str(_strook()), str(keuzes), "%s: dezelfde vier getallen" % stap)
		gelijk(int(State.s["sterren"]), sterren, "%s: nog geen ster" % stap)
	_druk("Kn%d" % int(b["totaal"]))
	gelijk(_stap(), "af", "nu goed")
	Games.stop()
	State.s.erase("speler")
	waar(Games.start(SPEL), "na het goede antwoord")
	gelijk(int(_stand().get("missers", -1)), 0, "een nieuwe beurt")
	_af()

## The entry on the prize shelf never hides the pool's back fence (the rule of
## `games/zwembad/test_zwembad.gd::test_het_hek_staat_langs_de_lange_kant`):
## at the four screens, with an empty room and with a guest on the deck.
func test_de_ingang_staat_niet_op_het_hek() -> void:
	var kamer = Rooms.get_kamer(KAMER)
	var palen: Array = []
	for stuk in kamer.decor:
		if bool(stuk.get("hek", false)):
			palen.append(stuk)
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
		for wacht_er_een in [false, true]:
			_wereld(1, 0)
			if not wacht_er_een:
				World.zet(str(State.s["gasten"][0]["id"]), "receptie", 40.0, 60.0)
			World.naar(KAMER)
			for _f in 30:
				if not World.reist():
					break
				await _wacht(0.1)
			Hotel.render()
			for _f in 4:
				await boom.process_frame
			var dbg := Hits.debug()
			var wat := "%s%s" % [str(maat), " met een gast" if wacht_er_een else ""]
			waar(dbg.has("spel_" + SPEL), "%s: de ingang staat er" % wat)
			if not dbg.has("spel_" + SPEL):
				continue
			# every button of the room, as the zwembad's own test checks them: the
			# prize shelf may not push the 🏊 button onto the fence either
			var telefoon: bool = maat.x < 520 or maat.y < 450
			for sid in dbg.keys():
				var spot := Hits.spot(sid)
				if spot == null or spot.kind == "tag" or spot.kind == "naam":
					continue
				# 2026-12-29: on a phone on its side also with nobody on the deck — the
				# gate to the garden stands beside the block since the room has a core
				# (`test_zwembad.gd::test_het_hek_staat_langs_de_lange_kant` says why)
				if (wacht_er_een or maat.x > maat.y) and telefoon and sid == "spel_zwembad":
					continue
				var r: Rect2 = dbg[sid]["rect"]
				var meeste := 0.0
				for stuk in palen:
					var v := World.vlak_van("hekx", float(stuk["x"]), float(stuk["z"]), 0.0, {})
					var snij := r.intersection(v)
					meeste = maxf(meeste, maxf(0.0, snij.size.x) * maxf(0.0, snij.size.y)
						/ maxf(1.0, v.size.x * v.size.y))
				if sid.begins_with("spel_"):
					print("[probe] eendjes hek %s %s: %.0f %%" % [wat, sid, meeste * 100.0])
				waar(meeste < Hits.VREEMD_DEEL, "%s: %s staat niet op het hek (%.0f %%)"
					% [wat, sid, meeste * 100.0])
		Ui.naamplaten_leeg()
		Hits.wis_alles()
		vp.queue_free()
		await boom.process_frame
		Ui.registreer_lagen(null, null, null)
	State.s = bewaard
	Ui.set("_scherm", scherm_terug)
	Ui.zet_rust_modus(rust_voor)
	for dier in World.dieren():
		World.weg(dier.id)

# ------------------------------------------------------------ de beloning

## The payoff (2026-12-17, "levendig"): after the last right answer the ducks
## on the deck hop one after the other — never after a miss, gone with
## `stop()`, and with levendig off the turn ends exactly as before.
func _tot_de_som(levendig: bool) -> void:
	_op()
	if levendig:
		Ui.zet_rust_modus(false)
		World.sfeer.aan = true
	_wereld(4, 4)
	World.naar(KAMER)
	waar(Games.start(SPEL), "het spel start")
	var eind := Time.get_ticks_msec() + 15000
	while Time.get_ticks_msec() < eind and not (_stap() == "samen" and _knoop(_kaart_id() + "_keuzes") != null):
		await (Engine.get_main_loop() as SceneTree).process_frame
	gelijk(_stap(), "samen", "de som staat er")

func _hoogste_eend() -> float:
	var hoog := 0.0
	for d in World.decor_lijst(KAMER):
		if str(d.get("id", "")).begins_with("ee_eend_"):
			hoog = maxf(hoog, float(d.get("hoog", 0.0)))
	return hoog

func test_beloning_de_eendjes_springen() -> void:
	await _tot_de_som(true)
	var spel := _spel()
	var n := (_beurt()["eendjes"] as Array).size()
	_druk(_foute_keuze(_goed_nu()))
	var hoogst := 0.0
	var eind := Time.get_ticks_msec() + int((Ui.MIS_PAUZE + 0.3) * 1000.0)
	while Time.get_ticks_msec() < eind:
		hoogst = maxf(hoogst, _hoogste_eend())
		await (Engine.get_main_loop() as SceneTree).process_frame
	gelijk(int(spel.feest_n()), 0, "na een misser springt er geen eend")
	gelijk(hoogst, 0.0, "elke eend blijft liggen")
	_druk("Kn%d" % _goed_nu())
	gelijk(_stap(), "af", "goed")
	eind = Time.get_ticks_msec() + int((Spel.FEEST_EERST + 0.4 * n + 0.3) * 1000.0)
	while Time.get_ticks_msec() < eind:
		hoogst = maxf(hoogst, _hoogste_eend())
		await (Engine.get_main_loop() as SceneTree).process_frame
	gelijk(int(spel.feest_n()), n, "elke eend springt")
	waar(hoogst >= 5.0, "zichtbaar omhoog (%.0f voxels)" % hoogst)
	gelijk(_hoogste_eend(), 0.0, "en ligt daarna weer op de kant")
	gelijk(Games.actief(), SPEL, "het spel is nog niet dicht")
	await _wacht(Spel.PRIJS_S - Spel.FEEST_EERST - 0.4 * n)
	gelijk(Games.actief(), "", "het spel sluit wanneer het altijd sloot")
	World.sfeer_voor_test()
	_af()

func test_beloning_stop_laat_niets_achter() -> void:
	await _tot_de_som(true)
	var spel := _spel()
	_druk("Kn%d" % _goed_nu())
	var eind := Time.get_ticks_msec() + 3000
	while Time.get_ticks_msec() < eind and _hoogste_eend() <= 0.0:
		await (Engine.get_main_loop() as SceneTree).process_frame
	waar(_hoogste_eend() > 0.0, "midden in een sprong")
	waar(int(spel.feest_n()) >= 1, "de eendjes springen")
	Games.stop()
	await _wacht(0.8)
	gelijk(World.decor_lijst(KAMER).filter(func(d): return d["door"] == SPEL).size(), 0,
		"geen eend of plank blijft achter")
	waar(_knoop(Spel.KAART_SAMEN) == null and _knoop(Spel.PRIJS_ID) == null,
		"kaart en prijs zijn weg")
	World.sfeer_voor_test()
	_af()

func test_beloning_niet_levendig_zoals_vroeger() -> void:
	await _tot_de_som(false)
	waar(not World.levendig(), "niet levendig")
	var spel := _spel()
	_druk("Kn%d" % _goed_nu())
	var hoogst := 0.0
	var eind := Time.get_ticks_msec() + 2000
	while Time.get_ticks_msec() < eind:
		hoogst = maxf(hoogst, _hoogste_eend())
		await (Engine.get_main_loop() as SceneTree).process_frame
	gelijk(int(spel.feest_n()), 0, "geen sprongen")
	gelijk(hoogst, 0.0, "geen eend komt los")
	await _wacht(Spel.PRIJS_S - 1.6)
	gelijk(Games.actief(), "", "het spel sluit zoals vroeger")
	_af()

## The real shell on the S23 in a Chrome tab: a screen of 360 × 660, so a frame
## of 360 × 536 with a room of 318 (the camera needs the shell's own viewport).
var _telefoon: SubViewport = null

func _telefoon_op() -> void:
	_op()
	var boom := Engine.get_main_loop() as SceneTree
	_telefoon = SubViewport.new()
	_telefoon.size = Vector2i(360, 660)
	_telefoon.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	boom.root.add_child(_telefoon)
	var shell := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	shell.set_meta("geen_start", true)
	_telefoon.add_child(shell)
	for _f in 4:
		await boom.process_frame

func _telefoon_af() -> void:
	Games.stop()
	Ui.naamplaten_leeg()
	Hits.wis_alles()
	_telefoon.queue_free()
	await (Engine.get_main_loop() as SceneTree).process_frame
	await _af()
	Ui.vergeet_scherm()

## An upright phone (2026-12-22, a frame of 360 × 536): the camera stands closer,
## the animal waits in front of the row, and every number hangs over its own duck
## — on no other number and on nobody.
func test_staand_elk_getal_bij_zijn_eendje() -> void:
	for geval in [[4, 4, 1], [4, 4, 2], [4, 4, 3], [4, 4, 4], [7, 5, 2], [7, 5, 3], [7, 5, 6], [2, 4, 2]]:
		await _telefoon_op()
		_wereld(int(geval[0]), int(geval[1]), int(geval[2]))
		var wat := "groep %d dag %d" % [int(geval[1]), int(geval[2])]
		waar(Games.start(SPEL), "%s: het spel start" % wat)
		await _tot_de_kaart()
		Hits.plaats()
		waar(Ui.staand(), "%s: het kader is een staande telefoon" % wat)
		var deel := Ui.kamer_deel()
		var dier := World.vlak_van_dier(str(_stand().get("gast", "")))
		waar(deel.encloses(dier), "%s: het dier is heel in beeld (%s)" % [wat, str(dier)])
		var tags: Array[Rect2] = []
		for i in (_beurt()["eendjes"] as Array).size():
			var tag := Hits.rect_van("ee_tal_%d" % i)
			var eend := World.vlak_van(Spel.M_EEND, float(Spel.EEND_X[i]), Spel.KANT_Z, 0.0, {})
			waar(eend.size.x >= 20.0, "%s: eendje %d is groot genoeg (%.0f)" % [wat, i, eend.size.x])
			waar(deel.encloses(eend) and deel.encloses(tag), "%s: eendje %d en zijn getal in beeld" % [wat, i])
			waar(absf(tag.get_center().x - eend.get_center().x) <= 8.0 and absf(tag.end.y - eend.position.y) <= 10.0,
				"%s: getal %d hangt boven zijn eendje (%s, %s)" % [wat, i, str(tag), str(eend)])
			waar(not tag.intersects(dier), "%s: getal %d niet op het dier (%s, %s)" % [wat, i, str(tag), str(dier)])
			for t in tags:
				waar(not t.intersects(tag), "%s: getal %d los van een ander" % [wat, i])
			tags.append(tag)
		await _telefoon_af()
