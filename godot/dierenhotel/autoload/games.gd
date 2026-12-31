extends Node
## Games — the minigame registry.  Autoload #9.
## Port of `demos/dierenhotel/games/registry.js` (world.md §5).
##
## DECISION (architecture.md §6.1): a game is discovered by SCANNING
## `res://games/*/`; every directory that holds a `spel.tscn` is a game and its
## directory name is its id.  Adding a game therefore never touches a shared
## file, which is what lets the ten wave-2 workers run in parallel worktrees
## without a single merge conflict.  The scan runs in the exported build too
## (DirAccess lists the PCK) — proven by the browser probe, which prints the
## discovered ids to the console.

signal spel_gestart(id: String)
signal spel_gestopt(id: String)
## The running game's animal of the turn changed (`ctx.speelt`), "" = none: the
## game bar redraws its animal chip (scenes/main.gd).
signal speler_veranderd(gast_id: String)

const MAP := "res://games"

const KORT_KADER := 450         ## below this frame height other games' icons hide while one runs
const DUWTJE := 8.0             ## voxels (|dx| + |dz|): an entry this close still hangs ON its object
var _defs: Dictionary = {}      ## id -> definitie
var _scenes: Dictionary = {}    ## id -> PackedScene
var _ctx: Dictionary = {}       ## id -> SpelCtx
var _actief := ""
var _actieve_kamer := ""
var _knoop: Node = null         ## the running game's node
var _speler := ""               ## the running game's animal of the turn, as it said
var _beurt := 0                 ## counts the starts: a wait of an older start knows it is over
var _verwacht: Dictionary = {}  ## guest id -> the start (`_beurt`) whose game waits for him

const EIGENAAR := "registry"

func _ready() -> void:
	scan()
	# Deferred: `Hotel` is autoload #10 and does not exist yet while #9 boots.
	_verbind.call_deferred()

## The entry buttons are re-stuck after every render, exactly as `hersteek()`
## does in the HTML: the hotel decides what is on screen, the registry only
## hangs its own icons on the objects that are there.
func _verbind() -> void:
	Hotel.bord_veranderd.connect(hersteek)
	World.kamer_veranderd.connect(func(_k: String) -> void: hersteek())

## Discover every game.  Safe to call again.
func scan() -> void:
	for map in DirAccess.get_directories_at(MAP):
		if map.begins_with("."):
			continue
		var pad := "%s/%s/spel.tscn" % [MAP, map]
		if not ResourceLoader.exists(pad):
			continue
		var scene: PackedScene = load(pad)
		if scene == null:
			continue
		var proef := scene.instantiate()
		if not proef.has_method("definitie"):
			proef.free()
			continue
		var def: Dictionary = proef.definitie()
		proef.free()
		def["id"] = map
		_defs[map] = def
		_scenes[map] = scene
		_meld_modellen(def)

## The models a game's resting props are drawn with (`definitie().modellen`,
## name -> a STATIC builder), registered at the scan: the props stand in the
## room before the game ever ran.  A builder bound to the scanned instance
## would die with it, so the games hand in functions of their script.
func _meld_modellen(def: Dictionary) -> void:
	var modellen: Dictionary = def.get("modellen", {})
	for naam in modellen:
		if not Art.heeft_model(str(naam)):
			Art.registreer_model(str(naam), modellen[naam])

## Manual registration, for tests and for a game built at runtime.
func registreer(def: Dictionary, scene: PackedScene) -> void:
	_defs[def["id"]] = def
	_scenes[def["id"]] = scene
	_meld_modellen(def)

func lijst() -> Array[String]:
	var uit: Array[String] = []
	for k in _defs.keys():
		uit.append(k)
	uit.sort()
	return uit

func definitie(id: String) -> Dictionary:
	return _defs.get(id, {})

func actief() -> String:
	return _actief

func actieve_kamer() -> String:
	return _actieve_kamer

## The running game walks on with its animal (bedden: the guest walks from the
## desk to his room and back, owner 2026-09-24): its room becomes `kamer`, so a
## walk along (`Hotel.volg`) that ends there leaves the camera there instead of
## taking it back to the room the game started in (world.md §6.3).
func verhuis(kamer: String) -> void:
	if _actief != "" and Rooms.bestaat(kamer):
		_actieve_kamer = kamer

## `unlock(N, band)` — may it be played?  Absent means yes.
func ontgrendeld(id: String) -> bool:
	var def := definitie(id)
	if def.is_empty():
		return false
	# the adventure (`hotel/avontuur.gd`): no game of a room that is still shut
	if not kamer_open(id):
		return false
	var slot = def.get("unlock", null)
	if slot is Callable:
		return bool(slot.call(State.n_gasten(), State.band()))
	return true

## Is the room game `id` is played in open in the adventure?  The one question
## behind every way into a game: its entry button, its board card, the day
## menu, "➕ Rekenen", a wish, its sticker — they all ask `ontgrendeld`.
func kamer_open(id: String) -> bool:
	var kamer := str(definitie(id).get("kamer", ""))
	return kamer.is_empty() or Avontuur.is_open(State.s, kamer)

## `kan(s)` — has the game something to do right now?  Absent means yes.  An
## entry that would only open a game that says "nothing to do" and closes
## again is not shown (owner, 2026-09-23: "actions ... are available ... but
## when you click on them you can't execute them ... this provides visual
## clutter").  Like `taak.wanneer` it is a STATIC Callable on `State.s` —
## autoloads and literals only — because it outlives the scanned instance.
func speelbaar_nu(id: String) -> bool:
	var def := definitie(id)
	var kan = def.get("kan", null)
	if kan is Callable and (kan as Callable).is_valid():
		return bool((kan as Callable).call(State.s))
	return true

## world.md §5.2.  Starting another game supersedes the running one completely:
## there is no pause.
func start(id: String) -> bool:
	if not _defs.has(id) or not _scenes.has(id):
		# world.md §5.2 step 7: a game that cannot be built never leaves the
		# child staring at a dead button.
		Ui.toast(UiTekst.SPEL_MIS, "kind")
		return false
	# the adventure: a game of a room that is still shut does not start — the
	# hotel says how many stars are still to earn
	if not kamer_open(id):
		Hotel.zeg_slot(str(_defs[id].get("kamer", "")))
		return false
	if _actief != "":
		stop()
	_speler = ""
	# a fresh start: every wait of an earlier one is over (`ctx.wacht_op`)
	_beurt += 1
	_verwacht.clear()
	var def: Dictionary = _defs[id]
	# every game's resting props go: this game puts down its real ones, and
	# world.md §5.2 step 4 wants the others' out of the way
	for ander in _defs.keys():
		_zet_rust(str(ander), false)
	_actief = id
	_actieve_kamer = def.get("kamer", World.kamer_nu())
	# a game that starts ends a walk along with a guest (world.md §6.3): the
	# camera is the game's now, and only the animal it waits for may be
	# followed from here on
	Hotel.stop_volgen()
	Hotel.bord_dicht()
	Hits.voorrang(id)
	# an upright phone gives a game's board more room (`Ui.zet_staand_spel`):
	# before the camera moves and the game lays itself out
	Ui.zet_staand_spel(true)
	World.zet_dichtbij(def.get("dichtbij", {}), _actieve_kamer)
	# world.md §5.2 step 4: the loose decor of every OTHER game goes
	for ander in _defs.keys():
		if ander != id:
			World.decor_wis_eigenaar(ander)
	# the camera first, THEN the hotel's buttons: drawn the other way round they
	# were the buttons of the room the child came from, and a game started from
	# elsewhere found no door of its own room to borrow (the voerkar's doors)
	if World.kamer_nu() != _actieve_kamer:
		World.naar(_actieve_kamer)
		State.s["kamerNu"] = _actieve_kamer
	Hotel.render()
	_knoop = _scenes[id].instantiate()
	if _knoop == null:
		_actief = ""
		_actieve_kamer = ""
		Hits.voorrang("")
		Ui.zet_staand_spel(false)
		World.zet_dichtbij({})
		Ui.toast(UiTekst.SPEL_MIS, "kind")
		return false
	add_child(_knoop)
	var ctx := _maak_ctx(id, def)
	if _knoop.has_method("_spel_start"):
		_knoop._spel_start(ctx)
	elif _knoop.has_method("start"):
		_knoop.start(ctx)
	# The game may have moved the camera itself; the hotel must know which room
	# is really in view (world.md §5.2 step 8).
	if World.kamer_nu() != _actieve_kamer:
		_actieve_kamer = World.kamer_nu()
		Hotel.render()
	hersteek()
	# `spel_gestart` is what swaps the room bar for the game bar (`⬅ Terug`,
	# scenes/main.gd): the shell owns the chrome, the registry only tells it.
	spel_gestart.emit(id)
	return true

## The running game again from its saved turn (`scenes/main.gd` after a turn of
## the phone): what a reload does, without the reload.
func herstart() -> void:
	if _actief != "":
		start(_actief)

## Is the running game's turn over (its closing card is on screen, the star is in)?
## Every game keeps that in its own drawer as `stap` or, a tall one, `fase`.
func beurt_af() -> bool:
	if _actief == "":
		return false
	var st = State.spel_data(_actief).get("stand", {})
	return typeof(st) == TYPE_DICTIONARY and str(st.get("fase", st.get("stap", ""))) == "af"

func stop() -> void:
	if _actief == "":
		return
	var id := _actief
	_actief = ""
	_actieve_kamer = ""
	_speler = ""
	_verwacht.clear()
	# a walk along with the animal it waited for ends with the game; the
	# camera stays where it is and the room bar comes back
	Hotel.stop_volgen()
	if _knoop != null and is_instance_valid(_knoop):
		if _knoop.has_method("_spel_stop"):
			_knoop._spel_stop()
		elif _knoop.has_method("stop"):
			_knoop.stop()
		_knoop.queue_free()
	_knoop = null
	Hits.wis_eigenaar(id)          # returns every borrowed button as well
	World.decor_wis_eigenaar(id)
	Hits.voorrang("")
	Ui.zet_staand_spel(false)
	World.zet_dichtbij({})
	Hotel.render()
	hersteek()
	spel_gestopt.emit(id)

func _maak_ctx(id: String, def: Dictionary) -> SpelCtx:
	if not _ctx.has(id):
		_ctx[id] = SpelCtx.new(id, def)
	return _ctx[id]

# ----------------------------------------------------- het dier van de beurt

## "Een methode om te wisselen met welk dier je de spellen speelt" (owner,
## 2026-09-23).  A game with an animal of the turn names it (`ctx.speelt`) and
## lists who else may take the turn (`MiniGame.spelers()`); the game bar shows
## the animal as one chip, and a tap hands the turn to the next one.

## The running game's animal of the turn, "" when it has none (or none runs).
func speler() -> String:
	return _speler if _actief != "" else ""

## Who may take the running game's turn, in the game's own stable order, minus
## anybody who is not a guest any more.  Empty for a game without an animal of
## the turn.
func spelers() -> Array[String]:
	var uit: Array[String] = []
	if _actief == "" or _knoop == null or not is_instance_valid(_knoop) \
			or not _knoop.has_method("spelers"):
		return uit
	for g in _knoop.spelers():
		var gid := str(g)
		if not gid.is_empty() and not uit.has(gid) and not State.gast_van(gid).is_empty():
			uit.append(gid)
	return uit

## The animal that comes after the one playing now, going round; "" when there
## is nobody else to hand the turn to — and then the bar shows no chip at all,
## because a button that cannot do anything is no button (owner).
func volgende_speler() -> String:
	var nu := speler()
	if nu.is_empty():
		return ""
	var lijst := spelers()
	var i := lijst.find(nu)
	if i < 0:
		return "" if lijst.is_empty() else lijst[0]
	if lijst.size() < 2:
		return ""
	return lijst[(i + 1) % lijst.size()]

func kan_wisselen() -> bool:
	return not volgende_speler().is_empty()

## The animal on the game bar was tapped: the next one is remembered for the
## session (`State.s.speler`) and the running game starts afresh with it.  It is
## the same stop-and-start a supersede is, so the unfinished turn goes with every
## timer, walk, card and prop of it, and nothing is taken away — no star, no
## coin; the previous animal simply did not finish its turn.
func wissel_speler() -> bool:
	var naar := volgende_speler()
	if naar.is_empty():
		return false
	var id := _actief
	print("[probe] speler=", naar, " van=", _speler, " spel=", id)
	State.s["speler"] = naar
	return start(id)

## `ctx.speelt()` lands here.  Only the running game may say who plays.
func meld_speler(spel_id: String, gast_id: String) -> void:
	if spel_id != _actief:
		return
	_speler = gast_id
	speler_veranderd.emit(gast_id)

# ------------------------------------------------ wachten tot het dier er is

## Which start of a game runs: `Games.start` counts them, so a wait that an
## earlier start began (`ctx.wacht_op`) knows its turn is over — also when the
## same game started again, which is exactly what an animal switch does.
func beurt() -> int:
	return _beurt

## `ctx.wacht_op` says it waits for `gast_id` (`aan`) or no longer does.  Only
## the start that is running may say so, and a wait that ends only takes its
## own name off the list.
func verwacht(gast_id: String, beurt_nr: int, aan: bool) -> void:
	if aan:
		if _actief != "" and beurt_nr == _beurt:
			_verwacht[gast_id] = beurt_nr
	elif int(_verwacht.get(gast_id, -1)) == beurt_nr:
		_verwacht.erase(gast_id)

## Does the running game wait for this guest to walk in (owner, 2026-09-23:
## "Zorg dat de minigame pas begint wanneer het dier er is")?  Then the hotel
## keeps his "komt eraan" bubble with its `👀 Volg` in view while the game
## runs, and `Hotel.volg` may walk along with him (world.md §5.8, §6.3).
func verwacht_dier(gast_id: String) -> bool:
	return _actief != "" and int(_verwacht.get(gast_id, -1)) == _beurt

## The animal the running game waits for before it can ask anything, "" when it
## waits for nobody (the first one when it waits for more).
func wacht_op_gast() -> String:
	for id in _verwacht:
		if verwacht_dier(str(id)):
			return str(id)
	return ""

# ------------------------------------------------------------- de ingangen

## `hersteek()` — the entry icon of every playable game, hung on ITS OWN object
## (world.md §5.1).  Owner `registry`, class `hotgame`, prio 7, and it follows
## its object every frame, so it walks with a trolley that is being pushed.
##
## The icon disappears while its own game runs (unless `hotspot.blijf`), when
## `unlock` says no, and when the object is not in this room — which is exactly
## why an entry button must hang on a FIXED object, never on a game's own loose
## decor.
func hersteek() -> void:
	# the resting props first: they are world, not buttons, so they stand
	# there with or without a shell — but only while no game runs
	for sleutel in _defs.keys():
		var rid := str(sleutel)
		var rdef: Dictionary = _defs[rid]
		_zet_rust(rid, _actief == "" and not bool(rdef.get("stub", false))
			and ontgrendeld(rid))
	if Ui.knoplaag == null:
		return                     # headless, or before the shell registered
	var nu := World.kamer_nu()
	# On a short frame (under KORT_KADER units high) the entry icons of the OTHER
	# games leave while one runs: the running game needs the bands for its own
	# card and keypad (GAMES-API §9 "foreign buttons", architecture.md §4.5).
	var kort := World.kader_rect().size.y < KORT_KADER
	for sleutel in _defs.keys():
		var id := str(sleutel)
		var def: Dictionary = _defs[id]
		var knop_id := "spel_" + id
		var hs: Dictionary = def.get("hotspot", {})
		if hs.is_empty() or str(def.get("kamer", "")) != nu \
				or bool(def.get("stub", false)) \
				or not ontgrendeld(id) \
				or (_actief != id and not speelbaar_nu(id)) \
				or (_actief == id and not bool(hs.get("blijf", false))) \
				or (kort and _actief != "" and _actief != id):
			Hits.weg(knop_id)
			continue
		var plek := _plek_van(nu, str(hs.get("obj", "")))
		if plek.is_empty():
			Hits.weg(knop_id)
			continue
		var x: float = float(plek.get("x", 0.0)) + float(hs.get("dx", 0))
		var z: float = float(plek.get("z", 0.0)) + float(hs.get("dz", 0))
		var y: float = float(hs.get("hoog", 12))
		var volg := func() -> Dictionary:
			var p := _plek_van(World.kamer_nu(), str(hs.get("obj", "")))
			if p.is_empty():
				return {}
			return {"x": float(p.get("x", 0.0)) + float(hs.get("dx", 0)),
				"z": float(p.get("z", 0.0)) + float(hs.get("dz", 0)),
				"y": y, "kamer": World.kamer_nu()}
		var o := {
			"id": knop_id, "door": EIGENAAR, "kamer": nu, "x": x, "z": z, "y": y,
			"icoon": str(hs.get("icoon", "")), "label": str(hs.get("label", def.get("naam", id))),
			"titel": str(def.get("naam", id)), "prio": 7, "op": "aan",
			"klas": "hotgame aan" if _actief == id else "hotgame",
			"volg": volg, "aan": func(_s) -> void: start(id),
		}
		# An icon nudged a few voxels off its object still hangs ON that object,
		# so it names it: `Hits` looks for a thing within two voxels of the aim
		# point only, and the speelmand's 🛏 (4 + 4) and the sleutelbord's 🔑
		# (6) found nothing there, lost their object and floated off onto the
		# band grid — "Bedden" in the middle of kamer 1 (owner, 2026-09-23).
		# An icon moved FAR from its object (the laundry pile, the hopscotch
		# path, the stall) stands where the game will be, not at the object.
		# ... and an icon whose game leaves its props standing hangs on them
		# (`hotspot.rust`, owner 2026-09-23: "Dan hangt elk spel aan iets wat
		# je echt ziet")
		var rust_obj := str(hs.get("rust", ""))
		if rust_obj != "" and not World.decor_plek(rust_obj, nu).is_empty():
			o["obj"] = rust_obj
		elif absf(float(hs.get("dx", 0))) + absf(float(hs.get("dz", 0))) <= DUWTJE:
			o["obj"] = str(hs.get("obj", ""))
		Hits.maak(o)

## The props a game leaves standing while it does not run (`definitie().rust`:
## loose decor entries with ids of their own), so that its entry button hangs on
## something the child can see — the hopscotch stones, the market stall, the
## pile of washing (owner, 2026-09-23).  They belong to `rust:<id>`, not to the
## game: its own decor, and every test that counts it, stays its own.  Put down
## or taken away only when that changes, because every `World.decor()` redraws
## the room.
##
## A game whose props change with the day (`definitie().rust_nu`, a STATIC
## Callable() -> Array: the stalls show today's goods on their counters, W5a
## 2026-10-08) has them read again at every `hersteek` — after every render,
## so after `Hotel.morgen` and every check-in or checkout too — and a piece
## whose model or spot changed is put down anew.  `rust_nu` keeps the ids of
## `rust`; only what stands on them may change.
const RUST := "rust:"

func _zet_rust(id: String, aan: bool) -> void:
	var def: Dictionary = _defs.get(id, {})
	var kamer := str(def.get("kamer", ""))
	var volgt := aan and _heeft_rust_nu(def)
	var lijst: Array = rust_van(id) if volgt else def.get("rust", [])
	for stuk in lijst:
		var sid := str((stuk as Dictionary).get("id", ""))
		var plek := World.decor_plek(sid, kamer)
		var staat := not plek.is_empty()
		if aan and (not staat or (volgt and _rust_anders(plek, stuk))):
			var o: Dictionary = (stuk as Dictionary).duplicate(true)
			o["door"] = RUST + id
			World.decor(kamer, o)
		elif not aan and staat:
			World.decor_weg(kamer, sid)

## The props game `id` leaves standing now: `definitie().rust_nu` when it has
## one, else the plain list `rust`.
func rust_van(id: String) -> Array:
	var def: Dictionary = _defs.get(id, {})
	if _heeft_rust_nu(def):
		var lijst = (def["rust_nu"] as Callable).call()
		if lijst is Array:
			return lijst
	return def.get("rust", [])

static func _heeft_rust_nu(def: Dictionary) -> bool:
	var fn = def.get("rust_nu", null)
	return fn is Callable and (fn as Callable).is_valid()

## Does the piece standing there (`World.decor_plek`) differ from the one that
## should stand there now?
static func _rust_anders(staat: Dictionary, stuk: Dictionary) -> bool:
	return str(staat.get("model", "")) != str(stuk.get("model", "")) \
		or not is_equal_approx(float(staat.get("x", 0.0)), float(stuk.get("x", 0.0))) \
		or not is_equal_approx(float(staat.get("z", 0.0)), float(stuk.get("z", 0.0)))

## The object an entry button hangs on: a loose thing first (the trolley, the
## desk lamp), then whatever `World.mik` finds (slots, fixed decor, the running
## game's own loose decor).
##
## A thing that is standing in ANOTHER room falls back to its home tile, as long
## as home is this room: the trolley left in kamer2 must never take the kitchen's
## 🛒 button with it, or the game becomes unreachable until the page is reloaded.
func _plek_van(kamer_id: String, obj: String) -> Dictionary:
	if obj.is_empty():
		return {}
	var ding := World.ding(obj)
	if not ding.is_empty():
		if str(ding.get("kamer", kamer_id)) == kamer_id:
			return ding
		var thuis := World.ding_thuis(obj)
		if not thuis.is_empty() and str(thuis.get("kamer", "")) == kamer_id:
			return thuis
	return World.mik(obj, kamer_id)
