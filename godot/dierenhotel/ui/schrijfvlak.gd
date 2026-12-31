class_name UiSchrijfvlak
extends Control
## Het schrijfvlak (2026-12-27; het idee komt uit Leesspel en Baab, waar schrijven
## met je vinger het hart van het spel is): the child WRITES the answer with a
## finger, one digit per box, instead of tapping one of four numbers.  Nothing to
## guess from, and writing a number is itself what a child of groep 4 practises
## (which digit is the ten: "zevenentwintig" is 2 and then 7).
##
##   var vlak := UiSchrijfvlak.new()
##   vlak.oordeel.connect(func(uit: Dictionary) -> void: ...)
##   vlak.mag = func() -> bool: return ...      # may the child write right now
##   vlak.vraag(2, 42)                          # two boxes, the answer is 42
##
## `oordeel(uit)` comes when the vlak has read what stands there:
##   {"soort": "goed", "getal": 42}        the answer; it stands there in gold, the vlak is shut
##   {"soort": "mis", "getal": 36}         another number, read for certain; it shows
##                                         what it read for a moment and wipes itself
##   {"soort": "onleesbaar"}               a box it cannot read: that box wipes itself,
##                                         NEVER a miss (the reader may be the one who is wrong)
##
## Forgiving, the way a teacher is who knows what should stand there
## (`core/schrijver.gd`): the right digit may be wobbly, slanted or mirrored, it
## may stand in the wrong box (a 7 in the tens' box for the answer 7), and a
## nought in front is no mistake.  But another digit is never the right one.
##
## There is no "ready" button (R1: confirming is play, not maths).  The vlak looks
## by itself: SNEL_S after the finger left it is right at once when the answer
## stands there; after OORDEEL_S it reads what does stand there.  A number with
## fewer digits than the answer gets HALF_S (the second digit may still come),
## and a beginning that IS right waits as long as the child needs.

signal oordeel(uit: Dictionary)
## After a miss the vlak has wiped itself: the child may write again.
signal weer_open()

const SNEL_S := 0.45
const OORDEEL_S := 1.6
const HALF_S := 4.0
## A FORGOTTEN NOUGHT (54 for 9 × 60) is a right beginning of the answer and waited
## for ever, with a child who thought it was done (play round, 2026-12-31).  After
## this long without a stroke it is read as the number that stands there; right
## away, after the usual wait, when it stands in the units' box.
const NUL_S := 10.0
const MIS_S := 1.3            ## what was read stands this long before it is wiped
const WIS_S := 0.35           ## a wipe
const SCHUD_S := 0.4
const KLEIN := 0.14           ## a stroke smaller than this part of a box is a touch, not a line
const STOF_MAX := 60

const LEI_RAND := 6.0          ## the wooden rim of the vlak's own slate
const LEI_BINNEN := 4.0        ## air between the rim and the boxes
const KL_LEI := Color("#3F6F5C")
const KL_LEI_D := Color("#386352")
const KL_HOUT := Color("#C89A6B")
const KL_HOUT_D := Color("#A97C50")
const KL_KRIJT := Color("#F7F4EA")
const KL_GOUD := Color("#FFD966")
const KL_HOKJE := Color(1, 1, 1, 0.07)
const KL_RAND := Color(0.97, 0.96, 0.92, 0.55)
const KL_LIJN := Color(0.97, 0.96, 0.92, 0.22)
const KL_LETTER := Color(0.97, 0.96, 0.92, 0.6)

## Over the boxes of a number of two to four digits: duizendtallen,
## honderdtallen, tientallen, eenheden, as on the place-value chart at school.
const PLAATS := ["D", "H", "T", "E"]
const HOKJES_MAX := 4

var hokjes := 2
var goed := 0
## A slate of its own under the boxes (a wooden rim, green slate): for a vlak
## that does not lie on a game's board but in the panel of an upright phone.
var lei := false:
	set(v):
		lei = v
		queue_redraw()
## A faint ✍ over the empty boxes: "write here" without a word, for a vlak that
## stands where four buttons used to (a number card's strip, `UiKeuzes`).
var wenk := false:
	set(v):
		wenk = v
		queue_redraw()
const WENK := "✍"
## May the child write now?  (Not during the pause after a miss, not while the
## animal naps.)  Not valid = always.
var mag: Callable = Callable()
## Called at the first point of every stroke and while it grows (a sound).
var op_krijt: Callable = Callable()
## The clock of the vlak in seconds, for a test (`verstrijk`).
var klok_uit := false

var _lijnen: Array = []          ## [{"hokje": int, "p": PackedVector2Array}]
var _pen := PackedVector2Array()
var _pen_neer := false
var _stil := 0.0
var _snel_gekeken := false
var _gelezen: Dictionary = {}    ## what `_lees()` said about the lines as they stand now
var _slot := false
var _netjes := ""                ## digits shown tidily (right-aligned), "" = the child's own lines
var _netjes_kl := KL_KRIJT
var _mis_tot := -1.0
var _vaag: Array = []            ## lines that fade away: [{"p", "t"}]
var _schud: Dictionary = {}      ## box -> seconds left
var _stof: Array = []            ## [{"p": Vector2, "v": Vector2, "t": float}]
var _nu := 0.0
var _krijt_weg := 0.0

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_NONE

# ------------------------------------------------------------------- de vraag

## A new question: `n` boxes (1..4), the answer is `antwoord`.  Empty and open.
func vraag(n: int, antwoord: int) -> void:
	hokjes = clampi(n, 1, HOKJES_MAX)
	goed = antwoord
	_slot = false
	_netjes = ""
	_mis_tot = -1.0
	_wis_alles(false)
	queue_redraw()

## Shut, with `getal` standing there tidily in gold: a question that is answered.
func toon_goed(getal: int) -> void:
	_wis_alles(false)
	_slot = true
	_netjes = str(getal)
	_netjes_kl = KL_GOUD
	_mis_tot = -1.0
	queue_redraw()

## Shut for `s` seconds with `getal` standing there in chalk — what the vlak read
## as ANOTHER number — and then wiped and open again (`weer_open`).  For a vlak
## that was built again while its miss still showed (a game that draws its card
## again after a miss): the child must see what the board read.
func toon_mis(getal: int, s: float) -> void:
	_wis_alles(false)
	_slot = true
	_netjes = str(getal)
	_netjes_kl = KL_KRIJT
	_mis_tot = _nu + maxf(0.05, s)
	queue_redraw()

func is_dicht() -> bool:
	return _slot

func is_leeg() -> bool:
	return _lijnen.is_empty() and not _pen_neer

# ------------------------------------------------------------------- de maten

## Box `i` (0 = left) in the vlak's own coordinates.
func hokje_rect(i: int) -> Rect2:
	return hokje_in(size, hokjes, i, lei)

## Box `i` of `n` on a vlak of this size (static: a game sizes its board by it).
## `met_lei`: the vlak draws its own slate, the boxes lie inside its rim.
static func hokje_in(maat: Vector2, n: int, i: int, met_lei := false) -> Rect2:
	var inzet := LEI_RAND + LEI_BINNEN if met_lei else 0.0
	var vak := Rect2(Vector2(inzet, inzet), maat - Vector2(2.0 * inzet, 2.0 * inzet))
	var kop := kop_hoog(vak.size, n)
	var gat := maxf(6.0, vak.size.x * 0.03)
	var hoog := maxf(8.0, vak.size.y - kop)
	var breed := minf((vak.size.x - gat * (n - 1)) / n, hoog * 0.86)
	var totaal := breed * n + gat * (n - 1)
	var links := vak.position.x + (vak.size.x - totaal) * 0.5
	return Rect2(links + i * (breed + gat), vak.position.y + kop, breed, hoog)

static func kop_hoog(maat: Vector2, n: int) -> float:
	return clampf(maat.y * 0.13, 12.0, 22.0) if n > 1 else 0.0

func _kop_hoog() -> float:
	var inzet := LEI_RAND + LEI_BINNEN if lei else 0.0
	return kop_hoog(size - Vector2(2.0 * inzet, 2.0 * inzet), hokjes)

## As a hotspot of its own (`kind: "eigen"`): `Hits` gives it its cell in the
## panel; this is its size anywhere else.
func inhoud_maat() -> Vector2:
	custom_minimum_size = Vector2.ZERO
	return Vector2(260.0, 132.0)

func _dik() -> float:
	return clampf(hokje_rect(0).size.y * 0.07, 4.0, 11.0)

## Which box a line belongs to: where its middle lies.
func _hokje_van(p: PackedVector2Array) -> int:
	var k := Schrijver.kader([p]).get_center()
	var beste := 0
	var ver := INF
	for i in hokjes:
		var r := hokje_rect(i)
		var d := absf(k.x - r.get_center().x)
		if d < ver:
			ver = d
			beste = i
	return beste

# ------------------------------------------------------------------- de vinger

func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton:
		var mb := ev as InputEventMouseButton
		if mb.button_index != MOUSE_BUTTON_LEFT:
			return
		if mb.pressed:
			_neer(mb.position)
		else:
			_op(mb.position)
		accept_event()
	elif ev is InputEventMouseMotion and _pen_neer:
		_verder((ev as InputEventMouseMotion).position)
		accept_event()

func _neer(p: Vector2) -> void:
	if _slot or _pen_neer:
		return
	if mag.is_valid() and not bool(mag.call()):
		_schud_alles()
		return
	_pen_neer = true
	_pen = PackedVector2Array([p])
	_stil = 0.0
	_snel_gekeken = false
	_gelezen = {}
	_krijt(p, true)
	queue_redraw()

func _verder(p: Vector2) -> void:
	if not _pen_neer:
		return
	var vorige := _pen[_pen.size() - 1]
	if vorige.distance_to(p) < 1.5:
		return
	_pen.append(p)
	_krijt_weg += vorige.distance_to(p)
	if _krijt_weg > 26.0:
		_krijt_weg = 0.0
		_krijt(p, false)
	queue_redraw()

func _op(p: Vector2) -> void:
	if not _pen_neer:
		return
	_pen_neer = false
	if _pen[_pen.size() - 1].distance_to(p) >= 1.5:
		_pen.append(p)
	var lijn := _pen
	_pen = PackedVector2Array()
	# a touch is not a line: the digits have no dots
	if lijn.size() >= 2 and Schrijver.kader([lijn]).size.length() >= hokje_rect(0).size.y * KLEIN:
		_lijnen.append({"hokje": _hokje_van(lijn), "p": lijn})
	_stil = 0.0
	_snel_gekeken = false
	_gelezen = {}
	queue_redraw()

func _notification(wat: int) -> void:
	# the finger slid off the glass or the window lost it: the line ends there
	if wat == NOTIFICATION_MOUSE_EXIT_SELF or wat == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		if _pen_neer and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			_op(_pen[_pen.size() - 1])

func _krijt(p: Vector2, begin: bool) -> void:
	if op_krijt.is_valid():
		op_krijt.call(begin)
	if _stof.size() < STOF_MAX:
		_stof.append({"p": p, "v": Vector2(randf_range(-8.0, 8.0), randf_range(6.0, 22.0)),
			"t": randf_range(0.35, 0.7)})

# ------------------------------------------------------------------- het lezen

## The lines per box: box -> Array[PackedVector2Array].
func _per_hokje() -> Dictionary:
	var uit := {}
	for l in _lijnen:
		var i := int(l["hokje"])
		if not uit.has(i):
			uit[i] = []
		(uit[i] as Array).append(l["p"])
	return uit

## What stands there?  {"soort": "leeg" | "goed" | "mis" | "bezig" | "onleesbaar",
## "getal", "cijfers", "hokjes": the boxes that cannot be read}.  "bezig" = a
## right beginning of the answer: the rest may still come.
func _lees() -> Dictionary:
	var per := _per_hokje()
	if per.is_empty():
		return {"soort": "leeg"}
	var vol: Array = per.keys()
	vol.sort()
	var s := str(goed)
	# the answer, forgivingly: as many boxes as it has digits, each its digit
	if vol.size() == s.length():
		var alle := true
		for k in vol.size():
			if not Schrijver.is_cijfer(s[k], per[vol[k]]):
				alle = false
				break
		if alle:
			return {"soort": "goed", "getal": goed, "cijfers": s}
	var tekst := ""
	var vaag: Array = []
	for i in vol:
		var u := Schrijver.cijfer(per[i])
		if str(u["cijfer"]).is_empty() or not bool(u["zeker"]):
			vaag.append(i)
		else:
			tekst += str(u["cijfer"])
	if not vaag.is_empty():
		return {"soort": "onleesbaar", "hokjes": vaag}
	if int(tekst) == goed:
		return {"soort": "goed", "getal": goed, "cijfers": s}       # a nought in front, a gap
	if tekst.length() < s.length() and (s.begins_with(tekst) or _staat_goed(vol, tekst, s)):
		return {"soort": "bezig", "getal": int(tekst), "cijfers": tekst}
	return {"soort": "mis", "getal": int(tekst), "cijfers": tekst}

## Do the digits written so far stand in their own boxes of the right-aligned
## answer (the 2 of 42 in the last box, written first)?
func _staat_goed(vol: Array, tekst: String, s: String) -> bool:
	for k in vol.size():
		var plek := int(vol[k]) - (hokjes - s.length())
		if plek < 0 or plek >= s.length() or s[plek] != tekst[k]:
			return false
	return true

## Read now and act on it, whatever the clock says (the end of the waiting, and
## a test).  Returns what was read.
func oordeel_nu() -> Dictionary:
	if _slot or _pen_neer:
		return {"soort": "dicht"}
	var u := _lees()
	_doe(u, true)
	return u

func _doe(u: Dictionary, ook_half: bool) -> void:
	match str(u.get("soort", "")):
		"goed":
			_slot = true
			_netjes = str(goed)
			_netjes_kl = KL_GOUD
			_laat_los()
			_glinster()
			oordeel.emit({"soort": "goed", "getal": goed})
		"onleesbaar":
			for i in (u["hokjes"] as Array):
				_wis_hokje(int(i))
			_gelezen = {}
			_stil = 0.0
			_snel_gekeken = true
			oordeel.emit({"soort": "onleesbaar"})
		"mis":
			if not ook_half and str(u["cijfers"]).length() < str(goed).length() and _stil < HALF_S:
				return
			_slot = true
			_netjes = str(u["cijfers"])
			_netjes_kl = KL_KRIJT
			_mis_tot = _nu + MIS_S
			_laat_los()
			oordeel.emit({"soort": "mis", "getal": int(u["getal"])})
	queue_redraw()

func _process(delta: float) -> void:
	_nu += delta
	var teken := false
	if not _stof.is_empty() or not _vaag.is_empty() or not _schud.is_empty():
		_leef(delta)
		teken = true
	if _mis_tot >= 0.0 and _nu >= _mis_tot:
		# what was read has been seen: wipe, and the child may write again
		_mis_tot = -1.0
		_netjes = ""
		_slot = false
		weer_open.emit()
		teken = true
	if teken:
		queue_redraw()
	if klok_uit:
		return
	_tik(delta)

## The waiting after the finger left (`_process`, and `verstrijk` in a test).
func _tik(delta: float) -> void:
	if _slot or _pen_neer or _lijnen.is_empty():
		return
	_stil += delta
	if not _snel_gekeken and _stil >= SNEL_S:
		_snel_gekeken = true
		_gelezen = _lees()
		if str(_gelezen["soort"]) == "goed":
			_doe(_gelezen, false)
			return
	if _stil >= OORDEEL_S:
		if _gelezen.is_empty():
			_gelezen = _lees()
		if str(_gelezen["soort"]) != "bezig":
			_doe(_gelezen, false)
		elif _nul_vergeten(str(_gelezen["cijfers"])) \
				and _stil >= (HALF_S if _per_hokje().has(hokjes - 1) else NUL_S):
			_gelezen["soort"] = "mis"
			_doe(_gelezen, true)

## Is what stands there the answer without the noughts at its end?
func _nul_vergeten(tekst: String) -> bool:
	var s := str(goed)
	return not tekst.is_empty() and tekst.length() < s.length() and s.begins_with(tekst) \
		and s.substr(tekst.length()).replace("0", "").is_empty()

## Let `s` seconds pass at once (a test).
func verstrijk(s: float) -> void:
	var over := s
	while over > 0.0:
		var stap := minf(0.05, over)
		_nu += stap
		_tik(stap)
		over -= stap
	if _mis_tot >= 0.0 and _nu >= _mis_tot:
		_mis_tot = -1.0
		_netjes = ""
		_slot = false
		weer_open.emit()
	queue_redraw()

# ------------------------------------------------------------------- wissen

func _wis_alles(vaag: bool) -> void:
	if vaag:
		_laat_los()
	_lijnen.clear()
	_pen = PackedVector2Array()
	_pen_neer = false
	_stil = 0.0
	_snel_gekeken = false
	_gelezen = {}

## The child's own lines let go of the board: they fade (and the tidy digits,
## if any, stand in their place).
func _laat_los() -> void:
	for l in _lijnen:
		_vaag.append({"p": l["p"], "t": WIS_S})
	_lijnen.clear()
	_gelezen = {}

func _wis_hokje(i: int) -> void:
	var blijft: Array = []
	for l in _lijnen:
		if int(l["hokje"]) == i:
			_vaag.append({"p": l["p"], "t": WIS_S})
		else:
			blijft.append(l)
	_lijnen = blijft
	_schud[i] = SCHUD_S

func _schud_alles() -> void:
	for i in hokjes:
		_schud[i] = SCHUD_S
	queue_redraw()

func _glinster() -> void:
	if not World.levendig():
		return
	for i in hokjes:
		var r := hokje_rect(i)
		for k in 6:
			_stof.append({"p": r.position + Vector2(randf() * r.size.x, randf() * r.size.y),
				"v": Vector2(randf_range(-30.0, 30.0), randf_range(-50.0, -10.0)),
				"t": randf_range(0.4, 0.9), "goud": true})

func _leef(delta: float) -> void:
	var over: Array = []
	for s in _stof:
		s["t"] = float(s["t"]) - delta
		if float(s["t"]) > 0.0:
			s["p"] = (s["p"] as Vector2) + (s["v"] as Vector2) * delta
			over.append(s)
	_stof = over
	var vaag: Array = []
	for v in _vaag:
		v["t"] = float(v["t"]) - delta
		if float(v["t"]) > 0.0:
			vaag.append(v)
	_vaag = vaag
	for i in _schud.keys():
		_schud[i] = float(_schud[i]) - delta
		if float(_schud[i]) <= 0.0:
			_schud.erase(i)

# ------------------------------------------------------------------- tekenen

func _draw() -> void:
	var dik := _dik()
	var f := get_theme_default_font()
	if lei and size.x > 2.0 * LEI_RAND and size.y > 2.0 * LEI_RAND:
		var hout := StyleBoxFlat.new()
		hout.bg_color = KL_HOUT
		hout.border_color = KL_HOUT_D
		hout.set_border_width_all(2)
		hout.set_corner_radius_all(12)
		hout.anti_aliasing = true
		draw_style_box(hout, Rect2(Vector2.ZERO, size))
		var steen := StyleBoxFlat.new()
		steen.bg_color = KL_LEI
		steen.border_color = KL_LEI_D
		steen.set_border_width_all(2)
		steen.set_corner_radius_all(7)
		steen.anti_aliasing = true
		draw_style_box(steen, Rect2(Vector2(LEI_RAND, LEI_RAND), size - Vector2(2.0 * LEI_RAND, 2.0 * LEI_RAND)))
	for i in hokjes:
		var r := hokje_rect(i)
		if _schud.has(i):
			r.position.x += sin(float(_schud[i]) * 40.0) * 4.0
		var vak := StyleBoxFlat.new()
		vak.bg_color = KL_HOKJE
		vak.border_color = KL_RAND
		vak.set_border_width_all(2)
		vak.set_corner_radius_all(int(minf(14.0, r.size.x * 0.14)))
		vak.anti_aliasing = true
		draw_style_box(vak, r)
		# the line a digit stands on
		var y := r.position.y + r.size.y * 0.84
		draw_dashed_line(Vector2(r.position.x + 8.0, y), Vector2(r.end.x - 8.0, y), KL_LIJN, 2.0, 7.0)
		if hokjes > 1 and f != null:
			var letter: String = PLAATS[PLAATS.size() - hokjes + i]
			var fs := int(_kop_hoog() * 0.72)
			draw_string(f, Vector2(r.position.x, r.position.y - _kop_hoog() * 0.24), letter,
				HORIZONTAL_ALIGNMENT_CENTER, r.size.x, fs, KL_LETTER)
	if wenk and not _slot and _lijnen.is_empty() and _pen.is_empty() and _vaag.is_empty() and f != null:
		var alle := hokje_rect(0).merge(hokje_rect(hokjes - 1))
		var ws := int(alle.size.y * 0.36)
		draw_string(f, Vector2(alle.position.x, alle.position.y + alle.size.y * 0.5 + ws * 0.36), WENK,
			HORIZONTAL_ALIGNMENT_CENTER, alle.size.x, ws, Color(1, 1, 1, 0.34))
	for v in _vaag:
		_lijn(v["p"], Color(KL_KRIJT, 0.85 * clampf(float(v["t"]) / WIS_S, 0.0, 1.0)), dik)
	if _netjes.is_empty():
		for l in _lijnen:
			_lijn(l["p"], KL_KRIJT, dik)
		if _pen.size() > 0:
			_lijn(_pen, KL_KRIJT, dik)
	elif f != null:
		# tidy, right-aligned: the units in the last box
		for k in _netjes.length():
			var i := hokjes - _netjes.length() + k
			if i < 0:
				continue
			var r := hokje_rect(i)
			var fs := int(r.size.y * 0.74)
			var asc := f.get_ascent(fs)
			var desc := f.get_descent(fs)
			var basis := r.position.y + (r.size.y + asc - desc) * 0.5
			draw_string(f, Vector2(r.position.x, basis), _netjes[k], HORIZONTAL_ALIGNMENT_CENTER,
				r.size.x, fs, _netjes_kl)
	for s in _stof:
		var a := clampf(float(s["t"]) * 2.2, 0.0, 1.0)
		var kl := KL_GOUD if s.has("goud") else KL_KRIJT
		draw_circle(s["p"], 2.6 if s.has("goud") else 1.8, Color(kl, a * (0.95 if s.has("goud") else 0.6)))

## One chalk line: round ends, and a faint wider one under it for the dust.
func _lijn(p: PackedVector2Array, kl: Color, dik: float) -> void:
	if p.size() == 1:
		draw_circle(p[0], dik * 0.5, kl)
		return
	if p.size() < 2:
		return
	draw_polyline(p, Color(kl, kl.a * 0.25), dik * 1.5, true)
	draw_polyline(p, kl, dik, true)
	draw_circle(p[0], dik * 0.5, kl)
	draw_circle(p[p.size() - 1], dik * 0.5, kl)

# ------------------------------------------------------------------- proef

## Write `tekst` ("42", or " 7" for a 7 in the second box: a space leaves a box
## empty) as a neat hand would, digit k in box k.  `lijnen_voor`: (cijfer, box
## rect) -> Array[PackedVector2Array] for another hand; without it the letters of
## `core/cijfers.json` themselves.  The finger is up afterwards; nothing is read
## yet (`verstrijk`, `oordeel_nu`).
func proef_schrijf(tekst: String, lijnen_voor: Callable = Callable()) -> void:
	for k in mini(tekst.length(), hokjes):
		if tekst[k] == " ":
			continue
		var r := hokje_rect(k)
		var bron: Array = lijnen_voor.call(tekst[k], r) if lijnen_voor.is_valid() \
			else Schrijver.streken(tekst[k])
		var kader := Schrijver.kader(bron)
		var schaal := minf(r.size.x * 0.6 / maxf(kader.size.x, 1.0), r.size.y * 0.62 / maxf(kader.size.y, 1.0))
		var naar := r.get_center() - kader.get_center() * schaal
		for l: PackedVector2Array in bron:
			var p := PackedVector2Array()
			for punt in l:
				p.append(punt * schaal + naar)
			if p.size() >= 2:
				_lijnen.append({"hokje": k, "p": p})
	_stil = 0.0
	_snel_gekeken = false
	_gelezen = {}
	queue_redraw()

## For `tools/speel.js`: where the boxes are on the glass.
func probe_regel() -> String:
	var delen: Array[String] = []
	for i in hokjes:
		var r := hokje_rect(i)
		var g := get_global_transform() * r
		delen.append("%d,%d,%d,%d" % [int(g.position.x), int(g.position.y), int(g.size.x), int(g.size.y)])
	return "[probe] schrijfvlak hokjes=%d dicht=%d vakken=%s" % [hokjes, 1 if _slot else 0, ";".join(delen)]
