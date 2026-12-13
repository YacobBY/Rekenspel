extends Proef
## The prikbord's day menu (2026-12-13; design `tmp/golf3/review/geheel.md` §2,
## approved by the owner with "maak het af"): the hotel's own cards and the
## animals' wishes keep their place, the other places go to the game chips in
## the order of today's menu — never played > longest unplayed > a learning
## line not played yesterday > a room not played in yesterday, the last tie by
## a lot per day — and never two chips of one learning line at once.  The menu
## is ranked once a day and kept in the save, so playing and reloading leave
## the board as it is.  `ctx.taak_klaar` writes `State.s.gespeeld[id] = dag`.
##
## Every test runs on the REAL registry (all games), in a hotel whose bowls are
## full so the `🍪 Vul de voerkar` card does not take a place it is not about.

func _voor() -> void:
	Rooms.herstel()
	State.nieuw_spel()
	State.start_gekozen()
	Econ.rekening_stop()
	State.s["taken"] = []
	Hotel.bord_dicht()

func _af() -> void:
	State.s["taken"] = []
	Rooms.herstel()

## `n` guests from the pool, each in a real bed (a bed is put down where the
## base rooms have too few), all of them wanting to eat — no wish chips.
func _gasten(n: int) -> Array:
	var pool := State.gasten_pool()
	var bedden := State.alle_bedden()
	var poging := 0
	while bedden.size() < n and poging < 16:
		var k := str(State.slaapkamers()[poging % State.slaapkamers().size()])
		var p := State.bed_plek(k)
		if not p.is_empty():
			Rooms.meubel_zet(k, "bed", float(p["x"]), float(p["z"]))
		bedden = State.alle_bedden()
		poging += 1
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
	State.s["wachtlijst"] = pool.slice(uit.size())
	State.s["munten"] = 20
	for b in Hotel.alle_bakken():
		World.zet_bak(str(b["kamer"]), str(b["slot"]), 4)
	return uit

func _bord(dag: int) -> Array:
	State.s["dag"] = dag
	State.s["taken"] = []
	return Hotel.bouw_taken(true)

static func _ids(taken: Array) -> Array:
	var uit := []
	for q in taken:
		uit.append(str(q["id"]))
	return uit

# ----------------------------------------------------------- de leerlijnen

## One central table: every real game has its own line in it, every line the
## table names is a real one, and an unknown id gets the standard line.
func test_elk_spel_heeft_een_leerlijn() -> void:
	for id in Games.lijst():
		if id == "_voorbeeld" or id == "paskamer":      # a stub; no maths, no card
			continue
		waar(HotelLeerlijnen.LIJN.has(id), "%s staat in de tabel" % id)
		waar(HotelLeerlijnen.van(id) != HotelLeerlijnen.STANDAARD,
			"%s heeft een echte leerlijn" % id)
	for id in HotelLeerlijnen.LIJN.keys():
		waar(Games.lijst().has(str(id)), "%s in de tabel is een echt spel" % id)
	gelijk(HotelLeerlijnen.van("bestaat_niet"), HotelLeerlijnen.STANDAARD,
		"een onbekend spel krijgt de standaard-leerlijn")
	gelijk(HotelLeerlijnen.van(""), HotelLeerlijnen.STANDAARD, "ook een lege id")
	waar(HotelLeerlijnen.alle().size() >= 10, "minstens tien leerlijnen")
	for lijn in ["tafels", "delen", "geld", "klok", "meten", "plus-min",
			"getallenlijn", "breuken", "patronen", "ruimte"]:
		waar(HotelLeerlijnen.alle().has(lijn), "de leerlijn %s bestaat" % lijn)
	# the hotel's own cards have no game and so no line
	gelijk(HotelPrikbord.leerlijn({"id": "voer", "spel": ""}), "", "voer: geen leerlijn")
	gelijk(HotelPrikbord.leerlijn({"id": "bad", "spel": "tobbe"}), "delen",
		"een wens draagt de lijn van zijn spel")

# ---------------------------------------------------------- de rangschikking

## The four weights in their order, each one proved where the ones above it tie,
## over many days so the lot never decides it by chance.
func test_rangschik_weegt_in_volgorde() -> void:
	var kamers := {"hinkel": "tuin", "wip": "speelzaal", "taart": "bakkerij",
		"recept": "bakkerij", "sleutels": "receptie", "was": "wasserij",
		"weeg": "kas"}
	for dag in range(5, 65):
		# 1. never played before played, however long ago
		var rij := HotelPrikbord.rangschik(["hinkel", "wip"], dag, {"hinkel": 1}, kamers)
		gelijk(rij, ["wip", "hinkel"], "dag %d: nooit gespeeld eerst" % dag)
		# 2. the longest unplayed first
		rij = HotelPrikbord.rangschik(["wip", "hinkel"], dag,
			{"hinkel": 2, "wip": 3}, kamers)
		gelijk(rij, ["hinkel", "wip"], "dag %d: langst niet gespeeld eerst" % dag)
		# 3. same day: a line nobody played yesterday first (sleutels, yesterday,
		#    is getallenlijn like hinkel; taart is breuken)
		rij = HotelPrikbord.rangschik(["hinkel", "taart"], dag,
			{"hinkel": 1, "taart": 1, "sleutels": dag - 1}, kamers)
		gelijk(rij, ["taart", "hinkel"], "dag %d: een andere leerlijn dan gisteren" % dag)
		# 4. same day, both lines fresh: a room nobody played in yesterday first
		#    (was was played yesterday, in the wasserij; we put taart there too)
		var k2 := kamers.duplicate()
		k2["taart"] = "wasserij"
		rij = HotelPrikbord.rangschik(["taart", "recept"], dag,
			{"taart": 1, "recept": 1, "was": dag - 1}, k2)
		gelijk(rij, ["recept", "taart"], "dag %d: een andere kamer dan gisteren" % dag)
		# and played today (before the menu was ranked) counts as the newest
		rij = HotelPrikbord.rangschik(["weeg", "wip"], dag, {"weeg": dag, "wip": dag - 1},
			kamers)
		gelijk(rij, ["wip", "weeg"], "dag %d: vandaag gespeeld komt achteraan" % dag)

## The last tie is a lot per day: the same day always gives the same row, and
## over sixty days every game of an equal row comes first now and then.
func test_het_lot_is_vast_per_dag_en_eerlijk() -> void:
	var ids := ["hinkel", "wip", "taart", "recept", "was", "weeg"]
	var eerst := {}
	var rijen := {}
	for dag in range(1, 61):
		var rij := HotelPrikbord.rangschik(ids, dag, {}, {})
		gelijk(HotelPrikbord.rangschik(ids, dag, {}, {}), rij, "dag %d: dezelfde rij" % dag)
		var anders := ids.duplicate()
		anders.reverse()
		gelijk(HotelPrikbord.rangschik(anders, dag, {}, {}), rij,
			"dag %d: de volgorde van de registry doet er niet toe" % dag)
		eerst[rij[0]] = int(eerst.get(rij[0], 0)) + 1
		rijen[str(rij)] = 1
	for id in ids:
		var keer := int(eerst.get(id, 0))
		waar(keer >= 4 and keer <= 18, "%s staat %d van de 60 dagen vooraan" % [id, keer])
	waar(rijen.size() >= 40, "%d verschillende rijen in 60 dagen" % rijen.size())

# ---------------------------------------------------------------- het bord

## Never two chips of one learning line, on any day, for every hotel size; and
## a child who plays what the board offers meets every chip.
func test_het_bord_toont_nooit_twee_dezelfde_leerlijn() -> void:
	for n in range(1, 9):
		_voor()
		_gasten(n)
		var alle := {}
		for q in Hotel.spel_taken():
			alle[str(q["spel"])] = 1
		var gezien := {}
		var dagen := 0
		for dag in range(1, 31):
			var taken := _bord(dag)
			waar(taken.size() <= HotelPrikbord.PLEKKEN, "N %d dag %d: hooguit drie" % [n, dag])
			var lijnen := {}
			for q in taken:
				var lijn := HotelPrikbord.leerlijn(q)
				if lijn.is_empty():
					continue
				waar(not lijnen.has(lijn), "N %d dag %d: %s maar één keer (%s)"
					% [n, dag, lijn, str(_ids(taken))])
				lijnen[lijn] = 1
				gezien[str(q["spel"])] = 1
				State.zet_gespeeld(str(q["spel"]))
			if gezien.size() < alle.size():
				dagen = dag
		waar(gezien.size() == alle.size(),
			"N %d: elk spel kwam aan de beurt (%d van %d)" % [n, gezien.size(), alle.size()])
		if n == 8:
			# no bell card in a full hotel: three chips a day
			waar(dagen <= 16, "N 8: alles gezien binnen %d dagen" % dagen)
	_af()

## A game never played comes first, whatever the lot says.
func test_nooit_gespeeld_komt_eerst() -> void:
	_voor()
	_gasten(8)
	for q in Hotel.spel_taken():
		State.s["gespeeld"][str(q["spel"])] = 3
	State.s["gespeeld"].erase("taart")
	var taken := _bord(10)
	gelijk(str(taken[0]["spel"]) if not taken.is_empty() else "", "taart",
		"de taart is nooit gespeeld en hangt vooraan")
	_af()

## The board is ranked once a day: playing one of its games and reloading the
## hotel leave the same cards — the played one with its tick — and tomorrow
## the board moves on.
func test_spelen_en_herladen_houden_het_bord_vast() -> void:
	_voor()
	_gasten(8)
	var taken := _bord(4)
	var ids := _ids(taken)
	gelijk(ids.size(), 3, "drie kaartjes")
	var eerste := str(taken[0]["spel"])
	State.zet_gespeeld(eerste)
	Hotel.taak_af(eerste)
	gelijk(_ids(Hotel.bouw_taken(true)), ids, "na het spelen hangt hetzelfde bord")
	waar(State.bewaar(), "bewaar()")
	State.s = State.standaard()
	waar(State.lees(), "lees()")
	gelijk(int(State.s["gespeeld"][eerste]), 4, "de speeldag overleeft het herladen")
	gelijk(typeof(State.s["gespeeld"][eerste]), TYPE_INT, "als geheel getal")
	gelijk(int(State.s["dagmenu"]["dag"]), 4, "het menu van vandaag ook")
	var weer := Hotel.bouw_taken(true)
	gelijk(_ids(weer), ids, "na het herladen hangt hetzelfde bord")
	gelijk(bool(weer[0].get("klaar", false)), true, "met het vinkje van vandaag")
	State.s["taken"] = []
	State.s["dagmenu"] = null        # a reload of a save that had no menu yet
	gelijk(_ids(Hotel.bouw_taken(true)).has(eerste), false,
		"zonder menu is het gespeelde spel achteraan (het menu is dus nodig)")
	var morgen := _ids(_bord(5))
	waar(not morgen.has(eerste), "morgen hangt het gespeelde spel er niet")
	_af()

## The hotel's own cards and the animals' wishes keep their priority; the
## ordinary chip after them never repeats the line of a wish.
func test_wens_en_zorg_houden_voorrang() -> void:
	_voor()
	var gasten := _gasten(8)
	gasten[0]["behoefte"] = "bad"
	for b in Hotel.alle_bakken():
		World.zet_bak(str(b["kamer"]), str(b["slot"]), 0)
	for dag in range(1, 21):
		var taken := _bord(dag)
		var ids := _ids(taken)
		gelijk(ids.slice(0, 2), ["voer", "bad"], "dag %d: eerst voer, dan de wens" % dag)
		gelijk(ids.size(), 3, "dag %d: en één spel erbij" % dag)
		if ids.size() == 3:
			waar(HotelPrikbord.leerlijn(taken[2]) != "delen",
				"dag %d: niet nog een deelspel naast de tobbe (%s)" % [dag, ids[2]])
	# the menu's best chip is a sharing game: it is passed over, the next one
	# of another line takes the place, and the wish stays where it was
	for id in Games.lijst():
		State.s["gespeeld"][id] = 3
	State.s["gespeeld"].erase("trommel")
	State.s["dagmenu"] = null
	var taken := _bord(30)
	gelijk(str(State.s["dagmenu"]["rij"][0]), "trommel", "de trommel staat bovenaan het menu")
	var ids := _ids(taken)
	gelijk(ids.slice(0, 2), ["voer", "bad"], "de wens houdt zijn plek")
	waar(not ids.has("trommel"), "maar de trommel (delen) hangt niet naast de tobbe")
	gelijk(ids.size(), 3, "een spel van een andere lijn neemt de plek")
	_af()

# ---------------------------------------------------------- de opslag

## `ctx.taak_klaar` writes the day, with or without a star.
func test_taak_klaar_schrijft_de_speeldag() -> void:
	_voor()
	gelijk(State.gespeeld_op("hinkel"), 0, "nog nooit gespeeld")
	State.s["dag"] = 7
	var ctx := SpelCtx.new("hinkel", Games.definitie("hinkel"))
	ctx.taak_klaar("hinkel", {"sterren": 1})
	gelijk(State.gespeeld_op("hinkel"), 7, "gespeeld op dag 7")
	State.s["dag"] = 9
	var ctx2 := SpelCtx.new("wip", Games.definitie("wip"))
	ctx2.taak_klaar("wip", {"sterren": 0})
	gelijk(State.gespeeld_op("wip"), 9, "ook een beurt zonder ster telt")
	gelijk(State.gespeeld_op("hinkel"), 7, "de andere blijft staan")
	_af()

## `ontleed()` takes the new fields: day numbers as ints, a hand-edited value
## dropped, an old hotel learning from its star drawer, a broken menu back to
## null — and a `gespeeld` that is not a drawer at all refused, like `spel`.
func test_ontleed_kent_gespeeld_en_het_dagmenu() -> void:
	_voor()
	var s := State.standaard()
	s["dag"] = 6
	s["gespeeld"] = {"hinkel": 3.0, "wip": "gisteren", "taart": 0}
	s["gezien"] = {"ster_band": 5, "ster_hinkel": 2, "uitleg_bed": 1}
	s["dagmenu"] = {"dag": 6.0, "rij": ["wip", "band"]}
	var uit := State.ontleed(JSON.stringify({"v": State.VERSIE, "s": s}))
	waar(not uit.is_empty(), "de opslag wordt gelezen")
	if uit.is_empty():
		return
	gelijk(uit["gespeeld"], {"hinkel": 3, "band": 5},
		"hele dagen; een kapotte waarde weg; de sterdag telt mee")
	gelijk(typeof(uit["gespeeld"]["hinkel"]), TYPE_INT, "als geheel getal")
	gelijk(uit["dagmenu"], {"dag": 6, "rij": ["wip", "band"]}, "het menu van vandaag")
	gelijk(typeof(uit["dagmenu"]["dag"]), TYPE_INT, "de dag als geheel getal")
	s["dagmenu"] = {"dag": 6, "rij": [1, 2]}
	uit = State.ontleed(JSON.stringify({"v": State.VERSIE, "s": s}))
	gelijk(uit.get("dagmenu", "x"), null, "een kapot menu wordt null")
	s["dagmenu"] = "kapot"
	uit = State.ontleed(JSON.stringify({"v": State.VERSIE, "s": s}))
	waar(not uit.is_empty(), "en het hotel leest gewoon")
	s["gespeeld"] = ["hinkel"]
	gelijk(State.ontleed(JSON.stringify({"v": State.VERSIE, "s": s})), {},
		"een gespeeld dat geen laatje is: geen hotel")
	uit = State.ontleed('{"v": 1, "s": {"dag": 3}}')
	gelijk(uit.get("gespeeld", "x"), {}, "een oude opslag: nog niets gespeeld")
	gelijk(uit.get("dagmenu", "x"), null, "en nog geen menu")
	_af()
