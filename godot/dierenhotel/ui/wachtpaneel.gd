class_name UiWachtpaneel
extends VBoxContainer
## What the panel of an upright phone says while no card and no tile stands in
## it (`Ui.staand`): never an empty sheet of paper.
##
##   * a game waits for its animal: that animal, big, and "Muis komt eraan" —
##     off screen he walks through half the hotel, and in the small room he is
##     eight millimetres high;
##   * a game plays something first (the rhythm, the ducks): its pictogram and name;
##   * a room without a game: the room's pictogram and name.
##
## Decoration: it catches no finger, and in reduced motion the animal stands
## still.  `UiRekenbalk` owns it and calls `ververs()` once per drawn frame.

const DIER_HOOG := 110.0
const POSES := ["rust", "loopA", "loopM", "loopB"]
const STAP_S := 0.16

var beeld: TextureRect = null
var tekst: Label = null
var _sleutel := ""
var _kind := ""
var _acc: Array = []
var _komt := false
var _t := 0.0
var _pose := -1

func _init() -> void:
	name = "Wacht"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	alignment = BoxContainer.ALIGNMENT_CENTER
	add_theme_constant_override("separation", 2)
	beeld = TextureRect.new()
	beeld.name = "Beeld"
	beeld.mouse_filter = Control.MOUSE_FILTER_IGNORE
	beeld.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	beeld.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	beeld.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	beeld.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(beeld)
	tekst = Label.new()
	tekst.name = "Tekst"
	tekst.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tekst.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tekst.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tekst.add_theme_font_size_override("font_size", 20)
	tekst.add_theme_color_override("font_color", UiThema.INKT)
	add_child(tekst)
	visible = false

## `vak` is the panel in this layer's coordinates, empty = there is none.
func ververs(vak: Rect2, delta: float) -> void:
	var aan := vak.size.x > 1.0 and Ui.balk_kaart() == "" and not Hits.paneel_bezet()
	if visible != aan:
		visible = aan
	if not aan:
		_sleutel = ""
		return
	position = vak.position + Vector2(12.0, 6.0)
	size = vak.size - Vector2(24.0, 12.0)
	var spel := Games.actief()
	var gast := Games.wacht_op_gast()
	var wie: Dictionary = Hotel.gast_bij_id(gast) if gast != "" else {}
	var icoon := ""
	var woord := ""
	if not wie.is_empty():
		woord = UiTekst.KOMT_ERAAN % str(wie.get("naam", ""))
	elif spel != "":
		var def := Games.definitie(spel)
		icoon = str((def.get("hotspot", {}) as Dictionary).get("icoon", ""))
		woord = str(def.get("naam", spel))
	else:
		var r := Rooms.get_kamer(World.kamer_nu())
		if r != null:
			icoon = r.icoon
			woord = r.naam
	var sleutel := "%s|%s|%s" % [gast, icoon, woord]
	if sleutel != _sleutel:
		_sleutel = sleutel
		_komt = not wie.is_empty()
		_kind = str(wie.get("kind", ""))
		_acc = wie.get("accessoires", [])
		_pose = -1
		beeld.visible = _komt
		beeld.custom_minimum_size = Vector2(0.0, minf(DIER_HOOG, size.y - 40.0))
		tekst.text = woord if _komt else "%s\n%s" % [icoon, woord]
	if _komt:
		_t += delta
		var i := 0 if Ui.rust_modus() else int(_t / STAP_S) % POSES.size()
		if i != _pose:
			_pose = i
			var plaat := Art.dier(_kind, POSES[i], 4, _acc)
			beeld.texture = plaat.tex if plaat != null else null
