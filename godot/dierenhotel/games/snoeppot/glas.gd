class_name SnoeppotGlas
extends Control
## The candy jar LARGE and straight on, while De snoeppot runs — the way the
## telescope brings its sky forward (`SterrenKijker`) and the bakery its table
## (`KoekjesBord`).  On the desk the jar is a dozen voxels; this draws it big
## enough to compare: the glass jar with EVERY candy of the turn in it (the
## real number, `beurt.echt`), and beside it the MEASURE — a cup of 10 (groep 4),
## a bag of 100 (groep 5), a dish of 5 (groep 3) — with its number on a label,
## its candies the same size and packed as tight as in the jar.  So the child
## can see how many cups go into the jar: estimating with a measure.
##
## After the right answer (`stort`) the jar tips over and the candies roll
## into rows of ten (groep 5: blocks of a hundred first), so the exact number
## can be seen — the game shows it as a number tag only then.  A miss changes
## nothing here (HOTEL.md §9).
##
## Not a button: a tap goes through it.  `Hits` puts it down and clears it like
## every element of the game (`kind: "eigen"`); its size it asks the game at
## every placement (`meet`).

const Beurt := preload("res://games/snoeppot/beurt.gd")

const KL_ACHTER := Color("#FFF6EE")       ## the paper behind the jar
const KL_ACHTER_D := Color("#EBD9C6")
const KL_GLAS := Color(0.82, 0.93, 0.98, 0.55)
const KL_GLAS_RAND := Color("#8FB9CF")
const KL_GLANS := Color(1.0, 1.0, 1.0, 0.55)
const KL_DEKSEL := Color("#E86A8E")
const KL_DEKSEL_D := Color("#C94F74")
const KL_BEKER := Color("#FFE7A3")
const KL_BEKER_D := Color("#D9B24F")
const KL_ZAK := Color(0.93, 0.96, 1.0, 0.6)
const KL_ZAK_D := Color("#9DB0D6")
const KL_LINT := Color("#E86A8E")
const KL_LABEL := Color("#FFFFFF")
const KL_LABEL_D := Color("#B98F62")
const KL_TEKST := Color("#5A3A28")
const KL_SCHADUW := Color(0.29, 0.231, 0.2, 0.18)
## The candies: the same six colours as the voxel jar (`SnoeppotModellen.SNOEP`).
const KLEUREN := [Color("#F49AC1"), Color("#8FDCC2"), Color("#FFD86B"), Color("#B9A3E8"),
	Color("#FFB07A"), Color("#8CC8F2")]

## In cells (one candy = one cell):
const PAD := 0.6           ## paper round everything
const WAND := 0.3          ## the glass wall, the cup's wall
const KOP := 1.1           ## the lid on top of the jar
const GAT := 1.4           ## between the jar and the measure
const LABEL := 1.8         ## the label with the measure's number, over the cup (cells) ...
const LABEL_ZAK := 3.2     ## ... and over the bag of 100, which is twice as wide
const RUIMTE := 0.2        ## the empty share of the jar above the candies
## How much longer than wide (or wider than tall) the jar is.  On an upright
## phone (`Ui.staand`) it is less long: beside the animal and over the panel the
## same candies are larger in a fuller shape, and tall and wide still differ.
const LANG := 2.2
const LANG_STAAND := 1.5
const SPLEET := 0.5        ## the gap after five in a row of ten
const STORT_S := 1.6       ## seconds: the jar tips over and the candies roll into rows
const KANTEL_GRADEN := 50.0  ## how far the jar tips while it pours

## What the size is: `func() -> Vector2`, from the game.
var meet: Callable = Callable()
## 0 … 1: how far the pouring is (0 = the full jar, 1 = every candy in its row).
var om := 0.0:
	set(w):
		om = clampf(w, 0.0, 1.0)
		queue_redraw()

var _b: Dictionary = {}
## The exact number beside the poured candies, 0 = not (yet).  Only on an upright
## phone, where the view hides the jar on the desk that carries the number tag.
var getal := 0:
	set(w):
		getal = w
		queue_redraw()
var _tw: Tween = null
var _font: Font = null

func _init() -> void:
	name = "SnoeppotGlas"
	# a tipping jar and flying candies never draw outside the paper
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE

## How large `Hits` must put it down (`hits.gd:_maat_van`); the view also gets
## smaller (the maths bar docks), so it lets go of the old pin first.
func inhoud_maat() -> Vector2:
	var m: Vector2 = meet.call() if meet.is_valid() else custom_minimum_size
	if meet.is_valid():
		custom_minimum_size = Vector2.ZERO
	return Vector2(maxf(48.0, m.x), maxf(48.0, m.y))

## Show this turn (`beurt.gd`: `maak(...)`); `gestort` puts the candies in
## their rows at once (a reload after the right answer, reduced motion).
func zet(beurt: Dictionary, gestort := false) -> void:
	_b = beurt.duplicate(true)
	om = 1.0 if gestort else 0.0
	if meet.is_valid():
		var m: Variant = meet.call()
		if m is Vector2:
			size = m
	queue_redraw()

## The right answer: the jar tips over and the candies roll into rows of ten.
func stort() -> void:
	if _tw != null:
		_tw.kill()
		_tw = null
	if Ui.rust_modus() or DisplayServer.get_name() == "headless" or not is_inside_tree():
		om = 1.0
		return
	_tw = create_tween()
	_tw.tween_property(self, "om", 1.0, STORT_S).from(0.0)

# ------------------------------------------------------------- de indeling

## The jar's inside, in cells: {breed, rijen, hoog} — `breed` candies a row,
## `rijen` rows of candies, `hoog` the height of the glass (a little headroom).
static func pot_maat(echt: int, vorm: String) -> Dictionary:
	var t := maxi(1, echt)
	var lang := LANG_STAAND if Ui.staand() else LANG
	var breed := int(round(sqrt(float(t) * (lang if vorm == "breed" else 1.0 / lang))))
	breed = clampi(breed, 3, 40)
	var n_rij := int(ceil(float(t) / float(breed)))
	var hoog := n_rij + maxi(1, int(round(float(n_rij) * RUIMTE)))
	return {"breed": breed, "rijen": n_rij, "hoog": hoog}

## The measure's inside, in cells: {breed, rijen} (full to the brim).
static func maat_maat(inhoud: int) -> Dictionary:
	if inhoud >= 100:
		return {"breed": 10, "rijen": 10}
	if inhoud >= 10:
		return {"breed": 5, "rijen": 2}
	return {"breed": 5, "rijen": 1}

## How tall the measure's label is, in cells: big enough to read its number.
static func label_hoog(inhoud: int) -> float:
	return LABEL_ZAK if inhoud >= 100 else LABEL

## The whole view in cells: jar, gap, measure, paper.
static func cellen(beurt: Dictionary) -> Vector2:
	var p := pot_maat(int(beurt.get("echt", 1)), str(beurt.get("vorm", "hoog")))
	var m := maat_maat(int(beurt.get("inhoud", 10)))
	var w := PAD * 2.0 + float(p["breed"]) + WAND * 2.0 + GAT + float(m["breed"]) + WAND * 2.0
	var h := PAD * 2.0 + maxf(float(p["hoog"]) + WAND + KOP,
		float(m["rijen"]) + WAND + label_hoog(int(beurt.get("inhoud", 10))))
	return Vector2(w, h)

## Width over height of the view.
static func verhouding(beurt: Dictionary) -> float:
	var c := cellen(beurt)
	return c.x / maxf(1.0, c.y)

func _cel() -> float:
	var c := cellen(_b)
	return minf(size.x / c.x, size.y / c.y)

## The view's own drawing frame: the cells laid out, centred in `size`.
func _oorsprong(cel: float) -> Vector2:
	var c := cellen(_b) * cel
	return (size - c) * 0.5

## Where every candy of the jar sits, in pixels (bottom row first, left to
## right; the top row spread evenly), and the rectangle of the glass.
func _pot_punten(cel: float) -> Dictionary:
	var o := _oorsprong(cel)
	var p := pot_maat(int(_b.get("echt", 1)), str(_b.get("vorm", "hoog")))
	var c := cellen(_b)
	var breed: int = p["breed"]
	var bodem := o.y + (c.y - PAD) * cel
	var links := o.x + PAD * cel
	var glas := Rect2(links, bodem - (float(p["hoog"]) + WAND) * cel,
		(float(breed) + WAND * 2.0) * cel, (float(p["hoog"]) + WAND) * cel)
	var uit: Array[Vector2] = []
	var echt := int(_b.get("echt", 1))
	var rng := RandomNumberGenerator.new()
	rng.seed = int(_b.get("kleur_zaad", 1))
	var i := 0
	var rij := 0
	while i < echt:
		var in_rij := mini(breed, echt - i)
		for k in in_rij:
			var kol := float(k) + 0.5
			if in_rij < breed:
				kol = (float(k) + 0.5) * float(breed) / float(in_rij)
			# a half-cell shift every other row and a little wobble: piled, not ruled
			var schuif := 0.25 if rij % 2 == 1 and in_rij == breed else 0.0
			var x := links + (WAND + minf(kol + schuif, float(breed) - 0.5)) * cel
			var y := bodem - (WAND + float(rij) + 0.5) * cel
			uit.append(Vector2(x + rng.randf_range(-0.08, 0.08) * cel,
				y + rng.randf_range(-0.08, 0.08) * cel))
			i += 1
		rij += 1
	return {"punten": uit, "glas": glas}

## The measure: its rectangle, its candies and the label's place.
func _maat_punten(cel: float) -> Dictionary:
	var o := _oorsprong(cel)
	var c := cellen(_b)
	var p := pot_maat(int(_b.get("echt", 1)), str(_b.get("vorm", "hoog")))
	var m := maat_maat(int(_b.get("inhoud", 10)))
	var bodem := o.y + (c.y - PAD) * cel
	var links := o.x + (PAD + float(p["breed"]) + WAND * 2.0 + GAT) * cel
	var vak := Rect2(links, bodem - (float(m["rijen"]) + WAND) * cel,
		(float(m["breed"]) + WAND * 2.0) * cel, (float(m["rijen"]) + WAND) * cel)
	var uit: Array[Vector2] = []
	for r in int(m["rijen"]):
		for k in int(m["breed"]):
			uit.append(Vector2(links + (WAND + float(k) + 0.5) * cel,
				bodem - (WAND + float(r) + 0.5) * cel))
	var lh := label_hoog(int(_b.get("inhoud", 10)))
	var label := Rect2(vak.position.x, vak.position.y - lh * cel, vak.size.x, lh * 0.8 * cel)
	return {"vak": vak, "punten": uit, "label": label}

## Where every candy lies once poured: blocks of a hundred (groep 5), rows of
## ten with a gap after five, the loose rest.  Two places are weighed — left of
## the measure (the whole height) or above it (the whole width) — and for the
## blocks every number per line; the layout with the biggest candies wins, and
## it sits on the bottom of its place.  Returns {punten, cel}.
func _rij_punten(cel: float) -> Dictionary:
	var o := _oorsprong(cel)
	var c := cellen(_b)
	var m := _maat_punten(cel)
	var vak: Rect2 = m["vak"]
	var label: Rect2 = m["label"]
	var links := o.x + PAD * cel
	var plekken: Array[Rect2] = [
		Rect2(links, o.y + PAD * cel, vak.position.x - GAT * 0.6 * cel - links, (c.y - PAD * 2.0) * cel),
		Rect2(links, o.y + PAD * cel, (c.x - PAD * 2.0) * cel, label.position.y - 0.4 * cel - (o.y + PAD * cel)),
	]
	var echt := int(_b.get("echt", 1))
	var rj := Beurt.rijen(echt, int(_b.get("band", 4)))
	var blokken: int = rj["blokken"]
	var n_rijen: int = rj["rijen"]
	var los: int = rj["los"]
	# the layout in candy cells: the blocks `per` to a line, under them the rows
	var tien := 10.0 + SPLEET
	var blok_hoog := 10.0 + SPLEET + 0.8
	var c2 := 0.0
	var ruimte := plekken[0]
	var per := maxi(1, blokken)
	var breed := tien
	var hoog := 1.0
	for plek in plekken:
		if plek.size.x <= 0.0 or plek.size.y <= 0.0:
			continue
		for p in range(1, maxi(1, blokken) + 1):
			@warning_ignore("integer_division")
			var lijnen := (blokken + p - 1) / p if blokken > 0 else 0
			var b := maxf(tien, float(p) * (tien + 1.0) - 1.0) if blokken > 0 else tien
			var h := maxf(1.0, float(lijnen) * blok_hoog + float(n_rijen) + (1.0 if los > 0 else 0.0))
			var kan := minf(cel * 1.15, minf(plek.size.x / b, plek.size.y / h))
			if kan > c2 + 0.01:
				c2 = kan
				ruimte = plek
				per = p
				breed = b
				hoog = h
	c2 = maxf(c2, 0.5)
	var start := ruimte.position + Vector2((ruimte.size.x - breed * c2) * 0.5,
		ruimte.size.y - hoog * c2)
	var uit: Array[Vector2] = []
	for b in blokken:
		@warning_ignore("integer_division")
		var lijn := b / per
		var bx := start.x + float(b % per) * (tien + 1.0) * c2
		var by := start.y + float(lijn) * blok_hoog * c2
		for i in 100:
			@warning_ignore("integer_division")
			var r := i / 10
			var k := i % 10
			uit.append(Vector2(bx + (float(k) + (SPLEET if k >= 5 else 0.0) + 0.5) * c2,
				by + (float(r) + (SPLEET if r >= 5 else 0.0) + 0.5) * c2))
	@warning_ignore("integer_division")
	var blok_lijnen := (blokken + per - 1) / per if blokken > 0 else 0
	var y := start.y + float(blok_lijnen) * blok_hoog * c2
	for r in n_rijen:
		for k in 10:
			uit.append(Vector2(start.x + (float(k) + (SPLEET if k >= 5 else 0.0) + 0.5) * c2,
				y + (float(r) + 0.5) * c2))
	y += float(n_rijen) * c2
	for k in los:
		uit.append(Vector2(start.x + (float(k) + (SPLEET if k >= 5 else 0.0) + 0.5) * c2,
			y + 0.5 * c2))
	return {"punten": uit, "cel": c2}

# ----------------------------------------------------------------- tekenen

func _draw() -> void:
	if _b.is_empty() or size.x < 8.0 or size.y < 8.0:
		return
	var cel := _cel()
	if cel <= 0.5:
		return
	var o := _oorsprong(cel)
	var heel := Rect2(o, cellen(_b) * cel)
	draw_rect(Rect2(heel.position + Vector2(3, 4), heel.size), KL_SCHADUW)
	draw_rect(heel, KL_ACHTER)
	draw_rect(heel, KL_ACHTER_D, false, maxf(1.5, cel * 0.12))
	var pot := _pot_punten(cel)
	var glas: Rect2 = pot["glas"]
	var punten: Array[Vector2] = pot["punten"]
	var rij := _rij_punten(cel)
	var doel: Array[Vector2] = rij["punten"]
	var c2: float = rij["cel"]
	_teken_maat(cel)
	# the jar tips towards the measure in the first part, pours, then fades
	var kantel := clampf(om / 0.3, 0.0, 1.0)
	var hoek := kantel * deg_to_rad(KANTEL_GRADEN)
	var spil := glas.position + Vector2(glas.size.x, glas.size.y)
	var vervaag := 1.0 - clampf((om - 0.55) / 0.3, 0.0, 1.0)
	if vervaag > 0.0:
		_teken_glas(glas, hoek, spil, vervaag, cel)
	var n := punten.size()
	for i in n:
		var van := _draai(punten[i], spil, hoek)
		var p := van
		var straal := cel * 0.43
		if om > 0.0 and i < doel.size():
			# top candies leave first; each flies on a small arc to its row
			var begin := 0.15 + 0.55 * float(n - 1 - i) / float(maxi(1, n - 1))
			var t := clampf((om - begin) / 0.3, 0.0, 1.0)
			t = t * t * (3.0 - 2.0 * t)
			var boog := Vector2(0.0, -sin(t * PI) * cel * 2.0)
			p = van.lerp(doel[i], t) + boog
			straal = lerpf(cel * 0.43, c2 * 0.43, t)
		_snoep(p, straal, i)
	if getal > 0 and om >= 1.0:
		_teken_getal(cel)

## The exact number, large, in the empty place beside the poured candies: over
## the measure when they lie left of it, left of the measure when they lie over
## it.
func getal_vak(cel: float) -> Rect2:
	var o := _oorsprong(cel)
	var c := cellen(_b) * cel
	var m := _maat_punten(cel)
	var vak: Rect2 = m["vak"]
	var label: Rect2 = m["label"]
	var rand := PAD * cel
	var boven := Rect2(Vector2(vak.position.x, o.y + rand),
		Vector2(vak.size.x, label.position.y - 0.4 * cel - o.y - rand))
	var links := Rect2(Vector2(o.x + rand, label.position.y),
		Vector2(vak.position.x - 0.6 * GAT * cel - o.x - rand, o.y + c.y - rand - label.position.y))
	var rij := _rij_punten(cel)
	var straal: float = float(rij["cel"]) * 0.5
	for plek in [boven, links]:
		var vrij := true
		for p in (rij["punten"] as Array):
			if (plek as Rect2).grow(straal).has_point(p):
				vrij = false
				break
		if vrij and (plek as Rect2).size.x > 30.0 and (plek as Rect2).size.y > 24.0:
			return plek
	return boven

func _teken_getal(cel: float) -> void:
	var plek := getal_vak(cel)
	var maat := Vector2(minf(plek.size.x, 78.0), minf(plek.size.y, 44.0))
	var r := Rect2(plek.get_center() - maat * 0.5, maat)
	var s := UiThema.vlak(UiThema.ZON, 14, 2, UiThema.WIT)
	draw_style_box(s, r)
	var f := _lettertype()
	if f == null:
		return
	var t := str(getal)
	var fs := maxi(16, int(minf(maat.y * 0.7, maat.x * 1.4 / float(t.length()))))
	var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	draw_string(f, Vector2(r.get_center().x - w * 0.5,
		r.get_center().y + (f.get_ascent(fs) - f.get_descent(fs)) * 0.5), t,
		HORIZONTAL_ALIGNMENT_LEFT, -1, fs, KL_TEKST)

func _draai(p: Vector2, spil: Vector2, hoek: float) -> Vector2:
	if hoek == 0.0:
		return p
	return spil + (p - spil).rotated(hoek)

func _snoep(p: Vector2, r: float, i: int) -> void:
	var h := absi(int(_b.get("kleur_zaad", 1)) * 31 + i * 7919) % KLEUREN.size()
	var kl: Color = KLEUREN[h]
	draw_circle(p, r, kl)
	draw_arc(p, r, 0.0, TAU, 14, kl.darkened(0.25), maxf(1.0, r * 0.18), true)
	draw_circle(p + Vector2(-r * 0.32, -r * 0.32), r * 0.28, KL_GLANS)

## The glass, its lid and its shine, tipped by `hoek` round `spil`.
func _teken_glas(glas: Rect2, hoek: float, spil: Vector2, alpha: float, cel: float) -> void:
	var hoeken := [glas.position, Vector2(glas.end.x, glas.position.y), glas.end,
		Vector2(glas.position.x, glas.end.y)]
	var pts := PackedVector2Array()
	for q in hoeken:
		pts.append(_draai(q, spil, hoek))
	var kl := KL_GLAS
	kl.a *= alpha
	draw_colored_polygon(pts, kl)
	var rand := KL_GLAS_RAND
	rand.a *= alpha
	var dik := maxf(2.0, cel * WAND * 0.8)
	draw_polyline(PackedVector2Array([pts[0], pts[3], pts[2], pts[1]]), rand, dik, true)
	# the lid: a little narrower than the jar, on top
	var dw := glas.size.x * 0.08
	var deksel := [Vector2(glas.position.x + dw, glas.position.y - KOP * 0.8 * cel),
		Vector2(glas.end.x - dw, glas.position.y - KOP * 0.8 * cel),
		Vector2(glas.end.x - dw, glas.position.y), Vector2(glas.position.x + dw, glas.position.y)]
	var dpts := PackedVector2Array()
	for q in deksel:
		dpts.append(_draai(q, spil, hoek))
	var dk := KL_DEKSEL
	dk.a *= alpha
	draw_colored_polygon(dpts, dk)
	var dd := KL_DEKSEL_D
	dd.a *= alpha
	draw_polyline(PackedVector2Array([dpts[0], dpts[1], dpts[2], dpts[3], dpts[0]]), dd,
		maxf(1.5, cel * 0.12), true)
	# a shine down the left of the glass
	var g0 := _draai(glas.position + Vector2(glas.size.x * 0.12, glas.size.y * 0.1), spil, hoek)
	var g1 := _draai(glas.position + Vector2(glas.size.x * 0.12, glas.size.y * 0.75), spil, hoek)
	var gl := KL_GLANS
	gl.a *= alpha * 0.8
	draw_line(g0, g1, gl, maxf(2.0, cel * 0.25), true)

## The measure: the cup (or dish, or bag) with its candies and its label.
func _teken_maat(cel: float) -> void:
	var m := _maat_punten(cel)
	var vak: Rect2 = m["vak"]
	var soort := str(_b.get("maat", "beker"))
	var dik := maxf(2.0, cel * WAND * 0.8)
	if soort == "zak":
		draw_rect(vak, KL_ZAK)
		draw_rect(vak, KL_ZAK_D, false, dik)
		# the twist and the ribbon on top
		var mid := Vector2(vak.get_center().x, vak.position.y)
		draw_circle(mid + Vector2(-cel * 0.5, -cel * 0.2), cel * 0.45, KL_LINT)
		draw_circle(mid + Vector2(cel * 0.5, -cel * 0.2), cel * 0.45, KL_LINT)
	else:
		draw_rect(vak, KL_BEKER)
		draw_rect(vak, KL_BEKER_D, false, dik)
	var i := 0
	for p in (m["punten"] as Array):
		_snoep(p, cel * 0.43, 1000 + i)
		i += 1
	if soort == "zak":
		# the bag is see-through plastic: a sheen over its candies
		var sheen := Color(1.0, 1.0, 1.0, 0.18)
		draw_rect(Rect2(vak.position, Vector2(vak.size.x * 0.3, vak.size.y)), sheen)
	_teken_label(m["label"], str(int(_b.get("inhoud", 10))))

## Loaded once: `laad_font` sets the font's fallbacks, which redraws everything
## that uses it — called from every `_draw` that never ends.
func _lettertype() -> Font:
	if _font == null:
		_font = UiThema.laad_font(true)
		if _font == null:
			_font = ThemeDB.fallback_font
	return _font

func _teken_label(r: Rect2, tekst: String) -> void:
	draw_rect(r, KL_LABEL)
	draw_rect(r, KL_LABEL_D, false, maxf(1.5, r.size.y * 0.06))
	if _lettertype() == null:
		return
	var fs := maxi(10, int(r.size.y * 0.72))
	var w := _font.get_string_size(tekst, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	while w > r.size.x * 0.92 and fs > 8:
		fs -= 1
		w = _font.get_string_size(tekst, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var hoog := _font.get_ascent(fs) - _font.get_descent(fs)
	draw_string(_font, Vector2(r.get_center().x - w * 0.5,
		r.get_center().y + hoog * 0.5 - _font.get_descent(fs) * 0.15),
		tekst, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, KL_TEKST)

# ------------------------------------------------------------- voor de tests

## Every candy in the jar (the real number of the turn).
func aantal_in_pot() -> int:
	return (_pot_punten(maxf(1.0, _cel()))["punten"] as Array).size()

## Every candy in the measure (its number, on its label too).
func aantal_in_maat() -> int:
	return (_maat_punten(maxf(1.0, _cel()))["punten"] as Array).size()

## Where the poured candies lie: {blokken, rijen, los}.
func rijen() -> Dictionary:
	return Beurt.rijen(int(_b.get("echt", 0)), int(_b.get("band", 4)))

## Is every candy in its row?
func gestort() -> bool:
	return om >= 1.0

func maat_soort() -> String:
	return str(_b.get("maat", ""))

func pot_vorm() -> String:
	return str(_b.get("vorm", ""))

## Where the poured candies lie, in pixels, and how big one is.
func rij_plekken() -> Dictionary:
	return _rij_punten(maxf(1.0, _cel()))

## The rectangles the view draws (for the layout tests): the glass, the measure.
func vlakken() -> Dictionary:
	var cel := maxf(1.0, _cel())
	return {"glas": _pot_punten(cel)["glas"], "maat": _maat_punten(cel)["vak"],
		"rijen": (_rij_punten(cel)["punten"] as Array).size()}
