extends RefCounted
class_name KoekjesBeurt
## Koekjes bakken — de getallen en de zinnen van één beurt (de bakkerij,
## 2026-10-07; ontwerp: .fanout/scratch/uitbreiding/U1-bakkerij.md).
## Puur en statisch: geen wereld, geen ctx, zodat de tests elke groep en elke
## dag kunnen aflopen zonder dat er een beurt loopt.
##
## `core/sommen.gd` is bevroren; dit bestand LEEST alleen `Sommen.Prng`, zodat
## een dag altijd dezelfde vraag geeft en herladen dezelfde beurt.
##
## Eén schaalregel (HOTEL.md §3): elk aantal is k·N + r met N = het aantal
## gasten.  De koekjes liggen op een bakplaat in RIJEN × KOLOMMEN: de rijen zijn
## de gasten, de kolommen zijn wat elk dier krijgt — zo is de tafelsom een ding
## dat je kunt tellen.
##
##   groep 3  `koekjes`: N rijen van 2 → "2 + 2 + 2 =" (2 tot 5 gasten, tot 10)
##            `eieren`:  N eieren in de kom en r ernaast (r 1..3) → "3 + 2 ="
##   groep 4  (eind groep 4, owner 2026-11-15)
##            `plaat`:   R rijen × k, R = N + 0..2 (2 … 8), k = alle tafels 2 … 10
##                       (3, 4, 5 vaker) → "6 × 7 =", tot 8 × 10 = 80
##            `recept`:  één recept is e bolletjes deeg in rijen van tien
##                       (e = 15 … 39, de eenheden 5 … 9) → dubbel recept
##                       "37 + 37 =", over het tiental heen, tot 78
##            (`dubbel`, twee kommen met e ≤ 10 eieren, blijft voor oude
##            standen leesbaar maar wordt niet meer gemaakt: een kom houdt er
##            twaalf, verdubbelen tot 50 + 50 past alleen op de plaat)
##   groep 5  (regel 2, 2026-12-11: groep 5 is nergens makkelijker dan groep 4,
##            geen product onder de 30 tenzij het een deling met rest is)
##            `tafel`:   R rijen × k, k = de tafels 6 … 9, R = N + 0..2 maar
##                       minstens zoveel dat R × k ≥ 30 (en dan 0..1 rij
##                       van de dag erbij), 2 … 8 → "6 × 7 =";
##                       op de helft van de dagen een tweede stap: r losse
##                       koekjes in een halve rij erbij (r 1 … k − 1, R ≤ 7)
##                       → "5 × 8 + 6 =", tot 72
##            `verdeel`: T = k·N + r koekjes eerlijk over N dieren, k 4 … 9
##                       → "42 : 5 =", de rest is voor de kok (delen met rest,
##                       IDEAS.md); zonder rest alleen als T ≥ 30
##            Rijen van 11 of 12 passen niet op de tafel (≤ 10 kolommen,
##            ≤ 8 rijen: `ArtDecorBakkerij.BANK_W/BANK_D`).
##            Regel 1 (tot 2026-12-11: k ∈ {3, 4, 6, 7, 8, 9}, ook `3 × 3`;
##            delen met k 2 … 9) blijft in `_groep5_v1` voor een beurt die al
##            in een oude stand staat (R2: die vraag komt ONVERANDERD terug).
##
## Wat er op de tafel ligt (`bank`) is de som zelf: de plaat met N × k bolletjes
## deeg, de kom met N eieren en r ernaast, de twee kommen, de T koekjes in
## rijen van tien.  Na het goede antwoord ligt de uitkomst er: gebakken
## koekjes, alle eieren in de kom, beslag, of N rijen van k en de rest op een
## bordje op de oven.

const ZAAD := 90317

## Het pictogram vóór elke zin op de kaart (de kaart zet het ervoor) en op elk
## getal van de strook.  🥚 🥣 🥐 staan sinds 2026-10-08 in de lettertypen
## (`test_ui`); het spel houdt 🍪 op elke kaart, ook die met de eieren, en 🥐
## is het pictogram van de bakkerij.
const ICOON := "🍪"
const ICOON_AF := "✨"
const ICOON_LEKKER := "😋"

const T_PLAAT := "Hoeveel koekjes op de plaat?"        ## 5 woorden, 28 tekens
const T_KOM := "Hoeveel eieren in de kom?"             ## 5 woorden, 25 tekens
const T_DUBBEL := "Dubbel recept: hoeveel eieren?"     ## 4 woorden, 30 tekens
## Short: one line of the maths bar on a 360 wide phone (≈ 28 characters).
const T_RECEPT := "Dubbel: hoeveel koekjes?"           ## 3 woorden, 24 tekens
const T_VERDEEL := "Hoeveel koekjes per dier?"         ## 4 woorden, 25 tekens
const T_REST := "▸ De rest is voor de kok"             ## 7 stukjes, 24 tekens
const T_GAAR := "Klaar! Ze zijn gaar"                  ## 4 woorden, 19 tekens
const T_IN_DE_KOM := "Alle eieren in de kom!"          ## 5 woorden, 22 tekens
const T_DEEG := "Het deeg is klaar"                    ## 4 woorden, 17 tekens
const T_EERLIJK := "Eerlijk verdeeld!"                 ## 2 woorden, 17 tekens
const T_LEKKER := "lekker!"
const T_LEEG := "nog geen gasten"
const KNOP := "Bakken"
const TAAK := "Bak koekjes"

## Alle zinnen die een kind te zien krijgt, voor de tekstregels van de test.
static func zinnen() -> Array[String]:
	return [T_PLAAT, T_KOM, T_DUBBEL, T_RECEPT, T_VERDEEL, T_REST, T_GAAR, T_IN_DE_KOM, T_DEEG,
		T_EERLIJK, T_LEKKER, T_LEEG, KNOP, TAAK]

## De vragen die als `regel` op een kaart staan (met het pictogram ervoor).
static func vragen() -> Array[String]:
	return [T_PLAAT, T_KOM, T_DUBBEL, T_RECEPT, T_VERDEEL, T_GAAR, T_IN_DE_KOM, T_DEEG, T_EERLIJK]

## De regel waarmee een NIEUWE beurt gemaakt wordt; de stand van het spel
## bewaart hem (`"versie"`), een oude stand zonder versie is regel 1.
const VERSIE := 2

## De beurt van vandaag voor `n_gasten` gasten in groep `band` (3, 4, 5),
## volgens regel `versie` (alleen groep 5 verschilt tussen regel 1 en 2).
## Sleutels: soort, regel, [regel2], som, goed, liever, rijen, kolommen,
## eieren, erbij, totaal, rest.
static func maak(n_gasten: int, band: int, dag: int, versie := VERSIE) -> Dictionary:
	var n := clampi(n_gasten, 1, 8)
	var rnd := Sommen.Prng.new(ZAAD + dag * 31 + n_gasten * 7 + band)
	var b := {}
	match clampi(band, 3, 5):
		3:
			return _groep3(n, rnd)
		4:
			b = _groep4(n, rnd)
		_:
			if versie < 2:
				return _groep5_v1(n, rnd)
			b = _groep5(n, rnd)
	if versie >= 2:
		_strook(b, Sommen.Prng.new(ZAAD + 7 + dag * 131 + n_gasten * 17 + band))
	return b

static func _groep3(n: int, rnd: Sommen.Prng) -> Dictionary:
	# één gast: één rij is geen optelsom; meer dan vijf rijen is een te lange
	# rij tweeën voor groep 3 — dan altijd de eieren
	if n >= 2 and n <= 5 and rnd.volgende() < 0.5:
		var stukken: PackedStringArray = []
		for i in n:
			stukken.append("2")
		var goed := 2 * n
		return _beurt("koekjes", T_PLAAT, " + ".join(stukken) + " =", goed,
			_liever(goed, [goed + 2, goed - 2, n]),
			{"rijen": n, "kolommen": 2})
	var r := 1 + _tot(rnd, 3)
	var goed := n + r
	return _beurt("eieren", T_KOM, "%d + %d =" % [n, r], goed,
		_liever(goed, [goed + 1, goed - 1, goed + 2]), {"eieren": n, "erbij": r})

## De tafels van eind groep 4: alle tafels tot 10, de tafels van 3, 4 en 5
## twee keer zo vaak (SLO: 1 … 5 en 10 uit het hoofd, de rest met een
## strategie).
const TAFELS_4 := [2, 3, 4, 5, 6, 7, 8, 9, 10, 3, 4, 5]

## Het aantal rijen op de plaat: een rij per gast en 0 … 2 van de dag erbij,
## minstens twee (één rij is geen tafelsom), hooguit acht (de plaat past op de
## tafel: `ArtDecorBakkerij.BANK_D`).
static func _rijen(n: int, rnd: Sommen.Prng) -> int:
	return clampi(n + _tot(rnd, 3), 2, 8)

static func _groep4(n: int, rnd: Sommen.Prng) -> Dictionary:
	if rnd.volgende() < 0.5:
		var rijen := _rijen(n, rnd)
		var k: int = _kies(rnd, TAFELS_4)
		var goed := k * rijen
		# de buurtafel (een rij te veel of te weinig), en + in plaats van ×
		return _beurt("plaat", T_PLAAT, "%d × %d =" % [rijen, k], goed,
			_liever(goed, [goed + k, goed - k, rijen + k]),
			{"rijen": rijen, "kolommen": k})
	# één recept: e bolletjes deeg, rijen van tien; de eenheden 5 … 9, zodat
	# het verdubbelen over het tiental gaat (37 + 37 = 74)
	@warning_ignore("integer_division")
	var e := 10 * clampi(1 + n / 3 + _tot(rnd, 2), 1, 3) + 5 + _tot(rnd, 5)
	var goed := 2 * e
	return _beurt("recept", T_RECEPT, "%d + %d =" % [e, e], goed,
		_liever(goed, [goed - 10, e, goed + 10]), {"totaal": e})

## Groep 5, regel 2: de tafels die nog niet vanzelf gaan.
const TAFELS_5 := [6, 7, 8, 9]
## Geen product onder de 30 (een deling met rest mag eronder).
const PRODUCT_MIN := 30

static func _groep5(n: int, rnd: Sommen.Prng) -> Dictionary:
	if n >= 2 and rnd.volgende() < 0.5:
		var k := 4 + _tot(rnd, 6)          # 4..9 per dier
		var r := _tot(rnd, n)              # 0..n-1 voor de kok
		# zonder rest is het een tafel achterstevoren: dan alleen vanaf 30
		if r == 0 and k * n < PRODUCT_MIN:
			r = n - 1
		var t := k * n + r
		# de buurtafel, en de rest in plaats van het antwoord
		var b := _beurt("verdeel", T_VERDEEL, "%d : %d =" % [t, n], k,
			_liever(k, [k + 1, k - 1, (r if r > 0 else k + 2)]),
			{"rijen": n, "kolommen": k, "totaal": t, "rest": r})
		b["regel2"] = T_REST
		return b
	var k: int = _kies(rnd, TAFELS_5)
	# een rij per gast en 0 … 2 erbij, maar minstens 30 koekjes; tilt die
	# ondergrens een klein hotel op, dan 0 … 1 rij van de dag erbij (variatie)
	var rijen := _rijen(n, rnd)
	@warning_ignore("integer_division")
	var vloer := (PRODUCT_MIN + k - 1) / k + _tot(rnd, 2)
	rijen = clampi(maxi(rijen, vloer), 2, 8)
	# de tweede stap: een halve rij losse koekjes erbij (de plaat houdt acht rijen)
	var los := 0
	if rnd.volgende() < 0.5:
		rijen = mini(rijen, 7)
		los = 1 + _tot(rnd, k - 1)
	var vol := rijen * k
	var goed := vol + los
	if los > 0:
		# de losse koekjes vergeten, of het tiental ernaast
		return _beurt("tafel", T_PLAAT, "%d × %d + %d =" % [rijen, k, los], goed,
			_liever_tiental(goed, vol), {"rijen": rijen, "kolommen": k, "erbij": los})
	# een rij te veel of te weinig (de buurtafel), of het tiental ernaast
	var buur := goed + k if rijen % 2 == 1 else goed - k
	return _beurt("tafel", T_PLAAT, "%d × %d =" % [rijen, k], goed,
		_liever_tiental(goed, buur), {"rijen": rijen, "kolommen": k})

## Afleiders bij een antwoord van 20 of meer (audit 2026-12-11, bevinding 1):
## de slip `slip` en het tiental ernaast (− 10, + 10; boven de 89 − 20), zodat
## minstens twee van de drie foute getallen op hetzelfde cijfer eindigen als
## het goede — wie alleen de eenheden uitrekent, kan niet raden.  Alles 1 … 99.
static func _liever_tiental(goed: int, slip: int) -> Array:
	var uit: Array = []
	for k in [slip, goed - 10, goed + 10, goed - 20, goed + 20]:
		var x := int(k)
		if uit.size() < 3 and x >= 1 and x <= 99 and x != goed and not uit.has(x):
			uit.append(x)
	return _liever(goed, uit)

## Groep 5, regel 1 (tot 2026-12-11; ook `3 × 3` en `4 × 3`): alleen nog voor
## een beurt die al in een oude stand staat (R2).
static func _groep5_v1(n: int, rnd: Sommen.Prng) -> Dictionary:
	if n >= 2 and rnd.volgende() < 0.5:
		var k := 2 + _tot(rnd, 8)          # 2..9 per dier
		var r := _tot(rnd, n)              # 0..n-1 voor de kok
		var t := k * n + r
		var b := _beurt("verdeel", T_VERDEEL, "%d : %d =" % [t, n], k,
			_liever(k, [k + 1, k - 1, (r if r > 0 else k + 2)]),
			{"rijen": n, "kolommen": k, "totaal": t, "rest": r})
		b["regel2"] = T_REST
		return b
	var rijen := _rijen(n, rnd)
	var k: int = _kies(rnd, [3, 4, 6, 7, 8, 9])
	var goed := k * rijen
	return _beurt("tafel", T_PLAAT, "%d × %d =" % [rijen, k], goed,
		_liever(goed, [goed + k, goed - k, rijen + k]),
		{"rijen": rijen, "kolommen": k})

## Regel 2, groep 4 en 5 (fix-ronde 2026-12-13, verify-w2: het goede antwoord
## was altijd het middelste van drie getallen met hetzelfde eindcijfer, 47 van
## de 47, en bij het delen het middelste van drie op een rij): drie foute
## getallen uit `strook_rond`, met het zaad van de beurt.  Regel 1 (een oude
## stand) en groep 3 houden hun eigen `liever`.
static func _strook(b: Dictionary, rnd: Sommen.Prng) -> void:
	var goed := int(b["goed"])
	var k := int(b["kolommen"])
	var onder: Array = []
	var boven: Array = []
	var naast: Array = []
	match str(b["soort"]):
		"plaat":
			# een rij te weinig of te veel, + in plaats van ×
			onder = [goed - k, int(b["rijen"]) + k]
			boven = [goed + k, int(b["rijen"]) + k]
			naast = [goed - k, goed + k]
		"recept":
			# niet verdubbeld, het dubbele van één minder of meer
			onder = [int(b["totaal"]), goed - 2]
			boven = [goed + 2]
			naast = [goed - 2, goed + 2]
		"tafel":
			# de losse koekjes vergeten, een rij te weinig of te veel
			var vol := goed - int(b["erbij"])
			onder = [vol, goed - k]
			boven = [goed + k]
			naast = [vol, goed + k] if int(b["erbij"]) > 0 else [goed - k, goed + k]
		"verdeel":
			# de rest in plaats van het antwoord, het aantal dieren
			onder = [int(b["rest"]), int(b["rijen"])]
			boven = [int(b["rest"]), int(b["rijen"])]
			naast = [int(b["rest"]), int(b["rijen"])]
	b["liever"] = strook_rond(goed, 10 if goed >= 20 else 1, 1, 99, rnd, onder, boven, naast)

## Drie foute getallen voor een strook die alleen de som beantwoordt (fix-ronde
## 2026-12-13).  Het zaad van de beurt (`rnd`) kiest:
##   - meestal een RIJ van vier met stap `stap` — vanaf 20 de tientallen (de
##     vergeten of de extra tien), daaronder de buren — met het goede antwoord
##     op plek 0 … 3 van de rij: alleen de som zegt welke; elk eindcijfer (stap
##     10) of even/oneven (stap 1) komt even vaak voor;
##   - een beurt op drie, als het spel een slip naast het antwoord noemt
##     (`naast`), twee PAREN: het antwoord met zijn buur in de rij, de slip met
##     de zijne (kant uit het zaad) — de echte vergissing staat erop, en toch
##     eindigen er steeds twee op elk cijfer.
## Valt een getal van de rij buiten `laag` … `hoog`, dan neemt een slip van die
## kant (`onder`, `boven`) zijn plaats in, en anders schuift de rij.  Drie
## verschillende getallen, nooit het goede: de strook toont ze precies zo.
static func strook_rond(goed: int, stap: int, laag: int, hoog: int, rnd: Sommen.Prng,
		onder: Array, boven: Array, naast: Array) -> Array:
	var plek := _tot(rnd, 4)
	var paar := rnd.volgende() < 1.0 / 3.0
	var kant := 1 if rnd.volgende() < 0.5 else -1
	var kant_s := 1 if rnd.volgende() < 0.5 else -1
	var geldig := func(v: int, al: Array) -> bool:
		return v >= laag and v <= hoog and v != goed and not al.has(v)
	if paar and not naast.is_empty():
		var slip := int(naast[_tot(rnd, naast.size())])
		var twee: Array = []
		for v in [goed + kant * stap, slip, slip + kant_s * stap]:
			if geldig.call(int(v), twee):
				twee.append(int(v))
		if twee.size() == 3:
			return twee
	var uit: Array = []
	for i in 4:
		if i == plek:
			continue
		var v := goed + (i - plek) * stap
		if not geldig.call(v, uit):
			for x in (onder if v < goed else boven):
				if (int(x) < goed) == (v < goed) and geldig.call(int(x), uit):
					v = int(x)
					break
		if geldig.call(v, uit):
			uit.append(v)
	if uit.size() == 3:
		return uit
	# geen plek voor de rij hier: de dichtstbijzijnde plek waar hij past
	for d in [1, -1, 2, -2, 3, -3]:
		var q: int = plek + int(d)
		if q < 0 or q > 3 or goed - q * stap < laag or goed + (3 - q) * stap > hoog:
			continue
		uit.clear()
		for i in 4:
			if i != q:
				uit.append(goed + (i - q) * stap)
		return uit
	return uit

static func _beurt(soort: String, regel: String, som: String, goed: int,
		liever: Array, extra: Dictionary) -> Dictionary:
	var b := {"soort": soort, "regel": regel, "som": som, "goed": goed,
		"liever": liever, "rijen": 0, "kolommen": 0, "eieren": 0, "erbij": 0,
		"totaal": goed, "rest": 0}
	for k in extra:
		b[k] = extra[k]
	return b

## Afleiders: anders dan het goede antwoord, groter dan nul, geen dubbele.
static func _liever(goed: int, kandidaten: Array) -> Array:
	var uit: Array = []
	for k in kandidaten:
		var n := int(k)
		if n > 0 and n != goed and not uit.has(n):
			uit.append(n)
	var extra := goed + 2
	while uit.size() < 3:
		if extra != goed and not uit.has(extra):
			uit.append(extra)
		extra += 1
	return uit

static func _tot(rnd: Sommen.Prng, n: int) -> int:
	return mini(int(floor(rnd.volgende() * n)), n - 1)

static func _kies(rnd: Sommen.Prng, lijst: Array) -> Variant:
	return lijst[_tot(rnd, lijst.size())]

# ------------------------------------------------------------ in de wereld

## Bakken de koekjes in de oven na het goede antwoord?  (Bij de eieren en bij
## het delen niet: daar ligt de uitkomst meteen op tafel.)
static func bakt(b: Dictionary) -> bool:
	return str(b.get("soort", "")) in ["koekjes", "plaat", "tafel", "recept"]

## Wat er op de bakkerstafel ligt (`ArtDecorBakkerij.werkbank`) in stap `stap`
## van de beurt: "som" (de vraag), "bak" (de plaat is in de oven) of "af".
static func bank(b: Dictionary, stap: String) -> Dictionary:
	var soort := str(b.get("soort", ""))
	var af := stap == "af"
	match soort:
		"eieren":
			var n := int(b.get("eieren", 0))
			var r := int(b.get("erbij", 0))
			if af:
				return {"kommen": [n + r]}
			return {"kommen": [n], "los": r}
		"dubbel":
			var e := int(b.get("eieren", 0))
			return {"kommen": [e, e], "beslag": af}
		"recept":
			# één recept deeg in rijen van tien; na de oven het dubbele, gebakken
			var t := int(b.get("totaal", 0)) * (2 if af else 1)
			if stap == "bak":
				return {}
			@warning_ignore("integer_division")
			return {"rijen": (t + 9) / 10, "kolommen": mini(t, 10), "aantal": t, "gaar": af}
		"verdeel":
			if af:
				return {"rijen": int(b["rijen"]), "kolommen": int(b["kolommen"]),
					"aantal": int(b["rijen"]) * int(b["kolommen"]), "gaar": true}
			var t := int(b.get("totaal", 0))
			@warning_ignore("integer_division")
			return {"rijen": (t + 9) / 10, "kolommen": mini(t, 10), "aantal": t, "gaar": true}
		_:
			if stap == "bak":
				return {}
			# groep 5 "R × k + r": de r losse koekjes liggen in een halve rij erbij
			var los := int(b.get("erbij", 0))
			return {"rijen": int(b.get("rijen", 0)) + (1 if los > 0 else 0),
				"kolommen": int(b.get("kolommen", 0)),
				"aantal": int(b.get("rijen", 0)) * int(b.get("kolommen", 0)) + los, "gaar": af}

## De oven in stap `stap`: hij gloeit met de plaat erin, en na het delen staat
## de rest op een bordje op de oven.
static func oven(b: Dictionary, stap: String) -> Dictionary:
	var p := {}
	if stap == "bak" and bakt(b):
		p["bakt"] = true
	if stap == "af" and str(b.get("soort", "")) == "verdeel" and int(b.get("rest", 0)) > 0:
		p["rest"] = int(b["rest"])
	return p

## Hoeveel dingen er op de tafel liggen om te tellen: koekjes op de plaat,
## eieren in de kommen en ernaast (voor de tests: het getal staat in de wereld).
static func op_tafel(p: Dictionary) -> int:
	var n := 0
	if int(p.get("rijen", 0)) > 0:
		n += int(p.get("aantal", int(p["rijen"]) * int(p.get("kolommen", 0))))
	if not bool(p.get("beslag", false)):
		for k in p.get("kommen", []):
			n += int(k)
	n += int(p.get("los", 0))
	return n

## Wat het grote bord laat zien (`KoekjesBord`): wat er op de tafel ligt, en
## terwijl de plaat in de oven staat de plaat met het deeg in de ovenmond; na
## het delen ook het bordje met de rest voor de kok.
static func bord(b: Dictionary, stap: String) -> Dictionary:
	if stap == "bak":
		var p := bank(b, "som")
		p["oven"] = true
		return p
	var q := bank(b, stap)
	var o := oven(b, stap)
	if o.has("rest"):
		q["rest"] = int(o["rest"])
	return q

## De zin van de kaart als de beurt af is.
static func af_regel(b: Dictionary) -> String:
	match str(b.get("soort", "")):
		"eieren":
			return T_IN_DE_KOM
		"dubbel":
			return T_DEEG
		"verdeel":
			return T_EERLIJK
		_:
			return T_GAAR
