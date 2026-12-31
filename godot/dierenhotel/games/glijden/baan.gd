class_name GlijdenBaan
extends RefCounted
## Glijden maar! — where everything lies in the picture and how a ride goes, pure
## and static: `GlijdenBord` paints it, `GlijdenFilm` moves in it.
##
## Everything comes from the SIZE of the picture.  Upright the tray with the four
## rings is its foot, two rows of two; lying it is a column on the right.  What is left, the FIELD,
## holds the tower with its slide: from the platform down to fork 1, left into pool
## 0 or on to fork 2, there left into pool 1 or right into pool 2.

const STAP := 18                 ## points per curve
## Seconds of a ride: the ring flies up and over his head, the first slide, the
## pause at a gate, the slide between the gates, the last slide, the jump.
const GOOI := 0.5
const GLIJ_EEN := 0.62
const WACHT := 0.42
const GLIJ_DOOR := 0.72
const GLIJ_UIT := 0.62
const SPRONG := 0.34

static func plan(v: Vector2) -> Dictionary:
	var ringen: Array = []
	var veld := Rect2()
	var bak := Rect2()
	var hoog_ := v.y > v.x * 0.85       # an upright tablet too: nearly square
	if hoog_:
		var h := clampf(v.y * 0.235, 104.0, 150.0)
		bak = Rect2(4.0, v.y - h - 4.0, v.x - 8.0, h)
		var b := (bak.size.x - 18.0) / 2.0
		var rij := (h - 14.0) / 2.0
		for i in 4:
			ringen.append(Rect2(bak.position + Vector2(6.0 + float(i % 2) * (b + 6.0), 4.0 + float(int(i / 2.0)) * (rij + 6.0)), Vector2(b, rij)))
		veld = Rect2(0.0, 0.0, v.x, bak.position.y - 2.0)
	else:
		var b := clampf(v.x * 0.2, 124.0, 210.0)
		var h := minf(120.0, (v.y - 8.0 - 8.0) / 4.0 - 6.0)
		var hoog := 4.0 * h + 3.0 * 6.0 + 8.0
		bak = Rect2(v.x - b - 4.0, (v.y - hoog) * 0.5, b, hoog)
		for i in 4:
			ringen.append(Rect2(bak.position + Vector2(5.0, 4.0 + float(i) * (h + 6.0)), Vector2(b - 10.0, h)))
		veld = Rect2(0.0, 0.0, bak.position.x - 4.0, v.y)
	var u := clampf(minf(veld.size.x / 352.0, veld.size.y / 352.0), 0.6, 1.8)
	var f := func(x: float, y: float) -> Vector2:
		return veld.position + Vector2(x * veld.size.x, y * veld.size.y)
	# the three pools at the foot
	var ph := clampf(veld.size.y * 0.215, 46.0, 120.0)
	var pb := minf(veld.size.x / 3.0 - 8.0, ph * 2.3)
	var baden: Array = []
	for k in 3:
		var cx := veld.size.x * (float(k) * 2.0 + 1.0) / 6.0
		baden.append(Rect2(cx - pb * 0.5, veld.end.y - ph - 4.0, pb, ph))
	# he lands on the side the slide comes from, the friend waits on the other
	var kant := [1.0, 1.0, -1.0]
	# two of them fit side by side in a pool
	var dier := clampf(minf(veld.size.y * 0.195, veld.size.x * 0.2), 42.0, 132.0)
	var land: Array = []
	var vriend: Array = []
	for k in 3:
		var r: Rect2 = baden[k]
		# up to the waist in the water
		var y := r.position.y + r.size.y * 0.44 + dier * 0.36
		land.append(Vector2(r.get_center().x + float(kant[k]) * r.size.x * 0.23, y))
		var x := r.get_center().x - float(kant[k]) * r.size.x * 0.19
		vriend.append(Vector2(clampf(x, dier * 0.6, veld.size.x - dier * 0.6), y))
	# lying the card floats over the top of the picture, right of its first third: the
	# tower stands left of it
	var tx := 0.0 if hoog_ else -0.105
	var start: Vector2 = f.call(0.43 + tx, 0.225)
	var een: Vector2 = f.call(0.36 + tx * 0.4, 0.435)
	var twee: Vector2 = f.call(0.655, 0.605)
	var top: float = baden[0].position.y
	var uit: Array = []
	for k in 3:
		uit.append(Vector2((land[k] as Vector2).x + float(kant[k]) * 3.0 * u, top + ph * 0.12))
	var bocht := {
		"start": _bocht(start, f.call(0.53 + tx, 0.29), f.call(0.31 + tx * 0.5, 0.33), een),
		"door": _bocht(een, f.call(0.47, 0.475), f.call(0.655, 0.475), twee),
		"uit0": _bocht(een, f.call(0.24, 0.475), Vector2(veld.size.x * 0.06, lerpf(een.y, top, 0.62)), uit[0]),
		"uit1": _bocht(twee, f.call(0.57, 0.645), Vector2((uit[1] as Vector2).x - veld.size.x * 0.12, lerpf(twee.y, top, 0.7)), uit[1]),
		"uit2": _bocht(twee, f.call(0.76, 0.635), Vector2(veld.size.x * 0.955, lerpf(twee.y, top, 0.55)), uit[2]),
	}
	return {"maat": v, "veld": veld, "bak": bak, "ringen": ringen, "u": u, "baden": baden, "land": land,
		"vriend": vriend, "uit": uit, "start": start, "vorken": [een, twee], "bocht": bocht,
		"dier": dier,
		"sta": Vector2(veld.size.x * (0.295 + tx), start.y), "vloer": Rect2(f.call(0.155 + tx * 0.7, 0.225), Vector2(veld.size.x * (0.30 + tx * 0.3), 9.0 * u)),
		"ladder": Vector2(veld.size.x * (0.105 + tx * 0.55), top + 6.0 * u), "breed": 27.0 * u,
		"emmer": f.call(0.80 if hoog_ else 0.875, 0.055), "emmer_maat": Vector2(minf(veld.size.x * 0.24, veld.size.y * 0.27), veld.size.y * 0.185)}

## In a wide low place the ring lies left and its number on a plate beside it: a number
## right across so small a ring would hide it.
static func naast(vk: Rect2) -> bool:
	return vk.size.x > vk.size.y * 2.4 and vk.size.x >= 150.0

## How much of place `vk` the ring takes: beside its number never more than 48, for the
## number has to be read (`1000 − 670` on a phone).
static func ring_maat(vk: Rect2) -> float:
	return minf(vk.size.y, 48.0) if naast(vk) else minf(vk.size.x, vk.size.y)

## The middle of the ring that lies in place `vk`.
static func ring_mid(vk: Rect2) -> Vector2:
	return vk.position + Vector2(ring_maat(vk) * 0.5 + 4.0, vk.size.y * 0.5) if naast(vk) else vk.get_center()

static func _bocht(a: Vector2, b: Vector2, c: Vector2, d: Vector2) -> PackedVector2Array:
	var uit := PackedVector2Array()
	for i in STAP + 1:
		uit.append(a.bezier_interpolate(b, c, d, float(i) / float(STAP)))
	return uit

## The stretches of the slide to pool `k`.
static func route(k: int) -> Array:
	return ["start", "uit0"] if k == 0 else ["start", "door", "uit%d" % k]

static func rit_duur(k: int) -> float:
	var d := GOOI + GLIJ_EEN + WACHT + GLIJ_UIT + SPRONG
	return d if k == 0 else d + GLIJ_DOOR + WACHT

## The moments of a ride that make a sound: [seconds, what].
static func rit_geluid(k: int) -> Array:
	var uit: Array = [[GOOI, "zwiep"], [GOOI + GLIJ_EEN, "klik"]]
	var t := GOOI + GLIJ_EEN + WACHT
	if k > 0:
		uit.append([t, "zwiep"])
		t += GLIJ_DOOR
		uit.append([t, "klik"])
		t += WACHT
	uit.append([t, "zwiep"])
	uit.append([t + GLIJ_UIT + SPRONG, "plons"])
	return uit

## The point at `t` (0..1) of the length of a curve, and its direction.
static func op(lijn: PackedVector2Array, t: float) -> Array:
	var lang := 0.0
	for i in range(1, lijn.size()):
		lang += lijn[i].distance_to(lijn[i - 1])
	var tot := clampf(t, 0.0, 1.0) * lang
	for i in range(1, lijn.size()):
		var d := lijn[i].distance_to(lijn[i - 1])
		if tot <= d or i == lijn.size() - 1:
			return [lijn[i - 1].lerp(lijn[i], clampf(tot / maxf(0.001, d), 0.0, 1.0)), (lijn[i] - lijn[i - 1]).normalized()]
		tot -= d
	return [lijn[lijn.size() - 1], Vector2.DOWN]

## Where the rider is `t` seconds into his ride to pool `k`:
## {fase: gooi|glij|wacht|spring|in, plek, hoek, deel, poort: [a, b]}; a gate is 0
## (nobody there: it points at no side), −1 (left open) or +1 (right open).
static func rit_op(pl: Dictionary, k: int, t: float) -> Dictionary:
	var poort := [0.0, 0.0]
	if t < GOOI:
		return {"fase": "gooi", "plek": pl["sta"], "hoek": 0.0, "deel": t / GOOI, "poort": poort}
	t -= GOOI
	var stuk: Array = [["start", GLIJ_EEN, true]]
	if k > 0:
		stuk.append(["door", GLIJ_DOOR, true])
	stuk.append(["uit%d" % k, GLIJ_UIT, false])
	for i in stuk.size():
		var s: Array = stuk[i]
		var lijn: PackedVector2Array = pl["bocht"][s[0]]
		if t < float(s[1]):
			var q := pow(t / float(s[1]), 1.35)
			var o := op(lijn, q)
			return {"fase": "glij", "plek": o[0], "hoek": _hoek(o[1]), "deel": q, "poort": poort}
		t -= float(s[1])
		if bool(s[2]):
			var kant := -1.0 if (i == 0 and k == 0) or (i == 1 and k == 1) else 1.0
			var einde: Array = op(lijn, 1.0)
			if t < WACHT:
				var w := t / WACHT
				# the gate swings, once too far, and stands
				poort[i] = kant * (1.0 - pow(1.0 - w, 2.0) * cos(w * TAU * 1.1))
				return {"fase": "wacht", "plek": einde[0], "hoek": sin(w * TAU * 2.0) * 0.12, "deel": w, "poort": poort}
			t -= WACHT
			poort[i] = kant
	var van: Vector2 = pl["uit"][k]
	var naar: Vector2 = pl["land"][k]
	if t < SPRONG:
		var w := t / SPRONG
		var p := van.lerp(naar, w)
		p.y -= sin(w * PI) * 26.0 * float(pl["u"])
		return {"fase": "spring", "plek": p, "hoek": w * 0.25, "deel": w, "poort": poort}
	return {"fase": "in", "plek": naar, "hoek": 0.0, "deel": minf(1.0, (t - SPRONG) / 0.6), "poort": poort}

## He leans with the slide, his nose down, never further than about 24 degrees.
static func _hoek(r: Vector2) -> float:
	return clampf(r.x, -1.0, 1.0) * 0.42
