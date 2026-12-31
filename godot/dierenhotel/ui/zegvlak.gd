class_name UiZegvlak
extends Control
## Het zegvlak (2026-12-28; owner: "Voeg een optie toe om de nummers te zeggen
## in plaats van te schrijven. Met speech recognition"): the child SAYS the
## answer.  The spoken twin of `ui/schrijfvlak.gd` — the same contract, so one
## piece of card code can hold either:
##
##   var vlak := UiZegvlak.new()
##   vlak.oordeel.connect(func(uit: Dictionary) -> void: ...)
##   vlak.geeft_op.connect(func() -> void: ...)   # put the writing board there
##   vlak.mag = func() -> bool: return ...        # may the child answer right now
##   vlak.vraag(2, 42)                            # the answer is 42
##
## One big microphone ("🎤 Zeg het").  A tap and it listens ("👂 Ik luister"),
## to ONE utterance — never by itself: what is said in the room would become
## misses.  The ear (`Ui.spraak`) runs on the device; the first time its model
## has to come in (40 MB): the vlak asks for it as soon as it is on screen
## (`Ui.spraak.bereid`), a ring round the microphone fills meanwhile, and a tap
## before it is there waits ("⬇ Even wachten") and listens the moment it is.
## `oordeel(uit)` comes when the ear has answered:
##   {"soort": "goed", "getal": 42}   the answer; it stands there in gold, the vlak is shut
##   {"soort": "mis", "getal": 24}    ANOTHER number, for certain (see below): it shows
##                                    what it heard for MIS_S, then it is open again
##                                    (`weer_open`)
##   {"soort": "onleesbaar"}          not understood, nobody spoke, no number in it, or
##                                    another number it is not sure of: NEVER a miss
##                                    (the ear may be the one who is wrong).  When it
##                                    heard another number it shows that for HOORDE_S
##                                    ("👂 24"), then it asks again ("🗣 Zeg het nog
##                                    eens"); the vlak stays open all along
## `geeft_op()` comes when saying does not work here: no answer OP_NA times in
## a row on one question, or an error that does not go away (the microphone
## refused, the model cannot come in).  The vlak is shut then and shows nothing
## to fall back on itself: whoever holds it puts the writing board in its place.
##
## The judging is `Zegregel.beoordeel` (`core/zegregel.gd`, pure, with the
## measurements it rests on): the answer heard once is right; another number is
## a miss only when the SAME number was heard twice in a row, the ear was sure
## both times, and it does not look like the answer.
##
## The vlak only emits.  It does not talk to the rekenwacht, to `Ui.misser` or
## to a game, and a tap on the microphone is listening, not an interaction.

signal oordeel(uit: Dictionary)
## After a miss the number that was heard is gone: the child may speak again.
signal weer_open()
## Saying does not work here (see above).
signal geeft_op()

const MIS_S := 1.3            ## what was heard stands this long after a miss
const HOORDE_S := 1.3         ## ... and this long when it is not sure (no miss)
const SCHUD_S := 0.4
const OP_NA := 3              ## no answer this often in a row: give up
const LUISTER_MAX := 22.0     ## s without an answer from an ear that listens (the page's own limit is 19)
const WACHT_MAX := 90.0       ## s without a sign from an ear that is still coming in

const RUST := "rust"
const WACHT := "wacht"        ## tapped; the ear is not listening yet (its model comes in, the browser asks)
const LUISTERT := "luistert"
const HOORDE := "hoorde"      ## a miss: what was heard stands there, the vlak is shut
const TWIJFEL := "twijfel"    ## another number, not for certain: it stands there, the vlak is open
const NOG_EENS := "nogeens"
const GOED := "goed"
const OP := "op"

const KL_KNOP := Color("#FFB88C")
const KL_KNOP_LUISTER := Color("#A7DEC6")
const KL_KNOP_RAND := Color("#E2BE8E")
const KL_KNOP_OP := Color(0.97, 0.96, 0.92, 0.35)
const KL_RING := Color("#A7DEC6")

var hokjes := 2
var goed := 0
## A slate of its own (the schrijfvlak's wooden rim and green slate).  Without
## it the vlak draws in chalk on whatever board it lies on.
var lei := false:
	set(v):
		lei = v
		queue_redraw()
## May the child answer now?  (Not during the pause after a miss, not while the
## animal naps.)  Not valid = always.
var mag: Callable = Callable()
## The clock of the vlak stands still, for a test (`verstrijk`).
var klok_uit := false

var _stand := RUST
var _slot := false
var _getal := -1              ## the number shown: the answer in gold, or what was heard
var _vaag := 0                ## no answer this often in a row on this question
var _vorige := -1             ## another number the ear was sure of last time (`Zegregel`)
var _mis_tot := -1.0
var _toon_tot := -1.0         ## until when a number it is not sure of stands there
var _luister_t := 0.0
var _fase := ""               ## the ear's last word while we wait: laden | vraagt
var _praat := false           ## somebody speaks (the ear said so)
var _nu := 0.0
var _anim := 0.0
var _schud := 0.0
var _neer := false
var _stof: Array = []
var _meld_over := 0           ## frames until the probe line is printed (web)

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_NONE

# ------------------------------------------------------------------- de vraag

## A new question: the answer is `antwoord` (`n` = how many digits it may
## have, as the schrijfvlak's boxes).  Open, nothing heard yet.
func vraag(n: int, antwoord: int) -> void:
	_laat_oor_los()
	hokjes = clampi(n, 1, 3)
	goed = antwoord
	_slot = false
	_getal = -1
	_vaag = 0
	_vorige = -1
	_mis_tot = -1.0
	_toon_tot = -1.0
	_schud = 0.0
	_neer = false
	_zet(RUST)

## Shut, with `getal` standing there in gold: a question that is answered.
func toon_goed(getal: int) -> void:
	_laat_oor_los()
	_slot = true
	_getal = getal
	_mis_tot = -1.0
	_zet(GOED)

## Shut for `s` seconds with `getal` standing there as what was heard, then open
## again (`weer_open`): for a vlak built again while its miss still showed.
func toon_mis(getal: int, s: float) -> void:
	_slot = true
	_getal = getal
	_mis_tot = _nu + maxf(0.05, s)
	_zet(HOORDE)

func is_dicht() -> bool:
	return _slot

## rust | wacht | luistert | hoorde | twijfel | nogeens | goed | op
func stand() -> String:
	return _stand

func luistert() -> bool:
	return _stand == LUISTERT

## Tapped, and the ear has not answered yet (it listens, or it is still coming).
func bezig() -> bool:
	return _stand == LUISTERT or _stand == WACHT

# ------------------------------------------------------------------- de maten

## As a hotspot of its own (`kind: "eigen"`): `Hits` gives it its cell in the
## panel; this is its size anywhere else — the schrijfvlak's, it lies in the
## same place.
func inhoud_maat() -> Vector2:
	custom_minimum_size = Vector2.ZERO
	return Vector2(260.0, 132.0)

func _vak() -> Rect2:
	var inzet := UiSchrijfvlak.LEI_RAND + UiSchrijfvlak.LEI_BINNEN if lei else 0.0
	return Rect2(Vector2(inzet, inzet),
		Vector2(maxf(1.0, size.x - 2.0 * inzet), maxf(1.0, size.y - 2.0 * inzet)))

## The letters of the word under the microphone.
func woord_maat() -> int:
	return int(clampf(_vak().size.y * 0.17, 12.0, 22.0))

## The microphone: the square around its round button, in the vlak's own
## coordinates.  (A tap anywhere on the vlak presses it.)
func knop_rect() -> Rect2:
	var vak := _vak()
	var regel := float(woord_maat()) * 1.35
	var d := maxf(16.0, minf(vak.size.y - regel - 6.0, vak.size.x * 0.6))
	var boven := vak.position.y + maxf(0.0, (vak.size.y - d - 4.0 - regel) * 0.5)
	return Rect2(vak.position.x + (vak.size.x - d) * 0.5, boven, d, d)

# ------------------------------------------------------------------- de vinger

func _gui_input(ev: InputEvent) -> void:
	if not (ev is InputEventMouseButton):
		return
	var mb := ev as InputEventMouseButton
	if mb.button_index != MOUSE_BUTTON_LEFT:
		return
	if mb.pressed:
		_neer = true
		queue_redraw()
	elif _neer:
		_neer = false
		queue_redraw()
		# a finger that slid off the vlak pressed nothing
		if Rect2(Vector2.ZERO, size).has_point(mb.position):
			tik()
	accept_event()

## A tap on the microphone: listen, if that may and can.
func tik() -> void:
	if _slot or bezig():
		return
	if mag.is_valid() and not bool(mag.call()):
		_schud = SCHUD_S
		queue_redraw()
		return
	if not Ui.spraak.kan():
		_geef_op()
		return
	_luister_t = 0.0
	_toon_tot = -1.0
	_getal = -1
	_fase = ""
	_praat = false
	# first the state, then the request: an ear that is there says "luistert" at once
	_zet(WACHT)
	Ui.spraak.luister(_op_gehoord)

func _notification(wat: int) -> void:
	if wat == NOTIFICATION_ENTER_TREE:
		if not Ui.spraak.stand.is_connected(_op_stand):
			Ui.spraak.stand.connect(_op_stand)
		_bereid.call_deferred()
	# the vlak goes away or out of sight while it listens: the ear is free again
	elif wat == NOTIFICATION_EXIT_TREE:
		_laat_oor_los()
		if Ui.spraak.stand.is_connected(_op_stand):
			Ui.spraak.stand.disconnect(_op_stand)
	elif wat == NOTIFICATION_VISIBILITY_CHANGED:
		if bezig() and not is_visible_in_tree():
			_laat_oor_los()
			_zet(_rust_stand())
		elif is_visible_in_tree():
			_bereid.call_deferred()

## On screen: the ear's model may come in now, so that a tap listens at once.
## (A hotel that writes or taps never shows a zegvlak, so it never loads.)
func _bereid() -> void:
	if is_inside_tree() and is_visible_in_tree() and not _slot:
		Ui.spraak.bereid()

func _laat_oor_los() -> void:
	if bezig():
		_stand = RUST
		Ui.spraak.stop()

## The ear tells how far it is (`UiSpraak.stand`).
func _op_stand(d: Dictionary) -> void:
	var f := str(d.get("fase", ""))
	if _stand == WACHT:
		_luister_t = 0.0
		if f == "luistert" or f == "stem":
			_praat = f == "stem"
			_zet(LUISTERT)
			return
		_fase = f
	elif _stand == LUISTERT and f == "stem":
		_praat = true
	queue_redraw()

func _rust_stand() -> String:
	return NOG_EENS if _vaag > 0 else RUST

# ------------------------------------------------------------------- het oordeel

## What `uit` (an outcome of `Ui.spraak`) means for a question whose answer is
## `antwoord`, when `vorige` is the other number the ear was sure of the time
## before (-1 = none): `Zegregel.beoordeel`, see there.
static func beoordeel(uit: Dictionary, antwoord: int, vorige := -1) -> Dictionary:
	return Zegregel.beoordeel(uit, antwoord, vorige)

func _op_gehoord(uit: Dictionary) -> void:
	if not bezig():
		return
	if str(uit.get("soort", "")) == "afgebroken":
		_zet(_rust_stand())           # another microphone took the ear
		return
	if mag.is_valid() and not bool(mag.call()):
		_zet(_rust_stand())           # it was shut while the child spoke: nothing counts
		return
	_doe(beoordeel(uit, goed, _vorige))

func _doe(u: Dictionary) -> void:
	match str(u["soort"]):
		"goed":
			_slot = true
			_getal = goed
			_vaag = 0
			_vorige = -1
			_glinster()
			_zet(GOED)
			oordeel.emit({"soort": "goed", "getal": goed})
		"mis":
			_slot = true
			_getal = int(u["getal"])
			_vaag = 0
			_vorige = -1
			_mis_tot = _nu + MIS_S
			_zet(HOORDE)
			oordeel.emit({"soort": "mis", "getal": _getal})
		"fout":
			_geef_op()
		_:
			# no answer: nothing understood, or another number it is not sure of
			var hoorde := str(u["soort"]) == "hoorde"
			_vorige = int(u["getal"]) if hoorde and bool(u.get("telt", false)) else -1
			_vaag += 1
			if _vaag >= OP_NA:
				_slot = true
				_zet(OP)
				oordeel.emit({"soort": "onleesbaar"})
				geeft_op.emit()
			elif hoorde:
				_getal = int(u["getal"])
				_toon_tot = _nu + HOORDE_S
				_zet(TWIJFEL)
				oordeel.emit({"soort": "onleesbaar"})
			else:
				_schud = SCHUD_S
				_zet(NOG_EENS)
				oordeel.emit({"soort": "onleesbaar"})

func _geef_op() -> void:
	_slot = true
	_zet(OP)
	geeft_op.emit()

func _zet(nieuw: String) -> void:
	_stand = nieuw
	_meld_over = 2
	queue_redraw()

# ------------------------------------------------------------------- de klok

func _process(delta: float) -> void:
	if bezig() or _schud > 0.0 or not _stof.is_empty() or _komt_binnen():
		_anim += delta
		_leef(delta)
		queue_redraw()
	if _meld_over > 0:
		_meld_over -= 1
		if _meld_over == 0 and OS.has_feature("web") and is_visible_in_tree():
			print(probe_regel())
	if klok_uit:
		return
	_vooruit(delta)

func _vooruit(delta: float) -> void:
	_nu += delta
	if bezig():
		_luister_t += delta
		if _luister_t >= (LUISTER_MAX if _stand == LUISTERT else WACHT_MAX):
			# the ear never answered: that is nobody's miss
			var kwam_niet := _stand == WACHT
			_laat_oor_los()
			_stand = LUISTERT
			_doe({"soort": "fout", "code": "laden"} if kwam_niet else {"soort": "onleesbaar"})
	if _toon_tot >= 0.0 and _nu >= _toon_tot:
		_toon_tot = -1.0
		if _stand == TWIJFEL:
			_getal = -1
			_zet(NOG_EENS)
	if _mis_tot >= 0.0 and _nu >= _mis_tot:
		_mis_tot = -1.0
		_slot = false
		_getal = -1
		_zet(RUST)
		weer_open.emit()

## Let `s` seconds pass at once (a test).
func verstrijk(s: float) -> void:
	var over := s
	while over > 0.0:
		var stap := minf(0.05, over)
		_vooruit(stap)
		over -= stap
	queue_redraw()

func _leef(delta: float) -> void:
	_schud = maxf(0.0, _schud - delta)
	var over: Array = []
	for s in _stof:
		s["t"] = float(s["t"]) - delta
		if float(s["t"]) > 0.0:
			s["p"] = (s["p"] as Vector2) + (s["v"] as Vector2) * delta
			over.append(s)
	_stof = over

func _glinster() -> void:
	if not World.levendig():
		return
	var vak := _vak()
	for k in 14:
		_stof.append({"p": vak.position + Vector2(randf() * vak.size.x, randf() * vak.size.y),
			"v": Vector2(randf_range(-30.0, 30.0), randf_range(-50.0, -10.0)),
			"t": randf_range(0.4, 0.9)})

# ------------------------------------------------------------------- tekenen

## "🎤 Zeg het" -> ["🎤", "Zeg het"]
static func _delen(zin: String) -> PackedStringArray:
	var i := zin.find(" ")
	if i < 0:
		return PackedStringArray([zin, ""])
	return PackedStringArray([zin.substr(0, i), zin.substr(i + 1)])

func _regel() -> String:
	match _stand:
		WACHT:
			if _fase == "vraagt":
				return UiTekst.ZEG_MAG
			return UiTekst.ZEG_KNOP if Ui.spraak.geladen() else UiTekst.ZEG_LAADT
		LUISTERT:
			return UiTekst.ZEG_LUISTER
		NOG_EENS:
			return UiTekst.ZEG_NOG_EENS
		OP:
			return UiTekst.ZEG_SCHRIJF
	return UiTekst.ZEG_KNOP

## Is the ear's model coming in right now?  (A ring round the microphone.)
func _komt_binnen() -> bool:
	var d := Ui.spraak.laad_deel()
	return d >= 0.0 and d < 1.0 and not _slot

func _font() -> Font:
	var f: Font = UiThema.laad_font(true)
	return f if f != null else get_theme_default_font()

func _draw() -> void:
	var f := _font()
	if lei and size.x > 2.0 * UiSchrijfvlak.LEI_RAND and size.y > 2.0 * UiSchrijfvlak.LEI_RAND:
		var hout := StyleBoxFlat.new()
		hout.bg_color = UiSchrijfvlak.KL_HOUT
		hout.border_color = UiSchrijfvlak.KL_HOUT_D
		hout.set_border_width_all(2)
		hout.set_corner_radius_all(12)
		hout.anti_aliasing = true
		draw_style_box(hout, Rect2(Vector2.ZERO, size))
		var steen := StyleBoxFlat.new()
		steen.bg_color = UiSchrijfvlak.KL_LEI
		steen.border_color = UiSchrijfvlak.KL_LEI_D
		steen.set_border_width_all(2)
		steen.set_corner_radius_all(7)
		steen.anti_aliasing = true
		draw_style_box(steen, Rect2(Vector2(UiSchrijfvlak.LEI_RAND, UiSchrijfvlak.LEI_RAND),
			size - Vector2(2.0 * UiSchrijfvlak.LEI_RAND, 2.0 * UiSchrijfvlak.LEI_RAND)))
	if f == null:
		return
	if _getal >= 0 and (_stand == GOED or _stand == HOORDE or _stand == TWIJFEL):
		_teken_getal(f)
	else:
		_teken_knop(f)
	for s in _stof:
		var a := clampf(float(s["t"]) * 2.2, 0.0, 1.0)
		draw_circle(s["p"], 2.6, Color(UiSchrijfvlak.KL_GOUD, a * 0.95))

## The number, in digits: the answer in gold, or (with an ear before it) what
## was heard, in chalk.
func _teken_getal(f: Font) -> void:
	var vak := _vak()
	var tekst := str(_getal)
	var hoorde := _stand == HOORDE or _stand == TWIJFEL
	var oor := UiTekst.ZEG_HOORDE if hoorde else ""
	var fs := int(minf(vak.size.y * 0.62, vak.size.x * 0.8 / (tekst.length() * 0.6 + (1.1 if hoorde else 0.0))))
	fs = maxi(fs, 12)
	var oor_fs := int(fs * 0.55)
	var breed := f.get_string_size(tekst, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var oor_breed := f.get_string_size(oor, HORIZONTAL_ALIGNMENT_LEFT, -1, oor_fs).x + fs * 0.25 if hoorde else 0.0
	var x := vak.position.x + (vak.size.x - breed - oor_breed) * 0.5
	var basis := vak.position.y + (vak.size.y + f.get_ascent(fs) - f.get_descent(fs)) * 0.5
	if hoorde:
		draw_string(f, Vector2(x, basis - fs * 0.12), oor, HORIZONTAL_ALIGNMENT_LEFT, -1, oor_fs, Color.WHITE)
	draw_string(f, Vector2(x + oor_breed, basis), tekst, HORIZONTAL_ALIGNMENT_LEFT, -1, fs,
		UiSchrijfvlak.KL_KRIJT if hoorde else UiSchrijfvlak.KL_GOUD)

## The microphone and its word.
func _teken_knop(f: Font) -> void:
	var vak := _vak()
	var k := knop_rect()
	var schuif := sin(_schud * 40.0) * 4.0 if _schud > 0.0 else 0.0
	var straal := k.size.x * 0.5
	var lip := maxf(2.0, straal * 0.1)
	var midden := k.get_center() + Vector2(schuif, 0.0)
	var luistert_nu := _stand == LUISTERT
	var kleur := KL_KNOP
	if luistert_nu:
		kleur = KL_KNOP_LUISTER
	elif _stand == OP:
		kleur = KL_KNOP_OP
	# the ear's model comes in: a ring round the microphone fills
	if _komt_binnen() and not luistert_nu:
		var deel := clampf(Ui.spraak.laad_deel(), 0.0, 1.0)
		var rr := straal + 3.0
		draw_arc(midden, rr, 0.0, TAU, 48, Color(UiSchrijfvlak.KL_KRIJT, 0.25), 4.0, true)
		draw_arc(midden, rr, -PI * 0.5, -PI * 0.5 + TAU * maxf(deel, 0.02), 48, KL_RING, 4.0, true)
	# sound waves left and right of a microphone that listens
	if luistert_nu:
		var levend := World.levendig()
		for i in 3:
			var r := straal + 7.0 + i * 8.0
			if r > vak.size.x * 0.5:
				break
			var a := 0.75
			if levend:
				a = 0.25 + (0.6 if _praat else 0.35) * (0.5 + 0.5 * sin(_anim * (9.0 if _praat else 6.0) - i * 1.1))
			var krijt := Color(UiSchrijfvlak.KL_KRIJT, a)
			draw_arc(midden, r, -0.6, 0.6, 12, krijt, 3.0, true)
			draw_arc(midden, r, PI - 0.6, PI + 0.6, 12, krijt, 3.0, true)
	# a round key: its edge under it, pressed it sinks onto the edge
	var zak := lip * 0.7 if _neer and not _slot else 0.0
	if _stand != OP:
		draw_circle(midden + Vector2(0.0, lip), straal - lip, KL_KNOP_RAND)
	draw_circle(midden + Vector2(0.0, zak), straal - lip, kleur)
	draw_arc(midden + Vector2(0.0, zak), straal - lip, 0.0, TAU, 40, KL_KNOP_RAND, 2.0, true)
	var delen := _delen(_regel())
	var beeld_fs := maxi(12, int((straal - lip) * 1.05))
	var beeld_basis := midden.y + zak + (f.get_ascent(beeld_fs) - f.get_descent(beeld_fs)) * 0.5
	draw_string(f, Vector2(midden.x - straal, beeld_basis), delen[0], HORIZONTAL_ALIGNMENT_CENTER,
		straal * 2.0, beeld_fs, Color(1, 1, 1, 0.45 if _stand == OP else 1.0))
	# the word under it, never wider than the vlak
	var fs := woord_maat()
	var breed := f.get_string_size(delen[1], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	if breed > vak.size.x and breed > 0.0:
		fs = maxi(UiThema.VLOER, int(fs * vak.size.x / breed))
	draw_string(f, Vector2(vak.position.x + schuif, k.end.y + 4.0 + f.get_ascent(fs)), delen[1],
		HORIZONTAL_ALIGNMENT_CENTER, vak.size.x, fs, UiSchrijfvlak.KL_KRIJT)

# ------------------------------------------------------------------- proef

## For `tools/speel.js` (`zeg <tekst>`): where the microphone is on the glass.
func probe_regel() -> String:
	var g := get_global_transform() * knop_rect()
	return "[probe] zegvlak dicht=%d stand=%s knop=%d,%d,%d,%d" % [1 if _slot else 0, _stand,
		int(g.position.x), int(g.position.y), int(g.size.x), int(g.size.y)]
