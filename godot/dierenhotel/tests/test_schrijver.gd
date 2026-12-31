extends Proef
## De cijferlezer (`core/schrijver.gd`, overgenomen uit Leesspel): leest hij wat
## een kinderhand schrijft, en keurt hij nooit een ander cijfer goed?  De hand is
## nagemaakt (`tests/kinderhand.gd`): wiebelig, scheef, te groot, in stukjes.

func test_elk_cijfer_wordt_gelezen() -> void:
	var h := KinderHand.new(7)
	var goed := 0
	var keer := 0
	for c in Schrijver.CIJFERS:
		for i in 12:
			keer += 1
			var u := Schrijver.cijfer(h.teken(c))
			if u["cijfer"] == c:
				goed += 1
	waar(goed >= int(keer * 0.95), "van %d cijfers %d gelezen" % [keer, goed])

func test_het_goede_cijfer_is_goed() -> void:
	var h := KinderHand.new(11)
	var goed := 0
	var keer := 0
	for c in Schrijver.CIJFERS:
		for i in 12:
			keer += 1
			if Schrijver.is_cijfer(c, h.teken(c)):
				goed += 1
	waar(goed >= int(keer * 0.96), "van %d goede cijfers %d goedgekeurd" % [keer, goed])

func test_een_ander_cijfer_is_nooit_goed() -> void:
	var h := KinderHand.new(23)
	var mis := 0
	var keer := 0
	for c in Schrijver.CIJFERS:
		for ander in Schrijver.CIJFERS:
			if ander == c:
				continue
			for i in 3:
				keer += 1
				if Schrijver.is_cijfer(ander, h.teken(c)):
					mis += 1
	waar(mis <= int(keer * 0.02), "van %d andere cijfers %d toch goedgekeurd" % [keer, mis])

func test_spiegelschrift_is_ook_goed() -> void:
	var h := KinderHand.new(5)
	var om := Transform2D(Vector2(-1, 0), Vector2(0, 1), Vector2.ZERO)
	var goed := 0
	var keer := 0
	for c in ["2", "3", "5", "7"]:
		for i in 6:
			keer += 1
			var l := h.teken(c, "wiebel").map(
				func(s: PackedVector2Array) -> PackedVector2Array: return om * s)
			if Schrijver.is_cijfer(c, l):
				goed += 1
	waar(goed >= keer - 3, "van %d gespiegelde cijfers %d goedgekeurd" % [keer, goed])

func test_gekrabbel_is_geen_cijfer() -> void:
	# een krabbel LIJKT vaak op een cijfer (een rondje is een 0); het telt pas als
	# een cijfer wanneer het er zeker een is (`zeker`): dat mag bijna nooit
	var h := KinderHand.new(31)
	var zeker := 0
	for i in 120:
		if Schrijver.cijfer(h.krabbel())["zeker"]:
			zeker += 1
	waar(zeker <= 8, "van 120 krabbels %d zeker een cijfer" % zeker)
	gelijk(Schrijver.cijfer([])["cijfer"], "", "niets is geen cijfer")
	gelijk(Schrijver.cijfer([PackedVector2Array([Vector2(3, 3)])])["cijfer"], "", "een tik is geen cijfer")
	waar(not Schrijver.is_cijfer("4", []), "niets is geen 4")

func test_een_echt_cijfer_is_zeker() -> void:
	# een ander cijfer dan het antwoord telt alleen als misser wanneer het zeker
	# gelezen is: dat moet voor een gewoon geschreven cijfer bijna altijd zo zijn
	var h := KinderHand.new(41)
	var zeker := 0
	var keer := 0
	for c in Schrijver.CIJFERS:
		for i in 12:
			keer += 1
			var u := Schrijver.cijfer(h.teken(c))
			if u["cijfer"] == c and u["zeker"]:
				zeker += 1
	waar(zeker >= int(keer * 0.93), "van %d cijfers %d zeker gelezen" % [keer, zeker])
