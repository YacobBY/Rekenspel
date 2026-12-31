extends Proef
## The CORE of a room (`Rooms.Kamer.kern`, owner 2026-12-29: "Herbouw ze smaller
## en langer voor verticaal tablet en telefoon formaat").  A room is drawn as
## wide as its core on a narrow screen, so its two tips fall off the glass
## there.  These tests hold every room that HAS a core to the one rule that
## makes that safe: everything a child needs stands in the core.
##
## A room without a core is skipped: it is drawn whole, as it always was.

## The widest a core may be, in voxels.  At 176 a room is drawn at 0.96 unit per
## voxel-px on a phone 360 wide — a third larger than a whole room of 120 x 120
## (0.71).  A room that needs more than this is not narrow.
const BREEDST := 176.0
## What stands in the core keeps this much of itself inside its edge.
const RAND := 2.0

func _kamers() -> Array:
	var uit: Array = []
	for id in Rooms.lijst():
		var r := Rooms.get_kamer(id)
		if Rooms.heeft_kern(r):
			uit.append(r)
	return uit

func _in(r: Rooms.Kamer, u_van: float, u_tot: float, wat: String) -> void:
	waar(u_van >= r.kern.x + RAND and u_tot <= r.kern.y - RAND,
		"%s: %s ligt in de kern (u %d..%d in %d..%d)" % [r.id, wat,
			int(u_van), int(u_tot), int(r.kern.x), int(r.kern.y)])

func _vlak(r: Rooms.Kamer, v: Dictionary, wat: String) -> void:
	_in(r, float(v["x0"]) - float(v["z1"]), float(v["x1"]) - float(v["z0"]), wat)

func test_een_kern_is_smal() -> void:
	for r in _kamers():
		var breed: float = r.kern.y - r.kern.x
		waar(breed <= BREEDST, "%s: de kern is hooguit %d breed (%d)" % [r.id, int(BREEDST), int(breed)])
		waar(r.kern.x >= -float(r.d) and r.kern.y <= float(r.w),
			"%s: de kern ligt in de kamer" % r.id)

func test_deuren_en_lift_liggen_in_de_kern() -> void:
	for r in _kamers():
		var gaten: Array = r.deuren.duplicate()
		if not r.lift.is_empty():
			var l: Dictionary = r.lift.duplicate()
			l["naar"] = "de lift"
			gaten.append(l)
		for dr in gaten:
			var a := float(dr["at"])
			var b := a + float(dr["breed"])
			if str(dr["wand"]) == "z":
				_in(r, a, b, "de deur naar %s" % dr["naar"])
			else:
				_in(r, -b, -a, "de deur naar %s" % dr["naar"])
		for naar in r.deur_punten:
			var dp: Dictionary = r.deur_punten[naar]
			_in(r, float(dp["ix"]) - float(dp["iz"]), float(dp["ix"]) - float(dp["iz"]),
				"de stap binnen de deur naar %s" % naar)
		if not r.ingang_punt.is_empty():
			var ip: Dictionary = r.ingang_punt
			_in(r, float(ip["ix"]) - float(ip["iz"]) - 13.0, float(ip["ix"]) - float(ip["iz"]) + 13.0,
				"de voordeur")

func test_slots_en_bedden_liggen_in_de_kern() -> void:
	for r in _kamers():
		for id in r.slots:
			var s: Dictionary = r.slots[id]
			if str(s["soort"]) == "bed":
				var v := Rooms.slot_vlak(s)
				_in(r, v.position.x - v.end.y, v.end.x - v.position.y, "bed %s" % id)
			else:
				_in(r, float(s["x"]) - float(s["z"]) - 6.0, float(s["x"]) - float(s["z"]) + 6.0,
					"slot %s" % id)
			_in(r, float(s["sx"]) - float(s["sz"]), float(s["sx"]) - float(s["sz"]),
				"de staplek bij %s" % id)
		for p in r.bedden:
			var v2 := Rooms.bed_vlak(r.bed_model, p.x, p.y)
			_in(r, v2.position.x - v2.end.y, v2.end.x - v2.position.y, "bedplek (%d, %d)" % [int(p.x), int(p.y)])
		# The toy basket is a hotel button and the place of the "spelen" wish
		# (`Hotel.MAND`): decoration by its data, a thing a child needs by its use.
		for stuk in r.decor:
			if str(stuk.get("n", "")) == Hotel.MAND:
				var u: float = float(stuk["x"]) - float(stuk["z"])
				_in(r, u - 6.0, u + 6.0, "de speelgoedmand")

func test_wat_een_spel_nodig_heeft_ligt_in_de_kern() -> void:
	for r in _kamers():
		for naam in r.zones:
			_vlak(r, r.zones[naam], "zone %s" % naam)
		for m in r.mijd:
			_vlak(r, m, "het spelvlak %s" % str(m))
		if not r.bad.is_empty():
			_vlak(r, r.bad, "het bad")
		if not r.balie.is_empty():
			_vlak(r, r.balie, "de balie")
	# the thing every game's entry hangs on
	for id in Games.lijst():
		var def: Dictionary = Games.definitie(id)
		var r2 := Rooms.get_kamer(str(def.get("kamer", "")))
		if r2 == null or not Rooms.heeft_kern(r2) or bool(def.get("stub", false)):
			continue
		var hs: Dictionary = def.get("hotspot", {})
		if hs.is_empty():
			continue
		var plek: Dictionary = World.mik(hs.get("obj", ""), r2.id)
		if plek.is_empty() or not plek.has("x"):
			continue
		var u := float(plek["x"]) + float(hs.get("dx", 0.0)) - float(plek["z"]) - float(hs.get("dz", 0.0))
		_in(r2, u - 4.0, u + 4.0, "waar spel %s aan hangt" % id)

func test_het_personeel_staat_in_de_kern() -> void:
	for p in WereldPersoneel.LIJST:
		var r := Rooms.get_kamer(str(p["kamer"]))
		if r == null or not Rooms.heeft_kern(r):
			continue
		var u := float(p["x"]) - float(p["z"])
		_in(r, u - 7.0, u + 7.0, "personeel %s" % p["id"])

func test_wandelen_en_neerzetten_alleen_in_de_kern() -> void:
	for r in _kamers():
		waar(r.plekken.size() >= 3, "%s: er zijn minstens drie wandelplekken (%d)" % [r.id, r.plekken.size()])
		for p in r.plekken:
			waar(Rooms.in_kern(r, float(p[0]), float(p[1]), Rooms.KERN_RAND),
				"%s: wandelplek (%d, %d) ligt in de kern" % [r.id, int(p[0]), int(p[1])])
		for cel in r.vrij:
			waar(Rooms.in_kern(r, float(cel["x"]), float(cel["z"]), Rooms.KERN_RAND),
				"%s: vrije cel %s ligt in de kern" % [r.id, cel["id"]])

## The camera: on an upright phone a room with a core is drawn larger than the
## whole room would be, and its core is on the glass from edge to edge.
func test_de_camera_staat_op_de_kern() -> void:
	for r in _kamers():
		var heel := Rooms.kader(r)
		var zicht := Rooms.kader_zicht(r)
		waar(zicht[1] - zicht[0] <= heel[1] - heel[0], "%s: het zichtvak is niet breder dan de kamer" % r.id)
		gelijk(zicht[2], heel[2], "%s: het zichtvak is zo hoog als de kamer" % r.id)
		waar(zicht[3] <= heel[3], "%s: ... en eindigt niet onder de vloer" % r.id)
