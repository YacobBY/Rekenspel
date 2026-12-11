extends Proef
## De denktijd (ANALYSIS.md §4c, world.md §3.9, 2026-12-11): the adaptive signal
## measures how long the child THINKS about a sum, not how long the turn took.
## `Ui` times every tap on a maths strip from the moment the strip opened
## (`Ui.OPEN_META`, the dutje's clock) — right or wrong — and `State.tel(goed,
## ms)` takes the mean of the turn; without a timed answer it keeps `ms` (the
## games whose maths is a graded manipulative).  Promotion still needs a mean
## under 7000 ms over at least six items: a voerkar turn of 40 s with answers of
## 4 s now promotes, where the whole turn (clamped to 20000) never did.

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
func _kaart(id: String, som: String, goed: int, keer: Array):
	var o := {
		"id": id, "door": "test", "kamer": World.kamer_nu(), "goed": goed, "max": 3,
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

func test_fout_en_goed_tellen_allebei() -> void:
	_op()
	var keer: Array = []
	var kaart = _kaart("dt2", "63 : 9 =", 7, keer)
	_t += 2.0
	var fout := _een_fout("dt2", 7)
	waar(not fout.is_empty(), "er is een fout antwoord")
	waar(_kies("dt2", fout), "fout getikt")
	waar(kaart.pauze, "de misser zet de strook even op slot")
	# the pause does not count: the strip opens again 5 s later ...
	_t += 5.0
	Ui._mis_vrij(kaart)
	# ... and the right answer comes 4 s after that
	_t += 4.0
	waar(_kies("dt2", "n7"), "goed getikt")
	gelijk(Ui.denktijd_aantal(), 2, "fout en goed: twee antwoorden")
	State.tel(false, 30000)
	gelijk(_laatste_t(), 3000, "het gemiddelde van 2 s en 4 s")
	gelijk(int((State.s["signaal"] as Array)[-1]["g"]), 0, "goed blijft wat het spel zegt")
	_af()

func test_een_tik_op_een_dichte_strook_telt_niet() -> void:
	_op()
	var keer: Array = []
	var kaart = _kaart("dt3", "48 − 19 =", 29, keer)
	_t += 1.0
	_kies("dt3", _een_fout("dt3", 29))
	gelijk(Ui.denktijd_aantal(), 1, "de fout telt")
	# while the miss pause runs the strip is shut; a tap that slips through
	# does nothing and is not an answer
	_t += 1.0
	Ui.roep(func(_id, _k) -> void: pass, ["n29", kaart])
	gelijk(Ui.denktijd_aantal(), 1, "een tik in de pauze telt niet")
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
	_af()

func test_eigen_keuzes_met_een_som_tellen() -> void:
	_op()
	var gekozen: Array = []
	Ui.somkaart({"x": 20.0, "z": 20.0}, "3 × 8 =", {
		"id": "dt5", "door": "test", "kamer": World.kamer_nu(),
		"regel": "🍪 Hoeveel koekjes zijn het?",
		"keuzes": [
			{"id": "k24", "icoon": "🍪", "tekst": "24", "kort": "24",
				"kies": func(_k, _kaart) -> void: gekozen.append(24)},
			{"id": "k38", "icoon": "🍪", "tekst": "38", "kort": "38",
				"kies": func(_k, _kaart) -> void: gekozen.append(38)}]})
	Hits.plaats()
	_t += 5.0
	waar(_kies("dt5", "k38"), "een antwoord getikt")
	# a second tap on the same card counts from the first, not from the opening
	_t += 1.5
	waar(_kies("dt5", "k24"), "nog een antwoord getikt")
	gelijk(gekozen, [38, 24], "beide keuzes kwamen aan")
	State.tel(false, 40000)
	gelijk(_laatste_t(), 3250, "het gemiddelde van 5 s en 1,5 s")
	_af()

func test_een_andere_beurt_telt_niet_mee() -> void:
	_op()
	var keer: Array = []
	_kaart("dt6", "56 + 27 =", 83, keer)
	_t += 2.0
	_kies("dt6", "n83")
	gelijk(Ui.denktijd_aantal(), 1, "getimed")
	# a new game start (another task card, the game bar) ends that turn
	Games._beurt += 1
	gelijk(Ui.denktijd_aantal(), 0, "de vorige beurt telt niet meer")
	State.tel(true, 15000)
	Games._beurt -= 1
	gelijk(_laatste_t(), 15000, "de nieuwe beurt houdt zijn eigen ms")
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
