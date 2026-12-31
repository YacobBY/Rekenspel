extends Proef
## The desk on an upright phone (2026-12-22, AGENTS.md §4 "Staand"): while the
## check-in or the bill asks something the camera stands at the desk
## (`Hotel._balie_camera`), the families of the evening are tiles in the panel
## (`Hotel._familie_tegel`) and the coins are laid down from the panel
## (`HotelRekening._munten_staand`).  Any other screen keeps what it had.

const STAAND := [Vector2i(360, 660), Vector2i(360, 780)]
const TABLET := Vector2i(1024, 768)

var _vp: SubViewport = null
var _bewaard: Dictionary = {}
var _rust := false

func _boom() -> SceneTree:
	return Engine.get_main_loop() as SceneTree

func _frames(n: int) -> void:
	for _f in n:
		World.vuil()
		await _boom().process_frame

## The real shell, `n` guests in bed, reduced motion: a walk is a teleport.
func _op(maat: Vector2i, n := 4) -> Array:
	_bewaard = State.s.duplicate(true)
	_rust = Ui.rust_modus()
	_vp = SubViewport.new()
	_vp.size = maat
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_boom().root.add_child(_vp)
	var shell := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	shell.set_meta("geen_start", true)
	_vp.add_child(shell)
	await _frames(4)
	Ui.zet_rust_modus(true)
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
		uit.append(g)
	State.s["gasten"] = uit
	State.s["kunnen"] = 5
	World.sync(uit)
	Hotel.start()
	await _frames(4)
	return uit

func _af() -> void:
	Games.stop()
	Econ.rekening_stop()
	State.s["checkin"] = null
	State.s["nieuweGast"] = null
	await _frames(2)
	Ui.zet_rust_modus(_rust)
	Ui.naamplaten_leeg()
	Hits.wis_alles()
	_vp.queue_free()
	await _boom().process_frame
	Ui.registreer_lagen(null, null, null)
	Ui.vergeet_scherm()
	State.nieuw_spel()
	State.s = _bewaard

func _er_is(id: String) -> bool:
	var s := Hits.spot(id)
	return s != null and is_instance_valid(s.knoop) and s.knoop.visible

func _schaal() -> float:
	return float(World.schaal()["k"])

# ---------------------------------------------------------------- de check-in

## Once he stands at the desk the camera stands there too: he is half again as
## big at least, whole in the room part, he does not stroll off, and no door sign
## hangs in a corner of the desk.  When the check-in is over the room is back.
func test_de_checkin_staat_dichtbij() -> void:
	for maat in STAAND:
		var wat := str(maat)
		await _op(maat)
		var gewoon := _schaal()
		waar(not World.kijkt_dichtbij(), "%s: bij het rondlopen de hele kamer" % wat)
		Hotel.bel()
		await _frames(3)
		var gid := str(State.s["checkin"]["gastId"])
		waar(World.kijkt_dichtbij(), "%s: de camera staat bij de balie" % wat)
		# (2026-12-29: the lobby itself is drawn 1.45 times as large as it was — its
		# core fills the glass — and the camera at the desk kept its own size, so
		# the step is a quarter now; it was a half.  His size is checked below.)
		waar(_schaal() >= gewoon * 1.25, "%s: en een kwart groter (%.2f, was %.2f)" % [wat, _schaal(), gewoon])
		var dier := World.vlak_van_dier(gid)
		waar(Ui.kamer_deel().encloses(dier), "%s: hij staat heel in beeld (%s)" % [wat, dier])
		waar(dier.size.y >= 60.0, "%s: en groot genoeg om naar te kijken (%.0f)" % [wat, dier.size.y])
		waar(World.wacht_aan_balie(gid), "%s: hij blijft daar staan" % wat)
		waar(Ui.balk_kaart() == "ci_som", "%s: de vraag in het paneel" % wat)
		# the room question is no sum, and still no door sign over the desk
		var v = State.s["checkin"]
		v["stap"] = 3
		Hotel.paint_checkin()
		await _frames(2)
		for id in ["lift_receptie", "deur_receptie_tuin", "prikbord"]:
			waar(not _er_is(id), "%s: %s is niet in beeld" % [wat, id])
		State.s["checkin"] = null
		State.s["nieuweGast"] = null
		Hotel.paint_checkin()
		await _frames(3)
		waar(not World.kijkt_dichtbij(), "%s: erna de hele kamer" % wat)
		gelijk(_schaal(), gewoon, "%s: op de oude schaal" % wat)
		waar(not World.wacht_aan_balie(gid), "%s: en hij mag weer lopen" % wat)
		waar(_er_is("lift_receptie"), "%s: de lift is terug" % wat)
		await _af()

# ----------------------------------------------------- de avond en de rekening

func _avond(gasten: Array) -> void:
	var lijst: Array = []
	for i in 3:
		gasten[i]["nachten"] = 1
		gasten[i]["geslapen"] = 1
		gasten[i]["prijs"] = 4
		gasten[i]["betaald"] = 5
		lijst.append(str(gasten[i]["id"]))
	State.s["uitcheck"] = lijst
	Hotel.avondronde()
	await _frames(3)

## The families stand first in the panel, in the order of the queue; the bill
## itself is counted from the panel, the amount hangs at the till in the room.
func test_de_rekening_in_het_paneel() -> void:
	for maat in STAAND:
		var wat := str(maat)
		var gasten: Array = await _op(maat)
		await _avond(gasten)
		var paneel := Ui.paneel_rect()
		var links := -1.0
		for i in 3:
			var id := "av_" + str(gasten[i]["id"])
			waar(_er_is(id), "%s: %s staat er" % [wat, id])
			var r := Hits.rect_van(id)
			waar(paneel.encloses(r) and r.size.y >= 48.0, "%s: %s is een tegel (%s)" % [wat, id, r])
			waar(r.position.x > links, "%s: in de volgorde van de rij" % wat)
			links = r.position.x
			for ander in ["bel", "spel_sleutels", "spel_snoeppot"]:
				if _er_is(ander):
					waar(Hits.rect_van(ander).position.y >= r.end.y, "%s: %s eronder" % [wat, ander])
		waar(not _er_is("lamp"), "%s: 🌙 Avond staat al aan de duim" % wat)
		var id0 := str(gasten[0]["id"])
		Hotel.reken_af(id0)
		await _frames(3)
		waar(World.kijkt_dichtbij(), "%s: de camera staat bij de balie" % wat)
		waar(Ui.kamer_deel().encloses(World.vlak_van_dier(id0)), "%s: hij staat heel in beeld" % wat)
		waar(_er_is("rek_gast"), "%s: 'gaat naar huis' bij de eerste vraag" % wat)
		await Econ.som_ok(4)
		await _frames(3)
		for id in ["rek_buidel", "rek_ok"]:
			waar(_er_is(id), "%s: %s staat er" % [wat, id])
			var r := Hits.rect_van(id)
			waar(paneel.encloses(r) and r.size.y >= 48.0, "%s: %s onder de duim (%s)" % [wat, id, r])
			waar(not r.intersects(Hits.rect_van("rek_bon")), "%s: %s niet op de kaart" % [wat, id])
		var bank := Hits.rect_van("rek_bank")
		waar(_er_is("rek_bank") and Ui.kamer_deel().encloses(bank), "%s: het bedrag in de kamer (%s)" % [wat, bank])
		waar(not bank.intersects(World.vlak_van_dier(id0)), "%s: en niet op hem" % wat)
		gelijk(Reken.soort_van(Hits.spot("rek_buidel")), "reken", "%s: een munt neerleggen is rekenen" % wat)
		gelijk(Reken.soort_van(Hits.spot("rek_bank")), "reken", "%s: ook op de toonbank" % wat)
		waar(not _er_is("rek_tel"), "%s: het bedrag staat er één keer" % wat)
		waar(not _er_is("rek_gast"), "%s: en niets over de balie" % wat)
		var munt := int((Econ.rekening_stand()["hand"] as Array)[0])
		(Hits.spot("rek_buidel").knoop as BaseButton).pressed.emit()
		await _frames(2)
		gelijk(Econ.geteld(), munt, "%s: een tik legt de munt neer" % wat)
		Econ.rekening_stop()
		await _frames(3)
		waar(not World.kijkt_dichtbij(), "%s: na de rekening de hele kamer" % wat)
		await _af()

## A tablet keeps the whole lobby, the bubbles at the guests and the purse that
## can be dragged.
func test_een_tablet_houdt_alles() -> void:
	var gasten: Array = await _op(TABLET)
	var gewoon := _schaal()
	Hotel.bel()
	await _frames(3)
	gelijk(_schaal(), gewoon, "de check-in verandert de schaal niet")
	waar(not World.wacht_aan_balie(str(State.s["checkin"]["gastId"])), "en houdt niemand vast")
	State.s["checkin"] = null
	State.s["nieuweGast"] = null
	Hotel.paint_checkin()
	await _avond(gasten)
	waar(Hits.spot("av_" + str(gasten[0]["id"])).knoop is UiWolk, "de familie is een wolkje")
	waar(_er_is("lamp"), "de lamp staat er")
	Hotel.reken_af(str(gasten[0]["id"]))
	await Econ.som_ok(4)
	await _frames(3)
	waar(Hits.spot("rek_buidel").knoop is UiBron, "de buidel is een sleepbron")
	waar(not World.kijkt_dichtbij(), "de hele kamer blijft in beeld")
	await _af()
