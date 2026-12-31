extends BordProef
## Glijden maar! (`games/glijden`): the exam of every tall game (`tests/bordproef.gd`) and
## what only this game has to prove: one ring of the four for the friend, traps, a ride that ends
## where the gates send it and gives nothing away, and a ride broken off that counts.

const Baan := preload("res://games/glijden/baan.gd")

func spel() -> String:
	return "glijden"

func beurt(n: int, band: int, dag: int, nr: int) -> Dictionary:
	return GlijdenBeurt.maak(n, band, dag, nr)

## A tap is judged when he lands: wait for the end of the ride.
func antwoord_goed(g: BordSpel, v: Dictionary) -> void:
	super(g, v)
	await _rit_uit(g)

func antwoord_mis(g: BordSpel, v: Dictionary) -> void:
	super(g, v)
	await _rit_uit(g, false)

## Until the ride is judged; `heel`: and until he stands on the tower again.
func _rit_uit(g: BordSpel, heel := false) -> void:
	var t0 := Time.get_ticks_msec()
	await beelden(2)
	while Time.get_ticks_msec() - t0 < 12000 and is_instance_valid(g) and bool(g.actief) \
			and (g.get("_rit") != null or (heel and bool(g.get("_rijdt")))):
		await beelden(1)
	await beelden(1)

func test_de_beurten() -> void:
	keur_beurten()

func test_het_antwoord_heeft_geen_vaste_plek() -> void:
	keur_plek_antwoord()

func test_een_hele_beurt() -> void:
	await keur_beurt()

func test_een_gemiste_vraag_komt_onveranderd_terug() -> void:
	await keur_terug()

func test_op_elk_scherm() -> void:
	await keur_schermen()

func test_zonder_gasten() -> void:
	await keur_zonder_gasten()

# ---------------------------------------------------------------- de getallen

static func _waarde(t: String) -> int:
	for q in [" × ", " + ", " − "]:
		if t.contains(q):
			var d := t.split(q)
			var a := int(d[0])
			var b := int(d[1])
			return a * b if q == " × " else (a + b if q == " + " else a - b)
	return int(t)

static func _soort(t: String) -> String:
	return "keer" if t.contains("×") else ("som" if t.contains("+") or t.contains("−") else "getal")

## Four rings and exactly one goes to the friend; two of the others end together in the pool
## next to his; what is written on a ring is its number, no number twice, none IS a gate;
## each round a table, a plus or minus, a bare number and one more table or sum; a bare
## number is at most once the right one; the friend in another pool each time.
func test_een_band_naar_de_vriend() -> void:
	elke_beurt(func(b: Dictionary, n: int, band: int, dag: int, nr: int) -> void:
		var wat := "groep %d, %d gasten, dag %d, beurt %d" % [band, n, dag, nr]
		var g := [int(b["poorten"][0]["g"]), int(b["poorten"][1]["g"])]
		waar(g[1] - g[0] >= (15 if band == 4 else 250), "%s: de poorten liggen uit elkaar" % wat)
		for q in b["poorten"]:
			gelijk(_waarde(str(q["t"])), int(q["g"]), "%s: het bordje klopt" % wat)
		gelijk((b["vragen"] as Array).size(), 3, "%s: drie rondes" % wat)
		var baden := {}
		var kaal := [0]
		var teksten := {}
		for v in b["vragen"]:
			baden[int(v["bad"])] = true
			var per_bad := [0, 0, 0]
			var soorten := {"keer": 0, "som": 0, "getal": 0}
			var waarden := {}
			for r in v["ringen"]:
				var w := int(r["w"])
				gelijk(_waarde(str(r["t"])), w, "%s: %s" % [wat, r["t"]])
				waar(not g.has(w), "%s: %d is geen poort" % [wat, w])
				waar(w >= 10 and w <= (100 if band == 4 else 1000), "%s: %d past bij de groep" % [wat, w])
				gelijk(GlijdenBeurt.bad_van(w, g), int(r["bad"]), "%s: %d glijdt naar bad %d" % [wat, w, r["bad"]])
				per_bad[int(r["bad"])] += 1
				soorten[_soort(str(r["t"]))] += 1
				waarden[w] = true
				teksten[str(r["t"])] = true
				if int(r["bad"]) == int(v["bad"]):
					gelijk(int(v["goed"]), w, "%s: dat is de goede band" % wat)
					kaal[0] += 1 if _soort(str(r["t"])) == "getal" else 0
			var vr := int(v["bad"])
			gelijk((v["ringen"] as Array).size(), 4, "%s: vier banden" % wat)
			gelijk(int(per_bad[vr]), 1, "%s: een band naar de vriend" % wat)
			var paar := per_bad.find(2)
			waar(paar >= 0 and absi(paar - vr) == 1 and not per_bad.has(0), "%s: twee in het bad ernaast, een in het andere (%s)" % [wat, str(per_bad)])
			gelijk(waarden.size(), 4, "%s: vier verschillende getallen" % wat)
			gelijk(int(soorten["getal"]), 1, "%s: een kaal getal" % wat)
			waar(int(soorten["som"]) >= 1 and int(soorten["keer"]) + int(soorten["som"]) == 3, "%s: verder tafels en sommen (%s)" % [wat, str(soorten)])
		gelijk(baden.size(), 3, "%s: de vriend zit elke keer ergens anders" % wat)
		waar(int(kaal[0]) <= 1, "%s: hooguit een keer is het kale getal goed" % wat)
		gelijk(teksten.size(), 12, "%s: twaalf verschillende banden" % wat))

## The right ring lies as often in each of the four places, the friend as often in each
## pool, and the look of a ring says nothing: a bare number (one of the four) is right one
## time in four, and the kind that is there twice (two of the four) one time in two.
func test_de_goede_band_ligt_overal() -> void:
	for band in [4, 5]:
		var plek := [0, 0, 0, 0]
		var kaal := 0
		var dubbel := 0
		var bad := [0, 0, 0]
		var tot := 0
		for n in range(1, 9):
			for dag in range(1, 61):
				for nr in 3:
					for v in beurt(n, band, dag, nr)["vragen"]:
						tot += 1
						bad[int(v["bad"])] += 1
						var soorten: Array = (v["ringen"] as Array).map(func(q) -> String: return _soort(str(q["t"])))
						for i in 4:
							if int(v["ringen"][i]["bad"]) == int(v["bad"]):
								plek[i] += 1
								kaal += 1 if soorten[i] == "getal" else 0
								dubbel += 1 if soorten.count(soorten[i]) == 2 else 0
		for i in 4:
			waar(plek[i] > tot * 0.21 and plek[i] < tot * 0.29, "groep %d: plek %d %d van %d" % [band, i, plek[i], tot])
		for i in 3:
			gelijk(bad[i], tot / 3, "groep %d: bad %d even vaak" % [band, i])
		waar(kaal > tot * 0.21 and kaal < tot * 0.29, "groep %d: het kale getal is goed in %d van %d" % [band, kaal, tot])
		waar(dubbel > tot * 0.45 and dubbel < tot * 0.55, "groep %d: de dubbele soort is goed in %d van %d" % [band, dubbel, tot])

## The two that end together in one wrong pool both look as if they could be the friend's:
## a known mistake leads there or the number lies close to the gate between.
func test_het_paar_is_geloofwaardig() -> void:
	for band in [4, 5]:
		var goed := 0
		var tot := 0
		for n in range(1, 9):
			for dag in range(1, 31):
				var b := beurt(n, band, dag, dag % 3)
				var g := [int(b["poorten"][0]["g"]), int(b["poorten"][1]["g"])]
				for v in b["vragen"]:
					var vr := int(v["bad"])
					var baden: Array = (v["ringen"] as Array).map(func(q) -> int: return int(q["bad"]))
					for r in v["ringen"]:
						if baden.count(int(r["bad"])) < 2:
							continue
						tot += 1
						var lokt := GlijdenBeurt.dichtbij(int(r["w"]), int(r["bad"]), vr, g, band)
						for m in _missers(str(r["t"]), band):
							lokt = lokt or GlijdenBeurt.bad_van(m, g) == vr
						goed += 1 if lokt else 0
		waar(tot > 0 and goed * 100 >= tot * 97, "groep %d: %d van %d zijn geloofwaardig" % [band, goed, tot])

## Most questions have a trap: a wrong ring whose known mistake would lead to the
## friend (the ten forgotten, a table beside it, the digits turned round).
func test_er_ligt_een_valstrik() -> void:
	for band in [4, 5]:
		var met := 0
		var tot := 0
		for n in range(1, 9):
			for dag in range(1, 31):
				var b := beurt(n, band, dag, 0)
				var g := [int(b["poorten"][0]["g"]), int(b["poorten"][1]["g"])]
				for v in b["vragen"]:
					tot += 1
					var valt := false
					for r in v["ringen"]:
						if int(r["bad"]) != int(v["bad"]):
							for m in _missers(str(r["t"]), band):
								valt = valt or GlijdenBeurt.bad_van(m, g) == int(v["bad"])
					met += 1 if valt else 0
		waar(float(met) >= 0.9 * float(tot), "groep %d: %d van %d vragen met een valstrik" % [band, met, tot])

static func _missers(t: String, band: int) -> Array:
	var w := _waarde(t)
	var tien := 10 if band == 4 else 100
	if t.contains("×"):
		var y := int(t.split(" × ")[1])
		return [w - y, w + y]
	if t.contains("+"):
		return [w - tien]
	if t.contains("−"):
		return [w + tien]
	return [int(t[1] + t[0])] if band == 4 else [int(t[0] + t[2] + t[1]), int(t[1] + t[0] + t[2])]

## Every name the hotel knows fits in the sentence.
func test_elke_naam_past_op_de_kaart() -> void:
	var spel_script = load("res://games/glijden/spel.gd")
	for g in State.gasten_pool():
		waar(Ui.keur_regel(spel(), "🛟 " + spel_script.zin(str(g["naam"]))), "de zin met %s" % g["naam"])
	waar(Ui.keur_regel(spel(), "🛟 " + spel_script.zin(str(spel_script.WACHTER["naam"]))), "de zin met de wachter")
	waar(Ui.keur_regel(spel(), "⭐ Iedereen is kletsnat!"), "de slotzin")

# ------------------------------------------------------------------ de baan

## On every size: the ride to pool k ends in pool k, starts on the platform, stands
## still at each gate on its way, and a gate that nobody reached points at nothing.
func test_de_rit_eindigt_in_zijn_bad() -> void:
	for maat in [Vector2(352, 450), Vector2(352, 565), Vector2(472, 460), Vector2(980, 560), Vector2(730, 226)]:
		var pl := Baan.plan(maat)
		for k in 3:
			var wat := "%s bad %d" % [str(maat), k]
			var r: Rect2 = pl["baden"][k]
			var d := Baan.rit_duur(k)
			var eind := Baan.rit_op(pl, k, d + 0.05)
			gelijk(str(eind["fase"]), "in", "%s: hij is er" % wat)
			waar((eind["plek"] as Vector2).x > r.position.x and (eind["plek"] as Vector2).x < r.end.x, "%s: in zijn eigen bad" % wat)
			gelijk(str(Baan.rit_op(pl, k, 0.0)["poort"]), str([0.0, 0.0]), "%s: de poorten wijzen eerst nergens heen" % wat)
			var vorken := {}
			var t := 0.0
			var vorig: Vector2 = Baan.rit_op(pl, k, Baan.GOOI)["plek"]
			while t < d:
				var o := Baan.rit_op(pl, k, t)
				if str(o["fase"]) == "wacht":
					for i in 2:
						if (o["plek"] as Vector2).distance_to(pl["vorken"][i]) < 1.0:
							vorken[i] = true
				if t > Baan.GOOI + 0.02:
					waar((o["plek"] as Vector2).distance_to(vorig) < maat.length() * 0.09, "%s: hij springt niet (%.2f s)" % [wat, t])
					vorig = o["plek"]
				if not vorken.has(1):
					gelijk(float(o["poort"][1]) if k == 0 else 0.0, 0.0, "%s: de tweede poort blijft stil" % wat)
				t += 0.02
			gelijk(vorken.size(), 1 if k == 0 else 2, "%s: langs zijn poorten" % wat)
			waar(signf(float(eind["poort"][0])) == (-1.0 if k == 0 else 1.0), "%s: de eerste poort" % wat)

## What there is to tap lies apart, on every size; the bucket never on a ring.
func test_de_banden_liggen_los() -> void:
	for maat in [Vector2(352, 450), Vector2(352, 565), Vector2(472, 460), Vector2(980, 560), Vector2(730, 226), Vector2(560, 300)]:
		var b := GlijdenBord.new()
		b.size = maat
		b.zet({"stap": 0, "fase": "vraag", "beurt": beurt(5, 5, 2, 0), "emmer_mag": true, "vrienden": [], "gast": ""})
		var ds := b.doelen()
		gelijk(ds.size(), 5, "%s: vier banden en de emmer" % str(maat))
		# a finger wide, and the longest sum there is in a readable letter
		for i in 4:
			var vk: Rect2 = Baan.plan(maat)["ringen"][i]
			waar(vk.size.x >= 100.0 and vk.size.y >= 44.0, "%s: band %d is met een vinger te raken (%s)" % [str(maat), i, str(vk.size)])
			var m: float = b.film.letter_ring(vk, [{"t": "1000 − 880"}])
			waar(m >= 17.0, "%s: de som is te lezen (%.1f)" % [str(maat), m])
			waar(b.film.tekst_breed("1000 − 880", m) <= vk.size.x - (Baan.ring_maat(vk) + 14.0 if Baan.naast(vk) else 4.0), "%s: en past op zijn band" % str(maat))
		for i in ds.size():
			waar(Rect2(Vector2.ZERO, maat).encloses(ds[i]["vak"]), "%s: %s in het plaatje" % [str(maat), ds[i]["id"]])
			for j in range(i + 1, ds.size()):
				waar(not (ds[i]["vak"] as Rect2).intersects(ds[j]["vak"]), "%s: %s en %s los" % [str(maat), ds[i]["id"], ds[j]["id"]])
		# the planks: whole in the picture and on nobody's toes
		var pl := Baan.plan(maat)
		var pk := b.planken(pl)
		gelijk(pk.size(), 4, "%s: vier bordjes" % str(maat))
		for i in pk.size():
			waar((pl["veld"] as Rect2).grow(1.0).encloses(pk[i]["vak"]), "%s: bordje %s in het plaatje" % [str(maat), pk[i]["t"]])
			waar(float(pk[i]["m"]) >= 18.0, "%s: leesbaar" % str(maat))
			for j in range(i + 1, pk.size()):
				waar(not (pk[i]["vak"] as Rect2).intersects(pk[j]["vak"]), "%s: bordje %s en %s los" % [str(maat), pk[i]["t"], pk[j]["t"]])
		b.free()

# ------------------------------------------------------------------- de beurt

## The card grows after a right answer: the slide stays where it is, to the last picture.
func test_het_plaatje_blijft_staan() -> void:
	await op_staand(Vector2i(360, 660), 3, 4)
	var g := draait()
	for i in 3:
		waar(await tot_vraag(i), "vraag %d" % i)
		await wacht(float(GlijdenBord.NA_MS) / 1000.0 + 0.4)
		var b := g.bord() as GlijdenBord
		var maat := b.grond()
		gelijk(maat, b.size, "vraag %d: heel in beeld" % i)
		waar(maat.y > maat.x * 1.15, "vraag %d: hoog (%s)" % [i, str(maat)])
		await antwoord_goed(g, g.vraag())
		await beelden(4)
		gelijk(b.grond(), maat, "vraag %d: na het antwoord op dezelfde plek" % i)
		waar(b.size.y > maat.y * 0.8, "vraag %d: en alleen de voet is bedekt (%s)" % [i, str(b.size)])
	waar(await tot_vraag(-1), "de beurt is af")
	await beelden(6)
	var eind := g.bord() as GlijdenBord
	waar(eind.grond().y > eind.grond().x * 1.15, "de slotkaart laat het laatste plaatje staan (%s)" % str(eind.grond()))
	await af_staand()

## While he slides nothing is judged and nothing can be tapped; a wrong ring brings him
## back up with the same rings.
func test_het_oordeel_valt_in_het_water() -> void:
	op()
	wereld(5, 4)
	waar(Games.start(spel()), "het spel start")
	var g := draait()
	waar(await tot_vraag(0), "de eerste vraag")
	await beelden(3)
	var v := g.vraag()
	var voor := gezien(g)
	for d in g.bord().doelen():
		if not BordSpel.is_juist(v, d["waarde"]):
			g.bord().proef_tik(str(d["id"]))
			break
	await beelden(3)
	gelijk(int(stand()["missers"]), 0, "onderweg is er nog niets fout")
	waar(not g.mag_tikken(), "en er valt niets te tikken")
	gelijk(gezien(g), voor, "de vraag blijft staan")
	await _rit_uit(g, true)
	gelijk(int(stand()["missers"]), 1, "in het verkeerde bad telt het")
	gelijk(gezien(g), voor, "dezelfde banden")
	await wacht(Ui.MIS_PAUZE)
	waar(g.mag_tikken(), "en hij mag weer")
	af()

## ⬅ in the middle of a wrong ride is no way round the miss: the question is held.
func test_weglopen_uit_een_rit_telt() -> void:
	op()
	wereld(5, 4)
	waar(Games.start(spel()), "het spel start")
	var g := draait()
	waar(await tot_vraag(0), "de eerste vraag")
	await beelden(3)
	var voor := gezien(g)
	var v := g.vraag()
	for d in g.bord().doelen():
		if not BordSpel.is_juist(v, d["waarde"]):
			g.bord().proef_tik(str(d["id"]))
			break
	await beelden(2)
	Games.stop()
	gelijk(int(stand()["missers"]), 1, "de tik telt")
	State.s["dag"] = int(State.s["dag"]) + 1
	waar(Games.start(spel()), "de volgende dag")
	g = draait()
	waar(await tot_vraag(0), "dezelfde vraag")
	await beelden(3)
	gelijk(gezien(g), voor, "onveranderd")
	af()

## Four rings: at the third miss only the right one is left, so then he takes his nap
## (AGENTS §1 rule 3).
func test_na_drie_missers_een_dutje() -> void:
	op()
	wereld(5, 4)
	waar(Games.start(spel()), "het spel start")
	waar(await tot_vraag(0), "de vraag komt")
	await beelden(3)
	Ui.dutje.aan = true
	var g := draait()
	var fout_: Array = []
	for d in g.bord().doelen():
		if str(d["id"]).begins_with("r") and int(d["waarde"]) != int(g.vraag()["goed"]):
			fout_.append(str(d["id"]))
	gelijk(fout_.size(), 3, "drie verkeerde banden")
	for i in 3:
		# not a quick miss: those count double by themselves
		g._kaart.set_meta(Ui.OPEN_META, Ui.dutje.nu() - 30.0)
		waar(g.bord().proef_tik(fout_[i]), "band %s" % fout_[i])
		await _rit_uit(g, i < 2)
		gelijk(int(stand()["missers"]), i + 1, "misser %d" % (i + 1))
		gelijk(Ui.dutje.slaapt(), i == 2, "na misser %d" % (i + 1))
		if i < 2:
			var tot := Time.get_ticks_msec() + 6000
			while Time.get_ticks_msec() < tot and not g.mag_tikken():
				await beelden(1)
	Ui.dutje_voor_test()
	af()

## R1 (`tests/test_rekenaandeel_alle.gd`): also when the child taps the bucket as often as
## it may, there is more maths than play in the turn.
func test_rekenaandeel() -> void:
	for geval in [[1, 4], [8, 4], [1, 5], [8, 5]]:
		op()
		wereld(geval[0], geval[1])
		var wat := "groep %d, %d gasten" % [geval[1], geval[0]]
		waar(Games.start(spel()), "%s: het spel start" % wat)
		var g := draait()
		for i in 3:
			waar(await tot_vraag(i), "%s: vraag %d" % [wat, i])
			await beelden(3)
			g.bord().proef_tik("emmer")
			await beelden(2)
			await antwoord_goed(g, g.vraag())
		waar(await tot_vraag(-1), "%s: de beurt is af" % wat)
		var r := int(Reken.beurt()["reken"])
		var s := int(Reken.beurt()["spel"])
		gelijk(s, 2, "%s: twee keer de emmer" % wat)
		waar(r >= s + 1, "%s: %d rekenen tegen %d spelen" % [wat, r, s])
		af()

## The bucket is play: it is counted as play, twice a turn at most, and it is no answer.
func test_de_emmer_is_spelen() -> void:
	op()
	wereld(5, 4)
	waar(Games.start(spel()), "het spel start")
	var g := draait()
	waar(await tot_vraag(0), "de eerste vraag")
	await beelden(3)
	for i in 2:
		waar(g.bord().proef_tik("emmer"), "tik %d op de emmer" % i)
		await beelden(2)
	waar(not g.bord().proef_tik("emmer"), "een derde keer is er niets te tikken")
	gelijk(int(Reken.beurt()["spel"]), 2, "geteld als spelen")
	gelijk(int(stand()["missers"]), 0, "en het is geen antwoord")
	af()

## The friend is another guest, a different one each round where there are enough; when
## the turn goes to him somebody else waits.  Alone in the hotel the guard waits.
func test_de_vriend_is_iemand_anders() -> void:
	for n in [1, 2, 3, 6]:
		op()
		wereld(n, 4)
		waar(Games.start(spel()), "het spel start")
		await beelden(2)
		var st := stand()
		var namen := {}
		for q in st["vrienden"]:
			waar(str(q["id"]) != str(st["gast"]), "%d gasten: niet het dier van de beurt" % n)
			namen[str(q["naam"])] = true
		gelijk(namen.size(), mini(3, n), "%d gasten: zoveel verschillende vrienden" % n)
		var ander := str(st["vrienden"][0]["id"])
		if ander != "":
			var g := draait()
			g.S["gast"] = ander
			for q in g._vrienden():
				waar(str(q["id"]) != ander, "%d gasten: de beurt ging naar een vriend" % n)
		af()
