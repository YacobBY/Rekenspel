class_name BordProef
extends Proef
## The tests EVERY tall game (`BordSpel`) has to pass, once: the test of a game
## extends this, says `spel()` and `zet_beurt()`, and calls the `keur_*` it needs
## from its own `test_*` methods (the runner only runs what the game's file
## defines itself or inherits — so the shared ones are called `keur_`, and each
## game writes the one-line `test_` for them; `games/<id>/test_<id>.gd` of the
## ten rooms of 2026-12-31 show it).
##
##   keur_beurten()        1..8 guests × band 4 and 5 × 60 days × 3 turns: pure,
##                         the same twice, texts within HOTEL.md §9, glyphs exist
##   keur_plek_antwoord()  the right answer has no favourite place or value
##   keur_beurt()          a whole turn with a miss in every question: nothing
##                         before the right answer, one star, R1, closes itself
##   keur_terug()          R2: the missed question comes back unchanged after ⬅,
##                         a reload, a new day, another band, a guest less
##   keur_schermen()       lying tablet, upright tablet, both S23 screens, a phone
##                         on its side: the picture lies whole in its part, its
##                         targets are finger-sized and in the picture
##   keur_zonder_gasten()

const LIGGEND := [Vector2(1000, 648), Vector2(740, 300)]
const STAAND := [Vector2i(360, 660), Vector2i(360, 780), Vector2i(480, 640)]

var _bew: Dictionary = {}
var _rust := false
var _lg: Control = null
var _vp: SubViewport = null
var _sch = null

# ------------------------------------------------------- wat een spel invult

func spel() -> String:
	return ""

## The game's own pure turn maker.
func beurt(_n: int, _band: int, _dag: int, _nr: int) -> Dictionary:
	return {}

## Do the right thing in question `v` of the running game as a child does.  The
## default taps the target whose value is right, or answers the card.  A game
## whose question takes several taps overrides it (one `await` per step is fine).
func antwoord_goed(g: BordSpel, v: Dictionary) -> void:
	if str(v["soort"]) == "beeld":
		if not tik_waarde(g, v["goed"]):
			fout("%s: niets in het plaatje heeft de waarde %s" % [spel(), str(v["goed"])])
	else:
		kies(v["goed"])

func antwoord_mis(g: BordSpel, v: Dictionary) -> void:
	if str(v["soort"]) == "beeld":
		for d in g.bord().doelen():
			if not BordSpel.is_juist(v, d.get("waarde", d["id"])):
				g.bord().proef_tik(str(d["id"]))
				return
		fout("%s: niets in het plaatje is mis" % spel())
	else:
		kies(null, v["goed"])

# ------------------------------------------------------------------ harnas

func op(kader := Vector2(1000, 648)) -> void:
	alleen_spellen([spel()])
	_bew = State.s.duplicate(true)
	_rust = Ui.rust_modus()
	Ui.zet_rust_modus(true)
	_lg = Control.new()
	_lg.size = kader
	(Engine.get_main_loop() as SceneTree).root.add_child(_lg)
	Ui.registreer_lagen(_lg, _lg, _lg, _lg, _lg)
	World.meet(Rect2(Vector2.ZERO, kader))

func af() -> void:
	Games.stop()
	Ui.naamplaten_leeg()
	Hits.wis_alles()
	Ui.zet_rust_modus(_rust)
	Ui.vergeet_scherm()
	if _lg != null:
		_lg.queue_free()
		_lg = null
	Ui.registreer_lagen(null, null, null)
	State.s = _bew
	Games.hersteek()

## The real shell on an upright screen.
func op_staand(maat: Vector2i, n: int, band: int, dag := 2) -> void:
	alleen_spellen([spel()])
	_bew = State.s.duplicate(true)
	_rust = Ui.rust_modus()
	Ui.zet_rust_modus(true)
	_sch = Ui.get("_scherm")
	_vp = SubViewport.new()
	_vp.size = maat
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	(Engine.get_main_loop() as SceneTree).root.add_child(_vp)
	var shell = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	shell.set_meta("geen_start", true)
	_vp.add_child(shell)
	await beelden(4)
	wereld(n, band, dag)
	Hotel.start()
	await beelden(4)
	waar(Ui.staand(), "%s: een staand scherm" % str(maat))
	waar(Games.start(spel()), "%s: het spel start" % str(maat))
	await beelden(8)

func af_staand() -> void:
	Games.stop()
	Ui.naamplaten_leeg()
	Hits.wis_alles()
	_vp.queue_free()
	await beelden(1)
	Ui.registreer_lagen(null, null, null)
	State.s = _bew
	Ui.set("_scherm", _sch)
	Ui.zet_rust_modus(_rust)
	Games.hersteek()

func wereld(n: int, band: int, dag := 2) -> Array:
	State.nieuw_spel()
	State.s["taken"] = []
	State.s["kunnen"] = band - 1
	State.s["sprong"] = band if band == 5 else 0
	State.s["dag"] = dag
	var pool := State.gasten_pool()
	var bedden := State.alle_bedden()
	var uit: Array = []
	for i in n:
		var g: Dictionary = pool[i]
		var b: Dictionary = bedden[i % maxi(1, bedden.size())] if not bedden.is_empty() else {}
		g["kamer"] = str(b.get("kamer", "kamer1"))
		g["bed"] = str(b.get("slot", "bed1"))
		g["waar"] = g["kamer"]
		g["nachten"] = 100
		g["behoefte"] = "eten"
		g["blij"] = false
		uit.append(g)
	State.s["gasten"] = uit
	World.sync(uit)
	World.zet_dag(dag)
	return uit

func beelden(n: int) -> void:
	for _f in n:
		await (Engine.get_main_loop() as SceneTree).process_frame

func wacht(s: float) -> void:
	await (Engine.get_main_loop() as SceneTree).create_timer(s).timeout

func draait() -> BordSpel:
	for k in Games.get_children():
		if k is BordSpel and bool(k.get("actief")):
			return k
	return null

func knoop(id: String) -> Control:
	var s := Hits.spot("%s_%s" % [spel(), id])
	return null if s == null or not is_instance_valid(s.knoop) else s.knoop

func stand() -> Dictionary:
	var d = State.spel_data(spel()).get("stand", {})
	return d if typeof(d) == TYPE_DICTIONARY else {}

func tik_waarde(g: BordSpel, waarde) -> bool:
	for d in g.bord().doelen():
		if BordSpel.gelijk_antwoord(d.get("waarde", d["id"]), waarde):
			return g.bord().proef_tik(str(d["id"]))
	return false

## Tap answer `wat` on the strip; with null: any answer that is not `niet`.
func kies(wat, niet = null) -> void:
	var rij := _rij()
	if rij == null:
		fout("%s: er is geen antwoordstrook" % spel())
		return
	for k in rij.get_children():
		var naam := str(k.name).trim_prefix("Kn").trim_prefix("K")
		var raak: bool = naam == str(wat) or naam == "n" + str(wat)
		if (wat != null and raak) or (wat == null and naam != str(niet) and naam != "n" + str(niet)):
			(k as BaseButton).pressed.emit()
			return
	fout("%s: %s staat niet op de strook (%s)" % [spel(), str(wat), str(strook())])

func _rij() -> Node:
	var st := knoop("kaart_keuzes")
	return null if st == null else st.get_node_or_null("Rij")

func strook() -> Array[String]:
	var uit: Array[String] = []
	var rij := _rij()
	if rij != null:
		for k in rij.get_children():
			uit.append(str(k.name))
	return uit

## What the child sees of the question: sentence, answers and picture.
func gezien(g: BordSpel) -> String:
	var k := knoop("kaart")
	var l := k.get_node_or_null("Kolom/Regel") as Label if k != null else null
	return "%s | %s | %s" % [l.text if l != null else "", str(strook()),
		str(g.bord().doelen()) if g != null and g.bord() != null else ""]

## Wait until the question is number `i` and asked (or, -1, the turn is over).
func tot_vraag(i: int, max_s := 20.0) -> bool:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(max_s * 1000.0):
		var st := stand()
		if i < 0 and str(st.get("fase", "")) == "af":
			return true
		if i >= 0 and int(st.get("stap", -1)) == i and str(st.get("fase", "")) == "vraag" and knoop("kaart") != null:
			return true
		await (Engine.get_main_loop() as SceneTree).process_frame
	return false

# ------------------------------------------------------------- de keuringen

func elke_beurt(fn: Callable) -> void:
	for band in [4, 5]:
		for n in range(1, 9):
			for dag in range(1, 61):
				for nr in 3:
					fn.call(beurt(n, band, dag, nr), n, band, dag, nr)

func keur_beurten() -> void:
	var zinnen := {}
	elke_beurt(func(b: Dictionary, n: int, band: int, dag: int, nr: int) -> void:
		var wat := "%s groep %d, %d gasten, dag %d, beurt %d" % [spel(), band, n, dag, nr]
		var z := beurt(n, band, dag, nr)
		gelijk(JSON.stringify(_plat(b)), JSON.stringify(_plat(z)), "%s: dezelfde beurt" % wat)
		var vragen: Array = b.get("vragen", [])
		waar(vragen.size() >= 1 and vragen.size() <= 3, "%s: een tot drie vragen" % wat)
		for v in vragen:
			waar(str(v["soort"]) in ["getal", "keuze", "beeld"], "%s: een bekende vraag" % wat)
			waar(v.has("goed"), "%s: er is een antwoord" % wat)
			if str(v["soort"]) == "getal":
				waar(int(v["goed"]) >= int(v.get("min", 0)) and int(v["goed"]) <= int(v.get("max", 100)),
					"%s: %d tussen %d en %d" % [wat, int(v["goed"]), int(v.get("min", 0)), int(v.get("max", 100))])
				waar(int(v["goed"]) <= (100 if band == 4 else 1000), "%s: %d past bij de groep" % [wat, int(v["goed"])])
				for l in v.get("liever", []):
					waar(int(l) != int(v["goed"]), "%s: een afleider is niet het antwoord" % wat)
			elif str(v["soort"]) == "keuze":
				for w in [0, 1, 2]:
					var ks: Array = (v["keuzes"] as Callable).call(w)
					var ids := {}
					for k in ks:
						ids[str(k["id"])] = true
					waar(ks.size() >= 2 and ks.size() <= 4 and ids.size() == ks.size(), "%s: twee tot vier verschillende keuzes" % wat)
					waar(ids.has(str(v["goed"])), "%s: het goede antwoord staat erbij" % wat)
			zinnen["%s %s" % [v.get("icoon", ""), v["zin"]]] = true
			if str(v.get("som", "")) != "":
				zinnen["som|" + str(v["som"])] = true)
	for zin in zinnen:
		if str(zin).begins_with("som|"):
			gelijk(str(Ui.mist_tekens(UiTekst.schoolteken(str(zin).substr(4)))), "[]", "elk teken in de fonts: %s" % zin)
			continue
		waar(Ui.keur_regel(spel(), zin), "HOTEL.md §9: %s" % zin)
		gelijk(str(Ui.mist_tekens(zin)), "[]", "elk teken in de fonts: %s" % zin)
		for woord in ["fout", " nee", "jammer", "snel"]:
			waar(not str(zin).to_lower().contains(woord), "%s: niets straffends" % zin)

func _plat(v):
	if v is Dictionary:
		var uit := {}
		for k in v:
			uit[str(k)] = _plat(v[k])
		return uit
	if v is Array:
		return (v as Array).map(func(q): return _plat(q))
	return null if v is Callable else str(v)

## The right answer varies: over all turns no value of a question comes more than
## `deel` of the time, and a second turn on one day is mostly another sum.
func keur_plek_antwoord(deel := 0.4) -> void:
	keur_een_keer_per_dag()
	for band in [4, 5]:
		var tel := {}
		var zelfde := 0
		var totaal := 0
		for n in range(1, 9):
			for dag in range(1, 61):
				var b := beurt(n, band, dag, 0)
				var v: Array = b["vragen"]
				for i in v.size():
					var s := "%d|%s" % [i, str(v[i]["goed"])]
					tel[s] = int(tel.get(s, 0)) + 1
				totaal += 1
				if JSON.stringify(_plat(b)) == JSON.stringify(_plat(beurt(n, band, dag, 1))):
					zelfde += 1
		for s in tel:
			waar(float(tel[s]) <= deel * float(totaal), "%s groep %d: %s is niet meestal het antwoord (%d van %d)"
				% [spel(), band, s, tel[s], totaal])
		waar(float(zelfde) <= 0.1 * float(totaal), "%s groep %d: een tweede beurt is een andere som (%d van %d gelijk)"
			% [spel(), band, zelfde, totaal])

## A child who plays the game once a day: day and turn number go up TOGETHER then,
## and a seed that adds them gave two of the four tables for ever (`ijswand`,
## `aftellen`; play round, 2026-12-31).  Twelve such days bring at least nine
## different turns, and never the same one twice running.
func keur_een_keer_per_dag() -> void:
	for band in [4, 5]:
		for n in [3, 5, 8]:
			for stap in [1, 2]:
				var gezien_ := {}
				var vorige := ""
				var dubbel := 0
				for i in 12:
					var b := beurt(n, band, 2 + i, i * stap)
					var s := JSON.stringify(_plat(b))
					gezien_[s] = true
					dubbel += 1 if s == vorige else 0
					vorige = s
				waar(gezien_.size() >= 9 and dubbel == 0, "%s groep %d, %d gasten, %d per dag: twaalf dagen geven %d beurten (%d keer dezelfde na elkaar)"
					% [spel(), band, n, stap, gezien_.size(), dubbel])

func keur_beurt() -> void:
	for geval in [[1, 4], [5, 4], [8, 5], [3, 5]]:
		op()
		wereld(geval[0], geval[1])
		var wat := "%s groep %d, %d gasten" % [spel(), geval[1], geval[0]]
		var sterren := int(State.s["sterren"])
		Reken.voor_test()
		for _i in 6:
			Reken.tik("spel", "test")
		waar(Games.start(spel()), "%s: het spel start" % wat)
		var g := draait()
		var b := beurt(geval[0], geval[1], 2, 0)
		for i in (b["vragen"] as Array).size():
			waar(await tot_vraag(i), "%s: vraag %d komt" % [wat, i])
			await beelden(3)
			var v: Dictionary = g.vraag()
			gelijk(str(v["goed"]), str(b["vragen"][i]["goed"]), "%s: de beurt van vandaag" % wat)
			var voor := gezien(g)
			var had := int(stand().get("missers", 0))
			await antwoord_mis(g, v)
			gelijk(int(stand().get("missers", 0)), had + 1, "%s: vraag %d mis" % [wat, i])
			gelijk(str(stand().get("fase", "")), "vraag", "%s: een misser rondt niets af" % wat)
			gelijk(int(State.s["sterren"]), sterren, "%s: geen ster" % wat)
			await wacht(Ui.MIS_PAUZE + 0.25)
			gelijk(gezien(g), voor, "%s: dezelfde vraag, geen hulp" % wat)
			await antwoord_goed(g, v)
			waar(str(stand().get("fase", "")) != "vraag" or int(stand().get("stap", 0)) > i, "%s: vraag %d goed" % [wat, i])
		waar(await tot_vraag(-1), "%s: de beurt is af" % wat)
		gelijk(int(State.s["sterren"]), sterren + 1, "%s: een ster" % wat)
		var r := Reken.beurt()
		waar(int(r["reken"]) >= int(r["spel"]) + 1, "%s: R1 (%s)" % [wat, str(r)])
		gelijk(int(r["goed"]), (b["vragen"] as Array).size(), "%s: elk goed antwoord telt een keer" % wat)
		await wacht(BordSpel.AF_S + 0.3)
		gelijk(Games.actief(), "", "%s: het sluit vanzelf" % wat)
		af()

func keur_terug() -> void:
	for vraag_nr in (beurt(6, 5, 2, 0)["vragen"] as Array).size():
		op()
		wereld(6, 5)
		waar(Games.start(spel()), "het spel start")
		var g := draait()
		for i in vraag_nr:
			waar(await tot_vraag(i), "vraag %d" % i)
			await beelden(2)
			await antwoord_goed(g, g.vraag())
		waar(await tot_vraag(vraag_nr), "vraag %d" % vraag_nr)
		await beelden(3)
		var voor := gezien(g)
		await antwoord_mis(g, g.vraag())
		await wacht(Ui.MIS_PAUZE + 0.25)
		for weg in ["⬅ Terug", "herladen", "een nieuwe dag", "een andere band", "een gast minder"]:
			Games.stop()
			match weg:
				"herladen":
					State.s = JSON.parse_string(JSON.stringify(State.s))
					World.sync(State.s["gasten"])
				"een nieuwe dag":
					State.s["dag"] = int(State.s["dag"]) + 1
				"een andere band":
					State.s["kunnen"] = 3
					State.s["sprong"] = 0
				"een gast minder":
					(State.s["gasten"] as Array).pop_back()
					World.sync(State.s["gasten"])
			var wat := "%s vraag %d na %s" % [spel(), vraag_nr, weg]
			waar(Games.start(spel()), wat)
			g = draait()
			waar(await tot_vraag(vraag_nr), "%s: dezelfde vraag" % wat)
			await beelden(3)
			gelijk(gezien(g), voor, "%s: onveranderd" % wat)
			gelijk(int(stand().get("pog", 0)), 1, "%s: met zijn misser" % wat)
		af()

func keur_schermen() -> void:
	for kader in LIGGEND:
		op(kader)
		wereld(8, 5)
		waar(Games.start(spel()), "%s: start" % str(kader))
		await tot_vraag(0)
		await beelden(5)
		_keur_plaatje(str(kader), Rect2(Vector2.ZERO, World.speel_rect().size))
		# ... and the card lies beside or under the picture, never on what the child
		# has to read or tap (`uitstap`, found by the play round of 2026-12-31)
		var lk := Hits.debug().get("%s_kaart" % spel(), {}) as Dictionary
		var lb := Hits.debug().get("%s_bord" % spel(), {}) as Dictionary
		var g := draait()
		if not lk.is_empty() and not lb.is_empty() and g != null and str(g.vraag().get("soort", "")) == "beeld":
			var o: Vector2 = (lb["rect"] as Rect2).position
			for d in g.bord().doelen():
				var r := Rect2((d["vak"] as Rect2).position + o, (d["vak"] as Rect2).size)
				var s := r.intersection(lk["rect"])
				waar(s.size.x < 2.0 or s.size.y < 2.0, "%s %s: de kaart ligt niet op %s (%s, %s)"
					% [spel(), str(kader), d["id"], str(lk["rect"]), str(r)])
		af()
	for maat in STAAND:
		for band in [4, 5]:
			await op_staand(maat, 8 if band == 5 else 3, band)
			await tot_vraag(0)
			await beelden(5)
			var g := draait()
			for i in (g.B["vragen"] as Array).size():
				await tot_vraag(i)
				await beelden(5)
				var k := Hits.debug().get("%s_kaart" % spel(), {}) as Dictionary
				waar(not k.is_empty() and Ui.paneel_rect().grow(1.0).encloses(k["rect"]),
					"%s: de kaart ligt in het paneel" % str(maat))
				if k.is_empty():
					continue
				# a picture the child acts in may run on over the panel, never over the card
				var deel := Ui.kamer_deel()
				if str(g.vraag()["soort"]) == "beeld":
					deel.size.y = (k["rect"] as Rect2).position.y
				_keur_plaatje("%s groep %d vraag %d" % [str(maat), band, i], deel)
				if i + 1 < (g.B["vragen"] as Array).size():
					await antwoord_goed(g, g.vraag())
			await af_staand()

func _keur_plaatje(wat: String, deel: Rect2) -> void:
	var g := draait()
	var id := "%s_bord" % spel()
	var r: Rect2 = Hits.debug()[id]["rect"] if Hits.debug().has(id) else Rect2()
	waar(r.size.x >= 120.0 and r.size.y >= 120.0, "%s %s: het plaatje is er (%s)" % [spel(), wat, str(r)])
	waar(deel.grow(1.0).encloses(r), "%s %s: het ligt heel in zijn deel (%s in %s)" % [spel(), wat, str(r), str(deel)])
	if g == null or g.bord() == null or str(g.vraag().get("soort", "")) != "beeld":
		return
	var ds := g.bord().doelen()
	waar(not ds.is_empty() or not g.bord()._grepen(g.bord().vak()).is_empty(), "%s %s: er valt iets te doen" % [spel(), wat])
	for i in ds.size():
		var v: Rect2 = ds[i]["vak"]
		waar(g.bord().vak().grow(1.0).encloses(v), "%s %s: %s ligt in het plaatje (%s)" % [spel(), wat, ds[i]["id"], str(v)])
		waar(maxf(v.size.x, v.size.y) >= 44.0 and minf(v.size.x, v.size.y) >= 28.0,
			"%s %s: %s is met een vinger te raken (%s)" % [spel(), wat, ds[i]["id"], str(v.size)])
		for j in range(i + 1, ds.size()):
			var s := v.intersection(ds[j]["vak"])
			waar(s.size.x < 1.0 or s.size.y < 1.0, "%s %s: %s en %s liggen los" % [spel(), wat, ds[i]["id"], ds[j]["id"]])

func keur_zonder_gasten() -> void:
	op()
	wereld(0, 4)
	waar(Games.start(spel()), "het spel start")
	waar(knoop("leeg") != null, "het wolkje zegt dat er nog geen gasten zijn")
	await wacht(BordSpel.LEEG_S + 0.3)
	gelijk(Games.actief(), "", "en het sluit zichzelf")
	af()
