extends Proef
## De denktijd (ANALYSIS.md §4c, world.md §3.9, 2026-12-11): the adaptive signal
## measures how long the child THINKS about a sum, not how long the turn took.
## `Ui` times every tap on a maths strip from the moment the strip opened
## (`Ui.OPEN_META`, the dutje's clock) and adds a card's taps up until its RIGHT
## answer (2026-12-13, review kern F2/F3: a miss makes a card slower, never
## faster; a card left unanswered takes its time with it); `State.tel(goed, ms)`
## takes the mean over the turn's cards; without one it keeps `ms` (the games
## whose maths is a graded manipulative).  Promotion still needs a mean under
## 7000 ms over at least six items: a voerkar turn of 40 s with answers of 4 s
## now promotes, where the whole turn (clamped to 20000) never did.

var _t := 1000.0
var _laag: Control = null

func _op() -> void:
	State.nieuw_spel()
	var boom := Engine.get_main_loop() as SceneTree
	_laag = Control.new()
	_laag.size = Vector2(1024, 768)
	boom.root.add_child(_laag)
	Ui.registreer_lagen(_laag, _laag, _laag, _laag, _laag)
	World.meet(Rect2(Vector2.ZERO, Vector2(1024, 768)))
	_t = 1000.0
	# the dutje's clock without the dutje (it stays OFF): no nap in these tests
	Ui.dutje.klok = func() -> float: return _t

func _af() -> void:
	Games._actief = ""
	Ui.dutje_voor_test()
	Ui.blad_dicht()
	Hits.wis_alles()
	Ui.registreer_lagen(null, null, null)
	if _laag != null:
		_laag.queue_free()
		_laag = null

func _gasten(n: int) -> void:
	var gasten: Array = []
	for i in n:
		gasten.append(State.mk_gast("dt%d" % i, "D%d" % i, "hond", "puppy", 1, "Spelen", 15))
	State.s["gasten"] = gasten

## A number card (`goed`) with its strip of four.
func _kaart(id: String, som: String, goed: int, keer: Array, door := "test"):
	var o := {
		"id": id, "door": door, "kamer": World.kamer_nu(), "goed": goed, "max": 3,
		"icoon": "🍪", "regel": "🍪 Hoeveel koekjes zie je?"}
	o["on_ok"] = func(n, _k) -> void: keer.append(n)
	var kaart := Ui.somkaart({"x": 20.0, "z": 20.0}, som, o)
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

## A wrong number on the strip of card `id`.
func _een_fout(id: String, goed: int) -> String:
	var s := Hits.spot(id + "_keuzes")
	for k in s.knoop.get_node("Rij").get_children():
		var laatste := str((k as Button).text).split(" ")[-1]
		if laatste.is_valid_int() and laatste.to_int() != goed:
			return "n" + laatste
	return ""

func _laatste_t() -> int:
	var sig: Array = State.s["signaal"]
	return int((sig[sig.size() - 1] as Dictionary)["t"])

## One turn: a sum on a strip, answered right after `denk` seconds, the turn
## itself `ms` long (cart rides and walks included).
func _beurt(id: String, denk: float, ms: int, goed := true) -> void:
	var keer: Array = []
	_kaart(id, "6 × 7 =", 42, keer)
	_t += denk
	_kies(id, "n42")
	State.tel(goed, ms)
	_weg(id)

## The card and its strip go, as a game closes them.
func _weg(id: String) -> void:
	for sid in [id + "_keuzes", id]:
		if Hits.spot(sid) != null:
			Hits.weg(sid)

# ------------------------------------------------------------------ meten

func test_een_strook_meet_de_denktijd() -> void:
	_op()
	var keer: Array = []
	_kaart("dt1", "37 + 37 =", 74, keer)
	gelijk(Ui.denktijd_aantal(), 0, "nog niets getimed")
	_t += 3.0
	waar(_kies("dt1", "n74"), "het goede antwoord is er")
	gelijk(keer, [74], "het antwoord kwam aan")
	gelijk(Ui.denktijd_aantal(), 1, "één antwoord getimed")
	# the turn took a minute (walks, a cart ride): the signal gets the 3 s
	State.tel(true, 60000)
	gelijk(_laatste_t(), 3000, "het signaal krijgt de denktijd, niet de beurt")
	gelijk(Ui.denktijd_aantal(), 0, "tel leegt de som")
	_af()

## F3: the card counts its time up to the RIGHT answer — the wrong tap's 2 s and
## the right one's 4 s, the pause between them not.  The old mean over the two
## taps (3000) made the turn with a miss look faster than 4 s of thinking.
func test_een_misser_maakt_de_kaart_niet_sneller() -> void:
	_op()
	var keer: Array = []
	var kaart = _kaart("dt2", "63 : 9 =", 7, keer)
	_t += 2.0
	var fout := _een_fout("dt2", 7)
	waar(not fout.is_empty(), "er is een fout antwoord")
	waar(_kies("dt2", fout), "fout getikt")
	waar(kaart.pauze, "de misser zet de strook even op slot")
	gelijk(Ui.denktijd_open("dt2"), 2000, "de fout telt mee voor de kaart")
	gelijk(Ui.denktijd_aantal(), 0, "nog geen goed antwoord: nog niets af")
	# the pause does not count: the strip opens again 5 s later ...
	_t += 5.0
	Ui._mis_vrij(kaart)
	# ... and the right answer comes 4 s after that
	_t += 4.0
	waar(_kies("dt2", "n7"), "goed getikt")
	gelijk(Ui.denktijd_aantal(), 1, "één kaart, goed beantwoord")
	gelijk(Ui.denktijd_open("dt2"), -1, "de kaart is af")
	State.tel(false, 30000)
	gelijk(_laatste_t(), 6000, "2 s + 4 s tot het goede antwoord, de pauze niet")
	gelijk(int((State.s["signaal"] as Array)[-1]["g"]), 0, "goed blijft wat het spel zegt")
	_af()

## F3: quick guessing never looks like quick thinking.  Three taps of 1 s (two
## wrong) take 3 s; one right answer after 2.5 s takes 2.5 s.  The old mean
## over taps gave the guesser 1000.
func test_raden_is_niet_sneller_dan_denken() -> void:
	_op()
	var keer: Array = []
	var kaart = _kaart("dtr1", "8 × 7 =", 56, keer)
	for i in 2:
		_t += 1.0
		waar(_kies("dtr1", _een_fout("dtr1", 56)), "fout %d" % (i + 1))
		_t += 3.0
		Ui._mis_vrij(kaart)
	_t += 1.0
	waar(_kies("dtr1", "n56"), "dan goed")
	State.tel(false, 9000)
	var gok := _laatste_t()
	gelijk(gok, 3000, "drie tikken van 1 s: 3 s")
	_weg("dtr1")
	_kaart("dtr2", "8 × 7 =", 56, keer)
	_t += 2.5
	waar(_kies("dtr2", "n56"), "meteen goed")
	State.tel(true, 9000)
	gelijk(_laatste_t(), 2500, "in één keer goed na 2,5 s")
	waar(gok > _laatste_t(), "de gokker is niet sneller dan wie nadenkt")
	_af()

## "pauzes/dutje eruit": a nap after the miss locks the strip; neither a tap
## while it sleeps nor the nap itself counts, the thinking after it does.
func test_het_dutje_telt_niet_mee() -> void:
	_op()
	var keer: Array = []
	var kaart = _kaart("dtd", "45 + 38 =", 83, keer)
	_t += 2.0
	waar(_kies("dtd", _een_fout("dtd", 83)), "fout")
	Ui._dutje_leg_op(kaart, "")
	_t += 8.0
	Ui.roep(func(_id, _k) -> void: pass, ["n83", kaart])
	gelijk(Ui.denktijd_open("dtd"), 2000, "een tik tijdens het dutje telt niet")
	Ui._mis_vrij(kaart)
	waar(kaart.pauze, "het dutje houdt de strook dicht")
	_t += 4.0
	Ui._dutje_einde()
	waar(not kaart.pauze, "wakker: de strook is open")
	_t += 3.0
	waar(_kies("dtd", "n83"), "goed na het dutje")
	State.tel(false, 40000)
	gelijk(_laatste_t(), 5000, "2 s voor het dutje + 3 s erna; 12 s slapen niet")
	_af()

func test_een_tik_op_een_dichte_strook_telt_niet() -> void:
	_op()
	var keer: Array = []
	var kaart = _kaart("dt3", "48 − 19 =", 29, keer)
	_t += 1.0
	_kies("dt3", _een_fout("dt3", 29))
	gelijk(Ui.denktijd_open("dt3"), 1000, "de fout telt voor de kaart")
	# while the miss pause runs the strip is shut; a tap that slips through
	# does nothing and is not an answer
	_t += 1.0
	Ui.roep(func(_id, _k) -> void: pass, ["n29", kaart])
	gelijk(Ui.denktijd_open("dt3"), 1000, "een tik in de pauze telt niet")
	gelijk(Ui.denktijd_aantal(), 0, "en niets is af")
	_af()

func test_zonder_strook_blijft_de_beurt() -> void:
	_op()
	# a graded manipulative only (the clock, the coins): no strip was timed
	State.tel(true, 12345)
	gelijk(_laatste_t(), 12345, "zonder denktijd de tijd van de beurt")
	State.tel(true, 90000)
	gelijk(_laatste_t(), 20000, "nog steeds tot 20000 begrensd")
	_af()

func test_een_woordkaart_telt_niet() -> void:
	_op()
	var gekozen: Array = []
	Ui.somkaart({"x": 20.0, "z": 20.0}, "", {
		"id": "dt4", "door": "test", "kamer": World.kamer_nu(),
		"regel": "🏨 Welke kamer kies je?",
		"keuzes": [
			{"id": "a", "icoon": "🛏️", "tekst": "kamer 1", "kort": "1",
				"kies": func(_k, _kaart) -> void: gekozen.append("a")},
			{"id": "b", "icoon": "🛏️", "tekst": "kamer 2", "kort": "2",
				"kies": func(_k, _kaart) -> void: gekozen.append("b")}]})
	Hits.plaats()
	_t += 2.0
	waar(_kies("dt4", "a"), "een kamer gekozen")
	gelijk(gekozen, ["a"], "de keuze kwam aan")
	gelijk(Ui.denktijd_aantal(), 0, "een keuze zonder som is geen rekenantwoord")
	gelijk(Ui.denktijd_open("dt4"), -1, "en wordt niet getimed")
	_af()

func test_eigen_keuzes_met_een_som_tellen() -> void:
	_op()
	var gekozen: Array = []
	Ui.somkaart({"x": 20.0, "z": 20.0}, "3 × 8 =", {
		"id": "dt5", "door": "test", "kamer": World.kamer_nu(),
		"regel": "🍪 Hoeveel koekjes zijn het?",
		"keuzes": [
			# a game says a right answer itself (`ctx.reken_goed()`)
			{"id": "k24", "icoon": "🍪", "tekst": "24", "kort": "24",
				"kies": func(_k, _kaart) -> void:
					gekozen.append(24)
					Reken.goed("test")},
			{"id": "k38", "icoon": "🍪", "tekst": "38", "kort": "38",
				"kies": func(_k, _kaart) -> void: gekozen.append(38)}]})
	Hits.plaats()
	_t += 5.0
	waar(_kies("dt5", "k38"), "een antwoord getikt")
	gelijk(Ui.denktijd_open("dt5"), 5000, "5 s, nog niet goed")
	# a second tap on the same card counts from the first, not from the opening
	_t += 1.5
	waar(_kies("dt5", "k24"), "nog een antwoord getikt")
	gelijk(gekozen, [38, 24], "beide keuzes kwamen aan")
	gelijk(Ui.denktijd_aantal(), 1, "goed: de kaart is af")
	State.tel(false, 40000)
	gelijk(_laatste_t(), 6500, "5 s + 1,5 s tot het goede antwoord")
	_af()

## In a game the turn is the game and its start count: its cards add up, and a
## new start (another task card, the game bar) drops what the old turn had.
func test_een_andere_beurt_telt_niet_mee() -> void:
	_op()
	Games._actief = "t_denk"
	var keer: Array = []
	_kaart("dt6", "56 + 27 =", 83, keer, "t_denk")
	_t += 2.0
	_kies("dt6", "n83")
	_kaart("dt6b", "6 × 8 =", 48, keer, "t_denk")
	_t += 4.0
	_kies("dt6b", "n48")
	gelijk(Ui.denktijd_aantal(), 2, "twee kaarten in deze beurt")
	State.tel(true, 15000)
	gelijk(_laatste_t(), 3000, "het gemiddelde over de kaarten: (2 s + 4 s) / 2")
	_kaart("dt6c", "56 + 27 =", 83, keer, "t_denk")
	_t += 2.0
	_kies("dt6c", "n83")
	gelijk(Ui.denktijd_aantal(), 1, "getimed")
	Games._beurt += 1
	gelijk(Ui.denktijd_aantal(), 0, "de vorige beurt telt niet meer")
	State.tel(true, 15000)
	Games._beurt -= 1
	gelijk(_laatste_t(), 15000, "de nieuwe beurt houdt zijn eigen ms")
	_af()

# ------------------------------------------- buiten een spel (review kern F2)

## The Rekenwacht's quick sum: three quick wrong taps, then the child walks
## away.  Before, those 1 s taps stayed in the sum and the NEXT hotel sum
## (9 s, the check-in) got `t = (1 + 1 + 1 + 9) / 4 = 3000`.  Now the card took
## its time with it.
func test_een_verlaten_som_telt_later_niet() -> void:
	_op()
	var keer: Array = []
	var snel = _kaart("dtv", "7 + 8 =", 15, keer)
	for i in 3:
		_t += 1.0
		waar(_kies("dtv", _een_fout("dtv", 15)), "snel fout %d" % (i + 1))
		Ui._mis_vrij(snel)
	gelijk(Ui.denktijd_open("dtv"), 3000, "drie keer 1 s")
	_weg("dtv")
	gelijk(Ui.denktijd_open("dtv"), -1, "kaart weg zonder antwoord: de tijd is weg")
	_kaart("dtc", "4 + 5 =", 9, keer)
	_t += 9.0
	waar(_kies("dtc", "n9"), "de volgende som, na 9 s goed")
	State.tel(true, 30000)
	gelijk(_laatste_t(), 9000, "alleen de eigen 9 s")
	_af()

## Outside a game a time counts only on the tap that answered it: the hotel
## calls `tel` right there.  A right answer whose time nobody took (the quick
## sum does not feed the signal) is not averaged into a later sum.
func test_buiten_een_spel_telt_alleen_de_eigen_tik() -> void:
	_op()
	var keer: Array = []
	_kaart("dts", "7 + 8 =", 15, keer)
	_t += 2.0
	waar(_kies("dts", "n15"), "goed, maar niemand roept tel")
	_weg("dts")
	# a later turn without a strip (a drag): its own ms
	Reken.tik("reken", "sleep")
	State.tel(true, 15000)
	gelijk(_laatste_t(), 15000, "de 2 s van de snelle som tellen hier niet")
	_af()

## A right drop or coin after a wrong strip tap does not answer the strip: the
## strip's time stays open, the drop's turn keeps its own ms.
func test_een_goede_sleep_beantwoordt_de_strook_niet() -> void:
	_op()
	var keer: Array = []
	var kaart = _kaart("dtg", "9 × 6 =", 54, keer)
	_t += 1.0
	waar(_kies("dtg", _een_fout("dtg", 54)), "fout op de strook")
	Ui._mis_vrij(kaart)
	Reken.tik("reken", "sleep")
	Reken.goed("sleep")
	gelijk(Ui.denktijd_aantal(), 0, "de strook is niet beantwoord")
	gelijk(Ui.denktijd_open("dtg"), 1000, "zijn tijd loopt nog")
	State.tel(true, 12345)
	gelijk(_laatste_t(), 12345, "de sleep houdt zijn eigen ms")
	_af()

## A game that draws the same card again (same id, same question) keeps the
## time the question has gathered.
func test_dezelfde_kaart_opnieuw_houdt_zijn_tijd() -> void:
	_op()
	var keer: Array = []
	var kaart = _kaart("dtk", "72 : 8 =", 9, keer)
	_t += 2.0
	waar(_kies("dtk", _een_fout("dtk", 9)), "fout")
	Ui._mis_vrij(kaart)
	_kaart("dtk", "72 : 8 =", 9, keer)
	gelijk(Ui.denktijd_open("dtk"), 2000, "opnieuw getekend: de 2 s blijven")
	_t += 3.0
	waar(_kies("dtk", "n9"), "goed")
	State.tel(false, 30000)
	gelijk(_laatste_t(), 5000, "2 s + 3 s")
	_af()

## A game that calls `tel` on the answering tap BEFORE it says "right" (the
## laundry's groep-3 strip) still gets that card's time.
func test_tel_voor_reken_goed_telt_de_tik_van_nu() -> void:
	_op()
	var gekozen: Array = []
	Ui.somkaart({"x": 20.0, "z": 20.0}, "3 × 8 =", {
		"id": "dtw", "door": "test", "kamer": World.kamer_nu(),
		"regel": "🍪 Hoeveel koekjes zijn het?",
		"keuzes": [
			{"id": "k24", "icoon": "🍪", "tekst": "24", "kort": "24",
				"kies": func(_k, _kaart) -> void:
					State.tel(true, 40000)
					gekozen.append(_laatste_t())
					Reken.goed("test")},
			{"id": "k30", "icoon": "🍪", "tekst": "30", "kort": "30",
				"kies": func(_k, _kaart) -> void: pass}]})
	Hits.plaats()
	_t += 4.0
	waar(_kies("dtw", "k24"), "goed getikt")
	gelijk(gekozen, [4000], "tel kreeg de 4 s van deze tik")
	gelijk(Ui.denktijd_aantal(), 0, "en niets blijft liggen voor een volgende som")
	_af()

# ------------------------------------------------------------ het signaal

## The band per N: N = 2, 5 and 8, six long turns (40 s, the voerkar with its
## cart rides) with answers in 4 s.  Before: the turn time, clamped to 20000,
## never under 7000 — no promotion, band 5 out of reach even at N = 8.  Now
## `kunnen` 3 → 4, so N = 8 plays band 5; N = 2 and 5 stay at their ceiling 4.
func test_lange_beurten_kort_denken_per_n() -> void:
	for geval in [[2, 4], [5, 4], [8, 5]]:
		_op()
		var n: int = geval[0]
		_gasten(n)
		State.herbereken()
		gelijk(State.band(), 4, "N = %d: band 4 aan het begin" % n)
		for i in 6:
			_beurt("dtn%d_%d" % [n, i], 4.0, 40000)
		gelijk(State.s["kunnen"], 4, "N = %d: zes keer goed in 4 s → kunnen 4" % n)
		gelijk(State.band(), geval[1], "N = %d: band %d" % [n, geval[1]])
		_af()

func test_de_oude_regel_kwam_er_nooit() -> void:
	_op()
	_gasten(8)
	# the same six turns WITHOUT a timed strip (a manipulative-only game): the
	# whole turn counts, and 40 s is far over 7 s
	for i in 6:
		State.tel(true, 40000)
	gelijk(State.s["kunnen"], 3, "40 s per beurt: geen promotie")
	gelijk(State.band(), 4, "N = 8 blijft band 4")
	_af()

## F3 in the signal: the time criterion is the mean of the turns right the
## first time.  Eight right turns of 7.5 s and two quick wrong ones (1 s): the
## old mean over all ten (6200) promoted; the eight alone never would.
func test_snelle_fouten_trekken_het_gemiddelde_niet_omlaag() -> void:
	_op()
	_gasten(8)
	State.tel(false, 1000)
	State.tel(false, 1000)
	for i in 8:
		State.tel(true, 7500)
	gelijk(State.s["kunnen"], 3, "8 × 7,5 s goed + 2 × 1 s fout: geen promotie")
	State.s["signaal"] = []
	# the other way round: slow wrong turns do not hold back quick right ones
	State.tel(false, 15000)
	State.tel(false, 15000)
	for i in 8:
		State.tel(true, 6000)
	gelijk(State.s["kunnen"], 4, "8 × 6 s goed + 2 × 15 s fout: promotie")
	_af()

func test_de_grens_blijft_zeven_seconden() -> void:
	_op()
	_gasten(8)
	for i in 6:
		_beurt("dtg7_%d" % i, 7.0, 9000)
	gelijk(State.s["kunnen"], 3, "precies 7000 ms is niet onder 7000")
	State.s["signaal"] = []
	for i in 6:
		_beurt("dtg6_%d" % i, 6.9, 9000)
	gelijk(State.s["kunnen"], 4, "6900 ms promoveert")
	gelijk(State.band(), 5, "N = 8, kunnen 4: band 5")
	_af()

func test_band_5_naar_beneden_blijft_de_nauwkeurigheid() -> void:
	_op()
	_gasten(8)
	State.s["kunnen"] = 4
	State.herbereken()
	gelijk(State.band(), 5, "band 5 aan het begin")
	# quick but wrong: speed never keeps a child in band 5
	for i in 6:
		_beurt("dtz%d" % i, 2.0, 30000, false)
	gelijk(State.s["kunnen"], 3, "zes keer fout → kunnen 3")
	gelijk(State.band(), 4, "terug naar band 4, nooit eronder")
	_af()

## R2: a turn already stored in a game's drawer is not touched by the signal —
## the open question comes back with its own N, band and day.
func test_een_bewaarde_beurt_blijft_gelijk() -> void:
	_op()
	_gasten(8)
	var lade: Dictionary = State.spel_data("t_denktijd")
	lade["beurt"] = {"n": 8, "band": 4, "dag": 3, "goed": 42, "fouten": 1}
	var kopie: Dictionary = (lade["beurt"] as Dictionary).duplicate(true)
	for i in 6:
		_beurt("dtr%d" % i, 3.0, 50000)
	gelijk(State.band(), 5, "de volgende beurt mag band 5")
	gelijk(State.spel_data("t_denktijd").get("beurt", {}), kopie,
		"de bewaarde vraag is onveranderd (band 4, dag 3, 42)")
	_af()
