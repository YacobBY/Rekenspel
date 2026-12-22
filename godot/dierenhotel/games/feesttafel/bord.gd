class_name FeesttafelBord
extends Control
## The growing pattern LARGE and seen from above, while Tafels aan elkaar runs
## (the way `hekjes` brings its bed forward with `HekjesPlan`).  On the roof
## terrace a table is four voxels: on a phone a stool is a speck.  This draws
## the pattern flat: a row of 1, 2 and 3 tables pushed together with their
## stools and the count beside each row; groep 5 also a row of ten tables under
## the sign "10 tafels: 22 stoelen" (the rule for ten).  Once the right answer
## is in, the party row of t tables fills in the same order as the world
## (`FeesttafelBeurt.stoel`).
##
## Not a button: a tap goes through it.  `Hits` puts it down (`kind: "eigen"`);
## its size it asks the game at every placement (`meet`).

const KL_PAPIER := Color("#FFF7EC")
const KL_PAPIER_D := Color("#E8DCCB")
const KL_TAFEL := Color("#FFFFFF")
const KL_TAFEL_D := Color("#E2C094")
const KL_HEM := Color("#F5B0C2")
const KL_KRUK := Color("#84B4D8")
const KL_KRUK_L := Color("#A9D3F0")
const KL_TAART := Color("#F2C14E")
const KL_INKT := Color("#4A3B33")
const KL_SCHADUW := Color(0.29, 0.231, 0.2, 0.16)

## In cells (one table = one cell):
const PAD := 0.5
const KOP := 0.8           ## room for a head stool at each end
const RIJ_H := 2.4         ## a row: the table and a stool on both sides (play-test 2026-12-11: 1.9 let the stools of two rows touch)
const GAT := 0.6           ## between two rows
const TEKST_H := 0.8       ## the sign over the row of ten
const LABEL := 1.6         ## the count right of a row

## An upright phone (`staand`): the three rows of the pattern side by side with
## their count over them, under them the row of ten under its sign, and the party
## row over the whole width at a size of its own — a stool of the row of ten was
## three millimetres when the rows stood under each other beside the host.
const TUSSEN := 0.5        ## between two groups on the top line, and between two lines
const KOP_H := 0.95        ## the count over a group
const RAND_S := 0.4

var staand := false:
	set(w):
		staand = w
		queue_redraw()
var p: Dictionary = {}
var meet: Callable = Callable()
var _font: Font = null

func _init() -> void:
	name = "FeesttafelBord"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE

func inhoud_maat() -> Vector2:
	var m: Vector2 = meet.call() if meet.is_valid() else custom_minimum_size
	if meet.is_valid():
		custom_minimum_size = Vector2.ZERO
	return Vector2(maxf(48.0, m.x), maxf(48.0, m.y))

## Show this (`spel.gd:bord_params`): k, rij [1, 2, 3 →  stoelen], basis,
## basis_stoelen (0 = no row of ten), t, gezet, kruk, af.
func zet(params: Dictionary) -> void:
	p = params.duplicate(true)
	queue_redraw()

## The rows to draw: {t, kruk, label, bordje}.
static func rijen(q: Dictionary) -> Array:
	var k := 4 if int(q.get("k", 2)) == 4 else 2
	var uit: Array = []
	for t in [1, 2, 3]:
		var s := FeesttafelBeurt.stoelen(t, k)
		uit.append({"t": t, "kruk": s, "label": str(s), "bordje": ""})
	var basis := int(q.get("basis", 0))
	if basis > 0:
		uit.append({"t": basis, "kruk": FeesttafelBeurt.stoelen(basis, k),
			"label": str(FeesttafelBeurt.stoelen(basis, k)),
			"bordje": FeesttafelBeurt.T_BASIS % [basis, FeesttafelBeurt.stoelen(basis, k)]})
	var gezet := int(q.get("gezet", 0))
	if gezet > 0:
		var t := int(q.get("t", 0))
		var kruk := int(q.get("kruk", 0)) if gezet >= t else 0
		uit.append({"t": gezet, "vol": t, "kruk": kruk,
			"label": str(FeesttafelBeurt.stoelen(t, k)) if bool(q.get("af", false)) else "",
			"bordje": "", "feest": true})
	return uit

## The size of the board in cells for these params.
static func cellen(q: Dictionary) -> Vector2:
	var breed := 3
	var hoog := 0.0
	for r in rijen(q):
		breed = maxi(breed, int(r.get("vol", r["t"])))
		hoog += RIJ_H + GAT + (TEKST_H if not str(r["bordje"]).is_empty() else 0.0)
	return Vector2(2.0 * PAD + 2.0 * KOP + float(breed) + LABEL, 2.0 * PAD + hoog - GAT)

## The upright layout for a place of `vak`: {cel, feest (the party row's own
## cell), maat}.
static func staand_maat(q: Dictionary, vak: Vector2) -> Dictionary:
	var lijst := rijen(q)
	var top := -TUSSEN
	var cel := CEL_STAAND_MAX
	var hoog := 2.0 * RAND_S + KOP_H + RIJ_H
	var feest := 0.0
	for r in lijst:
		if bool(r.get("feest", false)):
			feest = vak.x / (float(int(r["vol"])) + 2.0 * KOP + 2.0 * RAND_S)
		elif str(r["bordje"]).is_empty():
			top += float(int(r["t"])) + 2.0 * KOP + TUSSEN
		else:
			cel = minf(cel, vak.x / (float(int(r["t"])) + 2.0 * KOP + 2.0 * RAND_S))
			hoog += TUSSEN + TEKST_H + RIJ_H
	cel = minf(cel, vak.x / (top + 2.0 * RAND_S))
	feest = minf(feest, cel)
	var samen := cel * hoog + feest * (TUSSEN + KOP_H + RIJ_H)
	if samen > vak.y:
		cel *= vak.y / samen
		feest *= vak.y / samen
		samen = vak.y
	return {"cel": cel, "feest": feest, "maat": Vector2(vak.x, samen).floor()}

const CEL_STAAND_MAX := 44.0

static func maat_bij(cel: float, q: Dictionary) -> Vector2:
	return (cellen(q) * cel).floor()

func _cel() -> float:
	var c := cellen(p)
	return minf(size.x / c.x, size.y / c.y)

func _draw() -> void:
	if size.x < 16.0 or size.y < 16.0 or p.is_empty():
		return
	var cel := _cel()
	var heel := Rect2(Vector2.ZERO, size)
	draw_style_box(_vlak(KL_SCHADUW, cel * 0.45), heel.grow_individual(0, 0, 0, cel * 0.1))
	draw_style_box(_vlak(KL_PAPIER_D, cel * 0.4), heel)
	draw_style_box(_vlak(KL_PAPIER, cel * 0.35), heel.grow_individual(0, 0, 0, -cel * 0.1))
	if staand:
		_teken_staand()
		return
	var o := (size - cellen(p) * cel) * 0.5
	var k := 4 if int(p.get("k", 2)) == 4 else 2
	var y := o.y + PAD * cel
	var f := _lettertype()
	for r in rijen(p):
		if not str(r["bordje"]).is_empty():
			_tekst(f, str(r["bordje"]), Rect2(Vector2(o.x + PAD * cel, y),
				Vector2(size.x - 2.0 * (o.x + PAD * cel), TEKST_H * cel)), cel * 0.55)
			y += TEKST_H * cel
		var links := Vector2(o.x + (PAD + KOP) * cel, y + RIJ_H * 0.5 * cel - 0.5 * cel)
		_teken_rij(links, cel, int(r["t"]), int(r.get("vol", r["t"])), k, int(r["kruk"]),
			bool(r.get("feest", false)))
		if not str(r["label"]).is_empty():
			var bx := o.x + (cellen(p).x - PAD - LABEL) * cel
			_tekst(f, str(r["label"]), Rect2(Vector2(bx, y), Vector2(LABEL * cel, RIJ_H * cel)), cel * 0.8)
		y += (RIJ_H + GAT) * cel

## The upright layout (`staand_maat`), every line in the middle.
func _teken_staand() -> void:
	var lay := staand_maat(p, size)
	var cel := float(lay["cel"])
	var k := 4 if int(p.get("k", 2)) == 4 else 2
	var f := _lettertype()
	var lijst := rijen(p)
	var top := -TUSSEN
	for r in lijst:
		if str(r["bordje"]).is_empty() and not bool(r.get("feest", false)):
			top += float(int(r["t"])) + 2.0 * KOP + TUSSEN
	var x := (size.x - top * cel) * 0.5
	var y := RAND_S * cel
	for r in lijst:
		var t := int(r["t"])
		if bool(r.get("feest", false)) or not str(r["bordje"]).is_empty():
			continue
		var b := (float(t) + 2.0 * KOP) * cel
		_tekst(f, str(r["label"]), Rect2(x, y, b, KOP_H * cel), cel * 0.85)
		_teken_rij(Vector2(x + KOP * cel, y + (KOP_H + (RIJ_H - 1.0) * 0.5) * cel), cel, t, t, k,
			int(r["kruk"]), false)
		x += b + TUSSEN * cel
	y += (KOP_H + RIJ_H + TUSSEN) * cel
	for r in lijst:
		var t := int(r["t"])
		if str(r["bordje"]).is_empty():
			continue
		_tekst(f, str(r["bordje"]), Rect2(0.0, y, size.x, TEKST_H * cel), maxf(12.0, cel * 0.62))
		_teken_rij(Vector2((size.x - float(t) * cel) * 0.5, y + (TEKST_H + (RIJ_H - 1.0) * 0.5) * cel),
			cel, t, t, k, int(r["kruk"]), false)
		y += (TEKST_H + RIJ_H + TUSSEN) * cel
	for r in lijst:
		if not bool(r.get("feest", false)):
			continue
		var c := float(lay["feest"])
		var vol := int(r["vol"])
		if not str(r["label"]).is_empty():
			_tekst(f, str(r["label"]), Rect2(0.0, y, size.x, KOP_H * c), c * 0.95)
		_teken_rij(Vector2((size.x - float(vol) * c) * 0.5, y + (KOP_H + (RIJ_H - 1.0) * 0.5) * c), c,
			int(r["t"]), vol, k, int(r["kruk"]), true)

## One row: `gezet` tables of a row of `vol`, from the left, and `kruk` stools
## round it in the counting order.
func _teken_rij(links: Vector2, cel: float, gezet: int, vol: int, k: int, kruk: int, feest: bool) -> void:
	for i in gezet:
		var r := Rect2(links + Vector2(float(i) * cel, 0.0), Vector2(cel, cel))
		draw_rect(r, KL_TAFEL_D)
		draw_rect(r.grow(-maxf(1.0, cel * 0.06)), KL_TAFEL)
		draw_rect(Rect2(r.position, Vector2(cel, cel * 0.1)), KL_HEM)
		draw_rect(Rect2(r.position + Vector2(0.0, cel * 0.9), Vector2(cel, cel * 0.1)), KL_HEM)
		if feest and kruk > 0:
			draw_circle(r.get_center(), cel * 0.16, KL_TAART)
	var straal := cel * (0.17 if k == 4 else 0.22)
	for i in kruk:
		var q := FeesttafelBeurt.stoel(i, vol, k)
		var m := links + Vector2(q.x * cel, q.y * cel)
		if q.y <= 0.0:
			m.y -= cel * 0.38
		elif q.y >= 1.0:
			m.y += cel * 0.38
		elif q.x <= 0.0:
			m.x -= cel * 0.38
		else:
			m.x += cel * 0.38
		draw_circle(m, straal + 1.2, KL_KRUK)
		draw_circle(m, straal, KL_KRUK_L)

func _lettertype() -> Font:
	if _font == null:
		_font = UiThema.laad_font(true)
		if _font == null:
			_font = ThemeDB.fallback_font
	return _font

func _tekst(f: Font, t: String, r: Rect2, hoog: float, kl := KL_INKT) -> void:
	if f == null:
		return
	var maat := maxi(10, int(hoog))
	var asc := f.get_ascent(maat)
	var desc := f.get_descent(maat)
	var y := r.position.y + (r.size.y + asc - desc) * 0.5
	draw_string(f, Vector2(r.position.x, y), t, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, maat, kl)

func _vlak(kl: Color, hoek: float) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = kl
	s.set_corner_radius_all(int(hoek))
	s.anti_aliasing = true
	return s
