extends Proef
## Het avontuur (2026-12-28, `hotel/avontuur.gd`, `Hotel.avontuur_stap`): the
## hotel opens room by room for stars EARNED.  The table and the door graph, a
## fresh hotel, every gate a shut room has (games, board, day menu, wishes,
## "➕ Rekenen", `naar_kamer`, the door signs, the room bar, the map), the star
## that opens a room during a game opening it after the turn, the present given
## once, an old hotel keeping what it used, the parents' switch, the cups, the
## ranks, the texts, and the map on a tablet and on an upright phone.

const SPEL := "snoeppot"
const Snoep := preload("res://games/snoeppot/spel.gd")
const STROOK := "sp_som_keuzes"
## Tablet landscape and the S23 in a Chrome tab (upright).
const TABLET := Vector2i(1024, 768)
const TELEFOON := Vector2i(360, 660)

var _h: Dictionary = {}
var _laag: Control = null
var _bewaard: Dictionary = {}
var _gekozen := false
var _rust := false

func _boom() -> SceneTree:
	return Engine.get_main_loop() as SceneTree

func _frames(n: int) -> void:
	for _f in n:
		await _boom().process_frame

func _wacht(s: float) -> void:
	await _boom().create_timer(s).timeout

# ------------------------------------------------------------------ harnas

## The real shell in a SubViewport, motion reduced; `wereld` fills the hotel.
func _op(maat: Vector2i, wereld: Callable) -> void:
	_bewaar()
	var vp := SubViewport.new()
	vp.size = maat
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_boom().root.add_child(vp)
	var shell = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	shell.set_meta("geen_start", true)
	vp.add_child(shell)
	await _frames(4)
	Rooms.herstel()
	wereld.call()
	Hotel.start()
	await _frames(4)
	_h = {"vp": vp, "shell": shell}

## A bare layer for a game turn (the shape of the games' own tests).
func _op_laag(kader := Vector2(1000, 648)) -> void:
	_bewaar()
	_laag = Control.new()
	_laag.size = kader
	_boom().root.add_child(_laag)
	Ui.registreer_lagen(_laag, _laag, _laag, _laag, _laag)
	World.meet(Rect2(Vector2.ZERO, kader))

func _bewaar() -> void:
	_bewaard = State.s.duplicate(true)
	_gekozen = State.gestart()
	_rust = Ui.rust_modus()
	Ui.zet_rust_modus(true)

func _af() -> void:
	if not Games.actief().is_empty():
		Games.stop()
	Reken.voor_test()
	Econ.rekening_stop()
	Ui.blad_dicht()
	Ui.naamplaten_leeg()
	Hits.wis_alles()
	World.decor_wis_eigenaar(Reken.EIGENAAR)
	if _h.has("vp"):
		(_h["vp"] as SubViewport).queue_free()
		await _frames(2)
	if _laag != null:
		_laag.queue_free()
		_laag = null
	Ui.registreer_lagen(null, null, null)
	Ui.registreer_wortels([])
	Ui.vergeet_scherm()
	Ui.zet_rust_modus(_rust)
	World.sfeer_voor_test()
	Hotel.avontuur_voor_test()
	if not _bewaard.is_empty():
		State.s = _bewaard
		State.set("_start_keuze", _gekozen)
	World.naar("receptie")
	Games.hersteek()
	_h = {}

## `n` guests from the pool, each in a real bed, on band 4; the adventure ON
## with `ster` stars earned (and as many on the badge).
func _wereld(n: int, ster := 0, dag := 2) -> Array:
	State.nieuw_spel()
	avontuur_aan()
	State.s["taken"] = []
	State.s["kunnen"] = 5
	State.s["dag"] = dag
	State.s["sterren"] = ster
	State.s["avontuur"]["ster"] = ster
	var pool := State.gasten_pool()
	var bedden := State.alle_bedden()
	var uit: Array = []
	for i in n:
		var g: Dictionary = pool[i]
		g["kamer"] = str(bedden[i]["kamer"])
		g["bed"] = str(bedden[i]["slot"])
		g["waar"] = g["kamer"]
		g["nachten"] = 100
		g["behoefte"] = "eten"
		uit.append(g)
	State.s["gasten"] = uit
	World.sync(uit)
	World.zet_dag(dag)
	State.vloer = State.BAND_MIN
	return uit

func _knoop(id: String) -> Control:
	var s := Hits.spot(id)
	return null if s == null or not is_instance_valid(s.knoop) else s.knoop

func _goed() -> int:
	var spel = Games._knoop if Games.actief() == SPEL else null
	return int(spel.beurt()["goed"]) if spel != null else -1

func _druk(naam: String) -> bool:
	var strook := _knoop(STROOK)
	var k := strook.get_node_or_null("Rij/" + naam) if strook != null else null
	if k == null:
		fout("%s staat niet op de strook" % naam)
		return false
	(k as BaseButton).pressed.emit()
	return true

func _open() -> Array:
	var uit: Array = []
	for k in Rooms.lijst():
		if Avontuur.is_open(State.s, k):
			uit.append(k)
	return uit

func _toast() -> String:
	var laag := _laag
	if laag == null and Ui.toastlaag != null and is_instance_valid(Ui.toastlaag):
		laag = Ui.toastlaag
	if laag == null:
		return ""
	var uit := ""
	for k in laag.get_children():
		if k is PanelContainer and str(k.name).begins_with("Toast") and not k.is_queued_for_deletion():
			uit = Proef._wat_er_staat(k as Control)
	return uit

# ------------------------------------------------------------------ de tabel

## One table: nineteen steps after the six start rooms, together every room of
## the hotel exactly once; the stars only go up; every room opens after a room
## that leads to it (a door, or the lift); the lift reaches a NEW floor only in
## its own lift room; the first room comes within the first session, the roof —
## with the firework — after a week or eight of play, and the rocket — the top
## floor, with a launch of its own — last.
func test_de_tabel_volgt_de_deuren() -> void:
	var alle: Array = Avontuur.START.duplicate()
	var open: Array = Avontuur.START.duplicate()
	var etages := {}
	for k in open:
		waar(Rooms.bestaat(str(k)), "%s bestaat" % k)
		etages[Rooms.etage(str(k))] = true
	var vorige := 0
	for st in Avontuur.STAPPEN:
		var kamer := str(st["kamer"])
		waar(Rooms.bestaat(kamer), "%s bestaat" % kamer)
		waar(not alle.has(kamer), "%s staat één keer in de tabel" % kamer)
		waar(int(st["ster"]) > vorige, "%s vraagt meer sterren dan de kamer ervoor" % kamer)
		waar(Avontuur.bereikbaar(open, kamer),
			"%s gaat open na een kamer die erheen leidt (open: %s)" % [kamer, str(open)])
		var e := Rooms.etage(kamer)
		if not etages.has(e):
			gelijk(Rooms.lift_kamer(e), kamer, "etage %d begint bij de lift" % e)
			etages[e] = true
		waar(int(st.get("munten", 0)) > 0, "%s heeft een cadeau" % kamer)
		vorige = int(st["ster"])
		alle.append(kamer)
		open.append(kamer)
	var lijst: Array = Rooms.lijst()
	gelijk(alle.size(), lijst.size(), "de tabel kent elke kamer")
	for k in lijst:
		waar(alle.has(k), "%s is een startkamer of een stap" % k)
	gelijk(Avontuur.STAPPEN.size(), 19, "negentien stappen")
	waar(int(Avontuur.STAPPEN[0]["ster"]) <= 5, "de eerste kamer binnen de eerste vijf sterren")
	var dak := Avontuur.stap("dakterras")
	waar(int(dak["ster"]) >= 60 and int(dak["ster"]) <= 100, "het dak na een week of acht keer spelen")
	waar(bool(dak.get("feest", false)), "met vuurwerk")
	var top: Dictionary = Avontuur.STAPPEN[Avontuur.STAPPEN.size() - 1]
	gelijk(str(top["kamer"]), Avontuur.TOP, "de raket is de laatste stap")
	gelijk(Rooms.etage(Avontuur.TOP), Rooms.etages()[0], "en staat helemaal bovenaan")
	gelijk(int(top["ster"]), 140, "na honderdveertig sterren")
	waar(bool(top.get("feest", false)), "ook met een feest")
	# a new room is never far: no step asks more than fifteen stars more
	vorige = 0
	for st in Avontuur.STAPPEN:
		waar(int(st["ster"]) - vorige <= 15, "%s komt niet later dan vijftien sterren na de vorige" % st["kamer"])
		vorige = int(st["ster"])
	# the rooms of 2026-12-31 are steps, and the nine of before kept their stars
	for k in Avontuur.NIEUW_1231:
		waar(not Avontuur.stap(k).is_empty(), "%s is een stap" % k)
	var oud := {"zwembad": 4, "kas": 9, "postkamer": 15, "bakkerij": 22, "wasserij": 30, "winkels": 40,
		"speelzaal": 52, "muziekkamer": 65, "dakterras": 80}
	gelijk(oud.size() + Avontuur.NIEUW_1231.size(), Avontuur.STAPPEN.size(), "de negen van eerst en de tien nieuwe")
	for k in oud:
		gelijk(Avontuur.prijs(k), int(oud[k]), "%s kost wat hij kostte" % k)
	# what the day's loop needs is open from the first minute
	for k in ["receptie", "gang", "kamer1", "kamer2", "keuken", "tuin"]:
		gelijk(Avontuur.prijs(k), 0, "%s kost niets" % k)
	gelijk(str(Games.definitie("voerkar").get("kamer", "")), "keuken", "de voerkar staat in de keuken")
	gelijk(str(Games.definitie("tobbe").get("kamer", "")), "tuin", "de tobbe in de tuin")
	gelijk(str(Games.definitie("bedden").get("kamer", "")), "receptie", "de bedden aan de balie")
	for k in State.slaapkamers():
		waar(Avontuur.START.has(k), "slaapkamer %s is open" % k)

## Every sentence of the adventure keeps HOTEL.md §9 with the longest room and
## the rocket's 140 stars, and every sign in it exists in the fonts.
func test_de_teksten_passen() -> void:
	if Ui.thema == null or Ui.thema.default_font == null:
		Ui._bouw_thema(17)
	var zinnen: Array[String] = []
	for st in Avontuur.STAPPEN:
		var kamer := str(st["kamer"])
		var naam := Avontuur.met_lidwoord(kamer)
		zinnen.append(UiTekst.avontuur_slot(140, naam))
		zinnen.append(UiTekst.avontuur_slot(0, naam))
		zinnen.append("%s %s" % [UiTekst.avontuur_open(naam), UiTekst.avontuur_kado(int(st["munten"]))])
		for graad in [1, 2, 3]:
			zinnen.append(UiTekst.avontuur_beker(graad, naam))
		var stuk := str(st.get("stuk", ""))
		if ArtGasten.KLEDING.has(stuk):
			var kl: Dictionary = ArtGasten.KLEDING[stuk]
			zinnen.append(UiTekst.avontuur_stuk(str(kl["icoon"]), str(kl["naam"]), bool(kl.get("meer", false))))
		var r = Rooms.get_kamer(kamer)
		gelijk(Ui.mist_tekens(UiTekst.avontuur_doel(str(r.icoon), 140)).size(), 0, "de pil van %s" % kamer)
	for k in Avontuur.START:
		for graad in [1, 2, 3]:
			zinnen.append(UiTekst.avontuur_beker(graad, Avontuur.met_lidwoord(str(k))))
	zinnen.append(UiTekst.avontuur_open_veel(Avontuur.STAPPEN.size()))
	zinnen.append(UiTekst.avontuur_kado(152))
	var plaatjes: Array = []
	for st in Avontuur.STAPPEN:
		if st.has("stuk"):
			plaatjes.append(str(ArtGasten.KLEDING[str(st["stuk"])]["icoon"]))
	zinnen.append(UiTekst.avontuur_stukken(plaatjes))
	for r in Avontuur.RANGEN:
		zinnen.append(UiTekst.avontuur_rang(str(r["icoon"]), str(r["naam"])))
	for zin in zinnen:
		waar(Ui.keur_regel("avontuur", zin), "binnen het budget: %s" % zin)
		gelijk(Ui.mist_tekens(zin).size(), 0, "alle tekens bestaan: %s (%s)" % [zin, str(Ui.mist_tekens(zin))])
	for zin in [UiTekst.AVONTUUR_ALLES_OPEN, UiTekst.AVONTUUR_WEER_SLOT, UiTekst.avontuur_nog(140),
			UiTekst.avontuur_ouders("🧳 Piccolo", 12, 3, 19), UiTekst.avontuur_tegel("🔭 Torenwachter", 110),
			" ".join(Avontuur.BEKER)]:
		gelijk(Ui.mist_tekens(zin).size(), 0, "alle tekens bestaan: %s (%s)" % [zin, str(Ui.mist_tekens(zin))])
	gelijk(UiTekst.avontuur_slot(3, "het zwembad"), "🔒 Nog 3 ⭐ voor het zwembad", "het slot zegt hoeveel nog")
	gelijk(UiTekst.avontuur_open("het zwembad"), "🔓 Het zwembad is open!", "en de opening met een hoofdletter")
	gelijk(Avontuur.met_lidwoord("kas"), "de kas", "de kas")
	gelijk(Avontuur.met_lidwoord("dakterras"), "het dakterras", "het dakterras")
	gelijk(UiTekst.avontuur_open_veel(6), "🔓 6 nieuwe kamers zijn open!", "zes tegelijk in één zin")
	for zin in ["de liftkamer", "het aquarium", "de kelder", "het badhuis", "de kermis", "het circus",
			"de glijbaan", "de klokzolder", "de berghut", "de raketbasis"]:
		gelijk(Avontuur.met_lidwoord(str(zin).get_slice(" ", 1)), zin, "met zijn lidwoord: %s" % zin)

# ------------------------------------------------------------- een vers hotel

## A fresh hotel: exactly the six start rooms, the pool next at four stars,
## and not one game of a shut room; without the adventure (the test runner,
## the parents' switch) every room is open as it always was.
func test_een_vers_hotel_heeft_de_startkamers() -> void:
	var bewaard := State.s.duplicate(true)
	State.nieuw_spel()
	gelijk(_open().size(), Rooms.lijst().size(), "onder de testloper staat alles open")
	gelijk(Avontuur.volgende(State.s), "", "en is er geen volgende kamer")
	waar(Games.ontgrendeld("zwembad") or State.n_gasten() < 1, "het zwembad is dan gewoon te spelen")
	avontuur_aan()
	gelijk(_open(), ["receptie", "gang", "kamer1", "kamer2", "keuken", "tuin"], "een vers hotel")
	gelijk(Avontuur.volgende(State.s), "zwembad", "het zwembad komt eerst")
	gelijk(Avontuur.nog(State.s, "zwembad"), 4, "nog vier sterren")
	gelijk(Avontuur.nog(State.s, "dakterras"), 80, "het dak is ver")
	gelijk(Avontuur.nog(State.s, "keuken"), 0, "een open kamer vraagt niets")
	gelijk(Avontuur.nog(State.s, "raketbasis"), 140, "en de raket nog verder")
	gelijk(Avontuur.dicht(State.s).size(), 19, "negentien kamers dicht")
	for id in Games.lijst():
		var kamer := str(Games.definitie(id).get("kamer", ""))
		if not Avontuur.START.has(kamer):
			waar(not Games.ontgrendeld(id), "%s (%s) is niet te spelen" % [id, kamer])
	# the parents' switch: everything, and back
	Avontuur.zet_vrij(State.s, true)
	gelijk(_open().size(), Rooms.lijst().size(), "de schakelaar van de ouders opent alles")
	gelijk(Avontuur.volgende(State.s), "", "dan is er geen doel")
	Avontuur.zet_vrij(State.s, false)
	gelijk(_open().size(), 6, "en terug: weer de startkamers")
	# a room in use while everything was open stays open
	Avontuur.zet_vrij(State.s, true)
	State.s["kamerNu"] = "speelzaal"
	State.s["gespeeld"] = {"was": 1}
	Avontuur.zet_vrij(State.s, false)
	waar(Avontuur.is_open(State.s, "speelzaal"), "de kamer waar je staat blijft open")
	waar(Avontuur.is_open(State.s, "wasserij"), "en de kamer van een gespeeld spel")
	waar(not Avontuur.is_open(State.s, "dakterras"), "de rest niet")
	State.s = bewaard

## Stars earned only go up: a sticker bought with stars lowers the badge, not
## the way to the next room; the bar of the next room fills from the step
## before it.
func test_verdiende_sterren_gaan_nooit_omlaag() -> void:
	var bewaard := State.s.duplicate(true)
	State.nieuw_spel()
	avontuur_aan()
	Econ.sterren(3, "test")
	gelijk(Avontuur.sterren(State.s), 3, "drie verdiend")
	gelijk(Avontuur.nog(State.s, "zwembad"), 1, "nog één")
	Econ.sterren(-2, "versiering")
	gelijk(int(State.s["sterren"]), 1, "de badge zakt")
	gelijk(Avontuur.sterren(State.s), 3, "het avontuur niet")
	gelijk(Avontuur.nog(State.s, "zwembad"), 1, "nog steeds één")
	gelijk(Avontuur.rijp(State.s), [], "nog niets rijp")
	Econ.sterren(1, "test")
	gelijk(Avontuur.rijp(State.s), ["zwembad"], "vier: het zwembad is rijp")
	waar(not Avontuur.is_open(State.s, "zwembad"), "maar pas open in een rustig moment")
	gelijk(Avontuur.voortgang(State.s, "zwembad"), 1.0, "de balk is vol")
	State.s["avontuur"]["ster"] = 6
	State.s["avontuur"]["open"] = ["zwembad"]
	gelijk(Avontuur.voortgang(State.s, "kas"), 0.4, "de balk telt vanaf de vorige stap (2 van 5)")
	State.s = bewaard

# --------------------------------------------------- een kamer gaat open

## The star that reaches the pool comes in DURING a game: the room stays shut
## until the turn has closed, then it opens — on the list, five coins in the
## purse, the words said — once: another step, a reload and a new start give
## nothing more.
func test_een_kamer_gaat_open_na_de_beurt() -> void:
	_op_laag()
	_wereld(4, 3)
	gelijk(Avontuur.nog(State.s, "zwembad"), 1, "nog één ster")
	var munten := int(State.s["munten"])
	waar(Games.start(SPEL), "het spel start")
	_druk("Kn%d" % _goed())
	gelijk(Avontuur.sterren(State.s), 4, "de beurt is af: vier sterren verdiend")
	gelijk(Games.actief(), SPEL, "het spel loopt nog")
	Hotel.render()
	waar(not Hotel.kamer_open("zwembad"), "midden in het spel gaat er niets open")
	gelijk(int(State.s["munten"]), munten, "en komt er geen cadeau")
	gelijk(Hotel.avontuur_stap(), [], "ook niet als de stap het probeert")
	await _wacht(Snoep.TAG_S + Snoep.HAP_S * Snoep.HAPPEN + Snoep.AF_S + 0.6)
	gelijk(Games.actief(), "", "het spel sluit zichzelf")
	waar(Hotel.kamer_open("zwembad"), "nu is het zwembad open")
	gelijk(State.s["avontuur"]["open"], ["zwembad"], "het staat in de opslag")
	gelijk(Avontuur.nieuw(State.s), "zwembad", "en het is de nieuwe kamer")
	gelijk(int(State.s["munten"]), munten + 5, "vijf munten cadeau")
	gelijk(Avontuur.volgende(State.s), "kas", "de kas is het volgende doel")
	await _wacht(Hotel.AVONTUUR_NA + Ui.TOAST_MS / 1000.0 + Plakboek.TOAST_WACHT + 1.0)
	gelijk(Hotel.meld_rij().size(), 0, "het is gezegd")
	# once
	gelijk(Hotel.avontuur_stap(), [], "geen tweede keer")
	var doc := JSON.stringify({"v": 1, "s": State.s})
	var terug := State.ontleed(doc)
	gelijk(terug["avontuur"], {"ster": 4, "open": ["zwembad"], "vrij": false, "nieuw": "zwembad",
			"onbezocht": ["zwembad"]},
		"een herlaad houdt het")
	State.s = terug
	Hotel.start()
	gelijk(int(State.s["munten"]), munten + 5, "en geeft het cadeau niet nog eens")
	waar(Games.ontgrendeld("zwembad"), "het zwemspel is te spelen")
	await _af()

## A hotel saved between the star and the quiet moment (the tablet went to
## sleep in the game) opens its room at the next start, with its present.
func test_een_rijpe_kamer_gaat_open_bij_de_start() -> void:
	_op_laag()
	_wereld(2, 9)
	State.s["avontuur"]["open"] = ["zwembad"]
	var munten := int(State.s["munten"])
	var doc := JSON.stringify({"v": 1, "s": State.s})
	State.s = State.ontleed(doc)
	waar(not Hotel.kamer_open("kas"), "na het lezen nog dicht")
	Hotel.start()
	waar(Hotel.kamer_open("kas"), "bij de start gaat de kas open")
	gelijk(int(State.s["munten"]), munten + 5, "met het cadeau")
	# several at once: all open, all their presents, one moment
	_wereld(2, 22)
	State.s["avontuur"]["open"] = ["zwembad", "kas"]
	munten = int(State.s["munten"])
	gelijk(Hotel.avontuur_stap(), ["liftkamer", "postkamer", "aquarium", "bakkerij"], "vier kamers tegelijk")
	gelijk(int(State.s["munten"]), munten + 28, "alle vier hun cadeau")
	gelijk(Avontuur.nieuw(State.s), "bakkerij", "de laatste is de nieuwe")
	await _af()

## Not during a check-in, a bill or a sum either.
func test_een_som_van_het_hotel_wacht_ook() -> void:
	_op_laag()
	_wereld(2, 4)
	State.s["checkin"] = {"stap": 1}
	waar(not Hotel.avontuur_rustig(), "een check-in is geen rustig moment")
	gelijk(Hotel.avontuur_stap(), [], "dan gaat er niets open")
	State.s["checkin"] = null
	waar(Hotel.avontuur_rustig(), "daarna wel")
	gelijk(Hotel.avontuur_stap(), ["zwembad"], "en dan gaat het zwembad open")
	await _af()

# --------------------------------------------------------- op slot is op slot

## A shut room has no way in: no game starts or is offered, the board and the
## day's cards skip it, no wish points there, `naar_kamer` stays where it is,
## and "➕ Rekenen" finds its sum elsewhere.
func test_een_dichte_kamer_heeft_geen_ingang() -> void:
	_op_laag()
	_wereld(4, 0)
	waar(not Games.ontgrendeld("zwembad"), "het zwemspel is op slot")
	waar(not Games.start("zwembad"), "en start niet")
	gelijk(Games.actief(), "", "er loopt niets")
	gelijk(Hotel.slot_zin(), "🔒 Nog 4 ⭐ voor het zwembad", "het hotel zegt hoeveel nog")
	for q in Hotel.spel_taken():
		waar(Avontuur.START.has(str(q["kamer"])), "taak %s (%s) hoort bij een open kamer" % [q["id"], q["kamer"]])
	Hotel.bouw_taken(true)
	for q in State.s["taken"]:
		var kamer := str(q.get("kamer", ""))
		waar(kamer.is_empty() or Avontuur.START.has(kamer), "kaart %s (%s) op het bord" % [q["id"], kamer])
	waar(not Hotel.wens_mogelijk("zwemmen"), "niemand wil zwemmen")
	waar(not Hotel.wens_mogelijk("souvenir"), "niemand wil een souvenir")
	waar(Hotel.wens_mogelijk("bad"), "een bad kan (de tuin is open)")
	for dag in [1, 3, 5, 7, 9, 11]:
		State.s["dag"] = dag
		gelijk(Hotel.nieuwe_wensen(false), {}, "dag %d: geen uitje naar een dichte kamer" % dag)
	State.s["dag"] = 2
	# the camera stays, and the lock is no tap the rekenwacht counts
	World.naar("tuin")
	var voor: Dictionary = Reken.totaal()
	Hotel.naar_kamer("zwembad")
	gelijk(World.kamer_nu(), "tuin", "naar_kamer weigert")
	Hotel.naar_kamer("dakterras")
	gelijk(World.kamer_nu(), "tuin", "ook met de lift")
	gelijk(Hotel.slot_zin(), "🔒 Nog 80 ⭐ voor het dakterras", "en zegt het")
	gelijk(Reken.totaal(), voor, "geen tik voor de rekenwacht")
	# ➕ Rekenen: a sum here, never a game behind a lock
	Reken.doe_rekenen()
	var spel := Games.actief()
	waar(spel.is_empty() or Avontuur.START.has(str(Games.definitie(spel).get("kamer", ""))),
		"➕ Rekenen kiest geen spel achter een slot (%s)" % spel)
	if not spel.is_empty():
		Games.stop()
	# with the pool open: its game counts, a wish can go there, the camera too
	State.s["avontuur"]["open"] = ["zwembad"]
	waar(Games.ontgrendeld("zwembad"), "open: het zwemspel telt mee")
	waar(Hotel.wens_mogelijk("zwemmen"), "en zwemmen is een wens")
	Hotel.naar_kamer("zwembad")
	gelijk(World.kamer_nu(), "zwembad", "en je kunt erheen")
	await _af()

## The new room is new until the child walks in: the board puts its games
## first, the door towards it pulses, and the visit ends both.
func test_de_nieuwe_kamer_wijst_zich() -> void:
	await _op(TABLET, func() -> void:
		_wereld(4, 4))
	gelijk(Avontuur.nieuw(State.s), "zwembad", "het zwembad ging open bij de start")
	Hotel.naar_kamer("tuin")
	await _frames(3)
	var bord := _knoop("deur_tuin_zwembad") as UiHotKnop
	waar(bord != null and bord.pulseert(), "de deur naar het zwembad pulseert")
	var ander := _knoop("deur_tuin_receptie") as UiHotKnop
	waar(ander != null and not ander.pulseert(), "de andere deur niet")
	Hotel.naar_kamer("receptie")
	await _frames(3)
	var tuin := _knoop("deur_receptie_tuin") as UiHotKnop
	waar(tuin != null and tuin.pulseert(), "vanuit de receptie wijst de tuindeur de weg")
	var lift := _knoop(Hotel.lift_knop_id("receptie")) as UiHotKnop
	waar(lift != null and not lift.pulseert(), "de lift niet: het zwembad ligt achter de tuin")
	# the board: a card of the new room first among the ordinary ones
	var eerste := ""
	for q in Hotel._prikbord._volgens_menu(Hotel.spel_taken()):
		if not str(q.get("spel", "")).is_empty() and int(q.get("prio", 0)) >= HotelPrikbord.LAAG:
			eerste = str(q.get("kamer", ""))
			break
	gelijk(eerste, "zwembad", "het bord zet een spel van de nieuwe kamer vooraan")
	# ... and on the board itself, once the hotel's own cards leave room
	var gewoon: Array = []
	for q in Hotel.spel_taken():
		if int(q.get("prio", 0)) >= HotelPrikbord.LAAG:
			gewoon.append(q)
	waar(gewoon.size() >= 4, "er zijn genoeg gewone kaarten om te kiezen (%d)" % gewoon.size())
	# ... also when the hotel's own cards fill all three places (play round, 2026-12-31)
	var vol := [HotelPrikbord._kaart("a", "🔔", "Een", "receptie", "bel"),
		HotelPrikbord._kaart("b", "🍪", "Twee", "keuken", "bel"),
		HotelPrikbord._kaart("c", "💰", "Drie", "receptie", "bel")] + Hotel._prikbord._volgens_menu(gewoon)
	var drie: Array = Hotel._prikbord._plaats_voor_nieuw(vol).slice(0, HotelPrikbord.PLEKKEN)
	gelijk(str(drie[0]["id"]) + str(drie[1]["id"]), "ab", "de eerste twee blijven staan")
	gelijk(str(drie[2].get("kamer", "")), "zwembad", "de derde plaats is voor de nieuwe kamer")
	Hotel.naar_kamer("zwembad")
	await _frames(3)
	gelijk(Avontuur.nieuw(State.s), "", "binnen: niet nieuw meer")
	var na := ""
	for q in Hotel._prikbord._volgens_menu(Hotel.spel_taken()):
		if int(q.get("prio", 0)) >= HotelPrikbord.LAAG:
			na = str(q.get("spel", ""))
			break
	gelijk(na, str(Hotel._prikbord.dagmenu().filter(func(id) -> bool:
		for q in Hotel.spel_taken():
			if str(q.get("spel", "")) == str(id) and int(q.get("prio", 0)) >= HotelPrikbord.LAAG:
				return true
		return false)[0]), "en het bord volgt weer het dagmenu")
	Hotel.naar_kamer("tuin")
	await _frames(3)
	bord = _knoop("deur_tuin_zwembad") as UiHotKnop
	waar(bord != null and not bord.pulseert(), "en de deur pulseert niet meer")
	# a new FLOOR: the lift shows the way
	State.s["avontuur"]["open"] = ["zwembad", "kas", "liftkamer", "postkamer", "aquarium", "bakkerij", "wasserij"]
	State.s["avontuur"]["nieuw"] = "wasserij"
	Hotel.naar_kamer("receptie")
	await _frames(3)
	lift = _knoop(Hotel.lift_knop_id("receptie")) as UiHotKnop
	waar(lift != null and lift.pulseert(), "een nieuwe verdieping: de lift pulseert")
	await _af()

## The door of a shut room wears a lock and the stars still to earn; a tap
## says so, goes nowhere and is no free tap; the room bar's chip the same; and
## the ⭐ badge carries the next goal.
func test_het_slot_op_de_deur_en_de_balk() -> void:
	await _op(TABLET, func() -> void:
		_wereld(4, 1))
	var shell = _h["shell"]
	Hotel.naar_kamer("tuin")
	await _frames(3)
	var deur := Hits.spot("deur_tuin_zwembad")
	waar(deur != null, "de deur naar het zwembad heeft een bord")
	if deur != null:
		var knop := deur.knoop as UiHotKnop
		waar(knop.text.begins_with(UiTekst.AVONTUUR_SLOT_ICOON), "met een slot (%s)" % knop.text)
		waar(knop.text.contains("Zwembad"), "en de naam van de kamer")
		gelijk(knop.badge_label.text if knop.badge_label != null else "", "3 ⭐", "en de sterren die nog moeten")
		gelijk(Reken.soort_van(deur), Reken.LUISTER, "een slot is luisteren voor de rekenwacht")
		var voor: Dictionary = Reken.totaal()
		knop.pressed.emit()
		await _frames(2)
		gelijk(World.kamer_nu(), "tuin", "een tik gaat nergens heen")
		gelijk(Reken.totaal(), voor, "en telt niet")
		gelijk(_toast(), "🔒 Nog 3 ⭐ voor het zwembad", "het hotel zegt hoeveel nog")
	var open_deur := Hits.spot("deur_tuin_receptie")
	waar(open_deur != null and not (open_deur.knoop as UiHotKnop).text.contains(UiTekst.AVONTUUR_SLOT_ICOON),
		"een open deur heeft geen slot")
	# during a rekenmoment the lock still answers (never a dead end)
	Reken.zet_wacht(true)
	for i in Reken.BUDGET_MAX + 2:
		Reken.tik("spel", "test")
	if deur != null and Reken.dimt():
		Hotel._slot_zin = ""
		(deur.knoop as BaseButton).pressed.emit()
		gelijk(Hotel.slot_zin(), "🔒 Nog 3 ⭐ voor het zwembad", "ook tijdens een rekenmoment")
	Reken.voor_test()
	# the room bar
	var balk: UiKamerbalk = shell.kamerbalk
	balk.ververs()
	waar(balk.op_slot("zwembad"), "de chip van het zwembad draagt een slot")
	waar(balk.op_slot("dakterras"), "die van het dak ook")
	waar(not balk.op_slot("keuken"), "die van de keuken niet")
	var chip: Button = balk.chips()["zwembad"]
	var voor2: Dictionary = Reken.totaal()
	Hotel._slot_zin = ""
	chip.pressed.emit()
	await _frames(2)
	gelijk(World.kamer_nu(), "tuin", "de chip gaat nergens heen")
	gelijk(Hotel.slot_zin(), "🔒 Nog 3 ⭐ voor het zwembad", "en zegt hoeveel nog")
	gelijk(Reken.totaal(), voor2, "en telt niet")
	waar(not chip.button_pressed, "en blijft niet aan staan")
	# the ⭐ badge: the balance as ever, and the goal on its corner
	var hud: UiHud = shell.chroom
	gelijk(hud.ster_badge.text, "⭐ 1", "de badge toont de sterren die je hebt")
	waar(hud.doel_pil.visible, "met het volgende doel erop")
	gelijk(hud.doel_pil.text, "🏊 3", "het zwembad, nog drie")
	# open: the lock goes everywhere
	State.s["avontuur"]["ster"] = 4
	State.s["sterren"] = 4
	Hotel.render()
	await _frames(3)
	deur = Hits.spot("deur_tuin_zwembad")
	waar(deur != null and not (deur.knoop as UiHotKnop).text.contains(UiTekst.AVONTUUR_SLOT_ICOON),
		"open: de deur is een deur")
	waar(not balk.op_slot("zwembad"), "en de chip een chip")
	gelijk(hud.doel_pil.text, "🪴 5", "het doel is nu de kas")
	await _af()

## The tower is the adventure's map, on a tablet and on an upright phone: a
## shut room is drawn shut with its stars, the next one has the bar, a tap on
## one says how far it is and the map stays; an open room goes there.
func test_de_toren_is_de_kaart() -> void:
	for maat in [TABLET, TELEFOON]:
		await _op(maat, func() -> void:
			_wereld(4, 6)
			State.s["avontuur"]["open"] = ["zwembad"])
		var wat := str(maat)
		var shell = _h["shell"]
		shell._plattegrond()
		await _frames(4)
		var kaart := _plattegrond()
		waar(kaart != null, "%s: de kaart is open" % wat)
		if kaart == null:
			await _af()
			continue
		for k in ["receptie", "gang", "kamer1", "kamer2", "keuken", "tuin", "zwembad"]:
			waar(not kaart.op_slot(k), "%s: %s is open" % [wat, k])
		for st in Avontuur.STAPPEN:
			var kamer := str(st["kamer"])
			if kamer == "zwembad":
				continue
			waar(kaart.op_slot(kamer), "%s: %s is dicht" % [wat, kamer])
			var cel := kaart.knop_van(kamer)
			gelijk((cel.get_node("Icoon") as Label).text, UiTekst.AVONTUUR_SLOT_ICOON, "%s: %s draagt een slot" % [wat, kamer])
			gelijk((cel.get_node("Slot") as Label).text, "%d ⭐" % (int(st["ster"]) - 6),
				"%s: %s zegt hoeveel nog" % [wat, kamer])
			gelijk((cel.get_node("Naam") as Label).text, Rooms.get_kamer(kamer).naam, "%s: en zijn naam" % wat)
			gelijk(cel.get_node_or_null("Voortgang") != null, kamer == "kas",
				"%s: alleen de volgende kamer heeft de balk (%s)" % [wat, kamer])
			# the cell and everything on it stays inside the plan
			var r := cel.get_rect()
			waar(Rect2(Vector2.ZERO, kaart.vel().size).grow(0.5).encloses(r), "%s: %s staat in de kaart" % [wat, kamer])
			for kind in cel.get_children():
				var c := kind as Control
				waar(Rect2(Vector2.ZERO, cel.size).grow(1.0).encloses(c.get_rect()),
					"%s: %s van %s past in zijn cel (%s in %s)" % [wat, c.name, kamer, str(c.get_rect()), str(cel.size)])
		var balk := kaart.knop_van("kas").get_node("Voortgang") as Control
		var vul := balk.get_node("Vul") as Control
		waar(vul.size.x > 0.0 and vul.size.x < balk.size.x, "%s: de balk is deels gevuld" % wat)
		# a tap on a lock
		var voor: Dictionary = Reken.totaal()
		var gekozen: Array = []
		kaart.kamer_gekozen.connect(func(id: String) -> void: gekozen.append(id))
		kaart.knop_van("dakterras").pressed.emit()
		await _frames(2)
		gelijk(kaart.zegt(), "🔒 Nog 74 ⭐ voor het dakterras", "%s: de kaart zegt hoeveel nog" % wat)
		gelijk(gekozen, [], "%s: en gaat nergens heen" % wat)
		waar(Ui.blad_open_nu(), "%s: de kaart blijft open" % wat)
		gelijk(World.kamer_nu(), "receptie", "%s: de camera blijft" % wat)
		gelijk(Reken.totaal(), voor, "%s: geen tik voor de rekenwacht" % wat)
		# ... for a room that is only half in the window too: the sentence stands in
		# what the window shows
		for k in ["dakterras", "speelzaal", "wasserij", "liftkamer", "raketbasis"]:
			kaart.midden_op(k)
			kaart.knop_van(k).pressed.emit()
			var zeg := kaart.vel().get_node("Zeg") as Control
			waar(kaart.in_beeld().grow(0.5).encloses(zeg.get_rect()),
				"%s: de zin over %s staat in beeld (%s in %s)" % [wat, k, str(zeg.get_rect()), str(kaart.in_beeld())])
			waar(not zeg.get_rect().intersects(kaart.knop_van(k).get_rect()), "%s: en niet over %s zelf" % [wat, k])
		# an open room
		kaart.knop_van("zwembad").pressed.emit()
		await _frames(3)
		gelijk(World.kamer_nu(), "zwembad", "%s: een open kamer brengt je erheen" % wat)
		await _af()

func _plattegrond() -> UiPlattegrond:
	if Ui.bladlaag == null or not is_instance_valid(Ui.bladlaag):
		return null
	var lijst := Ui.bladlaag.find_children("Plattegrond", "", true, false)
	return lijst[0] as UiPlattegrond if not lijst.is_empty() else null

## The lift's sheet is the same map: a floor that is still shut cannot be
## reached by lift either.
func test_de_lift_gaat_niet_naar_een_dichte_verdieping() -> void:
	await _op(TABLET, func() -> void:
		_wereld(4, 0))
	Hotel.vraag_lift("receptie")
	await _frames(4)
	var kaart := _plattegrond()
	waar(kaart != null, "het liftblad is open")
	if kaart != null:
		waar(not kaart.op_slot("gang"), "de gang is open")
		for k in ["winkels", "speelzaal", "dakterras", "raketbasis", "wasserij", "liftkamer"]:
			waar(kaart.op_slot(k), "%s is dicht" % k)
		kaart.knop_van("winkels").pressed.emit()
		await _frames(2)
		gelijk(World.kamer_nu(), "receptie", "de lift gaat niet naar de winkels")
		gelijk(kaart.zegt(), "🔒 Nog 40 ⭐ voor de winkels", "en zegt waarom")
		kaart.knop_van("gang").pressed.emit()
		await _frames(3)
		gelijk(World.kamer_nu(), "gang", "naar de gang wel")
	await _af()

# ------------------------------------------------------------ een oud hotel

## A hotel from before the adventure loses nothing: its stars count as earned,
## every room they reach is open, and so is every room it used — a game played
## there, furniture standing there, a guest or the camera there, a wish that
## points there.  A second read changes nothing; a fresh hotel stays byte for
## byte; a broken field never costs the hotel.
func test_een_oud_hotel_houdt_wat_het_gebruikte() -> void:
	var bewaard := State.s.duplicate(true)
	avontuur_aan()
	State.nieuw_spel()
	var s := State.s.duplicate(true)
	s.erase("avontuur")
	var leeg := State.ontleed(JSON.stringify({"v": 1, "s": s}))
	gelijk(leeg["avontuur"], Avontuur.vers(), "een leeg oud hotel begint het avontuur")
	var pool := State.gasten_pool()
	var g0: Dictionary = pool[0]
	g0["waar"] = "speelzaal"
	var g1: Dictionary = pool[1]
	g1["behoefte"] = "souvenir"
	s["gasten"] = [g0, g1]
	s["sterren"] = 16
	s["gespeeld"] = {"was": 3, "snoeppot": 2}
	s["plakboek"] = {"spel": {"koekjes": 1}, "gast": {}, "nieuw": []}
	s["meubels"] = [{"id": "m1_plant", "kamer": "kamer1", "type": "plant", "x": 30, "z": 30, "rot": 0}]
	s["kamerNu"] = "dakterras"
	var uit := State.ontleed(JSON.stringify({"v": 1, "s": s}))
	waar(not uit.is_empty(), "het oude hotel wordt gelezen")
	var a: Dictionary = uit["avontuur"]
	gelijk(int(a["ster"]), 16, "zijn sterren zijn verdiend")
	gelijk(a["open"], ["zwembad", "kas", "postkamer", "bakkerij", "wasserij", "winkels", "speelzaal", "dakterras"],
		"open: wat de sterren halen en wat het gebruikte, in de volgorde van de tabel")
	gelijk(bool(a["vrij"]), false, "geen schakelaar")
	gelijk(str(a["nieuw"]), "", "en niets is nieuw: deze kamers waren nooit dicht")
	State.s = uit
	waar(not Avontuur.is_open(uit, "muziekkamer"), "de muziekkamer moet nog verdiend")
	gelijk(Avontuur.nog(uit, "muziekkamer"), 65 - 16, "met de sterren die het al had")
	# the rooms of 2026-12-31 it never saw: the one its stars reach opens as a new
	# room does, at the first quiet moment, the next is its goal
	gelijk(Avontuur.rijp(uit), ["liftkamer"], "de liftkamer (12) gaat straks open, met zijn cadeau")
	gelijk(Avontuur.dicht(uit)[1], "aquarium", "en het aquarium is het volgende doel")
	gelijk(JSON.stringify(State.ontleed(JSON.stringify({"v": 1, "s": uit}))), JSON.stringify(uit),
		"nog een keer lezen verandert niets")
	# a fresh hotel round the file: byte for byte
	State.nieuw_spel()
	var vers := State.s.duplicate(true)
	gelijk(JSON.stringify(State.ontleed(JSON.stringify({"v": 1, "s": vers}))), JSON.stringify(vers),
		"een nieuw hotel blijft byte voor byte")
	# hand-edited
	vers["avontuur"] = {"ster": 7.0, "open": ["kas", "kas", "keuken", "maan", 3], "vrij": "ja", "nieuw": "maan"}
	gelijk(State.ontleed(JSON.stringify({"v": 1, "s": vers}))["avontuur"],
		{"ster": 7, "open": ["kas"], "vrij": false, "nieuw": ""}, "schoongemaakt")
	vers["avontuur"] = {"ster": -4, "open": "alles", "vrij": true}
	gelijk(State.ontleed(JSON.stringify({"v": 1, "s": vers}))["avontuur"],
		{"ster": 0, "open": [], "vrij": true, "nieuw": ""}, "ook een rare")
	vers["avontuur"] = "kapot"
	waar(not State.ontleed(JSON.stringify({"v": 1, "s": vers})).is_empty(), "een kapot avontuur kost nooit het hotel")
	# what the tools seed: everything open
	vers["avontuur"] = {"vrij": true}
	var gezaaid := State.ontleed(JSON.stringify({"v": 1, "s": vers}))
	gelijk(Avontuur.dicht(gezaaid), [], "{vrij: true}: alles open")
	State.s = bewaard

# ------------------------------------------------------------- de schakelaar

## The parents' switch on "📊 Voor ouders": every room open, and back — the
## rekenwacht counts nothing; the hotel's doors follow at once.
func test_de_schakelaar_van_de_ouders() -> void:
	await _op(TABLET, func() -> void:
		_wereld(4, 0))
	State.set("_start_keuze", true)
	var voor: Dictionary = Reken.totaal()
	var blad := UiOudersBlad.open(State.hotel, Callable())
	await _frames(3)
	var knop := blad.find_child("Kavontuur", true, false) as Button
	waar(knop != null, "de schakelaar staat op het blad")
	if knop != null:
		gelijk(knop.text, UiTekst.AVONTUUR_ALLES_OPEN, "hij biedt alles open")
		knop.pressed.emit()
		await _frames(3)
		waar(Avontuur.is_vrij(State.s), "aan")
		gelijk(Avontuur.dicht(State.s), [], "alles is open")
		waar(Games.ontgrendeld("sterren"), "ook het spel op het dak")
		var blad2 := Ui.huidig_blad()
		var knop2 := blad2.find_child("Kavontuur", true, false) as Button if blad2 != null else null
		waar(knop2 != null and knop2.text == UiTekst.AVONTUUR_WEER_SLOT, "het blad biedt nu terug")
		if knop2 != null:
			knop2.pressed.emit()
			await _frames(3)
			waar(not Avontuur.is_vrij(State.s), "uit")
			gelijk(Avontuur.dicht(State.s).size(), 19, "weer negentien dicht")
	gelijk(Reken.totaal(), voor, "geen tik voor de rekenwacht")
	Ui.blad_dicht()
	State.set("_start_keuze", false)
	await _af()

# -------------------------------------------------------- bekers en rangen

## A room's cup is pure counting on the album: every game of the room has its
## sticker → bronze, every one its silver rim → silver, gold the same; one
## game short is no cup.  The turn that completes a cup makes the hotel say so.
func test_een_beker_per_kamer() -> void:
	_op_laag()
	_wereld(2, 0)
	var spellen := Avontuur.spellen_van("keuken")
	waar(spellen.size() >= 2, "de keuken heeft spellen (%s)" % str(spellen))
	var album := {"spel": {}, "gast": {}, "nieuw": []}
	State.s["plakboek"] = album
	gelijk(Avontuur.beker(State.s, "keuken"), 0, "nog geen beker")
	for id in spellen:
		album["spel"][id] = 1
	gelijk(Avontuur.beker(State.s, "keuken"), 1, "elk spel zijn sticker: brons")
	album["spel"][spellen[0]] = 0
	gelijk(Avontuur.beker(State.s, "keuken"), 0, "één spel te weinig: geen beker")
	for id in spellen:
		album["spel"][id] = 3
	gelijk(Avontuur.beker(State.s, "keuken"), 2, "elk spel zilver: zilver")
	album["spel"][spellen[0]] = 6
	gelijk(Avontuur.beker(State.s, "keuken"), 2, "één goud is nog zilver")
	for id in spellen:
		album["spel"][id] = 6
	gelijk(Avontuur.beker(State.s, "keuken"), 3, "elk spel goud: goud")
	gelijk(Avontuur.bekers(State.s), [1, 1, 1], "één kamer met een beker, en hij is van goud")
	gelijk(Avontuur.beker_icoon(1) + Avontuur.beker_icoon(2) + Avontuur.beker_icoon(3), "🥉🥈🥇", "de drie bekers")
	gelijk(UiPlakboekBlad.kamer_kop(State.s, "keuken"), "🍪 Keuken 🥇", "het plakboek zet hem achter de kamer")
	gelijk(UiPlakboekBlad.kamer_kop(State.s, "zwembad"), "🔒 Zwembad", "een dichte kamer draagt daar een slot")
	gelijk(Avontuur.beker(State.s, "maan"), 0, "een kamer zonder spellen heeft geen beker")
	# the turn that completes it
	for id in spellen:
		album["spel"][id] = 1
	album["spel"].erase(spellen[0])
	Plakboek.beurt_klaar(spellen[0])
	var gezegd := false
	for m in Hotel.meld_rij():
		gezegd = gezegd or str(m["tekst"]) == "🥉 Bronzen beker voor de keuken!"
	waar(gezegd, "de laatste sticker van de keuken: het hotel zegt het (%s)" % str(Hotel.meld_rij()))
	var n := Hotel.meld_rij().size()
	Plakboek.beurt_klaar(spellen[0])
	gelijk(Hotel.meld_rij().size(), n, "een tweede beurt is geen nieuwe beker")
	await _af()

## The career: a title from the stars earned, said once when it is reached,
## and on the hotel's tile of the start sheet.
func test_de_rang_klimt_mee() -> void:
	_op_laag()
	_wereld(2, 0)
	gelijk(Avontuur.rang_tekst(State.s), "🧺 Hulpje", "je begint als hulpje")
	var vorige := -1
	for r in Avontuur.RANGEN:
		waar(int(r["ster"]) > vorige, "de rangen klimmen (%s)" % r["naam"])
		vorige = int(r["ster"])
	gelijk(str(Avontuur.rang_bij(9)["naam"]), "Hulpje", "negen: nog hulpje")
	gelijk(str(Avontuur.rang_bij(10)["naam"]), "Piccolo", "tien: piccolo")
	gelijk(str(Avontuur.rang_bij(80)["naam"]), "Directeur", "tachtig: directeur")
	gelijk(str(Avontuur.rang_bij(109)["naam"]), "Directeur", "tot en met honderdnegen")
	gelijk(Avontuur.rang_tekst({"avontuur": {"ster": 110}}), "🔭 Torenwachter", "honderdtien: torenwachter")
	gelijk(Avontuur.rang_tekst({"avontuur": {"ster": 500}}), "🚀 Astronaut", "en een astronaut blijft astronaut")
	for paar in [["Directeur", "dakterras"], ["Torenwachter", "glijbaan"], ["Astronaut", Avontuur.TOP]]:
		gelijk(str(Avontuur.rang_bij(Avontuur.prijs(paar[1]))["naam"]), paar[0], "%s word je bij %s" % paar)
		gelijk(str(Avontuur.rang_bij(Avontuur.prijs(paar[1]) - 1)["naam"]) == paar[0], false, "en niet eerder")
	State.s["avontuur"]["ster"] = 9
	State.s["avontuur"]["open"] = ["zwembad", "kas"]
	Econ.sterren(1, "test")
	var zinnen: Array = []
	for m in Hotel.meld_rij():
		zinnen.append(str(m["tekst"]))
	gelijk(zinnen, ["🧳 Je bent nu Piccolo!"], "de tiende ster: het hotel zegt het")
	Econ.sterren(1, "test")
	gelijk(Hotel.meld_rij().size(), 1, "de elfde niet nog eens")
	gelijk(Avontuur.rang_tekst(State.s), "🧳 Piccolo", "en zo heet je nu")
	await _af()

## The wardrobe pieces of the adventure (a medal with the post room, a crown
## of stars on the roof): every guest gets one the moment its room opens and
## wears it when the place is free; a guest who checks in later too; no stall
## sells one.
func test_de_kleding_van_het_avontuur() -> void:
	_op_laag()
	var gasten := _wereld(3, 15)
	State.s["avontuur"]["open"] = ["zwembad", "kas", "liftkamer"]
	var stukken: Array = []
	for st in Avontuur.STAPPEN:
		if st.has("stuk"):
			stukken.append(str(st["stuk"]))
	# 2026-12-28, later that day: every room gives a piece (the owner asked for
	# "meer unlockables and rewards", and for more clothes)
	gelijk(stukken, ["zwemband", "tuinbroek", "bouwhelm", "medaille", "duikfles", "schort", "pyjama",
		"koffertje", "rugzak", "handdoek", "cape", "vleugeltjes", "sterrenkroon", "suikerspin",
		"clownskraag", "duikbril", "zakhorloge", "skis", "ruimtepak"], "elke kamer geeft een stuk")
	gelijk(stukken.size(), Avontuur.STAPPEN.size(), "negentien kamers, negentien stukken")
	for stuk in stukken:
		waar(ArtGasten.KLEDING.has(stuk), "%s is een kledingstuk" % stuk)
		waar(ArtGasten.ACC_NAMEN.has(stuk), "%s zit in de sleutelvolgorde" % stuk)
		for winkel in preload("res://games/_winkel/beurt.gd").WAREN:
			waar(not (preload("res://games/_winkel/beurt.gd").WAREN[winkel] as Array).has(stuk),
				"%s is niet te koop bij %s" % [stuk, winkel])
	# one guest already wears a scarf: he keeps it, the medal lies in his wardrobe
	var sjaal := str(gasten[1]["id"])
	World.accessoire(sjaal, "sjaaltje", true)
	gelijk(Hotel.avontuur_stap(), ["postkamer"], "de postkamer gaat open")
	for g in gasten:
		var id := str(g["id"])
		waar(State.kast_van(id).has("medaille"), "%s heeft de medaille in de kast" % g["naam"])
		gelijk(World.accessoires(id).has("medaille"), id != sjaal, "%s draagt hem (of houdt zijn sjaal)" % g["naam"])
		waar(not State.kast_van(id).has("sterrenkroon"), "de kroon is van het dak")
	waar(World.accessoires(sjaal).has("sjaaltje"), "de sjaal blijft om")
	var gezegd := false
	for m in Hotel.meld_rij():
		gezegd = gezegd or str(m["tekst"]) == "🏅 Een medaille voor elk dier!"
	waar(gezegd, "het hotel zegt het (%s)" % str(Hotel.meld_rij()))
	# a guest who comes later
	var laat: Dictionary = State.gasten_pool()[4]
	(State.s["gasten"] as Array).append(laat)
	World.sync(State.s["gasten"])
	Hotel.avontuur_kast(laat, true)
	waar(World.accessoires(str(laat["id"])).has("medaille"), "wie later komt krijgt hem ook")
	# taken off stays off: the start only fills the wardrobe
	World.accessoire_weg(str(laat["id"]), "medaille")
	Hotel.avontuur_kast(laat, false)
	waar(not World.accessoires(str(laat["id"])).has("medaille"), "wie hem afdoet houdt hem af")
	waar(State.kast_van(str(laat["id"])).has("medaille"), "maar hij blijft van hem")
	# both pieces build and bake on every kind
	for stuk in stukken:
		for kind in ArtGasten.SOORTEN:
			var kaal := ArtGasten.bouw(kind, "rust", "")
			var aan := ArtGasten.bouw(kind, "rust", stuk)
			waar(str(aan) != str(kaal), "%s op de %s is te zien" % [stuk, kind])
			waar(Art.dier(kind, "rust", 3, stuk) != null, "%s op de %s bakt" % [stuk, kind])
	await _af()

## 2026-12-28: every room gives a piece now, four of them for the body.  The
## NEWEST present is the one you see: it goes on where the place is free or
## holds an older present — never over a piece the child bought.  A guest who
## checks in later gets them all in his wardrobe and puts on ONE, his own
## pick, so the hotel does not fill with animals in the same four things.
func test_het_nieuwste_cadeau_gaat_aan() -> void:
	_op_laag()
	var gasten := _wereld(3, 4)
	gelijk(Hotel.avontuur_stap(), ["zwembad"], "vier sterren: het zwembad gaat open")
	for g in gasten:
		waar(World.accessoires(str(g["id"])).has("zwemband"), "%s draagt de zwemband" % g["naam"])
	var gezegd := false
	for m in Hotel.meld_rij():
		gezegd = gezegd or str(m["tekst"]) == "🛟 Een zwemband voor elk dier!"
	waar(gezegd, "het hotel zegt het (%s)" % str(Hotel.meld_rij()))
	# one of them buys a jumper: that is the child's own choice from now on
	var koper := str(gasten[0]["id"])
	State.in_kast(koper, "trui")
	World.accessoire(koper, "trui")
	waar(not World.accessoires(koper).has("zwemband"), "de trui gaat over de zwemband: één stuk per plek")
	Econ.sterren(5, "test")
	gelijk(Hotel.avontuur_stap(), ["kas"], "negen sterren: de kas gaat open")
	for g in gasten:
		var id := str(g["id"])
		waar(State.kast_van(id).has("tuinbroek"), "%s heeft de tuinbroek in de kast" % g["naam"])
		if id == koper:
			waar(World.accessoires(id).has("trui") and not World.accessoires(id).has("tuinbroek"),
				"wie een trui kocht houdt zijn trui aan")
		else:
			waar(World.accessoires(id).has("tuinbroek") and not World.accessoires(id).has("zwemband"),
				"%s draagt nu de tuinbroek: het nieuwste cadeau, de zwemband ligt in de kast" % g["naam"])
		waar(State.kast_van(id).has("zwemband"), "%s houdt zijn zwemband" % g["naam"])
	# who checks in later: everything in the wardrobe, one piece on
	var laat: Dictionary = State.gasten_pool()[5]
	(State.s["gasten"] as Array).append(laat)
	World.sync(State.s["gasten"])
	Hotel.avontuur_kast(laat, true, true)
	var lid := str(laat["id"])
	waar(State.kast_van(lid).has("zwemband") and State.kast_van(lid).has("tuinbroek"), "allebei in zijn kast")
	gelijk(World.accessoires(lid).size(), 1, "en één ervan aan (%s)" % str(World.accessoires(lid)))
	var eerst: Array = World.accessoires(lid)
	World.accessoire_weg(lid, str(eerst[0]))
	Hotel.avontuur_kast(laat, true, true)
	gelijk(World.accessoires(lid), [], "wat hij afdeed blijft af: hij had ze al")
	# with every present the later guests do not all pick the same one
	var alles: Array = []
	var stukken := 0
	for st in Avontuur.STAPPEN:
		alles.append(str(st["kamer"]))
		stukken += 1 if st.has("stuk") else 0
	State.s["avontuur"]["open"] = alles
	var keuzes := {}
	for g in State.gasten_pool().slice(6):
		(State.s["gasten"] as Array).append(g)
		World.sync(State.s["gasten"])
		Hotel.avontuur_kast(g, true, true)
		var aan: Array = World.accessoires(str(g["id"]))
		gelijk(aan.size(), 1, "%s trekt één cadeau aan (%s)" % [g["naam"], str(aan)])
		gelijk(State.kast_van(str(g["id"])).size(), stukken, "en heeft ze allemaal")
		if not aan.is_empty():
			keuzes[str(aan[0])] = true
	waar(keuzes.size() >= 3, "de gasten kiezen niet allemaal hetzelfde (%s)" % str(keuzes.keys()))
	# the words: a singular piece with "Een", the wings without
	gelijk(UiTekst.avontuur_stuk("🦋", "vleugeltjes", true), "🦋 Vleugeltjes voor elk dier!", "vleugeltjes: meervoud")
	for st in Avontuur.STAPPEN:
		if not st.has("stuk"):
			continue
		var kl: Dictionary = ArtGasten.KLEDING[str(st["stuk"])]
		var zin := UiTekst.avontuur_stuk(str(kl["icoon"]), str(kl["naam"]), bool(kl.get("meer", false)))
		waar(zin.length() <= 40 and Ui.mist_tekens(zin).is_empty(), "'%s' past en bestaat" % zin)
		gelijk(zin.contains(" Een "), not bool(kl.get("meer", false)), "'%s': een, of meervoud" % zin)
	await _af()

## The roof opens with the firework's flag, twenty coins and the crown of stars,
## and the child is Directeur — and it is not the end any more: the fair is next.
func test_het_dak_is_een_feest() -> void:
	_op_laag()
	var gasten := _wereld(2, 79)
	State.s["avontuur"]["open"] = _tot("dakterras")
	var munten := int(State.s["munten"])
	Econ.sterren(1, "test")
	gelijk(Hotel.avontuur_stap(), ["dakterras"], "de tachtigste ster opent het dak")
	gelijk(Avontuur.volgende(State.s), "kermis", "en daarna komt de kermis")
	gelijk(int(State.s["munten"]), munten + 20, "twintig munten")
	gelijk(Avontuur.rang_tekst(State.s), "👑 Directeur", "en je bent directeur")
	waar(State.kast_van(str(gasten[0]["id"])).has("sterrenkroon"), "met de sterrenkroon")
	waar(Games.ontgrendeld("sterren"), "de sterren op het dak zijn te tellen")
	await _af()

## The rooms that open before `kamer`, in the order of the table.
func _tot(kamer: String) -> Array:
	var uit: Array = []
	for st in Avontuur.STAPPEN:
		if str(st["kamer"]) == kamer:
			break
		uit.append(str(st["kamer"]))
	return uit

## The very top: the rocket is the last room, twenty-five coins, and the child is
## an Astronaut.
func test_de_raket_is_het_doel() -> void:
	_op_laag()
	_wereld(2, 139)
	State.s["avontuur"]["open"] = _tot("raketbasis")
	gelijk(Avontuur.volgende(State.s), "raketbasis", "alleen de raket is nog dicht")
	var munten := int(State.s["munten"])
	Econ.sterren(1, "test")
	gelijk(Hotel.avontuur_stap(), ["raketbasis"], "de honderdveertigste ster opent de raketbasis")
	gelijk(Avontuur.volgende(State.s), "", "het hele hotel is open")
	gelijk(Avontuur.dicht(State.s), [], "niets meer dicht")
	gelijk(int(State.s["munten"]), munten + 25, "vijfentwintig munten")
	gelijk(Avontuur.rang_tekst(State.s), "🚀 Astronaut", "en je bent astronaut")
	await _af()

## A hotel that already had the stars when ten rooms were built (2026-12-31): the
## save loads as it was; at the first quiet moment every room its stars reach
## opens AT ONCE — one sentence that says how many, all their coins in one
## number, one message for all their pieces — and the rooms over its stars wait.
## `nieuw` is one of them, and the way there is open.
func test_een_oud_avontuur_krijgt_de_nieuwe_kamers_samen() -> void:
	_op_laag()
	_wereld(2, 103)
	var oud := ["zwembad", "kas", "postkamer", "bakkerij", "wasserij", "winkels", "speelzaal",
		"muziekkamer", "dakterras"]
	State.s["avontuur"] = {"ster": 103, "open": oud, "vrij": false, "nieuw": ""}
	State.s = State.ontleed(JSON.stringify({"v": 1, "s": State.s}))
	gelijk(State.s["avontuur"]["open"], oud, "na het lezen: de kamers van toen")
	gelijk(Avontuur.nieuw(State.s), "", "en niets nieuw")
	var munten := int(State.s["munten"])
	var nieuw := ["liftkamer", "aquarium", "kelder", "badhuis", "kermis", "circus"]
	Hotel.start()                       # the first quiet moment
	for k in nieuw:
		waar(Hotel.kamer_open(k), "%s ging open" % k)
	gelijk(Avontuur.dicht(State.s), ["glijbaan", "klokzolder", "berghut", "raketbasis"], "de rest wacht op zijn sterren")
	gelijk(Avontuur.volgende(State.s), "glijbaan", "met de glijbaan als doel")
	gelijk(int(State.s["munten"]), munten + 6 + 6 + 8 + 8 + 12 + 12, "alle zes de cadeaus")
	var gezegd: Array = [_toast()]
	for m in Hotel.meld_rij():
		gezegd.append(str(m["tekst"]))
	waar(gezegd.has("🔓 6 nieuwe kamers zijn open!"), "één zin voor allemaal (%s)" % str(gezegd))
	waar(gezegd.has("🎁 52 munten"), "en hun munten in één getal (%s)" % str(gezegd))
	for zin in gezegd:
		waar(not str(zin).contains("is open!"), "en geen zin per kamer (%s)" % zin)
	var per_dier := gezegd.filter(func(z) -> bool: return str(z).ends_with("voor elk dier!"))
	waar(per_dier.size() <= 1, "hun kleren in één zin (%s)" % str(per_dier))
	# the child is led to one of them, along open rooms
	var doel := Avontuur.nieuw(State.s)
	waar(nieuw.has(doel), "de wegwijzer wijst naar een nieuwe kamer (%s)" % doel)
	for k in Rooms.pad("receptie", doel):
		waar(Hotel.kamer_open(k), "de weg erheen is open: %s" % k)
	Hotel.naar_kamer(doel)
	gelijk(World.kamer_nu(), doel, "en je kunt erheen")
	waar(not Avontuur.onbezocht(State.s).has(doel), "binnen is hij niet nieuw meer")
	gelijk(Hotel.avontuur_stap(), [], "en er gaat niet nog iets open")
	# the other five go on pointing the way, one after the other, until all were seen
	var gezien := [doel]
	while Avontuur.nieuw(State.s) != "" and gezien.size() < 9:
		var volgende := Avontuur.nieuw(State.s)
		waar(nieuw.has(volgende) and not gezien.has(volgende), "dan wijst hij naar %s" % volgende)
		gezien.append(volgende)
		Hotel.naar_kamer(volgende)
	gelijk(gezien.size(), nieuw.size(), "alle zes komen aan de beurt (%s)" % str(gezien))
	waar(not State.s["avontuur"].has("onbezocht"), "en dan staat er niets meer in de opslag")
	await _af()

## The banner of the moment (only drawn while the world is lively): one room says
## its name; several share one, with their pictograms in a row; the roof has its
## firework and the rocket its own launch, and each stays as long as it needs.
func test_de_banner_van_een_opening() -> void:
	_op_laag()
	var een := UiAvontuurBanner.toon(_laag, UiTekst.avontuur_open("het zwembad"), UiTekst.avontuur_kado(5), false, 24)
	gelijk(een.regels(), ["🔓 Het zwembad is open!", "🎁 5 munten"] as Array[String], "één kamer: zijn naam en zijn cadeau")
	var veel := UiAvontuurBanner.toon(_laag, UiTekst.avontuur_open_veel(3), UiTekst.avontuur_kado(20), false, 24, "🐠🧳🛁")
	gelijk(veel.regels(), ["🔓 3 nieuwe kamers zijn open!", "🐠🧳🛁", "🎁 20 munten"] as Array[String],
		"meer kamers: hoeveel, welke, en hun cadeau samen")
	waar(een.is_queued_for_deletion(), "en nooit twee banners over elkaar")
	waar(UiAvontuurBanner.duur_van(true, true) > UiAvontuurBanner.duur_van(true, false)
		and UiAvontuurBanner.duur_van(true, false) > UiAvontuurBanner.duur_van(false, false), "een feest duurt langer")
	var raket := UiAvontuurBanner.toon(_laag, UiTekst.avontuur_open("de raketbasis"), "", true, 24, "", true)
	waar(raket.raket and raket.feest, "de raket stijgt op")
	gelijk(raket.duur(), UiAvontuurBanner.DUUR_RAKET, "en krijgt de tijd")
	await _frames(3)                    # every banner draws without an error
	raket.t = 1.6
	await _frames(2)
	raket.t = 3.4
	await _frames(2)
	raket.queue_free()
	await _af()
