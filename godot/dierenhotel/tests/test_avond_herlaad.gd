extends Proef
## De avond overleeft een herlaad (speeltest 2026-12-17: "the evening round is
## not saved over a reload").  `🌙 Avond` zette `ronde = "avond"` alleen in het
## geheugen en `Hotel.start()` tekende de avond na een herlaad niet opnieuw: het
## hotel kwam terug in de dag, zonder families aan de balie en zonder
## `Morgen ▸`, en de avond kon nog eens beginnen.  Nu: een herlaad midden in de
## avond komt terug IN de avond, aan de balie, met dezelfde families, de lamp
## aan, en een open rekening met dezelfde vraag (R2).

var _laag: Control = null
var _rust := false

func _voor() -> void:
	alleen_spellen([])
	Rooms.herstel()
	State.nieuw_spel()
	State.start_gekozen()
	Econ.rekening_stop()
	State.s["taken"] = []
	Hotel.bord_dicht()
	var boom := Engine.get_main_loop() as SceneTree
	_laag = Control.new()
	_laag.size = Vector2(1000, 648)
	boom.root.add_child(_laag)
	Ui.registreer_lagen(_laag, _laag, _laag, _laag, _laag)
	World.meet(Rect2(Vector2.ZERO, _laag.size))
	_rust = Ui.rust_modus()
	Ui.zet_rust_modus(true)

func _na() -> void:
	Econ.rekening_stop()
	Hits.wis_alles()
	Ui.registreer_lagen(null, null, null)
	if _laag != null:
		_laag.queue_free()
		_laag = null
	Ui.zet_rust_modus(_rust)
	World.zet_ding("balielamp", {"model": "lamp"})
	Rooms.herstel()

## Twee gasten in een echt bed; de eerste gaat vanavond naar huis.
func _gasten() -> Array:
	var pool := State.gasten_pool()
	var bedden := State.alle_bedden()
	var uit: Array = []
	for i in 2:
		var g: Dictionary = pool[i]
		g["kamer"] = str(bedden[i]["kamer"])
		g["bed"] = str(bedden[i]["slot"])
		g["waar"] = g["kamer"]
		g["nachten"] = 2 if i == 0 else 100
		g["geslapen"] = 2 if i == 0 else 0
		g["prijs"] = 5
		g["betaald"] = 10
		uit.append(g)
	State.s["gasten"] = uit
	State.s["uitcheck"] = [str(uit[0]["id"])]
	State.s["ronde"] = "vrij"
	State.s["kamerNu"] = "keuken"
	World.naar("keuken")
	State.bewaar()                    # de dag, zoals hij het laatst bewaard was
	return uit

## Een herlaad zoals de browser hem doet: alles wat niet in de opslag staat is
## weg, de schil leest het hotel en `Hotel.start()` tekent het opnieuw.
func _herlaad() -> void:
	Hits.wis_alles()
	World.zet_ding("balielamp", {"model": "lamp"})
	World.naar("keuken")
	State.s = State.standaard()
	waar(State.lees(), "het hotel is weer gelezen")
	Hotel.start()
	Hits.plaats()

func _er_is(id: String) -> bool:
	return Hits.spot(id) != null

func test_een_herlaad_in_de_avond_blijft_avond() -> void:
	_voor()
	var gasten := _gasten()
	var id := str(gasten[0]["id"])
	Hotel.avondronde()
	Hits.plaats()
	waar(_er_is("av_" + id), "de familie staat aan de balie")
	_herlaad()
	gelijk(str(State.s["ronde"]), "avond", "na het herladen is het nog avond")
	gelijk(World.kamer_nu(), "receptie", "aan de balie")
	waar(_er_is("av_" + id), "dezelfde familie staat er weer")
	waar(not _er_is("av_morgen"), "geen Morgen ▸ zolang er een familie wacht")
	gelijk(str(World.ding("balielamp").get("model", "")), "lampaan", "de lamp is aan")
	_na()

func test_een_open_rekening_komt_onveranderd_terug() -> void:
	_voor()
	var gasten := _gasten()
	var id := str(gasten[0]["id"])
	Hotel.avondronde()
	Hotel.reken_af(id)
	waar(Econ.rekening_bezig(), "de rekening staat op de balie")
	var r := Econ.rekening_stand()
	var fout_getal := int(r["totaal"]) + 5
	await Econ.som_ok(fout_getal)
	var voor := Econ.rekening_stand().duplicate(true)
	gelijk(int(voor["pogingen"]), 1, "één misser")
	_herlaad()
	gelijk(str(State.s["ronde"]), "avond", "na het herladen is het nog avond")
	gelijk(World.kamer_nu(), "receptie", "aan de balie")
	waar(Econ.rekening_bezig(), "de rekening is terug")
	var na := Econ.rekening_stand()
	gelijk(str(na.get("gastId")), str(voor.get("gastId")), "dezelfde gast")
	for k in ["totaal", "stap", "pogingen", "zaad"]:
		gelijk(int(na.get(k, -1)), int(voor.get(k, -2)), "dezelfde vraag: %s" % k)
	gelijk(str((na.get("hand", []) as Array).map(func(v): return int(v))),
		str((voor.get("hand", []) as Array).map(func(v): return int(v))), "dezelfde munten")
	gelijk(str(World.ding("balielamp").get("model", "")), "lampaan", "de lamp is aan")
	waar(not _er_is("av_" + id), "de familie staat niet nog eens naast de rekening")
	waar(not _er_is("av_morgen"), "en er is geen Morgen ▸ naast de rekening")
	_na()

func test_na_de_laatste_rekening_komt_morgen_terug() -> void:
	_voor()
	var gasten := _gasten()
	var id := str(gasten[0]["id"])
	Hotel.avondronde()
	Hotel.reken_af(id)
	var r := Econ.rekening_stand()
	await Econ.som_ok(int(r["totaal"]))
	while not (Econ.rekening_stand().get("hand", []) as Array).is_empty() \
			and Econ.geteld() < int(r["totaal"]):
		Econ.leg_neer()
	await Econ.klaar_met_tellen()
	if Econ.rekening_bezig():
		await Econ.wissel_ok(Econ.geteld() - int(r["totaal"]))
	waar(not Hotel.avond_klaar(), "iedereen heeft betaald")
	var munten := int(State.s["munten"])
	_herlaad()
	gelijk(str(State.s["ronde"]), "avond", "na het herladen is het nog avond")
	waar(_er_is("av_morgen"), "de lamp biedt Morgen ▸")
	gelijk(int(State.s["munten"]), munten, "het geld van de rekening is er nog, niet dubbel")
	var dag := int(State.s["dag"])
	Hotel.morgen()
	gelijk(int(State.s["dag"]), dag + 1, "Morgen ▸ brengt de volgende dag")
	gelijk(str(State.s["ronde"]), "ochtend", "en dat is de ochtend")
	_na()
