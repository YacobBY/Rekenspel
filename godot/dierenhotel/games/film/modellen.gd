extends RefCounted
## The voxel models of `film` (Zomerbioscoop, dakterras, 2026-11-19): the
## screen between the lights and the deck chairs of the audience.
##
## `film_scherm` stands against the back railing (wall z = 0), left of the lift
## house, under the string of lights that runs from the lift house down to the
## corner: two posts with a little lamp on top and a rolled-up sheet between
## them.  `open: 1` lets the sheet down; `beeld` is what is on it — 0 a blank,
## lit sheet, 1 … 3 the three frames of the first cartoon (a rocket to the
## moon), 4 … 6 those of the second (a fish that jumps).  The film is part of
## this one model, never loose decor of its own: loose decor sorts on its floor
## point and would slip behind the sheet.  The sheet faces +z (the deck).
##
## `film_stoel` is the deck chair of the roof (`ArtDecorDak.ligstoel`, facing
## −z: feet to the screen, the high back toward the camera), moved so that its
## anchor is the middle of its BACK edge: the chair then sorts in front of the
## animal who sits in it, and the backrest hides his legs as a chair should.
##
## Registered with the game id in front (architecture.md §13).  Anchor (0,0,0)
## on the floor under the middle of the screen's base line.

const PAAL := Color("#3B4256")          ## the posts, like the railing's
const PAAL_L := Color("#5C6470")
const LAMP := Color("#FFD166")          ## the lamps on top, like the string's bulbs
const ROL := Color("#D9DEE8")           ## the rolled-up sheet
const ROL_D := Color("#B8C0CE")
const RAND := Color("#2E3340")          ## the dark frame round the sheet
const LEEG := Color("#EEF2FA")          ## a blank sheet in the projector's light
const KOORD := Color("#2E3340")

const BREED := 28        ## the sheet, columns 0 … 27 (x −14 … 13)
const HOOG := 22         ## rows 0 … 21 (y ONDER … ONDER + 21)
const ONDER := 11        ## the sheet's lowest row, over the railing
const PAAL_HOOG := 36
const X0 := -14         ## the sheet's left column (−BREED / 2)
const BEELDEN := 6       ## frames: 1 … 3 the first film, 4 … 6 the second

## Name -> builder, for `Art.registreer_model` and `definitie().modellen`.
static func tabel() -> Dictionary:
	return {"film_scherm": scherm, "film_stoel": stoel}

# ------------------------------------------------------------------ het scherm

static func scherm(p := {}) -> Array:
	var v: Array = []
	var open := int(p.get("open", 0)) == 1
	var x0 := X0
	# the posts, each on a little foot, a lamp on top
	for x in [x0 - 1, x0 + BREED]:
		ArtVorm.bx(v, x - 1, 0, -1, 3, 1, 3, PAAL)
		ArtVorm.bx(v, x, 1, 0, 1, PAAL_HOOG - 1, 1, PAAL)
		ArtVorm.bx(v, x, PAAL_HOOG, 0, 1, 1, 1, LAMP)
	# the roll at the top, between the posts
	var rol_y := ONDER + HOOG
	ArtVorm.bx(v, x0, rol_y, -1, BREED, 3, 3, ROL)
	ArtVorm.verf(v, x0, x0 + BREED - 1, rol_y, rol_y, -1, 1, ROL_D)
	if not open:
		# rolled up: a cord to pull it down hangs in the middle
		ArtVorm.bx(v, 0, rol_y - 3, 1, 1, 3, 1, KOORD)
		ArtVorm.bx(v, -1, rol_y - 4, 1, 3, 1, 1, KOORD)
		return v
	# let down: the sheet with its dark frame, a weight bar at the bottom
	var beeld := beeld_van(int(p.get("beeld", 0)))
	for i in BREED:
		for j in HOOG:
			var kl: Color = beeld[j * BREED + i]
			if i == 0 or i == BREED - 1 or j == HOOG - 1:
				kl = RAND
			v.append({"x": x0 + i, "y": ONDER + j, "z": 0, "k": kl})
	ArtVorm.bx(v, x0, ONDER - 1, 0, BREED, 1, 1, RAND)
	return v

## One frame as a grid of BREED × HOOG colours, row 0 at the bottom.
static func beeld_van(n: int) -> Array:
	var g: Array = []
	g.resize(BREED * HOOG)
	g.fill(LEEG)
	match n:
		1, 2, 3:
			_ruimte(g)
			if n == 1:
				_rect(g, 0, 0, BREED, 3, Color("#5DBB63"))      # the ground
				_rond(g, 22, 16, 3, Color("#FFE27A"))           # the moon, far away
				_raket(g, 5, 3, false)
			elif n == 2:
				_rect(g, 0, 0, BREED, 1, Color("#5DBB63"))
				_rond(g, 22, 16, 3, Color("#FFE27A"))
				_raket(g, 12, 7, true)
			else:
				_rond(g, 19, 7, 6, Color("#FFE27A"))            # the moon, close by
				_zet(g, 16, 6, Color("#E8C55A"))
				_zet(g, 21, 4, Color("#E8C55A"))
				_zet(g, 22, 9, Color("#E8C55A"))
				_raket(g, 18, 13, false)                        # landed on top
				_rect(g, 24, 13, 1, 4, Color("#F4F4F4"))        # a little flag
				_rect(g, 25, 15, 2, 2, Color("#FF6B6B"))
		4, 5, 6:
			_zee(g)
			if n == 4:
				_vis(g, 4, 3)
			elif n == 5:
				_vis(g, 12, 11)
				for d in [[10, 9], [18, 10], [11, 7], [17, 7], [14, 8]]:
					_zet(g, d[0], d[1], Color("#FFFFFF"))
			else:
				_vis(g, 20, 3)
				_hart(g, 12, 13, Color("#FF7EB6"))
				for d in [[18, 6], [17, 7], [19, 8]]:
					_zet(g, d[0], d[1], Color("#BDE6FF"))
	return g

## Space: a deep blue sky with a few white stars.
static func _ruimte(g: Array) -> void:
	for j in HOOG:
		var kl := Color("#2B3F86") if j >= 11 else Color("#3C55A8")
		_rect(g, 0, j, BREED, 1, kl)
	for s in [[2, 19], [7, 15], [11, 20], [15, 13], [26, 20], [25, 10], [3, 11], [9, 9]]:
		_zet(g, s[0], s[1], Color("#FFFFFF"))

## The sea under a light sky with a sun; a crest of waves on the water line.
static func _zee(g: Array) -> void:
	_rect(g, 0, 0, BREED, HOOG, Color("#9AD7F5"))
	_rect(g, 0, 0, BREED, 7, Color("#2E86C8"))
	for i in range(0, BREED, 2):
		_zet(g, i, 7, Color("#BDE6FF"))
	_rond(g, 23, 17, 2, Color("#FFD23F"))

## A rocket standing on (x, y): fins, a white body with a blue window, a red
## nose; `vuur` puts a flame under it.
static func _raket(g: Array, x: int, y: int, vuur: bool) -> void:
	var rood := Color("#E84A4A")
	_rect(g, x - 1, y, 1, 2, rood)
	_rect(g, x + 3, y, 1, 2, rood)
	_rect(g, x, y, 3, 7, Color("#F4F4F4"))
	_zet(g, x + 1, y + 4, Color("#4F86D9"))
	_rect(g, x, y + 7, 3, 1, rood)
	_zet(g, x + 1, y + 8, rood)
	if vuur:
		_rect(g, x, y - 1, 3, 1, Color("#FFD23F"))
		_rect(g, x + 1, y - 3, 1, 2, Color("#FF8A3D"))

## An orange fish on (x, y), its nose to the right, a dark eye.
static func _vis(g: Array, x: int, y: int) -> void:
	var oranje := Color("#FF8A3D")
	_rect(g, x + 1, y, 4, 1, oranje)
	_rect(g, x, y + 1, 6, 1, oranje)
	_rect(g, x + 1, y + 2, 4, 1, oranje)
	_rect(g, x - 2, y, 1, 3, Color("#F26B1D"))
	_zet(g, x - 1, y + 1, Color("#F26B1D"))
	_zet(g, x + 4, y + 2, Color("#2E3340"))

## A heart five wide, its point at (x + 2, y).
static func _hart(g: Array, x: int, y: int, kl: Color) -> void:
	var rijen := ["  X  ", " XXX ", "XXXXX", "XXXXX", " X X "]
	for r in rijen.size():
		var rij: String = rijen[r]
		for c in rij.length():
			if rij[c] == "X":
				_zet(g, x + c, y + r, kl)

static func _rect(g: Array, x: int, y: int, w: int, h: int, kl: Color) -> void:
	for i in range(x, x + w):
		for j in range(y, y + h):
			_zet(g, i, j, kl)

static func _rond(g: Array, cx: int, cy: int, r: int, kl: Color) -> void:
	for i in range(cx - r, cx + r + 1):
		for j in range(cy - r, cy + r + 1):
			if (i - cx) * (i - cx) + (j - cy) * (j - cy) <= r * r + r:
				_zet(g, i, j, kl)

static func _zet(g: Array, i: int, j: int, kl: Color) -> void:
	if i >= 0 and i < BREED and j >= 0 and j < HOOG:
		g[j * BREED + i] = kl

# ------------------------------------------------------------------ de stoel

## The roof's deck chair with its anchor just behind the middle of its back
## edge: x −5 … 4, z −17 … −1.  The seat is about 8 in front of the anchor.
static func stoel(_p := {}) -> Array:
	var uit: Array = []
	for vox in ArtDecorDak.ligstoel():
		var d: Dictionary = (vox as Dictionary).duplicate()
		d["x"] = int(d["x"]) - 5
		d["z"] = int(d["z"]) - 17
		uit.append(d)
	return uit
