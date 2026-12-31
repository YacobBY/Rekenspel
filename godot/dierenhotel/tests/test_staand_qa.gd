extends Proef
## What playing the game upright found (2026-12-28; the reference device is a
## Samsung S23 held upright: 360x780 full screen, 360x660 in a Chrome tab; then
## the upright tablet, laid out as a phone of 480 units).  One test per finding
## that was fixed; the upright layout itself is `tests/test_staand.gd`.

const TELEFOONS := [Vector2i(360, 660), Vector2i(360, 780), Vector2i(480, 640)]
const TABLET := Vector2i(1024, 768)

var _vp: SubViewport = null
var _shell: Node = null
var _bewaard: Dictionary = {}

func _boom() -> SceneTree:
	return Engine.get_main_loop() as SceneTree

func _frames(n: int) -> void:
	for _f in n:
		await _boom().process_frame

## The real shell on a screen of this size, with `n` guests in bed who all want
## `wens` (the i-th of `wensen` when that is given).
func _op(maat: Vector2i, n := 4, wensen: Array = ["eten"]) -> void:
	_bewaard = State.s.duplicate(true)
	_vp = SubViewport.new()
	_vp.size = maat
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_boom().root.add_child(_vp)
	_shell = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	_shell.set_meta("geen_start", true)
	_vp.add_child(_shell)
	await _frames(4)
	State.nieuw_spel()
	var pool := State.gasten_pool()
	var bedden := State.alle_bedden()
	var uit: Array = []
	for i in mini(n, bedden.size()):
		var g: Dictionary = pool[i]
		g["kamer"] = str(bedden[i]["kamer"])
		g["bed"] = str(bedden[i]["slot"])
		g["waar"] = g["kamer"]
		g["nachten"] = 100
		g["behoefte"] = str(wensen[i % wensen.size()])
		uit.append(g)
	State.s["gasten"] = uit
	State.s["kunnen"] = 5
	World.sync(uit)
	Hotel.start()
	await _frames(4)

func _af() -> void:
	Games.stop()
	Ui.naamplaten_leeg()
	Hits.wis_alles()
	_vp.queue_free()
	await _frames(1)
	Ui.registreer_lagen(null, null, null)
	Ui.vergeet_scherm()
	State.nieuw_spel()
	State.s = _bewaard

## Every wish bubble of the room in view: id -> the number on its badge (1 = none).
func _wensen() -> Dictionary:
	var uit := {}
	for id in Hits.lijst():
		if not str(id).begins_with("wens_"):
			continue
		var s = Hits.spot(id)
		if s == null or not is_instance_valid(s.knoop) or s.kamer != World.kamer_nu():
			continue
		var w := s.knoop as UiWolk
		uit[id] = int(w.badge_label.text) if w != null and w.badge_label != null and w.badge_label.visible else 1
	return uit

# ---------------------------------------------------------------- de wensen

## Five bubbles "🍪 eten" over five animals buried the door signs of a room that
## is 360 units wide (pootjes in the tuin, the bedrooms in the morning).  On an
## upright phone there is ONE bubble per kind of wish, with the number of animals
## who want it; a tablet on its side keeps a bubble per animal.
func test_een_wens_per_soort_op_een_staande_telefoon() -> void:
	for maat in TELEFOONS:
		await _op(maat, 4)
		var kamer := str((State.s["gasten"] as Array)[0]["kamer"])
		var hier := 0
		for g in State.s["gasten"]:
			if str(g["kamer"]) == kamer:
				hier += 1
		waar(hier >= 2, "%s: er slapen er meer in %s (%d)" % [str(maat), kamer, hier])
		Hotel.naar_kamer(kamer)
		await _frames(3)
		var w := _wensen()
		gelijk(w.size(), 1, "%s: één wensbel voor %d hongerige dieren (%s)" % [str(maat), hier, str(w.keys())])
		for id in w:
			gelijk(int(w[id]), hier, "%s: het getal op de bel is het aantal dieren" % str(maat))
			var r: Rect2 = Hits.debug()[id]["rect"]
			waar(Ui.kamer_deel().grow(0.5).encloses(r), "%s: de bel staat in de kamer (%s)" % [str(maat), str(r)])
		await _af()

func test_twee_soorten_wensen_zijn_twee_bellen() -> void:
	await _op(Vector2i(360, 780), 4, ["eten", "spelen"])
	var kamer := str((State.s["gasten"] as Array)[0]["kamer"])
	var soorten := {}
	for g in State.s["gasten"]:
		if str(g["kamer"]) == kamer:
			soorten[str(g["behoefte"])] = int(soorten.get(str(g["behoefte"]), 0)) + 1
	Hotel.naar_kamer(kamer)
	await _frames(3)
	var w := _wensen()
	gelijk(w.size(), soorten.size(), "een bel per soort wens (%s, %s)" % [str(soorten), str(w)])
	var getallen: Array = w.values()
	getallen.sort()
	var wil: Array = soorten.values()
	wil.sort()
	gelijk(getallen, wil, "elke bel telt zijn eigen dieren")
	await _af()

func test_een_tablet_op_zijn_kant_houdt_een_bel_per_dier() -> void:
	await _op(TABLET, 4)
	waar(not Ui.staand(), "1024x768 is niet staand")
	var kamer := str((State.s["gasten"] as Array)[0]["kamer"])
	var hier := 0
	for g in State.s["gasten"]:
		if str(g["kamer"]) == kamer:
			hier += 1
	Hotel.naar_kamer(kamer)
	await _frames(3)
	var w := _wensen()
	gelijk(w.size(), hier, "een bel per dier (%s)" % str(w.keys()))
	for id in w:
		gelijk(int(w[id]), 1, "geen getal op de bel van %s" % id)
	await _af()

## The bundled bubble does what a single one did: it takes the child to where
## the wish comes true.
func test_de_gebundelde_bel_brengt_je_naar_de_voerkar() -> void:
	await _op(Vector2i(360, 780), 4)
	var kamer := str((State.s["gasten"] as Array)[0]["kamer"])
	Hotel.naar_kamer(kamer)
	await _frames(3)
	var w := _wensen()
	gelijk(w.size(), 1, "één bel")
	for id in w:
		(Hits.spot(id).knoop as Button).pressed.emit()
	await _frames(4)
	waar(Games.actief() == "voerkar" or World.kamer_nu() == "keuken",
		"de bel leidt naar de keuken (spel %s, kamer %s)" % [Games.actief(), World.kamer_nu()])
	await _af()

# ------------------------------------------------- een eigen rij getallen

const Telefoon := preload("res://tests/telefoonproef.gd")

func _gasten(n: int) -> void:
	State.nieuw_spel()
	State.s["taken"] = []
	State.s["kunnen"] = 3
	State.s["dag"] = 2
	State.s["munten"] = 40
	var pool := State.gasten_pool()
	var bedden := State.alle_bedden()
	var uit: Array = []
	for i in mini(n, bedden.size()):
		var g: Dictionary = pool[i]
		g["kamer"] = str(bedden[i]["kamer"])
		g["bed"] = str(bedden[i]["slot"])
		g["waar"] = g["kamer"]
		g["nachten"] = 100
		g["behoefte"] = "eten"
		uit.append(g)
	State.s["gasten"] = uit
	World.sync(uit)

func _strook(kaart_id: String) -> UiKeuzes:
	var s = Hits.spot(kaart_id + "_keuzes")
	if s == null or not is_instance_valid(s.knoop):
		return null
	return s.knoop as UiKeuzes

func _wacht_strook(kaart_id: String) -> UiKeuzes:
	for _i in 40:
		var st := _strook(kaart_id)
		if st != null and (st as Control).visible:
			return st
		await _boom().create_timer(0.1).timeout
	return null

func _schrijf(st: UiKeuzes, getal: int) -> String:
	var v := st.vlak() as UiSchrijfvlak
	if v == null or v.is_dicht():
		return "dicht"
	v.klok_uit = true
	v.proef_schrijf(str(getal).lpad(v.hokjes))
	return str(v.oordeel_nu().get("soort", ""))

## A card with its OWN four numbers whose answer is a number (the koekjestrommel
## `20 ÷ 5 = __`, the washing machine, the till of the furniture book) kept four
## buttons where every other number card had the slate.  With `schrijf` on its
## card it is written too — and the game judges ANY number, as it judges a button.
func test_een_eigen_getallenrij_wordt_geschreven() -> void:
	rekenwacht_uit()
	for geval in [["trommel", "tr_som"], ["machine", "ma_som"], ["meubels", "mb_kas"]]:
		var spel := str(geval[0])
		var kaart_id := str(geval[1])
		Ui.zet_antwoord_proef("schrijf")
		await Telefoon.speel(self, spel, Vector2i(360, 780), func() -> void: _gasten(5),
			func(wat: String) -> void:
				var st := await _wacht_strook(kaart_id)
				waar(st != null, "%s %s: de strook van %s staat er" % [spel, wat, kaart_id])
				if st == null:
					return
				waar(st.heeft_vlak(), "%s %s: de strook is een bord" % [spel, wat])
				if not st.heeft_vlak():
					return
				var v := st.vlak() as UiSchrijfvlak
				var goed := v.goed
				for i in v.hokjes:
					waar(v.hokje_rect(i).size.x >= UiKeuzes.HOKJE_SMAL,
						"%s %s: hokje %d is breed genoeg (%s)" % [spel, wat, i, str(v.hokje_rect(i).size)])
				var plek := Telefoon.vak(kaart_id + "_keuzes")
				waar(Ui.paneel_rect().grow(0.5).encloses(plek),
					"%s %s: het bord staat in het paneel (%s in %s)" % [spel, wat, str(plek), str(Ui.paneel_rect())])
				var voor := int(Reken.beurt()["goed"])
				var mis := goed + 1 if str(goed + 1).length() <= v.hokjes else goed - 1
				gelijk(_schrijf(st, mis), "mis", "%s %s: %d is een misser" % [spel, wat, mis])
				gelijk(int(Reken.beurt()["goed"]), voor, "%s %s: een misser betaalt niets terug" % [spel, wat])
				gelijk(Games.actief(), spel, "%s %s: het spel loopt door na de misser" % [spel, wat])
				await _boom().create_timer(maxf(Ui.MIS_PAUZE, UiSchrijfvlak.MIS_S) + 0.4).timeout
				var weer := _strook(kaart_id)
				waar(weer != null and weer.heeft_vlak(), "%s %s: na de misser staat het bord er weer" % [spel, wat])
				if weer == null or not weer.heeft_vlak():
					return
				(weer.vlak() as UiSchrijfvlak).verstrijk(UiSchrijfvlak.MIS_S + 0.5)
				gelijk((weer.vlak() as UiSchrijfvlak).goed, goed, "%s %s: dezelfde vraag" % [spel, wat])
				gelijk(_schrijf(weer, goed), "goed", "%s %s: %d is goed" % [spel, wat, goed])
				gelijk(int(Reken.beurt()["goed"]), voor + 1, "%s %s: het goede antwoord telt een keer" % [spel, wat]))
		Ui.antwoord_voor_test()

## ... and with four buttons as the way of answering nothing changed: the same
## four buttons, no board.
func test_een_eigen_getallenrij_houdt_zijn_knoppen() -> void:
	rekenwacht_uit()
	await Telefoon.speel(self, "trommel", Vector2i(360, 780), func() -> void: _gasten(5),
		func(wat: String) -> void:
			var st := await _wacht_strook("tr_som")
			waar(st != null and not st.heeft_vlak(), "trommel %s: vier knoppen" % wat)
			if st != null:
				gelijk(st.get_node("Rij").get_child_count(), 4, "trommel %s: vier keuzes" % wat))

# ------------------------------------------------------------ het meubelboek

func _blad_knop(naam: String) -> Button:
	if Ui.bladlaag == null or not is_instance_valid(Ui.bladlaag):
		return null
	return Ui.bladlaag.find_child(naam, true, false) as Button

## With something on the list, the way to the till was a white cart without a
## word on a white sheet (played on the S23: `tmp/staand-qa/h/mb1`).  Upright it
## carries its word and a colour, and the whole book still stands on the glass.
func test_afrekenen_heeft_zijn_woord_op_een_staand_scherm() -> void:
	rekenwacht_uit()
	for maat in [Vector2i(360, 660), Vector2i(360, 780), Vector2i(480, 640)]:
		await Telefoon.speel(self, "meubels", maat, func() -> void: _gasten(5),
			func(wat: String) -> void:
				var st := await _wacht_strook("mb_kas")
				waar(st != null, "%s: de kassavraag staat er" % wat)
				if st == null:
					return
				var geteld := false
				for b in st.get_node("Rij").get_children():
					if (b as Button).text.ends_with("€%d" % int(State.s["munten"])):
						(b as Button).pressed.emit()
						geteld = true
						break
				waar(geteld, "%s: het goede bedrag staat op de strook" % wat)
				var plant: Button = null
				for _i in 40:
					plant = _blad_knop("Kk_plant")
					if plant != null:
						break
					await _boom().create_timer(0.1).timeout
				waar(plant != null, "%s: het boek gaat open" % wat)
				if plant == null:
					return
				plant.pressed.emit()
				await _frames(4)
				var kassa := _blad_knop("Kafrekenen")
				waar(kassa != null, "%s: de afrekenknop staat er" % wat)
				if kassa == null:
					return
				waar(kassa.text.contains("Afrekenen"),
					"%s: de knop draagt zijn woord (%s)" % [wat, kassa.text])
				waar(kassa.has_theme_stylebox_override("normal"), "%s: en een eigen kleur" % wat)
				var scherm := Rect2(Vector2.ZERO, Vector2(maat))
				for naam in ["Kafrekenen", "Kleeg", "Kdicht", "Kk_plant", "Kk_badkuip", "Ktab_decoratie"]:
					var k := _blad_knop(naam)
					waar(k != null, "%s: %s staat in het boek" % [wat, naam])
					if k == null:
						continue
					var r := k.get_global_rect()
					waar(scherm.grow(0.5).encloses(r), "%s: %s staat in beeld (%s)" % [wat, naam, str(r)])
					waar(r.size.x >= 44.0 and r.size.y >= 44.0, "%s: %s is een tikdoel (%s)" % [wat, naam, str(r.size)])
				var y := kassa.get_global_rect().position.y
				gelijk(_blad_knop("Kleeg").get_global_rect().position.y, y,
					"%s: afrekenen en lijstje leeg op één rij" % wat))
