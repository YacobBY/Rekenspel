class_name GroepsfotoBeeld
extends Control
## What the camera sees, LARGE and flat while De groepsfoto runs (as
## `SterrenKijker` for the telescope).  On the left the WAITING group: every
## animal of the photo — the guests in their own colour, the cuddly toys in
## teddy brown — in blocks of ten (two rows of five) and the loose ones, so T
## can be seen without counting one by one.  On the right the photo frame with
## the benches: d long plain benches (the number of rows is shown, never their
## length) or one bench with q seats (`volle`, `over`: the length is shown,
## never the number of rows nor the rest).  Only after the last right answer
## (`stel_op`) do the
## animals stand in their rows — and a rest beside the frame.  A miss changes
## nothing here (HOTEL.md §9).  Not a button: a tap goes through it.

const KL_ACHTER := Color("#1E2B55")
const KL_VLAK := Color("#F6EEDC")
const KL_RAND := Color("#E3B04B")
const KL_BANK := Color("#9A6B3F")
const KL_BANK_D := Color("#6E4A2A")
const KL_KNUFFEL := Color("#C68A4E")
const KL_KNUFFEL_D := Color("#8C5A2E")
const KL_FLITS := Color(1, 1, 1)
const KL_SOORT := {"hond": Color("#B07A4A"), "poes": Color("#F0A04B"), "konijn": Color("#E8E4F0"),
	"gans": Color("#FFFFFF"), "vos": Color("#E2632E"), "varken": Color("#F4A6B8"),
	"beer": Color("#9A6A44"), "kikker": Color("#7CC45C"), "pinguin": Color("#4E5F88"), "olifant": Color("#8FB0E0")}
const VERHOUDING := 2.0
const KOLOMMEN := 24.0       ## cells across: 11 waiting + 1 gap + 12 photo
const RIJEN := 13.0          ## cells high
const FOTO_X := 12.0         ## the photo frame starts here ...
const FOTO_B := 11.8         ## ... and is this wide
## An upright phone (`smal`): the same picture without the spare paper at the
## sides, and the animals a little larger in their cells — the view is as wide
## as the phone, and a cuddly toy must stay something a child can count.
const KOLOMMEN_SMAL := 22.1
const FOTO_X_SMAL := 11.0
const FOTO_B_SMAL := 10.9

var meet: Callable = Callable()
## The narrow layout of an upright phone, set by the game before `zet`.
var smal := false:
	set(w):
		smal = w
		queue_redraw()
var flits := 0.0:
	set(w):
		flits = w
		queue_redraw()

var _b: Dictionary = {}
var _soorten: Array = []
var _opgesteld := false
var _flits_tw: Tween = null

func _init() -> void:
	name = "GroepsfotoBeeld"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE

## How large `Hits` must put it down (`hits.gd:_maat_van`).
func inhoud_maat() -> Vector2:
	var m: Vector2 = meet.call() if meet.is_valid() else custom_minimum_size
	if meet.is_valid():
		custom_minimum_size = Vector2.ZERO
	return Vector2(maxf(48.0, m.x), maxf(48.0, m.y))

## The turn (`Beurt.maak`) and the kinds of the guests on the photo.
func zet(b: Dictionary, soorten: Array, opgesteld := false) -> void:
	_b = b.duplicate(true)
	_soorten = soorten.duplicate()
	_opgesteld = opgesteld
	if meet.is_valid():
		var m: Variant = meet.call()
		if m is Vector2:
			size = m
	queue_redraw()

## The last right answer: everyone in the rows (and the rest beside), a flash.
func stel_op() -> void:
	_opgesteld = true
	if _flits_tw != null:
		_flits_tw.kill()
		_flits_tw = null
	if Ui.rust_modus() or DisplayServer.get_name() == "headless" or not is_inside_tree():
		flits = 0.0
		queue_redraw()
		return
	_flits_tw = create_tween()
	_flits_tw.tween_interval(0.5)
	_flits_tw.tween_property(self, "flits", 1.0, 0.08).from(0.0)
	_flits_tw.tween_property(self, "flits", 0.0, 0.5)

static func verhouding() -> float:
	return VERHOUDING

## Cells across, for this layout.
func _kolommen() -> float:
	return KOLOMMEN_SMAL if smal else KOLOMMEN

func _foto_x() -> float:
	return FOTO_X_SMAL if smal else FOTO_X

func _foto_b() -> float:
	return FOTO_B_SMAL if smal else FOTO_B

## Air over the first row of the photo (the larger heads of `smal` stay inside the
## frame).
func _lucht() -> float:
	return 0.35 if smal else 0.0

## How wide a cuddly toy is drawn now, in frame units.
func knuffel_maat() -> float:
	return minf(size.x / _kolommen(), size.y / RIJEN) * 2.0 * (0.41 if smal else 0.34)

# ------------------------------------------------------------- voor de tests

func opgesteld() -> bool:
	return _opgesteld

## How many animals stand in the view (always T: nobody comes or goes).
func aantal_dieren() -> int:
	return _wachtend().size() + _in_rijen().size() + _ernaast().size()

## How many stand in the rows of the photo (0 before the last right answer).
func aantal_in_rijen() -> int:
	return _in_rijen().size()

## How many stand beside the frame (the rest; 0 before the last right answer).
func aantal_ernaast() -> int:
	return _ernaast().size()

## How many benches the frame shows, and how many seats are marked on them.
func banken() -> Dictionary:
	if _b.is_empty() or str(_b.get("soort", "")) == "niet":
		return {"banken": 0, "plekken": 0}
	if _opgesteld:
		var o := _opstelling()
		return {"banken": int(o["rijen"]), "plekken": 0}
	if een_bank(str(_b.get("soort", ""))):
		return {"banken": 1, "plekken": int(_b["per"])}
	return {"banken": int(_b["rijen"]), "plekken": 0}

## The kinds that show ONE bench with q seats (the row length is given, the
## number of rows is asked or needed): rows of q with a rest (groep 4).
static func een_bank(soort: String) -> bool:
	return soort in ["volle", "over"]

# ------------------------------------------------------------------ indeling

func _opstelling() -> Dictionary:
	var t := int(_b.get("T", 0))
	return {"rijen": int(_b.get("rijen", 1)), "per": int(_b.get("per", 0)),
		"rest": t - int(_b.get("rijen", 1)) * int(_b.get("per", 0))}

## The cells (in grid units) of the waiting group: blocks of ten in two columns.
func _wachtend() -> Array:
	var uit: Array = []
	if _b.is_empty() or _opgesteld:
		return uit
	var t := int(_b.get("T", 0))
	for i in t:
		@warning_ignore("integer_division")
		var blok := i / 10
		var j := i % 10
		var bx := float(blok % 2) * (5.4 if smal else 5.6)
		@warning_ignore("integer_division")
		var by := float(blok / 2) * 2.5
		uit.append(Vector2(0.5 + bx + float(j % 5), 0.6 + by + floorf(float(j) / 5.0)))
	return uit

func _in_rijen() -> Array:
	var uit: Array = []
	if _b.is_empty() or not _opgesteld:
		return uit
	var o := _opstelling()
	var d := int(o["rijen"])
	var q := int(o["per"])
	var stap := minf(1.0, (_foto_b() - 0.8) / float(maxi(1, q)))
	var eerst := 0.8 if smal else 0.5      # smal: over the marked seats, off the frame
	for r in d:
		for k in q:
			uit.append(Vector2(_foto_x() + eerst + float(k) * stap, 0.6 + _lucht() + float(r) * minf(1.2, 11.5 / float(maxi(1, d)))))
	return uit

func _ernaast() -> Array:
	var uit: Array = []
	if _b.is_empty() or not _opgesteld:
		return uit
	var o := _opstelling()
	for k in int(o["rest"]):
		uit.append(Vector2(1.5 + float(k % 5), 9.0 + floorf(float(k) / 5.0)))
	return uit

# ------------------------------------------------------------------ tekenen

func _draw() -> void:
	var w := size.x
	var h := size.y
	if w <= 1.0 or h <= 1.0:
		return
	var cel := minf(w / _kolommen(), h / RIJEN)
	var fx := _foto_x()
	var bank_b := _foto_b() - 0.6
	var o := Vector2((w - cel * _kolommen()) * 0.5, (h - cel * RIJEN) * 0.5)
	draw_rect(Rect2(Vector2.ZERO, size), KL_ACHTER)
	# the photo frame on the right
	var vlak := Rect2(o + Vector2(fx, 0.2) * cel, Vector2(_foto_b(), 12.6) * cel)
	draw_rect(vlak, KL_VLAK)
	draw_rect(vlak, KL_RAND, false, maxf(2.0, cel * 0.15))
	if _b.is_empty():
		return
	# the benches
	var soort := str(_b.get("soort", ""))
	if not _opgesteld and soort != "niet":
		if een_bank(soort):
			var q := int(_b["per"])
			var y := o.y + (1.2 + _lucht()) * cel
			draw_rect(Rect2(o.x + (fx + 0.3) * cel, y, float(q) * cel, cel * 0.35), KL_BANK)
			for k in q:
				draw_circle(Vector2(o.x + (fx + 0.8 + float(k)) * cel, y + cel * 0.17), cel * 0.12, KL_BANK_D)
		else:
			var d := int(_b["rijen"])
			var dy := minf(1.2, 11.5 / float(maxi(1, d)))
			for r in d:
				var y := o.y + (1.2 + _lucht() + float(r) * dy) * cel
				draw_rect(Rect2(o.x + (fx + 0.3) * cel, y, bank_b * cel, cel * 0.3), KL_BANK)
	elif _opgesteld:
		var od := _opstelling()
		var dy2 := minf(1.2, 11.5 / float(maxi(1, int(od["rijen"]))))
		for r in int(od["rijen"]):
			var y := o.y + (1.2 + _lucht() + float(r) * dy2) * cel
			draw_rect(Rect2(o.x + (fx + 0.3) * cel, y, bank_b * cel, cel * 0.3), KL_BANK)
	# the animals: the guests first, then the cuddly toys
	var plekken: Array = _wachtend() + _in_rijen() + _ernaast()
	for i in plekken.size():
		var p: Vector2 = o + (plekken[i] as Vector2) * cel
		var kl: Color = KL_KNUFFEL
		var gast := i < _soorten.size()
		if gast:
			kl = KL_SOORT.get(str(_soorten[i]), KL_KNUFFEL)
		var r := cel * ((0.46 if gast else 0.41) if smal else (0.42 if gast else 0.34))
		draw_circle(p + Vector2(-r * 0.6, -r * 0.7), r * 0.38, kl.darkened(0.15))
		draw_circle(p + Vector2(r * 0.6, -r * 0.7), r * 0.38, kl.darkened(0.15))
		draw_circle(p, r, kl)
		draw_circle(p + Vector2(-r * 0.35, -r * 0.1), r * 0.12, Color("#222222"))
		draw_circle(p + Vector2(r * 0.35, -r * 0.1), r * 0.12, Color("#222222"))
		if not gast:
			draw_circle(p + Vector2(0, r * 0.3), r * 0.22, KL_KNUFFEL_D)
	if flits > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(KL_FLITS, 0.85 * flits))
