extends RefCounted
class_name BouwplanBeurt
## Het bouwplan — de getallen en de zinnen van één beurt (de speelzaal,
## 2026-12-11; onderzoek: MINIGAMES-RESEARCH.md §1 #5, spec:
## .fanout/specs/godot/games-g-bouwplan.md).  Puur en statisch: geen wereld,
## geen ctx, zodat de tests elke groep en elke dag kunnen aflopen zonder dat er
## een beurt loopt.  `core/sommen.gd` is bevroren; dit bestand LEEST alleen
## `Sommen.Prng`, zodat een dag altijd hetzelfde plan geeft en herladen
## dezelfde beurt.
##
## Een bouwtekening hangt aan de wand: een rij tegels met op elke tegel een
## hoogtegetal (hoe hoog de toren op die plek wordt).  Naast de tekening staat
## een dichte bouwkist.  Hoeveel blokjes zijn er nodig?  Pas na het goede
## antwoord gaat de kist open en groeit het kasteel, blokje voor blokje.
##
## Eén schaalregel (HOTEL.md §3): s = N + 0 … 2 torens van k (de dag kiest,
## zoals de rijen van `koekjes` en de bak van `hekjes`), plus één rest-toren
## van r < k: T = k·s + r = k·N + r'.
##
##   groep 3  (alleen als vloer voor `Proef.groep3()`) 2 … 4 torens van 2 of 3
##            en een rest: 2 + 2 + 2 + 1 = 7, hooguit 14
##   groep 4  3 … 9 torens van 4 … 9 en een rest-toren: 5 × 7 + 4 = 39, ≤ 100
##            (afleiders 35 = de rest vergeten, 42 = elke toren even hoog als
##            de hoogste, 46 = een toren te veel)
##   groep 5  een dicht blok in lagen, de binnenste blokjes niet te zien:
##            3 bij 4, 5 lagen hoog → 60 (afleiders 36 = alleen wat je ziet,
##            48 = een laag te weinig, 17 = de lagen erbij opgeteld), ≤ 100

const ZAAD := 52817
## Het hoogste antwoord (en de hoogste afleider): eind groep 4 / groep 5 tot 100.
const GRENS := 100

## De pictogrammen vóór de zinnen (de kaart zet ze ervoor).  Alle staan al in
## de lettertypen (`fonts/tekens.txt`: 🧱 📦 ✨ 🎉 🛏).
const ICOON := "🧱"
const ICOON_TEL := "📦"
const ICOON_AF := "✨"
const ICOON_MOOI := "🎉"

const T_VRAAG := "Hoeveel blokjes zijn er nodig?"         ## 5 woorden, 30 tekens
const T_BLOK := "Hoeveel blokjes zitten in het blok?"     ## 6 woorden, 35 tekens
## De tweede regel: de getallen van de som in de volgorde van de som (HOTEL.md
## §9 "Wat moet ik doen?").
## "één van 4" las als "één van de vier" (review golf3): de rest-toren heet
## voluit "1 toren van 4".  Hooguit 7 woorden, 29 tekens.
const T_RIJ := "%d torens van %d, 1 toren van %d"
const T_LAGEN := "%d bij %d, %d lagen hoog"
const T_TEL := "Tel mee met de bouwer"                    ## 5 woorden, 21 tekens
const T_AF := "Het kasteel staat!"                        ## 3 woorden, 18 tekens
const T_MOOI := "wat een kasteel!"
const T_LEEG := "nog geen gasten"
const KNOP := "Bouwen"
const TAAK := "Bouw het blokkenkasteel"                   ## 3 woorden

## Alle zinnen die een kind te zien krijgt, voor de tekstregels van de test.
static func zinnen() -> Array[String]:
	return [T_VRAAG, T_BLOK, T_TEL, T_AF, T_MOOI, T_LEEG, KNOP, TAAK,
		T_RIJ % [9, 9, 8], T_LAGEN % [4, 6, 8]]

## De zinnen die als `regel` op een kaart staan (met het pictogram ervoor).
static func vragen() -> Array[String]:
	return [T_VRAAG, T_BLOK, T_TEL, T_AF]

## Het plan van vandaag voor `n_gasten` gasten in groep `band` (3, 4, 5), de
## `nr`-de beurt van die dag (review golf3: wie twee keer op één dag bouwt, kreeg
## dezelfde som — en het kasteel van de eerste stond met het antwoord nog in de
## zaal).  Sleutels:
##   band, soort ("rij" of "blok"), totaal, liever (drie afleiders), som (de
##   somregel op de kaart), maat (de tweede regel), vraag (de kaartzin);
##   rij:  s (torens van k), k, r (de rest-toren), rest_op (waar die staat),
##         hoogtes (s + 1 hoogtegetallen, van links naar rechts);
##   blok: a (rijen), b (kolommen), h (lagen), hoogtes (a·b keer h, rij na rij),
##         zichtbaar (wat je van het blok ziet), verborgen (wat erbinnen zit).
static func maak(n_gasten: int, band: int, dag: int, nr := 0) -> Dictionary:
	var n := clampi(n_gasten, 1, 8)
	var g := clampi(band, 3, 5)
	# the seed takes the CLAMPED N (verify golf3: 0 and 1, 9 and 8 gave two plans
	# for one N); `nr` 0 keeps every plan of before
	var rnd := Sommen.Prng.new(ZAAD + dag * 31 + n * 7 + band + nr * 1009)
	if g >= 5:
		return _blok(n, rnd)
	return _rij(n, g, rnd)

## Groep 3 en 4: s torens van k en één rest-toren van r (1 … k − 1).
static func _rij(n: int, g: int, rnd: Sommen.Prng) -> Dictionary:
	var s: int
	var k: int
	if g == 3:
		s = clampi(n + _tot(rnd, 2), 2, 4)
		k = 2 + _tot(rnd, 2)
	else:
		s = clampi(n + _tot(rnd, 3), 3, 9)
		k = 4 + _tot(rnd, 6)
	var r := 1 + _tot(rnd, k - 1)
	@warning_ignore("integer_division")
	k = mini(k, (GRENS - r) / s)
	r = mini(r, k - 1)
	var rest_op := _tot(rnd, s + 1)
	var hoogtes: Array[int] = []
	for i in s + 1:
		hoogtes.append(r if i == rest_op else k)
	var t := s * k + r
	return {"band": g, "soort": "rij", "s": s, "k": k, "r": r, "rest_op": rest_op,
		"hoogtes": hoogtes, "a": 0, "b": 0, "h": 0, "totaal": t,
		"zichtbaar": t, "verborgen": 0, "liever": liever_rij(s, k, r),
		"som": som_rij(g, s, k, r), "maat": T_RIJ % [s, k, r], "vraag": T_VRAAG}

## De lagen-blokken van groep 5: a rijen bij b kolommen (a ≤ b), h lagen.
## Minstens 24 en hooguit 100 blokjes; a ≥ 2, b ≥ 3, h ≥ 2, zodat er altijd
## blokjes binnenin zitten die je niet ziet.
static func blokken(h: int) -> Array:
	var uit: Array = []
	for a in range(2, 5):
		for b in range(maxi(a, 3), 7):
			var t := a * b * h
			if t >= 24 and t <= GRENS:
				uit.append(Vector2i(a, b))
	return uit

static func _blok(n: int, rnd: Sommen.Prng) -> Dictionary:
	# in play groep 5 starts at 7 guests (`Sommen.band_van_n`): 7 → 4 or 5
	# layers, 8 → 5 or 6, so 3 × 4 × 5 does come up
	var h := clampi(n - 3 + _tot(rnd, 2), 2, 6)
	var lijst := blokken(h)
	var ab: Vector2i = lijst[_tot(rnd, lijst.size())]
	var a := ab.x
	var b := ab.y
	var hoogtes: Array[int] = []
	for i in a * b:
		hoogtes.append(h)
	var t := a * b * h
	return {"band": 5, "soort": "blok", "s": 0, "k": a * b, "r": 0, "rest_op": -1,
		"hoogtes": hoogtes, "a": a, "b": b, "h": h, "totaal": t,
		"zichtbaar": zichtbaar(a, b, h), "verborgen": t - zichtbaar(a, b, h),
		"liever": liever_blok(a, b, h), "som": "%d × %d × %d =" % [a, b, h],
		"maat": T_LAGEN % [a, b, h], "vraag": T_BLOK}

## De somregel op de kaart, in de volgorde van de zin erboven.  Groep 3 kent
## nog geen ×: daar staat de som uitgeschreven (2 + 2 + 2 + 1 =).
static func som_rij(g: int, s: int, k: int, r: int) -> String:
	if g <= 3:
		var delen: Array[String] = []
		for i in s:
			delen.append(str(k))
		delen.append(str(r))
		return " + ".join(delen) + " ="
	return "%d × %d + %d =" % [s, k, r]

## Wat je van een dicht blok a × b × h ziet, schuin van boven (de bovenkant en
## twee zijkanten): alles behalve het binnenste blok (a − 1)(b − 1)(h − 1).
static func zichtbaar(a: int, b: int, h: int) -> int:
	return a * b * h - maxi(0, a - 1) * maxi(0, b - 1) * maxi(0, h - 1)

## De bekende fouten bij het plan: de rest-toren vergeten (s·k), alle torens
## even hoog als de hoogste ((s + 1)·k), een toren te veel of te weinig (± k),
## een tiental mis (± 10).
static func liever_rij(s: int, k: int, r: int) -> Array:
	var t := s * k + r
	return _liever(t, [s * k, (s + 1) * k, t + k, t - k, t + 10, t - 10])

## De bekende fouten bij het blok: alleen de blokjes die je ziet, een laag te
## weinig, de lagen erbij opgeteld in plaats van keer (a·b + h), een laag te
## veel, alle maten opgeteld.
static func liever_blok(a: int, b: int, h: int) -> Array:
	var t := a * b * h
	return _liever(t, [zichtbaar(a, b, h), a * b * (h - 1), a * b + h,
		a * b * (h + 1), a + b + h, t + 10, t - 10])

## Afleiders: anders dan het goede antwoord, 1 … GRENS, geen dubbele, drie.
static func _liever(goed: int, kandidaten: Array) -> Array:
	var uit: Array = []
	for k in kandidaten:
		var n := int(k)
		if n > 0 and n <= GRENS and n != goed and not uit.has(n) and uit.size() < 3:
			uit.append(n)
	var stap := 1
	while uit.size() < 3:
		for v in [goed + stap, goed - stap]:
			if v > 0 and v <= GRENS and not uit.has(v) and uit.size() < 3:
				uit.append(v)
		stap += 1
	return uit

static func _tot(rnd: Sommen.Prng, n: int) -> int:
	if n <= 1:
		return 0
	return mini(int(floor(rnd.volgende() * n)), n - 1)

# ------------------------------------------------------------ het bouwen

## De blokjes in bouwvolgorde, als (kolom, laag, rij): toren na toren van
## links naar rechts, in een toren van onder naar boven (rij); blok: laag na
## laag van onder naar boven, in een laag rij na rij.  Het kasteel in de wereld
## en de grote tekening lezen allebei deze ene volgorde, dus het groeit op beide
## plekken op dezelfde plek.  Er zijn er precies `totaal`.
static func blokjes(p: Dictionary) -> Array[Vector3i]:
	var uit: Array[Vector3i] = []
	if str(p.get("soort", "rij")) == "blok":
		for laag in int(p["h"]):
			for rij in int(p["a"]):
				for kol in int(p["b"]):
					uit.append(Vector3i(kol, laag, rij))
		return uit
	var hoogtes: Array = p.get("hoogtes", [])
	for kol in hoogtes.size():
		for laag in int(hoogtes[kol]):
			uit.append(Vector3i(kol, laag, 0))
	return uit

## Tot zoveel blokjes groeit het kasteel blokje voor blokje (spec §3 stap 4).
const PER_STUK_MAX := 30

## Hoeveel blokjes er na elke tik van het bouwen staan, oplopend tot `totaal`.
## Een klein kasteel (≤ 30) blokje voor blokje: 1, 2, 3 ….  Een groter per hele
## toren (rij) of per hele laag (blok), zodat het vakje de tafel telt die
## gebouwd wordt — 7, 14, 21, 25, … of 12, 24, 36 … (review golf3: het telde in
## tweeën, 2, 4, 6, en de commentaar beloofde torens).
static func stappen(p: Dictionary) -> Array[int]:
	var uit: Array[int] = []
	var lijst := blokjes(p)
	var t := lijst.size()
	if t <= PER_STUK_MAX:
		for i in t:
			uit.append(i + 1)
		return uit
	var stuk := 0
	if str(p.get("soort", "rij")) == "blok":
		stuk = maxi(1, int(p.get("a", 1)) * int(p.get("b", 1)))
		var g := 0
		while g < t:
			g = mini(t, g + stuk)
			uit.append(g)
		return uit
	var g2 := 0
	for h in p.get("hoogtes", []):
		g2 += int(h)
		if int(h) > 0:
			uit.append(mini(g2, t))
	if uit.is_empty() or uit.back() != t:
		uit.append(t)
	return uit

## Hoe vol de dichte bouwkist is, in lagen (0 … 4): vol zolang er niets
## gebouwd is, leeg als het kasteel staat.  Geen getal: de kist verklapt het
## antwoord niet.
static func kist(totaal: int, gebouwd: int) -> int:
	if totaal <= 0 or gebouwd >= totaal:
		return 0
	return clampi(int(ceil(4.0 * float(totaal - gebouwd) / float(totaal))), 1, 4)
