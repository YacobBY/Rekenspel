class_name VloerPenseel
extends RefCounted
## The brush a room of `kamers/` paints its own scenery with (`Kamer.schilder`,
## 2026-12-31): flat shapes in ROOM coordinates (x, z on the floor, y up, all in
## voxels), collected into the one mesh of the floor plate (`scenes/vloer.gd`),
## so a mural costs nothing per frame.  Later shapes lie over earlier ones; the
## walls and the floor are under all of them, every model is over them.

var v := PackedVector2Array()
var k := PackedColorArray()
var i := PackedInt32Array()

static func proj(x: float, z: float, y := 0.0) -> Vector2:
	return Vector2((x - z) * Art.S, (x + z) * (Art.S / 2.0) - y * Art.HG)

## A convex shape through room points `Vector3(x, y, z)`, one colour.
func vlak(punten: Array, kl: Color) -> void:
	var kls: Array = []
	for _p in punten:
		kls.append(kl)
	verloop(punten, kls)

## ... with a colour per point.
func verloop(punten: Array, kls: Array) -> void:
	var n := v.size()
	for j in punten.size():
		var p: Vector3 = punten[j]
		v.append(proj(p.x, p.z, p.y))
		k.append(kls[j])
	for j in range(1, punten.size() - 1):
		i.append_array([n, n + j, n + j + 1])

## A rectangle on the back wall (z = 0): from a0 to a1 along x, y0 to y1 up.
func op_achterwand(a0: float, a1: float, y0: float, y1: float, kl: Color, kl_boven = null) -> void:
	var b: Color = kl if kl_boven == null else kl_boven
	verloop([Vector3(a0, y0, 0), Vector3(a1, y0, 0), Vector3(a1, y1, 0), Vector3(a0, y1, 0)], [kl, kl, b, b])

## A rectangle on the left wall (x = 0): from a0 to a1 along z, y0 to y1 up.
func op_zijwand(a0: float, a1: float, y0: float, y1: float, kl: Color, kl_boven = null) -> void:
	var b: Color = kl if kl_boven == null else kl_boven
	verloop([Vector3(0, y0, a0), Vector3(0, y0, a1), Vector3(0, y1, a1), Vector3(0, y1, a0)], [kl, kl, b, b])

## A rectangle on the floor.
func op_vloer(x0: float, x1: float, z0: float, z1: float, kl: Color) -> void:
	vlak([Vector3(x0, 0, z0), Vector3(x1, 0, z0), Vector3(x1, 0, z1), Vector3(x0, 0, z1)], kl)

## A round spot on the back wall ("z"), the left wall ("x") or the floor ("y"),
## round the room point `mid`, `r` voxels wide each way.
func rond(mid: Vector3, r: float, kl: Color, op := "z", hoeken := 16) -> void:
	var p: Array = []
	for j in hoeken:
		var h := TAU * float(j) / float(hoeken)
		var a := cos(h) * r
		var b := sin(h) * r
		match op:
			"x": p.append(mid + Vector3(0, b, a))
			"y": p.append(mid + Vector3(a, 0, b))
			_: p.append(mid + Vector3(a, b, 0))
	vlak(p, kl)
