class_name AchterLaag
extends Node2D
## Living scenery behind everything that stands in a room (`Kamer.achter`,
## 2026-12-31): drawn over the floor plate and under every model, again on every
## tick of the room's life — fish behind the glass, a turning gear, a waterfall.
## The room's own `func(laag, r, t)` paints with the helpers below in ROOM
## coordinates; `t` runs in seconds and stands still at 0 without
## `World.levendig()` (reduced motion, the test runner), so what it paints at
## t = 0 must be a good picture by itself.  Decoration only: nothing here may be
## tapped, counted or needed for a sum.

var _tijd := 0.0
var _vorige := -1

func _process(delta: float) -> void:
	var r := Rooms.get_kamer(World.kamer_nu())
	if r == null or not r.achter.is_valid():
		return
	if World.levendig():
		_tijd = fmod(_tijd + delta, 3600.0)
		# fifteen pictures a second is what the rest of the room moves at
		var nu := int(_tijd * 15.0)
		if nu != _vorige:
			_vorige = nu
			queue_redraw()
	elif _tijd != 0.0:
		_tijd = 0.0
		queue_redraw()

func _draw() -> void:
	var r := Rooms.get_kamer(World.kamer_nu())
	if r != null and r.achter.is_valid():
		r.achter.call(self, r, _tijd)

## The room point (x, y up, z) in this layer.
func punt(p: Vector3) -> Vector2:
	return VloerPenseel.proj(p.x, p.z, p.y)

func vlak(punten: Array, kl: Color) -> void:
	var v := PackedVector2Array()
	for p in punten:
		v.append(punt(p))
	draw_colored_polygon(v, kl)

func lijn(a: Vector3, b: Vector3, kl: Color, dik := 1.0) -> void:
	draw_line(punt(a), punt(b), kl, dik)

## A small square of `m` voxels, as the particles of the room are drawn.
func blokje(p: Vector3, m: float, kl: Color) -> void:
	var c := punt(p)
	var z := m * Art.S
	draw_rect(Rect2(c - Vector2(z, z) * 0.5, Vector2(z, z)), kl)

## A model of the baker (`Art`) as a picture, its anchor on the room point: the
## same plate a `WereldObject` shows, so it is as sharp as the furniture.
func model(naam: String, p: Vector3, params := {}, rot := 0, spiegel := false) -> void:
	var g := int(World.schaal()["g"])
	var pl = World.plaat(naam, g, params, rot)
	if pl == null:
		return
	var f := 1.0 / float(maxi(1, g))
	var maat := Vector2(pl.w, pl.h) * f
	var hoek := punt(p) + Vector2(-pl.dx - pl.w if spiegel else pl.dx, pl.dy) * f
	if spiegel:
		draw_texture_rect(pl.tex, Rect2(hoek + Vector2(maat.x, 0.0), Vector2(-maat.x, maat.y)), false)
	else:
		draw_texture_rect(pl.tex, Rect2(hoek, maat), false)
