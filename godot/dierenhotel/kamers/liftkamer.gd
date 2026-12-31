class_name KamerLiftkamer
extends RefCounted
## Liftkamer ⚙️ — a room of 2026-12-31 (`docs/ontwerp/tien-kamers.md`), whole in
## this file: data, models, staff, living background.  What each function is
## for: `kamers/pakket.gd`.
##
## Deep under the hotel, two floors below the lobby: here you see how the lift
## works.  Steel walls in petrol with brass in front of them, dark rock all round
## with bones in it.  What a child sees, from left to right:
##   * a glass tube on the left wall (`TUBE`) that runs on through the ceiling:
##     a little red cabin rides up in it while its counterweight comes down;
##   * the winch (`liftkamer_lier`) at the foot of that tube, its cable goes up;
##   * the lift itself, and copper pipes between it and
##   * a real old cabin in the back corner (`liftkamer_cabine`), red and brass
##     with a carpet: the thing the game `uitstap` hangs on;
##   * three brass wheels on the back wall that turn each other, a switch board
##     with blinking lamps, and the door to the aquarium;
##   * the workbench, the spare wheel and the oil drums in front.
## Everything that moves is in `achter` (behind the furniture) and in `leven`.

const ID := "liftkamer"
const NAMEN: Array[String] = ["liftkamer_cabine", "liftkamer_lier", "liftkamer_werkbank",
	"liftkamer_wiel", "liftkamer_vaten", "liftkamer_pijpen", "liftkamer_sleutel"]

const W := 104
const D := 96
const WAND := 58

const MESSING := Color("#EDB84A")
const MESSING_D := Color("#C48C2C")
const MESSING_L := Color("#FFDF8E")
const LAK := Color("#D8544B")            ## the red of the cabin
const LAK_D := Color("#B23F3B")
const LAK_L := Color("#EE7B6C")
const PANEEL := Color("#F4DDB4")         ## the light wood inside it
const PANEEL_D := Color("#E2C08C")
const TAPIJT := Color("#A8395A")
const STAAL := Color("#8F9BAE")
const STAAL_D := Color("#66718A")
const STAAL_L := Color("#C6CFDC")
const IJZER := Color("#474C61")
const GROEN := Color("#5FA88F")
const GROEN_D := Color("#468472")
const GROEN_L := Color("#86C7AE")
const GEEL := Color("#F6CB45")
const KOPER := Color("#D9875A")
const KOPER_D := Color("#B2653E")
const KOPER_L := Color("#F0AF85")
const ROOD := Color("#E0564C")

const MUUR_A := Color("#4C7D88")         ## the back wall, the darker of the two
const MUUR_Z := Color("#6799A2")
const ROTS := Color("#3B3350")
const ROTS_L := Color("#4A4163")
const ROTS_D := Color("#2E2842")
const BOT := Color("#C9BBAE")

## The glass tube on the left wall: from z0 to z1, up through the ceiling.
const TUBE := {"z0": 56.0, "z1": 72.0, "hoog": 210.0}
## The brass wheels on the back wall: [x, y, radius, teeth, colour, turns a second].
## Two that touch have radii in the ratio of their teeth and turn against each other.
const WIELEN := [
	[45.0, 36.5, 14.0, 14, 0, 0.05],
	[66.0, 45.0, 8.0, 8, 1, -0.0875],
	[27.0, 46.5, 6.0, 6, 2, -0.1167],
]

static func kamer() -> Dictionary:
	return {"id": ID, "naam": "Liftkamer", "icoon": "⚙️", "w": W, "d": D,
		"wand": WAND, "vloer": "tegel", "loop": 1.5, "etage": -2,
		"kern": [-80, 78],
		# (well past the cabin: its sign hung against the cage the game is played in, and
		# who wanted the lift tapped the game — play round, 2026-12-31)
		"lift": {"wand": "x", "at": 40, "breed": 12},
		"deuren": [{"naar": "aquarium", "wand": "z", "at": 63, "breed": 12}],
		"kleuren": {"vloer": [Color("#B9A99C"), Color("#AC9B8F")],
			"wand": [MUUR_A, Color("#5F919B"), MUUR_Z, Color("#7FB0B7")],
			"top": Color("#9CC4C6"), "plint": Color("#33505F"),
			"lucht": [Color("#241F36"), Color("#3A3150")]},
		"schilder": Callable(KamerLiftkamer, "schilder"),
		"achter": Callable(KamerLiftkamer, "achter"),
		"leven": [
			{"soort": "stoom", "x": 6.0, "z": 22.0, "y": 44.0, "elke": 26},
			{"soort": "vonk", "x": 37.0, "z": 2.0, "y": 45.0, "elke": 46, "kl": MESSING_L}],
		"mijd": [{"x0": 10, "x1": 40, "z0": 6, "z1": 32}, {"x0": 6, "x1": 24, "z0": 55, "z1": 84}],
		"decor": [
			{"n": "liftkamer_cabine", "x": 25, "z": 18},
			{"n": "liftkamer_lier", "x": 14, "z": 70},
			{"n": "liftkamer_pijpen", "x": 1, "z": 26, "ver": true},
			{"n": "liftkamer_werkbank", "x": 90, "z": 36},
			{"n": "liftkamer_wiel", "x": 40, "z": 81},
			{"n": "liftkamer_vaten", "x": 96, "z": 68}]}

static func tabel() -> Dictionary:
	var uit := {}
	for n in NAMEN:
		uit[n] = Callable(KamerLiftkamer, n.trim_prefix("liftkamer_"))
	return uit

# ---------------------------------------------------------------- de modellen

## The old cabin: its anchor under the middle, open toward +z, a cage of brass
## bars toward +x.  26 wide, 20 deep, 45 high: twice an animal.
static func cabine(_p := {}) -> Array:
	var v: Array = []
	# the plinth and the carpet
	ArtVorm.bx(v, -13, 0, 9, 26, 2, 1, LAK_D)
	ArtVorm.bx(v, 12, 0, -10, 1, 2, 19, LAK_D)
	ArtVorm.bx(v, -13, 2, -10, 26, 1, 20, MESSING_D)
	ArtVorm.verf(v, -11, 11, 2, 2, -8, 8, TAPIJT)
	ArtVorm.verf(v, -9, 9, 2, 2, -6, 6, Color("#C24E6E"))
	# the back and the far side: light panels with a dark rail
	for i in 24:
		ArtVorm.bx(v, -12 + i, 3, -10, 1, 27, 1, PANEEL_D if i % 6 == 5 else PANEEL)
	for i in 18:
		ArtVorm.bx(v, -13, 3, -9 + i, 1, 27, 1, PANEEL if i % 6 == 5 else PANEEL_D)
	ArtVorm.verf(v, -13, 11, 12, 13, -10, 8, LAK)
	# a mirror and the row of floor buttons on the back
	ArtVorm.verf(v, -8, 2, 15, 26, -10, -10, Color("#BFE3EE"))
	ArtVorm.verf(v, -6, -5, 17, 25, -10, -10, Color("#E6F6FA"))
	for i in 4:
		ArtVorm.bx(v, 6, 16 + i * 3, -9, 2, 2, 1, GEEL if i == 2 else ROOD if i == 0 else STAAL_L)
	# the corner posts and the bars toward +x
	for hoek in [[-13, -10], [11, -10], [-13, 8], [11, 8]]:
		ArtVorm.bx(v, hoek[0], 2, hoek[1], 2, 29, 2, MESSING)
	for i in 4:
		ArtVorm.bx(v, 12, 3, -6 + i * 4, 1, 27, 1, MESSING_D)
	ArtVorm.bx(v, 12, 14, -8, 1, 2, 16, MESSING)
	# half a scissor gate, pushed aside
	for i in 3:
		ArtVorm.bx(v, -10 + i * 2, 3, 8, 1, 27, 1, MESSING_D)
	# the roof: a red lid with a brass rim, a stepped dome and the eye for the cable
	ArtVorm.bx(v, -14, 31, 10, 28, 4, 1, LAK)
	ArtVorm.bx(v, 13, 31, -11, 1, 4, 21, LAK)
	ArtVorm.bx(v, -14, 35, -11, 28, 1, 22, MESSING)
	for i in 3:
		var a := 11 - i * 3
		var b := 8 - i * 2
		ArtVorm.bx(v, -a, 36 + i, -b, a * 2, 1, b * 2, LAK_L if i == 2 else LAK)
	ArtVorm.bx(v, -2, 39, -2, 4, 4, 4, MESSING_L)
	# three round lamps on the lid, over the opening
	for i in 3:
		ArtVorm.bx(v, -8 + i * 7, 32, 11, 2, 2, 1, GEEL if i != 1 else Color("#8BE08A"))
	return v

## The winch at the foot of the glass tube: a green motor and the big cable wheel,
## which stands across the wall so that its cable goes straight up.
static func lier(_p := {}) -> Array:
	var v: Array = []
	ArtVorm.bx(v, -9, 0, -15, 18, 3, 30, IJZER)
	ArtVorm.verf(v, 8, 8, 0, 2, -15, 14, GEEL)
	for i in 5:
		ArtVorm.verf(v, 8, 8, 0, 2, -13 + i * 6, -11 + i * 6, IJZER)
	# the motor: a ribbed barrel along z with a box of switches on it
	for z in range(4, 14):
		var kl := GROEN_D if z % 3 == 1 else GROEN
		for x in range(-6, 7):
			for y in range(-6, 7):
				var r2 := x * x + y * y
				if r2 <= 38 and (r2 > 22 or z == 13):
					v.append({"x": x, "y": 10 + y, "z": z, "k": kl if y < 4 else GROEN_L if z % 3 != 1 else GROEN})
	ArtVorm.bx(v, -3, 16, 6, 6, 3, 5, STAAL_D)
	ArtVorm.bx(v, 3, 17, 7, 1, 1, 1, ROOD)
	ArtVorm.bx(v, 3, 17, 9, 1, 1, 1, Color("#8BE08A"))
	# the axle on its two feet
	ArtVorm.bx(v, -2, 3, -14, 4, 11, 2, STAAL_D)
	ArtVorm.bx(v, -1, 13, -14, 3, 3, 19, STAAL_L)
	# the wheel: a rim with a groove full of cable, five spokes, in the x-y plane
	for x in range(-13, 14):
		for y in range(-13, 14):
			var r := sqrt(float(x * x + y * y))
			if r > 13.4:
				continue
			var hoek := atan2(float(y), float(x))
			var spaak := absf(sin(hoek * 2.5)) * r < 1.6
			if r < 10.0 and r > 3.5 and not spaak:
				continue
			for z in [-8, -7, -6, -5]:
				var midden: bool = z == -7 or z == -6
				if midden and r > 12.4:
					continue
				var kl := MESSING_D if midden and r > 11.0 else MESSING if r > 10.0 else LAK if r > 3.5 else MESSING_L
				v.append({"x": x, "y": 15 + y, "z": z, "k": kl})
	return v

## The workbench: a thick top on steel legs with drawers; a vice, a small wheel, a
## can of oil and a lamp on an arm over it.  Its long side along z.
static func werkbank(_p := {}) -> Array:
	var v: Array = []
	var hout := ArtDecor.HOUT
	for z in [-14, 12]:
		ArtVorm.bx(v, -6, 0, z, 2, 13, 2, STAAL_D)
		ArtVorm.bx(v, 5, 0, z, 2, 13, 2, STAAL_D)
	ArtVorm.bx(v, -5, 3, -12, 11, 1, 24, STAAL)
	ArtVorm.bx(v, -7, 13, -15, 15, 3, 30, hout)
	ArtVorm.verf(v, 7, 7, 13, 13, -15, 14, ArtDecor.HOUT_D)
	ArtVorm.verf(v, -7, 7, 13, 13, 14, 14, ArtDecor.HOUT_D)
	# the drawers
	ArtVorm.bx(v, -5, 6, -4, 12, 7, 12, LAK)
	for y in [7, 10]:
		ArtVorm.bx(v, 7, y, 0, 1, 1, 4, MESSING_L)
	ArtVorm.verf(v, 6, 6, 9, 9, -4, 7, LAK_D)
	# under it a box with bolts
	ArtVorm.bx(v, -3, 4, -11, 8, 5, 6, GEEL)
	ArtVorm.verf(v, 4, 4, 6, 6, -10, -7, IJZER)
	# the vice
	ArtVorm.bx(v, 2, 16, -13, 5, 2, 4, STAAL_D)
	ArtVorm.bx(v, 3, 18, -14, 2, 3, 6, STAAL_L)
	ArtVorm.bx(v, 6, 18, -14, 2, 3, 6, STAAL)
	# a small wheel lying on the top
	for x in range(-5, 6):
		for z in range(-5, 6):
			var r2 := x * x + z * z
			var tand := (absi(x) >= 4 and absi(z) <= 1) or (absi(z) >= 4 and absi(x) <= 1) or (absi(x) == 3 and absi(z) == 3)
			if (r2 <= 16 or tand) and r2 > 2:
				ArtVorm.bx(v, x - 1, 16, z - 2, 1, 2, 1, MESSING if (x + z) % 2 == 0 or r2 > 9 else MESSING_D)
	# the oil can with its long spout
	ArtVorm.bx(v, -4, 16, 4, 4, 4, 4, KOPER)
	ArtVorm.bx(v, -3, 20, 5, 2, 2, 2, KOPER_L)
	for i in 4:
		ArtVorm.bx(v, 0 + i, 18 + i, 5, 1, 2, 1, KOPER_D)
	# the lamp
	ArtVorm.bx(v, -5, 16, 10, 3, 1, 3, IJZER)
	ArtVorm.bx(v, -4, 17, 11, 1, 13, 1, STAAL_D)
	ArtVorm.bx(v, -4, 29, 11, 7, 1, 1, STAAL_D)
	ArtVorm.bx(v, 1, 27, 9, 5, 2, 5, GROEN)
	ArtVorm.bx(v, 2, 26, 10, 3, 1, 3, Color("#FFF2B0"))
	return v

## A spare wheel lying on two blocks, with the red tool box on it.
static func wiel(_p := {}) -> Array:
	var v: Array = []
	ArtVorm.bx(v, -8, 0, -9, 4, 2, 18, ArtDecor.HOUT_D)
	ArtVorm.bx(v, 5, 0, -9, 4, 2, 18, ArtDecor.HOUT_D)
	for x in range(-14, 15):
		for z in range(-14, 15):
			var r := sqrt(float(x * x + z * z))
			var hoek := atan2(float(z), float(x))
			if r > (14.2 if cos(hoek * 10.0) > 0.0 else 11.6):
				continue
			if r > 5.0 and r < 9.4 and absf(sin(hoek * 2.0)) * r > 2.0:
				continue
			for y in 3:
				v.append({"x": x, "y": 2 + y, "z": z, "k": KOPER if r > 9.0 else KOPER_L})
	ArtVorm.bx(v, -7, 5, -3, 14, 6, 7, ROOD)
	ArtVorm.verf(v, -7, 6, 8, 8, -3, 3, LAK_D)
	ArtVorm.bx(v, -5, 11, 0, 1, 2, 1, STAAL_D)
	ArtVorm.bx(v, 4, 11, 0, 1, 2, 1, STAAL_D)
	ArtVorm.bx(v, -5, 13, 0, 10, 1, 1, STAAL_D)
	ArtVorm.bx(v, -1, 7, 4, 2, 2, 1, MESSING_L)
	return v

## A drum of oil and a tin beside it.
static func vaten(_p := {}) -> Array:
	var v: Array = []
	for vat in [[-5, -5, 7, Color("#5B93C7"), Color("#7FB2DE")], [5, 3, 14, GEEL, Color("#FFE08A")]]:
		for y in int(vat[2]):
			for x in range(-6, 7):
				for z in range(-6, 7):
					var r2 := x * x + z * z
					if r2 > 38 or (r2 < 24 and y < int(vat[2]) - 1):
						continue
					var kl: Color = vat[3]
					if y % 7 == 5 or y == int(vat[2]) - 1:
						kl = vat[4]
					if y == int(vat[2]) - 1 and r2 < 26:
						kl = (vat[3] as Color).darkened(0.12)
					v.append({"x": int(vat[0]) + x, "y": y, "z": int(vat[1]) + z, "k": kl})
	ArtVorm.bx(v, -7, 7, -6, 3, 1, 3, IJZER)
	# a drop of oil as its label
	ArtVorm.bx(v, 11, 4, 2, 1, 4, 3, IJZER)
	ArtVorm.bx(v, 11, 8, 3, 1, 2, 1, IJZER)
	return v

## Copper pipes on the left wall (the wall is x = 0): two uprights, a cross pipe,
## a red hand wheel and a dial.  Anchor: the wall, under the middle.
static func pijpen(_p := {}) -> Array:
	var v: Array = []
	for z in [-7, 5]:
		ArtVorm.bx(v, 0, 0, z, 3, 44 if z < 0 else WAND - 2, 3, KOPER)
		ArtVorm.verf(v, 2, 2, 0, WAND, z + 1, z + 1, KOPER_L)
		for y in [6, 22, 38]:
			ArtVorm.bx(v, 0, y, z - 1, 4, 3, 5, KOPER_D)
	ArtVorm.bx(v, 0, 41, -7, 3, 3, 12, KOPER)
	ArtVorm.bx(v, 0, 15, -4, 3, 3, 9, KOPER)
	# the hand wheel in front of the cross pipe
	ArtVorm.bx(v, 3, 16, 0, 2, 1, 1, STAAL)
	for a in range(-4, 5):
		for b in range(-4, 5):
			var r2 := a * a + b * b
			if (r2 <= 18 and r2 >= 9) or a == 0 or b == 0:
				if r2 <= 18:
					v.append({"x": 5, "y": 16 + a, "z": b, "k": ROOD})
	# the dial on the left upright
	for a in range(-4, 5):
		for b in range(-4, 5):
			var r2 := a * a + b * b
			if r2 <= 18:
				v.append({"x": 4, "y": 31 + a, "z": -6 + b, "k": MESSING if r2 > 9 else ArtDecor.PAPIER})
	for i in 3:
		v.append({"x": 5, "y": 31 + i, "z": -6 - i, "k": ROOD})
	return v

## The mechanic's spanner, as tall as he is.
static func sleutel(_p := {}) -> Array:
	var v: Array = []
	ArtVorm.bx(v, -1, 4, 0, 3, 16, 2, STAAL)
	ArtVorm.verf(v, 0, 0, 5, 18, 1, 1, STAAL_L)
	for basis in [0, 18]:
		for x in range(-4, 5):
			for y in range(-4, 5):
				var r2 := x * x + y * y
				var bek: bool = absi(x) <= 1 and (y > 0 if basis == 18 else y < 0)
				if r2 <= 18 and not bek:
					ArtVorm.bx(v, x, basis + 4 + y, 0, 1, 1, 2, STAAL_L if y > 1 else STAAL)
	return v

# ------------------------------------------------------- geschilderd, een keer

static func schilder(p: VloerPenseel, _r) -> void:
	_rots(p)
	# steel plates: a seam every sixteen voxels, a light edge beside it, rivets
	for a in range(16, W, 16):
		p.op_achterwand(a, a + 0.8, 3, WAND, Color("#3F6B77"))
		p.op_achterwand(a + 0.8, a + 1.5, 3, WAND, Color("#5C8E99"))
	for a in range(16, D, 16):
		p.op_zijwand(a, a + 0.8, 3, WAND, Color("#558791"))
		p.op_zijwand(a - 0.8, a, 3, WAND, Color("#7FAFB6"))
	for a in range(4, W, 8):
		for y in [14.0, 54.0]:
			p.op_achterwand(a, a + 1.3, y, y + 1.3, Color("#7FB0B7"))
	for a in range(4, D, 8):
		for y in [14.0, 54.0]:
			p.op_zijwand(a, a + 1.3, y, y + 1.3, Color("#A5CDD0"))
	# a stripe of yellow and black round the cabin's floor and before the winch
	_waarschuw(p, 8, 41, 31, 34, true)
	_waarschuw(p, 41, 44, 4, 34, false)
	p.op_vloer(10, 41, 4, 31, Color("#8E8294"))
	p.op_vloer(12, 39, 6, 29, Color("#9C90A1"))
	# the switch board: a green box on the back wall with a dial (its lamps blink:
	# `achter`), right of the door
	p.vlak([Vector3(80, 20, 0), Vector3(96, 20, 0), Vector3(96, 46, 0), Vector3(80, 46, 0)], GROEN_D)
	p.op_achterwand(81, 95, 21, 45, GROEN)
	p.op_achterwand(82, 94, 33, 44, Color("#2F4A4B"))
	# the tube's niche in the left wall
	var z0: float = TUBE["z0"]
	var z1: float = TUBE["z1"]
	p.op_zijwand(z0 - 2, z1 + 2, 0, WAND, STAAL_D)
	p.op_zijwand(z0, z1, 0, WAND, Color("#2F3650"), Color("#3D4668"))

## Stripes across a strip of floor.
static func _waarschuw(p: VloerPenseel, x0: float, x1: float, z0: float, z1: float, langs_x: bool) -> void:
	p.op_vloer(x0, x1, z0, z1, GEEL)
	var a := x0 if langs_x else z0
	var b := x1 if langs_x else z1
	while a < b:
		var e := minf(a + 3.0, b)
		if langs_x:
			p.op_vloer(a, e, z0, z1, IJZER)
		else:
			p.op_vloer(x0, x1, a, e, IJZER)
		a += 6.0

## The rock over the walls: darker and lighter lumps, a bone, a shell, and the
## mouth of the shaft the cable goes up into, with the lit floors of the hotel.
static func _rots(p: VloerPenseel) -> void:
	for s in [[8, 74, 13, ROTS], [38, 78, 11, ROTS], [64, 70, 14, ROTS], [90, 76, 12, ROTS],
			[52, 96, 12, ROTS_D], [80, 100, 14, ROTS_D], [24, 108, 12, ROTS_D],
			[44, 72, 5, ROTS_L], [70, 82, 4, ROTS_L], [88, 88, 5, ROTS_L], [30, 90, 4, ROTS_L]]:
		p.rond(Vector3(s[0], s[1], 0), s[2], s[3], "z", 7)
	for s in [[26, 72, 11, ROTS], [48, 78, 13, ROTS], [76, 72, 14, ROTS], [90, 86, 10, ROTS],
			[34, 98, 12, ROTS_D], [68, 100, 13, ROTS_D], [36, 80, 5, ROTS_L], [78, 86, 5, ROTS_L]]:
		p.rond(Vector3(0, s[1], s[0]), s[2], s[3], "x", 7)
	# a bone on the right, a curled shell on the left
	for k in [[62, 84], [62, 88], [76, 84], [76, 88]]:
		p.rond(Vector3(k[0], k[1], 0), 2.4, BOT, "z", 8)
	p.op_achterwand(62, 76, 84.4, 87.6, BOT)
	for k in 9:
		var h := float(k) * 0.75
		var s := 1.2 + float(k) * 0.72
		p.rond(Vector3(0, 84.0 + sin(h) * s, 80.0 + cos(h) * s), 1.0 + float(k) * 0.16, BOT.darkened(0.1), "x", 8)
	# the shaft over the corner: a dark mouth between two beams, a floor every 18
	var a := func(dx: float, y: float) -> Vector3:
		return Vector3(12.0 + dx * 0.5, y, 12.0 - dx * 0.5)
	var kap: float = WAND + 1.0
	p.vlak([Vector3(0, kap, 15), Vector3(0, kap, 0), a.call(0.0, 230.0), a.call(-15.0, 230.0)], Color("#191527"))
	p.vlak([Vector3(0, kap, 0), Vector3(15, kap, 0), a.call(15.0, 230.0), a.call(0.0, 230.0)], Color("#191527"))
	for k in 9:
		var y := 80.0 + float(k) * 18.0
		p.vlak([a.call(-15.0, y), a.call(15.0, y), a.call(15.0, y + 1.6), a.call(-15.0, y + 1.6)], STAAL_D.darkened(0.35))
		for dx in [-11.0, 6.0]:
			p.vlak([a.call(dx, y + 5.0), a.call(dx + 5.0, y + 5.0), a.call(dx + 5.0, y + 13.0), a.call(dx, y + 13.0)],
				Color("#F7CF77") if (k * 2 + int(dx > 0.0)) % 3 != 1 else Color("#8A6A58"))
	for dx in [-16.5, 15.0]:
		p.vlak([a.call(dx, 66.0), a.call(dx + 1.5, 66.0), a.call(dx + 1.5, 230.0), a.call(dx, 230.0)], STAAL_D)

# --------------------------------------------------------------- wat er leeft

## Seconds for the little cabin in the tube to go up and come down again.
const RIT_S := 20.0

static func achter(laag: AchterLaag, _r, t: float) -> void:
	_buis(laag, t)
	_kabel(laag, t)
	for w in WIELEN:
		_tandwiel(laag, w, t)
	_lampen(laag, t)

## Where the little cabin is, 0 (down) … 1 (out of sight): it waits, rides up,
## waits and comes down.  At t = 0 it hangs well in view.
static func _rit(t: float) -> float:
	var f := fmod(t / RIT_S + 0.10, 1.0)
	if f < 0.4:
		return smoothstep(0.0, 1.0, f / 0.4)
	if f < 0.5:
		return 1.0
	if f < 0.9:
		return 1.0 - smoothstep(0.0, 1.0, (f - 0.5) / 0.4)
	return 0.0

static func _wv(z0: float, z1: float, y0: float, y1: float, x := 0.0) -> Array:
	return [Vector3(x, y0, z0), Vector3(x, y0, z1), Vector3(x, y1, z1), Vector3(x, y1, z0)]

static func _buis(laag: AchterLaag, t: float) -> void:
	var z0: float = TUBE["z0"]
	var z1: float = TUBE["z1"]
	var top: float = TUBE["hoog"]
	# over the wall the tube runs on by itself
	laag.vlak(_wv(z0 - 2, z1 + 2, WAND, top), STAAL_D.darkened(0.25))
	laag.vlak(_wv(z0, z1, WAND, top), Color("#343C5A"))
	for k in 8:
		var y := WAND + 8.0 + float(k) * 18.0
		laag.vlak(_wv(z0 - 3, z1 + 3, y, y + 2.0), STAAL)
	# the cabin on the left half, the counterweight on the right: when the one goes
	# up the other comes down
	var f := _rit(t)
	var yc := 26.0 + f * 100.0
	var yg := 118.0 - f * 92.0
	var m := (z0 + z1) * 0.5
	laag.lijn(Vector3(0, yc + 16, m + 4), Vector3(0, top, m + 4), STAAL_L, 0.8)
	laag.lijn(Vector3(0, yg + 10, m - 4.5), Vector3(0, top, m - 4.5), STAAL_L, 0.8)
	laag.vlak(_wv(m + 0.3, z1 - 0.6, yc, yc + 15), LAK_D)
	laag.vlak(_wv(m + 1.2, z1 - 1.5, yc + 2.5, yc + 11), Color("#FFE9A8"))
	laag.vlak(_wv(m + 0.3, z1 - 0.6, yc + 13, yc + 16), MESSING)
	laag.vlak(_wv(z0 + 0.8, m - 1.4, yg, yg + 9), IJZER)
	laag.vlak(_wv(z0 + 0.8, m - 1.4, yg + 3, yg + 5), GEEL)
	# somebody small rides along: two ears and two eyes in the window
	laag.vlak(_wv(m + 2.4, m + 5.6, yc + 2.5, yc + 7), ArtPersoneel.WIT)
	laag.vlak(_wv(m + 2.4, m + 3.4, yc + 7, yc + 10), ArtPersoneel.WIT)
	laag.vlak(_wv(m + 4.6, m + 5.6, yc + 7, yc + 10), ArtPersoneel.WIT)
	laag.vlak(_wv(m + 2.9, m + 3.5, yc + 4.6, yc + 5.6), IJZER)
	laag.vlak(_wv(m + 4.5, m + 5.1, yc + 4.6, yc + 5.6), IJZER)
	# the glass over it: two streaks of light
	laag.vlak(_wv(z0 + 1, z0 + 2.4, 2, top), Color(1, 1, 1, 0.16))
	laag.vlak(_wv(z1 - 3.4, z1 - 1.2, 2, top), Color(1, 1, 1, 0.10))

## The cable of the old cabin: up from its eye into the dark, with bright strands
## that run up along it, and a pulley where it leaves the room.
static func _kabel(laag: AchterLaag, t: float) -> void:
	for dx in [-1.2, 1.2]:
		laag.lijn(Vector3(25.0 + dx, 40, 18), Vector3(25.0 + dx, 230, 18), STAAL, 1.3)
	for k in 12:
		var y := 44.0 + fmod(float(k) * 15.0 + t * 9.0, 180.0)
		laag.lijn(Vector3(23.8, y, 18), Vector3(23.8, y + 4, 18), STAAL_L, 1.3)
		y = 224.0 - fmod(float(k) * 15.0 + t * 9.0, 180.0)
		laag.lijn(Vector3(26.2, y, 18), Vector3(26.2, y + 4, 18), STAAL_L, 1.3)

const _MESSING := [[Color("#EDB84A"), Color("#8F6424"), Color("#FFDB83"), Color("#C48C2C")],
	[Color("#E39A66"), Color("#8B4E30"), Color("#F8C39B"), Color("#B86B42")],
	[Color("#D5DCE6"), Color("#5E6880"), Color("#F4F7FB"), Color("#9AA5B8")]]

## A toothed wheel on the back wall, five voxels thick: a dark one at the wall,
## the bright one in front of it.
static func _tandwiel(laag: AchterLaag, w: Array, t: float) -> void:
	var mx: float = w[0]
	var my: float = w[1]
	var r: float = w[2]
	var n: int = w[3]
	var kl: Array = _MESSING[int(w[4])]
	# the tooth of one falls in the gap of the other: the start of each wheel
	var draai: float = t * TAU * float(w[5]) + [0.0, 0.56, 0.25][int(w[4])]
	var rand := func(diep: float, krimp: float) -> Array:
		var uit: Array = []
		for j in n:
			for q in [[-0.30, -1.0], [-0.17, 1.4], [0.17, 1.4], [0.30, -1.0]]:
				var h := draai + TAU * (float(j) + float(q[0])) / float(n)
				var s := r + float(q[1]) - krimp
				uit.append(Vector3(mx + cos(h) * s, my + sin(h) * s, diep))
		return uit
	laag.vlak(rand.call(1.0, -0.3), Color(0.1, 0.12, 0.2, 0.35))
	laag.vlak(rand.call(2.0, 0.0), kl[1])
	laag.vlak(rand.call(4.0, 0.0), kl[3])
	laag.vlak(rand.call(5.0, 0.0), kl[0])
	var schijf := func(x: float, y: float, s: float, c: Color, hoeken := 14) -> void:
		var uit: Array = []
		for j in hoeken:
			var h := TAU * float(j) / float(hoeken)
			uit.append(Vector3(x + cos(h) * s, y + sin(h) * s, 5.0))
		laag.vlak(uit, c)
	schijf.call(mx, my, r - 2.0, kl[2], 20)
	schijf.call(mx, my, r - 3.0, kl[0], 20)
	if r > 7.0:
		var gaten := 5 if r > 10.0 else 4
		for j in gaten:
			var h := draai + TAU * float(j) / float(gaten)
			schijf.call(mx + cos(h) * r * 0.5, my + sin(h) * r * 0.5, r * 0.19, kl[1], 10)
	schijf.call(mx, my, r * 0.2, kl[2], 10)
	schijf.call(mx, my, r * 0.1, kl[1], 8)

## The lamps of the switch board, right of the door: they light in turn.
static func _lampen(laag: AchterLaag, t: float) -> void:
	for j in 6:
		var x := 84.0 + float(j % 3) * 3.6
		var y := 36.0 + float(j / 3) * 4.0
		var aan := int(t * 2.0 + float(j * j)) % 5 < 2
		var kl: Color = [GEEL, ROOD, Color("#7FE08A")][j % 3]
		laag.vlak([Vector3(x, y, 0), Vector3(x + 2.2, y, 0), Vector3(x + 2.2, y + 2.2, 0), Vector3(x, y + 2.2, 0)],
			kl if aan else kl.darkened(0.55))

# ------------------------------------------------------------- het personeel

static func personeel() -> Array:
	return [{"id": "p_monteur", "kamer": ID, "kind": "vos", "vacht": "vos_bruin", "pak": "monteur",
		"spel": ["uitstap"], "x": 62, "z": 64, "kijk": -1, "doet": ["kijk", "tril", "kwispel"],
		"prop": [{"n": "liftkamer_sleutel", "dx": 13, "dz": -7}]}]

static func pakken() -> Dictionary:
	return {"monteur": [["jas", {"kl": Color("#4F86C6"), "bies": Color("#F6CB45")}],
		["schort", {"kl": Color("#3D6CA6")}], ["halsdoek", {"kl": ROOD}],
		["pet", {"kl": GEEL, "klep": Color("#D9A72F"), "knop": Color("#FFFBF4")}]]}

static func vachten() -> Dictionary:
	return {"vos_bruin": {"b": Color("#9A6B4F"), "d": Color("#7A5039"), "e": Color("#4B332A"), "l": Color("#F3E0CB")}}

static func sfeer() -> String:
	return "tiktak"
