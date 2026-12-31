extends SceneTree
## tools/oor_keur.gd — legt wat het oor verstond (de uitvoer van tools/oor_meet.mjs,
## een regel JSON per uiting) door het ECHTE oordeel van het spel: `Getalwoord`
## (welk getal staat er) en `Zegregel` (goed, mis, niet verstaan).  Zo meet je het
## oor met de regels zoals het kind ze krijgt, niet met een nagebouwde.
##
##   godot --headless --path godot/dierenhotel --script res://tools/oor_keur.gd \
##     -- --in ../../tmp/oor/uit/p_basis.jsonl --uit ../../tmp/oor/uit/p_basis.keur.jsonl
##
## Het getal dat gezegd werd staat in het `id` van de uiting (`<bron>_<getal>_…`).
## Per regel komt erbij:
##   getal      wat er gezegd werd
##   lt, lv     `Getalwoord.lees` van de tekst aan het slot en van die vlak ervoor (-1 = geen getal)
##   bt, bv     `Getalwoord.betekent(…, getal)` van beide
##   oordeel    `Zegregel.beoordeel` van deze uiting als het antwoord `getal` is en er nog niets gehoord was:
##              goed | hoorde | onleesbaar;  hoorde = het andere getal,  telt = nog een keer datzelfde getal is een misser
##   aantal     hoeveel getallen er in de tekst staan
## Geen toets: er wordt niets vergeleken; tmp/oor/meet/tel.py telt.

func _initialize() -> void:
	await process_frame
	var args := OS.get_cmdline_user_args()
	var pad_in := ""
	var pad_uit := ""
	var i := 0
	while i < args.size():
		if args[i] == "--in" and i + 1 < args.size():
			pad_in = args[i + 1]
			i += 1
		elif args[i] == "--uit" and i + 1 < args.size():
			pad_uit = args[i + 1]
			i += 1
		i += 1
	if pad_in.is_empty() or pad_uit.is_empty():
		printerr("gebruik: -- --in <uitvoer van oor_meet> --uit <bestand>")
		quit(2)
		return
	var gw = load("res://core/getalwoord.gd")
	var regel = load("res://core/zegregel.gd") if ResourceLoader.exists("res://core/zegregel.gd") else null
	var f := FileAccess.open(pad_in, FileAccess.READ)
	if f == null:
		printerr("kan %s niet lezen" % pad_in)
		quit(1)
		return
	var uit := FileAccess.open(pad_uit, FileAccess.WRITE)
	var n := 0
	while not f.eof_reached():
		var r := f.get_line().strip_edges()
		if r.is_empty():
			continue
		var d = JSON.parse_string(r)
		if not (d is Dictionary):
			continue
		var delen := str(d.get("id", "")).split("_")
		var getal := int(delen[1]) if delen.size() > 1 and delen[1].is_valid_int() else -1
		var tekst := str(d.get("tekst", ""))
		var voor := str(d.get("voor", ""))
		d["getal"] = getal
		d["lt"] = int(gw.lees(tekst))
		d["lv"] = int(gw.lees(voor))
		d["bt"] = bool(gw.betekent(tekst, getal))
		d["bv"] = bool(gw.betekent(voor, getal))
		if regel != null:
			var o: Dictionary = regel.beoordeel(regel.van_oor(d), getal, -1)
			d["oordeel"] = str(o.get("soort", ""))
			d["hoorde"] = int(o.get("getal", -1))
			d["telt"] = bool(o.get("telt", false))
			d["aantal"] = (gw.alle(tekst, true) as Array).size()
		uit.store_line(JSON.stringify(d))
		n += 1
	uit.close()
	print("%d uitingen gekeurd -> %s" % [n, pad_uit])
	quit(0)
