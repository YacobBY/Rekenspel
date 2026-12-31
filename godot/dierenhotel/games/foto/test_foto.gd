extends Proef
## foto — het fotohokje van de Winkelstraat (eigenaar, 2026-10-01), headless.
##
## Driven the way a child drives it: a choice is a `pressed` on a button of the
## real strip under the card — an animal, "Klaar", an amount.  Only the pure
## turn logic in `beurt.gd` is called directly.

const SPEL := "foto"
const KAMER := "winkels"
const KAART := "ft_kaart"
const STROOK := "ft_kaart_keuzes"
const SCHERM := "ft_scherm"
const WEG := "ft_weg"
const LEEG := "ft_leeg"
const HOKJE := "fotohokje"
const Beurt := preload("res://games/foto/beurt.gd")
const Spel := preload("res://games/foto/spel.gd")
const Raad := preload("res://tests/raad.gd")

const SCHERMEN := [Vector2i(1024, 768), Vector2i(768, 1024), Vector2i(360, 740),
	Vector2i(740, 360)]
## On top of every wait for the game's own clock: a slow runner (CI) may hand
## the game its frames late, and the test must not overtake it.
const MARGE := 0.5

var _laag: Control = null
var _bewaard: Dictionary = {}
var _rust_voor := false

# ------------------------------------------------------------------ harnas

func _op(kader := Vector2(1000, 648)) -> void:
	_bewaard = State.s.duplicate(true)
	_rust_voor = Ui.rust_modus()
	Ui.zet_rust_modus(true)                 # a walk is a teleport: no waiting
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

## `n` guests from the pool, the first ones in a real bed; `kunnen` lifts the
## adaptive cap so the band really is the band the test asks for.
func _wereld(n: int, band: int, dag := 2, met_bed := -1) -> Array:
	State.nieuw_spel()
	State.s["taken"] = []
	State.s["kunnen"] = 5
	State.s["dag"] = dag
	var pool := State.gasten_pool()
	var bedden := State.alle_bedden()
	var uit: Array = []
	var bed_n := n if met_bed < 0 else met_bed
	for i in n:
		var g: Dictionary = pool[i]
		if i < bedden.size() and i < bed_n:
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
		# a groep-3 setup lowers the band floor for this test (`State.BAND_MIN`)
		State.vloer = mini(State.BAND_MIN, band)
		gelijk(State.band(), band, "de band is %d bij %d gasten" % [band, n])
	return uit

func _knoop(id: String) -> Control:
	var s := Hits.spot(id)
	return null if s == null or not is_instance_valid(s.knoop) else s.knoop

func _druk(naam: String) -> bool:
	var strook := _knoop(STROOK)
	if strook == null:
		fout("er is geen keuzestrook")
		return false
	var k := strook.get_node_or_null("Rij/" + naam)
	if k == null:
		fout("%s staat niet op de strook (%s)" % [naam, str(_strook())])
		return false
	(k as BaseButton).pressed.emit()
	return true

## The names of the buttons on the strip, in order.
func _strook() -> Array[String]:
	var uit: Array[String] = []
	var strook := _knoop(STROOK)
	var rij := strook.get_node_or_null("Rij") if strook != null else null
	if rij == null:
		return uit
	for k in rij.get_children():
		uit.append(str(k.name))
	return uit

## The animals on the strip, in order (their buttons are `Kd_<id>`).
func _dieren_op_de_strook() -> Array[String]:
	var uit: Array[String] = []
	for k in _strook():
		if k.begins_with("Kd_"):
			uit.append(k.trim_prefix("Kd_"))
	return uit

func _kaart_tekst(deel: String) -> String:
	var k := _knoop(KAART)
	if k == null:
		return ""
	var l := k.get_node_or_null(deel) as Label
	return "" if l == null else l.text

func _stand() -> Dictionary:
	var d = State.spel_data(SPEL).get("stand", {})
	return d if typeof(d) == TYPE_DICTIONARY else {}

func _spel() -> Node:
	return Games._knoop if Games.actief() == SPEL else null

func _scherm() -> FotoScherm:
	return _knoop(SCHERM) as FotoScherm

func _wacht(s: float) -> void:
	var boom := Engine.get_main_loop() as SceneTree
	await boom.create_timer(s).timeout

## `aantal` animals on the photo: the booth is set to take that many
## (`zet_aantal`), the first walks in by itself, the test picks the others and
## answers every "what does it cost now?" on the way right — except the last
## one, which is left open (stap `som`, all of them inside).  The animals on
## the photo, in order.
func _kies_er(aantal: int) -> Array[String]:
	var spel := _spel()
	if spel != null:
		spel.zet_aantal(aantal)
	for _i in Beurt.MAX_DIEREN:
		if (_stand().get("dieren", []) as Array).size() >= aantal:
			break
		var vrij := _dieren_op_de_strook()
		if vrij.is_empty():
			fout("geen dier meer op de strook")
			break
		_druk("Kd_" + vrij[0])
		await _wacht(Spel.SOM_S + MARGE)
		var nu := (_stand().get("dieren", []) as Array).size()
		if nu < aantal:
			_druk("Kn%d" % (nu * _prijs_nu()))
			await _wacht(Spel.SOM_S + MARGE)
	var gekozen: Array[String] = []
	for id in _stand().get("dieren", []):
		gekozen.append(str(id))
	return gekozen

## The open cost of a full photo answered right, then the money: the right
## handful of coins and notes (`Kg<bedrag>`) — the photo is taken.
func _betaal_goed(goed: int) -> void:
	_druk("Kn%d" % goed)
	await _wacht(Spel.SOM_S + MARGE)
	gelijk(str(_stand().get("stap", "")), "betaal", "de foto is vol: nu het geld")
	_druk("Kg%d" % goed)

## A button on the strip that is NOT the right amount (an amount or a handful).
func _foute_keuze(goed: int) -> String:
	for k in _strook():
		if k != "Kn%d" % goed and k != "Kg%d" % goed:
			return k
	return ""

# -------------------------------------------------------------- aanmelding

## The directory scan finds the booth as a game of the arcade: its button hangs
## on the booth at the end of the row of stalls, and it opens from two guests.
func test_aanmelding() -> void:
	waar(Games.lijst().has(SPEL), "de mapscan vindt foto")
	var def := Games.definitie(SPEL)
	gelijk(def.get("naam", ""), "Fotohokje", "naam")
	gelijk(def.get("kamer", ""), KAMER, "het hokje staat in de winkelstraat")
	gelijk(def.get("stub", true), false, "geen stub")
	var hs: Dictionary = def.get("hotspot", {})
	gelijk(hs.get("obj", ""), HOKJE, "de knop hangt aan het fotohokje")
	gelijk(hs.get("icoon", ""), "📸", "icoon")
	gelijk(hs.get("label", ""), "Foto", "label: pictogram én woord")
	var hokje := World.mik(HOKJE, KAMER)
	waar(not hokje.is_empty(), "het fotohokje staat in de winkelstraat")
	var unlock: Callable = def["unlock"]
	waar(not unlock.call(1, 3), "met één gast nog niet: er moeten er minstens twee op")
	waar(unlock.call(2, 3), "vanaf twee gasten wel")
	var kan: Callable = def["kan"]
	waar(not kan.call({"gasten": [{"bed": "b1"}, {"bed": ""}]}), "twee dieren met een bed nodig")
	waar(kan.call({"gasten": [{"bed": "b1"}, {"bed": "b2"}]}), "twee met een bed: het kan")

# ------------------------------------------------------------- het rekenen

## Every band, many days and hotel sizes: how many go on the photo for every
## pool, the price per animal for that many (groep 4: its own tables, two
## animals €6 … €9; groep 5: €12 … €19), and for every animal on the way the sum
## of the band, its answer and the strip; the money for the full photo.
func test_de_prijs_en_de_som() -> void:
	for band in [3, 4, 5]:
		var gezien := {}
		for dag in range(1, 20):
			for n in [2, 3, 4, 6, 8]:
				for pool in range(2, 6):
					var k := Beurt.aantal(n, band, dag, pool)
					var wat := "band %d, dag %d, %d gasten, %d mogen" % [band, dag, n, pool]
					waar(k >= Beurt.MIN_DIEREN and k <= mini(Beurt.MAX_DIEREN, maxi(2, pool)),
						"%s: %d dieren op de foto" % [wat, k])
					if band >= 4 and pool >= 3:
						waar(k >= 3, "%s: vanaf groep 4 drie of vier zodra er drie mogen (%d)" % [wat, k])
					gelijk(k, Beurt.aantal(n, band, dag, pool), "%s: dezelfde dag, hetzelfde aantal" % wat)
					var p := Beurt.prijs(n, band, dag, k)
					gezien[p] = true
					gelijk(p, Beurt.prijs(n, band, dag, k), "%s: dezelfde dag, dezelfde prijs" % wat)
					match band:
						3: waar(p >= 2 and p <= 5, "%s: €2 … €5 (%d)" % [wat, p])
						4:
							if k == 2:
								waar(Beurt.TAFELS_4_TWEE.has(p), "%s: twee dieren, €6 … €9 (%d)" % [wat, p])
							else:
								waar(Beurt.TAFELS_4.has(p), "%s: een tafel van groep 4 (%d)" % [wat, p])
						5: waar(p >= 12 and p <= 19, "%s: €12 … €19 (%d)" % [wat, p])
					for m in range(Beurt.MIN_DIEREN, k + 1):
						var goed := Beurt.goed(m, p)
						gelijk(goed, m * p, "%s: %d dieren keer de prijs" % [wat, m])
						waar(goed <= [20, 40, 76][band - 3], "%s: binnen het getallengebied (%d)" % [wat, goed])
						var som := Beurt.som(m, p, band)
						if band == 3:
							gelijk(som.count("+"), m - 1, "%s: groep 3 telt de prijzen op (%s)" % [wat, som])
							waar(not som.contains("×"), "%s: groep 3 heeft geen keersom" % wat)
						else:
							gelijk(som, "%d × €%d =" % [m, p], "%s: de keersom" % wat)
						var vier := Afleiders.vier(goed, Beurt.zaad(n, band, dag, m),
							{"min": 1, "max": 99, "liever": Beurt.liever(m, p), "spreid": Beurt.spreid(band)})
						gelijk(vier.size(), 4, "%s: vier bedragen" % wat)
						waar(vier.has(goed), "%s: het goede bedrag staat erbij" % wat)
					# the money of the full photo: real handfuls, exactly one of them right
					var vol := Beurt.goed(k, p)
					waar(Beurt.betaalbaar(vol, band), "%s: €%d in hooguit vier stuks" % [wat, vol])
					var geld := Spel.Geld.betaal_keuzes(vol, band, Beurt.zaad(n, band, dag, k) + 7)
					waar(geld.size() == 4 or geld.size() == 3, "%s: vier handjes geld (drie brede)" % wat)
					var raak := 0
					for st in geld:
						waar((st as Array).size() <= 4, "%s: hooguit vier stuks geld (%s)" % [wat, str(st)])
						if Spel.Geld.tel(st) == vol:
							raak += 1
					gelijk(raak, 1, "%s: precies één handje is het goede bedrag" % wat)
		waar(gezien.size() >= 3, "band %d: de prijs verschilt van dag tot dag (%s)" % [band, str(gezien.keys())])

## End of groep 4 (owner, 2026-11-15; 2026-12-11 "meer dan 2 × €5"): every
## table to 10 is a price, the hard ones (6, 7, 8, 9) twice as often, written
## `3 × €7 =`; groep 5 is never easier — €12 … €19, every price above every
## price of groep 4.
func test_groep4_eind_alle_tafels() -> void:
	var tafels := {}
	var prijzen5 := {}
	var zwaar := 0
	var tel := 0
	for dag in range(1, 40):
		for n in range(1, 9):
			var k4 := Beurt.aantal(n, 4, dag, mini(n, 4))
			var p4 := Beurt.prijs(n, 4, dag, k4)
			var p5 := Beurt.prijs(n, 5, dag, Beurt.aantal(n, 5, dag, mini(n, 4)))
			tafels[p4] = true
			prijzen5[p5] = true
			if p4 >= 6 and p4 <= 9:
				zwaar += 1
			tel += 1
			waar(p5 > p4, "dag %d, %d gasten: groep 5 (€%d) duurder dan groep 4 (€%d)" % [dag, n, p5, p4])
			gelijk(Beurt.som(3, p4, 4), "3 × €%d =" % p4, "groep 4: de keersom")
	for t in [6, 7, 8, 9, 5, 10]:
		waar(tafels.has(t), "groep 4: de tafel van %d komt voor (%s)" % [t, str(tafels.keys())])
	# the tables of 3 and 4 come from the number of animals (`3 × €7`, `4 × €8`);
	# a price of €3 or €4 asked `2 × €3 = 6`, `3 × €3 = 9`: under `2 × €5`
	for t in [2, 3, 4]:
		waar(not tafels.has(t), "groep 4: geen €%d meer per dier" % t)
	waar(zwaar * 2 > tel, "groep 4: 6 … 9 meer dan de helft (%d van %d)" % [zwaar, tel])
	for p in range(12, 20):
		waar(prijzen5.has(p), "groep 5: €%d komt voor (%s)" % [p, str(prijzen5.keys())])
	# groep 3 as it was: €2 … €5 from the same draw
	for dag in range(1, 8):
		for n in [2, 4]:
			var p3 := Beurt.prijs(n, 3, dag, Beurt.aantal(n, 3, dag, n))
			waar(p3 >= 2 and p3 <= 5, "groep 3 ongewijzigd: €2 … €5 (%d)" % p3)

## The level as the audit of 2026-12-11 measured it: a hotel of 2, 5 and 8
## guests (all with a bed) over 30 days, the full photo per band.  Groep 4: a
## photo of two only when only two may go, and then €6 … €9; at most a third of
## the answers ≤ €20 (it was 70 of 90).  Groep 5: `3 × €17`, never below €24.
## Variety per hotel size, exactly one right amount on every strip, and from
## €20 up at least two of the three wrong amounts are tens slips with the same
## last digit as the answer (`ui/afleiders.gd`: only the ones is not enough).
func test_niveau_band4_en_band5() -> void:
	for band in [4, 5]:
		var klein := 0
		var tel := 0
		for n in [2, 5, 8]:
			var antwoorden := {}
			for dag in range(1, 31):
				var pool := mini(n, Beurt.MAX_DIEREN)
				var k := Beurt.aantal(n, band, dag, pool)
				var p := Beurt.prijs(n, band, dag, k)
				var goed := Beurt.goed(k, p)
				var wat := "band %d, %d gasten, dag %d: %d × €%d = %d" % [band, n, dag, k, p, goed]
				antwoorden[goed] = true
				# a hotel of two is a photo of two: by rule 2 × €6 … €9 (12 … 18)
				if n >= 3:
					tel += 1
					if goed <= 20:
						klein += 1
				if dag <= 2:
					print("[foto] voorbeeld %s, strook %s" % [wat, str(Afleiders.vier(goed,
						Beurt.zaad(n, band, dag, k), {"min": 1, "max": 99, "liever": Beurt.liever(k, p),
						"spreid": true}))])
				if n >= 3:
					waar(k >= 3, "%s: drie of vier dieren" % wat)
				else:
					gelijk(k, 2, "%s: twee gasten, twee dieren" % wat)
				if band == 4:
					waar(p >= 5 and p <= 10, "%s: een tafel tot 10, niet onder €5" % wat)
					if k == 2:
						waar(p >= 6 and p <= 9, "%s: twee dieren kosten €6 … €9" % wat)
					waar(goed >= 12, "%s: nooit meer 2 × €5" % wat)
				else:
					waar(p >= 12 and p <= 19, "%s: €12 … €19" % wat)
					waar(goed >= 24 and goed <= 100, "%s: €24 … €100" % wat)
				waar(Beurt.betaalbaar(goed, band), "%s: in hooguit vier stuks te betalen" % wat)
				for m in range(Beurt.MIN_DIEREN, k + 1):
					var g := Beurt.goed(m, p)
					var vier := Afleiders.vier(g, Beurt.zaad(n, band, dag, m),
						{"min": 1, "max": 99, "liever": Beurt.liever(m, p), "spreid": true})
					gelijk(vier.size(), 4, "%s: vier bedragen bij %d dieren" % [wat, m])
					gelijk(vier.count(g), 1, "%s: precies één goed bedrag bij %d dieren" % [wat, m])
					var zelfde := 0
					for v in vier:
						waar(v >= 1 and v <= 99, "%s: geen gek bedrag (%d)" % [wat, v])
						if v != g and v % 10 == g % 10:
							zelfde += 1
					# from €21 two tens fit below the amount (€20 − €20 is no amount): two
					# tens slips, and every wrong amount a slip of this sum, none a filler
					if g > 20:
						waar(zelfde >= 2, "%s: %d × €%d: twee tientalslips (%s)" % [wat, m, p, str(vier)])
						for v in vier:
							waar(v == g or Beurt.liever(m, p).has(v),
								"%s: %d × €%d: %d is een echte slip (%s)" % [wat, m, p, v, str(vier)])
			waar(antwoorden.size() >= (4 if n == 2 else 8),
				"band %d, %d gasten: verschillende bedragen over 30 dagen (%s)" % [band, n, str(antwoorden.keys())])
		print("[foto] band %d, 5 en 8 gasten: %d van %d antwoorden <= 20" % [band, klein, tel])
		waar(klein * 3 <= tel, "band %d, 5 en 8 gasten: hooguit een derde ≤ €20 (%d van %d)" % [band, klein, tel])
	# where the answer stands on the strip: `test_raad_niet_op_de_strook`

## R2 for a turn of a save from before 2026-12-11: an open question with a
## miss — groep 4, two animals at €2, no `regel` — comes back with its own
## price, size and its OLD four amounts; the next new turn draws by the new rule.
func test_r2_oude_beurt_blijft() -> void:
	_op()
	_wereld(4, 4)
	var ids: Array = []
	for g in State.s["gasten"]:
		ids.append(str(g["id"]))
	var oud := {"dag": 2.0, "N": 4.0, "band": 4.0, "stap": "som", "dieren": [ids[0], ids[1]],
		"pog": 0.0, "missers": 1.0, "weg": 0.0, "ster": 0.0, "prijs": 2.0, "aantal": 2.0}
	State.spel_data(SPEL)["stand"] = oud
	State.s["dag"] = 5
	waar(Games.start(SPEL), "het hokje start met de oude beurt")
	await _wacht(Spel.SOM_S + MARGE)
	var st := _stand()
	gelijk(int(st.get("prijs", 0)), 2, "de oude prijs blijft")
	gelijk(int(st.get("aantal", 0)), 2, "het oude aantal blijft")
	gelijk(int(st.get("regel", 0)), 1, "de oude strook-regel blijft")
	gelijk(str(st.get("stap", "")), "som", "dezelfde vraag")
	gelijk(_kaart_tekst("Kolom/Rij/Som"), "2 × €2 =", "dezelfde som")
	var verwacht := Afleiders.vier(4, Beurt.zaad(4, 4, 2, 2),
		{"min": 1, "max": 99, "liever": Beurt.liever(2, 2, 1)})
	var knoppen: Array[String] = []
	for v in verwacht:
		knoppen.append("Kn%d" % v)
	gelijk(str(_strook()), str(knoppen), "dezelfde vier bedragen als voor de update")
	Games.stop()
	waar(Games.start(SPEL), "terug, na een reload")
	await _wacht(Spel.SOM_S + MARGE)
	gelijk(str(_strook()), str(knoppen), "na nog een keer: dezelfde strook")
	_druk("Kn4")
	await _wacht(Spel.SOM_S + MARGE)
	gelijk(str(_stand().get("stap", "")), "betaal", "goed: de oude foto gaat verder")
	_druk("Kg4")
	gelijk(str(_stand().get("stap", "")), "af", "betaald: de oude foto is af")
	Games.stop()
	Games.hersteek()
	waar(Games.start(SPEL), "een nieuwe foto")
	st = _stand()
	gelijk(int(st.get("dag", 0)), 5, "van vandaag")
	gelijk(int(st.get("regel", 0)), Beurt.REGEL, "met de nieuwe regel")
	waar(int(st.get("aantal", 0)) >= 3, "drie of vier dieren (%d)" % int(st.get("aantal", 0)))
	gelijk(_prijs_nu(), Beurt.prijs(4, 4, 5, int(st.get("aantal", 0))), "de prijs van de nieuwe regel")
	_af()

## Every sentence the child reads fits the card rules (HOTEL.md §9) and every
## character is in the font subset.
func test_elke_zin_past() -> void:
	if Ui.thema == null or Ui.thema.default_font == null:
		Ui._bouw_thema(17)
	for zin in ["%s %s" % [Beurt.ICOON, Beurt.T_KIES], "%s %s" % [Beurt.ICOON_GELD, Beurt.T_SOM],
			"%s %s" % [Beurt.ICOON_GELD, Beurt.T_BETAAL], "%s %s" % [Beurt.ICOON_AF, Beurt.T_AF]]:
		waar(Ui.keur_regel(SPEL, zin), "past: %s" % zin)
	var alles: Array = [Beurt.ICOON, Beurt.ICOON_GELD, Beurt.ICOON_AF, Beurt.ICOON_WEG, Beurt.T_KNOP,
		Beurt.T_KIES, Beurt.T_SOM, Beurt.T_BETAAL, Beurt.T_AF, Beurt.T_WEG, Beurt.T_LEEG, Beurt.T_BLIJ,
		"😍", "€0123456789?+"]
	for kind in Hotel.DIER_ICOON:
		alles.append(str(Hotel.DIER_ICOON[kind]))
	for band in [3, 4, 5]:
		alles.append(Beurt.som(4, Beurt.prijs(4, band, 2, 4), band))
	for zin in alles:
		gelijk(Ui.mist_tekens(str(zin)).size(), 0, "elk teken staat in de fontsubset: %s" % zin)

# ------------------------------------------------------------ een hele beurt

## A whole turn per band through the real strips: the first animal goes by
## itself, the child chooses the others — and after every one "what does the
## photo cost now?" — they walk into the booth, and when it is full the money:
## the right handful of coins — the photo and one star.
func test_een_beurt_per_band() -> void:
	for geval in [[2, 3, 2], [4, 4, 3], [8, 5, 4]]:
		var n: int = geval[0]
		var band: int = geval[1]
		var aantal: int = geval[2]
		_op()
		_wereld(n, band)
		var sterren := int(State.s["sterren"])
		waar(Games.start(SPEL), "band %d: het spel start" % band)
		_spel().zet_aantal(aantal)
		gelijk(int(_stand().get("aantal", 0)), aantal, "band %d: %d dieren op deze foto" % [band, aantal])
		var prijs := Beurt.prijs(n, band, 2, aantal)
		gelijk(_prijs_nu(), prijs, "band %d: de prijs hoort bij %d dieren" % [band, aantal])
		gelijk(str(_stand().get("stap", "")), "kies","band %d: eerst kiezen wie er op de foto gaat" % band)
		gelijk(_kaart_tekst("Kolom/Regel"), "📸 " + Beurt.T_KIES, "band %d: de vraag" % band)
		var eerste := str((_stand().get("dieren", []) as Array)[0])
		waar(not _dieren_op_de_strook().has(eerste), "band %d: het eerste dier gaat vanzelf" % band)
		gelijk(_dieren_op_de_strook().size(), mini(n, Beurt.MAX_DIEREN) - 1, "band %d: de anderen op de strook" % band)
		waar(not _strook().has("Kklaar"), "band %d: geen Klaar: het hokje is vol als het vol is" % band)
		# the screen: two frames, each with the price per animal under it
		var sch := _scherm()
		waar(sch != null, "band %d: het scherm van het hokje staat groot in beeld" % band)
		if sch != null:
			gelijk(sch.vakken, 2, "band %d: twee vakjes" % band)
			gelijk(sch.prijs, prijs, "band %d: de prijs per dier staat eronder" % band)
		var gekozen: Array[String] = [eerste]
		for i in aantal - 1:
			var vrij := _dieren_op_de_strook()
			if vrij.is_empty():
				fout("band %d: geen dier meer op de strook" % band)
				break
			gekozen.append(vrij[0])
			_druk("Kd_" + vrij[0])
			waar(not _dieren_op_de_strook().has(vrij[0]), "band %d: wie gekozen is, gaat van de strook" % band)
			var d = World.dier(vrij[0])
			waar(d != null and d.kamer == KAMER, "band %d: het dier loopt naar het hokje" % band)
			gelijk(str(_stand().get("dieren", [])), str(gekozen), "band %d: de keuze is bewaard" % band)
			gelijk(str(_stand().get("stap", "")), "som", "band %d: na elk dier een som" % band)
			await _wacht(Spel.SOM_S + MARGE)
			# everybody inside, then: what does the photo cost now?
			for j in gekozen.size():
				var dier = World.dier(gekozen[j])
				var plek: Vector2 = Spel.PLEKKEN[j]
				waar(dier != null and dier.kamer == KAMER and Vector2(dier.x, dier.z).distance_to(plek) <= 3.0,
					"band %d: %s staat bij het hokje" % [band, gekozen[j]])
				waar(World.verstopt(gekozen[j]), "band %d: %s zit in het hokje" % [band, gekozen[j]])
			sch = _scherm()
			if sch != null:
				gelijk(sch.dieren.size(), gekozen.size(), "band %d: %d dieren op het scherm" % [band, gekozen.size()])
				gelijk(sch.vakken, gekozen.size(), "band %d: een vakje per dier" % band)
			gelijk(_kaart_tekst("Kolom/Regel"), "💶 " + Beurt.T_SOM, "band %d: wat kost de foto nu" % band)
			gelijk(_kaart_tekst("Kolom/Rij/Som"), Beurt.som(gekozen.size(), prijs, band), "band %d: de som" % band)
			var nu := gekozen.size() * prijs
			gelijk(_strook().size(), 4, "band %d: vier bedragen" % band)
			waar(_strook().has("Kn%d" % nu), "band %d: het goede bedrag staat erbij (%s)" % [band, str(_strook())])
			_druk("Kn%d" % nu)
			await _wacht(Spel.SOM_S + MARGE)
			if gekozen.size() < aantal:
				gelijk(str(_stand().get("stap", "")), "kies", "band %d: er kan er nog één bij" % band)
		# full: the money, four handfuls of coins and notes
		var goed := aantal * prijs
		gelijk(str(_stand().get("stap", "")), "betaal", "band %d: het hokje is vol, nu het geld" % band)
		gelijk(_kaart_tekst("Kolom/Regel"), "💶 " + Beurt.T_BETAAL, "band %d: welk geld erin gaat" % band)
		gelijk(_kaart_tekst("Kolom/Rij/Som"), Beurt.euro(goed), "band %d: het bedrag" % band)
		waar(_strook().size() in [3, 4], "band %d: vier handjes geld (drie brede)" % band)
		waar(_strook().has("Kg%d" % goed), "band %d: het goede geld staat erbij (%s)" % [band, str(_strook())])
		gelijk(int(State.s["sterren"]), sterren, "band %d: nog geen ster voor het betalen" % band)
		# the shutter comes after the countdown (3 × TEL_S), so listen to the
		# band itself until then
		var gehoord: Array[String] = []
		var hoor := func(naam: String) -> void: gehoord.append(naam)
		var was := [Snd._wakker, Snd._uit]
		Snd._wakker = true
		Snd._uit = false
		Snd.gespeeld.connect(hoor)
		_druk("Kg%d" % goed)
		gelijk(str(_stand().get("stap", "")), "af", "band %d: betaald" % band)
		gelijk(int(State.s["sterren"]), sterren + 1, "band %d: één ster voor het meedoen" % band)
		await _wacht(3.0 * Spel.TEL_S + MARGE)
		Snd.gespeeld.disconnect(hoor)
		Snd._wakker = bool(was[0])
		Snd._uit = bool(was[1])
		waar(gehoord.has("klik"), "band %d: de sluiter klikt (%s)" % [band, str(gehoord)])
		sch = _scherm()
		waar(sch != null and sch.foto, "band %d: het scherm is nu de foto" % band)
		gelijk(_kaart_tekst("Kolom/Regel"), "✨ " + Beurt.T_AF, "band %d: de slotzin" % band)
		gelijk(_kaart_tekst("Kolom/Rij/Vak"), Beurt.euro(goed), "band %d: met het bedrag erin" % band)
		gelijk(int(_stand().get("missers", -1)), 0, "band %d: geen missers" % band)
		_af()

## Never one animal, never more than the booth takes: the first goes by
## itself, a pick is always followed by its sum (a second pick before it is
## answered does nothing), and a full booth goes to the money.
func test_vier_dieren_en_nooit_een() -> void:
	_op()
	_wereld(6, 0)
	waar(Games.start(SPEL), "het spel start")
	var spel := _spel()
	spel.zet_aantal(4)
	gelijk((_stand().get("dieren", []) as Array).size(), 1, "het eerste dier gaat vanzelf")
	var vrij := _dieren_op_de_strook()
	gelijk(vrij.size(), 3, "drie anderen op de strook")
	_druk("Kd_" + vrij[0])
	gelijk(str(_stand().get("stap", "")), "som", "na het dier eerst de som")
	spel.kies_dier(vrij[1])
	gelijk((_stand().get("dieren", []) as Array).size(), 2, "zonder antwoord komt er niemand bij")
	await _wacht(Spel.SOM_S + MARGE)
	var prijs := _prijs_nu()
	for i in 2:
		_druk("Kn%d" % ((_stand()["dieren"] as Array).size() * prijs))
		await _wacht(Spel.SOM_S + MARGE)
		gelijk(str(_stand().get("stap", "")), "kies", "er kan er nog één bij")
		_druk("Kd_" + _dieren_op_de_strook()[0])
		await _wacht(Spel.SOM_S + MARGE)
	gelijk((_stand().get("dieren", []) as Array).size(), Beurt.MAX_DIEREN, "vier op de foto")
	_druk("Kn%d" % (Beurt.MAX_DIEREN * prijs))
	await _wacht(Spel.SOM_S + MARGE)
	gelijk(str(_stand().get("stap", "")), "betaal", "vier dieren: het hokje is vol, nu het geld")
	spel.kies_dier(vrij[2])
	gelijk((_stand().get("dieren", []) as Array).size(), Beurt.MAX_DIEREN, "er past er niet nog één in")
	_af()

## A wrong amount sends them out of the booth, as in every shop of the street:
## the card goes, they sulk and walk away, the game closes, nothing is taken.
## A tap on the booth brings the same animals and the same four amounts back.
func test_verkeerd_geld_stuurt_ze_weg() -> void:
	_op()
	_wereld(4, 4)
	var sterren := int(State.s["sterren"])
	waar(Games.start(SPEL), "het hokje start")
	var gekozen := await _kies_er(3)
	gelijk(str(_stand().get("stap", "")), "som", "nu het geld")
	for id in gekozen:
		waar(World.verstopt(id), "%s zit in het hokje" % id)
	var voor := _strook()
	var goed := 3 * _prijs_nu()
	var fout_k := _foute_keuze(goed)
	waar(not fout_k.is_empty(), "er staat een verkeerd bedrag op de strook")
	# straight from the signal: `Snd.gehoord()` keeps only the last 32 sounds,
	# and in the whole suite it is full long before this
	var nu_gehoord: Array[String] = []
	var was := _luister_aan(nu_gehoord)
	_druk(fout_k)
	_luister_uit(was)
	# out of the booth first, before they sulk and walk away
	for i in gekozen.size():
		var d = World.dier(gekozen[i])
		waar(not World.verstopt(gekozen[i]), "%s komt eerst het hokje uit" % gekozen[i])
		waar(World.dieren(KAMER).has(d), "%s staat weer in de winkelstraat" % gekozen[i])
		waar(d != null and Vector2(d.x, d.z).distance_to(Spel.PLEKKEN[i]) <= 3.0,
			"%s staat nog voor het hokje" % gekozen[i])
	var sch := _scherm()
	waar(sch != null and sch.dieren.is_empty(), "het scherm laat ze gaan")
	var eigen := "%s_sip" % Snd.soort_van(gekozen[0])
	waar(nu_gehoord.has(eigen), "het eerste dier zegt het met zijn eigen sip geluidje (%s)" % str(nu_gehoord))
	waar(_knoop(KAART) == null and _knoop(STROOK) == null, "de kaart en de strook zijn meteen weg")
	gelijk(int(_stand().get("weg", 0)), 1, "ze moeten het hokje uit")
	gelijk(str(_stand().get("stap", "")), "som", "de vraag blijft staan")
	gelijk(int(_stand().get("missers", 0)), 1, "de misser is geteld")
	for id in gekozen:
		waar(is_sip(id), "%s is teleurgesteld" % id)
	waar(_knoop(WEG) != null, "met 😞 Dat klopt niet")
	gelijk(Games.actief(), SPEL, "het spel loopt nog: ze moeten nog weglopen")
	for id in Hits.lijst():
		var s = Hits.spot(id)
		if s != null and s.door == SPEL:
			waar(str(id) == WEG or str(id) == SCHERM, "na de misser staat er niets anders (%s)" % id)
	await _wacht(Spel.SIP_S + Spel.WEG_WACHT + 0.8)
	gelijk(Games.actief(), "", "weg: het spel is dicht")
	for i in gekozen.size():
		var d = World.dier(gekozen[i])
		var buiten: Vector2 = Spel.BUITEN[i]
		waar(d != null and Vector2(d.x, d.z).distance_to(buiten) <= 3.0, "%s staat weg van het hokje" % gekozen[i])
	gelijk(int(State.s["sterren"]), sterren, "een misser kost niets")
	Games.hersteek()
	waar(Hits.spot("spel_foto") != null, "de knop van het fotohokje is er weer")
	waar(Games.start(SPEL), "terug naar het hokje")
	await _wacht(Spel.SOM_S + MARGE)
	gelijk(int(_stand().get("weg", 1)), 0, "ze zijn er weer")
	gelijk(str(_stand().get("dieren", [])), str(gekozen), "dezelfde dieren")
	gelijk(str(_stand().get("stap", "")), "som", "dezelfde vraag")
	gelijk(str(_strook()), str(voor), "met dezelfde vier bedragen in dezelfde volgorde")
	for i in gekozen.size():
		var d = World.dier(gekozen[i])
		waar(d != null and Vector2(d.x, d.z).distance_to(Spel.PLEKKEN[i]) <= 3.0, "%s staat weer bij het hokje" % gekozen[i])
		waar(World.verstopt(gekozen[i]), "%s zit weer in het hokje" % gekozen[i])
	await _betaal_goed(goed)
	gelijk(str(_stand().get("stap", "")), "af", "nu goed betaald")
	gelijk(int(State.s["sterren"]), sterren + 1, "de ster komt voor het meedoen")
	_af()

## A reload in the middle of choosing keeps who is on the photo and how many go
## on it; floats from the JSON are numbers again; the next day is a new photo.
func test_herladen_hervat_de_beurt() -> void:
	_op()
	_wereld(4, 4)
	waar(Games.start(SPEL), "het spel start")
	_spel().zet_aantal(3)
	var eerste := str((_stand().get("dieren", []) as Array)[0])
	Games.stop()
	gelijk(str(_stand().get("dieren", [])), str([eerste]), "het eerste dier is bewaard")
	waar(Games.start(SPEL), "opnieuw gestart")
	gelijk(str(_stand().get("stap", "")), "kies", "verder met kiezen")
	gelijk(int(_stand().get("aantal", 0)), 3, "en er gaan er nog steeds drie op")
	waar(not _dieren_op_de_strook().has(eerste), "wie al op de foto staat, staat niet meer op de strook")
	await _wacht(Spel.STAP_IN_S + MARGE)
	var sch := _scherm()
	waar(sch != null and sch.dieren.size() == 1, "en staat weer op het scherm, in het hokje")
	var st: Dictionary = State.spel_data(SPEL)["stand"]
	st["missers"] = 0.0
	st["N"] = 4.0
	st["aantal"] = 3.0
	st["prijs"] = float(Beurt.prijs(4, 4, 2, 3))
	Games.stop()
	waar(Games.start(SPEL), "na een JSON-ronde")
	gelijk(typeof(_stand()["missers"]), TYPE_INT, "missers is weer een geheel getal")
	gelijk(typeof(_stand()["aantal"]), TYPE_INT, "aantal is weer een geheel getal")
	gelijk(str(_stand().get("dieren", [])), str([eerste]), "de keuze is er nog")
	Games.stop()
	State.s["dag"] = 3
	waar(Games.start(SPEL), "de volgende dag")
	gelijk((_stand().get("dieren", []) as Array).size(), 1, "een nieuwe foto begint met één dier")
	gelijk(int(_stand().get("dag", 0)), 3, "van vandaag")
	_af()

## One animal with a bed: the booth says there are too few guests and closes.
func test_te_weinig_gasten() -> void:
	_op()
	_wereld(2, 0, 2, 1)
	waar(Games.start(SPEL), "het spel start")
	waar(_knoop(LEEG) != null, "het wolkje zegt dat er te weinig gasten zijn")
	await _wacht(Spel.LEEG_S + MARGE)
	gelijk(Games.actief(), "", "en het spel sluit zichzelf")
	_af()

# ---------------------------------------------------------- in het hokje

## Listen to the band itself (the suite runs it asleep): every sound that
## starts lands in `uit`, until `_luister_uit`.  The throttles of the world
## sounds asked for here are cleared, so an earlier test cannot swallow them.
func _luister_aan(uit: Array[String]) -> Dictionary:
	var hoor := func(naam: String) -> void: uit.append(naam)
	var was := {"wakker": Snd._wakker, "uit": Snd._uit, "hoor": hoor}
	Snd._wakker = true
	Snd._uit = false
	for naam in ["zwiep", "klik"]:
		Snd._laatst.erase(naam)
	Snd.gespeeld.connect(hoor)
	return was

func _luister_uit(was: Dictionary) -> void:
	Snd.gespeeld.disconnect(was["hoor"])
	Snd._wakker = bool(was["wakker"])
	Snd._uit = bool(was["uit"])

## One `naam=waarde` field of a probe line ("" when it is empty or missing).
func _probe_veld(regel: String, naam: String) -> String:
	for deel in regel.split(" "):
		if deel.begins_with(naam + "="):
			return deel.trim_prefix(naam + "=")
	return ""

## Chosen, the animal walks to its place, looks at the booth and steps in
## through the curtain with a swish: gone from the street — the arcade no
## longer lists it, so nothing of it is drawn and no button steps aside for it
## — and on the booth's screen.  The probe line says who is inside.
func test_een_dier_stapt_het_hokje_in() -> void:
	_op()
	_wereld(4, 4)
	var gehoord: Array[String] = []
	var was := _luister_aan(gehoord)
	# the first animal of the photo goes by itself
	waar(Games.start(SPEL), "het spel start")
	var eerste := str((_stand().get("dieren", []) as Array)[0])
	var d = World.dier(eerste)
	waar(d != null and d.kamer == KAMER and Vector2(d.x, d.z).distance_to(Spel.PLEKKEN[0]) <= 3.0,
		"het dier staat bij het hokje")
	waar(not World.verstopt(eerste), "eerst staat het nog voor het hokje")
	var sch := _scherm()
	waar(sch != null and sch.dieren.is_empty(), "en staat het nog niet op het scherm")
	await _wacht(Spel.STAP_IN_S + MARGE)
	_luister_uit(was)
	waar(World.verstopt(eerste), "dan stapt het het hokje in")
	waar(not World.dieren(KAMER).has(World.dier(eerste)), "de winkelstraat laat het niet meer zien")
	waar(World.dier(eerste) != null and World.dier(eerste).kamer == KAMER, "maar het is er nog wel")
	waar(gehoord.has("zwiep"), "met een zwiep door het gordijn (%s)" % str(gehoord))
	sch = _scherm()
	waar(sch != null and str(sch.dieren) == str([eerste]), "het scherm laat het binnen zien")
	waar(sch != null and sch.binnen().has(eerste), "en het is helemaal binnen")
	gelijk(str(_stand().get("stap", "")), "kies", "er wordt nog gekozen")
	var spel := _spel()
	var regel: String = spel.probe_regel() if spel != null else ""
	waar(regel.begins_with("[probe] foto ") and regel.contains(" binnen=%s " % eerste)
		and regel.contains(" tel=0") and regel.contains(" foto=0"), "de probe-regel: %s" % regel)
	_af()

## The right amount: the screen counts down 3, 2, 1 with a tick for every
## digit and then the shutter clicks — in that order — and the photo is taken
## while they are still inside; the photo develops, and they come out of the
## booth, happy, with 😍.  Then the game closes by itself.
func test_aftellen_klik_en_weer_naar_buiten() -> void:
	_op()
	_wereld(4, 4)
	waar(Games.start(SPEL), "het spel start")
	var gekozen := await _kies_er(2)
	gelijk(str(_stand().get("stap", "")), "som", "nu wat de foto kost")
	for id in gekozen:
		waar(World.verstopt(id), "%s zit in het hokje" % id)
	var goed := 2 * _prijs_nu()
	var gehoord: Array[String] = []
	var was := _luister_aan(gehoord)
	await _betaal_goed(goed)
	var sch := _scherm()
	gelijk(sch.tel_getal if sch != null else -1, 3, "meteen een 3 op het scherm")
	var spel := _spel()
	var regel: String = spel.probe_regel() if spel != null else ""
	waar(regel.contains(" tel=3") and regel.contains(" foto=0"), "de probe-regel telt mee: %s" % regel)
	# the shutter at 3 × TEL_S, out of the booth ONTWIKKEL_S later: in between,
	# with MARGE on either side
	await _wacht(3.0 * Spel.TEL_S + MARGE)
	sch = _scherm()
	waar(sch != null and sch.foto, "de foto is genomen")
	gelijk(sch.tel_getal if sch != null else -1, 0, "na het aftellen staat er geen cijfer meer")
	var na_munt := gehoord.slice(maxi(0, gehoord.find("munt")))
	var tik_klik := na_munt.filter(func(naam: String) -> bool: return naam == "tik" or naam == "klik")
	waar(gehoord.has("munt"), "het geld valt erin (%s)" % str(gehoord))
	gelijk(str(tik_klik), str(["tik", "tik", "tik", "klik"]), "drie tikken, dan de sluiter (%s)" % str(gehoord))
	for id in gekozen:
		waar(World.verstopt(id), "%s zit nog in het hokje als de foto genomen wordt" % id)
	regel = spel.probe_regel() if spel != null else ""
	waar(regel.contains(" tel=0") and regel.contains(" foto=1"), "de probe-regel ziet de foto: %s" % regel)
	var binnen := _probe_veld(regel, "binnen").split(",")
	binnen.sort()
	var verwacht := PackedStringArray(gekozen)
	verwacht.sort()
	gelijk(binnen, verwacht, "de probe-regel zegt wie er binnen zit: %s" % regel)
	await _wacht(Spel.ONTWIKKEL_S + MARGE)
	_luister_uit(was)
	waar(gehoord.has("tover"), "de foto is klaar (%s)" % str(gehoord))
	for id in gekozen:
		var d = World.dier(id)
		waar(not World.verstopt(id), "%s komt weer naar buiten" % id)
		waar(World.dieren(KAMER).has(d), "%s staat weer in de winkelstraat" % id)
		waar(d != null and (str(d.staat) == "blij" or str(d.pose) in ["blijA", "blijB"]),
			"%s is blij (%s, %s)" % [id, str(d.staat) if d != null else "", str(d.pose) if d != null else ""])
	waar(_knoop("ft_blij") != null, "met 😍 mooi!")
	regel = spel.probe_regel() if spel != null and is_instance_valid(spel) else ""
	gelijk(_probe_veld(regel, "binnen"), "", "buiten zit er niemand meer binnen: %s" % regel)
	gelijk(Games.actief(), SPEL, "het spel loopt nog even")
	await _wacht(Spel.AF_S + MARGE)
	gelijk(Games.actief(), "", "en dan sluit het vanzelf")
	_af()

## Whatever stops the game, nobody stays inside the booth — and one who was
## just about to step in does not step in after it.
func test_stoppen_haalt_iedereen_uit_het_hokje() -> void:
	_op()
	_wereld(4, 4)
	waar(Games.start(SPEL), "het spel start")
	var gekozen := await _kies_er(3)
	for id in gekozen:
		waar(World.verstopt(id), "%s zit in het hokje" % id)
	Games.stop()
	for id in gekozen:
		waar(not World.verstopt(id), "%s staat na het stoppen weer buiten" % id)
		waar(World.dieren(KAMER).has(World.dier(id)), "%s is weer te zien" % id)
	State.s["dag"] = 3                 # a new photo
	waar(Games.start(SPEL), "opnieuw")
	var eerste := _dieren_op_de_strook()[0]
	_druk("Kd_" + eerste)
	Games.stop()
	await _wacht(Spel.STAP_IN_S + MARGE)
	waar(not World.verstopt(eerste), "wie bijna instapte, stapt na het stoppen niet meer in")
	_af()

## While the money question waits the animals sit inside.  One the hotel
## shows again (a new day: `World.zet_dag`) steps back in where he stands,
## unseen — the photo is never taken with him outside — and one who sits
## inside is left alone, wherever he stands: nobody walks him anywhere.
func test_wie_binnen_zit_blijft_binnen() -> void:
	_op()
	_wereld(4, 4)
	waar(Games.start(SPEL), "het spel start")
	var gekozen := await _kies_er(2)
	gelijk(str(_stand().get("stap", "")), "som", "nu het geld")
	for id in gekozen:
		waar(World.verstopt(id), "%s zit in het hokje" % id)
	# the first: shown by the hotel while he stands at his place
	World.zet_dag(int(State.s["dag"]))
	waar(not World.verstopt(gekozen[0]), "de nieuwe dag haalt iedereen tevoorschijn")
	# the second: hidden again, but put somewhere else in the arcade
	World.verstop(gekozen[1], true)
	var plek: Vector2 = Spel.PLEKKEN[1]
	var ergens := Vector2(plek.x - 20.0, plek.y + 30.0)
	World.zet(gekozen[1], KAMER, ergens.x, ergens.y)
	waar(World.verstopt(gekozen[1]), "verzet in dezelfde kamer: nog verstopt")
	await _wacht(2.0 * Spel.BLIJF_S + MARGE)
	gelijk(Games.actief(), SPEL, "het spel loopt nog")
	waar(World.verstopt(gekozen[0]), "%s stapt weer in, zonder dat iemand het ziet" % gekozen[0])
	var d = World.dier(gekozen[0])
	waar(d != null and Vector2(d.x, d.z).distance_to(Spel.PLEKKEN[0]) <= 3.0, "%s op zijn plek voor het hokje" % gekozen[0])
	var e = World.dier(gekozen[1])
	waar(World.verstopt(gekozen[1]), "%s blijft verstopt" % gekozen[1])
	waar(e != null and Vector2(e.x, e.z).distance_to(ergens) < 0.5,
		"en niemand stuurt hem ergens heen (%s)" % (str(Vector2(e.x, e.z)) if e != null else "-"))
	var sch := _scherm()
	waar(sch != null and sch.dieren.size() == 2, "het scherm heeft ze nog allebei")
	gelijk(_kaart_tekst("Kolom/Regel"), "💶 " + Beurt.T_SOM, "de vraag staat er nog")
	_af()

## A reload while the money is asked: everybody walks back, steps in again
## and is on the screen again — and only then the same question comes back.
func test_herladen_bij_het_geld_stapt_iedereen_weer_in() -> void:
	_op()
	_wereld(4, 4)
	waar(Games.start(SPEL), "het spel start")
	var gekozen := await _kies_er(3)
	gelijk(str(_stand().get("stap", "")), "som", "bij het geld")
	var voor := _strook()
	Games.stop()
	waar(Games.start(SPEL), "opnieuw gestart")
	gelijk(str(_stand().get("stap", "")), "som", "nog steeds het geld")
	waar(_knoop(KAART) == null, "de vraag wacht tot ze weer binnen zitten")
	var sch := _scherm()
	waar(sch != null and sch.dieren.is_empty(), "het scherm begint leeg")
	await _wacht(Spel.SOM_S + MARGE)
	for i in gekozen.size():
		var d = World.dier(gekozen[i])
		waar(World.verstopt(gekozen[i]), "%s zit weer in het hokje" % gekozen[i])
		waar(d != null and Vector2(d.x, d.z).distance_to(Spel.PLEKKEN[i]) <= 3.0,
			"%s op zijn plek voor het hokje" % gekozen[i])
	sch = _scherm()
	var op_scherm: Array = sch.dieren.duplicate() if sch != null else []
	op_scherm.sort()
	var verwacht: Array = gekozen.duplicate()
	verwacht.sort()
	gelijk(str(op_scherm), str(verwacht), "ze staan allemaal weer op het scherm")
	gelijk(_kaart_tekst("Kolom/Regel"), "💶 " + Beurt.T_SOM, "de vraag staat er weer")
	gelijk(str(_strook()), str(voor), "met dezelfde vier bedragen")
	_af()

# ------------------------------------------------------------- het hokje

## The booth is the fifth in the row along the back wall: as deep as the
## stalls, on none of them, inside the arcade.  The places of its animals and
## their way out lie on no stall, counter or pot, and no walk to them — from
## the stairs, out, and back — goes through one; no stroll between two wander
## places goes through the booth.
func test_het_hokje_staat_in_de_rij() -> void:
	var r := Rooms.get_kamer(KAMER)
	var voeten := {}
	for stuk in r.decor:
		voeten[str(stuk["n"])] = _voet_van(stuk)
	waar(voeten.has(HOKJE), "het fotohokje staat in de winkelstraat")
	var hokje: Rect2 = voeten.get(HOKJE, Rect2())
	waar(hokje.position.x >= 0.0 and hokje.position.y >= 0.0 and hokje.end.x <= r.w
		and hokje.end.y <= r.d, "binnen de kamer (%s)" % str(hokje))
	for stuk in r.decor:
		if str(stuk["n"]) == HOKJE:
			gelijk(float(stuk["z"]), 12.0, "in dezelfde rij als de kraampjes")
			continue
		waar(not voeten[str(stuk["n"])].grow(-0.5).intersects(hokje),
			"%s staat niet op het hokje" % stuk["n"])
	var deur := Vector2(float(r.deur_punten["receptie"]["ix"]), float(r.deur_punten["receptie"]["iz"]))
	var lopen: Array = []
	for i in Spel.PLEKKEN.size():
		var plek: Vector2 = Spel.PLEKKEN[i]
		var buiten: Vector2 = Spel.BUITEN[i]
		lopen.append([deur, plek, "naar plek %d" % i])
		lopen.append([plek, buiten, "plek %d het hokje uit" % i])
		lopen.append([buiten, deur, "plek %d terug naar de trap" % i])
		for naam in voeten:
			waar(not voeten[naam].grow(2.0).has_point(plek), "plek %d staat niet in %s" % [i, naam])
			waar(not voeten[naam].has_point(buiten), "buiten %d staat niet in %s" % [i, naam])
		waar(plek.y > hokje.end.y, "plek %d staat vóór het hokje" % i)
		waar(Rooms._in_mijd(r, plek.x, plek.y, 0.0), "plek %d is geen loop- of meubelplek" % i)
	for l in lopen:
		for naam in voeten:
			# the legs of the real walk (`World.looppad`), not a straight line: since
			# 2026-12-29 a second row of stalls stands free in the room, between the
			# lift and the floor in front (`games/kraam/test_kraam.gd` says why)
			waar(not _loop_snijdt(voeten[naam], l[0], l[1]), "%s (%s -> %s) gaat niet door %s"
				% [l[2], str(l[0]), str(l[1]), naam])
	var dwaal: Array = []
	for p in r.plekken:
		dwaal.append(Vector2(p[0], p[1]))
	for a in dwaal + [deur]:
		for b in dwaal:
			waar(not _loop_snijdt(hokje, a, b), "de wandeling %s -> %s gaat niet door het hokje" % [str(a), str(b)])

func _voet_van(stuk: Dictionary) -> Rect2:
	var vox: Array = Art.model(str(stuk["n"]))
	if vox.is_empty():
		return Rect2()
	var x0 := INF
	var x1 := -INF
	var z0 := INF
	var z1 := -INF
	for v in vox:
		x0 = minf(x0, float(v["x"]))
		x1 = maxf(x1, float(v["x"]))
		z0 = minf(z0, float(v["z"]))
		z1 = maxf(z1, float(v["z"]))
	return Rect2(float(stuk["x"]) + x0, float(stuk["z"]) + z0, x1 - x0 + 1.0, z1 - z0 + 1.0)

# ------------------------------------------------------- op vier schermen

## The real shell on the four screens, choosing, paying and paying wrong: every
## element of the game is inside the frame and finds a real place; the big
## screen lies inside the frame and above the maths bar, clear of the card and
## its strip and of the places of the animals at the booth — also on a phone on
## its side, where the band over them is lower than the smallest screen — with
## price tags as large as on the smallest screen at least.  Once the money
## question is up it keeps its size: a wrong amount lets the maths bar go and
## the room grows, and the screen does not grow along (and the animals that
## come out are never behind it).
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
		waar(Games.start(SPEL), "%s: het spel start" % str(maat))
		for _f in 4:
			await boom.process_frame
		var kader: Control = shell.get_node("Scherm/Kolom/Middenrij/Kaderdoos/Kader")
		_keur(kader.size, "%s kiezen" % str(maat))
		_keur_scherm("%s kiezen" % str(maat))
		var gekozen := await _kies_er(3)
		for _f in 4:
			await boom.process_frame
		_keur(kader.size, "%s wat kost het" % str(maat))
		gelijk(_strook().size(), 4, "%s: vier bedragen op de strook" % str(maat))
		_keur_scherm("%s wat kost het" % str(maat))
		# right: the money, four handfuls of coins and notes
		var goed := 3 * _prijs_nu()
		_druk("Kn%d" % goed)
		await _wacht(Spel.SOM_S + MARGE)
		for _f in 4:
			await boom.process_frame
		gelijk(str(_stand().get("stap", "")), "betaal", "%s: nu het geld" % str(maat))
		_keur(kader.size, "%s betalen" % str(maat))
		gelijk(_strook().size(), 4, "%s: vier handjes geld op de strook" % str(maat))
		var b := _keur_scherm("%s betalen" % str(maat))
		# a wrong amount: the card goes, the maths bar lets go, they come out
		_druk(_foute_keuze(goed))
		for _f in 4:
			await boom.process_frame
		gelijk(Games.actief(), SPEL, "%s: ze moeten nog weglopen" % str(maat))
		var na := _keur_scherm("%s fout" % str(maat))
		waar(na.size.is_equal_approx(b.size),
			"%s: het scherm houdt zijn maat (%s -> %s)" % [str(maat), str(b.size), str(na.size)])
		for id in gekozen:
			var dier := World.vlak_van_dier(id)
			waar(dier.size.x > 0.0, "%s: %s staat weer in beeld" % [str(maat), id])
			var snij := na.intersection(dier)
			waar(snij.size.x <= 0.5 or snij.size.y <= 0.5,
				"%s: %s staat niet achter het scherm (%s, %s)" % [str(maat), id, str(na), str(dier)])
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

## The booth's screen on this frame: inside it and above the maths bar, clear
## of the card and its strip and of the four places at the booth (an animal is
## about 28 voxels long, 16 deep and 26 high), with price tags no smaller than
## on the smallest screen.  Its rectangle.
func _keur_scherm(wat: String) -> Rect2:
	var dbg := Hits.debug()
	waar(dbg.has(SCHERM), "%s: het scherm van het hokje staat er" % wat)
	if not dbg.has(SCHERM):
		return Rect2()
	var b: Rect2 = dbg[SCHERM]["rect"]
	var kader := World.kader_rect().size
	waar(b.position.x >= -0.01 and b.position.y >= -0.01 and b.end.x <= kader.x + 0.01
		and b.end.y <= kader.y + 0.01, "%s: het scherm in het kader (%s)" % [wat, str(b)])
	if Ui.balk_aan():
		waar(b.end.y <= Ui.balk_rect().position.y + 0.5,
			"%s: het scherm boven de rekenbalk (%s, %s)" % [wat, str(b), str(Ui.balk_rect())])
	for id in [KAART, STROOK]:
		if dbg.has(id):
			var andere: Rect2 = dbg[id]["rect"]
			var snij := b.intersection(andere)
			waar(snij.size.x <= 0.5 or snij.size.y <= 0.5,
				"%s: het scherm ligt niet over %s (%s, %s)" % [wat, id, str(b), str(andere)])
	var plekken := Rect2()
	var eerste := true
	for p in Spel.PLEKKEN:
		for hoek in [Vector3(-14, 0, -8), Vector3(14, 0, -8), Vector3(-14, 0, 8),
				Vector3(14, 0, 8), Vector3(-14, 26, 0), Vector3(14, 26, 0)]:
			var q: Vector2 = World.mik_punt(p.x + hoek.x, p.y + hoek.z, hoek.y)
			plekken = Rect2(q, Vector2.ZERO) if eerste else plekken.expand(q)
			eerste = false
	var over := b.intersection(plekken)
	waar(over.size.x <= 0.5 or over.size.y <= 0.5,
		"%s: het scherm ligt niet over de plekken van de dieren (%s, %s)" % [wat, str(b), str(plekken)])
	var sch := _scherm()
	var kaartje: Rect2 = sch.prijs_rect(0) if sch != null else Rect2()
	if kaartje.size.x > 0.0:
		waar(kaartje.size.y >= FotoScherm.LABEL * Spel.SCHERM_MIN - 0.01,
			"%s: de prijskaartjes blijven leesbaar (%.1f hoog)" % [wat, kaartje.size.y])
	return b

## Every spot of the game: inside the frame, never `krap`, and a real tap target.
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
		waar(not bool(d["krap"]), "%s: %s vond een echte plek" % [wat, id])
		waar(r.position.x >= -0.01 and r.position.y >= -0.01
			and r.end.x <= kader.x + 0.01 and r.end.y <= kader.y + 0.01,
			"%s: %s staat binnen het kader (%s)" % [wat, id, str(r)])
		if spot.kind == "tag" or int(d["laag"]) == Hits.Laag.VAST:
			continue
		waar(r.size.x >= 44.0 and r.size.y >= 44.0, "%s: %s is een tikdoel" % [wat, id])
	waar(eigen >= 2, "%s: het spel staat op het scherm (%d)" % [wat, eigen])

# ------------------------------------------- R2: een misser blijft staan
# The owner (2026-10-08): "het moet niet mogelijk zijn om rekenen over te
# slaan".  A money question that had a miss comes back UNCHANGED after every
# exit — also when a new day begins, a guest arrives (N) or the band moves.
# Before 2026-10-09 each of these threw the turn away: a new photo, a new price
# (red log: tmp/log/r2-rood-foto.log).  The booth has no animal of the turn on
# the game bar (`ctx.speelt("")`), so there is no switch to close here.

## The price per animal of the running turn, as the game has it.
func _prijs_nu() -> int:
	var spel := _spel()
	return int(spel.opzet().get("prijs", 0)) if spel != null else 0

## Choose until the first money question is on screen, the way the turn leads
## there (an animal at a time; "Klaar" from the second one on, where it exists).
func _naar_de_geldvraag() -> void:
	for _i in 6:
		if str(_stand().get("stap", "")) != "kies":
			break
		if _strook().has("Kklaar") and (_stand().get("dieren", []) as Array).size() >= 2:
			_druk("Kklaar")
			continue
		var vrij := _dieren_op_de_strook()
		if vrij.is_empty():
			break
		_druk("Kd_" + vrij[0])
	await _wacht(Spel.SOM_S + MARGE)

## Into the booth, to the money, one WRONG amount, and wait until they are out
## and the game closed.  {dieren, stap, keuzes, som} of that question.
func _foto_misser() -> Dictionary:
	waar(Games.start(SPEL), "het hokje start")
	await _naar_de_geldvraag()
	var st := _stand()
	var uit := {"dieren": str(st.get("dieren", [])), "stap": str(st.get("stap", "")),
		"keuzes": str(_strook()), "som": _kaart_tekst("Kolom/Rij/Som")}
	gelijk(str(uit["stap"]), "som", "een geldvraag staat open")
	var goed := (st.get("dieren", []) as Array).size() * _prijs_nu()
	_druk(_foute_keuze(goed))
	await _wacht(Spel.SIP_S + Spel.WEG_WACHT + 0.8)
	gelijk(Games.actief(), "", "na de misser is het hokje dicht")
	gelijk(int(_stand().get("missers", 0)), 1, "de misser is bewaard")
	return uit

## Back to the booth: the same animals, the same question, the same sum and the
## same four amounts in the same order.
func _zelfde_geldvraag(voor: Dictionary, wat: String) -> void:
	Games.hersteek()
	waar(Games.start(SPEL), "terug naar het hokje (%s)" % wat)
	await _wacht(Spel.SOM_S + MARGE)
	var st := _stand()
	gelijk(str(st.get("dieren", [])), voor["dieren"], "dezelfde dieren (%s)" % wat)
	gelijk(str(st.get("stap", "")), voor["stap"], "dezelfde vraag (%s)" % wat)
	gelijk(_kaart_tekst("Kolom/Rij/Som"), voor["som"], "dezelfde som (%s)" % wat)
	gelijk(str(_strook()), voor["keuzes"], "dezelfde vier bedragen (%s)" % wat)
	gelijk(int(st.get("missers", 0)), 1, "de misser telt nog (%s)" % wat)

func test_r2_misser_blijft_na_een_nieuwe_dag() -> void:
	_op()
	_wereld(4, 4)
	var voor: Dictionary = await _foto_misser()
	Hotel.morgen()
	gelijk(int(State.s["dag"]), 3, "het is de volgende dag")
	await _zelfde_geldvraag(voor, "nieuwe dag")
	_af()

func test_r2_misser_blijft_na_een_gast_erbij() -> void:
	_op()
	_wereld(4, 4)
	var voor: Dictionary = await _foto_misser()
	var gasten: Array = State.s["gasten"]
	var g: Dictionary = State.gasten_pool()[gasten.size()]
	g["kamer"] = ""
	g["bed"] = ""
	g["waar"] = "receptie"
	gasten.append(g)
	World.sync(gasten)
	gelijk(State.n_gasten(), 5, "een gast erbij")
	await _zelfde_geldvraag(voor, "N 5")
	_af()

func test_r2_misser_blijft_na_een_andere_band() -> void:
	_op()
	_wereld(4, 4)
	var voor: Dictionary = await _foto_misser()
	# the floor down too, or the band stays at end of groep 4
	groep3()
	State.s["kunnen"] = 2
	gelijk(State.band(), 3, "de band zakt naar groep 3")
	await _zelfde_geldvraag(voor, "band 3")
	# answered right now: the photo goes on with the price it began with
	var goed := (_stand().get("dieren", []) as Array).size() * _prijs_nu()
	gelijk(_prijs_nu(), Beurt.prijs(4, 4, 2, int(_stand().get("aantal", 0))), "de prijs van de beurt zelf")
	_druk("Kn%d" % goed)
	await _wacht(Spel.SOM_S + MARGE)
	waar(str(_stand().get("stap", "")) in ["kies", "betaal"], "goed beantwoord: verder")
	_af()

# ------------------------------------------------- R1: het rekenaandeel

## Counted by the rule of 2026-10-08 (R1): an answer on a maths strip is
## "reken", choosing an animal is "spel"; the tap that opened the booth is not
## counted, the first animal goes by itself.
var _teller := {"reken": 0, "spel": 0}

func _tel(soort: String) -> void:
	_teller[soort] = int(_teller[soort]) + 1

## The owner (2026-10-08): "rekenen moet minstens 50% van de interactie zijn".
## A whole photo in groep 3, 4 and 5, a small and a large hotel, and every
## size the booth can take (two to four), through the real strips:
## reken >= spel + 1, so with the tap that opened the booth maths is still at
## least half.
func test_rekenaandeel() -> void:
	for geval in [[3, 2], [3, 3], [4, 4], [4, 6], [5, 7], [5, 8]]:
		var band: int = geval[0]
		var n: int = geval[1]
		for aantal in range(Beurt.MIN_DIEREN, mini(n, Beurt.MAX_DIEREN) + 1):
			var wat := "groep %d, %d gasten, %d op de foto" % [band, n, aantal]
			_op()
			_wereld(n, band)
			_teller = {"reken": 0, "spel": 0}
			var va_b := _va_begin()
			waar(Games.start(SPEL), "%s: start" % wat)
			_spel().zet_aantal(aantal)
			for _i in 12:
				var st := _stand()
				var stap := str(st.get("stap", ""))
				var nu := (st.get("dieren", []) as Array).size()
				if stap == "kies":
					_druk("Kd_" + _dieren_op_de_strook()[0])
					_tel("spel")
				elif stap == "som":
					_druk("Kn%d" % (nu * _prijs_nu()))
					_tel("reken")
				elif stap == "betaal":
					_druk("Kg%d" % (nu * _prijs_nu()))
					_tel("reken")
				else:
					break
				await _wacht(Spel.SOM_S + MARGE)
			gelijk(str(_stand().get("stap", "")), "af", "%s: de foto is genomen" % wat)
			gelijk((_stand().get("dieren", []) as Array).size(), aantal, "%s: zoveel op de foto" % wat)
			waar(int(_teller["reken"]) >= int(_teller["spel"]) + 1,
				"%s: rekenen %d >= spel %d + 1" % [wat, int(_teller["reken"]), int(_teller["spel"])])
			_va_eind(wat, _teller, va_b)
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

# ------------------------- raden zonder rekenen (fixronde 2026-12-13, verify golf 3)

## Verify golf 3: the right amount stood on the THIRD button of the sorted
## strip in more than 4 of 5 cards, and in groep 4 under €20 its last digit was
## on no other button.  Rule 2 now (`Beurt.spreid`): the place comes from the
## seed, the slips lie on both sides — every card a child meets (k = 2 … the
## size of the photo) over N 1..8 × day 1..60, per band: every place 10 … 45 %,
## no rule (`tests/raad.gd`) taps the amount in more than 35 % of the cards.
func test_raad_niet_op_de_strook() -> void:
	for band in [4, 5]:
		var paren: Array = []
		for n in range(1, 9):
			var pool := mini(n, Beurt.MAX_DIEREN)
			if pool < Beurt.MIN_DIEREN:
				continue
			for dag in range(1, 61):
				var k := Beurt.aantal(n, band, dag, pool)
				var p := Beurt.prijs(n, band, dag, k)
				for m in range(Beurt.MIN_DIEREN, k + 1):
					var g := Beurt.goed(m, p)
					paren.append([Afleiders.vier(g, Beurt.zaad(n, band, dag, m), {"min": 1, "max": 99,
						"liever": Beurt.liever(m, p), "spreid": Beurt.spreid(band)}), g])
		Raad.keur(self, "foto groep %d" % band, paren)

## The floor of groep 4 (fixronde 2026-12-13, verify golf 3: `3 × €3 = €9`
## was still asked, also `2 × €3` on the way): over N 1..8, a booth of 2 … 4,
## days 1..365 and the first three photos of a day, no card of groep 4 asks
## less than `2 × €5`, and the full photo is €12 … €40.
func test_groep4_nooit_onder_2_keer_5() -> void:
	var laagst := 999
	var laagst_vol := 999
	for n in range(1, 9):
		for pool in range(2, 5):
			for dag in range(1, 366):
				for nr in 3:
					var k := Beurt.aantal(n, 4, dag, pool, nr)
					var p := Beurt.prijs(n, 4, dag, k, nr)
					laagst = mini(laagst, Beurt.goed(Beurt.MIN_DIEREN, p))
					laagst_vol = mini(laagst_vol, Beurt.goed(k, p))
					waar(Beurt.goed(k, p) >= 12 and Beurt.goed(k, p) <= 40,
						"N %d, %d mogen, dag %d: de foto %d × €%d" % [n, pool, dag, k, p])
	gelijk(laagst, 10, "de kleinste kaart van groep 4 is 2 × €5")
	gelijk(laagst_vol, 12, "de kleinste foto van groep 4 is €12")

## A second photo on one day is another photo (fixronde 2026-12-13): the
## price and the size come from the day AND the photo's number (`nr`), while
## the first photo of a day is the one it always was (nr 0 changes nothing).
func test_een_tweede_foto_op_een_dag() -> void:
	var anders := 0
	var tel := 0
	for n in range(2, 9):
		for dag in range(1, 31):
			var k0 := Beurt.aantal(n, 4, dag, 4)
			var k1 := Beurt.aantal(n, 4, dag, 4, 1)
			gelijk(Beurt.aantal(n, 4, dag, 4, 0), k0, "nr 0 is de foto van altijd")
			gelijk(Beurt.prijs(n, 4, dag, k0, 0), Beurt.prijs(n, 4, dag, k0), "nr 0: dezelfde prijs")
			tel += 1
			if k1 != k0 or Beurt.prijs(n, 4, dag, k1, 1) != Beurt.prijs(n, 4, dag, k0):
				anders += 1
	waar(anders * 3 >= tel * 2, "de tweede foto van een dag is meestal een andere som (%d van %d)" % [anders, tel])
	# in the game: a finished photo, then the next one counts on
	_op()
	_wereld(4, 4)
	waar(Games.start(SPEL), "het hokje start")
	var st := _stand()
	gelijk(int(st.get("nr", -1)), 0, "de eerste foto van de dag")
	st["stap"] = "af"
	State.spel_data(SPEL)["stand"] = st.duplicate(true)
	Games.stop()
	Games.hersteek()
	State.spel_data(SPEL)["stand"]["stap"] = "af"
	waar(Games.start(SPEL), "een tweede foto")
	gelijk(int(_stand().get("nr", -1)), 1, "de tweede foto van de dag")
	gelijk(_prijs_nu(), Beurt.prijs(4, 4, 2, int(_stand().get("aantal", 0)), 1), "met de prijs van foto 2")
	_af()

## The upright phone (2026-12-22): the handfuls of money stand two beside each
## other, whole on one line, not three in a row at the size of a footnote.
func test_staand_is_het_geld_te_lezen() -> void:
	_op(Vector2(360, 536))
	_wereld(4, 4)
	World.naar("winkels")
	waar(Games.start(SPEL), "het hokje opent")
	await _wacht(0.4)
	waar(Ui.staand(), "staand")
	_spel().zet_aantal(2)
	await _naar_de_geldvraag()
	if str(_stand().get("stap", "")) == "som":
		_druk("Kn%d" % int(_spel()._goed()))
		await _wacht(Spel.SOM_S + MARGE)
	gelijk(str(_stand().get("stap", "")), "betaal", "nu het geld")
	var rij := _knoop("ft_kaart_keuzes").get_node("Rij") as GridContainer
	gelijk(rij.columns, 2, "twee knoppen naast elkaar")
	for k in rij.get_children():
		waar((k as Button).text.contains("💶") and not (k as Button).text.contains("\n"), "op één regel (%s)" % (k as Button).text)
		waar((k as Button).get_theme_font_size("font_size") >= 19, "leesbaar (%d)" % (k as Button).get_theme_font_size("font_size"))
	Games.stop()
	_af()

## Does the walk from `a` to `b` — every leg of the path the animals take
## (`World.looppad`) — cross the foot `vlak`?
func _loop_snijdt(vlak: Rect2, a: Vector2, b: Vector2) -> bool:
	var van := a
	for p in World.looppad(KAMER, a, b):
		var q := Vector2(p.x, p.y) if p is Vector2 else Vector2(float(p["x"]), float(p["z"]))
		if Rooms._snijdt(vlak, van, q):
			return true
		van = q
	return false
