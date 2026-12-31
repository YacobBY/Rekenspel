# SPDX-License-Identifier: GPL-3.0-or-later
class_name Schrijver
extends RefCounted
## OVERGENOMEN uit Leesspel (github.com/YacobBY/Leesspel, spel/kern/schrijver.gd, stand 2026-12-24), ongewijzigd op twee dingen na: de streken komen uit
## core/cijfers.json (alleen de tien cijfers), en `cijfer()` onderaan is erbij voor een hokje met een cijfer.  Neem een nieuwere versie zo weer over.
## De letters als pennenstreken, en het oordeel over wat een kind tekende. Pure functies zonder beeld; ui/tekenvlak.gd tekent. De streken staan in kern/letters.json.
##   Schrijver.streken("r")                 de streken als punten: x naar rechts, y omlaag, 0 = de schrijfregel, een kleine letter is 100 hoog
##   Schrijver.oordeel("r", lijnen)         {"goed": bool, "soort": "goed" | "stuk" | "anders" | "leeg", "mist": [lijn, ...]}
##   Schrijver.getal(lijnen)                {"getal": 42, "cijfers": ["4", "2"], "zeker": 0..1}      een of twee cijfers, ook in spiegelschrift; -1 = geen getal
##   Schrijver.is_getal(42, lijnen)         hetzelfde als oordeel, voor een antwoord van een of twee cijfers
## `lijnen` = wat er getekend is, per keer dat de pen neer was een PackedVector2Array, y omlaag. Hoe groot en waar maakt niet uit.
##
## Vergevend, zoals een juf die weet welk woord er moet staan. Tekening en letter krijgen dezelfde maat, worden over elkaar gelegd en een beetje gerekt en
## gekanteld tot ze zo goed mogelijk passen (nooit gespiegeld of op zijn kop: b is geen d). Dan telt: is elk stuk van de letter er, en is er niet veel dat er
## niet bij hoort? Volgorde, richting en het aantal streken doen niet mee. Past een andere letter veel beter, dan was het die.

const BESTAND := "res://core/cijfers.json"
const N := 36                          ## punten per vorm
const FIJN := 3.0                      ## afstand tussen de punten van streken(), in letterhonderdsten

## Knoppen van het oordeel; gemeten met tests/kinderhand.gd en met echte handen (plan/minigames/TEKENEN.md).
const AFSTAND := 4.5                   ## zo zwaar telt een punt ernaast (afstand in het kwadraat, 1 = de spreiding van de letter)
const HELLING := 0.45                  ## zo zwaar telt een lijn die daar dwars op staat
const KAP := 1.6                       ## erger dan dit kan een punt niet zijn
const STIJF := 0.08                    ## zo weinig rekt de tekening mee
const LEEG := 0.4                      ## zo ver ernaast: dit stukje van de letter is er niet
const BUIG := 0.2                      ## zo weinig buigt ze mee: een klein rondje aan een lange stok
const BOCHT := 1.0
const SMAL := 0.8                      ## zoveel smaller of breder schuift vanzelf recht (macht van e), en wat het kost
const SCHEEL := 0.35
const ZEKER := 0.55                     ## onder deze score is hij goed, als geen andere letter beter past ...
const TWIJFEL := 0.75                  ## ... en hieronder ook nog, als geen andere letter in de buurt komt
const GAT := 0.18                      ## zo'n groot stuk mag er niet ontbreken
const VEEL := 2.0                      ## zoveel keer de lijn die nodig is: dat is gekras, geen letter die iemand nog eens overtrok
const NAAST := 17.0                    ## een halve letter: zo ver ernaast hoort het er nog bij ...
const BIJNA := 0.4                     ## ... en gemiddeld niet meer dan dit
const BUREN := 8                       ## met zoveel andere vormen wordt vergeleken
const SPIEGEL := {"b": "d", "d": "b", "p": "q", "q": "p", "6": "9", "9": "6", "n": "u", "u": "n"}      ## die wordt altijd vergeleken
const STIP := 0.15                     ## kleiner dan dit deel van het geheel is een stip
const GEEN_STIP := 0.6
const KROM := 0.25                     ## wat rekken en scheef trekken kost

## Een letter of een tekening, klaar om te vergelijken: midden op 0, spreiding 1.
class Vorm:
	var teken := ""
	var lijnen := []
	var punt := PackedVector2Array()
	var kant := PackedVector2Array()       ## richting van de lijn als dubbele hoek, zodat heen en terug hetzelfde is; (0, 0) = een stip
	var echt := PackedFloat32Array()       ## 0 = een stip, die heeft geen richting
	var zwaar := PackedFloat32Array()
	var plek: Array[Vector2] = []          ## (streek, waar daarop 0..1)
	var los := false                       ## er hangt een stip los van de rest
	var raster := PackedFloat32Array()
	var midden := Vector2.ZERO
	var maat := 1.0
	var lang := 0.0                        ## alle lijn bij elkaar
	var breed := 0.0                       ## hoe breed tegen hoe hoog, als macht van e

static var _bron := {}
static var _vormen := {}                   ## teken -> Array[Vorm], de eerste is onze eigen letter

static func bron() -> Dictionary:
	if _bron.is_empty(): _bron = JSON.parse_string(FileAccess.get_file_as_string(BESTAND))
	return _bron

static func tekens() -> Array: return bron()["letters"].keys()

static func kan(teken: String) -> bool: return bron()["letters"].has(teken)

## Zien deze twee er met de hand geschreven hetzelfde uit (c en C, o en 0)?
static func zelfde(a: String, b: String) -> bool:
	return a == b or bron()["zelfde"].any(func(g: String) -> bool: return g.contains(a) and g.contains(b))

static func streken(teken: String) -> Array[PackedVector2Array]:
	return lees(bron()["letters"][teken])

## Van tekst naar punten: "x,y x,y | x,y / x,y".
static func lees(tekst: String) -> Array[PackedVector2Array]:
	var uit: Array[PackedVector2Array] = []
	for streek in tekst.split("/"):
		var lijn := PackedVector2Array()
		for deel in streek.split("|"):
			var p := PackedVector2Array() if lijn.is_empty() else PackedVector2Array([lijn[-1]])
			for xy in deel.split(" ", false):
				var g := xy.split_floats(",")
				p.append(Vector2(g[0], -g[1]))
			if lijn.is_empty(): lijn.append(p[0])
			var bocht := PackedVector2Array([p[0]])
			for i in p.size() - 1:
				var n := maxi(1, roundi(p[i].distance_to(p[i + 1]) / FIJN))
				for k in range(1, n + 1): bocht.append(p[i].cubic_interpolate(p[i + 1], p[maxi(i - 1, 0)], p[mini(i + 2, p.size() - 1)], float(k) / n))
			if p.size() > 2: for i in 3: bocht = glad(bocht)
			lijn.append_array(bocht.slice(1))
		uit.append(lijn)
	return uit

static func kader(lijnen: Array) -> Rect2:
	var r := Rect2()
	var leeg := true
	for l: PackedVector2Array in lijnen:
		for p in l:
			r = Rect2(p, Vector2.ZERO) if leeg else r.expand(p)
			leeg = false
	return r

static func lengte(l: PackedVector2Array) -> float:
	var s := 0.0
	for i in range(1, l.size()): s += l[i - 1].distance_to(l[i])
	return s

static func vormen(teken: String) -> Array:
	if not _vormen.has(teken):
		var uit := []
		for t: String in [bron()["letters"][teken]] + bron()["anders"].get(teken, []): uit.append(maak(lees(t), teken))
		_vormen[teken] = uit
	return _vormen[teken]

## Verdeelt N punten eerlijk over de lijnen, strijkt het gewiebel glad en zet alles op dezelfde maat. null = er staat (bijna) niets.
static func maak(lijnen: Array, teken := "") -> Vorm:
	var totaal := 0.0
	for l: PackedVector2Array in lijnen: totaal += lengte(l)
	var hoog := kader(lijnen).size.length()
	if hoog <= 0.0 or totaal <= 0.0: return null
	var v := Vorm.new()
	v.teken = teken
	v.lijnen = lijnen
	var stap := totaal / N
	for nr in lijnen.size():
		var l: PackedVector2Array = lijnen[nr]
		if l.is_empty(): continue
		var lang := lengte(l)
		if kader([l]).size.length() < hoog * STIP:          # een stip, een rondje of een streepje: op de i, of een vinger die even raakte
			var m := Vector2.ZERO
			for p in l: m += p
			v.punt.append(m / l.size())
			v.los = v.los or _los(lijnen, nr, m / l.size(), hoog * 0.08)
			v.kant.append(Vector2.ZERO)
			v.echt.append(0.0)
			v.zwaar.append(3.0 if teken != "" else 1.0)
			v.plek.append(Vector2(nr, 0.5))
			continue
		var n := maxi(3, roundi(lang / stap))
		var f := glad(verdeel(l, n * 3))
		for i in n:
			var k := i * 3 + 1
			var r := (f[mini(k + 2, f.size() - 1)] - f[maxi(k - 2, 0)]).angle() * 2.0
			v.punt.append(f[k])
			v.kant.append(Vector2.from_angle(r))
			v.echt.append(1.0)
			v.zwaar.append(1.0)
			v.plek.append(Vector2(nr, (i + 0.5) / n))
	_schaal(v)
	v.lang = totaal / v.maat
	v.raster = _raster(v)
	return v

static func _los(lijnen: Array, nr: int, m: Vector2, ver: float) -> bool:
	for i in lijnen.size(): if i != nr: for p: Vector2 in lijnen[i]: if p.distance_to(m) < ver: return false
	return lijnen.size() > 1

## n punten op gelijke afstand, van begin tot eind.
static func verdeel(l: PackedVector2Array, n: int) -> PackedVector2Array:
	var stap := lengte(l) / (n - 1)
	var uit := PackedVector2Array([l[0]])
	var over := stap
	for i in range(1, l.size()):
		var a := l[i - 1]
		var d := a.distance_to(l[i])
		while d >= over and d > 0.0 and uit.size() < n:
			a = a.move_toward(l[i], over)
			uit.append(a)
			d -= over
			over = stap
		over -= d
	while uit.size() < n: uit.append(l[-1])
	return uit

static func glad(l: PackedVector2Array) -> PackedVector2Array:
	for keer in 2:
		var uit := l.duplicate()
		for i in range(1, l.size() - 1): uit[i] = (l[i - 1] + l[i] * 2.0 + l[i + 1]) * 0.25
		l = uit
	return l

static func _schaal(v: Vorm) -> void:
	var m := Vector2.ZERO
	var w := 0.0
	for i in v.punt.size():
		m += v.punt[i] * v.zwaar[i]
		w += v.zwaar[i]
	m /= w
	var s := 0.0
	for i in v.punt.size(): s += v.punt[i].distance_squared_to(m) * v.zwaar[i]
	v.midden = m
	v.maat = maxf(sqrt(s / w), 0.001)
	var xx := 0.0
	for i in v.punt.size():
		v.punt[i] = (v.punt[i] - m) / v.maat
		xx += v.punt[i].x * v.punt[i].x * v.zwaar[i] / w
	v.breed = 0.5 * log(maxf(xx, 0.02) / maxf(1.0 - xx, 0.02))

## Een grove afdruk: vier bij vier vakken, in elk hoeveel lijn er loopt in vier richtingen. Alleen om snel te kiezen welke letters de moeite zijn.
static func _raster(v: Vorm) -> PackedFloat32Array:
	var r := PackedFloat32Array()
	r.resize(64)
	for i in v.punt.size():
		var p := ((v.punt[i] + Vector2(1.9, 1.9)) / 3.8 * 4.0 - Vector2(0.5, 0.5)).clamp(Vector2.ZERO, Vector2(2.999, 2.999))
		var x := int(p.x)
		var y := int(p.y)
		var fx := p.x - x
		var fy := p.y - y
		for k in 4:
			var h := maxf(0.0, v.kant[i].dot(Vector2.from_angle(k * PI / 2.0))) if v.echt[i] > 0.0 else 0.3
			if h <= 0.0: continue
			h *= v.zwaar[i]
			r[(y * 4 + x) * 4 + k] += h * (1.0 - fx) * (1.0 - fy)
			r[(y * 4 + x + 1) * 4 + k] += h * fx * (1.0 - fy)
			r[(y * 4 + 4 + x) * 4 + k] += h * (1.0 - fx) * fy
			r[(y * 4 + 5 + x) * 4 + k] += h * fx * fy
	var s := 0.0
	for g in r: s += g * g
	s = 1.0 / sqrt(maxf(s, 0.0001))
	for i in 64: r[i] *= s
	return r

## Legt tekening d over letter t. Geeft {"gat": 0..1 (het langste stuk letter dat er niet is), "mist": 0..1 (hoe slecht de letter gedekt is), "over": 0..1 (lijn die er niet hoort), "krom", "score" (samen, 0 = precies),
## "per": per punt van de letter hoe ver het ernaast is}.
static func leg_op(t: Vorm, d: Vorm, rondes := 3) -> Dictionary:
	var nt := t.punt.size()
	var nd := d.punt.size()
	# smal of breed schrijven mag: eerst krijgt de tekening ongeveer de breedte van de letter
	var scheel := t.breed - d.breed
	var rx := exp(clampf(scheel, -SMAL, SMAL) * 0.5)
	var start := d.punt.duplicate()
	var kant := d.kant.duplicate()
	for j in nd:
		start[j] = Vector2(start[j].x * rx, start[j].y / rx)
		var c := sqrt(maxf(0.0, (1.0 + kant[j].x) * 0.5)) * rx            # terug naar de enkele hoek, rekken, en weer dubbel
		var s := (kant[j].y / (2.0 * c / rx) if c > 0.0001 else 1.0) / rx
		if d.echt[j] > 0.0: kant[j] = Vector2(c * c - s * s, 2.0 * c * s) / (c * c + s * s)
	var q := start.duplicate()
	var rek := PackedVector2Array()                # q = rek0 * x + rek1 * y + rek2 * xx + rek3 * yy + rek4 * xy + v
	rek.resize(5)
	var v := Vector2.ZERO
	var bt := PackedFloat32Array()                 # het beste per punt van de letter, en bij welk punt van de tekening
	var bd := PackedFloat32Array()
	var it := PackedInt32Array()
	var id := PackedInt32Array()
	bt.resize(nt)
	bd.resize(nd)
	it.resize(nt)
	id.resize(nd)
	for ronde in rondes + 1:
		bd.fill(INF)
		for i in nt:
			var p := t.punt[i]
			var r := t.kant[i] * HELLING * 0.5
			var e := t.echt[i] * HELLING * 0.5
			var best := INF
			var wie := 0
			for j in nd:
				var c := p.distance_squared_to(q[j]) * AFSTAND + e * d.echt[j] - r.dot(kant[j])
				if c < best:
					best = c
					wie = j
				if c < bd[j]:
					bd[j] = c
					id[j] = i
			bt[i] = best
			it[i] = wie
		if ronde == rondes: break
		# de beste rek voor deze paren, met een veer naar "niet rekken"
		var w := 0.0
		var mp := Vector2.ZERO
		var mq := PackedFloat64Array([0, 0, 0, 0, 0])
		var som := PackedFloat64Array()            # som van f * f per paar vormen, en daarachter f * p
		som.resize(35)
		for k in nt + nd:
			var p := t.punt[k] if k < nt else t.punt[id[k - nt]]
			var s := start[it[k]] if k < nt else start[k - nt]
			var g := t.zwaar[k] / (1.0 + 2.0 * bt[k]) if k < nt else d.zwaar[k - nt] / (1.0 + 2.0 * bd[k - nt])
			var f := [s.x, s.y, s.x * s.x, s.y * s.y, s.x * s.y]
			w += g
			mp += p * g
			for i in 5:
				var h: float = f[i] * g
				mq[i] += h
				for j in range(i, 5): som[i * 7 + j] += h * f[j]
				som[i * 7 + 5] += h * p.x
				som[i * 7 + 6] += h * p.y
		mp /= w
		for i in 5:
			for j in range(i, 5): som[i * 7 + j] -= mq[i] * mq[j] / w
			som[i * 7 + 5] -= mq[i] * mp.x
			som[i * 7 + 6] -= mq[i] * mp.y
			som[i * 8] += (STIJF if i < 2 else BUIG) * w
			for j in i: som[i * 7 + j] = som[j * 7 + i]
		som[5] += STIJF * w
		som[13] += STIJF * w
		_los_op(som)
		for i in 5: rek[i] = Vector2(som[i * 7 + 5], som[i * 7 + 6])
		v = mp
		for i in 5: v -= rek[i] * (mq[i] / w)
		for j in nd:
			var s := start[j]
			q[j] = rek[0] * s.x + rek[1] * s.y + rek[2] * (s.x * s.x) + rek[3] * (s.y * s.y) + rek[4] * (s.x * s.y) + v
	var ax := rek[0]
	var ay := rek[1]
	var mist := 0.0
	var over := 0.0
	var wt := 0.0
	var wd := 0.0
	var gat := 0.0                                 # het langste stuk achter elkaar dat er niet is
	var nu := 0.0
	for i in nt:
		mist += minf(bt[i], KAP) * t.zwaar[i]
		wt += t.zwaar[i]
		nu = 0.0 if bt[i] < LEEG else t.zwaar[i] + (nu if i > 0 and t.plek[i].x == t.plek[i - 1].x else 0.0)
		gat = maxf(gat, nu)
	for j in nd:
		over += minf(bd[j], KAP) * d.zwaar[j]
		wd += d.zwaar[j]
	var gem := maxf((ax.x + ay.y) * 0.5, 0.1)
	var krom := (pow(ax.x - ay.y, 2) * 0.5 + pow(ax.y + ay.x, 2) * 0.5 + pow(ax.y - ay.x, 2)) / (gem * gem) + SCHEEL * scheel * scheel + BOCHT * (rek[2].length_squared() + rek[3].length_squared() + rek[4].length_squared())
	return {"gat": gat / wt, "mist": mist / wt, "over": over / wd, "krom": krom, "score": mist / wt + over / wd + krom * KROM + (GEEN_STIP if t.los and not d.los else 0.0), "lang": t.lang, "per": bt}

## Wat staat er? "stuk" = wat er staat hoort bij de letter, maar er mist nog wat: `mist` is dat, als lijnen op de plek waar ze in deze tekening horen.
## `plek` = waar de letter ongeveer verwacht werd: van de maat van streken() naar die van `lijnen`.
static func oordeel(teken: String, lijnen: Array, plek := Transform2D()) -> Dictionary:
	var d := maak(lijnen)
	if d == null: return {"goed": false, "soort": "leeg", "mist": []}
	var goed := _past(beste(vormen(teken), d), teken, d)
	var mist := [] if goed else _mist(vormen(teken)[0], d, plek)
	return {"goed": goed, "soort": "goed" if goed else "anders" if mist.is_empty() else "stuk", "mist": mist}

## De best passende van een paar vormen.
static func beste(uit: Array, d: Vorm) -> Dictionary:
	var u := {"score": INF}
	for v: Vorm in uit:
		var x := leg_op(v, d)
		if x["score"] < u["score"]: u = x
	return u

## Is het deze? Ruim goed is goed, tenzij een andere letter beter past; twijfel is ook goed, als niets anders in de buurt komt.
static func _past(u: Dictionary, teken: String, d: Vorm) -> bool:
	if u["score"] >= TWIJFEL or u["gat"] >= GAT or d.lang > u["lang"] * VEEL: return false
	if u["score"] < ZEKER * 0.25: return true
	var ander := INF
	for v in _buren(teken, d): ander = minf(ander, leg_op(v, d)["score"] - (0.07 if v.los and d.los else 0.0))      # met een stip erop is het geen l
	return u["score"] < ZEKER and u["score"] < ander + (0.05 if u["score"] > 0.3 else 0.12) or u["score"] < ander * 0.75

## De andere letters die hier op afstand het meest op lijken; een cijfer tegen cijfers, een letter tegen letters.
static func _buren(teken: String, d: Vorm) -> Array:
	var cijfer := teken.is_valid_int()
	var stip: bool = d.los and vormen(teken)[0].los
	var lijst := []
	for t: String in tekens():
		if t.is_valid_int() != cijfer or zelfde(t, teken): continue
		for v: Vorm in vormen(t):
			if stip and not v.los: continue                       # er staat een stip op: dan is het geen l
			lijst.append([_lijkt(v, d), v])
	lijst.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	lijst = lijst.slice(0, BUREN).map(func(x: Array) -> Vorm: return x[1])
	if SPIEGEL.has(teken) and not lijst.has(vormen(SPIEGEL[teken])[0]): lijst.append(vormen(SPIEGEL[teken])[0])
	return lijst

static func _lijkt(a: Vorm, b: Vorm) -> float:
	var s := 0.0
	for i in 64: s += a.raster[i] * b.raster[i]
	return s

## Welke stukken mist deze halve letter? Hij wordt op de letter gelegd waar hij het best ligt: schuiven en groter of kleiner mag, rekken niet, en wat er nog
## niet staat telt niet mee. Leeg = wat er staat hoort niet bij deze letter. Wat veel kleiner is dan het grootste stuk dat mist blijft weg.
static func _mist(t: Vorm, d: Vorm, plek: Transform2D) -> Array:
	var terug := plek.affine_inverse()
	var p := PackedVector2Array()
	for x in t.punt: p.append(x * t.maat + t.midden)
	var q := PackedVector2Array()
	for x in d.punt: q.append(terug * (x * d.maat + d.midden))
	var hoek_p := kader(t.lijnen).position
	var beste_ := INF
	var ligt := Transform2D()
	for begin: Vector2 in [Vector2.ZERO, p[0] - q[0], hoek_p - kader([q]).position]:
		var s := 1.0
		var v := begin
		var som := 0.0
		for ronde in 7:
			som = 0.0
			var w := 0.0
			var mp := Vector2.ZERO
			var mq := Vector2.ZERO
			var pq := 0.0
			var qq := 0.0
			for j in q.size():
				var x := q[j] * s + v
				var best := INF
				var wie := 0
				for i in p.size():
					var c := p[i].distance_squared_to(x) / (NAAST * NAAST) + 0.3 * (t.echt[i] * d.echt[j] - t.kant[i].dot(d.kant[j]))
					if c < best:
						best = c
						wie = i
				som += minf(best, 1.0)
				var g := 1.0 / (1.0 + best)
				w += g
				mp += p[wie] * g
				mq += q[j] * g
				pq += p[wie].dot(q[j]) * g
				qq += q[j].length_squared() * g
			mp /= w
			mq /= w
			var veer := 600.0 * w                          # de maat blijft liever wat hij was
			s = clampf((pq - w * mp.dot(mq) + veer) / (qq - w * mq.length_squared() + veer), 0.55, 1.8)
			v = mp - mq * s
		if som < beste_:
			beste_ = som
			ligt = Transform2D(Vector2(s, 0), Vector2(0, s), v)
	if beste_ > BIJNA * q.size(): return []
	var hier := ligt.affine_inverse()
	var stukken := []
	var n := p.size()
	var i := 0
	while i < n:
		var j := i
		while j < n and t.plek[j].x == t.plek[i].x and not _bij(t, j, p[j], d, q, ligt): j += 1
		if j - i > 1 or j > i and t.echt[i] == 0.0:
			var l: PackedVector2Array = t.lijnen[int(t.plek[i].x)]
			var half := 0.5 * (t.plek[i + 1].y - t.plek[i].y) if j - i > 1 else 0.5
			stukken.append([j - i if t.echt[i] > 0.0 else 9, plek * (hier * l.slice(int(maxf(0.0, t.plek[i].y - half) * (l.size() - 1)), int(minf(1.0, t.plek[j - 1].y + half) * (l.size() - 1)) + 1))])
		i = maxi(j, i + 1)
	var grootste := 0
	for x: Array in stukken: grootste = maxi(grootste, x[0])
	return stukken.filter(func(x: Array) -> bool: return x[0] * 2 > grootste).map(func(x: Array) -> PackedVector2Array: return x[1])

## Loopt er iets getekends langs punt i, in dezelfde richting? Een lijn die er dwars overheen gaat telt niet.
static func _bij(t: Vorm, i: int, p: Vector2, d: Vorm, q: PackedVector2Array, ligt: Transform2D) -> bool:
	for j in q.size(): if (ligt * q[j]).distance_squared_to(p) / (NAAST * NAAST) + 0.7 * (t.echt[i] * d.echt[j] - t.kant[i].dot(d.kant[j])) < 1.0: return true
	return false

# ------------------------------------------------------------------ getallen

const CIJFERS := ["0", "1", "2", "3", "4", "5", "6", "7", "8", "9"]
const KAN_OM := ["2", "3", "4", "5", "6", "7", "9"]      ## deze zien er in de spiegel anders uit
const OM_BEST := 0.3                                     ## zo goed moet het in de spiegel passen, en zoveel beter dan gewoon
const OM_SCHEEL := 0.12

## Leest een getal van een of twee cijfers. {"getal", "cijfers", "zeker", en per cijfer: "groepen": zijn lijnen, "vakken": waar het staat, "om": stond het in
## spiegelschrift}; getal -1 = geen getal.
static func getal(lijnen: Array) -> Dictionary:
	var beste_ := {"getal": -1, "cijfers": [], "groepen": [], "vakken": [], "om": [], "zeker": 0.0}
	var laagst := TWIJFEL
	for deel: Array in _verdelingen(lijnen):
		var cijfers := []
		var vakken := []
		var om := []
		var som := 0.0
		for groep: Array in deel:
			var c := _cijfer(groep)
			cijfers.append(c[0])
			vakken.append(kader(groep))
			om.append(c[2])
			som = maxf(som, c[1])
		if som < laagst:
			laagst = som
			beste_ = {"getal": int("".join(cijfers)), "cijfers": cijfers, "groepen": deel, "vakken": vakken, "om": om, "zeker": clampf(1.0 - som / TWIJFEL, 0.0, 1.0)}
	return beste_

static func is_getal(n: int, lijnen: Array) -> bool:
	var s := str(n)
	return _verdelingen(lijnen).any(func(deel: Array) -> bool:
		return deel.size() == s.length() and range(deel.size()).all(func(i: int) -> bool: return oordeel(s[i], deel[i])["goed"]))

## Leest alvast een stukje van wat getal() straks nodig heeft; false = het weet alles al. Elk beeld een keer, dan hapert er niets.
static func kauw(lijnen: Array) -> bool:
	for deel: Array in _verdelingen(lijnen):
		for groep: Array in deel:
			var sleutel := hash(groep)
			if _weet.has(sleutel) and _weet[sleutel][1].is_empty(): continue
			_lees_stuk(sleutel, groep)
			return true
	return false

static var _weet := {}                     ## hash van de lijnen -> [[cijfer, hoe ver ernaast, omgedraaid], de vormen die nog aan de beurt zijn, de tekening, is dat de omgedraaide]
## [cijfer, hoe ver ernaast, omgedraaid]
static func _cijfer(lijnen: Array) -> Array:
	var sleutel := hash(lijnen)
	while not _lees_stuk(sleutel, lijnen): pass
	return _weet[sleutel][0]

## Vergelijkt met de volgende drie vormen; true = klaar. Lijkt het nergens goed op, dan kijkt hij ook in de spiegel.
static func _lees_stuk(sleutel: int, lijnen: Array) -> bool:
	if not _weet.has(sleutel):
		if _weet.size() > 60: _weet.clear()
		var d := maak(lijnen)
		_weet[sleutel] = [["", INF, false], _cijfers_bij(d, CIJFERS), d, false]
	var w: Array = _weet[sleutel]
	for i in 3:
		if w[1].is_empty(): break
		var v: Vorm = w[1].pop_front()
		var u := leg_op(v, w[2])
		var ver: float = u["score"] + (0.0 if u["gat"] < GAT else 0.3)
		if ver < (w[0][1] if not w[3] or w[0][2] else minf(OM_BEST, w[0][1] - OM_SCHEEL)): w[0] = [v.teken, ver, w[3]]
	if w[1].is_empty() and not w[3] and w[2] != null and w[0][1] > OM_SCHEEL:
		w[3] = true
		w[2] = maak(lijnen.map(func(l: PackedVector2Array) -> PackedVector2Array: return Transform2D(Vector2(-1, 0), Vector2(0, 1), Vector2.ZERO) * l))
		w[1] = _cijfers_bij(w[2], KAN_OM)
	return w[1].is_empty()

## De vormen van deze cijfers die er op afstand het meest op lijken.
static func _cijfers_bij(d: Vorm, cijfers: Array) -> Array:
	var lijst := []
	if d != null: for c: String in cijfers: for v: Vorm in vormen(c): lijst.append([_lijkt(v, d), v])
	lijst.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	return lijst.slice(0, BUREN).map(func(x: Array) -> Vorm: return x[1])

## Op welke manieren kan dit een of twee cijfers zijn: alles bij elkaar, en links en rechts van elke lege strook.
static func _verdelingen(lijnen: Array) -> Array:
	var l := lijnen.filter(func(x: PackedVector2Array) -> bool: return x.size() > 1 and kader([x]).size.length() > 0.0)
	if l.is_empty(): return []
	l.sort_custom(func(a: PackedVector2Array, b: PackedVector2Array) -> bool: return kader([a]).get_center().x < kader([b]).get_center().x)
	var uit := []
	var los := false                                                 # een lege strook ertussen: dan is het er nooit een
	for i in range(1, l.size()):
		var a := kader(l.slice(0, i))
		var b := kader(l.slice(i))
		var samen := a.end.x - b.position.x                          # zoveel staan ze door elkaar
		if samen > 0.3 * minf(maxf(a.size.x, a.size.y * 0.3), maxf(b.size.x, b.size.y * 0.3)): continue
		if minf(a.size.y, b.size.y) < 0.33 * maxf(a.size.y, b.size.y): continue      # een cijfer is niet veel kleiner dan het andere
		los = los or samen < -0.12 * maxf(a.size.y, b.size.y)
		uit.append([l.slice(0, i), l.slice(i)])
	if not los: uit.push_front([l])
	return uit

## Vijf vergelijkingen met twee antwoorden (Gauss); de antwoorden komen in de laatste twee kolommen.
static func _los_op(m: PackedFloat64Array) -> void:
	for i in 5:
		var deel := 1.0 / m[i * 8]
		for k in range(i, 7): m[i * 7 + k] *= deel
		for j in 5:
			if j == i: continue
			var f := m[j * 7 + i]
			for k in range(i, 7): m[j * 7 + k] -= f * m[i * 7 + k]

# ------------------------------------------------------------------ een hokje (Dierenhotel)

## Gemeten met tests/kinderhand.gd (2026-12-27): van 398 echte cijfers scoort 99 % onder 0,31 en is geen enkel meer dan 1,6 keer zo lang als zijn
## voorbeeld; van 300 krabbels scoort 10 % onder 0,29 en is driekwart langer dan 1,56 keer.  Samen: een krabbel telt in ongeveer 3 % als een cijfer.
const HOKJE_ZEKER := 0.3               ## onder deze score staat er echt dat cijfer ...
const HOKJE_LANG := 1.7                ## ... als er niet veel meer lijn staat dan het cijfer nodig heeft

## Wat staat er in EEN hokje?  {"cijfer": "7" of "", "ver": hoe ver ernaast, "om": in spiegelschrift, "zeker": dit is echt dat cijfer en geen gekras}.
## "" = niets, een tik, of iets wat op geen cijfer lijkt.
static func cijfer(lijnen: Array) -> Dictionary:
	var leeg := {"cijfer": "", "ver": INF, "om": false, "zeker": false}
	var l := _echte_lijnen(lijnen)
	if l.is_empty(): return leeg
	var d := maak(l)
	if d == null: return leeg
	var c := _cijfer(l)
	if str(c[0]) == "" or float(c[1]) >= TWIJFEL: return leeg
	var lang := d.lang / maxf((vormen(str(c[0]))[0] as Vorm).lang, 0.001)
	return {"cijfer": str(c[0]), "ver": float(c[1]), "om": bool(c[2]), "zeker": float(c[1]) < HOKJE_ZEKER and lang <= HOKJE_LANG}

## Is dit hokje het cijfer `teken`?  Vergevend voor wie het goede bedoelt (ook in spiegelschrift), nooit voor een ander cijfer.
static func is_cijfer(teken: String, lijnen: Array) -> bool:
	var l := _echte_lijnen(lijnen)
	if l.is_empty(): return false
	if oordeel(teken, l)["goed"]: return true
	var u := cijfer(l)
	return u["cijfer"] == teken and (u["zeker"] or (u["om"] and float(u["ver"]) < OM_BEST))

static func _echte_lijnen(lijnen: Array) -> Array:
	return lijnen.filter(func(x: PackedVector2Array) -> bool: return x.size() > 1 and kader([x]).size.length() > 0.0)
