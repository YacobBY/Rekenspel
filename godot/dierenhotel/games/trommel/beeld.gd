class_name TrommelBeeld
extends Control
## The biscuit tin LARGE and straight on, while De koekjestrommel runs (the
## way the snoeppot brings its jar forward, `SnoeppotGlas`).  Left the open tin
## with EVERY biscuit of the turn in it (T, in rows of ten with a gap after
## five — or rows of nine, see `rij`) and T on its label; right the plates of
## the guests, each with its portion of one day (p biscuits).  Nothing else: no
## day boxes before the right answer, nothing that changes after a miss
## (HOTEL.md §9).
##
## After the right answer (`speel_dagen`) the days go by: per day d biscuits
## leave the tin, a day box with ☀ and its number appears under the tin.
## Groep 4: the tin ends empty.  Groep 5: the lid goes ON first (`deksel`), so
## the rest stays hidden — it is the question of the second card; it opens
## (`open_rest`) only after that one is right.
##
## Not a button: a tap goes through it (`kind: "eigen"`, sized by `meet`).

const KL_ACHTER := Color("#FFF6EE")
const KL_ACHTER_D := Color("#EBD9C6")
const KL_BLIK := Color("#6FA8DC")
const KL_BLIK_D := Color("#4A86BF")
const KL_BAND := Color("#FFD86B")
const KL_KOEK := Color("#D9A066")
const KL_KOEK_D := Color("#9C6A3A")
const KL_BORD := Color("#FFFFFF")
const KL_BORD_D := Color("#D8C8B8")
const KL_DAG := Color("#FFE7A3")
const KL_DAG_D := Color("#D9B24F")
const KL_TEKST := Color("#5A3A28")
const DAG_S := 0.45           ## seconds per day of the time-lapse

## In cells (one biscuit = one cell):
const PAD := 0.7
const RIJ := 10
const SPLEET := 0.5
const GAT := 1.6               ## between the tin and the plates
const BORD := 3.4              ## a plate's diameter
const BORD_KOL := 2            ## plates per row
const LABEL := 1.6             ## the label over the tin
const DAGRIJ := 1.8            ## the row of day boxes under the tin
const KOEK_BORD := 0.36        ## a biscuit's radius on a plate

var meet: Callable = Callable()
## Days gone by (0 … D); a float during the time-lapse.
var dag := 0.0:
	set(w):
		dag = w
		queue_redraw()
var deksel := false:
	set(w):
		deksel = w
		queue_redraw()

var _b: Dictionary = {}
var _tw: Tween = null

func _init() -> void:
	name = "TrommelBeeld"
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE

func inhoud_maat() -> Vector2:
	var m: Vector2 = meet.call() if meet.is_valid() else custom_minimum_size
	if meet.is_valid():
		custom_minimum_size = Vector2.ZERO
	return Vector2(maxf(48.0, m.x), maxf(48.0, m.y))

## The turn to show; `gezien` = the days already played (a reload after the
## first card in groep 5 shows the days and the closed lid again).
func zet(b: Dictionary, gezien: int, dicht: bool) -> void:
	_b = b
	if _tw != null and _tw.is_valid():
		_tw.kill()
	dag = float(gezien)
	deksel = dicht
	queue_redraw()

## Biscuits per row in the tin.  Ten with a gap after five, unless the day's
## portion d fits that pattern: with d = 5, 10, 15 or 20 (or 2) every half row,
## row or pair of rows is a whole number of days, so the answer could be
## counted off the rows before the tap (review 2026-12-11).  Then rows of nine
## without a gap: no d of this game (2 … 20, never 3, 9 or 18 there) is a
## divisor or a multiple of nine.
static func rij(b: Dictionary) -> int:
	var d := int(b.get("per_dag", 0))
	for w in [RIJ, 9, 7]:
		if not telbaar(d, w):
			return w
	return RIJ

## The column after which the gap falls (0: no gap).
static func spleet_na(w: int) -> int:
	return 5 if w == RIJ else 0

## True when rows of `w` (with their gap) line up with days of `d` biscuits:
## a row, a half row or a day would then be a whole number of the other.
static func telbaar(d: int, w: int) -> bool:
	if d <= 0 or w <= 0:
		return false
	var deel := spleet_na(w) if spleet_na(w) > 0 else w
	return deel % d == 0 or d % deel == 0 or w % d == 0 or d % w == 0

## Where the p biscuits of one plate lie, in cells from the plate's middle:
## one in the middle, a ring up to six, from seven one in the middle and the
## rest on a wider ring — never two on top of each other (review 2026-12-11:
## 8 or 9 on one ring overlapped).
static func bord_punten(p: int) -> Array:
	var uit: Array = []
	if p <= 1:
		return [Vector2.ZERO] if p == 1 else uit
	var ring := p
	var straal := BORD * 0.24
	if p >= 7:
		uit.append(Vector2.ZERO)
		ring = p - 1
		straal = BORD * 0.29
	for j in ring:
		var hoek := TAU * float(j) / float(ring)
		uit.append(Vector2(cos(hoek), sin(hoek)) * straal)
	return uit

## The size in cells: {w, h}.
static func cellen(b: Dictionary) -> Vector2:
	var t := int(b.get("totaal", 10))
	var n := int(b.get("n", 1))
	var w_rij := rij(b)
	var rijen := maxi(1, ceili(float(t) / float(w_rij)))
	var blik_w := float(w_rij) + (SPLEET if spleet_na(w_rij) > 0 else 0.0) + PAD * 2.0
	var blik_h := float(rijen) + LABEL + PAD * 2.0
	var borden_r := ceili(float(n) / float(BORD_KOL))
	var bord_w := float(BORD_KOL) * BORD + 0.4
	var bord_h := float(borden_r) * BORD
	var w := PAD + blik_w + GAT + bord_w + PAD
	var h := PAD + maxf(blik_h, bord_h) + DAGRIJ + PAD
	return Vector2(w, h)

static func verhouding(b: Dictionary) -> float:
	var c := cellen(b)
	return c.x / maxf(1.0, c.y)

## The biscuits still in the tin after `dag` whole days.
func over() -> int:
	if _b.is_empty():
		return 0
	return maxi(0, int(_b["totaal"]) - int(floor(dag)) * int(_b["per_dag"]))

func dagen_getoond() -> int:
	return int(floor(dag))

## The time-lapse after a right answer: day after day, `klaar` when done.
func speel_dagen(rust: bool) -> float:
	var doel := float(int(_b.get("dagen", 0)))
	if rust:
		dag = doel
		return 0.0
	if _tw != null and _tw.is_valid():
		_tw.kill()
	_tw = create_tween()
	var duur := DAG_S * maxf(1.0, doel - dag)
	_tw.tween_property(self, "dag", doel, duur)
	return duur

func _draw() -> void:
	if _b.is_empty():
		return
	var c := cellen(_b)
	var cel := minf(size.x / c.x, size.y / c.y)
	if cel <= 0.0:
		return
	var o := (size - c * cel) * 0.5
	draw_rect(Rect2(Vector2.ZERO, size), KL_ACHTER)
	draw_rect(Rect2(Vector2.ZERO, size), KL_ACHTER_D, false, 2.0)
	var font := get_theme_default_font()
	var t := int(_b["totaal"])
	var w_rij := rij(_b)
	var na := spleet_na(w_rij)
	var spleet := SPLEET if na > 0 else 0.0
	var rijen := maxi(1, ceili(float(t) / float(w_rij)))
	# --- the tin
	var bx := o.x + PAD * cel
	var by := o.y + PAD * cel
	var bw := (float(w_rij) + spleet + PAD * 2.0) * cel
	var bh := (float(rijen) + LABEL + PAD * 2.0) * cel
	draw_rect(Rect2(bx, by + LABEL * cel, bw, bh - LABEL * cel), KL_BLIK)
	draw_rect(Rect2(bx, by + LABEL * cel, bw, bh - LABEL * cel), KL_BLIK_D, false, maxf(2.0, cel * 0.15))
	# the label with T
	var lw := cel * 4.0
	var lr := Rect2(bx + (bw - lw) * 0.5, by, lw, LABEL * cel * 0.9)
	draw_rect(lr, KL_BAND)
	draw_rect(lr, KL_TEKST, false, 1.5)
	var fs := int(clampf(cel * 1.1, 10.0, 40.0))
	var tekst := str(t)
	var tm := font.get_string_size(tekst, HORIZONTAL_ALIGNMENT_CENTER, -1, fs)
	draw_string(font, Vector2(lr.position.x + (lr.size.x - tm.x) * 0.5, lr.position.y + lr.size.y * 0.5 + fs * 0.35),
		tekst, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, KL_TEKST)
	var binnen := Rect2(bx + PAD * cel, by + (LABEL + PAD) * cel, (float(w_rij) + spleet) * cel, float(rijen) * cel)
	if deksel:
		draw_rect(binnen.grow(cel * 0.4), KL_BLIK_D)
		draw_rect(Rect2(binnen.get_center() - Vector2(cel, cel * 0.4), Vector2(cel * 2.0, cel * 0.8)), KL_BAND)
	else:
		var n_over := over()
		for i in n_over:
			@warning_ignore("integer_division")
			var regel := i / w_rij
			var kol := i % w_rij
			var x := binnen.position.x + (float(kol) + (spleet if na > 0 and kol >= na else 0.0) + 0.5) * cel
			var y := binnen.position.y + (float(regel) + 0.5) * cel
			_koek(Vector2(x, y), cel * 0.42)
	# --- the plates, each with its portion of one day
	var px := bx + bw + GAT * cel
	var n := int(_b["n"])
	var p := int(_b["per"])
	for i in n:
		var kol := i % BORD_KOL
		@warning_ignore("integer_division")
		var brij := i / BORD_KOL
		var mid := Vector2(px + (float(kol) + 0.5) * BORD * cel, by + (float(brij) + 0.5) * BORD * cel)
		draw_circle(mid, BORD * cel * 0.46, KL_BORD_D)
		draw_circle(mid, BORD * cel * 0.42, KL_BORD)
		for punt in bord_punten(p):
			_koek(mid + (punt as Vector2) * cel, cel * KOEK_BORD)
	# --- the days gone by (only after the right answer)
	var dagen := dagen_getoond()
	var dy := by + bh + cel * 0.2
	var dw := minf(cel * 1.6, (size.x - o.x - bx) / maxf(1.0, float(dagen)) - 2.0)
	for i in dagen:
		var r := Rect2(bx + float(i) * (dw + 2.0), dy, dw, DAGRIJ * cel * 0.8)
		draw_rect(r, KL_DAG)
		draw_rect(r, KL_DAG_D, false, 1.5)
		var fs2 := int(clampf(dw * 0.5, 8.0, 28.0))
		var s := str(i + 1)
		var sm := font.get_string_size(s, HORIZONTAL_ALIGNMENT_CENTER, -1, fs2)
		draw_string(font, Vector2(r.position.x + (r.size.x - sm.x) * 0.5, r.position.y + r.size.y * 0.5 + fs2 * 0.35),
			s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs2, KL_TEKST)

func _koek(mid: Vector2, r: float) -> void:
	draw_circle(mid, r, KL_KOEK)
	draw_circle(mid + Vector2(-r * 0.3, -r * 0.2), r * 0.16, KL_KOEK_D)
	draw_circle(mid + Vector2(r * 0.3, r * 0.1), r * 0.14, KL_KOEK_D)
	draw_circle(mid + Vector2(-r * 0.05, r * 0.4), r * 0.12, KL_KOEK_D)
