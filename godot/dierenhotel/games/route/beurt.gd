extends RefCounted
class_name RouteBeurt
## De bezorgroute — de getallen en de zinnen van één beurt (de postkamer, golf 3,
## 2026-12-11; onderzoek: MINIGAMES-RESEARCH.md §3 "Bello's schatkaart", als de
## route van de postkar; spec: .fanout/specs/godot/games-g-route.md).  Puur en
## statisch: geen wereld, geen ctx.  `core/sommen.gd` is bevroren; dit bestand
## LEEST alleen `Sommen.Prng` en `Sommen.Lcg31`, zodat een dag altijd dezelfde
## route geeft en herladen dezelfde beurt.
##
## Een tegelvloer van BREED × HOOG tegels (u naar rechts, v naar beneden op de
## plattegrond).  De postkar staat op een starttegel.  De route is een STUK van
## twee of drie pijlkaarten (een richting en een aantal stappen), k keer achter
## elkaar.  Alleen relatieve pijlen: geen letter-cijfercoördinaten (SLO: groep 7).
##
##   groep 3  (alleen nog als vloer voor `Proef.groep3()`) k = 1: twee pijlen,
##            "2 + 3" stappen
##   groep 4  k = 2 … 4 keer een stuk van twee pijlen, UITGESCHREVEN als losse
##            kaarten (2 ▸ 1 ▴ 2 ▸ 1 ▴ 2 ▸ 1 ▴): waar komt de kar uit, en hoeveel
##            stappen zijn het samen: 3 × 3 = 9 (een stuk is 2 + 1 = 3 stappen;
##            geen haakjes, die komen pas in groep 6 — review 2026-12-11)
##   groep 5  één LUSKAART k = 3 … 5 × (twee of drie pijlen), de derde pijl gaat
##            een stukje terug: 4 × (3 ▸ 2 ▴) → eindtegel, 4 × 5 = 20 stappen;
##            4 × (3 ▸ 2 ▴ 1 ◂) → 4 × 6 = 24 stappen, maar maar 8 tegels opzij
##
## Schaalregel (HOTEL.md §3): het aantal keer k groeit met N (k = 2 + (N − 1) / 3
## + 0 … 1, groep 5 één hoger), de stappen T = k · p (p = de stappen van één stuk).

const ZAAD := 73517
## How many wrong marks lie further from the start than the goal, as drawn per
## turn (`maak`): 0 one time in seven.
const VERDER := [0, 1, 1, 2, 2, 3, 3]
const BREED := 13       ## tegels op een rij (u 0 … 12)
const HOOG := 9         ## rijen (v 0 … 8)

## De vier richtingen, als vector op de plattegrond (v naar beneden).
const RICHTING := {"rechts": Vector2i(1, 0), "links": Vector2i(-1, 0),
	"op": Vector2i(0, -1), "neer": Vector2i(0, 1)}
const TEGEN := {"rechts": "links", "links": "rechts", "op": "neer", "neer": "op"}

## De vier merktekens op de tegels waar de kar kan uitkomen, in de volgorde van
## de knoppen (positie i op de strook = merk i op de vloer).  Alle in
## `fonts/tekens.txt`: ⭐ 2B50, 🌸 1F338, 🎈 1F388, 🍉 1F349.
const MERKEN := [
	{"id": "ster", "icoon": "⭐", "tekst": "Ster"},
	{"id": "bloem", "icoon": "🌸", "tekst": "Bloem"},
	{"id": "ballon", "icoon": "🎈", "tekst": "Ballon"},
	{"id": "meloen", "icoon": "🍉", "tekst": "Meloen"},
]

## De pictogrammen vóór de zinnen (de kaart zet ze ervoor): 📬 1F4EC, 📮 1F4EE,
## 📦 1F4E6, ✨ 2728, 🗺 1F5FA — alle al in de lettertypen.
const ICOON := "📬"
const ICOON_STAP := "📮"
const ICOON_RIJ := "📦"
const ICOON_AF := "✨"
const ICOON_KNOP := "🗺"

const T_WAAR := "Waar komt de postkar uit?"            ## 5 woorden, 25 tekens
## Gevraagd als de kar al gereden heeft en stilstaat: verleden tijd, en "samen"
## (alle stappen, ook terug) — "hoe ver van de start" was een tweede lezing.
const T_STAP := "Hoeveel stappen reed de kar samen?"   ## 6 woorden, 34 tekens
const T_RIJ := "Kijk, de kar rijdt de route"           ## 6 woorden, 27 tekens
const T_TEL := "Tel de stappen mee"                    ## 4 woorden, 18 tekens
const T_AF := "De post is bezorgd!"                    ## 4 woorden, 19 tekens
const T_LEEG := "nog geen gasten"
const KNOP := "Route"
const TAAK := "Rij de postkar langs de route"          ## 6 woorden

## Alle zinnen die een kind te zien krijgt, voor de tekstregels van de test.
static func zinnen() -> Array[String]:
	var uit: Array[String] = [T_WAAR, T_STAP, T_RIJ, T_TEL, T_AF, T_LEEG, KNOP, TAAK]
	for m in MERKEN:
		uit.append(str(m["tekst"]))
	return uit

## De zinnen die als `regel` op een kaart staan (met het pictogram ervoor).
static func vragen() -> Array[String]:
	return [T_WAAR, T_STAP, T_RIJ, T_TEL, T_AF]

## De route van vandaag voor `n_gasten` gasten in groep `band` (3, 4, 5); `nr` is
## de hoeveelste beurt van de dag (`ctx.data()["beurt_nr"]`, opgehoogd na een
## AFGERONDE beurt): een tweede beurt op één dag rijdt een andere route.
## Sleutels: band, n, dag, k, stuk: [{r, n}], lus (één luskaart), start, eind
## (Vector2i), per_stuk (p), stappen (k · p), doelen: [Vector2i × 4] (de
## tegels van de vier merken, in knopvolgorde), goed_i, fout: [Vector2i × 3],
## som (de tweede kaartregel van de stappenvraag), liever (de afleiders), verder
## (hoeveel foute tegels verder van de start liggen dan het doel).
static func maak(n_gasten: int, band: int, dag: int, nr: int = 0) -> Dictionary:
	var n := clampi(n_gasten, 1, 8)
	var g := clampi(band, 3, 5)
	var rnd := Sommen.Prng.new(ZAAD + dag * 7919 + n * 131 + g * 17 + maxi(0, nr) * 1009)
	var k := 1
	if g == 4:
		@warning_ignore("integer_division")
		k = clampi(2 + (n - 1) / 3 + _tot(rnd, 2), 2, 4)
	elif g == 5:
		@warning_ignore("integer_division")
		k = clampi(3 + (n - 1) / 3 + _tot(rnd, 2), 3, 5)
	else:
		_tot(rnd, 2)
	# de richtingen: links/rechts en op/neer, de dag kiest
	var hor := "rechts" if _tot(rnd, 2) == 0 else "links"
	var ver := "op" if _tot(rnd, 2) == 0 else "neer"
	# groep 5: meestal (bij k = 5 altijd) een derde pijl die een stuk terug gaat
	var drie := g == 5 and (k == 5 or _tot(rnd, 3) != 0)
	# de maten binnen de vloer: k·(a − c) + c ≤ BREED − 1, k·b ≤ HOOG − 1
	var a := 1
	var b := 1
	var c := 0
	@warning_ignore("integer_division")
	var bmax := maxi(1, (HOOG - 1) / k) if g >= 4 else 3
	b = 1 + _tot(rnd, mini(bmax, 3 if g < 5 else 2))
	if drie:
		# a 3 … 6, c 1 … a − 1: de kar komt nooit buiten de vloer
		a = 3
		c = 1
		for _i in 12:
			var a2 := 3 + _tot(rnd, 4)
			var c2 := 1 + _tot(rnd, a2 - 1)
			if k * (a2 - c2) + c2 <= BREED - 1:
				a = a2
				c = c2
				break
	else:
		@warning_ignore("integer_division")
		var amax := mini(4, (BREED - 1) / k) if g >= 4 else 4
		a = 1 + _tot(rnd, amax)
		if g >= 4 and a == b:
			# twee gelijke pijlen maken "de assen verwisseld" onzichtbaar
			a = a + 1 if a + 1 <= amax else maxi(1, a - 1)
		if a + b < 3:
			a += 1 if a < amax else 0
			if a + b < 3 and b < bmax:
				b += 1
	# een groep-4/5 stuk begint met de zijstap of met de stap omhoog
	var stuk: Array = []
	var eerst_ver := g >= 4 and not drie and _tot(rnd, 3) == 0
	if eerst_ver:
		stuk = [{"r": ver, "n": b}, {"r": hor, "n": a}]
	else:
		stuk = [{"r": hor, "n": a}, {"r": ver, "n": b}]
	if drie:
		stuk.append({"r": TEGEN[hor], "n": c})
	var p := 0
	for s in stuk:
		p += int(s["n"])
	# de start: zo dat de hele route op de vloer past, de dag schuift hem op
	var tegels := pad_van(Vector2i.ZERO, stuk, k)
	var lo := Vector2i.ZERO
	var hi := Vector2i.ZERO
	for t in tegels:
		lo = Vector2i(mini(lo.x, t.x), mini(lo.y, t.y))
		hi = Vector2i(maxi(hi.x, t.x), maxi(hi.y, t.y))
	var vrij_u := (BREED - 1) - (hi.x - lo.x)
	var vrij_v := (HOOG - 1) - (hi.y - lo.y)
	var start := Vector2i(-lo.x + _tot(rnd, vrij_u + 1), -lo.y + _tot(rnd, vrij_v + 1))
	var eind := start + netto(stuk) * k
	# how many wrong marks lie FURTHER from the cart than the goal: drawn, so
	# "tap the furthest mark" is no rule (blind check 2026-12-11: it won 65 %).
	# 0 is drawn less often: a goal in a corner of the floor has nothing further
	# and is the furthest anyway.
	var verder: int = VERDER[_tot(rnd, VERDER.size())]
	var fout := afleiders(start, stuk, k, [], verder)
	var doelen: Array = [eind]
	doelen.append_array(fout)
	_schud(doelen, rnd)
	var o := {"band": g, "n": n, "dag": dag, "nr": maxi(0, nr), "k": k, "stuk": stuk,
		"lus": g >= 5, "start": start, "eind": eind, "per_stuk": p, "stappen": k * p,
		"doelen": doelen, "goed_i": doelen.find(eind), "fout": fout, "verder": verder}
	o["som"] = som(k, stuk)
	o["liever"] = liever_stappen(k, stuk)
	return o

## De tweede regel van de stappenvraag: "3 × 3 =" (groep 4/5: k keer de stappen
## van één stuk), "2 + 3 =" (groep 3, k = 1).  Geen haakjes (`3 × (2 + 1)`):
## die zijn er pas in groep 6, en een kind van 7 leest `3 × 2 + 1` (review
## 2026-12-11).  De stukken zelf staan als pijlkaarten op de mat.
static func som(k: int, stuk: Array) -> String:
	var delen: Array[String] = []
	var p := 0
	for s in stuk:
		delen.append(str(int(s["n"])))
		p += int(s["n"])
	if k <= 1:
		return "%s =" % " + ".join(delen)
	return "%d × %d =" % [k, p]

## De verplaatsing van één stuk (de pijlen opgeteld als vector).
static func netto(stuk: Array) -> Vector2i:
	var v := Vector2i.ZERO
	for s in stuk:
		v += RICHTING[str(s["r"])] * int(s["n"])
	return v

## Elke tegel die de kar raakt na de start, in volgorde (k · p tegels).
static func pad_van(start: Vector2i, stuk: Array, k: int) -> Array[Vector2i]:
	var uit: Array[Vector2i] = []
	var nu := start
	for _r in k:
		for s in stuk:
			var d: Vector2i = RICHTING[str(s["r"])]
			for _i in int(s["n"]):
				nu += d
				uit.append(nu)
	return uit

## De hele route van een beurt `o` (zie `maak`).
static func pad(o: Dictionary) -> Array[Vector2i]:
	return pad_van(o["start"], o["stuk"], int(o["k"]))

## De pijlkaarten zoals het kind ze ziet: groep 4 en 3 elk stuk uitgeschreven
## (k × het stuk, losse kaarten), groep 5 één luskaart (het stuk één keer, met
## "k ×" ervoor op het bord).
static func kaarten(o: Dictionary) -> Array:
	if bool(o["lus"]):
		return (o["stuk"] as Array).duplicate(true)
	var uit: Array = []
	for _r in int(o["k"]):
		for s in o["stuk"]:
			uit.append((s as Dictionary).duplicate())
	return uit

static func in_vloer(t: Vector2i) -> bool:
	return t.x >= 0 and t.y >= 0 and t.x < BREED and t.y < HOOG

## De bekende fouten bij "waar komt de kar uit", als tegels, in volgorde van
## hoe vaak een kind ze maakt: één keer te weinig, alleen de eerste pijl k keer
## (de rest één keer), de terugpijl vergeten (groep 5), de assen verwisseld, één
## keer te veel, alleen de laatste pijl k keer, elke pijl één stap te veel (de
## tegel onder de kar meegeteld), op/neer of links/rechts verwisseld, dan één
## tegel naast het doel.
## Nooit het doel, nooit de start, alles op de vloer, geen dubbele.
static func kandidaten(start: Vector2i, stuk: Array, k: int) -> Array[Vector2i]:
	var d := netto(stuk)
	var v1: Vector2i = RICHTING[str(stuk[0]["r"])] * int(stuk[0]["n"])
	var rest := d - v1
	var zonder_terug := Vector2i.ZERO
	for i in stuk.size():
		var s: Dictionary = stuk[i]
		if i > 0 and str(s["r"]) == TEGEN[str(stuk[0]["r"])]:
			continue
		zonder_terug += RICHTING[str(s["r"])] * int(s["n"])
	var wissel := Vector2i(signi(d.x) * absi(d.y), signi(d.y) * absi(d.x))
	if d.x == 0 or d.y == 0:
		wissel = Vector2i(d.y, d.x)
	# every arrow one step too many (the tile under the cart counted on each card)
	var elk_een_meer := d
	for s in stuk:
		elk_een_meer += RICHTING[str(s["r"])]
	var uit: Array[Vector2i] = []
	for t in [start + d * (k - 1), start + v1 * k + rest, start + zonder_terug * k,
			start + wissel * k, start + d * (k + 1), start + v1 + rest * k,
			start + elk_een_meer * k,
			# ▴ and ▾ (or ◂ and ▸) mixed up: as far from the cart as the goal
			start + Vector2i(d.x, -d.y) * k, start + Vector2i(-d.x, d.y) * k,
			start + d * k + Vector2i(signi(d.x), 0) * -1, start + d * k + Vector2i(0, signi(d.y)) * -1,
			start + d * k + Vector2i(signi(d.x), 0), start + d * k + Vector2i(0, signi(d.y)),
			start + d * k + Vector2i(1, 1), start + d * k + Vector2i(-1, -1),
			start + d * k + Vector2i(1, -1), start + d * k + Vector2i(-1, 1)]:
		uit.append(t)
	return uit

## De drie foute tegels van de strook: de eerste drie bruikbare kandidaten, of
## met `verder` ≥ 0 zo dat er `verder` (0 … 3) verder van de start liggen dan
## het doel (in stappen) en de rest dichterbij — elk deel in de volgorde van de
## kandidaten, en waar een kant op is de andere kant of een even verre tegel.
static func afleiders(start: Vector2i, stuk: Array, k: int, overslaan: Array = [],
		verder: int = -1) -> Array:
	var eind := start + netto(stuk) * k
	var uit: Array = []
	var bruikbaar: Array = []
	for t in kandidaten(start, stuk, k):
		if t == eind or t == start or not in_vloer(t) or bruikbaar.has(t) or overslaan.has(t):
			continue
		bruikbaar.append(t)
	if verder < 0:
		for t in bruikbaar:
			uit.append(t)
			if uit.size() == 3:
				return uit
	else:
		var ver := _afstand(start, eind)
		var verre: Array = []
		var nabije: Array = []
		var even: Array = []
		for t in bruikbaar:
			var a := _afstand(start, t)
			if a > ver:
				verre.append(t)
			elif a < ver:
				nabije.append(t)
			else:
				even.append(t)
		# `verder` tiles not nearer than the goal (further ones first, then as
		# far: a tie also breaks "the furthest mark"), the rest nearer
		for rij in [verre, even]:
			for t in rij:
				if uit.size() < mini(verder, 3) and not uit.has(t):
					uit.append(t)
		for rij in [nabije, even, verre]:
			for t in rij:
				if uit.size() < 3 and not uit.has(t):
					uit.append(t)
		if uit.size() == 3:
			return uit
	# reserve: elke tegel rond het doel, van dichtbij naar ver
	for r in range(1, BREED):
		for dv in range(-r, r + 1):
			for du in range(-r, r + 1):
				var t := eind + Vector2i(du, dv)
				if maxi(absi(du), absi(dv)) != r:
					continue
				if t == start or not in_vloer(t) or uit.has(t) or overslaan.has(t):
					continue
				uit.append(t)
				if uit.size() == 3:
					return uit
	return uit

## Hoeveel stappen tegel `t` van de start ligt (zo telt het kind op de mat).
static func _afstand(a: Vector2i, t: Vector2i) -> int:
	return absi(t.x - a.x) + absi(t.y - a.y)

## De tegels van de strook na `wissel` dutjes op deze vraag (`ui/dutje.gd`,
## "1 na dutje"): het doel met de volgende fouten in de rij, zonder de drie van
## eerst waar de vloer genoeg heeft, in een eigen volgorde, ook na herladen
## dezelfde.  `wissel` = 0 geeft de eigen strook van de beurt.
static func doelen_na_dutje(o: Dictionary, wissel: int) -> Array:
	if wissel <= 0:
		return (o["doelen"] as Array).duplicate()
	var oud: Array = o["fout"]
	var verder := int(o.get("verder", -1))
	var fout: Array = afleiders(o["start"], o["stuk"], int(o["k"]), oud, verder)
	if wissel % 2 == 0:
		fout = afleiders(o["start"], o["stuk"], int(o["k"]), oud + fout, verder)
	for t in oud:
		if fout.size() >= 3:
			break
		if not fout.has(t):
			fout.append(t)
	var doelen: Array = [o["eind"]]
	doelen.append_array(fout.slice(0, 3))
	var rnd := Sommen.Lcg31.new(int(o["stappen"]) * 31 + wissel * 7919 + int(o["dag"]) * 3 + 5)
	for i in range(doelen.size() - 1, 0, -1):
		var j := mini(i, int(floor(float(rnd.volgende()) * float(i + 1))))
		var t = doelen[i]
		doelen[i] = doelen[j]
		doelen[j] = t
	return doelen

## De bekende fouten bij "hoeveel stappen": opgeteld in plaats van keer (k + p),
## de starttegel meegeteld (+ 1), één keer te weinig of te veel, alleen de eerste
## pijl k keer, en de terugpijl afgetrokken (groep 5: k · (a + b − c)).  Tot vijf:
## de strook is gespreid (`spreid: true`) en neemt per kant de slips eerst, dus
## er moeten er onder ÉN boven het antwoord zijn (blinde controle 2026-12-11:
## met drie stond het antwoord altijd op knop 2).
static func liever_stappen(k: int, stuk: Array) -> Array:
	var p := 0
	for s in stuk:
		p += int(s["n"])
	var t := k * p
	var eerste := int(stuk[0]["n"])
	var kand: Array = [k + p, t + 1, t - p, t + p, k * eerste + p - eerste]
	if stuk.size() == 3:
		kand.insert(1, k * (p - 2 * int(stuk[2]["n"])))
	return _liever(t, kand, 5)

## Afleiders: anders dan het goede antwoord, groter dan nul, geen dubbele; drie
## of meer (hooguit `hoeveel`).
static func _liever(goed: int, kandidaten_: Array, hoeveel := 3) -> Array:
	var uit: Array = []
	for kk in kandidaten_:
		var n := int(kk)
		if n > 0 and n != goed and not uit.has(n) and uit.size() < hoeveel:
			uit.append(n)
	var extra := goed + 1
	while uit.size() < 3:
		if extra != goed and not uit.has(extra):
			uit.append(extra)
		extra += 1
	return uit

static func _schud(rij: Array, rnd: Sommen.Prng) -> void:
	for i in range(rij.size() - 1, 0, -1):
		var j := _tot(rnd, i + 1)
		var t = rij[i]
		rij[i] = rij[j]
		rij[j] = t

static func _tot(rnd: Sommen.Prng, n: int) -> int:
	if n <= 1:
		rnd.volgende()
		return 0
	return mini(int(floor(rnd.volgende() * n)), n - 1)

## De knoppen van de eindtegelvraag: merk i op tegel `doelen[i]`.
static func keuzes(doelen: Array) -> Array:
	var uit: Array = []
	for i in mini(doelen.size(), MERKEN.size()):
		var m: Dictionary = MERKEN[i]
		uit.append({"id": str(m["id"]), "icoon": str(m["icoon"]), "tekst": str(m["tekst"]),
			"kort": str(m["tekst"]), "tegel": doelen[i]})
	return uit
