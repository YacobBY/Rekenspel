extends BordProef
## The base of the tall games (`spel/bordspel.gd`, `spel/bordvlak.gd`) with a game
## of its own that only lives here: a slider, a tap in the picture and a number
## card, one after the other.  What a real game adds is its picture and its sums.

class ProefBord extends BordVlak:
	func _doelen(v: Rect2) -> Array:
		var uit: Array = []
		if int(p.get("stap", 0)) != 0 or str(p.get("fase", "")) != "vraag":
			return uit
		for i in 5:
			uit.append({"id": "d%d" % i, "waarde": (i + 1) * 10,
				"vak": Rect2(20, 8 + i * (v.size.y - 16) / 5.0, v.size.x - 40, (v.size.y - 16) / 5.0 - 6)})
		return uit
	func _teken(v: Rect2) -> void:
		paneel(v, Color.WHITE)
		for d in _doelen(v):
			paneel(d["vak"], Color.SKY_BLUE)
			tekst((d["vak"] as Rect2).get_center(), str(d["waarde"]), 20, Color.BLACK)

class ProefSpel extends BordSpel:
	var gevierd := 0
	func spel_def() -> Dictionary:
		return {"id": "bordproef", "naam": "Proef", "kamer": "kas", "obj": "kaspot", "icoon": "⭐",
			"label": "Proef", "taak": "Doe de proef"}
	func maak_beurt(n: int, band: int, dag: int, nr: int) -> Dictionary:
		var r := Sommen.Prng.new(n * 1000 + dag * 77 + nr * 13 + band)
		var a := 1 + int(r.volgende() * 5.0)
		var b := 11 + int(r.volgende() * 60.0)
		return {"vragen": [
			{"zin": "Tik op het getal", "icoon": "⭐", "soort": "beeld", "goed": a * 10},
			{"zin": "Hoeveel is het samen?", "icoon": "⭐", "som": "%d + %d =" % [a, b], "soort": "getal",
				"goed": a + b, "liever": [a + b + 10], "min": 0, "max": 100}]}
	func maak_bord() -> BordVlak:
		return ProefBord.new()
	func gast_plek() -> Vector2:
		return Vector2(60, 80)
	func feest(_i: int) -> void:
		gevierd += 1
		await na(0.1)

func spel() -> String:
	return "bordproef"

func beurt(n: int, band: int, dag: int, nr: int) -> Dictionary:
	var s := ProefSpel.new()
	var b := s.maak_beurt(n, band, dag, nr)
	s.free()
	return b

func alleen_spellen(ids: Array) -> void:
	var s := ProefSpel.new()
	var scene := PackedScene.new()
	scene.pack(s)
	var def := s.definitie()
	def["id"] = spel()
	s.free()
	Games.registreer(def, scene)
	super(ids)

func herstel_spellen() -> void:
	Games._defs.erase(spel())
	Games._scenes.erase(spel())
	State.vloer = State.BAND_MIN
	super()

func test_de_beurten() -> void:
	keur_beurten()
	keur_plek_antwoord()

func test_een_hele_beurt() -> void:
	await keur_beurt()

func test_een_gemiste_vraag_komt_terug() -> void:
	await keur_terug()

func test_op_elk_scherm() -> void:
	await keur_schermen()

func test_zonder_gasten() -> void:
	await keur_zonder_gasten()

## The finger: a small target takes a tap just beside it, the nearest one wins, a
## tap beside everything is nothing, and a slide reports every value once.
func test_de_vinger() -> void:
	var b := ProefBord.new()
	b.size = Vector2(300, 300)
	b.zet({"stap": 0, "fase": "vraag"})
	var kreeg: Array = []
	b.getikt.connect(func(id: String, w) -> void: kreeg.append([id, w]))
	b.druk(Vector2(150, 30))
	b.druk(Vector2(2, 150))
	gelijk(str(kreeg), str([["d0", 10]]), "alleen wat je raakt")
	b.mag = func() -> bool: return false
	b.druk(Vector2(150, 30))
	gelijk(kreeg.size(), 1, "en niets als het niet mag")
	b.free()

## "Nog een keer" and the nap lie over the card's sentence, never over the picture
## the child has to read (play round, 2026-12-31); during the nap it is dusk in the
## picture; the sticker's toast stands above the closing sentence, not on it.
func test_het_bericht_na_een_misser_ligt_op_de_kaart() -> void:
	for maat in [Vector2i(360, 660), Vector2i(360, 780)]:
		await op_staand(maat, 4, 4)
		waar(await tot_vraag(0), "%s: de vraag" % str(maat))
		var g := draait()
		await antwoord_mis(g, g.vraag())
		await beelden(4)
		var hits := Hits.debug()
		var id := Ui.MIS_WOLK + "bordproef_kaart"
		waar(hits.has(id), "%s: het bericht is er" % str(maat))
		if hits.has(id):
			var w: Rect2 = hits[id]["rect"]
			var k: Rect2 = hits["bordproef_kaart"]["rect"]
			waar(w.grow(1.0).encloses(Rect2(k.position + Vector2(0, k.size.y * 0.4), Vector2(k.size.x, 2.0))),
				"%s: het ligt over de zin (%s, %s)" % [str(maat), str(w), str(k)])
			waar(w.intersection(hits["bordproef_bord"]["rect"]).size.y <= 12.0,
				"%s: en niet over het plaatje (%s)" % [str(maat), str(w)])
		await af_staand()

func test_tijdens_een_dutje_schemert_het_in_het_plaatje() -> void:
	op()
	wereld(4, 4)
	Ui.dutje.aan = true
	waar(Games.start(spel()), "het spel start")
	waar(await tot_vraag(0), "de vraag")
	await beelden(3)
	var g := draait()
	var sluier := g.bord().get_node("Sluier")
	gelijk(float(sluier.get("_a")), 0.0, "wakker: geen schemering")
	for _i in 4:
		await antwoord_mis(g, g.vraag())
		if Ui.dutje.slaapt():
			break
		await wacht(Ui.MIS_PAUZE + 0.2)
	waar(Ui.dutje.slaapt(), "na te veel missers slaapt het dier")
	await wacht(0.6)
	waar(float(sluier.get("_a")) > 0.9, "en het schemert (%s)" % str(sluier.get("_a")))
	Ui.dutje_voor_test()
	await wacht(0.6)
	waar(float(sluier.get("_a")) < 0.1, "wakker: weer licht")
	af()

## Back while the answer still plays out: it WAS answered, so the card asks nothing
## any more (an open slate stood there, and a wrong number locked it); and a phone
## turned on the closing card does not start a new turn by itself.
func test_terug_tijdens_de_beloning_vraagt_niets_meer() -> void:
	op()
	wereld(4, 4)
	waar(Games.start(spel()), "het spel start")
	waar(await tot_vraag(0), "de eerste vraag")
	await beelden(3)
	var g := draait()
	await antwoord_goed(g, g.vraag())
	waar(await tot_vraag(1), "de getalvraag")
	await beelden(3)
	await antwoord_goed(g, g.vraag())
	gelijk(str(stand().get("fase", "")), "feest", "het antwoord speelt zich af")
	Games.stop()
	waar(Games.start(spel()), "terug in het spel")
	await beelden(3)
	waar(knoop("kaart") != null, "de kaart staat er")
	waar(knoop("kaart_keuzes") == null, "zonder strook: er valt niets meer te antwoorden")
	waar(not Games.beurt_af(), "de beurt is nog niet af")
	waar(await tot_vraag(-1), "en loopt vanzelf af")
	waar(Games.beurt_af(), "nu wel: draaien begint geen nieuwe beurt")
	af()
