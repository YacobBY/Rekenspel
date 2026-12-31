class_name UiProfielkeuze
extends Control
## "Wie speelt er?" (2026-12-27, `hotel/eigenaar.gd`; the idea of Baab's and
## Leesspel's profiles; until 2026-12-28 "Van wie is dit hotel?"): six animals to
## pick one from, and a name.  What is picked is written into hotel `n` at once
## (`State.zet_eigenaar`) — there is nothing to confirm and nothing to lose.
##
## Under it, since 2026-12-28: HOW this child answers a number card
## (`hotel/antwoord.gd`) — ✍ Schrijven (the chalk board, the default), 🎤 Zeggen
## (only where the browser can listen) or 🔢 Kiezen (four buttons).  Written at
## once too (`State.zet_antwoord`); with 🎤 chosen one line tells the grown-up
## where the sound of the voice goes.
##
## The name: in a browser the page asks for it (`window.prompt`: the phone's own
## keyboard, in every browser); elsewhere a field on the sheet.  The name is
## cleaned (`Eigenaar.schoon`): one line, twelve signs, only what the fonts have.
##
## Laid out by hand, like `UiHotelkeuze`: the sheet measures its content before
## the first layout pass.

signal veranderd()

const GAT := 8.0
const DIER_MAX := 64.0
const DIER_MIN := 48.0
const NAAM_HOOG := 56.0
const WIJZE_HOOG := 66.0
const KOP_HOOG := 30.0

var hotel := 1
var _maten: Dictionary = {}
var _dieren: Array[Button] = []
var _naam_knop: Button = null
var _veld: LineEdit = null
var _bezig := false
var _wijze_kop: Label = null
var _wijzen: Dictionary = {}      ## way -> Button
var _oor_regel: Label = null

func bouw(n: int, mt: Dictionary) -> void:
	name = "Profiel"
	hotel = n
	_maten = mt
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in Eigenaar.DIEREN.size():
		var b := Button.new()
		b.name = "Kdier%d" % i
		b.text = Eigenaar.DIEREN[i]
		b.focus_mode = Control.FOCUS_ALL
		b.add_theme_font_size_override("font_size", int(round(float(mt.get("basis", 18)) * 1.6)))
		b.pressed.connect(_kies_dier.bind(i))
		add_child(b)
		_dieren.append(b)
	_naam_knop = Button.new()
	_naam_knop.name = "Knaam"
	_naam_knop.focus_mode = Control.FOCUS_ALL
	_naam_knop.add_theme_font_size_override("font_size", int(mt.get("knop", 19)))
	var vet := UiThema.laad_font(true)
	if vet != null:
		_naam_knop.add_theme_font_override("font", vet)
	var sb := UiThema.knop_vlak(UiThema.KAART, 16)
	var staten := UiThema.knop_staten(sb)
	for st in staten.keys():
		_naam_knop.add_theme_stylebox_override(st, staten[st])
	_naam_knop.pressed.connect(_vraag_naam)
	add_child(_naam_knop)
	_wijze_kop = Label.new()
	_wijze_kop.name = "WijzeKop"
	_wijze_kop.text = UiTekst.ANTWOORD_VRAAG
	_wijze_kop.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_wijze_kop.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_wijze_kop.add_theme_font_size_override("font_size", int(mt.get("basis", 18)))
	add_child(_wijze_kop)
	for w in Antwoord.WIJZEN:
		if w == Antwoord.ZEG and not Ui.oor_kan():
			continue                       # a browser that cannot listen offers no microphone
		var b := Button.new()
		b.name = "Kwijze_" + w
		b.text = str(UiTekst.ANTWOORD_WIJZE[w])
		b.focus_mode = Control.FOCUS_ALL
		b.add_theme_font_size_override("font_size", int(mt.get("basis", 18)))
		if vet != null:
			b.add_theme_font_override("font", vet)
		b.pressed.connect(_kies_wijze.bind(w))
		add_child(b)
		_wijzen[w] = b
	_oor_regel = Label.new()
	_oor_regel.name = "OorRegel"
	_oor_regel.text = UiTekst.ZEG_OUDERS
	_oor_regel.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_oor_regel.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_oor_regel.add_theme_font_size_override("font_size", maxi(UiThema.VLOER, int(mt.get("basis", 18)) - 4))
	add_child(_oor_regel)
	_ververs()
	_leg_uit()

## What hotel `n` has now.
func naam() -> String:
	return str(State.samenvatting(hotel).get("naam", ""))

func dier() -> String:
	return str(State.samenvatting(hotel).get("dier", ""))

## How hotel `n` answers a number card now (`hotel/antwoord.gd`).
func wijze() -> String:
	return str(State.samenvatting(hotel).get("antwoord", Antwoord.STANDAARD))

func _kies_wijze(w: String) -> void:
	if not _wijzen.has(w) or not Reken.laat_door("spel", "systeem:profiel", _wijzen[w]):
		return
	Snd.tik()
	State.zet_antwoord(hotel, w)
	_ververs()
	_leg_uit()
	veranderd.emit()

func _kies_dier(i: int) -> void:
	if not Reken.laat_door("spel", "systeem:profiel", _dieren[i]):
		return
	Snd.tik()
	# a second tap on the chosen animal gives the hotel its own animal back
	var nieuw: String = Eigenaar.DIEREN[i]
	State.zet_eigenaar(hotel, naam(), "" if nieuw == dier() else nieuw)
	_ververs()
	veranderd.emit()

## The name as typed (a test, the browser's answer, the field).
func zet_naam(tekst: String) -> void:
	State.zet_eigenaar(hotel, tekst, dier())
	_ververs()
	veranderd.emit()

func _vraag_naam() -> void:
	if not Reken.laat_door("spel", "systeem:profiel", _naam_knop):
		return
	Snd.tik()
	if OS.has_feature("web"):
		var antwoord = JavaScriptBridge.eval("window.prompt(%s, %s)" % [
			JSON.stringify(UiTekst.PROFIEL_VRAAG), JSON.stringify(naam())], true)
		if typeof(antwoord) == TYPE_STRING:
			zet_naam(str(antwoord))
		return
	if _veld != null:
		return
	_veld = LineEdit.new()
	_veld.name = "Veld"
	_veld.max_length = Eigenaar.NAAM_MAX
	_veld.text = naam()
	_veld.placeholder_text = UiTekst.PROFIEL_VRAAG
	_veld.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_veld.add_theme_font_size_override("font_size", int(_maten.get("knop", 19)))
	add_child(_veld)
	_veld.position = _naam_knop.position
	_veld.size = _naam_knop.size
	_naam_knop.visible = false
	_veld.text_submitted.connect(func(t: String) -> void: _veld_klaar(t))
	_veld.focus_exited.connect(func() -> void:
		if _veld != null:
			_veld_klaar(_veld.text))
	_veld.grab_focus()

func _veld_klaar(tekst: String) -> void:
	var v := _veld
	_veld = null
	if v != null:
		v.queue_free()
	_naam_knop.visible = true
	zet_naam(tekst)

func _ververs() -> void:
	var nu := dier()
	for i in _dieren.size():
		var gekozen: bool = Eigenaar.DIEREN[i] == nu
		var sb := UiThema.knop_vlak(UiThema.ZON if gekozen else UiThema.KAART, 16)
		if gekozen:
			sb.border_color = UiThema.PERZIK_D
			sb.set_border_width_all(3)
			sb.border_width_bottom = 6
		var staten := UiThema.knop_staten(sb)
		for st in staten.keys():
			_dieren[i].add_theme_stylebox_override(st, staten[st])
	var n := naam()
	_naam_knop.text = UiTekst.PROFIEL_NAAM % (n if not n.is_empty() else UiTekst.PROFIEL_GEEN_NAAM)
	var hoe := wijze()
	if hoe == Antwoord.ZEG and not _wijzen.has(Antwoord.ZEG):
		hoe = Antwoord.SCHRIJF             # as `Ui.antwoord_wijze` falls back
	for w in _wijzen:
		var gekozen: bool = w == hoe
		var sb := UiThema.knop_vlak(UiThema.ZON if gekozen else UiThema.KAART, 16)
		if gekozen:
			sb.border_color = UiThema.PERZIK_D
			sb.set_border_width_all(3)
			sb.border_width_bottom = 6
		var staten := UiThema.knop_staten(sb)
		for st in staten.keys():
			(_wijzen[w] as Button).add_theme_stylebox_override(st, staten[st])
	if _oor_regel != null:
		_oor_regel.visible = hoe == Antwoord.ZEG

# ------------------------------------------------------------------ meten

func _ready() -> void:
	_leg_uit()

func _notification(wat: int) -> void:
	if wat == NOTIFICATION_RESIZED:
		_leg_uit()

func _beschikbaar() -> float:
	var ouder := get_parent() as Control
	if ouder != null and ouder.size.x > 1.0:
		return ouder.size.x
	var kader := Vector2.ZERO
	if Ui.bladlaag != null and is_instance_valid(Ui.bladlaag):
		kader = Ui.bladlaag.size
	if kader.x > 1.0:
		return minf(float(UiBlad.BREED), maxf(240.0, kader.x - 2.0 * UiBlad.RAND)) \
			- 2.0 * UiBlad.VULLING
	return float(UiBlad.BREED) - 2.0 * UiBlad.VULLING

func _leg_uit() -> void:
	if _bezig or not is_inside_tree() or _dieren.is_empty():
		return
	_bezig = true
	var breedte := _beschikbaar()
	var n := _dieren.size()
	# one row of six where it fits, else two rows of three
	var kolommen := n
	# A phone on its side has no height to spare: small animals, and further down
	# the name and the ways in one row.
	var kort := Ui.bladlaag != null and is_instance_valid(Ui.bladlaag) \
		and Ui.bladlaag.size.y > 1.0 and Ui.bladlaag.size.y < 430.0
	var w := minf(DIER_MIN if kort else DIER_MAX, (breedte - float(n - 1) * GAT) / float(n))
	if w < DIER_MIN:
		@warning_ignore("integer_division")
		kolommen = (n + 1) / 2
		w = minf(DIER_MAX, (breedte - float(kolommen - 1) * GAT) / float(kolommen))
	var rijen := ceili(float(n) / float(kolommen))
	var x0 := (breedte - (w * float(kolommen) + GAT * float(kolommen - 1))) * 0.5
	for i in n:
		@warning_ignore("integer_division")
		var rij := i / kolommen
		var b := _dieren[i]
		b.position = Vector2(x0 + float(i % kolommen) * (w + GAT), float(rij) * (w + GAT))
		b.custom_minimum_size = Vector2(w, w)
		b.size = Vector2(w, w)
	var y := float(rijen) * (w + GAT)
	var nb := minf(breedte, 320.0)
	_naam_knop.position = Vector2((breedte - nb) * 0.5, y)
	_naam_knop.size = Vector2(nb, NAAM_HOOG)
	_naam_knop.custom_minimum_size = _naam_knop.size
	if _veld != null:
		_veld.position = _naam_knop.position
		_veld.size = _naam_knop.size
	var m := _wijzen.size()
	# ... no height for a third row: the name and the ways share one row there,
	# without the question over them
	_wijze_kop.visible = not kort
	var wb := 0.0
	var wx := 0.0
	var wy := 0.0
	var wh := WIJZE_HOOG
	if kort:
		nb = floorf(breedte * 0.36)
		# the minimum first: a Control never gets smaller than the one it had
		_naam_knop.custom_minimum_size = Vector2(nb, NAAM_HOOG)
		_naam_knop.position = Vector2(0.0, y)
		_naam_knop.size = Vector2(nb, NAAM_HOOG)
		if _veld != null:
			_veld.position = _naam_knop.position
			_veld.size = _naam_knop.size
		wh = NAAM_HOOG
		wb = (breedte - nb - float(m) * GAT) / float(maxi(1, m))
		wx = nb + GAT
		wy = y
		y += NAAM_HOOG
	else:
		y += NAAM_HOOG + GAT
		_wijze_kop.position = Vector2(0.0, y)
		_wijze_kop.size = Vector2(breedte, KOP_HOOG)
		y += KOP_HOOG + GAT * 0.5
		wb = minf(150.0, (breedte - float(m - 1) * GAT) / float(maxi(1, m)))
		wx = (breedte - (wb * float(m) + GAT * float(m - 1))) * 0.5
		wy = y
		y += WIJZE_HOOG
	var letter := int(_maten.get("basis", 18))
	var k := 0
	for w2 in Antwoord.WIJZEN:
		if not _wijzen.has(w2):
			continue
		var wk := _wijzen[w2] as Button
		wk.add_theme_font_size_override("font_size", mini(letter, 15) if kort else letter)
		wk.custom_minimum_size = Vector2(wb, wh)
		wk.position = Vector2(wx + float(k) * (wb + GAT), wy)
		wk.size = Vector2(wb, wh)
		k += 1
	if _wijzen.has(Antwoord.ZEG):
		# The line for the grown-up has its place whether it shows or not: a sheet
		# measures its content when it opens, and content that grew afterwards
		# pushed "✔ Klaar" off an upright phone.
		_oor_regel.add_theme_font_size_override("font_size",
			UiThema.VLOER if kort else maxi(UiThema.VLOER, letter - 4))
		y += GAT * (0.5 if kort else 1.0)
		var oh := UiThema.wrap_hoogte(_oor_regel, breedte)
		_oor_regel.custom_minimum_size = Vector2(0.0, oh)
		_oor_regel.position = Vector2(0.0, y)
		_oor_regel.size = Vector2(breedte, oh)
		y += oh
	custom_minimum_size = Vector2(0.0, ceilf(y))
	_bezig = false
