extends RefCounted
## Raden zonder rekenen — de toets van de fixronde 2026-12-13 (verify golf 3:
## bij `post`, `band`, `foto`, `sterren` en `oogst` was het goede antwoord te
## vinden zonder de som: aan zijn plek op de gesorteerde strook, als "het
## middelste van drie", naast het getal dat anders eindigt, of aan alleen zijn
## eenhedencijfer).  Geen test zelf (geen `test_`-naam): de spellen laden het
## met `preload` en geven hun eigen stroken mee, gebouwd zoals de kaart ze bouwt.

## How a child could tap the right answer WITHOUT the sum, for one sorted
## strip `s` with the answer `g`: its place, and the chance that a rule taps
## it — "the middle of three evenly spaced" (`midden`), "the one next to the
## number that ends differently" (`vreemd`), "the one with the right last
## digit" (`eind`: a child who only works out the ones).  A rule that does not
## apply to a strip is a blind tap there: 1/4.
static func raad(s: Array, g: int) -> Dictionary:
	var plek := s.find(g)
	var middens := {}
	for a in s.size():
		for b in range(a + 1, s.size()):
			for c in range(b + 1, s.size()):
				if int(s[b]) - int(s[a]) == int(s[c]) - int(s[b]):
					middens[b] = true
	var midden := 0.25
	if not middens.is_empty():
		midden = 1.0 / middens.size() if middens.has(plek) else 0.0
	var tel := {}
	for v in s:
		tel[posmod(int(v), 10)] = int(tel.get(posmod(int(v), 10), 0)) + 1
	var vreemd := 0.25
	var los := -1
	if tel.size() == 2:
		for k in s.size():
			if int(tel[posmod(int(s[k]), 10)]) == 1:
				los = k
	if los >= 0:
		var naast := []
		for k in [los - 1, los + 1]:
			if k >= 0 and k < s.size():
				naast.append(k)
		vreemd = 1.0 / naast.size() if naast.has(plek) else 0.0
	return {"plek": plek, "midden": midden, "vreemd": vreemd,
		"eind": 1.0 / int(tel.get(posmod(g, 10), 1))}

## `paren`: [[strip, answer], …] as the card builds them.  Every place gets
## 10 … 45 % of the strips and no rule taps the answer in more than `grens`
## (35 %) of them; `eind` only where it is a rule (an answer of one digit IS
## its last digit).  Prints one line, returns the shares.
static func keur(t: Proef, wat: String, paren: Array, met_eind := true, grens := 0.35) -> Dictionary:
	var plek := [0, 0, 0, 0]
	var som := {"midden": 0.0, "vreemd": 0.0, "eind": 0.0}
	for paar in paren:
		var s: Array = paar[0]
		var g := int(paar[1])
		t.gelijk(s.count(g), 1, "%s: het goede antwoord één keer in %s" % [wat, str(s)])
		t.gelijk(s.size(), 4, "%s: vier keuzes %s" % [wat, str(s)])
		if s.count(g) != 1 or s.size() != 4:
			continue
		var r := raad(s, g)
		plek[int(r["plek"])] += 1
		for k in som:
			som[k] = float(som[k]) + float(r[k])
	var n := maxf(1.0, float(paren.size()))
	var uit := {"plek": plek, "n": paren.size()}
	for k in som:
		uit[k] = float(som[k]) / n
	print("[raad] %s: %d stroken, plek %s, midden %.0f %%, vreemd %.0f %%, eind %.0f %%"
		% [wat, paren.size(), str(plek), 100.0 * uit["midden"], 100.0 * uit["vreemd"],
		100.0 * uit["eind"]])
	t.waar(paren.size() >= 20, "%s: genoeg stroken om te meten (%d)" % [wat, paren.size()])
	for i in 4:
		var deel := float(plek[i]) / n
		t.waar(deel >= 0.10 and deel <= 0.45, "%s: plek %d heeft %.0f %% (%s)" % [wat, i, deel * 100.0, str(plek)])
	t.waar(uit["midden"] <= grens, "%s: 'het middelste van drie' raakt %.0f %%" % [wat, 100.0 * uit["midden"]])
	t.waar(uit["vreemd"] <= grens, "%s: 'naast het vreemde eindcijfer' raakt %.0f %%" % [wat, 100.0 * uit["vreemd"]])
	if met_eind:
		t.waar(uit["eind"] <= grens, "%s: 'alleen de enen' raakt %.0f %%" % [wat, 100.0 * uit["eind"]])
	return uit
