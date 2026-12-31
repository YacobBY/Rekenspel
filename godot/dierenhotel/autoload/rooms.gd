extends Node
## Rooms — the rooms, their floors, decor, slots, doors, the lift and furniture.
## Autoload #2.  Port of `demos/dierenhotel/rooms.js` (world.md §1).
##
## Everything a room knows is data: size, wall height, floor kind, walking
## speed, fixed decor, slots (beds and bowls), doors, and the derived grid of
## free cells and wander places that `bouw_af()` recomputes after every
## furniture change.  The camera reads `kader()`; the floor plate reads
## `vloer_kleur()`; the animals read `plekken` and `deur_punten`.
##
## The garden is generated: its fence and its 30 grass tufts come out of the
## same seeded mulberry32 the HTML uses (`Sommen.Prng`, world.md §1.3), so the
## lawn is laid out identically on every device and in every session.

signal kamers_veranderd()      ## a room's derived data changed (furniture)

const MARGE := 12              ## free-cell grid margin (world.md §1.5)
const MARGE_ERF := 18          ## ... 18 in the garden
const RASTER := 12             ## free-cell grid step
const PLEK_AF := 22            ## wander places keep 22 voxels from each other
const HEK_X := 10
const HEK_Z := 10
const TUFT_ZAAD := 90210
const MATRAS := 7              ## the top of a mattress, in voxels

## The six pieces of furniture a child can buy (world.md §1.8).
const MEUBEL := {
	"bed": {"soort": "bed", "model": "bed", "naam": "bed"},
	"bakje": {"soort": "bak", "model": "", "naam": "voerbakje"},
	"mandje": {"soort": "decor", "model": "mand", "naam": "mandje"},
	"speelmand": {"soort": "decor", "model": "mand", "naam": "speelmand"},
	"plant": {"soort": "decor", "model": "plant", "naam": "plant"},
	"badkuip": {"soort": "decor", "model": "tobbe", "naam": "badkuip"},
}

## Koopbare kamerdecoratie (eigenaar 2026-10-07: "En eventueel ook accessoires
## om in de kamers te zetten of de kamers te decoreren"; `art/decor_versiering.gd`,
## the meubelboek's tab 🩷 Decoratie).  Placed, saved and restored exactly like
## a piece of furniture — a decoration piece IS a furniture line
## `{id, type, kamer, x, z, rot}` in `State.s["meubels"]` — but kept in its own
## table: `MEUBEL` stays the six pieces of the frozen shop
## (`Sommen.Meubels.WINKEL`, `World.meubeltypen()`).  `meubel_soort()` reads
## both.  The models are world models (`ArtDecor._extra()`).  `plek` says where
## a piece goes: "vloer" on a free floor cell like the plant, "wand" on a free
## WALL place (`wandplekken`, the picture).
const DECORATIE := {
	"kussen": {"soort": "decor", "model": "versier_kussen", "naam": "kussen", "plek": "vloer"},
	"bloemen": {"soort": "decor", "model": "versier_bloemen", "naam": "bloemen", "plek": "vloer"},
	"slinger": {"soort": "decor", "model": "versier_slinger", "naam": "slinger", "plek": "vloer"},
	"bankje": {"soort": "decor", "model": "versier_bankje", "naam": "bankje", "plek": "vloer"},
	"lamp": {"soort": "decor", "model": "versier_lamp", "naam": "lamp", "plek": "vloer"},
	"schilderij": {"soort": "decor", "model": "versier_schilderij", "naam": "schilderij",
		"plek": "wand"},
	"kastje": {"soort": "decor", "model": "versier_kastje", "naam": "nachtkastje", "plek": "vloer"},
	"kist": {"soort": "decor", "model": "versier_kist", "naam": "speelkist", "plek": "vloer"},
	"aquarium": {"soort": "decor", "model": "versier_aquarium", "naam": "aquarium", "plek": "vloer"},
}

## What a type of furniture or decoration is (`MEUBEL`, then `DECORATIE`):
## `{soort, model, naam[, plek]}`, or `{}` for a type nobody can buy.
static func meubel_soort(type: String) -> Dictionary:
	if MEUBEL.has(type):
		return MEUBEL[type]
	return DECORATIE.get(type, {})

var _kamers: Dictionary = {}   ## id -> Kamer
var _volgorde: Array[String] = []
var _basis: Dictionary = {}    ## id -> the base layout, for "Nieuw spel"
var _nr := 0                   ## furniture id counter (mirrored in the save)

class Kamer extends RefCounted:
	var id: String
	var naam: String
	var icoon: String
	var w: int
	var d: int
	var wand: int
	var vloer: String
	var loop: float = 1.0
	var erf := false                ## the garden: no walls, wider margin
	var hek_x := HEK_X              ## the fence line along x (inside ⇔ x > hek_x)
	var hek_z := HEK_Z              ## the fence line along z (inside ⇔ z > hek_z)
	var matten = {}                 ## {x0, x1, z0, z1, kl: [Color, Color]} of een lijst daarvan (R2)
	var bad: Dictionary = {}        ## {x0, x1, z0, z1} — water is a floor rule
	## Outdoors: a building wall on one side, {wand, hoog, stoep} — the garden
	## has the hotel's back wall on x = 0, with the kitchen door in it.
	var gevel: Dictionary = {}
	## Outdoors: what lies beyond the fence and can be seen from here, drawn
	## as floor — the pool behind the garden's back fence.  [{soort, x0, x1, z0, z1}]
	var uitzicht: Array = []
	## The floor point a door INTO this room shows through its opening
	## (`scenes/vloer.gd`); the middle of the room when it is not set.
	var kijk := Vector2(-1.0, -1.0)
	var balie: Dictionary = {}      ## the desk footprint; nobody walks over it
	var vrij_z0 := 0                ## no wander place in front of this z
	## Glass walls (the kas, R3): a brick knee wall with panes and white glazing
	## bars over it instead of plaster (`scenes/vloer.gd`); a door INTO such a
	## room gets a white frame, like a door that leads outside.
	var glas := false
	## Under the night sky (the dakterras, U3 2026-10-07): `scenes/vloer.gd`
	## draws a dark-blue sky with stars and a moon over the whole view, the
	## deck as a bounded floor with the tower's lit windows under it, a railing
	## along the back edges and a lift house round the lift, with strings of
	## lights — instead of a lawn or two walls.  `wand` sizes the lift house.
	var nacht := false
	## Floor rectangles {x0, x1, z0, z1} kept free of wander places and of bought
	## furniture: where a game's own table or scale stands (its resting props,
	## world.md §5.1), so a guest does not stroll into it and the furniture book
	## cannot put a plant on it.  Empty in every room but the kas.
	var mijd: Array = []
	var dek: Dictionary = {}        ## {start: Vector2, over: Vector2}
	var zones: Dictionary = {}      ## reserved rectangles for the games
	var decor: Array = []           ## {n, x, z, y, ver, params, sleutel, meubel, ingang}
	var slots: Dictionary = {}      ## slotId -> {id, soort, model, x, z, sx, sz, draai}
	## The BED PLACES of a bedroom, in the order beds go there (owner,
	## 2026-09-24: "De eerste twee bedden zijn goed geplaatst, daarna gaat alles
	## door elkaar").  Every bed of this room stands on one of them, all turned
	## the same way (`bed_model`): the first two are `bed1` and `bed2`, a new bed
	## — from the check-in or the meubelboek — takes the first free one.  Empty:
	## not a bedroom, a bed keeps the old free-cell placement there.
	var bedden: Array = []          ## [Vector2, ...]
	var bed_model := "bed"          ## `bed` (along x) or `bedz` (along z)
	var deuren: Array = []          ## {naar, wand, at, breed, poort}
	## The floor this room is on (owner, 2026-09-24: "Ik wil de winkels op een
	## andere etage. Het is de bedoeling dat het hotel heel groot en hoog
	## aanvoelt net als Habbo Hotel. Op de begane grond zijn enkel de buiten
	## dingen als het zwembad en de tuin").  0 is the ground floor — the lobby
	## and everything outdoors — the floors above count up, the cellar is −1.
	var etage := 0
	## The lift, `{wand, at, breed[, punt]}` like a door in a wall: ONE opening
	## per floor.  History: a lift from 2026-09-24, stairs from 2026-09-25 ("Ik
	## wil graag de lift vervangen voor een trap"), a flight up and a flight down
	## from 2026-10-01, and the lift with its panel of floors again since
	## 2026-11-19 (owner: "Ik wil de trap weghalen en weer vervangen voor een
	## selectie menu").  Every room with a lift is ONE step from every other
	## room with a lift: `bouw_af` gives each of them an entry in `deur_punten`,
	## all on this one opening and marked `lift`, so `pad`, `World.reis` and
	## every "keep the door free" rule treat a ride like a walk through a door.
	## It is not in `deuren`: the wall drawing (`scenes/vloer.gd`), the map and
	## the door buttons each draw it once, as a lift, not once per floor.
	var lift: Dictionary = {}
	## The hotel's front door, {wand, at, breed} like a door (the receptie only,
	## owner 2026-09-23: guests "komen momenteel vanuit de gang binnen ipv
	## ingang").  It is NOT a door of the graph: no path (`pad`), no door button,
	## no chip and no cell on the map lead through it.  A guest who arrives at the
	## hotel steps in from outside here (`World.kom_binnen`).  Derived into
	## `ingang_punt` by `bouw_af`.
	var ingang: Dictionary = {}
	var ingang_punt: Dictionary = {}  ## {x, z, ix, iz, dx, dz, wand}, or {}
	var vast_kader: PackedInt32Array = PackedInt32Array()
	## THE CORE of the room (owner 2026-12-29: "Herbouw ze smaller en langer voor
	## verticaal tablet en telefoon formaat"): the band of floor round the room's
	## long diagonal, as `Vector2(u0, u1)` with u = x - z — what is left and right
	## on the screen.  Everything that matters stands in it: doors, the lift, the
	## slots and bed places, what a game hangs on, the staff, every wander place
	## and every cell a bought piece may stand on (`tests/test_kern.gd`).  The
	## camera fits THIS band (`Rooms.kader_zicht`, `World._bereken_schaal`), so on
	## an upright phone the room is drawn as wide as its core and as tall as the
	## whole room: narrow and long.  The two tips of the diamond beside it are
	## still room — bare floor and wall, a plant — and fall off a narrow screen.
	## Zero = no core: the whole room, as every room was before.
	var kern := Vector2.ZERO
	## THE ROOM'S OWN LOOK (2026-12-31, the ten rooms of `kamers/`): colours over
	## the hotel's own, all optional.
	##   vloer  [Color, ...] — two or four, instead of the colours of `vloer`
	##          (the pattern of the floor kind stays)
	##   wand   [z wall, its rail, x wall, its rail] — instead of the plaster
	##   top, plint   the cap and the skirting of the walls
	##   lucht  [high, low] — outdoors: a sky over the whole view INSTEAD of the
	##          endless lawn; the floor is then a plate with edges, like the roof
	##   rand   the colour of that plate's two front edges
	var kleuren: Dictionary = {}
	## Extra painting in the floor plate, once (`scenes/vloer.gd`): `func(p, r)`
	## with `p` a `VloerPenseel` (vlak / verloop / rond in room coordinates),
	## over the walls and under every model — a mural, a glass tank, a rock face.
	var schilder := Callable()
	## Living scenery BEHIND everything that stands in the room, drawn again on
	## every tick: `func(laag: AchterLaag, r, t)` with t in seconds (0 and
	## standing still without `World.levendig()`) — fish behind the glass, a
	## turning gear, a waterfall (`scenes/achterlaag.gd`).
	var achter := Callable()
	## Extra sources for the room's small life (`wereld/sfeer.gd`):
	## [{soort: stoom|rook|bubbel|blad|noot|vonk|vlok, x, z, y, elke, kl?}].
	var leven: Array = []
	var box: PackedInt32Array       ## [x0, x1, y0, y1] in voxel-px
	var deur_punten: Dictionary = {}  ## naar -> {x, z, ix, iz}
	var vrij: Array = []            ## free cells [{id, x, z, soort}]
	var plekken: Array = []         ## wander places [[x, z], ...]

func _ready() -> void:
	_bouw_kamers()

## Every model name the rooms ask `Art` for, so a test can prove that the world
## never places a piece of decor the baker does not know.
func gebruikte_modellen() -> Array[String]:
	var uit: Array[String] = []
	for kid in _volgorde:
		var r: Kamer = _kamers[kid]
		for stuk in r.decor:
			if not uit.has(stuk["n"]):
				uit.append(String(stuk["n"]))
		for sid in r.slots:
			var m: String = r.slots[sid].get("model", "")
			if m != "" and not uit.has(m):
				uit.append(m)
	return uit

# ------------------------------------------------------------------- lezen

func lijst() -> Array[String]:
	return _volgorde.duplicate()

func get_kamer(id: String) -> Kamer:
	return _kamers.get(id)

func bestaat(id: String) -> bool:
	return _kamers.has(id)

## world.md §1.6 — fractional placement, so a room resize moves everything.
func plek(kamer_id: String, fx: float, fz: float) -> Dictionary:
	var r := get_kamer(kamer_id)
	if r == null:
		return {}
	return {"kamer": kamer_id, "x": JsGetal.rond(r.w * fx), "z": JsGetal.rond(r.d * fz)}

func hoogte(kamer_id: String, f: float) -> int:
	var r := get_kamer(kamer_id)
	return 0 if r == null else JsGetal.rond(r.w * f)

## world.md §1.1 — the room box in voxel-px, used by the camera.  The garden
## has a literal frame: its lawn deliberately runs on beyond it.
func kader(r: Kamer) -> PackedInt32Array:
	if r == null:
		return PackedInt32Array([0, 1, 0, 1])
	if not r.vast_kader.is_empty():
		return r.vast_kader
	return PackedInt32Array([
		-r.d * Art.S - 10, r.w * Art.S + 10,
		-r.wand * Art.HG - 12, JsGetal.rond((r.w + r.d) * (Art.S / 2.0)) + 10])

## Has this room a core (`Kamer.kern`)?
func heeft_kern(r: Kamer) -> bool:
	return r != null and r.kern.y > r.kern.x

## The room's core as (u0, u1); the whole room where it has none.
func kern_van(r: Kamer) -> Vector2:
	if r == null:
		return Vector2.ZERO
	return r.kern if heeft_kern(r) else Vector2(-float(r.d), float(r.w))

## Does the floor point (x, z) lie in the room's core, `rand` voxels inside its
## two edges?  Always true in a room without one.
func in_kern(r: Kamer, x: float, z: float, rand := 0.0) -> bool:
	if not heeft_kern(r):
		return true
	var u := x - z
	return u >= r.kern.x + rand and u <= r.kern.y - rand

## How far a wander place and a free cell stay inside the core's edge: an animal
## is about 14 voxels wide and carries a name plate.
const KERN_RAND := 10.0
## ... and a point something may stand on (`vrij_vak`: a place to eat at a bowl,
## a piece from an old save) this far, like the 4 voxels from the room's edge.
const KERN_VAK := 4.0

## The box the CAMERA fits, in voxel-px like `kader`: the core's width and the
## whole room's height.  Equal to `kader` for a room without a core.
func kader_zicht(r: Kamer) -> PackedInt32Array:
	var box := kader(r)
	if not heeft_kern(r):
		return box
	if not r.vast_kader.is_empty():
		# outdoors (the garden, the pool): the literal frame stays the whole
		# picture — the lawn runs on past it — and the core cuts only its width
		return PackedInt32Array([maxi(box[0], JsGetal.rond(r.kern.x * Art.S) - 10),
			mini(box[1], JsGetal.rond(r.kern.y * Art.S) + 10), box[2], box[3]])
	var links := maxi(box[0], JsGetal.rond(r.kern.x * Art.S) - 10)
	var rechts := mini(box[1], JsGetal.rond(r.kern.y * Art.S) + 10)
	# the lowest floor point inside the band: the front tip, or where the band's
	# edge leaves the floor when the tip lies beside it
	var punt := float(r.w - r.d)
	var v := float(r.w + r.d)
	if punt > r.kern.y:
		v = 2.0 * float(r.d) + r.kern.y
	elif punt < r.kern.x:
		v = 2.0 * float(r.w) - r.kern.x
	var onder := mini(box[3], JsGetal.rond(v * (Art.S / 2.0)) + 10)
	return PackedInt32Array([links, rechts, box[2], onder])

## world.md §1.2 — the derived door point and the step INSIDE the room where an
## animal stands before it walks through.
func deur(kamer_id: String, naar: String) -> Dictionary:
	var r := get_kamer(kamer_id)
	if r == null:
		return {}
	return r.deur_punten.get(naar, {})

## The front door of a room (only the receptie has one): the point in the wall
## `(x, z)`, the step inside `(ix, iz)` where a guest who came in stands clear
## of the doorway, and `(dx, dz)` on the threshold, where he appears.
## `{}` for a room without one.  Not a door: `pad()` never goes through it.
func ingang(kamer_id: String) -> Dictionary:
	var r := get_kamer(kamer_id)
	if r == null:
		return {}
	return r.ingang_punt.duplicate()

## How tall a door's opening is, in voxels — ONE rule for the wall drawing
## (`scenes/vloer.gd`) and the door's screen box (`World.vlak_van_deur`).
## A door in a wall is cut to `min(wand − 6, 26)` (world.md §1.4); a door in
## the garden's facade the same, with the facade's height as the wall; a
## gate in a fence is as tall as the gate model that stands in it.
const POORT_HOOG := 18

func deur_hoog(r: Kamer, dr: Dictionary) -> int:
	if r == null:
		return 6
	if bool(dr.get("poort", false)):
		return POORT_HOOG
	# a door that says how tall it is (the receptie's front door, 32)
	if dr.has("hoog"):
		return int(dr["hoog"])
	var wand := r.wand
	if not r.gevel.is_empty() and str(r.gevel.get("wand", "")) == str(dr.get("wand", "")):
		wand = int(r.gevel.get("hoog", 0))
	return maxi(6, mini(wand - 6, 26))

## The rooms one step from this one: through its doors first, then — when it
## has a lift — every other floor the lift stops at, from the top down.
func buren(kamer_id: String) -> Array[String]:
	var uit: Array[String] = []
	var r := get_kamer(kamer_id)
	if r == null:
		return uit
	for dr in r.deuren:
		if not uit.has(str(dr["naar"])):
			uit.append(str(dr["naar"]))
	if not r.lift.is_empty():
		for ander in lift_kamers():
			if ander != kamer_id and not uit.has(ander):
				uit.append(ander)
	return uit

# ----------------------------------------------------------- de verdiepingen
##
## The hotel is a tower (owner, 2026-09-24, see `Kamer.etage`): the lobby and
## the outdoors on the ground floor, the shops, the playroom and the guest
## rooms each a floor higher, the laundry in the cellar.  One lift connects
## them; the camera rides it up or down (`World.naar`).

## The floor a room is on (0 for a room that does not exist).
func etage(kamer_id: String) -> int:
	var r := get_kamer(kamer_id)
	return 0 if r == null else r.etage

## Every floor that has a room, from the top down — the order of the tower.
func etages() -> Array[int]:
	var uit: Array[int] = []
	for id in _volgorde:
		var e: int = (_kamers[id] as Kamer).etage
		if not uit.has(e):
			uit.append(e)
	uit.sort()
	uit.reverse()
	return uit

## The rooms of one floor, in `lijst()` order.
func op_etage(e: int) -> Array[String]:
	var uit: Array[String] = []
	for id in _volgorde:
		if (_kamers[id] as Kamer).etage == e:
			uit.append(id)
	return uit

## Every room the lift stops in, from the top floor down.
func lift_kamers() -> Array[String]:
	var uit: Array[String] = []
	for e in etages():
		for id in op_etage(e):
			if not (_kamers[id] as Kamer).lift.is_empty():
				uit.append(id)
	return uit

## The room the lift stops in on floor `e`, "" when it does not stop there.
func lift_kamer(e: int) -> String:
	for id in op_etage(e):
		if not (_kamers[id] as Kamer).lift.is_empty():
			return id
	return ""

## Does the step from `van` to its neighbour `naar` go by lift?
func via_lift(van: String, naar: String) -> bool:
	var r := get_kamer(van)
	return r != null and bool((r.deur_punten.get(naar, {}) as Dictionary).get("lift", false))

## The lift's point in a room, like a door's (`{x, z, ix, iz, wand, lift}`);
## `{}` for a room the lift does not stop in.
func lift_punt(kamer_id: String) -> Dictionary:
	var r := get_kamer(kamer_id)
	if r == null or r.lift.is_empty():
		return {}
	var lp := _deurpunt(r.lift)
	lp["lift"] = true
	return lp

## How a floor is written on the tower's floor buttons: its number, the cellar "K".
static func etage_teken(e: int) -> String:
	# two cellars since 2026-12-31: K, and K2 under it
	return ("K" if e == -1 else "K%d" % -e) if e < 0 else str(e)

## world.md §1.2 — breadth-first over the door graph.  Returns the whole path
## INCLUDING the start room, `[van]` when they are the same, `[]` when a room
## does not exist.
func pad(van: String, naar: String) -> Array[String]:
	var leeg: Array[String] = []
	if not bestaat(van) or not bestaat(naar):
		return leeg
	if van == naar:
		var zelf: Array[String] = [van]
		return zelf
	var rij: Array[String] = [van]
	var vanwaar := {van: ""}
	while not rij.is_empty():
		var nu: String = rij.pop_front()
		for volgende in buren(nu):
			if vanwaar.has(volgende) or not bestaat(volgende):
				continue
			vanwaar[volgende] = nu
			if volgende == naar:
				var uit: Array[String] = [naar]
				var stap := nu
				while stap != "":
					uit.push_front(stap)
					stap = vanwaar[stap]
				return uit
			rij.append(volgende)
	return leeg

# ---------------------------------------------------------------- de vloer

## world.md §1.4 — the colour of one 1x1 floor cell.  The rule and its palette
## live in `ArtVloer.kleur()` (W4), which reads a room with `Object.get()`
## semantics, so the room class goes straight in.  One authority: the floor
## mesh, this file and the baker can never drift apart.
func vloer_kleur(r: Kamer, x: int, z: int) -> Color:
	if r == null:
		return ArtVloer.PLANK[0]
	return ArtVloer.kleur(r, x, z)

# ------------------------------------------------------------ afgeleide data

## world.md §1.5 `bouwAf` — box, door points, free cells, wander places and the
## standing place of every slot.  Runs again after every furniture change.
func bouw_af(r: Kamer) -> void:
	r.box = kader(r)
	r.deur_punten = {}
	for dr in r.deuren:
		r.deur_punten[dr["naar"]] = _deurpunt(dr)
	# the lift: one opening, an entry for every other floor it stops at
	if not r.lift.is_empty():
		var lp := lift_punt(r.id)
		for ander in lift_kamers():
			if ander != r.id and not r.deur_punten.has(ander):
				r.deur_punten[ander] = lp.duplicate()
	# the front door is derived like a door, but kept apart from `deur_punten`:
	# every door button, path and "komt eraan" bubble walks that table
	r.ingang_punt = {}
	if not r.ingang.is_empty():
		var im: float = float(r.ingang["at"]) + float(r.ingang["breed"]) / 2.0
		if str(r.ingang["wand"]) == "z":
			r.ingang_punt = {"x": im, "z": 0.0, "ix": im, "iz": 8.0, "dx": im, "dz": 3.0,
				"wand": "z"}
		elif str(r.ingang["wand"]) == "voor":
			# the FRONT edge z = d, the side the camera looks in through: he
			# appears on the threshold and his first step is onto the rug
			r.ingang_punt = {"x": im, "z": float(r.d), "ix": im, "iz": float(r.d) - 12.0,
				"dx": im, "dz": float(r.d) - 2.0, "wand": "voor"}
		else:
			r.ingang_punt = {"x": 0.0, "z": im, "ix": 8.0, "iz": im, "dx": 3.0, "dz": im,
				"wand": "x"}
	for id in r.slots.keys():
		_af_slot(r.slots[id])
	_bouw_vrij(r)
	_bouw_plekken(r)

## A door's point in the wall and the step inside it, `{x, z, ix, iz, wand, poort}`:
## the middle of the opening, or `punt` along the wall when the opening says
## where (the two flights of stairs in the arcade had one, 2026-10-01..11-19).
func _deurpunt(dr: Dictionary) -> Dictionary:
	var mid: float = float(dr.get("punt", float(dr["at"]) + float(dr["breed"]) / 2.0))
	if str(dr["wand"]) == "z":
		return {"x": mid, "z": 0.0, "ix": mid, "iz": 8.0, "wand": "z",
			"poort": dr.get("poort", false)}
	return {"x": 0.0, "z": mid, "ix": 8.0, "iz": mid, "wand": "x",
		"poort": dr.get("poort", false)}

## The standing place beside a slot (world.md §1.5 `afSlot`).
func _af_slot(slot: Dictionary) -> void:
	var x: float = slot["x"]
	var z: float = slot["z"]
	match slot["soort"]:
		"bed":
			var sta := bed_sta(str(slot.get("model", "")), x, z, bool(slot.get("draai", false)))
			slot["sx"] = sta.x
			slot["sz"] = sta.y
		"bak":
			slot["sx"] = x - 13
			slot["sz"] = z
		_:
			slot["sx"] = x
			slot["sz"] = z

func _bouw_vrij(r: Kamer) -> void:
	r.vrij = []
	var marge := MARGE_ERF if r.erf else MARGE
	var x := marge
	while x <= r.w - marge:
		var z := marge
		while z <= r.d - marge:
			if _cel_vrij(r, x, z):
				r.vrij.append({"id": "v%d_%d" % [x, z], "x": x, "z": z, "soort": "vrij"})
			z += RASTER
		x += RASTER

## A cell is dropped when it is too close to decor, a slot, a door — or when it
## would put an animal in the pool.
func _cel_vrij(r: Kamer, x: int, z: int) -> bool:
	# outside the core nobody strolls and nothing bought stands: a narrow screen
	# does not show it
	if not in_kern(r, x, z, KERN_RAND):
		return false
	if not r.bad.is_empty() and z < int(r.bad["z1"]) + 6:
		return false
	# the strip behind and beside the desk is not floor a guest may stand on:
	# what is left is convex, so no straight walk can cut a corner over the desk
	if r.vrij_z0 > 0 and z < r.vrij_z0:
		return false
	if not r.balie.is_empty() and x >= int(r.balie["x0"]) - 2 and x <= int(r.balie["x1"]) + 2 \
			and z >= int(r.balie["z0"]) - 2 and z <= int(r.balie["z1"]) + 2:
		return false
	if _in_mijd(r, x, z, 3.0):
		return false
	for stuk in r.decor:
		if _hangt(stuk):
			continue                 # a bought picture on the wall keeps no floor
		if absf(stuk["x"] - x) + absf(stuk["z"] - z) < 18.0:
			return false
	for id in r.slots:
		var slot: Dictionary = r.slots[id]
		if absf(slot["x"] - x) + absf(slot["z"] - z) < 18.0:
			return false
	# a bed is 34 voxels long: its ends reach past the 18 above
	if _op_een_bed(r, x, z, CEL_BED_RAND):
		return false
	for naar in r.deur_punten:
		var dp: Dictionary = r.deur_punten[naar]
		if absf(dp["ix"] - x) + absf(dp["iz"] - z) < 14.0:
			return false
	# the front door's step inside is kept free like a door's
	if not r.ingang_punt.is_empty() \
			and absf(float(r.ingang_punt["ix"]) - x) + absf(float(r.ingang_punt["iz"]) - z) < 14.0:
		return false
	return true

## The wander places: walk the free cells in order and keep one only when it is
## at least 22 voxels (Manhattan) from every cell kept so far.
## The way round the water (owner, 2026-09-14: "ze lopen door het bad heen").
## A walk from one dry point to another that would cut through the pool goes
## via the corners of the pool's margin instead: the shortest chain of at most
## two corners whose legs all stay dry.  From INSIDE the water (leaving after a
## swim) the straight line is kept: that is the shortest way out.
## Returns the intermediate points only; empty when the line is dry already.
const WATER_RAND := 5.0

##
## The desk of the receptie is walked round the same way (2026-09-24): the door
## to the shops is in the back wall right of it, and the straight line from the
## floor to that door cut across the end of the counter.  Every other walk in
## the lobby stays in front of the desk (`vrij_z0`), so for those nothing
## changes: the line never touches it.
const BALIE_RAND := 2.0

func om_het_water(kamer_id: String, van: Vector2, naar: Vector2) -> Array:
	var r := get_kamer(kamer_id)
	if r == null or (r.bad.is_empty() and r.balie.is_empty()):
		return []
	var water := Rect2()
	if not r.bad.is_empty():
		water = Rect2(float(r.bad["x0"]), float(r.bad["z0"]),
			float(r.bad["x1"]) - float(r.bad["x0"]), float(r.bad["z1"]) - float(r.bad["z0"]))
	else:
		var b := r.balie
		water = Rect2(float(b["x0"]) - BALIE_RAND, float(b["z0"]) - BALIE_RAND,
			float(b["x1"]) - float(b["x0"]) + 2.0 * BALIE_RAND,
			float(b["z1"]) - float(b["z0"]) + 2.0 * BALIE_RAND)
	if water.has_point(van) or water.has_point(naar) or not _snijdt(water, van, naar):
		return []
	var m := WATER_RAND
	var hoeken: Array[Vector2] = [
		Vector2(water.position.x - m, water.position.y - m),
		Vector2(water.end.x + m, water.position.y - m),
		Vector2(water.end.x + m, water.end.y + m),
		Vector2(water.position.x - m, water.end.y + m),
	]
	var beste: Array = []
	var beste_lengte := INF
	for h in hoeken:
		if not _snijdt(water, van, h) and not _snijdt(water, h, naar):
			var l := van.distance_to(h) + h.distance_to(naar)
			if l < beste_lengte:
				beste_lengte = l
				beste = [h]
	if not beste.is_empty():
		return beste
	for i in hoeken.size():
		for j in hoeken.size():
			if i == j:
				continue
			var a := hoeken[i]
			var b := hoeken[j]
			if _snijdt(water, van, a) or _snijdt(water, a, b) or _snijdt(water, b, naar):
				continue
			var l := van.distance_to(a) + a.distance_to(b) + b.distance_to(naar)
			if l < beste_lengte:
				beste_lengte = l
				beste = [a, b]
	return beste

## What stands on the floor of a room, for the walking grid (`World.looppad`,
## `wereld/looppad.gd`; owner, 2026-09-24: "Dieren lopen ook vaak door objecten
## heen").  Read from the room as it is NOW, so bought furniture is in it the
## moment it is bought:
##   * every piece of fixed or bought decor that stands on the floor — not what
##     hangs on a wall (`ver`), not the grass tufts (`pol`);
##   * every slot: a bed as its model, a bowl as the bowl (`kom`, on its own
##     anchor, also a bought `bakje` without a model), the tub;
##   * the water, as a floor rectangle — the pool is walked round, and a guest
##     who climbs out takes the shortest way out (`om_het_water` did the same);
##   * the desk and the strip behind it, back to the wall: the owner's walkable
##     lobby is the floor in front of the counter (Q-X1-13).
## `{model, params, x, z, y, rot, ax, az}` for a model, `{x0, x1, z0, z1}` for a
## rectangle.  `World` adds the two movable things and a game's loose decor.
func hindernissen(kamer_id: String) -> Array:
	var uit: Array = []
	var r := get_kamer(kamer_id)
	if r == null:
		return uit
	for stuk in r.decor:
		if bool(stuk.get("ver", false)) or bool(stuk.get("pol", false)):
			continue
		uit.append({"model": str(stuk["n"]), "params": stuk.get("params", {}),
			"x": float(stuk["x"]), "z": float(stuk["z"]), "y": float(stuk.get("y", 0.0)),
			"rot": int(stuk.get("rot", 0)), "ax": 0.0, "az": 0.0})
	for sid in r.slots:
		var slot: Dictionary = r.slots[sid]
		if str(slot.get("soort", "")) == "bak":
			uit.append({"model": "kom", "params": {}, "x": float(slot["x"]),
				"z": float(slot["z"]), "y": 0.0, "rot": 0,
				"ax": Art.KOM_ANKER.x, "az": Art.KOM_ANKER.y})
		elif not str(slot.get("model", "")).is_empty():
			uit.append({"model": str(slot["model"]), "params": {}, "x": float(slot["x"]),
				"z": float(slot["z"]), "y": 0.0, "rot": 0, "ax": 0.0, "az": 0.0})
	if not r.bad.is_empty():
		uit.append({"x0": float(r.bad["x0"]), "x1": float(r.bad["x1"]),
			"z0": float(r.bad["z0"]), "z1": float(r.bad["z1"])})
	if not r.balie.is_empty():
		uit.append({"x0": float(r.balie["x0"]), "x1": float(r.balie["x1"]),
			"z0": 0.0, "z1": float(r.balie["z1"])})
	return uit

## Does the open segment a–b pass through the rectangle?  Liang–Barsky.
static func _snijdt(r: Rect2, a: Vector2, b: Vector2) -> bool:
	var d := b - a
	var t0 := 0.0
	var t1 := 1.0
	var p := [-d.x, d.x, -d.y, d.y]
	var q := [a.x - r.position.x, r.end.x - a.x, a.y - r.position.y, r.end.y - a.y]
	for i in 4:
		if is_zero_approx(p[i]):
			if q[i] < 0.0:
				return false
		else:
			var t: float = q[i] / p[i]
			if p[i] < 0.0:
				t0 = maxf(t0, t)
			else:
				t1 = minf(t1, t)
	return t0 < t1 - 0.0001

func _bouw_plekken(r: Kamer) -> void:
	var uit: Array = []
	for cel in r.vrij:
		var ver := true
		for p in uit:
			if absf(p[0] - cel["x"]) + absf(p[1] - cel["z"]) < PLEK_AF:
				ver = false
				break
		if ver:
			uit.append([cel["x"], cel["z"]])
	if uit.is_empty():
		uit = [[r.w / 2.0, r.d / 2.0]]
	r.plekken = uit

# ------------------------------------------------------------------ meubels

## Is this cell free enough to put something down? (world.md §1.8 `bezet`)
func vrij_vak(kamer_id: String, x: float, z: float) -> bool:
	var r := get_kamer(kamer_id)
	if r == null:
		return false
	if x < 4 or z < 4 or x > r.w - 4 or z > r.d - 4:
		return false
	if not in_kern(r, x, z, KERN_VAK):
		return false
	return not _bezet(r, x, z)

func _bezet(r: Kamer, x: float, z: float) -> bool:
	if _in_mijd(r, x, z, 4.0):
		return true
	for id in r.slots:
		var slot: Dictionary = r.slots[id]
		if absf(slot["x"] - x) + absf(slot["z"] - z) < 15.0:
			return true
	# nothing goes down on a bed, nor against its ends
	if _op_een_bed(r, x, z, MEUBEL_BED_RAND):
		return true
	for stuk in r.decor:
		if _hangt(stuk):
			continue
		if absf(stuk["x"] - x) + absf(stuk["z"] - z) < 15.0:
			return true
	for naar in r.deur_punten:
		var dp: Dictionary = r.deur_punten[naar]
		if absf(dp["ix"] - x) + absf(dp["iz"] - z) < 12.0:
			return true
	if not r.ingang_punt.is_empty() \
			and absf(float(r.ingang_punt["ix"]) - x) + absf(float(r.ingang_punt["iz"]) - z) < 12.0:
		return true
	return false

## Does (x, z) lie within `rand` voxels of one of the room's `mijd` rectangles
## (the floor a game's table or scale stands on)?  No room but the kas has one.
func _in_mijd(r: Kamer, x: float, z: float, rand: float) -> bool:
	for m in r.mijd:
		if x >= float(m["x0"]) - rand and x <= float(m["x1"]) + rand \
				and z >= float(m["z0"]) - rand and z <= float(m["z1"]) + rand:
			return true
	return false

## Snap to the nearest free grid cell — with a `type`, one where that piece
## also keeps its whole footprint clear (`_voet_vrij`).
func _naar_raster(r: Kamer, x: float, z: float, type := "") -> Dictionary:
	var beste := {}
	var beste_af := INF
	for cel in r.vrij:
		if _bezet(r, cel["x"], cel["z"]):
			continue
		if not type.is_empty() and not _voet_vrij(r, type, cel["x"], cel["z"]):
			continue
		var af: float = absf(cel["x"] - x) + absf(cel["z"] - z)
		if af < beste_af:
			beste_af = af
			beste = {"x": float(cel["x"]), "z": float(cel["z"])}
	return beste

# ------------------------------------------------- de voet van een meubel
##
## Play test 2026-12-17: "a placed plant overlaps the food bowl".  `_bezet` only
## measures CENTRE to centre (15 voxels, Manhattan), while a plant is 14 × 13
## voxels and the bowl 12 × 12 on its own anchor: a plant 15 off the bowl's
## point still stood half in it, and so did a basket, a bench or a second bowl
## — on a bed place, a door's standing place or a game's table as well.  A
## bought FLOOR piece now also keeps its whole footprint (`meubel_vlak`) clear
## of everything that stands there for good: every slot (a bowl on its anchor,
## a bed, the tub) and its standing place, every free bed place, the fixed and
## bought decor on the floor, `mijd`, the desk, the water, the door and front
## door standing places and the walls.  Additive: `_bezet` and `vrij_vak` are
## unchanged for everything else that asks them (wander cells, eating places).

const VOET_LUCHT := 1.0        ## air between a bought piece and what stands there
const VOET_DEUR := 4.0         ## a door's standing place, counted this far round

## The floor a bought piece of `type` takes standing at (x, z): its model's
## footprint, a bowl (`bakje`, no model of its own) as the `kom` on its anchor.
func meubel_vlak(type: String, x: float, z: float, rot := 0) -> Rect2:
	var soort := meubel_soort(type)
	var model := str(soort.get("model", ""))
	if str(soort.get("soort", "")) == "bak" or model.is_empty():
		return _kom_vlak(x, z)
	var v := voet(model, rot)
	if v.size.x <= 0.0:
		v = Rect2(-6.0, -6.0, 12.0, 12.0)
	return Rect2(v.position + Vector2(x, z), v.size)

## The bowl at (x, z) as it is drawn: the `kom` on `Art.KOM_ANKER`.
func _kom_vlak(x: float, z: float) -> Rect2:
	var v := voet("kom")
	if v.size.x <= 0.0:
		return Rect2(x - 6.0, z - 6.0, 12.0, 12.0)
	return Rect2(v.position + Vector2(x, z) - Art.KOM_ANKER, v.size)

## Can a bought piece of `type` stand at (x, z)?  `vrij_vak` (the centre rules)
## and its whole footprint clear (`_voet_vrij`).  A picture asks its wall place.
func vrij_voor(kamer_id: String, type: String, x: float, z: float) -> bool:
	var r := get_kamer(kamer_id)
	if r == null or not vrij_vak(kamer_id, x, z):
		return false
	return plek_soort(type) == "wand" or _voet_vrij(r, type, x, z)

func _voet_vrij(r: Kamer, type: String, x: float, z: float) -> bool:
	var f := meubel_vlak(type, x, z).grow(VOET_LUCHT)
	if f.position.x < 0.0 or f.position.y < 0.0 or f.end.x > r.w or f.end.y > r.d:
		return false
	for sid in r.slots:
		var slot: Dictionary = r.slots[sid]
		if f.intersects(_slot_voet(slot)):
			return false
		var sta := Vector2(float(slot.get("sx", slot["x"])), float(slot.get("sz", slot["z"])))
		if f.has_point(sta):
			return false
	for p in vrije_bedplekken(r.id):
		if f.intersects(bed_vlak(r.bed_model, (p as Vector2).x, (p as Vector2).y)):
			return false
	for stuk in r.decor:
		if _hangt(stuk) or bool(stuk.get("ver", false)) or bool(stuk.get("pol", false)):
			continue
		var v := voet(str(stuk.get("n", "")), int(stuk.get("rot", 0)))
		if v.size.x <= 0.0:
			v = Rect2(-6.0, -6.0, 12.0, 12.0)
		if f.intersects(Rect2(v.position + Vector2(float(stuk["x"]), float(stuk["z"])), v.size)):
			return false
	for m in r.mijd:
		if f.intersects(Rect2(float(m["x0"]), float(m["z0"]),
				float(m["x1"]) - float(m["x0"]), float(m["z1"]) - float(m["z0"]))):
			return false
	for vlak in [r.balie, r.bad]:
		var b: Dictionary = vlak
		if not b.is_empty() and f.intersects(Rect2(float(b["x0"]), float(b["z0"]),
				float(b["x1"]) - float(b["x0"]), float(b["z1"]) - float(b["z0"]))):
			return false
	var punten: Array = r.deur_punten.values()
	if not r.ingang_punt.is_empty():
		punten.append(r.ingang_punt)
	for dp in punten:
		var d := Vector2(float(dp["ix"]), float(dp["iz"]))
		if f.intersects(Rect2(d - Vector2.ONE * VOET_DEUR, Vector2.ONE * VOET_DEUR * 2.0)):
			return false
	return true

## The floor a slot takes: a bowl on its anchor, a bed as a bed, a slot with a
## model (the tub) as that model, anything else 16 × 16 round its point.
func _slot_voet(slot: Dictionary) -> Rect2:
	var x := float(slot["x"])
	var z := float(slot["z"])
	var soort := str(slot.get("soort", ""))
	if soort == "bak":
		return _kom_vlak(x, z)
	if soort == "bed":
		return slot_vlak(slot)
	var model := str(slot.get("model", ""))
	if not model.is_empty():
		var v := voet(model, int(slot.get("rot", 0)))
		if v.size.x > 0.0:
			return Rect2(v.position + Vector2(x, z), v.size)
	return slot_vlak(slot)

# ------------------------------------------------------------- de bedplekken
##
## Owner, 2026-09-24: "De eerste twee bedden zijn goed geplaatst, daarna gaat
## alles door elkaar."  A new bed used to take the free cell FARTHEST from every
## other bed (the check-in) or any free cell of the 12-voxel grid (the
## meubelboek), turned along x in both rooms, and only its centre was held 15
## voxels (Manhattan) off the rest — while a bed is 34 × 17 voxels.  So beds 3,
## 4 and 5 landed crosswise, through each other, on the bowl and in the doorway.
## A bedroom now names its bed places (`Kamer.bedden`) and every bed stands on
## one of them, the room's way round, in the room's order.

## Free floor kept round a bed, in voxels: no free cell (wander place, ✨ spot)
## within `CEL_BED_RAND` of its footprint, no bought piece within
## `MEUBEL_BED_RAND` (a plant is 14 across: 7 from its centre to its rim).
const CEL_BED_RAND := 3.0
const MEUBEL_BED_RAND := 7.0

## The floor a model takes, seen from above, around its own point: the x and z
## extent of its voxels (a `bed` −17..16 × −8..8, a `bedz` the other way round);
## `rot` odd turns it a quarter.  Cached per model and turn; an unknown model is
## an empty rect.
var _voeten: Dictionary = {}

func voet(model: String, rot := 0) -> Rect2:
	var sleutel := "%s|%d" % [model, posmod(rot, 2)]
	if _voeten.has(sleutel):
		return _voeten[sleutel]
	var uit := Rect2()
	if not model.is_empty() and Art.heeft_model(model):
		var x0 := INF
		var x1 := -INF
		var z0 := INF
		var z1 := -INF
		for p in Art.model(model):
			x0 = minf(x0, float(p["x"]))
			x1 = maxf(x1, float(p["x"]))
			z0 = minf(z0, float(p["z"]))
			z1 = maxf(z1, float(p["z"]))
		if x1 >= x0:
			uit = Rect2(x0, z0, x1 - x0 + 1.0, z1 - z0 + 1.0)
			if posmod(rot, 2) == 1:
				uit = Rect2(z0, x0, z1 - z0 + 1.0, x1 - x0 + 1.0)
	_voeten[sleutel] = uit
	return uit

## The floor a bed of `model` standing at (x, z) takes, in room voxels.
func bed_vlak(model: String, x: float, z: float) -> Rect2:
	var v := voet(model)
	if v.size.x <= 0.0:
		v = Rect2(-8.0, -17.0, 17.0, 34.0) if model == "bedz" else Rect2(-17.0, -8.0, 34.0, 17.0)
	return Rect2(v.position + Vector2(x, z), v.size)

## Where the guest of a bed stands before he hops in (world.md §1.5 `afSlot`):
## in front of a bed along x, beside a turned one.
static func bed_sta(model: String, x: float, z: float, draai := false) -> Vector2:
	if draai or model == "bedz":
		return Vector2(x + 12.0, z + 2.0)
	return Vector2(x + 2.0, z + 12.0)

## The floor a slot takes: a bed by its own model, anything else as a block of 16.
func slot_vlak(slot: Dictionary) -> Rect2:
	var x := float(slot["x"])
	var z := float(slot["z"])
	if str(slot.get("soort", "")) == "bed":
		return bed_vlak(str(slot.get("model", "bed")), x, z)
	return Rect2(x - 8.0, z - 8.0, 16.0, 16.0)

## The bed places of a room, in order ([] when it is not a bedroom).
func bed_raster(kamer_id: String) -> Array:
	var r := get_kamer(kamer_id)
	return [] if r == null else r.bedden.duplicate()

## How the beds of this room are turned: `bed` or `bedz`.
func bed_model(kamer_id: String) -> String:
	var r := get_kamer(kamer_id)
	return "bed" if r == null else r.bed_model

## The bed places of a room where a new bed can go now, in the room's order: no
## bed on it yet, and nothing else on its floor (a bought plant or bowl, the
## step inside a door).
func vrije_bedplekken(kamer_id: String) -> Array:
	var r := get_kamer(kamer_id)
	var uit: Array = []
	if r == null:
		return uit
	for p in r.bedden:
		if _bedplek_vrij(r, p):
			uit.append(p)
	return uit

func _bedplek_vrij(r: Kamer, p: Vector2) -> bool:
	var bed := bed_vlak(r.bed_model, p.x, p.y)
	for sid in r.slots:
		if bed.intersects(slot_vlak(r.slots[sid])):
			return false
	for stuk in r.decor:
		if bool(stuk.get("ver", false)) or bool(stuk.get("hek", false)):
			continue
		var v := voet(str(stuk.get("n", "")), int(stuk.get("rot", 0)))
		if v.size.x <= 0.0:
			v = Rect2(-6.0, -6.0, 12.0, 12.0)
		if bed.intersects(Rect2(v.position + Vector2(float(stuk["x"]), float(stuk["z"])), v.size)):
			return false
	var deuren: Array = r.deur_punten.values()
	if not r.ingang_punt.is_empty():
		deuren.append(r.ingang_punt)
	for dp in deuren:
		if bed.intersects(Rect2(float(dp["ix"]) - 10.0, float(dp["iz"]) - 10.0, 20.0, 20.0)):
			return false
	return true

## Does (x, z) lie on a bed of this room, or within `rand` voxels of one?
func _op_een_bed(r: Kamer, x: float, z: float, rand: float) -> bool:
	for sid in r.slots:
		var slot: Dictionary = r.slots[sid]
		if str(slot.get("soort", "")) == "bed" \
				and slot_vlak(slot).grow(rand).has_point(Vector2(x, z)):
			return true
	return false

## world.md §1.8 — put a piece of furniture down.  Returns the record, or {}
## when there is no free spot: never a half-placed item.
##
## A bed in a bedroom goes on the free bed place nearest to (x, z) — the first
## free one when no point is given — turned the room's way; `rot` is then the
## room's (0 along x, 1 for `bedz`).  No free bed place: {}.  A saved bed that
## stood anywhere comes back on a bed place, so an old jumble tidies itself up.
func meubel_zet(kamer_id: String, type: String, x: float = NAN, z: float = NAN,
		rot: int = 0, id: String = "") -> Dictionary:
	var r := get_kamer(kamer_id)
	var soort: Dictionary = meubel_soort(type)
	if r == null or soort.is_empty():
		return {}
	_onthoud_basis()
	var aan_wand := plek_soort(type) == "wand"
	var op_raster: bool = soort["soort"] == "bed" and not r.bedden.is_empty()
	if aan_wand:
		# a picture hangs on the free wall place nearest to (x, z) — the first
		# one when no point is given — turned to its wall; none free: {}
		var wp := _naar_wandplek(r, x, z)
		if wp.is_empty():
			return {}
		x = float(wp["x"])
		z = float(wp["z"])
		rot = 1 if str(wp["wand"]) == "x" else 0
	elif op_raster:
		var vrij := vrije_bedplekken(kamer_id)
		if vrij.is_empty():
			return {}
		var p: Vector2 = vrij[0]
		if not is_nan(x) and not is_nan(z):
			var af := INF
			for q in vrij:
				var d: float = absf((q as Vector2).x - x) + absf((q as Vector2).y - z)
				if d < af:
					af = d
					p = q
		x = p.x
		z = p.y
		rot = 1 if r.bed_model == "bedz" else 0
	elif is_nan(x) or is_nan(z):
		x = r.w / 2.0
		z = r.d / 2.0
	var op_vloer := not op_raster and not aan_wand
	# a bought floor piece keeps its whole footprint clear (`_voet_vrij`, 2026-12-17)
	# — a NEW piece.  One that comes back from the save (`id` given:
	# `Hotel.herstel_inrichting`) stands where the child put it under the rule
	# of its day: the new rule would move it, or drop it from the save when its
	# room has no fully clear place left, and furniture bought with coins would
	# vanish after an update (blind check 2026-12-17).
	var voet_type := type if op_vloer and soort["soort"] != "bed" and id.is_empty() else ""
	# ... but never outside the room's core (2026-12-29): a piece from a save of
	# before the rooms were made narrow comes back on the nearest cell in it
	if op_vloer and (x < 4 or z < 4 or x > r.w - 4 or z > r.d - 4 or _bezet(r, x, z)
			or not in_kern(r, x, z, KERN_VAK)
			or (not voet_type.is_empty() and not _voet_vrij(r, voet_type, x, z))):
		var vak := _naar_raster(r, x, z, voet_type)
		if vak.is_empty():
			return {}
		x = vak["x"]
		z = vak["z"]
	if op_vloer and _bezet(r, x, z):
		return {}
	if not id.is_empty() and _id_bestaat(id):
		id = ""                       # a save that names one piece twice: a new id
	if id.is_empty():
		_nr += 1
		id = "m%d_%s" % [_nr, type]
		while _id_bestaat(id):
			_nr += 1
			id = "m%d_%s" % [_nr, type]
	else:
		_nr = maxi(_nr, _nr_uit_id(id))
	var uit: Dictionary
	if soort["soort"] == "decor":
		uit = {"id": id, "n": soort["model"], "x": x, "z": z, "meubel": id, "type": type,
			"kamer": kamer_id, "rot": rot}
		if aan_wand:
			# drawn in the layer behind everything, like every wall piece
			uit["y"] = float(WAND_Y)
			uit["ver"] = true
			uit["aan_wand"] = true
		r.decor.append(uit)
	else:
		var draai := (rot % 2) == 1
		uit = {"id": id, "soort": soort["soort"], "type": type, "kamer": kamer_id,
			"model": "bedz" if (soort["soort"] == "bed" and draai) else soort["model"],
			"x": x, "z": z, "sx": x, "sz": z, "draai": draai, "meubel": id, "rot": rot}
		r.slots[id] = uit
	bouw_af(r)
	kamers_veranderd.emit()
	return uit.duplicate()

# ------------------------------------------------------------- de muur (U7)
##
## Bought decoration that HANGS (owner, 2026-10-07: "accessoires om in de kamers
## te zetten of de kamers te decoreren"): the picture, `DECORATIE[type].plek` =
## "wand".  An indoor room shows two walls, the back wall z = 0 and the left wall
## x = 0; every `WAND_STAP` voxels along them is a wall place, except where a
## door, the lift, the front door, the desk, a fixed wall piece or
## something tall in front of the wall is.  A piece hangs `WAND_Y` above the
## floor with `ver` (the layer behind everything, `scenes/kamer.gd`) and
## `aan_wand`: it is no obstacle, keeps no floor cell and no floor spot bezet.
## Outdoors (no walls) and in the glass kas there are no wall places.

const WAND_Y := 28             ## the bottom of a hanging piece, voxels above the floor
const WAND_HOOG := 13          ## ... and how tall it is (`versier_schilderij`)
const WAND_STAP := 12          ## wall places lie 12 voxels apart
const WAND_HALF := 8.0         ## a hanging piece is 15 wide: 8 to each side
const WAND_LUCHT := 4.0        ## air between it and the next piece on the wall
const WAND_DEUR := 6.0         ## ... and beside a door or stair opening
const WAND_BALIE := 30.0       ## the desk with its bell and till, counted as this tall
const WAND_MIJD := 40.0        ## a game's table or easel (`Kamer.mijd`), counted as this tall

## Where a bought piece of `type` goes: "vloer" (a free floor cell) or "wand".
func plek_soort(type: String) -> String:
	return str(meubel_soort(type).get("plek", "vloer"))

## Can a child buy a piece of `type`: one of the six of `MEUBEL` or a piece of
## room decoration (`DECORATIE`)?
func koopbaar(type: String) -> bool:
	return not meubel_soort(type).is_empty()

## A bought piece that hangs on a wall?
static func _hangt(stuk: Dictionary) -> bool:
	return bool(stuk.get("aan_wand", false))

## Every wall place of the room that its FIXED things leave open, back wall
## first: [{id, x, z, wand}] — `wand` "z" on the back wall (the piece at z = 1),
## "x" on the left wall (x = 1).  Bought pieces do not count here.
func wandplekken(kamer_id: String) -> Array:
	var r := get_kamer(kamer_id)
	var uit: Array = []
	if r == null or r.erf or r.glas or r.wand < WAND_Y + WAND_HOOG + 4:
		return uit
	for wand in ["z", "x"]:
		var lengte: int = r.w if wand == "z" else r.d
		var a := WAND_STAP
		while a <= lengte - WAND_STAP:
			if _wand_open(r, wand, float(a)):
				uit.append({"id": "w%s%d" % [wand, a], "wand": wand,
					"x": float(a) if wand == "z" else 1.0,
					"z": 1.0 if wand == "z" else float(a)})
			a += WAND_STAP
	return uit

## The wall places no bought piece hangs on yet.
func vrije_wandplekken(kamer_id: String) -> Array:
	var r := get_kamer(kamer_id)
	var uit: Array = []
	if r == null:
		return uit
	for p in wandplekken(kamer_id):
		if _wandplek_vrij(r, p):
			uit.append(p)
	return uit

func _wandplek_vrij(r: Kamer, p: Dictionary) -> bool:
	var wand := str(p["wand"])
	var a: float = float(p["x"]) if wand == "z" else float(p["z"])
	for stuk in r.decor:
		if not _hangt(stuk):
			continue
		var op_z := float(stuk["z"]) <= 3.0
		if (wand == "z") != op_z:
			continue                 # it hangs on the other wall
		var b: float = float(stuk["x"]) if op_z else float(stuk["z"])
		if absf(a - b) < 2.0 * WAND_HALF + WAND_LUCHT:
			return false
	return true

## The free wall place nearest to (x, z); the first free one when no point is
## given; {} when every wall place is taken.
func _naar_wandplek(r: Kamer, x: float, z: float) -> Dictionary:
	var vrij := vrije_wandplekken(r.id)
	if vrij.is_empty():
		return {}
	if is_nan(x) or is_nan(z):
		return vrij[0]
	var beste: Dictionary = vrij[0]
	var beste_af := INF
	for p in vrij:
		var af: float = absf(float(p["x"]) - x) + absf(float(p["z"]) - z)
		if af < beste_af:
			beste_af = af
			beste = p
	return beste

## Is the stretch of `wand` around `a` (along the wall) open for a picture?
## Not in or beside an opening, not on a fixed wall piece, and not behind
## something that stands in front of the wall and is tall enough to hide it in
## the isometric view: a thing whose nearest side is `d` voxels off the wall
## hides a picture at `WAND_Y` when its top is above `d + WAND_Y - 2`, over the
## stretch of the screen it covers (`x - z` for the back wall, `z - x` for the
## left one).
func _wand_open(r: Kamer, wand: String, a: float) -> bool:
	var lo := a - WAND_HALF
	var hi := a + WAND_HALF
	# only the wall the core shows: a picture in a tip hangs off a narrow screen
	if heeft_kern(r) and ((wand == "z" and hi > r.kern.y - 2.0) or (wand == "x" and -hi < r.kern.x + 2.0)):
		return false
	var gaten: Array = []
	for dr in r.deuren:
		gaten.append(dr)
	if not r.lift.is_empty():
		gaten.append(r.lift)
	if not r.ingang.is_empty():
		gaten.append(r.ingang)
	for g in gaten:
		if str(g.get("wand", "")) != wand:
			continue
		var g0 := float(g["at"]) - WAND_DEUR
		var g1 := float(g["at"]) + float(g["breed"]) + WAND_DEUR
		if hi > g0 and lo < g1:
			return false
	for stuk in r.decor:
		if _hangt(stuk) or bool(stuk.get("pol", false)) or bool(stuk.get("hek", false)):
			continue
		var v := voet(str(stuk["n"]), int(stuk.get("rot", 0)))
		var sx := float(stuk["x"])
		var sz := float(stuk["z"])
		if bool(stuk.get("ver", false)):
			# a fixed wall piece: on this wall, over this stretch
			var op_z := sz <= 3.0
			if (wand == "z") != op_z:
				continue
			var b0: float = (sx + v.position.x) if op_z else (sz + v.position.y)
			var b1: float = (sx + v.end.x) if op_z else (sz + v.end.y)
			if hi + WAND_LUCHT > b0 and lo - WAND_LUCHT < b1:
				return false
			continue
		var vlak := Rect2(v.position + Vector2(sx, sz), v.size)
		var top := float(stuk.get("y", 0.0)) + float(_top(str(stuk["n"])))
		if _verbergt(wand, lo, hi, vlak, top):
			return false
	for m in r.mijd:
		var vlak := Rect2(float(m["x0"]), float(m["z0"]),
			float(m["x1"]) - float(m["x0"]), float(m["z1"]) - float(m["z0"]))
		if _verbergt(wand, lo, hi, vlak, WAND_MIJD):
			return false
	if not r.balie.is_empty():
		var vlak := Rect2(float(r.balie["x0"]), 0.0,
			float(r.balie["x1"]) - float(r.balie["x0"]), float(r.balie["z1"]))
		if _verbergt(wand, lo, hi, vlak, WAND_BALIE):
			return false
	return true

## Does a thing on floor rectangle `vlak` (x, z), `top` voxels tall, hide a
## picture hanging on `wand` between `lo` and `hi`?
static func _verbergt(wand: String, lo: float, hi: float, vlak: Rect2, top: float) -> bool:
	var langs0: float = vlak.position.x if wand == "z" else vlak.position.y
	var langs1: float = vlak.end.x if wand == "z" else vlak.end.y
	var dwars0: float = vlak.position.y if wand == "z" else vlak.position.x
	var dwars1: float = vlak.end.y if wand == "z" else vlak.end.x
	var d := maxf(0.0, dwars0)
	if top <= d + float(WAND_Y) - 2.0:
		return false
	# the stretch of the screen it covers, along the wall's own axis
	return langs1 - dwars0 > lo - 2.0 and langs0 - dwars1 < hi

## The height of a model, its highest voxel + 1; cached like `voet`.
var _toppen: Dictionary = {}

func _top(model: String) -> int:
	if _toppen.has(model):
		return int(_toppen[model])
	var top := 0
	if not model.is_empty() and Art.heeft_model(model):
		for p in Art.model(model):
			top = maxi(top, int(p["y"]) + 1)
	_toppen[model] = top
	return top

## Is `id` already a slot or a bought piece somewhere in the hotel?
func _id_bestaat(id: String) -> bool:
	for kid in _volgorde:
		var r: Kamer = _kamers[kid]
		if r.slots.has(id):
			return true
		for stuk in r.decor:
			if str(stuk.get("meubel", "")) == id:
				return true
	return false

func meubel_weg(id: String) -> bool:
	for kid in _volgorde:
		var r: Kamer = _kamers[kid]
		for i in range(r.decor.size() - 1, -1, -1):
			if r.decor[i].get("meubel", "") == id:
				r.decor.remove_at(i)
				bouw_af(r)
				kamers_veranderd.emit()
				return true
		if r.slots.has(id):
			r.slots.erase(id)
			bouw_af(r)
			kamers_veranderd.emit()
			return true
	return false

## Every bought piece, as save records (world.md §4.2 `meubels`).
func meubels(kamer_id: String = "") -> Array:
	var uit: Array = []
	for kid in _volgorde:
		if kamer_id != "" and kid != kamer_id:
			continue
		var r: Kamer = _kamers[kid]
		for stuk in r.decor:
			if stuk.has("meubel"):
				uit.append({"id": stuk["meubel"], "kamer": kid, "type": stuk.get("type", ""),
					"x": stuk["x"], "z": stuk["z"], "rot": stuk.get("rot", 0),
					"soort": "decor"})
		for sid in r.slots:
			var slot: Dictionary = r.slots[sid]
			if slot.has("meubel"):
				uit.append({"id": slot["meubel"], "kamer": kid, "type": slot.get("type", ""),
					"x": slot["x"], "z": slot["z"], "rot": slot.get("rot", 0),
					"soort": slot["soort"]})
	return uit

## `Rooms.slots(kamer, soort)` — the slots of one room, or of every room when
## `kamer` is empty; `soort` empty means every kind.  Beds are the hard guest
## cap (HOTEL.md §2), so `slots("", "bed")` is what `State.alle_bedden()` counts.
## Every record carries its own `id` and `kamer`.
func slots(kamer_id: String = "", soort: String = "") -> Array:
	var uit: Array = []
	for kid in _volgorde:
		if kamer_id != "" and kid != kamer_id:
			continue
		var r: Kamer = _kamers[kid]
		for sid in r.slots:
			if soort != "" and r.slots[sid]["soort"] != soort:
				continue
			var kopie: Dictionary = r.slots[sid].duplicate()
			kopie["id"] = sid
			kopie["kamer"] = kid
			uit.append(kopie)
	return uit

## One slot by id, or {} — `ctx.wereld.slot(kamer, slotId)` of world.md §5.3.
func slot(kamer_id: String, slot_id: String) -> Dictionary:
	var r := get_kamer(kamer_id)
	if r == null or not r.slots.has(slot_id):
		return {}
	var kopie: Dictionary = r.slots[slot_id].duplicate()
	kopie["id"] = slot_id
	kopie["kamer"] = kamer_id
	return kopie

## Back to the base layout ("Nieuw spel").
func herstel() -> void:
	if _basis.is_empty():
		return
	for kid in _basis:
		var r: Kamer = _kamers[kid]
		r.decor = _basis[kid]["decor"].duplicate(true)
		r.slots = _basis[kid]["slots"].duplicate(true)
		bouw_af(r)
	_nr = 0
	kamers_veranderd.emit()

func nr_stand() -> int:
	return _nr

func zet_nr(n: int) -> void:
	_nr = maxi(_nr, n)

func _nr_uit_id(id: String) -> int:
	if not id.begins_with("m"):
		return 0
	return id.substr(1).split("_")[0].to_int()

func _onthoud_basis() -> void:
	if not _basis.is_empty():
		return
	for kid in _volgorde:
		var r: Kamer = _kamers[kid]
		_basis[kid] = {"decor": r.decor.duplicate(true), "slots": r.slots.duplicate(true)}

# -------------------------------------------------------------- de acht kamers

func _bouw_kamers() -> void:
	# OWNER DECISION (architecture.md §13, Q-X1-13), deviating from world.md §1.3:
	# the desk stands along the BACK-RIGHT wall (z = 0) and the door to the gang
	# is in the BACK-LEFT wall (x = 0).  In the HTML the door sat behind the desk
	# and a guest walked straight through it.  The desk is one straight run now
	# instead of an L, so the walkable floor is the convex strip z >= 36: every
	# straight walk between two places in this room stays in front of the desk.
	_kamer({"id": "receptie", "naam": "Receptie", "icoon": "🛎️", "w": 120, "d": 120,
		"wand": 54, "vloer": "hout", "loop": 1.5,
		# The core (2026-12-29, owner: "Herbouw ze smaller en langer voor
		# verticaal tablet en telefoon formaat"): the desk with its queue stayed
		# where it was and everything else came to it.  The garden door moved
		# from the back wall right of the desk (x 106) to the back wall LEFT of
		# it (x 2: as far from the bell and the candy jar as the corner allows,
		# so that its sign and their marks do not touch), the notice board from that corner onto the wall behind the
		# desk, the key board along the left wall from z 84 to z 52, the front
		# door with its rug 13 to the right (towards the front tip) and the
		# bellhop to its other side.  The bench, the case and a plant stand in
		# the left tip as they did: a wide screen shows them, a phone does not.
		"kern": [-68, 92],
		"matten": {"x0": 58, "x1": 112, "z0": 78, "z1": 114,
			"kl": [Color("#E9BFC9"), Color("#E3B4C0")]},
		# a door into the receptie shows its planks AND the edge of its pink
		# rug, so it is not the playroom's wooden floor (owner, 2026-09-23)
		"kijk": Vector2(72, 84),
		"balie": {"x0": 28, "x1": 102, "z0": 13, "z1": 27},
		"vrij_z0": 36,
		# The ground floor (owner, 2026-09-24: "Op de begane grond zijn enkel
		# de buiten dingen als het zwembad en de tuin"): the lobby is the one
		# room indoors down here, the hall between the front door, the garden
		# and the lift.  The lift stands where the door to the gang was; the
		# back door to the garden where the shop door was, in the back wall
		# right of the desk (a walk to it goes round the end of the desk,
		# `om_het_water`).  The playroom door by the far plant is gone: the
		# playroom is a floor of its own.
		"etage": 0,
		# The lift (2026-11-19, owner: "Ik wil de trap weghalen en weer
		# vervangen voor een selectie menu") where the flight up stood; the
		# flight down at the front of this wall (2026-10-01..11-19) is gone.
		"lift": {"wand": "x", "at": 24, "breed": 12},
		"deuren": [{"naar": "tuin", "wand": "z", "at": 2, "breed": 12}],
		# The hotel's front door (owner, 2026-09-23: the guests "komen momenteel
		# vanuit de gang binnen ipv ingang").  It stands where the pink rug lies,
		# in the FRONT edge of the lobby — the side the camera looks in through,
		# which has no wall on screen — and it is only its outline, open, a size
		# bigger than a door in a wall (owner, 2026-09-24: "zet de lobby deur
		# waar het tapijt is maar alleen de uitlijn en laat hem open zodat je
		# erdoorheen kan kijken en het tapijt zien ... En maak hem wat groter dan
		# de andere deuren"; and once more: "Mooi maak de deur nog iets groter").
		# 26 wide and 38 tall where every door in a wall is 12 x 26.  A guest
		# who arrives steps in over the rug and walks straight
		# up to the counter; no door button, path or chip goes through it
		# (`Kamer.ingang`, world.md §1.2).  `open`: no leaf, nothing to shut.
		"ingang": {"wand": "voor", "at": 72, "breed": 26, "hoog": 38, "open": true},
		"decor": [
			# the outline of the front door, on the front edge in the middle of
			# the rug (`matten` x 58..112)
			{"n": "voordeuromlijst", "x": 85, "z": 119},
			{"n": "balie", "x": 48, "z": 20}, {"n": "balie", "x": 83, "z": 20},
			{"n": "bel", "x": 36, "z": 20, "y": 14, "d": 12.5},   # sorts after the desk piece at (48, 20)
			{"n": "kassa", "x": 60, "z": 20, "y": 14},
			# flowers on the desk: like the bell they need a depth bias, or the
			# desk piece at (83, 20) they stand on draws over them (103 > 92.3);
			# 11.5 puts them in front of that piece and behind the book (104.3)
			{"n": "bloemen", "x": 72, "z": 20, "y": 14, "d": 11.5},
			{"n": "boek", "x": 84, "z": 20, "y": 14},
			{"n": "lamp", "x": 99, "z": 20, "y": 14, "sleutel": "balielamp"},
			# The notice board hangs on the back wall again, left of the desk.
			# For a day it hung over the bench to give its task cards room
			# round it; the cards are a sheet now (owner, 2026-09-23: "wekker
			# zetten is ... helemaal niet relevant aan waar de tekst geplaatst
			# is"), and over the bench it pushed the key board's "Sleutels" off
			# its board and onto the bench.
			# 2026-12-29: on the wall BEHIND the desk, over its left half (the desk
			# stands 13 voxels off the wall and hides none of it above y 8); in
			# the corner where it hung, the garden door is now
			{"n": "prikbord", "x": 46, "z": 1, "y": 14, "ver": true},
			{"n": "klok", "x": 70, "z": 1, "y": 36, "ver": true},
			# the paw poster hangs where the garden door was, in the right tip
			{"n": "poster_poot", "x": 110, "z": 1, "y": 36, "ver": true},
			# between the lift (z 24..36) and the core's edge
			{"n": "sleutelbordz", "x": 1, "z": 52, "ver": true},
			# the waiting corner along the left wall, in the left tip beyond the
			# key board: the bench runs z 77..96, the case z 99..102
			{"n": "bankjez", "x": 6, "z": 87}, {"n": "koffer", "x": 6, "z": 101},
			{"n": "plant", "x": 20, "z": 110}, {"n": "plant", "x": 114, "z": 68}]})
	# The first floor (owner, 2026-10-01: "Maak de kamers de eerste
	# verdieping"; it was the top floor from 2026-09-24): the corridor of the
	# guest rooms, with the kitchen at its end, one floor up from the lobby.
	# The lift is in the short left wall (where the door down to the lobby
	# was), at its front end, where the flight down stood from 2026-10-01 to
	# 2026-11-19; the flight up round the corner in the back wall is gone.
	_kamer({"id": "gang", "naam": "Gang", "icoon": "🚪", "w": 120, "d": 36,
		"wand": 56, "vloer": "loper", "loop": 1.0, "etage": 1,
		# the core (2026-12-29) is the whole corridor: 120 x 36 is narrow already
		"kern": [-36, 120],
		"lift": {"wand": "x", "at": 22, "breed": 12},
		"deuren": [
			{"naar": "kamer1", "wand": "z", "at": 24, "breed": 12},
			{"naar": "kamer2", "wand": "z", "at": 60, "breed": 12},
			{"naar": "keuken", "wand": "z", "at": 96, "breed": 12}],
		# the corridor is only 36 deep, so everything new hangs on the back wall
		# (z = 1): a piece there is 23 voxels from the walking cells at z = 24
		# and drops none of them.  The pictures hang at y = 30.
		# The two plants stand along the FRONT edge (owner, 2026-09-23: every
		# door should show where it goes): against the back wall a plant hides
		# the wall from 21 voxels left of it to 5 right of it, and the doors
		# are only 24 apart, so at (44, 8) and (82, 8) they covered 37 % of the
		# kamer 1 door and 29 % of the kamer 2 door.  Here they cover nothing,
		# and at x = 36 and 108 they sit exactly between the walking cells of
		# the front row, so the corridor keeps its four wander places.
		# the coat rack made room for a flight up (2026-10-01..11-19): it hangs
		# between the kamer 2 and kitchen doors now, under the tree poster
		# (between kamer 1 and kamer 2 hangs the clock of `wekker`)
		"decor": [{"n": "poster_poot", "x": 48, "z": 1, "y": 30, "ver": true},
			{"n": "kapstok", "x": 84, "z": 1, "ver": true},
			{"n": "poster_boom", "x": 84, "z": 1, "y": 30, "ver": true},
			{"n": "plant", "x": 36, "z": 30}, {"n": "plant", "x": 108, "z": 30},
			{"n": "kist", "x": 114, "z": 14}]})
	# OWNER DECISION (2026-09-17): "kamer 2 lijkt exact op kamer 1, die mag wel
	# iets anders".  The two bedrooms were one loop; they are two rooms now.
	#
	# Kamer 1, the lilac room: the two beds lie along x on the left half (their
	# places are fixed facts — tests/test_rooms.gd `test_stavakken_van_de_slots`),
	# a window on the back wall between the door and the corner, a bedside table
	# with a picture over it against the left wall, blocks in the near corner.
	_kamer({"id": "kamer1", "naam": "Kamer 1", "icoon": "🛏️",
		"w": 114, "d": 114, "wand": 58, "vloer": "zacht", "loop": 1.5, "etage": 1,
		# the core (2026-12-29): the door to the gang moved from x 72 to 58 into it,
		# and the toy corner with the marble rug 12 voxels to the right
		"kern": [-80, 76],
		"matten": {"x0": 51, "x1": 93, "z0": 45, "z1": 87,
			"kl": [Color("#DFCBEA"), Color("#D6BFE4")]},
		"deuren": [{"naar": "gang", "wand": "z", "at": 58, "breed": 12}],
		"decor": [
			{"n": "raam", "x": 36, "z": 1, "y": 25, "ver": true},
			{"n": "schilderijz", "x": 1, "z": 51, "y": 29, "ver": true},
			{"n": "nachtkastje", "x": 8, "z": 51},
			{"n": "blokken", "x": 26, "z": 100},
			# in the right tip, beside the core: a narrow screen does not show it
			{"n": "plant", "x": 107, "z": 8},
			# against the right-hand edge between the two new beds; at (93, 99)
			# it stood on the fourth bed place
			{"n": "mand", "x": 106, "z": 74}],
		"slots": [
			{"id": "bed1", "soort": "bed", "model": "bed", "x": 30, "z": 27},
			{"id": "bed2", "soort": "bed", "model": "bed", "x": 30, "z": 75},
			{"id": "bak", "soort": "bak", "model": "kom", "x": 84, "z": 33}],
		# The bed places (owner, 2026-09-24: "De eerste twee bedden zijn goed
		# geplaatst, daarna gaat alles door elkaar").  Two columns of beds along
		# x, all turned alike: the left column is bed1 and bed2, the right one
		# starts below the bowl — above it the door and the bowl leave no room —
		# with a lane of 20 voxels between the columns and 4 under the bowl.
		"bed_model": "bed",
		"bedden": [[30, 27], [30, 75], [84, 54], [84, 98]]})
	# Kamer 2, the mint room: everything the child recognises sits somewhere
	# else.  Both beds are `bedz` — turned a quarter, side by side along the back
	# wall, leaving its right half for the door — the bowl stands in the far
	# corner instead of beside the beds, the rug is a runner in front of them,
	# the window hangs on the LEFT wall and the back wall carries a book shelf
	# right of the door.  Slot ids stay bed1, bed2, bak.
	_kamer({"id": "kamer2", "naam": "Kamer 2", "icoon": "🛏️",
		"w": 114, "d": 114, "wand": 58, "vloer": "zacht", "loop": 1.5, "etage": 1,
		# the core (2026-12-29): the door to the gang moved from x 72 to 66, as
		# near to the second bed (x 44..61) as its threshold allows; the second
		# row of bed places came 6 voxels nearer the first (z 72, it was 78), so
		# the front left bed ends at u -79; and the toy basket — a button of the
		# hotel and the place of the "spelen" wish — moved from the near-left
		# corner (14, 106) to the right-hand edge, between the chest and the bowl
		"kern": [-82, 80],
		"matten": {"x0": 24, "x1": 96, "z0": 58, "z1": 76,
			"kl": [Color("#CBE3D6"), Color("#BFDBCB")]},
		"deuren": [{"naar": "gang", "wand": "z", "at": 66, "breed": 12}],
		"decor": [
			{"n": "raamz", "x": 1, "z": 72, "y": 25, "ver": true},
			# over the two beds (at x 64 it would hang over the door now)
			{"n": "schilderij", "x": 35, "z": 1, "y": 31, "ver": true},
			{"n": "boekenplank", "x": 100, "z": 1, "y": 30, "ver": true},
			# in the near-left corner since 2026-12-29: between the two rows of beds,
			# at (12, 52), it stands on the third bed place now
			{"n": "staande_lamp", "x": 12, "z": 102},
			{"n": "speelgoedkist", "x": 104, "z": 44},
			# against the right-hand edge, as in kamer 1 (2026-12-29; it stood in the
			# near-left corner, which a narrow screen does not show)
			{"n": "mand", "x": 104, "z": 60},
			# (48, 106), not (48, 102): a little air before the fourth bed
			{"n": "plant", "x": 48, "z": 106}],
		"slots": [
			{"id": "bed1", "soort": "bed", "model": "bedz", "x": 18, "z": 30},
			{"id": "bed2", "soort": "bed", "model": "bedz", "x": 52, "z": 30},
			{"id": "bak", "soort": "bak", "model": "kom", "x": 96, "z": 84}],
		# The bed places: a second row of `bedz` straight in front of bed1 and
		# bed2, 42 further forward (48 until 2026-12-29: a lane of 8 between the
		# rows instead of 14), so the four beds stand two by two.  A third
		# column would stand in the doorway (row 1) and on the bowl (row 2).
		"bed_model": "bedz",
		"bedden": [[18, 30], [52, 30], [18, 72], [52, 72]]})
	_kamer({"id": "keuken", "naam": "Keuken", "icoon": "🍪", "w": 120, "d": 114,
		"wand": 56, "vloer": "tegel", "loop": 1.5, "etage": 1,
		# an apricot runner in front of the sink: the laundry and the pool deck
		# have the same tiles, so a door into the kitchen shows the runner too
		# (`kijk`, owner 2026-09-23)
		# the core (2026-12-29): the door to the gang moved along the left wall
		# from z 75 to 52 into it; the kitchen help and the sack made room
		"kern": [-66, 94],
		"matten": {"x0": 48, "x1": 76, "z0": 14, "z1": 26,
			"kl": [Color("#EBC3A8"), Color("#E3B598")]},
		"kijk": Vector2(62, 22),
		# OWNER, 2026-09-23: "keuken naar tuin hebben geen mooie overgang die
		# sprekend is".  The garden door was a `poort` in a room WITH walls, so
		# no hole was cut and the kitchen had no door to the garden at all —
		# only a button beside the fridge.  It is a real back door now, in the
		# corner at the end of the kitchen run, and through it you see the lawn.
		# The fridge moved up next to the stove to make room: in front of the
		# old opening (x 90..102) its body hid a third of the door.
		# 2026-09-24, the tower (`Kamer.etage`): the kitchen is on the top
		# floor with the rooms it feeds, so its back door to the garden became
		# a window, and the laundry went down to the cellar — where its door
		# was, the left wall has a window too.  From up here both show sky.
		"deuren": [
			{"naar": "gang", "wand": "x", "at": 52, "breed": 12},
			# 2026-10-07 (owner: "Verzin nog vier kamers met activiteiten"): the
			# bakery lies behind the kitchen, through a door in the left wall at
			# the BACK corner, before the sack (z 16..28) and under nothing (the
			# window starts at z 22, above a door's height).  Not at the front
			# corner (z 96..108), where U1 put it: there its sign and the gang
			# door's (z 75..87) took each other's place on the upright tablet.
			{"naar": "bakkerij", "wand": "x", "at": 3, "breed": 12}],
		# OWNER, 2026-09-17: "de keuken heeft een bed en kast en plant ipv
		# kookgerei".  The kitchen now reads as a kitchen: one run along the back
		# wall (voerkast, aanrecht with a sink, fornuis, koelkast) with a
		# pannenrek and a pottenplank on the wall above it, and a little table
		# with biscuits in the near corner instead of the plant.  Nothing stands
		# in front of the garden door (x 104..116) but its doormat, and the
		# middle of the floor stays open for the guests and the voerkar's bowls.
		# `keukenkar` is the kitchen's own trolley model (art/decor_keuken.gd);
		# it keeps the thing key "kar", so the game and the save do not notice.
		# the sack stood under the window (z 22..50) since the bakery's door took
		# the back corner (2026-10-07; at z 22 it hid 16 % of that door); since
		# 2026-12-29 the kitchen help stands there and the sack in the left tip,
		# beyond the door to the gang (z 52..64)
		"decor": [{"n": "kast", "x": 33, "z": 6}, {"n": "zak", "x": 10, "z": 80},
			{"n": "aanrecht", "x": 60, "z": 6}, {"n": "fornuis", "x": 80, "z": 6},
			{"n": "koelkast", "x": 94, "z": 8},
			{"n": "pottenplank", "x": 55, "z": 2, "y": 18, "ver": true},
			{"n": "pannenrek", "x": 79, "z": 2, "y": 20, "ver": true},
			{"n": "raam", "x": 110, "z": 1, "y": 25, "ver": true},
			{"n": "raamz", "x": 1, "z": 36, "y": 25, "ver": true},
			{"n": "keukentafel", "x": 104, "z": 98},
			{"n": "keukenkar", "x": 48, "z": 66, "sleutel": "kar"}]})
	# OWNER, 2026-09-23: "Het zwembad vanuit de tuin gezien is niet duidelijk
	# dat lijkt gewoon op een huis" — and no exit of the garden said where it
	# went: the kitchen gate stood behind the tree, the pool opening behind the
	# doghouse.  The garden is the lawn BEHIND the hotel now:
	#   * the left side is the hotel's back wall (`gevel`), with the kitchen's
	#     back door in it — an awning over it, a doormat before it, a window
	#     beside it and a paved strip along the wall;
	#   * behind the back fence lies the pool itself (`uitzicht`): deck, rim,
	#     water, a ladder and a parasol, seen through a white pool gate with a
	#     lifebuoy on it;
	#   * the doghouse stands in the back corner against the hotel, where it
	#     also closes the gap between the wall and the fence, and the hopscotch
	#     path starts in front of it; the tree moved to the front left.  Neither
	#     stands in front of an exit any more.
	# OWNER, 2026-09-24: "De kraam in de tuin voelt nu dubbelop die kan verwerkt
	# worden in de winkels".  The souvenir stall and its reserved zone along the
	# right edge (x 104..126, z 36..68) are gone: the stall is one of the shops
	# in the arcade now (`winkels`, `souvenirkraamz`).  The lawn there is plain
	# grass again — its tufts grow back and guests may wander there; the ball
	# stays, it is the garden's own.
	_kamer({"id": "tuin", "naam": "Tuin", "icoon": "🌳", "w": 130, "d": 130,
		"wand": 0, "vloer": "gras", "loop": 1.0, "erf": true, "etage": 0,
		"hek_x": 0,
		# the core (2026-12-29): the garden's literal frame is 180 voxels wide
		# (u -85..95) and stays what a wide screen shows; a narrow one fits the
		# core in it (`kader_zicht`).  Left of the core only the tree; the gardener
		# came in from the right tip, to the lawn front right (`personeel.gd`).
		"kern": [-84, 76],
		"vast_kader": [-170, 190, -70, 220],
		# `etages`: over the ground floor the facade rises three floors, a row
		# of windows each (`scenes/vloer.gd`, the tower of 2026-09-24)
		"gevel": {"wand": "x", "hoog": 34, "stoep": 8, "etages": 3},
		"uitzicht": [{"soort": "bad", "x0": 24, "x1": 124, "z0": -36, "z1": -4}],
		"zones": {"hinkel": {"x0": 24, "x1": 100, "z0": 34, "z1": 50}},
		# R3: the glass door of the kas sits in the hotel's back wall where the
		# kitchen window hung — the only stretch of the facade in view that is
		# not the kitchen door, its open leaf or the doghouse (z ≤ 85 is in
		# the frame).  A glass canopy over it and a potted plant beside it say
		# "greenhouse" before its sign does; through it you see the kas's
		# terracotta path (`kijk`).
		# 2026-09-24, the tower: the back door leads into the LOBBY now — the
		# kitchen moved upstairs — and the facade over it rises four floors.
		"deuren": [
			{"naar": "receptie", "wand": "x", "at": 34, "breed": 12},
			{"naar": "zwembad", "wand": "z", "at": 38, "breed": 12, "poort": true},
			{"naar": "kas", "wand": "x", "at": 62, "breed": 12}],
		"decor": [{"n": "boom", "x": 22, "z": 126}, {"n": "hok", "x": 22, "z": 22},
			{"n": "tobbe", "x": 32, "z": 94}, {"n": "bal", "x": 120, "z": 76},
			{"n": "kist", "x": 12, "z": 84},
			{"n": "kasluifelz", "x": 1, "z": 68, "y": 27, "ver": true},
			{"n": "kaspot", "x": 4, "z": 58},
			{"n": "luifelz", "x": 1, "z": 40, "y": 27, "ver": true},
			{"n": "deurmatz", "x": 5, "z": 40},
			{"n": "zwembadpoort", "x": 44, "z": 10},
			{"n": "zwembadtrap", "x": 31, "z": -3},
			{"n": "parasol", "x": 66, "z": 0}],
		"slots": [{"id": "tobbe", "soort": "vrij", "model": "tobbe", "x": 32, "z": 94}]})
	# Outdoors (owner, 2026-09-14: "het zwembad wil ik graag ook buiten"): lawn
	# and a fence like the garden's, the water with a tiled deck round it, and
	# a gate in the side fence towards the garden.
	# The metre markers and the finish flag lie INSIDE the fence, on the deck in
	# front of the water (owner, 2026-09-16: "de duikplek van het zwembad zit
	# door een hek heen").  The old instapvlonder (`mat`) is gone: the entry is
	# the startblok now (owner, 2026-09-17: "haal de oude houten plank weg").
	# The fence stands further from the water than the garden's (owner,
	# 2026-09-17: "Doe het hek verder van beide kanten van het zwembad"), and
	# it runs along the BACK long side of the pool, not along the short side
	# by the startblok (owner, 2026-09-23: "zet het hek aan de bovenste
	# zijkant van het zwembad niet aan de korte kant bij de startblokken");
	# `_bouw_zwembad` builds it.  One big startblok with a little stair sits at
	# the west end of the lane ("startblokken ... met een trappetje zodat het
	# dier langzaam omhoog kan springen"; "Maak het startblok groter en doe 1
	# ipv 3").
	_kamer({"id": "zwembad", "naam": "Zwembad", "icoon": "🏊", "w": 144, "d": 88,
		"wand": 0, "vloer": "gras", "loop": 1.5, "erf": true, "etage": 0,
		"hek_x": 4, "hek_z": 4,
		# the core (2026-12-29) is chosen round the lane, which keeps its place
		# and its length (u -26..122): the gate to the garden came to it, from
		# z 60 to 34 — just in front of the startblok, on the deck west of the
		# water — with its rose arch, the tree and the flowers beyond it.
		"kern": [-48, 126],
		"vast_kader": [-190, 300, -60, 250],
		"bad": {"x0": 18, "x1": 134, "z0": 12, "z1": 44},
		# `over` stands beside the finish flag (x 134, z 50), not in its foot:
		# a guest who climbed out at (132, 56) stood inside the flag
		"dek": {"start": Vector2(12, 56), "over": Vector2(116, 56)},
		"deuren": [{"naar": "tuin", "wand": "x", "at": 34, "breed": 12, "poort": true}],
		# The way back to the garden looks like a garden (owner, 2026-09-23): a
		# rose arch in the line of the side fence, and beyond it the garden's
		# tree and its flowers.
		"decor": [{"n": "plant", "x": 136, "z": 80},
			{"n": "rozenboog", "x": 4, "z": 40},
			{"n": "startblok", "x": 14, "z": 28},
			# the tree and the flowers keep to the FRONT of the gate: the lawn behind
			# the block is where its 🏊 button hangs on a phone on its side
			# (`test_het_hek_staat_langs_de_lange_kant`)
			{"n": "boom", "x": -22, "z": 46},
			{"n": "bloemstruik", "x": -9, "z": 56}, {"n": "bloemstruik", "x": -9, "z": 79}]})
	# The laundry was "heel kaal" — a cupboard and a tub (owner, 2026-09-17).
	# It is furnished with `art/decor_wasserij.gd` now, and every piece stands
	# where the `was` game does NOT draw (games-b.md §4.4): its crates fill the
	# diagonal x + z = 66, the pile lies at (60, 54), the question card at
	# (88, 84) and the legend at (12, 27).  So: the back wall left of the door
	# (two washing machines with the soap shelf over them), the narrow strip of
	# back wall right of the door (the ironing board, low enough to stay under
	# the kitchen door's button), the left wall in front of the crates (the
	# drying rack) and the front-right corner (the tub with its basket).
	# The tub stays at (80, 74): the game's entry button hangs on it.
	# An aqua bath mat lies under the laundry pile (owner, 2026-09-23): the
	# laundry and the kitchen both have tiles, and the kitchen's door into the
	# laundry should show a different room, not more kitchen (`kijk`).
	# 2026-09-24, the tower: the laundry is in the CELLAR (−1), the one floor
	# below the lobby; the lift stands where its door to the kitchen was.
	_kamer({"id": "wasserij", "naam": "Wasserij", "icoon": "🧺", "w": 100, "d": 90,
		"wand": 52, "vloer": "tegel", "loop": 1.25, "etage": -1,
		# the core (2026-12-29): nothing moved; the drying rack in the left tip
		# is decoration a wide screen shows
		"kern": [-56, 88],
		"lift": {"wand": "z", "at": 62, "breed": 12},
		# 2026-12-31: on to the luggage cellar, in the empty left wall
		"deuren": [{"naar": "kelder", "wand": "x", "at": 36, "breed": 12}],
		"matten": {"x0": 40, "x1": 80, "z0": 36, "z1": 68,
			"kl": [Color("#C9E7EC"), Color("#BCDFE6")]},
		"kijk": Vector2(60, 52),
		"decor": [
			{"n": "wasmachine", "x": 14, "z": 7}, {"n": "wasmachine", "x": 30, "z": 7},
			{"n": "zeepplank", "x": 22, "z": 1, "ver": true},
			{"n": "strijkplank", "x": 86, "z": 8},
			{"n": "droogrekz", "x": 6, "z": 80},
			{"n": "tobbe", "x": 80, "z": 74}, {"n": "wasmand", "x": 94, "z": 66}]})
	# R2: de speelzaal.  Een houten zaal met een lichtblauwe speelmatted in het
	# midden, het klimrek (een torentje met een ladder en een glijbaan) en de
	# ballenbak bij de achterwand, de toren en de kussenhoek in de voorhoeken,
	# de muziekdoos (toekomstige ingang van `spiegel`) bij de verre muur en een
	# slinger vlaggetjes aan de achterwand boven de ballenbak (eigenaar,
	# 2026-09-25: "De speelzaal lijkt momenteel kapot" — hij hing als een los
	# latje midden in de zaal).
	# 2026-09-24, the tower: the playroom is a floor of its own; the lift
	# stands where its door to the lobby was (the flight down of 2026-10-01 to
	# 2026-11-19 stood there too).
	_kamer({"id": "speelzaal", "naam": "Speelzaal", "icoon": "🧸",
		"w": 114, "d": 100, "wand": 56, "vloer": "hout", "loop": 1.5, "etage": 3,
		# (the flight up to the dakterras in the left wall, 2026-10-07..11-19,
		# went with the stairs: the lift goes there too)
		"lift": {"wand": "z", "at": 57, "breed": 12},
		# the core (2026-12-29): the four games' things, the door, the lift and the
		# play leader lie in it as they lay; the ball pit with its bunting (right
		# tip) and half the block tower (left tip) are scenery for a wide screen
		"kern": [-76, 78],
		# U2 (2026-10-07): the door to the music room, in the back wall between
		# the climbing frame and the lift
		"deuren": [{"naar": "muziekkamer", "wand": "z", "at": 36, "breed": 12}],
		"matten": {"x0": 20, "x1": 94, "z0": 18, "z1": 82,
			"kl": [Color("#BFE3F2"), Color("#AEDAEC")]},
		"zones": {"dans": {"x0": 40, "x1": 74, "z0": 56, "z1": 80}},
		# the easel of `spiegel` (Spiegelmaskers, 2026-09-25) and the spot of
		# the guest who makes the mask: no wander place, no bought furniture
		# (z1 86 -> 84 with the core: the easel's foot ends at z 83, and the two
		# voxels kept the room's band 2 wider)
		"mijd": [{"x0": 10, "x1": 32, "z0": 46, "z1": 84},
			{"x0": 74, "x1": 86, "z0": 38, "z1": 50},
			# 2026-12-11 (`bouwplan`, "Het bouwplan"): the drawing on its stand,
			# the castle site and the box of blocks, between the lift and the
			# ball pit (tmp/golf3/plekken.md)
			{"x0": 66, "x1": 86, "z0": 18, "z1": 44}],
		"decor": [
			{"n": "klimrek", "x": 16, "z": 14},
			{"n": "ballenbak", "x": 96, "z": 14},
			{"n": "blokkentoren", "x": 12, "z": 86},
			{"n": "kussenhoek", "x": 100, "z": 86},
			{"n": "muziekdoos", "x": 57, "z": 90},
			{"n": "wimpel", "x": 94, "z": 1, "ver": true}]})
	# R3: de Kas 🪴, the glass house behind the hotel (PLAN.md §3.5; the garden
	# was rebuilt on 2026-09-23, so its door is in the facade, not in a side
	# fence).  Glass walls on a brick knee wall, a tiled floor with a terracotta
	# path from the garden door to the front, the vegetable beds along the back
	# wall (zone `rijen`), the strawberry planter along the left wall and the
	# pumpkins in the front corner.  Two games live here, and their tables stand
	# where `mijd` keeps the floor free: the picking table of `oogst` in front of
	# the strawberries, the scale of `weeg` on the right (world.md §5.1, their
	# resting props).
	_kamer({"id": "kas", "naam": "Kas", "icoon": "🪴", "w": 128, "d": 112,
		"wand": 40, "vloer": "tegel", "loop": 1.25, "glas": true, "etage": 0,
		# the core (2026-12-29): the four games' beds and tables lie in it as they
		# lay; the door to the postkamer came to it (z 82 -> 58, where the watering
		# can stood), the right-hand vegetable bed 4 nearer the garden door, the
		# wheelbarrow 12 to the right.  The pot cupboard and the seed chest stay in
		# the right tip, as scenery for a wide screen.
		"kern": [-78, 84],
		"matten": [{"x0": 50, "x1": 66, "z0": 0, "z1": 112,
			"kl": [Color("#DDA88C"), Color("#D39B7E")]}],
		"kijk": Vector2(58, 48),
		"zones": {"rijen": {"x0": 12, "x1": 85, "z0": 3, "z1": 17}},
		# the picking table in front of the strawberries (`oogst`), the balance
		# and its row of weights (`weeg`)
		"mijd": [{"x0": 16, "x1": 44, "z0": 19, "z1": 57},
			{"x0": 68, "x1": 112, "z0": 32, "z1": 76},
			{"x0": 74, "x1": 122, "z0": 54, "z1": 102},
			# 2026-11-19 (`hekjes`, "Hekjes om de aardbeien"): the new strawberry
			# bed left in front, its stack of fence pieces and the gardener on
			# the path behind its corner, the rabbit by its side at the wall —
			# between the picking table, the watering can, the wheelbarrow and
			# the path
			{"x0": 22, "x1": 56, "z0": 58, "z1": 98}],
		"deuren": [{"naar": "tuin", "wand": "z", "at": 52, "breed": 12},
			# 2026-10-07 (integration I1a): the door to the postkamer, in the
			# left wall between the watering can (z 64..69) and the wheelbarrow
			# (z 100..109), under nothing (the hanging plant ends at z 79).
			# U4 hung the post room on the lobby; there a fifth opening found
			# no place for its sign on a phone and pushed the bell and the board
			# into the walk of the guests (`tests/test_hits.gd`,
			# `tests/test_knoppen_staan_stil.gd`; the search is in
			# .fanout/scratch/uitbreiding/I1a-integratie.md).
			# 2026-12-29: from z 82 to 58, into the core, where the watering can stood
			{"naar": "postkamer", "wand": "x", "at": 58, "breed": 12}],
		"decor": [
			{"n": "zonnebloem", "x": 6, "z": 6},
			{"n": "moesbak", "x": 28, "z": 10, "params": {"groei": 3}},
			{"n": "moesbak", "x": 82, "z": 10, "params": {"groei": 2}},
			{"n": "potkast", "x": 118, "z": 5},
			{"n": "hangplant", "x": 28, "z": 1, "y": 22, "ver": true},
			{"n": "hangplantz", "x": 1, "z": 76, "y": 22, "ver": true},
			{"n": "aardbeienbakz", "x": 7, "z": 38},
			# in the left tip, beside the core (at (14, 66) it stood in the new door;
			# along the wall up to z 90 the rabbit of `hekjes` sits)
			{"n": "gieter", "x": 10, "z": 96},
			{"n": "zaadkist", "x": 118, "z": 20},
			{"n": "pompoenen", "x": 114, "z": 100},
			{"n": "kruiwagen", "x": 34, "z": 106}]})
	# De Winkelstraat 🛍 (owner, 2026-09-24: "Maak een level in een winkel level
	# in het hotel met kraampjes en een luxe winkel waarin veel gerekend moet
	# worden ... Maak verschillende winkels met verschillende items zoals hoeden
	# sjalen, schoenen etc.").  A covered shopping arcade one floor up: a
	# tiled floor with a warm runner as the street, four market stalls with
	# striped awnings along the back wall — hats (pink), scarves (mint), shoes
	# (blue), souvenirs (yellow, see below) — the luxury shop with its gold
	# front and a glass display counter
	# along the left wall, and the fitting room's big mirror by the front.
	# Every shop is a game (`games/hoeden`, `sjaals`, `schoenen`, `kraam`, `luxe`,
	# `paskamer`), and `mijd` keeps the floor where their customers stand free
	# of wandering guests and bought furniture.
	# 2026-09-24 (owner: "De kraam in de tuin voelt nu dubbelop die kan verwerkt
	# worden in de winkels"): the SOUVENIR STALL (`games/kraam`) moved in from
	# the garden and is the FOURTH stall of the row along the back wall, a yellow
	# awning with a gift on its sign (`souvenirkraam` @ (118, 12)).  To make room
	# the arcade's door moved from the back wall (x 114..126, where the stall
	# stands now) to the left wall where the lamp stood (z 24..36): the door
	# opens onto the runner, so every customer walks ALONG the street to his
	# stall — before, the walk from the door to the hat and scarf stalls cut
	# through the shoe stall's counter.  For the same reason the display
	# counter of the luxury shop stands 14 further out (x 30): the walk from the
	# door to the mirror passes between it and the shop front.  The lamp stands
	# beside the new door, in the corner behind the hat stall (at the far end
	# of the street it hid the souvenir stall), the shopping bags in the front corner
	# and the plant a little further to the front.  `mijd` keeps free: the four
	# customers' floor, the luxury customer's, the mirror's, the strip between
	# the shop front and its counter, and the floor that counter hides from the
	# door — no wander place is left from which a stroll would cross a stall,
	# the counter or the plant (`games/kraam/test_kraam.gd`).
	# 2026-09-24 (owner: "Ik wil de winkels op een andere etage"): the arcade
	# is a floor of its own, the lift stands where its door to the lobby was;
	# the SECOND floor since 2026-10-01 (owner: "Maak de kamers de eerste
	# verdieping"), between the guest rooms and the playroom.
	# 2026-10-01 (owner: "Ik wil bij de winkel ook graag een fotohokje maken"):
	# the PHOTO BOOTH (`games/foto`) is the fifth in the row along the back
	# wall, right of the souvenir stall (`fotohokje` @ (144, 12)), so the arcade
	# grew from 132 to 156 wide and the runner with it.  Standing against the
	# wall it hides no customer and no counter; its animals stand in front of
	# it on the street, and `mijd` keeps that floor free as well.
	# 2026-12-29 (owner: "Herbouw ze smaller en langer voor verticaal tablet en
	# telefoon formaat"): the street is a MARKET now.  One row of five along the
	# back wall was 150 voxels of u; no upright phone shows that.  In the core:
	# the hat stall, the scarf stall and the photo booth along the back wall (the
	# booth came from x 144 to 76), the lift and the luxury shop along the left
	# wall where they stood, and a SECOND ROW in the room, 62 voxels in
	# front of the first: the shoe stall (100, 74) and the souvenir stall
	# (130, 74), free-standing with their faces to the camera — far enough to the
	# front that their awnings hide no customer of the back row.  The fitting
	# room's mirror stands on its own foot front left (36, 92), turned to the
	# street.  A plain stall has its customer on its left on the glass, so the
	# plain stalls stand on the right half and the luxury shop (turned, customer
	# on its right) on the left.  The room keeps its size; its right tip (the
	# back wall beyond x 94) is scenery for a wide screen.
	_kamer({"id": "winkels", "naam": "Winkels", "icoon": "🛍️", "w": 156, "d": 112,
		"wand": 54, "vloer": "tegel", "loop": 1.5, "etage": 2,
		"kern": [-86, 84],
		# The lift between the lantern and the luxury shop (z 16..40 is the
		# only stretch of wall the shops leave), where it stood before the two
		# flights of stairs (2026-10-01..11-19): a customer from the lobby
		# steps out of it at (8, 30), clear of the hat stall and of the
		# straight way past the luxury counter.
		"lift": {"wand": "x", "at": 24, "breed": 12},
		# two runners: the street before the back row, and the one before the
		# second row
		"matten": [{"x0": 0, "x1": 96, "z0": 28, "z1": 42,
			"kl": [Color("#E9C2B4"), Color("#E2B5A6")]},
			{"x0": 84, "x1": 156, "z0": 90, "z1": 104,
			"kl": [Color("#E9C2B4"), Color("#E2B5A6")]}],
		"kijk": Vector2(60, 34),
		# the customers' floor of the back row and the animals at the photo booth
		"mijd": [{"x0": 8, "x1": 100, "z0": 20, "z1": 38},
			# the luxury customer, and the strip between the shop front and its counter
			{"x0": 34, "x1": 62, "z0": 50, "z1": 74},
			{"x0": 0, "x1": 24, "z0": 38, "z1": 84},
			# the mirror on its foot and who stands before it
			{"x0": 32, "x1": 62, "z0": 82, "z1": 110},
			# the two stalls of the second row, each with its customer and its vendor
			{"x0": 84, "x1": 116, "z0": 64, "z1": 106},
			{"x0": 114, "x1": 146, "z0": 66, "z1": 106}],
		# where the souvenir stall's customer stands, and where a guest with the
		# 🎁 wish waits for it (`Hotel.plek_van_behoefte`)
		"zones": {"kraam": {"x0": 124, "x1": 136, "z0": 90, "z1": 102}},
		"decor": [
			{"n": "hoedenkraam", "x": 22, "z": 12},
			{"n": "sjaalkraam", "x": 52, "z": 12},
			{"n": "fotohokje", "x": 76, "z": 12},
			{"n": "schoenenkraam", "x": 100, "z": 74},
			{"n": "souvenirkraam", "x": 130, "z": 74},
			{"n": "luxepuiz", "x": 1, "z": 62, "ver": true},
			{"n": "vitrinez", "x": 30, "z": 62},
			# free-standing since 2026-12-29: at the wall (1, 94) it stood in the
			# left tip, where no upright phone looks
			{"n": "spiegelz", "x": 36, "z": 92},
			# (4, 14), not (4, 18): moved for a flight of stairs on 2026-10-01
			{"n": "lantaarn", "x": 4, "z": 14},
			# the right tip, beside the core: scenery for a wide screen
			{"n": "tassen", "x": 150, "z": 46},
			{"n": "plant", "x": 146, "z": 12},
			{"n": "bloembak", "x": 126, "z": 6},
			{"n": "plant", "x": 8, "z": 100}]})
	# De bakkerij (2026-10-07, owner: "Verzin nog vier kamers met activiteiten";
	# .fanout/scratch/uitbreiding/U1-bakkerij.md).  Floor 1, behind the kitchen:
	# along the back wall the counter and the shelf with the pot board above
	# it, the cupboard and a window; a flour sack by the left wall, a small
	# table in the near right corner.  The stone oven (back wall, left) and the
	# big baker's table (the middle of the floor) are the game `koekjes`'s own
	# things — its resting props while nobody plays (`definitie().rust`) and
	# its decor during a turn — so `mijd` keeps their floor free: no wander
	# place and no bought furniture under them (the kas, the shops and the
	# playroom do the same; `test_de_kas_is_een_glazen_kas_achter_het_hotel`).
	# The game's entry is anchored to the counter, the nearest fixed piece.  A
	# plank floor: through the kitchen door you must see a floor the kitchen
	# does not have (`test_elke_deur_laat_zien_waar_hij_heen_gaat`).  Appended
	# LAST on purpose: every room index before it stays what it was.
	_kamer({"id": "bakkerij", "naam": "Bakkerij", "icoon": "🥐", "w": 114, "d": 100,
		"wand": 56, "vloer": "hout", "loop": 1.5, "etage": 1,
		# the core (2026-12-29): the door to the kitchen moved along the left
		# wall from z 72 to 36 into it, between the sack (z 18..31) and the
		# recipe board of `recept` (z 59..74), which stayed; the cupboard and
		# the window stand in the right tip, half on a narrow screen
		"kern": [-76, 80],
		"deuren": [{"naar": "keuken", "wand": "x", "at": 36, "breed": 12}],
		# the oven of `koekjes` (x 17..43 with its top, z 1..20 with its sill)
		# and its table (`ArtDecorBakkerij.BANK_W` × `BANK_D` round (56, 50))
		"mijd": [{"x0": 17, "x1": 43, "z0": 0, "z1": 20},
			{"x0": 33, "x1": 79, "z0": 31, "z1": 69}],
		"decor": [{"n": "aanrecht", "x": 56, "z": 6}, {"n": "kast", "x": 84, "z": 6},
			{"n": "pottenplank", "x": 56, "z": 2, "y": 18, "ver": true},
			{"n": "raam", "x": 104, "z": 1, "y": 25, "ver": true},
			{"n": "zak", "x": 14, "z": 24},
			{"n": "keukentafel", "x": 92, "z": 82},
			# the plant away from the door (at (20, 90) it hid 13 % of it)
			{"n": "plant", "x": 100, "z": 44}]})
	# U2: de Muziekkamer 🎵 (owner, 2026-10-07: "Verzin nog vier kamers met
	# activiteiten").  A warm wooden room on the TOP floor beside the playroom,
	# through a door in the playroom's back wall.  A round rug in the middle is
	# the stage (zone `podium`) where De dierenband plays (`games/band`): its
	# drum, xylophone, upright piano and music stand are the game's resting
	# props (`definitie().rust`, models `band_*` in `art/decor_muziek.gd`), so
	# the room data only names models the baker already has.  `mijd` keeps the
	# stage free of wandering guests and bought furniture.  Design and state:
	# `.fanout/scratch/uitbreiding/U2-muziekkamer.md`.
	# icon: the bundled fonts have no 🎵/🥁 yet (`Ui.mist_tekens`), the bell 🔔 they have
	_kamer({"id": "muziekkamer", "naam": "Muziekkamer", "icoon": "🎵",
		"w": 100, "d": 90, "wand": 50, "vloer": "hout", "loop": 1.5, "etage": 3,
		# the core (2026-12-29): from the chalkboard on the left wall (z 51..74) to
		# the lane right of the stage; nothing had to move.  Its right edge is 82
		# and not 66 for the eighth wander place, (84, 12): the ring round the
		# stage has no other (`test_elke_kamer_is_compleet`, a place per guest).
		# The music box's table (left tip) is scenery for a wide screen.
		"kern": [-76, 82],
		"matten": {"x0": 22, "x1": 78, "z0": 22, "z1": 70,
			"kl": [Color("#F2C4B0"), Color("#EBB49E")]},
		"zones": {"podium": {"x0": 22, "x1": 78, "z0": 22, "z1": 70}},
		"mijd": [{"x0": 20, "x1": 80, "z0": 20, "z1": 72}],
		"deuren": [{"naar": "speelzaal", "wand": "z", "at": 10, "breed": 12}],
		# the cushion corner (x −7..16, z −7..14 round its point) stands in the
		# front corner since the integration (I1a): at (90, 82) it stuck out 7
		# through the front edges; at (86, 78) by 2, like the playroom's.  Any
		# further in, or the music box moved in, and the room keeps fewer than
		# the 8 wander places round the stage (`test_elke_kamer_is_compleet`).
		"decor": [
			{"n": "kussenhoek", "x": 86, "z": 78},
			{"n": "muziekdoos", "x": 6, "z": 84},
			{"n": "wimpel", "x": 70, "z": 1, "ver": true}]})
	# U3, 2026-10-07 (owner: "Verzin nog vier kamers met activiteiten"): het
	# dakterras 🌙, the roof of the tower and its new TOP floor (4), over the
	# playroom, at night (`nacht`: `scenes/vloer.gd` draws the dark-blue sky
	# with its stars and moon, the plank deck with the tower's lit windows
	# under it, a railing along the two back edges, the lift house round the
	# lift, and strings of lights).  Outdoors (`erf`: the wider margin of a
	# lawn).  `wand` only sizes the lift house.
	# The furniture is the world's own: lanterns in two corners, flower boxes
	# on the railing either side of the lift house, a bench and a plant along
	# the left railing and the cushions in the front-left corner, to lie on and
	# look up.  The front-right corner (`mijd`, zone `sterren`) belongs to
	# `games/sterren` (Sterren tellen): its telescope stands there as a resting
	# prop (`definitie().rust`), and the animal of the turn stands beside it.
	_kamer({"id": "dakterras", "naam": "Dakterras", "icoon": "🌙",
		"w": 114, "d": 100, "wand": 56, "vloer": "hout", "loop": 1.5,
		"erf": true, "nacht": true, "etage": 4, "hek_x": 0, "hek_z": 0,
		# the core (2026-12-29), round the roof's long diagonal (the front tip is
		# u 14): the film's screen, the lift house, the party floor with its
		# stack of tables (u 77..87), the telescope's corner and the camera lie in
		# it as they lay; the cushions came 20 to the right (x 16 -> 36); the
		# plant on the left and the lantern on the right are scenery for a wide
		# screen.  The left lantern stands 10 nearer (z 8 -> 18): in the back
		# corner its cap stuck out over a screen on which the room's HEIGHT is
		# the limit (the Chrome tab, a tablet).
		"kern": [-60, 90],
		"lift": {"wand": "z", "at": 51, "breed": 12},
		# 2026-12-31: a gate in the left railing, on to the fair
		"deuren": [{"naar": "kermis", "wand": "x", "at": 21, "breed": 12, "poort": true}],
		"zones": {"sterren": {"x0": 78, "x1": 112, "z0": 60, "z1": 98}},
		"mijd": [{"x0": 78, "x1": 112, "z0": 60, "z1": 98}],
		"decor": [
			{"n": "lantaarn", "x": 8, "z": 18},
			{"n": "bloembak", "x": 24, "z": 5},
			{"n": "bloembak", "x": 94, "z": 5},
			{"n": "lantaarn", "x": 108, "z": 10},
			{"n": "bankjez", "x": 7, "z": 44},
			{"n": "plant", "x": 8, "z": 70},
			{"n": "kussenhoek", "x": 36, "z": 86}]})
	# De postkamer (U4, 2026-10-07; owner: "Verzin nog vier kamers met
	# activiteiten"): a small room on the ground floor, behind the glass house
	# (U4 put it behind the lobby; the lobby has no room for a fifth opening on
	# a phone, see the kas's door — integration I1a).  The sorting shelf with
	# the numbered pigeonholes stands along the back wall (z = 0), the stamp
	# counter with the parcel scale along the left wall (x = 0) in front of the
	# door, the mail cart in the middle; all three are `mijd` so no guest
	# strolls into the game's props (they are the resting props and the turn's
	# own decor of `games/post`, models in `art/decor_post.gd`, integration
	# I1b: no fixed copies of them as well).  Door back to the kas in the left
	# wall.  A plank floor: through the kas's door you must see a floor the
	# tiled kas does not have
	# (`test_rooms.gd::test_elke_deur_laat_zien_waar_hij_heen_gaat`).  The
	# icon is 💌, the hotel's own post pictogram: 📮 is not in the bundled
	# font subset (`fonts/tekens.txt`, `Ui.mist_tekens`).
	_kamer({"id": "postkamer", "naam": "Postkamer", "icoon": "📮", "w": 96, "d": 88,
		"wand": 44, "vloer": "hout", "loop": 1.25, "etage": 0,
		# the core (2026-12-29): everything lay in it but the door to the kas,
		# which moved 6 towards the back (z 60 -> 54)
		"kern": [-68, 92],
		"kijk": Vector2(48, 44),
		"mijd": [{"x0": 6, "x1": 90, "z0": 0, "z1": 14},
			{"x0": 0, "x1": 16, "z0": 19, "z1": 49},
			{"x0": 30, "x1": 52, "z0": 37, "z1": 51},
			# golf 3 (2026-12-11): the route mat of `games/route`, front left
			{"x0": 22, "x1": 52, "z0": 65, "z1": 87},
			# 2026-12-15: the parcel scale of `games/weegpost` in front of the
			# shelf's right half, and the floor its post cart rolls off on
			{"x0": 63, "x1": 95, "z0": 15, "z1": 31}],
		"deuren": [{"naar": "kas", "wand": "x", "at": 54, "breed": 12}],
		# the clock hangs on the wall over the shelf's right end; a post sack
		# and the plant stand on the right, out of the cart's column
		"decor": [
			{"n": "klok", "x": 84, "z": 1, "y": 30, "ver": true},
			{"n": "zak", "x": 86, "z": 40},
			{"n": "plant", "x": 90, "z": 66}]})
	# the ten rooms of 2026-12-31, each in a file of its own (`kamers/`); LAST, so
	# every index before them stays what it was
	for k in KamerPakket.alle():
		_kamer(k.kamer())
	_bouw_tuin(_kamers["tuin"])
	_bouw_zwembad(_kamers["zwembad"])
	for id in _volgorde:
		bouw_af(_kamers[id])

func _kamer(o: Dictionary) -> void:
	var r := Kamer.new()
	r.id = o["id"]
	r.naam = o["naam"]
	r.icoon = o["icoon"]
	r.w = o["w"]
	r.d = o["d"]
	r.wand = o["wand"]
	r.vloer = o["vloer"]
	r.loop = o.get("loop", 1.0)
	r.erf = o.get("erf", false)
	r.hek_x = int(o.get("hek_x", HEK_X))
	r.hek_z = int(o.get("hek_z", HEK_Z))
	r.matten = o.get("matten", {})
	r.bad = o.get("bad", {})
	r.gevel = o.get("gevel", {})
	r.uitzicht = o.get("uitzicht", [])
	r.kijk = o.get("kijk", Vector2(-1.0, -1.0))
	r.balie = o.get("balie", {})
	r.vrij_z0 = int(o.get("vrij_z0", 0))
	r.glas = bool(o.get("glas", false))
	r.nacht = bool(o.get("nacht", false))
	r.mijd = o.get("mijd", [])
	r.dek = o.get("dek", {})
	r.zones = o.get("zones", {})
	r.deuren = o.get("deuren", [])
	r.etage = int(o.get("etage", 0))
	r.lift = o.get("lift", {})
	r.ingang = o.get("ingang", {})
	r.kleuren = o.get("kleuren", {})
	r.schilder = o.get("schilder", Callable())
	r.achter = o.get("achter", Callable())
	r.leven = o.get("leven", [])
	r.decor = o.get("decor", []).duplicate(true)
	if o.has("vast_kader"):
		r.vast_kader = PackedInt32Array(o["vast_kader"])
	if o.has("kern"):
		r.kern = Vector2(float(o["kern"][0]), float(o["kern"][1]))
	for slot in o.get("slots", []):
		var s: Dictionary = slot.duplicate()
		s["sx"] = s["x"]
		s["sz"] = s["z"]
		r.slots[s["id"]] = s
	r.bed_model = str(o.get("bed_model", "bed"))
	for p in o.get("bedden", []):
		r.bedden.append(Vector2(float(p[0]), float(p[1])))
	_kamers[r.id] = r
	_volgorde.append(r.id)

## The pool's fence runs along the BACK long side of the water, from one
## post past the corner by the startblok to the far end of the room (owner,
## 2026-09-23: "zet het hek aan de bovenste zijkant van het zwembad niet aan
## de korte kant bij de startblokken").  Nothing stands by the startblok: the
## short side has no fence, only the rose arch of the gate to the garden in
## its line (door at z 34..46 since 2026-12-29, 60..72 before), so the walk from the gate to the stair stays
## open, and the corner over the block stays free for the block's own 🏊
## button — on a phone a post in that corner stood under it.  Until
## 2026-09-23 it was the other way round: a side fence along the startblok
## and, behind the water, only the posts beyond its two ends (2026-09-17:
## "Haal het hek gedeelte dat op het zwembad zit weg").  The line is the
## room's own `hek_z`, further off the water than the garden's.
func _bouw_zwembad(r: Kamer) -> void:
	var x := int(r.bad["x0"]) + 14
	while x + 12 <= r.w:
		r.decor.append({"n": "hekx", "x": x, "z": r.hek_z, "hek": true})
		x += 14
	var rnd := Sommen.Prng.new(TUFT_ZAAD + 7)
	for i in 12:
		var px := 16 + JsGetal.rond(rnd.volgende() * (r.w - 24))
		var pz := 58 + JsGetal.rond(rnd.volgende() * (r.d - 62))
		if absf(px - 116) + absf(pz - 56) < 18 or absf(px - 12) + absf(pz - 56) < 18 \
				or absf(px - 26) + absf(pz - 58) < 18 \
				or absf(px - 136) + absf(pz - 80) < 14:
			continue
		r.decor.append({"n": "pol%d" % (i % 5), "x": px, "z": pz, "pol": true})

## world.md §1.3 — the fence and the 30 grass tufts, deterministic, once.
##
## The left side is the hotel's back wall (owner, 2026-09-23), so where the
## garden has a `gevel` on x = 0 there is no side fence, and the back fence
## starts one post earlier, at the wall's corner.  The tufts keep clear of
## every piece of fixed decor that stands on the lawn — the big props, the
## doormat, the pool things behind the fence — read from the decor list, so a
## prop that moves takes its clear patch with it.
func _bouw_tuin(r: Kamer) -> void:
	var gevel_x := str(r.gevel.get("wand", "")) == "x"
	if not gevel_x:
		var z := HEK_Z
		while z <= 130:
			if z < 34 or z > 46:
				r.decor.append({"n": "hekz", "x": HEK_X, "z": z, "hek": true})
			z += 14
	var x := HEK_X if gevel_x else 24
	while x <= 130:
		if x < 38 or x > 50:
			r.decor.append({"n": "hekx", "x": x, "z": HEK_Z, "hek": true})
		x += 14
	var groot: Array = []
	for stuk in r.decor:
		if not stuk.get("ver", false) and not stuk.get("hek", false):
			groot.append([float(stuk["x"]), float(stuk["z"])])
	var rnd := Sommen.Prng.new(TUFT_ZAAD)
	for i in 30:
		var u := JsGetal.rond(rnd.volgende() * 300.0 - 150.0)
		var w := 24 + JsGetal.rond(rnd.volgende() * 220.0)
		var px := (u + w) / 2.0
		var pz := (w - u) / 2.0
		if px <= 12 or pz <= 12:
			continue
		var goed := true
		for g in groot:
			if absf(g[0] - px) + absf(g[1] - pz) < 22.0:
				goed = false
				break
		if goed:
			for naam in r.zones:
				var zo: Dictionary = r.zones[naam]
				if px >= zo["x0"] - 4 and px <= zo["x1"] + 4 \
						and pz >= zo["z0"] - 4 and pz <= zo["z1"] + 4:
					goed = false
					break
		if goed:
			r.decor.append({"n": "pol%d" % (i % 5), "x": px, "z": pz, "pol": true})
