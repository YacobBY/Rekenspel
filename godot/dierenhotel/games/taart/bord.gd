class_name TaartBord
extends Control
## The baking tray LARGE and straight on, while Pannenkoeken delen runs (the
## way `KoekjesBord` brings the baker's table forward).  On the stove the tray
## is a small voxel thing; this draws every pancake big enough to count: the
## tray with its stacks of ten and the loose ones, the number T on the rim,
## and under it two plates — each with its wedge picture (½ = half a disc, ¼ =
## a quarter) and, only after its right answer, its pile and its number.  In
## groep 5 the rest lies under a cover until the second card is right.  The
## same params as the model (`TaartBeurt.toestand` + `totaal`, `delen`), so the
## board can never show another number.
##
## Not a button: a tap goes through it (`kind: "eigen"`).

const KL_TAFEL := Color("#E2C094")
const KL_TAFEL_D := Color("#B98F62")
const KL_PLAAT := Color("#9EA4BA")
const KL_PLAAT_L := Color("#C9CCDC")
const KL_KOEK := Color("#E8B86A")
const KL_KOEK_D := Color("#C98F45")
const KL_KOEK_L := Color("#F6D9A0")
const KL_BORD := Color("#FFF7EC")
const KL_BORD_D := Color("#E8DCCB")
const KL_PUNT := Color("#F49AC1")
const KL_DEKSEL := Color("#D9DDE8")
const KL_DEKSEL_D := Color("#A9AFC2")
const KL_TEKST := Color("#4A3B33")

## In cells (one loose pancake = one cell).
const PAD := 0.4
const RIM := 0.3
const STAPEL_B := 1.3      ## a stack of ten: this wide ...
const STAPEL_H := 3.0      ## ... and this tall
const LOS_KOL := 5         ## loose pancakes: five in a row
const BORD := 3.6          ## a plate
const BORD_GAT := 0.6
const LABEL := 1.0         ## the number under a plate / on the rim

var p: Dictionary = {}
var meet: Callable = Callable()

func _init() -> void:
	name = "TaartBord"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE

func inhoud_maat() -> Vector2:
	var m: Vector2 = meet.call() if meet.is_valid() else custom_minimum_size
	if meet.is_valid():
		custom_minimum_size = Vector2.ZERO
	return Vector2(maxf(48.0, m.x), maxf(48.0, m.y))

func zet(params: Dictionary) -> void:
	p = params.duplicate(true)
	queue_redraw()

## Quarters of the tray under the cover now (groep 5 between the cards: 3).
func onder_deksel() -> int:
	return 3 if bool(p.get("deksel", false)) else 0

## The tray's inner size in cells for T pancakes (the size of the WHOLE tray,
## so the board never changes size during a turn).
static func _plaat_maat(q: Dictionary) -> Vector2:
	var t := maxi(1, int(q.get("totaal", q.get("plaat", 1))))
	@warning_ignore("integer_division")
	var tien := t / 10
	var w := float(tien) * STAPEL_B + float(LOS_KOL) + 0.4
	return Vector2(w + 2.0 * RIM, STAPEL_H + 2.0 * RIM)

static func cellen(q: Dictionary) -> Vector2:
	var pl := _plaat_maat(q)
	var borden := 2.0 * BORD + BORD_GAT
	var w := maxf(pl.x, borden)
	var h := LABEL + pl.y + BORD_GAT + BORD + LABEL
	return Vector2(w + 2.0 * PAD, h + 2.0 * PAD)

static func maat_bij(cel: float, q: Dictionary) -> Vector2:
	return (cellen(q) * cel).floor()

func _draw() -> void:
	var c := cellen(p)
	if c.x <= 0.0 or size.x <= 0.0:
		return
	var cel := minf(size.x / c.x, size.y / c.y)
	var o := (size - c * cel) * 0.5
	draw_rect(Rect2(o, c * cel), KL_TAFEL)
	draw_rect(Rect2(o, c * cel), KL_TAFEL_D, false, maxf(1.0, cel * 0.08))
	var font := get_theme_default_font()
	var fs := int(maxf(10.0, cel * 0.85))
	# the number over the tray: what lies ON it (T at the start, the rest
	# after a plate was served — played 2026-12-11: "24" over a tray of 12
	# read wrong); under the cover a "?", the rest is not to be counted yet
	var t := int(p.get("totaal", 0))
	var pl := _plaat_maat(p)
	var px := o.x + (c.x - pl.x) * 0.5 * cel
	var py := o.y + (PAD + LABEL) * cel
	var op := "?" if bool(p.get("deksel", false)) else str(int(p.get("plaat", t)))
	_tekst(font, Vector2(px + pl.x * cel * 0.5, py - cel * 0.15), op, fs)
	# the tray
	var plaat_r := Rect2(Vector2(px, py), pl * cel)
	draw_rect(plaat_r, KL_PLAAT_L)
	draw_rect(plaat_r.grow(-RIM * cel), KL_PLAAT)
	var n := int(p.get("plaat", t))
	@warning_ignore("integer_division")
	var tien := n / 10
	var los := n - tien * 10
	var x := px + RIM * cel + 0.2 * cel
	var bodem := py + (RIM + STAPEL_H) * cel
	if bool(p.get("deksel", false)):
		# groep 5 after card 1: the cover lies over THREE quarters of the tray
		# (two seams), the fourth quarter is an empty place — the ¾ that stays is
		# seen, not read (review 2026-12-13); the number stays hidden
		var r := plaat_r.grow(-RIM * cel * 0.5)
		var kw := r.size.x * 0.25
		var dek := Rect2(r.position, Vector2(kw * 3.0, r.size.y))
		draw_rect(Rect2(dek.position + Vector2(0, dek.size.y * 0.15), Vector2(dek.size.x, dek.size.y * 0.85)), KL_DEKSEL)
		draw_rect(Rect2(dek.position + Vector2(dek.size.x * 0.1, 0), Vector2(dek.size.x * 0.8, dek.size.y * 0.3)), KL_DEKSEL)
		draw_rect(Rect2(dek.position + Vector2(dek.size.x * 0.45, -cel * 0.4), Vector2(dek.size.x * 0.1, cel * 0.5)), KL_DEKSEL_D)
		var lijn := maxf(1.0, cel * 0.08)
		for j in [1, 2]:
			var sx := dek.position.x + kw * float(j)
			draw_line(Vector2(sx, dek.position.y + dek.size.y * 0.2), Vector2(sx, dek.end.y), KL_DEKSEL_D, lijn)
		var leeg := Rect2(Vector2(dek.end.x, r.position.y), Vector2(kw, r.size.y)).grow(-cel * 0.12)
		draw_rect(leeg, KL_DEKSEL_D, false, lijn)
	else:
		for i in tien:
			for laag in 10:
				var y := bodem - (laag + 1) * STAPEL_H / 10.0 * cel
				draw_rect(Rect2(Vector2(x, y), Vector2((STAPEL_B - 0.2) * cel, STAPEL_H / 10.0 * cel * 0.9)),
					KL_KOEK if laag % 2 == 0 else KL_KOEK_D)
			x += STAPEL_B * cel
		for j in los:
			@warning_ignore("integer_division")
			var rij := j / LOS_KOL
			var kol := j % LOS_KOL
			var m := Vector2(x + (kol + 0.5) * cel, bodem - (rij + 0.5) * cel)
			draw_circle(m, cel * 0.42, KL_KOEK_D)
			draw_circle(m, cel * 0.34, KL_KOEK)
			draw_circle(m + Vector2(-cel * 0.1, -cel * 0.1), cel * 0.1, KL_KOEK_L)
	# the plates, each with its wedge picture; the pile and the number only
	# once that plate holds its pancakes (after its right answer)
	var delen: Array = p.get("delen", [])
	var borden: Array = p.get("borden", [])
	var bx := o.x + (c.x - (2.0 * BORD + BORD_GAT)) * 0.5 * cel
	if bool(p.get("staand", false)) and delen.size() == 1:
		bx = o.x + (c.x - BORD) * 0.5 * cel      # an upright phone: the one plate in the middle
	var by := py + pl.y * cel + BORD_GAT * cel
	for i in 2:
		var deel := str(delen[i]) if i < delen.size() else ""
		if deel.is_empty():
			continue
		var m := Vector2(bx + (i * (BORD + BORD_GAT) + BORD * 0.5) * cel, by + BORD * 0.5 * cel)
		draw_circle(m, BORD * 0.5 * cel, KL_BORD_D)
		draw_circle(m, BORD * 0.44 * cel, KL_BORD)
		# the plate shows the pile of ITS OWN part (matched on `deel`, not on
		# the index), so a picture and its number can never disagree
		var vol_bord: Dictionary = {}
		for bd in borden:
			if str((bd as Dictionary).get("deel", "")) == deel:
				vol_bord = bd
				break
		var vol := not vol_bord.is_empty()
		_punt(m, BORD * 0.36 * cel, deel, KL_KOEK if vol else KL_PUNT.lightened(0.45),
			KL_KOEK_D if vol else KL_PUNT)
		var label := deel
		if vol:
			label = "%s = %d" % [deel, int(vol_bord.get("n", 0))]
		_tekst(font, Vector2(m.x, by + (BORD + LABEL * 0.9) * cel), label, fs)

## A wedge: half a disc for ½, a quarter for ¼, with the rest of the disc as a
## thin outline (the whole the part is cut from).
func _punt(m: Vector2, r: float, deel: String, kl: Color, rand: Color) -> void:
	draw_arc(m, r, 0.0, TAU, 40, rand, maxf(1.0, r * 0.06))
	var hoek := PI if deel == TaartBeurt.HALF else (PI * 0.5 if deel == TaartBeurt.KWART else TAU)
	var pts := PackedVector2Array([m])
	var stappen := 24
	for i in stappen + 1:
		var a := -PI * 0.5 + hoek * float(i) / float(stappen)
		pts.append(m + Vector2(cos(a), sin(a)) * r)
	draw_colored_polygon(pts, kl)
	draw_polyline(pts + PackedVector2Array([m]), rand, maxf(1.0, r * 0.06))

func _tekst(font: Font, midden: Vector2, s: String, fs: int) -> void:
	if font == null:
		return
	var w := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	draw_string(font, Vector2(midden.x - w * 0.5, midden.y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, KL_TEKST)
