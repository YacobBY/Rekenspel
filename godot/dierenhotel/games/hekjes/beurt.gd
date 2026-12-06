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
## Eén schaalregel (HOTEL.md §3): a = N + 0 … 2 (de dag kiest, net als de rijen
## van `koekjes`), b = 3 (groep 4) of 4 (groep 5).  De omtrek is dan
## 2·N + r: T = k·N + r met k = 2.
##
##   groep 3  (alleen nog als vloer voor `Proef.groep3()`) een strook 1 × a,
##            a = 2 … 6: rondom tellen, 6 … 14 hekjes
##   groep 4  a × 3, de tegels te zien en te tellen: 7 × 3 → 20 hekjes
##            (afleiders 10 = a + b, 24 = de hoeken dubbel, 21 = de oppervlakte)
##   groep 5  a × 4, de tegels onder stro, alleen de zijden als getal: 8 × 4 →
##            24 hekjes (afleiders 12, 28, 32), dan 32 plantjes (afleiders 24 =
##            de omtrek, 12 = a + b, 36 = een rij te veel)

const ZAAD := 61403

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
static func maak(n_gasten: int, band: int, dag: int) -> Dictionary:
	var n := clampi(n_gasten, 1, 8)
	var g := clampi(band, 3, 5)
	var rnd := Sommen.Prng.new(ZAAD + dag * 31 + n_gasten * 7 + band)
	var b := 1 if g == 3 else (3 if g == 4 else 4)
	var a := clampi(n + _tot(rnd, 3), 2, 6 if g == 3 else 8)
	return {"band": g, "a": a, "b": b, "stro": g >= 5, "tweede": g >= 5,
		"omtrek": omtrek(a, b), "opp": a * b,
		"liever_hek": liever_hek(a, b), "liever_plant": liever_plant(a, b)}

static func omtrek(a: int, b: int) -> int:
	return 2 * a + 2 * b

## De bekende fouten bij de omtrek: alleen de lengte en de breedte (a + b), elke
## hoek dubbel (+ 4), de tegels in plaats van de hekjes (a × b), de randtegels
## (− 4), en dan de buren.
static func liever_hek(a: int, b: int) -> Array:
	var t := omtrek(a, b)
	return _liever(t, [a + b, t + 4, a * b, t - 4, t + 2, t - 2])

## De bekende fouten bij de oppervlakte: de omtrek (het hek van net), a + b,
## een rij te veel of te weinig.
static func liever_plant(a: int, b: int) -> Array:
	var t := a * b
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
		var a := clampi(int(tuin["a"]), 1, 8)
		var b := clampi(int(tuin["b"]), 1, 4)
		return {"model": "hekjes_tuin", "params": {"a": a, "b": b,
			"stro": bool(tuin.get("stro", false)), "hek": omtrek(a, b), "plant": a * b,
			"stapel": 0}}
	return {"model": "hekjes_bak", "params": RUST_LEEG.duplicate()}

## De lege bak in rust: 4 × 3 tegels, nog geen hek, de volle stapel.
const RUST_LEEG := {"a": 4, "b": 3, "stro": false, "hek": 0, "plant": 0, "stapel": 4}
