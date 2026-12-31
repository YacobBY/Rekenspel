class_name KoffertorenBeurt
extends RefCounted
## De koffertoren — the maths, pure and static (`docs/ontwerp/tien-kamers.md`).  SHELL: a
## stand-in sum, still to build.

static func maak(n: int, band: int, dag: int, nr: int) -> Dictionary:
	var r := Sommen.Prng.new(n * 7919 + dag * 104729 + nr * 1299709 + band * 31)
	var a := 11 + int(r.volgende() * (40.0 if band == 4 else 400.0))
	var b := 11 + n + int(r.volgende() * (30.0 if band == 4 else 300.0))
	return {"vragen": [{"soort": "getal", "zin": "Hoeveel is het samen?", "icoon": "🧳",
		"som": "%d + %d =" % [a, b], "goed": a + b, "liever": [a + b + 10, a + b - 10],
		"min": 0, "max": 100 if band == 4 else 1000}]}
