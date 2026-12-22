extends Proef
## Voorlezen (2026-12-17, `ui/voorlezen.gd`): a tap on a sum card's sentence
## reads it aloud in Dutch.  What is said (`UiTekst.spreektekst`), when (only
## after a tap, only with a Dutch voice, the sound on and the parent's switch
## on), what a tap is NOT (maths or play: the rekenwacht counts it nowhere and
## never refuses it), and what the small speaker costs the card (no more than
## itself; nothing at all without a voice).
##
## The runner starts every test WITHOUT a voice (`Ui.voorlezen_voor_test`);
## `doe_alsof_stem()` pretends one, and the engine is never called then.

const KADERS := [Vector2(1000, 648), Vector2(733, 340), Vector2(360, 740)]

var _laag: Control = null
var _papier: UiRekenbalk = null

func _boom() -> SceneTree:
	return Engine.get_main_loop() as SceneTree

func _frames(n: int) -> void:
	for _f in n:
		await _boom().process_frame

## A frame of `kader` units with the maths bar's paper, as `tests/test_balk.gd`.
func _op(kader: Vector2) -> void:
	_laag = Control.new()
	_laag.size = kader
	_boom().root.add_child(_laag)
	_papier = UiRekenbalk.new()
	_papier.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_laag.add_child(_papier)
	Ui.registreer_lagen(_laag, _laag, _laag, _laag, _laag, _papier)
	World.meet(Rect2(Vector2.ZERO, kader))

func _af() -> void:
	Hits.wis_alles()
	Ui.blad_dicht()
	Ui.registreer_lagen(null, null, null)
	if _papier != null:
		_papier.queue_free()
		_papier = null
	if _laag != null:
		_laag.queue_free()
		_laag = null

func _kaart(id: String, regel := "Hoeveel koekjes gaan op de kar?", regel2 := "") -> Ui.Kaart:
	var o := {"id": id, "icoon": "🍪", "regel": regel, "goed": 12, "door": "test"}
	if not regel2.is_empty():
		o["regel2"] = regel2
	return Ui.somkaart({"x": 20.0, "z": 20.0}, "3 × 4 =", o)

func _knoop(id: String) -> UiSomkaart:
	var s = Hits.spot(id)
	return null if s == null else s.knoop as UiSomkaart

## A finger on `c` (a Control inside the card), in the card's own units.
func _tik(k: UiSomkaart, c: Control) -> void:
	var p := Vector2.ZERO
	var n: Node = c
	while n != null and n != k:
		if n is Control:
			p += (n as Control).position
		n = n.get_parent()
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	e.position = p + c.size * 0.5
	k._gui_input(e)

# ------------------------------------------------------------ wat er gezegd wordt

## Real sentences of the games and the hotel, as a person reads them aloud.
func test_spreektekst_leest_zoals_een_mens() -> void:
	var tabel := [
		["🍪 Hoeveel koekjes zie je?", "Hoeveel koekjes zie je?"],
		["Boef gaf €5, het kost €3", "Boef gaf 5 euro, het kost 3 euro"],
		["Mandje kost €3", "Mandje kost 3 euro"],
		["€4 − €4 = €0", "4 euro min 4 euro is 0 euro"],
		["6 × __ = 42", "6 keer hoeveel is 42"],
		["7 + __ = 12", "7 plus hoeveel is 12"],
		["72 : 8 =", "72 gedeeld door 8 is"],
		["72 ÷ 8 =", "72 gedeeld door 8 is"],
		["61 − 19", "61 min 19"],
		["50 - 59", "50 min 59"],
		["3 + 2 =", "3 plus 2 is"],
		["📏 Hoeveel cm is 1 m 35 cm?", "Hoeveel centimeter is 1 meter 35 centimeter?"],
		["📦 Hoeveel gram is 1 kg 300 g?", "Hoeveel gram is 1 kilo 300 gram?"],
		["⚖️ Hoeveel kilo is het pakje?", "Hoeveel kilo is het pakje?"],
		["4 × 250 ml =", "4 keer 250 milliliter is"],
		["4 × ? kg", "4 keer hoeveel kilo"],
		["⬆️ / ⬇️ Hoe hoog is de ballon nu?", "Hoe hoog is de ballon nu?"],
		["Hoeveel kannen moet je VULLEN?", "Hoeveel kannen moet je vullen?"],
		["📦 In de kast: 12. Genoeg?", "In de kast: 12. Genoeg?"],
		["½ van 8", "de helft van 8"],
		["🥚 20 : 4 · 🌾 18 : 3", "20 gedeeld door 4, 18 gedeeld door 3"],
		["1 uur 50 min = 1,5 uur", "1 uur 50 minuten is 1,5 uur"],
		["Goed gerekend! 🎉", "Goed gerekend!"],
		["💤 Boef doet even een dutje", "Boef doet even een dutje"],
		["➕ Eerst even rekenen!", "Eerst even rekenen!"],
		["✅ Precies op de trap!", "Precies op de trap!"],
		["🎈 Hoeveel meter nog tot 1000?", "Hoeveel meter nog tot 1000?"],
		["Wat trekt Stampertje aan?", "Wat trekt Stampertje aan?"],
		["🎉", ""],
	]
	for rij in tabel:
		gelijk(UiTekst.spreektekst(str(rij[0])), str(rij[1]), "spreektekst(%s)" % str(rij[0]))
	waar(tabel.size() >= 20, "een tabel van minstens 20 zinnen")

## The speaker and the two switch words exist in the bundled fonts and keep
## to the text rules (HOTEL.md §9).
func test_het_pictogram_en_de_schakelaar_bestaan() -> void:
	for zin in [UiTekst.SPREEK_TEKEN, UiTekst.VOORLEZEN_AAN, UiTekst.VOORLEZEN_UIT]:
		gelijk(Ui.mist_tekens(zin), [] as Array[String], "%s staat in de lettertypen" % zin)
		waar(zin.length() <= 40, "%s: hooguit 40 tekens" % zin)

# ------------------------------------------------------------ de tik op de zin

## A tap on the sentence asks for it once, as it is said; the answer box, the
## sum line and the strip ask for nothing.
func test_een_tik_op_de_zin_leest_hem_voor() -> void:
	_op(Vector2(1000, 648))
	doe_alsof_stem()
	_kaart("k1")
	Hits.plaats()
	await _frames(2)
	var k := _knoop("k1")
	waar(k != null and k.toont_spreker(), "de kaart toont de luidspreker")
	if k == null:
		_af()
		return
	gelijk(k.regel_label.text, UiTekst.schoolteken("🍪 Hoeveel koekjes gaan op de kar?"),
		"de zin zelf verandert niet")
	waar(k.spreker_ruimte(k.regel_label) > 0.0, "ruimte achter de zin")
	gelijk(spraak_van(func() -> void: _tik(k, k.regel_label)),
		["Hoeveel koekjes gaan op de kar?"] as Array[String], "de zin, één keer")
	gelijk(spraak_van(func() -> void: _tik(k, k.vak_label)), [] as Array[String],
		"het antwoordvak leest niets voor")
	gelijk(spraak_van(func() -> void: _tik(k, k.som_label)), [] as Array[String],
		"de somregel leest niets voor")
	var strook = Hits.spot("k1_keuzes")
	waar(strook != null, "er is een strook")
	if strook != null:
		var knoppen := (strook.knoop as Control).find_children("*", "Button", true, false)
		waar(not knoppen.is_empty(), "de strook heeft knoppen")
		if not knoppen.is_empty():
			gelijk(spraak_van(func() -> void: (knoppen[0] as Button).pressed.emit()),
				[] as Array[String], "een antwoord op de strook leest niets voor")
	_af()

## Two sentences: one tap reads the first and then the second, as ONE request;
## the speaker stands after the second.
func test_twee_zinnen_achter_elkaar() -> void:
	_op(Vector2(1000, 648))
	doe_alsof_stem()
	_kaart("k2", "Boef gaf €5, het kost €3", "Hoeveel krijg je terug?")
	Hits.plaats()
	await _frames(2)
	var k := _knoop("k2")
	if k == null:
		fout("geen kaart")
		_af()
		return
	waar(k.toont_spreker(), "de luidspreker staat er")
	gelijk(k.spreker_ruimte(k.regel_label), 0.0, "niet achter de eerste zin")
	waar(k.spreker_ruimte(k.regel2_label) > 0.0, "wel achter de tweede")
	var gezegd := spraak_van(func() -> void: _tik(k, k.regel2_label))
	gelijk(gezegd, ["Boef gaf 5 euro, het kost 3 euro. Hoeveel krijg je terug?"] as Array[String],
		"de eerste en dan de tweede zin")
	_af()

## A second tap stops the sentence that was still being spoken.
func test_een_tweede_tik_stopt_de_eerste() -> void:
	_op(Vector2(1000, 648))
	doe_alsof_stem()
	_kaart("k1")
	Hits.plaats()
	await _frames(2)
	var k := _knoop("k1")
	if k == null:
		fout("geen kaart")
		_af()
		return
	var voor := Ui.voorlezen.gestopt()
	_tik(k, k.regel_label)
	waar(Ui.voorlezen.spreekt(), "de stem spreekt")
	_tik(k, k.regel_label)
	gelijk(Ui.voorlezen.gestopt(), voor + 1, "de tweede tik stopt de eerste")
	gelijk(Ui.gesproken().size(), 2, "en zegt de zin opnieuw")
	_af()

# ------------------------------------------------------------ wanneer niet

## No Dutch voice: no speaker, the sentence exactly as before, a tap says nothing.
func test_zonder_stem_geen_pictogram_en_geen_spraak() -> void:
	_op(Vector2(1000, 648))
	_kaart("k1")
	Hits.plaats()
	await _frames(2)
	var k := _knoop("k1")
	if k == null:
		fout("geen kaart")
		_af()
		return
	waar(not Ui.voorlezen.heeft_stem(), "geen stem")
	waar(not k.toont_spreker(), "geen luidspreker")
	gelijk(k.regel_label.text, UiTekst.schoolteken("🍪 Hoeveel koekjes gaan op de kar?"),
		"de zin zoals hij was")
	gelijk(k.spreker_ruimte(k.regel_label), 0.0, "geen ruimte erachter")
	waar(not k.regel_label.has_theme_stylebox_override("normal"), "geen marge op de zin")
	gelijk(spraak_van(func() -> void: _tik(k, k.regel_label)), [] as Array[String],
		"een tik zegt niets")
	_af()

## The game's sound off: no speaker, nothing said — also on a card that was
## already open, and back when the sound comes back.
func test_geluid_uit_geen_spraak() -> void:
	var was_stil := Snd.dempt()
	_op(Vector2(1000, 648))
	doe_alsof_stem()
	_kaart("k1")
	Hits.plaats()
	await _frames(2)
	waar(_knoop("k1").toont_spreker(), "met geluid: de luidspreker")
	Snd.stem_af(false)
	await _frames(2)
	var k := _knoop("k1")
	waar(not k.toont_spreker(), "geluid uit: de open kaart verliest hem")
	gelijk(k.spreker_ruimte(k.regel_label), 0.0, "en zijn ruimte")
	gelijk(spraak_van(func() -> void:
		_tik(k, k.regel_label)
		Ui.spreek("Hoeveel samen?")), [] as Array[String], "geluid uit: niets gezegd")
	Snd.stem_af(true)
	await _frames(2)
	waar(_knoop("k1").toont_spreker(), "geluid aan: hij is terug")
	Snd.stem_af(not was_stil)
	_af()

## The parent's switch off: no speaker, nothing said; it is kept outside the
## hotels and read back.
func test_de_schakelaar_uit_geen_spraak() -> void:
	_op(Vector2(1000, 648))
	doe_alsof_stem()
	_kaart("k1")
	Hits.plaats()
	await _frames(1)
	Ui.voorlezen.zet_aan(false)
	var k := _knoop("k1")
	waar(not k.toont_spreker(), "schakelaar uit: de open kaart verliest hem")
	gelijk(spraak_van(func() -> void:
		_tik(k, k.regel_label)
		Ui.spreek("Hoeveel samen?")), [] as Array[String], "schakelaar uit: niets gezegd")
	_kaart("k3")
	waar(not _knoop("k3").toont_spreker(), "een nieuwe kaart ook niet")
	waar(FileAccess.file_exists(UiVoorlezen.PAD), "bewaard in een eigen bestand")
	Ui.voorlezen.aan = true
	Ui.voorlezen.lees()
	waar(not Ui.voorlezen.aan, "en teruggelezen")
	Ui.voorlezen.zet_aan(true)
	waar(_knoop("k1").toont_spreker(), "schakelaar aan: hij is terug")
	_af()

## Without a card: a bubble that only speaks reads its words; with no voice the
## request is still kept (for the tools), with the sentence as it is said.
func test_spreek_zonder_stem_meldt_toch() -> void:
	gelijk(spraak_van(func() -> void: Ui.spreek("🔑 Welk nummer mist er?")),
		["Welk nummer mist er?"] as Array[String], "zonder stem toch gemeld")
	gelijk(Ui.voorlezen.stem_naam(), "geen", "stem=geen")

# ------------------------------------------------------------ de rekenwacht

## Listening is neither maths nor play: the turn, the budget and the history
## stay as they were, and it is never refused — not during a rekenmoment, not
## while the animal naps.
func test_luisteren_telt_nergens_en_mag_altijd() -> void:
	_op(Vector2(1000, 648))
	doe_alsof_stem()
	_kaart("k1")
	Hits.plaats()
	await _frames(2)
	var k := _knoop("k1")
	if k == null:
		fout("geen kaart")
		_af()
		return
	var beurt := Reken.beurt()
	var budget := Reken.budget()
	var totaal := Reken.totaal()
	_tik(k, k.regel_label)
	_tik(k, k.regel2_label if k.regel2_label.visible else k.regel_label)
	gelijk(Reken.beurt(), beurt, "de beurt telt niets")
	gelijk(Reken.budget(), budget, "het budget blijft")
	gelijk(Reken.totaal(), totaal, "de totalen blijven")
	# a rekenmoment: the free budget spent outside a game
	for i in Reken.BUDGET_MAX:
		Reken.tik("spel", "test:%d" % i)
	waar(Reken.dimt(), "een rekenmoment")
	budget = Reken.budget()
	waar(Reken.laat_door(Reken.LUISTER, "voorlezen"), "luisteren mag tijdens een rekenmoment")
	gelijk(spraak_van(func() -> void: _tik(k, k.regel_label)).size(), 1,
		"de zin wordt voorgelezen tijdens een rekenmoment")
	gelijk(Reken.budget(), budget, "en kost niets")
	# a nap
	Ui.dutje.aan = true
	Ui.dutje.slaap_tot = Ui.dutje.nu() + 30.0
	waar(Ui.dutje.slaapt(), "het dier slaapt")
	gelijk(spraak_van(func() -> void: _tik(k, k.regel_label)).size(), 1,
		"de zin wordt voorgelezen tijdens een dutje")
	Ui.dutje.slaap_tot = 0.0
	_af()

## A bubble without an action is listening too: `Reken.soort_van` says so, and
## pressing it reads it aloud without costing the budget.
func test_een_praatwolk_is_luisteren() -> void:
	_op(Vector2(1000, 648))
	doe_alsof_stem()
	var id := Ui.wolk({"id": "w_praat", "icoon": "🍪", "tekst": "Hoeveel koekjes zie je?",
		"x": 20.0, "z": 20.0, "door": "test"})
	var s = Hits.spot(id)
	gelijk(Reken.soort_van(s), Reken.LUISTER, "een praatwolk is luisteren")
	var budget := Reken.budget()
	gelijk(spraak_van(func() -> void: (s.knoop as Button).pressed.emit()),
		["Hoeveel koekjes zie je?"] as Array[String], "de wolk leest zichzelf voor")
	gelijk(Reken.budget(), budget, "zonder het budget te raken")
	_af()

# ------------------------------------------------------------ de maat van de kaart

## The speaker costs the card no more than itself — on a tablet, in the side
## column of a phone on its side and on a phone held upright — and never an
## extra line; without a voice the card is exactly the size it was.
func test_de_kaart_groeit_hooguit_het_pictogram() -> void:
	var zinnen := [["🍪", "Hoeveel koekjes gaan op de kar?"], ["📏", "Hoeveel cm is de grote langer?"],
		["⚖️", "Hoeveel kilo is het grote zwaarder?"], ["🎈", "Hoe hoog is de ballon?"]]
	for kader in KADERS:
		for z in zinnen:
			_op(kader)
			Ui.somkaart({"x": 20.0, "z": 20.0}, "3 × 4 =", {"id": "k1", "icoon": z[0],
				"regel": z[1], "goed": 12, "door": "test"})
			Hits.plaats()
			await _frames(2)
			var wat := "%s %s" % [str(kader), z[1]]
			var k := _knoop("k1")
			var zonder := Ui.kaart_mat(k)
			var balk_zonder := k.maat_balk()
			var regels_zonder := UiThema.wrap_hoogte(k.regel_label, k.breed_max())
			doe_alsof_stem()
			Hits.plaats()
			await _frames(2)
			k = _knoop("k1")
			waar(k.leest_voor(), "%s: een tik leest voor" % wat)
			var ruimte := k.spreker_ruimte(k.regel_label)
			var maat := k.regel_label.get_theme_font_size("font_size")
			waar(k.spreker_breedte(k.regel_label) <= float(maat), "%s: de luidspreker is klein (%.1f bij letters van %d)"
				% [wat, k.spreker_breedte(k.regel_label), maat])
			var met := Ui.kaart_mat(k)
			var balk_met := k.maat_balk()
			waar(met.x - zonder.x <= ruimte + 0.5, "%s: %.1f breder, het pictogram is %.1f"
				% [wat, met.x - zonder.x, ruimte])
			waar(met.y - zonder.y <= 0.5, "%s: niet hoger (%.1f → %.1f)" % [wat, zonder.y, met.y])
			waar(balk_met.x - balk_zonder.x <= ruimte + 0.5, "%s: in de balk hooguit het pictogram breder" % wat)
			if Ui.staand():
				# in the panel the sentence may step down a rung so that the speaker
				# fits behind it: never higher, never a line more
				waar(balk_met.y <= balk_zonder.y + 0.5, "%s: in het paneel niet hoger" % wat)
				waar(UiThema.wrap_hoogte(k.regel_label, k.breed_max() - ruimte) <= regels_zonder + 0.5,
					"%s: geen extra regel" % wat)
			else:
				gelijk(balk_met.y, balk_zonder.y, "%s: in de balk niet hoger" % wat)
				gelijk(UiThema.wrap_hoogte(k.regel_label, k.breed_max() - ruimte), regels_zonder,
					"%s: geen extra regel" % wat)
			Ui.voorlezen.doe_alsof("")
			Hits.plaats()
			await _frames(2)
			k = _knoop("k1")
			gelijk(Ui.kaart_mat(k), zonder, "%s: zonder stem precies de oude maat" % wat)
			gelijk(k.maat_balk(), balk_zonder, "%s: ook in de balk" % wat)
			_af()

## A floating card (one that never docks, like the key board's) is as wide as
## its sentence: it grows by exactly the speaker's room, never in height.
func test_een_zwevende_kaart_groeit_met_de_luidspreker() -> void:
	_op(Vector2(1000, 648))
	Ui.somkaart({"x": 20.0, "z": 20.0}, "3 × 4 =", {"id": "k1", "icoon": "🔑",
		"regel": "Welk nummer mist er?", "goed": 12, "door": "test", "balk": false})
	Hits.plaats()
	await _frames(2)
	waar(not _knoop("k1").in_balk, "de kaart zweeft")
	# once with a voice and back: a card that was first measured off the tree
	# (in the engine's own font) is measured again in the game's — the size it
	# has without a voice from then on
	doe_alsof_stem()
	Ui.voorlezen.doe_alsof("")
	Hits.plaats()
	await _frames(2)
	var k := _knoop("k1")
	var zonder := Ui.kaart_mat(k)
	doe_alsof_stem()
	Hits.plaats()
	await _frames(2)
	k = _knoop("k1")
	var ruimte := k.spreker_ruimte(k.regel_label)
	var met := Ui.kaart_mat(k)
	waar(ruimte > 0.0, "de luidspreker krijgt ruimte achter de zin")
	waar(met.x > zonder.x and met.x - zonder.x <= ruimte + 0.5,
		"%.1f breder, het pictogram is %.1f" % [met.x - zonder.x, ruimte])
	gelijk(met.y, zonder.y, "niet hoger")
	Ui.voorlezen.doe_alsof("")
	Hits.plaats()
	await _frames(2)
	gelijk(Ui.kaart_mat(_knoop("k1")), zonder, "zonder stem precies de oude maat")
	_af()

## The speaker shows on the cards the play tools look at: a tablet, the side
## column of a phone on its side and a phone held upright.
func test_de_luidspreker_staat_er_op_drie_schermen() -> void:
	for kader in KADERS:
		_op(kader)
		doe_alsof_stem()
		_kaart("k1")
		Hits.plaats()
		await _frames(2)
		waar(_knoop("k1").toont_spreker(), "%s: de luidspreker staat achter de zin" % str(kader))
		_af()

# ------------------------------------------------------------ het startblad

## The parent's switch on the start sheet: only with a Dutch voice, pictogram
## AND word, and a tap turns it off (and on).
func test_de_schakelaar_op_het_startblad() -> void:
	_op(Vector2(1000, 648))
	var blad := UiStartblad.new()
	_boom().root.add_child(blad)
	blad.toon(true)
	await _frames(2)
	waar(_knop_voorlezen() == null, "zonder stem geen schakelaar")
	doe_alsof_stem()
	await _frames(2)
	var kn := _knop_voorlezen()
	waar(kn != null, "met een stem verschijnt de schakelaar")
	if kn != null:
		gelijk(kn.text, UiTekst.VOORLEZEN_AAN, "aan, met pictogram en woord")
		kn.pressed.emit()
		await _frames(2)
		waar(not Ui.voorlezen.aan, "een tik zet hem uit")
		kn = _knop_voorlezen()
		gelijk(kn.text if kn != null else "", UiTekst.VOORLEZEN_UIT, "en zo staat het er")
		if kn != null:
			kn.pressed.emit()
			await _frames(2)
		waar(Ui.voorlezen.aan, "en weer aan")
	blad.queue_free()
	_af()

func _knop_voorlezen() -> Button:
	var b := Ui.huidig_blad()
	if b == null:
		return null
	return b.get_node_or_null("Midden/Blad/Rol/Kolom/%s/Kvoorlezen" % UiBlad.KNOP_RIJ) as Button
