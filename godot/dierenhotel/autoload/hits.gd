extends Node
## Hits — the button layer over the world.  Autoload #3.
##
## Replaces `demos/dierenhotel/hits.js`.  The HTML version measured every DOM
## button and then pushed them apart in four evasion rounds; this port places
## them STRUCTURALLY, in one deterministic pass, on a band grid (architecture.md
## §4.3).  A button anchored `boven` snaps its bottom edge to the bottom of the
## lowest band that still ends GAT px above the object -> 0 % coverage by
## construction, not by iteration.
##
## Controls live in `Ui.knoplaag`, a Control that exactly covers the world
## frame, so 1 unit = 1 css px and every hotspot is a real focusable Button.

const MAX_PER_KAMER := 16   ## world.md §5.4 step 3
const GAT := 4              ## css-px between a button and its object
const RIJ := 52             ## band height  = 48 px tap target + 4 px air
const KOL := 56             ## column width = the hits.js fallback button width
const RAND := 6             ## air to the frame edge
const TAG_IN := 0.1         ## a number tag may cover a tenth of its object
const GROOT := 3.0          ## `op: "aan"`: an object this many button areas big may carry the button
const KRAP := 2             ## the hard frame edge: nothing goes past it
const KLEEF := 5            ## css-px between a card and its choice strip
const PAAR_BANDEN := 6      ## how many bands a card may step to find room for its strip
const PAAR_SCHUIF := 40.0   ## how far the frame edge may slide a strip along its card

enum Laag {VAST = 0, SPEL = 1, HOTEL = 2, WENS = 3}

signal hotspot_getikt(id: String)

var _spots: Dictionary = {}        ## id -> Spot
var _volgorde: Array[String] = []  ## insertion order
var _voorrang: String = ""         ## the game that picks its places first
var _bezet: Dictionary = {}        ## "rij|kol" -> true, rebuilt every placement
var _geplaatst: Array[Rect2] = []  ## the rectangles already handed out this pass
var _vakken: Array[Rect2] = []     ## object boxes in view; a button avoids all of them
var _vakken_mee: Array[Rect2] = [] ## ... the ones that walk with a guest (a name plate, a wish bubble)
## The boxes of the guests in view, this pass.  A guest walks: a button that
## hangs on a thing that stands still does not step aside for him (owner,
## 2026-09-24: "Wanneer boef binnenkomt wisselen de gang en prikbord icoontjes
## supervaak. Ik zie dat icoon indeling en consistentie nog steeds niet gefixt
## is") — `_negeer_dieren` is set while such a button chooses its place.
var _dieren_vak: Array[Rect2] = []
var _staande_vak: Array[Rect2] = []  ## ... of the ones that stand still (not walking)
## Which guests a check ignores right now: GEEN (none), LOPERS (the ones that
## walk) or ALLE.
enum Negeer {GEEN, LOPERS, ALLE}
var _negeer_dieren := Negeer.GEEN
## A button that stepped aside for a guest standing on its place goes back
## once that place is this far clear of him: a guest who stands still still
## blinks, wags and turns, and his box breathes with it.
const STIL_MARGE := 24.0
## A guest counts as standing still once he has not walked for this many think
## ticks (World.TIK, 15 a second): a guest between two legs of his walk, or one
## who looks round for a moment on his way, has not stopped.
const STIL_TIKKEN := 8
var _liep_op: Dictionary = {}   ## guest id -> the last think tick he was seen walking
var _mijd_balie_nu := false        ## while placing a hotel element: the desk is a box too
var _kaart_vrij: Array[Rect2] = [] ## boxes a fixed card may not cover either (the desk)
var _strook_van: Dictionary = {}   ## card id -> the answer strip glued to it, this pass
var _strook_plek: Dictionary = {}  ## card id -> the place its pair kept for the strip
var _paar_cache: Dictionary = {}   ## card id -> the last pair, while nothing changed
var _laatste: Dictionary = {}   ## id -> {rect, vlak, dekking, op, laag, prio, krap, gestapeld}
## The maths bar of PLAN.md §3.1 as a wall.  The paper is walled off before
## anything chooses a place, so no band, no button and no loose card may end up
## inside it.  It is deliberately NOT in `_geplaatst`: the card and the strip
## that are docked in the bar are placed BY the bar and pass straight through
## the collision check, and their own rectangles must not make the paper look
## occupied to themselves.
var _balk_muur: Array[Rect2] = []

class Spot extends RefCounted:
	var id: String
	var kamer: String
	var x: float
	var z: float
	var y: float
	var vlak: Rect2 = Rect2()      ## the object's own screen rect, if the caller knows it
	var vlak_nu: Rect2 = Rect2()   ## and the one this pass really used
	var obj: String = ""           ## the object it hangs on, when it has a name
	var op_dier := false           ## its box is a guest's own (its `volg` says `dier`): it walks
	var _voorwerp: Dictionary = {} ## the thing that was found for it, cached
	var _voorwerp_sleutel := ""
	var maat: Vector2 = Vector2.ZERO   ## explicit minimum size (0 = ask the Control)
	var kleef_aan: String = ""     ## glue my top edge under the rect of this id
	var kind: String = "btn"       ## btn | drop | tag | naam | ...
	var geen_vlak := false         ## sits ON its object on purpose (a dial tag): no lift-off
	var paar := true               ## a card placed together with its answer strip (`paar: false`: its game plans that)
	var op: String = "auto"        ## auto | boven | onder | midden | rand
	var prio: int = 5
	var vast := false
	var d: float = NAN             ## depth override
	var klas: String = ""
	var door: String = ""          ## owner (game id, "hotel", "registry")
	var volg: Callable             ## optional per-frame position provider
	var aan: Callable              ## tap handler
	var on_weg: Callable
	var knoop: Control
	var vangvlak: UiVangvlak = null   ## union of button and object, for a drop
	var drop: String = ""             ## the name a dragged item must carry
	var data: Dictionary = {}
	var val: Callable                 ## the game's drop handler
	var tik_vlak := false             ## a tap on the object presses the button too
	var geleend_door: String = ""     ## a game borrowed this hotel button
	var eigen_aan: Callable           ## and this is what it did before
	var laag := Laag.HOTEL
	var zichtbaar := true
	## The rekenwacht (`Reken`, 2026-10-09): `reken: true` — a tap or a drop
	## here is maths (a drop target of a sorting game); `vrij: true` — an
	## in-game free action, refused once the free budget is out even while its
	## game runs.  Everything else is "spel".
	var reken := false
	var vrij := false
	## The upright phone (`Ui.staand`): this button is a TILE in the panel under
	## the room instead of a label over its thing — the hotel's game entries and
	## the bell, and whatever a game or the bill asks for with `paneel: true`.
	var paneel := false
	## A picture that names its own place on the glass (`BordSpel`, 2026-12-31):
	## func() -> Rect2 in frame units; an empty one = placed like any other.  On an
	## upright phone such a picture may run on over the panel, down to the card.
	var rechthoek := Callable()
	var pip: Control = null           ## a tile's mark over its thing in the room: glitter (`UiGlinster`), or the round pictogram of before (`PIPS`)
	var eigen_reken := false          ## what a borrowed button was before (`leen`)
	var eigen_vrij := false

# ------------------------------------------------------------------- API

## `Hits.maak(o)`.  Returns the id.  Every key of world.md §5.4 is accepted.
func maak(o: Dictionary) -> String:
	if Ui.knoplaag == null:
		push_error("Hits.maak before Ui.registreer_lagen()")
		return ""
	var id: String = o.get("id", "spot%d" % _spots.size())
	if _spots.has(id):
		weg(id)
	var s := Spot.new()
	s.id = id
	s.kamer = o.get("kamer", World.kamer_nu())
	s.x = o.get("x", 0.0)
	s.z = o.get("z", 0.0)
	s.y = o.get("y", 0.0)
	s.kind = o.get("kind", "btn")
	s.geen_vlak = bool(o.get("geen_vlak", false))
	s.rechthoek = o.get("rechthoek", Callable())
	s.paar = bool(o.get("paar", true))
	s.op = o.get("op", "auto")
	s.prio = o.get("prio", 5)
	s.vast = o.get("vast", false)
	s.d = o.get("d", NAN)
	s.klas = o.get("klas", "")
	s.door = o.get("door", "")
	s.volg = o.get("volg", Callable())
	s.aan = o.get("aan", Callable())
	s.on_weg = o.get("on_weg", Callable())
	s.vlak = o.get("vlak", Rect2())
	s.obj = o.get("obj", "")
	s.maat = o.get("maat", Vector2.ZERO)
	s.kleef_aan = o.get("kleef_aan", "")
	s.drop = o.get("drop", "")
	s.data = o.get("data", {})
	s.val = o.get("val", Callable())
	s.tik_vlak = bool(o.get("tik_vlak", false))
	s.reken = bool(o.get("reken", false))
	s.vrij = bool(o.get("vrij", false))
	s.paneel = bool(o.get("paneel", s.door == "registry" and s.klas.begins_with("hotgame")))
	s.knoop = Ui.maak_knop(s.kind, o)
	# Always connected, also when the hotspot has no handler yet: that is what
	# lets a game BORROW one of the hotel's buttons (`ctx.hotspots.pak`).
	# The rekenwacht counts every tap here, once, and a refused one (a free tap
	# while the child owes the hotel a sum) does nothing at all: no click, no
	# `hotspot_getikt`, no handler — `Reken` shakes the button and says why.
	if s.knoop is BaseButton:
		(s.knoop as BaseButton).pressed.connect(func() -> void:
			if not Reken.laat_door_spot(s):
				return
			Snd.tik()
			hotspot_getikt.emit(s.id)
			if s.aan.is_valid():
				Ui.roep(s.aan, [s]))
	Ui.laag_voor(s.kind).add_child(s.knoop)
	if s.drop != "" and Ui.vanglaag != null:
		s.vangvlak = UiVangvlak.new()
		s.vangvlak.name = "V" + id
		s.vangvlak.drop = s.drop
		s.vangvlak.data = s.data
		s.vangvlak.val = _drop_poort(s)
		s.vangvlak.knop = s.knoop as BaseButton if s.tik_vlak else null
		Ui.vanglaag.add_child(s.vangvlak)
	# A new Control stands on the glass at (0, 0) until the first placement.  Over
	# a panel that never goes away that flash is a strip of answers, or all the
	# tiles of the room, in the corner of the picture: it waits outside the frame.
	if Ui.staand():
		s.knoop.position = Vector2(-4096.0, -4096.0)
	_spots[id] = s
	_volgorde.append(id)
	return id

func weg(id: String) -> void:
	if not _spots.has(id):
		return
	var s: Spot = _spots[id]
	if s.on_weg.is_valid():
		s.on_weg.call(s)
	if is_instance_valid(s.knoop):
		s.knoop.queue_free()
	if s.vangvlak != null and is_instance_valid(s.vangvlak):
		s.vangvlak.queue_free()
	if s.pip != null and is_instance_valid(s.pip):
		s.pip.queue_free()
	_spots.erase(id)
	_volgorde.erase(id)
	_laatste.erase(id)

func wis_eigenaar(door: String) -> void:
	geef_terug(door)
	for id in _volgorde.duplicate():
		var s: Spot = _spots[id]
		if s.door == door:
			weg(id)

## A drop is a child interaction too: the catch area calls this instead of the
## game's handler, so the rekenwacht counts it (and may refuse it) first.  It
## reads `s.val` when the drop lands, so `zet_drop` needs no second step.
func _drop_poort(s: Spot) -> Callable:
	return func(lading: Variant, data: Variant) -> void:
		if not Reken.laat_door_spot(s, true):
			return
		if s.val.is_valid():
			Ui.roep(s.val, [lading, data])

## The rectangle a hotspot was placed at in the last pass, `Rect2()` when it
## was not placed (another room, culled, gone).  `debug()` without the copy.
func rect_van(id: String) -> Rect2:
	var l: Dictionary = _laatste.get(id, {})
	return l.get("rect", Rect2())

# --------------------------------------------------------------- lenen

## `ctx.hotspots.pak(id, fn)` — a game borrows one of the hotel's own buttons
## while it runs (world.md §5.3).  The button keeps its place and its picture;
## only what it does changes, and `Games.stop()` gives it back.
func leen(id: String, door: String, fn: Callable) -> bool:
	var s: Spot = _spots.get(id)
	if s == null or s.geleend_door != "":
		return false
	s.geleend_door = door
	s.eigen_aan = s.aan
	s.aan = fn
	# the game may mark its borrowed button as maths (`spot.reken = true`, a
	# bowl that takes its biscuits); the hotel gets it back as it lent it
	s.eigen_reken = s.reken
	s.eigen_vrij = s.vrij
	return true

func geef_terug(door: String) -> void:
	for id in _volgorde:
		var s: Spot = _spots[id]
		if s.geleend_door == door:
			s.aan = s.eigen_aan
			s.eigen_aan = Callable()
			s.geleend_door = ""
			s.reken = s.eigen_reken
			s.vrij = s.eigen_vrij

# --------------------------------------------------------------- slepen

## The catch area under a screen point, or `null`.
##
## Godot hands a drop to the Control under the finger and then walks its PARENT
## chain, stopping at the first MOUSE_FILTER_STOP ancestor.  The catch areas
## live in `Ui.vanglaag`, a SIBLING of `Ui.knoplaag`, so a drop that lands on a
## button (every hotspot IS a button) never reached them and was refused in
## silence — and a hotspot without an object rectangle has no uncovered catch
## area at all, because there its catch area IS the button.  Every Control in
## the hotspot layers therefore asks this and forwards the drop itself.
##
## The SMALLEST catch area under the point wins: it is the most specific target
## a child can be aiming at.  Asking `_can_drop_data` is part of the answer, not
## a side effect — that is what lights the target up while the finger hovers
## (`ui/vangvlak.gd` `drop-hot`), so everything else is cooled down again in the
## same pass; otherwise a hook keeps glowing after the finger has moved on.
func vang_onder(punt: Vector2, lading: Variant) -> UiVangvlak:
	var beste: UiVangvlak = null
	var kleinste := INF
	for id in _volgorde:
		var s: Spot = _spots[id]
		var v := s.vangvlak
		if v == null or not is_instance_valid(v) or not v.is_inside_tree():
			continue
		if not v.is_visible_in_tree() or not s.zichtbaar:
			continue
		if not v.get_global_rect().has_point(punt):
			continue
		if not v._can_drop_data(punt - v.get_global_position(), lading):
			continue
		var opp := v.size.x * v.size.y
		if opp < kleinste:
			kleinste = opp
			beste = v
	_koel_vangvlakken(beste)
	return beste

## The catch area a TAP at a screen point is for, or `null`: of the ones that
## press their button (`tik_vlak`, the hotel's bowls and doors) and stand on the
## glass, the smallest under the point — the same rule as a drop, so a bowl in
## a doorway is the bowl.  The button itself sits in the layer above and takes
## its own taps; this is the rest of the object (owner, 2026-09-25: "er staat
## 'Tik op het bakje' maar wanneer ik op het bakje tik gebeurt er niks").
func tik_onder(punt: Vector2) -> UiVangvlak:
	var beste: UiVangvlak = null
	var kleinste := INF
	for id in _volgorde:
		var s: Spot = _spots[id]
		var v := s.vangvlak
		if v == null or not is_instance_valid(v) or not v.is_inside_tree():
			continue
		if not s.tik_vlak or not s.zichtbaar or not v.is_visible_in_tree():
			continue
		if not is_instance_valid(s.knoop) or not s.knoop.is_visible_in_tree():
			continue
		if not v.get_global_rect().has_point(punt):
			continue
		var opp := v.size.x * v.size.y
		if opp < kleinste:
			kleinste = opp
			beste = v
	return beste

## Is a drag running right now?  When it is not, no target may glow.
func sleept() -> bool:
	if Ui.knoplaag == null or not is_instance_valid(Ui.knoplaag) or not Ui.knoplaag.is_inside_tree():
		return false
	var vp := Ui.knoplaag.get_viewport()
	return vp != null and vp.gui_is_dragging()

## Every catch area but one back to cold.  An empty Dictionary carries no
## `sleep`, so `_can_drop_data` says no and clears the glow — the catch area
## keeps its own state, this only asks it the question again.
func _koel_vangvlakken(behalve: UiVangvlak) -> void:
	for id in _volgorde:
		var s: Spot = _spots[id]
		var v := s.vangvlak
		if v == null or v == behalve or not is_instance_valid(v):
			continue
		v._can_drop_data(Vector2.ZERO, {})

## Rewire what a hotspot accepts, in ONE call: Spot, catch area and the place
## over the button stay in step.  Setting `s.val` and `s.vangvlak.val` by hand
## (voerkar) is two half-truths; `data` was forgotten there every time.
##
## An empty `data` keeps the data the hotspot already had — a borrowed bowl
## keeps knowing which room and slot it is.  An empty `drop` takes the catch
## area away again.  Returns false when there is no such hotspot.
func zet_drop(id: String, drop: String, val: Callable, data: Dictionary = {}) -> bool:
	var s: Spot = _spots.get(id)
	if s == null:
		return false
	s.drop = drop
	s.val = val
	if not data.is_empty():
		s.data = data
	if drop.is_empty():
		if s.vangvlak != null and is_instance_valid(s.vangvlak):
			s.vangvlak.queue_free()
		s.vangvlak = null
		return true
	if (s.vangvlak == null or not is_instance_valid(s.vangvlak)) and Ui.vanglaag != null:
		s.vangvlak = UiVangvlak.new()
		s.vangvlak.name = "V" + id
		Ui.vanglaag.add_child(s.vangvlak)
	if s.vangvlak == null or not is_instance_valid(s.vangvlak):
		return false
	s.vangvlak.drop = s.drop
	s.vangvlak.data = s.data
	s.vangvlak.val = _drop_poort(s)
	s.vangvlak.knop = s.knoop as BaseButton if s.tik_vlak else null
	var rect := Rect2()
	if _laatste.has(id):
		rect = _laatste[id]["rect"]
	elif is_instance_valid(s.knoop):
		rect = Rect2(s.knoop.position, s.knoop.size)
	# Before the first placement pass there is no rectangle to sit on yet; the
	# next `plaats()` gives it one.  Merging an empty one would stretch the
	# catch area from the frame's corner to the object.
	if rect.size.x > 0.0 and rect.size.y > 0.0:
		_zet_vangvlak(s, rect)
	return true

func wis_alles() -> void:
	for id in _volgorde.duplicate():
		weg(id)

## The running game picks its places first and its buttons never give way.
func voorrang(spel_id: String) -> void:
	_voorrang = spel_id

func voorrang_van() -> String:
	return _voorrang

func lijst() -> Array[String]:
	return _volgorde.duplicate()

func spot(id: String) -> Spot:
	return _spots.get(id)

## Diagnostics used by the tests and the browser probe: the placed rectangle of
## every hotspot and how much of its own object it covers (must be 0 %).
func debug() -> Dictionary:
	return _laatste.duplicate(true)

func dekking(id: String) -> float:
	var l: Dictionary = _laatste.get(id, {})
	return l.get("dekking", 0.0)

# ------------------------------------------------------------- de plaatsing

## Runs once per drawn frame, after the world has moved.  One pass, no evasion.
func plaats() -> void:
	var kader := World.kader_rect()
	if kader.size.x <= 0.0:
		return
	# A drag that ended somewhere else leaves its last target glowing: once the
	# finger is gone nothing asks the catch area anything again.  Since `S1` a
	# hover over a BUTTON lights its target too, so that stray mint frame would
	# now be easy to leave behind.  One sweep per frame while nothing is being
	# dragged; a catch area only redraws when its state really changed.
	if not sleept():
		_koel_vangvlakken(null)
	_bezet.clear()
	_geplaatst.clear()
	_vakken.clear()
	_vakken_mee.clear()
	# The maths bar is walled off before anything chooses a place: the paper is
	# off limits to every band and every button (PLAN.md §3.1).  Its cells go
	# into `_bezet` so the band grid never hands one out, and the rectangle
	# itself into `_balk_muur` so the free-form checks see it too.  Empty for
	# the whole time no card is docked, which is most of the game.
	_balk_muur.clear()
	if Ui.balk_aan():
		var balk := Ui.balk_rect()
		if balk.size.x > 0.0 and balk.size.y > 0.0:
			_balk_muur.append(balk)
			for cel in _cellen_van(balk, kader):
				_bezet[cel] = true
	# The counter is the one piece of world a card may not hide: the bell, the
	# till, the book and the lamp all stand on it (V1 finding 4).  Piece by
	# piece, not the one box round the diagonal desk: that box is mostly the
	# floor in front of the counter, and everything that belongs AT the counter
	# — the check-in card, the families, the bill's hints — was pushed away
	# from it (owner, 2026-09-23).
	_kaart_vrij.clear()
	_kaart_vrij.append_array(World.vlakken_van_balie())
	var som_nu := Ui.som_in_beeld()     # asked once per pass (door signs, below)
	# The bill is maths from its first card to its last coin: while the child
	# counts the coins onto the counter no sum card is up, and every way out
	# came back over the counting and the family's bubble (blind check
	# 2026-12-17, a phone on its side).  The bill's own things on the glass of
	# this room count as a hotel sum for the two rules below.
	var kamer_hier := World.kamer_nu()
	for rid in _volgorde:
		var rs: Spot = _spots[rid]
		if rs.door == "rekening" and rs.kamer == kamer_hier:
			som_nu = true
			break
	# the rekenwacht has shut the gate: the ways out of the room dim (below)
	var dim_nu := Reken.dimt()
	var staand_nu := Ui.staand()
	var speler_nu := Games.speler() if staand_nu \
		and not bool(Games.definitie(Games.actief()).get("namen", false)) else ""
	var strook_nu := staand_nu and Ui.balk_strook_node() != null
	var lijstje: Array[Spot] = []
	for id in _volgorde.duplicate():
		var s: Spot = _spots[id]
		# A Control can be freed from under a hotspot when the whole shell goes
		# (a scene change, a test tearing down its viewport).  Drop the spot
		# instead of writing to a freed object one frame later.
		if not is_instance_valid(s.knoop):
			weg(id)
			continue
		if s.volg.is_valid():
			var v: Dictionary = s.volg.call()
			if not v.is_empty():
				s.x = v.get("x", s.x)
				s.z = v.get("z", s.z)
				s.y = v.get("y", s.y)
				s.kamer = v.get("kamer", s.kamer)
				s.vlak = v.get("vlak", s.vlak)
				s.op_dier = v.has("dier")
		s.laag = _laag_van(s)
		s.zichtbaar = s.kamer == World.kamer_nu()
		s.vlak_nu = Rect2() if s.geen_vlak else _vlak_van(s)
		# While a game has priority the wish bubbles step aside (world.md §5.2),
		# and so does every other button of the hotel: doors, bell, board, the
		# entries of the other games — they are not part of the sum and they
		# took half the frame (owner, 2026-09-18).  What the game BORROWED
		# (`ctx.hotspots.pak`) is its own for the time being and stays, and so
		# does what the hotel hangs up FOR it (`data.spel`): the "komt eraan"
		# bubble of the animal the game waits for (owner, 2026-09-23); the
		# fixed layer (name plates, number tags) is information, not a button.
		if _voorrang != "" and s.laag in [Laag.WENS, Laag.HOTEL] \
				and s.geleend_door != _voorrang \
				and str(s.data.get("spel", "")) != _voorrang:
			s.zichtbaar = false
		# While a sum is being answered the hotel's door signs step aside too
		# (owner, 2026-09-24: "Kan je tijdens een rekensom de hotkeys voor
		# mappen verbergen"); the rule is `Ui.is_som`.  A BORROWED door is the
		# game's own tool and stays.
		if som_nu and s.zichtbaar and s.klas.contains("hotdeur") and s.geleend_door == "":
			s.zichtbaar = false
		# ... and while a HOTEL sum is answered (no game runs: the check-in, the
		# bill, the quick sum) the hotel's other ways out step aside as well: the
		# game entries of the room, the board on the wall, the bell and the lamp
		# (play test 2026-12-17: "the bill shows 11 buttons" on a phone, and a
		# game entry tapped there left the sum).  A game hides them itself (above).
		if som_nu and _voorrang == "" and s.zichtbaar and s.geleend_door == "" \
				and _wijkt_voor_som(s):
			s.zichtbaar = false
		# On an upright phone the name plates of the guests who only stand around
		# cover half of what has to be counted: while a game has an animal of the
		# turn, his is the only one.  A game that asks about the names themselves
		# (the parcel in the circle, the photo) says `namen: true`.
		if staand_nu and s.zichtbaar and s.kind == "naam" and _voorrang != "" \
				and speler_nu != "" and s.id != Ui.PLAAT + speler_nu:
			s.zichtbaar = false
		# An upright phone: a card in the panel has the panel to itself.  The
		# tiles go (also for a card that is no sum: the check-in's rooms), and so
		# does every other card of this room with its strip — there is no place
		# left for a loose card — until the panel is free again.
		if staand_nu and s.zichtbaar and Ui.balk_kaart() != "":
			if s.kind == "kaart" or s.kind == "keuzes":
				var kaart_id := s.id if s.kind == "kaart" else s.kleef_aan
				if kaart_id != "" and kaart_id != Ui.balk_kaart() and not Ui.kaart_los(kaart_id):
					s.zichtbaar = false
			elif s.paneel and s.geleend_door == "" and (s.door == "registry" or s.door == "hotel" \
					or strook_nu):
				s.zichtbaar = false
		if s.zichtbaar:
			lijstje.append(s)
		else:
			# A hotspot in ANOTHER ROOM is not laid out this pass, so its Control
			# has to be taken off the glass here — it used to keep `visible =
			# true` at whatever size it last had, which for a bubble created
			# while its guest was already elsewhere is 0 x 0: a 10 px blob with
			# its sentence spilling down the frame, one letter per line (V1-1).
			_verberg(s)
	_plaat_genoemd(lijstje)
	# cull: at most 16 per room, lowest layer and priority go first
	lijstje.sort_custom(func(a: Spot, b: Spot) -> bool:
		# The door signs before everything else, in every layer: a sign has ONE
		# place — on its door — and every other element gives way to it, not
		# the other way round (owner, 2026-09-24: "Kamer 2 staat onder de deur
		# maar kamer 1 boven de deur. Dit is geen consistente plaats").
		var ad := _is_deurbord(a)
		var bd := _is_deurbord(b)
		if ad != bd:
			return ad
		# A name plate is information that walks with its guest: it gives way
		# to the buttons of the game and the hotel instead of pushing them
		# along (owner, 2026-09-24, see `_dieren_vak`), and goes before the
		# wish bubbles, which walk as well.
		var al := _sorteer_laag(a)
		var bl := _sorteer_laag(b)
		if al != bl:
			return al < bl
		var ak := a.kleef_aan != ""
		var bk := b.kleef_aan != ""
		if ak != bk:
			return not ak          # what glues onto something is placed last
		if a.prio != b.prio:
			return a.prio > b.prio
		# What hangs on an object has exactly ONE good place; what floats over
		# the room may go anywhere, so the bound element chooses first (I1
		# finding 2 — the morning board's task card used to take the cell under
		# the bell and push the 🔔 button a whole band further down).
		var av := a.vlak_nu.size.x > 0.0 and a.vlak_nu.size.y > 0.0
		var bv := b.vlak_nu.size.x > 0.0 and b.vlak_nu.size.y > 0.0
		if av != bv:
			return av
		return _diepte(a) > _diepte(b))
	# Cull (B3, PLAN.md): at most `MAX_PER_KAMER` per room, but a spot that
	# anchors to the maths bar is NOT counted.  The bar limits itself already
	# — one card and one strip, and `Ui.balk_bepaal()` lets go when they do
	# not fit — so charging those two against the ceiling of sixteen took two
	# places away from the room for nothing.  That is exactly what §4 asks
	# for here: "dat geeft de keuken meteen twee plaatsen terug".
	var geteld := 0
	for s in lijstje:
		if _op_van(s) == "balk" or (staand_nu and _is_tegel(s)):
			continue
		if geteld >= MAX_PER_KAMER:
			s.zichtbaar = false
			continue
		geteld += 1
	# which card carries which answer strip: the two are placed as a pair
	_strook_van.clear()
	_strook_plek.clear()
	for s in lijstje:
		if s.zichtbaar and s.kind == "keuzes" and s.kleef_aan != "":
			_strook_van[s.kleef_aan] = s
	# the things of the room and its guests, before the boxes below ask for them
	_verzamel_dingen(World.kamer_nu())
	# Every object still in view is a box that a button must stay off.  A box
	# that IS a guest — a card or a bubble that hangs on an animal and walks
	# with him (its `volg` says `dier`) — goes with the name plates in
	# `_vakken_mee`, so a button on a thing that stands still follows the rule
	# for guests (`_plek_stilstaand`).  As a plain box it bypassed that rule,
	# and a waiting guest's wagging and blinking (his box changes with every
	# drawn frame) made the 🍬 Snoeppot button jump between the jar and the top
	# of the lobby in every frame (owner, 2026-12-06: "het begint af en toe te
	# flickeren"; `tests/test_flikker.gd`).
	for s in lijstje:
		if s.zichtbaar and s.vlak_nu.size.x > 0.0 and s.vlak_nu.size.y > 0.0:
			if s.kind == "naam" or s.laag == Laag.WENS or s.op_dier:
				_vakken_mee.append(s.vlak_nu)
			else:
				_vakken.append(s.vlak_nu)
	# The front door of the receptie is a thing as well, though no button hangs
	# on it: without its box the evening's 🌙 button covered up to 69 % of it and
	# the bill's buttons 42 % (2026-09-23, the entrance of `Rooms.ingang`).
	var ingang := World.vlak_van_ingang(World.kamer_nu())
	if ingang.size.x > 0.0 and ingang.size.y > 0.0:
		_vakken.append(ingang)
	# the tiles of the panel on an upright phone, before a card asks for its place
	var tegels := _leg_paneel(lijstje) if staand_nu else {}
	_paneel_bezet = not tegels.is_empty()
	var letter_nu := 24
	for tid in tegels:
		if not ((_spots[tid] as Spot).knoop is UiHotKnop):
			continue          # a game's own field (`_eigen_veld`)
		letter_nu = mini(letter_nu, ((_spots[tid] as Spot).knoop as UiHotKnop).tegel_letter(
			(tegels[tid] as Rect2).size, _tegel_beeld(_spots[tid]) != null))
	# the door signs of this room, chosen as one set before anything is placed
	_kies_deurborden(lijstje, kader)
	# place front-most first inside each layer
	var rijen := maxi(1, int((kader.size.y - 2 * RAND) / RIJ))
	var kolommen := maxi(1, int((kader.size.x - 2 * RAND) / KOL))
	for s in lijstje:
		if not s.zichtbaar:
			_verberg(s)
			continue
		s.knoop.visible = true
		var mik := World.mik_punt(s.x, s.z, s.y)
		if tegels.has(s.id) and s.kind == "eigen":
			_zet_veld(s, tegels[s.id], mik)
			continue
		if tegels.has(s.id):
			_zet_tegel(s, tegels[s.id], mik, letter_nu)
			continue
		if s.rechthoek.is_valid():
			var zelf: Rect2 = s.rechthoek.call()
			if zelf.size.x > 1.0 and zelf.size.y > 1.0:
				_zet_veld(s, zelf, mik)
				_laatste[s.id]["op"] = "zelf"
				_reserveer(zelf, kader)
				continue
		_geen_tegel(s)
		if staand_nu and s.knoop is UiHotKnop:
			(s.knoop as UiHotKnop).badge_binnen(s.knoop.position.x + s.knoop.size.x > kader.size.x - 14.0)
		var maat := _maat_van(s)
		# The counter is a thing too (owner, 2026-09-14: the board's cards and
		# the 📋 button lay over it).  A game with priority keeps its own
		# plates on the desk (the key board's hooks, I2); everything of the
		# hotel stays off it.
		_mijd_balie_nu = s.laag != Laag.SPEL and s.op != "aan"
		var uit := {}
		if _staat_stil(s) and not _is_deurbord(s):
			uit = _plek_stilstaand(s, mik, maat, kader, rijen, kolommen)
		else:
			uit = _blijf_staan(s, mik, maat, kader)
			if uit.is_empty():
				uit = _kies_plek(s, mik, maat, kader, rijen, kolommen)
		var rect: Rect2 = uit["rect"]
		s.knoop.custom_minimum_size = maat
		s.knoop.size = maat
		s.knoop.position = rect.position
		# a bubble that only speaks points its tail at what it talks about
		if s.knoop is UiWolk:
			(s.knoop as UiWolk).richt(_richtpunt(rect, s.vlak_nu, mik) - rect.position)
		_laatste[s.id] = {
			"id": s.id, "op": uit["op"], "laag": s.laag, "prio": s.prio,
			"rect": rect, "vlak": s.vlak_nu, "krap": uit["krap"], "mik": mik,
			# true when the two bands beside the object were full and the
			# element had to stack somewhere else in the frame
			"gestapeld": uit.get("gestapeld", false),
			"dekking": _dekking(rect, s.vlak_nu),
			# a door sign: "deur" (on the opening), "latei" (over the lintel)
			# or "" (neither: the band grid took it — a finding for the tests)
			"deurplek": uit.get("deurplek", ""),
		}
		_zet_vangvlak(s, rect)
		# During a rekenmoment (`Reken.dimt`) the door and lift signs the hotel
		# owns dim, like the room bar: they still take a tap, which shakes them
		# and says "first a sum".  A sign a game borrowed is that game's tool.
		if s.klas.contains("hotdeur"):
			var alfa := Reken.DIM if dim_nu and s.geleend_door == "" else 1.0
			if not is_equal_approx(s.knoop.modulate.a, alfa):
				s.knoop.modulate.a = alfa
	_plaatjes_achter_borden(lijstje)
	if staand_nu:
		_pips_wijken()

## A small round pictogram never lies over a guest's name: he walks on.
func _pips_wijken() -> void:
	if not PIPS:
		return
	for id in _volgorde:
		var s: Spot = _spots[id]
		if s.pip == null or not is_instance_valid(s.pip) or not s.pip.visible:
			continue
		var r := Rect2(s.pip.position, s.pip.size)
		for ander in _laatste:
			if str(ander).begins_with(Ui.PLAAT) and (_laatste[ander]["rect"] as Rect2).intersects(r):
				s.pip.visible = false
				break

## A game's big picture (`kind: "eigen"`: the board of groei, the clock of the
## wekker …) stands in front of the room; the name plate of a guest behind it
## was drawn over it (2026-12-15, "Vlam" over the balloon's height meter).  A
## plate that overlaps such a picture hides while it does.
func _plaatjes_achter_borden(lijstje: Array) -> void:
	var borden: Array[Rect2] = []
	for s in lijstje:
		if s.zichtbaar and s.kind == "eigen" and _laatste.has(s.id):
			borden.append(_laatste[s.id]["rect"])
	for s in lijstje:
		if s.kind != "naam" or not s.zichtbaar or not is_instance_valid(s.knoop) \
				or not _laatste.has(s.id):
			continue
		var r: Rect2 = _laatste[s.id]["rect"]
		var weg := false
		for b in borden:
			if b.intersects(r):
				weg = true
				break
		s.knoop.visible = not weg

# ----------------------------------------------------- het paneel (staand)

const TEGEL_GAT := 8.0
const TEGEL_RAND := 10.0
const TEGEL_LAAG := 56.0     ## a row under this takes another column first
const TEGEL_HOOG := 112.0    ## and it never gets higher than this
const PIP := 28.0
## The mark of a tile's thing in the room.  false (owner 2026-12-29: "De
## icoontjes bij elke opdracht zijn misschien een beetje saai … als die een
## beetje glitteren, zodat er geen icoontjes bij hoeven"): the thing GLITTERS
## (`UiGlinster` over its box).  true: the small round pictogram of before, kept
## whole to compare.
const PIPS := false

## Did the last pass put a button on this piece of the frame?
func staat_iets(r: Rect2) -> bool:
	for id in _laatste:
		if (_laatste[id]["rect"] as Rect2).intersects(r):
			return true
	return false

## Does a tile's small round pictogram (`Spot.pip`) lie in this rect of the room?
## The room's name on an upright screen steps aside for one (2026-12-29: a room
## that fills the glass brings a pip up to where the name stands).
func staat_pip(r: Rect2) -> bool:
	if not PIPS:
		return false
	for id in _volgorde:
		var s: Spot = _spots[id]
		if s.pip != null and is_instance_valid(s.pip) and s.pip.visible \
				and Rect2(s.pip.position, s.pip.size).intersects(r):
			return true
	return false

## Does a thing glitter in this rect of the room (`UiGlinster`)?  The room's name
## on an upright screen stands beside it where it can: the stars are drawn over it.
func staat_glans(r: Rect2) -> bool:
	for id in _volgorde:
		var s: Spot = _spots[id]
		if s.pip is UiGlinster and is_instance_valid(s.pip) and s.pip.visible \
				and Rect2(s.pip.position, s.pip.size).intersects(r):
			return true
	return false

## Does a tile stand in the panel right now (last pass)?
func paneel_bezet() -> bool:
	return _paneel_bezet

var _paneel_bezet := false

## Does this button stand in the panel of an upright phone?  A button a game
## borrowed is that game's tool and stays on its thing.
func _is_tegel(s: Spot) -> bool:
	return s.geleend_door == "" and s.knoop is UiHotKnop \
		and (s.paneel or s.klas.contains("hotreken"))

## The places of the tiles, id -> Rect2: a function of the panel, how many there
## are and the order they were made in — never of where their things are, so a
## trolley that is pushed swaps no two tiles.  The big "➕ Rekenen" button has the
## panel to itself; a button that asks to be pressed (the bell in the morning)
## stands first, over the whole width; under a card without answers (the coins
## of the bill) the tiles are one strip at the foot, where the answers would be.
func _leg_paneel(lijstje: Array) -> Dictionary:
	var uit := {}
	var vak := Ui.paneel_rect()
	var groot: Spot = null
	var eerst: Array[Spot] = []
	var rest: Array[Spot] = []
	for id in _volgorde:
		var s: Spot = _spots[id]
		if not s.zichtbaar or not lijstje.has(s) or not _is_tegel(s):
			continue
		if s.klas.contains("hotreken"):
			groot = s
		elif (s.knoop as UiHotKnop).pulseert():
			eerst.append(s)
		else:
			rest.append(s)
	var binnen := Rect2(vak.position + Vector2(TEGEL_RAND, TEGEL_RAND),
		vak.size - Vector2(2.0 * TEGEL_RAND, 2.0 * TEGEL_RAND))
	# A game's own FIELD in the panel (`kind: "eigen"` with `paneel: true`: the
	# slate of schooltje, 2026-12-27): under the docked card, in the place of an
	# answer strip and as high as the panel leaves — what the child writes on
	# lies under the thumb, as the answers do.  Only with a card in the panel
	# and no "➕ Rekenen": without them the field is placed like any own picture.
	var veld := _eigen_veld(lijstje)
	if veld != null and groot == null and Ui.balk_kaart() != "":
		var kaart := Ui.balk_kaart_node()
		var kaart_hoog := kaart.maat_balk().y if kaart != null else 40.0
		var veld_hoog := floorf(vak.size.y - UiThema.PANEEL_VOET - kaart_hoog - VELD_LUCHT)
		if veld_hoog >= VELD_MIN:
			for s in eerst + rest:
				s.zichtbaar = false
			uit[veld.id] = Rect2(Vector2(binnen.position.x, vak.end.y - UiThema.PANEEL_VOET - veld_hoog),
				Vector2(binnen.size.x, veld_hoog))
			Ui.zet_paneel_voet(veld_hoog)
			return uit
	if groot != null:
		# ... but the families at the desk: their bill IS a sum, and the rekenwacht
		# lets them through at this moment (`Reken._altijd`)
		var families: Array = []
		for s in eerst + rest:
			if s.id.begins_with("av_") and s.id != "av_morgen":
				families.append(s)
			else:
				s.zichtbaar = false
		var h := minf(96.0, binnen.size.y)
		if not families.is_empty():
			h = minf(72.0, (binnen.size.y - TEGEL_GAT) * 0.45)
			_vul_rooster(uit, families, Rect2(binnen.position + Vector2(0.0, h + TEGEL_GAT),
				binnen.size - Vector2(0.0, h + TEGEL_GAT)), mini(3, families.size()))
			uit[groot.id] = Rect2(binnen.position, Vector2(binnen.size.x, h))
			Ui.zet_paneel_voet(0.0)
			return uit
		uit[groot.id] = Rect2(Vector2(binnen.position.x, binnen.get_center().y - h * 0.5),
			Vector2(binnen.size.x, h))
		Ui.zet_paneel_voet(0.0)
		return uit
	if eerst.is_empty() and rest.is_empty():
		Ui.zet_paneel_voet(0.0)
		return uit
	if Ui.balk_kaart() != "":
		var alles := eerst + rest
		var hoog := 60.0
		var rij := Rect2(Vector2(binnen.position.x, vak.end.y - UiThema.PANEEL_VOET - hoog),
			Vector2(binnen.size.x, hoog))
		_vul_rooster(uit, alles, rij, mini(3, alles.size()))
		Ui.zet_paneel_voet(hoog)
		return uit
	Ui.zet_paneel_voet(0.0)
	var over := binnen
	if not eerst.is_empty():
		# half of the panel while there is nothing else, a row over the rest
		var h := minf(TEGEL_HOOG, over.size.y) if rest.is_empty() else 64.0
		if rest.is_empty():
			over = Rect2(over.position + Vector2(0.0, (over.size.y - h) * 0.5), Vector2(over.size.x, h))
		_vul_rooster(uit, eerst, Rect2(over.position, Vector2(over.size.x, h)), eerst.size())
		over = over.grow_individual(0.0, -(h + TEGEL_GAT), 0.0, 0.0)
	if rest.is_empty():
		return uit
	var kol := 1 if rest.size() == 1 else 2
	for k in range(kol, 5):
		kol = k
		var rijen := ceili(rest.size() / float(k))
		if (over.size.y - (rijen - 1) * TEGEL_GAT) / rijen >= TEGEL_LAAG:
			break
	_vul_rooster(uit, rest, over, kol)
	return uit

const VELD_LUCHT := 20.0     ## air over the card, between card and field, in the panel
const VELD_MIN := 96.0       ## a field lower than this is no place to write

## The first own field of this room that asks for the panel, or null.
func _eigen_veld(lijstje: Array) -> Spot:
	for id in _volgorde:
		var s: Spot = _spots[id]
		if s.kind == "eigen" and s.paneel and s.zichtbaar and lijstje.has(s) \
				and is_instance_valid(s.knoop):
			return s
	return null

## An own field in its cell of the panel (`_leg_paneel`).
func _zet_veld(s: Spot, cel: Rect2, mik: Vector2) -> void:
	s.knoop.custom_minimum_size = cel.size
	s.knoop.size = cel.size
	s.knoop.position = cel.position
	_laatste[s.id] = {"id": s.id, "op": "paneel", "laag": s.laag, "prio": s.prio,
		"rect": cel, "vlak": s.vlak_nu, "krap": false, "mik": mik, "gestapeld": true,
		"dekking": 0.0, "deurplek": ""}

func _vul_rooster(uit: Dictionary, stukken: Array, vlak: Rect2, kol: int) -> void:
	var rijen := ceili(stukken.size() / float(kol))
	var breed := floorf((vlak.size.x - (kol - 1) * TEGEL_GAT) / kol)
	var hoog := floorf(minf(TEGEL_HOOG, (vlak.size.y - (rijen - 1) * TEGEL_GAT) / rijen))
	var top := floorf(vlak.position.y + (vlak.size.y - rijen * hoog - (rijen - 1) * TEGEL_GAT) * 0.5)
	for i in stukken.size():
		var rij := i / kol
		var in_rij := mini(kol, stukken.size() - rij * kol)
		# a last row that is not full stands in the middle
		var links := vlak.position.x + (vlak.size.x - in_rij * breed - (in_rij - 1) * TEGEL_GAT) * 0.5
		uit[(stukken[i] as Spot).id] = Rect2(
			floorf(links + (i % kol) * (breed + TEGEL_GAT)), top + rij * (hoog + TEGEL_GAT), breed, hoog)

## One tile: the button in its cell with a picture of its thing, a small round
## pictogram over that thing in the room, and the thing itself starts the game
## too (owner, 2026-09-23: "Dan hangt elk spel aan iets wat je echt ziet";
## 2026-09-25 about the bowls: "wanneer ik op het bakje tik gebeurt er niks").
func _zet_tegel(s: Spot, cel: Rect2, mik: Vector2, letter: int) -> void:
	var knop := s.knoop as UiHotKnop
	knop.zet_tegel(cel.size, _tegel_beeld(s), letter)
	# twice: the first one gives the wrapping word its width, only then does the
	# button know that it is no taller than its cell
	knop.size = cel.size
	knop.get_combined_minimum_size()
	knop.size = cel.size
	knop.position = cel.position
	_laatste[s.id] = {"id": s.id, "op": "paneel", "laag": s.laag, "prio": s.prio,
		"rect": cel, "vlak": s.vlak_nu, "krap": false, "mik": mik, "gestapeld": true,
		"dekking": 0.0, "deurplek": ""}
	var aan_ding := s.vlak_nu.size.x > 0.0 and s.vlak_nu.size.y > 0.0 \
		and (s.door == "registry" or s.tik_vlak)
	if aan_ding and s.vangvlak == null and Ui.vanglaag != null and is_instance_valid(Ui.vanglaag):
		s.vangvlak = UiVangvlak.new()
		s.vangvlak.name = "V" + s.id
		s.vangvlak.knop = knop
		s.tik_vlak = true
		Ui.vanglaag.add_child(s.vangvlak)
	if s.vangvlak != null and is_instance_valid(s.vangvlak):
		s.vangvlak.visible = aan_ding
		s.vangvlak.position = s.vlak_nu.position
		s.vangvlak.size = s.vlak_nu.size
	if not aan_ding or knop.icoon().is_empty():
		if s.pip != null and is_instance_valid(s.pip):
			s.pip.visible = false
		return
	if s.pip == null or not is_instance_valid(s.pip):
		s.pip = _maak_pip(knop.icoon()) if PIPS else _maak_glinster(s.id)
		Ui.laag_voor("naam").add_child(s.pip)
	s.pip.visible = true
	var kamer := Ui.kamer_deel()
	if not PIPS:
		# the glitter lies over the thing itself, as far as the room part shows it
		var vak := s.vlak_nu.intersection(Rect2(Vector2.ZERO, kamer.size))
		s.pip.visible = vak.size.x > 4.0 and vak.size.y > 4.0
		s.pip.position = vak.position.floor()
		s.pip.size = vak.size.floor()
		return
	s.pip.position = Vector2(clampf(s.vlak_nu.get_center().x - PIP * 0.5, 2.0, kamer.size.x - PIP - 2.0),
		clampf(s.vlak_nu.position.y - PIP * 0.6, 2.0, kamer.size.y - PIP - 2.0)).floor()

func _maak_glinster(id: String) -> Control:
	var g := UiGlinster.new()
	g.zaad = hash(id)
	return g

func _maak_pip(icoon: String) -> Label:
	var l := Label.new()
	l.name = "Pip"
	l.text = icoon
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 14)
	l.add_theme_stylebox_override("normal", UiThema.vlak(UiThema.KAART, 999, 2, UiThema.KNOP_RAND))
	l.clip_text = true
	l.size = Vector2(PIP, PIP)
	return l

## Not a tile this pass (another layout, a borrowed button): back to a label.
func _geen_tegel(s: Spot) -> void:
	if s.knoop is UiHotKnop and (s.knoop as UiHotKnop).is_tegel():
		(s.knoop as UiHotKnop).geen_tegel()
		if s.door == "registry" and s.drop == "" and s.vangvlak != null:
			if is_instance_valid(s.vangvlak):
				s.vangvlak.queue_free()
			s.vangvlak = null
			s.tik_vlak = false
	if s.pip != null and is_instance_valid(s.pip):
		s.pip.visible = false

func _tegel_beeld(s: Spot) -> Texture2D:
	# a tile may bring its own picture (the family tile shows its animal)
	if s.data.get("beeld") is Texture2D:
		return s.data["beeld"]
	if (s.door == "registry" or s.door == "hotel") and not s._voorwerp.is_empty():
		return _beeld_van(s._voorwerp)
	return null

## The thing a game hangs on, as a picture for its tile.
func _beeld_van(stuk: Dictionary) -> Texture2D:
	var model := str(stuk.get("model", stuk.get("n", "")))
	if model.is_empty() or not Art.heeft_model(model):
		return null
	var params = stuk.get("params", {})
	var plaat := Art.plaat(model, 2, params if typeof(params) == TYPE_DICTIONARY else {})
	return plaat.tex if plaat != null else null

## Stay put (owner, 2026-09-14: opening the board reshuffled half the buttons).
## A band-placed element keeps last frame's rectangle when its aim point has
## not moved, the rectangle is the same size, still inside the frame, at most
## two bands from the aim point, and touches nothing placed and no object box.
## Anchored placements (a fixed card, a glued strip, a tag, the foot) choose
## afresh every pass: their place IS the rule.
const BLIJF_MIK := 4.0      ## css-px the aim point may drift before re-placing
const BLIJF_BANDEN := 2     ## how far from the object a kept place may be

func _blijf_staan(s: Spot, mik: Vector2, maat: Vector2, kader: Rect2) -> Dictionary:
	var l: Dictionary = _laatste.get(s.id, {})
	if l.is_empty() or not l.has("mik"):
		return {}
	var op := str(l["op"])
	# A button that hangs ON its thing asks for its own place again every pass,
	# also when it had to fall back on a band once: the check-in card that
	# walked past the board pushed "Prikbord" onto the floor, and the rule
	# below kept it there after the card had gone (owner, 2026-09-23).
	if s.op == "aan":
		return {}
	# `balk` is in this list because its place is the bar, and the bar moves:
	# a card that kept last frame's rectangle would keep standing where the
	# paper used to be after the paper shrank or went away.
	if op in ["voet", "midden", "kleef", "rand", "aan", "balk", "paneel"] or bool(l["krap"]):
		return {}
	var r: Rect2 = l["rect"]
	if not r.size.is_equal_approx(maat) or (l["mik"] as Vector2).distance_to(mik) > BLIJF_MIK:
		return {}
	if r.position.x < 0.0 or r.position.y < 0.0 or r.end.x > kader.size.x or r.end.y > kader.size.y:
		return {}
	var afstand := minf(absf(r.position.y - mik.y), absf(r.end.y - mik.y))
	if afstand > BLIJF_BANDEN * RIJ + maat.y:
		return {}
	if _botst(r) or _vak_kosten(r) > 0.0:
		return {}
	_reserveer(r, kader)
	return {"rect": r, "op": op, "krap": false, "gestapeld": bool(l.get("gestapeld", false))}

## What a bubble talks about, as a point in the frame: the point of its thing
## nearest to the bubble, or its aim point when it hangs on no thing.
## `Vector2.INF` when that point lies under the bubble itself (no tail then).
static func _richtpunt(r: Rect2, vlak: Rect2, mik: Vector2) -> Vector2:
	var p := mik
	if vlak.size.x > 0.0 and vlak.size.y > 0.0:
		var c := r.get_center()
		p = Vector2(clampf(c.x, vlak.position.x, vlak.end.x),
			clampf(c.y, vlak.position.y, vlak.end.y))
	return Vector2.INF if r.has_point(p) else p

## Off the glass: a hotspot that is not placed this pass shows nothing at all.
func _verberg(s: Spot) -> void:
	if is_instance_valid(s.knoop):
		s.knoop.visible = false
	if s.vangvlak != null and is_instance_valid(s.vangvlak):
		s.vangvlak.visible = false
	if s.pip != null and is_instance_valid(s.pip):
		s.pip.visible = false
	_laatste.erase(s.id)

## The catch area is the union of the button and its object, so dragging onto
## the object itself works (world.md §5.4 step 8).  Nothing for a game to do:
## it only declares `drop`.
func _zet_vangvlak(s: Spot, rect: Rect2) -> void:
	if s.vangvlak == null or not is_instance_valid(s.vangvlak):
		return
	var vang := rect
	if s.vlak_nu.size.x > 0.0 and s.vlak_nu.size.y > 0.0:
		vang = rect.merge(s.vlak_nu)
	s.vangvlak.position = vang.position
	s.vangvlak.size = vang.size
	s.vangvlak.visible = s.zichtbaar

## How near an object has to stand to count as "the object this hotspot hangs on".
const VLAK_NABIJ := 2.0

## The screen rectangle a hotspot has to stay off.
##
## A caller may hand it in (`vlak`), name the object (`obj`), or hand in neither
## — and the hotel's own buttons hand in neither: they know where the bowl IS,
## not how big it draws.  In that case the object is looked up by position in
## the room (loose things, a game's loose decor, slots, fixed decor) and its
## baked plate gives the exact rectangle, so `Hits.dekking()` measures something
## real for every button and not only for the ones that were kind enough to say.
##
## The lookup is cached per room + decor version; the rectangle itself is
## recomputed every pass, because the camera moves.
func _vlak_van(s: Spot) -> Rect2:
	if s.vlak.size.x > 0.0 and s.vlak.size.y > 0.0:
		return s.vlak
	if not s.zichtbaar:
		return Rect2()
	var sleutel := "%s|%d" % [s.kamer, World.decor_versie()]
	if s._voorwerp_sleutel != sleutel:
		s._voorwerp_sleutel = sleutel
		s._voorwerp = _zoek_voorwerp(s)
	if s._voorwerp.is_empty():
		return Rect2()
	var stuk := s._voorwerp
	var model := str(stuk.get("model", stuk.get("n", "")))
	# A bowl is drawn round `Art.KOM_ANKER` (scenes/kamer.gd), not round the
	# corner of its model: measured without it its box lay some 88 × 70 units
	# below-right of the drawn bowl, so "🍽 Leeg" hung beside the bowl and a drop
	# on the drawn bowl missed (found by the voerkar branch, 2026-09-23).
	var anker := Art.KOM_ANKER if (model == "kom" or str(stuk.get("soort", "")) == "bak") \
		else Vector2.ZERO
	return World.vlak_van(model,
		float(stuk.get("x", 0.0)), float(stuk.get("z", 0.0)),
		float(stuk.get("hoog", stuk.get("y", 0.0))), stuk.get("params", {}),
		anker, int(stuk.get("rot", 0)))

## The thing a hotspot stands on: by name when it has one, otherwise the nearest
## thing in the room within VLAK_NABIJ voxels of its aim point.
func _zoek_voorwerp(s: Spot) -> Dictionary:
	if s.obj != "":
		var op_naam := World.mik(s.obj, s.kamer)
		if _bruikbaar(op_naam):
			return op_naam
	var kandidaten: Array = []
	kandidaten.append_array(World.dingen(s.kamer))
	kandidaten.append_array(World.decor_lijst(s.kamer))
	var r := Rooms.get_kamer(s.kamer)
	if r != null:
		kandidaten.append_array(r.slots.values())
		kandidaten.append_array(r.decor)
	var beste: Dictionary = {}
	var dichtst := VLAK_NABIJ
	for stuk in kandidaten:
		if not _bruikbaar(stuk):
			continue
		var d := absf(float(stuk.get("x", 0.0)) - s.x) + absf(float(stuk.get("z", 0.0)) - s.z)
		if d <= dichtst:
			dichtst = d
			beste = stuk
	return beste

func _bruikbaar(stuk: Variant) -> bool:
	if typeof(stuk) != TYPE_DICTIONARY:
		return false
	var d: Dictionary = stuk
	var naam := str(d.get("model", d.get("n", "")))
	return not naam.is_empty() and Art.heeft_model(naam)

## A tap target is at least 48 x 48; a number tag and a name plate keep their
## natural size — neither is clickable, so neither is a fingertip.
func _maat_van(s: Spot) -> Vector2:
	# Every sum card answers through `Ui.kaart_mat()`, never through its own
	# Control minimum.  A freshly built or just-released card has labels that
	# were never laid out at the width they are drawn at, so the Control
	# answers a one-word-per-line tower (1225 units for a card that draws 90)
	# and `Hits` would pin that into `custom_minimum_size` and place the card
	# far outside the frame.  `kaart_mat` measures the docked card with
	# `maat_balk()` and the floating card with the theme at its own width, so
	# neither a dock nor a float can place a tower (B4).
	if s.kind == "kaart" and s.knoop is UiSomkaart:
		var eerlijk := Ui.kaart_mat(s.knoop)
		if eerlijk.x > 0.0 and eerlijk.y > 0.0:
			return eerlijk
	# A Control that carries a Container inside a NON-Container says how big its
	# content is (`UiWolk` is a Button with a row in it); everything else answers
	# with its combined minimum, which for a Container is the same thing.
	var maat := Vector2.ZERO
	if s.knoop.has_method("inhoud_maat"):
		maat = s.knoop.call("inhoud_maat")
	var eigen := s.knoop.get_combined_minimum_size()
	maat.x = maxf(maat.x, eigen.x)
	maat.y = maxf(maat.y, eigen.y)
	if s.maat.x > 0.0:
		maat.x = maxf(maat.x, s.maat.x)
	if s.maat.y > 0.0:
		maat.y = maxf(maat.y, s.maat.y)
	if s.kind != "tag" and s.kind != "naam":
		maat.x = maxf(maat.x, 48.0)
		maat.y = maxf(maat.y, 48.0)
	return maat

func _laag_van(s: Spot) -> int:
	if s.vast or s.kind == "tag" or s.kind == "naam":
		return Laag.VAST
	if _voorrang != "" and s.door == _voorrang:
		return Laag.SPEL
	if s.klas.contains("hotwens"):
		return Laag.WENS
	return Laag.HOTEL

## The place of a button on a thing that stands still (`_staat_stil`): its
## place as if no guest were in the room — so it is the same in every frame a
## guest walks — and when that place is on a guest: the place it already had,
## as long as that is still right for everything that stands still.  Only a
## button that had no place yet (the room just came into view) steps aside for
## the guests themselves too, and it goes back to its own place once that is
## free of them.  Before (owner, 2026-09-24: "Wanneer boef binnenkomt wisselen
## de gang en prikbord icoontjes supervaak") every button stepped aside for
## every guest in every frame, and a guest walking past made them jump.
func _plek_stilstaand(s: Spot, mik: Vector2, maat: Vector2, kader: Rect2, rijen: int,
		kolommen: int) -> Dictionary:
	var bezet := _bezet.duplicate()
	var n := _geplaatst.size()
	_negeer_dieren = Negeer.ALLE
	var eigen := _blijf_staan(s, mik, maat, kader)
	if eigen.is_empty():
		eigen = _kies_plek(s, mik, maat, kader, rijen, kolommen)
	_negeer_dieren = Negeer.GEEN
	if bool(eigen.get("krap", false)):
		return eigen
	# At its own place last pass (or placed for the first time): it leaves it
	# only for a guest who stands still ON it.  Stepped aside: it goes back
	# once the place is `STIL_MARGE` clear of every guest who stands still.
	var l: Dictionary = _laatste.get(s.id, {})
	var thuis := l.is_empty() or not l.has("rect") \
		or (l["rect"] as Rect2).is_equal_approx(eigen["rect"])
	if not _raakt_dier(eigen["rect"], true, 0.0 if thuis else STIL_MARGE):
		return eigen
	# a guest stands on it: hand the place back and see what else there is
	_bezet = bezet.duplicate()
	_geplaatst.resize(n)
	var gehouden := _houd_vorige(s, mik, maat, kader)
	if not gehouden.is_empty():
		if not _raakt_dier(gehouden["rect"], true):
			return gehouden
		_bezet = bezet.duplicate()
		_geplaatst.resize(n)
	_negeer_dieren = Negeer.LOPERS
	var uit := _kies_plek(s, mik, maat, kader, rijen, kolommen)
	_negeer_dieren = Negeer.GEEN
	return uit

## Last pass's place of a button, when it is still right for everything that
## stands still: the same size, the same aim point, inside the frame, on
## nothing placed before it this pass and on no thing but its own.  It is
## reserved when it is handed back.
func _houd_vorige(s: Spot, mik: Vector2, maat: Vector2, kader: Rect2) -> Dictionary:
	var l: Dictionary = _laatste.get(s.id, {})
	if l.is_empty() or not l.has("mik") or bool(l.get("krap", false)) or str(l.get("op", "")) == "paneel":
		return {}
	var r: Rect2 = l["rect"]
	if not r.size.is_equal_approx(maat) or (l["mik"] as Vector2).distance_to(mik) > BLIJF_MIK:
		return {}
	if r.position.x < KRAP - 0.01 or r.position.y < KRAP - 0.01 \
			or r.end.x > kader.size.x - KRAP + 0.01 or r.end.y > kader.size.y - KRAP + 0.01:
		return {}
	_negeer_dieren = Negeer.ALLE
	var vrij := not _botst(r) and _vak_kosten(r, s.vlak_nu) <= 0.0
	_negeer_dieren = Negeer.GEEN
	if not vrij:
		return {}
	_reserveer(r, kader)
	return {"rect": r, "op": str(l["op"]), "krap": false,
		"gestapeld": bool(l.get("gestapeld", false)), "deurplek": str(l.get("deurplek", ""))}

## Does this rectangle, grown by `marge`, cover part of a guest in view — of any
## guest, or only of one who stands still (`alleen_staand`)?
func _raakt_dier(r: Rect2, alleen_staand := false, marge := 0.0) -> bool:
	var q := r.grow(marge)
	for d in (_staande_vak if alleen_staand else _dieren_vak):
		var snij := q.intersection(d)
		if snij.size.x > 0.001 and snij.size.y > 0.001:
			return true
	return false

## Does a check skip this box that walks with a guest (`_vakken_mee`) right now?
func _mee_telt_niet(v: Rect2) -> bool:
	match _negeer_dieren:
		Negeer.ALLE:
			return true
		Negeer.LOPERS:
			return not _in(v, _staande_vak)
	return false

## Does a check skip this thing's box (`_dingen_vak`) right now — is it a guest
## that `_negeer_dieren` leaves out?
func _telt_niet(v: Rect2) -> bool:
	match _negeer_dieren:
		Negeer.ALLE:
			return _is_dier_vak(v)
		Negeer.LOPERS:
			return _is_dier_vak(v) and not _in(v, _staande_vak)
	return false

static func _in(v: Rect2, lijst: Array[Rect2]) -> bool:
	for w in lijst:
		if w.is_equal_approx(v):
			return true
	return false

## Is this guest on his way somewhere: walking in through the front door,
## walking a leg, or travelling through the doors?
static func _loopt(d) -> bool:
	return str(d.staat) in ["loop", "komt"] or not (d.punten as Array).is_empty() \
		or not (d.route as Array).is_empty()

## The order the layers are placed in: a name plate right after the hotel's
## buttons, before the wish bubbles (see the sort in `plaats()`).
func _sorteer_laag(s: Spot) -> float:
	if s.kind == "naam":
		return float(Laag.HOTEL) + 0.5
	return float(s.laag)

## Does this spot hang on something that does not walk?  The hotel's own
## buttons — a door or the lift, the bell, the board, a game's entry, a bowl —
## hang on furniture and walls; they choose their place against what stands
## still, so a guest walking past them moves none of them.  A wish bubble
## hangs ON a guest and walks with him; a game's buttons keep the old rule.
func _staat_stil(s: Spot) -> bool:
	return s.laag == Laag.HOTEL and s.kind != "naam"

func _is_dier_vak(v: Rect2) -> bool:
	return _in(v, _dieren_vak)

func _diepte(s: Spot) -> float:
	return s.d if not is_nan(s.d) else s.x + s.z

## A door's sign (`hotel.gd` hangs one on every door, `klas: hotdeur`).
static func _is_deurbord(s: Spot) -> bool:
	return s.op == "aan" and s.klas.contains("hotdeur")

## The hotel's buttons that step aside while a hotel sum is on the glass
## (`plaats`): the game entries (`Games`, `hotgame`), the board on the wall
## (`hotbord`), the bell (`hotbel`) and the desk lamp (`hotlamp`).  The doors and
## the lift go by the rule for door signs; the bowls, the play basket, the
## wishes and the evening's families stay.
const SOM_WIJKT := ["hotgame", "hotbel", "hotbord", "hotlamp"]

static func _wijkt_voor_som(s: Spot) -> bool:
	if s.door != "hotel" and s.door != "registry":
		return false
	for klas in SOM_WIJKT:
		if s.klas.contains(klas):
			return true
	return false

## Where a door sign stands, in this order and nowhere else: centred on the
## door opening at its half height, and — only when something is in the way
## there — straight over it, just above its lintel.  That one fallback has a
## second row a sign higher, still straight over the same door, for the phone
## corridor, whose four doors stand closer together than two signs are wide.
## The heights are fixed; sideways a sign may only be pushed by the frame edge
## or slide past a neighbour, and never so far that it leaves the middle of its
## door (`DEUR_RAND`).  Public for the tests, which hold every sign in every
## room to exactly these heights.
const DEURPLEK := ["deur", "latei", "latei"]
const DEUR_KOSTEN := [0.0, 1000.0, 2000.0]  ## what each height costs the set
const DEUR_GEEN := 1000000.0                 ## no place of the rule at all: the band grid
## Signs of ONE room at different heights (owner, 2026-09-24: "Kamer 2 staat
## onder de deur maar kamer 1 boven de deur. Dit is geen consistente plaats"):
## when one sign has to go over its lintel, all of that room's signs go there
## too.  Dearer than every all-the-same set, cheaper than the band grid, so a
## mixed set is only taken when no single height fits every door.
const DEUR_GEMENGD := 100000.0
const DEUR_RAND := 8.0   ## a sign keeps the middle of its door at least this far inside it
## A sign ON its own door that lies over the edge of a neighbouring thing's box
## (2026-12-29, the Lift of the shopping street in a Chrome tab): the last place
## of the rule, taken only when none of the three heights fits — dearer than a
## mixed set, far cheaper than the band grid (`_deurbord_over`).
const DEUR_OVER := 500000.0
const DEUR_OVER_STAP := 2.0   ## the places it tries along its row, this far apart

static func deurbord_plekken(deur: Rect2, maat: Vector2) -> Array[Rect2]:
	var x := deur.get_center().x - maat.x * 0.5
	var latei := deur.position.y - GAT - maat.y
	return [
		Rect2(Vector2(x, deur.get_center().y - maat.y * 0.5), maat),
		Rect2(Vector2(x, latei), maat),
		Rect2(Vector2(x, latei - maat.y - GAT), maat),
	]

var _deur_keuze: Dictionary = {}   ## door sign id -> {rect, plek}, chosen per pass

## The door signs of the room in view, chosen TOGETHER and before anything
## else is placed (owner, 2026-09-24: the signs have to stand in one consistent
## place, and the trolley, its bubble and the game's buttons give way to them).
## Every sign takes the cheapest height of `deurbord_plekken` — on the opening,
## else over the lintel — such that the set is free of the maths bar, of every
## object box but its own door and of each other; of all sets the cheapest
## wins.  One at a time, the first sign could take the one place its neighbour
## needed: on a phone the corridor's four doors are closer together than two
## signs are wide, and a greedy pass sent one of them onto the band grid.
## A room has at most five doors, and the first all-on-the-door set that fits
## ends the search, so it stays small.
func _kies_deurborden(lijstje: Array[Spot], kader: Rect2) -> void:
	_deur_keuze.clear()
	var borden: Array[Spot] = []
	for s in lijstje:
		if s.zichtbaar and _is_deurbord(s) and s.vlak_nu.size.x > 0.0 and s.vlak_nu.size.y > 0.0:
			borden.append(s)
	if borden.is_empty():
		return
	# where the tiles' pips of this pass will stand (the formula of `_zet_tegel`)
	_pip_straks.clear()
	if PIPS and Ui.staand():
		var deel := Ui.kamer_deel()
		for s in lijstje:
			if s.zichtbaar and _is_tegel(s) and s.vlak_nu.size.x > 0.0 and s.vlak_nu.size.y > 0.0 \
					and (s.door == "registry" or s.tik_vlak):
				_pip_straks.append(Rect2(
					clampf(s.vlak_nu.get_center().x - PIP * 0.5, 2.0, deel.size.x - PIP - 2.0),
					clampf(s.vlak_nu.position.y - PIP * 0.6, 2.0, deel.size.y - PIP - 2.0), PIP, PIP))
	# left to right: a sign that has to slide steps away from the one before it
	borden.sort_custom(func(a: Spot, b: Spot) -> bool:
		return a.vlak_nu.get_center().x < b.vlak_nu.get_center().x)
	var maten: Array[Vector2] = []
	for s in borden:
		maten.append(_maat_van(s))
	_mijd_balie_nu = false
	# a sign is ON its door: a guest walking through the opening or past it
	# does not move it (owner, 2026-09-24)
	_negeer_dieren = Negeer.ALLE
	var beste := {"kosten": INF, "keuze": []}
	_zoek_deurborden(borden, maten, kader, 0, 0.0, [], beste)
	_negeer_dieren = Negeer.GEEN
	# the search borrowed `_geplaatst` as its stack; it is empty again here
	var keuze: Array = beste["keuze"]
	for i in mini(borden.size(), keuze.size()):
		var k: Dictionary = keuze[i]
		if not k.is_empty():
			_deur_keuze[borden[i].id] = k

func _zoek_deurborden(borden: Array[Spot], maten: Array[Vector2], kader: Rect2, i: int,
		kosten: float, pad: Array, beste: Dictionary) -> void:
	if kosten >= float(beste["kosten"]):
		return
	if i >= borden.size():
		var hoogtes := {}
		for k in pad:
			if not (k as Dictionary).is_empty():
				hoogtes[int(k["h"])] = true
		if hoogtes.size() > 1:
			kosten += DEUR_GEMENGD
			if kosten >= float(beste["kosten"]):
				return
		beste["kosten"] = kosten
		beste["keuze"] = pad.duplicate()
		return
	var deur := borden[i].vlak_nu
	var plekken := deurbord_plekken(deur, maten[i])
	var past := false
	for h in plekken.size():
		var r := _deurbord_op(plekken[h], deur, kader, h == 1)
		if r.size.x <= 0.0:
			continue
		past = true
		# a hair per unit of sliding, so the most centred set wins a tie
		var k := kosten + float(DEUR_KOSTEN[h]) + absf(r.get_center().x - deur.get_center().x) * 0.01
		_geplaatst.append(r)
		pad.append({"rect": r, "plek": DEURPLEK[h], "h": h})
		_zoek_deurborden(borden, maten, kader, i + 1, k, pad, beste)
		pad.pop_back()
		_geplaatst.pop_back()
	if not past:
		# no height of the rule fits this door: on the door all the same, over
		# the edge of what stands beside it (`_deurbord_over`) — last, so every
		# set that fits today keeps its places
		var over := _deurbord_over(plekken[0], deur, kader)
		if over.size.x > 0.0:
			var ko := kosten + DEUR_OVER + absf(over.get_center().x - deur.get_center().x) * 0.01
			_geplaatst.append(over)
			pad.append({"rect": over, "plek": DEURPLEK[0], "h": 0})
			_zoek_deurborden(borden, maten, kader, i + 1, ko, pad, beste)
			pad.pop_back()
			_geplaatst.pop_back()
	pad.append({})
	_zoek_deurborden(borden, maten, kader, i + 1, kosten + DEUR_GEEN, pad, beste)
	pad.pop_back()

## The last place of a door sign (2026-12-29): centred on its own opening at the
## opening's half height like the first, but allowed to lie over the EDGE of the
## box of a thing that stands beside the door — less than `VREEMD_DEEL` of it,
## the house rule for "this button is not that thing's" — where the three
## heights of the rule leave it nothing.  The shopping street in a Chrome tab:
## the lift stands between the luxury shop's front and the hat stall, 45 units
## of wall for a sign of 71, and its lintel is the top edge of the room part —
## the sign hung in the middle of the floor.  Never over another sign, the
## maths bar or a tile's pictogram (a pip), never off the middle of its door
## (`DEUR_RAND`), never pushed up or down; of the places along its row the one
## that covers the smallest share of any thing, then the most centred.
func _deurbord_over(p: Rect2, deur: Rect2, kader: Rect2) -> Rect2:
	var r := _klem(p, kader)
	if absf(r.position.y - p.position.y) > 0.5:
		return Rect2()
	var cx := deur.get_center().x
	var speel := maxf(0.0, r.size.x * 0.5 - DEUR_RAND)
	var beste := Rect2()
	var beste_deel := VREEMD_DEEL
	var beste_af := INF
	var stappen := int(floor(speel / DEUR_OVER_STAP))
	for n in range(-stappen, stappen + 1):
		var q := Rect2(Vector2(cx + float(n) * DEUR_OVER_STAP - r.size.x * 0.5, r.position.y), r.size)
		if q.position.x < KRAP or q.end.x > kader.size.x - KRAP:
			continue
		if _botst(q) or _op_pip(q):
			continue
		var deel := _grootste_deel(q, deur)
		if deel >= VREEMD_DEEL:
			continue
		var af := absf(float(n))
		if deel < beste_deel - 0.005 or (deel < beste_deel + 0.005 and af < beste_af):
			beste = q
			beste_deel = minf(beste_deel, deel)
			beste_af = af
	return beste

## The largest share of one thing's box (`_vakken`) that `r` covers; the door's
## own box does not count.
func _grootste_deel(r: Rect2, eigen: Rect2) -> float:
	var meeste := 0.0
	for v in _vakken:
		if eigen.size.x > 0.0 and v.is_equal_approx(eigen):
			continue
		var snij := r.intersection(v)
		if snij.size.x > 0.0 and snij.size.y > 0.0:
			meeste = maxf(meeste, snij.size.x * snij.size.y / maxf(1.0, v.size.x * v.size.y))
	return meeste

## Would `r` lie on a tile's small round pictogram?  The pips are laid after the
## signs (`_zet_tegel`), so this asks where each WILL stand: over its thing.
func _op_pip(r: Rect2) -> bool:
	for v in _pip_straks:
		if r.intersects(v):
			return true
	return false

var _pip_straks: Array[Rect2] = []   ## where this pass's pips will stand (`_kies_deurborden`)

## One height of a door sign made real: inside the frame (which may push it
## sideways, never up or down), free of everything already chosen and of every
## object box but its own door — sliding sideways past a neighbour if it has
## to, as long as the middle of its door stays `DEUR_RAND` inside it.  Empty
## when that height does not fit.
func _deurbord_op(p: Rect2, deur: Rect2, kader: Rect2, latei := false) -> Rect2:
	var r := _klem(p, kader)
	# Over the lintel of a door that reaches the top of the frame (the corridor's
	# Receptie door) the frame pushes the sign down onto the top of its own door:
	# still the same place for every sign of the room, as long as it stays on
	# the upper half of that door.
	var zakt := latei and r.position.y > p.position.y and r.end.y <= deur.get_center().y
	if absf(r.position.y - p.position.y) > 0.5 and not zakt:
		return Rect2()
	var cx := deur.get_center().x
	var speel := maxf(0.0, r.size.x * 0.5 - DEUR_RAND)
	return _schuif_vrij(r, kader, cx - speel, cx + speel,
		func(q: Rect2) -> bool: return not _botst(q) and _vak_kosten(q, deur) <= 0.0)

## The nearest place along its own row where `r` is free (`vrij`), with its
## middle between `hart_min` and `hart_max` and inside the frame: `r` itself
## when that is free, else `r` slid just past the edge of something that
## shares its row.  Empty when no such place exists.
func _schuif_vrij(r: Rect2, kader: Rect2, hart_min: float, hart_max: float,
		vrij: Callable) -> Rect2:
	var hart := r.get_center().x
	if hart >= hart_min - 0.01 and hart <= hart_max + 0.01 and bool(vrij.call(r)):
		return r
	var randen: Array[Rect2] = []
	randen.append_array(_geplaatst)
	randen.append_array(_balk_muur)
	randen.append_array(_vakken)
	for v in _vakken_mee:
		if not _mee_telt_niet(v):
			randen.append(v)
	var stappen: Array[float] = []
	for b in randen:
		if b.end.y <= r.position.y or b.position.y >= r.end.y:
			continue
		stappen.append(b.end.x - r.position.x + 0.01)
		stappen.append(b.position.x - r.end.x - 0.01)
	stappen.sort_custom(func(a: float, b: float) -> bool: return absf(a) < absf(b))
	for dx in stappen:
		var q := Rect2(Vector2(r.position.x + dx, r.position.y), r.size)
		if q.position.x < KRAP or q.end.x > kader.size.x - KRAP:
			continue
		var h := q.get_center().x
		if h < hart_min or h > hart_max:
			continue
		if bool(vrij.call(q)):
			return q
	return Rect2()

func _op_van(s: Spot) -> String:
	if s.op == "voet":
		return "voet"
	# The maths bar owns the card it has docked, and the answer strip that
	# hangs on it (PLAN.md §3.1).  This is asked BEFORE `kleef_aan` because
	# the strip of a docked card glues onto that card and has to follow it
	# onto the paper instead of hunting for a band under it.
	if Ui.balk_aan() and Ui.balk_kaart() != "":
		if s.kind == "kaart" and s.id == Ui.balk_kaart():
			return "balk"
		if s.kind == "keuzes" and s.kleef_aan == Ui.balk_kaart():
			return "balk"
	if s.op == "aan":
		return "aan" if s.vlak_nu.size.y > 0.0 else "boven"
	if s.kleef_aan != "":
		return "kleef"
	if s.op != "auto":
		return s.op
	if s.kind == "tag" or s.kind == "naam":
		return "rand"
	if s.vast or s.y <= 0.0:
		return "midden"
	return "boven"

## The heart of the structural rule.  Returns {rect, op, krap}.
##
## `midden` and `rand` are the only anchors that may stand over the world: a
## fixed card chooses first and everything gives way to it, a number tag covers
## at most a tenth of its own object.  Both RESERVE every cell they touch, so a
## later button can never land on them (the bug this pass was rewritten for).
##
## Everything else is placed on the band grid and must satisfy, in one pass:
##   a. inside the frame — true by construction, the grid lives inside it;
##   b. no reserved cell — so no two placed elements overlap;
##   c. no object box — 0 % coverage of every object in view, not just its own.
## Bands are tried closest-to-the-object first, then the other side, then the
## whole frame top-down (the HTML's "stacking" round).  Only if not one cell in
## the frame is free does it fall back to the aim point, and then `krap` is true
## and the tests fail — it is a diagnosis, not a silent overlap.
func _kies_plek(s: Spot, mik: Vector2, maat: Vector2, kader: Rect2, rijen: int, kolommen: int) -> Dictionary:
	var op := _op_van(s)
	var vlak := s.vlak_nu
	var top := vlak.position.y if vlak.size.y > 0.0 else mik.y - s.y * World.px_per_hoogte()
	var voet := vlak.end.y if vlak.size.y > 0.0 else mik.y
	if op == "balk":
		# The maths bar of PLAN.md §3.1: the card and its strip stand ON the
		# paper, which `Ui` measured and `plaats()` already walled off from
		# the rest of the frame.  No band and no object box applies here — the
		# bar is the one place that may sit where the world used to be,
		# because the world was moved out of it first.
		var balk_plek: Rect2 = Ui.balk_plek(s.kind, maat)
		if balk_plek.size.x > 0.0:
			_reserveer(balk_plek, kader)
			return {"rect": balk_plek, "op": op, "krap": false, "gestapeld": false}
		# The bar let go between the wall going up and this element asking; the
		# card falls back on where it would have gone anyway.
		op = "midden" if (s.kind == "kaart" or s.kind == "wolk") else "onder"
	if op == "gast":
		# A bubble that belongs to ONE guest of a row (the families of the
		# evening at the desk, the bill's 👪): right beside its own guest and on
		# no other guest (`_bij_gast`).  Nothing free there: a card's rule.
		var bij := _bij_gast(s, maat, kader)
		if bij.size.x > 0.0:
			_reserveer(bij, kader)
			return {"rect": bij, "op": "gast", "krap": false, "gestapeld": false}
		return _plaats_midden(mik, maat, kader, vlak, true)
	if op == "voet":
		# The keypad band: docked to the bottom of the world frame, inside the
		# KADER_ONDER strip the camera already keeps free (architecture.md §4.4).
		# It is placed FIRST inside its layer, so a card that would land on it
		# lifts itself instead of the pad moving under the room.
		var r := _klem(Rect2(Vector2(kader.size.x * 0.5 - maat.x * 0.5,
			kader.size.y - RAND - maat.y), maat), kader)
		_reserveer(r, kader)
		return {"rect": r, "op": op, "krap": false, "gestapeld": false}
	if op == "midden":
		if s.kind == "kaart" and s.paar and _strook_van.has(s.id):
			var paar := _plaats_kaart_paar(s, _strook_van[s.id], mik, maat, kader)
			if not paar.is_empty():
				return paar
		return _plaats_midden(mik, maat, kader, s.vlak_nu, s.kind == "kaart" or s.kind == "wolk")
	if op == "aan" and _is_deurbord(s):
		# A door carries its sign ON itself, in the middle of the opening
		# (owner, 2026-09-23: "wekker zetten is bijvoorbeeld helemaal niet
		# relevant aan waar de tekst geplaatst is ... Dit gebeurt vaak over het
		# hele spel").  In front of the door is exactly where the furniture
		# stands — the bench in the receptie, the chest in the corridor, the
		# ball pit, the ironing board — and a sign on that read as ITS name.
		# The opening itself is kept clear of furniture (test_rooms: no fixed
		# piece hides more than 3 % of a door), so nothing but the door is ever
		# under the sign.  The floor seen through the door stays visible.
		#
		# And ONLY there, or — when a thing with a button of its own stands in
		# the opening (the trolley pushed up to the door) or a neighbouring
		# door's sign already hangs there — straight over it, just above its
		# lintel.  One place and one fallback, the same for every door in every
		# room (owner, 2026-09-24: "Kamer 2 staat onder de deur maar kamer 1
		# boven de deur. Dit is geen consistente plaats").  The foot of the door
		# and the floor under it are gone as places: they read as the thing
		# standing in front of the door.  The signs of a room are chosen as one
		# set before anything else is placed (`_kies_deurborden`), so every
		# other element gives way to them.
		var keuze: Dictionary = _deur_keuze.get(s.id, {})
		if not keuze.is_empty():
			var r: Rect2 = keuze["rect"]
			if r.size.is_equal_approx(maat) and not _botst(r):
				_reserveer(r, kader)
				return {"rect": r, "op": "aan", "krap": false,
					"gestapeld": str(keuze["plek"]) != "deur", "deurplek": keuze["plek"]}
		# No place of the rule (no room and no screen of the suite gets here):
		# the band grid below keeps the invariants, and the empty `deurplek` in
		# `debug()` says so.
		op = "onder"
	if op == "aan":
		# AT its own thing (owner, 2026-09-14): the thing stays visible, the
		# button sits right under it or right above it, whichever fits; a BIG
		# thing (the notice board, GROOT button areas or more) may carry the
		# button on itself, centred on the aim point.  Anything else placed and
		# every other object box stay clear — otherwise the bands decide.  A
		# door sign has its own two places (above).
		#
		# The notice board carries its button by name, not by arithmetic: it
		# is the thing that rule was written for, and it passed GROOT by a
		# hair (13520 against 12960) until the world's letters grew and the
		# 📋 button with them — then it moved above the board and pushed the
		# first task card 191 units along the wall (owner, 2026-09-23).
		var groot := s.klas.contains("hotbord") \
			or vlak.size.x * vlak.size.y >= GROOT * maat.x * maat.y
		# Centred on the thing as it is DRAWN, not on its aim point: a bowl's
		# plate stands well to the right of its slot point, and "Leeg" hung
		# beside the bowl instead of under it (owner, 2026-09-23).
		var x0 := (vlak.get_center().x if vlak.size.x > 0.0 else mik.x) - maat.x * 0.5
		var kandidaten: Array[Rect2] = []
		var op_eigen: Array[bool] = []     ## this candidate may stand on its own thing
		if groot:
			# The board carries its 📋 in its middle, not on its aim point at the
			# top edge: there the button straddled the band right over the board,
			# the one band its first task card (55 high, two bands) can stand in.
			var hart := vlak.get_center().y if s.klas.contains("hotbord") else mik.y
			kandidaten.append(Rect2(Vector2(x0, hart - maat.y * 0.5), maat))
			op_eigen.append(true)
		kandidaten.append(Rect2(Vector2(x0, voet + GAT), maat))
		op_eigen.append(false)
		kandidaten.append(Rect2(Vector2(x0, top - GAT - maat.y), maat))
		op_eigen.append(false)
		if vlak.size.y > 0.0:
			# beside it, level with its middle: for a thing with something else
			# right under it and right over it (the key board behind its plant)
			var hart_y := vlak.get_center().y - maat.y * 0.5
			kandidaten.append(Rect2(Vector2(vlak.end.x + GAT, hart_y), maat))
			op_eigen.append(false)
			kandidaten.append(Rect2(Vector2(vlak.position.x - GAT - maat.x, hart_y), maat))
			op_eigen.append(false)
		# The first place that hides nothing of another thing wins; failing
		# that, the one that hides the least (`_vreemd_kosten`).  Before this a
		# button took the first place free of other BUTTONS and landed on the
		# plant in front of the key board, and "Sleutels" read as the plant.
		var beste := Rect2()
		var beste_kosten := INF
		for i in kandidaten.size():
			var r := _klem(kandidaten[i], kader)
			var eigen_mag := op_eigen[i]
			if _botst(r):
				continue
			if _vak_kosten(r, vlak if eigen_mag else Rect2()) > 0.0:
				continue
			if not eigen_mag and _dekking(r, vlak) > 0.0:
				continue
			var kosten := _vreemd_kosten(r, vlak)
			if kosten < beste_kosten:
				beste = r
				beste_kosten = kosten
			if kosten <= 0.0:
				break
		if beste_kosten < INF:
			_reserveer(beste, kader)
			return {"rect": beste, "op": "aan", "krap": false, "gestapeld": false}
		op = "onder"
	if s.kleef_aan != "":
		# its card was placed as a pair: this place is already kept for it
		var gehouden: Rect2 = _strook_plek.get(s.kleef_aan, Rect2())
		if gehouden.size.x > 0.0 and gehouden.size.is_equal_approx(maat):
			return {"rect": gehouden, "op": "kleef", "krap": false, "gestapeld": false}
		var aan: Dictionary = _laatste.get(s.kleef_aan, {})
		if not aan.is_empty():
			var kr: Rect2 = aan["rect"]
			var mx := kr.position.x + kr.size.x * 0.5 - maat.x * 0.5
			# Under the card, else above it, else docked at the foot of the frame
			# (the KADER_ONDER strip the camera keeps free under the room) — each
			# only when it touches nothing placed AND no object box.  A strip of
			# four numbers is as wide as a keypad row; simply hung under the card
			# it covered the price tags (kraam, 740×360) and the till (meubels).
			var kandidaten: Array[Rect2] = [
				_klem(Rect2(Vector2(mx, kr.end.y + KLEEF), maat), kader),
				_klem(Rect2(Vector2(mx, kr.position.y - KLEEF - maat.y), maat), kader),
				_klem(Rect2(Vector2(kader.size.x * 0.5 - maat.x * 0.5,
					kader.size.y - RAND - maat.y), maat), kader),
				# K1 (2026-09-21): op een laag kader (liggende telefoon) zijn
				# onder de kaart, boven de kaart én de kadervoet alle drie door
				# de kaart zelf bezet — de strook met vier knoppen heeft dan
				# niets meer over en wordt `krap`.  Probeer daarom ook de
				# ZIJKANTEN van de kaart, op de hoogte van de kaart zelf.  De
				# vloer ernaast is vrij: de kaart staat aan de rand en de
				# strook is van dezelfde orde breed.  Laatst in de lijst, dus
				# elke opstelling die vandaag al werkt blijft zoals hij is.
				_klem(Rect2(Vector2(kr.end.x + KLEEF,
					kr.get_center().y - maat.y * 0.5), maat), kader),
				_klem(Rect2(Vector2(kr.position.x - KLEEF - maat.x,
					kr.get_center().y - maat.y * 0.5), maat), kader),
				# B4: the honest (unpinned) width of a floating card is a few
				# units narrower than the width it used to carry, so the strip
				# centred beside it can graze a tile that sits right at the
				# card's edge.  Slide the strip along the card's own height
				# column — top-aligned, then bottom-aligned — so it can dodge
				# such a sliver.  Last in the list: every arrangement that
				# already fits keeps its spot.
				_klem(Rect2(Vector2(kr.end.x + KLEEF, kr.position.y), maat), kader),
				_klem(Rect2(Vector2(kr.end.x + KLEEF, kr.end.y - maat.y), maat), kader),
				_klem(Rect2(Vector2(kr.position.x - KLEEF - maat.x, kr.position.y), maat), kader),
				_klem(Rect2(Vector2(kr.position.x - KLEEF - maat.x, kr.end.y - maat.y), maat), kader),
			]
			for i in kandidaten.size():
				var r := kandidaten[i]
				if not _botst(r) and _vak_kosten(r) <= 0.0:
					_reserveer(r, kader)
					return {"rect": r, "op": "voet" if i == 2 else "kleef", "krap": false,
						"gestapeld": i == 2}
			# nothing clean next to the card: the band grid below decides, with
			# the same rules as any button (no reserved cell, no object box)
			op = "onder"
		else:
			# the thing it glues onto is not on screen: fall back to the aim point
			return _plaats_midden(mik, maat, kader, s.vlak_nu, s.kind == "kaart" or s.kind == "wolk")
	if op == "rand":
		# A number tag may cover a tenth of its own object; a name plate hangs
		# clear of the guest.  Neither may land on something already placed —
		# that is what put the "Boef" plate over the Prikbord button (I1
		# finding 3), so it steps up in whole bands until it is free.
		var in_vlak := minf(maat.y, vlak.size.y * TAG_IN) if s.kind != "naam" else -2.0
		var y := top - maat.y + in_vlak
		var r := _klem(Rect2(Vector2(mik.x - maat.x * 0.5, y), maat), kader)
		if s.kind == "naam" and vlak.size.x > 0.0:
			r = _plaat_plek(r, kader, vlak)
		else:
			r = _wijk_omhoog(r, kader)
		var krap_rand := _botst(r)
		_reserveer(r, kader)
		return {"rect": r, "op": op, "krap": krap_rand, "gestapeld": false}
	var volgorde := _bandvolgorde(op, top, voet, maat, rijen)
	var doel := vlak.get_center() if vlak.size.y > 0.0 else mik
	# pass 1a: the bands directly above and below the object, and in them the
	# cell block NEAREST to the object — a free cell at the other end of the
	# top band is not "above the bell", it is beside the door (I1 finding 2).
	var beste := Rect2()
	var beste_kosten := INF
	var beste_kant := ""
	var beste_dichtst := false
	for i in volgorde.size():
		var kant: String = volgorde[i]["kant"]
		if kant.is_empty():
			continue
		var rij: int = volgorde[i]["rij"]
		var kand := _zoek_cel(rij, mik.x, maat, kolommen, rijen, false,
			_band_y(rij, maat, kant, top, voet))
		if kand["rect"].size.x <= 0.0:
			continue
		# distance to the object, plus a hair per step down the preference list
		# so the asked side still wins a tie
		var afstand: float = (kand["rect"].get_center() - doel).length() + i * 0.01
		if afstand < beste_kosten:
			beste = kand["rect"]
			beste_kosten = afstand
			beste_kant = kant
			beste_dichtst = bool(volgorde[i]["dichtst"])
	if beste_kosten < INF:
		_reserveer(beste, kader)
		# `gestapeld` = the band DIRECTLY above or below the object had no free
		# block left for me, so I am one band further out; that is the "unless
		# the band is full" of architecture.md §4.3, said out loud instead of
		# silently drifting.
		return {"rect": beste, "op": beste_kant, "krap": false,
			"gestapeld": not beste_dichtst}
	# pass 1b: the stacking round — every remaining band from the top down
	for k in volgorde:
		if not str(k["kant"]).is_empty():
			continue
		var rij: int = k["rij"]
		var kand := _zoek_cel(rij, mik.x, maat, kolommen, rijen, false, _band_y(rij, maat, "", top, voet))
		if kand["rect"].size.x > 0.0:
			_reserveer(kand["rect"], kader)
			return {"rect": kand["rect"], "op": _werd(op, rij, top, maat), "krap": false,
				"gestapeld": true}
	# pass 1c (2026-09-24): the door signs choose first, at their own heights
	# and not on the grid, so a sign that straddles two bands takes both of
	# them in the cell count although it covers only a part of each — on a
	# 558 x 289 kitchen the voerkar's bubble found no block of free cells left.
	# Before giving up, every band once more with the REAL rectangles: the
	# element slides along the band to the nearest place that touches nothing
	# placed and no object box.  Last, so every arrangement that already found
	# a place keeps it.
	var schuif_beste := Rect2()
	var schuif_af := INF
	var schuif_rij := -1
	for k in volgorde:
		var rij: int = k["rij"]
		var y := _band_y(rij, maat, str(k["kant"]), top, voet)
		var r0 := _klem(Rect2(Vector2(mik.x - maat.x * 0.5, y), maat), kader)
		if absf(r0.position.y - y) > 0.5:
			continue
		var zij := _schuif_vrij(r0, kader, -INF, INF,
			func(q: Rect2) -> bool: return not _botst(q) and _vak_kosten(q) <= 0.0)
		if zij.size.x <= 0.0:
			continue
		var af := (zij.get_center() - doel).length()
		if af < schuif_af:
			schuif_beste = zij
			schuif_af = af
			schuif_rij = rij
	if schuif_af < INF:
		_reserveer(schuif_beste, kader)
		return {"rect": schuif_beste, "op": _werd(op, schuif_rij, top, maat), "krap": false,
			"gestapeld": true}
	# pass 2: a free cell with the least object overlap
	var beste_rij := -1
	beste = Rect2()
	beste_kosten = INF
	for k in volgorde:
		var rij: int = k["rij"]
		var kand := _zoek_cel(rij, mik.x, maat, kolommen, rijen, true,
			_band_y(rij, maat, str(k["kant"]), top, voet))
		if kand["rect"].size.x > 0.0 and kand["kosten"] < beste_kosten:
			beste = kand["rect"]
			beste_kosten = kand["kosten"]
			beste_rij = rij
	if beste_kosten < INF:
		_reserveer(beste, kader)
		return {"rect": beste, "op": _werd(op, beste_rij, top, maat), "krap": true,
			"gestapeld": true}
	# nothing free in the whole frame: the aim point, clamped, and flagged
	var laatste := _klem(Rect2(mik - maat * 0.5, maat), kader)
	_reserveer(laatste, kader)
	return {"rect": laatste, "op": op, "krap": true, "gestapeld": true}

## On the aim point, clamped into the frame, lifted clear of anything already
## placed and of its own object.
## A card and its answer strip are placed as ONE pair (owner, 2026-09-23: "de
## text van opdrachten staat soms ver van waar ik kan klikken voor
## antwoorden").  A card may float over the room, but its strip may not cover a
## thing — and under the check-in card stands the desk, so the strip fell back
## on the foot of the frame while the card stayed up at the guest, the width of
## the room away.  Now the card takes the first place, in the order the single
## card always chose (`_plaats_midden`), at which its strip fits right beside
## it — under, over, left or right, clear of every placed element and every
## object box.  Where the strip fitted before, nothing moves.  That place of the
## strip is kept for it (`_strook_plek`) and handed over when its turn comes.
## When no such pair fits anywhere, card and strip go down TOGETHER onto the
## foot of the frame, the strip at the bottom and the card straight over it.
## Empty: not even that fits — then the single rules apply.
func _plaats_kaart_paar(s: Spot, strook: Spot, mik: Vector2, maat: Vector2, kader: Rect2) -> Dictionary:
	var ms := _maat_van(strook)
	if ms.x <= 0.0 or ms.y <= 0.0:
		return {}
	var eigen := s.vlak_nu
	# The search tries up to a few hundred rectangles; every frame runs a
	# placement pass, so the pair is kept while its inputs stay the same and
	# both rectangles are still free.
	var sleutel := [mik.round(), maat, ms, kader.size, eigen, _geplaatst.size(),
		_vakken.size(), _kaart_vrij.size()]
	var vorig: Dictionary = _paar_cache.get(s.id, {})
	if not vorig.is_empty() and vorig["sleutel"] == sleutel:
		var kv: Rect2 = vorig["kaart"]
		var sv: Rect2 = vorig["strook"]
		# a guest walks: a box can slide under the kept strip without the
		# count of boxes changing, so the strip is checked against them again
		# (not on the foot, where the pair never asked the boxes)
		var voet := bool(vorig["voet"])
		if not _bezet_voor(kv, Rect2(), true) and not _botst(sv) \
				and (voet or _vak_kosten(sv) <= 0.0):
			return _houd_paar(s, kv, sv, kader, voet)
	# Near its own place first, then further away, and only when no place in
	# the room fits the pair, both on the foot of the frame: the question stays
	# with its guest (the check-in) as long as there is room for its answers.
	# A game that plans card and row itself says `paar: false` (the key board).
	var gevonden := _eerste_paar(_kaart_plekken(mik, maat, kader, eigen), ms, kader, eigen)
	if gevonden.is_empty():
		gevonden = _voet_paar(maat, ms, kader)
	if gevonden.is_empty():
		_paar_cache.erase(s.id)
		return {}
	gevonden["sleutel"] = sleutel
	_paar_cache[s.id] = gevonden
	return _houd_paar(s, gevonden["kaart"], gevonden["strook"], kader, bool(gevonden["voet"]))

func _eerste_paar(kandidaten: Array[Rect2], ms: Vector2, kader: Rect2, eigen: Rect2) -> Dictionary:
	for kr in kandidaten:
		if _bezet_voor(kr, eigen, true):
			continue
		var sr := _strook_bij(kr, ms, kader)
		if sr.size.x > 0.0:
			return _onder_elkaar(kr, sr, kader, eigen)
	return {}

## The answers UNDER the question: a child reads from the top, and a strip
## over its card was read before the question it answers (owner, 2026-12-06:
## "het is niet duidelijk wat je precies moet doen in een som").  When the
## pair found its room with the strip on top, the two swap inside that same
## room — the card up where the strip was, the strip right under it — as long
## as that is free and hides no more of the room than the pair did.  Beside
## each other, or when the swap does not fit, the pair stays as it was found.
func _onder_elkaar(kr: Rect2, sr: Rect2, kader: Rect2, eigen: Rect2) -> Dictionary:
	var uit := {"kaart": kr, "strook": sr, "voet": false}
	if sr.end.y > kr.position.y + 0.5:
		return uit
	var kr2 := _klem(Rect2(Vector2(kr.position.x, sr.position.y), kr.size), kader)
	var sr2 := _klem(Rect2(Vector2(sr.position.x, kr2.end.y + KLEEF), sr.size), kader)
	if _raakt(kr2, sr2) or _bezet_voor(kr2, eigen, true) or _botst(sr2) \
			or _vak_kosten(sr2) > 0.0:
		return uit
	if _wereld_dekking(kr2, eigen) + _wereld_dekking(sr2, eigen) \
			> _wereld_dekking(kr, eigen) + _wereld_dekking(sr, eigen) + 0.5:
		return uit
	return {"kaart": kr2, "strook": sr2, "voet": false}

## How much of the room's things (object boxes and furniture, not its guests)
## a rectangle covers, in square units.
func _wereld_dekking(r: Rect2, eigen: Rect2) -> float:
	var som := 0.0
	for v in _vakken + _dingen_vak:
		if eigen.size.x > 0.0 and v.is_equal_approx(eigen):
			continue
		if _is_dier_vak(v):
			continue
		var snij := r.intersection(v)
		if snij.size.x > 0.0 and snij.size.y > 0.0:
			som += snij.size.x * snij.size.y
	return som

## The strip on the bottom of the frame and the card straight over it.
func _voet_paar(maat: Vector2, ms: Vector2, kader: Rect2) -> Dictionary:
	var sv := _klem(Rect2(Vector2(kader.size.x * 0.5 - ms.x * 0.5,
		kader.size.y - RAND - ms.y), ms), kader)
	var kv := _klem(Rect2(Vector2(kader.size.x * 0.5 - maat.x * 0.5,
		sv.position.y - KLEEF - maat.y), maat), kader)
	if _raakt(kv, sv) or _botst(sv) or _botst(kv):
		return {}
	return {"kaart": kv, "strook": sv, "voet": true}

func _houd_paar(s: Spot, kr: Rect2, sr: Rect2, kader: Rect2, voet: bool) -> Dictionary:
	_reserveer(kr, kader)
	_reserveer(sr, kader)
	_strook_plek[s.id] = sr
	return {"rect": kr, "op": "midden", "krap": false, "gestapeld": voet}

## Where a card may stand, in the order `_plaats_midden` prefers: beside its
## own thing when its aim point lies on that thing (nearest first), on its aim
## point, then whole bands up and down (up first, as `_wijk_omhoog` steps) —
## and after all of those the same places shifted sideways by two and four
## columns, for a strip that needs the room beside a wall.
func _kaart_plekken(mik: Vector2, maat: Vector2, kader: Rect2, eigen: Rect2) -> Array[Rect2]:
	var r0 := _klem(Rect2(mik - maat * 0.5, maat), kader)
	var uit: Array[Rect2] = []
	var heeft_eigen := eigen.size.x > 0.0 and eigen.size.y > 0.0
	if heeft_eigen and _raakt(r0, eigen):
		var hart_y := clampf(mik.y, eigen.position.y + maat.y * 0.5, eigen.end.y - maat.y * 0.5) \
			if eigen.size.y >= maat.y else eigen.get_center().y
		var naast: Array[Rect2] = [
			_klem(Rect2(Vector2(mik.x - maat.x * 0.5, eigen.end.y + GAT), maat), kader),
			_klem(Rect2(Vector2(mik.x - maat.x * 0.5, eigen.position.y - GAT - maat.y), maat), kader),
			_klem(Rect2(Vector2(eigen.end.x + GAT, hart_y - maat.y * 0.5), maat), kader),
			_klem(Rect2(Vector2(eigen.position.x - GAT - maat.x, hart_y - maat.y * 0.5), maat), kader),
		]
		naast.sort_custom(func(a: Rect2, b: Rect2) -> bool:
			return (a.get_center() - mik).length() < (b.get_center() - mik).length())
		uit.append_array(naast)
	var kolom: Array[Rect2] = [r0]
	for stap in range(1, mini(PAAR_BANDEN, maxi(2, int(kader.size.y / RIJ))) + 1):
		for dy in [-stap * RIJ, stap * RIJ]:
			var r := Rect2(Vector2(r0.position.x, r0.position.y + dy), maat)
			if r.position.y >= KRAP and r.end.y <= kader.size.y - KRAP:
				kolom.append(r)
	uit.append_array(kolom)
	for dx in [-2 * KOL, 2 * KOL, -4 * KOL, 4 * KOL]:
		for r in kolom:
			var zij := Rect2(Vector2(r.position.x + dx, r.position.y), maat)
			if zij.position.x >= KRAP and zij.end.x <= kader.size.x - KRAP:
				uit.append(zij)
	return uit

## The strip's place right beside a card, the same four sides and in the same
## order as the glued strip always tried (the `kleef_aan` rule in `_kies_plek`),
## clear of the card, of everything placed and of every object box.  A clamp at
## the frame edge may slide it a little, never off its side of the card.
func _strook_bij(kr: Rect2, ms: Vector2, kader: Rect2) -> Rect2:
	var mx := kr.position.x + kr.size.x * 0.5 - ms.x * 0.5
	var hy := kr.get_center().y - ms.y * 0.5
	var zijden: Array[Rect2] = [
		Rect2(Vector2(mx, kr.end.y + KLEEF), ms),
		Rect2(Vector2(mx, kr.position.y - KLEEF - ms.y), ms),
		Rect2(Vector2(kr.end.x + KLEEF, hy), ms),
		Rect2(Vector2(kr.position.x - KLEEF - ms.x, hy), ms),
		Rect2(Vector2(kr.end.x + KLEEF, kr.position.y), ms),
		Rect2(Vector2(kr.end.x + KLEEF, kr.end.y - ms.y), ms),
		Rect2(Vector2(kr.position.x - KLEEF - ms.x, kr.position.y), ms),
		Rect2(Vector2(kr.position.x - KLEEF - ms.x, kr.end.y - ms.y), ms),
	]
	for z in zijden:
		var r := _klem(z, kader)
		if (r.position - z.position).length() > PAAR_SCHUIF:
			continue
		if _raakt(r, kr) or _botst(r) or _vak_kosten(r) > 0.0:
			continue
		return r
	return Rect2()

func _plaats_midden(mik: Vector2, maat: Vector2, kader: Rect2, eigen: Rect2, mijd_balie := true) -> Dictionary:
	# A fixed card or cloud gives way to the counter as well (V1 finding 4); a
	# game's own plates that HANG on the desk (the key board's hooks) do not, or
	# the row would be torn apart band by band (I2, sleutels).
	var r := _klem(Rect2(mik - maat * 0.5, maat), kader)
	# A card that would lie ON its own thing steps beside it — under it, over
	# it, right or left of it, the nearest free one — instead of climbing whole
	# bands away from it: under a big thing near the top of the frame the band
	# stepping ends a whole screen lower, where the card says nothing about its
	# thing (owner, 2026-09-23: "helemaal niet relevant aan waar de tekst
	# geplaatst is").  Only when it is its OWN thing that is in the way: a card
	# that merely meets another element keeps the old column, which the key
	# board works its hook row out from.
	if eigen.size.x > 0.0 and eigen.size.y > 0.0 and _raakt(r, eigen):
		var naast := _naast_eigen(mik, maat, kader, eigen, mijd_balie)
		if naast.size.x > 0.0:
			_reserveer(naast, kader)
			return {"rect": naast, "op": "midden", "krap": false, "gestapeld": false}
	r = _wijk_omhoog(r, kader, eigen, mijd_balie)
	var krap := _botst(r)
	_reserveer(r, kader)
	return {"rect": r, "op": "midden", "krap": krap, "gestapeld": false}

func _raakt(a: Rect2, b: Rect2) -> bool:
	var snij := a.intersection(b)
	return snij.size.x > 0.001 and snij.size.y > 0.001

## The free place right beside a card's own thing that is nearest to where the
## card wanted to be: under it, over it, to its right or to its left, each with
## GAT of air and inside the frame.  Empty when all four are taken.
func _naast_eigen(mik: Vector2, maat: Vector2, kader: Rect2, eigen: Rect2,
		mijd_balie: bool) -> Rect2:
	var hart_y := clampf(mik.y, eigen.position.y + maat.y * 0.5, eigen.end.y - maat.y * 0.5) \
		if eigen.size.y >= maat.y else eigen.get_center().y
	var plekken: Array[Rect2] = [
		Rect2(Vector2(mik.x - maat.x * 0.5, eigen.end.y + GAT), maat),
		Rect2(Vector2(mik.x - maat.x * 0.5, eigen.position.y - GAT - maat.y), maat),
		Rect2(Vector2(eigen.end.x + GAT, hart_y - maat.y * 0.5), maat),
		Rect2(Vector2(eigen.position.x - GAT - maat.x, hart_y - maat.y * 0.5), maat),
	]
	var beste := Rect2()
	var beste_af := INF
	for p in plekken:
		var r := _klem(p, kader)
		if _raakt(r, eigen) or _bezet_voor(r, eigen, mijd_balie):
			continue
		var af := (r.get_center() - mik).length()
		if af < beste_af:
			beste = r
			beste_af = af
	return beste

## `op: "gast"` (2026-12-17, the evening at the desk): the place of a bubble
## that names one guest of a row — under him, over him, right or left of him,
## with GAT of air, never on him, on nothing placed and on no OTHER guest.  The
## families stand in a queue, and on a phone a bubble is twice as wide as a
## guest: the old card rule (`_naast_eigen`) put one under or beside the NEXT
## guest in line (play test: "👪 Boef gaat naar huis" hung under Muis).  First
## a place that also keeps off every thing and the desk; then one that may lie
## over the desk the family stands at; then one that keeps off the other guests
## only (on a phone the place over the middle guest of three is the bell).
## Empty when none exists.
func _bij_gast(s: Spot, maat: Vector2, kader: Rect2) -> Rect2:
	var eigen := s.vlak_nu
	if eigen.size.x <= 0.0 or eigen.size.y <= 0.0:
		return Rect2()
	var mx := eigen.get_center().x - maat.x * 0.5
	var hy := eigen.get_center().y - maat.y * 0.5
	var recht: Array[Rect2] = [
		Rect2(Vector2(mx, eigen.end.y + GAT), maat),
		Rect2(Vector2(mx, eigen.position.y - GAT - maat.y), maat),
		Rect2(Vector2(eigen.end.x + GAT, hy), maat),
		Rect2(Vector2(eigen.position.x - GAT - maat.x, hy), maat),
	]
	# then under and over him slid sideways, a little at a time, as long as the
	# middle of the bubble stays over him: a neighbour's bubble that takes a
	# sliver of the place under him does not send this one away from him
	var schuif: Array[Rect2] = []
	var stap := 4.0
	while stap <= eigen.size.x * 0.5:
		for dx in [-stap, stap]:
			schuif.append(Rect2(Vector2(mx + dx, eigen.end.y + GAT), maat))
			schuif.append(Rect2(Vector2(mx + dx, eigen.position.y - GAT - maat.y), maat))
		stap += 4.0
	var balie := _mijd_balie_nu
	for plekken in [recht, schuif]:
		for streng in [2, 1, 0]:
			_mijd_balie_nu = streng == 2
			for p in plekken:
				var r := _klem(p, kader)
				if _raakt(r, eigen) or _botst(r) or _op_andere_gast(s, r, eigen) \
						or (streng > 0 and _vak_kosten(r, eigen) > 0.0):
					continue
				_mijd_balie_nu = balie
				return r
	_mijd_balie_nu = balie
	return Rect2()

## A guest whose own bubble already names him (`op: "gast"`: "👪 Muis" at the
## desk) has no name plate as well while it hangs there: on a phone the plate
## found no room left round him and was pushed off below the room, under the
## next guest's family (2026-12-17).  While he still walks to his place his
## plate is there; it goes when he stands in the box the bubble hangs on.
func _plaat_genoemd(lijstje: Array[Spot]) -> void:
	var namen: Array[Rect2] = []
	for s in lijstje:
		if s.op == "gast" and s.vlak_nu.size.x > 0.0 and s.vlak_nu.size.y > 0.0:
			namen.append(s.vlak_nu)
	if namen.is_empty():
		return
	for i in range(lijstje.size() - 1, -1, -1):
		var s: Spot = lijstje[i]
		if s.kind != "naam" or s.vlak_nu.size.x <= 0.0 or s.vlak_nu.size.y <= 0.0:
			continue
		for v in namen:
			if v.has_point(s.vlak_nu.get_center()):
				s.zichtbaar = false
				_verberg(s)
				lijstje.remove_at(i)
				break

## Does `r` lie on a guest in view other than the one whose box is `eigen` —
## a guest standing there, or the box another bubble of the row (`op: "gast"`)
## hangs on?  Guests that `_negeer_dieren` leaves out do not count
## (`_plek_stilstaand`); the boxes of the row always do.
func _op_andere_gast(s: Spot, r: Rect2, eigen: Rect2) -> bool:
	for v in _dieren_vak:
		if _telt_niet(v) or eigen.has_point(v.get_center()):
			continue
		if _raakt(r, v):
			return true
	for id in _volgorde:
		var o: Spot = _spots[id]
		if o == s or o.op != "gast" or not o.zichtbaar or o.kamer != s.kamer:
			continue
		var v := o.vlak_nu
		if v.size.x > 0.0 and v.size.y > 0.0 and not v.is_equal_approx(eigen) and _raakt(r, v):
			return true
	return false

## A fixed card lifts itself off whatever is already on screen (its own keypad,
## in practice), in whole bands, upwards first and then downwards.  The test is
## a real rectangle overlap, not a shared grid cell: the choice strip is glued
## 5 units under its card ON PURPOSE and must not be pushed away for it.
func _wijk_omhoog(r: Rect2, kader: Rect2, eigen := Rect2(), mijd_balie := false) -> Rect2:
	if not _bezet_voor(r, eigen, mijd_balie):
		return r
	for stap in range(1, maxi(2, int(kader.size.y / RIJ)) + 1):
		var op_r := Rect2(Vector2(r.position.x, r.position.y - stap * RIJ), r.size)
		if op_r.position.y >= KRAP and not _bezet_voor(op_r, eigen, mijd_balie):
			return op_r
		var neer := Rect2(Vector2(r.position.x, r.position.y + stap * RIJ), r.size)
		if neer.end.y <= kader.size.y - KRAP and not _bezet_voor(neer, eigen, mijd_balie):
			return neer
	# Nowhere free: keep the aim point, but never at the cost of the invariant
	# that two placed elements do not overlap — that one is checked separately
	# and reported as `krap`.
	for stap in range(1, maxi(2, int(kader.size.y / RIJ)) + 1):
		var op_r := Rect2(Vector2(r.position.x, r.position.y - stap * RIJ), r.size)
		if op_r.position.y >= KRAP and not _botst(op_r):
			return op_r
		var neer := Rect2(Vector2(r.position.x, r.position.y + stap * RIJ), r.size)
		if neer.end.y <= kader.size.y - KRAP and not _botst(neer):
			return neer
	return r

## A guest's name plate that finds its place taken — since 2026-09-24 by a door
## sign as well, which chooses first and hangs over the head of a guest who
## stands in front of that door — steps the way `_wijk_omhoog` does, whole bands
## up and down, but on every band it first slides sideways along it, as long as
## it stays over its own guest.  A plate a few units beside its place is still
## that guest's name; one a band higher, over the next guest, is not.
func _plaat_plek(r: Rect2, kader: Rect2, gast: Rect2) -> Rect2:
	var zij := _plaat_rij(r, kader, gast)
	if zij.size.x > 0.0:
		return zij
	# Since the plates give way to the hotel's buttons (2026-09-24) the row over
	# the head is taken more often: then the row under the feet, then a band
	# further out on either side — never a row that lies over the guest himself.
	var onder := Rect2(Vector2(r.position.x, gast.end.y + 2.0), r.size)
	for stap in range(0, maxi(2, int(kader.size.y / RIJ)) + 1):
		for q in [Rect2(Vector2(r.position.x, r.position.y - stap * RIJ), r.size),
				Rect2(Vector2(r.position.x, onder.position.y + stap * RIJ), r.size)]:
			if stap == 0 and is_equal_approx(q.position.y, r.position.y):
				continue
			if q.position.y < KRAP or q.end.y > kader.size.y - KRAP:
				continue
			zij = _plaat_rij(q, kader, gast)
			if zij.size.x > 0.0:
				return zij
	if Ui.staand():
		# a big board over him and the panel under him: beside him, on either side
		var y := gast.get_center().y - r.size.y * 0.5
		for x in [gast.end.x + 2.0, gast.position.x - r.size.x - 2.0]:
			var naast := Rect2(Vector2(x, y), r.size)
			if x >= KRAP and naast.end.x <= kader.size.x - KRAP and not _botst(naast):
				return naast
	return _wijk_omhoog(r, kader)

## A plate on one row: where it is when that is free, else slid along the row —
## on nothing placed and not on its own guest.
func _plaat_rij(q: Rect2, kader: Rect2, gast: Rect2) -> Rect2:
	var vrij := func(p: Rect2) -> bool:
		var snij := p.intersection(gast)
		return not _botst(p) and not (snij.size.x > 0.001 and snij.size.y > 0.001)
	if bool(vrij.call(q)):
		return q
	return _schuif_vrij(q, kader, gast.position.x, gast.end.x, vrij)

## A fixed card may stand over the world, but never over the object it belongs
## to: the sum hangs ABOVE the bowl, the guest stays whole (HOTEL.md §9).
func _bezet_voor(r: Rect2, eigen: Rect2, mijd_balie := false) -> bool:
	if _botst(r):
		return true
	for vrij in (_kaart_vrij if mijd_balie else [] as Array[Rect2]):
		var s2 := r.intersection(vrij)
		if s2.size.x > 0.001 and s2.size.y > 0.001:
			return true
	if eigen.size.x <= 0.0 or eigen.size.y <= 0.0:
		return false
	var snij := r.intersection(eigen)
	return snij.size.x > 0.001 and snij.size.y > 0.001

## Does this rectangle touch anything already handed out in this pass, or the
## paper of the maths bar?
func _botst(r: Rect2) -> bool:
	for g in _geplaatst:
		var snij := r.intersection(g)
		if snij.size.x > 0.001 and snij.size.y > 0.001:
			return true
	for g in _balk_muur:
		var snij := r.intersection(g)
		if snij.size.x > 0.001 and snij.size.y > 0.001:
			return true
	return false

func _cellen_van(r: Rect2, kader: Rect2) -> Array[String]:
	var rijen := maxi(1, int((kader.size.y - 2 * RAND) / RIJ))
	var kolommen := maxi(1, int((kader.size.x - 2 * RAND) / KOL))
	var k0 := int(floor((r.position.x - RAND) / KOL))
	var k1 := int(floor((r.end.x - 0.001 - RAND) / KOL))
	var r0 := int(floor((r.position.y - RAND) / RIJ))
	var r1 := int(floor((r.end.y - 0.001 - RAND) / RIJ))
	var uit: Array[String] = []
	for rr in range(maxi(0, r0), mini(rijen - 1, r1) + 1):
		for kk in range(maxi(0, k0), mini(kolommen - 1, k1) + 1):
			uit.append("%d|%d" % [rr, kk])
	return uit

## What the anchor became, for Hits.debug() — `boven` may silently become `onder`.
func _werd(op: String, rij: int, top: float, maat: Vector2) -> String:
	if op != "boven":
		return op
	return "boven" if RAND + (rij + _rij_hoog(maat)) * RIJ <= top - GAT else "onder"

## Bands in order of preference: the side asked for (closest to the object
## first), then the other side, then every remaining band from the top down.
## Every entry says which side it is (`kant`); the stacking round carries "".
##
## A band qualifies when the element FITS INSIDE it while keeping `GAT` air to
## the object — not when the whole band clears the object.  A 48 unit button in
## a 52 unit band has four units of play, and that play is what lets it sit
## against the bell instead of a whole dead band lower (I1 finding 2): the old
## rule left up to 51 units of quantisation gap.
func _bandvolgorde(op: String, top: float, voet: float, maat: Vector2, rijen: int) -> Array[Dictionary]:
	var hoog := _rij_hoog(maat)
	var boven: Array[Dictionary] = []
	for r in range(rijen - hoog, -1, -1):
		if RAND + r * RIJ + maat.y <= top - GAT:
			boven.append({"rij": r, "kant": "boven", "dichtst": boven.is_empty()})
	var onder: Array[Dictionary] = []
	for r in range(0, rijen - hoog + 1):
		if RAND + (r + hoog) * RIJ - maat.y >= voet + GAT:
			onder.append({"rij": r, "kant": "onder", "dichtst": onder.is_empty()})
	var uit: Array[Dictionary] = []
	if op == "onder":
		uit.append_array(onder)
		uit.append_array(boven)
	else:
		uit.append_array(boven)
		uit.append_array(onder)
	var gehad := {}
	for k in uit:
		gehad[k["rij"]] = true
	for r in range(0, rijen - hoog + 1):
		if not gehad.has(r):
			uit.append({"rij": r, "kant": "", "dichtst": false})
	return uit

## Where the top edge of an element lands inside its band block: against the
## object when the band is the one above or below it, centred otherwise.
func _band_y(rij: int, maat: Vector2, kant: String, top: float, voet: float) -> float:
	var hoog := _rij_hoog(maat)
	var blok_top := float(RAND + rij * RIJ)
	var blok_voet := float(RAND + (rij + hoog) * RIJ)
	if kant == "onder":
		return clampf(voet + GAT, blok_top, blok_voet - maat.y)
	if kant == "boven":
		return clampf(top - GAT - maat.y, blok_top, blok_voet - maat.y)
	return blok_top + (hoog * RIJ - maat.y) * 0.5

func _rij_hoog(maat: Vector2) -> int:
	return maxi(1, ceili(maat.y / float(RIJ)))

## Nearest free column block in this band, searched outward from the aim point.
## Returns {rect, kosten}; an empty rect means "nothing free here".
func _zoek_cel(rij: int, wens_x: float, maat: Vector2, kolommen: int, rijen: int,
		sta_vak_toe: bool, y: float) -> Dictionary:
	var breed := maxi(1, ceili(maat.x / float(KOL)))
	var hoog := _rij_hoog(maat)
	if rij < 0 or rij + hoog > rijen or breed > kolommen:
		return {"rect": Rect2(), "kosten": INF}
	var start := clampi(int((wens_x - RAND) / KOL), 0, maxi(0, kolommen - breed))
	var beste := Rect2()
	var beste_kosten := INF
	for stap in kolommen:
		for teken in ([1] if stap == 0 else [1, -1]):
			var k: int = start + stap * int(teken)
			if k < 0 or k + breed > kolommen:
				continue
			if not _cellen_vrij(rij, k, breed, hoog):
				continue
			var r := _cel(rij, k, maat, y)
			var kosten := _vak_kosten(r)
			if kosten <= 0.0:
				return {"rect": r, "kosten": 0.0}
			if sta_vak_toe and kosten < beste_kosten:
				beste = r
				beste_kosten = kosten
	return {"rect": beste, "kosten": beste_kosten}

func _cellen_vrij(rij: int, kol: int, breed: int, hoog: int) -> bool:
	for i in breed:
		for j in hoog:
			if _bezet.has("%d|%d" % [rij + j, kol + i]):
				return false
	return true

## The boxes of every THING in the room in view — fixed decor, slots, the
## movable things, loose decor and the guests — whether it has a button or not.
## `_vakken` only knows the things that carry a button; this is what a button
## hanging ON its thing looks at, so that it does not stand on the thing next
## to it instead.
var _dingen_vak: Array[Rect2] = []

func _verzamel_dingen(kamer: String) -> void:
	_dingen_vak.clear()
	var bronnen: Array = []
	var r := Rooms.get_kamer(kamer)
	if r != null:
		bronnen.append_array(r.decor)
		bronnen.append_array(r.slots.values())
	bronnen.append_array(World.dingen(kamer))
	bronnen.append_array(World.decor_lijst(kamer))
	for stuk in bronnen:
		if not _bruikbaar(stuk):
			continue
		var v := World.vlak_van(str(stuk.get("model", stuk.get("n", ""))),
			float(stuk.get("x", 0.0)), float(stuk.get("z", 0.0)),
			float(stuk.get("hoog", stuk.get("y", 0.0))), stuk.get("params", {}),
			Vector2.ZERO, int(stuk.get("rot", 0)))
		if v.size.x > 0.0 and v.size.y > 0.0:
			_dingen_vak.append(v)
	_dieren_vak.clear()
	_staande_vak.clear()
	var nu := World.tikken()
	var van_kaart := _kaart_dieren(kamer)
	for d in World.dieren(kamer):
		if _loopt(d):
			_liep_op[d.id] = nu
		var v := World.vlak_van_dier(d.id)
		if v.size.x > 0.0 and v.size.y > 0.0:
			_dingen_vak.append(v)
			_dieren_vak.append(v)
			if not _loopt(d) and nu - int(_liep_op.get(d.id, -STIL_TIKKEN)) >= STIL_TIKKEN:
				_staande_vak.append(v)
			elif van_kaart.has(d.id):
				# the guest a sum on screen is about counts as standing still even
				# while he walks or looks round: a hotel button gives way to him
				# (speeltest 2026-12-17: the 📖 Boek stood over the guest checking
				# in, who had wandered a few steps from the desk)
				_staande_vak.append(v)

## The guests the sum cards in view are about (`Ui.Kaart.dier`).
func _kaart_dieren(kamer: String) -> Dictionary:
	var uit := {}
	for id in _volgorde:
		var s: Spot = _spots.get(id)
		if s == null or not s.zichtbaar or s.kamer != kamer or s.kind != "kaart":
			continue
		var kaart = Ui.kaart_van(id)
		if kaart != null and not str(kaart.dier).is_empty():
			uit[str(kaart.dier)] = true
	return uit

## A button may lie over a small part of something big — the front of the desk
## under the bell, the ball pit's rim — without anybody reading it as that
## thing's name.  From this share of a thing on, it does.
const VREEMD_DEEL := 0.15

## How much of OTHER things this rectangle hides: the sum of the shares it
## covers of every thing that is not `eigen`, counting only a share of at least
## VREEMD_DEEL.  0 = it stands on nothing but its own thing and the floor.
##
## A door sign never asks: on its own door it is that door's sign, whatever
## stands next to the opening (the fence posts round the pool gate, the rose
## arch), and its one fallback over the lintel is the same for every door.
func _vreemd_kosten(r: Rect2, eigen: Rect2) -> float:
	var som := 0.0
	for v in _dingen_vak:
		if eigen.size.x > 0.0 and v.is_equal_approx(eigen):
			continue
		if _telt_niet(v):
			continue
		var snij := r.intersection(v)
		if snij.size.x <= 0.0 or snij.size.y <= 0.0:
			continue
		var deel := (snij.size.x * snij.size.y) / maxf(1.0, v.size.x * v.size.y)
		if deel >= VREEMD_DEEL:
			som += deel
	return som

## How much of the world this rectangle would cover.  0 = it covers nothing.
func _vak_kosten(r: Rect2, eigen := Rect2()) -> float:
	var som := 0.0
	for v in _vakken:
		if eigen.size.x > 0.0 and v.is_equal_approx(eigen):
			continue
		var snij := r.intersection(v)
		if snij.size.x > 0.0 and snij.size.y > 0.0:
			som += snij.size.x * snij.size.y
	for v in _vakken_mee:
		if (eigen.size.x > 0.0 and v.is_equal_approx(eigen)) or _mee_telt_niet(v):
			continue
		var snij := r.intersection(v)
		if snij.size.x > 0.0 and snij.size.y > 0.0:
			som += snij.size.x * snij.size.y
	if _mijd_balie_nu:
		for v in _kaart_vrij:
			var snij := r.intersection(v)
			if snij.size.x > 0.0 and snij.size.y > 0.0:
				som += snij.size.x * snij.size.y
	return som

## A placed rectangle blocks every cell it touches — cards and clamped
## placements included.  That is the invariant the review found missing.
func _reserveer(r: Rect2, kader: Rect2) -> void:
	_geplaatst.append(r)
	for cel in _cellen_van(r, kader):
		_bezet[cel] = true

## The rectangle of one cell block.  Inside the frame by construction: `y` comes
## from `_band_y`, which never leaves the block this call reserves.
func _cel(rij: int, kol: int, maat: Vector2, y: float) -> Rect2:
	var breed := maxi(1, ceili(maat.x / float(KOL)))
	var x := RAND + kol * KOL + (breed * KOL - maat.x) * 0.5
	return Rect2(Vector2(x, y), maat)

func _klem(r: Rect2, kader: Rect2) -> Rect2:
	r.position.x = clampf(r.position.x, KRAP, maxf(KRAP, kader.size.x - r.size.x - KRAP))
	r.position.y = clampf(r.position.y, KRAP, maxf(KRAP, kader.size.y - r.size.y - KRAP))
	return r

func _dekking(knop: Rect2, vlak: Rect2) -> float:
	if vlak.size.x <= 0.0 or vlak.size.y <= 0.0:
		return 0.0
	var snij := knop.intersection(vlak)
	if snij.size.x <= 0.0 or snij.size.y <= 0.0:
		return 0.0
	return 100.0 * (snij.size.x * snij.size.y) / (vlak.size.x * vlak.size.y)
