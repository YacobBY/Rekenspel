extends Proef
## Het deelteken zoals op een schoolblad (owner 2026-12-14: "Kan je bij delen het
## streepje tussen de : gebruiken"): a sum `72 : 8 =` is SHOWN as `72 ÷ 8 =`, on
## the sum line, the sentences and the answer buttons.  The data keeps " : "
## (frozen `core/sommen.gd`, saves, every game's beurt), so only the screen changes.

var _laag: Control = null

func _op() -> void:
	State.nieuw_spel()
	var boom := Engine.get_main_loop() as SceneTree
	_laag = Control.new()
	_laag.size = Vector2(1024, 768)
	boom.root.add_child(_laag)
	Ui.registreer_lagen(_laag, _laag, _laag, _laag, _laag)
	World.meet(Rect2(Vector2.ZERO, Vector2(1024, 768)))

func _af() -> void:
	Ui.blad_dicht()
	Hits.wis_alles()
	Ui.registreer_lagen(null, null, null)
	if _laag != null:
		_laag.queue_free()
		_laag = null

func _teksten(n: Node, uit: Array[String]) -> void:
	if n is Label:
		uit.append((n as Label).text)
	elif n is Button:
		uit.append((n as Button).text)
	for k in n.get_children():
		_teksten(k, uit)

func test_de_helper() -> void:
	gelijk(UiTekst.schoolteken("72 : 8 ="), "72 ÷ 8 =", "delen krijgt het streepje")
	gelijk(UiTekst.schoolteken("100 : 18 = __ rest …"), "100 ÷ 18 = __ rest …", "ook met een rest")
	gelijk(UiTekst.schoolteken("🥚 20 : 4 · 🌾 18 : 3"), "🥚 20 ÷ 4 · 🌾 18 ÷ 3", "twee delingen")
	gelijk(UiTekst.schoolteken("het is 10:30"), "het is 10:30", "een kloktijd blijft")
	gelijk(UiTekst.schoolteken("4 × 7 ="), "4 × 7 =", "keer blijft keer")
	gelijk(Ui.mist_tekens("72 ÷ 8 ="), [] as Array[String], "het lettertype heeft ÷")

func test_kaart_en_knoppen_tonen_het_streepje() -> void:
	_op()
	var o := {"id": "dl1", "door": "test", "kamer": World.kamer_nu(), "icoon": "📸",
		"regel": "📸 Welke rij past niet?", "reken": true,
		"keuzes": [
			{"id": "a", "icoon": "📸", "tekst": "36 : 4", "kies": func(_k, _kaart) -> void: pass},
			{"id": "b", "icoon": "📸", "tekst": "36 : 5", "kies": func(_k, _kaart) -> void: pass}]}
	Ui.somkaart({"x": 20.0, "z": 20.0}, "72 : 8 =", o)
	Hits.plaats()
	var teksten: Array[String] = []
	_teksten(_laag, teksten)
	var alles := " | ".join(teksten)
	waar(alles.contains("72 ÷ 8"), "de somregel toont ÷ (%s)" % alles)
	waar(alles.contains("36 ÷ 4") and alles.contains("36 ÷ 5"), "de knoppen tonen ÷ (%s)" % alles)
	waar(not alles.contains(" : "), "nergens nog een dubbele punt als deelteken (%s)" % alles)
	gelijk(str(o["keuzes"][0]["tekst"]), "36 : 4", "de gegevens zelf blijven gelijk")
	_af()
