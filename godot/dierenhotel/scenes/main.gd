extends Node
## The shell.  Boots the autoloads into a running world, keeps one unit equal to
## one CSS pixel at every window size and device pixel ratio (architecture.md
## §4.1), and lays out the chrome around the world frame (§4.5).
##
## Three rules decide every layout here, and they are the ones from world.md
## §6.5 / art-sound-rules.md §16.9 — expressed in units on the shell, not as
## media queries on a document:
##   * the world frame gets every unit the chrome does not use, and never falls
##     below KADER_MIN = 200: the chrome gives way, never the world;
##   * a tap target is at least 48 units, 44 only below a 360 unit frame;
##   * a child-facing letter is never below 12 px.

const KADER_MIN := 200         ## units; the world never gets less than this
const APP_MAX := 1180          ## units; the reading width cap on a big tablet
const BREED_ZIJ := 900         ## landscape from here on is the wide shell
const LAAG_LANDSCHAP := 450    ## landscape under this is the compact shell
const VOET_UIT := 520          ## the footer disappears below this width
const TELEFOON := 520          ## portrait under this width is the phone shell

@onready var wereld_vp: SubViewport = $Wereld
@onready var kamer_scene: Node2D = $Wereld/Kamer
@onready var scherm: MarginContainer = $Scherm
@onready var kolom: VBoxContainer = $Scherm/Kolom
@onready var chroom: UiHud = $Scherm/Kolom/Chroom
@onready var middenrij: HBoxContainer = $Scherm/Kolom/Middenrij
@onready var kaderdoos: PanelContainer = $Scherm/Kolom/Middenrij/Kaderdoos
@onready var kader: Control = $Scherm/Kolom/Middenrij/Kaderdoos/Kader
@onready var beeld: TextureRect = $Scherm/Kolom/Middenrij/Kaderdoos/Kader/Beeld
@onready var vanglaag: Control = $Scherm/Kolom/Middenrij/Kaderdoos/Kader/Vanglaag
## The paper of the maths bar (PLAN.md §3.1), between the catch areas and the
## buttons: it paints over the world and catches nothing.
@onready var balklaag: UiRekenbalk = $Scherm/Kolom/Middenrij/Kaderdoos/Kader/Balklaag
@onready var knoplaag: Control = $Scherm/Kolom/Middenrij/Kaderdoos/Kader/Knoplaag
@onready var naamlaag: Control = $Scherm/Kolom/Middenrij/Kaderdoos/Kader/Naamlaag
@onready var rail: VBoxContainer = $Scherm/Kolom/Middenrij/Rail
@onready var kamerbalk: UiKamerbalk = $Scherm/Kolom/Kamerbalk
var spelbalk: UiSpelbalk = null   ## takes the room bar's place while a game runs
var _spel_titel: Dictionary = {}  ## {icoon, titel} of the running game, or empty
@onready var voet: Label = $Scherm/Kolom/Voet
@onready var toastlaag: Control = $Toastlaag
@onready var bladlaag: Control = $Bladlaag

var _bezig := false
var _gemeld := false
var _tikken := 0
var _geluid_klaar := false
var _bak_repaint := false         ## a bowl repaint is already queued (V5)
var _compact := false
var _telefoon := false
## An upright phone (`Ui.staand`, 2026-12-21): one row of badges, the frame over
## the whole width with the room on top and the panel under it, and a tab bar at
## the thumb instead of the chrome's buttons and the room chips.
var _staand := false
var tabbalk: UiTabbalk = null
var _kader_vorm: StyleBox = null      ## the frame's own border, put back outside `_staand`
var _kader_kaal: StyleBoxFlat = null
## The intro of a fresh game while it is on the glass, or null (ui/intro.gd).
var intro: UiIntro = null
## The start sheet with the hotels, when there was a hotel to come back to.
var startblad: UiStartblad = null
## W2 web (2026-10-09): the browser around the game — back button, safe
## areas, storage, wake lock (ui/web.gd).  Only in the web export, else null.
var web: UiWeb = null

func _ready() -> void:
	_vorm_uit_url()
	Ui.registreer_lagen(knoplaag, naamlaag, toastlaag, bladlaag, vanglaag, balklaag)
	Ui.registreer_wortels([scherm, toastlaag, bladlaag])
	World.registreer_viewport(wereld_vp, kamer_scene)
	beeld.texture = wereld_vp.get_texture()
	get_window().size_changed.connect(_op_venster)
	kader.resized.connect(_op_kader)
	scherm.resized.connect(_pas_shell)
	Ui.thema_veranderd.connect(_op_thema)
	Hits.hotspot_getikt.connect(func(id: String) -> void:
		_tikken += 1
		print("[probe] tik=", _tikken, " id=", id))
	Ui.kaart_geopend.connect(_meld_kaart)
	# The game bar (owner, 2026-09-18): the registry says a game started or
	# stopped, the shell swaps the room bar for `⬅ Terug` and back.
	spelbalk = UiSpelbalk.new()
	spelbalk.visible = false
	kolom.add_child(spelbalk)
	kolom.move_child(spelbalk, kamerbalk.get_index() + 1)
	tabbalk = UiTabbalk.new()
	kolom.add_child(tabbalk)
	kolom.move_child(tabbalk, kamerbalk.get_index() + 1)
	tabbalk.kaart_gevraagd.connect(_plattegrond)
	chroom.tabbalk = tabbalk
	_kader_vorm = kaderdoos.get_theme_stylebox("panel")
	Ui.strook_verlegd.connect(_meld_strook)
	Ui.bord_veranderd.connect(_meld_bord)
	Games.spel_gestart.connect(_spel_aan)
	Games.spel_gestopt.connect(_spel_uit)
	# ... and the animal of the turn beside it (owner, 2026-09-23)
	Games.speler_veranderd.connect(_op_speler)

	# The save owns the sound: every time `State.s` is replaced (a fresh game, a
	# restored save) the mixer is told what the child chose last (V1 finding 2).
	State.veranderd.connect(_volg_geluid)
	_bouw_chroom()
	Hotel.hud_veranderd.connect(_ververs_chroom)
	Ui.munten_geheim_veranderd.connect(func(_aan: bool) -> void: _ververs_chroom())
	Games.spel_gestopt.connect(func(_id: String) -> void: Ui.zet_munten_geheim(false))
	Hotel.dag_veranderd.connect(func(_d: int) -> void: _meld_stand("dag"))
	Hotel.bord_veranderd.connect(_ververs_chroom)
	Hotel.lift_gevraagd.connect(_lift)
	Rooms.kamers_veranderd.connect(_nieuwe_kamers)
	World.kamer_veranderd.connect(func(_k: String) -> void: kamerbalk.ververs())
	if OS.has_feature("web"):
		World.kamer_veranderd.connect(func(_k: String) -> void: _meld_na_de_rit())
		# the evening round and a new morning lay out new buttons in the room
		# that is already in view ("🌙 Morgen ▸", the families, the bell): a
		# probe hears them too, so `tools/speel.js` can tap `av_morgen`
		Hotel.avond_veranderd.connect(func() -> void: _meld_knoppen())
		Hotel.dag_veranderd.connect(func(_d: int) -> void: _meld_knoppen())
		# ... and a room of the adventure that opens: its door sign changed
		Hotel.kamer_geopend.connect(func(_k: String) -> void: _meld_knoppen())
	# V5 (PLAN.md): a bowl level can change right in the middle of the world
	# tick, while the eat loop is still walking over the animals.  A repaint
	# there would rebuild the hotel's buttons underneath that loop, so it goes
	# deferred — and only for the room the child is actually looking at.
	World.bak_veranderd.connect(_bak_gewijzigd)

	# --- W2 web (2026-10-09): one UiWeb, only in the web export (ui/web.gd) ---
	if OS.has_feature("web"):
		web = UiWeb.new()
		web.shell = self
		add_child(web)
		web.randen_veranderd.connect(_pas_shell)
	# --- einde W2 web ---
	_op_venster()
	_pas_shell()
	# `geen_start` is set by the headless layout test, which drops this shell
	# into a SubViewport to measure the five frames and must not touch the save.
	if not has_meta("geen_start"):
		_begin()
		_meld_later()

## Someone's bowl changed level.  The button that says "Vol" is built by
## `Hotel.hotspots()`, which `render()` calls, so a change has to reach it —
## but never on the tick that caused it (see the connect above).
func _bak_gewijzigd(kamer: String, _slot: String) -> void:
	if kamer != World.kamer_nu():
		return
	if _bak_repaint:
		return          # four animals chewing one bowl is one repaint, not four
	_bak_repaint = true
	_schildert_bak.call_deferred()

## The deferred half of `_bak_gewijzigd`.  The flag is cleared here and not by
## a timer, so everything the world changed while this was queued is drawn by
## this one render.
func _schildert_bak() -> void:
	_bak_repaint = false
	Hotel.render()

# ---------------------------------------------------------------- opstarten

## world.md §6.2: read the save, always start a living world behind the sheet,
## and only then ask.  Nothing is written before the child answered
## (architecture.md §9), so looking at the start screen cannot destroy a save.
##
## A FRESH game — no hotel at all, or a new one from the start sheet — begins
## with the intro (ui/intro.gd); continuing a hotel never does: a child who
## comes back is not held up by a story it has already seen.  The flow decides
## this, the save carries no field for it.
##
## The tablet holds three hotels (save slots, `State.HOTELS`; owner 2026-10-01).
## With none of them in use the first one starts at once, as before; otherwise
## the start sheet shows them (`ui/startblad.gd`) and the child picks one.
func _begin() -> void:
	_opslag_uit_url()
	State.nieuw_spel()
	Hotel.start()
	_ververs_chroom()
	if not UiStartblad.een_hotel():
		State.kies_hotel(1)
		State.start_gekozen()
		_volg_geluid()
		_meld_stand("vers")
		_intro_start()
		return
	var bewaard := State.samenvatting(State.hotel)
	var lijst: Array[String] = []
	for h in State.hotels():
		lijst.append("%d:%s" % [int(h["hotel"]), "leeg" if bool(h["leeg"]) else "dag%d" % int(h["dag"])])
	print("[probe] hotels=", " ".join(lijst), " actief=", State.hotel)
	print("[probe] opslag= dag=", int(bewaard.get("dag", 1)),
		" sterren=", int(bewaard.get("sterren", 0)),
		" munten=", int(bewaard.get("munten", 0)))
	_maak_startblad()
	startblad.toon()

func _maak_startblad() -> void:
	if startblad != null and is_instance_valid(startblad):
		return
	startblad = UiStartblad.new()
	add_child(startblad)
	startblad.gekozen.connect(_hotel_gekozen)
	startblad.vervangen.connect(_hotel_vervangen)
	startblad.blad_klaar.connect(_meld_stand)

## `🏨 Hotels` in the chrome (2026-10-01): the hotels again, during play — to
## switch to a sister's hotel without restarting the app, to start a new one,
## or for a parent's `💾`/`📂` on a tablet that had no hotel before this one.
## A running game stops the normal way first, and the hotel is saved before
## anything else can happen to it.
func _hotels() -> void:
	if not Games.actief().is_empty():
		Games.stop()
	_bewaar_huidig()
	_maak_startblad()
	startblad.in_spel = true
	startblad.toon()

## The hotel that is running goes to its file now (a no-op before the start
## sheet was answered: then nothing runs that could be lost).
func _bewaar_huidig() -> void:
	if State.gestart():
		State.bewaar()

## Leave the running hotel's world behind before another one takes its place:
## the walk-along, and every button of the old day — a half-done check-in, a
## bill on the counter, the evening's families.  `Hotel.start()` paints the new
## hotel's own afterwards, exactly as after a reload.
func _ruim_hotel_op() -> void:
	Hotel.stop_volgen()
	Hits.wis_alles()

## The child picked hotel `n` on the start sheet: continue it, or (`nieuw`)
## begin a fresh hotel there — the sheet already asked whether an old one may
## go.  A hotel whose file turns out unreadable after all begins fresh.
## During play the hotel that runs is saved first; picking it again plays on.
func _hotel_gekozen(n: int, nieuw: bool) -> void:
	if State.gestart():
		if n == State.hotel and not nieuw:
			_meld_stand("blijf")
			_meld_knoppen()
			return
		_bewaar_huidig()
		_ruim_hotel_op()
	State.kies_hotel(n)
	if not nieuw and State.lees():
		State.start_gekozen()
		_volg_geluid()
		Hotel.start()
		_ververs_chroom()
		_meld_stand("verder")
		_meld_knoppen()
		return
	State.nieuw_spel()
	State.start_gekozen()
	_volg_geluid()
	Hotel.start()
	_ververs_chroom()
	_meld_stand("nieuw")
	_intro_start()
	_meld_knoppen()

## A parent's `📂 Open` gave up the RUNNING hotel's slot for a file: the file
## is the hotel now, so it is loaded without saving the old one over it.
func _hotel_vervangen(n: int) -> void:
	_ruim_hotel_op()
	State.kies_hotel(n)
	if not State.lees():
		return
	State.start_gekozen()
	_volg_geluid()
	Hotel.start()
	_ververs_chroom()
	_meld_stand("vervangen")

# ------------------------------------------------------------------- intro

## Lay the intro over the whole shell — over the chrome, the room bar, the
## sheets and the toasts: it is the last child of the shell on purpose.
func _intro_start() -> void:
	if intro_loopt():
		intro.sluit("weg")          # tidies up NOW, before the new one takes the stage
	intro = UiIntro.new()
	add_child(intro)
	intro.stap_veranderd.connect(_intro_stap)
	intro.klaar.connect(_intro_klaar)
	intro.begin()

func intro_loopt() -> bool:
	return intro != null and is_instance_valid(intro) and not intro.is_dicht()

## One `[probe]` line when the welcome card is up, and where it is: a probe
## taps it away (any tap does) or waits for "[probe] intro=klaar".
func _intro_stap(stap: int, aantal: int) -> void:
	print("[probe] intro stap=%d/%d" % [stap + 1, aantal])
	await _na_plaatsing()
	if intro_loopt():
		print("[probe] introkaart=", intro.kaart_rect())

func _intro_klaar(hoe: String) -> void:
	print("[probe] intro=klaar hoe=", hoe)
	intro = null
	# the hotel's own buttons are back on the glass (the intro had them step
	# aside), and a probe steers on the newest lines
	_meld_knoppen()

# ------------------------------------------------------------------ chroom

## Build (or rebuild at a new text size) the chrome and the room bar.
func _bouw_chroom() -> void:
	chroom.bouw(Ui.maten)
	# every chrome button is a free tap for the rekenwacht (`_poort`)
	chroom.munt_badge.pressed.connect(_poort.bind(chroom.munt_badge, _kassa))
	chroom.brief_badge.pressed.connect(_poort.bind(chroom.brief_badge, _brievenmuur))
	chroom.ster_badge.pressed.connect(_poort.bind(chroom.ster_badge, _plakboek))
	chroom.geluid_knop.pressed.connect(_poort.bind(chroom.geluid_knop, _geluid))
	chroom.prikbord_knop.pressed.connect(_poort.bind(chroom.prikbord_knop, Hotel.bord_open))
	chroom.avond_knop.pressed.connect(_poort.bind(chroom.avond_knop, Hotel.avondronde))
	chroom.hotels_knop.pressed.connect(_poort.bind(chroom.hotels_knop, _hotels))
	tabbalk.bouw(Ui.maten)
	kamerbalk.bouw(Ui.maten)
	if not kamerbalk.kamer_gekozen.is_connected(_naar_kamer):
		kamerbalk.kamer_gekozen.connect(_naar_kamer)
		kamerbalk.kaart_gevraagd.connect(_plattegrond)
		kamerbalk.verstopt_veranderd.connect(_meld_verstopt)
	_ververs_chroom()

func _naar_kamer(id: String) -> void:
	Hotel.naar_kamer(id)

## A chrome button through the rekenwacht (`Reken`, 2026-10-09): counted as a
## free tap, and refused while the child owes a sum (sound on/off and the
## evening with a bill to settle excepted) — then it shakes and nothing opens.
func _poort(knop: Control, doe: Callable) -> void:
	if Reken.laat_door("spel", "chroom:" + str(knop.name), knop):
		doe.call()

## A sum came up or went (owner, 2026-09-24): the room chips and the door
## signs stepped aside or came back.  One line, so a browser probe knows why
## the `chip` lines are missing and which card it is answering.
func _meld_verstopt(aan: bool) -> void:
	print("[probe] kamerbalk verstopt=", aan, " som=", Ui.som_kaart_in_beeld())

# ---------------------------------------------------------------- spelbalk

## A game started: the room chips are not part of the sum and took the whole
## row, so the row becomes the game bar — `⬅ Terug` first, always in the same
## place, the game's name beside it.
func _spel_aan(id: String) -> void:
	var def := Games.definitie(id)
	var hs: Dictionary = def.get("hotspot", {})
	_spel_titel = {"icoon": str(hs.get("icoon", "")), "titel": str(def.get("naam", id))}
	_bouw_spelbalk()
	_pas_shell()

func _spel_uit(_id: String) -> void:
	_spel_titel = {}
	_pas_shell()

func _bouw_spelbalk() -> void:
	if spelbalk == null or _spel_titel.is_empty():
		return
	spelbalk.bouw(str(_spel_titel["icoon"]), str(_spel_titel["titel"]), Ui.maten, Ui.tap_maat(),
		_terug, _compact, _wissel)
	_zet_speler_knop()

## `⬅ Terug` and the animal of the turn: taps of the game, counted by the
## rekenwacht and never refused — a game can always be left.
func _terug() -> void:
	Reken.laat_door("spel", "spelbalk:terug", spelbalk.terug_knop if spelbalk != null else null)
	Games.stop()

func _wissel() -> void:
	Reken.laat_door("spel", "spelbalk:speler")
	Games.wissel_speler()

func spel_balk_aan() -> bool:
	return spelbalk != null and not _spel_titel.is_empty()

## The animal of the turn on the game bar (owner, 2026-09-23): shown only when
## the running game has one AND somebody else could take its turn — with a
## single animal the button could do nothing, so it is not there.
func _zet_speler_knop() -> void:
	if spelbalk == null:
		return
	var gast: Dictionary = State.gast_van(Games.speler()) if Games.kan_wisselen() else {}
	spelbalk.zet_speler(str(Hotel.DIER_ICOON.get(str(gast.get("kind", "")), "🐾")),
		str(gast.get("naam", "")))

## The running game moved on to another animal (the next key, the next
## sleeper) or started with one: redraw the button, and lay the shell out again
## because the bar may have grown or shrunk by it.
func _op_speler(_gast: String) -> void:
	if not is_inside_tree() or not spel_balk_aan():
		return
	_zet_speler_knop()
	_pas_shell()

## A room was added or renamed: rebuild the chips and re-lay the shell, because
## the bar's own width decides how many columns it gets.
func _nieuwe_kamers() -> void:
	kamerbalk.vul()
	_pas_shell()

func _ververs_chroom() -> void:
	chroom.ververs()
	kamerbalk.ververs()

func _op_thema() -> void:
	# The breakpoint moved: the chrome is cheap to rebuild and there is exactly
	# one place that knows the new sizes.
	_bouw_chroom()
	_bouw_spelbalk()
	_pas_shell()

func _geluid() -> void:
	Snd.ontgrendel()
	Snd.schakel()          # persists `geluid` in the save itself
	_ververs_chroom()
	_meld_stand("geluid")

func _kassa() -> void:
	var regels: Array[Control] = []
	for zin in [UiTekst.kassa_munten(int(State.s["munten"])),
			UiTekst.kassa_sterren(int(State.s["sterren"])),
			UiTekst.kassa_snoep(int(State.s["snoeppot"])),
			UiTekst.KASSA_UITLEG_1, UiTekst.KASSA_UITLEG_2]:
		var l := Label.new()
		l.text = zin
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		regels.append(l)
	Ui.blad_open({"titel": UiTekst.KASSA_TITEL, "inhoud": regels,
		"knoppen": [{"id": "sluit", "tekst": UiTekst.SLUITEN}]})

func _brievenmuur() -> void:
	var regels: Array[Control] = []
	for brief in State.s["brieven"]:
		var l := Label.new()
		l.text = "%s\n%s" % [str(brief.get("titel", "")), str(brief.get("tekst", ""))]
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		regels.append(l)
	# on an upright phone the explanation is for a wall without letters: under them
	# it pushed "Sluiten" off the sheet
	for zin in ([] if _staand and not regels.is_empty() else [UiTekst.BRIEVEN_UITLEG_1, UiTekst.BRIEVEN_UITLEG_2]):
		var l := Label.new()
		l.text = zin
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.add_theme_color_override("font_color", UiThema.INKT2)
		regels.append(l)
	Ui.blad_open({"titel": UiTekst.BRIEVEN_TITEL, "inhoud": regels,
		"knoppen": [{"id": "sluit", "tekst": UiTekst.SLUITEN}]})

## The sticker album behind the ⭐ badge (2026-12-17, `ui/plakboekblad.gd`).
func _plakboek() -> void:
	UiPlakboekBlad.open()

## The map (owner, 2026-09-24: the hotel is a tower): a floor is a row, and a
## tap on a room rides there (`World.naar` slides the new floor in from above
## or below).
func _plattegrond() -> void:
	_toren(UiTekst.KAART_TITEL, UiTekst.KAART_HINT)

## The lift's panel (owner, 2026-11-19: "Ik wil de trap weghalen en weer
## vervangen voor een selectie menu"; from 2026-10-01 the stairs went one floor
## a tap): the same tower as the map, under the lift's own title — a floor is a
## row, and a tap on a room rides there.  One `[probe]` line, so
## `tools/speel.js` can follow it.
func _lift(kamer: String) -> void:
	print("[probe] lift open kamer=", kamer)
	_toren(UiTekst.LIFT_BLAD, UiTekst.LIFT_HINT)

func _toren(titel: String, hint: String) -> void:
	var kaart := UiPlattegrond.new()
	kaart.bouw(Ui.maten)
	kaart.kamer_gekozen.connect(func(id: String) -> void:
		# a room on the map is a free tap; refused, the map closes on the ➕
		if not Reken.laat_door("spel", "toren:" + id, kaart.knop_van(id)):
			return
		Ui.blad_dicht()
		Hotel.naar_kamer(id))
	# the adventure (`hotel/avontuur.gd`): the tower is its map, and its hint
	# names the next goal — "🔒 Nog 3 ⭐ voor het zwembad"
	var doel := Avontuur.volgende(State.s)
	if not doel.is_empty():
		hint = UiTekst.avontuur_slot(Avontuur.nog(State.s, doel), Avontuur.met_lidwoord(doel))
	# a low screen — a short upright phone, a phone on its side — needs the
	# hint's line for the tower itself; the room that opens next says it too
	if Ui.scherm_maat().y < 700.0:
		hint = ""
	Ui.blad_open({"titel": titel, "hint": hint,
		"inhoud": [kaart], "knoppen": [{"id": "sluit", "tekst": UiTekst.SLUITEN}]})
	if OS.has_feature("web"):
		_meld_toren(kaart, 0.3)
		kaart.gerold.connect(func() -> void: _meld_toren(kaart, 0.0))

## The rooms of the tower as `[probe] bladknop kamer_<id>=`, once the sheet is
## laid out and has popped in (0.2 s, `UiBlad`) and again every time a finger
## rolled it, so `tools/speel.js` can tap one (`kamer_winkels`) like any button;
## `toren venster=` says which part of the glass the tower rolls in: a room
## outside it has to be rolled into view first.
func _meld_toren(kaart: UiPlattegrond, na: float) -> void:
	await _na_plaatsing()
	if na > 0.0:
		await get_tree().create_timer(na).timeout
	if not is_instance_valid(kaart) or not kaart.is_inside_tree():
		return
	print("[probe] toren venster=", kaart.get_global_rect(), " hoog=", kaart.vel().size.y)
	var dicht: Array[String] = []
	for id in Rooms.lijst():
		var knop := kaart.knop_van(id)
		if knop != null:
			print("[probe] bladknop kamer_", id, "=", knop.get_global_rect())
		if kaart.op_slot(id):
			dicht.append("%s:%d" % [id, Avontuur.nog(State.s, id)])
	# the adventure: which rooms the map shows shut, and the stars still to earn
	print("[probe] toren slot=", ",".join(dicht) if not dicht.is_empty() else "geen",
		" ster=", Avontuur.sterren(State.s), " volgende=", Avontuur.volgende(State.s))

# --------------------------------------------------------------- de maten

## One unit = one CSS pixel, at any device pixel ratio (architecture.md §4.1).
var _zoom_nee := Vector2(-1, -1)   ## a window size at which the tablet zoom was taken back
func _op_venster() -> void:
	var win := get_window()
	var dpr := maxf(1.0, DisplayServer.screen_get_scale())
	# ... except on an upright tablet, where a unit is `UiThema.zoom` CSS pixels:
	# it is laid out as a large upright phone (`UiThema.zoom_voor`).
	var echt := Vector2(win.size) / dpr
	var zoom := 1.0 if echt == _zoom_nee else UiThema.zoom_voor(echt)
	if not is_equal_approx(zoom, UiThema.zoom):
		UiThema.zoom = zoom
		print("[probe] zoom=", "%.4f" % zoom)
	var css := Vector2i(
		maxi(320, JsGetal.rond(win.size.x / dpr / zoom)),
		maxi(240, JsGetal.rond(win.size.y / dpr / zoom)))
	if win.content_scale_size != css:
		win.content_scale_size = css
	call_deferred("_pas_shell")

func _op_kader() -> void:
	if kader == null:
		return
	# Never more than the screen shows.  While a turned phone is laid out again, a
	# game's long name wraps into a column that makes the frame twice as high for
	# one pass; that height chose the big theme, which built the shell anew, which
	# chose the small one — without end, on phones of 850 units and longer
	# (Hekjes, Taart and four more, found 2026-12-22, older than that).
	var zicht := scherm.get_viewport_rect().size
	World.meet(Rect2(Vector2.ZERO, Vector2(minf(kader.size.x, zicht.x), minf(kader.size.y, zicht.y))))

## The whole breakpoint ladder, in units, on the shell.  Idempotent: it only
## writes a value that actually changed, so it cannot feed itself (which is
## exactly the loop `world.js` needed a 180 ms lock and a signature for).
func _pas_shell() -> void:
	if _bezig or scherm == null:
		return
	_bezig = true
	# The shell measures ITSELF, not the window: `Scherm` is anchored to the
	# whole viewport, so its rectangle is the CSS size in units — and a headless
	# test can drop the shell into a SubViewport of any size and get the real
	# layout out of it.
	var breed := scherm.size.x
	var hoog := scherm.size.y
	if breed < 1.0 or hoog < 1.0:
		var win := get_window()
		breed = float(win.content_scale_size.x)
		hoog = float(win.content_scale_size.y)
	# --- W2 web: a layout made for a wider screen (a phone turned back to
	# portrait, a browser window made narrower) holds `Scherm` wider than the
	# viewport by its own minimum size, and the shell then kept laying out for
	# the old width.  Never measure more than the viewport shows. ---
	var zicht := scherm.get_viewport_rect().size
	if zicht.x >= 1.0 and zicht.y >= 1.0:
		breed = minf(breed, zicht.x)
		hoog = minf(hoog, zicht.y)
	# --- einde W2 web ---
	var landschap := breed > hoog
	var compact := landschap and hoog < LAAG_LANDSCHAP
	# A phone in portrait: the chrome and the room bar together took 304 of 740
	# units and left the world 54 % (architecture.md §4.5, I1 finding 4).
	var telefoon := not landschap and breed < TELEFOON
	_compact = compact
	_telefoon = telefoon
	# The tap rule is measured on the screen, not on the world frame (§16.5).
	Ui.zet_scherm(Vector2(breed, hoog))

	# Safe areas (world.md §6.5): the minimum is 6/12/10/12, 4/8/4/8 compact.
	var min_l := 8 if compact else 12
	var min_t := 4 if compact else 6
	var min_b := 4 if compact else 10
	var veilig := _veilige_randen()
	var links := maxi(min_l, int(veilig.position.x))
	var rechts := maxi(min_l, int(veilig.size.x))
	var boven := maxi(min_t, int(veilig.position.y))
	var onder := maxi(min_b, int(veilig.size.y))
	var was_staand := _staand
	# A window of 486 to 519 units (a tablet in split screen) is a phone too: its
	# frame gets the widest width that is upright, with air on both sides, so that
	# the shell and `Ui.staand()` can never disagree.
	var vol := breed - veilig.position.x - veilig.size.x
	var lucht := maxf(0.0, vol - (UiThema.STAAND_BREED - 1.0))
	_staand = telefoon and UiThema.is_staand(Vector2(vol - lucht,
		hoog - boven - maxi(6, int(veilig.size.y)) - UiThema.HOT - UiTabbalk.HOOG - 8.0))
	if _staand:
		links = int(veilig.position.x) + ceili(lucht * 0.5)
		rechts = int(veilig.size.x) + ceili(lucht * 0.5)
		onder = maxi(6, int(veilig.size.y))
	# A zoomed tablet whose frame came out too low for the upright layout (a tall
	# safe area) would be the old phone shell blown up: take the zoom back for
	# this window size and lay it out as the tablet it is.
	if UiThema.zoom > 1.0 and not _staand \
			and absf(breed - float(get_window().content_scale_size.x)) < 2.0 \
			and absf(hoog - float(get_window().content_scale_size.y)) < 2.0:
		var win := get_window()
		_zoom_nee = Vector2(win.size) / maxf(1.0, DisplayServer.screen_get_scale())
		_bezig = false
		_op_venster()
		return
	_zet_kadervorm(_staand)
	# On a wide tablet the reading width is capped and centred, so the child
	# does not have to sweep an arm across 1280 units.
	if landschap and breed >= BREED_ZIJ and breed - links - rechts > APP_MAX:
		var extra := int((breed - links - rechts - APP_MAX) * 0.5)
		links += extra
		rechts += extra
	_marge(links, boven, rechts, onder)

	# The chrome gives way, never the world (architecture.md §4.5).  Four rungs,
	# each of which costs the child less than a smaller room does: the footer is
	# decoration, the logo is decoration, and the room bar beside the frame keeps
	# every chip reachable while costing width instead of height.
	var rail_aan := compact
	voet.visible = breed >= VOET_UIT and not compact
	chroom.zet_vorm(compact, telefoon, _staand)
	_zet_balk(rail_aan, breed - links - rechts,
		hoog - boven - onder - chroom.get_combined_minimum_size().y - 8.0, telefoon)
	if _kader_hoog(hoog, boven, onder, rail_aan) < KADER_MIN and voet.visible:
		voet.visible = false
	if _kader_hoog(hoog, boven, onder, rail_aan) < KADER_MIN and not compact:
		chroom.zet_vorm(true, telefoon, _staand)
	if _kader_hoog(hoog, boven, onder, rail_aan) < KADER_MIN and not rail_aan:
		rail_aan = true
		_zet_balk(true, breed - links - rechts,
			hoog - boven - onder - chroom.get_combined_minimum_size().y - 8.0, telefoon)
	_bezig = false
	_op_kader()
	if _staand != was_staand:
		_na_draaien.call_deferred()

## The phone was turned between its upright layout and the other: a game's board,
## its things on the floor and the place of its animal were chosen for the old one
## and most games choose them once, at the start.  So the running game opens again
## on its own saved turn — the same question with the same answers, exactly as
## after a reload — and the desk draws its card or its bill again.
var _draait := false
func _na_draaien() -> void:
	if _draait or not State.gestart() or not is_inside_tree():
		return
	_draait = true
	# a turn that is over is not opened again: turning the phone on the closing card
	# started a fresh one by itself (play round, 2026-12-31)
	if Games.beurt_af():
		Games.stop()
	if Games.actief() != "":
		Games.herstart()
	else:
		if Econ.rekening_bezig():
			Econ.herstel_rekening()
		elif State.s.get("checkin") != null:
			Hotel.paint_checkin()
		elif Hotel.avond_klaar():
			Hotel.toon_avond()
		Hotel.render()
	_draait = false

## What the world frame is left with, given the chrome as it stands now.
func _kader_hoog(hoog: float, boven: int, onder: int, rail_aan: bool) -> float:
	var vrij := hoog - boven - onder - chroom.get_combined_minimum_size().y
	if not rail_aan:
		vrij -= (spelbalk if spel_balk_aan() else (tabbalk if _staand else kamerbalk)) \
			.get_combined_minimum_size().y
	if voet.visible:
		vrij -= voet.get_combined_minimum_size().y
	return vrij - 8.0        # the column separations between the three rows

## The room bar sits under the frame, as a three-column rail beside it, or — on
## a phone in portrait — as one scrolling row under it (architecture.md §4.5).
func _zet_balk(rail_aan: bool, breed: float, hoogte: float = 0.0, strook: bool = false) -> void:
	var doel: Node = rail if rail_aan else kolom
	if kamerbalk.get_parent() != doel:
		kamerbalk.reparent(doel, false)
		if not rail_aan:
			kolom.move_child(kamerbalk, voet.get_index())
	rail.visible = rail_aan
	kamerbalk.pas_aan(kamerbalk.rail_breedte(breed) if rail_aan else breed, rail_aan, hoogte,
		strook and not rail_aan)
	# The game bar goes wherever the room bar goes and takes its exact
	# footprint, so the frame keeps its size when a game starts or ends.
	if spelbalk != null:
		var spel := spel_balk_aan()
		if spelbalk.get_parent() != doel:
			spelbalk.reparent(doel, false)
		if not rail_aan:
			kolom.move_child(spelbalk, voet.get_index())
		if spel and (spelbalk.get_child_count() == 0 or (spelbalk.get_child(0) is VBoxContainer) != rail_aan):
			_bouw_spelbalk()
		var voetafdruk := (tabbalk if _staand else kamerbalk).get_combined_minimum_size()
		spelbalk.neem_maat(Vector2(voetafdruk.x, 0.0) if rail_aan else Vector2(0.0, voetafdruk.y),
			voetafdruk.x if rail_aan else breed)
		spelbalk.visible = spel
		kamerbalk.visible = not spel and not _staand
		tabbalk.visible = not spel and _staand

## The frame of an upright phone has no border and no round corners: it runs
## from edge to edge, and its lower half is the panel.
func _zet_kadervorm(aan: bool) -> void:
	if aan and _kader_kaal == null:
		_kader_kaal = StyleBoxFlat.new()
		_kader_kaal.bg_color = UiThema.PAPIER
		_kader_kaal.set_content_margin_all(0.0)
	var wil: StyleBox = _kader_kaal if aan else _kader_vorm
	if wil != null and kaderdoos.get_theme_stylebox("panel") != wil:
		kaderdoos.add_theme_stylebox_override("panel", wil)

func _marge(l: int, t: int, r: int, b: int) -> void:
	for paar in [["margin_left", l], ["margin_top", t], ["margin_right", r], ["margin_bottom", b]]:
		if scherm.get_theme_constant(paar[0]) != paar[1]:
			scherm.add_theme_constant_override(paar[0], paar[1])

## The four insets a notch or a home bar takes, in units.  `Rect2` carries them
## as position = (left, top) and size = (right, bottom); on the web export the
## `viewport-fit=cover` meta of §7.2 is what makes them non-zero.
func _veilige_randen() -> Rect2:
	# --- W2 web: in the browser the insets are CSS env(safe-area-inset-*) ---
	if web != null and web.actief:
		var r := web.randen()      # CSS px; a unit is `UiThema.zoom` of them
		return Rect2(r.position / UiThema.zoom, r.size / UiThema.zoom)
	# --- einde W2 web ---
	var scherm_rect := DisplayServer.screen_get_usable_rect()
	var veilig := DisplayServer.get_display_safe_area()
	if veilig.size.x <= 0 or veilig.size.y <= 0:
		return Rect2()
	var f := 1.0 / (maxf(1.0, DisplayServer.screen_get_scale()) * UiThema.zoom)
	return Rect2(
		maxf(0.0, (veilig.position.x - scherm_rect.position.x) * f),
		maxf(0.0, (veilig.position.y - scherm_rect.position.y) * f),
		maxf(0.0, (scherm_rect.end.x - veilig.end.x) * f),
		maxf(0.0, (scherm_rect.end.y - veilig.end.y) * f))

# ------------------------------------------------------------------ invoer

## No sound before the first real input — that satisfies the browser autoplay
## policy without the one-sample-buffer trick (architecture.md §8).
func _input(event: InputEvent) -> void:
	var raak := event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed
	raak = raak or (event is InputEventMouseButton and (event as InputEventMouseButton).pressed)
	# every press keeps the rekenwacht's clock running: it only counts play time
	# while somebody plays (`Reken.ACTIEF_S`)
	if raak:
		Reken.wakker()
	if _geluid_klaar:
		return
	if raak:
		_geluid_klaar = true
		Snd.ontgrendel()
		# what the child chose is in the save, not in this event
		_volg_geluid()

## The mixer follows the save, never the other way round.  `Snd.schakel()` is
## the child's toggle and writes the save; this only reads it, so it is safe to
## call after every swap of `State.s` (V1 finding 2).
func _volg_geluid() -> void:
	Snd.stem_af(bool(State.s.get("geluid", true)))

# ------------------------------------------------------------------- probe

## What the child would see of the save right now, and whether the start screen
## is really on the glass.  `bewaard` is the one that mattered: while the sheet
## rendered as a 560 x 24 strip nobody could answer it, so `start_gekozen()`
## never ran and every `bewaar()` was a no-op (W3-F1 finding 3).
func _meld_stand(waarom: String) -> void:
	print("[probe] stand=", waarom, " dag=", int(State.s["dag"]),
		" sterren=", int(State.s["sterren"]), " munten=", int(State.s["munten"]),
		" geluid=", bool(State.s["geluid"]), " bewaard=", State.gestart())
	var blad := bladlaag.get_node_or_null("Blad")
	if blad == null:
		print("[probe] blad=geen")
		return
	var paneel: Control = blad.get_node_or_null("Midden/Blad")
	print("[probe] blad=", paneel.get_global_rect() if paneel != null else Rect2())
	# the hotels on the start sheet (ui/hotelkeuze.gd).  The tile of the hotel
	# played last is ALSO reported as `Kverder`, first: it is what "Verder
	# spelen ▸" was, and `tools/kiek.js`, `speel.js` and `probe.js` tap that
	var tegels := blad.get_node_or_null("Midden/Blad/Rol/Kolom/Hotels") as UiHotelkeuze
	if tegels != null:
		var mijn := tegels.tegel(State.hotel)
		if mijn != null and not mijn.disabled and mijn.mouse_filter != Control.MOUSE_FILTER_IGNORE \
				and not State.samenvatting(State.hotel)["leeg"]:
			print("[probe] bladknop Kverder=", mijn.get_global_rect())
		for k in tegels.get_children():
			if k is Button and (k as Button).visible:
				print("[probe] bladknop ", k.name, "=", (k as Control).get_global_rect())
	# the animals and the name on "van wie is dit hotel?" (ui/profielkeuze.gd)
	var profiel := blad.get_node_or_null("Midden/Blad/Rol/Kolom/Profiel")
	if profiel != null:
		for k in profiel.get_children():
			if k is Button and (k as Button).visible:
				print("[probe] bladknop ", k.name, "=", (k as Control).get_global_rect())
	var rij: Control = blad.get_node_or_null("Midden/Blad/Rol/Kolom/Knoppen")
	if rij != null:
		for k in rij.get_children():
			print("[probe] bladknop ", k.name, "=", (k as Control).get_global_rect())

## A sum card opened.  The rectangle is only real after the next placement
## pass, so the line waits one frame — the browser probe reads it as the proof
## that a tap produced a card and not only a press (I1 finding 1).
func _meld_kaart(id: String) -> void:
	await _na_plaatsing()
	var s := Hits.spot(id)
	if s == null or not is_instance_valid(s.knoop):
		return
	var kn := (s.knoop as Control)
	print("[probe] kaart ", id, "=", kn.get_global_rect(),
		" balk=", Ui.balk_rect(), " baas=", Ui.balk_kaart(),
		" op=", str(Hits.debug().get(id, {}).get("op", "?")))
	# ... and its answer strip, bare as `<id>_keuzes=`, the way `tools/speel.js`
	# looks for a strip (`ci_som_keuzes#2/4`): the check-in's strip was never
	# reported, so a played run could not answer the desk's questions
	_meld_strook_nu(id)

## An answer strip was laid out again (another rung of the panel).
func _meld_strook(id: String) -> void:
	await _na_plaatsing()
	_meld_strook_nu(id)

## A strip that is a board changed (built, wiped after a miss, answered): one
## line for however often it said so within one placement.
var _bord_wacht := {}

func _meld_bord(id: String) -> void:
	if _bord_wacht.has(id):
		return
	_bord_wacht[id] = true
	await _na_plaatsing()
	_bord_wacht.erase(id)
	_meld_strook_nu(id)

func _meld_strook_nu(id: String) -> void:
	var st := Hits.spot(id + "_keuzes")
	if st != null and is_instance_valid(st.knoop) and (st.knoop as Control).visible:
		# in the side column of a phone on its side the strip is two rows of
		# two: `kolommen=2` tells the play tool where the k-th button is
		var rooster := (st.knoop as Control).get_node_or_null("Rij") as GridContainer
		print("[probe] ", id, "_keuzes=", (st.knoop as Control).get_global_rect(),
			"" if rooster == null else " kolommen=%d" % rooster.columns)
		# a strip that is a board (2026-12-28): where its boxes or its microphone
		# are, for `schrijf <getal>` and `zeg <getal>`
		var bord: Control = (st.knoop as UiKeuzes).vlak() if st.knoop is UiKeuzes else null
		if bord != null and bord.has_method("probe_regel"):
			print(bord.call("probe_regel"))
		# ... and what a tool that plays the turn by itself needs (`auto`)
		if st.knoop is UiKeuzes:
			print((st.knoop as UiKeuzes).spiek_regel(id))

## One machine-readable line per fact, for the browser probe and the tests.
func _meld_later() -> void:
	await get_tree().create_timer(1.0).timeout
	if _gemeld or not is_inside_tree():
		return
	_gemeld = true
	var win := get_window()
	var sch := World.schaal()
	print("[probe] versie=", Engine.get_version_info()["string"])
	print("[probe] venster=", win.size, " css=", win.content_scale_size,
		" dpr=", DisplayServer.screen_get_scale())
	print("[probe] kader=", kader.size, " viewport=", wereld_vp.size,
		" g=", sch["g"], " dicht=", "%.3f" % sch["dicht"], " k=", "%.3f" % sch["k"])
	# Which font the CHROME really reads — not which font `Ui` thinks it built.
	var chroom_font := chroom.dag_badge.get_theme_font("font")
	print("[probe] font=", chroom_font.resource_path if chroom_font != null else "geen",
		" emoji=", chroom_font != null and chroom_font.has_char(0x1F4C5))
	print("[probe] shell=", "compact" if _compact else ("telefoon" if _telefoon else "gewoon"),
		" basis=", Ui.basis_maat(), " tap=", Ui.tap_maat(), " voet=", voet.visible)
	print("[probe] staand=", _staand, " kamer=", Ui.kamer_deel().size, " paneel=", Ui.paneel_rect().size)
	print("[probe] balk=", kamerbalk.size, " kolommen=", kamerbalk.kolommen(),
		" chroom=", chroom.size, " midden=", middenrij.size)
	print("[probe] kamers=", Rooms.lijst().size(), " kamer=", World.kamer_nu())
	print("[probe] spellen=", Games.lijst())
	print("[probe] platen=", Art.gebakken())
	var dbg := Hits.debug()
	var krap := 0
	var dek := 0.0
	var met_vlak := 0
	for id in dbg.keys():
		if bool(dbg[id]["krap"]):
			krap += 1
		dek = maxf(dek, float(dbg[id]["dekking"]))
		var v: Rect2 = dbg[id]["vlak"]
		if v.size.x > 0.0 and v.size.y > 0.0:
			met_vlak += 1
	# `vlakken` says how many of those buttons actually KNOW their object, so a
	# `dekking_max` of 0.00 is evidence and not an empty set (W3-F1 finding 5).
	print("[probe] hits=", dbg.size(), " krap=", krap, " vlakken=", met_vlak,
		" dekking_max=", "%.2f" % dek)
	_meld_stand("boot")
	print("[probe] tik=", _tikken)
	for k in [chroom.munt_badge, chroom.brief_badge, chroom.geluid_knop,
			chroom.prikbord_knop, chroom.avond_knop, chroom.hotels_knop, chroom.ster_badge]:
		print("[probe] chroomknop ", k.name, "=", k.get_global_rect())
	await _meld_knoppen()
	# a fresh game is under the intro: say so, and where its buttons are
	if intro_loopt():
		print("[probe] intro=stap %d/%d" % [intro.stap() + 1, intro.aantal()])
		print("[probe] introkaart=", intro.kaart_rect())
	else:
		print("[probe] intro=geen")
	print("[probe] klaar")

## Wait until the hotspots that were just created have really been placed.
## `World._process` runs `Hits.plaats()` once per frame, and a tap is handled
## AFTER that pass in the same frame on the web export — so one frame of waiting
## reports the previous layout and the freshly built buttons are missing.
func _na_plaatsing() -> void:
	await get_tree().process_frame
	await get_tree().process_frame

## Where every hotspot really is, right now.  Printed at boot AND again after
## the start screen was answered: "Verder spelen" restores a saved day, the
## hotel lays its buttons out for THAT day, and a probe that kept tapping the
## boot rectangles would tap empty glass (I1 finding 1).
## In another room the buttons stand elsewhere: once the camera has slid in
## (`World.LIFT_S`, the longer of the two rides), a probe hears where — so
## `tools/speel.js` can take the lift twice in one run.
func _meld_na_de_rit() -> void:
	await get_tree().create_timer(World.LIFT_S + 0.25).timeout
	if is_inside_tree():
		_meld_knoppen()

func _meld_knoppen() -> void:
	await _na_plaatsing()
	# the room these buttons are in: `tools/speel.js` resolves `lift` with it
	print("[probe] kamer_nu=", World.kamer_nu())
	for id in Hits.debug().keys():
		var s := Hits.spot(id)
		if s != null and is_instance_valid(s.knoop) and s.knoop.visible:
			print("[probe] knop ", id, "=", s.knoop.get_global_rect())
	# the game bar, when a game runs: one fixed place for `⬅ Terug`
	if spel_balk_aan() and spelbalk.visible and spelbalk.terug_knop != null:
		print("[probe] spelbalk=", spelbalk.get_global_rect(), " terug=", spelbalk.terug_knop.get_global_rect())
		if spelbalk.speler_knop != null and spelbalk.speler_knop.visible:
			print("[probe] spelbalk speler=", Games.speler(), " knop=",
				spelbalk.speler_knop.get_global_rect())
	# the room bar, so a probe can tap a room or the map ("kaart") by name —
	# not while a sum has made the chips step aside: they cannot be tapped then
	if _staand and tabbalk.is_visible_in_tree() and not Ui.som_in_beeld():
		print("[probe] chip kaart=", tabbalk.kaart_knop.get_global_rect())
	elif kamerbalk != null and not kamerbalk.verstopt():
		if kamerbalk.is_visible_in_tree():
			print("[probe] kamerbalk vak=", kamerbalk.get_global_rect())
		for id in kamerbalk.chips():
			var b: Control = kamerbalk.chips()[id]
			if is_instance_valid(b) and b.visible:
				print("[probe] chip ", id if id != "" else "kaart", "=", b.get_global_rect())

## A shell that leaves the tree stops answering the theme signal: tests build
## several shells in one process and a freed one must not answer (I2).
func _exit_tree() -> void:
	if Ui.thema_veranderd.is_connected(_op_thema):
		Ui.thema_veranderd.disconnect(_op_thema)

## Probe hook (architecture.md §14.4, I2): `index.html?opslag=<base64 JSON>`
## writes that save to `user://` BEFORE it is read, so a browser proof can start
## on any day and band without playing the days first.  Without the flag nothing
## is written; a corrupt payload is caught by `State.lees()` like any other file.
## `opslag=` is hotel 1, and hotel 1 becomes the one in use: the seeded day is
## what `Kverder` (its tile on the start sheet) continues.  `hotel2=` and
## `hotel3=` seed the other two hotels the same way (`tools/kiek.js --hotels`).
## `?tablet=0`: an upright tablet keeps the tablet layout of before;
## `?staand=0`: no upright layout at all.  Only to compare; nothing is written.
func _vorm_uit_url() -> void:
	if not OS.has_feature("web"):
		return
	var zoek = JavaScriptBridge.eval("location.search", true)
	if zoek == null:
		return
	if str(zoek).contains("tablet=0"):
		UiThema.tablet_staand_aan = false
	if str(zoek).contains("staand=0"):
		UiThema.staand_aan = false

func _opslag_uit_url() -> void:
	if not OS.has_feature("web"):
		return
	var zoek = JavaScriptBridge.eval("location.search", true)
	if zoek == null:
		return
	var s := str(zoek)
	# `?avontuur=vrij`: every room open for this visit, whatever the save says
	# (`Avontuur.aan`, `tools/probe.js` on its fresh hotel).  Nothing is written.
	if s.contains("avontuur=vrij"):
		Avontuur.aan = false
		print("[probe] avontuur=vrij")
	for n in range(1, State.HOTELS + 1):
		var sleutel := "opslag=" if n == 1 else "hotel%d=" % n
		var i := s.find(sleutel)
		if i < 0:
			continue
		# base64url (no + or /, so no percent-decoding trouble); plain base64 works too
		var b64 := s.substr(i + sleutel.length()).split("&")[0].replace("-", "+").replace("_", "/")
		var json := Marshalls.base64_to_utf8(b64)
		if json.is_empty():
			print("[probe] %s_uit_url=onleesbaar" % sleutel.trim_suffix("="))
			continue
		var f := FileAccess.open(State.pad_van(n), FileAccess.WRITE)
		if f != null:
			f.store_string(json)
			f.close()
			if n == 1:
				State.kies_hotel(1)
			print("[probe] %s_uit_url=%d" % [sleutel.trim_suffix("="), json.length()])
