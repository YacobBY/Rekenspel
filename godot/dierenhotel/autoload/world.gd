extends Node
## World — camera, scale, the room in view and the animal runtime.  Autoload #4.
## Port of `demos/dierenhotel/world.js` (world.md §0, §1.9, §2).
##
## The world is drawn inside a SubViewport of `kader * dicht` canvas pixels and
## shown in a TextureRect of `kader` units, exactly reproducing HOTEL.md §1:
## voxels are rasterised at the whole number `g` and the canvas is then scaled
## down smoothly.  `schaal()` is the only source of scale numbers a game may
## read; never the device pixel ratio.
##
## The think tick runs at 15 Hz and is completely independent of the draw rate.
## Between two ticks the room scene glides the animals (`glij()`), so movement
## is smooth without the world thinking any faster.  Animals in rooms you
## cannot see run a coarse tick: they keep their route, but get no poses, no
## particles and no drawing (world.md §2.9).
##
## Determinism (architecture.md §13, Q-X1-1): an animal's idle behaviour is
## seeded from its id and the day, not from the clock, so the same day gives the
## same wandering — reproducible bugs and testable idle rules.

signal kader_veranderd(rect: Rect2, schaal: Dictionary)
signal kamer_veranderd(kamer: String)
signal getekend()
signal reis_gestart(id: String, kamer: String)   ## a guest set off through the doors
signal bak_veranderd(kamer: String, slot: String)  ## a bowl really changed level

const TIK := 1.0 / 15.0     ## world.js STAP: one think tick
const MAX_INHAAL := 3       ## at most 3 catch-up ticks per frame
const KADER_ONDER := 132    ## css-px reserved under the room (keypad band)
const WAND_ZICHT := 56      ## voxel-px of wall that must stay visible
const KADER_MIN := 200
const DICHT_KLEIN := 900    ## short side under this -> density lower bound 2
const REIS_S := 0.300       ## camera slide between two rooms
const REIS_ZIJ := 0.40      ## it starts 40 % of the frame width sideways
const REIS_ALFA := 0.35     ## ... and at this alpha
## Up or down by lift to another floor (`Kamer.etage`): the new floor comes in
## from above (going up) or from below, a little slower than a walk through a
## door, so the child sees the hotel is a tower.
const LIFT_S := 0.55
const LIFT_OP := 0.55      ## it starts 55 % of the frame height up or down

const MATRAS := 7           ## the top of a mattress, in voxels
const ZWEM_DIEP := ArtEffect.ZWEM_DIEP   ## a swimmer sinks this many voxels
const SPRING_TIKKEN := 6    ## ticks in the air per jump, at tempo 1
const SQUASH := 3           ## ticks flat on the stone after landing
const SPRING_HOOG := {"hond": 5.0, "poes": 6.0, "konijn": 7.0, "gans": 4.0, "vos": 6.0, "varken": 3.5,
	"beer": 3.5, "kikker": 8.0, "pinguin": 3.5, "olifant": 3.0}
## How the four kinds of 2026-12-28 walk: [speed, stride, bob, sway].  The bear
## lumbers, the frog hops like the rabbit, the penguin waddles more than the
## goose, the elephant strides slow and level.
const GANG_NIEUW := {"beer": [1.1, 0.44, 1.3, 0.7], "kikker": [1.4, 0.26, 5.0, 0.0],
	"pinguin": [0.9, 0.50, 1.0, 1.9], "olifant": [1.0, 0.52, 0.8, 0.4]}
const ZIJ_VARKEN := 0.9     ## the pig's waddle from side to side (`Dier.zij`; the goose's is 1.6)
## The hop onto a bed (owner, 2026-09-23: "een animatie dat het dier op het bed
## springt wanneer je een vrij bed kiest"): the hinkel's own arc, a little
## slower and this much higher, so the child sees the guest jump in.
const BED_SPRONG_TEMPO := 0.7
const BED_SPRONG_EXTRA := 4.0
const GANG_K := 16.0        ## gait phase per voxel; world.md does not pin it
const DRIJF_PLONS := 30     ## a floating swimmer splashes every 30th tick
const KAUW_PER_NIVEAU := 24  ## ticks one level is chewed off the bowl (V5, ≈1,6 s)

var _kamer_nu: String = ""
var _kader := Rect2()
var _balk := 0.0                   ## units of the frame the maths bar takes (§3.1)
var _zij := 0.0                    ## units of WIDTH the side bar takes (a phone on its side)
var _schaal := {"g": 3, "dicht": 2.0, "k": 1.5, "q": 1.5,
		"pxPerVoxelX": 3.0, "pxPerVoxelY": 1.5, "pxPerHoogte": 3.0, "kamer": ""}
var _cam := Vector2.ZERO           ## camera origin in canvas px, while sliding
var _cam_doel := Vector2.ZERO      ## where it is going — hotspots already use this
var _reis := 1.0                   ## 0..1 of the slide; 1 = standing still
var _reis_zij := Vector2.ZERO   ## where the camera slide starts, from its goal
var _reis_duur := REIS_S
var _viewport: SubViewport = null
var _kamerscene: Node2D = null
var _dieren: Dictionary = {}       ## id -> Dier
var _volgorde: Array[String] = []  ## insertion order, for the wander places
var _bakken: Dictionary = {}       ## "kamer|slot" -> 0..4
var _bak_kauw: Dictionary = {}     ## "kamer|slot" -> think ticks chewed on it (V5)
var _kauwers: Dictionary = {}      ## "kamer|slot" -> the animal chewing it this tick
var _deeltjes: Array = []          ## particles, in voxel-px around the room origin
## The small life of the room in view (`wereld/sfeer.gd`): steam, bubbles,
## butterflies, fireflies.  Decoration only, its own list and generator.
var sfeer := WereldSfeer.new()
## December to February on the tablet's own clock: a wet day snows.
var _winter := int(Time.get_date_dict_from_system().get("month", 6)) in [12, 1, 2]
var _tijd := 0.0
var _tikken := 0
var _vuil := true
var _stil_tijd := 0.0
var _pauze := false
var _zaad_dag := 1
var _js_zicht = null
var _rnd := RandomNumberGenerator.new()   ## particles only; seeded per day

## One animal.  `hoogte` is voxels up (+ jump, − swim); `lift` is the same value
## as a downward pixel offset, which is what the HTML calls it.
class Dier extends RefCounted:
	var id: String
	var naam: String
	var kind := "hond"
	var kamer: String
	var x: float
	var z: float
	var px: float                  ## the position at the previous tick (gliding)
	var pz: float
	var face := 1
	var pose := "rust"
	var staat := "stil"
	var bob := 0.0
	var zij := 0.0
	var hup := 0                   ## ticks left of a cheer hop (`juich`), drawn only
	var hup_wacht := 0             ## ticks before a hop starts (the welcome of a new guest)
	var hoogte := 0.0
	var lift := 0.0
	var acc: Array = []
	var voer := 0                  ## the level its card bowl shows (setFood)
	var model := ""
	var params: Dictionary = {}
	var nr := 0                    ## check-in order, seeds the start place
	## per-animal constants, from its own seeded generator (world.md §2.4)
	var fase := 0.0
	var tempo := 1.0
	var staart_snel := 0.2
	var rustig := 1.0
	var wandel_kans := 0.45
	var blij_stijl := "draai"
	var vmax := 1.3
	var stap_lengte := 0.46
	var bob_hoog := 2.1
	## running state
	var v := 0.0
	var gang := 0.0
	var tikken := 0                ## ticks left in this state
	var kauw := 0                  ## ticks chewed since this bout of eating began (V5)
	var na := ""
	var punten: Array = []         ## points still to walk, in this room
	var route: Array = []          ## rooms still to travel through
	var route_doel := Vector2.INF
	var route_na := ""
	var slaap_doel := ""
	var slaap_kamer := ""
	var beweeg_pose := ""          ## "" | "zwem" | "spring"
	var beweeg_tempo := 1.0
	var per_stap: Callable
	var eind_pose := ""
	var stap_nr := 0
	var spring_t := 0
	var spring_van := Vector2.ZERO
	var spring_naar := Vector2.ZERO
	var spring_h0 := 0.0           ## the height he springs FROM (the stair)
	var spring_land := 0.0         ## the height he springs TO (NAN = same as h0)
	var land_hoogte := NAN         ## the `land_hoogte` of the current order
	var spring_extra := 0.0        ## voxels added to the top of this jump's arc
	var bed_sprong := false        ## this jump ends on the mattress (`_spring_in_bed`)
	var reis_doel := ""            ## the room a `reis` heads for; "" once he is in it
	var reis_deuren := 0           ## doors on that journey
	var reis_klaar := 0            ## doors already passed
	var been_van := Vector2.INF    ## where the leg he is walking started
	var been_lengte := 0.0         ## how long that leg is, round everything (`looppad`)
	## coming in through the front door (`kom_binnen`, state `komt`): the beats
	## still to play (`WereldBinnenkomst`), the ticks into the current one, where
	## it started, and the spot the arrival ends on
	var komt: Array = []
	var komt_t := 0
	var komt_van := Vector2.ZERO
	var komt_doel := Vector2.INF
	## The frame DRAWN in place of `pose` this tick, "" = the pose itself: a
	## blink, a tail wag while waiting, the passing step of the walk (review of
	## 2026-09-24, `_beeld_van`).  `pose` stays the logical pose every game and
	## test reads; only the plate changes.
	var beeld := ""
	var blik := 0                  ## ticks a glance (`tril`/`kijk`) has lasted
	var rnd: Sommen.Prng
	var opdracht: Object = null    ## Opdracht, resolved true/false

	func plek() -> Vector2:
		return Vector2(x, z)

## The awaitable movement order.  `await World.stappen(...)` gives a bool:
## true = the last point was reached, false = another order took over.
class Opdracht extends RefCounted:
	signal af(gehaald: bool)
	var klaar := false
	func rond(gehaald: bool) -> void:
		if klaar:
			return
		klaar = true
		af.emit(gehaald)

# ------------------------------------------------------------------ opzet

func registreer_viewport(vp: SubViewport, scene: Node2D) -> void:
	_viewport = vp
	_kamerscene = scene

func _ready() -> void:
	_kamer_nu = "receptie" if Rooms.bestaat("receptie") else ""
	_bouw_dingen()
	_bouw_personeel()
	_luister_naar_tabblad()
	# a hotel begun or read: nobody is hidden in it (`verstop`)
	State.veranderd.connect(_toon_alle)

## Hidden tab: the think tick stops completely and the clock restarts on
## return — it never catches up three heartbeats (world.md §6.6).
func _luister_naar_tabblad() -> void:
	if not OS.has_feature("web"):
		return
	_js_zicht = JavaScriptBridge.create_callback(_op_zichtbaarheid)
	var doc = JavaScriptBridge.get_interface("document")
	if doc != null:
		doc.addEventListener("visibilitychange", _js_zicht)

func _op_zichtbaarheid(_args: Array) -> void:
	var verborgen = JavaScriptBridge.eval("document.hidden", true)
	pauzeer(bool(verborgen))

func _notification(wat: int) -> void:
	if wat == NOTIFICATION_APPLICATION_PAUSED:
		pauzeer(true)
	elif wat == NOTIFICATION_APPLICATION_RESUMED:
		pauzeer(false)

func pauzeer(aan: bool) -> void:
	if _pauze == aan:
		return
	_pauze = aan
	_tijd = 0.0
	if not aan:
		_vuil = true

func gepauzeerd() -> bool:
	return _pauze

func _process(delta: float) -> void:
	if not _pauze:
		_tijd += delta
		var tikken := 0
		while _tijd >= TIK and tikken < MAX_INHAAL:
			_tijd -= TIK
			tikken += 1
			_tik()
		if _tijd > TIK * 6.0:
			_tijd = 0.0
		_reis_stap(delta)
		if _glijdt():
			_vuil = true          # somebody is between two ticks: every frame counts
		_stil_tijd += delta
		if _stil_tijd >= 0.4:     # nothing moved: one lazy redraw, as in the HTML
			_stil_tijd = 0.0
			_vuil = true
	if _vuil and _kamerscene != null:
		_kamerscene.queue_redraw()
		_vuil = false
		getekend.emit()
	Hits.plaats()

func vuil() -> void:
	_vuil = true
	_stil_tijd = 0.0

## How far the world is between two think ticks, 0..1 — the room scene glides
## the animals over that fraction so 15 Hz thinking draws smoothly.
func glij() -> float:
	return 0.0 if rust() else clampf(_tijd / TIK, 0.0, 1.0)

func _glijdt() -> bool:
	for d in _dieren.values():
		if d.kamer == _kamer_nu and (not is_equal_approx(d.px, d.x) or not is_equal_approx(d.pz, d.z)):
			return true
	return false

## Reduced motion (architecture.md §5.1): nothing moves, the camera jumps,
## there are no particles and a walk resolves in the same frame.
func rust() -> bool:
	return Ui.rust_modus()

# ------------------------------------------------------------ kader en maat

## Called by the world frame Control whenever its rectangle changes.
func meet(rect: Rect2) -> void:
	if rect.size.x < 1.0 or rect.size.y < 1.0:
		return
	var oud := _kader
	_kader = rect
	# The maths bar of PLAN.md §3.1 is measured on the frame and the world is
	# fitted ABOVE it, so its height has to be known BEFORE the scale is
	# taken.  Asking for it afterwards would mean two `kader_veranderd` per
	# resize, the first one carrying a scale that is already wrong.
	_balk = maxf(0.0, Ui.balk_bepaal())
	_zij = maxf(0.0, Ui.balk_zij())
	_herbouw()
	if oud != _kader:
		kader_veranderd.emit(_kader, _schaal)

## Scale, canvas and camera again for the frame as it stands right now.
func _herbouw() -> void:
	var cam_was := _cam
	var schaal_was := _schaal.duplicate()
	_bereken_schaal()
	if _viewport != null:
		var canvas := Vector2i(
			maxi(1, JsGetal.rond(_kader.size.x * _schaal["dicht"])),
			maxi(1, JsGetal.rond(_kader.size.y * _schaal["dicht"])))
		if _viewport.size != canvas:
			_viewport.size = canvas
	_cam_doel = cam_doel(Rooms.get_kamer(_kamer_nu))
	if _reis >= 1.0:
		_cam = _cam_doel
		_wissel_zacht(cam_was, schaal_was)
	_vuil = true

## An upright phone moves the border between room and panel when a game starts or
## ends, and may step closer: the room glides there, or — another scale — fades in.
func _wissel_zacht(cam_was: Vector2, schaal_was: Dictionary) -> void:
	if not UiThema.is_staand(_kader.size) or not levendig() \
			or str(schaal_was.get("kamer", "")) != _kamer_nu:
		return
	var zelfde := is_equal_approx(float(schaal_was.get("k", 0.0)), float(_schaal["k"])) \
		and is_equal_approx(float(schaal_was.get("dicht", 0.0)), float(_schaal["dicht"]))
	if zelfde and cam_was.is_equal_approx(_cam_doel):
		return
	_reis = 0.0
	_reis_duur = WISSEL_S
	_reis_zij = cam_was - _cam_doel if zelfde else Vector2.ZERO
	_cam = _cam_doel + _reis_zij

## PLAN.md §3.1 — the units at the bottom of the frame the maths bar takes.
## The world gives way: the room is re-fitted in what is left and the camera
## drops the floor above the paper, so the bar covers no world at all.
##
## `Ui` is the one that measures it, and `meet()` asks before every fit; this
## setter is for a height that changes WITHOUT the frame changing — a card
## docking or letting go mid-turn, and the shape hysteresis of `B5`.
##
## The height is 0 for all the time no card stands in the bar, which is most
## of the game.  That is the owner's rule of 2026-09-19 and the reason this
## task lands without moving a single existing number: with `_balk == 0` every
## line below is the line it used to be.
func zet_balk(h: float, zij: float = 0.0) -> void:
	var nieuw := maxf(0.0, h)
	var nieuw_zij := maxf(0.0, zij)
	if is_equal_approx(nieuw, _balk) and is_equal_approx(nieuw_zij, _zij):
		return
	_balk = nieuw
	_zij = nieuw_zij
	if _kader.size.x < 1.0 or _kader.size.y < 1.0:
		return
	_herbouw()
	kader_veranderd.emit(_kader, _schaal)

## What the bar takes of the frame right now.  0 while nothing is docked.
func balk_hoog() -> float:
	return _balk

func kader_rect() -> Rect2:
	return _kader

## The side bar (a phone on its side, 2026-12-17): on a frame that is short in
## the tall direction the docked sum card stands in a COLUMN along the right
## edge instead of a strip along the bottom, and the room is fitted and centred
## in what is left of the width.  0 for all the time nothing is docked there.
func zij_breed() -> float:
	return _zij

## The part of the frame a game may lay its own things out in: the frame
## without the side bar's column.  The same rectangle as `kader_rect()` while
## no card stands in the side bar — which is always on a tablet.
func speel_rect() -> Rect2:
	return Rect2(_kader.position, Vector2(maxf(1.0, _kader.size.x - _zij), _kader.size.y))

func hermeet() -> void:
	meet(_kader)

# ------------------------------------------------------------ dichtbij (staand)

## On an upright phone the whole room is 360 units wide, and a punnet of ten
## strawberries in it is three millimetres.  A game whose numbers lie IN the room
## (no big board of its own) names the part it plays on — `definitie().dichtbij`
## = {"van": Vector2(x, z), "tot": Vector2(x, z), "hoog": voxels} — and while it
## runs the camera stands closer there: fitted to that part, at most
## `DICHTBIJ_MAX` times the room's own scale, never so that the floor's edge is
## pulled over the panel.  One place for the whole game: a camera that followed
## the animal would move the buttons under the finger.  Everything that asks
## `scherm`/`mik_punt` follows.  Empty, or any other frame: the whole room.
const DICHTBIJ_MAX := 2.0
const WISSEL_S := 0.3
var _dichtbij: Dictionary = {}
var _dichtbij_kamer := ""         ## only there: a child may follow his animal elsewhere

func zet_dichtbij(vak: Dictionary, kamer_id := "") -> void:
	if vak == _dichtbij and kamer_id == _dichtbij_kamer:
		return
	_dichtbij = vak
	_dichtbij_kamer = kamer_id
	if UiThema.is_staand(_kader.size) and _kader.size.x >= 1.0:
		_herbouw()
		kader_veranderd.emit(_kader, _schaal)

## The part of the room the camera shows, in voxel-px of the room's own box:
## [left, right, top, bottom].  Empty = the whole room.
func _dichtbij_box() -> Array:
	if _dichtbij.is_empty() or _dichtbij_kamer != _kamer_nu or not UiThema.is_staand(_kader.size):
		return []
	var van: Vector2 = _dichtbij["van"]
	var tot: Vector2 = _dichtbij["tot"]
	var hoog := float(_dichtbij.get("hoog", 30.0)) * Art.HG
	return [(van.x - tot.y) * Art.S, (tot.x - van.y) * Art.S,
		(van.x + van.y) * Art.S * 0.5 - hoog, (tot.x + tot.y) * Art.S * 0.5]

func kijkt_dichtbij() -> bool:
	return not _dichtbij_box().is_empty()

## `World.schaal()` — {g, dicht, k, q, pxPerVoxelX, pxPerVoxelY, pxPerHoogte}.
func schaal() -> Dictionary:
	return _schaal.duplicate()

func px_per_hoogte() -> float:
	return _schaal["pxPerHoogte"]

## world.md §1.9 `schermDicht()`, with the tablet cap of art-sound-rules §18.3.
func scherm_dicht() -> float:
	var dpr := 1.0
	if DisplayServer.has_method("screen_get_scale"):
		dpr = maxf(1.0, DisplayServer.screen_get_scale())
	var kort := minf(_kader.size.x, _kader.size.y)
	if dpr > 2.0 and kort < DICHT_KLEIN:
		return 2.0
	# an upright tablet: a unit is `UiThema.zoom` CSS pixels (2026-12-28), so the
	# room is drawn that much denser — or it would be a phone's picture blown up
	return minf(3.0, dpr * UiThema.zoom)

## world.md §1.9 `maatVan()`: q, then the whole-number g, then dicht.
func _bereken_schaal() -> void:
	var r := Rooms.get_kamer(_kamer_nu)
	var d := scherm_dicht()
	var box_w := 200.0
	var nodig_h := 150.0
	var heel_w := 200.0
	var heel_h := 150.0
	if r != null:
		# the room's CORE is what must fit (`Rooms.kader_zicht`): the whole room
		# where it has none
		var box := Rooms.kader_zicht(r)
		box_w = float(box[1] - box[0])
		nodig_h = nodig_hoog(r)
		var heel := Rooms.kader(r)
		heel_w = float(heel[1] - heel[0])
		heel_h = float(heel[3] - heel[2]) - maxf(0.0, float(-heel[2] - WAND_ZICHT))
	# The maths bar comes off the top of the height budget before anything is
	# fitted: the room is drawn in the frame MINUS the strip (PLAN.md §3.1).
	var q := minf((maxf(240.0, _kader.size.x - _zij) - 4.0) / box_w,
			maxf(120.0, _kader.size.y - 4.0 - _balk) / nodig_h)
	q = maxf(q, 0.01)
	var dichtbij := _dichtbij_box()
	if not dichtbij.is_empty():
		# A game's own part is measured against the WHOLE room, as it was before a
		# room had a core: never farther off than the whole room, at most twice as
		# close — or never less close than the core is while the child walks.  So
		# a part a game chose keeps the camera it had.
		var q_heel := maxf(0.01, minf((maxf(240.0, _kader.size.x - _zij) - 4.0) / heel_w,
				maxf(120.0, _kader.size.y - 4.0 - _balk) / heel_h))
		q = clampf(minf((_kader.size.x - 8.0) / maxf(1.0, dichtbij[1] - dichtbij[0]),
			(_kader.size.y - _balk - 12.0) / maxf(1.0, dichtbij[3] - dichtbij[2])),
			q_heel, maxf(q, q_heel * DICHTBIJ_MAX))
	var ng := clampi(JsGetal.rond(q * d), 2, 4)
	if float(ng) / d < q * 0.9:
		ng = clampi(JsGetal.plafond(q * d), 2, 4)
	var dicht := maxf(d, float(ng) / q)
	var k := float(ng) / dicht
	_schaal = {"g": ng, "dicht": dicht, "k": k, "q": k,
			"pxPerVoxelX": 2.0 * k, "pxPerVoxelY": k, "pxPerHoogte": 2.0 * k,
			"kamer": _kamer_nu}

## The floor plus a 56 voxel-px strip of wall must always fit; bare wall above
## that may be cut off.  The floor never may be.
func nodig_hoog(r: Rooms.Kamer) -> float:
	var box := Rooms.kader_zicht(r)
	return float(box[3] - box[2]) - maxf(0.0, float(-box[2] - WAND_ZICHT))

## world.md §1.9 `camDoel()` — the floor stays whole; bare wall is cut at the top.
func cam_doel(r: Rooms.Kamer) -> Vector2:
	if r == null or _viewport == null:
		return Vector2.ZERO
	var heel := Rooms.kader(r)
	var box := Rooms.kader_zicht(r)
	var g: int = _schaal["g"]
	var dicht: float = _schaal["dicht"]
	var w := float(_viewport.size.x)
	var h := float(_viewport.size.y)
	# the side bar's column is not the room's: centre in what is left of it
	var breed := w - _zij * dicht
	var cx := breed / 2.0 - float(heel[0] + heel[1]) / 2.0 * g
	# A room with a core that is wider than the glass: the core in the middle,
	# and never air beside a tip while the other tip is cut off.
	if float(heel[1] - heel[0]) * g > breed:
		cx = clampf(breed / 2.0 - float(box[0] + box[1]) / 2.0 * g,
			breed - float(heel[1]) * g, -float(heel[0]) * g)
	var over := h - float(box[3] - box[2]) * g
	# The strip of the maths bar is part of what the camera keeps free under
	# the room, so the room ends ABOVE the paper in both branches (§3.1).
	var onder := minf((KADER_ONDER + _balk) * dicht, maxf(0.0, over))
	# The lowest the box may ever hang: its bottom edge against the top of the
	# bar, with the same four pixels of air the old bottom edge had.
	var laagst := h - 4.0 - _balk * dicht - float(box[3]) * g
	var cy := laagst
	# The upright phone: the room stands ON the panel and everything it leaves
	# free is over it, in one piece, for its signs and a game's big board.
	if UiThema.is_staand(_kader.size):
		var vak := _dichtbij_box()
		if vak.is_empty():
			return Vector2(cx, laagst)
		# the part the game plays on in the middle of what is over the panel, but
		# never air under the floor, nor (indoors) beside the walls
		var kx: float = w * 0.5 - (vak[0] + vak[1]) * 0.5 * g
		if not r.erf and float(heel[1] - heel[0]) * g > w:
			kx = clampf(kx, w - 2.0 - float(heel[1]) * g, 2.0 - float(heel[0]) * g)
		var ky: float = (h - _balk * dicht) * 0.5 - (vak[2] + vak[3]) * 0.5 * g
		return Vector2(kx, maxf(ky, laagst))
	if over >= 0.0:
		# It does fit: centre it in what is left, minus the strip the camera
		# keeps free underneath.  But `over` is measured on the WHOLE box
		# while the fit above only had to make `nodig_hoog` fit (bare wall may
		# be cut off), so the air under the room can be far less than the bar
		# is tall — and then centring would drop the floor straight into the
		# paper.  The lowest the box may hang is the same edge the other
		# branch uses.
		cy = minf((over - onder) / 2.0 - float(box[2]) * g, laagst)
	return Vector2(cx, cy)

func cam() -> Vector2:
	return _cam

## 0.35 -> 1 while the camera slides, so the room fades in with its own move.
func reis_alfa() -> float:
	return 1.0 if _reis >= 1.0 else REIS_ALFA + (1.0 - REIS_ALFA) * _ease(_reis)

func _ease(t: float) -> float:
	return 2.0 * t * t if t < 0.5 else 1.0 - pow(-2.0 * t + 2.0, 2.0) / 2.0

func _reis_stap(delta: float) -> void:
	if _reis >= 1.0:
		return
	_reis = minf(1.0, _reis + delta / _reis_duur)
	_cam = _cam_doel + _reis_zij * (1.0 - _ease(_reis))
	_vuil = true

# ------------------------------------------------------------- projectie

## Canvas px inside the world SubViewport (world.md §0), with the camera where
## it is RIGHT NOW — this is what the drawing uses.
func scherm(x: float, z: float, y: float = 0.0) -> Vector2:
	var g: float = float(_schaal["g"])
	return Vector2(
		_cam.x + (x - z) * Art.S * g,
		_cam.y + (x + z) * (Art.S / 2.0) * g - y * Art.HG * g)

## The same point with the camera where it is GOING.  During the 300 ms slide
## the hotspots already sit at their destination, so a tap halfway through
## lands on the right object (world.md §1.9).
func scherm_doel(x: float, z: float, y: float = 0.0) -> Vector2:
	var g: float = float(_schaal["g"])
	return Vector2(
		_cam_doel.x + (x - z) * Art.S * g,
		_cam_doel.y + (x + z) * (Art.S / 2.0) * g - y * Art.HG * g)

## The point in frame units (css px) — what a hotspot or a card uses.
func mik_punt(x: float, z: float, y: float = 0.0) -> Vector2:
	return scherm_doel(x, z, y) / _schaal["dicht"]

## `World.mik(obj)` — the aim point of a decor piece, a slot or a raw point.
func mik(obj: Variant, kamer_id: String = "") -> Dictionary:
	if obj is Dictionary:
		return obj
	if obj is String:
		var k: String = kamer_id if kamer_id != "" else _kamer_nu
		var los := decor_plek(obj, k)
		if not los.is_empty():
			return los
		var r := Rooms.get_kamer(k)
		if r != null:
			if r.slots.has(obj):
				return r.slots[obj]
			for stuk in r.decor:
				if stuk["n"] == obj:
					return stuk
	return {}

## The screen rectangle a model occupies, in frame units.  Hotspots need it to
## guarantee 0 % coverage; it comes straight from the baked plate — the turned
## plate when the piece stands turned (`rot`), or a turned board or bed got the
## box of the unturned one.
func vlak_van(model: String, x: float, z: float, y: float, params: Dictionary = {},
		anker := Vector2.ZERO, rot := 0) -> Rect2:
	var p = plaat(model, _schaal["g"], params, rot)
	if p == null:
		return Rect2()
	var g: float = float(_schaal["g"])
	var dicht: float = _schaal["dicht"]
	var mid := scherm_doel(x, z, y)
	var ank := Vector2(
		(anker.x - anker.y) * Art.S * g,
		(anker.x + anker.y) * (Art.S / 2.0) * g)
	return Rect2((mid + Vector2(p.dx, p.dy) - ank) / dicht, Vector2(p.w, p.h) / dicht)

## The screen rectangle of a door opening, in frame units (I1 finding 5).
##
## A door is not a model: `scenes/vloer.gd` cuts the hole out of the wall, so
## its rectangle is that hole projected — the door point plus the opening's own
## width and the height the wall drawing uses (`Rooms.deur_hoog`).  Without it a
## door button had nothing to stay off and `Hits.dekking()` proved nothing for
## it.  A garden gate cuts no hole: its rectangle is the gate model standing in
## the fence line (`hek_x` / `hek_z`), as tall as that gate — measured on the
## door line instead, the pool gate's button landed on the gate itself.
func vlak_van_deur(kamer_id: String, naar: String) -> Rect2:
	var r := Rooms.get_kamer(kamer_id)
	if r == null:
		return Rect2()
	for dr in r.deuren:
		if str(dr.get("naar", "")) != naar:
			continue
		var a := float(dr.get("at", 0))
		var b := a + float(dr.get("breed", 12))
		var h := float(Rooms.deur_hoog(r, dr))
		var langs_z := str(dr.get("wand", "z")) == "z"
		var lijn := 0.0
		if bool(dr.get("poort", false)):
			lijn = float(r.hek_z if langs_z else r.hek_x)
		var randen: Array = [[a, lijn], [b, lijn]] if langs_z else [[lijn, a], [lijn, b]]
		var hoeken: Array[Vector2] = []
		for xz in randen:
			hoeken.append(mik_punt(float(xz[0]), float(xz[1]), 0.0))
			hoeken.append(mik_punt(float(xz[0]), float(xz[1]), h))
		var vak := Rect2(hoeken[0], Vector2.ZERO)
		for p in hoeken:
			vak = vak.expand(p)
		return vak
	# by lift: its one opening, whichever floor it goes to
	if Rooms.via_lift(kamer_id, naar):
		return vlak_van_lift(kamer_id)
	return Rect2()

## The screen rectangle of the lift in a room (`Kamer.lift`): its opening,
## measured exactly as a door's (`vlak_van_deur`), so its sign hangs where a
## door's sign hangs — only the opening, never the floor lights over the lintel:
## counted in (2026-09-24), they lifted the sign a band and on a phone it took
## the place over the head of a guest in front of it.  `Rect2()` for a room the
## lift does not stop in.
func vlak_van_lift(kamer_id: String = "") -> Rect2:
	var r := Rooms.get_kamer(kamer_id if kamer_id != "" else _kamer_nu)
	if r == null or r.lift.is_empty():
		return Rect2()
	var dr: Dictionary = r.lift
	var a := float(dr.get("at", 0))
	var b := a + float(dr.get("breed", 12))
	var h := float(Rooms.deur_hoog(r, dr))
	var randen: Array = [[a, 0.0], [b, 0.0]] if str(dr.get("wand", "z")) == "z" \
		else [[0.0, a], [0.0, b]]
	var vak := Rect2(mik_punt(float(randen[0][0]), float(randen[0][1]), 0.0), Vector2.ZERO)
	for xz in randen:
		vak = vak.expand(mik_punt(float(xz[0]), float(xz[1]), 0.0))
		vak = vak.expand(mik_punt(float(xz[0]), float(xz[1]), h))
	return vak

## The screen rectangle of a room's front door (`Kamer.ingang`, the receptie
## only), in frame units: the opening and its frame, as tall as every door
## (`Rooms.deur_hoog`) plus the lintel.  `Rect2()` for a room without one.  The
## front door is no door of the graph, so no door button stands on it and
## `vlak_van_deur` does not know it; this is its box for whatever has to keep
## off it or measure against it.
func vlak_van_ingang(kamer_id: String = "") -> Rect2:
	var r := Rooms.get_kamer(kamer_id if kamer_id != "" else _kamer_nu)
	if r == null or r.ingang.is_empty():
		return Rect2()
	var a := float(r.ingang.get("at", 0)) - 1.0
	var b := a + float(r.ingang.get("breed", 12)) + 2.0
	var h := float(Rooms.deur_hoog(r, r.ingang)) + 2.0
	var wand := str(r.ingang.get("wand", "z"))
	var randen: Array = [[0.0, a], [0.0, b]]
	if wand == "z":
		randen = [[a, 0.0], [b, 0.0]]
	elif wand == "voor":
		# the front edge z = d, where the lobby's front door stands at the rug
		randen = [[a, float(r.d)], [b, float(r.d)]]
	var vak := Rect2(mik_punt(float(randen[0][0]), float(randen[0][1]), 0.0), Vector2.ZERO)
	for xz in randen:
		vak = vak.expand(mik_punt(float(xz[0]), float(xz[1]), 0.0))
		vak = vak.expand(mik_punt(float(xz[0]), float(xz[1]), h))
	return vak

## The screen rectangle of the reception desk (`Kamer.balie`), in frame units.
##
## The desk carries the bell, the till, the guest book and the lamp — everything
## the child taps at the counter — so a fixed card may hang OVER the world but
## never over this box (V1 finding 4).  It is the footprint projected at floor
## level and at the desk top, so the front face counts too.
const BALIE_HOOG := 16.0

func vlak_van_balie(kamer_id: String = "") -> Rect2:
	var r := Rooms.get_kamer(kamer_id if kamer_id != "" else _kamer_nu)
	if r == null or (r.balie as Dictionary).is_empty():
		return Rect2()
	var x0 := float(r.balie["x0"])
	var x1 := float(r.balie["x1"])
	var z0 := float(r.balie["z0"])
	var z1 := float(r.balie["z1"])
	var vak := Rect2(mik_punt(x0, z0, 0.0), Vector2.ZERO)
	for hoek in [[x0, z0], [x1, z0], [x1, z1], [x0, z1]]:
		vak = vak.expand(mik_punt(hoek[0], hoek[1], 0.0))
		vak = vak.expand(mik_punt(hoek[0], hoek[1], BALIE_HOOG))
	return vak

## The desk as the button layer keeps off it: the plate of every piece that
## stands on the `Kamer.balie` footprint — the two desk halves and the bell,
## till, flowers, book and lamp on top — instead of the one box round the
## whole footprint.  The desk runs diagonally across the screen, so that box
## is mostly FLOOR: the whole strip in front of the counter, where a guest
## checks in, was off limits, and the check-in card, the family bubbles and the
## bill's hints were pushed out into the room far from the counter (owner,
## 2026-09-23: "helemaal niet relevant aan waar de tekst geplaatst is").
func vlakken_van_balie(kamer_id: String = "") -> Array[Rect2]:
	var uit: Array[Rect2] = []
	var k := kamer_id if kamer_id != "" else _kamer_nu
	var r := Rooms.get_kamer(k)
	if r == null or (r.balie as Dictionary).is_empty():
		return uit
	var x0 := float(r.balie["x0"])
	var x1 := float(r.balie["x1"])
	var z0 := float(r.balie["z0"])
	var z1 := float(r.balie["z1"])
	var stukken: Array = []
	stukken.append_array(r.decor)
	stukken.append_array(dingen(k))      # the desk lamp is a movable thing
	for stuk in stukken:
		var x := float(stuk.get("x", 0.0))
		var z := float(stuk.get("z", 0.0))
		if x < x0 or x > x1 or z < z0 or z > z1:
			continue
		var model := str(stuk.get("model", stuk.get("n", "")))
		if model.is_empty() or not Art.heeft_model(model):
			continue
		var v := vlak_van(model, x, z, float(stuk.get("y", 0.0)), stuk.get("params", {}),
			Vector2.ZERO, int(stuk.get("rot", 0)))
		if v.size.x > 0.0 and v.size.y > 0.0:
			uit.append(v)
	return uit

## The rectangle of one guest, from its own plate — used by the hotspot layer.
func vlak_van_dier(id: String) -> Rect2:
	var d: Dier = _dieren.get(id)
	if d == null:
		return Rect2()
	return vlak_van(d.model, d.x, d.z, d.hoogte, d.params, Art.DIER_ANKER)

## The rectangle a guest takes standing quietly (`rust`, his own outfit) at
## floor point (x, z) — for a button or card that waits for him there.  It
## does not change with the frame he is drawn in: his walk, his wings, a blink
## or a wag gave the check-in card a box that changed every frame, and the
## 🍬 Snoeppot button jumped with it (owner, 2026-12-06, `tests/test_flikker.gd`).
func vlak_in_rust(id: String, x: float, z: float) -> Rect2:
	var d: Dier = _dieren.get(id)
	if d == null:
		return Rect2()
	return vlak_van(d.model, x, z, 0.0,
		{"pose": "rust", "acc": ArtGasten.acc_sleutel(d.acc)}, Art.DIER_ANKER)

## Where the name plate of a guest hangs, in frame units (world.md §2.10).
func naam_punt(id: String) -> Vector2:
	var d: Dier = _dieren.get(id)
	if d == null:
		return Vector2.ZERO
	var g: float = float(_schaal["g"])
	var p := scherm_doel(d.x, d.z, 0.0)
	p.y += (-(30.0 * Art.HG + 8.0) + d.bob + d.lift) * g
	return p / _schaal["dicht"]

# ------------------------------------------------------------------ kamers

func kamer_nu() -> String:
	return _kamer_nu

## world.md §1.9 — re-measure first (the new room may have another `g`), then
## slide the camera in from the side while the frame fades in.
func naar(kamer_id: String) -> void:
	if not Rooms.bestaat(kamer_id) or kamer_id == _kamer_nu:
		return
	var oud := _kamer_nu
	_kamer_nu = kamer_id
	# the beds a game hid in the room you leave are back when you look again
	_bed_weg.erase(oud)
	_bereken_schaal()
	hermeet()
	_cam_doel = cam_doel(Rooms.get_kamer(kamer_id))
	var lijst := Rooms.lijst()
	var later := lijst.find(kamer_id) > lijst.find(oud)
	var op := Rooms.etage(kamer_id) - Rooms.etage(oud)
	if rust() or _kader.size.x < 1.0 or _viewport == null:
		_reis = 1.0
		_cam = _cam_doel
	elif op != 0 and Rooms.bestaat(oud):
		# another floor, by lift — the new floor slides in from above when
		# you go up, from below when you go down
		_reis = 0.0
		_reis_duur = LIFT_S
		_reis_zij = Vector2(0.0, (-LIFT_OP if op > 0 else LIFT_OP) * float(_viewport.size.y))
		_cam = _cam_doel + _reis_zij
	else:
		_reis = 0.0
		_reis_duur = REIS_S
		_reis_zij = Vector2((REIS_ZIJ if later else -REIS_ZIJ) * float(_viewport.size.x), 0.0)
		_cam = _cam_doel + _reis_zij
	_vuil = true
	_personeel_groet(kamer_id)
	kamer_veranderd.emit(kamer_id)

func reist() -> bool:
	return _reis < 1.0

# ------------------------------------------------------------- los decor
##
## `World.decor(kamer, o)` — a game's own loose decor (world.md §1.7).  Not
## saved; owned by the game that placed it; wiped when another game starts.

const LOS_MAX := 48                ## pieces of loose decor per room

var _decor: Dictionary = {}        ## kamer -> {id -> stuk}
var _decor_versie := 0

## Create or update one piece.  Returns a COPY, or {} on: unknown room, missing
## id, unknown model, a piece owned by another game, or a full room.
func decor(kamer_id: String, o: Dictionary) -> Dictionary:
	if not Rooms.bestaat(kamer_id):
		return {}
	var id: String = o.get("id", "")
	var model: String = o.get("model", "")
	if id.is_empty() or not Art.heeft_model(model):
		return {}
	if not _decor.has(kamer_id):
		_decor[kamer_id] = {}
	var kamer: Dictionary = _decor[kamer_id]
	var door: String = o.get("door", Games.actief())
	if kamer.has(id) and kamer[id]["door"] != door:
		return {}
	if not kamer.has(id) and kamer.size() >= LOS_MAX:
		return {}
	var stuk := {
		"id": id, "model": model, "kamer": kamer_id,
		"x": float(o.get("x", 0.0)), "z": float(o.get("z", 0.0)),
		"hoog": float(o.get("hoog", o.get("y", 0.0))),
		"rot": int(o.get("rot", 0)), "ver": bool(o.get("ver", false)),
		"params": o.get("params", {}), "door": door,
	}
	kamer[id] = stuk
	_decor_versie += 1
	vuil()
	return stuk.duplicate(true)

func decor_weg(kamer_id: String, id: String) -> bool:
	if not _decor.has(kamer_id) or not _decor[kamer_id].has(id):
		return false
	_decor[kamer_id].erase(id)
	_decor_versie += 1
	vuil()
	return true

func decor_lijst(kamer_id: String = "") -> Array:
	var uit: Array = []
	for k in _decor.keys():
		if kamer_id != "" and k != kamer_id:
			continue
		for stuk in _decor[k].values():
			uit.append(stuk.duplicate(true))
	return uit

## Where a piece stands, for a hotspot that hangs on it.
func decor_plek(id: String, kamer_id: String = "") -> Dictionary:
	for k in _decor.keys():
		if kamer_id != "" and k != kamer_id:
			continue
		if _decor[k].has(id):
			return _decor[k][id].duplicate(true)
	return {}

func decor_wis_eigenaar(door: String) -> void:
	for k in _decor.keys():
		for id in _decor[k].keys():
			if _decor[k][id]["door"] == door:
				_decor[k].erase(id)
	_decor_versie += 1
	vuil()

## Bumped on every change; the room scene rebuilds its nodes when it moves.
func decor_versie() -> int:
	return _decor_versie

# -------------------------------------------------------------- de dingen
##
## Two pieces of decor are movable "dingen" (world.md §1.3): the desk lamp and
## the food trolley.  They are lifted out of the room's decor list at boot, so
## a game can push them around without touching the room itself.

var _dingen: Dictionary = {}       ## id -> {id, model, kamer, x, z, hoog}
var _dingen_thuis: Dictionary = {} ## id -> the same record as it stood at boot

func _bouw_dingen() -> void:
	_dingen.clear()
	_dingen_thuis.clear()
	for kid in Rooms.lijst():
		var r := Rooms.get_kamer(kid)
		for i in range(r.decor.size() - 1, -1, -1):
			var stuk: Dictionary = r.decor[i]
			var sleutel: String = stuk.get("sleutel", "")
			if sleutel.is_empty() and stuk["n"] != "kar":
				continue
			var id := sleutel if sleutel != "" else "kar"
			_dingen[id] = {"id": id, "model": stuk["n"], "kamer": kid,
				"x": float(stuk["x"]), "z": float(stuk["z"]),
				"hoog": float(stuk.get("y", 0.0))}
			_dingen_thuis[id] = _dingen[id].duplicate()
			r.decor.remove_at(i)
		Rooms.bouw_af(r)

func ding(id: String) -> Dictionary:
	return _dingen.get(id, {}).duplicate()

## Where a thing stood when the world was built: the trolley in the kitchen at
## (48, 66), the desk lamp on the reception counter.  A game that pushes a thing
## through the hotel needs this to bring it back, because its entry button hangs
## on the thing itself (`Games._plek_van`) and would otherwise be unreachable in
## the room the thing belongs to.
func ding_thuis(id: String) -> Dictionary:
	return _dingen_thuis.get(id, {}).duplicate()

## Put a thing back: its home room, its home tile and the model it started with
## (`lampaan` -> `lamp`).  Redraws through `zet_ding`; the camera stays where it
## is, so a game may call this while the child is looking at another room.
func ding_thuis_zet(id: String) -> Dictionary:
	var thuis: Dictionary = _dingen_thuis.get(id, {})
	if thuis.is_empty():
		return {}
	return zet_ding(id, {"kamer": thuis["kamer"], "x": thuis["x"],
		"z": thuis["z"], "hoog": thuis["hoog"], "model": thuis["model"]})

func dingen(kamer_id: String = "") -> Array:
	var uit: Array = []
	for id in _dingen:
		if kamer_id == "" or _dingen[id]["kamer"] == kamer_id:
			uit.append(_dingen[id].duplicate())
	return uit

## Move a thing, change its model (`lamp` -> `lampaan`), or both.
func zet_ding(id: String, o: Dictionary) -> Dictionary:
	if not _dingen.has(id):
		return {}
	var stuk: Dictionary = _dingen[id]
	for sleutel in ["kamer", "x", "z", "hoog", "model"]:
		if o.has(sleutel):
			stuk[sleutel] = o[sleutel]
	vuil()
	return stuk.duplicate()

# ------------------------------------------------------------------ platen

const DRAAI_MAX := 24              ## rotated plates kept beside the Art cache

var _draai_cache: Dictionary = {}
var _draai_orde: Array[String] = []

## The plate of a model, with the quarter turns of `rot` applied.  `rot == 0`
## is the plain `Art.plaat()` and its LRU; a rotated piece is baked from the
## same voxel list through `Art.bak()` and kept in a small cache of its own, so
## the model registry does not need a rotation parameter (world.md §1.7).
func plaat(model: String, g: int, params: Dictionary = {}, rot: int = 0):
	if posmod(rot, 4) == 0:
		return Art.plaat(model, g, params)
	var sleutel := "%s|%d|%s|%d" % [model, g, JSON.stringify(params), posmod(rot, 4)]
	if _draai_cache.has(sleutel):
		_draai_orde.erase(sleutel)
		_draai_orde.append(sleutel)
		return _draai_cache[sleutel]
	var voxels := Art.model(model, params)
	if voxels.is_empty():
		return null
	var p = Art.bak(_roteer(voxels, rot), g)
	if p == null:
		return null
	_draai_cache[sleutel] = p
	_draai_orde.append(sleutel)
	while _draai_orde.size() > DRAAI_MAX:
		_draai_cache.erase(_draai_orde.pop_front())
	return p

## `rot` quarter turns about y — a real rotation, not a mirror (world.md §1.7):
##   rot 1: [x, y, z] -> [z, y, -x]
func _roteer(voxels: Array, rot: int) -> Array:
	var uit: Array = voxels
	for _ronde in posmod(rot, 4):
		var stap: Array = []
		for stuk in uit:
			var kopie: Dictionary = stuk.duplicate()
			kopie["x"] = stuk["z"]
			kopie["z"] = -int(stuk["x"])
			stap.append(kopie)
		uit = stap
	return uit

# ------------------------------------------------------------------ bakken

## `World.setBak(kamer, slot, 0..4)` — how full a feeding bowl is (world.md §2.8).
## `bak_veranderd` goes out only when the level really moves (V5, PLAN.md): the
## shell repaints the bowl button off that signal, and writing 4 over 4 says
## nothing, so it must not wake a repaint either.
func zet_bak(kamer_id: String, slot: String, niveau: int) -> int:
	var n := clampi(niveau, 0, 4)
	var oud := bak_stand(kamer_id, slot)
	_bakken["%s|%s" % [kamer_id, slot]] = n
	if oud != n:
		# the chew restarts with the change: the counter counts ticks chewed
		# since this bowl last moved, so every level costs KAUW_PER_NIVEAU
		_bak_kauw.erase("%s|%s" % [kamer_id, slot])
		bak_veranderd.emit(kamer_id, slot)
	vuil()
	return n

func bak_stand(kamer_id: String, slot: String) -> int:
	return _bakken.get("%s|%s" % [kamer_id, slot], 0)

## `Art.niveau(aantal, per)` — how many scoops map to which of the four levels.
func voer_niveau(aantal: int, per: int) -> int:
	return Art.niveau(aantal, per)

# ------------------------------------------------------------------ dieren

## Which model draws a guest of this species.  W4 may register the real models
## under the same names; if it only registers a bare `hond`, that is used.
func gast_model(kind: String) -> String:
	if Art.heeft_model("gast_" + kind):
		return "gast_" + kind
	if Art.heeft_model(kind):
		return kind
	return "gast_hond"

## Teleport.  Clears the route, the bed target and the lift; state `stil` for
## 12 ticks.  Without x/z it uses wander place `[(nr*3 + 1) % n]`.
func zet(id: String, kamer: String, x: float = NAN, z: float = NAN,
		o: Dictionary = {}) -> Dier:
	var d: Dier = _dieren.get(id)
	if d == null:
		d = Dier.new()
		d.id = id
		d.nr = _volgorde.size()
		_dieren[id] = d
		_volgorde.append(id)
	_breek(d, false)
	d.naam = o.get("naam", d.naam if d.naam != "" else id)
	d.kind = o.get("kind", d.kind)
	if o.has("acc"):
		d.acc = o["acc"]
	if o.has("nr"):
		d.nr = int(o["nr"])
	_zaai(d)
	if Rooms.bestaat(kamer):
		d.kamer = kamer
		_verstop_kamer(d)
	if is_nan(x) or is_nan(z):
		var r := Rooms.get_kamer(d.kamer)
		if r != null and not r.plekken.is_empty():
			var p: Array = r.plekken[(d.nr * 3 + 1) % r.plekken.size()]
			x = p[0]
			z = p[1]
		else:
			x = 0.0
			z = 0.0
	d.x = x
	d.z = z
	d.px = x
	d.pz = z
	d.route = []
	d.punten = []
	d.slaap_doel = ""
	d.slaap_kamer = ""
	d.hoogte = 0.0
	d.lift = 0.0
	d.v = 0.0
	d.staat = "stil"
	d.tikken = 12
	d.pose = "rust"
	_model_bij(d)
	vuil()
	return d

## The animal's own generator: same day, same guest, same wandering
## (architecture.md §13, Q-X1-1).  Never `Date.now()`.
func _zaai(d: Dier) -> void:
	var zaad := JsGetal.u32(Sommen.hash_tekst(d.id) ^ JsGetal.u32(_zaad_dag * 2654435761))
	d.rnd = Sommen.Prng.new(zaad)
	var r := d.rnd
	d.fase = r.volgende() * 6.283
	d.tempo = 0.78 + r.volgende() * 0.5
	d.staart_snel = 0.16 + r.volgende() * 0.2
	d.rustig = 0.6 + r.volgende() * 0.9
	d.wandel_kans = 0.34 + r.volgende() * 0.22
	d.blij_stijl = ["draai", "hup", "wiebel"][(d.nr + int(_zaad_dag)) % 3]
	var basis := 1.5 if d.kind == "konijn" else (1.0 if d.kind == "gans" else 1.3)
	d.vmax = basis * d.tempo
	d.stap_lengte = 0.26 if d.kind == "konijn" else (0.60 if d.kind == "gans" else 0.46)
	d.bob_hoog = 5.0 if d.kind == "konijn" else (1.4 if d.kind == "gans" else 2.1)
	# the two kinds of 2026-10-07, after the HTML's three so those stay exactly
	# what they were: the fox trots light, a little longer in the stride and
	# less bouncy than the puppy; the pig waddles in short steps at the
	# goose's pace with a small bob (and a little sway, `_loop_beeld`)
	if d.kind == "vos":
		d.vmax = 1.4 * d.tempo
		d.stap_lengte = 0.54
		d.bob_hoog = 1.6
	elif d.kind == "varken":
		d.vmax = 1.0 * d.tempo
		d.stap_lengte = 0.40
		d.bob_hoog = 0.9
	elif GANG_NIEUW.has(d.kind):
		var gang: Array = GANG_NIEUW[d.kind]
		d.vmax = float(gang[0]) * d.tempo
		d.stap_lengte = float(gang[1])
		d.bob_hoog = float(gang[2])

## The day seeds every animal; call it from `Hotel.morgen()`.
func zet_dag(dag: int) -> void:
	_zaad_dag = maxi(1, dag)
	_rnd.seed = JsGetal.u32(dag * 2654435761)
	for d in _dieren.values():
		_zaai(d)
	# a new day (and every start of the hotel, `Hotel.herstel_wereld`): whoever
	# was hidden somewhere is out again (`verstop`)
	_toon_alle()

func _model_bij(d: Dier) -> void:
	d.model = gast_model(d.kind)
	d.params = {"pose": d.pose if d.beeld.is_empty() else d.beeld,
		"acc": ArtGasten.acc_sleutel(d.acc)}

func dier(id: String) -> Dier:
	return _dieren.get(id)

## The guests in check-in order: every guest of the hotel, or the ones in room
## `kamer`.  A guest hidden in that room (`verstop`: inside the photo booth) is
## not in the room's list — the list the room scene draws its guests, their
## shadows and name plates from, the overlay hangs a 💤 on and `Hits` keeps
## its buttons clear of.  `dier(id)` and the list of the whole hotel still have
## him.
func dieren(kamer: String = "") -> Array:
	var uit: Array = []
	for id in _volgorde:
		var d: Dier = _dieren[id]
		if kamer == "" or d.kamer == kamer:
			if kamer != "" and _verstopt.has(id) and verstopt(id):
				continue
			uit.append(d)
	return uit

func weg(id: String) -> void:
	var d: Dier = _dieren.get(id)
	if d == null:
		return
	# first, so a walk out that `_breek` ends sees that he is gone already
	_vertrek.erase(id)
	_balie.erase(id)
	_opsta.erase(id)
	_breek(d, false)
	_dieren.erase(id)
	_volgorde.erase(id)
	_verstopt.erase(id)       # gone from the hotel: out of hiding as well
	vuil()

## Bring the world in line with the save: every guest in its own room, sleepers
## in their bed.  `Hotel.start()` calls this after the furniture is restored.
func sync(gasten: Array) -> void:
	var gezien := {}
	for g in gasten:
		var id: String = g.get("id", "")
		if id.is_empty():
			continue
		gezien[id] = true
		_vertrek.erase(id)          # a guest of the hotel again: no longer on his way out
		var kamer: String = g.get("waar", g.get("kamer", "receptie"))
		if not Rooms.bestaat(kamer):
			kamer = "receptie"
		var d: Dier = _dieren.get(id)
		if d == null:
			d = zet(id, kamer, NAN, NAN, {"naam": g.get("naam", id),
				"kind": g.get("kind", "hond"), "acc": g.get("accessoires", [])})
		else:
			d.naam = g.get("naam", d.naam)
			d.kind = g.get("kind", d.kind)
			d.acc = g.get("accessoires", d.acc)
			_model_bij(d)
	for id in _volgorde.duplicate():
		if not gezien.has(id):
			if _vertrek.has(id):
				continue            # walking out through the front door (`vertrek`)
			weg(id)
	vuil()

## An accessory change is idempotent and always REPLACES the list.
##
## One piece per slot (the wardrobe, owner 2026-09-24): putting on a hat takes
## the hat he wore off (`ArtGasten.KLEDING`).  The HTML's three pieces are in
## three different slots, so for them nothing changed.  The list is written
## back into the guest's record as well: `sync` reads it from there, so a
## souvenir from the stall used to fall off at the next reload.
func accessoire(id: String, naam: String, aan: bool = true) -> Array:
	var d: Dier = _dieren.get(id)
	if d == null:
		return []
	var slot := ArtGasten.slot_van(naam)
	var uit: Array = []
	for a in ArtGasten.ACC_NAMEN:
		var heeft: bool = d.acc.has(a)
		if a == naam:
			heeft = aan
		elif aan and not slot.is_empty() and ArtGasten.slot_van(a) == slot:
			heeft = false
		if heeft:
			uit.append(a)
	d.acc = uit
	var g: Dictionary = State.gast_van(id)
	if not g.is_empty():
		g["accessoires"] = uit.duplicate()
	_model_bij(d)
	vuil()
	return uit.duplicate()

# -------------------------------------------------------- bewegen (world.md §2.5)

## `World.loopNaar(id, x, z, o)` — awaitable.  See `stappen`.
func loop_naar(id: String, x: float, z: float, o: Dictionary = {}) -> bool:
	return await stappen(id, [Vector2(x, z)], o)

## `World.stappen(id, punten, o)` — walk a list of points in the animal's own
## room.  Returns true when the last point was reached, false as soon as another
## order takes the animal over.  Never throws, never rejects.
##
##   o = {pose: "" | "zwem" | "spring", tempo: 1.0, per_stap: Callable, na: ""}
##
## Walking and swimming glide through the points and brake only for the last
## one; jumping deliberately does not glide.  A game MUST re-check `actief`
## after every await (architecture.md §6.2).
func stappen(id: String, punten: Array, o: Dictionary = {}) -> bool:
	var d: Dier = _dieren.get(id)
	if d == null:
		return false
	var lijst := _punten_van(punten)
	if lijst.is_empty():
		return true
	if str(o.get("pose", "")) in ["", "sjok"] \
			and not (o.get("per_stap", o.get("perStap", Callable())) as Callable).is_valid() \
			and not rust():
		# a walk (also the slow sulk out of a shop, `sjok`): every leg goes
		# round what stands in the room and round the water (`looppad`).  A
		# walk that counts its own points keeps them, or the count would be
		# off; swimming and jumping keep their exact line; reduced motion puts
		# him on the last point anyway.
		var weg: Array = []
		var van := Vector2(d.x, d.z)
		for p in lijst:
			weg.append_array(looppad(d.kamer, van, p))
			van = p
		lijst = weg
	_breek(d, false)
	d.beweeg_pose = o.get("pose", "")
	d.beweeg_tempo = maxf(0.05, float(o.get("tempo", 1.0)))
	d.per_stap = o.get("per_stap", o.get("perStap", Callable()))
	d.eind_pose = o.get("na", "wacht")
	d.land_hoogte = float(o.get("land_hoogte", NAN))
	if rust():
		for i in lijst.size():
			if d.per_stap.is_valid():
				d.per_stap.call(i, lijst[i])
		_zet_plek(d, lijst[lijst.size() - 1])
		d.punten = []
		_eind_staat(d)
		vuil()
		return true
	var op := Opdracht.new()
	d.opdracht = op
	d.punten = lijst
	d.stap_nr = 0
	d.staat = "spring" if d.beweeg_pose == "spring" else \
		("zwem" if d.beweeg_pose == "zwem" else "loop")
	d.na = d.eind_pose
	d.v = maxf(d.v, 0.14 * d.vmax)
	if d.staat == "spring":
		_spring_start(d)
	vuil()
	return await op.af

## The walking points to `doel` from where `d` stands: round what stands in the
## room and round the water (`looppad`).  Swimmers and jumpers keep their own
## line.
func _droog_pad(d: Dier, doel: Vector2) -> Array:
	return looppad(d.kamer, Vector2(d.x, d.z), doel)

# ---------------------------------------------------------------- looppaden
##
## The way round things (owner, 2026-09-24: "Dieren lopen ook vaak door objecten
## heen als ze naar andere maps toe lopen en ik ze volg").  Every leg a guest
## WALKS in a room — to the next door, through the room to the door after it,
## to his bed, his bowl, a game's spot, a wander place — goes round what stands
## there: `WereldLooppad` builds a grid of the room from `_hindernissen` and
## finds the way with A*, pulled straight into natural diagonals.  One grid per
## room, kept until what stands in the room changes: the key is the list
## itself, so a bought bed, a pushed trolley or a game's stall are in the very
## next walk, whichever way they got there.  Swimming, jumping and a walk that
## counts its own points (`per_stap`) keep their exact points.

var _looppaden: Dictionary = {}    ## kamer -> WereldLooppad

## Everything that stands on the floor of a room right now: the room's own
## (`Rooms.hindernissen`: decor, slots, water, the desk), the movable things
## standing there (the trolley, the desk lamp) and the loose decor of the games.
func _hindernissen(kamer_id: String) -> Array:
	var uit := Rooms.hindernissen(kamer_id)
	for id in _dingen:
		var ding: Dictionary = _dingen[id]
		if str(ding["kamer"]) == kamer_id:
			uit.append({"model": str(ding["model"]), "params": {}, "x": float(ding["x"]),
				"z": float(ding["z"]), "y": float(ding["hoog"]), "rot": 0, "ax": 0.0, "az": 0.0})
	if _decor.has(kamer_id):
		for stuk in (_decor[kamer_id] as Dictionary).values():
			if bool(stuk["ver"]):
				continue
			uit.append({"model": str(stuk["model"]), "params": stuk["params"],
				"x": float(stuk["x"]), "z": float(stuk["z"]), "y": float(stuk["hoog"]),
				"rot": int(stuk["rot"]), "ax": 0.0, "az": 0.0})
	return uit

## The walking grid of a room as it stands now; null for an unknown room.
func looppad_rooster(kamer_id: String) -> WereldLooppad:
	var r := Rooms.get_kamer(kamer_id)
	if r == null:
		return null
	var lijst := _hindernissen(kamer_id)
	var sleutel := "%d|%d|%s" % [r.w, r.d, str(lijst)]
	var oud: WereldLooppad = _looppaden.get(kamer_id)
	if oud != null and oud.sleutel == sleutel:
		return oud
	var stukken: Array = []
	for h in lijst:
		if not (h as Dictionary).has("model"):
			stukken.append(h)
			continue
		var kol := WereldLooppad.kolommen(str(h["model"]), h["params"], int(h["rot"]), float(h["y"]))
		if kol.is_empty():
			continue
		stukken.append({"kolommen": kol, "x": h["x"], "z": h["z"], "ax": h["ax"], "az": h["az"]})
	var nieuw := WereldLooppad.bouw(r.w, r.d, stukken)
	nieuw.sleutel = sleutel
	_looppaden[kamer_id] = nieuw
	return nieuw

## `World.looppad(kamer, van, naar)` — the points a guest walks from `van` to
## `naar` in this room, round everything that stands there: the points AFTER
## `van`, the last one exactly `naar`.  A free straight line is one point.  No
## grid (an unknown room) or no way found: the old walk, straight and round
## the water (`Rooms.om_het_water`).
func looppad(kamer_id: String, van: Vector2, naar: Vector2) -> Array:
	var rooster := looppad_rooster(kamer_id)
	var uit: Array = [] if rooster == null else rooster.pad(van, naar)
	if uit.is_empty():
		uit = Rooms.om_het_water(kamer_id, van, naar)
		uit.append(naar)
	return uit

## Can a guest stand on this spot of the room and walk there from `van`?  The
## wander places and anything else that is picked rather than asked for.
func _plek_haalbaar(rooster: WereldLooppad, van: Vector2, p: Vector2) -> bool:
	return rooster == null or (rooster.vrij(p) and rooster.bereikbaar(van, p))

## Only finite points count; `{x, z}`, `[x, z]` and `Vector2` are all accepted.
func _punten_van(punten: Array) -> Array:
	var uit: Array = []
	for p in punten:
		var v := Vector2.INF
		if p is Vector2:
			v = p
		elif p is Dictionary and p.has("x") and p.has("z"):
			v = Vector2(p["x"], p["z"])
		elif p is Array and p.size() >= 2:
			v = Vector2(p[0], p[1])
		if is_finite(v.x) and is_finite(v.y):
			uit.append(v)
	return uit

## Walk inside the current room, then take state `na`.  Not awaitable.
func ga(id: String, x: float, z: float, na: String = "") -> bool:
	var d: Dier = _dieren.get(id)
	if d == null:
		return false
	_breek(d, false)
	d.beweeg_pose = ""
	d.beweeg_tempo = 1.0
	d.per_stap = Callable()
	d.eind_pose = na
	d.na = na
	if rust():
		_zet_plek(d, Vector2(x, z))
		_eind_staat(d)
		vuil()
		return true
	d.punten = _droog_pad(d, Vector2(x, z))
	d.staat = "loop"
	vuil()
	return true

## Walk THROUGH the doors to another room.  Returns the path it will take.
## No path (same room, unknown room) is not an order at all: a swimmer or a
## running command is left alone.
func reis(id: String, kamer: String, o: Dictionary = {}) -> Array:
	var d: Dier = _dieren.get(id)
	if d == null or not Rooms.bestaat(kamer):
		return []
	var route := Rooms.pad(d.kamer, kamer)
	if route.size() < 2:
		return []
	_breek(d, false)
	# off to another room: out of hiding at once, seen walking to the door
	_verstopt.erase(id)
	d.route = route.slice(1)
	d.reis_doel = kamer
	d.reis_deuren = d.route.size()
	d.reis_klaar = 0
	d.been_van = Vector2(d.x, d.z)
	d.route_na = o.get("na", "")
	d.route_doel = Vector2.INF
	if o.has("x") and o.has("z"):
		d.route_doel = Vector2(o["x"], o["z"])
	d.beweeg_pose = ""
	# `tempo`: the pace of the walk in view (1.0 = his own; `ctx.wacht_op`
	# passes a game's hurry along)
	d.beweeg_tempo = maxf(0.05, float(o.get("tempo", 1.0)))
	d.per_stap = Callable()
	if rust():
		while not d.route.is_empty():
			_stap_door_deur(d)
		_klaar_met_route(d)
		vuil()
		return route
	_volgende_deur(d)
	vuil()
	reis_gestart.emit(id, kamer)
	return route

## Guests walking to `kamer` through the doors who are not there yet — the
## ones a "komt eraan" bubble is for (owner, 2026-09-14).
func onderweg_naar(kamer: String) -> Array[String]:
	var uit: Array[String] = []
	for id in _volgorde:
		var d: Dier = _dieren[id]
		if d.reis_doel == kamer and d.kamer != kamer:
			uit.append(id)
	return uit

## How far along his journey a guest is, 0..1, counted in doors: the doors
## passed plus the part of the leg he is on, over the doors of the whole trip.
## 1 the moment he steps into the room he is heading for.
func reis_voortgang(id: String) -> float:
	var d: Dier = _dieren.get(id)
	if d == null or d.reis_doel == "" or d.reis_deuren <= 0:
		return 1.0
	var deel := 0.0
	if not d.punten.is_empty() and d.been_lengte > 0.001:
		# the part of the way round everything (`looppad`) he has walked
		deel = clampf(1.0 - _rest_afstand(d) / d.been_lengte, 0.0, 1.0)
	return clampf((float(d.reis_klaar) + deel) / float(d.reis_deuren), 0.0, 1.0)

## The room a travelling guest steps out of into the room he is heading for —
## that is the door his bubble hangs on.
func reis_van(id: String) -> String:
	var d: Dier = _dieren.get(id)
	if d == null or d.reis_doel == "":
		return ""
	var route := Rooms.pad(d.kamer, d.reis_doel)
	return "" if route.size() < 2 else str(route[route.size() - 2])

## Go to bed (world.md §2.7).  Already in that room — or reduced motion — and
## the animal lies down straight away.
func slaap(id: String, kamer: String, slot: String) -> bool:
	var d: Dier = _dieren.get(id)
	var r := Rooms.get_kamer(kamer)
	if d == null or r == null or not r.slots.has(slot):
		return false
	var bed: Dictionary = r.slots[slot]
	if d.kamer == kamer or rust():
		_breek(d, false)
		d.slaap_doel = slot
		d.slaap_kamer = kamer
		d.kamer = kamer
		_verstop_kamer(d)
		_in_bed(d)
		vuil()
		return true
	# the walk first, THEN the bed target: `reis`/`ga` supersede the running
	# order, and superseding is exactly what clears a bed target
	if d.kamer != kamer:
		reis(d.id, kamer, {"x": bed["sx"], "z": bed["sz"], "na": "wacht"})
	else:
		ga(d.id, bed["sx"], bed["sz"], "wacht")
	d.slaap_doel = slot
	d.slaap_kamer = kamer
	return true

## Lie on the mattress: the bed's own point, `hoogte = MATRAS`, pose `lig`, and
## `face = −1` for a rotated bed — mirroring is exactly a quarter turn here.
func _in_bed(d: Dier) -> void:
	var r := Rooms.get_kamer(d.slaap_kamer)
	if r == null or not r.slots.has(d.slaap_doel):
		return
	var bed: Dictionary = r.slots[d.slaap_doel]
	d.kamer = d.slaap_kamer
	_verstop_kamer(d)
	_zet_plek(d, Vector2(bed["x"], bed["z"]))
	d.hoogte = MATRAS
	d.lift = -MATRAS * Art.HG
	d.face = -1 if (bed.get("draai", false) or bed.get("model", "") == "bedz") else 1
	d.staat = "slaap"
	d.pose = "lig"
	d.punten = []
	d.route = []
	d.v = 0.0
	_model_bij(d)

## Is this guest asleep in a bed?  The 💤 hang on this.
func slaapt(id: String) -> bool:
	var d: Dier = _dieren.get(id)
	return d != null and d.staat == "slaap"

## Walk to the eating place and eat (world.md §2.8).
func feed(ids: Array) -> void:
	var i := 0
	for id in ids:
		var d: Dier = _dieren.get(id)
		if d == null:
			continue
		var r := Rooms.get_kamer(d.kamer)
		var bak := _bak_van(r)
		if bak.is_empty():
			i += 1
			continue
		var zij := 7.0 if i % 2 == 0 else -7.0
		ga(id, bak["x"] - 13.0, bak["z"] + zij, "eet")
		i += 1

func _bak_van(r: Rooms.Kamer) -> Dictionary:
	if r == null:
		return {}
	for sid in r.slots:
		if r.slots[sid]["soort"] == "bak":
			var kopie: Dictionary = r.slots[sid].duplicate()
			kopie["slot"] = sid
			return kopie
	return {}

## Eat where you stand — the trolley delivers, nobody has to walk (games-a §7).
func feest(ids: Array) -> void:
	for id in ids:
		var d: Dier = _dieren.get(id)
		if d == null:
			continue
		_breek(d, false)
		d.staat = "eet"
		d.tikken = 0
		d.punten = []
	vuil()

## Walk to (x, z) in `kamer_id` and eat there, facing the bowl at `bak` (x, z):
## the voerkar's delivery (owner, 2026-09-24: "Bij het vullen van het eten lopen
## de dieren niet naar de voerbakjes toe. De eet animatie gebeurt op het bed").
## A sleeper gets out of bed first — `_breek` puts him back on the floor and
## drops his bed target, so he never climbs back in on arrival; a guest who is
## in another room walks there through the doors.  At the last point of the
## walk (`per_stap`, then cleared) he turns to the bowl.  Reduced motion: he
## stands there eating at once.
func eet_bij(id: String, kamer_id: String, x: float, z: float, bak: Vector2,
		tempo: float = 1.0) -> bool:
	var d: Dier = _dieren.get(id)
	if d == null or not Rooms.bestaat(kamer_id):
		return false
	# by id, not by the Dier itself: a callable on `d` that holds `d` would keep
	# the animal alive forever
	var kijk := func(_i: int, _p: Variant) -> void:
		var wie: Dier = _dieren.get(id)
		if wie == null or not wie.punten.is_empty() or not wie.route.is_empty():
			return                      # a door on the way, not the bowl yet
		if wie.na == "eet":
			wie.face = 1 if ((bak.x - bak.y) - (wie.x - wie.z)) >= 0.0 else -1
		wie.per_stap = Callable()
	if rust():
		_breek(d, false)
		d.kamer = kamer_id
		_verstop_kamer(d)
		_zet_plek(d, Vector2(x, z))
		d.hoogte = 0.0
		d.lift = 0.0
		d.bob = 0.0
		d.v = 0.0
		d.face = 1 if ((bak.x - bak.y) - (x - z)) >= 0.0 else -1
		d.na = "eet"
		_eind_staat(d)
		d.pose = "hap1"
		_model_bij(d)
		vuil()
		return true
	if d.kamer == kamer_id:
		ga(id, x, z, "eet")
	elif reis(id, kamer_id, {"x": x, "z": z, "na": "eet"}).is_empty():
		return false
	d.per_stap = kijk
	# `tempo` > 1: hungry, he trots to the bowl (the voerkar, 2026-12-17)
	d.beweeg_tempo = maxf(0.05, tempo)
	return true

## Walk to a free place and be happy there.
func solo(id: String, _act: String = "") -> bool:
	var d: Dier = _dieren.get(id)
	if d == null:
		return false
	var p := _vrije_plek(d)
	return ga(id, p.x, p.y, "blij")

## Stay where you stand and take end state `na` (§2.5), in this frame: the
## order a game gives the animal of its turn once he is at his place
## (`ctx.wacht_op`) — "wacht" keeps him there instead of wandering off.
func blijf(id: String, na: String = "wacht") -> bool:
	var d: Dier = _dieren.get(id)
	if d == null:
		return false
	_breek(d, false)
	d.na = na
	_eind_staat(d)
	vuil()
	return true

## 'sad' | 'happy' | 'idle' — sulk at the sulking place, bounce, or resume.
func mood(id: String, stemming: String) -> bool:
	var d: Dier = _dieren.get(id)
	if d == null:
		return false
	match stemming:
		"sad", "droopy":
			var r := Rooms.get_kamer(d.kamer)
			var bak := _bak_van(r)
			if bak.is_empty():
				_breek(d, false)
				d.staat = "sip"
				d.pose = "sip"
				d.tikken = 60
				vuil()
				return true
			return ga(id, bak["x"] - 5.0, bak["z"] + 13.0, "sip")
		"happy", "bouncy", "blij":
			_breek(d, false)
			d.staat = "blij"
			d.tikken = 46 + int(d.rnd.volgende() * 34.0)
			d.wandel_kans = minf(0.62, d.wandel_kans + 0.06)
			vuil()
			return true
		_:
			_breek(d, false)
			d.staat = "stil"
			d.tikken = 12
			d.pose = "rust"
			vuil()
			return true

## One pose for `duur` ticks (15 ticks = 1 s), then back to idle.
func pose(id: String, naam: String, duur: int = 0) -> bool:
	var d: Dier = _dieren.get(id)
	if d == null:
		return false
	_breek(d, false)
	d.punten = []
	d.staat = "pose"
	d.pose = naam
	d.tikken = maxi(1, duur)
	d.v = 0.0
	_model_bij(d)
	vuil()
	return true

## Any new order supersedes the running one (world.md §2.5).
func _breek(d: Dier, gehaald: bool) -> void:
	if d.opdracht != null:
		var op: Opdracht = d.opdracht
		d.opdracht = null
		op.rond(gehaald)
	d.punten = []
	d.per_stap = Callable()
	d.reis_doel = ""
	# the journey is over, so are its doors: a route left behind made the next
	# walk end with a step through a door of the old one (`_aangekomen`), and a
	# guest sent back to the desk from halfway to his room turned up in the
	# corridor instead (bedden, 2026-09-24)
	d.route = []
	if d.staat == "slaap":
		# out of bed: the next order is never "lie down again", and the bed
		# target must go with it or he would climb back in on arrival
		d.hoogte = 0.0
		d.lift = 0.0
	if d.staat == "komt":
		# an arrival cut short in mid-hop comes down to the floor at once
		d.hoogte = 0.0
		d.lift = 0.0
		d.bob = 0.0
		d.zij = 0.0
	d.komt = []
	d.komt_doel = Vector2.INF
	d.beeld = ""
	d.slaap_doel = ""
	d.slaap_kamer = ""
	d.bed_sprong = false
	d.spring_extra = 0.0

func _zet_plek(d: Dier, p: Vector2) -> void:
	d.x = p.x
	d.z = p.y
	d.px = p.x
	d.pz = p.y

# --------------------------------------------------- de wereld-API van §5.3
##
## `ctx.wereld` IS this autoload (architecture.md §6.3), so every name world.md
## §5.3 promises a minigame has to answer here.  The ones below are thin
## passthroughs to `Rooms`, which is where that data lives; a game never has to
## know that there are two autoloads.

## `kamers()` — the room ids in bar order.
func kamers() -> Array[String]:
	return Rooms.lijst()

## `kamer(id)` — one room, or null.
func kamer(id: String) -> Rooms.Kamer:
	return Rooms.get_kamer(id)

## `pad(a, b)` — the door path, start room included.
func pad(van: String, naar: String) -> Array[String]:
	return Rooms.pad(van, naar)

## `slots(kamer, soort)` — every slot of a room (empty room = all of them).
func slots(kamer_id: String = "", soort: String = "") -> Array:
	return Rooms.slots(kamer_id, soort)

## `slot(kamer, slotId)` — one slot, or {}.
func slot(kamer_id: String, slot_id: String) -> Dictionary:
	return Rooms.slot(kamer_id, slot_id)

## `actief()` — the room in view.
func actief() -> String:
	return _kamer_nu

## `verwijderMeubel(id)` — take a bought piece away again.
func verwijder_meubel(id: String) -> bool:
	return Rooms.meubel_weg(id)

## `kamerMeubels(kamer?)` — the bought pieces, as save records.
func kamer_meubels(kamer_id: String = "") -> Array:
	return Rooms.meubels(kamer_id)

## `meubeltypen()` — the six types a child can buy, with their soort and model.
func meubeltypen() -> Dictionary:
	return Rooms.MEUBEL.duplicate(true)

## `setFood(id, aantal, per)` — how full THIS guest's bowl looks on its card;
## `Art.niveau` maps the scoops onto the four levels (art-sound-rules.md §7).
func set_food(id: String, aantal: int, per: int) -> int:
	var d: Dier = _dieren.get(id)
	var niv := Art.niveau(aantal, per)
	if d != null:
		d.voer = niv
		vuil()
	return niv

## `setBak(kamer, slot, 0..4)` and `setMood(id, stemming)` under the spelling
## world.md §5.3 uses; `zet_bak` and `mood` are the same calls.
func set_bak(kamer_id: String, slot_id: String, niveau: int) -> int:
	return zet_bak(kamer_id, slot_id, niveau)

func set_mood(id: String, stemming: String) -> bool:
	return mood(id, stemming)

## `dingZet(sleutel, o)` — the spelling of §5.3 for `zet_ding`.
func ding_zet(sleutel: String, o: Dictionary) -> Dictionary:
	return zet_ding(sleutel, o)

## `decorWisAlles()` — every loose piece of every game, gone.
func decor_wis_alles() -> void:
	_decor.clear()
	_decor_versie += 1
	vuil()

## `accessoires(id)` — what this guest is wearing, in the fixed order.
func accessoires(id: String) -> Array:
	var d: Dier = _dieren.get(id)
	return [] if d == null else d.acc.duplicate()

## `accessoireWeg(id, naam)` — take one off.
func accessoire_weg(id: String, naam: String) -> Array:
	return accessoire(id, naam, false)

# ------------------------------------------------------- doorgeefluik hotel

## `ctx.wereld.behoefteKlaar(gastId, welke)` — the hotel resolves the wish.
func behoefte_klaar(gast_id: String, welke: String) -> bool:
	return Hotel.wens_af(gast_id, welke)

## `wereld.voegBed(kamer, {x, z})` — a bed added is a guest added (HOTEL.md §2).
func voeg_bed(kamer_id: String, o: Dictionary = {}) -> Dictionary:
	return Rooms.meubel_zet(kamer_id, "bed", o.get("x", NAN), o.get("z", NAN),
		int(o.get("rot", 0)))

## `wereld.plaatsMeubel(kamer, type, x, z, rot)`.
func plaats_meubel(kamer_id: String, type: String, x: float = NAN, z: float = NAN,
		rot: int = 0) -> Dictionary:
	return Rooms.meubel_zet(kamer_id, type, x, z, rot)

## Zet de bedden van de kamer in het zicht of weg, samen met de gasten die
## erin slapen (scenes/kamer.gd `verberg_bedden`). Bedoeld voor `bedden`: bij
## de vraag "hoeveel bedden heb je nodig?" moet de kamer leeg zijn. Geen
## kamer in beeld, of een scene zonder deze methode: doet niets.
func bedden_verberg(aan: bool) -> void:
	if _kamerscene != null and _kamerscene.has_method("verberg_bedden"):
		_kamerscene.verberg_bedden(aan)

## Single FREE beds out of sight for a while (owner, 2026-09-24): when the child
## says how many beds a room needs, the guest walks in and finds exactly that
## many — the bed he did not get is not standing there after all.  kamer ->
## {slot: true}; nothing is saved.  Hidden beds stay hidden while the camera
## looks at their room, and come back the moment it leaves it (`naar`), so
## nobody ever sees a bed pop up again.
var _bed_weg: Dictionary = {}

func verberg_bed(kamer_id: String, slot: String, aan := true) -> void:
	if aan:
		if not _bed_weg.has(kamer_id):
			_bed_weg[kamer_id] = {}
		(_bed_weg[kamer_id] as Dictionary)[slot] = true
	elif _bed_weg.has(kamer_id):
		(_bed_weg[kamer_id] as Dictionary).erase(slot)
	vuil()

func bed_verborgen(kamer_id: String, slot: String) -> bool:
	return _bed_weg.has(kamer_id) and (_bed_weg[kamer_id] as Dictionary).has(slot)

## Every hidden bed of this room back, or of every room ("").
func toon_bedden(kamer_id := "") -> void:
	if kamer_id.is_empty():
		_bed_weg.clear()
	else:
		_bed_weg.erase(kamer_id)
	vuil()

## `wereld.getalTag(obj, n, o)` — a bare number ON an object.
func getal_tag(obj: Variant, n: Variant, o: Dictionary = {}) -> String:
	return Ui.getal_tag(obj, n, o)

func vloer() -> String:
	var r := Rooms.get_kamer(_kamer_nu)
	return "" if r == null else r.vloer

# ------------------------------------------------------------------- de tik

func tikken() -> int:
	return _tikken

func deeltjes() -> Array:
	return _deeltjes

## The small extra life (owner 2026-12-15: "extra animaties en geluid om het
## allemaal levendig te laten voelen"): the sfeer of the room, the cheer hop,
## the HUD's flying coin and the answer buttons' pop.  Off in reduced motion
## and under the test runner (`sfeer_voor_test`).
func levendig() -> bool:
	return sfeer.aan and not rust()

## Is the room in view a night room (the roof terrace)?  It is night there
## already, so the evening tint stays off.
func nacht_kamer() -> bool:
	var r := Rooms.get_kamer(_kamer_nu)
	return r != null and r.nacht

## A right answer (owner 2026-12-15, "levendig"): the animal of the turn makes
## a little hop where it stands and a few gold sparkles rise round it.  Drawn
## only — its state, its place and its order do not change, so a game that has
## him waiting at a counter keeps him there.  Part of the sfeer: off in reduced
## motion and under the test runner; a sleeper or a hidden guest does not hop.
const HUP_TIKKEN := 8
const HUP_HOOG := 3.5
func juich(id: String) -> void:
	var d: Dier = _dieren.get(id)
	if d == null or not levendig() or d.kamer != _kamer_nu \
			or d.staat == "slaap" or verstopt(id):
		return
	d.hup = HUP_TIKKEN
	sfeer.fonkel(d.x, d.z, 14.0)
	_personeel_juicht()
	vuil()

## The sounds of the room's sfeer (`wereld/sfeer.gd`): a bird, a bubble, a
## falling star — and `dier`: a guest of this room who is awake and free (no
## game running, no sum on the screen) hops and says his happy sound.
func _sfeer_geluid() -> void:
	for naam in sfeer.geluiden:
		match naam:
			"vogel": Snd.vogel()
			"bloop": Snd.bloop()
			"sterval": Snd.sterval()
			"kassa": Snd.kassa()           # the bill's coins land in the till
			"snurk":
				for d in dieren(_kamer_nu):
					if d.staat == "slaap" and not verstopt(d.id):
						Snd.snurk()
						break
			"dier":
				if not Games.actief().is_empty() or not Ui.som_kaart_in_beeld().is_empty():
					continue
				var vrij: Array = []
				for d in dieren(_kamer_nu):
					if d.staat != "slaap" and d.staat != "komt" and not verstopt(d.id):
						vrij.append(d)
				if vrij.is_empty():
					continue
				var wie: Dier = vrij[sfeer.kies(vrij.size())]
				wie.hup = HUP_TIKKEN
				Snd.dier_blij(str(wie.kind))
				# now and then he goes over to a friend who stands idle too, and
				# is happy there (only between two idle guests: nobody waiting
				# at a counter or a game is ever moved)
				if wie.staat == "stil" and sfeer.kies(2) == 0:
					for ander in vrij:
						if ander != wie and ander.staat == "stil":
							ander.hup_wacht = 12
							ga(wie.id, ander.x + (8.0 if wie.x > ander.x else -8.0), ander.z, "blij")
							break
				vuil()

## A turn is done and its star comes in (`Econ.sterren`): confetti over the
## animal of the turn, or over the middle of the room.  Levendig only.
func feestje() -> void:
	if not levendig():
		return
	var d: Dier = _dieren.get(Ui.dier_van_de_beurt())
	if d != null and d.kamer == _kamer_nu and not verstopt(d.id):
		sfeer.confetti(d.x, d.z)
	else:
		var r := Rooms.get_kamer(_kamer_nu)
		if r != null:
			sfeer.confetti(r.w * 0.5, r.d * 0.5)
	vuil()

## A wish of guest `id` came true: a few pink hearts rise from him and he
## hops.  Levendig only, and only where you see him.
func hartjes(id: String) -> void:
	var d: Dier = _dieren.get(id)
	if d == null or not levendig() or d.kamer != _kamer_nu or verstopt(id) \
			or d.staat == "slaap":
		return
	d.hup = HUP_TIKKEN
	sfeer.hartjes(d.x, d.z, 16.0)
	vuil()

## A bill is paid (2026-12-17): coins hop from guest `id` onto the till at
## (x, z), `y` voxels up, and the till rings when the first one lands
## (`sfeer.munten`).  Levendig only, and only where you see him.
func betaal(id: String, x: float, z: float, y: float) -> void:
	var d: Dier = _dieren.get(id)
	if d == null or not levendig() or d.kamer != _kamer_nu or verstopt(id):
		return
	sfeer.munten(d.x, d.z, 12.0, x, z, y)
	vuil()

## How high the cheer hop lifts him now (voxels): one small arc.
func hup_hoogte(d: Dier) -> float:
	if d == null or d.hup <= 0:
		return 0.0
	var t := 1.0 - float(d.hup) / float(HUP_TIKKEN)
	return sin(PI * t) * HUP_HOOG

## The test runner switches the sfeer OFF before every test (a test about
## something else must not see butterflies in its screenshots or its frame
## counts); `tests/test_kamerleven.gd` switches it on.
func sfeer_voor_test() -> void:
	sfeer.aan = false
	sfeer.wis()
	if Snd.regen:
		Snd.zet_regen(false)
	vertrek_wis()

func _tik() -> void:
	# the tick counter belongs to the tick, not to the frame clock: a test
	# drives `_tik()` by hand and every phase must move with it
	_tikken += 1
	for id in _volgorde:
		var d: Dier = _dieren[id]
		d.px = d.x
		d.pz = d.z
		if d.kamer != _kamer_nu:
			_grof_tik(d)
		else:
			_fijn_tik(d)
	_bakjes_kauwen()
	_deeltjes_tik()
	_verstop_tik()
	_vertrek_tik()
	_opsta_tik()
	_personeel_tik()
	sfeer.tik(_kamer_nu, rust(), str(State.s.get("ronde", "")) == "avond", int(State.s.get("dag", 1)),
		_winter)
	var nat := sfeer.aan and sfeer.regent()
	if nat != Snd.regen:
		Snd.zet_regen(nat)
	if not sfeer.geluiden.is_empty():
		_sfeer_geluid()

const GROF_HAAST := 3.0     ## off screen, a guest the desk waits for walks this much faster
## ... and one a game waits for (`ctx.wacht_op`): the child sees only his "komt
## eraan" bubble until he steps into the game's room (2026-12-17, speeltest:
## weeg's first card came 6–12 s after the tap, ~4.5 s of it off screen)
const GROF_HAAST_SPEL := 6.0

## world.md §2.9 — off screen: keep the route, one step per tick, straight to
## the target.  No poses, no particles, no drawing.
func _grof_tik(d: Dier) -> void:
	if d.staat == "komt":
		# nobody sees the front door: he is at the desk already
		_komt_af(d)
		return
	if d.staat == "eet":
		# world.md §2.9: off screen the bowl is emptied at once, not chewed
		var bak := _bak_van(Rooms.get_kamer(d.kamer))
		if not bak.is_empty():
			zet_bak(d.kamer, bak["slot"], 0)
		d.staat = "blij"
		d.tikken = 30
	if d.punten.is_empty():
		if not d.route.is_empty():
			_stap_door_deur(d)
			if d.route.is_empty():
				_klaar_met_route(d)
		return
	var r := Rooms.get_kamer(d.kamer)
	var stap := d.vmax * (1.0 if r == null else r.loop)
	if Games.verwacht_dier(d.id):
		# a game in view waits for him (`ctx.wacht_op`): off screen he hurries
		# (the open item of golf3: the nota's guest walked ~13 s to the post room)
		stap *= GROF_HAAST_SPEL
	elif _balie.has(d.id):
		# the desk waits for him (the bill, `balie_wacht`)
		stap *= GROF_HAAST
	var doel: Vector2 = d.punten[0]
	var weg := doel - Vector2(d.x, d.z)
	if weg.length() <= stap:
		d.x = doel.x
		d.z = doel.y
		d.punten.pop_front()
		if d.punten.is_empty():
			_aangekomen(d)
	else:
		var stapv := weg.normalized() * stap
		d.x += stapv.x
		d.z += stapv.y

func _fijn_tik(d: Dier) -> void:
	match d.staat:
		"loop":
			_rijd(d)
			if _tikken % 5 == d.nr % 5 and levendig() and sfeer.buiten():
				sfeer.stofje(d.x, d.z)
		"zwem":
			if d.punten.is_empty():
				_drijf(d)
			else:
				_rijd(d)
		"spring":
			_spring(d)
		"komt":
			_komt_tik(d)
		"slaap":
			d.bob = sin(_tikken * 0.045) * 0.6
			d.pose = "lig"
		"eet":
			_eet(d)
		"blij":
			_blij(d)
		"sip":
			d.pose = "zitsip" if d.tikken % 40 < 20 else "sip"
			d.bob = 0.0
			_aftellen(d)
		"zit":
			d.pose = "zit"
			_aftellen(d)
		"kijk":
			d.pose = "kijk"
			_aftellen(d)
		"snuif":
			d.pose = "snuif"
			_aftellen(d)
		"pose":
			_aftellen(d)
		_:
			_ademen(d)
			_aftellen(d)
	if d.hup > 0:
		d.hup -= 1
	if d.hup_wacht > 0:
		d.hup_wacht -= 1
		if d.hup_wacht == 0:
			d.hup = HUP_TIKKEN
	d.beeld = _beeld_van(d)
	_model_bij(d)
	vuil()

## The frame drawn in place of the logical pose (review of 2026-09-24, see
## `Dier.beeld`).  Pure clockwork on the tick counter and the animal's own
## phase: it draws nothing from the animal's generator, so the wandering of a
## day stays exactly what it was.  Nothing in reduced motion.
##   * a walk is four beats — loopA, the passing step, loopB, the passing step
##     — where it used to snap between two stances;
##   * a guest standing still blinks every 3 to 5 seconds, two ticks long;
##   * a guest WAITING for the child (at a counter, at a game) wags his tail
##     for a second every six: fast for the dog, slower for the others.
func _beeld_van(d: Dier) -> String:
	if rust():
		return ""
	match d.staat:
		"loop":
			if d.beweeg_pose.is_empty() and (d.pose == "loopA" or d.pose == "loopB") \
					and int(d.gang * 2.0) % 2 == 1:
				return "loopM"
		"stil", "wacht":
			if d.pose != "rust":
				return ""
			var periode := 48 + (d.nr * 13) % 30
			if (_tikken + int(d.fase * 10.0)) % periode < 2:
				return "knipper"
			if d.staat == "wacht":
				var kw := (_tikken + int(d.fase * 17.0)) % 90
				if kw < 18:
					var snel := 2 if d.kind == "hond" else 4
					return "kwispelA" if (kw / snel) % 2 == 0 else "kwispelB"
	return ""

func _aftellen(d: Dier) -> void:
	d.tikken -= 1
	if d.tikken <= 0:
		_kies(d)

## `stil`/`wacht` just breathe, with a random glance.
##
## A glance lasts `BLIK_TIKKEN` (review of 2026-09-24): it used to hold until
## the state ended, and a guest WAITING at a counter (240 ticks) could stand
## with its ears pricked or its head turned for sixteen seconds.  Only the
## pose returns; the draw from the animal's generator below is untouched, so
## the day's wandering stays exactly the same.
const BLIK_TIKKEN := 9

func _ademen(d: Dier) -> void:
	d.bob = sin(_tikken * 0.085 + d.fase) * 0.8 - 0.4
	d.zij = 0.0
	if d.pose == "tril" or d.pose == "kijk":
		d.blik += 1
		if d.blik > BLIK_TIKKEN:
			d.pose = "rust"
			d.blik = 0
	else:
		d.pose = "rust"
		d.blik = 0
	if d.rnd.volgende() < 0.035:
		d.pose = "tril" if d.rnd.volgende() < 0.5 else "kijk"
		d.tikken = maxi(d.tikken, 1 + int(d.rnd.volgende() * 4.0))

## `blij` — 46..79 ticks in one of three styles, with two sparkles now and then.
func _blij(d: Dier) -> void:
	d.pose = "blijA" if (_tikken / 5) % 2 == 0 else "blijB"
	match d.blij_stijl:
		"draai":
			if _tikken % 3 == 0:
				d.face = -d.face
		"hup":
			d.bob = -7.5 * absf(sin(_tikken * 0.32))
		_:
			d.zij = sin(_tikken * 0.4) * 2.6
	if not rust() and _tikken % (9 + d.nr * 2) == 0:
		_pluis(d, ArtEffect.STER_N, ArtEffect.STER_KL[_tikken % 2], true)
	_aftellen(d)

## `eet` — the chew.  The animal only moves its jaw here; the bowl itself is
## chewed once per think tick by `_bakjes_kauwen()`, not once per animal
## (V5, PLAN.md).  With the old `_tikken % 5` gate every eating guest took a
## level off on the very same tick, so four of them emptied a full bowl in a
## third of a second — while the 😋 bubble of 2,6 s was still up and the bowl
## button still said "Vol".  A bowl now loses one level per `KAUW_PER_NIVEAU`
## ticks however many animals stand at it, so four levels last ±6,4 s whether
## one guest eats or four.  Off screen nothing chews: `_grof_tik` still
## empties the bowl in one go (world.md §2.9).
func _eet(d: Dier) -> void:
	d.kauw += 1
	d.pose = "hap2" if (d.kauw % 5) < 2 else "hap1"
	d.bob = 0.0
	var bak := _bak_van(Rooms.get_kamer(d.kamer))
	if bak.is_empty() or bak_stand(d.kamer, str(bak["slot"])) <= 0:
		d.staat = "blij"
		d.tikken = 50 + int(d.rnd.volgende() * 36.0)
		return
	_kauwers["%s|%s" % [d.kamer, str(bak["slot"])]] = d

## The other half of the chew, run once per think tick after the animals.
## One bowl, one rate: the counter belongs to the bowl and only moves while
## somebody is eating from it, so the number of guests does not change how
## long the food lasts.  The last animal to report drops the crumbs.
func _bakjes_kauwen() -> void:
	for sleutel in _kauwers.keys():
		var n := int(_bak_kauw.get(sleutel, 0)) + 1
		_bak_kauw[sleutel] = n
		if n < KAUW_PER_NIVEAU:
			continue
		var delen: PackedStringArray = String(sleutel).split("|")
		var stand := bak_stand(delen[0], delen[1])
		if stand <= 0:
			continue
		zet_bak(delen[0], delen[1], stand - 1)
		Snd.knabbel()         # one bite out of the bowl in view: krr-krr (throttled)
		if not rust():
			_pluis(_kauwers[sleutel] as Dier, ArtEffect.KRUIMEL_N, ArtEffect.KRUIMEL_KL, false)
	_kauwers.clear()

## Floating: he stays in the water, sways, paddles slowly and drops one splash
## every 30th tick (world.md §2.5).  He does NOT arrive again every tick — that
## would re-arm the order and reset the state forever.
func _drijf(d: Dier) -> void:
	d.hoogte = -ZWEM_DIEP
	d.lift = ZWEM_DIEP * Art.HG
	d.zij = sin(_tikken * 0.42 + d.fase) * 0.9
	d.bob = 0.0
	d.pose = "loopA" if (_tikken / 8) % 2 == 0 else "loopB"
	if not rust() and _tikken % DRIJF_PLONS == 0:
		_pluis(d, 1, ArtEffect.PLONS_KL[_tikken % 3], true)

## world.md §2.4 — accelerate, brake for the LAST point only, glide through the
## rest.  43 points along the pool cost the same time as one straight line.
func _rijd(d: Dier) -> void:
	if d.punten.is_empty():
		_aangekomen(d)
		return
	var r := Rooms.get_kamer(d.kamer)
	var loop := 1.0 if r == null else r.loop
	var vmax := d.vmax * loop * d.beweeg_tempo
	var acc := vmax / 5.5 * d.beweeg_tempo
	var rem := d.v * d.v / (2.0 * acc) + d.vmax * 0.4 / d.beweeg_tempo
	var rest := _rest_afstand(d)
	if rest <= rem:
		d.v -= acc
	else:
		d.v += acc
	d.v = clampf(d.v, 0.14 * vmax, vmax)
	var budget := d.v
	while budget > 0.0 and not d.punten.is_empty():
		var doel: Vector2 = d.punten[0]
		var weg := doel - Vector2(d.x, d.z)
		var af := weg.length()
		if af <= budget or af < 0.0001:
			d.x = doel.x
			d.z = doel.y
			budget -= af
			d.punten.pop_front()
			if d.per_stap.is_valid():
				d.per_stap.call(d.stap_nr, doel)
			d.stap_nr += 1
			d.gang += af / (d.stap_lengte * GANG_K)
			if d.punten.is_empty():
				_aangekomen(d)
				return
		else:
			var stapv := weg / af * budget
			d.x += stapv.x
			d.z += stapv.y
			d.face = 1 if (stapv.x - stapv.y) >= 0.0 else -1
			d.gang += budget / (d.stap_lengte * GANG_K)
			budget = 0.0
	_loop_beeld(d)

func _rest_afstand(d: Dier) -> float:
	var som := 0.0
	var vorig := Vector2(d.x, d.z)
	for p in d.punten:
		som += vorig.distance_to(p)
		vorig = p
	return som

func _loop_beeld(d: Dier) -> void:
	if d.staat == "zwem":
		d.pose = "loopA" if int(d.gang * 2.0) % 2 == 0 else "loopB"
		d.hoogte = -ZWEM_DIEP
		d.lift = ZWEM_DIEP * Art.HG
		d.zij = sin(_tikken * 0.42 + d.fase) * 0.9
		d.bob = 0.0
		if not rust() and _tikken % 5 == 0:
			_pluis(d, 1, ArtEffect.PLONS_KL[_tikken % 3], true)
		return
	if d.beweeg_pose == "sjok":
		# the sad walk out of a shop (owner, 2026-09-24: "het dier langzaam
		# wegloopt"): head low, ears down, and hardly a bounce in the step
		d.pose = "sjokA" if int(d.gang) % 2 == 0 else "sjokB"
		d.hoogte = 0.0
		d.lift = 0.0
		d.bob = -absf(sin(d.gang * PI)) * d.bob_hoog * 0.35
		d.zij = sin(d.gang * PI) * 1.0 if d.kind == "gans" else 0.0
		if d.kind == "varken":
			d.zij = sin(d.gang * PI) * ZIJ_VARKEN * 0.6
		elif GANG_NIEUW.has(d.kind):
			d.zij = sin(d.gang * PI) * float(GANG_NIEUW[d.kind][3]) * 0.6
		return
	d.pose = "loopA" if int(d.gang) % 2 == 0 else "loopB"
	d.hoogte = 0.0                  # whoever walks, walks on the floor
	d.lift = 0.0
	d.bob = -absf(sin(d.gang * PI)) * d.bob_hoog
	d.zij = sin(d.gang * PI) * 1.6 if d.kind == "gans" else 0.0
	if d.kind == "varken":
		d.zij = sin(d.gang * PI) * ZIJ_VARKEN
	elif GANG_NIEUW.has(d.kind):
		d.zij = sin(d.gang * PI) * float(GANG_NIEUW[d.kind][3])

## Jumping deliberately does not glide: it stops and squashes on every stone.
func _spring_start(d: Dier) -> void:
	d.spring_van = Vector2(d.x, d.z)
	d.spring_naar = d.punten[0]
	d.spring_t = 0
	d.spring_h0 = d.hoogte
	d.spring_land = d.land_hoogte if is_finite(d.land_hoogte) else d.hoogte

func _spring(d: Dier) -> void:
	if d.punten.is_empty():
		_aangekomen(d)
		return
	var lucht := maxi(2, JsGetal.rond(float(SPRING_TIKKEN) / d.beweeg_tempo))
	d.spring_t += 1
	if d.spring_t <= lucht:
		var f := float(d.spring_t) / float(lucht)
		var plek := d.spring_van.lerp(d.spring_naar, f)
		d.x = plek.x
		d.z = plek.y
		var top: float = SPRING_HOOG.get(d.kind, 5.0) + d.spring_extra
		d.hoogte = lerpf(d.spring_h0, d.spring_land, f) + top * 4.0 * f * (1.0 - f)
		d.lift = -d.hoogte * Art.HG
		d.pose = "loopA" if f < 0.25 else ("blijA" if f < 0.75 else "loopB")
		var weg := d.spring_naar - d.spring_van
		d.face = 1 if (weg.x - weg.y) >= 0.0 else -1
		return
	# a landing on solid ground squats; a dive into water (a negative landing)
	# never touches the surface, so it skips the squat
	if d.spring_land >= 0.0 and d.spring_t <= lucht + SQUASH:
		d.hoogte = d.spring_land
		d.lift = -d.hoogte * Art.HG
		d.pose = "zit"
		return
	d.x = d.spring_naar.x
	d.z = d.spring_naar.y
	d.hoogte = d.spring_land
	d.lift = -d.hoogte * Art.HG
	d.punten.pop_front()
	if d.per_stap.is_valid():
		d.per_stap.call(d.stap_nr, d.spring_naar)
	d.stap_nr += 1
	if d.punten.is_empty():
		_aangekomen(d)
		return
	_spring_start(d)

## Arrived at the last point of this leg.
func _aangekomen(d: Dier) -> void:
	d.v = 0.0
	if d.bed_sprong:
		# landed on the mattress: lie down right there
		d.bed_sprong = false
		d.spring_extra = 0.0
		d.beweeg_pose = ""
		d.land_hoogte = NAN
		_in_bed(d)
		return
	# a dive lands in the water and stays there; a hop lands where it started.
	# Only a JUMP that lands now: `spring_land` outlives its jump, and every later
	# walk or swim used to end at the last dive's depth — the guest stood sunk
	# into the deck after climbing out (found by the zwembad branch, 2026-09-23)
	if d.beweeg_pose == "spring" and d.spring_land < 0.0:
		d.hoogte = d.spring_land
	else:
		d.hoogte = 0.0 if d.beweeg_pose != "zwem" else -ZWEM_DIEP
	d.lift = -d.hoogte * Art.HG
	if not d.route.is_empty():
		_stap_door_deur(d)
		if d.route.is_empty():
			_klaar_met_route(d)
		return
	if d.opdracht != null:
		var op: Opdracht = d.opdracht
		d.opdracht = null
		_eind_staat(d)
		op.rond(true)
		return
	if d.slaap_doel != "" and d.kamer == d.slaap_kamer:
		_spring_in_bed(d)
		return
	_eind_staat(d)

## Walked up to the side of the bed: hop from the floor onto the mattress, then
## lie down (owner, 2026-09-23).  The jump is the hinkel's arc (`_spring`),
## slower and higher, landing at MATRAS on the bed's own point; `_aangekomen`
## sees `bed_sprong` and puts the guest to bed where it landed.  With reduced
## motion there is no jump — the guest lies down at once, as before.
func _spring_in_bed(d: Dier) -> void:
	var r := Rooms.get_kamer(d.slaap_kamer)
	if r == null or not r.slots.has(d.slaap_doel) or rust():
		_in_bed(d)
		return
	var bed: Dictionary = r.slots[d.slaap_doel]
	d.punten = [Vector2(bed["x"], bed["z"])]
	d.stap_nr = 0
	d.per_stap = Callable()
	d.beweeg_pose = "spring"
	d.beweeg_tempo = BED_SPRONG_TEMPO
	d.land_hoogte = MATRAS
	d.spring_extra = BED_SPRONG_EXTRA
	d.bed_sprong = true
	d.staat = "spring"
	_spring_start(d)
	Snd.hup()
	vuil()

## `na` on arrival (world.md §2.5): a known state, or `stil` for a while.
func _eind_staat(d: Dier) -> void:
	var na := d.na if d.na != "" else d.eind_pose
	d.na = ""
	match na:
		"eet":
			d.staat = "eet"
			d.tikken = 0
		"sip":
			d.staat = "sip"
			d.pose = "sip"
			d.tikken = 90
		"wacht":
			d.staat = "wacht"
			d.pose = "rust"
			d.tikken = 240
		"snuif":
			d.staat = "snuif"
			d.pose = "snuif"
			d.tikken = 24
		"blij":
			d.staat = "blij"
			d.tikken = 46 + int(d.rnd.volgende() * 34.0)
		"slaap":
			if d.slaap_doel != "":
				_in_bed(d)
			else:
				d.staat = "stil"
				d.tikken = 30
		"zwem":
			d.staat = "zwem"
			d.hoogte = -ZWEM_DIEP
			d.lift = ZWEM_DIEP * Art.HG
			d.tikken = 600
		"deur":
			d.staat = "stil"
			d.pose = "rust"
			d.tikken = 20
		_:
			d.staat = "stil"
			d.pose = "rust"
			d.tikken = JsGetal.rond((10.0 + d.rnd.volgende() * 40.0) * d.rustig)

# ---------------------------------------------------------------- binnenkomen
##
## A guest who arrives at the hotel comes in from OUTSIDE, through the front
## door of the receptie (`Rooms.ingang`), and not out of the corridor (owner,
## 2026-09-23: "die komen momenteel vanuit de gang binnen ipv ingang.  Doe ook
## een leuke animatie wanneer ze binnenkomen dat per dier anders is").  The
## door opens, he appears on its threshold and plays his own little entrance
## on the way to the desk — the beats are `WereldBinnenkomst`'s, this is the
## player.  It runs on the think tick like every walk, so it is deterministic,
## and any other order (`ga`, `reis`, `slaap`, `pose`, `zet`, ...) takes the
## guest over at once, exactly as it would take over a walk.

const DEUR_OPEN_MAX := 45       ## the front door falls shut after 3 s at the latest

var _ingang_dicht_op: Dictionary = {}   ## kamer -> the tick its front door falls shut

## `World.kom_binnen(id, x, z)` — the guest comes in through the front door of
## `kamer_id` and ends on (x, z) waiting (`wacht`), as `ga(id, x, z, "wacht")`
## would leave him.  A room without a front door, and reduced motion: he simply
## stands there.  Not awaitable: nothing waits for him (the check-in card hangs
## at the desk while he is still on his way).
func kom_binnen(id: String, x: float, z: float, kamer_id := "receptie") -> bool:
	var d: Dier = _dieren.get(id)
	if d == null or not Rooms.bestaat(kamer_id):
		return false
	var doel := Vector2(x, z)
	var ing := Rooms.ingang(kamer_id)
	if ing.is_empty() or rust():
		zet(id, kamer_id, x, z)
		d.na = "wacht"
		_eind_staat(d)
		return true
	zet(id, kamer_id, float(ing["dx"]), float(ing["dz"]))
	d.komt = WereldBinnenkomst.plan(d.kind, Rooms.get_kamer(kamer_id), ing, doel)
	d.komt_t = 0
	d.komt_van = d.plek()
	d.komt_doel = doel
	# he faces into the room: away from the wall the door is in
	d.face = -1 if str(ing.get("wand", "z")) == "z" else 1
	d.staat = "komt"
	# the door swings open without a sound — the desk bell has just rung; it
	# falls shut with the door's own sound once he is in (the `deur` beat).
	# An open doorway (`ingang.open`, the lobby's outline) has nothing to swing.
	if not _ingang_altijd_open(kamer_id):
		_ingang_dicht_op[kamer_id] = _tikken + DEUR_OPEN_MAX
	vuil()
	return true

## A front door that is only an open outline (the lobby's, 2026-09-24): it never
## shuts and makes no door sound.
func _ingang_altijd_open(kamer_id: String) -> bool:
	var r := Rooms.get_kamer(kamer_id)
	return r != null and bool((r.ingang as Dictionary).get("open", false))

## Is this guest still on his way in through the front door?
func komt_binnen(id: String) -> bool:
	var d: Dier = _dieren.get(id)
	return d != null and d.staat == "komt"

## Does the front door of this room stand open right now?  `scenes/kamer.gd`
## draws it open or shut from this.
func ingang_open(kamer_id: String = "") -> bool:
	var k := kamer_id if kamer_id != "" else _kamer_nu
	if _ingang_altijd_open(k):
		return true
	return _tikken < int(_ingang_dicht_op.get(k, -1))

## One tick of the arrival: the beats that happen at once (a sound, particles,
## the door), then one tick of the beat that takes time.
func _komt_tik(d: Dier) -> void:
	if rust():
		_komt_af(d)
		return
	var gespeeld := false
	while not d.komt.is_empty():
		var slag: Dictionary = d.komt[0]
		var soort := str(slag.get("soort", ""))
		if soort == "geluid" or soort == "pluis" or soort == "deur":
			_komt_meteen(d, slag)
			d.komt.pop_front()
			continue
		if gespeeld:
			break
		gespeeld = true
		d.komt_t += 1
		if _komt_speel(d, slag):
			d.komt.pop_front()
			d.komt_t = 0
			d.komt_van = Vector2(d.x, d.z)
	if d.komt.is_empty():
		_komt_af(d)

func _komt_meteen(d: Dier, slag: Dictionary) -> void:
	match str(slag["soort"]):
		"geluid":
			var naam := str(slag.get("naam", ""))
			if naam == "plop":
				Snd.plop(int(slag.get("hand", 0)))
			elif naam != "" and Snd.has_method(naam):
				Snd.call(naam)
		"pluis":
			var kl: Color = slag.get("kl", ArtEffect.STER_KL[0])
			_pluis(d, int(slag.get("n", 2)), kl, bool(slag.get("omhoog", true)))
		"deur":
			if _ingang_altijd_open(d.kamer):
				return                      # an open doorway: nothing falls shut
			if ingang_open(d.kamer):
				Snd.deur()
			_ingang_dicht_op[d.kamer] = _tikken

## One tick of a beat that takes time (`stil`, `loop`, `hup`); true once it is
## done.  `komt_t` counts the ticks of this beat from 1.
func _komt_speel(d: Dier, slag: Dictionary) -> bool:
	var t := d.komt_t
	match str(slag["soort"]):
		"stil":
			var n := maxi(1, int(slag.get("n", 1)))
			var per := maxi(1, int(slag.get("per", n)))
			var poses: Array = slag.get("poses", ["rust"])
			var fase := (t - 1) % per
			if fase == 0 and t > 1 and bool(slag.get("draai", false)):
				d.face = -d.face
			d.pose = str(poses[((t - 1) / per) % poses.size()])
			d.bob = -sin(PI * float(fase) / float(per)) * float(slag.get("hup", 0.0))
			d.zij = sin(float(t) * 0.9) * float(slag.get("zij", 0.0))
			d.hoogte = 0.0
			d.lift = 0.0
			return t >= n
		"loop":
			var naar: Vector2 = slag["naar"]
			var weg := naar - Vector2(d.x, d.z)
			var af := weg.length()
			var v := float(slag.get("v", 2.0))
			if bool(slag.get("rem", false)):
				v *= clampf(af / (v * 4.0), 0.4, 1.0)
			var stap := minf(v, af)
			if af > 0.0001:
				d.x += weg.x / af * stap
				d.z += weg.y / af * stap
				d.face = 1 if (weg.x - weg.y) >= 0.0 else -1
			d.gang += stap / maxf(0.5, float(slag.get("stap", 3.0)))
			var poses: Array = slag.get("poses", ["loopA", "loopB"])
			d.pose = str(poses[int(d.gang) % poses.size()])
			d.bob = -absf(sin(d.gang * PI)) * float(slag.get("bob", d.bob_hoog))
			d.zij = sin(d.gang * PI) * float(slag.get("zij", 0.0))
			d.hoogte = 0.0
			d.lift = 0.0
			if af <= stap + 0.0001:
				d.x = naar.x
				d.z = naar.y
				return true
			return false
		"hup":
			var n := maxi(2, int(slag.get("n", SPRING_TIKKEN)))
			var land := maxi(0, int(slag.get("land", 1)))
			var naar: Vector2 = slag.get("naar", d.komt_van)
			d.bob = 0.0
			d.zij = 0.0
			if t <= n:
				var f := float(t) / float(n)
				var p := d.komt_van.lerp(naar, f)
				d.x = p.x
				d.z = p.y
				d.hoogte = float(slag.get("hoog", SPRING_HOOG.get(d.kind, 5.0))) * 4.0 * f * (1.0 - f)
				d.lift = -d.hoogte * Art.HG
				d.pose = "loopA" if f < 0.25 else ("blijA" if f < 0.75 else "loopB")
				var weg := naar - d.komt_van
				if weg.length() > 0.01:
					d.face = 1 if (weg.x - weg.y) >= 0.0 else -1
				if bool(slag.get("draai", false)) and (t == (n + 1) / 2 or t == n):
					d.face = -d.face       # a look round at the top, back on landing
				return t >= n and land == 0
			d.x = naar.x
			d.z = naar.y
			d.hoogte = 0.0
			d.lift = 0.0
			d.pose = "zit"                 # the squat of a landing, as `_spring` has it
			return t >= n + land
	return true

## The arrival is over — or cut short, off screen or by reduced motion: he
## stands on his spot and waits, and the front door is shut.
func _komt_af(d: Dier) -> void:
	if is_finite(d.komt_doel.x):
		_zet_plek(d, d.komt_doel)
	d.komt = []
	d.komt_t = 0
	d.komt_doel = Vector2.INF
	d.hoogte = 0.0
	d.lift = 0.0
	d.bob = 0.0
	d.zij = 0.0
	d.v = 0.0
	d.na = "wacht"
	_eind_staat(d)
	_ingang_dicht_op[d.kamer] = mini(int(_ingang_dicht_op.get(d.kamer, -1)), _tikken)
	_model_bij(d)
	_welkom(d)
	vuil()

## A new guest is inside: the guests already in the lobby give a little hop of
## welcome, one after the other (levendig only; drawn, no order changes).
func _welkom(nieuw: Dier) -> void:
	if not levendig() or nieuw.kamer != _kamer_nu:
		return
	var k := 0
	for d in dieren(_kamer_nu):
		if d == nieuw or d.staat == "slaap" or d.staat == "komt" or verstopt(d.id):
			continue
		d.hup_wacht = 3 + 5 * k
		k += 1
		if k >= 3:
			break

# ------------------------------------------------ naar huis en opstaan (levendig)
##
## Two moments of the hotel's day, made visible (owner 2026-12-15, "levendig";
## the checkout and the morning, 2026-12-17).  A guest who goes home waits at
## the desk for his bill (`balie_wacht`), and once it is paid he walks OUT
## through the front door of the receptie — the way `kom_binnen` brought him
## in — and is gone on its threshold (`vertrek`).  In the morning a guest who
## slept lies in his bed for a beat, then gets up beside it with a stretch and
## a hop (`sta_op`).  Decoration on top of the save: the hotel has written the
## leaving guest out of `State.s.gasten` BEFORE he walks, `sync` leaves him
## alone while he walks, and he is gone at the threshold, as soon as another
## order takes him over, or `VERTREK_MAX` ticks later whatever happens.
## Everything here is levendig only; without it the hotel does what it did.

const VERTREK_MAX := 225        ## 15 s: a guest walking out is gone by then at the latest
const OPSTA_REK := 9            ## ticks of the stretch beside the bed
const OPSTA_HUP := 9            ## ticks of the happy hop after it

var _vertrek: Dictionary = {}   ## id -> {start, tot, loopt}: on his way out (`vertrek`)
var _balie: Dictionary = {}     ## id -> true: the desk waits for him (`balie_wacht`)
var _opsta: Dictionary = {}     ## id -> {op, x, z, fase, t, dan}: getting up (`sta_op`)

## The desk waits for guest `id` (`aan`), or no longer does: off screen he walks
## `GROF_HAAST` times faster, and once he stands at his place he keeps waiting
## there (`wacht`) instead of wandering off when the state runs out.
func balie_wacht(id: String, aan := true) -> void:
	if aan and _dieren.has(id):
		_balie[id] = true
	else:
		_balie.erase(id)

func wacht_aan_balie(id: String) -> bool:
	return _balie.has(id)

## `World.vertrek(id, na)` — guest `id` went home (the hotel has written him
## out of the save already): he stands `na` ticks where he is — the hotel's
## goodbye — then walks out through the front door of his room and is gone on
## its threshold.  Only when levendig, in the room in view, in a room with a
## front door; otherwise false and nothing happens (the hotel's `sync` takes him
## away at once, as it always did).
func vertrek(id: String, na := 0) -> bool:
	var d: Dier = _dieren.get(id)
	_balie.erase(id)
	_opsta.erase(id)
	if d == null or not levendig() or d.kamer != _kamer_nu or verstopt(id) \
			or Rooms.ingang(d.kamer).is_empty():
		return false
	var start := _tikken + maxi(0, na)
	_vertrek[id] = {"start": start, "tot": start + VERTREK_MAX, "loopt": false}
	blijf(id, "wacht")
	return true

## Is guest `id` walking out (or about to)?
func vertrekt(id: String) -> bool:
	return _vertrek.has(id)

## Every guest on his way out is gone at once, no desk waits and nobody is still
## getting up: a new morning, the hotel put back from its save, a test.
func vertrek_wis() -> void:
	for id in _vertrek.keys():
		weg(str(id))
	_vertrek.clear()
	_balie.clear()
	_opsta.clear()

func _vertrek_tik() -> void:
	if _vertrek.is_empty():
		return
	for id in _vertrek.keys():
		var v: Dictionary = _vertrek[id]
		var d: Dier = _dieren.get(id)
		if d == null:
			_vertrek.erase(id)
		elif _tikken >= int(v["tot"]):
			weg(id)                                 # whatever held him up: gone
		elif not bool(v["loopt"]) and _tikken >= int(v["start"]):
			v["loopt"] = true
			_naar_buiten(d)

## The walk out: to the step inside the front door, then onto its threshold —
## the first two points of the arrival (`WereldBinnenkomst.route`) the other way
## round — round everything that stands in the lobby (`looppad`), so never
## through the desk.  Reached, or taken over by any other order: either way he
## is no guest any more and goes; unless the hotel has him back meanwhile
## (`sync` with his id, a new guest under the same name).
func _naar_buiten(d: Dier) -> void:
	var ing := Rooms.ingang(d.kamer)
	var id := d.id
	if ing.is_empty():
		weg(id)
		return
	await stappen(id, [Vector2(float(ing["ix"]), float(ing["iz"])),
		Vector2(float(ing["dx"]), float(ing["dz"]))], {"na": "wacht"})
	if _vertrek.has(id) and _dieren.get(id) == d:
		weg(id)

## `World.sta_op(id, kamer, slot, x, z, na, dan)` — the morning: guest `id` lies
## in bed `slot` of `kamer` from now on, `na` ticks later he gets up on (x, z)
## beside it — a stretch (`strek`), then a happy hop with his happy sound where
## you see it — and then `dan` is called (the hotel sends him to his wish).
## Any other order in between takes him over and `dan` is not called.  Levendig
## only: otherwise false and nothing happens.
func sta_op(id: String, kamer_id: String, slot: String, x: float, z: float, na: int,
		dan: Callable = Callable()) -> bool:
	if not levendig() or not _dieren.has(id):
		return false
	var r := Rooms.get_kamer(kamer_id)
	if r == null or not r.slots.has(slot):
		return false
	zet(id, kamer_id, x, z)
	if not slaap(id, kamer_id, slot):
		return false
	_opsta[id] = {"op": _tikken + maxi(0, na), "x": x, "z": z, "fase": 0, "t": 0, "dan": dan}
	vuil()
	return true

## Is guest `id` still in bed or getting up (`sta_op`)?
func staat_op(id: String) -> bool:
	return _opsta.has(id)

func _opsta_tik() -> void:
	if _opsta.is_empty():
		return
	for id in _opsta.keys():
		var o: Dictionary = _opsta[id]
		var d: Dier = _dieren.get(id)
		if d == null:
			_opsta.erase(id)
			continue
		match int(o["fase"]):
			0:
				if d.staat != "slaap":
					_opsta.erase(id)             # woken by another order already
				elif _tikken >= int(o["op"]):
					_breek(d, false)             # out of bed (height back to the floor)
					_zet_plek(d, Vector2(float(o["x"]), float(o["z"])))
					d.staat = "pose"
					d.pose = "strek"
					d.tikken = 999
					d.v = 0.0
					d.bob = 0.0
					o["fase"] = 1
					o["t"] = _tikken + OPSTA_REK
					_model_bij(d)
					vuil()
			1, 2:
				if d.staat != "pose":
					_opsta.erase(id)             # taken over in the middle
				elif _tikken >= int(o["t"]) and int(o["fase"]) == 1:
					d.pose = "blijA"
					d.hup = HUP_TIKKEN
					if d.kamer == _kamer_nu and not verstopt(id):
						Snd.dier_blij(d.kind)
					o["fase"] = 2
					o["t"] = _tikken + OPSTA_HUP
					_model_bij(d)
					vuil()
				elif _tikken >= int(o["t"]):
					_opsta.erase(id)
					d.staat = "stil"
					d.pose = "rust"
					d.tikken = 12
					_model_bij(d)
					vuil()
					var dan: Callable = o["dan"]
					if dan.is_valid():
						dan.call()

# ------------------------------------------------------------------- reizen

## Walk to the door of the next room on the route.
func _volgende_deur(d: Dier) -> void:
	if d.route.is_empty():
		return
	var naar: String = d.route[0]
	var dp := Rooms.deur(d.kamer, naar)
	if dp.is_empty():
		d.route = []
		_klaar_met_route(d)
		return
	d.punten = _droog_pad(d, Vector2(dp["ix"], dp["iz"]))
	d.been_van = Vector2(d.x, d.z)
	d.been_lengte = _rest_afstand(d)
	d.staat = "loop"
	d.na = "deur"

## Step through the door: the animal appears just inside the next room.
func _stap_door_deur(d: Dier) -> void:
	if d.route.is_empty():
		return
	var vorige := d.kamer
	var naar: String = d.route.pop_front()
	d.kamer = naar
	_verstop_kamer(d)
	d.reis_klaar += 1
	if naar == d.reis_doel:
		d.reis_doel = ""            # in view: the bubble may go
	var terug := Rooms.deur(naar, vorige)
	if not terug.is_empty():
		_zet_plek(d, Vector2(terug["ix"], terug["iz"]))
	if not d.route.is_empty():
		_volgende_deur(d)

## The route is walked: go to the point that was asked for, or stop here.
func _klaar_met_route(d: Dier) -> void:
	if d.slaap_doel != "" and d.kamer == d.slaap_kamer and is_inf(d.route_doel.x):
		_in_bed(d)
		return
	if is_finite(d.route_doel.x):
		# the last leg inside the target room; NOT through `ga()`, because that
		# would supersede the order that started this journey
		var doel := d.route_doel
		d.route_doel = Vector2.INF
		d.punten = _droog_pad(d, doel)
		d.staat = "loop"
		d.na = d.route_na
		d.v = maxf(d.v, 0.14 * d.vmax)
		return
	d.na = d.route_na
	_eind_staat(d)

# ------------------------------------------------------------------- idle

## world.md §2.6 — when a `stil`/`zit`/`kijk`/`snuif` state runs out.
func _kies(d: Dier) -> void:
	if not d.route.is_empty():
		_volgende_deur(d)
		return
	if d.staat == "slaap" or d.staat == "zwem":
		d.tikken = 120
		return
	if _balie.has(d.id) and d.punten.is_empty():
		# the desk waits for him (`balie_wacht`, the bill): he waits on where
		# he stands and never wanders off from under his family's bubble
		d.staat = "wacht"
		d.pose = "rust"
		d.tikken = 240
		return
	var w := d.wandel_kans
	var rol := d.rnd.volgende()
	if rol < w or rol < w + 0.17:
		var p := _vrije_plek(d)
		d.punten = _droog_pad(d, p)
		d.staat = "loop"
		d.na = "" if rol < w else "snuif"
		d.v = maxf(d.v, 0.14 * d.vmax)
		return
	if rol < w + 0.32:
		d.staat = "zit"
		d.pose = "zit"
		d.tikken = 24 + int(d.rnd.volgende() * 50.0)
		return
	if rol < w + 0.44:
		d.staat = "kijk"
		d.pose = "kijk"
		d.tikken = 6 + int(d.rnd.volgende() * 12.0)
		return
	d.staat = "stil"
	d.pose = "rust"
	d.tikken = JsGetal.rond((12.0 + d.rnd.volgende() * 46.0) * d.rustig)

## A free wander place: one he can stand on and walk to (`looppad`), not on top
## of another animal's target, not right under the animal's own nose, and the
## farthest one of the candidates it looked at.
func _vrije_plek(d: Dier) -> Vector2:
	var r := Rooms.get_kamer(d.kamer)
	if r == null or r.plekken.is_empty():
		return Vector2(d.x, d.z)
	# only a place he can stand on and walk to: a wander place in a bed or a
	# ball pit, or one behind something he cannot get round, is skipped
	var rooster := looppad_rooster(d.kamer)
	var hier := Vector2(d.x, d.z)
	var n: int = r.plekken.size()
	var start := int(d.rnd.volgende() * n)
	var beste := Vector2(r.plekken[start][0], r.plekken[start][1])
	if not _plek_haalbaar(rooster, hier, beste) or _bij_personeel(d.kamer, beste):
		beste = hier
	var beste_af := -1.0
	for i in n:
		var p: Array = r.plekken[(start + i) % n]
		var kand := Vector2(p[0], p[1])
		if not _plek_haalbaar(rooster, hier, kand):
			continue
		if _bij_personeel(d.kamer, kand):
			continue            # a member of staff stands there (`WereldPersoneel`)
		var bezet := false
		for ander in _dieren.values():
			if ander == d or ander.kamer != d.kamer:
				continue
			var doel: Vector2 = ander.punten[ander.punten.size() - 1] if not ander.punten.is_empty() \
				else Vector2(ander.x, ander.z)
			if _iso_afstand(kand, doel) < 66.0:
				bezet = true
				break
		if bezet:
			continue
		var eigen := _iso_afstand(kand, Vector2(d.x, d.z))
		if eigen < 40.0:
			continue
		if eigen > beste_af:
			beste_af = eigen
			beste = kand
		if d.rnd.volgende() < 0.45:
			break
	return beste

## Distance as it looks on screen, in voxel-px — the isometry squashes z.
func _iso_afstand(a: Vector2, b: Vector2) -> float:
	var dx := ((a.x - a.y) - (b.x - b.y)) * Art.S
	var dy := ((a.x + a.y) - (b.x + b.y)) * (Art.S / 2.0)
	return sqrt(dx * dx + dy * dy)

# --------------------------------------------------------------- deeltjes

## Particles are `ArtEffect`'s (art-sound-rules.md §11.2): it owns the count,
## the spawn jitter, the gravity, the life and the colours, and it steps them.
## The world only says where and adds the room the particle belongs to, in
## voxel-px around the room origin so a scale change moves it along.
func _pluis(d: Dier, n: int, kl: Color, omhoog: bool) -> void:
	if rust():
		return
	if _verstopt.has(d.id) and verstopt(d.id):
		return                # hidden (`verstop`): nothing of him is seen
	var basis := Vector2((d.x - d.z) * Art.S, (d.x + d.z) * (Art.S / 2.0))
	basis.y -= 14.0 if omhoog else 4.0
	for q in ArtEffect.pluis(n, basis.x, basis.y, kl, omhoog, _rnd):
		q["kamer"] = d.kamer
		_deeltjes.append(q)

## Particles at a floor point of a room, for the games (review plan pillar 4):
## crumbs fall (`omhoog` false), sparkles and soap bubbles rise.  `hoog` lifts
## the source in voxels.  Nothing in reduced motion.
func spetter(kamer: String, x: float, z: float, n: int, kl: Color, omhoog := true, hoog := 0.0) -> void:
	if rust() or not Rooms.bestaat(kamer):
		return
	var basis := Vector2((x - z) * Art.S, (x + z) * (Art.S / 2.0) - hoog * Art.HG)
	basis.y -= 14.0 if omhoog else 4.0
	for q in ArtEffect.pluis(n, basis.x, basis.y, kl, omhoog, _rnd):
		q["kamer"] = kamer
		_deeltjes.append(q)
	vuil()

func _deeltjes_tik() -> void:
	ArtEffect.pluis_stap(_deeltjes)

# ------------------------------------------------------------ verstoppen
##
## A guest hidden INSIDE something (owner, 2026-10-06, the photo booth of the
## arcade: "kan het echt in het hokje geanimeerd worden van een camera hokje
## PoV met alle dieren die erin zitten").  He stays a guest where he was —
## `dier(id)` finds him, his room, his place and his save do not change — but
## the room does not show him: `dieren(kamer)` leaves him out, and that list is
## what the room scene draws (the guest, his ground shadow, his name plate),
## what the overlay hangs a 💤 on and what `Hits` keeps its buttons clear of,
## so no button steps aside for him either.  His sparkles and crumbs stay away
## too (`_pluis`).  He waits where he stood: the order he was on stops
## (`blijf`), and his idle clock does not run out while he is hidden, so he
## never wanders off unseen.  A sleeper keeps sleeping.
##
## He is seen again by himself when he leaves the room — `reis` (the moment he
## sets off, so he is seen walking to the door) or any other change of room,
## the moment his room is written (`_verstop_kamer`), so moved out and back
## within one think tick he is not hidden again —
## when he leaves the hotel (`weg`), at a new day and at every start of the
## hotel (`zet_dag`, from `Hotel.morgen()` and `Hotel.herstel_wereld()`), and
## when a hotel is begun or read (`State.veranderd`).  A game that hides
## guests shows them again in its own `stop()`.

var _verstopt: Dictionary = {}     ## guest id -> the room he is hidden in

## Hide guest `id` in the room he is in (`ja`), or show him again.  False for
## an unknown guest.
func verstop(id: String, ja: bool) -> bool:
	var d: Dier = _dieren.get(id)
	if d == null:
		_verstopt.erase(id)
		return false
	if not ja:
		if _verstopt.has(id):
			_verstopt.erase(id)
			vuil()
		return true
	if not verstopt(id) and d.staat != "slaap":
		blijf(id, "wacht")
	_verstopt[id] = d.kamer
	vuil()
	return true

## Is guest `id` hidden right now?  False for an unknown guest.
func verstopt(id: String) -> bool:
	var d: Dier = _dieren.get(id)
	return d != null and _verstopt.has(id) and str(_verstopt[id]) == d.kamer

## A guest's room was just written (`zet`, `slaap`, `_in_bed`, the bowl in
## reduced motion, a step through a door): hidden in another room than this
## one, he is out of hiding at once.
func _verstop_kamer(d: Dier) -> void:
	if _verstopt.has(d.id) and str(_verstopt[d.id]) != d.kamer:
		_verstopt.erase(d.id)
		vuil()

## Everybody out of hiding.
func _toon_alle() -> void:
	if _verstopt.is_empty():
		return
	_verstopt.clear()
	vuil()

## Once per think tick, after the animals: the one still hidden keeps waiting
## — his idle clock is held above zero, so `_kies` never sends him wandering.
## A hidden guest who is gone, or whose room changed without going through
## `_verstop_kamer`, is out of hiding for good here as well (a safety net:
## every place in this file that writes a room clears it at once).
func _verstop_tik() -> void:
	if _verstopt.is_empty():
		return
	for id in _verstopt.keys():
		var d: Dier = _dieren.get(id)
		if d == null or d.kamer != str(_verstopt[id]):
			_verstopt.erase(id)
			vuil()
			continue
		d.tikken = maxi(d.tikken, 2)

# -------------------------------------------------------------- het personeel

## The hotel's STAFF (owner 2026-12-20: "wat dieren bij elke kamer ... dieren
## achter balies die dingen verkopen of badmeester dier etcetera"): the animals
## of `WereldPersoneel.LIJST`, each in the coat and costume of his job
## (`ArtPersoneel`), standing at his own place in his own room.  Decoration, as
## the sfeer is: they are not in `_dieren` (so not in `dieren()`, `dier(id)`,
## `sync`, N, the name plates or `Hits`), they have no state worth saving and no
## generator — what one does is clockwork on the tick counter.  Only the staff
## of the room in view is moved.  A staff animal
##   * breathes and blinks like a guest standing still,
##   * does something of his job every five to nine seconds (`doet`),
##   * greets with a happy wiggle and a hop when the camera comes into his room,
##   * and cheers along when a guest of his room hops for a right answer
## — the last two only while `levendig()`.  Off under the test runner
## (`personeel_voor_test`).
class Staf extends Dier:
	var def: Dictionary = {}
	var actie := ""             ## what he is doing now ("" = just standing)
	var actie_t := 0            ## ticks left of it

const STAF_ACTIE := 14          ## ticks one thing of his job lasts
const STAF_GROET := 18          ## ticks of the greeting and of cheering along

var _personeel: Dictionary = {}         ## id -> Staf
var _personeel_orde: Array[String] = []
var _personeel_aan := true

func _bouw_personeel() -> void:
	var eigen := WereldPersoneel.modellen()
	for naam in eigen:
		if not Art.heeft_model(naam):
			Art.registreer_wereldmodel(naam, eigen[naam])
	_personeel.clear()
	_personeel_orde.clear()
	for def in WereldPersoneel.LIJST:
		if not Rooms.bestaat(str(def["kamer"])):
			continue
		var d := Staf.new()
		d.def = def
		d.id = str(def["id"])
		d.kind = str(def["kind"])
		d.kamer = str(def["kamer"])
		d.nr = _personeel_orde.size()
		d.x = float(def["x"])
		d.z = float(def["z"])
		d.px = d.x
		d.pz = d.z
		d.face = int(def.get("kijk", 1))
		d.hoogte = float(def.get("hoog", 0.0))
		d.acc = def.get("acc", [])
		d.fase = fmod(float(d.nr) * 2.399, TAU)
		d.model = gast_model(d.kind)
		_staf_beeld(d, "rust")
		_personeel[d.id] = d
		_personeel_orde.append(d.id)

func _staf_beeld(d: Staf, pose: String) -> void:
	d.pose = "rust"
	d.beeld = "" if pose == "rust" else pose
	d.params = {"pose": pose, "acc": ArtGasten.acc_sleutel(d.acc),
		"pak": str(d.def.get("pak", "")), "vacht": str(d.def.get("vacht", ""))}

## The staff of one room (of the whole hotel for ""), in the table's order;
## nobody while the staff is switched off.
func personeel(kamer_id := "") -> Array:
	var uit: Array = []
	if not _personeel_aan:
		return uit
	for id in _personeel_orde:
		var d: Staf = _personeel[id]
		if kamer_id.is_empty() or d.kamer == kamer_id:
			uit.append(d)
	return uit

func personeel_dier(id: String) -> Dier:
	return _personeel.get(id) if _personeel_aan else null

func personeel_aan() -> bool:
	return _personeel_aan

## Staff on or off: a parent's or a test's switch, nothing is saved.
func zet_personeel(aan: bool) -> void:
	if aan == _personeel_aan:
		return
	_personeel_aan = aan
	vuil()

## The test runner switches the staff OFF before every test: a test about
## something else counts the animals in its room and compares its screenshots.
func personeel_voor_test() -> void:
	zet_personeel(false)
	for d in _personeel.values():
		d.actie = ""
		d.actie_t = 0
		d.hup = 0
		d.hup_wacht = 0

## Has he stepped aside, out of sight?  While one of the games of his line
## (`spel`) runs: a stall's vendor is behind his counter then, another makes
## room for the animal of the turn.
func staf_weg(d: Dier) -> bool:
	if not (d is Staf):
		return false
	var nu := Games.actief()
	if nu.is_empty():
		return false
	var def: Dictionary = (d as Staf).def
	return (def.get("spel", []) as Array).has(nu) \
		or (Ui.staand() and (def.get("spel_staand", []) as Array).has(nu))

## Does a member of staff stand within `WereldPersoneel.AFSTAND` of this place?
func _bij_personeel(kamer_id: String, p: Vector2) -> bool:
	if not _personeel_aan:
		return false
	for id in _personeel_orde:
		var d: Staf = _personeel[id]
		if d.kamer == kamer_id and Vector2(d.x, d.z).distance_to(p) < WereldPersoneel.AFSTAND:
			return true
	return false

func _personeel_tik() -> void:
	if not _personeel_aan:
		return
	for id in _personeel_orde:
		var d: Staf = _personeel[id]
		if d.kamer == _kamer_nu:
			_staf_tik(d)

func _staf_tik(d: Staf) -> void:
	d.bob = sin(_tikken * 0.085 + d.fase) * 0.8 - 0.4
	if d.hup > 0:
		d.hup -= 1
	if d.hup_wacht > 0:
		d.hup_wacht -= 1
		if d.hup_wacht == 0:
			d.hup = HUP_TIKKEN
	var pose := "rust"
	if d.actie_t > 0:
		d.actie_t -= 1
		pose = _staf_pose(d)
		if d.actie_t == 0:
			d.actie = ""
	elif not rust():
		var periode := 75 + (d.nr * 17) % 60
		var t := (_tikken + int(d.fase * 40.0)) % periode
		var doet: Array = d.def.get("doet", ["kijk", "tril"])
		if t == 0 and not doet.is_empty():
			d.actie = str(doet[(_tikken / periode + d.nr) % doet.size()])
			d.actie_t = STAF_ACTIE
			pose = _staf_pose(d)
		elif (_tikken + int(d.fase * 10.0)) % (48 + (d.nr * 13) % 30) < 2:
			pose = "knipper"
	_staf_beeld(d, pose)
	vuil()

## The frame of what he is doing now.
func _staf_pose(d: Staf) -> String:
	match d.actie:
		"blij":
			return "blijA" if (_tikken / 5) % 2 == 0 else "blijB"
		"kwispel":
			return "kwispelA" if (_tikken / 3) % 2 == 0 else "kwispelB"
		"hap":
			return "hap1" if (_tikken / 4) % 2 == 0 else "hap2"
		"snuif", "kijk", "tril":
			return d.actie
	return "rust"

## The camera comes into a room: its staff says hello, one after the other.
func _personeel_groet(kamer_id: String) -> void:
	if not _personeel_aan or not levendig():
		return
	var i := 0
	for id in _personeel_orde:
		var d: Staf = _personeel[id]
		if d.kamer != kamer_id:
			continue
		d.actie = "blij"
		d.actie_t = STAF_GROET + i * 4
		d.hup_wacht = 6 + i * 5
		i += 1

## A guest hops for a right answer (`juich`): the staff of the room is glad too.
func _personeel_juicht() -> void:
	if not _personeel_aan:
		return
	var i := 0
	for id in _personeel_orde:
		var d: Staf = _personeel[id]
		if d.kamer != _kamer_nu:
			continue
		d.actie = "blij"
		d.actie_t = STAF_GROET
		d.hup_wacht = 3 + i * 3
		i += 1
