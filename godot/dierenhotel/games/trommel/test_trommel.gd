extends Proef
## trommel — De koekjestrommel in de bakkerij, headless.
##
## Phase 1: the pure turn logic of `beurt.gd` for every band, every number of
## guests and sixty days: the design's examples, the scale rule, determinism,
## exactly one right number on every strip, classic slips as the wrong ones,
## the strip after a nap, and every sentence inside the text rules.

const SPEL := "trommel"
const Beurt := preload("res://games/trommel/beurt.gd")

func _zin_ok(zin: String) -> bool:
	return Ui.keur_regel(SPEL, zin) and Ui.mist_tekens(zin).is_empty()

func _font() -> void:
	if Ui.thema == null or Ui.thema.default_font == null:
		Ui._bouw_thema(17)

# ------------------------------------------------------------------ de som

## The design's examples, pinned with `bouw` (the turn from its own numbers).
func test_de_voorbeelden_uit_het_ontwerp() -> void:
	var b4 := Beurt.bouw(4, 4, 2, 9, 0)
	gelijk(int(b4["per_dag"]), 8, "groep 4: 4 gasten × 2 = 8 per dag")
	gelijk(int(b4["totaal"]), 72, "groep 4: een trommel van 72")
	gelijk(str(b4["som_dagen"]), "72 : 8 = __", "groep 4: de som met het vakje")
	gelijk(Beurt.goed(b4, "dagen"), 9, "groep 4: 72 : 8 = 9")
	gelijk(int(b4["kaarten"]), 1, "groep 4: één kaart")
	gelijk(b4["keuzes_rest"], [], "groep 4: geen restkaart")
	gelijk(Beurt.verloop(b4), [72, 64, 56, 48, 40, 32, 24, 16, 8, 0], "groep 4: dag na dag leeg")
	var b5 := Beurt.bouw(5, 6, 3, 5, 10)
	gelijk(int(b5["per_dag"]), 18, "groep 5: 6 gasten × 3 = 18 per dag")
	gelijk(int(b5["totaal"]), 100, "groep 5: een trommel van 100")
	gelijk(str(b5["som_dagen"]), "100 : 18 = __ rest …", "groep 5: eerst de hele dagen")
	gelijk(str(b5["som_rest"]), "100 : 18 = 5 rest __", "groep 5: dan de rest")
	gelijk(Beurt.goed(b5, "dagen"), 5, "groep 5: 5 hele dagen")
	gelijk(Beurt.goed(b5, "rest"), 10, "groep 5: 10 over")
	gelijk(int(b5["kaarten"]), 2, "groep 5: twee kaarten")
	waar(Beurt.slips(b5, "dagen").has(6), "groep 5: 6 dagen (de rest als dag geteld) is een vergissing")
	waar(Beurt.slips(b5, "rest").has(28) and Beurt.slips(b5, "rest").has(8), "groep 5: 28 (een dag te vroeg) en 8 (te weinig voor een dag)")
	gelijk(Beurt.verloop(b5), [100, 82, 64, 46, 28, 10], "groep 5: dag na dag, 10 blijft over")
	groep3()
	var b3 := Beurt.bouw(3, 3, 1, 4, 0)
	gelijk(int(b3["totaal"]), 12, "groep 3: 3 gasten × 1, trommel van 12")
	gelijk(str(b3["som_dagen"]), "12 koekjes, elke dag 3", "groep 3: geen deelteken")
	gelijk(Beurt.goed(b3, "dagen"), 4, "groep 3: 4 dagen")

## The generator per band: the ranges of the design for N = 1..8 and sixty days.
func test_bereik_per_band_en_n() -> void:
	groep3()
	for band in [3, 4, 5]:
		for n in range(1, 9):
			for dag in range(1, 61):
				var o := Beurt.maak(n, band, dag)
				var wat := "groep %d, N %d, dag %d" % [band, n, dag]
				var d := int(o["per_dag"])
				var t := int(o["totaal"])
				var dd := int(o["dagen"])
				var r := int(o["rest"])
				gelijk(int(o["n"]), n, wat + ": N")
				gelijk(d, n * int(o["per"]), wat + ": per dag = N · p")
				gelijk(t, d * dd + r, wat + ": T = d · D + R (= k·N + r)")
				waar(int(o["per"]) >= 1 and int(o["per"]) <= Beurt.P_MAX, wat + ": p 1 … 9")
				waar(t <= int(Beurt.MAX_T[band]), wat + ": T ≤ %d (%d)" % [int(Beurt.MAX_T[band]), t])
				match band:
					4:
						waar(d >= 3 and d <= 10, wat + ": een tafel tot 10 (d %d)" % d)
						waar(dd >= 3 and dd <= 10, wat + ": 3 … 10 dagen (%d)" % dd)
						gelijk(r, 0, wat + ": precies")
					5:
						waar(d >= 6 and d <= 20, wat + ": 6 … 20 per dag (%d)" % d)
						waar(dd >= 2 and dd <= 9, wat + ": 2 … 9 dagen (%d)" % dd)
						waar(r >= 1 and r < d, wat + ": een rest 1 … d − 1 (%d, %d)" % [r, d])
					3:
						waar(dd >= 2 and dd <= 5, wat + ": 2 … 5 dagen")
						gelijk(r, 0, wat + ": precies")

## Same arguments, same turn; another day or N, another turn somewhere.
func test_dezelfde_argumenten_dezelfde_beurt() -> void:
	for band in [4, 5]:
		for n in range(1, 9):
			gelijk(Beurt.maak(n, band, 7), Beurt.maak(n, band, 7), "groep %d N %d: dezelfde beurt" % [band, n])
			gelijk(Beurt.maak(n, band, 7, 1), Beurt.maak(n, band, 7, 1), "groep %d N %d: beurt 2 ook" % [band, n])
		var tins := {}
		for dag in range(1, 15):
			tins[int(Beurt.maak(4, band, dag)["totaal"])] = true
		waar(tins.size() >= 3, "groep %d: over twee weken minstens drie trommels (%s)" % [band, str(tins.keys())])

## Every strip: four different numbers, small to large, exactly one right,
## the wrong ones classic slips inside the plausible range; the right one
## somewhere on every place of the strip.
## Bevinding 1 (2026-12-11): the right number stood second in 300 of 480
## band-4 strips.  Over N = 1..8 × 60 days per band (the strip as the game
## screen shows it, `Beurt.keuzes` = `spel.gd::_keuzes`) every place holds the
## right number in 15–35 % of the turns; band 5 also on the rest card.
func test_plek_van_het_goede_getal_gespreid() -> void:
	for band in [4, 5]:
		for welke in (["dagen", "rest"] if band >= 5 else ["dagen"]):
			var tel := [0, 0, 0, 0]
			var totaal := 0
			for n in range(1, 9):
				for dag in range(1, 61):
					var o := Beurt.maak(n, band, dag)
					var k: Array = Beurt.keuzes(o, welke, 0)
					gelijk(k, o["keuzes_" + welke], "band %d %s: de strook van het scherm" % [band, welke])
					tel[k.find(Beurt.goed(o, welke))] += 1
					totaal += 1
			for p in 4:
				var pct: float = 100.0 * int(tel[p]) / totaal
				waar(pct >= 15.0 and pct <= 35.0,
					"band %d %s: plek %d heeft %.1f %% (%s)" % [band, welke, p + 1, pct, str(tel)])


## Bevinding (minor, 2026-12-11): a 0 on the rest strip could be struck out
## without calculating (the rest is ≥ 1 in band 5), also after a nap.
func test_geen_nul_op_de_reststrook() -> void:
	for n in range(1, 9):
		for dag in range(1, 61):
			var o := Beurt.maak(n, 5, dag)
			waar(int(o["rest"]) >= 1, "N %d dag %d: rest ≥ 1" % [n, dag])
			for w in 3:
				waar(not Beurt.keuzes(o, "rest", w).has(0), "N %d dag %d wissel %d: geen 0" % [n, dag, w])

## What a child who picks by the SHAPE of the strip alone wins, on average:
## among the numbers with a next-door number on the strip (`buur`), among the
## loners (`eenling`), the middle of three in a row (`midden`), the top or the
## bottom of three in a row, the one halfway between two others (`helft`).
## Each falls back to any of the four when its rule finds nothing.
static func vorm_kansen(k: Array, g: int) -> Dictionary:
	var met: Array = []
	var zonder: Array = []
	var binnen: Array = []
	var top: Array = []
	var bodem: Array = []
	var helft: Array = []
	for c in k:
		var v := int(c)
		if k.has(v - 1) or k.has(v + 1):
			met.append(v)
		else:
			zonder.append(v)
		if k.has(v - 1) and k.has(v + 1):
			binnen.append(v)
		if k.has(v - 1) and k.has(v - 2):
			top.append(v)
		if k.has(v + 1) and k.has(v + 2):
			bodem.append(v)
		for a in k:
			if int(a) < v and k.has(2 * v - int(a)) and not helft.has(v):
				helft.append(v)
	var uit := {}
	for paar in [["buur", met], ["eenling", zonder], ["midden", binnen], ["top", top],
			["bodem", bodem], ["helft", helft]]:
		var pool: Array = paar[1] if not (paar[1] as Array).is_empty() else k
		uit[paar[0]] = (1.0 / float(pool.size())) if pool.has(g) else 0.0
	return uit

## Review 2026-12-11 (3b): D − 1 and D + 1 were always first on the strip, so
## "the middle of three in a row" and "the one with a neighbour" won without a
## sum.  Over N 1..8 × 60 days × two turns a day, per card: no shape rule wins
## more than 40 % (blind tapping: 25 %), the answer is never the middle of three
## in a row nor halfway between two choices, and it has a next-door number on
## the strip in 25–75 % of the strips, not always.
func test_de_vorm_van_de_strook_verraadt_niets() -> void:
	for band in [4, 5]:
		for welke in (["dagen", "rest"] if band >= 5 else ["dagen"]):
			for wissel in [0, 1]:
				var som := {}
				var met_buur := 0
				var totaal := 0
				for n in range(1, 9):
					for dag in range(1, 61):
						for nr in [0, 1]:
							var o := Beurt.maak(n, band, dag, nr)
							var k: Array = Beurt.keuzes(o, welke, wissel)
							var g := Beurt.goed(o, welke)
							var kans := vorm_kansen(k, g)
							for regel in kans.keys():
								som[regel] = float(som.get(regel, 0.0)) + float(kans[regel])
							if k.has(g - 1) or k.has(g + 1):
								met_buur += 1
							waar(not (k.has(g - 1) and k.has(g + 1)),
								"band %d %s N %d dag %d: niet het midden van drie (%s)" % [band, welke, n, dag, str(k)])
							totaal += 1
				var wat := "band %d %s wissel %d" % [band, welke, wissel]
				print("[vorm] trommel %s: %s, buur op de strook %d van %d" % [wat, str(som), met_buur, totaal])
				for regel in som.keys():
					var pct := 100.0 * float(som[regel]) / float(totaal)
					waar(pct <= 40.0, "%s: de regel \"%s\" wint %.1f %%" % [wat, regel, pct])
				waar(met_buur * 4 >= totaal and met_buur * 4 <= totaal * 3,
					"%s: een buurgetal in %d van %d" % [wat, met_buur, totaal])

## Review 2026-12-11 (1): the tin laid every biscuit in rows of ten with a gap
## after five, so with d = 5 or 10 a day was a half row or a row — the answer
## could be counted off the rows before the tap (at N = 5 in band 4 in EVERY
## turn).  Now no row, half row or day is a whole number of the other.
func test_de_rijen_tellen_de_dagen_niet_voor() -> void:
	groep3()
	var negen := 0
	for band in [3, 4, 5]:
		for n in range(1, 9):
			for dag in range(1, 61):
				for nr in [0, 1]:
					var o := Beurt.maak(n, band, dag, nr)
					var d := int(o["per_dag"])
					var w := TrommelBeeld.rij(o)
					var wat := "groep %d N %d dag %d: %d per dag, rijen van %d" % [band, n, dag, d, w]
					waar(not TrommelBeeld.telbaar(d, w), wat)
					waar(w % d != 0 and d % w != 0, wat + ": een rij is geen hele dag")
					var na := TrommelBeeld.spleet_na(w)
					if na > 0:
						waar(na % d != 0 and d % na != 0, wat + ": een halve rij ook niet")
					if w != TrommelBeeld.RIJ:
						negen += 1
	waar(negen > 0, "soms rijen van negen (%d)" % negen)
	var vijf := Beurt.bouw(4, 5, 2, 7, 0)
	gelijk(TrommelBeeld.rij(vijf), 9, "70 : 10 — rijen van negen")
	gelijk(TrommelBeeld.rij(Beurt.bouw(4, 4, 2, 9, 0)), 10, "72 : 8 — rijen van tien")

## Review 2026-12-11 (7): eight or nine biscuits on one ring overlapped.  The
## biscuits of a plate lie apart and on the plate.
func test_koekjes_op_een_bordje_liggen_los() -> void:
	var r := TrommelBeeld.KOEK_BORD
	for p in range(1, Beurt.P_MAX + 1):
		var pt: Array = TrommelBeeld.bord_punten(p)
		gelijk(pt.size(), p, "%d koekjes op het bordje" % p)
		for i in pt.size():
			var a: Vector2 = pt[i]
			waar(a.length() + r <= TrommelBeeld.BORD * 0.42, "p %d: koekje %d op het bordje" % [p, i])
			for j in range(i + 1, pt.size()):
				var b: Vector2 = pt[j]
				waar(a.distance_to(b) >= 2.0 * r, "p %d: koekje %d en %d liggen los (%.2f)" % [p, i, j, a.distance_to(b)])

func test_elke_strook_heeft_een_goed_antwoord() -> void:
	groep3()
	var plekken := {"dagen": {}, "rest": {}}
	var een_te_veel := [0, 0]
	for band in [3, 4, 5]:
		for n in range(1, 9):
			for dag in range(1, 61):
				var o := Beurt.maak(n, band, dag)
				for welke in (["dagen", "rest"] if band >= 5 else ["dagen"]):
					var wat := "groep %d, N %d, dag %d, %s" % [band, n, dag, welke]
					var k: Array = o["keuzes_" + welke]
					var g := Beurt.goed(o, welke)
					gelijk(k.size(), 4, wat + ": vier getallen (%s)" % str(k))
					var goed_n := 0
					var gezien := {}
					for c in k:
						if Beurt.keur(o, welke, int(c)):
							goed_n += 1
						waar(not gezien.has(int(c)), wat + ": geen getal twee keer (%s)" % str(k))
						gezien[int(c)] = true
						var gr := Beurt.grenzen(o, welke)
						waar(int(c) >= gr.x and int(c) <= gr.y, wat + ": %d past (%s)" % [int(c), str(k)])
						if int(c) != g:
							waar(Beurt.slips(o, welke).has(int(c)) or absi(int(c) - g) <= 10,
								wat + ": %d is een vergissing of een buur" % int(c))
					gelijk(goed_n, 1, wat + ": precies één goed (%s)" % str(k))
					var gesorteerd := k.duplicate()
					gesorteerd.sort()
					gelijk(k, gesorteerd, wat + ": klein naar groot")
					if band >= 4:
						(plekken[welke] as Dictionary)[k.find(g)] = true
					if welke == "dagen" and band >= 5:
						een_te_veel[0] += 1 if (k.has(g + 1) or k.has(int(o["rest"]))) else 0
						een_te_veel[1] += 1
	for welke in ["dagen", "rest"]:
		for p in 4:
			waar((plekken[welke] as Dictionary).has(p), "%s: het goede getal staat ook eens op plek %d" % [welke, p + 1])
	# the strip's shape may not give the answer away (`test_de_vorm_…`), so the
	# day too many is no longer on every strip; a "rest as a day" slip (D + 1, or
	# the rest R read as days) still is on a good part of them
	print("[vorm] trommel groep 5: een dag te veel of de rest als dagen %d van %d" % een_te_veel)
	waar(een_te_veel[0] * 5 >= een_te_veel[1] * 2,
		"groep 5: vaak staat een dag te veel of de rest als dagen erbij (%d van %d)" % een_te_veel)

## After a nap: the same right number, three new wrong ones where possible,
## still four, still one right, the same after a "reload" (pure function).
func test_na_een_dutje_nieuwe_foute_getallen() -> void:
	var nieuw := 0
	var totaal := 0
	for band in [4, 5]:
		for n in range(1, 9):
			for dag in range(1, 31):
				var o := Beurt.maak(n, band, dag)
				for welke in (["dagen", "rest"] if band >= 5 else ["dagen"]):
					var wat := "groep %d, N %d, dag %d, %s" % [band, n, dag, welke]
					var oud: Array = o["keuzes_" + welke]
					var na: Array = Beurt.keuzes(o, welke, 1)
					gelijk(na, Beurt.keuzes(o, welke, 1), wat + ": na een dutje vast")
					gelijk(Beurt.keuzes(o, welke, 0), oud, wat + ": wissel 0 is de eigen strook")
					gelijk(na.size(), 4, wat + ": vier getallen")
					waar(na.has(Beurt.goed(o, welke)), wat + ": hetzelfde goede getal")
					var anders := 0
					for c in na:
						if not oud.has(c):
							anders += 1
					totaal += 1
					if anders == 3:
						nieuw += 1
	waar(nieuw * 10 >= totaal * 9, "na een dutje bijna altijd drie nieuwe foute (%d van %d)" % [nieuw, totaal])

# ------------------------------------------------------------------ teksten

func test_elke_zin_past() -> void:
	_font()
	for zin in Beurt.zinnen():
		waar(_zin_ok(zin), "past (≤ 8 woorden, ≤ 40 tekens, in de letters): %s" % zin)
		waar(not zin.to_lower().contains("raad") and not zin.to_lower().contains("gok"), "nooit raden: %s" % zin)
	waar(Ui.keur_taak(SPEL, Beurt.T_TAAK), "het briefje: %s" % Beurt.T_TAAK)
	gelijk(Beurt.zin(Beurt.bouw(4, 4, 2, 9, 0), "dagen"), "📅 Na hoeveel dagen is de trommel leeg?", "groep 4, letterlijk")
	for zin in [Beurt.T_DAGEN, Beurt.T_TAAK]:
		waar(not zin.contains("mee"), "geen \"gaat mee\" (meegaan = duren, of meekomen?): %s" % zin)
	gelijk(Beurt.zin(Beurt.bouw(5, 6, 3, 5, 10), "dagen"), "📅 Hoeveel hele dagen kunnen ze eten?", "groep 5 kaart 1")
	gelijk(Beurt.zin(Beurt.bouw(5, 6, 3, 5, 10), "rest"), "🍪 Hoeveel koekjes blijven er over?", "groep 5 kaart 2")
	groep3()
	for band in [3, 4, 5]:
		for n in range(1, 9):
			for dag in range(1, 11):
				var o := Beurt.maak(n, band, dag)
				for welke in (["dagen", "rest"] if band >= 5 else ["dagen"]):
					waar(_zin_ok(Beurt.zin(o, welke)), "de kaart past: %s" % Beurt.zin(o, welke))
					gelijk(Ui.mist_tekens(str(o["som_" + welke])).size(), 0, "de som in de letters: %s" % str(o["som_" + welke]))
					for c in o["keuzes_" + welke]:
						gelijk(Ui.mist_tekens(Beurt.knop(welke, int(c))).size(), 0, "de knop: %s" % Beurt.knop(welke, int(c)))
				if band >= 4:
					waar(str(o["som_dagen"]).contains(" : "), "groep %d: het echte deelteken" % band)
					waar(str(o["som_dagen"]).contains(Beurt.GAT), "groep %d: het vakje in het gat" % band)
				else:
					waar(not str(o["som_dagen"]).contains(":"), "groep 3: geen deelteken")

# =================================================================== fase 2

const KAMER := "bakkerij"
const KAART := "tr_som"
const STROOK := "tr_som_keuzes"
const BEELD := "tr_beeld"
const TAG := "tr_tal"
const TROMMEL := "tr_trommel"
const RUST := "rust_tr_trommel"
const Spel := preload("res://games/trommel/spel.gd")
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

func _wereld(n: int, band: int, dag := 2, vol := false) -> Array:
	State.nieuw_spel()
	if vol:
		_alle_bedden()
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
		if band < State.BAND_MIN:
			groep3()
			State.s["kunnen"] = band
		else:
			State.vloer = State.BAND_MIN
		gelijk(State.band(), band, "de band is %d bij %d gasten" % [band, n])
	return uit

func _alle_bedden() -> void:
	Rooms.herstel()
	for kamer in ["kamer1", "kamer2"]:
		for _i in 8:
			if Rooms.vrije_bedplekken(kamer).is_empty():
				break
			if Rooms.meubel_zet(kamer, "bed").is_empty():
				break
	State.s["meubels"] = Rooms.meubels()
	State.s["meubelNr"] = Rooms.nr_stand()

func _bedden_terug() -> void:
	Rooms.herstel()
	Hotel.herstel_inrichting()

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

func _strook() -> Array[String]:
	var uit: Array[String] = []
	var strook := _knoop(STROOK)
	var rij := strook.get_node_or_null("Rij") if strook != null else null
	if rij == null:
		return uit
	for k in rij.get_children():
		uit.append(str(k.name))
	return uit

func _strook_teksten() -> Array[String]:
	var uit: Array[String] = []
	var strook := _knoop(STROOK)
	var rij := strook.get_node_or_null("Rij") if strook != null else null
	if rij == null:
		return uit
	for k in rij.get_children():
		uit.append(Proef._wat_er_staat(k as Control) if k is Control else str(k.name))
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

func _beurt() -> Dictionary:
	var spel := _spel()
	return spel.beurt() if spel != null else {}

func _beeld() -> TrommelBeeld:
	return _knoop(BEELD) as TrommelBeeld

## The params of the tin in the room (the voxel model on the table).
func _blik() -> Dictionary:
	return World.decor_plek(TROMMEL, KAMER).get("params", {})

func _probe() -> String:
	var spel := _spel()
	return str(spel.probe_regel()) if spel != null else ""

func _wacht(s: float) -> void:
	var boom := Engine.get_main_loop() as SceneTree
	await boom.create_timer(s).timeout

func _knopnamen(k: Array) -> Array[String]:
	var uit: Array[String] = []
	for g in k:
		uit.append("Kn%d" % int(g))
	return uit

func _foute_keuze(goed: int) -> String:
	for k in _strook():
		if k != "Kn%d" % goed:
			return k
	return ""

# ------------------------------------------------------------- aanmelding

func test_de_definitie_in_de_bakkerij() -> void:
	waar(Games.lijst().has(SPEL), "de mapscan vindt de koekjestrommel")
	var d := Games.definitie(SPEL)
	gelijk(str(d.get("naam", "")), "De koekjestrommel", "de naam")
	gelijk(str(d.get("kamer", "")), KAMER, "het spel staat in de bakkerij")
	gelijk(d.get("stub", true), false, "geen stub")
	waar(not bool(d.get("vrij", false)), "een rekenspel, geen vrij spel")
	var hs: Dictionary = d.get("hotspot", {})
	gelijk(str(hs.get("obj", "")), RUST, "de knop hangt aan de trommel")
	gelijk(str(hs.get("icoon", "")), Beurt.ICOON, "pictogram")
	gelijk(str(hs.get("label", "")), Beurt.T_KNOP, "pictogram én woord")
	waar(Art.heeft_model(Spel.MODEL), "Art kent het model")
	var rust: Array = d.get("rust", [])
	gelijk(rust.size(), 1, "één rustspul: de trommel")
	var taak: Dictionary = d.get("taak", {})
	gelijk(str(taak.get("id", "")), SPEL, "taak id")
	gelijk(str(taak.get("kamer", "")), KAMER, "het briefje zegt: in de bakkerij")
	waar(Ui.keur_taak(SPEL, str(taak.get("tekst", ""))), "het briefje heeft ≤ 6 woorden")
	var unlock: Callable = d["unlock"]
	waar(not unlock.call(0, 4), "zonder gasten niet")
	waar(unlock.call(1, 4), "vanaf de eerste gast")

## The tin stands on the little table (17 × 17 round (92, 82), top y 10), it
## bakes open, closed and empty.
func test_de_trommel_staat_op_de_tafel() -> void:
	for params in [{}, {"open": true}, {"open": true, "leeg": true}]:
		var v: Array = TrommelModellen.trommel(params)
		waar(v.size() > 30, "%s: voxels (%d)" % [str(params), v.size()])
		for vox in v:
			var wx := Spel.TROMMEL_X + float(vox["x"])
			var wz := Spel.TROMMEL_Z + float(vox["z"])
			waar(wx >= 84.0 and wx <= 102.0 and wz >= 74.0 and wz <= 90.0,
				"%s: op de tafel (%d, %d)" % [str(params), int(wx), int(wz)])
			waar(int(vox["y"]) >= 0 and int(vox["y"]) <= 8, "%s: laag genoeg" % str(params))
		for g in [2, 3, 4]:
			var p = Art.plaat(Spel.MODEL, g, params)
			waar(p != null and p.w > 0 and p.h > 0, "%s: bakt op g=%d" % [str(params), g])

# ------------------------------------------------------------ een hele beurt

## A whole turn per band through the real strip: a miss first (the animal
## sulks, no day passes, the same four), then the right one(s).
func test_een_beurt_per_band() -> void:
	for geval in [[2, 3], [4, 4], [7, 5]]:
		var n: int = geval[0]
		var band: int = geval[1]
		_op()
		_wereld(n, band)
		var sterren := int(State.s["sterren"])
		var signaal := (State.s["signaal"] as Array).size()
		waar(Games.start(SPEL), "band %d: het spel start" % band)
		gelijk(World.kamer_nu(), KAMER, "band %d: de camera staat in de bakkerij" % band)
		waar(not World.decor_plek(TROMMEL, KAMER).is_empty(), "band %d: de trommel staat er" % band)
		var b := _beurt()
		gelijk(b, Beurt.maak(n, band, 2, 0), "band %d: de beurt komt uit N/band/dag" % band)
		gelijk(str(_stand().get("stap", "")), "dagen", "band %d: de eerste vraag" % band)
		var gast := str(_stand().get("gast", ""))
		var dg = World.dier(gast)
		waar(dg != null and dg.kamer == KAMER, "band %d: het dier is in de bakkerij" % band)
		gelijk(_kaart_tekst("Kolom/Regel"), Beurt.zin(b, "dagen"), "band %d: de vraag" % band)
		var beeld := _beeld()
		waar(beeld != null, "band %d: de trommel groot in beeld" % band)
		if beeld != null:
			gelijk(beeld.over(), int(b["totaal"]), "band %d: alle koekjes in de trommel" % band)
			gelijk(beeld.dagen_getoond(), 0, "band %d: nog geen dag voorbij" % band)
		var goed := int(b["dagen"])
		gelijk(_strook(), _knopnamen(b["keuzes_dagen"]), "band %d: de vier, klein naar groot" % band)
		waar(bool(_blik().get("open", false)), "band %d: de trommel in de kamer staat open" % band)
		# review 2026-12-11 (2): the probe line does not tell the answer yet
		waar(_probe().contains("dagen=? rest=?"), "band %d: de probe zegt het antwoord niet (%s)" % [band, _probe()])
		var voor := beeld(SPEL)
		_druk(_foute_keuze(goed))
		gelijk(str(_stand().get("stap", "")), "dagen", "band %d: een misser, dezelfde vraag" % band)
		gelijk(int(_stand().get("missers", 0)), 1, "band %d: geteld" % band)
		waar(is_sip(gast), "band %d: het dier is teleurgesteld" % band)
		waar(mis_wolk(KAART, gast), "band %d: 🔄 Nog een keer" % band)
		gelijk(_kaart_tekst("Kolom/Hulp"), "", "band %d: geen hulpregel" % band)
		gelijk(int(State.s["sterren"]), sterren, "band %d: geen ster" % band)
		if beeld != null:
			gelijk(beeld.dagen_getoond(), 0, "band %d: na een misser gaat geen dag voorbij" % band)
			gelijk(beeld.over(), int(b["totaal"]), "band %d: geen koekje weg" % band)
		await _wacht(Ui.MIS_PAUZE + 0.25)
		niets_erbij(voor, beeld(SPEL), "band %d" % band)
		gelijk(_strook(), _knopnamen(b["keuzes_dagen"]), "band %d: dezelfde vier, zelfde volgorde" % band)
		var hoor := Snd.luister(func() -> void: _druk("Kn%d" % goed))
		waar(hoor.has("ja"), "band %d: hoorbaar goed (%s)" % [band, str(hoor)])
		if beeld != null:
			gelijk(beeld.dagen_getoond(), goed, "band %d: nu gaan de dagen voorbij" % band)
		if band >= 5:
			gelijk(str(_stand().get("stap", "")), "rest", "band %d: nu de rest" % band)
			gelijk(int(State.s["sterren"]), sterren, "band %d: nog geen ster na kaart 1" % band)
			if beeld != null:
				waar(beeld.deksel, "band %d: de rest blijft onder het deksel" % band)
			# review 2026-12-11 (4): the tin in the room shuts with the large one
			waar(not bool(_blik().get("open", true)), "band %d: ook de trommel in de kamer is dicht" % band)
			waar(_probe().contains("dagen=%d rest=? " % goed), "band %d: de probe pas na kaart 1 de dagen (%s)" % [band, _probe()])
			await _wacht(Spel.KAART2_S + 0.25)
			gelijk(_kaart_tekst("Kolom/Regel"), Beurt.zin(b, "rest"), "band %d: de tweede vraag" % band)
			gelijk(_strook(), _knopnamen(b["keuzes_rest"]), "band %d: de rest-strook" % band)
			_druk(_foute_keuze(int(b["rest"])))
			gelijk(int(_stand().get("missers", 0)), 2, "band %d: tweede misser" % band)
			if beeld != null:
				waar(beeld.deksel, "band %d: na een misser blijft het deksel dicht" % band)
			waar(not bool(_blik().get("open", true)), "band %d: na een misser blijft de trommel dicht" % band)
			waar(Hits.spot(TAG) == null, "band %d: geen getal na een misser" % band)
			await _wacht(Ui.MIS_PAUZE + 0.25)
			_druk("Kn%d" % int(b["rest"]))
			if beeld != null:
				waar(not beeld.deksel, "band %d: het deksel open" % band)
				gelijk(beeld.over(), int(b["rest"]), "band %d: de rest in de trommel" % band)
			waar(Hits.spot(TAG) != null, "band %d: nu het getal van de rest" % band)
			waar(bool(_blik().get("open", false)) and not bool(_blik().get("leeg", true)),
				"band %d: de trommel in de kamer open, met de rest" % band)
		else:
			waar(bool(_blik().get("open", false)) and bool(_blik().get("leeg", false)),
				"band %d: leeg gegeten" % band)
		waar(_probe().contains("rest=%d " % int(b["rest"])), "band %d: klaar, nu mag de probe alles (%s)" % [band, _probe()])
		gelijk(str(_stand().get("stap", "")), "af", "band %d: klaar" % band)
		gelijk(int(State.s["sterren"]), sterren + 1, "band %d: één ster" % band)
		var sig: Array = State.s["signaal"]
		gelijk(sig.size(), signaal + 1, "band %d: één keer geteld" % band)
		gelijk(int((sig.back() as Dictionary)["g"]), 0, "band %d: niet meteen goed" % band)
		await _wacht(Spel.AF_S + 0.4)
		gelijk(Games.actief(), "", "band %d: het spel sluit zichzelf" % band)
		waar(not World.decor_plek(RUST, KAMER).is_empty(), "band %d: de trommel rust weer" % band)
		_af()

func test_zonder_gasten() -> void:
	_op()
	_wereld(0, 0)
	waar(Games.start(SPEL), "het spel start")
	waar(Hits.spot("tr_leeg") != null, "het wolkje zegt: nog geen gasten")
	waar(Hits.spot(KAART) == null, "geen kaart")
	await _wacht(Spel.LEEG_S + 0.3)
	gelijk(Games.actief(), "", "en sluit")
	_af()

# ------------------------------------------------------------------- R2

func test_een_gemiste_vraag_komt_onveranderd_terug() -> void:
	alleen_spellen([SPEL])
	_op()
	var gasten := _wereld(5, 4, 2)
	var sterren := int(State.s["sterren"])
	waar(Games.start(SPEL), "het spel start")
	var b := _beurt()
	var regel := _kaart_tekst("Kolom/Regel")
	var keuzes := _strook()
	var teksten := _strook_teksten()
	var wie := str(_stand().get("gast", ""))
	var ander := ""
	for i in 4:
		if str(gasten[i]["id"]) != wie:
			ander = str(gasten[i]["id"])
			break
	_druk(_foute_keuze(int(b["dagen"])))
	await _wacht(Ui.MIS_PAUZE + 0.25)
	for stap in ["⬅ Terug", "herladen", "een nieuwe dag", "een andere band", "een gast minder",
			"het dier op de balk"]:
		Games.stop()
		match stap:
			"herladen":
				var terug = JSON.parse_string(JSON.stringify(State.s))
				State.s["spel"] = (terug as Dictionary).get("spel", State.s.get("spel", {}))
			"een nieuwe dag":
				State.s["dag"] = 3
				World.zet_dag(3)
				Hotel.morgen()
			"een andere band":
				State.s["kunnen"] = 5
				State.vloer = 5
			"een gast minder":
				(State.s["gasten"] as Array).pop_back()
				World.sync(State.s["gasten"])
			"het dier op de balk":
				State.s["speler"] = ander
		Games.stop()
		waar(Games.start(SPEL), "%s: het spel start" % stap)
		gelijk(str(_stand().get("stap", "")), "dagen", "%s: de vraag staat nog open" % stap)
		gelijk(int(_stand().get("missers", 0)), 1, "%s: met zijn misser" % stap)
		gelijk(_beurt(), b, "%s: dezelfde trommel" % stap)
		gelijk(_kaart_tekst("Kolom/Regel"), regel, "%s: dezelfde vraag" % stap)
		gelijk(_strook(), keuzes, "%s: dezelfde vier" % stap)
		gelijk(_strook_teksten(), teksten, "%s: zelfde volgorde en woorden" % stap)
		gelijk(int(State.s["sterren"]), sterren, "%s: nog geen ster" % stap)
		var beeld := _beeld()
		waar(beeld != null and beeld.dagen_getoond() == 0, "%s: geen dag voorbij" % stap)
	State.vloer = State.BAND_MIN
	gelijk(str(_stand().get("gast", "")), ander, "het gekozen dier, dezelfde trommel")
	_druk("Kn%d" % int(b["dagen"]))
	gelijk(str(_stand().get("stap", "")), "af", "nu goed")
	gelijk(int(State.s["sterren"]), sterren + 1, "pas nu de ster")
	Games.stop()
	State.s.erase("speler")
	waar(Games.start(SPEL), "na het goede antwoord")
	gelijk(int(_stand().get("missers", -1)), 0, "een nieuwe beurt")
	_af()

## Groep 5: the first card right, then away — the second card comes back
## (the progress of a right answer stays), the lid still on.
func test_groep5_na_kaart1_komt_kaart2_terug() -> void:
	alleen_spellen([SPEL])
	_op()
	_wereld(7, 5, 2)
	waar(Games.start(SPEL), "het spel start")
	var b := _beurt()
	_druk("Kn%d" % int(b["dagen"]))
	gelijk(str(_stand().get("stap", "")), "rest", "kaart 1 goed")
	Games.stop()
	var terug = JSON.parse_string(JSON.stringify(State.s))
	State.s["spel"] = (terug as Dictionary).get("spel", State.s.get("spel", {}))
	State.s["dag"] = 3
	Hotel.morgen()
	waar(Games.start(SPEL), "opnieuw, de volgende dag")
	gelijk(_beurt(), b, "dezelfde trommel")
	gelijk(_kaart_tekst("Kolom/Regel"), Beurt.zin(b, "rest"), "meteen de tweede vraag")
	gelijk(_strook(), _knopnamen(b["keuzes_rest"]), "dezelfde rest-strook")
	var beeld := _beeld()
	waar(beeld != null and beeld.deksel and beeld.dagen_getoond() == int(b["dagen"]),
		"de dagen staan er, het deksel is dicht")
	waar(not bool(_blik().get("open", true)), "ook de trommel in de kamer is dicht")
	_af()

# ------------------------------------------------------------------- R1

var _teller := {"reken": 0, "spel": 0}

func _tel(soort: String) -> void:
	_teller[soort] = int(_teller.get(soort, 0)) + 1

const VA_BUDGET := 6

func _va_begin() -> int:
	Reken.voor_test()
	for _i in Reken.BUDGET_MAX - VA_BUDGET:
		Reken.tik("spel", "test:va")
	return Reken.budget()

## R1 with the REAL Rekenwacht: groep 4 one maths tap, groep 5 two; a miss is
## a maths tap; the days, the lid and the closing play by themselves.
func test_rekenaandeel() -> void:
	alleen_spellen([SPEL])
	for geval in [[1, 3, true], [3, 3, false], [1, 4, false], [4, 4, true], [6, 4, false],
			[7, 5, true], [8, 5, false]]:
		var n: int = geval[0]
		var band: int = geval[1]
		var mis: bool = geval[2]
		var wat := "groep %d, %d gasten" % [band, n]
		_teller = {"reken": 0, "spel": 0}
		_op()
		_wereld(n, band, 2)
		var va_b := _va_begin()
		waar(Games.start(SPEL), "%s: het spel start" % wat)
		var b := _beurt()
		if mis:
			_tel("reken")
			_druk(_foute_keuze(int(b["dagen"])))
			await _wacht(Ui.MIS_PAUZE + 0.25)
		_tel("reken")
		_druk("Kn%d" % int(b["dagen"]))
		if band >= 5:
			await _wacht(Spel.KAART2_S + 0.25)
			_tel("reken")
			_druk("Kn%d" % int(b["rest"]))
		gelijk(str(_stand().get("stap", "")), "af", "%s: afgerond" % wat)
		await _wacht(Spel.AF_S + 0.4)
		gelijk(Games.actief(), "", "%s: het spel sloot zichzelf, zonder tik" % wat)
		var r := Reken.beurt()
		var rk := int(r["reken"])
		var s := int(r["spel"])
		print("[VA] trommel %s: reken=%d spel=%d goed=%d" % [wat, rk, s, int(r["goed"])])
		waar(rk >= s + 1, "%s: R1 Reken.beurt() reken %d >= spel %d + 1" % [wat, rk, s])
		gelijk(rk, int(_teller["reken"]), "%s: Reken.beurt().reken = de teller" % wat)
		gelijk(s, int(_teller["spel"]), "%s: geen spel-tik" % wat)
		gelijk(int(r["goed"]), 2 if band >= 5 else 1, "%s: Reken.goed() per goed antwoord" % wat)
		waar(Reken.budget() > va_b, "%s: het budget steeg" % wat)
		_af()

# ------------------------------------------------------------------ dutje

func test_na_een_dutje_nieuwe_foute_getallen_op_de_strook() -> void:
	_op()
	_wereld(4, 4)
	waar(Games.start(SPEL), "het spel start")
	var b := _beurt()
	var voor := _strook()
	Games.stop()
	Ui.dutje.wissels[KAART] = {"n": 1, "gezien": []}
	waar(Games.start(SPEL), "opnieuw, na een dutje")
	var na := _strook()
	waar(na != voor, "een andere strook (%s, was %s)" % [str(na), str(voor)])
	gelijk(na, _knopnamen(Beurt.keuzes(b, "dagen", 1)), "de strook na een dutje")
	waar(na.has("Kn%d" % int(b["dagen"])), "het goede getal staat erop")
	Games.stop()
	waar(Games.start(SPEL), "herladen")
	gelijk(_strook(), na, "dezelfde nieuwe strook")
	Ui.dutje.wissels = {}
	_af()

# --------------------------------------------------------------- schermen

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

func test_op_vier_schermen() -> void:
	var bewaard: Dictionary = State.s.duplicate(true)
	var scherm_terug = Ui.get("_scherm")
	var rust_voor := Ui.rust_modus()
	Ui.zet_rust_modus(true)
	var boom := Engine.get_main_loop() as SceneTree
	for maat in SCHERMEN:
		for band in [4, 5]:
			var vp := SubViewport.new()
			vp.size = maat
			vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
			boom.root.add_child(vp)
			var shell = (load("res://scenes/main.tscn") as PackedScene).instantiate()
			shell.set_meta("geen_start", true)
			vp.add_child(shell)
			for _f in 4:
				await boom.process_frame
			_wereld(8 if band == 5 else 4, band, 2, true)
			Hotel.start()
			for _f in 4:
				await boom.process_frame
			var wat := "%s groep %d" % [str(maat), band]
			waar(Games.start(SPEL), "%s: het spel start" % wat)
			for _f in 6:
				await boom.process_frame
			var kader: Control = shell.get_node("Scherm/Kolom/Middenrij/Kaderdoos/Kader")
			_keur(kader.size, wat)
			gelijk(_strook().size(), 4, "%s: vier getallen op de strook" % wat)
			var dbg := Hits.debug()
			waar(dbg.has(BEELD), "%s: de trommel groot in beeld" % wat)
			if dbg.has(BEELD):
				var g: Rect2 = dbg[BEELD]["rect"]
				print("[probe] trommel ", wat, " beeld=", g, " kaart=", dbg[KAART]["rect"] if dbg.has(KAART) else "-",
					" strook=", dbg[STROOK]["rect"] if dbg.has(STROOK) else "-", " balk=", Ui.balk_aan())
				waar(maxf(g.size.x, g.size.y) >= Spel.BEELD_MIN - 0.5, "%s: het beeld is groot (%s)" % [wat, str(g)])
				var dier := World.vlak_van_dier(str(_stand().get("gast", "")))
				if dier.size.x > 0.0:
					waar(not g.has_point(dier.get_center()), "%s: het dier staat niet achter het beeld" % wat)
				for id in [KAART, STROOK]:
					if dbg.has(id):
						var snij := g.intersection(dbg[id]["rect"])
						waar(snij.size.x <= 0.5 or snij.size.y <= 0.5,
							"%s: het beeld ligt niet over %s (%s, %s)" % [wat, id, str(g), str(dbg[id]["rect"])])
				var c := TrommelBeeld.cellen(_beurt())
				var cel := minf(g.size.x / c.x, g.size.y / c.y)
				waar(cel >= 6.0, "%s: een koekje is te zien (%.1f)" % [wat, cel])
			Games.stop()
			Ui.naamplaten_leeg()
			Hits.wis_alles()
			vp.queue_free()
			await boom.process_frame
			Ui.registreer_lagen(null, null, null)
	State.s = bewaard
	_bedden_terug()
	Ui.set("_scherm", scherm_terug)
	Ui.zet_rust_modus(rust_voor)
	Games.hersteek()

# ------------------------------------------- de staande telefoon (2026-12-21)

## An upright phone (`Ui.staand`): the camera stands so that the animal and his
## little table are at the foot of the room part (`DICHTBIJ`) and the tin with
## the plates has the whole width over him, in the layout with the biggest
## biscuits (`TrommelBeeld.vorm_voor`).
func test_staand_de_trommel_boven_het_dier() -> void:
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
		_wereld(geval[1], geval[2], geval[3], true)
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
		waar(dbg.has(BEELD), "%s: het grote bord staat er" % wat)
		if dbg.has(BEELD):
			var r: Rect2 = dbg[BEELD]["rect"]
			waar(r.position.x >= -0.01 and r.position.y >= -0.01 and r.end.x <= kamer.x + 0.01
				and r.end.y <= kamer.y + 0.01, "%s: het bord blijft boven het paneel (%s)" % [wat, str(r)])
			waar(not r.intersects(dier), "%s: het bord ligt niet over het dier (%s, %s)" % [wat, str(r), str(dier)])
			var c := TrommelBeeld.cellen(_beurt(), _spel()._beeld_vorm())
			var cel := minf(r.size.x / c.x, r.size.y / c.y)
			print("[probe] trommel staand ", wat, " cel=%.1f bord=%s dier=%s" % [cel, str(r), str(dier)])
			waar(cel >= 13.5, "%s: een koekje is te tellen (%.1f)" % [wat, cel])
		var plaatje: Rect2 = dbg.get(Ui.PLAAT + gast, {}).get("rect", Rect2())
		waar(not plaatje.has_point(dier.get_center()), "%s: zijn naam staat niet over zijn snuit" % wat)
		Games.stop()
		Ui.naamplaten_leeg()
		Hits.wis_alles()
		vp.queue_free()
		await boom.process_frame
		Ui.registreer_lagen(null, null, null)
	State.s = bewaard
	_bedden_terug()
	Ui.set("_scherm", scherm_terug)
	Ui.zet_rust_modus(rust_voor)
	Games.hersteek()

## Every tin of the game in the room an upright phone has over the tallest guest
## (348 x 205 in a Chrome tab): a biscuit is at least 11 across, on a plate 9,
## and the tablet's layout is what it was.
func test_staand_de_indeling_past_altijd() -> void:
	var vak := Vector2(348.0, 205.0)
	for band in [4, 5]:
		for n in range(1, 9):
			for dag in range(1, 40):
				var b := Beurt.maak(n, band, dag)
				var v := TrommelBeeld.vorm_voor(b, vak)
				var m := TrommelBeeld.maten(b, v)
				var c := TrommelBeeld.cellen(b, v)
				var cel := minf(vak.x / c.x, vak.y / c.y)
				var wat := "groep %d, %d gasten, dag %d %s" % [band, n, dag, str(v)]
				waar(cel * 0.84 >= 11.0, "%s: een koekje in de trommel (%.1f)" % [wat, cel * 0.84])
				waar(cel * 2.0 * TrommelBeeld.KOEK_BORD >= 9.0, "%s: een koekje op een bordje" % wat)
				var blik := Rect2(m["blik_op"], m["blik"])
				var kol := int(m["kol"])
				var borden := Rect2(m["borden_op"], Vector2(kol, ceilf(float(n) / float(kol))) * TrommelBeeld.BORD)
				var label := Rect2(m["label_op"], Vector2(TrommelBeeld.LABEL_B, TrommelBeeld.LABEL * 0.9))
				waar(not blik.intersects(borden), "%s: de bordjes liggen naast de trommel" % wat)
				waar(not label.intersects(borden) and Rect2(Vector2.ZERO, c).encloses(label),
					"%s: het getal ligt vrij" % wat)
				waar(float(m["dag_y"]) >= maxf(blik.end.y, borden.end.y) - 0.001, "%s: de dagen eronder" % wat)
				waar(Rect2(Vector2.ZERO, c).encloses(blik.merge(borden)), "%s: alles op het blad" % wat)
	var zes := Beurt.bouw(4, 4, 2, 9, 0)          # 72 : 8, rows of ten
	waar(TrommelBeeld.cellen(zes).is_equal_approx(Vector2(22.1, 14.2)),
		"de tablet houdt zijn indeling (%s)" % str(TrommelBeeld.cellen(zes)))
