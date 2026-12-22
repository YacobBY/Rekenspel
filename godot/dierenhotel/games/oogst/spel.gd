extends MiniGame
## oogst — "Aardbeien plukken" (games-c.md §2).
##
## In de kas staat de pluktafel met tien plekken voor bakjes van tien.  Er
## staan volle bakjes en één open bakje; het kind telt hoeveel aardbeien er
## liggen (tientallen en eenheden), rekent uit hoeveel er nog bij moeten
## (splitsen tot 10, aanvullen tot het tiental of tot 100), en daarna plukt de
## gast van de beurt ze zelf uit de aardbeienbak: één per stap, en in groep 5 na
## het volle bakje een heel bakje per stap — "via de tien" om naar honderd te
## komen.  De gast van de beurt staat naast de tafel en eet mee.
##
## Rekenen eerst (PLAN.md R1): de telvraag staat er meteen, het plukken komt pas
## na de twee sommen (R2/R3).  Sinds golf 2 (eigenaar: "rekenen moet minstens
## 50% van de interactie zijn") plukt de gast vanzelf: de 1 … 50 tikken op de
## bak waren spel zonder getal, en de kaart verklapte hoeveel er nog moesten
## ("Pluk er nog %d").  Elke tik van het kind is nu een antwoord.
## Een misser kost niets en helpt ook niet
## (HOTEL.md §9, S5; eigenaar 2026-09-24: "geef geen hulp na fouten"): de
## centrale strook van `Ui` maakt de plukker sip, doet de pauze en zet dezelfde
## vier keuzes terug, en verder verschijnt er niets — geen telrij, geen bleek
## getal op de tafel, geen bleke aardbeien in het bakje.
##
## De getallen komen uit `beurt.gd` (eigen gezaaide generator, `core/sommen.gd`
## blijft bevroren); de tafel met haar bakjes is één model (`modellen.gd`).

const KAMER := "kas"
const Modellen := preload("res://games/oogst/modellen.gd")
const Beurt := preload("res://games/oogst/beurt.gd")

const TAFEL_ID := "og_tafel"
const RUST_TAFEL := "rust_og_tafel"
## The strawberry planter (fixed decor of the kas): the berries come from it,
## and the entry button is anchored to it.
const BAK := "aardbeienbakz"
const BAK_X := 7
const BAK_Z := 38
const KAART_ID := "og_som"
const STROOK_ID := "og_som_keuzes"
const LEKKER_ID := "og_lekker"
const LEEG_ID := "og_leeg"

## The table in front of the planter, and the guest of the turn beside it, on
## the terracotta path (the guest may never stand in front of the punnets).
const TAFEL_X := 30
const TAFEL_Z := 38
const GAST_X := 64.0
const GAST_Z := 32.0
## ... but on an upright phone (`Ui.staand`) the table is the big one
## (`Modellen.GROOT`), a little further from the planter, and the guest stands
## in front of its right corner: beside it there is no width left.
const TAFEL_STAAND := Vector2(40, 45)
const GAST_STAAND := Vector2(92, 60)
## The resting table (world.md §5.1): five empty punnets waiting in the left
## column, so the entry hangs on something that says "strawberries go here".
const RUST_BAKJES := [0, 0, 0, 0, 0]

const KAART_HOOG := 26.0     ## the card's aim over the table (when it floats)
const LEKKER_HOOG := 44.0

const SOM_S := 0.6           ## a right answer, then the next card this much later
const PLUK_S := 0.2          ## the guest picks one step (a berry, a punnet) this often
const PLUK_EERST := 0.6      ## ... and starts this long after the picking card lands
const AF_S := 3.4            ## the end card is readable this long before it closes
const LEEG_S := 1.8
const BLIJF_S := 1.5         ## how often the guest of the turn is kept at his spot

## The turn.  Lives in `ctx.data()["stand"]`; every number is read back through
## `int()`, because JSON hands them back as floats.
var S: Dictionary = {}
## The table of today — purely a function of N, band, day, rule and the turn's
## number on that day (`Beurt.opzet`), so it is recomputed at every start and
## never saved.
var O: Dictionary = {}
var _kaart = null            ## Ui.Kaart
var _kaart_stap := ""        ## the step the card on screen was built for
var _t0 := 0
var _staand := false         ## drawn for an upright phone (`_houd_bij_de_tafel`)
var _plukt := false          ## the guest is picking (`_pluk_vanzelf`)

# ------------------------------------------------------------- aanmelding

func definitie() -> Dictionary:
	# None of these may touch `self`: the registry reads `definitie()` from a
	# throwaway instance and frees it again (architecture.md §6.1).
	return {
		"naam": "Aardbeien plukken",
		"kamer": KAMER,
		"stub": false,
		# an upright phone stands closer to the table: the punnets are counted
		"dichtbij": {"van": Vector2(20, 33), "tot": Vector2(86, 71), "hoog": 25},
		# The table only exists as a resting prop (and during a turn), so the
		# entry is anchored to the planter, the nearest FIXED piece, and slid onto
		# the table; while the resting table stands it hangs ON it.
		"hotspot": {"obj": BAK, "dx": TAFEL_X - BAK_X, "dz": TAFEL_Z - BAK_Z,
			"icoon": Beurt.ICOON, "label": "Plukken", "hoog": 14, "rust": RUST_TAFEL},
		"modellen": Modellen.tabel(),
		"rust": [{"id": RUST_TAFEL, "model": "oogst_tafel", "x": float(TAFEL_X),
			"z": float(TAFEL_Z), "params": {"b": RUST_BAKJES}}],
		"unlock": func(n: int, _band: int) -> bool: return n >= 1,
		"taak": {"id": "oogst", "icoon": Beurt.ICOON, "tekst": "Pluk de aardbeien",
			"kamer": KAMER, "prio": 6},
	}

# ------------------------------------------------------------ start / stop

func start(_c: SpelCtx) -> void:
	for naam in Modellen.tabel():
		if not Art.heeft_model(naam):
			Art.registreer_model(naam, Modellen.tabel()[naam])
	var kies := _kandidaten()
	if kies.is_empty():
		_meld_leeg()
		return
	var d := ctx.data()
	var n: int = ctx.state.n_gasten()
	var band: int = ctx.state.band()
	var dag := int(ctx.state.s["dag"])
	var oud = d.get("stand", null)
	S = _normaliseer((oud as Dictionary).duplicate(true)) if typeof(oud) == TYPE_DICTIONARY else {}
	var g: Dictionary = {}
	if not S.is_empty():
		g = ctx.state.gast_van(str(S.get("gast", "")))
	# The animal the child picked on the game bar picks the berries, if he may
	# (world.md §5.8); a turn of another animal is simply not finished.
	var wil := ctx.voorkeur(spelers())
	# Resume only when the saved turn is still THIS turn (games-c.md §2.10) —
	# and the turn of the picked animal: another one's is dropped (`weg`).
	# An open question that was missed comes back UNCHANGED (wave 2, R2): after
	# a new day, another N or band, an animal switch — the table of the turn is
	# rebuilt from the turn's own N, band and day, only the picker may change.
	var vast := open_misser(S)
	var hervat := vast or not (S.is_empty() or g.is_empty() or int(S["dag"]) != dag
			or int(S["N"]) != n or int(S["band"]) != band or _stap() == "af")
	var weg := ""
	if hervat and not wil.is_empty() and wil != _gast_id():
		weg = _gast_id()
		if vast:
			S["gast"] = wil
		else:
			hervat = false
	elif vast and g.is_empty():
		S["gast"] = str(kies[(dag + n) % kies.size()].get("id", ""))
	if not hervat:
		# a finished turn of today: the next one is another table (`nr`)
		var nr := 0
		if not S.is_empty() and int(S["dag"]) == dag and _stap() == "af":
			nr = int(S["nr"]) + 1
		g = kies[(dag + n) % kies.size()] if wil.is_empty() else ctx.state.gast_van(wil)
		S = _nieuwe_stand(g, n, band, dag, nr)
	d["stand"] = S
	ctx.speelt(_gast_id())
	# rule 2 only for a NEW turn: a turn saved without `regel` keeps its table (R2)
	O = Beurt.opzet(int(S["N"]), int(S["band"]), int(S["dag"]), int(S["regel"]), int(S["nr"]))
	_t0 = Time.get_ticks_msec()
	_kaart = null
	_kaart_stap = ""
	# the table first: the card hangs on it, so it must stand before the card asks
	# — and the card waits for the picker (`_begin`)
	_zet_tafel()
	State.bewaar()
	_begin()
	# the one whose turn was dropped makes room at the table — after the new
	# picker was sent, so he walks off to a place the new one is not heading for
	if not weg.is_empty() and weg != _gast_id():
		ctx.laat_gaan(weg)

func stop() -> void:
	if ctx != null:
		if not S.is_empty():
			ctx.data()["stand"] = S
			State.bewaar()
		World.decor_wis_eigenaar(ctx.id)
	S = {}
	O = {}
	_kaart = null
	_kaart_stap = ""

## Who picks: everyone with a bed.  Nobody yet: the game says so and closes.
func _kandidaten() -> Array:
	var uit: Array = []
	for g in ctx.state.s["gasten"]:
		if not str(g.get("bed", "")).is_empty():
			uit.append(g)
	return uit

## Who may pick when the child chooses the animal himself (the game bar,
## world.md §5.8): everyone with a bed, in check-in order.
func spelers() -> Array:
	var uit: Array = []
	for g in _kandidaten():
		uit.append(str(g.get("id", "")))
	return uit

func _meld_leeg() -> void:
	var b := World.mik(BAK, KAMER)
	ctx.ui.wolk({"id": LEEG_ID, "kamer": KAMER, "obj": BAK, "op": "aan",
		"x": float(b.get("x", BAK_X)), "z": float(b.get("z", BAK_Z)), "hoog": 16.0,
		"icoon": "🛏", "tekst": Beurt.T_LEEG, "prio": 12})
	if not await na(LEEG_S):
		return
	ctx.ui.wolk_weg(LEEG_ID)
	ctx.sluit()

func _nieuwe_stand(g: Dictionary, n: int, band: int, dag: int, nr := 0) -> Dictionary:
	return {"gast": str(g.get("id", "")), "dag": dag, "N": n, "band": band, "nr": nr,
		"stap": "tel", "geplukt": 0, "pog": 0, "missers": 0, "ster": 0,
		"regel": Beurt.REGEL}

## A turn that came through the save is JSON: every number a float.
static func _normaliseer(st: Dictionary) -> Dictionary:
	for k in ["dag", "N", "band", "nr", "geplukt", "pog", "missers", "ster"]:
		st[k] = int(st.get(k, 0))
	st["gast"] = str(st.get("gast", ""))
	st["regel"] = int(st.get("regel", 1))       # saved before 2026-12-11: rule 1
	var stap := str(st.get("stap", "tel"))
	st["stap"] = stap if stap in ["tel", "bij", "pluk", "af"] else "tel"
	return st

## Does this saved turn hold a question that was answered wrong and is still
## open?  Then nothing may replace it (wave 2, R2).
static func open_misser(st: Dictionary) -> bool:
	return not st.is_empty() and str(st.get("stap", "")) in ["tel", "bij"] \
			and int(st.get("pog", 0)) > 0

func _stap() -> String:
	return str(S.get("stap", ""))

func _gast() -> Dictionary:
	if S.is_empty() or ctx == null:
		return {}
	return ctx.state.gast_van(str(S.get("gast", "")))

func _gast_id() -> String:
	return str(S.get("gast", ""))

func _bewaar() -> void:
	if ctx != null and not S.is_empty():
		ctx.data()["stand"] = S
		State.bewaar()

# ------------------------------------------------------------ de gast halen

## Where the guest of the turn stands, and where the table.
static func gast_plek() -> Vector2:
	return GAST_STAAND if Ui.staand() else Vector2(GAST_X, GAST_Z)

static func tafel_plek() -> Vector2:
	return TAFEL_STAAND if Ui.staand() else Vector2(TAFEL_X, TAFEL_Z)

## The picker first, then the counting question (owner, 2026-09-23: "Zorg dat
## de minigame pas begint wanneer het dier er is").  The table with its punnets
## stands there at once; the card comes the moment the guest of the turn stands
## beside it — after a walk through the doors with the hotel's "komt eraan"
## bubble and its `👀 Volg` at the kas door when he comes from another room
## (`ctx.wacht_op`, games-c.md §2.6).
func _begin() -> void:
	if not await ctx.wacht_op(_gast_id(), gast_plek()):
		if actief:
			ctx.sluit.call_deferred()      # the picker is gone
		return
	if not actief or S.is_empty() or O.is_empty():
		return
	_kaart_neer()
	_teken()
	if _stap() == "pluk":
		_pluk_vanzelf()            # a reload in the middle of the picking
	_houd_bij_de_tafel()

## The guest of the turn stays beside the table for the whole turn: a waiting
## guest starts to wander after sixteen seconds (world.md §2.6) and would stroll
## in front of the punnets.  Every BLIJF_S he is sent back to his spot when he
## is not there and not busy (a sip after a miss, a happy hop at the end).
func _houd_bij_de_tafel() -> void:
	var tel := 0
	while actief and not S.is_empty():
		if not await na(BLIJF_S):
			return
		if S.is_empty():
			return
		if _staand != Ui.staand():
			_teken()                # the phone was turned: the other table
		var d = World.dier(_gast_id())
		if d == null or d.kamer != KAMER or not d.route.is_empty():
			continue
		if d.staat in ["sip", "blij", "eet", "slaap", "pose"]:
			continue
		tel += 1
		var plek := gast_plek()
		var doel := plek
		if not d.punten.is_empty():
			doel = d.punten[d.punten.size() - 1]
		var thuis: bool = absf(d.x - plek.x) + absf(d.z - plek.y) <= 2.0
		if doel.distance_to(plek) > 2.0 or (not thuis and d.staat != "loop") \
				or (thuis and d.staat == "wacht" and tel % 8 == 0):
			ctx.wereld.ga(_gast_id(), plek.x, plek.y, "wacht")

# ------------------------------------------------------------------ de kaart

## The card for the step the turn is in.  Built once per step: a miss changes
## nothing on it, so the answer strip keeps its pause and its four choices
## (S5) — rebuilding it would hand the child a fresh, unlocked strip.
func _kaart_neer() -> void:
	if not actief or S.is_empty() or O.is_empty():
		return
	var stap := _stap()
	if _kaart != null and _kaart_stap == stap:
		return
	if _kaart != null:
		_kaart.weg()
		_kaart = null
	_kaart_stap = stap
	var o := {"id": KAART_ID, "kamer": KAMER, "hoog": KAART_HOOG, "icoon": Beurt.ICOON,
		"max": 3, "dier": _gast_id(), "titel": "de pluktafel",
		# the strip's seed is the turn's own (`Ui._getal_keuzes` takes today):
		# an open question keeps its four numbers across a new day (R2)
		"zaad": strook_zaad(S)}
	if Beurt.spreid(O):
		# rule 2: the place of the answer comes from the seed, never a 0
		o["spreid"] = true
		o["min"] = 1
	var som := ""
	# One sentence per question: the sum line carries the structure (`7 + ? =
	# 10`), and a card with two sentences over its strip is too tall for the
	# maths bar on a tablet, so it would float over the planter instead of
	# docking (PLAN.md §3.1).  Only groep 3 is told, once, what a full punnet
	# holds — it is the fact the whole turn stands on.
	match stap:
		"tel":
			o["regel"] = Beurt.T_TEL
			if int(O["band"]) <= 3 and int(O["vol"]) > 0:
				o["regel2"] = Beurt.T_TEL2
			elif Beurt.tientallen(O):
				o["regel2"] = Beurt.T_KIST
			o["goed"] = int(O["T"])
			o["liever"] = Beurt.liever_tel(O)
			o["max_getal"] = Beurt.max_getal(O)
			o["on_ok"] = _antwoord
		"bij":
			o["regel"] = str(Beurt.vraag_bij(O)[0])
			o["goed"] = int(O["nodig"])
			o["liever"] = Beurt.liever_bij(O)
			o["max_getal"] = Beurt.max_getal(O)
			o["on_ok"] = _antwoord
			som = Beurt.som_bij(O)
		"pluk":
			# the guest picks: the sum line counts on with every step, and the
			# card says nothing the child still has to work out
			o["regel"] = Beurt.T_PLUKT
			som = "%d + %d =" % [int(O["T"]), int(S["geplukt"])]
		_:
			o["icoon"] = Beurt.ICOON_AF
			o["regel"] = Beurt.T_AF
			o["regel2"] = Beurt.T_AF2 % _totaal()
			som = "%d + %d =" % [int(O["T"]), int(S["geplukt"])]
	_kaart = ctx.ui.somkaart(TAFEL_ID, som, o)
	if _kaart == null:
		return
	if stap == "pluk":
		_kaart.zet(str(_totaal()))
	elif stap == "af":
		# the tick, and then the total back in the box: "34 + 6 = 40"
		_kaart.klaar()
		_kaart.zet(str(_totaal()))

## Berries on the table right now.
func _totaal() -> int:
	return int(O.get("T", 0)) + int(S.get("geplukt", 0))

## Berries still to pick.
func _nog() -> int:
	return maxi(0, int(O.get("nodig", 0)) - int(S.get("geplukt", 0)))

## One tap on the strip.  Wrong: a soft sound, and that is all this game adds —
## the picker's sulk, the pause and the same four choices are `Ui`'s (S5), and
## no help follows a miss (owner, 2026-09-24): the child counts the punnets
## again himself.  Right: a tick, a happy sound, and the next card a moment
## later.
func _antwoord(n, k) -> void:
	if n == null or S.is_empty() or O.is_empty():
		return
	var stap := _stap()
	var goed := int(O["T"]) if stap == "tel" else int(O["nodig"])
	if stap != "tel" and stap != "bij":
		return
	if int(n) != goed:
		S["pog"] = int(S["pog"]) + 1
		S["missers"] = int(S["missers"]) + 1
		ctx.snd.zacht()
		_bewaar()
		return
	if k != null:
		k.zet(str(goed))
		k.klaar()
	ctx.snd.ja()
	S["pog"] = 0
	S["stap"] = "bij" if stap == "tel" else "pluk"
	_bewaar()
	_teken()
	if not await na(SOM_S):
		return
	if S.is_empty():
		return
	_kaart_neer()
	_teken()
	if _stap() == "pluk":
		_pluk_vanzelf()

# ---------------------------------------------------------------- plukken

## The guest of the turn picks the answer by himself, one step every PLUK_S
## (wave 2: the child's taps are the answers, not the picking).  A reload in the
## middle goes on from what is already in the punnets.
func _pluk_vanzelf() -> void:
	if _plukt:
		return
	_plukt = true
	var eerst := true
	while actief and not S.is_empty() and _stap() == "pluk" and _nog() > 0:
		# the first step waits a moment longer: the card that says so lands first
		if not await na(PLUK_EERST if eerst else PLUK_S):
			return
		eerst = false
		if S.is_empty() or _stap() != "pluk":
			break
		pluk()
	_plukt = false

## One pick step: one berry into the open punnet, or (band 5, once that punnet
## is full) a whole punnet.  The card counts on with it.
func pluk() -> void:
	if S.is_empty() or O.is_empty() or _stap() != "pluk":
		return
	var stap_n := Beurt.pluk_stap(O, int(S["geplukt"]))
	if stap_n <= 0:
		return
	var voor := Beurt.bakjes(O, int(S["geplukt"]))
	S["geplukt"] = int(S["geplukt"]) + stap_n
	var na_b := Beurt.bakjes(O, int(S["geplukt"]))
	ctx.snd.pluk()
	for i in 10:
		if int(na_b[i]) != int(voor[i]):
			var p := tafel_plek() + Vector2(Modellen.plek(i, Ui.staand()))
			ctx.wereld.spetter(KAMER, p.x, p.y, 4,
				ArtDecorKas.AARDBEI, true, float(Modellen.TOP + 2))
	if _nog() <= 0:
		_klaar()
		return
	if _kaart != null:
		_kaart.som("%d + %d =" % [int(O["T"]), int(S["geplukt"])])
		_kaart.zet(str(_totaal()))
	_bewaar()
	_teken()

## Every punnet full: the tick, the star, the guest has a taste, and a moment
## later the game closes itself.
func _klaar() -> void:
	S["stap"] = "af"
	ctx.state.tel(int(S["missers"]) == 0, Time.get_ticks_msec() - _t0)
	if int(S["ster"]) == 0:
		S["ster"] = 1
		ctx.taak_klaar("oogst", {"sterren": 1})
	ctx.snd.hoera()
	_bewaar()
	_kaart_neer()
	_teken()
	var id := _gast_id()
	if World.dier(id) != null:
		ctx.wereld.set_mood(id, "bouncy")
	if not await na(AF_S):
		return
	if S.is_empty() or _stap() != "af":
		return
	ctx.sluit()

# ------------------------------------------------------------------ tekenen

## The table as it stands, as ONE piece of loose decor.  Re-issuing the same id
## replaces the piece: that is how a berry lands in its punnet.
func _zet_tafel() -> void:
	_staand = Ui.staand()
	var p := tafel_plek()
	ctx.wereld.decor(KAMER, {"id": TAFEL_ID, "model": "oogst_tafel",
		"x": p.x, "z": p.y, "params": _tafel_params()})

func _tafel_params() -> Dictionary:
	var uit := {"b": Beurt.bakjes(O, int(S["geplukt"])), "k": Beurt.kisten(O, int(S["geplukt"]))}
	if Ui.staand():
		uit["groot"] = true
	return uit

## Everything on the table and around it, but never the card (see `_kaart_neer`).
func _teken() -> void:
	if not actief or ctx == null or S.is_empty() or O.is_empty():
		return
	_zet_tafel()
	var stap := _stap()
	if stap == "af":
		var id := _gast_id()
		if World.dier(id) != null:
			ctx.ui.wolk({"id": LEKKER_ID, "kamer": KAMER, "volg": _volg_dier(id),
				"hoog": LEKKER_HOOG, "icoon": Beurt.ICOON_LEKKER, "tekst": Beurt.T_LEKKER,
				"klas": "goed", "prio": 12})
	ctx.wereld.vuil()
	_meld()

func _volg_dier(id: String) -> Callable:
	return func() -> Dictionary:
		var d = World.dier(id)
		if d == null:
			return {}
		return {"x": d.x, "z": d.z, "kamer": d.kamer, "vlak": World.vlak_van_dier(id)}

# ------------------------------------------------------------------ probe

## The turn as the tests and the browser tools read it.
func stand() -> Dictionary:
	return S.duplicate(true)

func opzet() -> Dictionary:
	return O.duplicate(true)

## The seed of the answer strips of a turn: the card and the turn's own day —
## the seed `Ui` gave before, as long as the day had not turned — and from the
## second turn of a day (`nr`) that turn's number too.
static func strook_zaad(st: Dictionary) -> int:
	return (hash(KAART_ID) % 100003) + int(st.get("dag", 1)) * 17 + int(st.get("nr", 0)) * 7919

## Machine-readable lines for `tools/kiek.js` / `speel.js`, web export only.
func _meld() -> void:
	if not OS.has_feature("web"):
		return
	await get_tree().process_frame
	await get_tree().process_frame
	if not actief or S.is_empty() or O.is_empty():
		return
	print("[probe] oogst stap=", _stap(), " band=", int(O["band"]), " T=", int(O["T"]),
		" nodig=", int(O["nodig"]), " geplukt=", int(S["geplukt"]),
		" missers=", int(S["missers"]), " ster=", int(S["ster"]))
	for id in Hits.debug().keys():
		if not str(id).begins_with("og_"):
			continue
		var spot := Hits.spot(id)
		if spot == null or not is_instance_valid(spot.knoop) or not spot.knoop.visible:
			continue
		print("[probe] oogstknop ", id, "=", spot.knoop.get_global_rect(),
			" dekking=", "%.2f" % Hits.dekking(id))
