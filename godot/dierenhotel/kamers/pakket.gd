class_name KamerPakket
extends RefCounted
## THE TEN ROOMS OF 2026-12-31 (owner: "Ik wil ook graag 10 nieuwe maps voor de
## nieuwe spelletjes"), each whole in ONE file of its own beside this one, so
## that a room can be made, moved or taken out without touching the shared
## tables.  A room file is a class with six static functions, all of them always
## there (return `{}` / `[]` for nothing):
##
##   kamer() -> Dictionary      the room data, exactly what `Rooms._kamer` takes
##   const NAMEN, tabel()       its own voxel models (as an `art/decor_*.gd`)
##   personeel() -> Array       its staff lines (`WereldPersoneel.LIJST`)
##   pakken() -> Dictionary     a new costume (`ArtPersoneel.PAK`)
##   vachten() -> Dictionary    a new coat (`ArtPersoneel.VACHT`)
##   sfeer() -> String          its ambience loop (`Snd.SFEER`), "" for quiet
##
## The shared tables read them through here.  What a room asks elsewhere is one
## line each: its stars in `Avontuur.STAPPEN`, its game's strand in
## `HotelLeerlijnen.LIJN`.

static func alle() -> Array:
	return [KamerLiftkamer, KamerAquarium, KamerKelder, KamerBadhuis, KamerKermis,
		KamerCircus, KamerGlijbaan, KamerKlokzolder, KamerBerghut, KamerRaketbasis]

static func personeel() -> Array:
	var uit: Array = []
	for k in alle():
		uit.append_array(k.personeel())
	return uit

static func sfeer() -> Dictionary:
	var uit := {}
	for k in alle():
		if k.sfeer() != "":
			uit[str(k.kamer()["id"])] = k.sfeer()
	return uit
