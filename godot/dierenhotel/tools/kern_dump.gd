extends SceneTree
## tools/kern_dump.gd — what stands where in every room, as u = x - z (the screen's
## left-right) and v = x + z (its depth), to choose a room's upright band.
##   godot --headless --path godot/dierenhotel --script res://tools/kern_dump.gd
var _n := 0
func _process(_d: float) -> bool:
	_n += 1
	if _n < 3:
		return false
	var rooms := root.get_node("Rooms")
	var pers = load("res://wereld/personeel.gd")
	for id in rooms.lijst():
		var r = rooms.get_kamer(id)
		print("== %s  w=%d d=%d wand=%d  u van %d tot %d" % [id, r.w, r.d, r.wand, -r.d, r.w])
		var regels: Array = []
		for dr in r.deuren:
			var m: float = float(dr["at"]) + float(dr["breed"]) / 2.0
			var u: float = m if str(dr["wand"]) == "z" else -m
			regels.append([u, "DEUR %s wand=%s at=%d" % [dr["naar"], dr["wand"], dr["at"]]])
		if not r.lift.is_empty():
			var m2: float = float(r.lift["at"]) + float(r.lift["breed"]) / 2.0
			regels.append([m2 if str(r.lift["wand"]) == "z" else -m2, "LIFT wand=%s at=%d" % [r.lift["wand"], r.lift["at"]]])
		if not r.ingang.is_empty():
			regels.append([float(r.ingang_punt["x"]) - float(r.ingang_punt["z"]), "INGANG %s" % str(r.ingang)])
		for sid in r.slots:
			var s: Dictionary = r.slots[sid]
			regels.append([float(s["x"]) - float(s["z"]), "SLOT %s (%s) x=%s z=%s" % [sid, s["model"], s["x"], s["z"]]])
		for i in r.bedden.size():
			regels.append([r.bedden[i].x - r.bedden[i].y, "BEDPLEK %d x=%s z=%s%s" % [i, r.bedden[i].x, r.bedden[i].y, "" if rooms._bedplek_vrij(r, r.bedden[i]) else "  NIET VRIJ"]])
		for stuk in r.decor:
			if stuk.get("pol", false) or stuk.get("hek", false):
				continue
			regels.append([float(stuk["x"]) - float(stuk["z"]), "decor %s x=%s z=%s%s" % [stuk["n"], stuk["x"], stuk["z"], " (wand)" if stuk.get("ver", false) else ""]])
		for naam in r.zones:
			var zo: Dictionary = r.zones[naam]
			regels.append([float(zo["x0"]) - float(zo["z1"]), "ZONE %s links  %s" % [naam, str(zo)]])
			regels.append([float(zo["x1"]) - float(zo["z0"]), "ZONE %s rechts" % naam])
		for m3 in r.mijd:
			regels.append([float(m3["x0"]) - float(m3["z1"]), "MIJD links %s" % str(m3)])
			regels.append([float(m3["x1"]) - float(m3["z0"]), "MIJD rechts"])
		if not r.bad.is_empty():
			regels.append([float(r.bad["x0"]) - float(r.bad["z1"]), "BAD links %s" % str(r.bad)])
			regels.append([float(r.bad["x1"]) - float(r.bad["z0"]), "BAD rechts"])
		if not r.balie.is_empty():
			regels.append([float(r.balie["x0"]) - float(r.balie["z1"]), "BALIE links %s" % str(r.balie)])
			regels.append([float(r.balie["x1"]) - float(r.balie["z0"]), "BALIE rechts"])
		for p in pers.LIJST:
			if str(p["kamer"]) == id:
				regels.append([float(p["x"]) - float(p["z"]), "STAF %s x=%s z=%s spel=%s" % [p["id"], p["x"], p["z"], str(p.get("spel", ""))]])
		var pu: Array = []
		for p2 in r.plekken:
			pu.append(float(p2[0]) - float(p2[1]))
		pu.sort()
		regels.sort_custom(func(a, b): return a[0] < b[0])
		for rg in regels:
			print("  u=%5d  %s" % [int(rg[0]), rg[1]])
		print("  plekken (%d): u %s" % [pu.size(), str(pu)])
	quit()
	return true
