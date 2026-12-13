extends RefCounted
class_name TaartBeurt
## Pannenkoeken delen — de getallen en de zinnen van één beurt (de keuken,
## golf3 2026-12-11; spec: .fanout/specs/godot/games-g-taart.md).
## Puur en statisch: geen wereld, geen ctx, zodat de tests elke groep, elk
## aantal gasten en elke dag kunnen aflopen zonder dat er een beurt loopt.
##
## `core/sommen.gd` is bevroren; dit bestand LEEST alleen `Sommen.Prng`, zodat
## een dag altijd dezelfde vraag geeft en herladen dezelfde beurt.
##
## Breuken als DELEN VAN EEN PLAAT: alleen ½ en ¼ (nooit derden, nooit ¾ als
## woord).  De kok bakt een plaat met T pannenkoeken; T volgt de schaalregel
## T = k·N + r (N = het aantal gasten; T loopt per dag elke toegestane waarde af).
##
##   groep 3  (vloer, alleen via `groep3()`)  `helft3`: T even 4 … 18,
##            "helft van 8 =" → 4 (één kaart)
##   groep 4  (eind groep 4, de normale stand)
##            `helft`: T ≡ 2 (mod 4), 22 … 98 → de helft is oneven en gaat vaak
##                     over het tiental: "70 : 2 =" → 35, "90 : 2 =" → 45
##                     (één kaart)
##            `kwart`: T een viervoud, 20 … 100: eerst de helft "36 : 2 =" → 18,
##                     dan de helft van de REST "18 : 2 =" → 9; na het goede
##                     antwoord ligt dat bordje er als ¼ van de plaat
##   groep 5  `kwart5`: T een viervoud, 40 … 100: een kwart "60 : 4 =" → 15,
##                     dan ligt ¼ (15) op zijn bordje en de rest onder het
##                     deksel: "60 − 15 =" → 45 (nooit het antwoord van kaart 1,
##                     nooit een getal uit de eigen somregel)
##
## Afleiders zijn de klassieke vergissingen: elk cijfer apart halveren (70 → 30,
## 36 → 13), de helft waar een kwart gevraagd is, vergeten te halveren, het halve
## tiental verkeerd (70 : 2 → 40), ÉÉN tiental ernaast (+10 of −10, uit het zaad:
## nooit −10, goed en +10 samen op de strook), wat er weg is in plaats van wat er
## over is; dan één ernaast tot er minstens drie aan elke kant zijn (`spreid`,
## review 2026-12-13).
##
## Beurtnummer `nr` (review 2026-12-13): een tweede beurt op dezelfde dag is een
## andere plaat; `nr` gaat pas omhoog na een AFGERONDE beurt (`spel.gd`), dus een
## open gemiste vraag blijft dezelfde.

const ZAAD := 52817

## Het pictogram vóór elke zin op de kaart en op de ingang.  🥞 staat NIET in de
## lettertypen (`fonts/tekens.txt`); 🍽 (een bord) wel, dus het spel gebruikt
## dat: de kok legt de pannenkoeken op de borden.
const ICOON := "🍽"
const ICOON_AF := "✨"
const ICOON_LEKKER := "😋"
## De taartpunt-plaatjes op de bordjes (Nunito heeft ½ en ¼, Latin-1).
const HALF := "½"
const KWART := "¼"

## Short: one line of the maths bar on a 360 wide phone (≈ 28 characters with
## the pictogram, as `KoekjesBeurt.T_RECEPT`); the tray in view says what is
## counted.
const T_HELFT := "Hoeveel is de helft?"                  ## 4 woorden, 20 tekens
const T_REST_HELFT := "Wat is de helft van de rest?"      ## 7 woorden, 28 tekens
const T_KWART := "Hoeveel is een kwart?"                 ## 4 woorden, 21 tekens
const T_OVER := "Hoeveel blijven er over?"               ## 4 woorden, 24 tekens
const T_EERLIJK := "Eerlijk gedeeld!"                    ## 2 woorden, 16 tekens
const T_SMUL := "Smullen maar!"                          ## 2 woorden, 13 tekens
const T_LEKKER := "lekker!"
const T_LEEG := "nog geen gasten"
const KNOP := "Pannenkoeken"                             ## de ingang, met 🍽
const TAAK := "Deel de pannenkoeken"                     ## het takenbriefje (3 woorden)

## Alle zinnen die een kind te zien krijgt, voor de tekstregels van de test.
static func zinnen() -> Array[String]:
	return [T_HELFT, T_REST_HELFT, T_KWART, T_OVER, T_EERLIJK, T_SMUL, T_LEKKER, T_LEEG,
		KNOP, TAAK, HALF, KWART]

## De vragen die als `regel` op een kaart staan (met het pictogram ervoor).
static func vragen() -> Array[String]:
	return [T_HELFT, T_REST_HELFT, T_KWART, T_OVER, T_EERLIJK, T_SMUL]

## De beurt van vandaag voor `n_gasten` gasten in groep `band` (3, 4, 5).
## Sleutels: soort, band, n, dag, totaal (T), k, r, helft, kwart, over,
## kaarten (Array van {regel, som, goed, liever, deel}).  `deel` is wat het
## bordje na het goede antwoord laat zien: "½", "¼" of "over" (het deksel gaat
## eraf).
static func maak(n_gasten: int, band: int, dag: int, nr := 0) -> Dictionary:
	var n := clampi(n_gasten, 1, 8)
	var b := clampi(band, 3, 5)
	var beurt := maxi(0, nr)
	var rnd := Sommen.Prng.new(ZAAD + dag * 31 + n * 7 + b + beurt * 977)
	var uit: Dictionary
	match b:
		3:
			uit = _groep3(n, dag, rnd, beurt)
		4:
			uit = _groep4(n, dag, rnd, beurt)
		_:
			uit = _groep5(n, dag, rnd, beurt)
	uit["nr"] = beurt
	return uit

## One ten off for a card: `goed` + 10 or − 10, from the seed (only ONE of them
## per card); the other side when this one would leave the strip (1 … 99).
static func _tien(rnd: Sommen.Prng, goed: int) -> int:
	var op := rnd.volgende() < 0.5
	if goed - 10 < 1:
		op = true
	elif goed + 10 > MAX_STROOK:
		op = false
	return goed + (10 if op else -10)

static func _groep3(n: int, dag: int, rnd: Sommen.Prng, nr := 0) -> Dictionary:
	var s := _schaal(n, rnd, 4, 18, 2, 0, dag, 3, nr)
	var t := int(s["t"])
	@warning_ignore("integer_division")
	var h := t / 2
	var k0 := _kaart(T_HELFT, "helft van %d =" % t, h,
		_liever(h, [h + 1, h - 1, t, h + 2]), HALF)
	return _beurt("helft3", 3, n, dag, s, [k0])

static func _groep4(n: int, dag: int, rnd: Sommen.Prng, nr := 0) -> Dictionary:
	if rnd.volgende() < 0.5:
		# twee kaarten: de helft, dan de helft van de rest (= een kwart)
		var s := _schaal(n, rnd, 20, 100, 4, 0, dag, 4, nr)
		var t := int(s["t"])
		@warning_ignore("integer_division")
		var h := t / 2
		@warning_ignore("integer_division")
		var q := h / 2
		var k1 := _kaart(T_HELFT, "%d : 2 =" % t, h,
			_liever(h, [cijferhelft(t), _tien(rnd, h), half_tien_op(t), eenheden_heel(t), t]), HALF)
		var k2 := _kaart(T_REST_HELFT, "%d : 2 =" % h, q,
			_liever(q, [cijferhelft(h), h, _tien(rnd, q), half_tien_op(h), eenheden_heel(h)]), KWART)
		return _beurt("kwart", 4, n, dag, s, [k1, k2])
	# één kaart: T ≡ 2 (mod 4), dus de helft is oneven (70 → 35, 38 → 19)
	var s2 := _schaal(n, rnd, 22, 98, 4, 2, dag, 4, nr)
	var t2 := int(s2["t"])
	@warning_ignore("integer_division")
	var h2 := t2 / 2
	var k3 := _kaart(T_HELFT, "%d : 2 =" % t2, h2,
		_liever(h2, [cijferhelft(t2), _tien(rnd, h2), half_tien_op(t2), eenheden_heel(t2), t2]), HALF)
	return _beurt("helft", 4, n, dag, s2, [k3])

static func _groep5(n: int, dag: int, rnd: Sommen.Prng, nr := 0) -> Dictionary:
	var s := _schaal(n, rnd, 40, 100, 4, 0, dag, 5, nr)
	var t := int(s["t"])
	@warning_ignore("integer_division")
	var h := t / 2
	@warning_ignore("integer_division")
	var q := t / 4
	var k1 := _kaart(T_KWART, "%d : 4 =" % t, q,
		_liever(q, [h, _tien(rnd, q), q - 5, q + 5]), KWART)
	# card 2: a quarter went to its plate, how many stay?  T − ¼ = ¾ of the
	# tray: never card 1's answer and never a number of its own sum line
	var a := t - q
	var k2 := _kaart(T_OVER, "%d − %d =" % [t, q], a,
		_liever(a, [q, h, _tien(rnd, a), t]), "over")
	return _beurt("kwart5", 5, n, dag, s, [k1, k2])

## T = k·N + r tussen `laag` en `hoog`: k zo dat k·N in het bereik valt, r de
## kleinste 0 … mod − 1 die T ≡ `rest` (mod `mod`) maakt.
##
## Golf3-fix (bevinding 3, variatie): T walks a day cycle over EVERY allowed
## value (stride coprime with their count, offset by N and band), so no tray
## comes back more than ⌈60 / count⌉ times in 60 days at one N; then
## k = T div N and r = T mod N (T = k·N + r, r < N).  `rnd` is kept in the
## signature: the band-4 choice of kind before it still draws from it.
static func _schaal(n: int, _rnd: Sommen.Prng, laag: int, hoog: int, mod: int,
		rest: int, dag: int = 0, band: int = 4, nr: int = 0) -> Dictionary:
	var waarden: Array[int] = []
	for v in range(laag, hoog + 1):
		if posmod(v, mod) == posmod(rest, mod):
			waarden.append(v)
	var aantal_w := waarden.size()
	var stap := 1
	for p in [7, 11, 13, 17, 19, 23]:
		if _ggd(p, aantal_w) == 1:
			stap = p
			break
	# a second turn on one day (`nr` 1, 2, …) walks on by three trays
	var t := waarden[posmod(dag * stap + n * 5 + band + nr * 3, aantal_w)]
	@warning_ignore("integer_division")
	var k := t / n
	return {"t": t, "k": k, "r": t - k * n}

static func _ggd(a: int, b: int) -> int:
	while b != 0:
		var c := a % b
		a = b
		b = c
	return absi(a)

static func _kaart(regel: String, som: String, goed: int, liever: Array,
		deel: String) -> Dictionary:
	return {"regel": regel, "som": som, "goed": goed, "liever": liever, "deel": deel}

static func _beurt(soort: String, band: int, n: int, dag: int, s: Dictionary,
		kaarten: Array) -> Dictionary:
	var t := int(s["t"])
	@warning_ignore("integer_division")
	var h := t / 2
	@warning_ignore("integer_division")
	var q := t / 4 if t % 4 == 0 else 0
	return {"soort": soort, "band": band, "n": n, "dag": dag, "totaal": t,
		"k": int(s["k"]), "r": int(s["r"]), "helft": h, "kwart": q,
		"over": t - h - q if q > 0 else t - h, "kaarten": kaarten}

## De vergissing "het halve tiental naar boven": 70 → 40, 76 → 43 (bij een even
## tiental is dat gewoon de helft, en valt hij weg).
static func half_tien_op(x: int) -> int:
	@warning_ignore("integer_division")
	var tien := ((x / 10) + 1) / 2
	@warning_ignore("integer_division")
	var een := (x % 10) / 2
	return tien * 10 + een

## De vergissing "de eenheden niet gehalveerd": 48 → 28, 76 → 36.
static func eenheden_heel(x: int) -> int:
	@warning_ignore("integer_division")
	return ((x / 10) / 2) * 10 + x % 10

## De vergissing "elk cijfer apart halveren": 70 → 30 (3 + 0), 36 → 13, 38 → 14.
static func cijferhelft(x: int) -> int:
	@warning_ignore("integer_division")
	var tien := (x / 10) / 2
	@warning_ignore("integer_division")
	var een := (x % 10) / 2
	return tien * 10 + een

## The strip holds two digits: a slip above this is never shown.
const MAX_STROOK := 99

## Afleiders: anders dan het goede antwoord, 1 … 99, geen dubbele, in de
## volgorde van de vergissingen — en hooguit ÉÉN van goed − 10 en goed + 10
## (met allebei is het antwoord de middelste van drie met hetzelfde eindcijfer,
## review 2026-12-13).  Dan één, twee, … ernaast tot er aan elke kant drie zijn:
## `spreid` trekt de plek van het antwoord uit het zaad en neemt de afleiders
## per kant, zo hoeft het nooit de ±10-buren erbij te halen.
static func _liever(goed: int, kandidaten: Array) -> Array:
	var uit: Array = []
	var tien := 0
	for k in kandidaten:
		var n := int(k)
		if n <= 0 or n > MAX_STROOK or n == goed or uit.has(n):
			continue
		if absi(n - goed) == 10:
			if tien != 0 and tien != n - goed:
				continue
			tien = n - goed
		uit.append(n)
	for d in range(1, 10):
		for n in [goed - d, goed + d]:
			if n > 0 and n <= MAX_STROOK and not uit.has(n) and _aan_kant(uit, goed, n) < 3:
				uit.append(n)
	return uit

## How many of `lijst` lie on the same side of `goed` as `n`.
static func _aan_kant(lijst: Array, goed: int, n: int) -> int:
	var tel := 0
	for x in lijst:
		if (int(x) < goed) == (n < goed):
			tel += 1
	return tel

static func _tot(rnd: Sommen.Prng, n: int) -> int:
	return mini(int(floor(rnd.volgende() * n)), n - 1)

# ------------------------------------------------------------ in de wereld

## Hoeveel kaarten de beurt heeft (1 of 2).
static func aantal(b: Dictionary) -> int:
	return (b.get("kaarten", []) as Array).size()

## Kaart `i` (0 of 1) van de beurt.
static func kaart(b: Dictionary, i: int) -> Dictionary:
	var k: Array = b.get("kaarten", [])
	return k[clampi(i, 0, k.size() - 1)] if not k.is_empty() else {}

## De zin zoals de kaart hem laat zien: het pictogram ervoor.
static func zin(regel: String) -> String:
	return "%s %s" % [ICOON, regel]

## True when `antwoord` is the answer of card `i`.
static func keur(b: Dictionary, i: int, antwoord: int) -> bool:
	return int(kaart(b, i).get("goed", -1)) == antwoord

## Pannenkoeken in stapels van tien en de losse: 36 → {tien 3, los 6}.  Zo is
## elk getal op de plaat te tellen (een stapel = tien, zoals de koekjes in
## rijen van tien).
static func stapels(getal: int) -> Dictionary:
	var a := maxi(0, getal)
	@warning_ignore("integer_division")
	return {"tien": a / 10, "los": a % 10}

## Wat er op de bakplaat en de bordjes ligt na `stap` goede antwoorden (0 = de
## eerste vraag staat open).  {plaat, deksel, borden: [{deel, n}]}.  De
## uitkomst van een kaart ligt er pas NA het goede antwoord; bij `kwart5`
## liggen na de eerste kaart ½ en ¼ op hun bordje en de rest onder het deksel
## tot de tweede kaart goed is.
static func toestand(b: Dictionary, stap: int) -> Dictionary:
	var t := int(b.get("totaal", 0))
	var h := int(b.get("helft", 0))
	var q := int(b.get("kwart", 0))
	var borden: Array = []
	var plaat := t
	var deksel := false
	match str(b.get("soort", "")):
		"helft3", "helft":
			if stap >= 1:
				borden.append({"deel": HALF, "n": h})
				plaat = t - h
		"kwart":
			if stap >= 1:
				borden.append({"deel": HALF, "n": h})
				plaat = t - h
			if stap >= 2:
				borden.append({"deel": KWART, "n": q})
				plaat = t - h - q
		"kwart5":
			if stap >= 1:
				borden.append({"deel": KWART, "n": q})
				plaat = t - q
				deksel = stap < 2
	return {"plaat": plaat, "deksel": deksel, "borden": borden}

## Hoeveel pannenkoeken er in totaal liggen (plaat + bordjes): altijd T.
static func op_tafel(p: Dictionary) -> int:
	var n := int(p.get("plaat", 0))
	for bord in p.get("borden", []):
		n += int(bord.get("n", 0))
	return n
