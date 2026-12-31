class_name UiSomkaart
extends PanelContainer
## The sum card: one line of squared paper hanging ON the object
## (HOTEL.md §9, world.md §5.5, art-sound-rules.md §16.6).
##
## Structure — the node names are part of the contract, `Ui.Kaart` addresses
## them:  Kolom/Regel · Kolom/Rij/Som · Kolom/Rij/Vak · Kolom/Hulp.
##
## The mandatory sentence is a `Label` with word wrapping and no ellipsis: on a
## narrow phone the sentence takes a second line rather than shrinking, because
## "het dier blijft zichtbaar" beats "de zin op één regel" (art §17.1).

signal ok_getikt()

const BREED := 290       ## the card's maximum at 14 px letters; it widens with them
const BREED_KLEIN := 170 ## below a 360 unit frame (art §16.6)
## A ruled line lies this far under the baseline of its text.  It was 0.5: the
## letters stood ON the line, it ran along their feet and through every g, j and
## p, and the sentence read badly (owner, 2026-12-17: "de tekst staat erg op het
## papierlijntje maar moet een klein beetje boven het lijntje").  At 3 the text
## stands a little above its line, as in a real exercise book.
const ONDER := 3.0
## The gap in a sum line ("5, 15, __, 35"): the answer box stands IN it, where
## the missing number belongs, instead of after the line (owner, 2026-12-06:
## "het is niet duidelijk wat je precies moet doen in een som").
const GAT := "__"

var regel_label: Label
var regel2_label: Label
var som_label: Label
var vak_label: Label
## The part of the sum line AFTER its gap (`GAT`): "5, 15, [  ], 35".
var som_na_label: Label
var hulp_label: Label
var max_cijfers := 2
var icoon := ""
var _goed := false
var _af := false
## True while this card is the one docked in the maths bar (`B4`).  In that
## stand it brings no panel of its own — the bar's paper is already behind it —
## no ruled lines, and it reads its sizes from `UiThema.balk_maten` instead of
## the little chrome table.
var in_balk := false
var _balk := {}
## The minimum size of this card AS IT WOULD BE in the bar, cached so the bar
## can measure the candidate in bar-mode even while the card is drawn floating
## (a help line that arrived after the bar let go).  `Vector2.ZERO` = unknown;
## every content change clears it so the next measure recomputes.
var _maat_balk := Vector2.ZERO
var _maat_kader := Vector2.ZERO     ## ... in a frame of this size
var _o := {}
var _mt := {}
var _smal := false
## Voorlezen (2026-12-17, `ui/voorlezen.gd`): while a Dutch voice is known,
## the sound is on and the parent's switch is on, a tap on the sentence reads
## it aloud (`_spreek`), and the card's last sentence ends in a small, faded
## speaker (`_spreker`).  The speaker's room is a right margin on that label
## (`spreker_ruimte`: its own width and a small gap) that every measure of the
## card subtracts (`_zin_breedte`, `inhoud_hoogte`), so the card grows by the
## speaker and nothing else; where that room would push the sentence onto
## another line the card shows no speaker (a tap still reads it).  Without a
## voice the card is byte for byte what it was.
const SPREEK_SCHAAL := 0.7    ## of the sentence's letter size
const SPREEK_GAT := 0.15      ## the gap before it, of the sentence's letter size
const SPREEK_ALFA := 0.55
var _spreek := false
var _spreker: Label = null    ## the sentence the speaker stands after; null = none
var _spreker_rand := 0.0      ## the room kept for it on that label's right (0: there was room)

## The live content of the lines a game may set AFTER the card opened
## (`som()`, `hulp()`, `zet_regel()`, `zet_regel2()`).  `_bouw` rebuilds the
## children from these, never from the stale option dictionary, so a re-render
## for the bar or back to floating keeps every line the card is showing — a
## help line that a rebuild dropped used to make the released card answer its
## Control minimum (a tower) to `Hits` (B4).
var _hulp := ""
var _som := ""
var _regel := ""
var _regel2 := ""
## The answer the child tapped, shown in the box.  A bar re-render rebuilds
## the box, so this live field is what keeps the number (or the ✓) on it.
var _vak := ""

## THE SLATE IN THE SUM (2026-12-28, the panel of an upright screen).  Where the
## answer is WRITTEN or SAID (`hotel/antwoord.gd`) the board does not stand under
## the card but IN its sum line, where the answer box was: "6 × 7 =" and then the
## slate, as a child writes it at school — and one row lower than the box over
## the board, which is what lets a card of two sentences keep its slate on a
## panel of 200 units.  The card only keeps the PLACE: the answer box becomes a
## see-through placeholder of the board's size (`zet_inlijn`), `Ui.balk_plek`
## lays the strip over it (`inlijn_plek`), and when the strip is gone the box is
## the answer box again, at the size the board had — the card does not jump.
var _inlijn := Vector2.ZERO

## Can this card carry a board in its sum line?  Not one that asked for no box.
func inlijn_kan() -> bool:
	return bool(_o.get("vak", (_o.get("keuzes", []) as Array).is_empty())) and vak_label != null

func inlijn() -> Vector2:
	return _inlijn

func zet_inlijn(maat: Vector2) -> void:
	if maat.is_equal_approx(_inlijn):
		return
	_inlijn = maat
	_maat_balk = Vector2.ZERO
	if vak_label != null and in_balk:
		vak_label.custom_minimum_size = _vak_maat(vak_label.get_theme_font_size("font_size"))
		_verf_vak()
		_zet_som_delen()

## A game may hide the answer box of the card it just got (the voerkar does):
## while a board stands in it, it is that board's place and stays.
func houd_inlijn() -> void:
	if _inlijn_aan() and vak_label != null and not vak_label.visible:
		_zet_som_delen()

## The answer box's size in the bar at this letter size: the board's while it
## stands in the sum line of the panel.
func _vak_maat(som_maat: int) -> Vector2:
	if _inlijn_aan():
		return _inlijn
	return Vector2(40, som_maat + 4)

func _inlijn_aan() -> bool:
	return _inlijn != Vector2.ZERO and in_balk and str(_balk.get("vorm", "")) == "staand"

## ... and the board itself still stands there (its strip lives).
func _bord_staat() -> bool:
	return _inlijn_aan() and Hits.spot(str(_o.get("id", "")) + "_keuzes") != null

## The width of the sum row without the answer box, its gaps included.
func _rij_rest() -> float:
	var b := 0.0
	for l in [som_label, som_na_label]:
		if l != null and (l as Label).visible:
			b += (l as Label).get_combined_minimum_size().x + 6.0
	return b

## What the card would measure in the bar with a board of `maat` in its sum line
## (the fit is measured with the board at its least, `Ui.balk_nodig`).
func maat_inlijn(maat: Vector2) -> Vector2:
	var w := _balk_breed()
	var rij_h := maat.y
	for l in [som_label, som_na_label]:
		if l != null and (l as Label).visible:
			rij_h = maxf(rij_h, (l as Label).get_combined_minimum_size().y)
	return Vector2(maxf(w, _rij_rest() + maat.x), inhoud_hoogte(w, rij_h))

## What the bar has for a board in this card's sum line: `x` the width beside
## the sum, `y` the height the card takes without that row.
func inlijn_rest() -> Vector2:
	var w := _balk_breed()
	return Vector2(w - _rij_rest(), inhoud_hoogte(w, 0.0))

## Where the board stands, in the card's own units (the placeholder's place as
## the containers will lay it out: the row centred, under the sentences).
func inlijn_plek(breed: float) -> Rect2:
	if not _inlijn_aan() or vak_label == null or not vak_label.visible:
		return Rect2()
	var w := _balk_breed()
	var y := UiThema.wrap_hoogte(regel_label, w - spreker_ruimte(regel_label))
	if regel2_label.visible:
		y += UiThema.wrap_hoogte(regel2_label, w - spreker_ruimte(regel2_label))
	var rij_b := _rij_rest() + _inlijn.x
	var x := maxf(0.0, (breed - rij_b) * 0.5)
	if som_label != null and som_label.visible:
		x += som_label.get_combined_minimum_size().x + 6.0
	var rij_h := _inlijn.y
	for l in [som_label, som_na_label]:
		if l != null and (l as Label).visible:
			rij_h = maxf(rij_h, (l as Label).get_combined_minimum_size().y)
	return Rect2(Vector2(x, y + (rij_h - _inlijn.y) * 0.5), _inlijn)

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	# The ruled lines follow the text, so a card that moves is a paper to redraw.
	item_rect_changed.connect(_lijnen_verschoven)

func _ready() -> void:
	if not Ui.rust_modus() and DisplayServer.get_name() != "headless" and is_inside_tree() and not Engine.is_editor_hint():
		pivot_offset = custom_minimum_size * 0.5
		scale = Vector2(0.92, 0.92)
		modulate.a = 0.0
		var tw := create_tween().set_parallel()
		tw.tween_property(self, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(self, "modulate:a", 1.0, 0.12)

## `o` is the somkaart option dictionary; `smal` is true below a 360 unit frame.
## `balk` renders the card for the maths bar (B4): no panel, no ruled lines,
## the bar's own big sizes and the bar's own width.
var _breed_max := float(BREED)

## The widest this card may get where it stands now (floating: its own cap in
## the frame; in the bar: the bar's width).
func breed_max() -> float:
	return _breed_max

func bouw(o: Dictionary, mt: Dictionary, smal: bool) -> void:
	_o = o
	_mt = mt
	_smal = smal
	# Seed the live content from the option dictionary; the setters below keep
	# it current so a re-render never drops a line the card is showing.
	_regel = str(o.get("regel", ""))
	_regel2 = str(o.get("regel2", ""))
	_som = str(o.get("som", ""))
	_bouw(bool(o.get("in_balk", false)))

## Re-render the card in the bar (`aan`) or floating on its object.  Called by
## the bar when it takes or releases the card, so the look always matches the
## dock state: a docked card is big and bare, a floating card keeps its paper.
func zet_balk_stand(aan: bool) -> void:
	if aan == in_balk and not (aan and Ui.staand() and _balk != Ui.balk_maten_nu()):
		return
	_bouw(aan)

func _bouw(balk: bool) -> void:
	in_balk = balk
	var kader := World.kader_rect().size
	_balk = Ui.balk_maten_nu() if balk else {}
	# The sentence is written at the world's size, not at the 14 px of the
	# chrome's little labels (owner, 2026-09-23: "de tekst is er klein").  The
	# bar has room of its own and goes bigger still; a floating card shares
	# the room with everything in it, and at the bar's 22/34 the key card grew
	# to 437 units and covered the counter it must leave free (V1 finding 4).
	var zin_grootte := int(_mt["wereld"])
	var som_grootte := int(_mt["somlijn"]) if not _smal \
		else maxi(UiThema.VLOER, int(_mt["somlijn"]) - 4)
	if balk:
		zin_grootte = int(_balk["zin"])
		som_grootte = int(_balk["som"])
	# A rebuild drops the children the previous stand made.
	for kind in get_children():
		remove_child(kind)
		kind.queue_free()
	# On a narrow frame the card takes the frame width minus its margins, never
	# less than BREED_KLEIN: a 28-character F4 sentence must stay on one line
	# (I2, kraam at 360×740).  In the bar the width is the bar's own: the
	# whole frame minus a 24 unit gutter, or the left block in shape `laag`.
	var breed := BREED
	if balk:
		breed = int(_balk_breed())
		custom_minimum_size = Vector2(breed, 0)
	else:
		# BREED was measured for 14 px letters; the card widens with them, so
		# the sentence that fitted on one line still does (I2), and never past
		# the frame.
		var ruim := maxi(BREED, int(round(float(BREED) * float(zin_grootte) / 14.0)))
		breed = ruim if kader.x < 1.0 else clampi(int(kader.x) - 24, BREED_KLEIN, ruim)
		# A floating card carries no width of its own: the sentence line sets
		# it (HEAD behaviour).  Clearing the bar's pinned width here is what
		# stops a card that docked at the bar width from floating on at that
		# width after the bar lets go — `Hits` would pin it and place the
		# card outside the frame (B4).
		custom_minimum_size = Vector2.ZERO
	_breed_max = float(breed)
	if balk:
		# The bar paints the paper; the card adds nothing but its text.
		var kaal := StyleBoxFlat.new()
		kaal.bg_color = Color(0, 0, 0, 0)
		add_theme_stylebox_override("panel", kaal)
	else:
		add_theme_stylebox_override("panel", _papier())
	var kolom := VBoxContainer.new()
	kolom.name = "Kolom"
	kolom.add_theme_constant_override("separation", 0 if balk else (2 if _smal else 4))
	# A container sorts its children deferred, after the card may already have
	# drawn: the lines are redrawn once the text really stands where it stands.
	kolom.sort_children.connect(_lijnen_verschoven)
	add_child(kolom)

	var vak_grootte := som_grootte if balk else (int(_mt["somvak"]) if not _smal
		else maxi(UiThema.VLOER, int(_mt["somvak"]) - 4))

	regel_label = Label.new()
	regel_label.name = "Regel"
	regel_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	regel_label.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	regel_label.custom_minimum_size = Vector2(0, 0)
	regel_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	regel_label.add_theme_font_size_override("font_size", zin_grootte)
	regel_label.add_theme_color_override("font_color", UiThema.INKT)
	icoon = str(_o.get("icoon", ""))
	regel_label.text = UiTekst.schoolteken(_zin(icoon, _regel))
	kolom.add_child(regel_label)

	# A second SHORT sentence is allowed when another number belongs to it (a
	# stock, for instance).  Three sentences never exist (HOTEL.md §9).
	regel2_label = Label.new()
	regel2_label.name = "Regel2"
	regel2_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	regel2_label.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	regel2_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	regel2_label.add_theme_font_size_override("font_size", zin_grootte)
	regel2_label.add_theme_color_override("font_color", UiThema.INKT)
	regel2_label.text = UiTekst.schoolteken(_regel2)
	regel2_label.visible = not regel2_label.text.is_empty()
	kolom.add_child(regel2_label)
	_spreek = Ui.voorlezen.kan()
	for l in [regel_label, regel2_label]:
		(l as Label).draw.connect(_teken_spreker.bind(l))

	var rij := HBoxContainer.new()
	rij.name = "Rij"
	rij.add_theme_constant_override("separation", 6)
	rij.sort_children.connect(_lijnen_verschoven)
	kolom.add_child(rij)

	som_label = Label.new()
	som_label.name = "Som"
	som_label.text = UiTekst.schoolteken(_som)
	som_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	# In the bar the somlijn never shrinks: that shrink bought room for a
	# keypad that no longer exists (B4).
	som_label.add_theme_font_size_override("font_size", som_grootte)
	som_label.add_theme_color_override("font_color", UiThema.INKT)
	# No empty ruled line left behind: a card without a sum shows no sum line
	# (B4 — was band 3, the was end-card, the zwembad start card).
	som_label.visible = not som_label.text.is_empty()
	rij.add_child(som_label)

	vak_label = Label.new()
	vak_label.name = "Vak"
	vak_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vak_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if balk:
		vak_label.custom_minimum_size = _vak_maat(som_grootte)
	else:
		vak_label.custom_minimum_size = Vector2(32, 32) if _smal else Vector2(40, 34)
	vak_label.add_theme_font_size_override("font_size", vak_grootte)
	vak_label.add_theme_color_override("font_color", UiThema.INKT)
	# the box shows the number the child tapped; a strip of WORDS needs no box
	vak_label.text = _vak
	_verf_vak()
	rij.add_child(vak_label)

	som_na_label = Label.new()
	som_na_label.name = "SomNa"
	som_na_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	som_na_label.add_theme_font_size_override("font_size", som_grootte)
	som_na_label.add_theme_color_override("font_color", UiThema.INKT)
	rij.add_child(som_na_label)
	_zet_som_delen()

	hulp_label = Label.new()
	hulp_label.name = "Hulp"
	hulp_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hulp_label.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	hulp_label.add_theme_font_size_override("font_size", zin_grootte)
	hulp_label.add_theme_color_override("font_color", UiThema.INKT2)
	hulp_label.text = _hulp
	hulp_label.visible = not _hulp.is_empty()
	kolom.add_child(hulp_label)

	if balk:
		# The bar is one tight stack: no extra line spacing anywhere on it, so
		# the sentence, the sum and the buttons all fit in the bar's height.
		for l in [regel_label, regel2_label, som_label, hulp_label]:
			l.add_theme_constant_override("line_spacing", 0)
		# In the tall bar the answer strip stands centred under the card, so the
		# sentence, the sum and the help line stand centred over it: flush left
		# on a paper the width of the frame they hugged its edge, far from the
		# buttons (owner, 2026-09-24: "De text onderaan is niet goed
		# gecentreerd").  The side column (`zij`) is the same stack, narrower.
		for l in [regel_label, regel2_label, hulp_label]:
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		rij.alignment = BoxContainer.ALIGNMENT_CENTER
	max_cijfers = int(_o.get("max", 2))
	# the speaker's room, once the sentence's alignment is known (voorlezen)
	_zet_spreker()
	# The sentence decides the width: it wraps at the card maximum instead of
	# being cut, and nothing forces the card wider than the sentence needs.
	regel_label.custom_minimum_size = Vector2(_zin_breedte(regel_label, int(breed)), 0)
	if regel2_label.visible:
		regel2_label.custom_minimum_size = Vector2(_zin_breedte(regel2_label, int(breed)), 0)
	if balk:
		# In the side column a long sum line ("27 + 13 + 40 + 20 =") is wider
		# than the column at the bar's size: it steps down, two points at a
		# time, until it fits or reaches the sentence's own size.  The tall bar
		# has the whole frame and never needs this.
		if str(_balk.get("vorm", "hoog")) in ["zij", "staand"]:
			var maat := som_grootte
			while maat > zin_grootte and rij.get_combined_minimum_size().x > float(breed):
				maat -= 2
				for l in [som_label, vak_label, som_na_label]:
					l.add_theme_font_size_override("font_size", maat)
				vak_label.custom_minimum_size = _vak_maat(maat)
		# The bar-mode minimum is what the bar measures; cache it now that the
		# children are built so a later floating render can still report it.
		_meet_balk()

## The card's content height measured by the THEME at `breed`, independent of
## what the labels' own minimums currently claim.  A wrapping `Label` reports
## its height at the width it was last LAID OUT at: a freshly built or
## just-shown label — or one left over a frame after the bar let go — has no
## honest width and answers one word per line (375 units for a card that
## draws 90).  Both the bar (`_meet_balk`) and the floating measure
## (`Ui.kaart_mat`) go through here so neither can dock or place a tower (B4).
## The `Kolom`'s own separation is added between the visible lines, so the
## number matches what the card really draws in either stand.
func inhoud_hoogte(breed: float, rij_hoog := -1.0) -> float:
	var kolom := get_node_or_null("Kolom")
	var sep := 4.0
	if kolom != null:
		sep = float(kolom.get_theme_constant("separation"))
	var lijnen: Array = []
	lijnen.append(UiThema.wrap_hoogte(regel_label, breed - spreker_ruimte(regel_label)))
	if regel2_label.visible:
		lijnen.append(UiThema.wrap_hoogte(regel2_label, breed - spreker_ruimte(regel2_label)))
	var rij := get_node_or_null("Kolom/Rij")
	if rij != null and rij.visible:
		# `rij_hoog`: the row at another height than it has now (`maat_inlijn`)
		lijnen.append(float(rij.get_combined_minimum_size().y) if rij_hoog < 0.0 else rij_hoog)
	if hulp_label.visible:
		lijnen.append(UiThema.wrap_hoogte(hulp_label, breed))
	var h := 0.0
	for i in lijnen.size():
		if i > 0:
			h += sep
		h += float(lijnen[i])
	return h

## The bar-mode minimum, measured by the THEME at the bar width — never by
## `get_combined_minimum_size()` (see `inhoud_hoogte`).
func _meet_balk() -> void:
	# The bar width comes from the CURRENT frame, never from the card's own
	# `custom_minimum_size`: that is pinned to whatever frame the card last
	# docked on, so after a resize the old bar width would ride along and the
	# card would be placed wider than the frame it now stands in (B4).
	var w := _balk_breed()
	if w < 1.0:
		w = BREED
	# A sum row that is wider than the column even at its smallest is what
	# makes the bar let go (`Ui.balk_breed_nodig`): report it, do not hide it.
	var rij := get_node_or_null("Kolom/Rij") as Control
	var breedte := w
	if rij != null and rij.visible:
		breedte = maxf(w, rij.get_combined_minimum_size().x)
	_maat_balk = Vector2(breedte, inhoud_hoogte(w))
	_maat_kader = World.kader_rect().size

## How many lines the sentences take in the bar at the letters they have now.
func zin_regels() -> int:
	var w := _balk_breed()
	var n := _regels(regel_label, w - spreker_ruimte(regel_label))
	if regel2_label.visible:
		n += _regels(regel2_label, w - spreker_ruimte(regel2_label))
	return n

## The width a docked card is drawn at: the whole frame minus a 24 unit gutter
## in the tall bar, the column minus its air in the side bar.
func _balk_breed() -> float:
	var kader := World.kader_rect().size
	if UiThema.balk_vorm(kader) == "zij":
		return UiThema.zij_breed(kader) - 8.0
	# ... minus what a board beside the card takes (`Ui.balk_naast_ruimte`, 2026-12-28)
	return kader.x - 24.0 - Ui.balk_naast_ruimte()

## The bar has another width for this card: a board came to stand beside it, or
## left (`Ui._zet_naast`).  Measured again, and written again when it is docked.
func herzie_balk_breed() -> void:
	_maat_balk = Vector2.ZERO
	if in_balk and absf(_breed_max - float(int(_balk_breed()))) > 0.5:
		custom_minimum_size = Vector2.ZERO
		_bouw(true)

## The minimum size this card would have in the bar, whether or not it is drawn
## there right now.  The bar measures its candidate in bar-mode so the fit
## decision is stable across a float/bar re-render (B4).
func maat_balk() -> Vector2:
	if in_balk and _balk != Ui.balk_maten_nu() and (Ui.staand() or str(_balk.get("vorm", "")) == "staand"):
		# the phone was turned between its panel and its side column: written for
		# this one first, or the letters of the other decide that it does not fit
		_bouw(true)
	if in_balk:
		# Even a laid-out card is measured by the theme: a help line that
		# just became visible has not been laid out at the bar width yet,
		# and the Control's own answer would be the one-word-per-line tower
		# again.
		_meet_balk()
		return _maat_balk
	# ... measured for THIS frame: a card that floated for a moment while the phone
	# was being turned kept the size of a bar it would never stand in, and floated on
	if _maat_balk != Vector2.ZERO and _maat_kader == World.kader_rect().size:
		return _maat_balk
	# Unknown: render bar-mode once, measure, and put the floating stand back
	# exactly as it was, including the size `Hits` pinned into it.
	var pin := custom_minimum_size
	_bouw(true)
	var m := _maat_balk
	_bouw(false)
	custom_minimum_size = pin
	return m

## The sum row is only there when there is something in it: a sum or an answer
## box.  `Ui.Kaart.som()` keeps this true when it fills the line later (B4).
func zet_som(tekst: String) -> void:
	_som = tekst
	_zet_som_delen()
	_maat_balk = Vector2.ZERO

## Lay the sum line and the answer box out: the box after the sum (`4 × 5 =`
## and then the box), or IN the gap of a sum with one (`5, 15, __, 35`).  A card that asks a number
## without any sum line shows no lone empty box: a box with nothing before it
## read as a field to type in, and there is no keypad.  It comes when the
## tapped answer lands in it.
func _zet_som_delen() -> void:
	if som_label == null or vak_label == null:
		return
	var wil_vak := bool(_o.get("vak", (_o.get("keuzes", []) as Array).is_empty()))
	var voor := _som
	var na := ""
	var i := _som.find(GAT)
	if wil_vak and i >= 0:
		voor = _som.substr(0, i).strip_edges(false, true)
		na = _som.substr(i + GAT.length()).strip_edges(true, false)
	som_label.text = UiTekst.schoolteken(voor)
	som_label.visible = not voor.is_empty()
	if som_na_label != null:
		som_na_label.text = UiTekst.schoolteken(na)
		som_na_label.visible = not na.is_empty()
	vak_label.visible = wil_vak and (not _som.is_empty() or (not _vak.is_empty() and not _wacht_vak())
		or _inlijn_aan())
	# while the board stands in the sum line the box under it is only its place
	_verf_vak()
	_ververs_rij()

## In the panel of an upright phone a number card without a sum line shows the
## tapped answer only when it is right and the strip is gone: a row that came and
## went with every tap cost the sentence its letters, or left a strip of empty
## paper between the question and its answers.
func _wacht_vak() -> bool:
	return in_balk and str(_balk.get("vorm", "")) == "staand" and Hits.spot(str(_o.get("id", "")) + "_keuzes") != null

func _ververs_rij() -> void:
	var r := get_node_or_null("Kolom/Rij")
	if r != null:
		r.visible = (som_label != null and som_label.visible) \
			or (vak_label != null and vak_label.visible)

## The help line is the one thing that changes the card's height after it
## opened, so it clears the bar-mode cache (B4).
func zet_hulp(tekst: String) -> void:
	_hulp = tekst
	if hulp_label != null:
		hulp_label.text = tekst
		hulp_label.visible = not tekst.is_empty()
	_maat_balk = Vector2.ZERO

## The number (or ✓) the child tapped, kept as a live field so a bar
## re-render of the card does not wipe the answer off the box (B4).
func zet_vak(tekst: String) -> void:
	_vak = tekst
	if vak_label != null:
		vak_label.text = tekst
	_zet_som_delen()

## How wide the sentence line may become before it wraps.  The measurement is
## synchronous (`Font.get_string_size`), so the card knows its shape before its
## first draw — there is no "measure after one paint and then shove".
func _zin_breedte(l: Label, breed: int) -> int:
	var f := l.get_theme_font("font")
	var maat: int = l.get_theme_font_size("font_size")
	if f == null:
		return breed - 20
	var nodig := f.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, maat).x
	return int(clampf(nodig + spreker_ruimte(l), 60.0, float(breed - 20)))

static func _zin(pictogram: String, regel: String) -> String:
	return ("%s %s" % [pictogram, regel]).strip_edges()

## Replace the sentence, keeping the pictogram first on that same line (F4).
func zet_regel(regel: String) -> void:
	_regel = regel
	if regel_label != null:
		regel_label.text = UiTekst.schoolteken(_zin(icoon, regel))
		_zet_spreker()
	_maat_balk = Vector2.ZERO

## Does the card carry a second line of words?
func heeft_regel2() -> bool:
	return not _regel2.is_empty()

func zet_regel2(regel: String) -> void:
	_regel2 = regel
	if regel2_label != null:
		regel2_label.text = UiTekst.schoolteken(regel)
		regel2_label.visible = not regel.is_empty()
		_zet_spreker()
	_maat_balk = Vector2.ZERO

# ------------------------------------------------------------- voorlezen

## The speaker goes at the end of the LAST sentence the card shows (`Regel2`
## when there is one), and only where its room keeps that sentence on the
## lines it had.
func _zet_spreker() -> void:
	_spreker = null
	_spreker_rand = 0.0
	for l in [regel_label, regel2_label]:
		if l != null and (l as Label).has_theme_stylebox_override("normal"):
			(l as Label).remove_theme_stylebox_override("normal")
		if l != null:
			(l as Label).queue_redraw()
	if not _spreek or regel_label == null:
		return
	var laatste: Label = regel2_label if regel2_label != null \
		and not regel2_label.text.is_empty() else regel_label
	if laatste.text.is_empty():
		return
	var r := _ruimte_voor(laatste)
	var w := _breed_max if in_balk else _breed_max - 20.0
	var regels := _regels(laatste, w)
	# a sentence on more lines: after its last line there is often room
	# already, and then nothing moves at all
	var midden := laatste.horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER
	if regels > 1 and _laatste_regel(laatste, w) + r * (2.0 if midden else 1.0) <= w:
		_spreker = laatste
		return
	if _regels(laatste, w - r) > regels:
		return
	var sb := StyleBoxEmpty.new()
	sb.content_margin_right = r
	laatste.add_theme_stylebox_override("normal", sb)
	_spreker = laatste
	_spreker_rand = r

## How wide the LAST line of `l`'s text is when it wraps at `w`.
func _laatste_regel(l: Label, w: float) -> float:
	var f := _font_van(l)
	if f == null:
		return w
	var ts := TextServerManager.get_primary_interface()
	var vorm := ts.create_shaped_text()
	ts.shaped_text_add_string(vorm, l.text, f.get_rids(), l.get_theme_font_size("font_size"),
		f.get_opentype_features())
	var breuk := ts.shaped_text_get_line_breaks(vorm, w, 0, TextServer.BREAK_MANDATORY
		| TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE)
	var breed := ts.shaped_text_get_width(vorm)
	if breuk.size() >= 2:
		var van := breuk[breuk.size() - 2]
		var rij := ts.shaped_text_substr(vorm, van, breuk[breuk.size() - 1] - van)
		breed = ts.shaped_text_get_width(rij)
		ts.free_rid(rij)
	ts.free_rid(vorm)
	return breed

## Does the card show the speaker right now?
func toont_spreker() -> bool:
	return _spreker != null

## Does a tap on the sentence read it aloud?
func leest_voor() -> bool:
	return _spreek

## The room kept for the speaker on label `l`'s right; 0 for every other label,
## and 0 when its sentence's last line already had room for it.
func spreker_ruimte(l: Label) -> float:
	return _spreker_rand if l != null and l == _spreker else 0.0

## How wide the speaker is with its gap, on label `l`'s letters.
func spreker_breedte(l: Label) -> float:
	return _ruimte_voor(l)

## The font the sentence is drawn in.  Off the tree a Control sees no theme
## (the window's theme reaches only what hangs under it), so the theme itself.
func _font_van(l: Label) -> Font:
	if l.is_inside_tree():
		return l.get_theme_font("font")
	return Ui.thema.get_font("font", "Label") if Ui.thema != null else l.get_theme_font("font")

func _spreker_maat(l: Label) -> int:
	return maxi(UiThema.VLOER, int(round(float(l.get_theme_font_size("font_size")) * SPREEK_SCHAAL)))

func _ruimte_voor(l: Label) -> float:
	var f := _font_van(l)
	if f == null:
		return 0.0
	var maat := _spreker_maat(l)
	return ceilf(f.get_string_size(UiTekst.SPREEK_TEKEN, HORIZONTAL_ALIGNMENT_LEFT, -1, maat).x
		+ float(l.get_theme_font_size("font_size")) * SPREEK_GAT)

## How many lines `l`'s text takes at width `w` (the theme's way of wrapping).
func _regels(l: Label, w: float) -> int:
	var f := _font_van(l)
	if f == null or w <= 1.0:
		return 1
	var maat := l.get_theme_font_size("font_size")
	var vlaggen := TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND \
		| TextServer.BREAK_ADAPTIVE
	var h := f.get_multiline_string_size(l.text, l.horizontal_alignment, w, maat, -1, vlaggen).y
	return maxi(1, int(round(h / maxf(1.0, f.get_height(maat)))))

## The voice came or went, the sound or the parent's switch changed: show or
## hide the speaker.  The card is built again, like a re-render for the bar,
## so every measure follows.  True when something changed.
func ververs_spreker() -> bool:
	if Ui.voorlezen.kan() == _spreek:
		return false
	_bouw(in_balk)
	_maat_balk = Vector2.ZERO
	return true

## The card entered the tree, or its theme changed: the speaker's room is
## measured again in the font that is really drawn.
func _notification(wat: int) -> void:
	if wat == NOTIFICATION_THEME_CHANGED and _spreek and regel_label != null \
			and is_instance_valid(regel_label) and regel_label.get_parent() != null \
			and regel_label.is_inside_tree():
		var was := _spreker
		var ruimte := spreker_ruimte(_spreker)
		_zet_spreker()
		if _spreker != was or spreker_ruimte(_spreker) != ruimte:
			regel_label.custom_minimum_size = Vector2(_zin_breedte(regel_label, int(_breed_max)), 0)
			if regel2_label.visible:
				regel2_label.custom_minimum_size = Vector2(_zin_breedte(regel2_label, int(_breed_max)), 0)
			_maat_balk = Vector2.ZERO

## The small, see-through speaker in the room after the last character.
func _teken_spreker(l: Label) -> void:
	if l != _spreker or l.text.is_empty():
		return
	var vak := l.get_character_bounds(l.text.length() - 1)
	var f := l.get_theme_font("font")
	if f == null or vak.size.x <= 0.0:
		return
	var maat := _spreker_maat(l)
	var m := f.get_string_size(UiTekst.SPREEK_TEKEN, HORIZONTAL_ALIGNMENT_LEFT, -1, maat)
	var plek := Vector2(vak.end.x + float(l.get_theme_font_size("font_size")) * SPREEK_GAT,
		vak.position.y + (vak.size.y - m.y) * 0.5 + f.get_ascent(maat))
	if plek.x + m.x > l.size.x + 1.0:
		return   # never past the sentence's own edge
	l.draw_string(f, plek, UiTekst.SPREEK_TEKEN, HORIZONTAL_ALIGNMENT_LEFT, -1, maat,
		Color(1, 1, 1, SPREEK_ALFA))

## What a tap on the sentence reads aloud: `regel`, then `regel2` — never the
## sum line (reading "70 min hoeveel is 51" would do half the child's work).
func spreekzin() -> String:
	var een := _regel.strip_edges()
	var twee := _regel2.strip_edges()
	if twee.is_empty() or een.is_empty():
		return een + twee
	var eind := UiTekst.spreektekst(een).right(1)
	return een + (" " if eind in [".", "?", "!"] else ". ") + twee

## Is `p` (in this card's own coordinates) on the sentence — `Regel` or
## `Regel2`, never the sum line, the answer box or the strip?
func op_zin(p: Vector2) -> bool:
	for l in [regel_label, regel2_label]:
		var lbl: Label = l
		if lbl != null and _zichtbaar(lbl) and Rect2(_in_kaart(lbl), lbl.size).has_point(p):
			return true
	return false

## A tap on the sentence reads it aloud.  Listening is no maths and no play:
## the rekenwacht lets it through always and counts it nowhere (`Reken.LUISTER`),
## also during a rekenmoment and while the animal naps; after a miss it reads
## the SAME question again and adds nothing (rule 3).
func _gui_input(e: InputEvent) -> void:
	if not _spreek:
		return
	var m := e as InputEventMouseButton
	if m == null or not m.pressed or m.button_index != MOUSE_BUTTON_LEFT:
		return
	if not op_zin(m.position):
		return
	accept_event()
	lees_voor()

func lees_voor() -> void:
	if not Reken.laat_door(Reken.LUISTER, "voorlezen"):
		return
	Ui.spreek(spreekzin())

func _papier() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = UiThema.KAART_AF if _af else UiThema.PAPIER
	sb.border_color = UiThema.PAPIER_RAND
	sb.set_border_width_all(2)
	sb.corner_radius_top_left = 6
	sb.corner_radius_bottom_left = 6
	sb.corner_radius_top_right = 14
	sb.corner_radius_bottom_right = 14
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 7
	sb.content_margin_bottom = 9
	sb.shadow_color = UiThema.SCHADUW_KL
	sb.shadow_size = 4
	sb.shadow_offset = Vector2(0, 2)
	return sb

func _verf_vak() -> void:
	if vak_label == null:
		return
	if _bord_staat():
		vak_label.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
		vak_label.add_theme_color_override("font_color", Color(0, 0, 0, 0))
		return
	vak_label.add_theme_color_override("font_color", UiThema.INKT)
	if _inlijn_aan():
		# the board is gone and its place is the answer box: the answer as big as
		# the board showed it
		vak_label.add_theme_font_size_override("font_size", int(clampf(_inlijn.y * 0.5, 24.0, 64.0)))
	var sb := StyleBoxFlat.new()
	sb.bg_color = UiThema.VAK_GOED if _goed else UiThema.VAK
	sb.set_corner_radius_all(8)
	sb.set_border_width_all(2)
	sb.border_color = UiThema.MUNT_D if _goed else UiThema.VAK_ONDER
	sb.border_width_bottom = 4
	sb.content_margin_left = 6
	sb.content_margin_right = 6
	vak_label.add_theme_stylebox_override("normal", sb)

func zet_goed(goed: bool) -> void:
	_goed = goed
	_verf_vak()
	if goed and vak_label != null and not Ui.rust_modus() and DisplayServer.get_name() != "headless" and is_inside_tree():
		vak_label.pivot_offset = vak_label.size * 0.5
		vak_label.scale = Vector2(1.15, 1.15)
		var tw := vak_label.create_tween()
		tw.tween_property(vak_label, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func zet_af() -> void:
	_af = true
	var sb := _papier()
	if in_balk and str(_balk.get("vorm", "")) == "staand":
		# in the panel of an upright phone the green is drawn AROUND the words: with
		# margins inside, a sentence that just fitted wrapped at the tick and jumped
		for kant in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
			sb.set_content_margin(kant, 0.0)
		sb.expand_margin_left = 8.0
		sb.expand_margin_right = 8.0
		sb.expand_margin_top = 4.0
		sb.expand_margin_bottom = 6.0
	add_theme_stylebox_override("panel", sb)

## Ticked (`Ui.Kaart.klaar()`): the question on this card has been answered.
func is_af() -> bool:
	return _af

## The sum line as the card shows it now ("" when it has none).
func som_tekst() -> String:
	return _som

# ------------------------------------------------------------------ slepen

## The card catches the finger (MOUSE_FILTER_STOP) and Godot stops a drop at the
## first such Control, so a card lying over a bowl swallowed the biscuit (Z1).
## It hands the drop on to the catch area underneath it, like every hotspot
## Control does.
func _can_drop_data(at: Vector2, lading: Variant) -> bool:
	return Hits.vang_onder(get_global_position() + at, lading) != null

## In the TARGET's own coordinates, never the card's `at`.
func _drop_data(at: Vector2, lading: Variant) -> void:
	var punt := get_global_position() + at
	var v := Hits.vang_onder(punt, lading)
	if v != null:
		v._drop_data(punt - v.get_global_position(), lading)

# ------------------------------------------------------------ het papier

## The ruled lines of this card's paper, in the card's own coordinates, top to
## bottom: one under every line of text the card draws, `ONDER` below that
## line's baseline, so a letter stands ON its line and no line runs through
## one (PLAN.md §3.1).  The paper used to rule a fixed 22 unit pitch from its
## top edge while a text row is 24 units plus the column's 4, so the lines
## drifted through the text: 2 units into the foot of the first sentence,
## through the middle of the second (the owner's screenshot, 2026-09-22).
## Both papers ask here: the floating card for itself, the maths bar for the
## docked card.
##
## Where the baseline is, measured in the web build (2026-09-22): a `Label`
## row is as tall as the WHOLE font chain (`Symbolen` reaches deep: 15 + 9 at
## size 14), and the text it holds — Nunito plus an emoji, 15 + 5 — is
## CENTRED in that row.  So the baseline is not "row top + ascent" (off by 2
## to 4 units, the line cut through the foot of every letter) but the row top
## plus half the slack plus the ascent of what is really written there.  The
## rows come from the label's own layout (`get_character_bounds` walks the
## lines it draws), so a sentence that wraps gets a line per row.
##
## The height of a row is taken the way the label cuts it: the text is shaped
## once and every row is a SUBSTRING of it, which keeps only the fonts that
## really draw in that row.  Shaping the row anew (`TextLine`) also counts
## the fonts the fallback merely tried — on the web build that is `Symbolen`
## for the emoji, 24/14 instead of 23/8 at size 22 — and the line came out
## 2.5 units high again; on the desktop both ways agree, so only the web
## build shows it.
func lijn_ys() -> PackedFloat32Array:
	var ys := PackedFloat32Array()
	var ts := TextServerManager.get_primary_interface()
	for l in [regel_label, regel2_label, som_label, hulp_label]:
		var lbl: Label = l
		if lbl == null or lbl.text.is_empty() or not _zichtbaar(lbl):
			continue
		var f := lbl.get_theme_font("font")
		if f == null:
			continue
		var maat := lbl.get_theme_font_size("font_size")
		var boven := _in_kaart(lbl).y
		# Every row: its box, and where in the text it starts.
		var vakken: Array[Rect2] = []
		var begin: Array[int] = []
		for i in lbl.text.length():
			var vak := lbl.get_character_bounds(i)
			if vak.size.y <= 0.0:
				continue
			if vakken.is_empty() or not is_equal_approx(vak.position.y, vakken[-1].position.y):
				vakken.append(vak)
				begin.append(i)
		var vorm := ts.create_shaped_text()
		ts.shaped_text_add_string(vorm, lbl.text, f.get_rids(), maat, f.get_opentype_features())
		for r in vakken.size():
			var eind := begin[r + 1] if r + 1 < begin.size() else lbl.text.length()
			var rij := ts.shaped_text_substr(vorm, begin[r], eind - begin[r])
			var stijg := ts.shaped_text_get_ascent(rij)
			var speling := vakken[r].size.y - (stijg + ts.shaped_text_get_descent(rij))
			ts.free_rid(rij)
			ys.append(boven + vakken[r].position.y + speling * 0.5 + stijg + ONDER)
		ts.free_rid(vorm)
	ys.sort()
	return ys

## The pitch of one sentence line.  The bar rules its paper at this pitch
## above and below the docked card, so the lines it adds read as the next
## lines to write on.
func lijn_afstand() -> float:
	var sep := 0.0
	var kolom := get_node_or_null("Kolom")
	if kolom != null:
		sep = float(kolom.get_theme_constant("separation"))
	if regel_label == null:
		return 22.0
	var maat := regel_label.get_theme_font_size("font_size")
	var f := regel_label.get_theme_font("font")
	if f == null:
		return float(maat) + 2.0 + sep
	return f.get_height(maat) + float(regel_label.get_theme_constant("line_spacing")) + sep

## Shown on THIS card, whether or not the card itself is in a tree yet.
func _zichtbaar(c: CanvasItem) -> bool:
	var n: Node = c
	while n != null and n != self:
		if n is CanvasItem and not (n as CanvasItem).visible:
			return false
		n = n.get_parent()
	return n == self

## Where `c` stands in this card's own coordinates.  Only positions add up:
## nothing between the card and its labels scales, and the card's own
## appear-scale must not count — the paper is drawn in the card's space.
func _in_kaart(c: Control) -> Vector2:
	var p := Vector2.ZERO
	var n: Node = c
	while n != null and n != self:
		if n is Control:
			p += (n as Control).position
		n = n.get_parent()
	return p

## The text moved — laid out again, or the card itself moved — so the paper
## under it redraws: this card's own, or the bar's while the card is docked.
func _lijnen_verschoven() -> void:
	queue_redraw()
	if in_balk and Ui.balklaag != null and is_instance_valid(Ui.balklaag):
		Ui.balklaag.queue_redraw()

## The ruled paper, drawn over the panel (CanvasItem calls `_draw` after the
## container painted its stylebox).
func _draw() -> void:
	if in_balk:
		return   # the bar is the paper; it rules itself under this card (B4)
	if UiThema.BALK_STIJL != "papier":
		return   # no ruled school paper any more (owner 2026-12-28): a plain card
	for y in lijn_ys():
		if y < size.y - 2.0:
			draw_line(Vector2(4, y), Vector2(size.x - 4, y), UiThema.PAPIER_LIJN, 1.0)
