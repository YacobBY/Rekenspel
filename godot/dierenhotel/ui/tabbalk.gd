class_name UiTabbalk
extends HBoxContainer
## The four buttons at the foot of an upright phone (`Ui.staand`), under the
## thumb, always the same four in the same place: 🗺 Kaart, 📋 Prikbord,
## 🌙 Avond, 🏨 Hotels.
##
## They replace two rows there: the chrome's own three buttons (moved here, the
## same nodes with the same names, `UiHud.zet_vorm`) and the row of sixteen room
## chips of which a phone showed four.  A room is reached through its door, the
## lift, or the map — the whole tower on one sheet.
##
## While a sum of the hotel is answered the map fades and takes no tap, as the
## room chips step aside elsewhere (owner, 2026-09-24), and while a game runs the game bar has this
## place.

signal kaart_gevraagd()

const HOOG := 56.0

var kaart_knop: Button = null

func _init() -> void:
	name = "Tabbalk"
	add_theme_constant_override("separation", 4)
	custom_minimum_size = Vector2(0.0, HOOG)
	visible = false

## The air left and right: the shell gives an upright phone no side margin.
const ZIJ := 5.0

func _notification(wat: int) -> void:
	if wat == NOTIFICATION_SORT_CHILDREN:
		for k in get_children():
			if k is Control and (k as Control).visible:
				var c := k as Control
				var s := (size.x - 2.0 * ZIJ) / maxf(1.0, size.x)
				c.position.x = ZIJ + c.position.x * s
				c.size.x *= s

func bouw(mt: Dictionary) -> void:
	if kaart_knop == null:
		kaart_knop = Button.new()
		kaart_knop.name = "Kaart"
		kaart_knop.tooltip_text = UiTekst.KAART_TITEL
		kaart_knop.pressed.connect(_op_kaart)
		add_child(kaart_knop)
		move_child(kaart_knop, 0)
	kaart_knop.text = UiTekst.KAART_KNOP
	maak_tab(kaart_knop, mt)

## Opening the map is looking, not playing: the rekenwacht counts the room that
## is tapped on it, not the map as well.  While the child owes a sum it says so
## right here instead of on the map.
func _op_kaart() -> void:
	if Reken.dimt():
		Reken.laat_door("spel", "chip:kaart", kaart_knop)
		return
	Reken.laat_door("spel", "systeem:kaart", kaart_knop)
	Snd.tik()
	kaart_gevraagd.emit()

func _process(_delta: float) -> void:
	if kaart_knop == null or not is_visible_in_tree():
		return
	# faded, not gone: three buttons with a hole beside them looked broken
	var weg := Ui.som_in_beeld()
	kaart_knop.disabled = weg
	kaart_knop.modulate.a = Reken.DIM if weg or Reken.dimt() else 1.0

## A button in the look of this bar: pictogram over word, a quarter of the row.
static func maak_tab(b: Button, mt: Dictionary) -> void:
	b.text = b.text.replace(" ", "\n") if not b.text.contains("\n") else b.text
	b.custom_minimum_size = Vector2(UiThema.HOT, HOOG)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size", maxi(UiThema.VLOER, int(mt["klein"]) + 1))
	b.add_theme_constant_override("line_spacing", -3)
	var staten := UiThema.knop_staten(UiThema.vulling(UiThema.knop_vlak(UiThema.WIT, 16, 3), 2, 1))
	for toestand in staten:
		b.add_theme_stylebox_override(toestand, staten[toestand])

## Back to a button of the chrome row.
static func geen_tab(b: Button, mt: Dictionary) -> void:
	b.text = b.text.replace("\n", " ")
	b.custom_minimum_size = Vector2(0.0, UiThema.HOT)
	b.size_flags_horizontal = Control.SIZE_FILL
	b.add_theme_font_size_override("font_size", mt["knop"])
	b.remove_theme_constant_override("line_spacing")
	for toestand in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		b.remove_theme_stylebox_override(toestand)
