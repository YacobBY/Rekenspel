class_name UiKeuzes
extends PanelContainer
## One strip of answer buttons, glued under the card.
##
## Pictogram AND word, always (HOTEL.md §9 / F4): never a lone pictogram.  The
## short word (`kort`) is taken when the long strip does not fit the frame —
## decided synchronously with `get_combined_minimum_size()` BEFORE the first
## draw, which is what removes `strookNakijken()` and the per-game width
## thresholds of the HTML (architecture.md §4.4).

var kort_gekozen := false
var _kaart: RefCounted = null      ## the Ui.Kaart handle, second argument of `kies`
var _knopen: Array[Button] = []
var op_slot := false
## True while this strip docks in the maths bar (`B4`): no panel of its own,
## the bar's paper is behind it, and the buttons take their size from the bar
## table instead of the little chrome one.
var in_balk := false
var _balk := {}
var _keuzes: Array = []
var _titel := ""
## The minimum size this strip would have in the bar, cached so the bar can
## measure it in bar-mode while it is still drawn floating.  ZERO = unknown.
var _maat_balk := Vector2.ZERO
## The bar's measures `_maat_balk` was taken with (`UiThema.balk_maten`): a
## phone turned from `zij` to `hoog` and back asks for another strip.
var _maat_voor := {}

## A number card's strip as a BOARD (2026-12-28, `hotel/antwoord.gd`; owner: "Ik
## wil het bord met krijt graag als standaard optie"): where the strip DOCKS — the
## bar of a tablet, the side column, the panel of an upright phone — the four
## buttons make way for a slate the child writes the answer on
## (`UiSchrijfvlak`), or a microphone it says it into (`UiZegvlak`).  Floating
## under its card the strip is four buttons as always: a slate there would cover
## the room.  `Ui.somkaart` hands the board in: {wijze: "schrijf" | "zeg",
## hokjes, goed, kies: Callable(n, kaart)}; {} = buttons only.
var schrijf := {}
## The bar found no room for the board on a frame of this size: buttons there.
var _zonder_vlak := Vector2(-1.0, -1.0)
var _krap := Vector2(-1.0, -1.0)   ## ... or only for the least boxes (the panel)
var _vlak: Control = null
var _vlak_klaar := -1          ## the right answer once it stood there: a rebuilt board shows it again
var _vlak_doel := 0.0          ## the height the bar gave the board (0 = its least)
var _vlak_op := 0              ## boards that gave up on this question (speech → the slate)

const HOKJE_MIN := 60.0        ## the least height of a box a finger writes a digit in
## ... and on the panel of an upright phone, where the letters of the card step
## down a rung or two to make room for it (`Ui.VLAK_TRAP`): a box of 52 × 60
## units is a centimetre on a phone, too small for a child's finger
const HOKJE_MIN_STAAND := 74.0
const HOKJE_WENS := 104.0      ## ... and what it gets where the bar has room
const HOKJE_SMAL := 50.0       ## a box narrower than this is no box: buttons
const VLAK_LUCHT := 12.0       ## air beside the boxes inside the slate
const ZEG_MIN := Vector2(190.0, 96.0)
const ZEG_WENS := Vector2(260.0, 132.0)
const ZEGVLAK := "res://ui/zegvlak.gd"

## Lock the strip for the length of a miss (S5).  Every button goes grey and
## deaf: a tap during the pause does nothing at all — no sound, no callback,
## no second answer.  `disabled` alone is not enough, because a test (and a
## scripted game) can fire `pressed` on a disabled button and the signal
## still arrives; the flag is what actually stops it.
func slot(aan: bool) -> void:
	op_slot = aan
	for b in _knopen:
		if not is_instance_valid(b):
			continue
		b.disabled = aan
		b.modulate = Color(1, 1, 1, 0.45) if aan else Color(1, 1, 1, 1)

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP

func bouw(keuzes: Array, kader_breed: float, mt: Dictionary, titel := "", kaart: RefCounted = null,
		balk: bool = false) -> void:
	tooltip_text = titel
	_kaart = kaart
	_keuzes = keuzes
	_titel = titel
	_bouw(keuzes, kader_breed, mt, balk)

## Re-render the strip for the bar (`aan`) or floating under its card.  The
## bar takes or releases the strip together with its card, so the look follows
## the dock state exactly as the card's does.
func zet_balk_stand(aan: bool) -> void:
	if aan == in_balk and (not aan or _balk == _maten_nu()):
		return
	if aan == in_balk:
		custom_minimum_size = Vector2.ZERO   # the old frame's pin (`Hits`) does not fit this one
	_bouw(_keuzes, World.kader_rect().size.x, Ui.maten, aan)

func _bouw(keuzes: Array, kader_breed: float, mt: Dictionary, balk: bool) -> void:
	in_balk = balk
	_balk = Ui.balk_maten_nu() if balk else {}
	for kind in get_children():
		remove_child(kind)
		kind.queue_free()
	_vlak = null
	if balk:
		var kaal := StyleBoxFlat.new()
		kaal.bg_color = Color(0, 0, 0, 0)
		add_theme_stylebox_override("panel", kaal)
		if wil_vlak():
			_bouw_vlak()
			return
	else:
		var sb := UiThema.vulling(UiThema.vlak(UiThema.KAART, 16, 2, UiThema.WIT), 5, 4)
		add_theme_stylebox_override("panel", sb)
	# One row of buttons — or, in the side column of a phone on its side
	# (`zij`), two rows of two: four buttons do not fit beside each other in a
	# column of 216–280 units.  The node keeps its name either way.
	if balk and str(_balk.get("vorm", "hoog")) == "staand":
		_bouw_staand(keuzes, mt)
		return
	var zij := balk and str(_balk.get("vorm", "hoog")) == "zij"
	var rij: Container
	if zij:
		var rooster := GridContainer.new()
		rooster.columns = 2
		rooster.add_theme_constant_override("h_separation", 6)
		rooster.add_theme_constant_override("v_separation", 6)
		rij = rooster
	else:
		rij = HBoxContainer.new()
		rij.add_theme_constant_override("separation", 6 if balk else 4)
	rij.name = "Rij"
	add_child(rij)
	# The long words first, in the bar too: "⬇ weinig" and "⬆ over" read as
	# half an answer next to "Genoeg?", and a tablet's bar has room for "te
	# weinig" and "blijft over" (owner, 2026-09-23: the scoop question was not
	# clear).  The measurement below still takes the short words the moment the
	# long strip does not fit its block.
	_vul(rij, keuzes, false, mt)
	# The width the short-word choice is measured against: the whole bar in
	# `hoog`, the column in `zij` — never the whole frame (B4).
	var meet := kader_breed
	var lucht := 8.0
	if balk:
		meet = World.kader_rect().size.x
		if zij:
			meet = UiThema.zij_breed(World.kader_rect().size)
			lucht = 4.0
	if meet > 0.0 and get_combined_minimum_size().x + lucht > meet:
		for k in rij.get_children():
			rij.remove_child(k)
			k.queue_free()
		kort_gekozen = true
		_vul(rij, keuzes, true, mt)
		# Words that are still too wide for two beside each other stand one
		# under the other; the bar's own fit decides whether that still docks.
		if zij and get_combined_minimum_size().x + lucht > meet:
			(rij as GridContainer).columns = 1
	if balk:
		_maat_balk = get_combined_minimum_size()
		_maat_voor = _balk

## The strip in the panel of an upright phone: a grid over the whole width with
## buttons of one size.  Up to three answers stand beside each other; four in one
## row where the rung says so and their words fit, else two rows of two (the
## ladder of `Ui._bepaal_staand` steps on when this reports itself too wide).
## The whole words first: "half 12" in two rows is read, "11:30" in one is not
## what was asked.  A strip whose order is the point (`rij: true` on its first
## choice: the holes of the post shelf) keeps one row and takes the short words.
func _bouw_staand(keuzes: Array, mt: Dictionary) -> void:
	var k := World.kader_rect().size
	var n := keuzes.size()
	var kol := int(_balk["kolommen"])
	var een_rij := n > 0 and bool((keuzes[0] as Dictionary).get("rij", false))
	var pogingen: Array = []            # [columns, short words]
	if een_rij:
		pogingen = [[n, false], [n, true]]
	elif n <= 3:
		pogingen = [[maxi(1, n), false], [maxi(1, n), true], [2, false]]
	elif kol >= 4:
		pogingen = [[4, false]]
	else:
		pogingen = [[2, false], [2, true]]
	var vrij := k.x - 2.0 * UiThema.PANEEL_ZIJ
	if een_rij and _woord_maat(keuzes, true, k, mt) > _woord_maat(keuzes, false, k, mt):
		pogingen = [[n, true]]         # the short words stand there in bigger letters
	for i in pogingen.size():
		var rooster := GridContainer.new()
		rooster.name = "Rij"
		rooster.columns = int(pogingen[i][0])
		rooster.add_theme_constant_override("h_separation", 6)
		rooster.add_theme_constant_override("v_separation", 6)
		add_child(rooster)
		kort_gekozen = bool(pogingen[i][1])
		_vul(rooster, keuzes, kort_gekozen, mt)
		# the words of the answers may step down on their own, so that one wide
		# answer does not cost the sentence and the sum their letters; four numbers
		# in a row down to 19 — under that two by two is the better form
		var minst := 15 if i == pogingen.size() - 1 else 17
		if een_rij:
			minst = UiThema.VLOER
		elif int(pogingen[i][0]) >= 4:
			minst = 19 if int(_balk["knop"]) >= 22 else 16
		_laat_passen(UiThema.staand_knop_breed(k, int(pogingen[i][0])), minst)
		if i == pogingen.size() - 1 or get_combined_minimum_size().x <= vrij + 0.5:
			break
		remove_child(rooster)
		rooster.queue_free()
	_maat_balk = get_combined_minimum_size()
	_maat_voor = _balk

# ------------------------------------------------------------------ het bord

## Is this strip a board right now?
func heeft_vlak() -> bool:
	return _vlak != null and is_instance_valid(_vlak)

## The board itself (`UiSchrijfvlak` or `UiZegvlak`), null while it is buttons.
func vlak() -> Control:
	return _vlak if heeft_vlak() else null

## Would this strip be a board in the bar of the frame as it stands?
func wil_vlak() -> bool:
	if schrijf.is_empty() or _zonder_vlak == World.kader_rect().size:
		return false
	if _wijze() == Antwoord.ZEG:
		return ResourceLoader.exists(ZEGVLAK)
	return _hokje_hoog(_hokje_min()) * 0.86 >= HOKJE_SMAL

## No room for the board on this frame (`Ui.balk_bepaal`): the four buttons.
func laat_vlak_los() -> void:
	_zonder_vlak = World.kader_rect().size
	if in_balk:
		custom_minimum_size = Vector2.ZERO
		_bouw(_keuzes, World.kader_rect().size.x, Ui.maten, true)
	else:
		_maat_balk = Vector2.ZERO

func _wijze() -> String:
	# a microphone that gave up on this question is a slate from then on
	return Antwoord.SCHRIJF if _vlak_op > 0 else str(schrijf.get("wijze", Antwoord.SCHRIJF))

func _hokje_min() -> float:
	if str(Ui.balk_maten_nu().get("vorm", "hoog")) == "staand" and _krap != World.kader_rect().size:
		return HOKJE_MIN_STAAND
	return HOKJE_MIN

## The roomy boxes do not fit the panel with this card (`Ui._bepaal_staand`): the
## least ones, on this frame.  False when it already was that tight.
func maak_krap() -> bool:
	if _krap == World.kader_rect().size or _wijze() == Antwoord.ZEG:
		return false
	_krap = World.kader_rect().size
	if heeft_vlak():
		_vlak_doel = 0.0
		_vlak.custom_minimum_size = _vlak_bij(0.0)
		custom_minimum_size = Vector2.ZERO
		_maat_balk = get_combined_minimum_size()
	return true

## Roomy boxes again: the board leaves the card's sum line for a row of its own
## under the card (`Ui._bepaal_staand`), where it is measured afresh.
func maak_ruim() -> void:
	if _krap != World.kader_rect().size:
		return
	_krap = Vector2(-1.0, -1.0)
	if heeft_vlak():
		_vlak_doel = 0.0
		_vlak.custom_minimum_size = _vlak_bij(0.0)
		custom_minimum_size = Vector2.ZERO
		_maat_balk = get_combined_minimum_size()

## The widest a board may be in the bar of this frame.
func _vlak_breed_max() -> float:
	var k := World.kader_rect().size
	match str(Ui.balk_maten_nu().get("vorm", "hoog")):
		"staand":
			return k.x - 2.0 * UiThema.PANEEL_ZIJ
		"zij":
			return UiThema.zij_breed(k) - 2.0 * Ui.BALK_LUCHT - 4.0
	return minf(k.x - 24.0, 460.0)

## The box height nearest to `wens` at which the slate still fits the width.
func _hokje_hoog(wens: float) -> float:
	var n := int(schrijf.get("hokjes", 2))
	var inzet := UiSchrijfvlak.LEI_RAND + UiSchrijfvlak.LEI_BINNEN
	var gat := 8.0
	var breed := (_vlak_breed_max() - 2.0 * inzet - VLAK_LUCHT - gat * (n - 1)) / float(n)
	return minf(wens, breed / 0.86)

## The slate's size for a box height.
func _lei_maat(hokje: float) -> Vector2:
	var n := int(schrijf.get("hokjes", 2))
	var inzet := UiSchrijfvlak.LEI_RAND + UiSchrijfvlak.LEI_BINNEN
	var kop := clampf(hokje * 0.15, 12.0, 22.0) if n > 1 else 0.0
	return Vector2(ceilf(n * hokje * 0.86 + 8.0 * (n - 1) + 2.0 * inzet + VLAK_LUCHT),
		ceilf(hokje + kop + 2.0 * inzet))

## The least and the most the board takes in the bar of this frame.
func vlak_min() -> Vector2:
	if _wijze() == Antwoord.ZEG:
		return Vector2(minf(ZEG_MIN.x, _vlak_breed_max()), ZEG_MIN.y)
	return _lei_maat(_hokje_hoog(_hokje_min()))

func vlak_wens() -> Vector2:
	if _wijze() == Antwoord.ZEG:
		return Vector2(minf(ZEG_WENS.x, _vlak_breed_max()), ZEG_WENS.y)
	return _lei_maat(_hokje_hoog(HOKJE_WENS))

## The board's size at a height the bar has for it: between its least and its
## most, the slate's width following its boxes.
func _vlak_bij(hoog: float) -> Vector2:
	var mn := vlak_min()
	var mx := vlak_wens()
	var h := clampf(hoog, mn.y, mx.y)
	if mx.y - mn.y < 0.5:
		return mn
	return Vector2(ceilf(lerpf(mn.x, mx.x, (h - mn.y) / (mx.y - mn.y))), floorf(h))

## The bar has `hoog` units of height for the board (`Ui._vlak_rek`): it takes
## what it can use.  True when its size changed.
func rek_vlak(hoog: float, breed := INF) -> bool:
	if not heeft_vlak():
		return false
	var doel := _vlak_bij(hoog)
	var mn := vlak_min()
	if doel.x > breed and doel.x - mn.x > 0.5:
		# not wider than the bar has beside the card: a lower board is a narrower one
		doel = _vlak_bij(lerpf(mn.y, doel.y, clampf((breed - mn.x) / (doel.x - mn.x), 0.0, 1.0)))
	_vlak_doel = doel.y
	if doel.is_equal_approx(_vlak.custom_minimum_size):
		return false
	_vlak.custom_minimum_size = doel
	custom_minimum_size = Vector2.ZERO
	_maat_balk = get_combined_minimum_size()
	return true

## What the bar measures the fit with: the board at its least (`soort` "min") or
## at its most ("wens"); a strip of buttons is what it is.
func maat_vlak(soort: String) -> Vector2:
	if not wil_vlak():
		return maat_balk()
	return vlak_wens() if soort == "wens" else vlak_min()

func _bouw_vlak() -> void:
	var v: Control = null
	if _wijze() == Antwoord.ZEG:
		v = (load(ZEGVLAK) as GDScript).new() as Control
		if v.has_signal("geeft_op"):
			v.connect("geeft_op", _vlak_geeft_op)
	else:
		var lei := UiSchrijfvlak.new()
		lei.op_krijt = func(_begin: bool) -> void: Snd.krijt()
		lei.wenk = true
		v = lei
	v.name = "Vlak"
	v.set("lei", true)
	v.set("mag", func() -> bool: return not op_slot and not _kaart_dicht())
	v.custom_minimum_size = _vlak_bij(_vlak_doel)
	add_child(v)
	_vlak = v
	v.call("vraag", int(schrijf.get("hokjes", 2)), int(schrijf.get("goed", 0)))
	if _vlak_klaar >= 0:
		v.call("toon_goed", _vlak_klaar)
	else:
		# built again while a miss on this question still shows (a game that draws
		# its card again after a miss): what the board read stays for its time
		var mis := Ui.bord_mis(_kaart_id(), int(schrijf.get("goed", 0)))
		if not mis.is_empty() and v.has_method("toon_mis"):
			v.call("toon_mis", int(mis["getal"]), float(mis["rest"]))
	v.connect("oordeel", _op_oordeel)
	if v.has_signal("weer_open"):
		v.connect("weer_open", _meld_vlak)
	_maat_balk = get_combined_minimum_size()
	_maat_voor = _balk
	_meld_vlak()

## The board was built, opened again after a miss, or swapped (speech → slate):
## the shell reports where it is (`[probe] schrijfvlak …`, for `tools/speel.js`).
signal vlak_veranderd()

func _meld_vlak() -> void:
	vlak_veranderd.emit()
	Ui.bord_veranderd.emit(_kaart_id())

func _kaart_dicht() -> bool:
	var k = _kaart
	return k != null and "pauze" in k and bool(k.pauze)

## What the board read or heard.  A number — the answer or another one — is the
## child's answer exactly as a tapped button is; a box it could not read or a
## word it did not catch is nothing at all (never a miss, not an interaction).
func _op_oordeel(uit: Dictionary) -> void:
	var soort := str(uit.get("soort", ""))
	if soort != "goed" and soort != "mis":
		return
	if op_slot:
		return
	var n := int(uit.get("getal", -1))
	var kies: Callable = schrijf.get("kies", Callable())
	if n < 0 or not kies.is_valid():
		return
	Reken.laat_door("reken" if Ui.kaart_rekent(_kaart) else "spel", "strook:" + _kaart_id(), _vlak)
	if soort == "goed":
		_vlak_klaar = n
	# the same door as a tapped button (`Ui.roep` times the answer on its way)
	Ui.roep(func(_id: String, k) -> void: kies.call(n, k), ["n%d" % n, _kaart])
	_meld_vlak()

## The microphone cannot go on (no recogniser, no permission, twice not
## understood): this question gets the slate — never a dead end.
func _vlak_geeft_op() -> void:
	_vlak_op += 1
	if in_balk:
		custom_minimum_size = Vector2.ZERO
		_bouw.call_deferred(_keuzes, World.kader_rect().size.x, Ui.maten, true)

## The letter size one row of these answers would end at, long or short words.
func _woord_maat(keuzes: Array, kort: bool, k: Vector2, mt: Dictionary) -> int:
	var proef := HBoxContainer.new()
	add_child(proef)
	_vul(proef, keuzes, kort, mt)
	_laat_passen(UiThema.staand_knop_breed(k, keuzes.size()), UiThema.VLOER)
	var maat := _knopen[0].get_theme_font_size("font_size")
	remove_child(proef)
	proef.queue_free()
	return maat

## Every button at one letter size with which none is wider than its share.
func _laat_passen(breed: int, minst: int) -> void:
	var maat := int(_balk["knop"])
	while maat > minst:
		var past := true
		for b in _knopen:
			# its words, not `custom_minimum_size`: that is the share itself
			past = past and _woord_breed(b) <= float(breed)
		if past:
			return
		maat -= 1
		for b in _knopen:
			b.add_theme_font_size_override("font_size", maat)

func _woord_breed(b: Button) -> float:
	var sb := b.get_theme_stylebox("normal")
	var zij := 0.0 if sb == null else sb.get_minimum_size().x
	var f := b.get_theme_font("font")
	var breed := 0.0
	for regel in b.text.split("\n"):
		breed = maxf(breed, f.get_string_size(regel, HORIZONTAL_ALIGNMENT_LEFT, -1,
			b.get_theme_font_size("font_size")).x)
	return breed + zij + 2.0

## The minimum size this strip would have in the bar, whether or not it is
## drawn there now (B4).  Mirrors `UiSomkaart.maat_balk()`.
func maat_balk() -> Vector2:
	if not in_balk and wil_vlak():
		# floating now, a board once it docks: the board at its least, unbuilt
		return vlak_min()
	if in_balk and _balk != _maten_nu():
		# the frame turned (`hoog` <-> `zij`): build for this one, without the
		# size `Hits` pinned in for the old one
		custom_minimum_size = Vector2.ZERO
		_bouw(_keuzes, World.kader_rect().size.x, Ui.maten, true)
	if in_balk:
		_maat_balk = get_combined_minimum_size()
		return _maat_balk
	if _maat_balk != Vector2.ZERO and _maat_voor == _maten_nu():
		return _maat_balk
	var pin := custom_minimum_size
	_bouw(_keuzes, World.kader_rect().size.x, Ui.maten, true)
	var m := _maat_balk
	_bouw(_keuzes, World.kader_rect().size.x, Ui.maten, false)
	custom_minimum_size = pin
	return m

func _maten_nu() -> Dictionary:
	return Ui.balk_maten_nu()

# ------------------------------------------------------------------ slepen

## The strip is glued under the card and catches the finger, so a drop that
## lands on it dies there (Z1).  It hands the drop on to the catch area
## underneath it, like every hotspot Control does.
func _can_drop_data(at: Vector2, lading: Variant) -> bool:
	return Hits.vang_onder(get_global_position() + at, lading) != null

## In the TARGET's own coordinates, never the strip's `at`.
func _drop_data(at: Vector2, lading: Variant) -> void:
	var punt := get_global_position() + at
	var v := Hits.vang_onder(punt, lading)
	if v != null:
		v._drop_data(punt - v.get_global_position(), lading)

func _vul(rij: Container, keuzes: Array, kort: bool, mt: Dictionary) -> void:
	_knopen.clear()
	# In the bar the buttons wear their own stylebox set.  The `Keuzeknop`
	# variation carries 8 units of content margin on each side, and an
	# explicit stylebox margin beats a control-level `content_margin_*`
	# override, so trimming the constant does nothing.  In `zij` the buttons
	# stand two beside each other in a narrow column: there the padding is 2
	# units, so "🪙 €10" and its neighbour both fit.
	var zij := in_balk and str(_balk.get("vorm", "hoog")) == "zij"
	var stijlen := _balk_stijlen(2) if zij else (_balk_stijlen(6) if in_balk else {})
	for keuze in keuzes:
		var woord: String = str(keuze.get("kort", keuze.get("tekst", ""))) if kort \
			else str(keuze.get("tekst", ""))
		var icoon := str(keuze.get("icoon", ""))
		var b := Button.new()
		b.name = "K" + str(keuze.get("id", woord))
		b.theme_type_variation = "Keuzeknop"
		b.text = UiTekst.schoolteken(("%s %s" % [icoon, woord]).strip_edges())
		b.tooltip_text = str(keuze.get("titel", woord))
		if in_balk:
			# The bar's own button size: never under the tap floor, and the
			# width and height come straight from the table (B4).
			b.custom_minimum_size = Vector2(float(_balk["knop_breed"]), float(_balk["knop_hoog"]))
			if rij is GridContainer and str(_balk.get("vorm", "")) == "staand":
				# never under the tap floor, never wider than its share
				b.custom_minimum_size.x = float(UiThema.staand_knop_breed(
					World.kader_rect().size, (rij as GridContainer).columns))
				b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			if zij:
				b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.add_theme_font_size_override("font_size", int(_balk["knop"]))
			for toestand in stijlen:
				b.add_theme_stylebox_override(toestand, stijlen[toestand])
		else:
			b.custom_minimum_size = Vector2(UiThema.HOT, UiThema.HOT)
			b.add_theme_font_size_override("font_size", los_maat(mt))
		b.clip_text = false
		var kies: Callable = keuze.get("kies", Callable())
		var id := str(keuze.get("id", ""))
		if kies.is_valid():
			b.pressed.connect(func() -> void:
				if op_slot:
					return
				# the rekenwacht counts the answer: maths on a maths card (wrong
				# ones too — the child is doing maths), else a free tap.  An
				# answer is never refused.
				Reken.laat_door("reken" if Ui.kaart_rekent(_kaart) else "spel",
					"strook:" + _kaart_id(), b)
				Snd.tik()
				_druk(b)
				Ui.roep(kies, [id, _kaart]))
		rij.add_child(b)
		_knopen.append(b)
	if op_slot:
		# a strip rebuilt while locked stays locked
		slot(true)

## One line for a tool that plays a whole turn by itself (`tools/speel.js`, step
## `auto`): how many choices this strip has, the right number of a number card
## and the button that carries it (0 = a board, or a card with choices of its
## own).  A line on the console, nothing on the glass.
func spiek_regel(id: String) -> String:
	var goed := str(schrijf.get("goed", "?"))
	var k := 0
	if goed != "?" and not heeft_vlak():
		for i in _knopen.size():
			var woorden := _knopen[i].text.split(" ", false)
			if not woorden.is_empty() and woorden[woorden.size() - 1] == goed:
				k = i + 1
	return "[probe] spiek %s n=%d goed=%s k=%d bord=%d" % [id, _keuzes.size(), goed, k,
		1 if heeft_vlak() else 0]

## A pressed answer button gives a little squash (owner 2026-12-15, "levendig").
static func _druk(b: Button) -> void:
	if not World.levendig() or not is_instance_valid(b) or not b.is_inside_tree():
		return
	b.pivot_offset = b.size * 0.5
	var tw := b.create_tween()
	tw.tween_property(b, "scale", Vector2(0.9, 0.9), 0.06)
	tw.tween_property(b, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK)

## The word size on a floating card's answer button: the world's size, three
## more where the frame is roomy (owner 2026-12-14, "de text in de antwoord
## vakjes iets groter") — only on a wide frame (a tablet held sideways, a
## desktop): upright at 768 a shop's money strip of four no longer fits, and a
## phone (`wereld` under 16) keeps its cut sizes.
static func los_maat(mt: Dictionary) -> int:
	var w := int(mt["wereld"])
	return w + 3 if w >= 16 and World.kader_rect().size.x >= 900.0 else w

## The id of the card this strip answers, for the rekenwacht's `bron`.
func _kaart_id() -> String:
	var k = _kaart
	return str(k.id) if k != null and "id" in k else ""

## The bar's own button stylebox set: the `Keuzeknop` look with a small
## content margin, so a wide money strip stays inside its block.  The hover
## and pressed tints are the theme's own, rebuilt here because the margin has
## to travel with the box that carries it.
static func _balk_stijlen(rand: int) -> Dictionary:
	# the same pressable key as every answer button in the room (UiThema)
	return UiThema.knop_staten(UiThema.vulling(UiThema.knop_vlak(UiThema.WIT, 14), rand, rand))
