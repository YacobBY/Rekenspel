extends RefCounted
class_name HekjesBeurt
## Hekjes om de aardbeien — de getallen en de zinnen van één beurt (de kas,
## 2026-11-19; ontwerp: docs/SPELLEN-ONDERZOEK-2026-11.md §A4, spec:
## .fanout/specs/godot/games-f-hekjes.md).  Puur en statisch: geen wereld, geen
## ctx, zodat de tests elke groep en elke dag kunnen aflopen zonder dat er een
## beurt loopt.  `core/sommen.gd` is bevroren; dit bestand LEEST alleen
## `Sommen.Prng`, zodat een dag altijd dezelfde bak geeft en herladen dezelfde
## beurt.
##
## Een nieuwe aardbeienbak van a × b grondtegels.  Om de bak moet een hek: één
## hekje per tegelzijde aan de rand, dus de OMTREK 2a + 2b.  Groep 5 vraagt
## daarna hoeveel plantjes erin passen: één per tegel, de OPPERVLAKTE a × b.
##
## De bak komt uit het DAGZAAD (2026-12-11, audit-niveau §0.4: met ≥ 6 gasten
## was het vroeger elke dag `8 × 3` / `8 × 4`): a = 4 … 9, met N alleen als
## ondergrens (a ≥ clamp(N, 4, 7)), dan b = 3 … 6 (groep 5: 4 … 6), altijd
## korter dan a (lang boven, kort links).  De omtrek is 2a + 2b = 2·N + r.
## Een beurt in een oude opslag (zonder `a`/`b` in de stand) wordt met de oude
## regel herbouwd (`maak_oud`), met zijn oude afleiders (R2).
##
##   groep 3  (alleen nog als vloer voor `Proef.groep3()`) een strook 1 × a,
##            a = 2 … 6: rondom tellen, 6 … 14 hekjes
##   groep 4  a × b, b 3 … 6, de tegels te zien en te tellen: 7 × 3 → 20
##            hekjes (afleiders 10 = a + b, 10 en 30 = een tiental vergeten /
##            te veel), 9 × 5 → 28 (afleiders 14, 18, 38)
##   groep 5  a × b, b 4 … 6, de tegels onder stro, alleen de zijden als getal:
##            8 × 5 → 26 hekjes (afleiders 13, 16, 36), dan 40 plantjes
##            (afleiders 26 = de omtrek, 30, 50)

const ZAAD := 61403
## De maten van een nieuwe bak (groep 4 en 5): a langs boven, b links.
const A_MIN := 4
const A_MAX := 9
const B_MIN := 3
const B5_MIN := 4
const B_MAX := 6

## De pictogrammen vóór de zinnen (de kaart zet ze ervoor).  Alle staan in de
## lettertypen (`fonts/tekens.txt`: 🍓 sinds de kas, 🪵 🌱 sinds 2026-11-19).
const ICOON := "🍓"
const ICOON_ZET := "🪵"
const ICOON_GROEI := "🌱"
const ICOON_AF := "✨"
const ICOON_LEKKER := "😋"

const T_HEK := "Hoeveel hekjes moeten eromheen?"       ## 4 woorden, 31 tekens
const T_PLANT := "Hoeveel plantjes passen in de bak?"  ## 6 woorden, 34 tekens
## The second line of both questions: the bed's two sides in numbers, so the
## card says what the child works with (owner, 2026-12-06: "het is niet
## duidelijk wat je precies moet doen in een som").  5 woorden, ≤ 24 tekens.
const T_MAAT := "De bak is %d bij %d tegels"
const T_ZET := "Tel mee met de tuinier"                ## 5 woorden, 22 tekens
const T_GROEI := "Tel de plantjes mee"                 ## 4 woorden, 19 tekens
const T_AF := "Het hek staat!"                         ## 3 woorden, 14 tekens
const T_AF5 := "Het hek en de plantjes staan!"         ## 6 woorden, 29 tekens
const T_LEKKER := "lekker!"
const T_LEEG := "nog geen gasten"
const KNOP := "Hekjes"
const TAAK := "Zet hekjes om de aardbeien"            ## 5 woorden

## Alle zinnen die een kind te zien krijgt, voor de tekstregels van de test.
static func zinnen() -> Array[String]:
	return [T_HEK, T_PLANT, T_ZET, T_GROEI, T_AF, T_AF5, T_LEKKER, T_LEEG, KNOP, TAAK]

## De zinnen die als `regel` op een kaart staan (met het pictogram ervoor).
static func vragen() -> Array[String]:
	return [T_HEK, T_PLANT, T_ZET, T_GROEI, T_AF, T_AF5]

## De bak van vandaag voor `n_gasten` gasten in groep `band` (3, 4, 5).
## Sleutels: band, a, b, stro, tweede, omtrek, opp, liever_hek, liever_plant.
## Hetzelfde n, band en dag geven altijd dezelfde bak.
static func maak(n_gasten: int, band: int, dag: int) -> Dictionary:
	var n := clampi(n_gasten, 1, 8)
	var g := clampi(band, 3, 5)
	if g == 3:
		return maak_oud(n_gasten, band, dag)
	var rnd := Sommen.Prng.new(ZAAD + dag * 31 + n_gasten * 7 + band)
	var lo := clampi(n, A_MIN, A_MAX - 2)
	if g >= 5:
		lo = maxi(lo, B5_MIN + 1)
	var a := lo + _tot(rnd, A_MAX - lo + 1)
	var b_lo := B5_MIN if g >= 5 else B_MIN
	var b := b_lo + _tot(rnd, mini(B_MAX, a - 1) - b_lo + 1)
	return bak_van(a, b, g, dag)

## De bak met vaste zijden (een nieuwe beurt bewaart a en b in zijn stand, en
## zijn dag).  Groep 4 en 5 (fix-ronde 2026-12-13, verify-w2: het goede getal
## stond bijna altijd derde van vier, tussen t − 10 en t + 10): de drie foute
## getallen van `strook_rond`, met het zaad van de bak en de dag — de bekende
## fouten erbij: a + b (alleen lengte en breedte), de hoeken dubbel of eraf
## (t ± 4), een kant mis (t ± 2); bij de plantjes de omtrek, een rij te weinig of
## te veel (t ± b, t ± a).  Onder 20 hekjes in stappen van twee: een hek om een
## bak is altijd even.
static func bak_van(a: int, b: int, band: int, dag: int = 0) -> Dictionary:
	var g := clampi(band, 3, 5)
	var t := omtrek(a, b)
	var hek: Array = liever_hek(a, b)
	var plant: Array = liever_plant(a, b)
	if g >= 4:
		var rnd := Sommen.Prng.new(ZAAD + 5 + dag * 131 + a * 17 + b * 7 + g)
		hek = strook_rond(t, 10 if t >= 20 else 2, 1, 99, rnd, [a + b, t - 4, t - 2],
			[t + 4, t + 2, a * b], [t - 2, t + 2, t - 4, t + 4])
		var p := a * b
		plant = strook_rond(p, 10 if p >= 20 else 1, 1, 99, rnd, [t, p - b, p - a],
			[t, p + b, p + a], [p - b, p + b])
	return {"band": g, "a": a, "b": b, "stro": g >= 5, "tweede": g >= 5,
		"omtrek": t, "opp": a * b, "liever_hek": hek, "liever_plant": plant}

## De regel tot 2026-12-11 (a = N + 0 … 2, b = 3 of 4), met zijn eigen
## afleiders: alleen nog voor een beurt die zonder `a`/`b` in de opslag staat,
## zodat een gemiste vraag daar onveranderd terugkomt (R2).
static func maak_oud(n_gasten: int, band: int, dag: int) -> Dictionary:
	var n := clampi(n_gasten, 1, 8)
	var g := clampi(band, 3, 5)
	var rnd := Sommen.Prng.new(ZAAD + dag * 31 + n_gasten * 7 + band)
	var b := 1 if g == 3 else (3 if g == 4 else 4)
	var a := clampi(n + _tot(rnd, 3), 2, 6 if g == 3 else 8)
	var t := omtrek(a, b)
	return {"band": g, "a": a, "b": b, "stro": g >= 5, "tweede": g >= 5,
		"omtrek": t, "opp": a * b,
		"liever_hek": _liever(t, [a + b, t + 4, a * b, t - 4, t + 2, t - 2]),
		"liever_plant": _liever(a * b, [t, a + b, a * b + b, a * b - b, a * b + a, a * b - a])}

static func omtrek(a: int, b: int) -> int:
	return 2 * a + 2 * b

## De bekende fouten bij de omtrek: alleen de lengte en de breedte (a + b),
## en vanaf 20 het tiental vergeten of één te veel bij het optellen (t ∓ 10:
## dan delen twee van de drie het eenhedencijfer, audit §0.1).  Daaronder:
## elke hoek dubbel (+ 4), de tegels in plaats van de hekjes (a × b), de
## randtegels (− 4), en dan de buren.
static func liever_hek(a: int, b: int) -> Array:
	var t := omtrek(a, b)
	if t >= 20:
		return _liever(t, [a + b, t - 10, t + 10, t + 4, a * b, t - 4, t + 2, t - 2])
	return _liever(t, [a + b, t + 4, a * b, t - 4, t + 2, t - 2])

## De bekende fouten bij de oppervlakte: de omtrek (het hek van net), vanaf 20
## een tiental mis in de tafel (t ∓ 10), daaronder a + b en een rij te veel
## of te weinig.
static func liever_plant(a: int, b: int) -> Array:
	var t := a * b
	if t >= 20:
		return _liever(t, [omtrek(a, b), t - 10, t + 10, t + b, t - b, a + b])
	return _liever(t, [omtrek(a, b), a + b, t + b, t - b, t + a, t - a])

## Afleiders: anders dan het goede antwoord, groter dan nul, geen dubbele, drie.
static func _liever(goed: int, kandidaten: Array) -> Array:
	var uit: Array = []
	for k in kandidaten:
		var n := int(k)
		if n > 0 and n != goed and not uit.has(n) and uit.size() < 3:
			uit.append(n)
	var extra := goed + 1
	while uit.size() < 3:
		if extra != goed and not uit.has(extra):
			uit.append(extra)
		extra += 1
	return uit

## Drie foute getallen voor een strook die alleen de som beantwoordt (fix-ronde
## 2026-12-13; dezelfde hulp als in `koekjes/beurt.gd`).  Het zaad van de beurt (`rnd`) kiest:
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

static func _tot(rnd: Sommen.Prng, n: int) -> int:
	return mini(int(floor(rnd.volgende() * n)), n - 1)

# ------------------------------------------------------------ de rand

## Hekje `k` (0 … 2a + 2b − 1) van de rand, als twee hoekpunten in
## tegel-eenheden op de plattegrond: u langs a (0 … a, links naar rechts), v
## langs b (0 … b, boven naar onder).  Met de klok mee, linksboven beginnend:
## de bovenkant, de rechterkant, de onderkant terug, de linkerkant omhoog.  Het
## voxelmodel en de grote plattegrond lezen allebei deze ene volgorde, dus het
## hek groeit in de wereld en op het bord op dezelfde plek.
static func zijde(k: int, a: int, b: int) -> Array[Vector2i]:
	var i := posmod(k, maxi(1, omtrek(a, b)))
	if i < a:
		return [Vector2i(i, 0), Vector2i(i + 1, 0)]
	i -= a
	if i < b:
		return [Vector2i(a, i), Vector2i(a, i + 1)]
	i -= b
	if i < a:
		return [Vector2i(a - i, b), Vector2i(a - i - 1, b)]
	i -= a
	return [Vector2i(0, b - i), Vector2i(0, b - i - 1)]

## Tegel `t` (0 … a·b − 1) in groeivolgorde: kolom na kolom (u), in een kolom
## van boven naar onder (v) — zo groeit er per stap een hele kolom van b
## plantjes en telt de kaart in sprongen van b.
static func tegel(t: int, b: int) -> Vector2i:
	@warning_ignore("integer_division")
	return Vector2i(t / maxi(1, b), t % maxi(1, b))

## Hoeveel hekjes er nog op de stapel liggen, als lagen (0 … 4): een volle
## stapel zolang er niets staat, leeg als het hek rond is.  Geen getal: de
## stapel verklapt het antwoord niet.
static func stapel(om: int, gezet: int) -> int:
	if om <= 0 or gezet >= om:
		return 0
	return clampi(int(ceil(4.0 * float(om - gezet) / float(om))), 1, 4)

# ------------------------------------------------------------ in rust

## De rustende bak als er niemand speelt (`definitie().rust_nu`): de tuin van de
## laatste AFGEMAAKTE beurt (het hek rond, op elke tegel een plantje) — zo
## blijven het hek en de aardbeien staan (ontwerp §A4) — en anders een lege bak
## van 4 × 3 met de stapel hekjes ernaast.  `s` is `State.s`; alleen gelezen.
## Een tuin komt pas in de opslag na het laatste goede antwoord (R2).
static func rust_stand(s: Dictionary) -> Dictionary:
	var spel = s.get("spel", {})
	var lade = spel.get("hekjes", {}) if spel is Dictionary else {}
	var tuin = lade.get("tuin", null) if lade is Dictionary else null
	if tuin is Dictionary and int(tuin.get("a", 0)) > 0 and int(tuin.get("b", 0)) > 0:
		var a := clampi(int(tuin["a"]), 1, A_MAX)
		var b := clampi(int(tuin["b"]), 1, B_MAX)
		return {"model": "hekjes_tuin", "params": {"a": a, "b": b,
			"stro": bool(tuin.get("stro", false)), "hek": omtrek(a, b), "plant": a * b,
			"stapel": 0}}
	return {"model": "hekjes_bak", "params": RUST_LEEG.duplicate()}

## De lege bak in rust: 4 × 3 tegels, nog geen hek, de volle stapel.
const RUST_LEEG := {"a": 4, "b": 3, "stro": false, "hek": 0, "plant": 0, "stapel": 4}
