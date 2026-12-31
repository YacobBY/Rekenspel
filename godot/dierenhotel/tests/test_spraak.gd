extends Proef
## `ui/spraak.gd` (`Ui.spraak`): het oor.  In een test is er geen browser, dus
## geen herkenner; `doe_alsof_oor()` doet alsof, en `proef_hoor` / `proef_stil` /
## `proef_fout` / `proef_stand` zijn wat hij hoort en meldt.

var _kreeg: Array = []

func _op(uit: Dictionary) -> void:
	_kreeg.append(uit)

func test_zonder_browser_is_er_geen_oor() -> void:
	waar(not Ui.spraak.kan(), "de runner neemt het oor weg voor elke test")
	waar(not Ui.spraak.bezig(), "en er luistert niemand")
	gelijk(Ui.spraak.gevraagd(), 0, "er is nog niets gevraagd")

## Without an ear a request is answered at once: an error, never silence.
func test_luisteren_zonder_oor_is_meteen_een_fout() -> void:
	var gehoord := Ui.spraak.luister_naar(func() -> void:
		waar(not Ui.spraak.luister(_op), "luister() zegt nee"))
	gelijk(gehoord.size(), 1, "één uitkomst")
	gelijk(str(gehoord[0]), str({"soort": "fout", "code": "geen-api"}), "geen herkenner")
	gelijk(_kreeg.size(), 1, "ook bij wie het vroeg")
	waar(not Ui.spraak.bezig(), "en er luistert niemand")

func test_het_oor_hoort_een_zin() -> void:
	doe_alsof_oor()
	waar(Ui.spraak.kan(), "nu is er een oor")
	waar(not Ui.spraak.proef_hoor(["27"]), "niemand luistert: er wordt niets gehoord")
	waar(Ui.spraak.luister(_op), "luister() zegt ja")
	waar(Ui.spraak.bezig(), "het luistert")
	gelijk(_kreeg.size(), 0, "nog niets")
	var gehoord := Ui.spraak.luister_naar(func() -> void:
		waar(Ui.spraak.proef_hoor(["zevenentwintig", "27"]), "het hoort iets"))
	waar(not Ui.spraak.bezig(), "één zin, dan stopt het")
	gelijk(_kreeg.size(), 1, "één uitkomst bij wie het vroeg")
	gelijk(gehoord.size(), 1, "en één op het signaal")
	var uit: Dictionary = _kreeg[0]
	gelijk(str(uit["soort"]), "tekst", "een zin")
	var alt: Array = uit["alternatieven"]
	gelijk(alt.size(), 2, "twee alternatieven")
	gelijk(str(alt[0]["tekst"]), "zevenentwintig", "het eerste")
	gelijk(float(alt[0]["zeker"]), 1.0, "het nagemaakte oor staat voor zijn woord in")
	waar(bool(uit.get("stellig", false)), "en zegt dat erbij (`stellig`)")
	gelijk(float(alt[1]["zeker"]), 0.0, "de eerste indruk heeft geen zekerheid")
	waar(not bool(uit["onbekend"]), "er klonk niets anders bij")
	gelijk(Ui.spraak.gevraagd(), 1, "één keer gevraagd")
	gelijk(Ui.spraak.gehoord_lijst().size(), 1, "en het staat in het logboek")
	waar(not Ui.spraak.proef_hoor(["28"]), "daarna luistert niemand meer")

func test_stilte_en_fouten() -> void:
	doe_alsof_oor()
	Ui.spraak.luister(_op)
	Ui.spraak.proef_stil()
	gelijk(str(_kreeg[0]), str({"soort": "stil"}), "niemand zei iets")
	Ui.spraak.luister(_op)
	Ui.spraak.proef_fout("bezet")
	gelijk(str(_kreeg[1]), str({"soort": "fout", "code": "bezet"}), "de microfoon was bezet")
	waar(Ui.spraak.kan(), "dat kan weer goed komen: het oor blijft")
	gelijk(Ui.spraak.kapot(), "", "niets blijvends")
	waar(not Ui.spraak.rust(), "en het rust niet")

## As the real ear reports: a confidence, its first impression, "something else too".
func test_zoals_het_echte_oor_het_meldt() -> void:
	doe_alsof_oor()
	Ui.spraak.luister(_op)
	Ui.spraak.proef_hoor(["dertien iets", "dertig"], 0.97, true)
	var uit: Dictionary = _kreeg[0]
	gelijk(float(uit["alternatieven"][0]["zeker"]), 0.97, "de zekerheid van het slot")
	gelijk(float(uit["alternatieven"][1]["zeker"]), 0.0, "de eerste indruk zonder")
	waar(bool(uit["onbekend"]), "er klonk iets anders bij")
	waar(not uit.has("stellig"), "en het oor staat er NIET voor in")

## The model cannot come in (no internet at the first use) or the recogniser
## broke: the ear rests a while, cards get the slate, then it may try again.
func test_een_oor_dat_niet_binnenkomt_rust_even() -> void:
	doe_alsof_oor()
	var nu := [100.0]
	Ui.spraak.klok = func() -> float: return nu[0]
	var keer := [0]
	var tel := func() -> void: keer[0] += 1
	Ui.spraak.veranderd.connect(tel)
	Ui.spraak.luister(_op)
	Ui.spraak.proef_fout("laden")
	gelijk(str(_kreeg[0]), str({"soort": "fout", "code": "laden"}), "het model komt niet binnen")
	waar(not Ui.spraak.kan(), "het oor rust")
	waar(Ui.spraak.rust(), "zo heet dat")
	gelijk(Ui.spraak.kapot(), "", "maar het is niet voorgoed")
	gelijk(keer[0], 1, "`veranderd` zegt het")
	waar(not Ui.spraak.luister(_op), "luisteren gaat even niet")
	gelijk(str(_kreeg[1]), str({"soort": "fout", "code": "laden"}), "met dezelfde reden")
	nu[0] += UiSpraak.RUST_S - 1.0
	waar(not Ui.spraak.kan(), "tot de rust om is (ook al vroeg er iemand tussendoor)")
	nu[0] += 2.0
	waar(Ui.spraak.kan(), "daarna mag het weer")
	waar(Ui.spraak.luister(_op), "en luistert het weer")
	Ui.spraak.proef_hoor(["twaalf"])
	Ui.spraak.veranderd.disconnect(tel)
	for code in UiSpraak.RUST:
		doe_alsof_oor()
		Ui.spraak.luister()
		Ui.spraak.proef_fout(code)
		waar(Ui.spraak.rust(), "%s: rust" % code)

## How far the ear is: the model coming in, the browser asking, listening.
func test_de_standen() -> void:
	doe_alsof_oor()
	var standen: Array = []
	var hoor := func(d: Dictionary) -> void: standen.append(str(d["fase"]))
	Ui.spraak.stand.connect(hoor)
	gelijk(Ui.spraak.laad_deel(), -1.0, "om het model is nog niet gevraagd")
	waar(not Ui.spraak.geladen(), "het is er dus niet")
	Ui.spraak.bereid()
	gelijk(Ui.spraak.bereid_gevraagd(), 1, "bereid() vraagt erom")
	waar(Ui.spraak.geladen(), "het nagemaakte oor is er meteen")
	Ui.spraak.bereid()
	gelijk(Ui.spraak.bereid_gevraagd(), 1, "is het er al, dan vraagt het niet nog eens")
	gelijk(Ui.spraak.fase(), "", "er loopt niets")
	Ui.spraak.luister(_op)
	gelijk(Ui.spraak.fase(), "luistert", "het nagemaakte oor luistert meteen")
	Ui.spraak.proef_stand("stem")
	gelijk(Ui.spraak.fase(), "stem", "iemand praat")
	Ui.spraak.proef_stil()
	gelijk(Ui.spraak.fase(), "", "na de uitslag loopt er niets meer")
	Ui.spraak.proef_stand("laden", 0.4)
	gelijk(Ui.spraak.laad_deel(), 0.4, "het model is op 40 %")
	Ui.spraak.stand.disconnect(hoor)
	gelijk(str(standen), str(["klaar", "luistert", "stem", "laden"]), "elke stand kwam op het signaal")
	# without an ear nothing is fetched
	Ui.spraak_voor_test()
	Ui.spraak.bereid()
	gelijk(Ui.spraak.bereid_gevraagd(), 0, "zonder oor valt er niets op te halen")

## THE RECOGNISER MAY NEVER BE TOLD THE ANSWER.  The only calls from the game to
## the page's ear are `zet(callbacks)`, `luister()`, `bereid()` and `stop()`, and
## none of the last three takes an argument: there is no way for a number, a sum
## or a sentence of the card to reach the page.  (Leesspel's ear is handed the
## sentences on screen; for a sum that would make any other number the answer.)
func test_het_oor_krijgt_het_antwoord_nooit() -> void:
	var bron := FileAccess.get_file_as_string("res://ui/spraak.gd")
	var re := RegEx.new()
	re.compile("_oor\\.(\\w+)\\(([^)]*)\\)")
	var gezien := {}
	for m in re.search_all(bron):
		var naam := m.get_string(1)
		var args := m.get_string(2).strip_edges()
		gezien[naam] = true
		if naam == "zet":
			gelijk(args, "_cb, _cb_vraag", "zet() krijgt alleen de twee terugroepers")
		else:
			gelijk(args, "", "_oor.%s() krijgt geen enkel argument" % naam)
	gelijk(str(gezien.keys()), str(["zet", "bereid", "luister", "stop"]), "en dat zijn alle aanroepen van de pagina")
	# nobody else talks to the page's ear
	waar(not bron.contains("JavaScriptBridge.eval"), "het oor stuurt geen losse JavaScript")
	for pad in ["res://ui/zegvlak.gd", "res://core/zegregel.gd", "res://core/getalwoord.gd"]:
		var tekst := FileAccess.get_file_as_string(pad)
		waar(not tekst.contains("JavaScriptBridge") and not tekst.contains("dhShell"), "%s praat niet met de pagina" % pad)
	# the game's own entry takes a callback and nothing else
	gelijk(Ui.spraak.luister.get_argument_count(), 1, "Ui.spraak.luister neemt alleen wie het wil horen")
	gelijk(Ui.spraak.bereid.get_argument_count(), 0, "Ui.spraak.bereid neemt niets")
	# the page's side: the door `dhShell.oor.luister` is declared without parameters,
	# and the worker's `begin` gets a number only
	var schil := FileAccess.get_file_as_string("res://web/shell.html")
	if not schil.is_empty():
		waar(schil.contains("oor.luister = function () {"), "de deur van de pagina: luister() zonder parameters")
		waar(schil.contains("oor.bereid = function () {"), "en bereid() ook")
		waar(not schil.contains("SpeechRecognition"), "er is geen herkenner van de browser meer in de pagina")
	var oor := FileAccess.get_file_as_string("res://web/oor/oor.js")
	if not oor.is_empty():
		waar(oor.contains("werker.postMessage({ soort: 'begin', nr: mijn.nr });"), "een beurt begint met alleen een nummer")
		waar(oor.contains("werker.postMessage({ soort: 'geluid', nr: n.nr, pcm }, [pcm.buffer]);"), "en daarna alleen geluid")

## The microphone was refused: asking again does not help this session.
func test_een_weigering_blijft() -> void:
	doe_alsof_oor()
	var keer := [0]
	var tel := func() -> void: keer[0] += 1
	Ui.spraak.veranderd.connect(tel)
	Ui.spraak.luister(_op)
	Ui.spraak.proef_fout("not-allowed")
	Ui.spraak.veranderd.disconnect(tel)
	gelijk(str(_kreeg[0]), str({"soort": "fout", "code": "not-allowed"}), "geweigerd")
	waar(not Ui.spraak.kan(), "het oor is er niet meer")
	gelijk(Ui.spraak.kapot(), "not-allowed", "en het weet waarom")
	gelijk(keer[0], 1, "`veranderd` zegt het één keer")
	waar(not Ui.spraak.luister(_op), "luisteren gaat niet meer")
	gelijk(str(_kreeg[1]), str({"soort": "fout", "code": "not-allowed"}), "met dezelfde reden")
	for code in UiSpraak.BLIJVEND:
		doe_alsof_oor()
		Ui.spraak.luister()
		Ui.spraak.proef_fout(code)
		waar(not Ui.spraak.kan(), "%s blijft" % code)
	doe_alsof_oor()
	waar(Ui.spraak.kan(), "opnieuw doen alsof geeft een heel oor")

func test_een_nieuwe_vraag_breekt_de_oude_af() -> void:
	doe_alsof_oor()
	var ander: Array = []
	Ui.spraak.luister(_op)
	var gehoord := Ui.spraak.luister_naar(func() -> void:
		Ui.spraak.luister(func(uit: Dictionary) -> void: ander.append(uit)))
	gelijk(str(_kreeg), str([{"soort": "afgebroken"}]), "de eerste hoort dat hij afgebroken is")
	gelijk(gehoord.size(), 0, "op het signaal komt daar niets van")
	waar(Ui.spraak.bezig(), "de tweede luistert")
	Ui.spraak.proef_hoor(["12"])
	gelijk(_kreeg.size(), 1, "de eerste hoort er niets meer van")
	gelijk(ander.size(), 1, "de tweede wel")

func test_stoppen_meldt_niets() -> void:
	doe_alsof_oor()
	Ui.spraak.luister(_op)
	Ui.spraak.stop()
	waar(not Ui.spraak.bezig(), "gestopt")
	waar(not Ui.spraak.proef_hoor(["27"]), "en er wordt niets meer gehoord")
	gelijk(_kreeg.size(), 0, "wie het vroeg hoort niets")
	Ui.spraak.stop()

## Whatever the page sends, the outcome has the promised form.
func test_de_vorm_van_een_uitkomst() -> void:
	gelijk(str(UiSpraak.schoon({"nr": 3, "soort": "tekst", "alternatieven": [
		{"tekst": "27", "zeker": 0.91}, {"tekst": "  ", "zeker": 0.5}, {"tekst": "zeven"}]})),
		str({"soort": "tekst", "alternatieven": [{"tekst": "27", "zeker": 0.91},
			{"tekst": "zeven", "zeker": 0.0}], "onbekend": false}), "lege alternatieven vallen weg")
	waar(bool(UiSpraak.schoon({"soort": "tekst", "alternatieven": [{"tekst": "zes iets"}], "onbekend": true})["onbekend"]),
		"`onbekend` komt mee")
	waar(not UiSpraak.schoon({"soort": "tekst", "alternatieven": [{"tekst": "zes"}]}).has("stellig"),
		"`stellig` staat er alleen als het oor het zegt")
	gelijk(str(UiSpraak.schoon({"soort": "tekst", "alternatieven": []})), str({"soort": "stil"}),
		"een zin zonder woorden is stilte")
	gelijk(str(UiSpraak.schoon({"soort": "tekst"})), str({"soort": "stil"}), "ook zonder lijst")
	gelijk(str(UiSpraak.schoon({"soort": "stil", "reden": "no-speech"})), str({"soort": "stil"}),
		"stilte is stilte")
	gelijk(str(UiSpraak.schoon({"soort": "fout"})), str({"soort": "fout", "code": "onbekend"}),
		"een fout heeft altijd een code")
	gelijk(str(UiSpraak.schoon({})), str({"soort": "stil"}), "niets is stilte")
	var zes: Array = []
	for i in 9:
		zes.append({"tekst": str(i), "zeker": 2.0})
	var uit := UiSpraak.schoon({"soort": "tekst", "alternatieven": zes})
	gelijk((uit["alternatieven"] as Array).size(), UiSpraak.ALT_MAX, "hooguit vijf alternatieven")
	gelijk(float(uit["alternatieven"][0]["zeker"]), 1.0, "een zekerheid ligt tussen 0 en 1")

func test_de_runner_neemt_het_oor_weg() -> void:
	doe_alsof_oor()
	Ui.spraak.luister(_op)
	Ui.spraak_voor_test()
	waar(not Ui.spraak.kan(), "geen oor meer")
	waar(not Ui.spraak.bezig(), "niemand luistert")
	gelijk(Ui.spraak.gevraagd(), 0, "de teller staat op nul")
	gelijk(_kreeg.size(), 0, "en wie luisterde hoort er niets van")
