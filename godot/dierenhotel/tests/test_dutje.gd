extends Proef
## Het dutje: tegen gokken (owner, 2026-11-19: "een mechanisme verzinnen tegen
## gokken. Iets als 'als een gebruiker te vaak fout drukt gaat het dier
## slapen'"; `ui/dutje.gd`, `docs/DUTJE.md`).  The meter on its own clock, then
## on a real card: quick misses put the animal to sleep, the strip and every
## maths tap wait, it wakes by itself and the SAME question is there; an honest
## slip never gets that far; a reload does not wake it; the words fit the rules.
##
## The runner switches the dutje OFF before every test (`Ui.dutje_voor_test`);
## every test here switches it on, on a clock of its own (`_t`).

const GAST := "t_dutje"

var _t := 1000.0
var _laag: Control = null

func _aan(opnieuw := true) -> void:
	if opnieuw:
		_t = 1000.0
	Ui.dutje.aan = true
	Ui.dutje.klok = func() -> float: return _t

func _op(kader: Vector2) -> void:
	var boom := Engine.get_main_loop() as SceneTree
	_laag = Control.new()
	_laag.size = kader
	boom.root.add_child(_laag)
	Ui.registreer_lagen(_laag, _laag, _laag, _laag, _laag)
	World.meet(Rect2(Vector2.ZERO, kader))

func _af() -> void:
	Ui.dutje_voor_test()
	Ui.blad_dicht()
	Hits.wis_alles()
	Ui.registreer_lagen(null, null, null)
	if _laag != null:
		_laag.queue_free()
		_laag = null

## A card with `goed` and a strip, its animal `dier`.
func _kaart(id: String, goed: int, dier: String, keer: Array):
	var o := {
		"id": id, "door": "test", "kamer": World.kamer_nu(), "goed": goed, "max": 2,
		"icoon": "🍪", "regel": "🍪 Hoeveel koekjes zie je?", "dier": dier}
	o["on_ok"] = func(n, _k) -> void: keer.append(n)
	var kaart := Ui.somkaart({"x": 20.0, "z": 20.0}, "3 + 2 =", o)
	Hits.plaats()
	return kaart

func _kies(id: String, knop: String) -> bool:
	var s := Hits.spot(id + "_keuzes")
	if s == null or not is_instance_valid(s.knoop):
		return false
	var k := s.knoop.get_node_or_null("Rij/K" + knop) as BaseButton
	if k == null:
		return false
	k.emit_signal("pressed")
	return true

func _getallen(id: String) -> Array[int]:
	var uit: Array[int] = []
	var s := Hits.spot(id + "_keuzes")
	if s == null or not is_instance_valid(s.knoop):
		return uit
	for k in s.knoop.get_node("Rij").get_children():
		var laatste := str((k as Button).text).split(" ")[-1]
		if laatste.is_valid_int():
			uit.append(laatste.to_int())
	return uit

## The wrong numbers on the strip of card `id`, in strip order.
func _fout(id: String, goed: int) -> Array[String]:
	var uit: Array[String] = []
	for n in _getallen(id):
		if n != goed:
			uit.append("n%d" % n)
	return uit

func _slot(id: String) -> bool:
	var s := Hits.spot(id + "_keuzes")
	return s != null and (s.knoop as UiKeuzes).op_slot

## What a bubble says, pictogram and words.
func _zegt(wolk_id: String) -> String:
	var s := Hits.spot(wolk_id)
	if s == null or not (s.knoop is UiWolk):
		return ""
	var w := s.knoop as UiWolk
	var delen := PackedStringArray()
	for deel in [w.icoon_label.text, w.zeg_label.text]:
		if not str(deel).is_empty():
			delen.append(str(deel))
	return " ".join(delen)

## A miss pause ends at once instead of after `Ui.MIS_PAUZE` real seconds.
func _einde_misser(kaart) -> void:
	Ui._mis_vrij(kaart)

# ------------------------------------------------------------------ de meter

## The meter on its own: a slow miss is one point, a quick one two, a right
## answer takes two off; it yawns from three on and sleeps at four, for 8 s,
## then 12 and 16 for a second and a third nap in a row, and 8 again after a
## quiet ten minutes.  Asleep, nothing counts.
func test_de_meter() -> void:
	_aan()
	var d := Ui.dutje
	waar(not d.slaapt(), "wakker bij het begin")
	waar(d.is_snel(_t - 0.5), "een fout binnen 1,5 s is snel")
	waar(not d.is_snel(_t - 2.0), "na 2 s niet meer")
	waar(not d.is_snel(-1.0), "zonder strook nooit snel")
	gelijk(d.mis(false), 0.0, "een trage misser: nog wakker")
	gelijk(d.punten, 1.0, "één punt")
	d.goed()
	gelijk(d.punten, 0.0, "goed: weer fris")
	d.goed()
	gelijk(d.punten, 0.0, "nooit onder nul")
	gelijk(d.mis(true), 0.0, "een snelle misser")
	gelijk(d.punten, 2.0, "twee punten")
	gelijk(d.mis(false), 0.0, "nog een trage")
	waar(d.waarschuwt(), "vanaf drie gaapt het dier")
	gelijk(d.mis(false), UiDutje.SLAAP_S[0], "bij vier slaapt het, 8 s")
	waar(d.slaapt(), "het slaapt")
	gelijk(d.punten, 0.0, "de meter begint opnieuw")
	gelijk(d.mis(true), 0.0, "in zijn slaap telt niets")
	gelijk(d.punten, 0.0, "ook geen punt")
	_t += UiDutje.SLAAP_S[0] + 0.1
	waar(not d.slaapt(), "na 8 s is het wakker")
	d.mis(true)
	gelijk(d.mis(true), UiDutje.SLAAP_S[1], "meteen weer gokken: 12 s")
	_t += 60.0
	d.mis(true)
	gelijk(d.mis(true), UiDutje.SLAAP_S[2], "de derde keer: 16 s")
	_t += 60.0
	d.mis(true)
	gelijk(d.mis(true), UiDutje.SLAAP_S[2], "langer dan 16 s wordt het nooit")
	_t += UiDutje.REEKS_S + 30.0
	d.mis(true)
	gelijk(d.mis(true), UiDutje.SLAAP_S[0], "na tien rustige minuten weer 8 s")
	# one question, every wrong answer tried: then only the answer is left
	_t += UiDutje.REEKS_S + 30.0
	gelijk(d.mis(false, 1, 4), 0.0, "vraag van vier, eerste trage misser")
	gelijk(d.mis(false, 2, 4), 0.0, "tweede")
	gelijk(d.punten, 2.0, "twee punten: nog geen gaap")
	gelijk(d.mis(false, 3, 4), UiDutje.SLAAP_S[0], "de derde misser op één vraag: alles fout geprobeerd, slapen")
	_t += UiDutje.REEKS_S + 30.0
	gelijk(d.mis(false, 1, 3), 0.0, "vraag van drie: de eerste misser")
	gelijk(d.mis(false, 2, 3), UiDutje.SLAAP_S[0], "de tweede misser: alleen het antwoord is nog over")
	_t += UiDutje.REEKS_S + 30.0
	gelijk(d.mis(false, 1, 2), 0.0, "vraag van twee: de eerste misser nooit")
	Ui.dutje_voor_test()
	waar(not Ui.dutje.aan and not Ui.dutje.slaapt(), "voor_test: uit en wakker")

## Off (as the runner leaves it for every other test) the dutje does nothing.
func test_uit_doet_het_niets() -> void:
	var d := Ui.dutje
	waar(not d.aan, "de runner zet het uit")
	for _i in 6:
		gelijk(d.mis(true), 0.0, "uit: geen dutje")
	gelijk(d.punten, 0.0, "en geen punten")
	waar(not d.waarschuwt(), "en geen gaap")

## The nap is in its own file, outside the hotels: a reload goes on sleeping —
## but never longer than the longest nap from now, whatever the file says.
func test_het_dutje_overleeft_herladen() -> void:
	_aan()
	Ui.dutje.mis(true)
	Ui.dutje.mis(true)
	waar(Ui.dutje.slaapt(), "het slaapt")
	waar(FileAccess.file_exists(UiDutje.PAD), "en dat staat in zijn bestand")
	var nieuw := UiDutje.new()
	nieuw.klok = func() -> float: return _t + 3.0
	nieuw.lees()
	waar(nieuw.slaapt(), "na herladen slaapt het nog")
	waar(absf(nieuw.rest() - (UiDutje.SLAAP_S[0] - 3.0)) < 0.01, "de rest van het dutje (%.2f)" % nieuw.rest())
	gelijk(nieuw.reeks, 1, "en het weet dat het de eerste was")
	# a file from a clock far ahead: clamped
	var f := FileAccess.open(UiDutje.PAD, FileAccess.WRITE)
	f.store_string(JSON.stringify({"versie": UiDutje.VERSIE, "punten": 99.0,
		"slaap_tot": _t + 99999.0, "reeks": 9, "laatst": _t}))
	f.close()
	nieuw.lees()
	waar(nieuw.rest() <= float(UiDutje.SLAAP_S[-1]) + 3.01, "nooit langer dan het langste dutje (%.1f)" % nieuw.rest())
	waar(nieuw.punten <= UiDutje.DREMPEL, "de meter blijft binnen de schaal")
	waar(nieuw.reeks <= UiDutje.SLAAP_S.size(), "en de reeks ook")
	Ui.dutje_voor_test()
	waar(not FileAccess.file_exists(UiDutje.PAD), "voor_test haalt het bestand weg")

# ------------------------------------------------------------------ op een kaart

## Two quick misses on a real card: the first sulks (🔄), the second puts the
## animal to sleep — it lies down, `💤 Boef is moe van het gokken` beside it,
## the strip shut; the right answer does nothing then, nor does a maths tap on
## a manipulative.  It wakes by itself: the strip opens, empty, with the SAME
## four numbers in the same order, and the right answer goes through.
func test_snel_gokken_laat_het_dier_slapen() -> void:
	_op(Vector2(1000, 648))
	_aan()
	World.zet(GAST, World.kamer_nu(), 20.0, 20.0, {"kind": "hond", "naam": "Boef"})
	var keer: Array = []
	var kaart = _kaart("dk1", 5, GAST, keer)
	var voor := _getallen("dk1")
	var fout := _fout("dk1", 5)
	gelijk(fout.size(), 3, "drie foute getallen")
	_t += 0.4
	waar(_kies("dk1", fout[0]), "snel een fout getal")
	gelijk(Ui.dutje.punten, 2.0, "snel fout: twee punten")
	gelijk(_zegt(Ui.MIS_WOLK + "dk1"), "🔄 Nog een keer", "nog gewoon: nog een keer")
	gelijk(World.dier(GAST).pose, "sip", "het dier is sip")
	_einde_misser(kaart)
	_t += 0.5
	waar(_kies("dk1", fout[1]), "en meteen weer een fout getal")
	waar(Ui.dutje.slaapt(), "nu slaapt het dier")
	gelijk(keer.size(), 2, "het spel hoort beide foute antwoorden")
	gelijk(World.dier(GAST).pose, "lig", "het ligt")
	gelijk(_zegt(Ui.DUTJE_WOLK + "dk1"), "💤 Boef doet even een dutje", "en zegt het, zonder verwijt")
	waar(Hits.spot(Ui.MIS_WOLK + "dk1") == null, "geen 🔄 erbij")
	waar(_slot("dk1"), "de strook is dicht")
	waar(kaart.pauze, "de kaart wacht")
	_einde_misser(kaart)
	waar(_slot("dk1"), "het einde van een mispauze maakt hem niet open")
	waar(_kies("dk1", "n5"), "het goede getal getikt")
	gelijk(keer.size(), 2, "maar dat telt niet in zijn slaap")
	# a maths manipulative is refused too
	var gepakt := [0]
	Hits.maak({"id": "dk_mani", "kamer": World.kamer_nu(), "x": 60.0, "z": 60.0, "y": 4.0,
		"icoon": "🍪", "label": "koek", "reken": true, "door": "test",
		"aan": func(_s) -> void: gepakt[0] += 1})
	Hits.plaats()
	var mani := Hits.spot("dk_mani")
	(mani.knoop as BaseButton).emit_signal("pressed")
	gelijk(gepakt[0], 0, "een rekentik op een koekje doet niets zolang het slaapt")
	# ... and a free tap still goes (the dutje only stops maths)
	Hits.maak({"id": "dk_vrij", "kamer": World.kamer_nu(), "x": 90.0, "z": 60.0, "y": 4.0,
		"icoon": "🚪", "label": "deur", "door": "test",
		"aan": func(_s) -> void: gepakt[0] += 10})
	Hits.plaats()
	(Hits.spot("dk_vrij").knoop as BaseButton).emit_signal("pressed")
	gelijk(gepakt[0], 10, "een gewone tik gaat wel door")
	# it wakes
	_t += UiDutje.SLAAP_S[0] + 0.1
	waar(not Ui.dutje.slaapt(), "na het dutje is het wakker")
	Ui._dutje_einde()
	waar(not _slot("dk1"), "de strook gaat open")
	waar(not kaart.pauze, "de kaart wacht niet meer")
	gelijk(kaart.getal(), null, "het antwoordvak is leeg")
	# the same question with three NEW wrong answers (owner, 2026-11-19,
	# "1 na dutje"): the right one stays, none of the shown wrong ones comes back
	var na := _getallen("dk1")
	gelijk(na.size(), 4, "weer vier getallen")
	waar(na.has(5), "het goede antwoord staat er nog")
	for f in voor:
		if f != 5:
			waar(not na.has(f), "%d (al fout getoond) komt niet terug: %s" % [f, str(na)])
	var gesorteerd := na.duplicate()
	gesorteerd.sort()
	gelijk(na, gesorteerd, "op volgorde, als een getallenlijn")
	gelijk(Ui.dutje.wissel("dk1|5"), 1, "de vraag weet dat hij een dutje kostte")
	waar(Hits.spot(Ui.DUTJE_WOLK + "dk1") == null, "het 💤-wolkje is weg")
	waar(World.dier(GAST).pose != "lig", "het dier staat op")
	(mani.knoop as BaseButton).emit_signal("pressed")
	gelijk(gepakt[0], 11, "rekenen mag weer")
	# R2 with the nap: ⬅ Terug or a reload builds the card again — the same
	# NEW strip, not the old one (the dutje's file holds it)
	kaart.weg()
	kaart = _kaart("dk1", 5, GAST, keer)
	gelijk(_getallen("dk1"), na, "opnieuw gebouwd: dezelfde nieuwe strook")
	var herladen := UiDutje.new()
	herladen.lees()
	gelijk(herladen.wissel("dk1|5"), 1, "ook na herladen")
	gelijk(herladen.gezien("dk1|5").size(), 3, "met de drie getoonde foute")
	_t += 3.0
	waar(_kies("dk1", "n5"), "nu het goede getal")
	gelijk(keer.size(), 3, "en dat komt door")
	gelijk(keer[-1], 5, "vijf")
	gelijk(Ui.dutje.wissel("dk1|5"), 0, "goed: de vraag is het dutje vergeten")
	kaart.weg()
	kaart = _kaart("dk1", 5, GAST, keer)
	gelijk(_getallen("dk1"), voor, "een volgende keer weer de eigen strook")
	kaart.weg()
	World.weg(GAST)
	_af()

## A `spreid` card (2026-12-13): the strip a nap draws again is spread too —
## the same strip a reload of the card draws (`getal_o` carries `spreid`).
## Before, `_nieuwe_keuzes` lost it: right after the nap the old shape, after a
## reload the spread one, two different strips for one question.
func test_een_gespreide_strook_blijft_gespreid_na_een_dutje() -> void:
	_op(Vector2(1000, 648))
	_aan()
	var keer: Array = []
	var goed := 47
	var maak := func() -> Variant:
		var o := {
			"id": "dkS", "door": "test", "kamer": World.kamer_nu(), "goed": goed, "max": 2,
			"icoon": "🍪", "regel": "🍪 Hoeveel koekjes zie je?", "spreid": true,
			"on_ok": func(n, _k) -> void: keer.append(n)}
		var k := Ui.somkaart({"x": 20.0, "z": 20.0}, "29 + 18 =", o)
		Hits.plaats()
		return k
	var kaart = maak.call()
	var zaad: int = (hash("dkS") % 100003) + int(State.s.get("dag", 1)) * 17
	gelijk(_getallen("dkS"), Afleiders.vier(goed, zaad, {"min": 0, "max": 99, "liever": [], "spreid": true}),
		"de eerste strook is gespreid")
	var fout := _fout("dkS", goed)
	_t += 0.4
	waar(_kies("dkS", fout[0]), "snel fout")
	_einde_misser(kaart)
	_t += 0.4
	waar(_kies("dkS", fout[1]), "en nog eens")
	waar(Ui.dutje.slaapt(), "het dier slaapt")
	_t += UiDutje.SLAAP_S[0] + 0.1
	Ui._dutje_einde()
	var na := _getallen("dkS")
	var sleutel := "dkS|%d" % goed
	gelijk(Ui.dutje.wissel(sleutel), 1, "één dutje")
	var opties := {"min": 0, "max": 99, "liever": [], "spreid": true, "mijd": Ui.dutje.gezien(sleutel)}
	var verwacht := Afleiders.vier(goed, zaad + 7919, opties)
	gelijk(na, verwacht, "na het dutje de gespreide strook (%s)" % str(na))
	opties.erase("spreid")
	var plat := Afleiders.vier(goed, zaad + 7919, opties)
	waar(str(plat) != str(verwacht), "(de test onderscheidt: zonder spreid %s)" % str(plat))
	waar(not (na.has(goed - 10) and na.has(goed + 10)), "niet 37, 47 en 57 samen (%s)" % str(na))
	kaart.weg()
	kaart = maak.call()
	gelijk(_getallen("dkS"), na, "opnieuw gebouwd: dezelfde strook als na het dutje (R2)")
	kaart.weg()
	_af()

## From three points on the miss bubble yawns — a warning before the nap:
## `🥱 Rustig denken, niet gokken` instead of `🔄 Nog een keer`.  A quick miss
## (two points) and then a slow one (three).  Slow misses alone never get there:
## two on a question and the right answer leave the meter at zero again.
func test_eerst_een_gaap() -> void:
	_op(Vector2(1000, 648))
	_aan()
	World.zet(GAST, World.kamer_nu(), 20.0, 20.0, {"kind": "poes", "naam": "Muis"})
	var keer: Array = []
	var kaart = _kaart("dk2", 5, GAST, keer)
	var fout := _fout("dk2", 5)
	_t += 4.0
	waar(_kies("dk2", fout[0]), "een trage misser")
	_einde_misser(kaart)
	_t += 4.0
	waar(_kies("dk2", fout[1]), "nog een")
	_einde_misser(kaart)
	_t += 4.0
	waar(_kies("dk2", "n5"), "dan goed")
	gelijk(Ui.dutje.punten, 0.0, "twee trage missers en goed: de meter is leeg")
	kaart.weg()
	kaart = _kaart("dk2b", 5, GAST, keer)
	fout = _fout("dk2b", 5)
	_t += 0.5
	waar(_kies("dk2b", fout[0]), "een snelle misser")
	gelijk(_zegt(Ui.MIS_WOLK + "dk2b"), "🔄 Nog een keer", "twee punten: nog een keer")
	_einde_misser(kaart)
	_t += 4.0
	waar(_kies("dk2b", fout[1]), "en een trage")
	gelijk(Ui.dutje.punten, 3.0, "drie punten")
	waar(not Ui.dutje.slaapt(), "nog wakker")
	gelijk(_zegt(Ui.MIS_WOLK + "dk2b"), "🥱 Rustig denken, niet gokken", "de gaap in het wolkje")
	kaart.weg()
	World.weg(GAST)
	_af()

## Tapping all four answers one after the other, however slowly: the third
## wrong one sleeps — then only the answer is left untried (research §3.4).
func test_alles_aftikken_kost_een_dutje() -> void:
	_op(Vector2(1000, 648))
	_aan()
	var keer: Array = []
	var kaart = _kaart("dk4", 5, "", keer)
	var fout := _fout("dk4", 5)
	for i in 2:
		_t += 4.0
		waar(_kies("dk4", fout[i]), "trage misser %d" % (i + 1))
		_einde_misser(kaart)
		waar(not Ui.dutje.slaapt(), "na %d: wakker" % (i + 1))
	_t += 4.0
	waar(_kies("dk4", fout[2]), "de derde, het laatste foute getal")
	waar(Ui.dutje.slaapt(), "nu slaapt het: aftikken loont niet")
	gelijk(_zegt(Ui.DUTJE_WOLK + "dk4"), "💤 " + UiTekst.DUTJE_LOS, "zonder dier: bij de kaart")
	_t += UiDutje.SLAAP_S[0] + 0.1
	Ui._dutje_einde()
	_t += 4.0
	var nieuw := _fout("dk4", 5)
	waar(not nieuw.has(fout[0]) and not nieuw.has(fout[1]) and not nieuw.has(fout[2]),
		"na het dutje drie nieuwe foute getallen: %s (was %s)" % [str(nieuw), str(fout)])
	waar(_kies("dk4", nieuw[0]), "na het dutje nog eens fout")
	waar(not Ui.dutje.slaapt(), "de telling van de vraag begon opnieuw")
	kaart.weg()
	_af()

## A card with its own choices gives `dutje_keuzes(wissel)`: after the nap Ui
## asks it for the new strip; without it the strip stays as it was.
func test_eigen_keuzes_na_een_dutje() -> void:
	_op(Vector2(1000, 648))
	_aan()
	var gekozen: Array = []
	var maak := func(wissel: int) -> Array:
		var uit: Array = []
		for t in (["a", "b", "c", "goed"] if wissel == 0 else ["d", "e", "f", "goed"]):
			var tt: String = t
			uit.append({"id": tt, "icoon": "🍬", "tekst": tt, "kort": tt,
				"kies": func(_i, k) -> void:
					gekozen.append(tt)
					if tt == "goed":
						Reken.goed("dk5")
					else:
						Ui.misser(k, "")})
		return uit
	var kaart := Ui.somkaart({"x": 20.0, "z": 20.0}, "", {"id": "dk5", "door": "test",
		"kamer": World.kamer_nu(), "regel": "🍬 Hoeveel snoepjes zijn het?", "reken": true,
		"keuzes": maak.call(Ui.dutje_wissel("dk5")), "dutje_keuzes": maak})
	Hits.plaats()
	for t in ["a", "b", "c"]:
		_t += 3.0
		waar(_kies("dk5", t), "fout: %s" % t)
		_einde_misser(kaart)
	waar(Ui.dutje.slaapt(), "drie fout op één vraag: slapen")
	_t += UiDutje.SLAAP_S[0] + 0.1
	Ui._dutje_einde()
	for t in ["d", "e", "f", "goed"]:
		waar(Hits.spot("dk5_keuzes").knoop.get_node_or_null("Rij/K" + t) != null, "nieuwe keuze %s" % t)
	waar(Hits.spot("dk5_keuzes").knoop.get_node_or_null("Rij/Ka") == null, "a is weg")
	gelijk(Ui.dutje_wissel("dk5"), 1, "het spel kan de wissel lezen (herladen)")
	kaart.klaar()
	gelijk(Ui.dutje_wissel("dk5"), 0, "afgevinkt: vergeten")
	kaart.weg()
	_af()

## An honest child never sleeps: ten questions with one slow slip each, then
## the right answer — the meter goes back to zero every time.
func test_een_eerlijke_fout_kost_geen_dutje() -> void:
	_op(Vector2(1000, 648))
	_aan()
	for vraag in 10:
		var id := "dk_e%d" % vraag
		var keer: Array = []
		var kaart = _kaart(id, 5, "", keer)
		_t += 3.0
		waar(_kies(id, _fout(id, 5)[vraag % 3]), "vraag %d: één trage fout" % vraag)
		_einde_misser(kaart)
		_t += 3.0
		waar(_kies(id, "n5"), "vraag %d: dan goed" % vraag)
		waar(not Ui.dutje.slaapt(), "vraag %d: wakker" % vraag)
		gelijk(Ui.dutje.punten, 0.0, "vraag %d: de meter is weer leeg" % vraag)
		kaart.weg()
	_af()

## A maths card that comes up while the animal sleeps — after ⬅ Terug, another
## task card, a reload — is shut with it, and opens when it wakes; a card that
## is no maths (choosing a room) is not held.
func test_een_nieuwe_rekenkaart_slaapt_mee() -> void:
	_op(Vector2(1000, 648))
	_aan()
	World.zet(GAST, World.kamer_nu(), 20.0, 20.0, {"kind": "konijn", "naam": "Wolkje"})
	Ui.dutje.mis(true)
	Ui.dutje.mis(true)
	waar(Ui.dutje.slaapt(), "het dier slaapt al")
	var keer: Array = []
	var kaart = _kaart("dk3", 5, GAST, keer)
	waar(_slot("dk3"), "de nieuwe rekenkaart is dicht")
	gelijk(World.dier(GAST).pose, "lig", "en haar dier ligt")
	gelijk(_zegt(Ui.DUTJE_WOLK + "dk3"), "💤 Wolkje doet even een dutje", "met het wolkje")
	var gekozen := [0]
	var keuze = Ui.somkaart({"x": 60.0, "z": 20.0}, "", {
		"id": "dk_kies", "door": "test", "kamer": World.kamer_nu(), "regel": "🚪 Kies een kamer",
		"keuzes": [{"id": "a", "icoon": "🚪", "tekst": "Kamer 1", "kort": "1",
			"kies": func(_i, _k) -> void: gekozen[0] += 1}]})
	Hits.plaats()
	waar(not _slot("dk_kies"), "een kaart zonder rekenen blijft open")
	_t += UiDutje.SLAAP_S[0] + 0.1
	Ui._dutje_einde()
	waar(not _slot("dk3"), "wakker: de rekenkaart gaat open")
	waar(_kies("dk3", "n5"), "en het antwoord")
	gelijk(keer, [5], "komt door")
	keuze.weg()
	kaart.weg()
	World.weg(GAST)
	_af()

## The words follow HOTEL.md §9: pictogram first, a verb, at most 8 words and
## 40 characters — with the longest guest name too — and every glyph exists in
## the bundled fonts.
func test_de_zinnen() -> void:
	for zin in [UiTekst.DUTJE_WAARSCHUW_ICOON + " " + UiTekst.DUTJE_WAARSCHUW,
			UiTekst.DUTJE_ICOON + " " + UiTekst.dutje_zin("Stampertje"),
			UiTekst.DUTJE_ICOON + " " + UiTekst.dutje_zin(""),
			UiTekst.LIFT_ICOON + " " + UiTekst.LIFT]:
		waar(Ui.keur_regel("dutje", zin), "%s: binnen de regels" % zin)
		gelijk(Ui.mist_tekens(zin), [] as Array[String], "%s: elk teken bestaat" % zin)
