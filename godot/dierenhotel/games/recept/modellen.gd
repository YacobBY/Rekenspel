class_name ReceptModellen
extends RefCounted
## Het voxelmodel van Het recept: het receptenbord, een krijtbord op een
## houten ezel tegen de linkerwand van de bakkerij (`recept_bord`).  Het bord
## staat in het yz-vlak (dun in x) en kijkt de kamer in.
##
## params:
##   vol   true: de krijtregels van een recept staan erop (tijdens een beurt);
##         false/leeg: een leeg bord met alleen een kopje (het rustende bord).

const HOUT := Color("#B98F62")
const HOUT_L := Color("#E2C094")
const KRIJTBORD := Color("#3E5E4E")
const KRIJT := Color("#F4F1E6")
const GEEL := Color("#FFD86B")

const BREED := 7      ## z −BREED … BREED
const ONDER := 6      ## de onderkant van het bord
const BOVEN := 20     ## de bovenkant

static func bord(p := {}) -> Array:
	var vol := bool(p.get("vol", false))
	var v: Array = []
	# twee poten
	for z in [-BREED + 1, BREED - 1]:
		for y in ONDER:
			v.append({"x": 1, "y": y, "z": z, "k": HOUT})
	for y in range(ONDER, BOVEN + 1):
		for z in range(-BREED, BREED + 1):
			var rand := y == ONDER or y == BOVEN or absi(z) == BREED
			var k := HOUT_L if rand else KRIJTBORD
			if not rand and vol:
				# drie krijtregels met getallen, de laatste met een geel vakje
				var regel := (BOVEN - y) in [3, 6, 9]
				if regel and absi(z) <= BREED - 2 and (z + y) % 3 != 0:
					k = KRIJT
				if (BOVEN - y) == 9 and z >= 2 and z <= 4:
					k = GEEL
			elif not rand and (BOVEN - y) == 2 and absi(z) <= 3:
				k = KRIJT
			v.append({"x": 0, "y": y, "z": z, "k": k})
			if rand:
				v.append({"x": 1, "y": y, "z": z, "k": HOUT})
	return v
