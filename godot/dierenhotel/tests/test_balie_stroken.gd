extends "res://tests/proef.gd"
## The desk's own number strips — the check-in's "N gasten, elk k", the beds
## question and the bill — draw the answer's place from the seed (`spreid`,
## 2026-12-17).  A play test answered the beds question blind: the answer was
## ALWAYS second of four, and third of four on seven check-in cards of eight
## (a sorted strip of the answer and the slips around it puts it in the middle).

const KEREN := 400

func _plekken(maak: Callable) -> Array[int]:
	var tel: Array[int] = [0, 0, 0, 0]
	for i in KEREN:
		var geval: Dictionary = maak.call(i)
		var o: Dictionary = geval["o"]
		o["spreid"] = true
		var rij := Afleiders.vier(int(geval["goed"]), int(geval["zaad"]), o)
		gelijk(rij.size(), 4, "vier getallen")
		var plek := rij.find(int(geval["goed"]))
		waar(plek >= 0, "het goede antwoord staat op de strook")
		if plek >= 0:
			tel[plek] += 1
	return tel

func _keur(tel: Array[int], wat: String) -> void:
	for p in 4:
		var deel := float(tel[p]) / float(KEREN)
		waar(deel >= 0.10 and deel <= 0.45,
			"%s: plek %d krijgt %.0f %% (10–45 %%): %s" % [wat, p + 1, deel * 100.0, str(tel)])

## Check-in question 1 at the end of groep 4: gn guests, each `per` scoops.
func test_de_incheckvraag_staat_op_elke_plek() -> void:
	_keur(_plekken(func(i: int) -> Dictionary:
		var gn := 2 + i % 7
		var per := 2 + (i / 7) % 8
		var liever: Array = []
		for x in [(gn - 1) * per, (gn + 1) * per, gn + per, gn * (per + 1)]:
			if int(x) > 0 and int(x) != gn * per and not liever.has(int(x)):
				liever.append(int(x))
		return {"goed": gn * per, "zaad": 1000 + i * 37, "o": {"min": 0, "max": 99, "liever": liever}}),
		"gasten × scheppen")

## The beds question: the room's sleepers plus the new guest.
func test_de_beddenvraag_staat_op_elke_plek() -> void:
	_keur(_plekken(func(i: int) -> Dictionary:
		var slapers := 1 + i % 3
		var goed := slapers + 1
		return {"goed": goed, "zaad": 500 + i * 53,
			"o": {"min": 0, "max": goed + 4, "liever": [goed - 1, goed + 1]}}),
		"bedden")

## The bill: nights × price.
func test_de_rekening_staat_op_elke_plek() -> void:
	_keur(_plekken(func(i: int) -> Dictionary:
		var nachten := 1 + i % 5
		var prijs := 4 + (i / 5) % 7
		var totaal := nachten * prijs
		return {"goed": totaal, "zaad": 77 + i * 91, "o": {"min": 0, "max": 99,
			"liever": [nachten + prijs, totaal + prijs, totaal - prijs]}}),
		"de rekening")

## ... and the real cards ask for it.
func test_de_kaarten_vragen_om_spreiden() -> void:
	for pad in ["res://autoload/hotel.gd", "res://hotel/rekening.gd", "res://games/bedden/spel.gd"]:
		var tekst := FileAccess.get_file_as_string(pad)
		waar(tekst.contains('"spreid": true'), "%s vraagt een gespreide strook" % pad)
	# the bill's sentence is about nights, its answer is money
	waar(FileAccess.get_file_as_string("res://hotel/rekening.gd").contains('"knop_icoon": "💶"'),
		"de knoppen van de rekening dragen 💶")
