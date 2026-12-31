extends Node2D
## The floor plate: floor tiles in 4x4 blocks plus both back walls, their
## skirting, rail, top cap, door openings and the shadow strip where a wall
## meets the floor — world.md §1.4.
##
## DECISION.  The HTML bakes all of that into one canvas image and blits it.
## Here it is one `ArrayMesh` with per-vertex colours, built in **voxel-px**
## and drawn in a single call: the node itself carries the camera (`position`)
## and the voxel size (`scale`), so panning the camera or changing `g` costs
## nothing — the mesh is only rebuilt when the room or its furniture changes.
## That is the same trick the baked plate buys, without a second rasteriser.

## The per-tile floor colour comes from `ArtVloer` (W4) through
## `Rooms.vloer_kleur()` — one authority for the speckle.  The wall palette
## below belongs to this renderer, which is the only thing that draws a wall.
const W_L := Color("#DFC6A8")      ## the z wall faces +z and catches less light
const W_L2 := Color("#E9D4BA")
const W_R := Color("#EDD8BC")
const W_R2 := Color("#F5E5CE")
const W_TOP := Color("#FCF0DE")
const W_PLINT := Color("#C08F6B")
const GAT := Color("#7A6250")      ## what a door shows when its room is unknown
const HOUT := Color("#D0A87A")
const HOUT_D := Color("#B98F62")
const WAND_SCHADUW := Color(110.0 / 255.0, 90.0 / 255.0, 74.0 / 255.0, 0.10)
const VIGNET := Color(120.0 / 255.0, 96.0 / 255.0, 70.0 / 255.0, 0.18)
const WAND_DIK := 3      ## voxels of wall top cap
const SCHADUW_BREED := 4 ## voxels of shadow where a wall meets the floor
const ERF_RAND := 120    ## voxel-px of lawn beyond the garden frame
## ... on an upright phone, where the room stands at the foot of a tall frame and
## the lawn has to fill what is over it.
const ERF_RAND_STAAND := 330

## The view through a door (owner, 2026-09-23: "geen mooie overgang die
## sprekend is").  A door used to be one dark hole, the same for every room;
## now the opening shows the floor of the room behind it, so the corridor's
## pink runner, the kitchen's tiles or the garden's lawn tell the child where
## the door goes before any button does.  The wall is WAND_DIK thick, so the
## jamb that faces the viewer shows as a strip of wall and the first voxels
## behind it are the threshold; the lintel throws a soft shadow down into the
## opening.
const BINNEN_SCHADUW := Color("#6E5A4A") ## the room behind a door is a little darker
const BINNEN_DIEP := 0.16                 ## ... by this much
const BUITEN_IN_DIEP := 0.36              ## ... and a lot darker, seen from the sunny lawn
const LATEI_SCHADUW := 0.38               ## alpha under the lintel, fading down
const LATEI_BAND := 11.0                  ## voxels the lintel's shadow runs down
const DREMPEL := Color("#C9A27E")         ## the threshold inside the wall
const DAG := Color("#FFFBEF")             ## outside is brighter
const DAG_LICHT := 0.08
## A door that leads OUT is painted white, like a garden door.
const KOZIJN_WIT := Color("#FBF7EE")
const KOZIJN_WIT_D := Color("#E6DDCC")
## The back door in the hotel's facade stands wide open against the wall: a
## sage-green leaf with a panel, a four-pane window and a brass knob, so from
## the lawn the kitchen entrance reads as a DOOR at a glance.
const DEURBLAD := Color("#93C19C")
const DEURBLAD_D := Color("#7BA986")
const DEURBLAD_RUIT := Color("#DDF0F4")
const DEURKNOP := Color("#F2C14E")

## The hotel's back wall in the garden (`Kamer.gevel`, owner 2026-09-23): sunlit
## plaster on a stone plinth, a band in the eaves' shadow, and a tiled roof
## that runs back and up out of the picture — the building is the hotel, it
## does not end.
const GEVEL := Color("#F3E2C9")
const GEVEL_BAND := Color("#E6D0B1")
const GEVEL_PLINT := Color("#CDB195")
const GEVEL_NEGGE := Color("#D9C3A4")     ## the jamb of a door in the facade
const DAK := Color("#E79C7C")
const DAK_D := Color("#DA8C6D")
const DAK_GOOT := Color("#B7876C")
const GEVEL_EIND := 400.0                 ## the wall runs off the picture this far
const DAK_RIJEN := 44                     ## ... and the roof this many 4-voxel rows
# The floors over the ground floor (owner, 2026-09-24: "Het is de bedoeling dat
# het hotel heel groot en hoog aanvoelt"): from the lawn the hotel is a tower —
# over the lobby's back door the facade rises one band per floor, each with a
# row of windows, and the roof only starts above the top one.
const GEVEL_ETAGE := 30.0                 ## voxels per floor over the ground floor
const GEVEL_RAAM_STAP := 24.0             ## a window every this many voxels
const GEVEL_RAAM_BREED := 10.0
const GEVEL_RAAM_ONDER := 9.0             ## ... from this far over the floor band
const GEVEL_RAAM_HOOG := 14.0
const GEVEL_RUIT := Color("#CFE4EE")      ## sky in the panes
const GEVEL_RUIT_D := Color("#B7D2E0")

## The glass walls of the kas (`Kamer.glas`, PLAN.md R3): a brick knee wall with
## a darker course on top, panes that show the garden's green low down and the
## light higher up, white glazing bars every GLAS_VAK voxels, one transom and a
## white cap.  The same two planes as a plaster wall, so the doors, the view
## through them and the shadow strips work unchanged.
const GLAS_Z := Color("#CFE7E3")          ## the z wall's panes face +z: a touch darker
const GLAS_X := Color("#DCEFEB")
const GLAS_GROEN := Color("#BCDDB7")      ## low in the panes: the garden seen through them
const GLAS_STIJL := Color("#FBF7EE")      ## the white glazing bars
const GLAS_STIJL_D := Color("#E6DDCC")
const BORST := Color("#C98B6B")           ## the brick knee wall
const BORST_D := Color("#B67858")
const GLAS_VAK := 12.0                    ## voxels between two glazing bars
const GLAS_VOET := 6.0                    ## the knee wall is this high
const GLAS_GROEN_TOT := 14.0              ## the green fades out this far above it
const GLAS_KOP := 22.0                    ## the transom
# The lift (`Kamer.lift`, owner 2026-09-24: the hotel is a tower; stairs from
# 2026-09-25 to 2026-11-19, then the lift again: "Ik wil de trap weghalen en
# weer vervangen voor een selectie menu").  A steel frame round an open cabin,
# the two sliding doors pushed aside, a row of floor lights over it — one per
# floor, the one you are on lit — and the call plate beside it.
const LIFT_KOOI := Color("#E3E7EC")       ## the cabin's back wall ...
const LIFT_KOOI_LICHT := Color("#FFF5DA") ## ... warm under its ceiling light
const LIFT_VLOER := Color("#8F98A2")
const LIFT_STAAL := Color("#A9B2BC")
const LIFT_STAAL_D := Color("#8A949F")
const LIFT_DEUR := Color("#C6CED6")
const LIFT_DEUR_D := Color("#A3ADB8")
const LIFT_PANEEL := Color("#3F4751")
const LIFT_LAMP := Color("#FFC94A")
const LIFT_LAMP_UIT := Color("#6E7883")
const LIFT_DIEP := 10.0                   ## voxels deep, the cabin
const LIFT_DEURBREED := 2.0               ## what shows of each pushed-aside door
const LIFT_LAMPEN_OP := 2.2               ## the light panel starts this far over the lintel
const LIFT_LAMPEN_HOOG := 5.0             ## ... and is this tall

## The roof under the stars (`Kamer.nacht`, the dakterras, U3 2026-10-07; owner:
## "Verzin nog vier kamers met activiteiten").  The sky is dark blue, a little
## lighter low down; wood and plaster take NACHT_* of the night's blue, the
## guests and the furniture keep their own colours and stand out against it.
const NACHT_HOOG := Color("#101A3A")       ## the sky at the top of the view
const NACHT_LAAG := Color("#34427C")       ## ... and at the bottom
const NACHT_STER := Color("#FFF6D5")
const NACHT_STER_GEEL := Color("#FFE28A")
const NACHT_MAAN := Color("#FFEDB0")
const NACHT_BLAUW := Color("#1A2350")      ## what the night lays over wood and plaster
const NACHT_DEK := 0.24                    ## the deck takes this much of it
const NACHT_HUIS := 0.30                   ## the lift house and its lift
const NACHT_TOREN := 0.46                  ## the tower's walls under the deck
const NACHT_RAAM := Color("#FFD27A")       ## a lit window down the tower
const NACHT_RAAM_UIT := Color("#28305C")   ## ... and one that is dark
const NACHT_RAND := Color("#E4DACB")       ## the stone edge of the deck
const NACHT_STERREN := 90                  ## pinpoint stars over the view
const NACHT_ZAAD := 41017
const MAAN := Vector3(0.12, 0.13, 9.0)     ## the moon: x, y of the view, radius (voxel-px)
const RELING_PAAL := Color("#3B4256")      ## the railing's posts and lower rail
const RELING_HOUT := Color("#9A7550")      ## ... and its handrail
const RELING_HOOG := 11.0
const RELING_STAP := 6.0
const LIFTHUIS_RAND := 8.0                 ## the lift house is this much wider than its opening, per side
const LIFTHUIS_DIEP := 16.0
const LIFTHUIS_HOOG := 40.0
const TOREN_DIEP := 150.0                  ## the tower's walls run this far down into the dark
const TOREN_ETAGE := 30.0                  ## a floor of the tower, for its rows of windows
const LAMPJES := [Color("#FFD166"), Color("#FF8FA3"), Color("#7BE0AD"), Color("#9AD0FF")]
const LAMPJE_STAP := 5.0                   ## a bulb every this many voxels along a string
const DRAAD := Color("#1B1F2C")

## The pixel style (docs/ART-STIJL.md): the outline along the front edges of the
## floor and the top of the walls, as dark as a plate's (`Art.P_OMLIJN`).
const RAND_VLOER := Color("#84765F")
const RAND_WAND := Color("#928B80")

var _mesh: ArrayMesh = null
var _kamer := ""
var _vignet: ImageTexture = null
## The pixel style draws the same mesh one pixel per voxel-px into this
## texture, which the node's own scale (g) blows up without smoothing.
var _beeld: ImageTexture = null
var _beeld_bij := Vector2.ZERO    ## voxel-px of the texture's top-left pixel
## The stars of the night sky (`nachtsterren()`), made once.
var _sterren: Array = []

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# the living scenery of a room of `kamers/` (`Kamer.achter`), over this plate
	var achter := AchterLaag.new()
	achter.name = "Achter"
	achter.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(achter)

func _draw() -> void:
	var r := Rooms.get_kamer(World.kamer_nu())
	if r == null:
		return
	if _mesh == null or _kamer != r.id or (r.erf and _rand != _erf_rand()):
		_bouw(r)
	if r.nacht:
		_teken_nachtlucht()
	elif r.kleuren.has("lucht"):
		_teken_lucht(r.kleuren["lucht"])
	if Art.pixel() and _beeld != null:
		draw_texture(_beeld, _beeld_bij)
	else:
		draw_mesh(_mesh, null)
	_teken_vignet(r)

var _rand := ERF_RAND             ## the lawn `_mesh` was built with

static func _erf_rand() -> int:
	return ERF_RAND_STAAND if Ui.staand() else ERF_RAND

## The view the vignette and the night sky fill: on an upright phone the room
## part, without what lies under the panel.
func _zicht() -> Rect2:
	var zicht := get_viewport_rect()
	if Ui.staand():
		zicht.size.y = maxf(1.0, zicht.size.y - World.balk_hoog() * float(World.schaal()["dicht"]))
	return zicht

## Rebuild after a furniture change (the door frames and the mats move along).
func herbouw() -> void:
	_mesh = null
	queue_redraw()
	var achter := get_node_or_null("Achter")
	if achter != null:
		achter.queue_redraw()

func _proj(x: float, z: float, y: float = 0.0) -> Vector2:
	return Vector2((x - z) * Art.S, (x + z) * (Art.S / 2.0) - y * Art.HG)

func _vlak(v: PackedVector2Array, k: PackedColorArray, i: PackedInt32Array,
		p: Array, kl: Color) -> void:
	var n := v.size()
	for punt in p:
		v.append(punt)
		k.append(kl)
	i.append_array([n, n + 1, n + 2, n, n + 2, n + 3])

func _bouw(r: Rooms.Kamer) -> void:
	_kamer = r.id
	# every outdoor room, the roof too: it has no lawn to redraw, but `_draw` asks
	_rand = _erf_rand()
	var v := PackedVector2Array()
	var k := PackedColorArray()
	var i := PackedInt32Array()
	if r.nacht:
		_nachtdak(r, v, k, i)
	elif r.erf and r.kleuren.has("lucht"):
		_luchtdek(r, v, k, i)
	else:
		_vloer(r, v, k, i)
		if r.wand > 0:
			_wanden(r, v, k, i)
		if not r.gevel.is_empty():
			_gevel(r, v, k, i)
	if r.schilder.is_valid():
		var penseel := VloerPenseel.new()
		r.schilder.call(penseel, r)
		var n := v.size()
		v.append_array(penseel.v)
		k.append_array(penseel.k)
		for j in penseel.i:
			i.append(n + j)
	_beeld = null
	if Art.pixel():
		if not r.erf:
			_randen(r, v, k, i)
		_rasteriseer(v, k, i)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_COLOR] = k
	arrays[Mesh.ARRAY_INDEX] = i
	_mesh = ArrayMesh.new()
	_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)

## The floor in 4x4 blocks, the colour taken at the block origin.
##
## The garden has no walls and its frame is a literal rectangle, so its lawn
## must run on past the room: it is filled with one base colour and then tiled
## with diamond cells out to 8 voxels beyond the frame (world.md §1.4).  Every
## other room stops at its own edge.
func _vloer(r: Rooms.Kamer, v: PackedVector2Array, k: PackedColorArray,
		i: PackedInt32Array) -> void:
	if not r.erf:
		var x := 0
		while x < r.w:
			var z := 0
			while z < r.d:
				var x1 := mini(x + 4, r.w)
				var z1 := mini(z + 4, r.d)
				_vlak(v, k, i, [_proj(x, z), _proj(x1, z), _proj(x1, z1), _proj(x, z1)],
					Rooms.vloer_kleur(r, x, z))
				z += 4
			x += 4
		return
	# the lawn runs on well past the frame, so it fills the viewport at every
	# scale; underneath it one flat quad, so no gap can ever show through
	var kader := Rooms.kader(r)
	# only upwards: beside and under the room the old margin is plenty
	var box := PackedInt32Array([kader[0] - ERF_RAND, kader[1] + ERF_RAND,
		kader[2] - _rand, kader[3] + ERF_RAND])
	_vlak(v, k, i, [Vector2(box[0], box[2]), Vector2(box[1], box[2]),
		Vector2(box[1], box[3]), Vector2(box[0], box[3])], ArtVloer.GRAS[1])
	var u0 := int(floor(float(box[0]) / Art.S)) - 8
	var u1 := int(ceil(float(box[1]) / Art.S)) + 8
	var w0 := int(floor(float(box[2]) / (Art.S / 2.0))) - 8
	var w1 := int(ceil(float(box[3]) / (Art.S / 2.0))) + 8
	var gx := int(floor((u0 + w0) / 8.0)) * 4
	var gx1 := int(ceil((u1 + w1) / 8.0)) * 4
	var gz := int(floor((w0 - u1) / 8.0)) * 4
	var gz1 := int(ceil((w1 - u0) / 8.0)) * 4
	var x := gx
	while x < gx1:
		var z := gz
		while z < gz1:
			var p0 := _proj(x, z)
			var p1 := _proj(x + 4, z)
			var p2 := _proj(x + 4, z + 4)
			var p3 := _proj(x, z + 4)
			var links: float = minf(p0.x, p3.x)
			var rechts: float = maxf(p1.x, p2.x)
			var boven: float = minf(p0.y, minf(p1.y, p3.y))
			var onder: float = maxf(p2.y, maxf(p1.y, p3.y))
			if rechts >= box[0] and links <= box[1] and onder >= box[2] and boven <= box[3]:
				_vlak(v, k, i, [p0, p1, p2, p3], Rooms.vloer_kleur(r, x, z))
			z += 4
		x += 4

func _wanden(r: Rooms.Kamer, v: PackedVector2Array, k: PackedColorArray,
		i: PackedInt32Array) -> void:
	if r.glas:
		_wanden_glas(r, v, k, i)
		return
	var h := float(r.wand)
	# the hotel's plaster, or the room's own colours (`Kamer.kleuren`)
	var kl: Array = r.kleuren.get("wand", [W_L, W_L2, W_R, W_R2])
	var kap: Color = r.kleuren.get("top", W_TOP)
	var plint: Color = r.kleuren.get("plint", W_PLINT)
	# wall on z = 0, running along x
	_vlak(v, k, i, [_proj(0, 0, 0), _proj(r.w, 0, 0), _proj(r.w, 0, h), _proj(0, 0, h)], kl[0])
	_vlak(v, k, i, [_proj(0, 0, 9), _proj(r.w, 0, 9), _proj(r.w, 0, 10.4), _proj(0, 0, 10.4)],
		kl[1])
	_vlak(v, k, i, [_proj(0, 0, 0), _proj(r.w, 0, 0), _proj(r.w, 0, 3), _proj(0, 0, 3)], plint)
	_vlak(v, k, i, [_proj(0, 0, h), _proj(r.w, 0, h), _proj(r.w, -WAND_DIK, h),
		_proj(0, -WAND_DIK, h)], kap)
	# wall on x = 0, running along z
	_vlak(v, k, i, [_proj(0, 0, 0), _proj(0, r.d, 0), _proj(0, r.d, h), _proj(0, 0, h)], kl[2])
	_vlak(v, k, i, [_proj(0, 0, 9), _proj(0, r.d, 9), _proj(0, r.d, 10.4), _proj(0, 0, 10.4)],
		kl[3])
	_vlak(v, k, i, [_proj(0, 0, 0), _proj(0, r.d, 0), _proj(0, r.d, 3), _proj(0, 0, 3)], plint)
	_vlak(v, k, i, [_proj(0, 0, h), _proj(0, r.d, h), _proj(-WAND_DIK, r.d, h),
		_proj(-WAND_DIK, 0, h)], kap)
	# the shadow strip where each wall meets the floor
	_vlak(v, k, i, [_proj(0, 0), _proj(r.w, 0), _proj(r.w, SCHADUW_BREED),
		_proj(0, SCHADUW_BREED)], WAND_SCHADUW)
	_vlak(v, k, i, [_proj(0, 0), _proj(0, r.d), _proj(SCHADUW_BREED, r.d),
		_proj(SCHADUW_BREED, 0)], WAND_SCHADUW)
	_deuren(r, v, k, i)
	_lift(r, v, k, i)

## The kas: both back walls in glass (see GLAS_*), then the shadow strips and the
## doors exactly as a plaster room has them.
func _wanden_glas(r: Rooms.Kamer, v: PackedVector2Array, k: PackedColorArray,
		i: PackedInt32Array) -> void:
	var h := float(r.wand)
	_glaswand(v, k, i, float(r.w), h, true)
	_glaswand(v, k, i, float(r.d), h, false)
	_vlak(v, k, i, [_proj(0, 0), _proj(r.w, 0), _proj(r.w, SCHADUW_BREED),
		_proj(0, SCHADUW_BREED)], WAND_SCHADUW)
	_vlak(v, k, i, [_proj(0, 0), _proj(0, r.d), _proj(SCHADUW_BREED, r.d),
		_proj(SCHADUW_BREED, 0)], WAND_SCHADUW)
	_deuren(r, v, k, i)

## One glass wall, `lang` voxels long: along x on z = 0 (`langs_z`) or along z
## on x = 0.  Later quads are drawn over earlier ones, so the bars lie on the
## panes and the doors, drawn after, lie on everything.
func _glaswand(v: PackedVector2Array, k: PackedColorArray, i: PackedInt32Array,
		lang: float, h: float, langs_z: bool) -> void:
	var p := func(a: float, y: float) -> Vector2:
		return _proj(a, 0, y) if langs_z else _proj(0, a, y)
	var ruit := GLAS_Z if langs_z else GLAS_X
	var stijl := GLAS_STIJL_D if langs_z else GLAS_STIJL
	var voet := GLAS_VOET
	# the brick knee wall and its darker top course
	_vlak(v, k, i, [p.call(0.0, 0.0), p.call(lang, 0.0), p.call(lang, voet), p.call(0.0, voet)],
		BORST if langs_z else BORST.lightened(0.06))
	_vlak(v, k, i, [p.call(0.0, voet - 1.0), p.call(lang, voet - 1.0), p.call(lang, voet),
		p.call(0.0, voet)], BORST_D)
	# the panes: the garden's green low down, fading into the light glass
	var groen := voet + GLAS_GROEN_TOT
	_vlak_kl(v, k, i, [p.call(0.0, voet), p.call(lang, voet), p.call(lang, groen),
		p.call(0.0, groen)], [GLAS_GROEN, GLAS_GROEN, ruit, ruit])
	_vlak(v, k, i, [p.call(0.0, groen), p.call(lang, groen), p.call(lang, h), p.call(0.0, h)], ruit)
	# the glazing bars, the transom and the top rail
	var a := 0.0
	while a <= lang + 0.01:
		var a0 := clampf(a - 0.5, 0.0, lang)
		var a1 := clampf(a + 0.5, 0.0, lang)
		_vlak(v, k, i, [p.call(a0, voet), p.call(a1, voet), p.call(a1, h), p.call(a0, h)], stijl)
		a += GLAS_VAK
	_vlak(v, k, i, [p.call(0.0, GLAS_KOP), p.call(lang, GLAS_KOP), p.call(lang, GLAS_KOP + 0.8),
		p.call(0.0, GLAS_KOP + 0.8)], stijl)
	_vlak(v, k, i, [p.call(0.0, h - 1.2), p.call(lang, h - 1.2), p.call(lang, h),
		p.call(0.0, h)], stijl)
	# the cap, as deep as a plaster wall is thick
	if langs_z:
		_vlak(v, k, i, [_proj(0, 0, h), _proj(lang, 0, h), _proj(lang, -WAND_DIK, h),
			_proj(0, -WAND_DIK, h)], GLAS_STIJL)
	else:
		_vlak(v, k, i, [_proj(0, 0, h), _proj(0, lang, h), _proj(-WAND_DIK, lang, h),
			_proj(-WAND_DIK, 0, h)], GLAS_STIJL)

## Door openings are cut to `Rooms.deur_hoog()` — `min(wand − 6, 26)` — and
## every one shows the room it leads to (`_doorkijk`), inside the thickness of
## the wall and under the lintel's shadow, in a wooden frame that is white when
## the door leads outside.  A garden gate cuts no hole: its gate is a model in
## the fence.  `alleen` limits the pass to one wall (the garden's facade draws
## its own door).
func _deuren(r: Rooms.Kamer, v: PackedVector2Array, k: PackedColorArray,
		i: PackedInt32Array, alleen := "") -> void:
	for dr in r.deuren:
		if dr.get("poort", false):
			continue
		var wand := str(dr["wand"])
		if alleen != "" and wand != alleen:
			continue
		var hoog := float(Rooms.deur_hoog(r, dr))
		var a: float = dr["at"]
		var b: float = a + dr["breed"]
		var doel := Rooms.get_kamer(str(dr["naar"]))
		# A door that leads outside is painted white, and so is a door into a
		# glass house (the kas, R3): a greenhouse has white frames.
		var glas := doel != null and doel.glas
		var buiten := doel != null and (doel.erf or glas)
		var langs_z := wand == "z"
		_doorkijk(dr, doel, hoog, r.erf, v, k, i)
		# The jamb.  The wall is WAND_DIK thick and the viewer looks along
		# (−1, −1, −1): of the two sides of the opening only the one facing the
		# viewer shows — the left one in the z wall, the right one in the x wall.
		var in_gevel := not r.gevel.is_empty() and str(r.gevel.get("wand", "")) == wand
		var negge := GEVEL_NEGGE if in_gevel else (W_R if langs_z else W_L).darkened(0.12)
		if r.glas:
			negge = GLAS_STIJL_D
		# the lintel's shadow, fading down into the opening (half of it outside)
		var s := LATEI_SCHADUW * (0.5 if buiten else 1.0)
		var boven := Color(BINNEN_SCHADUW, s)
		var onder := Color(BINNEN_SCHADUW, 0.0)
		var band := minf(LATEI_BAND, hoog)
		var post := KOZIJN_WIT_D if buiten else HOUT_D
		var latei := KOZIJN_WIT if buiten else HOUT
		if langs_z:
			_vlak(v, k, i, [_proj(a, 0, 0), _proj(a, -WAND_DIK, 0), _proj(a, -WAND_DIK, hoog),
				_proj(a, 0, hoog)], negge)
			_vlak_kl(v, k, i, [_proj(a, 0, hoog), _proj(b, 0, hoog), _proj(b, 0, hoog - band),
				_proj(a, 0, hoog - band)], [boven, boven, onder, onder])
			_vlak(v, k, i, [_proj(a - 1, 0, 0), _proj(a, 0, 0), _proj(a, 0, hoog + 1.4),
				_proj(a - 1, 0, hoog + 1.4)], post)
			_vlak(v, k, i, [_proj(b, 0, 0), _proj(b + 1, 0, 0), _proj(b + 1, 0, hoog + 1.4),
				_proj(b, 0, hoog + 1.4)], post)
			_vlak(v, k, i, [_proj(a - 1, 0, hoog), _proj(b + 1, 0, hoog),
				_proj(b + 1, 0, hoog + 1.4), _proj(a - 1, 0, hoog + 1.4)], latei)
		else:
			_vlak(v, k, i, [_proj(0, a, 0), _proj(-WAND_DIK, a, 0), _proj(-WAND_DIK, a, hoog),
				_proj(0, a, hoog)], negge)
			_vlak_kl(v, k, i, [_proj(0, a, hoog), _proj(0, b, hoog), _proj(0, b, hoog - band),
				_proj(0, a, hoog - band)], [boven, boven, onder, onder])
			_vlak(v, k, i, [_proj(0, a - 1, 0), _proj(0, a, 0), _proj(0, a, hoog + 1.4),
				_proj(0, a - 1, hoog + 1.4)], post)
			_vlak(v, k, i, [_proj(0, b, 0), _proj(0, b + 1, 0), _proj(0, b + 1, hoog + 1.4),
				_proj(0, b, hoog + 1.4)], post)
			_vlak(v, k, i, [_proj(0, a - 1, hoog), _proj(0, b + 1, hoog),
				_proj(0, b + 1, hoog + 1.4), _proj(0, a - 1, hoog + 1.4)], latei)
			# the kas's glass door slides away: no leaf folded against the wall
			if in_gevel and not glas:
				_deurblad(b + 1.0, b + 1.0 + (b - a) - 0.5, hoog, v, k, i)

## The open leaf of the back door, folded flat against the facade on x = 0
## beyond the opening (z from `z0` to `z1`): its face, the edge and top that
## show, a panel, a window with a cross and a knob.
func _deurblad(z0: float, z1: float, hoog: float, v: PackedVector2Array,
		k: PackedColorArray, i: PackedInt32Array) -> void:
	var dik := 1.2
	var y0 := 0.4
	_vlak(v, k, i, [_proj(dik, z0, y0), _proj(dik, z1, y0), _proj(dik, z1, hoog),
		_proj(dik, z0, hoog)], DEURBLAD)
	_vlak(v, k, i, [_proj(0, z1, y0), _proj(dik, z1, y0), _proj(dik, z1, hoog),
		_proj(0, z1, hoog)], DEURBLAD_D)
	_vlak(v, k, i, [_proj(0, z0, hoog), _proj(0, z1, hoog), _proj(dik, z1, hoog),
		_proj(dik, z0, hoog)], DEURBLAD.lightened(0.15))
	var p0 := z0 + 1.6
	var p1 := z1 - 1.6
	_vlak(v, k, i, [_proj(dik, p0, 2.5), _proj(dik, p1, 2.5), _proj(dik, p1, 11.0),
		_proj(dik, p0, 11.0)], DEURBLAD_D)
	var r0 := 14.0
	var r1 := hoog - 2.5
	_vlak(v, k, i, [_proj(dik, p0, r0), _proj(dik, p1, r0), _proj(dik, p1, r1),
		_proj(dik, p0, r1)], DEURBLAD_RUIT)
	var zm := (p0 + p1) * 0.5
	var ym := (r0 + r1) * 0.5
	_vlak(v, k, i, [_proj(dik, zm - 0.5, r0), _proj(dik, zm + 0.5, r0), _proj(dik, zm + 0.5, r1),
		_proj(dik, zm - 0.5, r1)], DEURBLAD)
	_vlak(v, k, i, [_proj(dik, p0, ym - 0.5), _proj(dik, p1, ym - 0.5), _proj(dik, p1, ym + 0.5),
		_proj(dik, p0, ym + 0.5)], DEURBLAD)
	_vlak(v, k, i, [_proj(dik, z1 - 2.4, 12.0), _proj(dik, z1 - 1.2, 12.0),
		_proj(dik, z1 - 1.2, 13.2), _proj(dik, z1 - 2.4, 13.2)], DEURKNOP)

## The lift in its wall (`Kamer.lift`): the open cabin, the steel frame, the
## doors pushed aside, the floor lights over it and the call plate beside it.
## It is as tall as a door (`Rooms.deur_hoog`), so the door sign rule and
## `World.vlak_van_lift` measure the same box (the opening; the lights over the
## lintel are not in it).
func _lift(r: Rooms.Kamer, v: PackedVector2Array, k: PackedColorArray,
		i: PackedInt32Array) -> void:
	if r.lift.is_empty():
		return
	var dr: Dictionary = r.lift
	var langs_z := str(dr.get("wand", "z")) == "z"
	var hoog := float(Rooms.deur_hoog(r, dr))
	var a := float(dr["at"])
	var b := a + float(dr["breed"])
	# a point in the wall: `t` along it, `diep` behind it, `y` up
	var pw := func(t: float, diep: float, y: float) -> Vector2:
		return _proj(t, -diep, y) if langs_z else _proj(-diep, t, y)
	# the cabin's back wall fills the opening, warm under its light
	_vlak_kl(v, k, i, [pw.call(a, 0.0, 0.0), pw.call(b, 0.0, 0.0), pw.call(b, 0.0, hoog),
		pw.call(a, 0.0, hoog)], [LIFT_KOOI, LIFT_KOOI, LIFT_KOOI_LICHT, LIFT_KOOI_LICHT])
	# ... and its floor, as far as the opening shows it
	var vloer: Array = [Vector2(a - hoog, -LIFT_DIEP), Vector2(b, -LIFT_DIEP), Vector2(b, 0),
		Vector2(a - hoog, 0)] if langs_z else [Vector2(-LIFT_DIEP, a - hoog),
		Vector2(0, a - hoog), Vector2(0, b), Vector2(-LIFT_DIEP, b)]
	var zicht := doorkijk_zicht({"at": a, "breed": b - a, "wand": dr["wand"]}, hoog)
	_veelhoek(v, k, i, _knip(vloer, zicht), LIFT_VLOER)
	# the jamb that faces the viewer, in steel
	_vlak(v, k, i, [pw.call(a, 0.0, 0.0), pw.call(a, WAND_DIK, 0.0), pw.call(a, WAND_DIK, hoog),
		pw.call(a, 0.0, hoog)], LIFT_STAAL_D)
	# the two sliding doors, pushed aside to the edges of the opening
	for kant: Array in [[a, a + LIFT_DEURBREED], [b - LIFT_DEURBREED, b]]:
		var d0: float = kant[0]
		var d1: float = kant[1]
		_vlak(v, k, i, [pw.call(d0, 0.3, 0.0), pw.call(d1, 0.3, 0.0), pw.call(d1, 0.3, hoog),
			pw.call(d0, 0.3, hoog)], LIFT_DEUR)
		var naad := d1 - 0.4 if d0 == a else d0
		_vlak(v, k, i, [pw.call(naad, 0.2, 0.0), pw.call(naad + 0.4, 0.2, 0.0),
			pw.call(naad + 0.4, 0.2, hoog), pw.call(naad, 0.2, hoog)], LIFT_DEUR_D)
	# the steel frame: two posts and the lintel
	var top := hoog + 1.6
	_vlak(v, k, i, [pw.call(a - 1.4, 0.0, 0.0), pw.call(a, 0.0, 0.0), pw.call(a, 0.0, top),
		pw.call(a - 1.4, 0.0, top)], LIFT_STAAL)
	_vlak(v, k, i, [pw.call(b, 0.0, 0.0), pw.call(b + 1.4, 0.0, 0.0), pw.call(b + 1.4, 0.0, top),
		pw.call(b, 0.0, top)], LIFT_STAAL)
	_vlak(v, k, i, [pw.call(a - 1.4, 0.0, hoog), pw.call(b + 1.4, 0.0, hoog),
		pw.call(b + 1.4, 0.0, top), pw.call(a - 1.4, 0.0, top)], LIFT_STAAL)
	# the floor lights: one per floor, the lowest floor on the left of the row
	# as the child looks at it, this floor lit
	var etages := Rooms.etages()
	etages.reverse()
	var y0 := hoog + LIFT_LAMPEN_OP
	var y1 := y0 + LIFT_LAMPEN_HOOG
	_vlak(v, k, i, [pw.call(a - 1.0, 0.0, y0), pw.call(b + 1.0, 0.0, y0),
		pw.call(b + 1.0, 0.0, y1), pw.call(a - 1.0, 0.0, y1)], LIFT_PANEEL)
	var n := etages.size()
	var stap := (b - a) / float(maxi(1, n))
	for j in n:
		# the x wall runs from right to left on screen: count from its far end
		var t0 := a + stap * (float(j) + 0.25) if langs_z else b - stap * (float(j) + 0.75)
		var t1 := t0 + stap * 0.5
		var aan: bool = etages[j] == r.etage
		_vlak(v, k, i, [pw.call(t0, -0.1, y0 + 1.2), pw.call(t1, -0.1, y0 + 1.2),
			pw.call(t1, -0.1, y1 - 1.2), pw.call(t0, -0.1, y1 - 1.2)],
			LIFT_LAMP if aan else LIFT_LAMP_UIT)
	# the call plate beside the frame, on the side the room opens to, with
	# its up and down button
	var c0 := b + 2.6 if langs_z else a - 5.0
	var c1 := c0 + 2.4
	_vlak(v, k, i, [pw.call(c0, 0.0, 10.0), pw.call(c1, 0.0, 10.0), pw.call(c1, 0.0, 16.0),
		pw.call(c0, 0.0, 16.0)], LIFT_STAAL_D)
	var cm := (c0 + c1) * 0.5
	_vlak(v, k, i, [pw.call(cm - 0.7, -0.1, 13.4), pw.call(cm + 0.7, -0.1, 13.4),
		pw.call(cm, -0.1, 14.9), pw.call(cm, -0.1, 14.9)], LIFT_LAMP)
	_vlak(v, k, i, [pw.call(cm, -0.1, 11.1), pw.call(cm, -0.1, 11.1),
		pw.call(cm + 0.7, -0.1, 12.6), pw.call(cm - 0.7, -0.1, 12.6)], LIFT_LAMP_UIT)

## What a door lets you see: the floor of the room behind it, in that room's own
## 4x4 tiles (`Rooms.vloer_kleur`), clipped to exactly the floor the opening
## shows, plus the threshold inside the wall.  A little darker when the room is
## indoors, a little brighter when it is outside.
##
## Seen along (−1, −1, −1), a floor point (x, z) behind the z wall shows
## through the opening when its line of sight crosses the wall inside [a, b]
## (a ≤ x − z ≤ b) and below the lintel (−z ≤ hoog); the x wall is the same with
## x and z swapped.  The rooms do not really lie behind each other's walls, so
## the view is centred on the room's own `kijk` point (its middle by default):
## a glimpse of the heart of the room, never of the patch behind its door.
func _doorkijk(dr: Dictionary, doel: Rooms.Kamer, hoog: float, van_buiten: bool,
		v: PackedVector2Array, k: PackedColorArray, i: PackedInt32Array) -> void:
	var a: float = dr["at"]
	var b: float = a + float(dr["breed"])
	if doel == null:
		if str(dr["wand"]) == "z":
			_vlak(v, k, i, [_proj(a, 0, 0), _proj(b, 0, 0), _proj(b, 0, hoog), _proj(a, 0, hoog)], GAT)
		else:
			_vlak(v, k, i, [_proj(0, a, 0), _proj(0, b, 0), _proj(0, b, hoog), _proj(0, a, hoog)], GAT)
		return
	for tegel in doorkijk_tegels(dr, doel, hoog):
		var kl: Color = tegel["kl"]
		if doel.erf:
			kl = kl.lerp(DAG, DAG_LICHT)
		else:
			# a glass house is as light inside as the lawn it stands on
			var diep := BUITEN_IN_DIEP if van_buiten and not doel.glas else BINNEN_DIEP
			kl = kl.lerp(BINNEN_SCHADUW, diep)
		_veelhoek(v, k, i, tegel["p"], kl)
	var drempel: Array = [Vector2(a, -WAND_DIK), Vector2(b, -WAND_DIK), Vector2(b, 0),
		Vector2(a, 0)] if str(dr["wand"]) == "z" \
		else [Vector2(-WAND_DIK, a), Vector2(0, a), Vector2(0, b), Vector2(-WAND_DIK, b)]
	_veelhoek(v, k, i, _knip(drempel, doorkijk_zicht(dr, hoog)), DREMPEL)

## The half-planes n · (x, z) <= n.z that bound the floor a door opening shows.
static func doorkijk_zicht(dr: Dictionary, hoog: float) -> Array:
	var a: float = dr["at"]
	var b: float = a + float(dr["breed"])
	if str(dr["wand"]) == "z":
		return [Vector3(0, 1, 0), Vector3(0, -1, hoog), Vector3(-1, 1, -a), Vector3(1, -1, b)]
	return [Vector3(1, 0, 0), Vector3(-1, 0, hoog), Vector3(1, -1, -a), Vector3(-1, 1, b)]

## The floor tiles a door opening shows, before any light is put on them:
## `[{p: [floor points (x, z)], kl: the colour of that tile in the room behind}]`.
## Pure, so `tests/test_rooms.gd` walks every door of the hotel with it.
static func doorkijk_tegels(dr: Dictionary, doel: Rooms.Kamer, hoog: float) -> Array:
	var uit: Array = []
	var a: float = dr["at"]
	var b: float = a + float(dr["breed"])
	var langs_z := str(dr["wand"]) == "z"
	var zicht := doorkijk_zicht(dr, hoog)
	var kijk: Vector2 = doel.kijk if doel.kijk.x >= 0.0 else Vector2(doel.w * 0.5, doel.d * 0.5)
	var mid := Vector2((a + b - hoog) * 0.5, -hoog * 0.5) if langs_z \
		else Vector2(-hoog * 0.5, (a + b - hoog) * 0.5)
	var ox := int(round((kijk.x - mid.x) / 4.0)) * 4
	var oz := int(round((kijk.y - mid.y) / 4.0)) * 4
	var x0 := int(floor((a - hoog) / 4.0)) * 4 if langs_z else int(floor(-hoog / 4.0)) * 4
	var x1 := int(ceil(b)) if langs_z else 0
	var z0 := int(floor(-hoog / 4.0)) * 4 if langs_z else int(floor((a - hoog) / 4.0)) * 4
	var z1 := 0 if langs_z else int(ceil(b))
	var tx := x0
	while tx < x1:
		var tz := z0
		while tz < z1:
			var p := _knip([Vector2(tx, tz), Vector2(tx + 4, tz), Vector2(tx + 4, tz + 4),
				Vector2(tx, tz + 4)], zicht)
			if p.size() >= 3:
				uit.append({"p": p, "kl": Rooms.vloer_kleur(doel, tx + ox, tz + oz)})
			tz += 4
		tx += 4
	return uit

## The hotel's back wall on the lawn (`Kamer.gevel`, the garden, owner
## 2026-09-23): plaster on a plinth, a band in the shadow of the eaves, the
## kitchen door cut out of it, a strip of shadow on the paving at its foot, and
## a tiled roof that runs back and up out of the picture.  The wall starts just
## behind the garden's back corner and runs on past the front edge, so no end
## of the building is ever in view.  Only a wall on x = 0 exists (the garden).
func _gevel(r: Rooms.Kamer, v: PackedVector2Array, k: PackedColorArray,
		i: PackedInt32Array) -> void:
	var g: Dictionary = r.gevel
	if str(g.get("wand", "")) != "x":
		return
	var h0 := float(g.get("hoog", 30))
	var z0 := -2.0 * WAND_DIK
	var z1 := GEVEL_EIND
	# the ground floor, then `etages` floors over it; the roof sits on the top
	var h := h0 + GEVEL_ETAGE * float(int(g.get("etages", 0)))
	_vlak(v, k, i, [_proj(0, z0, 0), _proj(0, z1, 0), _proj(0, z1, h), _proj(0, z0, h)], GEVEL)
	_vlak(v, k, i, [_proj(0, z0, 0), _proj(0, z1, 0), _proj(0, z1, 3), _proj(0, z0, 3)],
		GEVEL_PLINT)
	var band := h0
	while band <= h + 0.1:
		_vlak(v, k, i, [_proj(0, z0, band - 3), _proj(0, z1, band - 3), _proj(0, z1, band),
			_proj(0, z0, band)], GEVEL_BAND)
		if band + GEVEL_RAAM_ONDER + GEVEL_RAAM_HOOG < h:
			_gevelramen(band, z0, z1, v, k, i)
		band += GEVEL_ETAGE
	_vlak(v, k, i, [_proj(0, z0), _proj(0, z1), _proj(SCHADUW_BREED, z1),
		_proj(SCHADUW_BREED, z0)], WAND_SCHADUW)
	# the roof: 4-voxel rows at 45 degrees, from eaves that stick out 3 voxels
	# over the wall, back and up until the picture ends
	var x := float(WAND_DIK)
	var y := h
	for rij in DAK_RIJEN:
		_vlak(v, k, i, [_proj(x, z0, y), _proj(x, z1, y), _proj(x - 4, z1, y + 4),
			_proj(x - 4, z0, y + 4)], DAK if rij % 2 == 0 else DAK_D)
		x -= 4.0
		y += 4.0
	# the fascia along the eaves
	_vlak(v, k, i, [_proj(WAND_DIK, z0, h - 1.5), _proj(WAND_DIK, z1, h - 1.5),
		_proj(WAND_DIK, z1, h), _proj(WAND_DIK, z0, h)], DAK_GOOT)
	_deuren(r, v, k, i, "x")

## One row of windows along the facade on x = 0, over the floor band at `band`:
## a white frame, sky in the panes, a cross of glazing bars and a sill.
func _gevelramen(band: float, z0: float, z1: float, v: PackedVector2Array,
		k: PackedColorArray, i: PackedInt32Array) -> void:
	var y0 := band + GEVEL_RAAM_ONDER
	var y1 := y0 + GEVEL_RAAM_HOOG
	var z := z0 + 8.0
	while z + GEVEL_RAAM_BREED < z1:
		var a := z
		var b := z + GEVEL_RAAM_BREED
		_vlak(v, k, i, [_proj(0.1, a - 1, y0 - 1), _proj(0.1, b + 1, y0 - 1),
			_proj(0.1, b + 1, y1 + 1), _proj(0.1, a - 1, y1 + 1)], KOZIJN_WIT)
		_vlak_kl(v, k, i, [_proj(0.2, a, y0), _proj(0.2, b, y0), _proj(0.2, b, y1),
			_proj(0.2, a, y1)], [GEVEL_RUIT_D, GEVEL_RUIT_D, GEVEL_RUIT, GEVEL_RUIT])
		var zm := (a + b) * 0.5
		var ym := (y0 + y1) * 0.5
		_vlak(v, k, i, [_proj(0.3, zm - 0.5, y0), _proj(0.3, zm + 0.5, y0),
			_proj(0.3, zm + 0.5, y1), _proj(0.3, zm - 0.5, y1)], KOZIJN_WIT)
		_vlak(v, k, i, [_proj(0.3, a, ym - 0.5), _proj(0.3, b, ym - 0.5),
			_proj(0.3, b, ym + 0.5), _proj(0.3, a, ym + 0.5)], KOZIJN_WIT)
		_vlak(v, k, i, [_proj(0.1, a - 1.5, y0 - 1.6), _proj(0.1, b + 1.5, y0 - 1.6),
			_proj(1.2, b + 1.5, y0 - 1.0), _proj(1.2, a - 1.5, y0 - 1.0)], KOZIJN_WIT_D)
		z += GEVEL_RAAM_STAP

## A quad with a colour per corner (the lintel's fading shadow).
func _vlak_kl(v: PackedVector2Array, k: PackedColorArray, i: PackedInt32Array,
		p: Array, kl: Array) -> void:
	var n := v.size()
	for j in 4:
		v.append(p[j])
		k.append(kl[j])
	i.append_array([n, n + 1, n + 2, n, n + 2, n + 3])

## A convex polygon of FLOOR points (x, z), projected and fanned into triangles.
func _veelhoek(v: PackedVector2Array, k: PackedColorArray, i: PackedInt32Array,
		p: Array, kl: Color) -> void:
	if p.size() < 3:
		return
	var n := v.size()
	for q in p:
		v.append(_proj(q.x, q.y))
		k.append(kl)
	for j in range(1, p.size() - 1):
		i.append_array([n, n + j, n + j + 1])

## Sutherland–Hodgman: the part of a convex polygon (floor points) where
## n.x · x + n.y · z <= n.z for every half-plane n.
static func _knip(p: Array, vlakken: Array) -> Array:
	var uit: Array = p
	for h in vlakken:
		if uit.size() < 3:
			return []
		var nieuw: Array = []
		for j in uit.size():
			var s: Vector2 = uit[j]
			var e: Vector2 = uit[(j + 1) % uit.size()]
			var ds: float = h.x * s.x + h.y * s.y - h.z
			var de: float = h.x * e.x + h.y * e.y - h.z
			if ds <= 0.0:
				nieuw.append(s)
			if (ds < 0.0 and de > 0.0) or (ds > 0.0 and de < 0.0):
				nieuw.append(s.lerp(e, ds / (ds - de)))
		uit = nieuw
	return uit

## The pixel style's outline round the room (docs/ART-STIJL.md): one voxel-px
## of dark under the two front edges of the floor, over the back edge of each
## wall's top cap and down the two open ends of the walls — the same ring a
## plate gets, so the room reads as one more object.
func _randen(r: Rooms.Kamer, v: PackedVector2Array, k: PackedColorArray,
		i: PackedInt32Array) -> void:
	var een := Vector2(0, 1)
	var a := _proj(r.w, 0)
	var b := _proj(r.w, r.d)
	var c := _proj(0, r.d)
	_vlak(v, k, i, [a, b, b + een, a + een], RAND_VLOER)
	_vlak(v, k, i, [c, b, b + een, c + een], RAND_VLOER)
	if r.wand <= 0:
		return
	var h := float(r.wand)
	var t := float(WAND_DIK)
	# the corner the two top caps leave open, and the open end of each wall:
	# a wall that is a plane with a cap would show its cap overhanging in the air
	_vlak(v, k, i, [_proj(-t, -t, h), _proj(0, -t, h), _proj(0, 0, h), _proj(-t, 0, h)], W_TOP)
	_vlak(v, k, i, [_proj(r.w, -t, 0), _proj(r.w, 0, 0), _proj(r.w, 0, h), _proj(r.w, -t, h)],
		W_R.darkened(0.06))
	_vlak(v, k, i, [_proj(-t, r.d, 0), _proj(0, r.d, 0), _proj(0, r.d, h), _proj(-t, r.d, h)],
		W_L.darkened(0.06))
	# the ring: over the back edges of the caps, down the two ends, under their feet
	var p0 := _proj(-t, -t, h)
	var p1 := _proj(r.w, -t, h)
	var p2 := _proj(-t, r.d, h)
	_vlak(v, k, i, [p0 - een, p1 - een, p1, p0], RAND_WAND)
	_vlak(v, k, i, [p0 - een, p2 - een, p2, p0], RAND_WAND)
	var e0 := _proj(r.w, -t, 0)
	_vlak(v, k, i, [Vector2(p1.x, p1.y), Vector2(p1.x + 1, p1.y), Vector2(e0.x + 1, e0.y + 1),
		Vector2(e0.x, e0.y + 1)], RAND_WAND)
	_vlak(v, k, i, [e0, a, a + een, e0 + een], RAND_WAND)
	var f0 := _proj(-t, r.d, 0)
	_vlak(v, k, i, [Vector2(p2.x - 1, p2.y), Vector2(p2.x, p2.y), Vector2(f0.x, f0.y + 1),
		Vector2(f0.x - 1, f0.y + 1)], RAND_WAND)
	_vlak(v, k, i, [f0, c, c + een, f0 + een], RAND_WAND)

## Fill the mesh's triangles one pixel per voxel-px (pixel centres, painter
## order = index order, the same order `draw_mesh` uses), each row span in the
## colour the vertex colours give at its middle.  Translucent spans (the wall
## shadow, the lintel's fading shade) are blended; opaque ones are plain fills.
func _rasteriseer(v: PackedVector2Array, k: PackedColorArray, i: PackedInt32Array) -> void:
	if i.is_empty():
		return
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for p in v:
		lo = Vector2(minf(lo.x, p.x), minf(lo.y, p.y))
		hi = Vector2(maxf(hi.x, p.x), maxf(hi.y, p.y))
	var x0 := int(floor(lo.x))
	var y0 := int(floor(lo.y))
	var bw := int(ceil(hi.x)) - x0 + 1
	var bh := int(ceil(hi.y)) - y0 + 1
	if bw <= 0 or bh <= 0 or bw * bh > 8_000_000:
		return
	var img := Image.create_empty(bw, bh, false, Image.FORMAT_RGBA8)
	var strook := {}     # translucent colour -> a bw x 1 strip of it, for blend_rect
	var t := 0
	while t + 2 < i.size():
		var a := v[i[t]] - Vector2(x0, y0)
		var b := v[i[t + 1]] - Vector2(x0, y0)
		var c := v[i[t + 2]] - Vector2(x0, y0)
		var ka := k[i[t]]
		var kb := k[i[t + 1]]
		var kc := k[i[t + 2]]
		t += 3
		var ymin := maxi(0, int(ceil(minf(a.y, minf(b.y, c.y)) - 0.5)))
		var ymax := mini(bh - 1, int(ceil(maxf(a.y, maxf(b.y, c.y)) - 0.5)) - 1)
		var opp := (b.x - a.x) * (c.y - a.y) - (c.x - a.x) * (b.y - a.y)
		if absf(opp) < 0.000001:
			continue
		var effen := ka == kb and kb == kc
		for y in range(ymin, ymax + 1):
			var my := y + 0.5
			var l := INF
			var rr := -INF
			for e in [[a, b], [b, c], [c, a]]:
				var p: Vector2 = e[0]
				var q: Vector2 = e[1]
				if (p.y <= my and q.y > my) or (q.y <= my and p.y > my):
					var sx := p.x + (q.x - p.x) * (my - p.y) / (q.y - p.y)
					l = minf(l, sx)
					rr = maxf(rr, sx)
			if l > rr:
				continue
			var xs := maxi(0, int(ceil(l - 0.5)))
			var xe := mini(bw, int(ceil(rr - 0.5)))
			if xe <= xs:
				continue
			var kl := ka
			if not effen:
				var m := Vector2((xs + xe) * 0.5, my)
				var w1 := ((b.x - m.x) * (c.y - m.y) - (c.x - m.x) * (b.y - m.y)) / opp
				var w2 := ((c.x - m.x) * (a.y - m.y) - (a.x - m.x) * (c.y - m.y)) / opp
				kl = ka * w1 + kb * w2 + kc * (1.0 - w1 - w2)
			if kl.a >= 0.995:
				img.fill_rect(Rect2i(xs, y, xe - xs, 1), Color(kl, 1.0))
			elif kl.a > 0.004:
				var sl := Color(kl.r, kl.g, kl.b, snappedf(kl.a, 1.0 / 64.0))
				if not strook.has(sl):
					var s := Image.create_empty(bw, 1, false, Image.FORMAT_RGBA8)
					s.fill(sl)
					strook[sl] = s
				img.blend_rect(strook[sl], Rect2i(0, 0, xe - xs, 1), Vector2i(xs, y))
	_beeld = ImageTexture.create_from_image(img)
	_beeld_bij = Vector2(x0, y0)

## A soft radial vignette over the WHOLE view, as one stretched texture — the
## HTML paints it over the entire floor plate, which is the frame.  Anchoring
## it to the room box instead would draw a visible rectangle around the room.
func _teken_vignet(_r: Rooms.Kamer) -> void:
	if _vignet == null:
		_vignet = _maak_vignet()
	var zicht := _zicht()
	var inv := get_global_transform().affine_inverse()
	var s: float = maxf(0.001, scale.x)
	draw_texture_rect(_vignet, Rect2(inv * zicht.position, zicht.size / s), false)

func _maak_vignet() -> ImageTexture:
	var n := 48
	var img := Image.create_empty(n, n, false, Image.FORMAT_RGBA8)
	var mid := (n - 1) / 2.0
	for y in n:
		for x in n:
			var d := Vector2(x - mid, y - mid).length() / mid
			var a: float = clampf((d - 0.35) / 0.65, 0.0, 1.0) * VIGNET.a
			img.set_pixel(x, y, Color(VIGNET.r, VIGNET.g, VIGNET.b, a))
	return ImageTexture.create_from_image(img)

# ------------------------------------------------- een kamer in de open lucht

## A sky over the whole view (`Kamer.kleuren.lucht`: high, low), hung on the view
## as the night sky is: the room slides, the sky stays.
func _teken_lucht(kl: Array) -> void:
	var zicht := _zicht()
	var inv := get_global_transform().affine_inverse()
	var o: Vector2 = inv * zicht.position
	var m: Vector2 = zicht.size / maxf(0.001, scale.x)
	draw_polygon(PackedVector2Array([o, o + Vector2(m.x, 0.0), o + m, o + Vector2(0.0, m.y)]),
		PackedColorArray([kl[0], kl[0], kl[1], kl[1]]))

## An outdoor room high in the tower under a sky of its own: the floor as a
## plate with its two front edges (`kleuren.rand`), no lawn; the lift in its
## house, as on the roof.
const LUCHT_RAND := 9.0
func _luchtdek(r: Rooms.Kamer, v: PackedVector2Array, k: PackedColorArray,
		i: PackedInt32Array) -> void:
	var w := float(r.w)
	var d := float(r.d)
	var rand: Color = r.kleuren.get("rand", W_PLINT)
	_vlak(v, k, i, [_proj(0, d, 0), _proj(w, d, 0), _proj(w, d, -LUCHT_RAND),
		_proj(0, d, -LUCHT_RAND)], rand.darkened(0.12))
	_vlak(v, k, i, [_proj(w, 0, 0), _proj(w, d, 0), _proj(w, d, -LUCHT_RAND),
		_proj(w, 0, -LUCHT_RAND)], rand)
	var x := 0
	while x < r.w:
		var z := 0
		while z < r.d:
			var x1 := mini(x + 4, r.w)
			var z1 := mini(z + 4, r.d)
			_vlak(v, k, i, [_proj(x, z), _proj(x1, z), _proj(x1, z1), _proj(x, z1)],
				Rooms.vloer_kleur(r, x, z))
			z += 4
		x += 4
	if r.wand > 0 and r.kleuren.has("wand"):
		_wanden(r, v, k, i)
	elif not r.lift.is_empty():
		var van := k.size()
		_lifthuis(r.lift, v, k, i)
		# the lift house of the roof wears the night: here it stands in daylight
		for j in range(van, k.size()):
			k[j] = Color(k[j].lightened(0.28), k[j].a)
		_lift(r, v, k, i)

# --------------------------------------------------- het dak onder de sterren

## The night sky over the WHOLE view (`Kamer.nacht`), under the mesh: dark blue
## going a little lighter towards the bottom, pinpoint stars, a few that
## sparkle, and a crescent moon with a soft glow.  It hangs on the view, not on
## the room — the sky is far away: the room slides, the sky stays.
func _teken_nachtlucht() -> void:
	var zicht := _zicht()
	var inv := get_global_transform().affine_inverse()
	var s: float = maxf(0.001, scale.x)
	var o: Vector2 = inv * zicht.position
	var m: Vector2 = zicht.size / s
	draw_polygon(PackedVector2Array([o, o + Vector2(m.x, 0.0), o + m, o + Vector2(0.0, m.y)]),
		PackedColorArray([NACHT_HOOG, NACHT_HOOG, NACHT_LAAG, NACHT_LAAG]))
	for st in nachtsterren():
		var ster: Vector3 = st
		var p: Vector2 = o + Vector2(ster.x * m.x, ster.y * m.y)
		var h: float = ster.z
		if h >= 1.2:
			# a big one sparkles: two thin diamonds across each other
			draw_colored_polygon(PackedVector2Array([p + Vector2(0.0, -h * 2.2),
				p + Vector2(h * 0.4, 0.0), p + Vector2(0.0, h * 2.2), p + Vector2(-h * 0.4, 0.0)]),
				NACHT_STER_GEEL)
			draw_colored_polygon(PackedVector2Array([p + Vector2(-h * 2.2, 0.0),
				p + Vector2(0.0, -h * 0.4), p + Vector2(h * 2.2, 0.0), p + Vector2(0.0, h * 0.4)]),
				NACHT_STER_GEEL)
		else:
			draw_rect(Rect2(p - Vector2(h, h) * 0.5, Vector2(h, h)),
				Color(NACHT_STER, 0.5 + 0.5 * h / 1.2))
	var mc: Vector2 = o + Vector2(MAAN.x * m.x, MAAN.y * m.y)
	var mr: float = MAAN.z
	for j in 3:
		draw_circle(mc, mr * (1.5 + 0.4 * float(j)), Color(NACHT_MAAN, 0.06))
	draw_circle(mc, mr, NACHT_MAAN)
	# the crescent: the sky's own colour takes a bite out of the full moon
	draw_circle(mc + Vector2(mr * 0.45, -mr * 0.25), mr * 0.82, NACHT_HOOG.lerp(NACHT_LAAG, MAAN.y))

## The stars of the night sky as (x, y) fractions of the view and a size in
## voxel-px, from a fixed seed: more of them high up, a few big ones.
func nachtsterren() -> Array:
	if not _sterren.is_empty():
		return _sterren
	var rng := RandomNumberGenerator.new()
	rng.seed = NACHT_ZAAD
	for j in NACHT_STERREN:
		var x := rng.randf()
		var y := pow(rng.randf(), 1.5) * 0.92
		var groot := rng.randf() < 0.09
		_sterren.append(Vector3(x, y, rng.randf_range(1.25, 1.6) if groot else rng.randf_range(0.5, 1.0)))
	return _sterren

## The colour `kl` in the night: `f` of the night's blue over it, its alpha kept.
static func _nacht(kl: Color, f: float) -> Color:
	return Color(kl.lerp(NACHT_BLAUW, f), kl.a)

## The roof terrace (`Kamer.nacht`), drawn instead of a lawn or two walls: the
## tower's outer walls under the deck with lit windows, the plank deck with a
## stone edge on its two front sides, the railing along the two back edges (the
## sky shows through it), a lift house round the lift every floor has (`_lift`),
## and strings of lights from the lift house to the corners.  The sky itself is not in the mesh (`_teken_nachtlucht`).
func _nachtdak(r: Rooms.Kamer, v: PackedVector2Array, k: PackedColorArray,
		i: PackedInt32Array) -> void:
	var w := float(r.w)
	var d := float(r.d)
	_nacht_toren(r, v, k, i)
	var x := 0
	while x < r.w:
		var z := 0
		while z < r.d:
			var x1 := mini(x + 4, r.w)
			var z1 := mini(z + 4, r.d)
			_vlak(v, k, i, [_proj(x, z), _proj(x1, z), _proj(x1, z1), _proj(x, z1)],
				_nacht(Rooms.vloer_kleur(r, x, z), NACHT_DEK))
			z += 4
		x += 4
	# the low stone edge on the two front sides of the deck: its face and its top
	var rand := _nacht(NACHT_RAND, NACHT_DEK)
	var rand_d := rand.darkened(0.12)
	_vlak(v, k, i, [_proj(0, d, 0), _proj(w, d, 0), _proj(w, d, 1.5), _proj(0, d, 1.5)], rand_d)
	_vlak(v, k, i, [_proj(w, 0, 0), _proj(w, d, 0), _proj(w, d, 1.5), _proj(w, 0, 1.5)], rand)
	_vlak(v, k, i, [_proj(0, d - 1.5, 1.5), _proj(w, d - 1.5, 1.5), _proj(w, d, 1.5),
		_proj(0, d, 1.5)], rand.lightened(0.1))
	_vlak(v, k, i, [_proj(w - 1.5, 0, 1.5), _proj(w, 0, 1.5), _proj(w, d, 1.5),
		_proj(w - 1.5, d, 1.5)], rand.lightened(0.1))
	# the railing on the two back edges, open where the lift house stands
	var open_z: Array = []
	var open_x: Array = []
	var dr: Dictionary = r.lift
	if not dr.is_empty():
		var span := Vector2(float(dr["at"]) - LIFTHUIS_RAND,
			float(dr["at"]) + float(dr["breed"]) + LIFTHUIS_RAND)
		if str(dr.get("wand", "z")) == "z":
			open_z.append(span)
		else:
			open_x.append(span)
	# a gate in the railing to the next roof (2026-12-31, the fair)
	for gat in r.deuren:
		var g := Vector2(float(gat["at"]) - 1.0, float(gat["at"]) + float(gat["breed"]) + 1.0)
		if str(gat.get("wand", "z")) == "z":
			open_z.append(g)
		else:
			open_x.append(g)
	_reling(w, true, open_z, v, k, i)
	_reling(d, false, open_x, v, k, i)
	for gat in r.deuren:
		_dakpoort(gat, v, k, i)
	if not dr.is_empty():
		_lifthuis(dr, v, k, i)
	var van := k.size()
	_lift(r, v, k, i)
	for j in range(van, k.size()):
		k[j] = _nacht(k[j], NACHT_HUIS * 0.6)
	# the strings of lights: from the lift house's top corners down to the
	# corners of the railing, and one along the left railing
	var paal := RELING_HOOG
	if not dr.is_empty() and str(dr.get("wand", "z")) == "z":
		var a := float(dr["at"]) - LIFTHUIS_RAND
		var b := float(dr["at"]) + float(dr["breed"]) + LIFTHUIS_RAND
		var top := LIFTHUIS_HOOG - 3.0
		_lampjes(Vector3(a, top, 0.0), Vector3(0.5, paal, 0.0), 5.0, v, k, i)
		_lampjes(Vector3(b, top, 0.0), Vector3(w - 0.5, paal, 0.0), 5.0, v, k, i)
	_lampjes(Vector3(0.0, paal, 0.5), Vector3(0.0, paal, d - 0.5), 6.0, v, k, i)

## Under the deck: the tower's two outer walls, going down into the dark, with
## a row of windows for every floor below — most of them lit — and a band of
## stone along the top.  The walls fade into the night's blue at the bottom.
func _nacht_toren(r: Rooms.Kamer, v: PackedVector2Array, k: PackedColorArray,
		i: PackedInt32Array) -> void:
	var w := float(r.w)
	var d := float(r.d)
	var diep := -TOREN_DIEP
	var a0 := _nacht(W_L, NACHT_TOREN)
	var b0 := _nacht(W_R, NACHT_TOREN)
	_vlak_kl(v, k, i, [_proj(0, d, 0), _proj(w, d, 0), _proj(w, d, diep), _proj(0, d, diep)],
		[a0, a0, NACHT_LAAG, NACHT_LAAG])
	_vlak_kl(v, k, i, [_proj(w, 0, 0), _proj(w, d, 0), _proj(w, d, diep), _proj(w, 0, diep)],
		[b0, b0, NACHT_LAAG, NACHT_LAAG])
	var rng := RandomNumberGenerator.new()
	rng.seed = NACHT_ZAAD + 7
	var etage := 0
	var y1 := -8.0
	while y1 - 12.0 > diep * 0.75:
		var y0 := y1 - 12.0
		var weg := float(etage) * 0.28
		var t := 8.0
		while t + 7.0 <= w - 4.0:
			var kl: Color = NACHT_RAAM if rng.randf() < 0.78 else NACHT_RAAM_UIT
			_vlak(v, k, i, [_proj(t, d, y1), _proj(t + 7.0, d, y1), _proj(t + 7.0, d, y0),
				_proj(t, d, y0)], kl.lerp(NACHT_LAAG, weg).darkened(0.08))
			t += 18.0
		t = 8.0
		while t + 7.0 <= d - 4.0:
			var kl: Color = NACHT_RAAM if rng.randf() < 0.78 else NACHT_RAAM_UIT
			_vlak(v, k, i, [_proj(w, t, y1), _proj(w, t + 7.0, y1), _proj(w, t + 7.0, y0),
				_proj(w, t, y0)], kl.lerp(NACHT_LAAG, weg))
			t += 18.0
		y1 -= TOREN_ETAGE
		etage += 1
	var band := _nacht(NACHT_RAND, NACHT_TOREN * 0.7)
	_vlak(v, k, i, [_proj(0, d, 0), _proj(w, d, 0), _proj(w, d, -3.0), _proj(0, d, -3.0)],
		band.darkened(0.12))
	_vlak(v, k, i, [_proj(w, 0, 0), _proj(w, d, 0), _proj(w, d, -3.0), _proj(w, 0, -3.0)], band)

## A gate in the roof's railing: two posts, a rounded lintel in the fair's colours
## and a row of lamps under it.  What lies behind it is the night.
func _dakpoort(dr: Dictionary, v: PackedVector2Array, k: PackedColorArray, i: PackedInt32Array) -> void:
	var langs_z := str(dr.get("wand", "z")) == "z"
	var a := float(dr["at"])
	var b := a + float(dr["breed"])
	var h := float(DAKPOORT_HOOG)
	var p := func(t: float, y: float) -> Vector2:
		return _proj(t, 0, y) if langs_z else _proj(0, t, y)
	for t in [a - 2.0, b]:
		_vlak(v, k, i, [p.call(t, 0.0), p.call(t + 2.0, 0.0), p.call(t + 2.0, h), p.call(t, h)], DAKPOORT_PAAL)
	var stap := (b - a + 4.0) / 6.0
	for j in 6:
		var t0 := a - 2.0 + stap * float(j)
		_vlak(v, k, i, [p.call(t0, h), p.call(t0 + stap, h), p.call(t0 + stap, h + 5.0), p.call(t0, h + 5.0)],
			DAKPOORT_KL[j % 2])
		var m := t0 + stap * 0.5
		_vlak(v, k, i, [p.call(m - 0.6, h - 1.4), p.call(m + 0.6, h - 1.4), p.call(m + 0.6, h - 0.2),
			p.call(m - 0.6, h - 0.2)], LAMPJES[j % LAMPJES.size()])

const DAKPOORT_HOOG := 24.0
const DAKPOORT_PAAL := Color("#E9DCC8")
const DAKPOORT_KL := [Color("#E0625A"), Color("#FFF3D8")]

## A railing along one back edge, `lang` voxels: along x on z = 0 (`langs_z`)
## or along z on x = 0.  A low stone curb, a post every RELING_STAP, a thin
## lower rail and a wooden handrail; open over every span in `open` (where the
## lift house stands).  Between the posts the sky shows.
func _reling(lang: float, langs_z: bool, open: Array, v: PackedVector2Array,
		k: PackedColorArray, i: PackedInt32Array) -> void:
	var p := func(t: float, y: float) -> Vector2:
		return _proj(t, 0, y) if langs_z else _proj(0, t, y)
	var stukken: Array = [Vector2(0.0, lang)]
	for o in open:
		var gat: Vector2 = o
		var rest: Array = []
		for st in stukken:
			var s: Vector2 = st
			if gat.y <= s.x or gat.x >= s.y:
				rest.append(s)
				continue
			if gat.x > s.x:
				rest.append(Vector2(s.x, gat.x))
			if gat.y < s.y:
				rest.append(Vector2(gat.y, s.y))
		stukken = rest
	var steen := _nacht(NACHT_RAND, NACHT_DEK).darkened(0.1 if langs_z else 0.0)
	var paal := RELING_PAAL
	var hout := _nacht(RELING_HOUT, NACHT_DEK * 0.5)
	for st in stukken:
		var s: Vector2 = st
		if s.y - s.x < 1.0:
			continue
		_vlak(v, k, i, [p.call(s.x, 0.0), p.call(s.y, 0.0), p.call(s.y, 2.0), p.call(s.x, 2.0)], steen)
		var t := s.x
		while t <= s.y - 1.0 + 0.01:
			_vlak(v, k, i, [p.call(t, 2.0), p.call(t + 1.0, 2.0), p.call(t + 1.0, RELING_HOOG),
				p.call(t, RELING_HOOG)], paal)
			t += RELING_STAP
		var eind := s.y - 1.0
		if fmod(eind - s.x, RELING_STAP) > 0.5:
			_vlak(v, k, i, [p.call(eind, 2.0), p.call(s.y, 2.0), p.call(s.y, RELING_HOOG),
				p.call(eind, RELING_HOOG)], paal)
		_vlak(v, k, i, [p.call(s.x, 6.0), p.call(s.y, 6.0), p.call(s.y, 6.8), p.call(s.x, 6.8)], paal)
		_vlak(v, k, i, [p.call(s.x, RELING_HOOG - 1.4), p.call(s.y, RELING_HOOG - 1.4),
			p.call(s.y, RELING_HOOG), p.call(s.x, RELING_HOOG)], hout)

## The lift house round the lift `dr` ({wand, at, breed}) on the roof: a
## plaster box LIFTHUIS_RAND wider than the opening on each side, LIFTHUIS_DIEP
## deep behind the edge and LIFTHUIS_HOOG high, with a plinth, a flat roof that
## sticks out a voxel and the shadow it throws on the deck.  Its face with the
## opening is in the line of the railing; the opening itself is `_lift`'s.
func _lifthuis(dr: Dictionary, v: PackedVector2Array, k: PackedColorArray,
		i: PackedInt32Array) -> void:
	var langs_z := str(dr.get("wand", "z")) == "z"
	var a := float(dr["at"]) - LIFTHUIS_RAND
	var b := float(dr["at"]) + float(dr["breed"]) + LIFTHUIS_RAND
	var h := LIFTHUIS_HOOG
	var t := LIFTHUIS_DIEP
	var pw := func(s: float, diep: float, y: float) -> Vector2:
		return _proj(s, -diep, y) if langs_z else _proj(-diep, s, y)
	var voor := _nacht(W_L if langs_z else W_R, NACHT_HUIS)
	var eind := _nacht(W_R if langs_z else W_L, NACHT_HUIS)
	var plint := _nacht(W_PLINT, NACHT_HUIS)
	# the end that faces the room's open side, then the face with the opening
	_vlak(v, k, i, [pw.call(b, 0.0, 0.0), pw.call(b, t, 0.0), pw.call(b, t, h), pw.call(b, 0.0, h)], eind)
	_vlak(v, k, i, [pw.call(b, 0.0, 0.0), pw.call(b, t, 0.0), pw.call(b, t, 3.0), pw.call(b, 0.0, 3.0)], plint)
	_vlak(v, k, i, [pw.call(a, 0.0, 0.0), pw.call(b, 0.0, 0.0), pw.call(b, 0.0, h), pw.call(a, 0.0, h)], voor)
	_vlak(v, k, i, [pw.call(a, 0.0, 0.0), pw.call(b, 0.0, 0.0), pw.call(b, 0.0, 3.0), pw.call(a, 0.0, 3.0)], plint)
	# the flat roof, a voxel over every side, and its edge
	var o := 1.2
	var dak := _nacht(W_TOP, NACHT_HUIS)
	var dakrand := _nacht(HOUT_D, NACHT_HUIS)
	_vlak(v, k, i, [pw.call(a - o, -o, h - 1.6), pw.call(b + o, -o, h - 1.6), pw.call(b + o, -o, h),
		pw.call(a - o, -o, h)], dakrand)
	_vlak(v, k, i, [pw.call(b + o, -o, h - 1.6), pw.call(b + o, t + o, h - 1.6), pw.call(b + o, t + o, h),
		pw.call(b + o, -o, h)], dakrand.darkened(0.1))
	_vlak(v, k, i, [pw.call(a - o, -o, h), pw.call(b + o, -o, h), pw.call(b + o, t + o, h),
		pw.call(a - o, t + o, h)], dak)
	# its shadow on the deck
	var vloer := func(s: float, z: float) -> Vector2:
		return _proj(s, z) if langs_z else _proj(z, s)
	_vlak(v, k, i, [vloer.call(a, 0.0), vloer.call(b, 0.0), vloer.call(b, SCHADUW_BREED),
		vloer.call(a, SCHADUW_BREED)], WAND_SCHADUW)

## A string of lights from `p0` to `p1` (x, y, z in voxels) that sags `zak`
## voxels in the middle: a thin dark wire and a bulb every LAMPJE_STAP, each
## bulb with a soft halo of its own colour — the lights are on.
func _lampjes(p0: Vector3, p1: Vector3, zak: float, v: PackedVector2Array,
		k: PackedColorArray, i: PackedInt32Array) -> void:
	var lang := Vector2(p1.x - p0.x, p1.z - p0.z).length()
	var n := maxi(2, int(ceil(lang / 2.0)))
	var punt := func(t: float) -> Vector2:
		var q := p0.lerp(p1, t)
		return _proj(q.x, q.z, q.y - zak * sin(PI * t))
	var vorig: Vector2 = punt.call(0.0)
	for j in range(1, n + 1):
		var nu: Vector2 = punt.call(float(j) / float(n))
		var dwars := (nu - vorig).orthogonal().normalized() * 0.35
		_vlak(v, k, i, [vorig - dwars, nu - dwars, nu + dwars, vorig + dwars], DRAAD)
		vorig = nu
	var lampen := maxi(2, int(floor(lang / LAMPJE_STAP)))
	for j in range(1, lampen):
		var t := float(j) / float(lampen)
		var m: Vector2 = punt.call(t) + Vector2(0.0, 1.6)
		var kl: Color = LAMPJES[j % LAMPJES.size()]
		_rond(v, k, i, m, 3.4, Color(kl, 0.22))
		_rond(v, k, i, m, 1.5, kl.lightened(0.25))

## A filled circle of SCREEN points (voxel-px), as a fan of `n` triangles.
func _rond(v: PackedVector2Array, k: PackedColorArray, i: PackedInt32Array, mid: Vector2,
		straal: float, kl: Color, n: int = 10) -> void:
	var b := v.size()
	v.append(mid)
	k.append(kl)
	for j in n:
		var hoek := TAU * float(j) / float(n)
		v.append(mid + Vector2(cos(hoek), sin(hoek) * 0.85) * straal)
		k.append(kl)
	for j in n:
		i.append_array([b, b + 1 + j, b + 1 + (j + 1) % n])
