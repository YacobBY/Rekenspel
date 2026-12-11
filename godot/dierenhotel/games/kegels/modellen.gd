extends RefCounted
## The voxel models of `kegels` (De kegelbaan, the gang): a pin, the ball,
## the lane, the score board and the resting rack.  Registered with the game
## id in front (`kegels_kegel`, …), by `definitie().modellen` at the scan — the
## rack rests against the back wall before the game ever ran.
##
## Anchors: (0, 0, 0) on the floor under the middle of the thing.

const WIT := Color("#F6F1E7")
const WIT_D := Color("#DCD3C3")
const ROOD := Color("#E2574C")
const BAL := Color("#4F6FD0")
const BAL_L := Color("#7F9BE8")
const HOUT := Color("#E3B577")
const HOUT_D := Color("#C8955A")
const GOOT := Color("#8A8F99")
const BORD := Color("#3E5A4A")
const BORD_RAND := Color("#A0703F")

## The lane: x −LANG … LANG, z −BREED … BREED, gutters along both sides.
const LANG := 20
const BREED := 7

static func tabel() -> Dictionary:
	return {"kegels_kegel": kegel, "kegels_bal": bal, "kegels_baan": baan,
		"kegels_bord": bord, "kegels_rek": rek}

## A pin: 3 × 3 body, a red stripe at the neck, a round head; 9 high.
static func kegel(_p := {}) -> Array:
	var v: Array = []
	_kegel_op(v, 0, 0)
	return v

static func _kegel_op(v: Array, ox: int, oz: int) -> void:
	for y in 9:
		var r := 1 if y < 5 or y >= 7 else 0
		if y == 8:
			r = 0
		for x in range(-r, r + 1):
			for z in range(-r, r + 1):
				var k := WIT if (x + z + y) % 3 != 0 else WIT_D
				if y == 5 or y == 6:
					k = ROOD
				v.append({"x": ox + x, "y": y, "z": oz + z, "k": k})

## The ball: a little round lump, 5 wide.
static func bal(_p := {}) -> Array:
	var v: Array = []
	for x in range(-2, 3):
		for y in 5:
			for z in range(-2, 3):
				var d := x * x + (y - 2) * (y - 2) + z * z
				if d <= 5:
					v.append({"x": x, "y": y, "z": z, "k": BAL_L if y >= 3 and x < 0 else BAL})
	return v

## The lane: a wooden floor one voxel high with grey gutters.
static func baan(_p := {}) -> Array:
	var v: Array = []
	for x in range(-LANG, LANG + 1):
		for z in range(-BREED, BREED + 1):
			var k := GOOT if absi(z) == BREED else (HOUT if posmod(floori(x / 4.0) + z, 2) == 0 else HOUT_D)
			v.append({"x": x, "y": 0, "z": z, "k": k})
	return v

## The score board: a green board on two legs, against the back wall.
static func bord(_p := {}) -> Array:
	var v: Array = []
	for x in range(-7, 8):
		for y in range(8, 20):
			var rand := absi(x) == 7 or y == 8 or y == 19
			v.append({"x": x, "y": y, "z": 0, "k": BORD_RAND if rand else BORD})
	for y in 8:
		v.append({"x": -6, "y": y, "z": 0, "k": BORD_RAND})
		v.append({"x": 6, "y": y, "z": 0, "k": BORD_RAND})
	return v

## The resting rack: a low wooden tray with three pins and the ball.
static func rek(_p := {}) -> Array:
	var v: Array = []
	for x in range(-6, 7):
		for z in range(-2, 3):
			v.append({"x": x, "y": 0, "z": z, "k": HOUT_D})
	for x in [-4, 0]:
		var w: Array = []
		_kegel_op(w, x, 0)
		for p in w:
			p["y"] = int(p["y"]) + 1
			v.append(p)
	for p in bal():
		p["x"] = int(p["x"]) + 4
		p["y"] = int(p["y"]) + 1
		v.append(p)
	return v
