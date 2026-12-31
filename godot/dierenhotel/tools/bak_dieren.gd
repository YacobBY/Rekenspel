extends SceneTree
## tools/bak_dieren.gd — a contact sheet of the guests, for looking at them.
##
## Bakes every species in a row of poses (and optionally an outfit) at one
## voxel size and writes ONE png, so a change to `art/gasten.gd` can be judged
## by eye without a web export:
##
##   godot --headless --path godot/dierenhotel --script res://tools/bak_dieren.gd \
##     -- --uit ../../tmp/dieren.png --g 4 --poses rust,loopA,loopM,sip \
##        --acc pet,sjaaltje
##
## `--outfits "pet,sjaaltje;kroon,parels"` makes every COLUMN an outfit instead
## (in the pose of `--poses`' first entry), to see the wardrobe side by side.
##
## Rows are species (hond, poes, konijn, gans), columns are poses.  Not a test:
## nothing is compared, the picture is for a human.
##
## `--soorten hond,vos,varken` picks the rows; `--soorten alle` is every kind of
## `ArtGasten.SOORTEN`, the fox and the pig of 2026-10-07 included.
##
## `--waren trui,jurkje` (or `--waren alle`) bakes the COUNTER models of the
## wardrobe instead (`waar_<naam>`, art/decor_winkels.gd), eight to a row.

const SOORTEN := ["hond", "poes", "konijn", "gans"]

## The classes, loaded when the tool runs: named in this file they would be
## compiled before the autoloads they use exist (the rooms of `kamers/`,
## 2026-12-31), and the engine then stops at the first one.
var _gasten = null

func _personeelslijst() -> Array:
	return load("res://wereld/personeel.gd").LIJST

func _process(_d: float) -> bool:
	if _gasten == null:
		_gasten = load("res://art/gasten.gd")
		_begin()
	return false

func _begin() -> void:
	await process_frame
	var args := OS.get_cmdline_user_args()
	var uit := "user://dieren.png"
	var g := 4
	var poses: Array = ["rust", "loopA", "loopB", "blijA", "sip", "zit", "lig", "hap2"]
	var acc := ""
	var outfits: Array = []
	var soorten: Array = SOORTEN.duplicate()
	var i := 0
	while i < args.size():
		var a: String = args[i]
		var waarde: String = args[i + 1] if i + 1 < args.size() else ""
		match a:
			"--uit": uit = waarde; i += 1
			"--g": g = int(waarde); i += 1
			"--poses": poses = Array(waarde.split(",")); i += 1
			"--acc": acc = waarde; i += 1
			"--outfits": outfits = Array(waarde.split(";")); i += 1
			"--soorten":
				soorten = _gasten.SOORTEN.duplicate() if waarde == "alle" else Array(waarde.split(","))
				i += 1
		i += 1
	var art = root.get_node("Art")
	if args.has("--personeel"):
		_personeel(art, uit, g, poses)
		return
	if args.has("--waren"):
		var lijst: String = args[args.find("--waren") + 1]
		_waren(art, uit, g, _gasten.ACC_NAMEN.duplicate() if lijst == "alle" else Array(lijst.split(",")))
		return
	var platen: Array = []
	var cel := Vector2i(0, 0)
	var kolommen: Array = []
	for pose in poses:
		kolommen.append([str(pose), acc])
	if not outfits.is_empty():
		kolommen = []
		for o in outfits:
			kolommen.append([str(poses[0]), str(o)])
	poses = kolommen
	for kind in soorten:
		var rij: Array = []
		for kol in kolommen:
			var p = art.dier(kind, str(kol[0]), g, str(kol[1]))
			rij.append(p)
			if p != null:
				cel.x = maxi(cel.x, p.w)
				cel.y = maxi(cel.y, p.h)
		platen.append(rij)
	cel += Vector2i(8, 8)
	var img := Image.create_empty(cel.x * poses.size(), cel.y * soorten.size(), false,
		Image.FORMAT_RGBA8)
	img.fill(Color("#FFF7EC"))
	for r in platen.size():
		for c in (platen[r] as Array).size():
			var p = platen[r][c]
			if p == null:
				continue
			var beeld: Image = p.tex.get_image()
			beeld.convert(Image.FORMAT_RGBA8)
			var dst := Vector2i(c * cel.x + (cel.x - p.w) / 2, r * cel.y + cel.y - p.h - 4)
			img.blend_rect(beeld, Rect2i(0, 0, p.w, p.h), dst)
	var pad := uit if uit.begins_with("user://") or uit.begins_with("/") \
		else ProjectSettings.globalize_path("res://").path_join(uit)
	img.save_png(pad)
	print("dieren: ", pad, " ", img.get_width(), "x", img.get_height())
	quit(0)

## `--personeel`: the STAFF (`WereldPersoneel.LIJST`) instead of the guests, one
## row each in his coat and costume, the columns the poses of `--poses`.
func _personeel(art, uit: String, g: int, poses: Array) -> void:
	var platen: Array = []
	var cel := Vector2i(0, 0)
	for def in _personeelslijst():
		var rij: Array = []
		for pose in poses:
			var p = art.plaat("gast_" + str(def["kind"]), g, {"pose": str(pose),
				"acc": _gasten.acc_sleutel(def.get("acc", [])),
				"pak": str(def.get("pak", "")), "vacht": str(def.get("vacht", ""))})
			rij.append(p)
			if p != null:
				cel.x = maxi(cel.x, p.w)
				cel.y = maxi(cel.y, p.h)
		platen.append(rij)
	cel += Vector2i(8, 8)
	var per_rij := 2                       # two staff side by side per row
	var rijen := int(ceil(platen.size() / float(per_rij)))
	var img := Image.create_empty(cel.x * poses.size() * per_rij, cel.y * rijen, false,
		Image.FORMAT_RGBA8)
	img.fill(Color("#FFF7EC"))
	for r in platen.size():
		for c in (platen[r] as Array).size():
			var p = platen[r][c]
			if p == null:
				continue
			var beeld: Image = p.tex.get_image()
			beeld.convert(Image.FORMAT_RGBA8)
			var kol: int = (r % per_rij) * poses.size() + c
			var dst := Vector2i(kol * cel.x + (cel.x - p.w) / 2,
				(r / per_rij) * cel.y + cel.y - p.h - 4)
			img.blend_rect(beeld, Rect2i(0, 0, p.w, p.h), dst)
	var pad := uit if uit.begins_with("user://") or uit.begins_with("/") \
		else ProjectSettings.globalize_path("res://").path_join(uit)
	img.save_png(pad)
	print("personeel: ", pad, " ", img.get_width(), "x", img.get_height())
	quit(0)

## `--waren`: the goods as they stand on a counter.
func _waren(art, uit: String, g: int, namen: Array) -> void:
	var platen: Array = []
	var cel := Vector2i(0, 0)
	for naam in namen:
		var p = art.plaat("waar_" + str(naam), g, {})
		platen.append(p)
		if p != null:
			cel.x = maxi(cel.x, p.w)
			cel.y = maxi(cel.y, p.h)
	cel += Vector2i(8, 8)
	var per_rij := 8
	var img := Image.create_empty(cel.x * per_rij, cel.y * int(ceil(platen.size() / float(per_rij))),
		false, Image.FORMAT_RGBA8)
	img.fill(Color("#FFF7EC"))
	for i in platen.size():
		var p = platen[i]
		if p == null:
			continue
		var beeld: Image = p.tex.get_image()
		beeld.convert(Image.FORMAT_RGBA8)
		img.blend_rect(beeld, Rect2i(0, 0, p.w, p.h), Vector2i((i % per_rij) * cel.x + (cel.x - p.w) / 2,
			(i / per_rij) * cel.y + cel.y - p.h - 4))
	var pad := uit if uit.begins_with("user://") or uit.begins_with("/") \
		else ProjectSettings.globalize_path("res://").path_join(uit)
	img.save_png(pad)
	print("dieren: ", pad, " ", img.get_width(), "x", img.get_height())
	quit(0)
