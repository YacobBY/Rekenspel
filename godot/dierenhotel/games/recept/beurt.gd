extends RefCounted
class_name ReceptBeurt
## Het recept — de getallen en de zinnen van één beurt (de bakkerij, golf3,
## 2026-12-11; spec: .fanout/specs/godot/games-g-recept.md).
## Puur en statisch: geen wereld, geen ctx, zodat de tests elke groep en elke
## dag kunnen aflopen zonder dat er een beurt loopt.
##
## `core/sommen.gd` is bevroren; dit bestand LEEST alleen `Sommen.Prng`, zodat
## een dag altijd dezelfde vraag geeft en herladen dezelfde beurt.
##
## Het receptenbord is een VOORGESTRUCTUREERDE verhoudingstabel (SLO groep 4):
## een kolom voor b dieren (het recept) en een kolom voor de hele groep G = b·m.
## Precies één vakje is leeg; het kind vult het met één tik op de strook.
##
##   groep 3  `dubbel`: b = 1 … 3 dieren, e = 2 … 6, de groep is het dubbele
##            (m = 2): "voor 2: 3 🥚 · voor 4: __" ▸ 6 (tot 12)
##   groep 4  `tabel`:  b = 2 … 5 dieren, e = 3 … 11 van één ding, m = 2 … 5
##            (m groeit met N): "voor 2: 3 🥚 · voor 8: __" ▸ 12, hooguit 60
##   groep 5  `tabel2`: twee rijen (twee dingen), het lege vakje in één rij,
##            hooguit 100: "voor 3: 8 🌾 · voor 12: __" ▸ 32
##            `genoeg`:  de voorraadkast: E van het ene en S van het andere,
##            één keer bakken kost het recept (de kolom van b dieren): hoe vaak
##            past het recept?  Het ding dat het eerst op is beslist:
##            "🥚 20 : 4 · 🌾 18 : 3" ▸ 5 (niet 6).  Delen binnen de tafels: een
##            recept vraagt hooguit 10 van een ding (review 2026-12-11: 74 : 11
##            was boven groep 5).
##
## Eén schaalregel: de factor m (groep 3/4/5 kaart 1) en het aantal keer
## bakken q (groep 5 kaart 2) groeien met het aantal gasten N; het antwoord is
## k·m (+ de rest in de voorraadkast).

const ZAAD := 61733

## Het pictogram van het spel (ingang, takenbriefje) — 🥣 de beslagkom.
const ICOON := "🥣"
const ICOON_AF := "✨"

## De dingen in een recept: pictogram en de vraag van de kaart (met het
## pictogram ervoor: ≤ 8 woorden, ≤ 40 tekens, `Ui.keur_regel`; hooguit 26
## tekens, zodat de vraag op een telefoon van 360 breed op één regel past).
const DINGEN := [
	{"id": "ei", "icoon": "🥚", "regel": "Hoeveel eieren nodig?"},
	{"id": "meel", "icoon": "🌾", "regel": "Hoeveel scheppen meel?"},
	{"id": "choco", "icoon": "🍫", "regel": "Hoeveel stukjes chocola?"},
	{"id": "aardbei", "icoon": "🍓", "regel": "Hoeveel aardbeien nodig?"},
]

## Kaart 2.  "Hoe vaak kunnen we bakken?" had twee lezingen (review 2026-12-11):
## kaart 1 schaalde net op naar de hele GROEP, dus één keer bakken kon ook "voor
## iedereen" zijn (23 : 12).  "Past het recept" is de taal van opdelen (hoe vaak
## past 4 in 23?) en noemt de maat: het recept, de kolom van b dieren, die op het
## bord geel omlijnd staat zolang kaart 2 vraagt.  🧺 = de voorraadkast.
const ICOON_GENOEG := "🧺"
const T_GENOEG := "Hoe vaak past het recept?"          ## 5 woorden, 25 tekens
const T_KLAAR := "Het recept klopt!"                   ## 3 woorden, 17 tekens
const T_BAKKEN := "We bakken voor iedereen!"           ## 4 woorden, 24 tekens
## Het einde van groep 5: het antwoord is hoe vaak, niet "voor iedereen".
const T_GENOEG_AF := "Zo vaak kunnen we bakken!"       ## 5 woorden, 25 tekens
const T_LEKKER := "lekker!"
const T_LEEG := "nog geen gasten"
const KNOP := "Recept"
const TAAK := "Volg het recept"

## Alle zinnen die een kind te zien krijgt, voor de tekstregels van de test.
static func zinnen() -> Array[String]:
	var uit: Array[String] = [T_GENOEG, T_KLAAR, T_BAKKEN, T_GENOEG_AF, T_LEKKER, T_LEEG, KNOP, TAAK]
	for d in DINGEN:
		uit.append(str(d["regel"]))
	return uit

## De vragen die als `regel` op een kaart staan, elk met zijn pictogram ervoor.
static func vragen() -> Array[String]:
	var uit: Array[String] = ["%s %s" % [ICOON_GENOEG, T_GENOEG], "%s %s" % [ICOON_AF, T_KLAAR],
		"%s %s" % [ICOON_AF, T_BAKKEN], "%s %s" % [ICOON_AF, T_GENOEG_AF]]
	for d in DINGEN:
		uit.append("%s %s" % [d["icoon"], d["regel"]])
	return uit

## De beurt van vandaag voor `n_gasten` gasten in groep `band` (3, 4, 5); `nr` is
## de hoeveelste beurt van de dag (`ctx.data()["beurt_nr"]`, opgehoogd na een
## AFGERONDE beurt): een tweede beurt op één dag vraagt een andere som (review
## 2026-12-11: de hele dag dezelfde som was één onthouden tik).
## Sleutels:
##   soort    "dubbel" | "tabel" | "tabel2"
##   tabel    {kolommen: [b, G], rijen: [{ding, icoon, getallen: [x, y]}], leeg: [rij, 1]}
##            (het lege vakje staat altijd in de kolom van de groep)
##   voorraad {} of {rijen: [{ding, icoon, per, heb}], kan: [q1, q2]} (groep 5)
##   vragen   [{id, icoon, regel, som, goed, liever, min, max}] — één kaart per vraag
static func maak(n_gasten: int, band: int, dag: int, nr: int = 0) -> Dictionary:
	var n := clampi(n_gasten, 1, 8)
	var rnd := Sommen.Prng.new(ZAAD + dag * 31 + n_gasten * 7 + band + maxi(0, nr) * 1009)
	match clampi(band, 3, 5):
		3:
			return _groep3(n, rnd)
		4:
			return _groep4(n, rnd)
		_:
			return _groep5(n, rnd)

## Groep 3 (vloer, alleen via `groep3()`): het dubbele recept.
static func _groep3(n: int, rnd: Sommen.Prng) -> Dictionary:
	@warning_ignore("integer_division")
	var e := clampi(1 + (n + 1) / 2 + _tot(rnd, 2), 2, 6)
	var b := 1 + _tot(rnd, 3)
	if b == e:
		b = 1 if e != 1 else 2
	var ding: Dictionary = DINGEN[_tot(rnd, 2)]
	return _tabel("dubbel", b, 2, [ding], [e], 0, 20)

## De factor m: twee keer tot vijf keer zoveel dieren, groeit met N.
static func _factor(n: int, rnd: Sommen.Prng) -> int:
	@warning_ignore("integer_division")
	return clampi(2 + (n - 1) / 3 + _tot(rnd, 2), 2, 5)

static func _groep4(n: int, rnd: Sommen.Prng) -> Dictionary:
	var m := _factor(n, rnd)
	var b := 2 + _tot(rnd, 4)                      # 2 … 5 dieren in het recept
	var e := 3 + _tot(rnd, 9)                      # 3 … 11 per recept
	if e == b:
		e += 1                                     # anders is + even goed als ×
	@warning_ignore("integer_division")
	e = mini(e, 60 / m)
	if e == b:
		e -= 1
	var ding: Dictionary = DINGEN[_tot(rnd, DINGEN.size())]
	return _tabel("tabel", b, m, [ding], [e], 0, 99)

static func _groep5(n: int, rnd: Sommen.Prng) -> Dictionary:
	var m := _factor(n, rnd)
	var b := 2 + _tot(rnd, 4)
	# twee verschillende dingen, twee verschillende hoeveelheden: e 4 … 9 en
	# s 6 … 10, allebei niet b — op kaart 2 zijn het de delers, dus binnen de
	# tafels (review 2026-12-11: s tot 17 gaf `97 : 16`, boven groep 5)
	var i1 := _tot(rnd, DINGEN.size())
	var i2 := (i1 + 1 + _tot(rnd, DINGEN.size() - 1)) % DINGEN.size()
	var e := _uit(rnd, range(4, 10), [b])
	var s := _uit(rnd, range(6, 11), [b, e])
	var leeg := _tot(rnd, 2)
	# de andere rij gelezen (de verkeerde regel van het bord) is een afleider
	var ander: int = ([e, s][1 - leeg]) * m
	var t := _tabel("tabel2", b, m, [DINGEN[i1], DINGEN[i2]], [e, s], leeg, 120, [ander])
	t["voorraad"] = _voorraad(n, rnd, [DINGEN[i1], DINGEN[i2]], [e, s])
	t["vragen"].append(_vraag_genoeg(t["voorraad"]))
	return t

## Een tabel met één leeg vakje: rij `leeg`, kolom van de groep.
static func _tabel(soort: String, b: int, m: int, dingen: Array, per: Array, leeg: int,
		hoog: int, ook: Array = []) -> Dictionary:
	var g := b * m
	var rijen: Array = []
	for i in dingen.size():
		var d: Dictionary = dingen[i]
		rijen.append({"ding": str(d["id"]), "icoon": str(d["icoon"]),
			"getallen": [int(per[i]), int(per[i]) * m]})
	var x := int(per[leeg])
	var goed := x * m
	var d: Dictionary = dingen[leeg]
	# de klassieke slips: optellen in plaats van vermenigvuldigen (x + G − b),
	# een recept te veel of te weinig (± x), en de factor erbij opgeteld (x + m)
	var liever := _liever(goed, [x + g - b] + ook + [goed + x, goed - x, x + m])
	var vraag := {"id": "tabel", "icoon": str(d["icoon"]), "regel": str(d["regel"]),
		"som": "%d ▸ %d · %d ▸ __" % [b, x, g],
		"goed": goed, "liever": liever, "min": 1, "max": hoog}
	return {"soort": soort, "factor": m,
		"tabel": {"kolommen": [b, g], "rijen": rijen, "leeg": [leeg, 1]},
		"voorraad": {}, "vragen": [vraag]}

## De voorraadkast (groep 5): het ene ding is genoeg voor q keer bakken, het
## andere voor q + d keer; er blijft van allebei een restje (0 … per − 1).
static func _voorraad(n: int, rnd: Sommen.Prng, dingen: Array, per: Array) -> Dictionary:
	var op := _tot(rnd, 2)                         # welk ding het eerst op is
	var d := 1 + _tot(rnd, 3)                      # zoveel keer meer van het andere
	var p_op := int(per[op])
	var p_ander := int(per[1 - op])
	@warning_ignore("integer_division")
	var q := clampi(2 + n / 2 + _tot(rnd, 3), 3, 9)
	# hooguit 99 in de kast: twee cijfers, zodat de som met haar pictogrammen
	# (`🥚 99 : 9 · 🍫 99 : 10`) op een telefoon van 360 breed past
	@warning_ignore("integer_division")
	var max_op := 99 / p_op
	@warning_ignore("integer_division")
	var max_ander := 99 / p_ander
	while d > 1 and mini(max_op, max_ander - d) < 3:
		d -= 1
	q = clampi(q, 2, maxi(2, mini(max_op, max_ander - d)))
	var r_op := mini(_tot(rnd, p_op), 99 - p_op * q)
	var r_ander := mini(_tot(rnd, p_ander), 99 - p_ander * (q + d))
	var heb := [0, 0]
	heb[op] = p_op * q + maxi(r_op, 0)
	heb[1 - op] = p_ander * (q + d) + maxi(r_ander, 0)
	var rijen: Array = []
	var kan: Array = []
	for i in 2:
		var dd: Dictionary = dingen[i]
		rijen.append({"ding": str(dd["id"]), "icoon": str(dd["icoon"]), "per": int(per[i]),
			"heb": int(heb[i])})
		@warning_ignore("integer_division")
		kan.append(int(heb[i]) / int(per[i]))
	return {"rijen": rijen, "kan": kan, "op": op}

static func _vraag_genoeg(v: Dictionary) -> Dictionary:
	var r: Array = v["rijen"]
	var kan: Array = v["kan"]
	var goed: int = mini(int(kan[0]), int(kan[1]))
	var meer: int = maxi(int(kan[0]), int(kan[1]))
	# de slip: het ding waar het MEESTE van is beslist; ± 1; en de twee
	# deelsommen opgeteld (beide dingen samen)
	var liever := _liever(goed, [meer, goed + 1, goed - 1, int(kan[0]) + int(kan[1])])
	# elke deling met haar pictogram: het recept (kolom 1) is de deler
	return {"id": "genoeg", "icoon": ICOON_GENOEG, "regel": T_GENOEG,
		"som": "%s %d : %d · %s %d : %d" % [r[0]["icoon"], r[0]["heb"], r[0]["per"],
			r[1]["icoon"], r[1]["heb"], r[1]["per"]],
		"goed": goed, "liever": liever, "min": 1, "max": 99}

## Afleiders: anders dan het goede antwoord, groter dan nul, geen dubbele.
static func _liever(goed: int, kandidaten: Array) -> Array:
	var uit: Array = []
	for k in kandidaten:
		var v := int(k)
		if v > 0 and v != goed and not uit.has(v):
			uit.append(v)
	var extra := goed + 2
	while uit.size() < 3:
		if extra != goed and not uit.has(extra):
			uit.append(extra)
		extra += 1
	return uit

static func _tot(rnd: Sommen.Prng, n: int) -> int:
	return mini(int(floor(rnd.volgende() * n)), n - 1)

## Eén getal uit `rij`, niet een van `niet` (er blijft altijd wat over: de rijen
## hebben vijf of zes getallen, `niet` hooguit twee).
static func _uit(rnd: Sommen.Prng, rij: Array, niet: Array) -> int:
	var mag: Array = []
	for v in rij:
		if not niet.has(int(v)):
			mag.append(int(v))
	return int(mag[_tot(rnd, mag.size())])

# ------------------------------------------------------------ na het antwoord

## Het bord na vraag `i` goed: het lege vakje is gevuld (pas NA het goede
## antwoord, nooit eerder).
static func tabel_af(b: Dictionary) -> Dictionary:
	var t: Dictionary = (b["tabel"] as Dictionary).duplicate(true)
	t["leeg"] = []
	return t

## De zin op de kaart als de vraag goed is.
static func af_regel(b: Dictionary, vraag: int) -> String:
	if vraag >= (b["vragen"] as Array).size() - 1:
		return "%s %s" % [ICOON_AF, slot_zin(b)]
	return "%s %s" % [ICOON_AF, T_KLAAR]

## De slotzin (zonder pictogram): groep 3/4 bakt voor iedereen, groep 5 zegt hoe
## vaak het recept past.
static func slot_zin(b: Dictionary) -> String:
	return T_GENOEG_AF if (b.get("vragen", []) as Array).size() > 1 else T_BAKKEN
