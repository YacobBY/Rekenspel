class_name UitstapBeurt
extends RefCounted
## Wie stapt uit? — the maths, pure and static (`.fanout/specs/godot/games-i-uitstap.md`).
##
## Four passengers, each with a key tag; three times the child finds the lowest
## number of those who are left.  Two of the four are the pair a child mixes up —
## mirrored digits on band 4 (`67` and `76`), a nought in the wrong place on band 5
## (`305` and `350`) — the other two are sums whose outcome lies close to them:
## a sum over the ten, a take-away that starts big and ends small (`81 − 9`), a
## product of small digits that is big (`8 × 9`).  Which KIND is the lowest goes
## round, so no kind of tag is worth tapping without working it out.

const SOORTEN := ["getal", "plus", "min", "keer"]
## What can be behind a door of the hotel (`bord.gd` draws it): pure fun.
const DECORS := ["bed", "bad", "feest", "ballen", "taart", "oerwoud"]
const ZIN := ["Wie heeft het laagste getal?", "Wie heeft nu het laagste getal?", "Wie heeft nu het laagste getal?"]

static func maak(n: int, band: int, dag: int, nr: int) -> Dictionary:
	var r := Sommen.Prng.new(n * 7919 + dag * 104729 + nr * 1299709 + band * 31)
	var laagst: String = SOORTEN[(n * 3 + dag + nr * 2 + int(r.volgende() * 2.0)) % 4]
	var kaartjes := _vier(n, band, dag, nr, laagst, r)
	_schud(kaartjes, r)
	# not sitting there in order already
	if _op_volgorde(kaartjes):
		var weg: Dictionary = kaartjes.pop_front()
		kaartjes.insert(2, weg)
	var wie := [0, 1, 2, 3]
	_schud(wie, r)
	var decors: Array = DECORS.duplicate()
	_schud(decors, r)
	var reizigers: Array = []
	for i in 4:
		reizigers.append({"wie": wie[i], "tekst": kaartjes[i]["tekst"], "w": kaartjes[i]["w"], "soort": kaartjes[i]["soort"]})
	var rij := volgorde(reizigers)
	var vragen: Array = []
	for i in 3:
		vragen.append({"soort": "beeld", "zin": ZIN[i], "icoon": "🛗", "goed": rij[i]})
	return {"vragen": vragen, "reizigers": reizigers, "decors": decors.slice(0, 4)}

## The four numbers from low to high: the floors of the hotel, bottom to top.
static func volgorde(reizigers: Array) -> Array:
	var uit: Array = reizigers.map(func(q: Dictionary) -> int: return int(q["w"]))
	uit.sort()
	return uit

## The two numbers that look alike: on band 4 `tu` and `ut`, on band 5 `h0d` and `hd0`.
static func paar(n: int, band: int, dag: int, nr: int, r: Sommen.Prng) -> Vector2i:
	if band >= 5:
		var h := 2 + (n + dag + nr * 3) % 7
		var d := 2 + int(r.volgende() * 7.0)
		return Vector2i(h * 100 + d, h * 100 + d * 10)
	var t := 3 + (n + dag + nr * 2) % 5
	var u := t + 1 + int(r.volgende() * float(mini(2, 9 - t)))
	return Vector2i(t * 10 + u, u * 10 + t)

static func _vier(n: int, band: int, dag: int, nr: int, laagst: String, r: Sommen.Prng) -> Array:
	var p := paar(n, band, dag, nr, r)
	var over: Array = ["plus", "min", "keer"]
	_schud(over, r)
	# two sums beside the pair; the kind that has to be the lowest is one of them
	if laagst != "getal":
		over.erase(laagst)
		over.push_front(laagst)
	var uit: Array = [{"tekst": str(p.x), "w": p.x, "soort": "getal"}, {"tekst": str(p.y), "w": p.y, "soort": "getal"}]
	var bezet := {p.x: true, p.y: true}
	# half of the time both sums lie under the pair: else the second question would
	# nearly always be the plain number
	var allebei := r.volgende() < 0.5
	for i in 2:
		var onder: bool = laagst != "getal" and (i == 0 or allebei)
		var k := _som(str(over[i]), p, band, onder, i == 0, bezet, r)
		if k.is_empty():
			# its only product near here is taken (81 beside 78 and 87): the third kind
			k = _som(str(over[2]), p, band, onder, i == 0, bezet, r)
		uit.append(k)
		bezet[int(k["w"])] = true
	return uit

## A sum of kind `soort` with an outcome just under the pair (`onder`), just over
## the lowest of the two (`naast`) or somewhere between them, that nobody else has.
## Every possible one is listed, nearest window first, and one of them is drawn.
static func _som(soort: String, p: Vector2i, band: int, onder: bool, naast: bool, bezet: Dictionary, r: Sommen.Prng) -> Dictionary:
	var vensters: Array = []
	if band >= 5:
		vensters = [[p.x - 45, p.x - 1], [p.x - 95, p.x - 1]] if onder else [[p.x + 1, p.x + 45], [p.x + 1, p.y + 45], [p.x + 1, p.x + 130]] if naast \
			else [[p.x + 1, p.y - 1], [p.x + 1, p.y + 45], [p.x + 1, p.x + 130]]
	else:
		vensters = [[p.x - 4, p.x - 1], [p.x - 10, p.x - 1], [p.x - 16, p.x - 1]] if onder \
			else [[p.x + 1, p.x + 5], [p.x + 1, p.x + 12], [p.x + 1, 99]] if naast \
			else [[p.x + 1, p.y - 1], [p.x + 1, mini(99, p.y + 3)], [p.x + 1, 99]]
	for v in vensters:
		var lijst := _sommen(soort, int(v[0]), int(v[1]), band, bezet)
		if not lijst.is_empty():
			return lijst[int(r.volgende() * float(lijst.size()))]
	return {}

static func _sommen(soort: String, van: int, tot: int, band: int, bezet: Dictionary) -> Array:
	var uit: Array = []
	for w in range(van, tot + 1):
		if bezet.has(w) or w > (990 if band >= 5 else 99):
			continue
		if band >= 5 and w % 10 != 0:
			continue
		match soort:
			"plus":
				if band >= 5:
					for b in range(30, 100, 10):
						if w % 100 < b and w - b >= 110:                  # across the hundred
							uit.append(_kaartje("%d + %d" % [w - b, b], w, soort))
				else:
					for b in [6, 7, 8, 9, 17, 18, 19, 26, 27, 28, 29, 38]:
						if w - b >= 12 and w % 10 < b % 10:               # across the ten
							uit.append(_kaartje("%d + %d" % [w - b, b], w, soort))
			"min":
				if band >= 5:
					for b in range(30, 100, 10):
						if w + b <= 990 and (w + b) % 100 < b:
							uit.append(_kaartje("%d − %d" % [w + b, b], w, soort))
				else:
					for b in [6, 7, 8, 9, 15, 16, 17, 18, 19, 26, 27, 28]:
						if w + b <= 99 and (w + b) % 10 < b % 10:
							uit.append(_kaartje("%d − %d" % [w + b, b], w, soort))
			"keer":
				var tien := 10 if band >= 5 else 1
				for a in range(3, 10):
					for b in range(3, 10):
						if a * b * tien == w:
							uit.append(_kaartje("%d × %d" % [a, b * tien], w, soort))
	return uit

static func _kaartje(tekst: String, w: int, soort: String) -> Dictionary:
	return {"tekst": tekst, "w": w, "soort": soort}

static func _schud(a: Array, r: Sommen.Prng) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j := int(r.volgende() * float(i + 1))
		var q = a[i]
		a[i] = a[j]
		a[j] = q

static func _op_volgorde(k: Array) -> bool:
	for i in 3:
		if int(k[i]["w"]) > int(k[i + 1]["w"]):
			return false
	return true
