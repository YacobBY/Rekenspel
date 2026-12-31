# SPDX-License-Identifier: GPL-3.0-or-later
class_name KinderHand
extends RefCounted
## OVERGENOMEN uit Leesspel (spel/tests/kinderhand.gd), ongewijzigd.
## Een nagemaakte kinderhand, om het oordeel van core/schrijver.gd te meten: dezelfde letter, maar wiebelig, scheef, te groot, in stukjes, van de andere
## kant, of met links. En wat niet goed is: een halve letter en gekrabbel. Alles in de maten van Schrijver.streken().
##   var h := KinderHand.new(zaad)
##   h.teken("r")  h.half("r")  h.krabbel()      -> Array[PackedVector2Array]
##   h.teken("r", "stukjes")                     een ding tegelijk; zonder: van alles wat

const SOORTEN := ["wiebel", "scheef", "groot", "stukjes", "andersom", "links", "haast"]
## Van deze blijft een halve herkenbaar dezelfde letter, of een letter die er net zo uitziet.
const HALF_IS_HEEL := "lI1cCoO0sSvV"

var r := RandomNumberGenerator.new()
var soort := ""

func _init(zaad := 1) -> void:
	r.seed = zaad

func _kan(s: String, kans: float) -> bool:
	return r.randf() < 0.95 if soort == s else soort == "" and r.randf() < kans

func teken(letter: String, soort_ := "") -> Array[PackedVector2Array]:
	soort = soort_
	var anders: Array = Schrijver.bron()["anders"].get(letter, [])
	var kies: String = Schrijver.bron()["letters"][letter]
	if not anders.is_empty() and r.randf() < 0.25: kies = anders[r.randi() % anders.size()]
	return hand(Schrijver.lees(kies))

func half(letter: String) -> Array[PackedVector2Array]:
	soort = ""
	var l := Schrijver.streken(letter)
	var stip := l.filter(func(s: PackedVector2Array) -> bool: return s.size() == 1)
	if not stip.is_empty(): return hand([l[0]] if letter == "i" or r.randf() < 0.5 else [_deel(l[0], 0.0, r.randf_range(0.3, 0.5))])      # de stip vergeten; een korte i met een stip is gewoon een i
	if l.size() > 1 and r.randf() < 0.5:
		var weg := r.randi() % l.size()
		if Schrijver.lengte(l[weg]) > 60.0:
			l.remove_at(weg)
			return hand(l)
	var totaal := 0.0
	for s in l: totaal += Schrijver.lengte(s)
	var mag := totaal * r.randf_range(0.35, 0.48 if letter == "u" else 0.6)              # de u loopt aan het eind over zichzelf terug
	var uit: Array[PackedVector2Array] = []
	for s in l:
		var n := Schrijver.lengte(s)
		if mag < 4.0: break
		uit.append(_deel(s, 0.0, minf(1.0, mag / n)))
		mag -= n
	return hand(uit)

func krabbel() -> Array[PackedVector2Array]:
	var l := PackedVector2Array()
	var wat := r.randi() % 6
	var a := r.randf() * TAU
	match wat:
		0:                                                     # heen en weer
			var n := r.randi_range(6, 14)
			for i in n: l.append(Vector2(i * 100.0 / n, (-120.0 if i % 2 == 0 else 0.0) + r.randf_range(-25, 25)))
		1:                                                     # rondjes over elkaar
			var rondes := r.randf_range(2.6, 6.0)
			for i in 90: l.append(Vector2.from_angle(a + i / 90.0 * rondes * TAU) * (50.0 + 14.0 * sin(i * 0.31 + a)) + Vector2(i * 0.3, 0))
		2:                                                     # zomaar wat
			var p := Vector2.ZERO
			for i in r.randi_range(25, 60):
				a += r.randf_range(-1.3, 1.3)
				p = (p + Vector2.from_angle(a) * 22.0).clamp(Vector2(-60, -80), Vector2(60, 80))
				l.append(p)
		3:                                                     # een slakkenhuis
			for i in 80: l.append(Vector2.from_angle(a + i * 0.25) * (4.0 + i * 0.75))
		4:                                                     # inkleuren
			for i in 26: l.append(Vector2((i % 2) * 90.0 + r.randf_range(-9, 9), i * 5.5 + r.randf_range(-4, 4)))
		5:                                                     # losse krassen
			var uit: Array[PackedVector2Array] = []
			for i in r.randi_range(4, 8):
				var b := Vector2(r.randf_range(-60, 60), r.randf_range(-70, 70))
				uit.append(PackedVector2Array([b, b + Vector2.from_angle(r.randf() * TAU) * r.randf_range(40, 120)]))
			return uit
	return [Schrijver.verdeel(l, maxi(20, l.size() * 2))]

func _deel(l: PackedVector2Array, van: float, tot: float) -> PackedVector2Array:
	var f := Schrijver.verdeel(l, 60)
	return f.slice(int(van * 59.0), maxi(int(tot * 59.0) + 1, int(van * 59.0) + 2))

## Dezelfde streken, maar door een kind.
func hand(lijnen: Array) -> Array[PackedVector2Array]:
	var uit: Array[PackedVector2Array] = []
	var links := _kan("links", 0.12)
	var draai := deg_to_rad(r.randf_range(-7, 7))
	var schuin := r.randf_range(-0.08, 0.16)
	if links: schuin = r.randf_range(-0.35, 0.0)
	if _kan("scheef", 0.25):
		draai = deg_to_rad(r.randf_range(-16, 16))
		schuin = r.randf_range(-0.3, 0.4)
	var rek := exp(r.randf_range(-0.16, 0.16))
	var groot := exp(r.randf_range(-0.2, 0.3))
	if _kan("groot", 0.2):
		groot = exp(r.randf_range(-0.9, 0.9))
		rek = exp(r.randf_range(-0.3, 0.3))
	var beeld := Transform2D(draai, Vector2.ZERO) * Transform2D(Vector2(groot * rek, 0), Vector2(-schuin * groot, groot / rek), Vector2(r.randf_range(-30, 30), r.randf_range(-30, 30)))
	var golf := r.randf_range(1.5, 5.0)
	var tril := r.randf_range(0.2, 1.2)
	if _kan("wiebel", 0.3):
		golf = r.randf_range(5.0, 9.0)
		tril = r.randf_range(1.0, 2.4)
	var los := r.randf_range(1.0, 5.0)
	var haast := _kan("haast", 0.2)
	for l: PackedVector2Array in lijnen:
		if l.size() == 1:                                      # de stip: een tik, een rondje of een streepje
			var m := l[0] + _ruis(los * 1.4)
			var s := PackedVector2Array([beeld * m])
			var hoe := r.randi() % 3
			if hoe > 0: for i in 5: s.append(beeld * (m + (Vector2.from_angle(i * 1.3) * 5.0 if hoe == 1 else Vector2(i * 2.0, i * 1.2))))
			uit.append(s)
			continue
		var lang := Schrijver.lengte(l)
		var n := maxi(8, roundi(lang / r.randf_range(3.0, 9.0)))
		var f := Schrijver.verdeel(l, n)
		if haast: for i in 3: f = Schrijver.glad(f)            # hoeken worden rond
		var f1 := r.randf() * TAU
		var f2 := r.randf() * TAU
		var t1 := r.randf_range(0.012, 0.03)
		var t2 := r.randf_range(0.03, 0.06)
		var weg := _ruis(los)
		var pad := 0.0
		for i in f.size():
			if i > 0: pad += lang / (n - 1)
			f[i] += weg + Vector2(sin(pad * t1 * TAU * 0.5 + f1) + 0.4 * sin(pad * t2 * TAU * 0.5 + f2), cos(pad * t1 * TAU * 0.5 + f2) + 0.4 * sin(pad * t2 * TAU * 0.5 + f1)) * golf * 0.7 + _ruis(tril)
		# te vroeg gestopt of doorgeschoten
		var eind := lang * r.randf_range(-0.05, 0.05)
		if eind > 0.0 and f.size() > 3: f.append(f[-1] + (f[-1] - f[-3]).normalized() * eind)
		elif f.size() > 14 and r.randf() < 0.5: f = f.slice(0, f.size() - 1)
		var plat := absf(l[0].y - l[-1].y) < 8.0 and absf(l[0].x - l[-1].x) > 40.0
		if links and plat or _kan("andersom", 0.12): f.reverse()
		if l[0].distance_to(l[-1]) < 3.0 and r.randf() < 0.5:      # een rondje begint overal
			var b := r.randi() % f.size()
			f = f.slice(b) + f.slice(0, b)
		var stukken: Array[PackedVector2Array] = [f]
		if f.size() > 12 and _kan("stukjes", 0.12):
			var k := r.randi_range(4, f.size() - 5)
			stukken = [f.slice(0, k + r.randi_range(0, 2)), f.slice(k + r.randi_range(0, 1))]
		for s in stukken: uit.append(beeld * s)
	if _kan("andersom", 0.15): uit.shuffle()
	if r.randf() < 0.04: uit.append(PackedVector2Array([beeld * (lijnen[0][0] + _ruis(25.0))]))      # een vinger raakte het scherm even
	return uit

func _ruis(s: float) -> Vector2:
	return Vector2(r.randfn(0.0, s), r.randfn(0.0, s))
