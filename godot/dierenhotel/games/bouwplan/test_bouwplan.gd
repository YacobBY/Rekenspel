extends Proef
## Het bouwplan — de speelzaal (2026-12-11), headless.
##
## Fase 1: the pure turn logic in `beurt.gd` — the plans per group and per day,
## the scale rule, the distractors and the real strip of four they make
## (`Afleiders.vier`), the build order, the closed box, and the text rules
## (HOTEL.md §9).

const SPEL := "bouwplan"
const KAMER := "speelzaal"
const KAART := "bp_kaart"
const STROOK := "bp_kaart_keuzes"
const BORD := "bp_bord"
const PLEK := "bp_plek"
const RUST := "rust_bp_plek"
const LEEG := "bp_leeg"
const Beurt := preload("res://games/bouwplan/beurt.gd")
const Modellen := preload("res://games/bouwplan/modellen.gd")
const Spel := preload("res://games/bouwplan/spel.gd")

const SCHERMEN := [Vector2i(1024, 768), Vector2i(768, 1024), Vector2i(360, 740),
	Vector2i(740, 360)]
## The longest a castle may take to build, with air (Spel.BOUW_MAX_S + start).
const BOUW_WACHT := 14.0

## Every plan for N = 1 … 8 and 60 days in group `band`: the same day gives the
## same plan, the heights add up to the answer, the three distractors are
## known slips inside 1 … 100, and the real strip of four holds the answer once.
func _elke(band: int, fn: Callable) -> void:
	for n in range(1, 9):
		for dag in range(1, 61):
			var p := Beurt.maak(n, band, dag)
			var wat := "groep %d, %d gasten, dag %d: %s %s" % [band, n, dag, str(p["som"]), str(p["hoogtes"])]
			gelijk(str(p), str(Beurt.maak(n, band, dag)), "%s: dezelfde dag, hetzelfde plan" % wat)
			var t := int(p["totaal"])
			var som := 0
			for h in p["hoogtes"]:
				som += int(h)
				waar(int(h) >= 1, "%s: elke tegel minstens 1 hoog" % wat)
			gelijk(som, t, "%s: de hoogtegetallen samen" % wat)
			gelijk(Beurt.blokjes(p).size(), t, "%s: zoveel blokjes in de bouwvolgorde" % wat)
			waar(t >= 1 and t <= Beurt.GRENS, "%s: 1 … 100 blokjes" % wat)
			var liever: Array = p["liever"]
			gelijk(liever.size(), 3, "%s: drie afleiders" % wat)
			for l in liever:
				waar(int(l) != t and int(l) >= 1 and int(l) <= Beurt.GRENS,
					"%s: afleider %s naast %d" % [wat, str(l), t])
				gelijk(liever.count(l), 1, "%s: afleider %s één keer" % [wat, str(l)])
			var strook := Afleiders.vier(t, dag, {"liever": liever, "min": 1, "max": Beurt.GRENS})
			gelijk(strook.size(), 4, "%s: vier knoppen" % wat)
			gelijk(strook.count(t), 1, "%s: precies één goed antwoord" % wat)
			for l in liever:
				waar(strook.has(int(l)), "%s: de afleider %s staat op de strook" % [wat, str(l)])
			var uniek := {}
			for v in strook:
				uniek[v] = true
			gelijk(uniek.size(), 4, "%s: vier verschillende getallen" % wat)
			gelijk(str(strook), str(Afleiders.vier(t, dag, {"liever": liever, "min": 1,
				"max": Beurt.GRENS})), "%s: dezelfde dag, dezelfde strook" % wat)
			waar(Ui.keur_regel(SPEL, str(p["maat"])), "%s: de tweede regel" % wat)
			gelijk(str(Ui.mist_tekens(str(p["som"]) + str(p["maat"]))), "[]", "%s: elk teken in de fonts" % wat)
			fn.call(n, p)

## The first day (from 1) on which `n` guests in group `band` get a plan whose
## keys `wil` match.
func _dag_voor(n: int, band: int, wil: Dictionary) -> int:
	for dag in range(1, 400):
		var p := Beurt.maak(n, band, dag)
		var past := true
		for sleutel in wil:
			if int(p[sleutel]) != int(wil[sleutel]):
				past = false
		if past:
			return dag
	fout("geen dag met %s voor %d gasten in groep %d" % [str(wil), n, band])
	return 1

# ------------------------------------------------------------- de sommen

## Groep 4 (the floor, end of groep 4): s = N + 0 … 2 towers of k (4 … 9) and
## one rest tower r < k, anywhere in the row: T = s·k + r ≤ 100.  5 × 7 + 4 = 39
## (35 = the rest forgotten, 42 = every tower as tall as the tallest, 46 = one
## tower too many).
func test_groep4_een_muur_van_torens() -> void:
	var resten := {}
	_elke(4, func(n: int, p: Dictionary) -> void:
		var s := int(p["s"])
		var k := int(p["k"])
		var r := int(p["r"])
		var wat := "groep 4, %d gasten: %s" % [n, str(p["som"])]
		gelijk(str(p["soort"]), "rij", "%s: een rij torens" % wat)
		waar(s >= 3 and s <= 9, "%s: 3 … 9 torens" % wat)
		waar(s - maxi(n, 3) >= 0 and s - n <= 2, "%s: s = N + 0 … 2 (T = k·N + r)" % wat)
		waar(k >= 4 and k <= 9, "%s: torens van 4 … 9" % wat)
		waar(r >= 1 and r < k, "%s: de rest-toren is lager" % wat)
		gelijk(int(p["totaal"]), s * k + r, "%s: s × k + r" % wat)
		gelijk(int(p["hoogtes"].size()), s + 1, "%s: s + 1 tegels" % wat)
		gelijk(int(p["hoogtes"][int(p["rest_op"])]), r, "%s: de rest-tegel" % wat)
		gelijk(str(p["som"]), "%d × %d + %d =" % [s, k, r], "%s: de somregel" % wat)
		gelijk(str(p["vraag"]), Beurt.T_VRAAG, "%s: de kaartzin" % wat)
		resten[int(p["rest_op"]) == s] = true)
	waar(resten.size() == 2, "de rest-toren staat soms achteraan, soms ergens anders")
	gelijk(str(Beurt.liever_rij(5, 7, 4)), str([35, 42, 46]),
		"5 × 7 + 4: de rest vergeten, alles even hoog, een toren te veel")
	gelijk(Beurt.som_rij(4, 5, 7, 4), "5 × 7 + 4 =", "de som op de kaart")
	gelijk(Beurt.T_RIJ % [5, 7, 4], "5 torens van 7, 1 toren van 4", "de tweede regel")
	var p := Beurt.maak(5, 4, _dag_voor(5, 4, {"s": 5, "k": 7}))
	gelijk(int(p["totaal"]), 35 + int(p["r"]), "vijf gasten, 5 torens van 7")
	# the biggest plan stays under the hundred
	var hoogst := 0
	for n in range(1, 9):
		for dag in range(1, 61):
			hoogst = maxi(hoogst, int(Beurt.maak(n, 4, dag)["totaal"]))
	waar(hoogst > 50 and hoogst <= 100, "groep 4 reikt tot boven de 50, nooit boven 100 (%d)" % hoogst)

## Groep 5: a closed block in layers, the inner cubes out of sight: a × b × h,
## 24 … 100.  3 bij 4, 5 lagen hoog → 60 (36 = only what you see, 48 = one
## layer short, 17 = the layers added instead of multiplied).
func test_groep5_een_blok_in_lagen() -> void:
	_elke(5, func(n: int, p: Dictionary) -> void:
		var a := int(p["a"])
		var b := int(p["b"])
		var h := int(p["h"])
		var wat := "groep 5, %d gasten: %s" % [n, str(p["som"])]
		gelijk(str(p["soort"]), "blok", "%s: een blok" % wat)
		waar(a >= 2 and a <= 4 and b >= 3 and b <= 6 and a <= b, "%s: een laag van a × b" % wat)
		waar(h >= 2 and h <= 6 and h - clampi(n - 3, 2, 6) in [0, 1], "%s: h = N − 3 + 0 … 1 lagen" % wat)
		gelijk(int(p["totaal"]), a * b * h, "%s: a × b × h" % wat)
		waar(int(p["totaal"]) >= 24, "%s: minstens 24 blokjes" % wat)
		waar(int(p["verborgen"]) > 0, "%s: er zitten blokjes binnenin" % wat)
		gelijk(int(p["zichtbaar"]) + int(p["verborgen"]), a * b * h, "%s: te zien + verborgen" % wat)
		waar(p["liever"].has(int(p["zichtbaar"])), "%s: alleen tellen wat je ziet is een afleider" % wat)
		gelijk(str(p["maat"]), "%d bij %d, %d lagen hoog" % [a, b, h], "%s: de tweede regel" % wat)
		gelijk(str(p["vraag"]), Beurt.T_BLOK, "%s: de kaartzin" % wat))
	gelijk(Beurt.zichtbaar(3, 4, 5), 36, "3 × 4 × 5: 36 blokjes te zien")
	gelijk(str(Beurt.liever_blok(3, 4, 5)), str([36, 48, 17]),
		"alleen wat je ziet, een laag te weinig, de lagen erbij")
	var p := Beurt.maak(7, 5, _dag_voor(7, 5, {"a": 3, "b": 4, "h": 5}))
	gelijk(int(p["totaal"]), 60, "3 bij 4, 5 lagen hoog: 60")
	gelijk(str(p["som"]), "3 × 4 × 5 =", "de som op de kaart")

## Groep 3 (only as a floor, `groep3()`): 2 … 4 towers of 2 or 3 and a rest,
## the sum written out without ×: 2 + 2 + 2 + 1 = 7.
func test_groep3_telt_torens_op() -> void:
	groep3()
	_elke(3, func(_n: int, p: Dictionary) -> void:
		var wat := "groep 3: %s" % str(p["som"])
		waar(int(p["totaal"]) <= 14, "%s: hooguit 14 blokjes" % wat)
		waar(int(p["s"]) >= 2 and int(p["s"]) <= 4, "%s: 2 … 4 torens" % wat)
		waar(int(p["k"]) in [2, 3], "%s: torens van 2 of 3" % wat)
		waar(not str(p["som"]).contains("×"), "%s: nog geen keer" % wat))
	gelijk(Beurt.som_rij(3, 3, 2, 1), "2 + 2 + 2 + 1 =", "groep 3: de som uitgeschreven")
	var p := Beurt.maak(3, 3, _dag_voor(3, 3, {"s": 3, "k": 2}))
	gelijk(int(p["totaal"]), 7, "drie gasten: 2 + 2 + 2 + 1 = 7")

## The same N, band and day give the same plan; another day can give another.
func test_dezelfde_dag_hetzelfde_plan() -> void:
	for band in [3, 4, 5]:
		var anders := {}
		for dag in range(1, 61):
			gelijk(str(Beurt.maak(6, band, dag)), str(Beurt.maak(6, band, dag)),
				"groep %d dag %d: vast" % [band, dag])
			anders[str(Beurt.maak(6, band, dag)["som"])] = true
		# groep 3 (six guests) has only 4 towers of 2 or 3: three sums
		waar(anders.size() >= (3 if band == 3 else 5), "groep %d: zestig dagen, %d verschillende sommen" % [band, anders.size()])
	waar(str(Beurt.maak(6, 4, 3)) != str(Beurt.maak(6, 5, 3)), "groep 4 en 5: een ander plan")

# ------------------------------------------------------------- het bouwen

## The cubes in build order: exactly `totaal`, no place twice, every cube on
## the floor or on a cube that came before it, inside the plan; the closed box
## empties without ever showing a number.
func test_de_bouwvolgorde_en_de_kist() -> void:
	for band in [3, 4, 5]:
		for n in range(1, 9):
			for dag in range(1, 21):
				var p := Beurt.maak(n, band, dag)
				var lijst := Beurt.blokjes(p)
				var gezien := {}
				var wat := "groep %d, %d gasten, dag %d" % [band, n, dag]
				for i in lijst.size():
					var c: Vector3i = lijst[i]
					waar(not gezien.has(c), "%s: blokje %s één keer" % [wat, str(c)])
					waar(c.y == 0 or gezien.has(Vector3i(c.x, c.y - 1, c.z)),
						"%s: blokje %s staat op een ander" % [wat, str(c)])
					gezien[c] = true
					if str(p["soort"]) == "rij":
						waar(c.x <= int(p["s"]) and c.y < int(p["hoogtes"][c.x]) and c.z == 0,
							"%s: blokje %s in de rij" % [wat, str(c)])
					else:
						waar(c.x < int(p["b"]) and c.y < int(p["h"]) and c.z < int(p["a"]),
							"%s: blokje %s in het blok" % [wat, str(c)])
				var t := int(p["totaal"])
				gelijk(Beurt.kist(t, 0), 4, "%s: de kist is vol" % wat)
				gelijk(Beurt.kist(t, t), 0, "%s: de kist is leeg" % wat)
				var vorige := 4
				for g in t + 1:
					var nu := Beurt.kist(t, g)
					waar(nu <= vorige, "%s: de kist wordt nooit voller" % wat)
					vorige = nu

# ------------------------------------------------------------- de zinnen

func test_zinnen_volgen_de_tekstregels() -> void:
	for zin in Beurt.vragen():
		waar(Ui.keur_regel(SPEL, zin), "keur_regel: %s" % zin)
	for icoon in [Beurt.ICOON, Beurt.ICOON_TEL, Beurt.ICOON_AF]:
		for zin in Beurt.vragen():
			var heel := "%s %s" % [icoon, zin]
			waar(heel.split(" ", false).size() <= 8 and heel.length() <= 40,
				"met het pictogram: %s" % heel)
	for zin in Beurt.zinnen() + [Beurt.ICOON, Beurt.ICOON_TEL, Beurt.ICOON_AF,
			Beurt.ICOON_MOOI, "🛏"]:
		gelijk(str(Ui.mist_tekens(zin)), "[]", "elk teken in de fonts: %s" % zin)
		for woord in ["fout", "nee", "jammer", "snel"]:
			waar(not zin.to_lower().contains(woord), "%s: niets straffends (%s)" % [zin, woord])
	gelijk(Beurt.T_VRAAG, "Hoeveel blokjes zijn er nodig?", "de kaartzin uit het onderzoek")
	waar(Ui.keur_taak(SPEL, Beurt.TAAK), "het briefje heeft ≤ 6 woorden")

# ================================================================ fase 2
# ------------------------------------------------------------------ harnas

var _laag: Control = null
var _bewaard: Dictionary = {}
var _rust_voor := false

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
func _wereld(n: int, band: int, dag := 2) -> Array:
	State.nieuw_spel()
	State.s["taken"] = []
	State.s["kunnen"] = band - 1 if band > 0 else 5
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

func _foute_knop(goed: int, liever: Array = []) -> String:
	for l in liever:
		if _strook().has("Kn%d" % int(l)):
			return "Kn%d" % int(l)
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

func _plek() -> Dictionary:
	return World.decor_plek(PLEK, KAMER)

func _bord() -> BouwplanBord:
	return _knoop(BORD) as BouwplanBord

func _wacht(s: float) -> void:
	var boom := Engine.get_main_loop() as SceneTree
	await boom.create_timer(s).timeout

func _wacht_op_stap(stap: String, max_s := BOUW_WACHT) -> void:
	var boom := Engine.get_main_loop() as SceneTree
	var t0 := Time.get_ticks_msec()
	while str(_stand().get("stap", "")) != stap and Time.get_ticks_msec() - t0 < int(max_s * 1000.0):
		await boom.process_frame

## Everything the band plays while `fn` runs.
func _hoor(fn: Callable) -> Array[String]:
	var gehoord: Array[String] = []
	var hoor := func(naam: String) -> void: gehoord.append(naam)
	var was := [Snd._wakker, Snd._uit]
	Snd._wakker = true
	Snd._uit = false
	for naam in Snd.WERELD_MS:
		Snd._laatst.erase(naam)
	Snd.gespeeld.connect(hoor)
	fn.call()
	Snd.gespeeld.disconnect(hoor)
	Snd._wakker = bool(was[0])
	Snd._uit = bool(was[1])
	if not Snd._wakker or Snd._uit:
		Snd._zwijg()
	return gehoord

func _luister_tot(stap: String, max_s: float) -> Array[String]:
	var gehoord: Array[String] = []
	var hoor := func(naam: String) -> void: gehoord.append(naam)
	var was := [Snd._wakker, Snd._uit]
	Snd._wakker = true
	Snd._uit = false
	for naam in Snd.WERELD_MS:
		Snd._laatst.erase(naam)
	Snd.gespeeld.connect(hoor)
	await _wacht_op_stap(stap, max_s)
	Snd.gespeeld.disconnect(hoor)
	Snd._wakker = bool(was[0])
	Snd._uit = bool(was[1])
	if not Snd._wakker or Snd._uit:
		Snd._zwijg()
	return gehoord

# ------------------------------------------------------------- aanmelding

func test_aanmelding() -> void:
	waar(Games.lijst().has(SPEL), "de mapscan vindt bouwplan")
	var d := Games.definitie(SPEL)
	gelijk(str(d.get("naam", "")), "Het bouwplan", "naam")
	gelijk(str(d.get("kamer", "")), KAMER, "in de speelzaal")
	gelijk(bool(d.get("stub", true)), false, "geen stub: speelbaar")
	waar(not bool(d.get("vrij", false)), "een rekenspel, geen vrij spel")
	var hs: Dictionary = d.get("hotspot", {})
	gelijk(str(hs.get("obj", "")), Spel.ANKER, "de ingang is verankerd aan de ballenbak")
	gelijk(str(hs.get("rust", "")), RUST, "en hangt aan de rustende bouwplek")
	gelijk(str(hs.get("icoon", "")), Beurt.ICOON, "icoon")
	gelijk(str(hs.get("label", "")), Beurt.KNOP, "label: pictogram én woord")
	var anker := World.mik(Spel.ANKER, KAMER)
	waar(not anker.is_empty(), "de ballenbak staat in de speelzaal")
	gelijk(float(anker.get("x", 0)) + float(hs["dx"]), float(Spel.PLEK_X), "x van de plek")
	gelijk(float(anker.get("z", 0)) + float(hs["dz"]), float(Spel.PLEK_Z), "z van de plek")
	var modellen: Dictionary = d.get("modellen", {})
	for m in [Spel.MODEL_PLEK, Spel.MODEL_KASTEEL]:
		waar(modellen.has(m), "%s wordt aangemeld" % m)
		waar(Art.heeft_model(m), "en Art kent %s" % m)
	waar(d.get("rust_nu", null) is Callable, "de plek in rust volgt de opslag")
	var kan: Callable = d["kan"]
	waar(not kan.call({"gasten": []}), "zonder gasten geen bouwer")
	waar(kan.call({"gasten": [{"bed": ""}, {"bed": "bed1"}]}), "een gast met een bed wel")
	var taak: Dictionary = d.get("taak", {})
	gelijk(str(taak.get("id", "")), SPEL, "taak id")
	gelijk(str(taak.get("kamer", "")), KAMER, "het briefje zegt: in de speelzaal")
	waar(int(taak.get("prio", 0)) >= HotelPrikbord.LAAG, "een gewoon spelkaartje, geen wens")
	waar(not d.has("wens"), "het spel vervult geen wens")

## The site bakes for every plan and every count: no voxel twice, the biggest
## castle with its box stays on the floor the speelzaal keeps free (`mijd`).
func test_de_plek_bakt() -> void:
	var zaal := Rooms.get_kamer(KAMER)
	var vlak := {}
	for m in zaal.mijd:
		if int(m["x0"]) <= Spel.PLEK_X and int(m["x1"]) >= Spel.PLEK_X \
				and int(m["z0"]) <= Spel.PLEK_Z and int(m["z1"]) >= Spel.PLEK_Z:
			vlak = m
	waar(not vlak.is_empty(), "de speelzaal houdt de vloer van de plek vrij (mijd)")
	for band in [3, 4, 5]:
		for n in [1, 4, 8]:
			for dag in [1, 2, 3]:
				var b := Beurt.maak(n, band, dag)
				var t := int(b["totaal"])
				for g in [0, 1, t]:
					var p := {"soort": b["soort"], "hoogtes": b["hoogtes"], "a": b["a"],
						"b": b["b"], "h": b["h"], "gebouwd": g, "kist": Beurt.kist(t, g), "open": g > 0}
					var v := Art.model(Spel.MODEL_PLEK, p)
					var wat := "%s, %d blokjes" % [str(b["som"]), g]
					waar(v.size() > 0, "%s: het model heeft voxels" % wat)
					var plek := {}
					for vox in v:
						var c := Vector3i(int(vox["x"]), int(vox["y"]), int(vox["z"]))
						waar(not plek.has(c), "%s: voxel %s één keer" % [wat, str(c)])
						plek[c] = true
						if not vlak.is_empty():
							var wx := Spel.PLEK_X + c.x
							var wz := Spel.PLEK_Z + c.z
							waar(wx >= int(vlak["x0"]) and wx <= int(vlak["x1"]) + 1
								and wz >= int(vlak["z0"]) and wz <= int(vlak["z1"]) + 1,
								"%s: voxel %s op de vrije vloer" % [wat, str(c)])
	var leeg := Art.model(Spel.MODEL_PLEK, Spel.RUST_LEEG)
	waar(leeg.size() > 0, "de lege plek in rust heeft voxels")

## At rest: the empty site; after a finished turn the castle stays.
func test_de_rustende_plek() -> void:
	alleen_spellen([SPEL])
	_op()
	_wereld(0, 0)
	Games.hersteek()
	var rust := World.decor_plek(RUST, KAMER)
	waar(not rust.is_empty(), "de plek staat er zonder gasten")
	gelijk(str(rust.get("model", "")), Spel.MODEL_PLEK, "een lege plek")
	gelijk(int((rust.get("params", {}) as Dictionary).get("gebouwd", -1)), 0, "zonder kasteel")
	World.naar(KAMER)
	Games.hersteek()
	Hits.plaats()
	waar(Hits.spot("spel_bouwplan") == null, "maar zonder bouwer geen knop")
	_wereld(3, 4)
	World.naar(KAMER)
	Games.hersteek()
	Hits.plaats()
	var knop := Hits.spot("spel_bouwplan")
	waar(knop != null, "met een gast met een bed hangt 🧱 Bouwen er")
	if knop != null:
		gelijk(str(knop.obj), RUST, "aan de rustende plek")
	gelijk(Hotel.spel_taken().filter(func(q): return str(q["spel"]) == SPEL).size(), 1,
		"en het briefje kan op het prikbord")
	waar(Games.start(SPEL), "het spel start")
	waar(World.decor_plek(RUST, KAMER).is_empty(), "de rustende plek gaat weg")
	waar(not _plek().is_empty(), "de eigen plek staat er")
	var b := Beurt.maak(3, 4, 2)
	_kies(int(b["totaal"]))
	await _wacht_op_stap("af")
	Games.stop()
	waar(_plek().is_empty(), "na het spel is de eigen plek weg")
	rust = World.decor_plek(RUST, KAMER)
	gelijk(str(rust.get("model", "")), Spel.MODEL_KASTEEL, "en staat het kasteel er")
	var p: Dictionary = rust.get("params", {})
	gelijk(int(p.get("gebouwd", 0)), int(b["totaal"]), "met alle blokjes")
	gelijk(str(p.get("hoogtes", [])), str(b["hoogtes"]), "volgens het plan van de beurt")
	_af()

# ------------------------------------------------------------ een hele beurt

## Groep 4 through the real strip: the builder walks to the box, the card asks,
## the plan stands large; a miss first (the builder sulks, the same four, the
## box shut, no cube, nothing helps, nothing given), then the right answer: the
## box opens, the castle grows and is counted, one star, the game closes.
func test_een_beurt_in_groep_4() -> void:
	alleen_spellen([SPEL])
	var dag := _dag_voor(5, 4, {"s": 5, "k": 7})
	_op()
	_wereld(5, 4, dag)
	var b := Beurt.maak(5, 4, dag)
	var t := int(b["totaal"])
	var sterren := int(State.s["sterren"])
	waar(Games.start(SPEL), "het spel start")
	gelijk(World.kamer_nu(), KAMER, "de camera is in de speelzaal")
	gelijk(str(_stand().get("stap", "")), "vraag", "eerst de vraag")
	var gast := str(_stand().get("gast", ""))
	var d = World.dier(gast)
	waar(d != null and d.kamer == KAMER, "de bouwer is in de speelzaal")
	if d != null:
		waar(absf(d.x - Spel.GAST_X) + absf(d.z - Spel.GAST_Z) <= 1.0, "bij de kist")
	gelijk(Games.speler(), gast, "de bouwer staat op de spelbalk")
	var pp: Dictionary = _plek().get("params", {})
	gelijk(int(pp.get("gebouwd", -1)), 0, "nog geen blokje")
	waar(not bool(pp.get("open", true)), "de kist is dicht")
	gelijk(str(pp.get("hoogtes", [])), str(b["hoogtes"]), "het plan van de beurt")
	var bord := _bord()
	waar(bord != null, "het plan staat groot in beeld")
	if bord != null:
		gelijk(str(bord.p.get("hoogtes", [])), str(b["hoogtes"]), "met dezelfde hoogtegetallen")
		gelijk(int(bord.p.get("licht", 0)), -1, "geen tegel licht op")
	gelijk(_kaart_tekst("Kolom/Regel"), "%s %s" % [Beurt.ICOON, Beurt.T_VRAAG], "de vraag")
	var keuzes := _strook()
	gelijk(keuzes.size(), 4, "vier getallen")
	# a `spreid` strip: the answer and the slip "rest forgotten" (35); the other
	# slips stand where the day's place for the answer leaves room
	for l in [t, 35]:
		waar(keuzes.has("Kn%d" % l), "%d staat op de strook (%s)" % [l, str(keuzes)])
	waar(keuzes.has("Kn42") or keuzes.has("Kn46"), "een vergissing boven het antwoord (%s)" % str(keuzes))
	# a miss
	var voor := beeld(SPEL)
	var gehoord := _hoor(func() -> void: _druk("Kn35"))
	waar(is_sip(gast), "de bouwer is teleurgesteld")
	waar(mis_wolk(KAART, gast), "🔄 Nog een keer")
	waar(gehoord.has("%s_sip" % Snd.soort_van(gast)) or gehoord.has("zacht"),
		"een zacht, teleurgesteld geluidje (%s)" % str(gehoord))
	gelijk(str(_stand().get("stap", "")), "vraag", "dezelfde vraag")
	gelijk(int(_stand().get("missers", 0)), 1, "de misser is geteld")
	gelijk(int(State.s["sterren"]), sterren, "een misser kost niets en geeft niets")
	gelijk(_kaart_tekst("Kolom/Hulp"), "", "geen hulpregel")
	await _wacht(Ui.MIS_PAUZE + 0.25)
	niets_erbij(voor, beeld(SPEL), "groep 4")
	gelijk(str(_strook()), str(keuzes), "dezelfde vier getallen")
	pp = _plek().get("params", {})
	gelijk(int(pp.get("gebouwd", -1)), 0, "nog steeds geen blokje")
	waar(not bool(pp.get("open", true)), "de kist blijft dicht")
	if _bord() != null:
		gelijk(int(_bord().p.get("licht", 0)), -1, "geen tegel licht op na een misser")
	# the right answer
	var signaal := (State.s["signaal"] as Array).size()
	var goed_gehoord := _hoor(func() -> void: _kies(t))
	waar(goed_gehoord.has("ja"), "dat klopt! (%s)" % str(goed_gehoord))
	gelijk(str(_stand().get("stap", "")), "bouw", "het kasteel gaat groeien")
	# the star, the signal and the castle at the right TAP: leaving during the
	# build show loses nothing (review golf3)
	gelijk(int(State.s["sterren"]), sterren + 1, "de ster bij het goede antwoord")
	gelijk((State.s["signaal"] as Array).size(), mini(signaal + 1, State.SIGNAAL_MAX), "het signaal meteen, met de denktijd")
	await _wacht(Spel.SOM_S + 0.1)
	gelijk(_kaart_tekst("Kolom/Regel"), "%s %s" % [Beurt.ICOON_TEL, Beurt.T_TEL], "tel mee")
	waar(bool(_plek().get("params", {}).get("open", false)), "de kist is open")
	var later := await _luister_tot("af", BOUW_WACHT)
	gelijk(str(_stand().get("stap", "")), "af", "de beurt is af")
	waar(later.any(func(x): return str(x).begins_with("plop")), "de blokjes hoorbaar geteld (%s)" % str(later))
	waar(later.has("hoera"), "hoera (%s)" % str(later))
	gelijk(int(_stand().get("gebouwd", 0)), t, "alle blokjes staan")
	pp = _plek().get("params", {})
	gelijk(int(pp.get("gebouwd", 0)), t, "het kasteel staat")
	gelijk(int(pp.get("kist", -1)), 0, "de kist is leeg")
	gelijk(int(State.s["sterren"]), sterren + 1, "één ster voor het meedoen")
	var sig: Array = State.s["signaal"]
	gelijk(sig.size(), mini(signaal + 1, State.SIGNAAL_MAX), "één keer geteld (State.tel)")
	if not sig.is_empty():
		gelijk(int((sig[sig.size() - 1] as Dictionary)["g"]), 0, "niet in één keer goed")
	gelijk(_kaart_tekst("Kolom/Regel"), "%s %s" % [Beurt.ICOON_AF, Beurt.T_AF], "de slotzin")
	gelijk(_kaart_tekst("Kolom/Rij/Vak"), str(t), "met het aantal blokjes")
	waar(_knoop(STROOK) == null, "geen strook meer")
	await _wacht(Spel.AF_S + 0.3)
	gelijk(Games.actief(), "", "het spel is vanzelf dicht")
	gelijk(int(State.s["sterren"]), sterren + 1, "nog steeds één ster")
	gelijk(str(World.decor_plek(RUST, KAMER).get("model", "")), Spel.MODEL_KASTEEL,
		"het kasteel blijft staan")
	_af()

## Groep 5: the closed block, its three sizes on the plan; 3 × 4 × 5 = 60 with
## "only what you see" (36) first below it when the day's place leaves room
## there; a miss builds nothing.
func test_een_beurt_in_groep_5() -> void:
	alleen_spellen([SPEL])
	var dag := _dag_voor(7, 5, {"a": 3, "b": 4, "h": 5})
	_op()
	_wereld(7, 5, dag)
	var sterren := int(State.s["sterren"])
	waar(Games.start(SPEL), "het spel start")
	gelijk(_kaart_tekst("Kolom/Regel"), "%s %s" % [Beurt.ICOON, Beurt.T_BLOK], "de blokvraag")
	var bord := _bord()
	waar(bord != null and str(bord.p.get("soort", "")) == "blok", "het blok staat groot in beeld")
	var keuzes := _strook()
	waar(keuzes.has("Kn60"), "60 staat op de strook (%s)" % str(keuzes))
	# a `spreid` strip: the place of 60 is the day's; the named slips (36, 48,
	# … all below 60) fill the room below it first, as far as there is room
	var liever: Array = Beurt.maak(7, 5, dag)["liever"]
	var onder := keuzes.find("Kn60")
	for i in mini(onder, liever.size()):
		waar(keuzes.has("Kn%d" % int(liever[i])), "%d staat op de strook (%s)" % [int(liever[i]), str(keuzes)])
	_druk(_foute_knop(60, liever))
	gelijk(int(_stand().get("missers", 0)), 1, "alleen wat je ziet: een misser")
	gelijk(int(_plek().get("params", {}).get("gebouwd", -1)), 0, "geen blokje")
	await _wacht(Ui.MIS_PAUZE + 0.25)
	gelijk(str(_strook()), str(keuzes), "dezelfde vier getallen")
	_kies(60)
	await _wacht_op_stap("af")
	gelijk(int(_stand().get("gebouwd", 0)), 60, "zestig blokjes")
	gelijk(int(State.s["sterren"]), sterren + 1, "één ster")
	_af()

func test_een_beurt_in_groep_3() -> void:
	alleen_spellen([SPEL])
	groep3()
	_op()
	_wereld(3, 3, 2)
	var b := Beurt.maak(3, 3, 2)
	waar(Games.start(SPEL), "het spel start")
	waar(not str(b["som"]).contains("×"), "groep 3: de som uitgeschreven")
	_kies(int(b["totaal"]))
	await _wacht_op_stap("af")
	gelijk(str(_stand().get("stap", "")), "af", "groep 3 bouwt het kasteel")
	_af()

## R2: no star, no cube, no castle in the save before the right answer.
func test_niets_voor_een_goed_antwoord() -> void:
	alleen_spellen([SPEL])
	_op()
	_wereld(7, 4, 2)
	var b := Beurt.maak(7, 4, 2)
	var sterren := int(State.s["sterren"])
	waar(Games.start(SPEL), "het spel start")
	for i in 2:
		_druk(_foute_knop(int(b["totaal"]), b["liever"]))
		await _wacht(Ui.MIS_PAUZE + 0.25)
	gelijk(int(State.s["sterren"]), sterren, "geen ster na missers")
	waar(not State.spel_data(SPEL).has("kasteel"), "geen kasteel in de opslag")
	gelijk(int(_stand().get("gebouwd", -1)), 0, "geen blokje")
	waar(not bool(_plek().get("params", {}).get("open", true)), "de kist is dicht")
	_kies(int(b["totaal"]))
	await _wacht_op_stap("af")
	gelijk(int(State.s["sterren"]), sterren + 1, "pas na goed: de ster")
	waar(State.spel_data(SPEL).has("kasteel"), "en het kasteel")
	_af()

## A reload in the middle of the question gives the SAME question; a reload
## while the castle grows goes on from the cubes that stand.
func test_herladen_geeft_dezelfde_vraag() -> void:
	alleen_spellen([SPEL])
	_op()
	_wereld(4, 4)
	waar(Games.start(SPEL), "het spel start")
	var gast := str(_stand().get("gast", ""))
	var b := Beurt.maak(4, 4, 2)
	var keuzes := _strook()
	_druk(_foute_knop(int(b["totaal"])))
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
	gelijk(str(_stand().get("gast", "")), gast, "dezelfde bouwer")
	gelijk(str(_stand().get("stap", "")), "vraag", "dezelfde vraag staat er")
	gelijk(str(_strook()), str(keuzes), "met dezelfde vier getallen in dezelfde volgorde")
	_kies(int(b["totaal"]))
	await _wacht(Spel.SOM_S + Spel.BOUW_EERST + Spel.BOUW_S * 3.0)
	var half := int(_stand().get("gebouwd", 0))
	waar(half > 0 and half < int(b["totaal"]), "het kasteel staat half (%d)" % half)
	waar(State.bewaar(), "de opslag is geschreven")
	Games.stop()
	State.s = State.standaard()
	waar(State.lees(), "en teruggelezen")
	World.sync(State.s["gasten"])
	waar(Games.start(SPEL), "het spel start opnieuw")
	gelijk(str(_stand().get("stap", "")), "bouw", "het bouwen gaat verder")
	waar(int(_stand().get("gebouwd", 0)) >= half, "vanaf de blokjes die staan")
	# a new day in the middle of the build: the castle still goes on, the star
	# (given at the right tap) is not given again (review golf3)
	var sterren := int(State.s["sterren"])
	Games.stop()
	Hotel.morgen()
	waar(Games.start(SPEL), "het spel start op de nieuwe dag")
	gelijk(str(_stand().get("stap", "")), "bouw", "ook na een nieuwe dag: verder bouwen")
	await _wacht_op_stap("af")
	gelijk(int(_stand().get("gebouwd", 0)), int(b["totaal"]), "en wordt af")
	gelijk(int(State.s["sterren"]), sterren, "geen tweede ster")
	Games.stop()
	var dir := DirAccess.open("user://")
	if dir != null:
		dir.remove("dierenhotel.json")
		dir.remove("dierenhotel.json.tmp")
	State.nieuw_spel()
	_af()

## R2: a missed question comes back UNCHANGED after ⬅ Terug, a new day, another
## band, another hotel size and the animal on the game bar.
func test_een_gemiste_vraag_komt_onveranderd_terug() -> void:
	alleen_spellen([SPEL])
	_op()
	var gasten := _wereld(7, 5, 2)
	waar(Games.start(SPEL), "het spel start")
	var b := Beurt.maak(7, 5, 2)
	var goed := int(b["totaal"])
	var regel := _kaart_tekst("Kolom/Regel")
	var keuzes := _strook()
	var bouwer := str(_stand().get("gast", ""))
	var ander := ""
	for i in 4:
		if str(gasten[i]["id"]) != bouwer:
			ander = str(gasten[i]["id"])
			break
	_druk(_foute_knop(goed))
	gelijk(int(_stand().get("pog", 0)), 1, "een misser")
	await _wacht(Ui.MIS_PAUZE + 0.25)
	for weg in ["⬅ Terug", "een nieuwe dag", "een andere band", "een gast minder",
			"het dier op de balk"]:
		Games.stop()
		match weg:
			"een nieuwe dag":
				Hotel.morgen()
			"een andere band":
				groep3()
				State.s["kunnen"] = 2
				gelijk(State.band(), 3, "nu groep 3")
			"een gast minder":
				(State.s["gasten"] as Array).pop_back()
				World.sync(State.s["gasten"])
			"het dier op de balk":
				State.s["speler"] = ander
		waar(Games.start(SPEL), "%s: het spel start" % weg)
		gelijk(str(_stand().get("stap", "")), "vraag", "%s: de vraag staat nog open" % weg)
		gelijk(int(_stand().get("missers", 0)), 1, "%s: met zijn misser" % weg)
		gelijk(_kaart_tekst("Kolom/Regel"), regel, "%s: dezelfde vraag" % weg)
		gelijk(str(_strook()), str(keuzes), "%s: dezelfde vier getallen" % weg)
		gelijk(str(_plek().get("params", {}).get("hoogtes", [])), str(b["hoogtes"]),
			"%s: hetzelfde plan" % weg)
	gelijk(str(_stand().get("gast", "")), ander, "het gekozen dier is de bouwer")
	_kies(goed)
	waar(str(_stand().get("stap", "")) != "vraag", "nu goed")
	Games.stop()
	State.s.erase("speler")
	_af()

func test_zonder_gasten() -> void:
	alleen_spellen([SPEL])
	_op()
	_wereld(0, 0)
	waar(Games.start(SPEL), "het spel start")
	waar(_knoop(LEEG) != null, "het wolkje zegt dat er nog geen gasten zijn")
	await _wacht(Spel.LEEG_S + 0.3)
	gelijk(Games.actief(), "", "en het spel sluit zichzelf")
	_af()

# ------------------------------------------------------- op vier schermen

func test_op_vier_schermen() -> void:
	var bewaard: Dictionary = State.s.duplicate(true)
	var scherm_terug = Ui.get("_scherm")
	var rust_voor := Ui.rust_modus()
	Ui.zet_rust_modus(true)
	var boom := Engine.get_main_loop() as SceneTree
	for band in [4, 5]:
		for maat in SCHERMEN:
			var wat := "%s groep %d" % [str(maat), band]
			var vp := SubViewport.new()
			vp.size = maat
			vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
			boom.root.add_child(vp)
			var shell = (load("res://scenes/main.tscn") as PackedScene).instantiate()
			shell.set_meta("geen_start", true)
			vp.add_child(shell)
			for _f in 4:
				await boom.process_frame
			_wereld(8, band)
			Hotel.start()
			for _f in 4:
				await boom.process_frame
			waar(Games.start(SPEL), "%s: het spel start" % wat)
			for _f in 4:
				await boom.process_frame
			var kader: Control = shell.get_node("Scherm/Kolom/Middenrij/Kaderdoos/Kader")
			_keur(kader.size, "%s vraag" % wat)
			gelijk(_strook().size(), 4, "%s: vier getallen op de strook" % wat)
			var dbg := Hits.debug()
			var gast := str(_stand().get("gast", ""))
			var dier := World.vlak_van_dier(gast)
			waar(dbg.has(BORD), "%s: het plan staat er" % wat)
			if dbg.has(BORD) and _bord() != null:
				var br: Rect2 = dbg[BORD]["rect"]
				var c := BouwplanBord.cellen(_bord().p)
				waar(br.size.x / c.x >= Spel.cel_min(_bord().p) - 0.5,
					"%s: een tegel op het plan is groot genoeg (%s)" % [wat, str(br)])
				if dier.size.x > 0.0:
					waar(not br.has_point(dier.get_center()),
						"%s: het plan staat niet over de bouwer (%s, %s)" % [wat, str(br), str(dier)])
				for id in [KAART, STROOK]:
					if dbg.has(id):
						var andere: Rect2 = dbg[id]["rect"]
						var snij := br.intersection(andere)
						waar(snij.size.x <= 0.5 or snij.size.y <= 0.5,
							"%s: het plan ligt niet over %s (%s, %s)" % [wat, id, str(br), str(andere)])
			var b := Beurt.maak(8, band, 2)
			_kies(int(b["totaal"]))
			await _wacht_op_stap("af")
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

# ------------------------------------------- R1 met de echte Rekenwacht

var _teller := {"reken": 0, "spel": 0}

func _tel(soort: String) -> void:
	_teller[soort] = int(_teller.get(soort, 0)) + 1

## R1: the only tap is the answer — reken 1 (2 with a miss), spel 0, in every
## group, for a small and a large hotel, checked with the real `Reken.beurt()`.
func test_rekenaandeel() -> void:
	alleen_spellen([SPEL])
	for geval in [[2, 3, true], [1, 4, true], [6, 4, false], [7, 5, false], [8, 5, true]]:
		var n: int = geval[0]
		var band: int = geval[1]
		var mis: bool = geval[2]
		var wat := "groep %d, %d gasten" % [band, n]
		_teller = {"reken": 0, "spel": 0}
		if band == 3:
			groep3()
		_op()
		_wereld(n, band, 2)
		var va_b := _va_begin()
		waar(Games.start(SPEL), "%s: het spel start" % wat)
		var b := Beurt.maak(n, band, 2)
		gelijk(str(_stand().get("stap", "")), "vraag", "%s: de vraag staat er" % wat)
		if mis:
			_tel("reken")
			_druk(_foute_knop(int(b["totaal"])))
			gelijk(str(_stand().get("stap", "")), "vraag", "%s: een misser rondt niets af" % wat)
			await _wacht(Ui.MIS_PAUZE + 0.25)
		_tel("reken")
		_kies(int(b["totaal"]))
		await _wacht_op_stap("af")
		gelijk(str(_stand().get("stap", "")), "af", "%s: de beurt is af" % wat)
		var reken := int(_teller["reken"])
		var spel := int(_teller["spel"])
		waar(reken >= spel + 1, "%s: R1 reken %d >= spel %d + 1" % [wat, reken, spel])
		_va_eind("bouwplan " + wat, _teller, va_b)
		_af()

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

## The PLACE of the right answer on the strip, built as the game screen builds
## it (`spreid`, the card's own seed): every place 0..3 holds it in 10 … 45 % of
## the turns, per band (verify golf3: band 4 was always the 2nd number).
func test_plek_van_het_antwoord_verspreid() -> void:
	for band in [4, 5]:
		var plek := [0, 0, 0, 0]
		var alle := 0
		for n in range(1, 9):
			for dag in range(1, 61):
				for nr in 3:
					var b := Beurt.maak(n, band, dag, nr)
					var t := int(b["totaal"])
					var zaad := (hash(KAART) % 100003) + dag * 17 + nr * 29
					var strook := Afleiders.vier(t, zaad, {"liever": b["liever"], "min": 1,
						"max": Beurt.GRENS, "spreid": true})
					gelijk(strook.count(t), 1, "groep %d N %d dag %d: één goed antwoord" % [band, n, dag])
					plek[strook.find(t)] += 1
					alle += 1
		for i in 4:
			var deel := float(plek[i]) / float(alle)
			waar(deel >= 0.10 and deel <= 0.45, "groep %d: plek %d heeft %.0f %% (%s)" % [band, i, deel * 100.0, str(plek)])

## Review golf3: a second turn on the same day was the same sum (and the castle
## of the first, the answer, still stood in the room).  The turn's number of the
## day goes into the plan: nr 0 is the plan of before, nr 1, 2 … mostly others.
func test_een_tweede_beurt_op_een_dag_is_een_ander_plan() -> void:
	for band in [4, 5]:
		var anders := 0
		var alle := 0
		for n in range(1, 9):
			for dag in range(1, 31):
				var een := Beurt.maak(n, band, dag)
				gelijk(str(een), str(Beurt.maak(n, band, dag, 0)), "nr 0 is het plan van altijd")
				for nr in [1, 2]:
					alle += 1
					if str(Beurt.maak(n, band, dag, nr)["som"]) != str(een["som"]):
						anders += 1
		waar(anders * 10 >= alle * 8, "groep %d: een volgende beurt, een andere som (%d van %d)" % [
			band, anders, alle])
	# in play: a finished turn raises the number, the next start that day asks
	# the plan of number 1
	alleen_spellen([SPEL])
	_op()
	_wereld(3, 4)
	waar(Games.start(SPEL), "het spel start")
	gelijk(int(_stand().get("nr", -1)), 0, "de eerste beurt van de dag")
	var eerste := Beurt.maak(3, 4, 2)
	_kies(int(eerste["totaal"]))
	gelijk(int(State.spel_data(SPEL).get("beurt_nr", 0)), 1, "goed: de teller gaat op")
	await _wacht_op_stap("af")
	await _wacht(Spel.AF_S + 0.3)
	gelijk(Games.actief(), "", "de eerste beurt is dicht")
	waar(Games.start(SPEL), "dezelfde dag nog een keer")
	gelijk(int(_stand().get("nr", -1)), 1, "de tweede beurt van de dag")
	var tweede := Beurt.maak(3, 4, 2, 1)
	gelijk(str(_stand().get("stap", "")), "vraag", "een nieuwe vraag")
	gelijk(_kaart_tekst("Kolom/Rij/Som"), str(tweede["som"]), "het plan van beurt 1")
	waar(str(tweede["som"]) != str(eerste["som"]), "een andere som dan de eerste (%s / %s)" % [
		str(eerste["som"]), str(tweede["som"])])
	_af()

## Review golf3: `range(1, kist + 0)` drew an EMPTY box at `kist 1` while cubes
## still came out of it.  Every box layer 1 … 4 shows cubes, 0 none, a fuller box
## never fewer.
func test_de_open_kist_toont_wat_erin_zit() -> void:
	var b := Beurt.maak(5, 4, 3)
	var vorige := -1
	for kist in 5:
		var p := {"soort": b["soort"], "hoogtes": b["hoogtes"], "a": b["a"], "b": b["b"],
			"h": b["h"], "gebouwd": 0, "kist": kist, "open": true}
		var blokjes := 0
		for vox in Modellen.plek(p):
			var x := int(vox["x"])
			var z := int(vox["z"])
			if x > Modellen.KIST_X and x < Modellen.KIST_X + Modellen.KIST_W - 1 \
					and z > Modellen.KIST_Z and z < Modellen.KIST_Z + Modellen.KIST_D - 1 \
					and int(vox["y"]) >= 1:
				blokjes += 1
		if kist == 0:
			gelijk(blokjes, 0, "een lege kist: geen blokjes")
		else:
			waar(blokjes > vorige, "kist %d: blokjes erin (%d, was %d)" % [kist, blokjes, vorige])
		vorige = blokjes

## Spec §3 step 4 / review golf3: up to 30 cubes the castle grows cube by cube;
## a bigger one a whole tower (row plan) or a whole layer (block) per tick, so
## the card counts the table that is built, never in twos.
func test_het_bouwen_telt_per_toren_of_laag() -> void:
	for band in [4, 5]:
		for n in range(1, 9):
			for dag in range(1, 21):
				var p := Beurt.maak(n, band, dag)
				var t := int(p["totaal"])
				var st := Beurt.stappen(p)
				var wat := "groep %d %s" % [band, str(p["som"])]
				gelijk(st.back(), t, "%s: het laatste is het hele kasteel" % wat)
				for i in range(1, st.size()):
					waar(st[i] > st[i - 1], "%s: elke tik komt er iets bij" % wat)
				if t <= Beurt.PER_STUK_MAX:
					gelijk(st.size(), t, "%s: blokje voor blokje" % wat)
				elif str(p["soort"]) == "rij":
					var verwacht: Array[int] = []
					var som := 0
					for h in p["hoogtes"]:
						som += int(h)
						verwacht.append(som)
					gelijk(str(st), str(verwacht), "%s: toren voor toren" % wat)
				else:
					gelijk(st.size(), int(p["h"]), "%s: laag voor laag" % wat)
					gelijk(st[0], int(p["a"]) * int(p["b"]), "%s: een laag is a × b" % wat)
	gelijk(str(Beurt.stappen({"soort": "rij", "hoogtes": [7, 7, 4, 7, 7, 7]})),
		str([7, 14, 18, 25, 32, 39]), "5 × 7 + 4: 7, 14, 18, 25, 32, 39")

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

## The board, laid out on an upright phone, lies whole in the ROOM part, never
## over the animal of the turn, and the animal stands whole in the room.
func _keur_staand(bord_id: String, gast: String, wat: String) -> Rect2:
	Hits.plaats()
	waar(Ui.staand(), "%s: een staande telefoon" % wat)
	var d: Dictionary = Hits.debug().get(bord_id, {})
	waar(not d.is_empty(), "%s: het bord staat er" % wat)
	if d.is_empty():
		return Rect2()
	var b: Rect2 = d["rect"]
	var kamer := Ui.kamer_deel()
	waar(kamer.grow(0.5).encloses(b), "%s: het bord %s in de kamer %s" % [wat, str(b), str(kamer)])
	var dier := World.vlak_van_dier(gast)
	var snij := b.intersection(dier)
	waar(snij.size.x <= 0.5 or snij.size.y <= 0.5,
		"%s: het bord %s ligt niet over het dier van de beurt %s" % [wat, str(b), str(dier)])
	waar(kamer.grow(2.0).encloses(dier), "%s: het dier %s staat heel in de kamer" % [wat, str(dier)])
	return b

func test_staand_groeit_het_kasteel_op_het_bouwplan() -> void:
	for maat in STAANDE:
		await _staand_op(maat)
		for band in [4, 5]:
			var wat := "%s groep %d" % [str(maat), band]
			waar(await _staand_beurt(5 if band == 4 else 7, band), "%s: het spel start" % wat)
			var gast := str(_stand().get("gast", ""))
			var vraag := _keur_staand(BORD, gast, wat)
			var spel = Games._knoop
			var p: Dictionary = spel.bord_params()
			waar(not p.has("toren") and not p.has("lagen"), "%s: vóór het antwoord bouwt er niets (R2)" % wat)
			var cel: float = _bord()._cel()
			waar(cel * 0.62 >= 12.0 if band == 4 else cel * 0.7 >= 12.0, "%s: de getallen zijn te lezen (%.1f)" % [wat, cel])
			# the right answer: the towers (or the layers) grow on the plan
			spel.S["stap"] = "bouw"
			spel.S["gebouwd"] = spel.goed()
			spel._teken()
			var klaar := _keur_staand(BORD, gast, wat + ", gebouwd")
			p = spel.bord_params()
			if band == 4:
				waar(bool(p.get("toren", false)) and int(p["gebouwd"]) == spel.goed(), "%s: de torens staan op het plan" % wat)
				waar(klaar.size.y > vraag.size.y + 40.0, "%s: het papier groeit mee (%s, %s)" % [wat, str(vraag), str(klaar)])
				gelijk(klaar.end.y, vraag.end.y, "%s: de tegels blijven op hun plaats" % wat)
			else:
				gelijk(int(p.get("lagen", -1)), int(p["h"]), "%s: elke laag staat" % wat)
				gelijk(klaar, vraag, "%s: het blok blijft staan" % wat)
			waar(absf(_bord()._cel() - cel) < 0.5, "%s: en houdt zijn maat (%.1f, %.1f)" % [wat, cel, _bord()._cel()])
		await _staand_af()
