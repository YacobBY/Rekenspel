extends Proef
## pakje — Pakje doorgeven in de muziekkamer, headless.
##
## Driven the way a child drives it: an answer is a `pressed` on a button of
## the real strip under the card.  The parcel plays in real time, quicker
## (`Spel.tempo`, the game's test hook), and in reduced motion every walk is
## a teleport.  The pure turn logic in `beurt.gd` is tested directly.

const SPEL := "pakje"
const KAMER := "muziekkamer"
const KAART := "pakje_som"
const STROOK := "pakje_som_keuzes"
const BALK := "pakje_balk"
const TIKKEN := "pakje_tikken"
const BLIJ := "pakje_blij"
const LEEG := "pakje_leeg"
const RUST_PAKJE := "rust_pakje_pakje"
const PAKJE := "pk_pakje"
const Beurt := preload("res://games/pakje/beurt.gd")
const Spel := preload("res://games/pakje/spel.gd")
const Raad := preload("res://tests/strookraad.gd")
const Modellen := preload("res://games/pakje/modellen.gd")

const SCHERMEN := [Vector2i(1024, 768), Vector2i(768, 1024), Vector2i(360, 740),
	Vector2i(740, 360)]
const TEMPO := 0.1

var _laag: Control = null
var _bewaard: Dictionary = {}
var _rust_voor := false
var _gehoord: Array[String] = []
var _hoor_was: Array = []
var _hoor_log_was: Array[String] = []

# ------------------------------------------------------------------ harnas

func _op(kader := Vector2(1000, 648)) -> void:
	_bewaard = State.s.duplicate(true)
	_rust_voor = Ui.rust_modus()
	Ui.zet_rust_modus(true)                 # a walk is a teleport: no waiting
	Spel.tempo = TEMPO
	var boom := Engine.get_main_loop() as SceneTree
	_laag = Control.new()
	_laag.size = kader
	boom.root.add_child(_laag)
	Ui.registreer_lagen(_laag, _laag, _laag, _laag, _laag)
	World.meet(Rect2(Vector2.ZERO, kader))

func _af() -> void:
	_hoor_uit()
	Games.stop()
	Spel.tempo = 1.0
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
	Rooms.herstel()
	Games.hersteek()

## `n` guests from the pool, the first `bedden` of them in a real bed (all of
## them when -1); `kunnen` lifts the adaptive cap so the band really is the
## band the test asks for.
func _wereld(n: int, band: int, dag := 2, bedden := -1) -> Array:
	State.nieuw_spel()
	State.s["taken"] = []
	# groep 3 needs the adaptive cap down too: four guests are band 4 by N
	State.s["kunnen"] = 2 if band == 3 else 5
	State.s["dag"] = dag
	var met_bed := n if bedden < 0 else bedden
	# a fresh hotel has four beds: put more down, as the check-in does
	# (undone by `Rooms.herstel()` in `_af`)
	Rooms.herstel()
	for k in State.slaapkamers():
		while State.alle_bedden().size() < met_bed and Rooms.slots(k, "bed").size() < State.MAX_BEDDEN:
			var p := State.bed_plek(k)
			if p.is_empty() or Rooms.meubel_zet(k, "bed", float(p["x"]), float(p["z"])).is_empty():
				break
	var pool := State.gasten_pool()
	var plekken := State.alle_bedden()
	var uit: Array = []
	for i in n:
		var g: Dictionary = pool[i]
		if i < met_bed and i < plekken.size():
			g["kamer"] = str(plekken[i]["kamer"])
			g["bed"] = str(plekken[i]["slot"])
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
		if band < State.BAND_MIN:
			groep3()
		gelijk(State.band(), band, "de band is %d bij %d gasten" % [band, n])
	return uit

## A day on which the turn for `n` animals in `band` plays at most `max_s`
## seconds (at the real tempo) — the tests wait for it.
func _korte_dag(n: int, band: int) -> int:
	var beste := 1
	var kort := INF
	for dag in range(1, 120):
		var t := Beurt.duur(Beurt.opzet(n, band, dag))
		if t < kort:
			kort = t
			beste = dag
	return beste

func _knoop(id: String) -> Control:
	var s = Hits.spot(id)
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

## The text on the strip's buttons, in order.
func _strook_tekst() -> Array[String]:
	var uit: Array[String] = []
	var strook := _knoop(STROOK)
	var rij := strook.get_node_or_null("Rij") if strook != null else null
	if rij == null:
		return uit
	for k in rij.get_children():
		uit.append((k as Button).text)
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

func _wacht(s: float) -> void:
	var boom := Engine.get_main_loop() as SceneTree
	await boom.create_timer(maxf(0.0, s)).timeout

## Until the card's strip stands there, at most `s` seconds.
func _wacht_op_strook(s: float) -> bool:
	var boom := Engine.get_main_loop() as SceneTree
	var eind := Time.get_ticks_msec() + int(s * 1000.0)
	while Time.get_ticks_msec() < eind:
		if _knoop(STROOK) != null:
			return true
		await boom.process_frame
	return _knoop(STROOK) != null

## How long until the first card asks, at the test tempo, plus air.
func _tot_de_kaart() -> float:
	return (Spel.RICHTING_VOOR_S + Spel.RICHTING_S * 2.4) * TEMPO + 0.6

## How long the band plays at the test tempo, unpacking included, plus air.
func _speelduur(o: Dictionary) -> float:
	return Spel.SOM_S + (Beurt.duur(o) + Spel.UIT_S) * TEMPO + 0.5

## The button of the guest on seat `plek` of the turn on screen.
func _knop_van(plek: int) -> String:
	var kring: Array = _stand().get("kring", [])
	return "K" + str(kring[plek])

## A button of the strip that is not the right animal.
func _foute_knop(o: Dictionary) -> String:
	var goed := _knop_van(int(o["doel"]))
	for k in _strook():
		if k != goed:
			return k
	return ""

## A wrong number of the second card (groep 5).
func _foute_keuze(goed: int) -> String:
	for k in _strook():
		if k != "Kn%d" % goed:
			return k
	return ""

func _hoor_aan() -> void:
	_gehoord.clear()
	if _hoor_was.is_empty():
		_hoor_was = [Snd._wakker, Snd._uit]
		_hoor_log_was = Snd.gehoord()
	Snd._wakker = true
	Snd._uit = false
	if not Snd.gespeeld.is_connected(_hoor):
		Snd.gespeeld.connect(_hoor)

func _hoor(naam: String) -> void:
	_gehoord.append(naam)

func _hoor_uit() -> void:
	if Snd.gespeeld.is_connected(_hoor):
		Snd.gespeeld.disconnect(_hoor)
	if not _hoor_was.is_empty():
		Snd._wakker = bool(_hoor_was[0])
		Snd._uit = bool(_hoor_was[1])
		_hoor_was = []
		Snd._gehoord.clear()
		Snd._gehoord.append_array(_hoor_log_was)
		_hoor_log_was = []
		if not Snd._wakker or Snd._uit:
			Snd._zwijg()

## What the bubble on the music stand says.
func _tikken_tekst() -> String:
	var k := _knoop(TIKKEN)
	return "" if k == null else Proef._wat_er_staat(k)

func _tel_klank(lijst: Array, begin: String) -> int:
	var n := 0
	for naam in lijst:
		if str(naam).begins_with(begin):
			n += 1
	return n

# -------------------------------------------------------------- aanmelding

## The directory scan finds the game in the music room; its entry hangs on the
## parcel that rests on the cushion corner; it opens from four guests with a bed.
func test_aanmelding() -> void:
	var def: Dictionary = Games.definitie(SPEL)
	waar(not def.is_empty(), "pakje is aangemeld")
	if def.is_empty():
		return
	gelijk(def.get("naam", ""), "Pakje doorgeven", "naam")
	gelijk(String(def["kamer"]), KAMER, "in de muziekkamer")
	gelijk(def.get("stub", true), false, "speelbaar")
	var hs: Dictionary = def.get("hotspot", {})
	gelijk(hs.get("obj", ""), "kussenhoek", "de ingang hangt aan de kussenhoek")
	gelijk(hs.get("rust", ""), RUST_PAKJE, "en aan het pakje dat daarop ligt")
	gelijk(hs.get("icoon", ""), "🎁", "icoon")
	gelijk(hs.get("label", ""), "Pakje", "label")
	var hoek := World.mik("kussenhoek", KAMER)
	waar(not hoek.is_empty(), "de kussenhoek staat in de muziekkamer")
	gelijk(float(hoek.get("x", 0)), Spel.HOEK_X, "x van de kussenhoek")
	gelijk(float(hoek.get("z", 0)), Spel.HOEK_Z, "z van de kussenhoek")
	gelijk((def.get("rust", []) as Array).size(), 1, "één rustend pakje")
	gelijk(String(def["taak"]["id"]), "pakje", "taak id")
	gelijk(String(def["taak"]["kamer"]), KAMER, "het briefje zegt: in de muziekkamer")
	waar(Ui.keur_taak("pakje", str(def["taak"]["tekst"])), "het briefje heeft ≤ 6 woorden")
	for naam in Modellen.tabel():
		waar(Art.heeft_model(naam), "Art kent " + naam)
	var unlock: Callable = def["unlock"]
	waar(not unlock.call(3, 4), "drie gasten: nog niet (vier dieren op de strook)")
	waar(unlock.call(4, 4), "vier gasten: wel")
	var kan: Callable = def["kan"]
	var drie := {"gasten": [{"bed": "a"}, {"bed": "b"}, {"bed": "c"}, {"bed": ""}]}
	var vier := {"gasten": [{"bed": "a"}, {"bed": "b"}, {"bed": "c"}, {"bed": "d"}]}
	waar(not kan.call(drie), "drie met een bed: geen kring")
	waar(kan.call(vier), "vier met een bed: een kring")

# ------------------------------------------------------------- de sommen

## P = k·N + r per band, with concrete turns: the scale rule, literally.
func test_de_sommen_per_band() -> void:
	for band in [3, 4, 5]:
		for n in range(4, 9):
			for dag in range(1, 40):
				var o := Beurt.opzet(n, band, dag)
				var wat := "groep %d, %d dieren, dag %d" % [band, n, dag]
				var k := int(o["k"])
				var r := int(o["r"])
				gelijk(int(o["n"]), n, "%s: de kring" % wat)
				gelijk(int(o["tikken"]), k * n + r, "%s: tikken = k·N + r" % wat)
				match band:
					3:
						gelijk(k, 0, "%s: groep 3 telt geen rondjes" % wat)
						waar(r >= 2 and r < n, "%s: 2 ≤ r < N (%d)" % [wat, r])
					4:
						var p := int(o["tikken"])
						waar(p >= 21 and p <= 40, "%s: eind groep 4 telt 21 … 40 tikken (%d)" % [wat, p])
						waar(k >= 2, "%s: minstens twee rondjes (%d)" % [wat, k])
						waar(r >= 1 and r < n, "%s: 1 ≤ r < N (%d)" % [wat, r])
					_:
						var p := int(o["tikken"])
						waar(p >= 31 and p <= 70, "%s: groep 5 telt 31 … 70 tikken (%d)" % [wat, p])
						waar(k >= 3 and k <= 10, "%s: groep 5 gaat 3 tot 10 rondjes (%d)" % [wat, k])
						waar(r >= 1 and r < n, "%s: 1 ≤ r < N (%d)" % [wat, r])
						waar(int((o["rondjes"] as Dictionary)["max"]) > k, "%s: k + 1 past op de strook" % wat)
						gelijk(int((o["rondjes"] as Dictionary)["goed"]), k, "%s: de tweede kaart vraagt k" % wat)
				gelijk(int(o["doel"]), (int(o["houder"]) + int(o["tikken"])) % n,
					"%s: het pakje landt P plekken verder" % wat)
				var strook: Array = o["strook"]
				gelijk(strook.size(), 4, "%s: vier dieren op de strook" % wat)
				waar(strook.has(int(o["doel"])), "%s: het goede dier staat erbij" % wat)
				var uniek := {}
				for p in strook:
					uniek[int(p)] = true
					waar(int(p) >= 0 and int(p) < n, "%s: een echte plek" % wat)
				gelijk(uniek.size(), 4, "%s: vier verschillende dieren" % wat)
				gelijk(o.has("rondjes"), band == 5, "%s: alleen groep 5 een tweede kaart" % wat)
	# the examples of the design (§A1): groep 4, N = 6, 15 ticks = 2 rounds + 3
	gelijk(Beurt.plek_na(0, 15, 6), 3, "15 tikken bij 6 dieren: plek 3")
	gelijk(Beurt.plek_na(2, 37, 8), 7, "37 tikken bij 8 dieren vanaf plek 2: plek 7")
	gelijk(Beurt.plek_na(3, 3, 4), 2, "groep 3: 3 tikken bij 4 dieren vanaf plek 3: plek 2")
	# a fixed turn, so a change of the seed shows up here
	var o := Beurt.opzet(6, 4, 2)
	gelijk([int(o["k"]), int(o["r"]), int(o["tikken"]), int(o["houder"]), int(o["doel"])],
		[int(o["k"]), int(o["r"]), int(o["k"]) * 6 + int(o["r"]), int(o["houder"]),
			(int(o["houder"]) + int(o["r"])) % 6], "dag 2, 6 dieren, groep 4")

## The same day, circle and band: the same turn; another number of the day:
## another turn.
func test_hetzelfde_zaad_dezelfde_beurt() -> void:
	gelijk(str(Beurt.opzet(6, 4, 3)), str(Beurt.opzet(6, 4, 3)), "hetzelfde zaad, dezelfde beurt")
	var anders := 0
	for nr in range(1, 6):
		if str(Beurt.opzet(6, 4, 3, nr)) != str(Beurt.opzet(6, 4, 3)):
			anders += 1
	waar(anders >= 4, "de volgende beurten van de dag zijn andere (%d van 5)" % anders)

## Rule 2 (2026-12-11) over 30 days for N = 2, 5, 8 (N = 2 sits in a circle
## of four): the level per band, the variety, exactly one right animal on the
## strip, the wrong ones real slips, and groep 5 never easier than groep 4.
## Rule 1 stays for an older save (band 4 k 2 … 3, band 5 k 4 … 6).
func test_regel_2_dertig_dagen() -> void:
	# concrete turns: the numbers a child sees
	var o4 := Beurt.opzet(4, 4, 1)
	var o5 := Beurt.opzet(8, 5, 1)
	for o in [o4, o5]:
		gelijk(int(o["regel"]), Beurt.REGEL, "een nieuwe beurt volgt regel 2")
		gelijk(int(o["tikken"]), int(o["k"]) * int(o["n"]) + int(o["r"]), "P = k·N + r")
	for n in [2, 5, 8]:
		var kring := Beurt.kring_voor(n)
		var tik := {4: {}, 5: {}}
		var som := {4: 0, 5: 0}
		var laag := {4: 999, 5: 999}
		for band in [4, 5]:
			for dag in range(1, 31):
				var o := Beurt.opzet(n, band, dag)
				var wat := "groep %d, N %d, dag %d" % [band, n, dag]
				var p := int(o["tikken"])
				var k := int(o["k"])
				var r := int(o["r"])
				gelijk(p, k * kring + r, "%s: P = k·N + r" % wat)
				waar(r >= 1 and r < kring, "%s: een echte plek als rest (%d)" % [wat, r])
				if band == 4:
					waar(p >= 21 and p <= 40, "%s: 21 … 40 tikken (%d)" % [wat, p])
				else:
					waar(p >= 31 and p <= 70 and k <= 10, "%s: 31 … 70 tikken, k ≤ 10 (%d)" % [wat, p])
				(tik[band] as Dictionary)[p] = true
				som[band] += p
				laag[band] = mini(int(laag[band]), p)
				# exactly one animal on the strip gets the parcel after P ticks
				var goed := 0
				for s in o["strook"]:
					if Beurt.plek_na(int(o["houder"]), p, kring) == int(s):
						goed += 1
				gelijk(goed, 1, "%s: precies één goed dier" % wat)
				# every wrong animal is a slip of the list (r − 1, r back, k, r + 1,
				# the holder, r ± 2, r ± 3)
				var slips := []
				for st in [r - 1, -r, k, r + 1, 0, r - 2, r + 2, r + 3, r - 3]:
					slips.append(Beurt.plek_na(int(o["houder"]), int(st), kring))
				for a in o["afleiders"]:
					waar(slips.has(int(a)), "%s: %d is een echte vergissing" % [wat, int(a)])
				if band == 5:
					# the rounds card: k < 20, so the last-digit rule of the
					# audit does not apply; its own `liever` and four numbers
					var ro: Dictionary = o["rondjes"]
					var vier := Afleiders.vier(k, 7 + dag, {"min": int(ro["min"]),
						"max": int(ro["max"]), "liever": ro["liever"]})
					gelijk(vier.size(), 4, "%s: vier getallen" % wat)
					gelijk(vier.count(k), 1, "%s: k precies één keer" % wat)
					waar(vier.has(k - 1) or vier.has(k + 1), "%s: een rondje te weinig of te veel staat erbij" % wat)
		waar((tik[4] as Dictionary).size() >= 8, "N %d: band 4 wisselt (%d)" % [n, (tik[4] as Dictionary).size()])
		waar((tik[5] as Dictionary).size() >= 6, "N %d: band 5 wisselt (%d)" % [n, (tik[5] as Dictionary).size()])
		waar(int(laag[5]) >= int(laag[4]) and int(som[5]) > int(som[4]),
			"N %d: groep 5 nooit makkelijker (laagst %d ≥ %d, gem. %d > %d)" % [n, laag[5], laag[4],
				int(som[5]) / 30, int(som[4]) / 30])
	# rule 1, for a turn an older save holds: unchanged
	for dag in range(1, 31):
		for n in [4, 6, 8]:
			var o1 := Beurt.opzet(n, 4, dag, 0, 1)
			waar(int(o1["k"]) >= 2 and int(o1["k"]) <= 3, "regel 1, groep 4: 2 of 3 rondjes")
			var o5b := Beurt.opzet(n, 5, dag, 0, 1)
			waar(int(o5b["k"]) >= 4 and int(o5b["k"]) <= 6, "regel 1, groep 5: 4 tot 6 rondjes")
			gelijk(int((o5b["rondjes"] as Dictionary)["max"]), 9, "regel 1: max 9")
	# the slow rest stays, the rounds never take longer than six used to
	var lang := Beurt.opzet(4, 5, 1)
	for dag in range(1, 31):
		var o := Beurt.opzet(4, 5, dag)
		if int(o["k"]) > int(lang["k"]):
			lang = o
	waar(Beurt.rond_s(lang) * float(int(lang["k"])) <= Beurt.RONDEN_MAX_S + 0.001,
		"%d rondjes duren samen hooguit %.1f s" % [int(lang["k"]), Beurt.RONDEN_MAX_S])
	gelijk(Beurt.rond_s(Beurt.opzet(6, 4, 2, 0, 1)), Beurt.ROND_S, "regel 1 speelt even snel als vroeger")

## Fix-ronde 2026-12-13 (verify-w2, pakje): with k − 1 and k + 1 on the strip
## the number of rounds was nearly always the middle of three in a row.  Over
## N = 1..8 × sixty days (groep 5, the first turn of the day), the rounds strip
## exactly as the card asks `Ui` for it (the turn's min, max and seed): every
## place 10 … 45 %, "the middle of three in a row" and "the only odd/even one"
## each ≤ 35 % (with the best blind place where they say nothing).
func test_de_rondjes_zijn_niet_te_raden() -> void:
	var rijen: Array = []
	var rest_erop := 0
	for n in range(1, 9):
		for dag in range(1, 61):
			var o := Beurt.opzet(Beurt.kring_voor(n), 5, dag, 0)
			var ro: Dictionary = o["rondjes"]
			var k := int(ro["goed"])
			var zaad := (hash(KAART) % 100003) + dag * 17
			var strook := Afleiders.vier(k, zaad, {"min": int(ro["min"]), "max": int(ro["max"]),
				"liever": ro["liever"]})
			gelijk(strook.count(k), 1, "N %d dag %d: één goed antwoord (%s)" % [n, dag, str(strook)])
			for v in ro["liever"]:
				waar(strook.has(int(v)), "N %d dag %d: de strook toont slip %d" % [n, dag, int(v)])
			if strook.has(int(o["r"])):
				rest_erop += 1
			rijen.append([strook, k])
	var uit := Raad.keur(rijen, "groep 5 rondjes", {"middelste van drie op een rij": Raad.midden_van_drie_op_rij,
		"de enige even/oneven": Raad.alleen_in_pariteit})
	for m in uit["fouten"]:
		fout(m)
	waar(rest_erop >= 24, "de rest in plaats van de rondjes staat soms op de strook (%d/480)" % rest_erop)
	print("[pakje raad] ", uit["log"], ", rest erop ", rest_erop, "/480")

## R2 across the change of rule: an open question an OLDER save holds (no
## `regel`, made by rule 1) comes back with its own numbers; only the turn
## after it follows rule 2.
func test_een_oude_open_vraag_houdt_haar_getallen() -> void:
	alleen_spellen([SPEL])
	var dag := 2
	for d in range(1, 120):
		var o1 := Beurt.opzet(5, 4, d, 0, 1)
		if int(o1["tikken"]) < 21 and Beurt.duur(o1) < 9.0:
			dag = d
			break
	_op()
	var gasten := _wereld(5, 4, dag)
	var kring: Array = []
	for g in gasten:
		if not str(g.get("bed", "")).is_empty():
			kring.append(str(g["id"]))
	gelijk(kring.size(), 5, "vijf dieren in de kring")
	var oud := Beurt.opzet(5, 4, dag, 0, 1)
	waar(int(oud["tikken"]) < 21, "regel 1 gaf minder tikken (%d)" % int(oud["tikken"]))
	# the drawer as a save of before 2026-12-11 wrote it, through JSON
	State.spel_data(SPEL)["stand"] = {"kring": kring, "dag": float(dag), "band": 4.0, "nr": 0.0,
		"stap": "wie", "pog": 1.0, "missers": 1.0, "ster": 0.0}
	waar(Games.start(SPEL), "het spel start")
	gelijk(int(_stand().get("regel", -1)), 1, "de oude beurt houdt regel 1")
	gelijk(str(_spel().opzet()), str(oud), "dezelfde beurt als vóór de nieuwe regel")
	waar(await _wacht_op_strook(_tot_de_kaart()), "de kaart vraagt")
	waar(_tikken_tekst().contains(" %d " % int(oud["tikken"])), "hetzelfde aantal tikken")
	_druk(_knop_van(int(oud["doel"])))
	gelijk(str(_stand().get("stap", "")), "speel", "nu goed")
	await _wacht(_speelduur(oud))
	gelijk(str(_stand().get("stap", "")), "af", "uitgepakt")
	Games.stop()
	waar(Games.start(SPEL), "de volgende beurt")
	gelijk(int(_stand().get("regel", -1)), Beurt.REGEL, "volgt regel 2")
	var p := int(_spel().opzet()["tikken"])
	waar(p >= 21 and p <= 40, "met 21 … 40 tikken (%d)" % p)
	_af()

## The slips a child really makes: the holder counted as tick 1 (r − 1), the
## other way round (N − r), the rounds taken as the place (k); then one too far
## and the holder himself.
func test_de_afleiders() -> void:
	# N = 8, holder on seat 1, k = 4, r = 3: right is seat 4
	gelijk(Beurt.afleiders(1, 4, 3, 8), [3, 6, 5], "r − 1, de andere kant op, de rondjes als plek")
	# N = 6, holder 0, k = 2, r = 3: the other way is the same animal, and the
	# rounds give seat 2 again — then one too far and the holder
	gelijk(Beurt.afleiders(0, 2, 3, 6), [2, 4, 0], "dubbele vergissingen vallen weg")
	# groep 3: N = 4, holder 3, r = 3: seats 1 (r − 1), 0 (back), then the holder
	gelijk(Beurt.afleiders(3, 0, 3, 4), [1, 0, 3], "groep 3: de drie andere dieren")
	for n in range(4, 9):
		for h in n:
			for r in range(1, n):
				for k in [0, 2, 5]:
					var a := Beurt.afleiders(h, k, r, n)
					gelijk(a.size(), 3, "altijd drie afleiders")
					waar(not a.has(Beurt.plek_na(h, r, n)), "nooit het goede dier")

## The circle on the floor: seat 0 at the top of the screen, the seats one
## after another clockwise on the screen, every one inside the room, clear of
## the cushion corner and the music box, and not on top of each other.
func test_de_kring_gaat_met_de_klok_mee() -> void:
	var r := Rooms.get_kamer(KAMER)
	for n in range(4, 9):
		var p := Beurt.plekken(n)
		var midden := Beurt.MIDDEN
		var hoogste := 0
		for i in n:
			# the screen point: x − z across, (x + z) / 2 down
			var s := Vector2(p[i].x - p[i].y, (p[i].x + p[i].y) * 0.5)
			var s0 := Vector2(p[hoogste].x - p[hoogste].y, (p[hoogste].x + p[hoogste].y) * 0.5)
			if s.y < s0.y:
				hoogste = i
			var j := (i + 1) % n
			var a := Vector2(p[i].x - p[i].y, (p[i].x + p[i].y) * 0.5) - \
				Vector2(midden.x - midden.y, (midden.x + midden.y) * 0.5)
			var b := Vector2(p[j].x - p[j].y, (p[j].x + p[j].y) * 0.5) - \
				Vector2(midden.x - midden.y, (midden.x + midden.y) * 0.5)
			# y points down on the screen: clockwise is a positive cross product
			waar(a.x * b.y - a.y * b.x > 0.0, "%d dieren: plek %d → %d gaat met de klok mee" % [n, i, j])
			waar(p[i].x - 14.0 >= -1.0 and p[i].x + 14.0 <= float(r.w) + 1.0
				and p[i].y - 8.0 >= 0.0 and p[i].y + 8.0 <= float(r.d),
				"%d dieren: plek %d ligt in de kamer (%s)" % [n, i, str(p[i])])
			waar(absf(p[i].x - Spel.HOEK_X) > 10.0 or absf(p[i].y - Spel.HOEK_Z) > 10.0,
				"%d dieren: plek %d niet op de kussenhoek" % [n, i])
			waar(p[i].distance_to(p[j]) >= 18.0, "%d dieren: plek %d en %d zitten niet op elkaar" % [n, i, j])
		gelijk(hoogste, 0, "%d dieren: plek 0 is de bovenste" % n)
		# the floor arrows inside the circle point the same way round, and lie
		# clear of every seat (an animal would hide them)
		var pijlen := Beurt.pijlen(n)
		gelijk(pijlen.size(), n, "%d dieren: een pijl tussen elke twee" % n)
		for pl in pijlen:
			var q := Vector2(float(pl["x"]), float(pl["z"]))
			var h := deg_to_rad(float(pl["hoek"]))
			var verder := q + Vector2(cos(h), sin(h))
			var a := Vector2(q.x - q.y, (q.x + q.y) * 0.5) - \
				Vector2(midden.x - midden.y, (midden.x + midden.y) * 0.5)
			var b := Vector2(verder.x - verder.y, (verder.x + verder.y) * 0.5) - \
				Vector2(q.x - q.y, (q.x + q.y) * 0.5)
			waar(a.x * b.y - a.y * b.x > 0.0, "%d dieren: de pijl bij %s wijst met de klok mee" % [n, str(q)])
			for i in n:
				waar(absf(q.x - p[i].x) > 8.0 or absf(q.y - p[i].y) > 6.0,
					"%d dieren: de pijl bij %s ligt niet onder plek %d" % [n, str(q), i])

func test_elke_zin_past() -> void:
	if Ui.thema == null or Ui.thema.default_font == null:
		Ui._bouw_thema(17)
	for zin in Beurt.zinnen():
		waar(zin.split(" ", false).size() <= 8, "≤ 8 woorden: " + zin)
		waar(zin.length() <= 40, "≤ 40 tekens: " + zin)
		gelijk(Ui.mist_tekens(zin).size(), 0, "elk teken staat in de fontsubset: %s" % zin)
	waar(Ui.keur_regel(SPEL, Beurt.T_WIE), "de vraag past")
	waar(Ui.keur_regel(SPEL, Beurt.T_RONDJES), "de tweede vraag past")
	for g in State.gasten_pool():
		var zin := Beurt.af(str(g["naam"]))
		waar(Ui.keur_regel(SPEL, zin) and ("%s %s" % [Beurt.ICOON_AF, zin]).length() <= 40,
			"de slotzin past voor %s" % g["naam"])
		var knop := "%s %s" % [Beurt.icoon_van(str(g["kind"])), g["naam"]]
		gelijk(Ui.mist_tekens(knop).size(), 0, "de knop %s staat in de fonts" % knop)
	for p in [Beurt.ICOON, Beurt.ICOON_TIKKEN, Beurt.ICOON_AF, Beurt.ICOON_BLIJ, Beurt.ICOON_LEEG]:
		waar(Ui.mist_tekens(p).is_empty(), "het pictogram %s staat in de fonts" % p)
	for band in [3, 4, 5]:
		for dag in [2, 3, 5]:
			var o := Beurt.opzet(8, band, dag)
			gelijk(Ui.mist_tekens(str(o["som"])).size(), 0, "de getallenregel: %s" % o["som"])
			waar(Ui.keur_regel(SPEL, Beurt.af2(o)), "de tweede slotregel past: %s" % Beurt.af2(o))

func test_de_modellen_bakken() -> void:
	for naam in Modellen.tabel():
		var fn: Callable = Modellen.tabel()[naam]
		var v: Array = fn.call({"kl": 3})
		waar(v.size() >= 20, "%s heeft voxels (%d)" % [naam, v.size()])
		for b in v:
			if not (b.has("x") and b.has("y") and b.has("z") and b.has("k")):
				fout("%s: een voxel zonder x/y/z/k" % naam)
				break
		for g in [2, 3]:
			var p = Art.plaat(naam, g, {})
			waar(p != null and p.w > 0 and p.h > 0, "%s bakt op g=%d" % [naam, g])
	var kleuren := {}
	for i in 8:
		kleuren[str(Modellen.kussen({"kl": i})[0]["k"])] = true
	gelijk(kleuren.size(), 8, "acht kussens, acht kleuren")

# ------------------------------------------------------------ een beurt

## Eind groep 4, the whole turn: the circle sits, the parcel shows its way, the
## card asks; a wrong animal is a sulk and nothing else (the parcel does not
## move); the right one gets the band, the parcel jumps P times and lands,
## the animal unpacks, one star, and the game closes itself.
func test_een_hele_beurt() -> void:
	alleen_spellen([SPEL])
	var dag := _korte_dag(5, 4)
	_op()
	_wereld(5, 4, dag)
	var o := Beurt.opzet(5, 4, dag)
	var sterren := int(State.s["sterren"])
	var signaal := (State.s["signaal"] as Array).size()
	_hoor_aan()
	waar(Games.start(SPEL), "het spel start")
	var kring: Array = _stand().get("kring", [])
	gelijk(kring.size(), 5, "vijf dieren in de kring")
	for i in kring.size():
		var d = World.dier(str(kring[i]))
		waar(d != null and d.kamer == KAMER, "%s zit in de muziekkamer" % kring[i])
		if d != null:
			waar(Vector2(d.x, d.z).distance_to(Beurt.plek(i, 5)) <= 3.0, "%s op zijn kussen" % kring[i])
			gelijk(str(d.pose), "zit", "%s zit" % kring[i])
		waar(not World.decor_plek(Spel.KUSSEN + str(i), KAMER).is_empty(), "kussen %d ligt er" % i)
		waar(not World.decor_plek(Spel.PIJL + str(i), KAMER).is_empty(), "pijl %d ligt er" % i)
	waar(World.decor_plek(RUST_PAKJE, KAMER).is_empty(), "het rustende pakje is weg")
	waar(not World.decor_plek(Spel.STANDAARD_ID, KAMER).is_empty(), "de muziekstandaard staat er")
	gelijk(_spel().pakje_bij(), int(o["houder"]), "het pakje ligt bij de houder")
	waar(_tikken_tekst().contains(" %d " % int(o["tikken"])),
		"op de standaard staat 🎵 %d tikken (%s)" % [int(o["tikken"]), _tikken_tekst()])
	waar(_knoop(KAART) == null, "nog geen kaart: eerst springt het pakje")
	waar(Games.speler().is_empty(), "geen dier van de beurt op de spelbalk: de kring speelt")
	waar(await _wacht_op_strook(_tot_de_kaart()), "de kaart vraagt")
	gelijk(_spel().pakje_bij(), int(o["houder"]), "het pakje is terug bij de houder")
	waar(_tel_klank(_gehoord, "plop") >= 2, "het pakje sprong heen en terug (%s)" % str(_gehoord))
	gelijk(_kaart_tekst("Kolom/Regel"), "🎁 Wie krijgt het pakje?", "de vraag")
	var keuzes := _strook()
	gelijk(keuzes.size(), 4, "vier dieren")
	waar(keuzes.has(_knop_van(int(o["doel"]))), "het goede dier staat erbij (%s)" % str(keuzes))
	for t in _strook_tekst():
		waar(t.split(" ", false).size() >= 2, "pictogram en naam: %s" % t)
	waar(Ui.is_som(KAART), "een rekenkaart")
	# one wrong animal
	var voor := beeld(SPEL)
	var houder := str(kring[int(o["houder"])])
	_druk(_foute_knop(o))
	gelijk(int(_stand().get("missers", 0)), 1, "de misser is geteld")
	gelijk(_stand().get("stap", ""), "wie", "dezelfde vraag blijft")
	waar(is_sip(houder), "de houder is teleurgesteld")
	waar(mis_wolk(KAART, houder), "met 🔄 Nog een keer")
	gelijk(_kaart_tekst("Kolom/Hulp"), "", "geen hulpregel")
	gelijk(_spel().pakje_bij(), int(o["houder"]), "het pakje vliegt niet")
	gelijk(int(State.s["sterren"]), sterren, "geen ster")
	await _wacht(Ui.MIS_PAUZE + 0.25)
	niets_erbij(voor, beeld(SPEL), "pakje")
	gelijk(str(_strook()), str(keuzes), "dezelfde vier dieren in dezelfde volgorde")
	waar(_knoop(BALK) == null, "de band speelt niet na een misser")
	# the right animal
	_gehoord.clear()
	_druk(_knop_van(int(o["doel"])))
	waar(_gehoord.has("ja"), "ja! (%s)" % str(_gehoord))
	gelijk(_stand().get("stap", ""), "speel", "goed: de band speelt")
	gelijk(int(State.s["sterren"]), sterren + 1, "één ster voor het meedoen")
	var sig: Array = State.s["signaal"]
	gelijk(sig.size(), signaal + 1, "het signaal is één keer gevoed")
	if sig.size() > signaal:
		gelijk(int((sig[sig.size() - 1] as Dictionary)["g"]), 0, "niet in één keer goed")
	await _wacht(Spel.SOM_S + 0.1)
	var balk := _knoop(BALK) as BandNotenbalk
	waar(balk != null, "de notenbalk van de band staat er")
	if balk != null:
		gelijk(balk.aantal(), int(o["tikken"]), "een noot per tik")
		gelijk(balk.maten.size(), int(o["k"]) + 1, "een maat per rondje en een voor de rest")
	waar(_knoop(KAART) == null, "de kaart is weg terwijl de band speelt")
	await _wacht(_speelduur(o) - Spel.SOM_S)
	gelijk(_tel_klank(_gehoord, "plop"), int(o["tikken"]), "een plop per tik")
	gelijk(_tel_klank(_gehoord, "ding"), int(o["k"]), "een bel na elk rondje")
	waar(_gehoord.has("hoera"), "hoera bij het uitpakken (%s)" % str(_gehoord))
	if balk != null and is_instance_valid(balk):
		gelijk(balk.aantal_aan(), balk.aantal(), "alle noten aan")
	gelijk(_stand().get("stap", ""), "af", "uitgepakt")
	var open := World.decor_plek(PAKJE, KAMER)
	gelijk(str(open.get("model", "")), "pakje_open", "het pakje is open")
	var doel := str(kring[int(o["doel"])])
	var naam := str(State.gast_van(doel).get("naam", ""))
	gelijk(_kaart_tekst("Kolom/Regel"), "🎉 %s pakt het pakje uit!" % naam, "de slotzin")
	gelijk(_kaart_tekst("Kolom/Regel2"), Beurt.af2(o), "hoe: k rondjes en r")
	waar(_knoop(BLIJ) != null, "hoera boven het dier")
	var d = World.dier(doel)
	waar(d != null and str(d.staat) == "blij", "het dier dat uitpakt juicht")
	gelijk(int(State.s["sterren"]), sterren + 1, "nog steeds één ster")
	await _wacht(Spel.AF_S + 0.4)
	gelijk(Games.actief(), "", "het spel sluit zichzelf")
	waar(not World.decor_plek(RUST_PAKJE, KAMER).is_empty(), "het pakje rust weer op de kussenhoek")
	waar(World.decor_plek(PAKJE, KAMER).is_empty(), "het eigen pakje is weg")
	_af()

## Groep 5: after the right animal a second card asks how many whole rounds;
## a wrong number is the strip's own miss, the right one starts the band.
func test_groep_5_vraagt_ook_de_rondjes() -> void:
	alleen_spellen([SPEL])
	var dag := _korte_dag(8, 5)
	_op()
	_wereld(8, 5, dag)
	var o := Beurt.opzet(8, 5, dag)
	var sterren := int(State.s["sterren"])
	waar(Games.start(SPEL), "het spel start")
	waar(await _wacht_op_strook(_tot_de_kaart()), "de kaart vraagt")
	_druk(_knop_van(int(o["doel"])))
	gelijk(_stand().get("stap", ""), "rondjes", "nu de rondjes")
	gelijk(int(State.s["sterren"]), sterren, "nog geen ster: er staat nog een vraag")
	await _wacht(Spel.RONDJES_S + 0.2)
	gelijk(_kaart_tekst("Kolom/Regel"), "🎁 Hoeveel rondjes gaat het pakje?", "de tweede vraag")
	var k := int(o["k"])
	var keuzes := _strook()
	gelijk(keuzes.size(), 4, "vier getallen")
	waar(keuzes.has("Kn%d" % k), "het aantal rondjes staat erbij (%s)" % str(keuzes))
	waar(keuzes.has("Kn%d" % (k - 1)) or keuzes.has("Kn%d" % (k + 1)) or keuzes.has("Kn%d" % int(o["r"])),
		"met de echte vergissingen (%s)" % str(keuzes))
	var houder := str(_stand()["kring"][int(o["houder"])])
	_druk(_foute_keuze(k))
	gelijk(int(_stand().get("missers", 0)), 1, "de misser is geteld")
	gelijk(_stand().get("stap", ""), "rondjes", "dezelfde vraag")
	waar(is_sip(houder), "de houder is teleurgesteld")
	gelijk(_spel().pakje_bij(), int(o["houder"]), "het pakje vliegt niet")
	await _wacht(Ui.MIS_PAUZE + 0.25)
	gelijk(str(_strook()), str(keuzes), "dezelfde vier getallen")
	_druk("Kn%d" % k)
	gelijk(_stand().get("stap", ""), "speel", "goed: de band speelt")
	gelijk(int(State.s["sterren"]), sterren + 1, "één ster")
	await _wacht(_speelduur(o))
	gelijk(_stand().get("stap", ""), "af", "uitgepakt")
	gelijk(str(World.decor_plek(PAKJE, KAMER).get("model", "")), "pakje_open", "het pakje is open")
	_af()

## Groep 3 (only as a fallback): no rounds, a few places further.
func test_groep_3_telt_een_paar_plekken() -> void:
	alleen_spellen([SPEL])
	_op()
	_wereld(4, 3, 3)
	var o := Beurt.opzet(4, 3, 3)
	gelijk(int(o["k"]), 0, "geen rondjes")
	waar(int(o["tikken"]) < 4, "minder tikken dan dieren (%d)" % int(o["tikken"]))
	waar(Games.start(SPEL), "het spel start")
	gelijk(int(_stand().get("band", 0)), 3, "groep 3")
	waar(await _wacht_op_strook(_tot_de_kaart()), "de kaart vraagt")
	_druk(_knop_van(int(o["doel"])))
	gelijk(_stand().get("stap", ""), "speel", "goed: meteen de band, geen tweede kaart")
	await _wacht(_speelduur(o))
	gelijk(_stand().get("stap", ""), "af", "uitgepakt")
	gelijk(_kaart_tekst("Kolom/Regel2"), Beurt.af2(o), "%d plekken verder" % int(o["r"]))
	_af()

## Fewer than four guests with a bed: no entry, no board card; an old button
## says so and closes.
func test_te_weinig_gasten() -> void:
	alleen_spellen([SPEL])
	_op()
	_wereld(5, 0, 2, 3)
	waar(not Games.speelbaar_nu(SPEL), "drie met een bed: geen knop en geen briefje")
	waar(Games.start(SPEL), "het spel start toch (een oude knop)")
	waar(_knoop(LEEG) != null, "het wolkje zegt dat er te weinig gasten zijn")
	await _wacht(Spel.LEEG_S + 0.3)
	gelijk(Games.actief(), "", "en het spel sluit zichzelf")
	_af()

## The parcel rests on the cushion corner while nobody plays, the entry hangs
## on it; a turn takes it and puts its own things down; afterwards it is back.
func test_het_rustende_pakje() -> void:
	alleen_spellen([SPEL])
	_op()
	_wereld(4, 4)
	World.naar(KAMER)
	Games.hersteek()
	var rust := World.decor_plek(RUST_PAKJE, KAMER)
	waar(not rust.is_empty(), "het pakje ligt op de kussenhoek")
	gelijk(float(rust.get("hoog", -1)), Spel.HOEK_HOOG, "bovenop de kussens")
	var knop = Hits.spot("spel_pakje")
	waar(knop != null, "de knop 🎁 Pakje staat er")
	if knop != null:
		gelijk(str(knop.obj), RUST_PAKJE, "en hangt aan het pakje")
	waar(Games.start(SPEL), "het spel start")
	waar(rust_weg(), "het rustende pakje is weg")
	Games.stop()
	waar(World.decor_plek(Spel.STANDAARD_ID, KAMER).is_empty(), "de eigen standaard is weg")
	waar(World.decor_plek(Spel.KUSSEN + "0", KAMER).is_empty(), "de kussens zijn weg")
	waar(not World.decor_plek(RUST_PAKJE, KAMER).is_empty(), "het pakje rust weer")
	_af()

func rust_weg() -> bool:
	return World.decor_plek(RUST_PAKJE, KAMER).is_empty()

# ------------------------------------------- R2: dezelfde vraag na een misser

## A question with a miss comes back UNCHANGED after ⬅ Terug, a reload (the
## turn through JSON), a new day (`Hotel.morgen`), another band and a guest
## more — the same circle, the same number, the same four animals in the same
## order; only after the right answer is the next turn new.
func test_een_gemiste_vraag_komt_onveranderd_terug() -> void:
	alleen_spellen([SPEL])
	var dag := _korte_dag(5, 4)
	_op()
	_wereld(5, 4, dag)
	var o := Beurt.opzet(5, 4, dag)
	waar(Games.start(SPEL), "het spel start")
	waar(await _wacht_op_strook(_tot_de_kaart()), "de kaart vraagt")
	var vraag := _kaart_tekst("Kolom/Regel")
	var keuzes := _strook()
	var tekst := _strook_tekst()
	var kring := str(_stand().get("kring", []))
	_druk(_foute_knop(o))
	gelijk(int(_stand().get("missers", 0)), 1, "een misser")
	await _wacht(Ui.MIS_PAUZE + 0.25)
	for stap in ["⬅ Terug", "herladen", "een nieuwe dag", "een andere band", "een gast meer"]:
		Games.stop()
		match stap:
			"herladen":
				# through the JSON of a reload: every number a float
				var st: Dictionary = State.spel_data(SPEL)["stand"]
				for k in ["dag", "band", "nr", "missers", "pog", "ster"]:
					st[k] = float(st[k])
			"een nieuwe dag":
				Hotel.morgen()
				waar(int(State.s["dag"]) > dag, "het is een nieuwe dag")
			"een andere band":
				# the floor down too, or the band stays at end of groep 4
				groep3()
				State.s["kunnen"] = 2
				gelijk(State.band(), 3, "nu groep 3")
			"een gast meer":
				var g: Dictionary = State.gasten_pool()[5]
				var vrij := State.bed_plek("kamer2")
				Rooms.meubel_zet("kamer2", "bed", float(vrij["x"]), float(vrij["z"]))
				var bed: Dictionary = State.bed_vrij()
				g["kamer"] = str(bed["kamer"])
				g["bed"] = str(bed["slot"])
				g["waar"] = g["kamer"]
				g["nachten"] = 100
				(State.s["gasten"] as Array).append(g)
				World.sync(State.s["gasten"])
		waar(Games.start(SPEL), "%s: het spel start" % stap)
		gelijk(typeof(_stand()["missers"]), TYPE_INT, "%s: missers is een geheel getal" % stap)
		gelijk(str(_stand().get("stap", "")), "wie", "%s: de vraag staat nog open" % stap)
		gelijk(int(_stand().get("missers", 0)), 1, "%s: met zijn misser" % stap)
		gelijk(str(_stand().get("kring", [])), kring, "%s: dezelfde kring" % stap)
		gelijk(str(_spel().opzet()), str(o), "%s: dezelfde beurt" % stap)
		waar(await _wacht_op_strook(_tot_de_kaart()), "%s: de kaart vraagt" % stap)
		gelijk(_kaart_tekst("Kolom/Regel"), vraag, "%s: dezelfde vraag" % stap)
		gelijk(str(_strook()), str(keuzes), "%s: dezelfde vier dieren" % stap)
		gelijk(str(_strook_tekst()), str(tekst), "%s: met dezelfde namen" % stap)
		waar(_tikken_tekst().contains(" %d " % int(o["tikken"])), "%s: hetzelfde aantal tikken" % stap)
	_druk(_knop_van(int(o["doel"])))
	gelijk(str(_stand().get("stap", "")), "speel", "nu goed")
	Games.stop()
	waar(Games.start(SPEL), "na het goede antwoord speelt de band het af")
	await _wacht(_speelduur(o))
	gelijk(str(_stand().get("stap", "")), "af", "uitgepakt")
	Games.stop()
	waar(Games.start(SPEL), "en daarna")
	gelijk(int(_stand().get("missers", -1)), 0, "een nieuwe beurt")
	gelijk(int(_stand().get("dag", -1)), int(State.s["dag"]), "van vandaag")
	gelijk((_stand().get("kring", []) as Array).size(), 6, "met de nieuwe gast in de kring")
	_af()

## Without a miss an unfinished turn may be new after a reload of another day;
## the second turn of a day is another one.
func test_de_tweede_beurt_van_de_dag() -> void:
	alleen_spellen([SPEL])
	var dag := _korte_dag(4, 4)
	_op()
	_wereld(4, 4, dag)
	var o := Beurt.opzet(4, 4, dag)
	waar(Games.start(SPEL), "het spel start")
	waar(await _wacht_op_strook(_tot_de_kaart()), "de kaart vraagt")
	_druk(_knop_van(int(o["doel"])))
	await _wacht(_speelduur(o))
	gelijk(str(_stand().get("stap", "")), "af", "de eerste beurt is af")
	Games.stop()
	waar(Games.start(SPEL), "nog een beurt op dezelfde dag")
	gelijk(int(_stand().get("nr", -1)), 1, "de tweede beurt van de dag")
	gelijk(str(_spel().opzet()), str(Beurt.opzet(4, 4, dag, 1)), "met haar eigen getallen")
	_af()

# ------------------------------------------------------- op vier schermen

## The real shell on the four screens, with the card up: every element of the
## game inside the frame at a real place, the card and its strip clear of the
## circle; and while the band plays the stave clear of the circle too.
func test_op_vier_schermen() -> void:
	alleen_spellen([SPEL])
	var bewaard: Dictionary = State.s.duplicate(true)
	var scherm_terug = Ui.get("_scherm")
	var rust_voor := Ui.rust_modus()
	Ui.zet_rust_modus(true)
	Spel.tempo = TEMPO
	var boom := Engine.get_main_loop() as SceneTree
	for geval in [[8, 5], [4, 4]]:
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
			var n: int = geval[0]
			var dag := _korte_dag(n, geval[1])
			_wereld(n, geval[1], dag)
			Hotel.start()
			var wat := "%s, %d gasten" % [str(maat), n]
			waar(Games.start(SPEL), "%s: het spel start" % wat)
			waar(await _wacht_op_strook(_tot_de_kaart()), "%s: de kaart vraagt" % wat)
			for _f in 6:
				await boom.process_frame
			var kader: Control = shell.get_node("Scherm/Kolom/Middenrij/Kaderdoos/Kader")
			_keur(kader.size, wat)
			var dbg := Hits.debug()
			waar(dbg.has(KAART) and dbg.has(STROOK), "%s: de kaart en de strook staan er" % wat)
			var kring: Array = _stand().get("kring", [])
			for wie in [KAART, STROOK]:
				if not dbg.has(wie):
					continue
				var s: Rect2 = dbg[wie]["rect"]
				for id in kring:
					var dier := World.vlak_van_dier(str(id))
					if dier.size.x > 0.0:
						waar(not s.has_point(dier.get_center()),
							"%s: %s staat niet achter %s (%s, %s)" % [wat, id, wie, str(s), str(dier)])
			# the band plays: the stave stands clear of the circle
			var o: Dictionary = _spel().opzet()
			_druk(_knop_van(int(o["doel"])))
			if int(o["band"]) == 5:
				await _wacht(Spel.RONDJES_S + 0.2)
				_druk("Kn%d" % int(o["k"]))
			await _wacht(Spel.SOM_S + 0.2)
			for _f in 4:
				await boom.process_frame
			dbg = Hits.debug()
			waar(dbg.has(BALK), "%s: de notenbalk staat er" % wat)
			if dbg.has(BALK):
				var b: Rect2 = dbg[BALK]["rect"]
				var k := World.kader_rect()
				waar(b.position.x >= -0.5 and b.end.x <= k.size.x + 0.5 and b.position.y >= -0.5
					and b.end.y <= k.size.y + 0.5, "%s: de notenbalk staat in het kader (%s)" % [wat, str(b)])
				var bedekt := 0
				for id in kring:
					var dier := World.vlak_van_dier(str(id))
					if dier.size.x > 0.0 and b.has_point(dier.get_center()):
						bedekt += 1
				waar(bedekt == 0, "%s: geen dier achter de notenbalk (%d)" % [wat, bedekt])
				var balk := _knoop(BALK) as BandNotenbalk
				if balk != null:
					waar(balk.noot_rect(0).size.x >= 5.0, "%s: de noten zijn te zien (%s)" % [wat, str(balk.noot_rect(0))])
			Games.stop()
			Ui.naamplaten_leeg()
			Hits.wis_alles()
			vp.queue_free()
			await boom.process_frame
			Ui.registreer_lagen(null, null, null)
	Spel.tempo = 1.0
	State.s = bewaard
	Rooms.herstel()
	Ui.set("_scherm", scherm_terug)
	Ui.zet_rust_modus(rust_voor)
	Games.hersteek()

## Every spot of the game: inside the frame, never `krap`, and a real tap target.
func _keur(kader: Vector2, wat: String) -> void:
	var dbg := Hits.debug()
	var eigen := 0
	for id in dbg.keys():
		var spot = Hits.spot(id)
		if spot == null or spot.door != SPEL:
			continue
		eigen += 1
		var d: Dictionary = dbg[id]
		var r: Rect2 = d["rect"]
		waar(not bool(d["krap"]), "%s: %s vond een echte plek" % [wat, id])
		waar(r.position.x >= -0.01 and r.position.y >= -0.01
			and r.end.x <= kader.x + 0.01 and r.end.y <= kader.y + 0.01,
			"%s: %s staat binnen het kader (%s in %s)" % [wat, id, str(r), str(kader)])
		if spot.kind in ["tag", "wolk"] or int(d["laag"]) == Hits.Laag.VAST:
			continue
		waar(r.size.x >= 44.0 and r.size.y >= 44.0, "%s: %s is een tikdoel" % [wat, id])
	waar(eigen >= 2, "%s: het spel staat op het scherm (%d)" % [wat, eigen])

# ------------------------------------------- R1: rekenen eerst

var _teller := {"reken": 0, "spel": 0}

func _tel(soort: String) -> void:
	_teller[soort] = int(_teller.get(soort, 0)) + 1

## R1 (owner: "rekenen moet minstens 50% van de interactie zijn"): a whole
## turn, from the start (the entry tap not counted), in every group and for a
## small and a large circle.  The circle sits down, the parcel shows its way
## and the band plays by themselves: the answers are the only taps.
func test_rekenaandeel() -> void:
	alleen_spellen([SPEL])
	for geval in [[4, 3, true], [4, 4, false], [6, 4, true], [7, 5, false], [8, 5, true]]:
		var n: int = geval[0]
		var band: int = geval[1]
		var mis: bool = geval[2]
		var wat := "groep %d, %d gasten" % [band, n]
		var dag := _korte_dag(n, band)
		_teller = {"reken": 0, "spel": 0}
		_op()
		_wereld(n, band, dag)
		var o := Beurt.opzet(n, band, dag)
		var va_b := _va_begin()
		waar(Games.start(SPEL), "%s: het spel start" % wat)
		waar(await _wacht_op_strook(_tot_de_kaart()), "%s: de kaart vraagt" % wat)
		if mis:
			_tel("reken")
			_druk(_foute_knop(o))
			gelijk(str(_stand().get("stap", "")), "wie", "%s: een misser rondt niets af" % wat)
			await _wacht(Ui.MIS_PAUZE + 0.25)
		_tel("reken")
		_druk(_knop_van(int(o["doel"])))
		if band == 5:
			await _wacht(Spel.RONDJES_S + 0.2)
			_tel("reken")
			_druk("Kn%d" % int(o["k"]))
		gelijk(str(_stand().get("stap", "")), "speel", "%s: het goede antwoord laat de band spelen" % wat)
		await _wacht(_speelduur(o))
		gelijk(str(_stand().get("stap", "")), "af", "%s: uitgepakt zonder een tik" % wat)
		var reken := int(_teller["reken"])
		var spel := int(_teller["spel"])
		waar(reken >= spel + 1, "%s: R1 reken %d >= spel %d + 1" % [wat, reken, spel])
		_va_eind("pakje " + wat, _teller, va_b)
		_af()

# ------------------------------------------- VA: de echte Rekenwacht (R1)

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

## After a nap against guessing (`ui/dutje.gd`, owner 2026-11-19: "1 na dutje")
## the strip keeps the right animal and, where the circle has more than four,
## shows other animals than the three already tried; the same every time.
func test_na_een_dutje_andere_dieren() -> void:
	for n in [4, 6, 8]:
		for band in [4, 5]:
			var o := Beurt.opzet(n, band, 3)
			var na := Beurt.strook_na_dutje(o, 1)
			var wat := "N %d band %d" % [n, band]
			gelijk(na.size(), 4, "%s: vier dieren" % wat)
			waar(na.has(int(o["doel"])), "%s: het goede dier staat erop" % wat)
			gelijk(na, Beurt.strook_na_dutje(o, 1), "%s: elke keer dezelfde" % wat)
			var oud := 0
			for p in na:
				if (o["afleiders"] as Array).has(p):
					oud += 1
			if int(o["n"]) >= 7:
				gelijk(oud, 0, "%s: drie andere dieren (%s, was %s)" % [wat, str(na), str(o["strook"])])
			else:
				waar(oud <= 3, "%s: aangevuld met de oude waar de kring te klein is" % wat)

# ------------------------------------------------- de staande telefoon

## An upright phone (AGENTS.md §4 "Staand"), in the real shell: the S23 in a
## Chrome tab (the room 318 high in a game) and full screen (422).
const STAANDE := [Vector2i(360, 660), Vector2i(360, 780)]
var _st_vp: SubViewport = null
var _st_bewaard: Dictionary = {}
var _st_rust := false

func _st_beelden(n: int) -> void:
	for _f in n:
		await (Engine.get_main_loop() as SceneTree).process_frame

func _staand_op(maat: Vector2i) -> void:
	_st_bewaard = State.s.duplicate(true)
	_st_rust = Ui.rust_modus()
	Ui.zet_rust_modus(true)                 # a walk is a teleport: no waiting
	_st_vp = SubViewport.new()
	_st_vp.size = maat
	_st_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	(Engine.get_main_loop() as SceneTree).root.add_child(_st_vp)
	var shell := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	shell.set_meta("geen_start", true)
	_st_vp.add_child(shell)
	await _st_beelden(4)

## A fresh hotel of `n` guests in this shell, and the game started in it.
func _staand_beurt(n: int, band: int, dag := 2) -> bool:
	Games.stop()
	_wereld(n, band, dag)
	Hotel.start()
	await _st_beelden(3)
	var ok := Games.start(SPEL)
	await _st_beelden(6)
	Hits.plaats()
	return ok

func _staand_af() -> void:
	Games.stop()
	Ui.naamplaten_leeg()
	Hits.wis_alles()
	_st_vp.queue_free()
	await _st_beelden(1)
	Ui.registreer_lagen(null, null, null)
	Ui.vergeet_scherm()
	Ui.zet_rust_modus(_st_rust)
	State.nieuw_spel()
	State.s = _st_bewaard
	Games.hersteek()


## The circle fills the room (the camera stands closer) and the stave lies in
## the panel, empty while the band plays: every seat of eight in view, the stave
## over none of them, and the end card has the panel to itself again.
func test_staand_ligt_de_notenbalk_in_het_paneel() -> void:
	for maat in STAANDE:
		await _staand_op(maat)
		for n in [4, 5, 7, 8]:
			var wat := "%s N %d" % [str(maat), n]
			waar(await _staand_beurt(n, 5 if n >= 7 else 4), "%s: het spel start" % wat)
			await _wacht_op_strook(5.0)
			Hits.plaats()
			waar(Ui.staand() and World.kijkt_dichtbij(), "%s: de camera staat dichterbij" % wat)
			var spel = _spel()
			var kamer := Ui.kamer_deel()
			for id in _stand().get("kring", []):
				var r := World.vlak_van_dier(str(id))
				waar(kamer.grow(3.0).encloses(r), "%s: %s %s zit in beeld" % [wat, str(id), str(r)])
			var t: Dictionary = Hits.debug().get("pakje_tikken", {})
			waar(not t.is_empty() and kamer.encloses(t["rect"]), "%s: het aantal tikken staat in de kamer" % wat)
			if not t.is_empty():
				var standaard := World.vlak_van("band_standaard", Spel.STANDAARD.x, Spel.STANDAARD.y, 0.0)
				var r: Rect2 = t["rect"]
				waar(r.end.y <= standaard.position.y and standaard.position.y - r.end.y <= 130.0,
					"%s: boven de muziekstandaard (%s, %s)" % [wat, str(r), str(standaard)])
				for id in _stand().get("kring", []):
					waar(not r.intersects(World.vlak_van_dier(str(id))), "%s: %s niet voor %s" % [wat, str(r), str(id)])
					var plaat: Dictionary = Hits.debug().get(Ui.PLAAT + str(id), {})
					waar(not plaat.is_empty(), "%s: %s heeft zijn naam" % [wat, str(id)])
					if not plaat.is_empty():
						# over his own head: a plate pushed aside names another animal
						var dier := World.vlak_van_dier(str(id))
						var c: Vector2 = (plaat["rect"] as Rect2).get_center()
						waar(c.x >= dier.position.x and c.x <= dier.end.x and c.y <= dier.get_center().y,
							"%s: de naam van %s bij hem (%s, %s)" % [wat, str(id), str(plaat["rect"]), str(dier)])
			spel._kaart.weg()
			spel._kaart = null
			spel.S["stap"] = "speel"
			spel._balk_neer()
			Hits.plaats()
			var b: Dictionary = Hits.debug().get(BALK, {})
			waar(not b.is_empty(), "%s: de notenbalk staat er" % wat)
			if not b.is_empty():
				waar(Ui.paneel_rect().grow(0.5).encloses(b["rect"]), "%s: in het paneel (%s)" % [wat, str(b["rect"])])
		await _staand_af()

## The pulled circle of an upright phone: the top seat stays, every seat on the
## floor clear of the cushion corner, and none behind the conductor at the wall.
func test_staand_is_de_kring_hoger_en_zit_niemand_achter_de_dirigent() -> void:
	var dirigent := WereldPersoneel.van(KAMER)[0] as Dictionary
	var diep := float(dirigent["x"]) + float(dirigent["z"])
	for n in range(Beurt.KRING_MIN, Beurt.KRING_MAX + 1):
		waar(Beurt.plek(0, n, Spel.REK_STAAND).distance_to(Beurt.plek(0, n)) < 1.0, "N %d: de bovenste blijft" % n)
		for i in n:
			gelijk(Beurt.plek(i, n), Beurt.plek(i, n, 1.0), "N %d: zonder rek blijft alles wat het was" % n)
			var p := Beurt.plek(i, n, Spel.REK_STAAND)
			var q := Beurt.plek(i, n)
			waar(absf((p.x - p.y) - (q.x - q.y)) < 0.01, "N %d plek %d: even breed" % [n, i])
			waar(p.x + p.y >= q.x + q.y - 0.5, "N %d plek %d: naar voren, nooit naar achteren" % [n, i])
			# the cushion corner is x ≥ 79 and z ≥ 71 (`Rooms`)
			waar(p.x < 79.0 or p.y < 71.0, "N %d plek %d %s: niet in de kussenhoek" % [n, i, str(p)])
			waar(p.x >= 8.0 and p.y >= 8.0 and p.x <= 92.0 and p.y <= 84.0, "N %d plek %d %s: op de vloer" % [n, i, str(p)])
			if absf((p.x - p.y) - (float(dirigent["x"]) - float(dirigent["z"]))) < 20.0:
				waar(p.x + p.y > diep, "N %d plek %d %s: vóór de dirigent" % [n, i, str(p)])
